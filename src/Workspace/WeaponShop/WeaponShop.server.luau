-- Weapon Shop: buy weapons with Cash. Ownership/saving is handled by ServerScriptService.ShopData
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local SoundService = game:GetService("SoundService")
local ServerScriptService = game:GetService("ServerScriptService")

local ShopData = require(ServerScriptService:WaitForChild("ShopData"))

local WeaponPrices = {
	Crucible = 500,
	Rpg = 2000,
	ThorHammer = 5000,
	TimeBomb = 3000,
}

local shop = script.Parent
local Prompts = {
	Crucible = shop.Crucible.Crucible.Handle:WaitForChild("ProximityPrompt"),
	Rpg = shop.Rpg.rpg.Handle:WaitForChild("ProximityPrompt"),
	ThorHammer = shop.ThorHammer.Handle:WaitForChild("ProximityPrompt"),
	TimeBomb = shop.TimeBomb.Handle:WaitForChild("ProximityPrompt"),
	Minigun = shop.Minigun.Handle:WaitForChild("ProximityPrompt"),
}

local BuySound = SoundService:FindFirstChild("Tycoon Collect")

local function playBuySound(player)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if BuySound and hrp then
		local s = BuySound:Clone()
		s.Parent = hrp
		s:Play()
		s.Ended:Once(function() s:Destroy() end)
	end
end

for weaponName, prompt in pairs(Prompts) do
	prompt.Triggered:Connect(function(player)
		if weaponName == "Minigun" then
			-- Minigun is a Game Pass (ShopData gives it when the purchase finishes)
			if ShopData.Owns(player, "Weapons", "Minigun") then
				return
			end
			MarketplaceService:PromptGamePassPurchase(player, ShopData.MINIGUN_GAMEPASS_ID)
			return
		end

		local ok, reason = ShopData.TryPurchase(player, "Weapons", weaponName, WeaponPrices[weaponName])
		if ok then
			playBuySound(player)
		else
			warn(player.Name .. " could not buy " .. weaponName .. ": " .. tostring(reason))
		end
	end)
end
