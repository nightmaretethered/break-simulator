-- Abilities Shop: buy abilities with Cash. Ownership/saving is handled by ServerScriptService.ShopData
local SoundService = game:GetService("SoundService")
local ServerScriptService = game:GetService("ServerScriptService")

local ShopData = require(ServerScriptService:WaitForChild("ShopData"))

local AbilitiesPrices = {
	SpeedCoil = 500,
	JumpCoil = 500,
	ThunderStorm = 2000,
	MeteorShower = 3000,
}

local shop = script.Parent
local Prompts = {
	SpeedCoil = shop.SpeedCoil.Handle:WaitForChild("ProximityPrompt"),
	JumpCoil = shop.JumpCoil.Handle:WaitForChild("ProximityPrompt"),
	-- ThunderStorm = shop.ThunderStorm.Thunder:WaitForChild("ProximityPrompt"),
	-- MeteorShower = shop.MeteorShower.Meteor:WaitForChild("ProximityPrompt"),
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

for abilityName, prompt in pairs(Prompts) do
	prompt.Triggered:Connect(function(player)
		local ok, reason = ShopData.TryPurchase(player, "Abilitiess", abilityName, AbilitiesPrices[abilityName])
		if ok then
			playBuySound(player)
		else
			warn(player.Name .. " could not buy " .. abilityName .. ": " .. tostring(reason))
		end
	end)
end
