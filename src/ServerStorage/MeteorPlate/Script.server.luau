-- Meteor shower: drops meteors from this plate. Spawned by ServerScriptService.Abilities.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local MeteorTemplate = ReplicatedStorage:WaitForChild("Meteor")
local Sheet = script.Parent
local owner = Players:FindFirstChild(Sheet.PlayerName.Value)

local METEOR_COUNT = 10
local SPAWN_INTERVAL = 0.5
local EXPLOSION_RADIUS = 30
local FORCE = 8000
local CASH_PER_PART = 1
local DEBRIS_LIFETIME = 20 -- broken parts are cleaned up after this many seconds
local ItemsFolder = workspace:FindFirstChild("ItemsToBeUsed")

local params = OverlapParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function addCash(amount)
	local stats = owner and owner.Parent and owner:FindFirstChild("leaderstats")
	local cash = stats and stats:FindFirstChild("Cash")
	if cash then cash.Value += amount end
end

local function onMeteorImpact(meteor)
	local center = meteor:GetPivot().Position

	local explosion = Instance.new("Explosion")
	explosion.Position = center
	explosion.BlastRadius = 0
	explosion.BlastPressure = 0
	explosion.DestroyJointRadiusPercent = 0
	explosion.Parent = workspace

	params.FilterDescendantsInstances = { meteor, Sheet, ItemsFolder }
	local earned = 0
	for _, part in ipairs(workspace:GetPartBoundsInRadius(center, EXPLOSION_RADIUS, params)) do
		if part:IsA("Terrain") or part.Name == "Baseplate" then continue end
		local model = part:FindFirstAncestorWhichIsA("Model")
		if model and (model:FindFirstChildOfClass("Humanoid") or model:GetAttribute("IsMeteor")) then continue end

		if part.Anchored and not part:GetAttribute("Rewarded") then
			part:SetAttribute("Rewarded", true)
			part.Anchored = false
			earned += CASH_PER_PART
			Debris:AddItem(part, DEBRIS_LIFETIME)
		end
		if not part.Anchored then
			local offset = part.Position - center
			local dir = offset.Magnitude > 0.001 and offset.Unit or Vector3.yAxis
			part:ApplyImpulse(dir * FORCE * part:GetMass())
		end
	end
	addCash(earned)

	Debris:AddItem(meteor, 3)
end

for _ = 1, METEOR_COUNT do
	task.wait(SPAWN_INTERVAL)
	local meteor = MeteorTemplate:Clone()
	if not meteor.PrimaryPart then
		warn("Meteor is missing a PrimaryPart!")
		meteor:Destroy()
		break
	end
	meteor:SetAttribute("IsMeteor", true)

	local size, pos = Sheet.Size, Sheet.Position
	local x = pos.X + (math.random() - 0.5) * size.X
	local z = pos.Z + (math.random() - 0.5) * size.Z
	meteor:PivotTo(CFrame.new(x, pos.Y - 20, z))
	meteor.PrimaryPart.Anchored = false
	meteor.Parent = workspace
	Debris:AddItem(meteor, 15) -- in case it never hits anything

	local mass = meteor.PrimaryPart.AssemblyMass
	meteor.PrimaryPart:ApplyImpulse(Vector3.new(math.random(-50, 50) * 100 * mass, -mass * 1000, math.random(-50, 50) * 100 * mass))

	local exploded = false
	meteor.PrimaryPart.Touched:Connect(function(hit)
		if exploded or hit.Name == "Baseplate" then return end
		local hitModel = hit:FindFirstAncestorWhichIsA("Model")
		if hitModel and hitModel:GetAttribute("IsMeteor") then return end
		exploded = true
		onMeteorImpact(meteor)
	end)
end

task.wait(5)
Sheet:Destroy()
