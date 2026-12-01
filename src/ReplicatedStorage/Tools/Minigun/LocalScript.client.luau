-- Minigun (client). Hold to fire - works with mouse, touch screen and gamepad
-- (Tool.Activated/Deactivated instead of mouse-only input). The server does the hit check.
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local EquipSound = SoundService:WaitForChild("MinigunEquip")
local FireSound = SoundService:WaitForChild("MinigunFire")
local Remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Minigun")

local FIRE_RATE = 0.05 -- 20 shots per second
local TRACER_EVERY = 2 -- draw a tracer on every 2nd shot (local only, no network cost)

local tool = script.Parent
local firePart = tool:WaitForChild("FirePart")
local mouse = Players.LocalPlayer:GetMouse()

local equipped = false
local firing = false
local looping = false

local function tracer(from, to)
	local length = (to - from).Magnitude
	if length < 0.1 then return end
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.BrickColor = BrickColor.new("Bright yellow")
	p.Size = Vector3.new(0.1, 0.1, length)
	p.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -length / 2)
	p.Parent = workspace.CurrentCamera
	Debris:AddItem(p, 0.05)
end

local function fireLoop()
	if looping then return end
	looping = true
	local shot = 0
	while firing and equipped and tool.Enabled do
		local target = mouse.Hit.Position
		Remote:FireServer(target)
		FireSound:Play()
		shot += 1
		if shot % TRACER_EVERY == 0 then
			tracer(firePart.Position, target)
		end
		task.wait(FIRE_RATE)
	end
	looping = false
end

tool.Equipped:Connect(function()
	equipped = true
	EquipSound:Play()
end)

tool.Unequipped:Connect(function()
	equipped = false
	firing = false
end)

tool.Activated:Connect(function()
	firing = true
	task.spawn(fireLoop)
end)

tool.Deactivated:Connect(function()
	firing = false
end)
