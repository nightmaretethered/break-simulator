local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AbilitiesRemoteEvent = ReplicatedStorage.RemoteEvents

AbilitiesRemoteEvent.AbilityShower.OnServerEvent:Connect(function(Player,Position,Name)
	local AbilityShower = ReplicatedStorage:FindFirstChild(Name)
	if AbilityShower then
		local ClonedAbilityShower = AbilityShower:Clone()
		ClonedAbilityShower.Parent = workspace
		ClonedAbilityShower.Position = CFrame.new(Position.X,0,Position.Y)
	else
		warn("AbilityShower not found!")
	end
end)