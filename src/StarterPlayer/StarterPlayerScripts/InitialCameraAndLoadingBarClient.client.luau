local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remoteEvent = ReplicatedStorage:WaitForChild("SetInitialCameraAndLoadingBar")

local function setInitialCameraAndLoadingBar()
    -- Find Game model in Workspace
    local gameModel = Workspace:FindFirstChild("Game")
    if not gameModel then
        warn("[InitialCameraAndLoadingBarClient] Game model missing in Workspace.")
        return
    end

    -- Find InitialCamera (Part) inside Workspace.Game
    local initialCameraPart = gameModel:WaitForChild("InitialCamera")
    -- Set player's camera to Workspace.Game.InitialCamera (Part)
    if Workspace.CurrentCamera then
        Workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
        Workspace.CurrentCamera.CFrame = initialCameraPart.CFrame
    else
        warn("[InitialCameraAndLoadingBarClient] Workspace.CurrentCamera not found.")
    end

    -- Enable LoadingBar GUI in PlayerGui
    local playerGui = player:FindFirstChild("PlayerGui") or player:WaitForChild("PlayerGui", 5)
    if playerGui then
        local loadingBar = playerGui:FindFirstChild("LoadingBar")
        if loadingBar and not loadingBar:GetAttribute("ClientCopy") then
            loadingBar:Destroy()
            loadingBar = nil
        end
        if not loadingBar then
            local loadingBarTemplate = StarterGui:FindFirstChild("LoadingBar")
            if loadingBarTemplate then
                loadingBar = loadingBarTemplate:Clone()
                loadingBar:SetAttribute("ClientCopy", true) -- AssetLoadingProgress only runs on this copy
                loadingBar.Parent = playerGui
       
            end
        end
        if loadingBar then
            loadingBar.Enabled = true
   
        else
            warn("[InitialCameraAndLoadingBarClient] LoadingBar GUI not found in PlayerGui.")
        end
    else
        warn("[InitialCameraAndLoadingBarClient] PlayerGui not found.")
    end
end

remoteEvent.OnClientEvent:Connect(setInitialCameraAndLoadingBar)

