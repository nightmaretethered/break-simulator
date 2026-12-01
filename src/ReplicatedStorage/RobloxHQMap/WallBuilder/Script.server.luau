-- Builds a temporary brick wall when a CFrameValue named "NewWall" is added to the WallBuilder.
-- (Updated from deprecated wait/remove/makeJoints/connect.)
local WALL_WIDTH = 12
local WALL_HEIGHT = 4
local WALL_LIFETIME = 15
local BRICK_SPEED = 0.04

local builder = script.Parent
local bricksFolder = builder:WaitForChild("Bricks")

local function placeBrick(cf, pos, color)
	local brick = Instance.new("Part")
	brick.BrickColor = color
	brick.Anchored = true
	brick.CFrame = cf * CFrame.new(pos + brick.Size / 2)
	brick.Parent = bricksFolder
	return brick, pos + brick.Size
end

local function buildWall(cf)
	local color = BrickColor.random()
	local bricks = {}

	local y = 0
	while y < WALL_HEIGHT do
		local p
		local x = -WALL_WIDTH / 2
		while x < WALL_WIDTH / 2 do
			local brick
			brick, p = placeBrick(cf, Vector3.new(x, y, 0), color)
			x = p.X
			table.insert(bricks, brick)
			task.wait(BRICK_SPEED)
		end
		y = p.Y
	end

	task.wait(WALL_LIFETIME)

	while #bricks > 0 do
		local brick = table.remove(bricks)
		if brick.Parent then brick:Destroy() end
		task.wait(BRICK_SPEED / 2)
	end
end

builder.ChildAdded:Connect(function(item)
	if item.Name == "NewWall" then
		local cf = item.Value
		item:Destroy()
		task.spawn(buildWall, cf)
	end
end)
