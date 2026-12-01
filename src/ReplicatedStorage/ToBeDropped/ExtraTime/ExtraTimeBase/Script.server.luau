-- Extra Time pickup: +25 seconds on the round. (Spinning is done by StarterPlayerScripts.ItemSpinner.)
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local EXTRA_SECONDS = 25

local part = script.Parent
local item = part.Parent
local TimeSound = SoundService:WaitForChild("ExtraTime")
local RoundTime = ReplicatedStorage:WaitForChild("RoundTime")
local collected = false

part.Touched:Connect(function(hit)
	if collected or not ReplicatedStorage:GetAttribute("RoundActive") then return end
	local character = hit:FindFirstAncestorOfClass("Model")
	if not (character and Players:GetPlayerFromCharacter(character)) then return end

	collected = true
	RoundTime.Value += EXTRA_SECONDS

	local hrp = character:FindFirstChild("HumanoidRootPart")
	if hrp then
		local s = TimeSound:Clone()
		s.Parent = hrp
		s:Play()
		Debris:AddItem(s, math.max(s.TimeLength, 1) + 0.5)
	end
	item:Destroy()
end)
