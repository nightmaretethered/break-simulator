-- Colours the trail shop pads for THIS player: grey = not owned, green = owned, red = equipped.
-- The server sets the "OwnedTrails" / "EquippedTrail" attributes on the player.
local Players = game:GetService("Players")
local player = Players.LocalPlayer

local shop = workspace:WaitForChild("TrailsShop")
local TRAILS = { "Red", "Black", "Pink", "Purple", "Green", "Yellow" }

local pads = {}
for _, name in ipairs(TRAILS) do
	local model = shop:WaitForChild(name, 10)
	local pad = model and model:WaitForChild("Select", 10)
	if pad then
		pads[name] = pad
		local gui = pad:FindFirstChild("SurfaceGui")
		if gui then gui:Destroy() end
	end
end

local OWNED = BrickColor.new("Lime green")
local EQUIPPED = BrickColor.new("Bright red")
local LOCKED = BrickColor.new("Medium stone grey")

local function refresh()
	local owned = {}
	for name in string.gmatch(player:GetAttribute("OwnedTrails") or "", "[^,]+") do
		owned[name] = true
	end
	local equipped = player:GetAttribute("EquippedTrail")
	for name, pad in pairs(pads) do
		if name == equipped then
			pad.BrickColor = EQUIPPED
		elseif owned[name] then
			pad.BrickColor = OWNED
		else
			pad.BrickColor = LOCKED
		end
	end
end

player:GetAttributeChangedSignal("OwnedTrails"):Connect(refresh)
player:GetAttributeChangedSignal("EquippedTrail"):Connect(refresh)
refresh()
