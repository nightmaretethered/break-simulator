-- Robust Round System with Voting and Weapon Persistence
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")

-- Services
local Debris = game:GetService("Debris")

-- Configuration
local ROUND_TIME = 120
local VOTING_TIME = 20
local MAP_LOAD_TIME = 10
local ROUND_END_DELAY = 5

-- DataStore setup
local isStudio = RunService:IsStudio()
local WeaponStore
if not isStudio then
	local success, store = pcall(function()
		return DataStoreService:GetDataStore("ToolStore")
	end)
	if success then
		WeaponStore = store
		print("[RoundSystem] Weapon DataStore initialized")
	else
		warn("[RoundSystem] ToolStore DataStore unavailable:", store)
	end
end

local studioWeaponData = {}

-- Map configuration
local ImageIdForMaps = {
	CrossroadsMap = 139047763382652,
	RobloxHQMap = 120647397326479,
}

-- Voting system references
local TouchPad1 = Workspace.Voting.TouchPad1
local TouchPad2 = Workspace.Voting.TouchPad2
local TouchPad3 = Workspace.Voting.TouchPad3

local Pad1 = Workspace.Voting.Pad1
local Pad2 = Workspace.Voting.Pad2
local Pad3 = Workspace.Voting.Pad3

-- Game state
local gameState = {
	currentRound = 0,
	isRoundActive = false,
	currentMap = nil,
	votingInProgress = false,
	roundStartTime = 0
}

-- Voting data
local votes = {}
local voteCounts = {}
local padMapAssignment = {}

-- Timer display
local TimeDuringRound = ReplicatedStorage:FindFirstChild("RoundTime") or Instance.new("IntValue")
TimeDuringRound.Name = "RoundTime"
TimeDuringRound.Value = ROUND_TIME
TimeDuringRound.Parent = ReplicatedStorage

-- Utility functions
local function getAvailableMaps()
	local maps = {}
	for mapKey, _ in pairs(ImageIdForMaps) do
		table.insert(maps, mapKey)
	end
	return maps
end

