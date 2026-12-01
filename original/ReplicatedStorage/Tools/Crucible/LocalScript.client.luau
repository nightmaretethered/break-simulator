local SoundService             = game:GetService("SoundService")
local BatSwingSoundForNoObject = SoundService:WaitForChild("Baseball Bat Swing")
local BatSwingSoundForObject   = SoundService:WaitForChild("Crucible Slice SFX (Doom Eternal)")

local Players      = game:GetService("Players")
local player       = Players.LocalPlayer
local character    = player.Character or player.CharacterAdded:Wait()
local hrp          = character:WaitForChild("HumanoidRootPart")
local humanoid     = character:WaitForChild("Humanoid")
local animator     = humanoid:WaitForChild("Animator")
local RemoteEvents = game:GetService("ReplicatedStorage"):WaitForChild("RemoteEvents")
local swingAnimation = Instance.new("Animation")
swingAnimation.AnimationId = "rbxassetid://92654585079924"

local debounce = false
local force = 200
script.Parent.Activated:Connect(function()
	if debounce then return end
	debounce = true
	BatSwingSoundForObject:Play()
	local track = animator:LoadAnimation(swingAnimation)
	track:Play()
	local rayParams = RaycastParams.new()
	rayParams.FilterType                = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { character }

	local origin   = hrp.Position
	local forwardV = hrp.CFrame.LookVector * 10
	local downV    = Vector3.new(0, -1, 0) * 10

	local result = workspace:Raycast(origin, forwardV, rayParams)
	if not result then

		result = workspace:Raycast(origin, downV, rayParams)
	end

	if result and result.Instance.Name ~= "Baseplate" and result.Instance and result.Instance:IsDescendantOf(workspace) then

		RemoteEvents.Weapon:FireServer(force,2)
	else

		BatSwingSoundForNoObject:Play()
	end

	task.wait(0.5)
	debounce = false
end)
