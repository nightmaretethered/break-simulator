local DAMAGE = 2
local INTERVAL = 1 
local part = script.Parent

local playersTouching = {}

local function stopDamagingPlayer(player)
	if playersTouching[player] then
		playersTouching[player] = nil
	end
end

local function startDamagingPlayer(player)
	if playersTouching[player] then return end
	playersTouching[player] = true

	-- Stop if humanoid dies
	local function onDied()
		stopDamagingPlayer(player)
	end

	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Died:Connect(onDied)
	end

	-- Loop damage
	while playersTouching[player] and player and player.Character do
		local currentHumanoid = player.Character:FindFirstChildOfClass("Humanoid")
		if currentHumanoid then
			currentHumanoid:TakeDamage(DAMAGE)
		end
		task.wait(INTERVAL)
	end
end

part.Touched:Connect(function(hit)
	local character = hit:FindFirstAncestorOfClass("Model")
	local player = game.Players:GetPlayerFromCharacter(character)

	if player then
		startDamagingPlayer(player)
	end
end)

part.TouchEnded:Connect(function(hit)
	local character = hit:FindFirstAncestorOfClass("Model")
	local player = game.Players:GetPlayerFromCharacter(character)

	if player then
		stopDamagingPlayer(player)
	end
end)
