-- Background music: plays every Sound in SoundService.Songs, one after another, forever.
local SoundService = game:GetService("SoundService")

--[[ Day/Night cycle (disabled)
local Lighting = game:GetService("Lighting")
task.spawn(function()
	while true do
		Lighting.ClockTime = (Lighting.ClockTime + 0.25) % 24
		task.wait(1.5)
	end
end)]]

local LOAD_TIMEOUT = 10

while true do
	local folder = SoundService:FindFirstChild("Songs")
	local songs = {}
	if folder then
		for _, child in ipairs(folder:GetChildren()) do
			if child:IsA("Sound") then
				table.insert(songs, child)
			end
		end
	end

	if #songs == 0 then
		task.wait(5)
		continue
	end

	for _, sound in ipairs(songs) do
		-- wait for it to load (a broken sound used to freeze the music loop forever)
		local start = os.clock()
		while not sound.IsLoaded and os.clock() - start < LOAD_TIMEOUT do
			task.wait(0.5)
		end
		if not sound.IsLoaded then
			warn("[Music] Skipping song that failed to load: " .. sound.Name)
			continue
		end

		sound.Looped = false
		sound.TimePosition = 0
		sound:Play()
		task.wait(sound.TimeLength / math.max(sound.PlaybackSpeed, 0.01))
		sound:Stop()
	end
end
