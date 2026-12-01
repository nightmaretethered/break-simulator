-- Leaderstats Cash System
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

-- Configuration
local DATASTORE_NAME = "PlayerCash"
local AUTO_SAVE_INTERVAL = 60 -- seconds
local DEFAULT_STARTING_CASH = 0

-- Initialize DataStore
local CashStore
local isStudio = RunService:IsStudio()

if not isStudio then
	local success, store = pcall(function()
		return DataStoreService:GetDataStore(DATASTORE_NAME)
	end)

	if success then
		CashStore = store
		print("[Leaderstats] DataStore initialized successfully")
	else
		warn("[Leaderstats] Failed to initialize DataStore:", store)
		CashStore = nil
	end
else
	print("[Leaderstats] Running in Studio - using memory storage")
end

-- In-memory storage
local playerData = {}
local pendingSaves = {}
local loadFailed = {} -- [player] = true -> never save, so a failed load can't wipe real cash

-- Safe DataStore operations
-- returns success, value
local function safeGetAsync(key)
	if isStudio or not CashStore then
		return true, playerData[key] or DEFAULT_STARTING_CASH
	end

	local retries = 3
	local delay = 1

	for attempt = 1, retries do
		local success, result = pcall(function()
			return CashStore:GetAsync(key)
		end)

		if success then
			return true, tonumber(result) or DEFAULT_STARTING_CASH
		else
			warn("[Leaderstats] GetAsync failed (attempt "..attempt.."):", result)
			if attempt < retries then
				task.wait(delay)
				delay = delay * 2
			end
		end
	end

	return false, DEFAULT_STARTING_CASH
end

local function safeSetAsync(key, value)
	if isStudio or not CashStore then
		playerData[key] = value
		return true
	end

	local retries = 3
	local delay = 1

	for attempt = 1, retries do
		local success, result = pcall(function()
			CashStore:SetAsync(key, value)
			return true
		end)

		if success then
			return true
		else
			warn("[Leaderstats] SetAsync failed (attempt "..attempt.."):", result)
			if attempt < retries then
				task.wait(delay)
				delay = delay * 2
			end
		end
	end

	return false
end

-- Setup leaderstats for player
local function setupLeaderstats(player)
	-- Remove existing leaderstats if any
	if player:FindFirstChild("leaderstats") then
		player.leaderstats:Destroy()
	end

	-- Create leaderstats folder
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	-- Create Cash value
	local cash = Instance.new("IntValue")
	cash.Name = "Cash"
	cash.Value = 0
	cash.Parent = leaderstats

	return cash
end

-- Get player data key
local function getPlayerKey(player)
	return "player_cash_" .. player.UserId
end

-- Load player cash
local function loadPlayerCash(player)
	local key = getPlayerKey(player)
	local loaded, cashValue = safeGetAsync(key)
	if not loaded then
		loadFailed[player] = true
		warn("[Leaderstats] Could not load cash for " .. player.Name .. " - it will NOT be saved this session")
	end
	if not player.Parent then return end -- left while loading

	-- Setup leaderstats
	local cashObject = setupLeaderstats(player)
	cashObject.Value = cashValue

	-- Store in memory
	playerData[key] = cashValue
	playerData[player] = cashObject

	print("[Leaderstats] Loaded cash for " .. player.Name .. ": " .. cashValue)
	return cashValue
end

-- Save player cash
local function savePlayerCash(player)
	if not player then return false end
	if loadFailed[player] then return false end

	local key = getPlayerKey(player)
	local cashObject = playerData[player]

	if not cashObject then
		warn("[Leaderstats] No cash object found for " .. player.Name)
		return false
	end

	local cashValue = cashObject.Value

	-- Update memory
	playerData[key] = cashValue

	-- Save to DataStore
	local success = safeSetAsync(key, cashValue)

	if success then
		print("[Leaderstats] Saved cash for " .. player.Name .. ": " .. cashValue)
		pendingSaves[player] = nil
	else
		warn("[Leaderstats] Failed to save cash for " .. player.Name)
		pendingSaves[player] = {key = key, value = cashValue, attempts = 0}
	end

	return success
end

-- Retry pending saves
local function retryPendingSaves()
	for player, data in pairs(pendingSaves) do
		if player and player.Parent then
			data.attempts = (data.attempts or 0) + 1

			local success = safeSetAsync(data.key, data.value)
			if success then
				pendingSaves[player] = nil
				print("[Leaderstats] Retry successful for " .. player.Name)
			else
				if data.attempts >= 3 then
					warn("[Leaderstats] Max retries reached for " .. player.Name)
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

		print("[Leaderstats] Auto-saving all players...")
		for _, player in ipairs(Players:GetPlayers()) do
			savePlayerCash(player)
		end

		retryPendingSaves()
	end
end

-- Player management
Players.PlayerAdded:Connect(loadPlayerCash)

Players.PlayerRemoving:Connect(function(player)
	savePlayerCash(player)
	playerData[player] = nil
	pendingSaves[player] = nil
	loadFailed[player] = nil
end)

-- Handle existing players when script starts
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(function()
		loadPlayerCash(player)
	end)
end

-- Game shutdown handling
game:BindToClose(function()
	print("[Leaderstats] Game shutting down - saving all players...")

	-- save everyone at the same time (one by one can run out of shutdown time)
	local pending = 0
	for _, player in ipairs(Players:GetPlayers()) do
		pending += 1
		task.spawn(function()
			savePlayerCash(player)
			pending -= 1
		end)
	end
	local start = os.clock()
	while pending > 0 and os.clock() - start < 25 do
		task.wait(0.1)
	end

	retryPendingSaves()
	print("[Leaderstats] Shutdown save completed")
end)

-- Start auto-save system
task.spawn(startAutoSave)

-- Public API for other scripts
local LeaderstatsAPI = {}

function LeaderstatsAPI.GetCash(player)
	if player and player:FindFirstChild("leaderstats") then
		local cash = player.leaderstats:FindFirstChild("Cash")
		return cash and cash.Value or 0
	end
	return 0
end

function LeaderstatsAPI.GiveCash(player, amount)
	if not player or not amount or amount <= 0 then 
		return false 
	end

	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		return false
	end

	local cash = leaderstats:FindFirstChild("Cash")
	if cash then
		cash.Value = cash.Value + amount
		return true
	end

	return false
end

function LeaderstatsAPI.TakeCash(player, amount)
	if not player or not amount or amount <= 0 then 
		return false 
	end

	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		return false
	end

	local cash = leaderstats:FindFirstChild("Cash")
	if cash and cash.Value >= amount then
		cash.Value = cash.Value - amount
		return true
	end

	return false
end

function LeaderstatsAPI.SetCash(player, amount)
	if not player or not amount or amount < 0 then 
		return false 
	end

	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		return false
	end

	local cash = leaderstats:FindFirstChild("Cash")
	if cash then
		cash.Value = amount
		return true
	end

	return false
end

-- Make the API available globally
_G.LeaderstatsAPI = LeaderstatsAPI