local SoundService = game:GetService("SoundService")
local EquipSound = SoundService:WaitForChild("MinigunEquip")
local RevSound = SoundService:WaitForChild("MinigunRev")
local FireSound = SoundService:WaitForChild("MinigunFire")

local RemoteEvents = game:GetService("ReplicatedStorage").RemoteEvents
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local mouse = player:GetMouse()

local Tool = script.Parent
local Firing = false
local Equipped = false
local CanFire = true
local FireRate = 0.05 -- 20 bullets per second

Tool.Equipped:Connect(function()
	Equipped = true
	EquipSound:Play()
end)

Tool.Unequipped:Connect(function()
	Equipped = false
end)

UserInputService.InputBegan:Connect(function(Input, GPS)
	if GPS then return end
	if Input.UserInputType == Enum.UserInputType.MouseButton1 then
		Firing = true
	end
end)

UserInputService.InputEnded:Connect(function(Input, GPS)
	if GPS then return end
	if Input.UserInputType == Enum.UserInputType.MouseButton1 then
		Firing = false
	end
end)

RunService.RenderStepped:Connect(function()
	if Equipped and Firing and CanFire and Tool.Enabled then
		CanFire = false
		RemoteEvents.Minigun:FireServer(mouse.Hit.Position)
		FireSound:Play()
		task.delay(FireRate, function()
			CanFire = true
		end)
	end
end)
