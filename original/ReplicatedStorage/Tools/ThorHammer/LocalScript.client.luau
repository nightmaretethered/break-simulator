local SoundService             = game:GetService("SoundService")
local RpgForObject   = SoundService:WaitForChild("Thors Hammer sound FX (Mjolnir)")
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
local force = 1000

script.Parent.Activated:Connect(function()
	if debounce then return end
	debounce = true
	RpgForObject:Play()
	script.Parent.Handle.Transparency = 1
	local track = animator:LoadAnimation(swingAnimation)
	track:Play()
	RemoteEvents.ThorHammer:FireServer(force, mouse.Hit.Position)

	task.wait(2)
	script.Parent.Handle.Transparency = 0
	debounce = false
end)
