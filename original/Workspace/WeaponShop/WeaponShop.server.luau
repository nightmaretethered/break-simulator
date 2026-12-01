local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")

local WeaponDataStore = DataStoreService:GetDataStore("PlayerCashStoreV2")

local MinigunProductId = 1476916573 -- 🔁 Replace this with your real Developer Product ID

local WeaponPrices = {
	Crucible = 500,
	Rpg = 2000,
	ThorHammer = 5000,
	TimeBomb = 3000
}

local WeaponStorage = {
	Crucible = ReplicatedStorage.Tools:WaitForChild("Crucible"),
	Rpg = ReplicatedStorage.Tools:WaitForChild("Rpg"),
	ThorHammer = ReplicatedStorage.Tools:WaitForChild("Thor Hammer"),
	TimeBomb = ReplicatedStorage.Tools:WaitForChild("TimeBomb"),
	Minigun = ReplicatedStorage.Tools:WaitForChild("Minigun")
}

local Prompts = {
	Crucible = script.Parent.Crucible.Crucible.Handle:WaitForChild("ProximityPrompt"),
	Rpg = script.Parent.Rpg.rpg.Handle:WaitForChild("ProximityPrompt"),
	ThorHammer = script.Parent.ThorHammer.Handle:WaitForChild("ProximityPrompt"),
	TimeBomb = script.Parent.TimeBomb.Handle:WaitForChild("ProximityPrompt"),
	Minigun = script.Parent.Minigun.Handle:WaitForChild("ProximityPrompt") -- ✅ Add Minigun prompt
}

local PlayerWeaponData = {}

local function loadData(userId)
	local success, data = pcall(function()
		return WeaponDataStore:GetAsync(userId .. "_Cash")
	end)
	if success and data then
		return data
	end
	return { Cash = 0, Weapons = {} }
end

local function saveData(userId, data)
	pcall(function()
		WeaponDataStore:SetAsync(userId .. "_Cash", data)
	end)
end

local function alreadyOwnsWeapon(ownedWeapons, weaponName)
	return table.find(ownedWeapons, weaponName) ~= nil
end

local function giveOwnedWeapons(player, weaponList)
	for _, weaponName in ipairs(weaponList) do
		local weaponTemplate = WeaponStorage[weaponName]
		if weaponTemplate then
			local backpack = player:FindFirstChild("Backpack")
			local starterGear = player:FindFirstChild("StarterGear")
			if not backpack:FindFirstChild(weaponTemplate.Name) then
				weaponTemplate:Clone().Parent = backpack
			end
			if not starterGear:FindFirstChild(weaponTemplate.Name) then
				weaponTemplate:Clone().Parent = starterGear
			end
		end
	end
end

Players.PlayerAdded:Connect(function(player)
	local data = loadData(player.UserId)
	PlayerWeaponData[player.UserId] = data
	local weaponList = data.Weapons or {}
	giveOwnedWeapons(player, weaponList)

	player.CharacterAdded:Connect(function()
		giveOwnedWeapons(player, weaponList)
	end)
end)

local function handlePurchase(player, weaponName)
	local userId = player.UserId
	local data = PlayerWeaponData[userId]
	local price = WeaponPrices[weaponName]
	local cashStat = player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Cash")
	if not price or not cashStat then return end
	if alreadyOwnsWeapon(data.Weapons, weaponName) then
		warn(player.Name .. " already owns " .. weaponName)
		return
	end
	if cashStat.Value >= price then
		cashStat.Value -= price
		data.Cash = cashStat.Value
		table.insert(data.Weapons, weaponName)
		PlayerWeaponData[userId] = data
		saveData(userId, data)
		-- Give tool now and persist on death
		local tool = WeaponStorage[weaponName]:Clone()
		tool.Parent = player:FindFirstChild("Backpack")
		local starterTool = WeaponStorage[weaponName]:Clone()
		starterTool.Parent = player:FindFirstChild("StarterGear")
		-- Play "Tycoon Collect" sound from the tool's PrimaryPart
		local sound = tool:FindFirstChild("Tycoon Collect", true)
		if sound and tool.PrimaryPart then
			sound.Parent = tool.PrimaryPart
			sound:Play()
		end
	else
		warn(player.Name .. " doesn't have enough Cash to buy " .. weaponName)
	end
end

-- Handle Minigun product purchase result
MarketplaceService.ProcessReceipt = function(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then return Enum.ProductPurchaseDecision.NotProcessedYet end

	if receiptInfo.ProductId == MinigunProductId then
		local data = PlayerWeaponData[receiptInfo.PlayerId]
		if not alreadyOwnsWeapon(data.Weapons, "Minigun") then
			table.insert(data.Weapons, "Minigun")
			saveData(receiptInfo.PlayerId, data)
			if player:FindFirstChild("Backpack") then
				WeaponStorage.Minigun:Clone().Parent = player.Backpack
			end
			if player:FindFirstChild("StarterGear") then
				WeaponStorage.Minigun:Clone().Parent = player.StarterGear
			end
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- Connect prompts
for weaponName, prompt in pairs(Prompts) do
	prompt.Triggered:Connect(function(player)
		if weaponName == "Minigun" then
			-- Trigger Developer Product
			MarketplaceService:PromptProductPurchase(player, MinigunProductId)
		else
			handlePurchase(player, weaponName)
		end
	end)
end

