local part = script.Parent
local TimeSound = game:GetService("SoundService").ExtraTime
local ClonedSound = TimeSound:Clone()
ClonedSound.Parent = part

local touched = false -- debounce flag

part.Touched:Connect(function(Hit)
	if touched then return end -- already triggered once

	if Hit.Parent and Hit.Parent:FindFirstChild("Humanoid") then
		touched = true -- lock so it won’t trigger again

		ClonedSound:Play()
		game:GetService("ReplicatedStorage").RoundTime.Value += 25

		task.wait(0.1)
		part:Destroy()
	end
end)

local RunService = game:GetService("RunService")

local spinSpeed = math.rad(180) -- degrees per second
local currentRotation = 0

RunService.Heartbeat:Connect(function(dt)
	if not part.Parent then return end

	currentRotation += spinSpeed * dt

	-- force coin to be flat, then spin on X
	part.Parent.ExtraTime.CFrame =
		CFrame.new(part.Parent.ExtraTime.Position)
		* CFrame.Angles(0, 0, currentRotation)
end)

