local TweenService = game:GetService("TweenService")

local dummy = script.Parent
local hrp = dummy:FindFirstChild("HumanoidRootPart")
if not hrp then
    warn("HumanoidRootPart not found in DummyTrail")
    return
end

-- Create start attachment at HumanoidRootPart center
local attachStart = Instance.new("Attachment")
attachStart.Name = "TrailStart"
attachStart.Parent = hrp
attachStart.Position = Vector3.new(0, 0, 0)

-- Create an invisible part 10 studs behind the dummy for the beam end
local beamEndPart = Instance.new("Part")
beamEndPart.Name = "BeamEndPart"
beamEndPart.Size = Vector3.new(0.2, 0.2, 0.2)
beamEndPart.Transparency = 1
beamEndPart.CanCollide = false
beamEndPart.Anchored = true
beamEndPart.Parent = dummy

-- Position the part 10 studs behind the dummy (relative to HumanoidRootPart)
local offset = Vector3.new(10, 0, 0)
beamEndPart.CFrame = hrp.CFrame + offset

-- Create end attachment on the invisible part
local attachEnd = Instance.new("Attachment")
attachEnd.Name = "TrailEnd"
attachEnd.Parent = beamEndPart
attachEnd.Position = Vector3.new(0, 0, 0)

-- Create the beam
local beam = Instance.new("Beam")
beam.Name = "AnimatedBeamTrail"
beam.Attachment0 = attachStart
beam.Attachment1 = attachEnd
beam.Transparency = NumberSequence.new(0.1, 0.8)
beam.Width0 = 2 -- Wide at start
beam.Width1 = 0.5 -- Taper at end
beam.FaceCamera = true
beam.LightEmission = 0.7
beam.Parent = hrp

-- Color transition logic using TweenService
local colors = {
    Color3.new(1, 0, 0),    -- Red
    Color3.new(1, 0.5, 0),  -- Orange
    Color3.new(1, 1, 0),    -- Yellow
    Color3.new(0, 1, 0),    -- Green
    Color3.new(0, 0, 1),    -- Blue
    Color3.new(0.5, 0, 1),  -- Purple
    Color3.new(1, 0, 1),    -- Magenta
}

local transitionTime = 1.5 -- seconds per color transition

-- Proxy object for tweening color
local colorProxy = {Value = colors[1]}

-- Helper to update beam color sequence
local function updateBeamColor(c1, c2, t)
    local blend = Color3.new(
        c1.R + (c2.R - c1.R) * t,
        c1.G + (c2.G - c1.G) * t,
        c1.B + (c2.B - c1.B) * t
    )
    beam.Color = ColorSequence.new{
        ColorSequenceKeypoint.new(0, c1),
        ColorSequenceKeypoint.new(0.5, blend),
        ColorSequenceKeypoint.new(1, c2)
    }
end

-- Main color tween loop
while true do
	for i = 1, #colors do
		local c1 = colors[i]
		local c2 = colors[(i % #colors) + 1]

		local startTime = tick()
		while tick() - startTime < transitionTime do
			local t = (tick() - startTime) / transitionTime
			local blend = c1:Lerp(c2, t)
			beam.Color = ColorSequence.new{
				ColorSequenceKeypoint.new(0, c1),
				ColorSequenceKeypoint.new(0.5, blend),
				ColorSequenceKeypoint.new(1, c2)
			}
			task.wait(0.03)
		end
	end
end
