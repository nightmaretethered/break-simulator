local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local SongsFolder = SoundService:FindFirstChild("Songs")

--[[ Day/Night cycle loop
task.spawn(function()
	while true do
		Lighting.ClockTime = Lighting.ClockTime + 0.25
		if Lighting.ClockTime >= 24 then
			Lighting.ClockTime = 0
		end
		task.wait(1.5)
	end
end)]]

-- Music playback loop
task.spawn(function()
	while true do
		if SongsFolder then
			local songs = {}
			for _, child in SongsFolder:GetChildren() do
				if child:IsA("Sound") then
					table.insert(songs, child)
				end
			end

			if #songs > 0 then
				for _, sound in ipairs(songs) do
					-- Stop all other sounds first
					for _, other in ipairs(songs) do
						if other ~= sound then
							other:Stop()
						end
					end

					-- Reset and play current song
					sound.TimePosition = 0
					sound:Play()

					-- Wait until it finishes
					sound.Ended:Wait()
				end
			else
				task.wait(2)
			end
		else
			task.wait(2)
			SongsFolder = SoundService:FindFirstChild("Songs")
		end
	end
end)
