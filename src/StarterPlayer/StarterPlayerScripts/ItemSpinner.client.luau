-- Spins coins / extra time pickups locally (zero network cost, smooth on every device).
-- Streaming-safe: parts are tracked as they stream in and dropped when they stream out.
local RunService = game:GetService("RunService")
local folder = workspace:WaitForChild("ItemsToBeUsed")

local SPIN_SPEED = math.rad(180)
local items = {} -- [visualPart] = { position, axis }

local function track(part)
	if part:IsA("BasePart") and (part.Name == "Coin" or part.Name == "ExtraTime") then
		items[part] = { part.Position, part.Name == "Coin" and "X" or "Z" }
	end
end

folder.DescendantAdded:Connect(function(d)
	task.defer(track, d)
end)
folder.DescendantRemoving:Connect(function(d)
	items[d] = nil
end)
for _, d in ipairs(folder:GetDescendants()) do
	track(d)
end

local angle = 0
RunService.RenderStepped:Connect(function(dt)
	if next(items) == nil then return end
	angle = (angle + SPIN_SPEED * dt) % (math.pi * 2)
	local spinX = CFrame.Angles(angle, 0, 0)
	local spinZ = CFrame.Angles(0, 0, angle)
	for visual, info in pairs(items) do
		if visual.Parent then
			visual.CFrame = CFrame.new(info[1]) * (info[2] == "X" and spinX or spinZ)
		else
			items[visual] = nil
		end
	end
end)
