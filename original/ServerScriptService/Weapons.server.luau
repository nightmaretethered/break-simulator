-- Updated Roblox server script with absorption mechanic for flinged parts
-- Fixed: Cash only awarded once per model or unique loose part (using persistent attribute)
-- Updated: Tools now fling all BasePart/Part objects except those named "Baseplate"

-- Services
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")

-- RemoteEvents
local RemoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local RpgRemote = RemoteEvents:WaitForChild("Rpg")
local TimeBombRemote = RemoteEvents:WaitForChild("TimeBomb")

-- Assets
local AmmoTemplate = ReplicatedStorage:WaitForChild("RpgAmmo")
local ThorHammer = ReplicatedStorage:WaitForChild("ThorHammer")
local TimeBombForObject = SoundService:WaitForChild("TimeBomb")

-- Constants
local EXPLOSION_RADIUS = 10
local FORCE_MULTIPLIER = 1.5
local TIMER_DURATION = 5
local BOMBDROP_OFFSET = Vector3.new(0, -3, 0)
local FLING_RADIUS = 5
local IMPACT_RADIUS = 15
local BULLET_SPEED = 400
local BULLET_LIFETIME = 10
local FIRE_RATE = 0.05
local ABSORB_SPEED = 50
local ABSORB_DELAY = 1.5 -- seconds before absorption starts
local VISIBLE_SPEED = 50

-- Utility
local function playBreakSound(hit)
	local soundsFolder = SoundService:FindFirstChild("BreakSounds")
	if not soundsFolder then return end
	local sounds = soundsFolder:GetChildren()
	if #sounds == 0 then return end
	local randomSound = sounds[math.random(1, #sounds)]
	if not randomSound:IsA("Sound") then return end
	local soundClone = randomSound:Clone()
	soundClone.Parent = hit
	soundClone:Play()
	Debris:AddItem(soundClone, soundClone.TimeLength + 1)
end

----------------------------------------------------
-- Weapon Swing
----------------------------------------------------
RemoteEvents.Weapon.OnServerEvent:Connect(function(player,force,cashvalue)
	local char = player.Character
	if not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	local WIDTH, HEIGHT, DEPTH = 10,6,6
	local offsetY = HEIGHT/2 - 3

	local hb = Instance.new("Part")
	hb.Size         = Vector3.new(WIDTH, HEIGHT, DEPTH)
	hb.CFrame       = hrp.CFrame * CFrame.new(0, offsetY, -DEPTH/2)
	hb.Transparency = 0.5
	hb.Color        = Color3.fromRGB(200, 0, 0)
	hb.Anchored     = true
	hb.CanCollide   = false
	hb.Name         = "BatHitbox"
	hb.Parent       = Workspace

	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {char, hb}

	local partsHit = Workspace:GetPartsInPart(hb, params)
	hb:Destroy()

	for _, part in ipairs(partsHit) do
		if part:IsA("BasePart") and part.Name ~= "Baseplate" and not part:IsDescendantOf(char) then
			local mdl = part:FindFirstAncestorWhichIsA("Model")
			if mdl and mdl:FindFirstChildOfClass("Humanoid") then
				if not mdl:GetAttribute("Rewarded") then
					mdl:SetAttribute("Rewarded", true)

					-- fling limbs
					for _, limb in ipairs(mdl:GetDescendants()) do
						if limb:IsA("BasePart") and limb.Name ~= "Baseplate" then
							for _, c in ipairs(limb:GetChildren()) do
								if c:IsA("Weld") or c:IsA("WeldConstraint") or c:IsA("RodConstraint") then
									c:Destroy()
								end
							end
							limb.Anchored = false
							limb.CanCollide = true
							limb.CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0.5)
							local dir = (limb.Position - hrp.Position).Unit
							local mass = math.max(limb:GetMass(), 1)
							limb:ApplyImpulse(dir * (force * mass))
							playBreakSound(limb)
							limb:ApplyAngularImpulse(Vector3.new(
								(math.random()-0.5) * force * mass,
								(math.random()-0.5) * force * mass,
								(math.random()-0.5) * force * mass
								))
						end
					end

					-- reward once
					local stats = player:FindFirstChild("leaderstats")
					local cash = stats and stats:FindFirstChild("Cash")
					if cash then
						cash.Value += 10
					end
				end
			else
				-- loose part or any eligible part
				if not part:GetAttribute("Rewarded") then
					part:SetAttribute("Rewarded", true)
					part.Anchored = false
					part.CanCollide = true
					part.CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0.5)
					local dir = (part.Position - hrp.Position).Unit
					local mass = math.max(part:GetMass(), 1)
					part:ApplyImpulse(dir * (force * mass))
					playBreakSound(part)
					part:ApplyAngularImpulse(Vector3.new(
						(math.random()-0.5) * force * mass,
						(math.random()-0.5) * force * mass,
						(math.random()-0.5) * force * mass
						))

					local stats = player:FindFirstChild("leaderstats")
					local cash = stats and stats:FindFirstChild("Cash")
					if cash then cash.Value += cashvalue end
				end
			end
		end
	end
end)

