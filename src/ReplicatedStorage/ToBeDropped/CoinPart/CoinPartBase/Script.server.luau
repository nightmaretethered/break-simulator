-- Coin pickup: +10 Cash. (Spinning is done on each client by StarterPlayerScripts.ItemSpinner.)
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local part = script.Parent
local item = part.Parent
local CoinSound = SoundService:WaitForChild("Coin_collect")
local collected = false

part.Touched:Connect(function(hit)
	if collected then return end
	local character = hit:FindFirstAncestorOfClass("Model")
	local player = character and Players:GetPlayerFromCharacter(character)
	if not player then return end
	local stats = player:FindFirstChild("leaderstats")
	local cash = stats and stats:FindFirstChild("Cash")
	if not cash then return end

	collected = true
	cash.Value += 10

	local hrp = character:FindFirstChild("HumanoidRootPart")
	if hrp then
		local s = CoinSound:Clone()
		s.Parent = hrp
		s:Play()
		Debris:AddItem(s, math.max(s.TimeLength, 1) + 0.5)
	end
	item:Destroy()
end)
