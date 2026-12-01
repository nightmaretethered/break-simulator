local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

-- Prevent character from auto-loading
--Players.CharacterAutoLoads = false

local remoteEvent = ReplicatedStorage:WaitForChild("SetInitialCameraAndLoadingBar")

Players.PlayerAdded:Connect(function(player)
    remoteEvent:FireClient(player)
end)

ReplicatedStorage.PlayerLoaded.OnServerEvent:Connect(function(Player)
	Player:LoadCharacterAsync()
	Player.Character:WaitForChild("HumanoidRootPart"):PivotTo(workspace.SpawnLocation.CFrame)
	Player.PlayerGui.LoadingBar.Enabled = false
	Player.PlayerGui:FindFirstChild("Timer").Enabled = true
	Player.PlayerGui:FindFirstChild("MainGui").Enabled = true
end)
