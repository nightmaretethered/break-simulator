local player = game:GetService("Players").LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()

-- Set initial text
script.Parent.Cash.TextLabel.Text = "Cash : " .. player.leaderstats.Cash.Value

-- Listen for changes in Cash value
player.leaderstats.Cash:GetPropertyChangedSignal("Value"):Connect(function()
	script.Parent.Cash.TextLabel.Text = player.leaderstats.Cash.Value
end)