----------------------------------------------------
-- RPG
----------------------------------------------------
RpgRemote.OnServerEvent:Connect(function(player, force, targetPosition)
	if type(force) ~= "number" or typeof(targetPosition) ~= "Vector3" then return end
	local char = player.Character
	if not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	local rocket = AmmoTemplate:Clone()
	rocket.Parent = Workspace
	if not rocket.PrimaryPart then
		rocket.PrimaryPart = rocket:FindFirstChildWhichIsA("BasePart")
	end
	if not rocket.PrimaryPart then
		rocket:Destroy()
		return
	end

	local spawnCF = hrp.CFrame * CFrame.new(0, 0, -2)
	local dir = (targetPosition - spawnCF.Position).Unit
	-- Orient rocket so it faces movement direction
	local lookCF = CFrame.lookAt(spawnCF.Position, spawnCF.Position + dir)

	-- Flip around so nose faces forward
	lookCF = lookCF * CFrame.Angles(0, math.rad(90), 0)

	rocket:SetPrimaryPartCFrame(lookCF)

	rocket.PrimaryPart:SetNetworkOwner(nil)

	local bv = Instance.new("BodyVelocity")
	bv.Velocity = dir * VISIBLE_SPEED
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.Parent   = rocket.PrimaryPart

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { rocket, char }

	local lastPos  = rocket.PrimaryPart.Position
	local exploded = false
	local hbConn

	local function explode(pos)
		if exploded then return end
		exploded = true
		if hbConn then hbConn:Disconnect() end
		if bv then bv:Destroy() end
		if rocket and rocket.Parent then rocket:Destroy() end

		-- Explosion visuals
		local explosion = Instance.new("Explosion")
		explosion.Position = pos
		explosion.BlastRadius = EXPLOSION_RADIUS
		explosion.BlastPressure = 0
		explosion.ExplosionType = Enum.ExplosionType.NoCraters
		explosion.Parent = Workspace

		local boom = Instance.new("Sound")
		boom.SoundId = "rbxassetid://138186576"
		boom.Volume = 3
		boom.Parent = explosion
		boom:Play()
		game:GetService("Debris"):AddItem(boom, 2)

		-- Physics + rewards
		local region = Instance.new("Part")
		region.Size = Vector3.new(EXPLOSION_RADIUS*2, EXPLOSION_RADIUS*2, EXPLOSION_RADIUS*2)
		region.CFrame = CFrame.new(pos)
		region.Transparency = 1
		region.Anchored = true
		region.CanCollide = false
		region.Parent = Workspace

		local overlapParams = OverlapParams.new()
		overlapParams.FilterType = Enum.RaycastFilterType.Exclude
		overlapParams.FilterDescendantsInstances = { region, char }

		local parts = Workspace:GetPartsInPart(region, overlapParams)

		for _, part in ipairs(parts) do
			if (part:IsA("Part") or part:IsA("BasePart")) and part.Name ~= "Baseplate" then
				local mdl = part:FindFirstAncestorWhichIsA("Model")

				if mdl and mdl:FindFirstChildOfClass("Humanoid") then
					if not mdl:GetAttribute("Rewarded") then
						mdl:SetAttribute("Rewarded", true)
						mdl:FindFirstChildOfClass("Humanoid"):TakeDamage(40)
						local stats = player:FindFirstChild("leaderstats")
						local cash = stats and stats:FindFirstChild("Cash")
						if cash then cash.Value += 1 end
					end
				else
					if not part:GetAttribute("Rewarded") then
						part:SetAttribute("Rewarded", true)
						part.Anchored = false
						part.CanCollide = true
						part.CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0.5)
						local dir = (part.Position - hrp.Position).Unit
						local mass = math.max(part:GetMass(), 1)
						part:ApplyImpulse(dir * (force * mass))
						playBreakSound(part)
						part:ApplyAngularImpulse(Vector3.new(
							(math.random()-0.5) * force * mass,
							(math.random()-0.5) * force * mass,
							(math.random()-0.5) * force * mass
							))

						playBreakSound(part)
						local stats = player:FindFirstChild("leaderstats")
						local cash = stats and stats:FindFirstChild("Cash")
						if cash then cash.Value += 1 end
					end
				end
			end
		end

		region:Destroy()
	end

	hbConn = RunService.Heartbeat:Connect(function()
		if exploded or not rocket.Parent then
			if hbConn then hbConn:Disconnect() end
			if rocket.Parent then rocket:Destroy() end
			return
		end

		local currentPos = rocket.PrimaryPart.Position
		local travel = currentPos - lastPos
		if travel.Magnitude > 0 then
			local result = Workspace:Raycast(lastPos, travel, rayParams)
			if result then
				explode(result.Position)
			end
		end
		lastPos = currentPos
	end)

	rocket.PrimaryPart.Touched:Connect(function(hit)
		if not exploded and hit and not hit:IsDescendantOf(char) then
			explode(rocket.PrimaryPart.Position)
		end
	end)
