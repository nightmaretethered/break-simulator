-- Rainbow beam on the trail-shop dummy. RunContext = Client, so it runs locally on each player
-- (no network traffic) and only updates while the dummy is close enough to see.
local Players = game:GetService("Players")

local dummy = script.Parent
local hrp = dummy:WaitForChild("HumanoidRootPart", 10)
if not hrp then
	warn("HumanoidRootPart not found in DummyTrail")
	return
end

local attachStart = Instance.new("Attachment")
attachStart.Name = "TrailStart"
attachStart.Parent = hrp

local beamEndPart = Instance.new("Part")
beamEndPart.Name = "BeamEndPart"
beamEndPart.Size = Vector3.new(0.2, 0.2, 0.2)
beamEndPart.Transparency = 1
beamEndPart.CanCollide = false
beamEndPart.CanQuery = false
beamEndPart.CanTouch = false
beamEndPart.Anchored = true
beamEndPart.CFrame = hrp.CFrame + Vector3.new(10, 0, 0)
beamEndPart.Parent = dummy

local attachEnd = Instance.new("Attachment")
attachEnd.Name = "TrailEnd"
attachEnd.Parent = beamEndPart

local beam = Instance.new("Beam")
beam.Name = "AnimatedBeamTrail"
beam.Attachment0 = attachStart
beam.Attachment1 = attachEnd
beam.Transparency = NumberSequence.new(0.1, 0.8)
beam.Width0 = 2
beam.Width1 = 0.5
beam.FaceCamera = true
beam.LightEmission = 0.7
beam.Parent = hrp

local colors = {
	Color3.new(1, 0, 0),
	Color3.new(1, 0.5, 0),
	Color3.new(1, 1, 0),
	Color3.new(0, 1, 0),
	Color3.new(0, 0, 1),
	Color3.new(0.5, 0, 1),
	Color3.new(1, 0, 1),
}
local TRANSITION_TIME = 1.5
local UPDATE_RATE = 0.05
local VISIBLE_DISTANCE = 200

local camera = workspace.CurrentCamera
local elapsed = 0
while true do
	elapsed += task.wait(UPDATE_RATE)
	if (camera.CFrame.Position - hrp.Position).Magnitude > VISIBLE_DISTANCE then
		continue -- nobody can see it, skip the work
	end
	local total = elapsed / TRANSITION_TIME
	local i = math.floor(total) % #colors + 1
	local c1 = colors[i]
	local c2 = colors[i % #colors + 1]
	local blend = c1:Lerp(c2, total % 1)
	beam.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, c1),
		ColorSequenceKeypoint.new(0.5, blend),
		ColorSequenceKeypoint.new(1, c2),
	})
end
