-- Shows the round timer. The server only updates ReplicatedStorage.TimerText.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TimerText = ReplicatedStorage:WaitForChild("TimerText")
local label = script.Parent:WaitForChild("TextLabel")

local function update()
	label.Text = TimerText.Value
end
TimerText.Changed:Connect(update)
update()
