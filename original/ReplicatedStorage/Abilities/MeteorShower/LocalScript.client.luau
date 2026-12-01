local Player = game:GetService("Players").LocalPlayer
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AbilityRemoteEvent = ReplicatedStorage.RemoteEvents.AbilityShower
local boolean = false

script.Parent.Activated:Connect(function()
	if boolean == false then
		boolean = true
		AbilityRemoteEvent:FireServer(Player:GetMouse().Hit.Position,"Meteor")
		task.wait(30)
		boolean = false
	end
end)