local function assignMapsToPads()
	local maps = getAvailableMaps()
	if #maps < 2 then
		warn("[RoundSystem] Not enough maps available")
		return {}
	end

	local padList = {Pad1, Pad2, Pad3}
	local assignment = {}

	-- Pick which map will be duplicated
	local duplicateIndex = math.random(1, #maps)
	local duplicateMap = maps[duplicateIndex]
	local otherMapIndex = duplicateIndex % #maps + 1
	local otherMap = maps[otherMapIndex]

	-- Shuffle pads
	for i = #padList, 2, -1 do
		local j = math.random(1, i)
		padList[i], padList[j] = padList[j], padList[i]
	end

	-- Assign duplicate map to two pads, other map to one pad
	assignment[padList[1]] = duplicateMap
	assignment[padList[2]] = duplicateMap
	assignment[padList[3]] = otherMap

	return assignment
end

local function resetVotes()
	votes = {}
	voteCounts = {}
	for mapKey, _ in pairs(ImageIdForMaps) do
		voteCounts[mapKey] = 0
	end

	-- Assign maps to pads for this voting round
	padMapAssignment = assignMapsToPads()

	-- Update pad displays
	for pad, mapKey in pairs(padMapAssignment) do
		if pad and pad:FindFirstChild("SurfaceGui") then
			local gui = pad.SurfaceGui
			if gui:FindFirstChild("TextLabel") then
				gui.TextLabel.Text = "0"
			end
			if gui:FindFirstChild("ImageLabel") then
				gui.ImageLabel.Image = "rbxassetid://" .. ImageIdForMaps[mapKey]
			end
		end
	end
end

local function updatePadDisplays()
	for pad, mapKey in pairs(padMapAssignment) do
		if pad and pad:FindFirstChild("SurfaceGui") then
			local gui = pad.SurfaceGui
			if gui:FindFirstChild("TextLabel") then
				gui.TextLabel.Text = tostring(voteCounts[mapKey] or 0)
			end
		end
	end
end

local function registerVote(player, pad)
	if not gameState.votingInProgress then return end

	local mapKey = padMapAssignment[pad]
	if not mapKey then return end

	local oldVote = votes[player]
	if oldVote then
		voteCounts[oldVote] = (voteCounts[oldVote] or 1) - 1
	end

	votes[player] = mapKey
	voteCounts[mapKey] = (voteCounts[mapKey] or 0) + 1
	updatePadDisplays()
end

-- Touch pad connections
local function setupVotingPads()
	local function onTouched(pad, hit)
		local character = hit.Parent
		local player = Players:GetPlayerFromCharacter(character)
		if player and gameState.votingInProgress then
			registerVote(player, pad)
		end
	end

	TouchPad1.Touched:Connect(function(hit) onTouched(Pad1, hit) end)
	TouchPad2.Touched:Connect(function(hit) onTouched(Pad2, hit) end)
	TouchPad3.Touched:Connect(function(hit) onTouched(Pad3, hit) end)
end

-- Player management
local function getAlivePlayers()
	local alive = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		if character and character:FindFirstChild("Humanoid") then
			local humanoid = character.Humanoid
			if humanoid.Health > 0 then
				table.insert(alive, player)
			end
		end
	end
	return alive
end

local function getTotalPlayers()
	return #Players:GetPlayers()
end

local function pickWinner()
	local maxVotes = 0
	local winner = nil

	for mapKey, count in pairs(voteCounts) do
		if count > maxVotes then
			maxVotes = count
			winner = mapKey
		end
	end

	-- If no votes or tie, pick random
	if not winner or maxVotes == 0 then
		local maps = getAvailableMaps()
		winner = maps[math.random(1, #maps)]
	end

	return winner
end

-- UI functions
local function updateTimerText(text)
	for _, player in ipairs(Players:GetPlayers()) do
		local playerGui = player:FindFirstChild("PlayerGui")
		if playerGui then
			local timerGui = playerGui:FindFirstChild("Timer")
			if timerGui and timerGui:FindFirstChild("TextLabel") then
				timerGui.TextLabel.Text = text
			end
		end
	end
end

local function showNotification(text, duration)
	for _, player in ipairs(Players:GetPlayers()) do
		-- You can implement a proper notification system here
		print("Notification for " .. player.Name .. ": " .. text)
	end
end

-- Tool management
local function disableTools(player)
	local function disableInContainer(container)
		if container then
			for _, tool in ipairs(container:GetChildren()) do
				if tool:IsA("Tool") then
					tool.Enabled = false
				end
			end
		end
	end

	disableInContainer(player.Backpack)
	if player.Character then
		disableInContainer(player.Character)
	end
end

local function enableTools(player)
	local function enableInContainer(container)
		if container then
			for _, tool in ipairs(container:GetChildren()) do
				if tool:IsA("Tool") then
					tool.Enabled = true
				end
			end
		end
	end

	enableInContainer(player.Backpack)
	if player.Character then
		enableInContainer(player.Character)
	end
end

local function savePlayerTools(player)
	local toolNames = {}

	if player.Backpack then
		for _, tool in ipairs(player.Backpack:GetChildren()) do
			if tool:IsA("Tool") then
				table.insert(toolNames, tool.Name)
			end
		end
	end

	if player.Character then
		for _, tool in ipairs(player.Character:GetChildren()) do
			if tool:IsA("Tool") then
				table.insert(toolNames, tool.Name)
			end
		end
	end

	if isStudio then
		studioWeaponData[player.UserId] = toolNames
	else
		if WeaponStore then
			pcall(function()
				WeaponStore:SetAsync(tostring(player.UserId), toolNames)
			end)
		end
	end
end

local function restorePlayerTools(player)
	local toolNames = {}

	if isStudio then
		toolNames = studioWeaponData[player.UserId] or {}
	else
		if WeaponStore then
			local success, data = pcall(function()
				return WeaponStore:GetAsync(tostring(player.UserId))
			end)
			if success and data then
				toolNames = data
			end
		end
	end

	local toolsFolder = ReplicatedStorage:FindFirstChild("Tools")
	if toolsFolder then
		for _, toolName in ipairs(toolNames) do
			local tool = toolsFolder:FindFirstChild(toolName)
			if tool and tool:IsA("Tool") then
				local clone = tool:Clone()
				clone.Parent = player:FindFirstChild("Backpack") or player
			end
		end
	end
end

-- Round management
local function cleanupRound()
	-- Remove current map
	if gameState.currentMap and gameState.currentMap.Parent == Workspace then
		gameState.currentMap:Destroy()
	end

	-- Disable tools for all players
	for _, player in ipairs(Players:GetPlayers()) do
		disableTools(player)
	end

	gameState.currentMap = nil
	gameState.isRoundActive = false
end

local function spawnPlayers(mapModel)
	local spawnPoint = mapModel and mapModel:FindFirstChild("SpawnPoint", true)
	local spawnPosition = spawnPoint and spawnPoint.Position or Vector3.new(0, 10, 0)

	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			-- Move character to spawn
			local humanoidRootPart = player.Character:FindFirstChild("HumanoidRootPart")
			if humanoidRootPart then
				player.Character:MoveTo(
					spawnPosition + Vector3.new(
						math.random(-5, 5),
						5,
						math.random(-5, 5)
					)
				)

			end

			-- Respawn character if dead
			local humanoid = player.Character:FindFirstChild("Humanoid")
			if humanoid and humanoid.Health <= 0 then
				player:LoadCharacterAsync()
				task.wait(1) -- Wait for character to load
			end
		else
			player:LoadCharacterAsync()
		end
	end
end

local function startVotingPhase()
	gameState.votingInProgress = true
	resetVotes()

	for timeLeft = VOTING_TIME, 1, -1 do
		if not gameState.votingInProgress then break end
		updateTimerText("Voting Time: " .. timeLeft)
		task.wait(1)
	end

	gameState.votingInProgress = false
	return pickWinner()
end

local function startMapLoadingPhase(chosenMap)
	updateTimerText("Map: " .. chosenMap)

	-- Load the map
	local mapModel = ReplicatedStorage:FindFirstChild(chosenMap)
	if mapModel then
		gameState.currentMap = mapModel:Clone()
		gameState.currentMap.Parent = Workspace
		gameState.currentMap:MoveTo(Vector3.new(32.206, 43.8, 28.223))
	end

	for timeLeft = MAP_LOAD_TIME, 1, -1 do
		updateTimerText("Starting in: " .. timeLeft)
		task.wait(1)
	end
end

local function startRoundPhase()
	gameState.isRoundActive = true
	gameState.roundStartTime = tick()
	gameState.currentRound += 1

	-- Spawn players and enable tools
	spawnPlayers(gameState.currentMap)
	for _, player in ipairs(Players:GetPlayers()) do
		enableTools(player)
	end

	showNotification("Round " .. gameState.currentRound .. " started!", 3)

	-- Round loop
	while gameState.isRoundActive do
		local elapsedTime = tick() - gameState.roundStartTime
		local timeLeft = math.max(0, ROUND_TIME - elapsedTime)

		-- Update timer
		updateTimerText("Round Time: " .. math.ceil(timeLeft))

		-- Check round end conditions
		local alivePlayers = getAlivePlayers()
		local totalPlayers = getTotalPlayers()

		if timeLeft <= 0 then
			showNotification("Round over! Time's up!", 5)
			break
		elseif #alivePlayers == 0 and totalPlayers > 0 then
			showNotification("All players eliminated! Round over!", 5)
			break
		elseif #alivePlayers == 1 and totalPlayers > 1 then
			showNotification(alivePlayers[1].Name .. " wins the round!", 5)
			break
		elseif totalPlayers == 0 then
			showNotification("No players remaining", 3)
			break
		end

		task.wait(1)
	end

	-- Round end
	gameState.isRoundActive = false
	updateTimerText("Round ended")
end

-- Main game loop
local function gameLoop()
	while true do
		-- Wait for players to join
		while getTotalPlayers() == 0 do
			updateTimerText("Waiting for players...")
			task.wait(3)
		end

		-- Voting phase
		local chosenMap = startVotingPhase()

		-- Map loading phase
		startMapLoadingPhase(chosenMap)

		-- Round phase
		startRoundPhase()

		-- Cleanup and prepare for next round
		updateTimerText("Round ended - Next round starting...")
		task.wait(ROUND_END_DELAY)
		cleanupRound()
		task.wait(2) -- Brief pause between rounds
	end
end

-- Player event handlers
local function onPlayerAdded(player)
	-- Setup character
	player.CharacterAdded:Connect(function(character)
		task.wait(1) -- Wait for character to fully load
		disableTools(player) -- Start with tools disabled

		-- Handle death
		local humanoid = character:FindFirstChild("Humanoid")
		if humanoid then
			humanoid.Died:Connect(function()
				disableTools(player)
			end)
		end
	end)

	-- Restore tools
	restorePlayerTools(player)
end

local function onPlayerRemoving(player)
	savePlayerTools(player)
end

-- Initialize system
local function initialize()
	-- Setup voting pads
	setupVotingPads()

	-- Connect player events
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)

	-- Handle existing players
	for _, player in ipairs(Players:GetPlayers()) do
		onPlayerAdded(player)
	end

	-- Start game loop
	task.spawn(gameLoop)

	print("[RoundSystem] Round system initialized successfully")
end

-- Start the system
initialize()