-- Damages players standing on this part. One cheap check per second instead of
-- Touched/TouchEnded, which fire constantly and made damage unreliable.
local Players = game:GetService("Players")

local DAMAGE = 2
local INTERVAL = 1
local part = script.Parent

local params = OverlapParams.new()
params.FilterType = Enum.RaycastFilterType.Include

while true do
	task.wait(INTERVAL)

	local characters = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			table.insert(characters, player.Character)
		end
	end
	if #characters == 0 then continue end

	params.FilterDescendantsInstances = characters
	-- the part's box, 1 stud taller on top so feet standing on it count
	local touching = workspace:GetPartBoundsInBox(part.CFrame, part.Size + Vector3.new(0, 2, 0), params)

	local damaged = {}
	for _, hit in ipairs(touching) do
		local character = hit:FindFirstAncestorOfClass("Model")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and not damaged[humanoid] and humanoid.Health > 0 then
			damaged[humanoid] = true
			humanoid:TakeDamage(DAMAGE)
		end
	end
end
