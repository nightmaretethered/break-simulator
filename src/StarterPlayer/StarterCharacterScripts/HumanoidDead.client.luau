-- Ask the server to respawn us as soon as we die.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local humanoid = script.Parent:WaitForChild("Humanoid")
local PlayerReset = ReplicatedStorage:WaitForChild("PlayerReset")

humanoid.Died:Connect(function()
	PlayerReset:FireServer()
end)
