local Player = game:GetService("Players").LocalPlayer
local Character = Player.Character or Player.CharacterAdded:Wait()

script.Parent.Parent.Equipped:Connect(function()
	Character.Humanoid.JumpHeight = 30	
end)
script.Parent.Parent.Unequipped:Connect(function()
	Character.Humanoid.JumpHeight = 7.2
end)