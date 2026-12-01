local part = script.Parent
local CoinSound = game:GetService("SoundService").Coin_collect
local ClonedSound = CoinSound:Clone()
ClonedSound.Parent = part

local touched = false -- debounce flag

part.Touched:Connect(function(Hit)
	if touched then return end -- already triggered once

	if Hit.Parent and Hit.Parent:FindFirstChild("Humanoid") then
		local player = game:GetService("Players"):GetPlayerFromCharacter(Hit.Parent)
		if player then
			touched = true -- lock
			ClonedSound:Play()
			player.leaderstats:FindFirstChild("Cash").Value += 10
			task.wait(0.1)
			part:Destroy()
		end
	end
end)

local RunService = game:GetService("RunService")

local spinSpeed = math.rad(180) -- degrees per second
local currentRotation = 0

RunService.Heartbeat:Connect(function(dt)
	if not part.Parent then return end

	currentRotation += spinSpeed * dt

	-- force coin to be flat, then spin on X
	part.Parent.Coin.CFrame =
		CFrame.new(part.Parent.Coin.Position)
		* CFrame.Angles(currentRotation, 0, 0)
end)

