-- Trails (server): buy/equip by touching the Select pads in Workspace.TrailsShop.
-- Paid with leaderstats Cash. Ownership is saved by ServerScriptService.ShopData.
-- Trails are made on the server so EVERY player can see them.
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local ShopData = require(ServerScriptService:WaitForChild("ShopData"))

local TrailPrices = {
	Red = 100,
	Black = 150,
	Pink = 200,
	Purple = 250,
	Green = 300,
	Yellow = 350,
}

local TrailColors = {
	Red = Color3.fromRGB(255, 0, 0),
	Black = Color3.fromRGB(0, 0, 0),
	Pink = Color3.fromRGB(255, 105, 180),
	Purple = Color3.fromRGB(128, 0, 128),
	Green = Color3.fromRGB(0, 255, 0),
	Yellow = Color3.fromRGB(255, 255, 0),
}

local TOUCH_COOLDOWN = 1
local lastTouch = {} -- [player] = os.clock()

-- Clients read these attributes to colour the pads (no RemoteEvent needed)
local function publish(player)
	local data = ShopData.Get(player)
	if not data then return end
	player:SetAttribute("OwnedTrails", table.concat(data.Trails, ","))
	player:SetAttribute("EquippedTrail", data.EquippedTrail)
end

local function applyTrail(player)
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	-- only remove things WE made (never touch Roblox's own attachments)
	for _, name in ipairs({ "ShopTrail", "TrailAttachment0", "TrailAttachment1" }) do
		local old = hrp:FindFirstChild(name)
		if old then old:Destroy() end
	end

	local data = ShopData.Get(player)
	local colorName = data and data.EquippedTrail
	if not colorName or not TrailColors[colorName] then return end

	local att0 = Instance.new("Attachment")
	att0.Name = "TrailAttachment0"
	att0.Position = Vector3.new(0, 0, -1)
	att0.Parent = hrp

	local att1 = Instance.new("Attachment")
	att1.Name = "TrailAttachment1"
	att1.Position = Vector3.new(0, 0, 1)
	att1.Parent = hrp

	local trail = Instance.new("Trail")
	trail.Name = "ShopTrail"
	trail.Attachment0 = att0
	trail.Attachment1 = att1
	trail.Color = ColorSequence.new(TrailColors[colorName])
	trail.Transparency = NumberSequence.new(0, 1)
	trail.Lifetime = 0.6
	trail.LightEmission = 0.7
	trail.FaceCamera = true
	trail.Parent = hrp
end

local function onPadTouched(trailName, hit)
	local character = hit:FindFirstAncestorOfClass("Model")
	local player = character and Players:GetPlayerFromCharacter(character)
	if not player then return end

	local now = os.clock()
	if lastTouch[player] and now - lastTouch[player] < TOUCH_COOLDOWN then return end
	lastTouch[player] = now

	local data = ShopData.Get(player)
	if not data then return end

	if ShopData.Owns(player, "Trails", trailName) then
		if data.EquippedTrail == trailName then return end
		ShopData.SetEquippedTrail(player, trailName)
	else
		local ok, reason = ShopData.TryPurchase(player, "Trails", trailName, TrailPrices[trailName])
		if not ok then
			warn(player.Name .. " could not buy " .. trailName .. " trail: " .. tostring(reason))
			return
		end
		ShopData.SetEquippedTrail(player, trailName) -- auto-equip what you just bought
	end

	publish(player)
	applyTrail(player)
end

local shop = workspace:WaitForChild("TrailsShop")
for trailName in pairs(TrailPrices) do
	local model = shop:FindFirstChild(trailName)
	local pad = model and model:FindFirstChild("Select")
	if pad then
		pad.Touched:Connect(function(hit)
			onPadTouched(trailName, hit)
		end)
	else
		warn("[Trails] Missing Select pad for " .. trailName)
	end
end

local function onPlayerAdded(player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("HumanoidRootPart", 10)
		applyTrail(player)
	end)
end

ShopData.ProfileLoaded:Connect(function(player)
	publish(player)
	applyTrail(player)
end)

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
	publish(player)
end

Players.PlayerRemoving:Connect(function(player)
	lastTouch[player] = nil
end)
