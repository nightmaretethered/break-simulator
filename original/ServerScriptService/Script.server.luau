local ToBeDropped = game:GetService("ReplicatedStorage").ToBeDropped:GetChildren()

game:GetService("ReplicatedStorage").PlayerReset.OnServerEvent:Connect(function(Player)
	Player:LoadCharacterAsync()()
end)

local function getCoinCount()
	local count = 0
	for _, item in ipairs(workspace.ItemsToBeUsed:GetChildren()) do
		if item.Name == "CoinPart" then
			count += 1
		end
	end
	return count
end

while true do
	if (workspace:FindFirstChild("RobloxHQMap") or workspace:FindFirstChild("CrossroadsMap")) then

		local coinCount = getCoinCount()
		if coinCount < 10 then
			local RandomCloned = ToBeDropped[math.random(1, #ToBeDropped)]

			-- If it's a coin, clamp how many we can spawn
			local count
			if RandomCloned.Name == "CoinPart" then
				count = math.min(5, 10 - coinCount)
			else
				count = 3
			end

			for i = 1, count do
				local cloned = RandomCloned:Clone()

				local x, z
				local y = 100

				if workspace:FindFirstChild("RobloxHQMap") then
					x = math.random(-147, 243)
					z = math.random(-168, 224)
				else
					x = math.random(-163, 228)
					z = math.random(-168, 224)
				end

				if cloned.Name == "CoinPart" then
					cloned.CoinPartBase.CFrame = CFrame.new(x, y, z)
				else
					cloned.ExtraTimeBase.CFrame = CFrame.new(x, y, z)
				end

				cloned.Parent = workspace.ItemsToBeUsed
			end
		end
	end

	task.wait(5)
end

