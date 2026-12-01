-- Time bomb (client). The server checks the tool and cooldown.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("TimeBomb")

local COOLDOWN = 2
local debounce = false

script.Parent.Activated:Connect(function()
	if debounce then return end
	debounce = true
	Remote:FireServer()
	task.wait(COOLDOWN)
	debounce = false
end)
