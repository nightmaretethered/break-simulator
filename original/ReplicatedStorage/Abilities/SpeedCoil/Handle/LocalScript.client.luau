local Player = game:GetService("Players").LocalPlayer
local Character = Player.Character or Player.CharacterAdded:Wait()

script.Parent.Parent.Equipped:Connect(function()
	Character.Humanoid.WalkSpeed = 30	
end)
script.Parent.Parent.Unequipped:Connect(function()
	Character.Humanoid.WalkSpeed = 16
end)