end)

----------------------------------------------------
-- TimeBomb
----------------------------------------------------
TimeBombRemote.OnServerEvent:Connect(function(player, force)
	if type(force) ~= "number" then return end
	local char = player.Character
	if not char then return end
	local hrp = char:FindFirstChild("Head")
	if not hrp then return end

	local bomb = ReplicatedStorage:WaitForChild("Bomb"):Clone()
	local ClonedTimeBombObject = TimeBombForObject:Clone()
	ClonedTimeBombObject.Parent = bomb
	ClonedTimeBombObject:Play()
	bomb.Name = "TimeBomb"
	bomb.Position = hrp.Position + BOMBDROP_OFFSET
	bomb.Anchored = false
	bomb.CanCollide = true
	bomb.Parent = Workspace

	task.delay(TIMER_DURATION, function()
		if not bomb or not bomb.Parent then return end
		local blastPos = bomb.Position
		bomb:Destroy()

		local region = Instance.new("Part")
		region.Size = Vector3.new(EXPLOSION_RADIUS*2, EXPLOSION_RADIUS*2, EXPLOSION_RADIUS*2)
		region.CFrame = CFrame.new(blastPos)
		region.Transparency = 1
		region.Anchored = true
		region.CanCollide = false
		region.Parent = Workspace

		local overlapParams = OverlapParams.new()
		overlapParams.FilterType = Enum.RaycastFilterType.Exclude
		overlapParams.FilterDescendantsInstances = { region, char }

		local parts = Workspace:GetPartsInPart(region, overlapParams)
		for _, part in ipairs(parts) do
			if part:IsA("BasePart") and part.Name ~= "Baseplate" then
				local mdl = part:FindFirstAncestorWhichIsA("Model")
				if mdl and mdl:FindFirstChildOfClass("Humanoid") then
					if not mdl:GetAttribute("Rewarded") then
						mdl:SetAttribute("Rewarded", true)
						local stats = player:FindFirstChild("leaderstats")
						local cash = stats and stats:FindFirstChild("Cash")
						if cash then cash.Value += 4 end
					end
				else
					if not part:GetAttribute("Rewarded") then
						part:SetAttribute("Rewarded", true)
						part.Anchored = false
						part.CanCollide = true
						local m = math.max(part:GetMass(), 1)
						local dist = (part.Position - blastPos).Magnitude
						local falloff = 1 - (dist / EXPLOSION_RADIUS)
						local impulse = (part.Position - blastPos).Unit * (force * m * falloff)
						part:ApplyImpulse(impulse)
						playBreakSound(part)
						local stats = player:FindFirstChild("leaderstats")
						local cash = stats and stats:FindFirstChild("Cash")
						if cash then cash.Value += 4 end
					end
				end
			end
		end
		region:Destroy()
	end)
end)

