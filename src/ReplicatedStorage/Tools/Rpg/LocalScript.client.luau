-- Ranged weapon (client). The server checks the tool, cooldown and force.
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local COOLDOWN = 2
local tool = script.Parent
local mouse = Players.LocalPlayer:GetMouse()
local LaunchSound = SoundService:WaitForChild("RPG Launch [Free]")
local Remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Rpg")

local animation = Instance.new("Animation")
animation.AnimationId = "rbxassetid://89166972516380"
local track, trackAnimator
local debounce = false

local function getTrack(humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then return end
	if trackAnimator ~= animator then
		track = animator:LoadAnimation(animation)
		trackAnimator = animator
	end
	return track
end
local Ammo = tool:WaitForChild("ammo")
local function setLoadedVisual(visible)
	for _, part in ipairs(Ammo:GetChildren()) do
		if part:IsA("BasePart") then
			part.Transparency = visible and 0 or 1
		end
	end
end
tool.Activated:Connect(function()
	if debounce then return end
	local humanoid = tool.Parent and tool.Parent:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	debounce = true

	LaunchSound:Play()
	setLoadedVisual(false)
	local t = getTrack(humanoid)
	if t then t:Play() end
	Remote:FireServer(nil, mouse.Hit.Position)

	task.wait(COOLDOWN)
	setLoadedVisual(true)
	debounce = false
end)
