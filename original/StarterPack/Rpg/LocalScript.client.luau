local SoundService             = game:GetService("SoundService")
local RpgForObject   = SoundService:WaitForChild("RPG Launch [Free]")

local Players      = game:GetService("Players")
local player       = Players.LocalPlayer
local character    = player.Character or player.CharacterAdded:Wait()
local hrp          = character:WaitForChild("HumanoidRootPart")
local humanoid     = character:WaitForChild("Humanoid")
local animator     = humanoid:WaitForChild("Animator")
local RemoteEvents = game:GetService("ReplicatedStorage"):WaitForChild("RemoteEvents")
local swingAnimation = Instance.new("Animation")
swingAnimation.AnimationId = "rbxassetid://89166972516380"
local mouse = Players.LocalPlayer:GetMouse()
local debounce = false
local force = 500
local Ammo = script.Parent.ammo
script.Parent.Activated:Connect(function()
	if debounce then return end
	debounce = true
	RpgForObject:Play()
	for i,v in pairs(Ammo:GetChildren()) do
		v.Transparency = 1
	end
	local track = animator:LoadAnimation(swingAnimation)
	track:Play()
	RemoteEvents.Rpg:FireServer(force, mouse.Hit.Position)

	task.wait(2)
	for i,v in pairs(Ammo:GetChildren()) do
		v.Transparency = 0
	end
	debounce = false
end)
