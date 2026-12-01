-- Meteor Shower (client): tells the server where you clicked. Server checks cooldown.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AbilityRemoteEvent = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("AbilityShower")

local COOLDOWN = 30
local mouse = Players.LocalPlayer:GetMouse()
local onCooldown = false

script.Parent.Activated:Connect(function()
	if onCooldown then return end
	onCooldown = true
	AbilityRemoteEvent:FireServer(mouse.Hit.Position)
	task.wait(COOLDOWN)
	onCooldown = false
end)
