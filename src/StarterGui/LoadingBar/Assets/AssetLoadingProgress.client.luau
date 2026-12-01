-- Robust loading / skip script (LocalScript)
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local loadingBarGui = script.Parent.Parent -- this script's own LoadingBar

-- Only the copy made by InitialCameraAndLoadingBarClient is the real loading screen.
-- Roblox copies StarterGui again when the character spawns; that copy just removes itself.
if not loadingBarGui:GetAttribute("ClientCopy") then
	loadingBarGui:Destroy()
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
-- Only objects that actually download something (images, meshes, sounds, ...).
-- Plain Parts/Models have nothing to preload and used to make the bar crawl.
local CONTENT_CLASSES = {
	Decal = true, Texture = true, ImageLabel = true, ImageButton = true,
	Sound = true, MeshPart = true, SpecialMesh = true, SurfaceAppearance = true,
	ParticleEmitter = true, Beam = true, Trail = true, Animation = true, Sky = true,
}
local BATCH_SIZE = 40 -- preload in groups instead of one call per object

local assetsToPreload = {}
for _, container in ipairs({ ReplicatedStorage, Workspace, StarterGui }) do
	for _, obj in ipairs(container:GetDescendants()) do
		if CONTENT_CLASSES[obj.ClassName] then
			table.insert(assetsToPreload, obj)
		end
	end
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

	for i = 1, totalAssets, BATCH_SIZE do
		if skipped then break end -- stop updating if skipped
		local batch = table.move(assetsToPreload, i, math.min(i + BATCH_SIZE - 1, totalAssets), 1, {})
		pcall(function()
			ContentProvider:PreloadAsync(batch)
		end)
		loadedAssets += #batch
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
