local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")

local AbilitiesDataStore = DataStoreService:GetDataStore("PlayerCashStoreV2")  -- renamed here

local AbilitiesPrices = {
	SpeedCoil = 500,
	JumpCoil = 500,
	ThunderStorm = 2000,
	MeteorShower = 3000
}

local AbilitiesStorage = {
	SpeedCoil = ReplicatedStorage.Abilities:WaitForChild("SpeedCoil"),
	JumpCoil = ReplicatedStorage.Abilities:WaitForChild("JumpCoil"),
	ThunderStorm = ReplicatedStorage.Abilities:WaitForChild("ThunderStorm"),
	MeteorShower = ReplicatedStorage.Abilities:WaitForChild("MeteorShower"),
	MissileShower = ReplicatedStorage.Abilities:WaitForChild("MissileShower")
}

local Prompts = {
	SpeedCoil = script.Parent.SpeedCoil.Handle:WaitForChild("ProximityPrompt"),
	JumpCoil = script.Parent.JumpCoil.Handle:WaitForChild("ProximityPrompt"),
	--ThunderStorm = script.Parent.ThunderStorm.Thunder:WaitForChild("ProximityPrompt"),
	--MeteorShower = script.Parent.MeteorShower.Meteor:WaitForChild("ProximityPrompt")
}

-- Local in-memory player data
local PlayerAbilitiesData = {}

-- Helper: Load data
local function loadData(userId)
	local success, data = pcall(function()
		return AbilitiesDataStore:GetAsync(userId .. "_Cash")
	end)
	if success and data then
		return data
	end
	return { Cash = 0, Abilitiess = {} }
end

-- Helper: Save data
local function saveData(userId, data)
	pcall(function()
		AbilitiesDataStore:SetAsync(userId .. "_Cash", data)
	end)
end

-- Helper: Check if player owns a Abilities
local function alreadyOwnsAbilities(ownedAbilitiess, AbilitiesName)
	return table.find(ownedAbilitiess, AbilitiesName) ~= nil
end

-- Give player their owned Abilitiess
local function giveOwnedAbilitiess(player, AbilitiesList)
	for _, AbilitiesName in ipairs(AbilitiesList) do
		local AbilitiesTemplate = AbilitiesStorage[AbilitiesName]
		if AbilitiesTemplate then
			local backpack = player:FindFirstChild("Backpack")
			local starterGear = player:FindFirstChild("StarterGear")

			-- Don't give if already in Backpack
			if not backpack:FindFirstChild(AbilitiesTemplate.Name) then
				local clone = AbilitiesTemplate:Clone()
				clone.Parent = backpack
			end

			-- Don't give if already in StarterGear
			if not starterGear:FindFirstChild(AbilitiesTemplate.Name) then
				local starterClone = AbilitiesTemplate:Clone()
				starterClone.Parent = starterGear
			end
		end
	end
end


-- Setup leaderstats and give Abilitiess
Players.PlayerAdded:Connect(function(player)
	local data = loadData(player.UserId)
	PlayerAbilitiesData[player.UserId] = data
	local AbilitiesList = PlayerAbilitiesData[player.UserId] and PlayerAbilitiesData[player.UserId].Abilitiess or {}
	giveOwnedAbilitiess(player, AbilitiesList)
	player.CharacterAdded:Connect(function()
		giveOwnedAbilitiess(player, AbilitiesList)
	end)
end)

-- Handle Abilities purchase
local function handlePurchase(player, AbilitiesName)
	local userId = player.UserId
	local data = PlayerAbilitiesData[userId]
	local price = AbilitiesPrices[AbilitiesName]

	local cashStat = player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Cash")
	if not price or not cashStat then return end

	if alreadyOwnsAbilities(data.Abilitiess, AbilitiesName) then
		warn(player.Name .. " already owns " .. AbilitiesName)
		return
	end

	if cashStat.Value >= price then
		cashStat.Value -= price
		data.Cash = cashStat.Value
		table.insert(data.Abilitiess, AbilitiesName)

		PlayerAbilitiesData[userId] = data
		saveData(userId, data)

		-- Give tool now and persist on death
		local tool = AbilitiesStorage[AbilitiesName]:Clone()
		tool.Parent = player:FindFirstChild("Backpack")
		local starterTool = AbilitiesStorage[AbilitiesName]:Clone()
		starterTool.Parent = player:FindFirstChild("StarterGear")

		-- Play "Tycoon Collect" sound from the tool's PrimaryPart
		local sound = tool:FindFirstChild("Tycoon Collect", true)
		if sound and tool.PrimaryPart then
			sound.Parent = tool.PrimaryPart
			sound:Play()
		end
	else
		warn(player.Name .. " doesn't have enough Cash to buy " .. AbilitiesName)
	end
end

-- Connect prompts
for AbilitiesName, prompt in pairs(Prompts) do
	prompt.Triggered:Connect(function(player)
		handlePurchase(player, AbilitiesName)
	end)
end

local MarketplaceService = game:GetService("MarketplaceService")

local MISSILE_GAMEPASS_ID = 12345678 -- Replace this with your actual Gamepass ID

--[[local MissilePrompt = script.Parent.MissileShower.Missile:WaitForChild("ProximityPrompt")
MissilePrompt.Triggered:Connect(function(player)
	local success, ownsPass = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, MISSILE_GAMEPASS_ID)
	end)

	if success and ownsPass then
		-- Give MissileShower tool
		local tool = AbilitiesStorage["MissileShower"]:Clone()
		tool.Parent = player:FindFirstChild("Backpack")

		local starterTool = AbilitiesStorage["MissileShower"]:Clone()
		starterTool.Parent = player:FindFirstChild("StarterGear")
	else
		-- Prompt to purchase gamepass
		MarketplaceService:PromptGamePassPurchase(player, MISSILE_GAMEPASS_ID)
	end
end)]]

