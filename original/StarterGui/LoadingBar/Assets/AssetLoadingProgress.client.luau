-- Robust loading / skip script (LocalScript)
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local loadingBarGui = playerGui:FindFirstChild("LoadingBar")
if not loadingBarGui then
	warn("[AssetLoadingProgress] LoadingBar GUI not found in PlayerGui.")
	return
end

local skipButton = loadingBarGui:FindFirstChild("TextButton") -- skip button
local destroyed = false
local assetsLabel = script.Parent
local loadingFrame = loadingBarGui:FindFirstChild("LoadingFrame")
local fullFrame = loadingBarGui:FindFirstChild("FullFrame")

if not loadingFrame or not fullFrame then
	warn("[AssetLoadingProgress] LoadingFrame or FullFrame missing in LoadingBar GUI.")
	return
end

fullFrame.ClipsDescendants = true
loadingFrame.Parent = fullFrame
loadingFrame.AnchorPoint = Vector2.new(0, 0.5)
loadingFrame.Position = UDim2.new(0, 0, 0.5, 0)
loadingFrame.Size = UDim2.new(0, 0, 1, 0)

if skipButton then
	skipButton.Visible = false
end

----------------------------------------------------------------------
-- Setup preload list
----------------------------------------------------------------------
local assetsToPreload = {}
for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
	table.insert(assetsToPreload, obj)
end
for _, obj in ipairs(Workspace:GetDescendants()) do
	table.insert(assetsToPreload, obj)
end
for _, obj in ipairs(StarterGui:GetDescendants()) do
	table.insert(assetsToPreload, obj)
end

local totalAssets = #assetsToPreload
local loadedAssets = 0
local skipped = false
local playerLoadedFired = false
local PlayerLoadedEvent = ReplicatedStorage:FindFirstChild("PlayerLoaded")

----------------------------------------------------------------------
-- Update functions
----------------------------------------------------------------------
local function updateLabel()
	if destroyed then return end
	if totalAssets == 0 then
		assetsLabel.Text = "0/0"
	else
		assetsLabel.Text = string.format("%d/%d", loadedAssets, totalAssets)
	end
end

local function updateLoadingBar()
	if destroyed or skipped then return end
	if not (loadingFrame and fullFrame) then return end
	local percent = totalAssets > 0 and math.clamp(loadedAssets / totalAssets, 0, 1) or 1
	local targetSize = UDim2.new(percent, 0, 1, 0)
	local tween = TweenService:Create(loadingFrame, TweenInfo.new(0.18, Enum.EasingStyle.Linear), {Size = targetSize})
	tween:Play()
end


updateLabel()
updateLoadingBar()

----------------------------------------------------------------------
-- Finalize / Cleanup
----------------------------------------------------------------------
local function finalizeLoading()
	if playerLoadedFired then return end
	playerLoadedFired = true

	-- visually finish bar unless skipped
	if not skipped and loadingFrame and fullFrame then
		local tween = TweenService:Create(loadingFrame, TweenInfo.new(0.12, Enum.EasingStyle.Linear), {Size = UDim2.new(1, 0, 1, 0)})
		tween:Play()
		task.wait(0.14)
	end

	-- Fire "PlayerLoaded" event (Remote or Bindable)
	if PlayerLoadedEvent then
		if PlayerLoadedEvent:IsA("RemoteEvent") then
			pcall(function() PlayerLoadedEvent:FireServer() end)
		elseif PlayerLoadedEvent:IsA("BindableEvent") then
			pcall(function() PlayerLoadedEvent:Fire() end)
		end
	end

	-- Wait for full character load before setting camera
	local character = player.Character or player.CharacterAdded:Wait()
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid then
		Workspace.CurrentCamera.CameraSubject = humanoid
		Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	elseif character.PrimaryPart then
		Workspace.CurrentCamera.CameraSubject = character.PrimaryPart
		Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	end

	-- Clean up UI
	-- hide the whole loading UI and cleanup
	loadingBarGui.Enabled = false
	task.wait(0.1)

	-- mark destroyed to stop delayed functions from running
	destroyed = true
	local toDestroy = script.Parent and script.Parent.Parent
	if toDestroy and toDestroy.Parent then
		toDestroy:Destroy()
	end


end

----------------------------------------------------------------------
-- Loading routine
----------------------------------------------------------------------
task.spawn(function()
	if totalAssets == 0 then
		task.wait(0.1)
		finalizeLoading()
		return
	end

	for _, asset in ipairs(assetsToPreload) do
		if skipped then break end -- stop updating if skipped
		pcall(function()
			ContentProvider:PreloadAsync({asset})
		end)
		loadedAssets += 1
		updateLabel()
		updateLoadingBar()
	end

	if not skipped then
		finalizeLoading()
	end
end)

----------------------------------------------------------------------
-- Skip logic
----------------------------------------------------------------------
task.delay(6, function()
	if destroyed then return end
	if not playerLoadedFired and skipButton then
		skipButton.Visible = true
	end
end)

if skipButton then
	skipButton.MouseButton1Click:Connect(function()
		if playerLoadedFired then return end
		skipped = true
		finalizeLoading()
	end)
end
