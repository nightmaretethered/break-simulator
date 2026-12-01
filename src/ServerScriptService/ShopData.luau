--[[
	ShopData (ModuleScript)
	The ONE place that loads, saves and hands out everything a player has bought:
	weapons, abilities, trails and the Minigun game pass.

	Before this, four scripts (PlayerAdded, RoundScript, WeaponShop, AbilitiesShop) each had
	their own copy of this logic and their own DataStore. WeaponShop and AbilitiesShop even
	wrote to the same key, so buying an ability wiped your weapons (and vice versa).

	Data layout (DataStore "PlayerCashStoreV2", key "<UserId>_Cash" - same key as before so
	existing purchases are kept):
	{
		Weapons = {"Crucible", "ThorHammer", ...},
		Abilitiess = {"SpeedCoil", ...},
		Trails = {"Red", ...},
		EquippedTrail = "Red" | nil,
		Migrated = true,
	}
]]

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local STORE_NAME = "PlayerCashStoreV2"
local MINIGUN_GAMEPASS_ID = 1476916573
local SAVE_RETRIES = 3

local ShopData = {}

-- category -> { shopKey = toolName }
ShopData.Items = {
	Weapons = {
		Crucible = "Crucible",
		Rpg = "Rpg",
		ThorHammer = "Thor Hammer",
		TimeBomb = "TimeBomb",
		Minigun = "Minigun",
	},
	Abilitiess = {
		SpeedCoil = "SpeedCoil",
		JumpCoil = "JumpCoil",
		ThunderStorm = "ThunderStorm",
		MeteorShower = "MeteorShower",
		MissileShower = "MissileShower",
	},
}

local TemplateFolders = {
	Weapons = ReplicatedStorage:WaitForChild("Tools"),
	Abilitiess = ReplicatedStorage:WaitForChild("Abilities"),
}

-- In Studio we keep data in memory so testing never touches live player data
local isStudio = RunService:IsStudio()
local store
if not isStudio then
	local ok, result = pcall(DataStoreService.GetDataStore, DataStoreService, STORE_NAME)
	if ok then
		store = result
	else
		warn("[ShopData] DataStore unavailable:", result)
	end
end
local studioMemory = {}

local profiles = {} -- [player] = data table
local loadFailed = {} -- [player] = true  -> never save (prevents wiping real data)
local sessionOwned = {} -- [player] = { [category] = { [key] = true } } (game pass items)
local busy = {} -- [player] = true while a purchase is processing

local loadedEvent = Instance.new("BindableEvent")
ShopData.ProfileLoaded = loadedEvent.Event -- fires (player, data)

local function key(player)
	return tostring(player.UserId) .. "_Cash"
end

local function newData()
	return { Weapons = {}, Abilitiess = {}, Trails = {}, EquippedTrail = nil, Migrated = false }
end

local function retry(fn)
	local delay = 1
	for attempt = 1, SAVE_RETRIES do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn("[ShopData] DataStore call failed (attempt " .. attempt .. "):", result)
		if attempt < SAVE_RETRIES then
			task.wait(delay)
			delay *= 2
		end
	end
	return false
end

local function addUnique(list, value)
	if not table.find(list, value) then
		table.insert(list, value)
	end
end

-- One-time import of purchases saved by the old scripts so nobody loses anything
local function migrateLegacy(player, data)
	local userId = tostring(player.UserId)

	-- reverse lookup: tool name -> (category, key)
	local byToolName = {}
	for category, items in pairs(ShopData.Items) do
		for shopKey, toolName in pairs(items) do
			byToolName[toolName] = { category, shopKey }
		end
	end

	local function importToolList(storeName)
		local ok, list = retry(function()
			return DataStoreService:GetDataStore(storeName):GetAsync(userId)
		 end)
		if ok and type(list) == "table" then
			for _, toolName in ipairs(list) do
				local entry = byToolName[toolName]
				-- Rpg used to be free in StarterPack and Minigun is a game pass, so skip both
				if entry and entry[2] ~= "Rpg" and entry[2] ~= "Minigun" then
					addUnique(data[entry[1]], entry[2])
				end
			end
		end
	end
	importToolList("PlayerTools") -- old PlayerAdded script
	importToolList("ToolStore") -- old RoundScript

	-- old Trails script
	local ok, trails = retry(function()
		return DataStoreService:GetDataStore("PlayerTrails"):GetAsync("PlayerTrails_" .. userId)
	end)
	if ok and type(trails) == "table" then
		for _, trailName in ipairs(trails.ownedTrails or {}) do
			addUnique(data.Trails, trailName)
		end
		data.EquippedTrail = data.EquippedTrail or trails.equippedTrail
	end

	data.Migrated = true
end

local function save(player)
	local data = profiles[player]
	if not data or loadFailed[player] then
		return false
	end
	if isStudio then
		studioMemory[player.UserId] = table.clone(data)
		return true
	end
	if not store then
		return false
	end
	return (retry(function()
		store:UpdateAsync(key(player), function()
			return data
		end)
	end))
