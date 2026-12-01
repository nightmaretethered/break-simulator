-- Shows the player's Cash.
local player = game:GetService("Players").LocalPlayer
local cash = player:WaitForChild("leaderstats"):WaitForChild("Cash")
local label = script.Parent:WaitForChild("Cash"):WaitForChild("TextLabel")

local function update()
	label.Text = "Cash : " .. cash.Value
end
cash.Changed:Connect(update)
update()
