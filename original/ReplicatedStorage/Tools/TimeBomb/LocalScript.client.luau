local SoundService             = game:GetService("SoundService")
local Players      = game:GetService("Players")
local player       = Players.LocalPlayer
local character    = player.Character or player.CharacterAdded:Wait()
local RemoteEvents = game:GetService("ReplicatedStorage"):WaitForChild("RemoteEvents")
local debounce = false
local force = 500

script.Parent.Activated:Connect(function()
	if debounce then return end
	debounce = true
	RemoteEvents.TimeBomb:FireServer(force)
	task.wait(2)
	debounce = false
end)