end

local function giveTool(player, category, shopKey)
	local toolName = ShopData.Items[category] and ShopData.Items[category][shopKey]
	local template = toolName and TemplateFolders[category]:FindFirstChild(toolName)
	if not template then
		return
	end

	-- StarterGear = player keeps it every respawn
	local starterGear = player:FindFirstChild("StarterGear")
	if starterGear and not starterGear:FindFirstChild(toolName) then
		template:Clone().Parent = starterGear
	end

	-- Backpack = player gets it right now (only matters if they already spawned)
	local character = player.Character
	local backpack = player:FindFirstChildOfClass("Backpack")
	if character and backpack and not backpack:FindFirstChild(toolName) and not character:FindFirstChild(toolName) then
		template:Clone().Parent = backpack
	end
end

local function giveEverything(player)
	local data = profiles[player]
	if not data then
		return
	end
	for category in pairs(TemplateFolders) do
		for _, shopKey in ipairs(data[category]) do
			giveTool(player, category, shopKey)
		end
		for shopKey in pairs(sessionOwned[player] and sessionOwned[player][category] or {}) do
			giveTool(player, category, shopKey)
		end
	end
end

local function grantMinigunPass(player)
	sessionOwned[player] = sessionOwned[player] or {}
	sessionOwned[player].Weapons = sessionOwned[player].Weapons or {}
	sessionOwned[player].Weapons.Minigun = true
	giveTool(player, "Weapons", "Minigun")
end

local function onPlayerAdded(player)
	local data
	if isStudio then
		data = studioMemory[player.UserId] and table.clone(studioMemory[player.UserId]) or newData()
	elseif store then
		local ok, result = retry(function()
			return store:GetAsync(key(player))
		end)
		if not ok then
			loadFailed[player] = true
			warn("[ShopData] Could not load data for", player.Name, "- purchases will not be saved this session")
		end
		data = (ok and type(result) == "table") and result or newData()
	else
		loadFailed[player] = true
		data = newData()
	end

	-- make sure every field exists (old saves only had some of them)
	data.Weapons = data.Weapons or {}
	data.Abilitiess = data.Abilitiess or {}
	data.Trails = data.Trails or {}
	data.Cash = nil -- cash lives in CashScript, this copy was never used

	if not isStudio and not loadFailed[player] and not data.Migrated then
		migrateLegacy(player, data)
	end

	if not player.Parent then
		return -- left while loading
	end
	profiles[player] = data

	local ok, ownsPass = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, MINIGUN_GAMEPASS_ID)
	if ok and ownsPass then
		grantMinigunPass(player)
	end

	giveEverything(player)
	loadedEvent:Fire(player, data)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	save(player)
	profiles[player] = nil
	loadFailed[player] = nil
	sessionOwned[player] = nil
	busy[player] = nil
end)

game:BindToClose(function()
	local pending = 0
	for _, player in ipairs(Players:GetPlayers()) do
		pending += 1
		task.spawn(function()
			save(player)
			pending -= 1
		end)
	end
	local start = os.clock()
	while pending > 0 and os.clock() - start < 25 do
		task.wait(0.1)
	end
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if purchased and passId == MINIGUN_GAMEPASS_ID then
		grantMinigunPass(player)
	end
end)

---------------------------------------------------------------------
-- Public API
---------------------------------------------------------------------
ShopData.MINIGUN_GAMEPASS_ID = MINIGUN_GAMEPASS_ID

function ShopData.Get(player)
	return profiles[player]
end

function ShopData.Owns(player, category, shopKey)
	local data = profiles[player]
	if not data then
		return false
	end
	if sessionOwned[player] and sessionOwned[player][category] and sessionOwned[player][category][shopKey] then
		return true
	end
	return table.find(data[category], shopKey) ~= nil
end

-- Takes Cash and gives the item. Returns true, or false + reason.
function ShopData.TryPurchase(player, category, shopKey, price)
	local data = profiles[player]
	if not data then
		return false, "Data still loading"
	end
	if busy[player] then
		return false, "Busy"
	end
	if ShopData.Owns(player, category, shopKey) then
		return false, "Already owned"
	end

	local leaderstats = player:FindFirstChild("leaderstats")
	local cash = leaderstats and leaderstats:FindFirstChild("Cash")
	if not cash or cash.Value < price then
		return false, "Not enough Cash"
	end

	busy[player] = true
	cash.Value -= price
	table.insert(data[category], shopKey)
	if TemplateFolders[category] then
		giveTool(player, category, shopKey)
	end
	busy[player] = nil

	task.spawn(save, player)
	return true
end

function ShopData.SetEquippedTrail(player, trailName)
	local data = profiles[player]
	if data then
		data.EquippedTrail = trailName
	end
end

function ShopData.Save(player)
	return save(player)
end

return ShopData
