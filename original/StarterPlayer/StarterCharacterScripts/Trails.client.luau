local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Player = Players.LocalPlayer
local TrailRequest = ReplicatedStorage:WaitForChild("TrailRequest")

-- Trail configuration
local TrailSelects = {
	Red = workspace.TrailsShop.Red.Select,
	Black = workspace.TrailsShop.Black.Select,
	Pink = workspace.TrailsShop.Pink.Select,
	Purple = workspace.TrailsShop.Purple.Select,
	Green = workspace.TrailsShop.Green.Select,
	Yellow = workspace.TrailsShop.Yellow.Select,
}

local TrailColors = {
	Red = Color3.fromRGB(255, 0, 0),
	Black = Color3.fromRGB(0, 0, 0),
	Pink = Color3.fromRGB(255, 105, 180),
	Purple = Color3.fromRGB(128, 0, 128),
	Green = Color3.fromRGB(0, 255, 0),
	Yellow = Color3.fromRGB(255, 255, 0),
}

local ownedTrails = {}
local currentTrail = nil
local requestCooldown = false -- Cooldown to prevent spam
local lastRequestTime = 0

-- Update select button colors based on ownership and equipped status
local function updateSelectColors()
	for trailName, part in pairs(TrailSelects) do
		if ownedTrails[trailName] then
			if trailName == currentTrail then
				part.BrickColor = BrickColor.new("Bright red") -- Equipped
			else
				part.BrickColor = BrickColor.new("Lime green") -- Owned but not equipped
			end
		else
			part.BrickColor = BrickColor.new("Medium stone grey") -- Not owned
		end
	end
end

-- Create trail effect on character
local function createTrail(char, colorName)
	-- Remove existing trail and attachments
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp then
		for _, child in ipairs(hrp:GetChildren()) do
			if child:IsA("Trail") or child:IsA("Attachment") then
				child:Destroy()
			end
		end
	end

	if not colorName then return end

	-- Create new trail
	local newTrail = Instance.new("Trail")
	newTrail.Name = colorName.."Trail"
	newTrail.Transparency = NumberSequence.new(0,1)
	newTrail.Lifetime = 0.6
	newTrail.LightEmission = 0.7
	newTrail.FaceCamera = true

	if hrp then
		local att0 = Instance.new("Attachment", hrp)
		local att1 = Instance.new("Attachment", hrp)
		att0.Name = "TrailAttachment0"
		att1.Name = "TrailAttachment1"
		att0.Position = Vector3.new(0,0,-1)
		att1.Position = Vector3.new(0,0,1)
		newTrail.Attachment0 = att0
		newTrail.Attachment1 = att1
	end

	newTrail.Color = ColorSequence.new(TrailColors[colorName] or Color3.new(1,1,1))
	newTrail.Parent = char

	currentTrail = colorName
	updateSelectColors()
end

-- Handle select part touches with cooldown and debouncing
local function onSelectTouched(hit, trailName)
	-- Check if it's the player's character
	local humanoid = hit.Parent:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	local character = hit.Parent
	if character ~= Player.Character then return end

	-- Cooldown check to prevent spam
	local currentTime = tick()
	if requestCooldown and (currentTime - lastRequestTime) < 0.5 then
		return
	end

	requestCooldown = true
	lastRequestTime = currentTime

	-- Reset cooldown after delay
	task.delay(0.5, function()
		requestCooldown = false
	end)

	if ownedTrails[trailName] then
		-- Equip owned trail
		TrailRequest:FireServer("EquipTrail", trailName)
	else
		-- Try to buy trail
		TrailRequest:FireServer("BuyTrail", trailName)
	end
end

-- Server communication handler
TrailRequest.OnClientEvent:Connect(function(action, data)
	if action == "OwnedTrails" then
		-- Convert array to dictionary for easy lookup
		ownedTrails = {}
		for _, trailName in ipairs(data) do
			ownedTrails[trailName] = true
		end
		updateSelectColors()

	elseif action == "EquippedTrail" then
		currentTrail = data
		local character = Player.Character
		if character then
			createTrail(character, data)
		end
		updateSelectColors()

	elseif action == "TrailBought" then
		ownedTrails[data] = true
		currentTrail = data

		-- Equip the newly bought trail
		local character = Player.Character
		if character then
			createTrail(character, data)
		end
		updateSelectColors()

	elseif action == "Error" then
		warn("Trail Error:", data)
	end
end)

-- Handle character added/removed
Player.CharacterAdded:Connect(function(character)
	-- Wait for character to fully load
	character:WaitForChild("HumanoidRootPart")

	-- Re-equip current trail if we have one
	if currentTrail then
		createTrail(character, currentTrail)
	end
end)

-- Connect touch events to select parts with individual debouncing
local touchConnections = {}
for trailName, part in pairs(TrailSelects) do
	local debounce = false
	touchConnections[trailName] = part.Touched:Connect(function(hit)
		if debounce then return end
		debounce = true

		onSelectTouched(hit, trailName)

		-- Reset debounce after a short delay
		task.delay(0.2, function()
			debounce = false
		end)
	end)
end

-- Remove any existing SurfaceGuis from select parts
for _, part in pairs(TrailSelects) do
	local surfaceGui = part:FindFirstChild("SurfaceGui")
	if surfaceGui then
		surfaceGui:Destroy()
	end
end

-- Initial data request
TrailRequest:FireServer("GetData")

-- Clean up connections when player leaves
Player.AncestryChanged:Connect(function()
	if not Player.Parent then
		for _, connection in pairs(touchConnections) do
			connection:Disconnect()
		end
	end
end)