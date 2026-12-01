local Character = game:GetService("Players").LocalPlayer.Character or game:GetService("Players").LocalPlayer.CharacterAdded:Wait()
Character.Humanoid.Died:Connect(function()
	game:GetService("ReplicatedStorage").PlayerReset:FireServer()
end)