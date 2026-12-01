-- Shows the loading screen on join, then spawns the player once their client says it's loaded.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remoteEvent = ReplicatedStorage:WaitForChild("SetInitialCameraAndLoadingBar")
local PlayerLoaded = ReplicatedStorage:WaitForChild("PlayerLoaded")
local LobbySpawn = workspace:WaitForChild("SpawnLocation")

local done = {} -- each player can only "finish loading" once

Players.PlayerAdded:Connect(function(player)
	remoteEvent:FireClient(player)
end)

PlayerLoaded.OnServerEvent:Connect(function(player)
	if done[player] then return end
	done[player] = true

	local ok, err = pcall(player.LoadCharacterAsync, player)
	if not ok then
		warn("[Loading] LoadCharacterAsync failed for " .. player.Name .. ": " .. tostring(err))
	end
	local character = player.Character
	if character then
		character:WaitForChild("HumanoidRootPart", 10)
		character:PivotTo(LobbySpawn.CFrame + Vector3.new(0, 4, 0))
	end

	local playerGui = player:FindFirstChild("PlayerGui")
	if playerGui then
		for name, enabled in pairs({ LoadingBar = false, Timer = true, MainGui = true }) do
			local gui = playerGui:FindFirstChild(name)
			if gui then gui.Enabled = enabled end
		end
	end

	player:SetAttribute("Loaded", true) -- RoundScript only puts loaded players into rounds
end)

Players.PlayerRemoving:Connect(function(player)
	done[player] = nil
end)
