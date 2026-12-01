-- Coil: changes WalkSpeed while equipped.
local StarterPlayer = game:GetService("StarterPlayer")
local tool = script.Parent.Parent
local BOOSTED = 30
local humanoid

tool.Equipped:Connect(function()
	humanoid = tool.Parent and tool.Parent:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = BOOSTED
	end
end)

tool.Unequipped:Connect(function()
	if humanoid and humanoid.Parent then
		humanoid.WalkSpeed = StarterPlayer.CharacterWalkSpeed
	end
	humanoid = nil
end)
