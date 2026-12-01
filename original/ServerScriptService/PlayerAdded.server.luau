-- PlayerDataServer (ServerScriptService)
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- Configuration
local DATASTORE_NAME = "PlayerTools"
local GAMEPASS_MINIGUN_ID = 1476916573 -- Change to your actual gamepass ID
local AUTO_SAVE_INTERVAL = 60 -- seconds
local SAVE_DEBOUNCE_TIME = 3 -- seconds

-- DataStore setup
local isStudio = RunService:IsStudio()
local ToolStore
local dataStoreEnabled = false

if not isStudio then
	local success, store = pcall(function()
		return DataStoreService:GetDataStore(DATASTORE_NAME)
	end)
	if success then
		ToolStore = store
		dataStoreEnabled = true
		print("[PlayerDataServer] DataStore initialized successfully")
	else
		warn("[PlayerDataServer] Failed to initialize DataStore:", store)
		dataStoreEnabled = false
	end
else
	print("[PlayerDataServer] Running in Studio - using memory storage")
	dataStoreEnabled = true
end

-- Memory storage
local studioToolData = {}
local playerTools = {} -- [player] = {toolNames, lastSave}
local pendingSaves = {}
local saveDebounces = {}

-- Tool templates
local AllTools = ReplicatedStorage:FindFirstChild("Tools")
if not AllTools then
	warn("[PlayerDataServer] Tools folder not found in ReplicatedStorage!")
end

-- Safe DataStore operations with retries
local function safeGetAsync(player, key)
	if isStudio then
		return studioToolData[player.UserId] or {}
	end

	if not ToolStore then return {} end

	local retries = 3
	local delay = 1

	for attempt = 1, retries do
		local success, result = pcall(function()
			return ToolStore:GetAsync(key)
		end)

		if success then
			return result or {}
		else
			warn("[PlayerDataServer] GetAsync failed for", player.Name, "(attempt "..attempt.."):", result)
			if attempt < retries then
				task.wait(delay)
				delay = delay * 2
			end
		end
	end

	return {}
end

local function safeSetAsync(player, key, value)
	if isStudio then
		studioToolData[player.UserId] = value
		return true
	end

	if not ToolStore then return false end

	local retries = 3
	local delay = 1

	for attempt = 1, retries do
		local success, result = pcall(function()
			ToolStore:SetAsync(key, value)
			return true
		end)

		if success then
			return true
		else
			warn("[PlayerDataServer] SetAsync failed for", player.Name, "(attempt "..attempt.."):", result)
			if attempt < retries then
				task.wait(delay)
				delay = delay * 2
			end
		end
	end

	return false
end

-- Get all tools from player (Backpack + Character)
local function collectAllPlayerTools(player)
	local toolNames = {}
	local seenTools = {}

	local function scanContainer(container)
		if not container then return end

		for _, item in ipairs(container:GetChildren()) do
			if item:IsA("Tool") and not seenTools[item.Name] then
				table.insert(toolNames, item.Name)
				seenTools[item.Name] = true
			end
		end
	end

	-- Scan backpack
	local backpack = player:FindFirstChild("Backpack")
	scanContainer(backpack)

	-- Scan character
	local character = player.Character
	if character then
		scanContainer(character)
	end

	return toolNames
end

-- Give tools to player
local function giveToolsToPlayer(player, toolNames)
	if not AllTools then
		warn("[PlayerDataServer] Cannot give tools - Tools folder not found")
		return
	end

	local backpack = player:FindFirstChild("Backpack")
	if not backpack then
		warn("[PlayerDataServer] No backpack found for", player.Name)
		return
	end

	-- Clear existing tools first (except those that might be equipped)
	for _, tool in ipairs(backpack:GetChildren()) do
		if tool:IsA("Tool") then
			tool:Destroy()
		end
	end

	-- Give new tools
	for _, toolName in ipairs(toolNames) do
		local template = AllTools:FindFirstChild(toolName)
		if template and template:IsA("Tool") then
			local tool = template:Clone()
			tool.Parent = backpack
		else
			warn("[PlayerDataServer] Tool template not found:", toolName)
		end
	end
end

