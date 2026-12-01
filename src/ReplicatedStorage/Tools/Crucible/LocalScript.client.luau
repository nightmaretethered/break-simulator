-- Melee swing (client). The server decides damage/cash; this just plays effects and asks.
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ALWAYS_SOUND = "Crucible Slice SFX (Doom Eternal)"
local HIT_SOUND = nil
local MISS_SOUND = "Baseball Bat Swing"
local SWING_COOLDOWN = 0.5
local REACH = 10

local tool = script.Parent
local WeaponRemote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Weapon")

local swingAnimation = Instance.new("Animation")
swingAnimation.AnimationId = "rbxassetid://92654585079924"

local track, trackAnimator -- loaded once per character, not on every swing
local debounce = false

local function getTrack(humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then return end
	if trackAnimator ~= animator then
		track = animator:LoadAnimation(swingAnimation)
		trackAnimator = animator
	end
	return track
end

local function play(name)
	local s = name and SoundService:FindFirstChild(name)
	if s then s:Play() end
end

tool.Activated:Connect(function()
	if debounce then return end
	local character = tool.Parent
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not hrp then return end
	debounce = true

	play(ALWAYS_SOUND)
	local t = getTrack(humanoid)
	if t then t:Play() end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local result = workspace:Raycast(hrp.Position, hrp.CFrame.LookVector * REACH, params)
		or workspace:Raycast(hrp.Position, Vector3.new(0, -REACH, 0), params)

	if result and result.Instance.Name ~= "Baseplate" then
		play(HIT_SOUND)
		WeaponRemote:FireServer()
	else
		play(MISS_SOUND)
	end

	task.wait(SWING_COOLDOWN)
	debounce = false
end)
