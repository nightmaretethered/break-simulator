-- ServerScriptService/resetPlayerData.lua
local DataStoreService = game:GetService("DataStoreService")

local CashStore = DataStoreService:GetDataStore("CashStore")
local ToolStore = DataStoreService:GetDataStore("ToolStore")

-- CHANGE THIS to the player you want to reset:
local TARGET_USER_ID = 1758301407
local CombinedKey       = tostring(TARGET_USER_ID) .. "_Cash"

local function resetAllData()
	local ok, err = pcall(function()
		-- 1) Remove simple cash
		CashStore:RemoveAsync(TARGET_USER_ID)

		-- 2) Remove combined cash+weapons
		CashStore:RemoveAsync(CombinedKey)

		-- 3) Remove standalone tool list
		ToolStore:RemoveAsync(TARGET_USER_ID)
	end)

	if ok then
		warn("✅ Reset all cash & weapons for", TARGET_USER_ID)
	else
		warn("❌ Reset failed:", err)
	end
end

resetAllData()

for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
	local cash = player:FindFirstChild("leaderstats") 
		and player.leaderstats:FindFirstChild("Cash")
	if cash then
		cash.Value = 0
	end
	-- also clear their weapons in-game if you like:
	for _, tool in ipairs(player.Backpack:GetChildren()) do
		if tool:IsA("Tool") then tool:Destroy() end
	end
end