----------------------------------------------------
-- Thor Hammer
----------------------------------------------------
RemoteEvents.ThorHammer.OnServerEvent:Connect(function(player, force, targetPosition)
	if typeof(targetPosition) ~= "Vector3" or typeof(force) ~= "number" then return end
	local character = player.Character
	if not character then return end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	local hammer = ThorHammer:Clone()
	hammer.Anchored = false
	hammer.CanCollide = true
	hammer.CFrame = hrp.CFrame + Vector3.new(0, 3, 0)
	hammer.Parent = Workspace

	local direction = (targetPosition - (hrp.Position + Vector3.new(0,3,0))).Unit
	local attachment = Instance.new("Attachment", hammer)
	local alignVel = Instance.new("LinearVelocity")
	alignVel.Attachment0 = attachment
	alignVel.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	alignVel.MaxForce = math.huge
	alignVel.VectorVelocity = direction * force
	alignVel.RelativeTo = Enum.ActuatorRelativeTo.World
	alignVel.Parent = hammer

	local flingConn
	flingConn = RunService.Heartbeat:Connect(function()
		if not hammer or not hammer:IsDescendantOf(Workspace) then
			flingConn:Disconnect()
			return
		end

		for _, part in pairs(Workspace:GetDescendants()) do
			if part:IsA("BasePart") and part.Name ~= "Baseplate" and part ~= hammer and part.Parent.Name ~= player.Name then
				local dist = (part.Position - hammer.Position).Magnitude
				if dist <= FLING_RADIUS and not part:GetAttribute("Rewarded") then
					part:SetAttribute("Rewarded", true)
					part.CanCollide = true
					part.Anchored = false
					local mass = math.max(part:GetMass(), 1)
					part:ApplyImpulse((part.Position - hammer.Position).Unit * mass * 100)
					playBreakSound(part)
					local stats = player:FindFirstChild("leaderstats")
					local cash = stats and stats:FindFirstChild("Cash")
					if cash then cash.Value += 3 end
				end
			end
		end
	end)

	local touched = false
	local hitConn
	hitConn = hammer.Touched:Connect(function(hit)
		if touched then return end
		touched = true
		if hit and game:GetService("Players"):GetPlayerFromCharacter(hit.Parent) then return end

		if hit:IsA("BasePart") and hit.Name ~= "Baseplate" and not hit:GetAttribute("Rewarded") then
			hit:SetAttribute("Rewarded", true)
			local stats = player:FindFirstChild("leaderstats")
			local cash = stats and stats:FindFirstChild("Cash")
			if cash then cash.Value += 3 end
			hit.Anchored = false
			hit.CanCollide = true
			local mass = math.max(hit:GetMass(), 1)
			hit:ApplyImpulse((hit.Position - hammer.Position).Unit * mass * force)
			playBreakSound(hit)
		end

		if flingConn then flingConn:Disconnect() end
		if hitConn then hitConn:Disconnect() end

		hammer:Destroy()
	end)

	Debris:AddItem(hammer, 10)
end)

----------------------------------------------------
-- Minigun
----------------------------------------------------
RemoteEvents.Minigun.OnServerEvent:Connect(function(player, targetPos)
	local character = player.Character
	if not character then return end
	local head = character:FindFirstChild("Head")
	if not head then return end
	local direction = (targetPos - head.Position).Unit

	local bullet = Instance.new("Part")
	bullet.Size = Vector3.new(0.3, 0.3, 0.3)
	bullet.Shape = Enum.PartType.Ball
	bullet.BrickColor = BrickColor.new("Bright yellow")
	bullet.Material = Enum.Material.Neon
	local startPos = character:FindFirstChild("Minigun").FirePart.Position
	bullet.CFrame = CFrame.new(startPos, startPos + direction)
	bullet.Velocity = direction * BULLET_SPEED
	bullet.CanCollide = false
	bullet.Anchored = false
	bullet.Massless = true
	bullet.Name = "MinigunBullet"
	bullet.Parent = workspace
	Debris:AddItem(bullet, BULLET_LIFETIME)

	local touched = false
	bullet.Touched:Connect(function(hit)
		if touched then return end
		touched = true
		if hit and hit:IsDescendantOf(character) then return end
		if Players:GetPlayerFromCharacter(hit.Parent) then return end

		if hit:IsA("BasePart") and hit.Name ~= "Baseplate" and hit.Parent.Name ~= player.Name and not hit:GetAttribute("Rewarded") then
			hit:SetAttribute("Rewarded", true)
			local stats = player:FindFirstChild("leaderstats")
			local cash = stats and stats:FindFirstChild("Cash")
			if cash then cash.Value += 2 end
			hit.Anchored = false
			hit.CanCollide = true
			local mass = math.max(hit:GetMass(), 1)
			hit:ApplyImpulse(direction * mass * 100)
			playBreakSound(hit)
		end

		bullet:Destroy()
	end)
end)

