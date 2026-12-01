local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MeteorTemplate = ReplicatedStorage:WaitForChild("Meteor")
local Sheet = script.Parent

-- Explosion logic when meteor hits ground
local function onMeteorImpact(meteor)
	local explosionPosition = meteor.PrimaryPart.Position
	local explosionRadius = 30  -- Adjust radius
	local forceMagnitude = 8000  -- Explosion force

	-- Visual explosion effect
	local explosion = Instance.new("Explosion")
	explosion.Position = explosionPosition
	explosion.BlastRadius = 0
	explosion.BlastPressure = 0
	explosion.Parent = workspace

	-- Fling nearby parts
	for _, part in pairs(workspace:GetDescendants()) do
		if part:IsA("BasePart") and not part.Anchored and (part.Position - explosionPosition).Magnitude <= explosionRadius then
			local direction = (part.Position - explosionPosition).Unit
			local impulse = direction * forceMagnitude
			part:ApplyImpulse(impulse * part:GetMass())
		end
	end
	task.wait(5)
	meteor:Destroy()
end

-- Create 10 meteors
for i = 1, 30 do
	task.wait(0.5)
	local ClonedMeteor = MeteorTemplate:Clone()
	ClonedMeteor.Parent = workspace

	if not ClonedMeteor.PrimaryPart then
		warn("Meteor is missing a PrimaryPart!")
		continue
	end

	ClonedMeteor.PrimaryPart.Anchored = false

	local sheetSize = Sheet.Size
	local sheetPosition = Sheet.Position

	local randomX = sheetPosition.X + math.random() * sheetSize.X - sheetSize.X / 2
	local randomY = sheetPosition.Y - 20
	local randomZ = sheetPosition.Z + math.random() * sheetSize.Z - sheetSize.Z / 2

	ClonedMeteor:SetPrimaryPartCFrame(CFrame.new(randomX, randomY, randomZ))

	local mass = ClonedMeteor.PrimaryPart:GetMass()
	local impulse = Vector3.new(math.random(-50,50)*100 *mass, -mass * 1000, math.random(-50,50)*100*mass)
	ClonedMeteor.PrimaryPart:ApplyImpulse(impulse)

	-- Setup Touched event to explode on impact (once only)
	local exploded = false
	ClonedMeteor.PrimaryPart.Touched:Connect(function(hit)
		if not exploded and hit:IsDescendantOf(workspace) and hit.Name ~= "Baseplate" then
			exploded = true
			onMeteorImpact(ClonedMeteor)
		end
	end)
end
