-- Abilities (server): Meteor Shower.
-- The server decides what gets spawned; the client only sends where it clicked.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")

local AbilityShower = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("AbilityShower")
local MeteorPlate = ServerStorage:WaitForChild("MeteorPlate")

local METEOR_COOLDOWN = 29 -- client waits 30s
local PLATE_HEIGHT = 100 -- how high above the click the meteors start
local lastUse = {}

AbilityShower.OnServerEvent:Connect(function(player, position)
	if typeof(position) ~= "Vector3" then return end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local tool = character and character:FindFirstChild("MeteorShower")
	if not humanoid or humanoid.Health <= 0 or not tool or not tool:IsA("Tool") or not tool.Enabled then
		return
	end

	local now = os.clock()
	if lastUse[player] and now - lastUse[player] < METEOR_COOLDOWN then return end
	lastUse[player] = now

	local plate = MeteorPlate:Clone()
	plate.Anchored = true
	plate.CanCollide = false
	plate.CanQuery = false
	plate.CanTouch = false
	plate.Transparency = 1
	plate.Position = position + Vector3.new(0, PLATE_HEIGHT, 0)
	plate.PlayerName.Value = player.Name
	plate.Parent = workspace -- its Script starts the shower
end)

Players.PlayerRemoving:Connect(function(player)
	lastUse[player] = nil
end)
