-- Round System: voting -> map load -> round -> cleanup
-- (Tool saving was removed from here; ServerScriptService.ShopData owns all purchases now.)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

-- Configuration
local ROUND_TIME = 120
local VOTING_TIME = 20
local MAP_LOAD_TIME = 10
local ROUND_END_DELAY = 5
local MAP_POSITION = Vector3.new(32.206, 43.8, 28.223)

-- Map key -> image shown on the voting pads
local ImageIdForMaps = {
	CrossroadsMap = 139047763382652,
	RobloxHQMap = 120647397326479,
}

local Voting = Workspace:WaitForChild("Voting")
local Pads = { Voting:WaitForChild("Pad1"), Voting:WaitForChild("Pad2"), Voting:WaitForChild("Pad3") }
local TouchPads = { Voting:WaitForChild("TouchPad1"), Voting:WaitForChild("TouchPad2"), Voting:WaitForChild("TouchPad3") }
local ItemsFolder = Workspace:WaitForChild("ItemsToBeUsed")
local LobbySpawn = Workspace:WaitForChild("SpawnLocation")

-- Shared values (clients read these; no per-player GUI writes from the server)
local RoundTime = ReplicatedStorage:FindFirstChild("RoundTime") or Instance.new("IntValue")
RoundTime.Name = "RoundTime"
RoundTime.Value = ROUND_TIME
RoundTime.Parent = ReplicatedStorage

local TimerText = ReplicatedStorage:FindFirstChild("TimerText") or Instance.new("StringValue")
TimerText.Name = "TimerText"
TimerText.Parent = ReplicatedStorage

ReplicatedStorage:SetAttribute("RoundActive", false)

-- State
local currentRound = 0
local currentMap = nil
local roundActive = false
local votingInProgress = false
local participants = {} -- [player] = true while they are alive in the current round

local votes = {} -- [player] = mapKey
local voteCounts = {}
local padMapAssignment = {} -- [pad] = mapKey

local function setTimer(text)
	TimerText.Value = text
end

---------------------------------------------------------------------
-- Voting
---------------------------------------------------------------------
local function getAvailableMaps()
	local maps = {}
	for mapKey in pairs(ImageIdForMaps) do
		table.insert(maps, mapKey)
	end
	table.sort(maps)
	return maps
end