-- Save player tools (with debouncing)
local function savePlayerTools(player, immediate)
	if not dataStoreEnabled then return end

	local userId = tostring(player.UserId)
	local toolNames = collectAllPlayerTools(player)

	-- Update memory
	playerTools[player] = {
		toolNames = toolNames,
		lastSave = os.time()
	}

	-- Handle debouncing
	if not immediate then
		if saveDebounces[userId] then
			return -- Already queued for save
		end

		saveDebounces[userId] = true
		task.delay(SAVE_DEBOUNCE_TIME, function()
			saveDebounces[userId] = nil
			savePlayerTools(player, true)
		end)
		return
	end

	-- Immediate save
	local success = safeSetAsync(player, userId, toolNames)

	if success then
		print("[PlayerDataServer] Saved tools for", player.Name, "("..#toolNames.." tools)")
		pendingSaves[player] = nil
	else
		warn("[PlayerDataServer] Failed to save tools for", player.Name)
		pendingSaves[player] = {tools = toolNames, attempts = 0}
	end
end

-- Load player tools
local function loadPlayerTools(player)
	if not dataStoreEnabled then return {} end

	local userId = tostring(player.UserId)
	local toolNames = safeGetAsync(player, userId)

	-- Give tools to player
	giveToolsToPlayer(player, toolNames)

	-- Store in memory
	playerTools[player] = {
		toolNames = toolNames,
		lastSave = os.time()
	}

	print("[PlayerDataServer] Loaded tools for", player.Name, "("..#toolNames.." tools)")
	return toolNames
end

-- Check and give gamepass tools
local function checkGamepassTools(player)
	local success, ownsGamepass = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, GAMEPASS_MINIGUN_ID)
	end)

	if success and ownsGamepass then
		local minigunTemplate = AllTools and AllTools:FindFirstChild("Minigun")
		if minigunTemplate then
			local backpack = player:FindFirstChild("Backpack")
			if backpack then
				-- Check if player already has minigun
				local hasMinigun = false
				for _, tool in ipairs(backpack:GetChildren()) do
					if tool:IsA("Tool") and tool.Name == "Minigun" then
						hasMinigun = true
						break
					end
				end

				if not hasMinigun then
					local minigun = minigunTemplate:Clone()
					minigun.Parent = backpack
					print("[PlayerDataServer] Granted Minigun to", player.Name)
				end
			end
		end
	end
end

-- Setup tool tracking for player
local function setupToolTracking(player)
	local backpack = player:WaitForChild("Backpack")

	-- Track backpack changes
	backpack.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			savePlayerTools(player, false)
		end
	end)

	backpack.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") then
			savePlayerTools(player, false)
		end
	end)

	-- Track character tools
	player.CharacterAdded:Connect(function(character)
		character.ChildAdded:Connect(function(child)
			if child:IsA("Tool") then
				savePlayerTools(player, false)
			end
		end)

		character.ChildRemoved:Connect(function(child)
			if child:IsA("Tool") then
				savePlayerTools(player, false)
			end
		end)
	end)
end

-- Retry pending saves
local function retryPendingSaves()
	for player, data in pairs(pendingSaves) do
		if player and player.Parent then
			data.attempts = (data.attempts or 0) + 1

			local success = safeSetAsync(player, tostring(player.UserId), data.tools)
			if success then
				pendingSaves[player] = nil
				print("[PlayerDataServer] Retry save successful for", player.Name)
			else
				if data.attempts >= 3 then
					warn("[PlayerDataServer] Max retries reached for", player.Name)
					pendingSaves[player] = nil
				end
			end
		else
			pendingSaves[player] = nil
		end
	end
end

-- Auto-save system
local function startAutoSave()
	while true do
		task.wait(AUTO_SAVE_INTERVAL)

		for _, player in ipairs(Players:GetPlayers()) do
			savePlayerTools(player, true)
		end

		retryPendingSaves()
	end
end

-- Player management
Players.PlayerAdded:Connect(function(player)
	-- Wait for player to fully load
	player:WaitForChild("Backpack")

	-- Load tools from DataStore
	loadPlayerTools(player)

	-- Check and give gamepass tools
	checkGamepassTools(player)

	-- Setup tool tracking
	setupToolTracking(player)

	print("[PlayerDataServer] Setup completed for", player.Name)
end)

Players.PlayerRemoving:Connect(function(player)
	-- Immediate save when player leaves
	savePlayerTools(player, true)

	-- Cleanup
	playerTools[player] = nil
	pendingSaves[player] = nil
	saveDebounces[tostring(player.UserId)] = nil
end)

-- Handle existing players
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(function()
		Players.PlayerAdded:Fire(player)
	end)
end

-- Game shutdown handling
game:BindToClose(function()
	print("[PlayerDataServer] Game shutting down - saving all players...")

	-- Give time for final operations
	task.wait(0.5)

	-- Save all players
	for _, player in ipairs(Players:GetPlayers()) do
		savePlayerTools(player, true)
	end

	-- Final retry of pending saves
	retryPendingSaves()

	print("[PlayerDataServer] Shutdown save completed")
end)

-- Start auto-save system
task.spawn(startAutoSave)

-- Public API for other scripts
local PlayerDataAPI = {}

function PlayerDataAPI.GetPlayerTools(player)
	local data = playerTools[player]
	return data and data.toolNames or {}
end

function PlayerDataAPI.ForceSavePlayer(player)
	savePlayerTools(player, true)
end

function PlayerDataAPI.GiveToolToPlayer(player, toolName)
	if not AllTools then return false end

	local template = AllTools:FindFirstChild(toolName)
	if not template then return false end

	local backpack = player:FindFirstChild("Backpack")
	if not backpack then return false end

	-- Check if player already has the tool
	for _, tool in ipairs(backpack:GetChildren()) do
		if tool:IsA("Tool") and tool.Name == toolName then
			return true -- Already has the tool
		end
	end

	-- Give the tool
	local tool = template:Clone()
	tool.Parent = backpack

	return true
end

-- Make API available
return PlayerDataAPI