-- Drops Coins and Extra Time pickups on the current map during a round,
-- and respawns players when they die.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Templates = ReplicatedStorage:WaitForChild("ToBeDropped")
local CoinTemplate = Templates:WaitForChild("CoinPart")
local ExtraTimeTemplate = Templates:WaitForChild("ExtraTime")
local ItemsFolder = workspace:WaitForChild("ItemsToBeUsed")

local MAX_COINS = 10
local MAX_EXTRA_TIME = 2
local COINS_PER_DROP = 5
local SPAWN_INTERVAL = 5
local MAP_NAMES = { "RobloxHQMap", "CrossroadsMap" }
local MAP_BOUNDS = {
	RobloxHQMap = { x = { -147, 243 }, z = { -168, 224 } },
	CrossroadsMap = { x = { -163, 228 }, z = { -168, 224 } },
}

---------------------------------------------------------------------
-- Respawn on death (fired by StarterCharacterScripts.HumanoidDead)
---------------------------------------------------------------------
local respawning = {}
ReplicatedStorage:WaitForChild("PlayerReset").OnServerEvent:Connect(function(player)
	if respawning[player] or player:GetAttribute("Loaded") ~= true then return end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then return end -- only dead players can ask

	respawning[player] = true
	pcall(player.LoadCharacterAsync, player)
	respawning[player] = nil
end)
Players.PlayerRemoving:Connect(function(player)
	respawning[player] = nil
end)

---------------------------------------------------------------------
-- Item drops
---------------------------------------------------------------------
local function currentMap()
	for _, name in ipairs(MAP_NAMES) do
		local map = workspace:FindFirstChild(name)
		if map then return map end
	end
end

local function countItems()
	local coins, extra = 0, 0
	for _, item in ipairs(ItemsFolder:GetChildren()) do
		if item.Name == "CoinPart" then
			coins += 1
		elseif item.Name == "ExtraTime" then
			extra += 1
		end
	end
	return coins, extra
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

-- Places the item ON the map (anchored, no falling physics). Returns false if there's no ground.
local function placeItem(template, baseName, map)
	local bounds = MAP_BOUNDS[map.Name]
	local x = math.random(bounds.x[1], bounds.x[2])
	local z = math.random(bounds.z[1], bounds.z[2])

	rayParams.FilterDescendantsInstances = { map }
	local hit = workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -600, 0), rayParams)
	if not hit then return false end

	local item = template:Clone()
	local base = item:FindFirstChild(baseName)
	item.PrimaryPart = base
	for _, d in ipairs(item:GetDescendants()) do
		if d:IsA("WeldConstraint") then
			d:Destroy() -- parts are anchored now, so the client can spin the visual part on its own
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
		end
	end
	item:PivotTo(CFrame.new(hit.Position + Vector3.new(0, base.Size.Y / 2 + 0.5, 0)))
	item.Parent = ItemsFolder
	return true
end

while true do
	task.wait(SPAWN_INTERVAL)
	local map = currentMap()
	if map and ReplicatedStorage:GetAttribute("RoundActive") then
		local coins, extra = countItems()
		if math.random() < 0.5 then
			for _ = 1, math.min(COINS_PER_DROP, MAX_COINS - coins) do
				placeItem(CoinTemplate, "CoinPartBase", map)
			end
		elseif extra < MAX_EXTRA_TIME then
			placeItem(ExtraTimeTemplate, "ExtraTimeBase", map)
		end
	end
end
