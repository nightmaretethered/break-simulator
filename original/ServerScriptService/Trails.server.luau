local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")

local TrailRequest = ReplicatedStorage:WaitForChild("TrailRequest")
local TrailsStore = DataStoreService:GetDataStore("PlayerTrails")

-- Trail prices for purchasing
local TrailPrices = {
	Red = 100,
	Black = 150,
	Pink = 200,
	Purple = 250,
	Green = 300,
	Yellow = 350
}

local playerData = {} -- Stores player data in memory
local playerCooldowns = {} -- Prevents request spam

local function getPlayerKey(player)
	return "PlayerTrails_" .. player.UserId
end

local function loadPlayerData(player)
	local key = getPlayerKey(player)
	local success, data = pcall(function()
		return TrailsStore:GetAsync(key)
	end)

	if success and data then
		return data
	else
		-- Default data for new players
		return {
			ownedTrails = {}, -- List of owned trail names
			equippedTrail = nil,
			currency = 1000 -- Starting currency for testing
		}
	end
end

local function savePlayerData(player)
	local key = getPlayerKey(player)
	local data = playerData[player]
	if data then
		pcall(function()
			TrailsStore:SetAsync(key, data)
		end)
	end
end

-- Send data to client
local function sendToClient(player, action, data)
	TrailRequest:FireClient(player, action, data)
end

-- Handle player joining
Players.PlayerAdded:Connect(function(player)
	-- Load player data
	local data = loadPlayerData(player)
	playerData[player] = data
	playerCooldowns[player] = 0

	-- Send initial data to client immediately
	sendToClient(player, "OwnedTrails", data.ownedTrails)
	sendToClient(player, "EquippedTrail", data.equippedTrail)
	sendToClient(player, "Currency", data.currency)
end)

-- Handle player leaving
Players.PlayerRemoving:Connect(function(player)
	savePlayerData(player)
	playerData[player] = nil
	playerCooldowns[player] = nil
end)

-- Handle trail requests with cooldown
TrailRequest.OnServerEvent:Connect(function(player, action, trailName)
	local data = playerData[player]
	if not data then return end

	-- Cooldown check to prevent spam
	local currentTime = tick()
	if playerCooldowns[player] and (currentTime - playerCooldowns[player]) < 0.3 then
		return
	end
	playerCooldowns[player] = currentTime

	if action == "BuyTrail" then
		-- Validate trail name
		if not TrailPrices[trailName] then
			sendToClient(player, "Error", "Invalid trail: " .. tostring(trailName))
			return
		end

		-- Check if player already owns the trail
		if table.find(data.ownedTrails, trailName) then
			sendToClient(player, "Error", "You already own the " .. trailName .. " trail!")
			return
		end

		-- Check if player has enough currency
		local price = TrailPrices[trailName]
		if data.currency < price then
			sendToClient(player, "Error", "Not enough currency! Need " .. price .. ", have " .. data.currency)
			return
		end

		-- Purchase the trail
		data.currency = data.currency - price
		table.insert(data.ownedTrails, trailName)
		data.equippedTrail = trailName -- Auto-equip purchased trail

		-- Save and notify client
		savePlayerData(player)
		sendToClient(player, "TrailBought", trailName)
		sendToClient(player, "OwnedTrails", data.ownedTrails)
		sendToClient(player, "EquippedTrail", data.equippedTrail)
		sendToClient(player, "Currency", data.currency)

	elseif action == "EquipTrail" then
		-- Check if player owns the trail
		if table.find(data.ownedTrails, trailName) then
			data.equippedTrail = trailName
			savePlayerData(player)
			sendToClient(player, "EquippedTrail", trailName)
		else
			sendToClient(player, "Error", "You don't own the " .. trailName .. " trail!")
		end

	elseif action == "GetData" then
		-- Send all current data to client
		sendToClient(player, "OwnedTrails", data.ownedTrails)
		sendToClient(player, "EquippedTrail", data.equippedTrail)
		sendToClient(player, "Currency", data.currency)
	end
end)

-- Handle existing players when script loads
for _, player in ipairs(Players:GetPlayers()) do
	local data = loadPlayerData(player)
	playerData[player] = data
	playerCooldowns[player] = 0
	sendToClient(player, "OwnedTrails", data.ownedTrails)
	sendToClient(player, "EquippedTrail", data.equippedTrail)
	sendToClient(player, "Currency", data.currency)
end

-- Handle server shutdown
game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		savePlayerData(player)
	end
end)