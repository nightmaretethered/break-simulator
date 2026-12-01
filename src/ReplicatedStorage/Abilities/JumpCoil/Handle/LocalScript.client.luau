-- Coil: changes JumpHeight while equipped.
local StarterPlayer = game:GetService("StarterPlayer")
local tool = script.Parent.Parent
local BOOSTED = 30
local humanoid

tool.Equipped:Connect(function()
	humanoid = tool.Parent and tool.Parent:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.JumpHeight = BOOSTED
	end
end)

tool.Unequipped:Connect(function()
	if humanoid and humanoid.Parent then
		humanoid.JumpHeight = StarterPlayer.CharacterJumpHeight
	end
	humanoid = nil
end)