local function assignMapsToPads()
	local maps = getAvailableMaps()
	local assignment = {}
	if #maps == 0 then
		warn("[RoundSystem] No maps configured")
		return assignment
	end

	-- shuffle maps, then fill the 3 pads (maps repeat if there are fewer than 3)
	for i = #maps, 2, -1 do
		local j = math.random(1, i)
		maps[i], maps[j] = maps[j], maps[i]
	end
	local padOrder = { 1, 2, 3 }
	for i = 3, 2, -1 do
		local j = math.random(1, i)
		padOrder[i], padOrder[j] = padOrder[j], padOrder[i]
	end
	for i, padIndex in ipairs(padOrder) do
		assignment[Pads[padIndex]] = maps[(i - 1) % #maps + 1]
	end
	return assignment
end

local function updatePadDisplays()
	for pad, mapKey in pairs(padMapAssignment) do
		local gui = pad:FindFirstChild("SurfaceGui")
		local label = gui and gui:FindFirstChild("TextLabel")
		if label then
			label.Text = tostring(voteCounts[mapKey] or 0)
		end
	end
end

local function resetVotes()
	votes = {}
	voteCounts = {}
	for mapKey in pairs(ImageIdForMaps) do
		voteCounts[mapKey] = 0
	end
	padMapAssignment = assignMapsToPads()
	for pad, mapKey in pairs(padMapAssignment) do
		local gui = pad:FindFirstChild("SurfaceGui")
		local image = gui and gui:FindFirstChild("ImageLabel")
		if image then
			image.Image = "rbxassetid://" .. ImageIdForMaps[mapKey]
		end
	end
	updatePadDisplays()
end

local function registerVote(player, pad)
	if not votingInProgress then return end
	local mapKey = padMapAssignment[pad]
	if not mapKey or votes[player] == mapKey then return end -- same vote: nothing to do

	local oldVote = votes[player]
	if oldVote then
		voteCounts[oldVote] = math.max((voteCounts[oldVote] or 1) - 1, 0)
	end
	votes[player] = mapKey
	voteCounts[mapKey] = (voteCounts[mapKey] or 0) + 1
	updatePadDisplays()
end

local function pickWinner()
	local best, winners = 0, {}
	for mapKey, count in pairs(voteCounts) do
		if count > best then
			best, winners = count, { mapKey }
		elseif count == best and count > 0 then
			table.insert(winners, mapKey)
		end
	end
	if #winners == 0 then
		winners = getAvailableMaps()
	end
	return winners[math.random(1, #winners)] -- random pick on ties / no votes
end

for i, touchPad in ipairs(TouchPads) do
	touchPad.Touched:Connect(function(hit)
		if not votingInProgress then return end
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		if player then
			registerVote(player, Pads[i])
		end
	end)
end

---------------------------------------------------------------------
-- Tools: only usable by players who are alive in an active round
---------------------------------------------------------------------
local function canUseTools(player)
	return roundActive and participants[player] == true
end

local function refreshTools(player)
	local enabled = canUseTools(player)
	local function apply(container)
		if not container then return end
		for _, tool in ipairs(container:GetChildren()) do
			if tool:IsA("Tool") then
				tool.Enabled = enabled
			end
		end
	end
	apply(player:FindFirstChildOfClass("Backpack"))
	apply(player.Character)
end

local function refreshAllTools()
	for _, player in ipairs(Players:GetPlayers()) do
		refreshTools(player)
	end
end

---------------------------------------------------------------------
-- Round phases
---------------------------------------------------------------------
local function isLoaded(player)
	return player:GetAttribute("Loaded") == true
end

local function countLoaded()
	local n = 0
	for _, player in ipairs(Players:GetPlayers()) do
		if isLoaded(player) then n += 1 end
	end
	return n
end

local function countParticipants()
	local n = 0
	for _ in pairs(participants) do n += 1 end
	return n
end

local function startVotingPhase()
	votingInProgress = true
	resetVotes()
	for timeLeft = VOTING_TIME, 1, -1 do
		setTimer("Voting Time: " .. timeLeft)
		task.wait(1)
	end
	votingInProgress = false
	return pickWinner()
end

local function startMapLoadingPhase(chosenMap)
	local template = ReplicatedStorage:FindFirstChild(chosenMap)
	if template then
		currentMap = template:Clone()
		currentMap.Parent = Workspace
		currentMap:MoveTo(MAP_POSITION)
	else
		warn("[RoundSystem] Map not found: " .. tostring(chosenMap))
	end

	for timeLeft = MAP_LOAD_TIME, 1, -1 do
		setTimer("Map: " .. chosenMap .. " - Starting in: " .. timeLeft)
		task.wait(1)
	end
end

local function spawnIntoMap()
	local spawnPoint = currentMap and currentMap:FindFirstChild("SpawnPoint", true)
	local spawnPos = spawnPoint and spawnPoint.Position or MAP_POSITION + Vector3.new(0, 10, 0)

	participants = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if not isLoaded(player) then continue end -- still on the loading screen

		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			player:LoadCharacterAsync()
			character = player.Character
		end
		if character then
			participants[player] = true
			character:PivotTo(CFrame.new(spawnPos + Vector3.new(math.random(-5, 5), 5, math.random(-5, 5))))
		end
	end
end

local function startRoundPhase()
	currentRound += 1
	RoundTime.Value = ROUND_TIME
	spawnIntoMap()
	local startedWith = countParticipants()

	roundActive = true
	ReplicatedStorage:SetAttribute("RoundActive", true)
	refreshAllTools()
	print("[RoundSystem] Round " .. currentRound .. " started with " .. startedWith .. " player(s)")

	while true do
		setTimer("Round Time: " .. math.max(RoundTime.Value, 0))

		local alive = countParticipants()
		if RoundTime.Value <= 0 then
			setTimer("Time's up!")
			break
		elseif alive == 0 then
			setTimer("Everyone was eliminated!")
			break
		elseif alive == 1 and startedWith > 1 then
			local winner = next(participants)
			setTimer(winner.Name .. " wins the round!")
			break
		end

		task.wait(1)
		RoundTime.Value -= 1 -- Extra Time pickups add to this value
	end

	roundActive = false
	ReplicatedStorage:SetAttribute("RoundActive", false)
	refreshAllTools()
end

local function cleanupRound()
	-- send survivors back to the lobby before the map disappears
	for player in pairs(participants) do
		local character = player.Character
		if character and character.Parent then
			character:PivotTo(LobbySpawn.CFrame + Vector3.new(0, 4, 0))
		end
	end
	participants = {}

	if currentMap then
		currentMap:Destroy()
		currentMap = nil
	end
	ItemsFolder:ClearAllChildren() -- leftover coins / extra time
	refreshAllTools()
end

local function gameLoop()
	while true do
		while countLoaded() == 0 do
			setTimer("Waiting for players...")
			task.wait(2)
		end

		local chosenMap = startVotingPhase()
		startMapLoadingPhase(chosenMap)
		startRoundPhase()

		task.wait(ROUND_END_DELAY)
		cleanupRound()
		setTimer("Next round starting...")
		task.wait(2)
	end
end

---------------------------------------------------------------------
-- Players
---------------------------------------------------------------------
local function onCharacterAdded(player, character)
	-- dying knocks you out of the current round (you respawn in the lobby)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid then
		humanoid.Died:Connect(function()
			participants[player] = nil
			refreshTools(player)
		end)
	end

	-- tools arrive in the backpack (StarterGear) after spawning; set them right away
	local backpack = player:WaitForChild("Backpack", 10)
	if backpack then
		backpack.ChildAdded:Connect(function(child)
			if child:IsA("Tool") then child.Enabled = canUseTools(player) end
		end)
	end
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then child.Enabled = canUseTools(player) end
	end)
	refreshTools(player)
end

local function onPlayerAdded(player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end

Players.PlayerRemoving:Connect(function(player)
	participants[player] = nil
	local vote = votes[player]
	if vote then
		votes[player] = nil
		voteCounts[vote] = math.max((voteCounts[vote] or 1) - 1, 0)
		updatePadDisplays()
	end
end)

task.spawn(gameLoop)
print("[RoundSystem] Round system initialized")
