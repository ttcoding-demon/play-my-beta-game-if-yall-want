--[[
	SoundManager (LocalScript)
	Place in: StarterPlayerScripts > SoundManager

	Plays sound effects for power usage, steals, events, and UI feedback.
	Uses Roblox default sounds (replace IDs with your own for custom sounds).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Events = ReplicatedStorage:WaitForChild("Events")
local UsePower     = Events:WaitForChild("UsePower")
local StealSuccess = Events:WaitForChild("StealSuccess")
local RandomEvent  = Events:WaitForChild("RandomEvent")
local Notification = Events:WaitForChild("Notification")
local ShieldActive = Events:WaitForChild("ShieldActive")

local player = Players.LocalPlayer

---------------------------------------------------------------------------
-- Sound library (replace IDs with your own uploaded audio)
---------------------------------------------------------------------------
local Sounds = {
	PowerUse      = "rbxassetid://9125402735",  -- whoosh
	Steal         = "rbxassetid://9125841665",  -- grab / snatch
	Explosion     = "rbxassetid://9125841017",  -- boom
	Freeze        = "rbxassetid://9125402735",  -- ice crackle
	Teleport      = "rbxassetid://9125402735",  -- zap
	Shield        = "rbxassetid://9125402735",  -- shield up
	Shockwave     = "rbxassetid://9125841017",  -- wave
	Jump          = "rbxassetid://9125402735",  -- spring
	EventStart    = "rbxassetid://9125841665",  -- alert
	RoundStart    = "rbxassetid://9125841665",  -- horn
	Notification  = "rbxassetid://9125402735",  -- ding
}

---------------------------------------------------------------------------
-- Play sound helper
---------------------------------------------------------------------------
local function playSound(soundId, volume, pitch)
	local sound = Instance.new("Sound")
	sound.SoundId = soundId
	sound.Volume = volume or 0.5
	sound.PlaybackSpeed = pitch or 1
	sound.Parent = SoundService
	sound:Play()
	sound.Ended:Connect(function()
		sound:Destroy()
	end)
end

-- Play sound at a 3D position
local function playSound3D(soundId, position, volume, pitch)
	-- Create a temporary part at position
	local part = Instance.new("Part")
	part.Position = position
	part.Size = Vector3.new(1, 1, 1)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.Parent = workspace

	local sound = Instance.new("Sound")
	sound.SoundId = soundId
	sound.Volume = volume or 0.5
	sound.PlaybackSpeed = pitch or 1
	sound.RollOffMaxDistance = 100
	sound.Parent = part
	sound:Play()
	sound.Ended:Connect(function()
		part:Destroy()
	end)
end

---------------------------------------------------------------------------
-- Power-specific sounds
---------------------------------------------------------------------------
local powerSounds = {
	SuperSpeed    = { id = Sounds.PowerUse, volume = 0.4, pitch = 1.3 },
	Invisibility  = { id = Sounds.PowerUse, volume = 0.3, pitch = 0.8 },
	ExplosionPunch = { id = Sounds.Explosion, volume = 0.7, pitch = 1.0 },
	PullPlayers   = { id = Sounds.PowerUse, volume = 0.5, pitch = 0.7 },
	FreezeNearby  = { id = Sounds.Freeze, volume = 0.5, pitch = 1.2 },
	TeleportDash  = { id = Sounds.Teleport, volume = 0.5, pitch = 1.5 },
	Shockwave     = { id = Sounds.Shockwave, volume = 0.6, pitch = 0.9 },
	Shield        = { id = Sounds.Shield, volume = 0.5, pitch = 1.0 },
	SuperJump     = { id = Sounds.Jump, volume = 0.4, pitch = 1.1 },
	TimeSlow      = { id = Sounds.PowerUse, volume = 0.5, pitch = 0.5 },
	Earthquake    = { id = Sounds.Explosion, volume = 0.8, pitch = 0.6 },
	PowerSteal    = { id = Sounds.Steal, volume = 0.6, pitch = 1.2 },
}

---------------------------------------------------------------------------
-- Event listeners
---------------------------------------------------------------------------
UsePower.OnClientEvent:Connect(function(targetPlayer, powerKey)
	if not targetPlayer or not targetPlayer.Character then return end
	local root = targetPlayer.Character:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local soundDef = powerSounds[powerKey]
	if soundDef then
		playSound3D(soundDef.id, root.Position, soundDef.volume, soundDef.pitch)
	end
end)

StealSuccess.OnClientEvent:Connect(function(attacker, victim, _powerKey)
	-- Play steal sound
	if attacker and attacker == player then
		playSound(Sounds.Steal, 0.6, 1.0)
	elseif victim and victim == player then
		playSound(Sounds.Steal, 0.5, 0.7) -- lower pitch = feels bad
	else
		-- Nearby steal
		if attacker and attacker.Character then
			local root = attacker.Character:FindFirstChild("HumanoidRootPart")
			if root then
				playSound3D(Sounds.Steal, root.Position, 0.3, 1.0)
			end
		end
	end
end)

RandomEvent.OnClientEvent:Connect(function(eventName)
	if eventName ~= "" then
		playSound(Sounds.EventStart, 0.7, 1.0)
	end
end)

ShieldActive.OnClientEvent:Connect(function()
	playSound(Sounds.Shield, 0.5, 1.0)
end)

Notification.OnClientEvent:Connect(function()
	playSound(Sounds.Notification, 0.2, 1.5)
end)
