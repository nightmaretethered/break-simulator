--[[
	Weapons (server)
	Handles Bat/Crucible swings, RPG, TimeBomb, Thor Hammer and Minigun.

	Rules:
	- The server decides force, cash and cooldowns. Numbers sent by the client are ignored,
	  so exploiters can't give themselves cash.
	- You must have the tool EQUIPPED and ENABLED (RoundScript disables tools outside rounds).
	- Uses spatial queries (GetPartBoundsInRadius / Spherecast) instead of looping through
	  the whole Workspace, and broken parts are cleaned up after DEBRIS_LIFETIME seconds.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")

local RemoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local AmmoTemplate = ReplicatedStorage:WaitForChild("RpgAmmo")
local HammerTemplate = ReplicatedStorage:WaitForChild("ThorHammer")
local BombTemplate = ReplicatedStorage:WaitForChild("Bomb")
local TimeBombSound = SoundService:WaitForChild("TimeBomb")
local BreakSounds = SoundService:WaitForChild("BreakSounds")
local ItemsFolder = Workspace:WaitForChild("ItemsToBeUsed")

---------------------------------------------------------------------
-- Settings (all weapon numbers live here, on the server)
---------------------------------------------------------------------
local DEBRIS_LIFETIME = 20 -- seconds a broken part stays before it's removed (big FPS saver)
local MAX_BREAK_SOUNDS = 3 -- max break sounds per hit, instead of one per part

local MELEE = { -- tools that use RemoteEvents.Weapon
	Bat = { force = 200, cash = 1, cooldown = 0.4, humanoidCash = 10 },
	Crucible = { force = 200, cash = 2, cooldown = 0.4, humanoidCash = 10 },
}
local MELEE_BOX = Vector3.new(10, 6, 6)

local RPG = { tool = "Rpg", force = 500, cash = 1, cooldown = 1.8, radius = 10, speed = 50, lifetime = 10, damage = 40 }
local BOMB = { tool = "TimeBomb", force = 500, cash = 4, cooldown = 1.8, radius = 10, fuse = 5 }
local HAMMER = { tool = "Thor Hammer", force = 100, cash = 3, cooldown = 1.8, radius = 5, speed = 1000, lifetime = 10 }
local MINIGUN = { tool = "Minigun", force = 100, cash = 2, cooldown = 0.045, range = 500 }

local BREAK_PHYSICS = PhysicalProperties.new(1, 0.3, 0.5)

---------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------
local lastUse = {} -- [player][weaponName] = os.clock()

local function onCooldown(player, weapon, cooldown)
	local t = lastUse[player]
	if not t then
		t = {}
		lastUse[player] = t
	end
	local now = os.clock()
	if t[weapon] and now - t[weapon] < cooldown then
		return true
	end
	t[weapon] = now
	return false
end

Players.PlayerRemoving:Connect(function(player)
	lastUse[player] = nil
end)

-- Returns character, hrp, tool if the player is alive and holding an enabled tool with this name
local function getArmed(player, toolName)
	local character = player.Character
	if not character then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not hrp then return end

	local tool
	if toolName then
		tool = character:FindFirstChild(toolName)
	else
		tool = character:FindFirstChildOfClass("Tool")
	end
	if not tool or not tool:IsA("Tool") or not tool.Enabled then return end
	return character, hrp, tool
end

local function addCash(player, amount)
	local stats = player:FindFirstChild("leaderstats")
	local cash = stats and stats:FindFirstChild("Cash")
	if cash then
		cash.Value += amount
	end
end

local function playBreakSound(part)
	local sounds = BreakSounds:GetChildren()
	if #sounds == 0 then return end
	local sound = sounds[math.random(1, #sounds)]
	if not sound:IsA("Sound") then return end
	local clone = sound:Clone()
	clone.Parent = part
	clone:Play()
	Debris:AddItem(clone, math.max(clone.TimeLength, 1) + 1)
end

local function humanoidModelOf(part)
	local model = part:FindFirstAncestorWhichIsA("Model")
	if model and model:FindFirstChildOfClass("Humanoid") then
		return model
	end
end

local function canBreak(part, attackerCharacter)
	return part:IsA("BasePart")
		and not part:IsA("Terrain")
		and part.Name ~= "Baseplate"
		and not part:GetAttribute("Rewarded")
		and not part:IsDescendantOf(attackerCharacter)
		and not part:IsDescendantOf(ItemsFolder)
end

-- Unanchors a part and knocks it away. `direction` does not need to be a unit vector.
local function breakPart(part, direction, strength, spin)
	part:SetAttribute("Rewarded", true)
	part.Anchored = false
	part.CanCollide = true
	part.CustomPhysicalProperties = BREAK_PHYSICS

	local dir = direction.Magnitude > 0.001 and direction.Unit or Vector3.yAxis
	local mass = math.max(part:GetMass(), 1)
	part:ApplyImpulse(dir * strength * mass)
	if spin then
		local s = strength * mass
		part:ApplyAngularImpulse(Vector3.new((math.random() - 0.5) * s, (math.random() - 0.5) * s, (math.random() - 0.5) * s))
	end
	Debris:AddItem(part, DEBRIS_LIFETIME)
end

-- Reward once per humanoid model (NPC or other player) per life
local function hitHumanoidModel(player, model, cash, damage)
	if model:GetAttribute("Rewarded") then return false end
	model:SetAttribute("Rewarded", true)
	if damage then
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if humanoid then humanoid:TakeDamage(damage) end
	end
	addCash(player, cash)
	return true
end

local function overlapParams(attackerCharacter, extra)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local list = { attackerCharacter, ItemsFolder }
	if extra then table.insert(list, extra) end
	params.FilterDescendantsInstances = list
	return params
end

-- Breaks every loose part in a sphere and rewards the player. Returns nothing.
local function blast(player, character, center, settings, humanoidDamage, falloff)
	local parts = Workspace:GetPartBoundsInRadius(center, settings.radius, overlapParams(character))
	local sounds = 0
	for _, part in ipairs(parts) do
		local model = humanoidModelOf(part)
		if model then
			hitHumanoidModel(player, model, settings.cash, humanoidDamage)
		elseif canBreak(part, character) then
			local offset = part.Position - center
			local strength = settings.force
			if falloff then
				strength *= math.clamp(1 - offset.Magnitude / settings.radius, 0.2, 1)
			end
			breakPart(part, offset, strength, true)
			addCash(player, settings.cash)
			if sounds < MAX_BREAK_SOUNDS then
				sounds += 1
				playBreakSound(part)
			end
		end
	end
end

---------------------------------------------------------------------
-- Melee (Bat / Crucible)
---------------------------------------------------------------------
RemoteEvents.Weapon.OnServerEvent:Connect(function(player)
	local character, hrp, tool = getArmed(player)
	if not character then return end
	local stats = MELEE[tool.Name]
	if not stats or onCooldown(player, "Melee", stats.cooldown) then return end

	local boxCFrame = hrp.CFrame * CFrame.new(0, MELEE_BOX.Y / 2 - 3, -MELEE_BOX.Z / 2)
	local parts = Workspace:GetPartBoundsInBox(boxCFrame, MELEE_BOX, overlapParams(character))

	local sounds = 0
	for _, part in ipairs(parts) do
		local model = humanoidModelOf(part)
		if model then
			if hitHumanoidModel(player, model, stats.humanoidCash) then
				-- knock the model apart
				for _, limb in ipairs(model:GetDescendants()) do
					if limb:IsA("Weld") or limb:IsA("WeldConstraint") or limb:IsA("RodConstraint") then
						limb:Destroy()
					end
				end
				for _, limb in ipairs(model:GetDescendants()) do
					if limb:IsA("BasePart") then
						limb.Anchored = false
						limb.CanCollide = true
						limb.CustomPhysicalProperties = BREAK_PHYSICS
						local dir = limb.Position - hrp.Position
						dir = dir.Magnitude > 0.001 and dir.Unit or hrp.CFrame.LookVector
						local mass = math.max(limb:GetMass(), 1)
						limb:ApplyImpulse(dir * stats.force * mass)
					end
				end
				if sounds < MAX_BREAK_SOUNDS then
					sounds += 1
					playBreakSound(part)
				end
			end
		elseif canBreak(part, character) then
			breakPart(part, part.Position - hrp.Position, stats.force, true)
			addCash(player, stats.cash)
			if sounds < MAX_BREAK_SOUNDS then
				sounds += 1
				playBreakSound(part)
			end
		end
	end
end)

---------------------------------------------------------------------
-- RPG (rocket is moved by the server and checked with a raycast every frame,
-- so it can never tunnel through walls and doesn't need physics)
---------------------------------------------------------------------
RemoteEvents.Rpg.OnServerEvent:Connect(function(player, _force, targetPosition)
	if typeof(targetPosition) ~= "Vector3" then return end
	local character, hrp = getArmed(player, RPG.tool)
	if not character or onCooldown(player, "Rpg", RPG.cooldown) then return end

	local rocket = AmmoTemplate:Clone()
	local primary = rocket.PrimaryPart or rocket:FindFirstChildWhichIsA("BasePart")
	if not primary then
		rocket:Destroy()
		return
	end
	rocket.PrimaryPart = primary
	for _, d in ipairs(rocket:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
		end
	end

	local startPos = (hrp.CFrame * CFrame.new(0, 0, -2)).Position
	local offset = targetPosition - startPos
	local dir = offset.Magnitude > 0.001 and offset.Unit or hrp.CFrame.LookVector
	local facing = CFrame.lookAt(startPos, startPos + dir) * CFrame.Angles(0, math.rad(90), 0)
	rocket:PivotTo(facing)
	rocket.Parent = Workspace

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { rocket, character, ItemsFolder }

	local pos = startPos
	local age = 0
	local conn
	local function explode(at)
		conn:Disconnect()
		rocket:Destroy()

		local explosion = Instance.new("Explosion")
		explosion.Position = at
		explosion.BlastRadius = RPG.radius
		explosion.BlastPressure = 0
		explosion.DestroyJointRadiusPercent = 0 -- don't insta-kill; damage is applied below
		explosion.ExplosionType = Enum.ExplosionType.NoCraters
		explosion.Parent = Workspace

		local boom = Instance.new("Sound")
		boom.SoundId = "rbxassetid://138186576"
		boom.Volume = 3
		boom.Parent = explosion
		boom:Play()
		Debris:AddItem(explosion, 3)

		blast(player, character, at, RPG, RPG.damage, false)
	end

	conn = RunService.Heartbeat:Connect(function(dt)
		age += dt
		if not rocket.Parent or age > RPG.lifetime then
			conn:Disconnect()
			rocket:Destroy()
			return
		end
		local step = dir * RPG.speed * dt
		local result = Workspace:Raycast(pos, step, rayParams)
		if result then
			explode(result.Position)
			return
		end
		pos += step
		rocket:PivotTo(facing.Rotation + pos)
	end)
end)

---------------------------------------------------------------------
-- TimeBomb
---------------------------------------------------------------------
RemoteEvents.TimeBomb.OnServerEvent:Connect(function(player)
	local character = getArmed(player, BOMB.tool)
	if not character or onCooldown(player, "TimeBomb", BOMB.cooldown) then return end
	local head = character:FindFirstChild("Head")
	if not head then return end

	local bomb = BombTemplate:Clone()
	bomb.Name = "TimeBomb"
	bomb.Position = head.Position + Vector3.new(0, -3, 0)
	bomb.Anchored = false
	bomb.CanCollide = true
	local tickSound = TimeBombSound:Clone()
	tickSound.Parent = bomb
	bomb.Parent = Workspace
	tickSound:Play()

	task.delay(BOMB.fuse, function()
		if not bomb.Parent then return end
		local center = bomb.Position
		bomb:Destroy()
		blast(player, character, center, BOMB, nil, true)
	end)
end)

---------------------------------------------------------------------
-- Thor Hammer (moved by the server with a spherecast, so it can't fly through things)
---------------------------------------------------------------------
RemoteEvents.ThorHammer.OnServerEvent:Connect(function(player, _force, targetPosition)
	if typeof(targetPosition) ~= "Vector3" then return end
	local character, hrp = getArmed(player, HAMMER.tool)
	if not character or onCooldown(player, "ThorHammer", HAMMER.cooldown) then return end

	local startPos = hrp.Position + Vector3.new(0, 3, 0)
	local offset = targetPosition - startPos
	local dir = offset.Magnitude > 0.001 and offset.Unit or hrp.CFrame.LookVector

	local hammer = HammerTemplate:Clone()
	hammer.Anchored = true
	hammer.CanCollide = false
	hammer.CanQuery = false
	hammer.CanTouch = false
	local facing = CFrame.lookAt(startPos, startPos + dir)
	hammer.CFrame = facing
	hammer.Parent = Workspace

	local castParams = RaycastParams.new()
	castParams.FilterType = Enum.RaycastFilterType.Exclude
	castParams.FilterDescendantsInstances = { hammer, character, ItemsFolder }

	local pos = startPos
	local age = 0
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		age += dt
		if not hammer.Parent or age > HAMMER.lifetime then
			conn:Disconnect()
			hammer:Destroy()
			return
		end
		local step = dir * HAMMER.speed * dt
		local result = Workspace:Spherecast(pos, 1, step, castParams)
		if result then
			conn:Disconnect()
			hammer:Destroy()
			local hit = result.Instance
			local model = humanoidModelOf(hit)
			if model then
				hitHumanoidModel(player, model, HAMMER.cash)
			end
			blast(player, character, result.Position, HAMMER, nil, false)
			return
		end
		pos += step
		hammer.CFrame = facing.Rotation + pos
	end)
end)

---------------------------------------------------------------------
-- Minigun (instant raycast instead of physics bullets - much cheaper and actually hits)
---------------------------------------------------------------------
RemoteEvents.Minigun.OnServerEvent:Connect(function(player, targetPos)
	if typeof(targetPos) ~= "Vector3" then return end
	local character, _, tool = getArmed(player, MINIGUN.tool)
	if not character or onCooldown(player, "Minigun", MINIGUN.cooldown) then return end

	local firePart = tool:FindFirstChild("FirePart") or tool:FindFirstChild("Handle")
	if not firePart then return end
	local origin = firePart.Position
	local offset = targetPos - origin
	if offset.Magnitude < 0.001 then return end
	local direction = offset.Unit

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { character, ItemsFolder }
	local result = Workspace:Raycast(origin, direction * MINIGUN.range, rayParams)
	if not result then return end

	local hit = result.Instance
	local model = humanoidModelOf(hit)
	if model and Players:GetPlayerFromCharacter(model) then
		return -- minigun doesn't affect other players
	end
	if canBreak(hit, character) then
		breakPart(hit, direction, MINIGUN.force, false)
		addCash(player, MINIGUN.cash)
		playBreakSound(hit)
	end
end)
