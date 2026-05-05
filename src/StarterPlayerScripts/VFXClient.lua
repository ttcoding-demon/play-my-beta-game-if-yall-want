--[[
	VFXClient (LocalScript)
	Place in: StarterPlayerScripts > VFXClient

	Handles all visual/sound effects when powers are used:
	- Particle effects per power
	- Screen shake on explosions
	- Power aura around players
	- Sound effects
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local PowersConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("PowersConfig"))

local Events = ReplicatedStorage:WaitForChild("Events")
local UsePower     = Events:WaitForChild("UsePower")
local PowerChanged = Events:WaitForChild("PowerChanged")
local StealSuccess = Events:WaitForChild("StealSuccess")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

---------------------------------------------------------------------------
-- Screen Shake
---------------------------------------------------------------------------
local shakeIntensity = 0
local shakeDuration = 0
local shakeStartTime = 0

local function startScreenShake(intensity, duration)
	shakeIntensity = intensity
	shakeDuration = duration
	shakeStartTime = tick()
end

RunService.RenderStepped:Connect(function()
	if shakeIntensity > 0 and tick() - shakeStartTime < shakeDuration then
		local progress = (tick() - shakeStartTime) / shakeDuration
		local currentIntensity = shakeIntensity * (1 - progress)
		local offsetX = (math.random() - 0.5) * 2 * currentIntensity
		local offsetY = (math.random() - 0.5) * 2 * currentIntensity
		camera.CFrame = camera.CFrame * CFrame.new(offsetX, offsetY, 0)
	end
end)

---------------------------------------------------------------------------
-- Particle burst helper
---------------------------------------------------------------------------
local function createParticleBurst(position, color, count, speed)
	for _ = 1, (count or 20) do
		local particle = Instance.new("Part")
		particle.Size = Vector3.new(0.3, 0.3, 0.3)
		particle.Shape = Enum.PartType.Ball
		particle.Material = Enum.Material.Neon
		particle.BrickColor = BrickColor.new(color or "White")
		particle.Color = typeof(color) == "Color3" and color or particle.Color
		particle.Position = position + Vector3.new(
			math.random(-2, 2), math.random(0, 3), math.random(-2, 2)
		)
		particle.Anchored = false
		particle.CanCollide = false
		particle.AssemblyLinearVelocity = Vector3.new(
			math.random(-1, 1) * (speed or 20),
			math.random(10, 30),
			math.random(-1, 1) * (speed or 20)
		)
		particle.Parent = workspace

		-- Fade out and destroy
		Debris:AddItem(particle, 1.5)
		task.spawn(function()
			for i = 1, 15 do
				task.wait(0.1)
				particle.Transparency = i / 15
				particle.Size = particle.Size * 0.9
			end
		end)
	end
end

---------------------------------------------------------------------------
-- Ring wave effect
---------------------------------------------------------------------------
local function createRingWave(position, color, radius)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.3, 2, 2)
	ring.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	ring.Material = Enum.Material.Neon
	ring.Color = color or Color3.fromRGB(255, 255, 255)
	ring.Anchored = true
	ring.CanCollide = false
	ring.Transparency = 0.3
	ring.Parent = workspace

	local targetSize = Vector3.new(0.3, radius * 2, radius * 2)
	local expand = TweenService:Create(ring, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = targetSize,
		Transparency = 1,
	})
	expand:Play()
	expand.Completed:Connect(function()
		ring:Destroy()
	end)
end

---------------------------------------------------------------------------
-- Power aura system
---------------------------------------------------------------------------
local auraAttachments = {} -- [Player] = attachment

local function updatePlayerAura(targetPlayer, powerKey)
	-- Remove old aura
	if auraAttachments[targetPlayer] then
		auraAttachments[targetPlayer]:Destroy()
		auraAttachments[targetPlayer] = nil
	end

	if not powerKey then return end
	if not targetPlayer.Character then return end
	local root = targetPlayer.Character:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local color = PowersConfig.GetRarityColor(powerKey)

	local attachment = Instance.new("Attachment")
	attachment.Name = "PowerAura"
	attachment.Parent = root

	local particles = Instance.new("ParticleEmitter")
	particles.Color = ColorSequence.new(color)
	particles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 0),
	})
	particles.Lifetime = NumberRange.new(0.5, 1)
	particles.Rate = 15
	particles.Speed = NumberRange.new(1, 3)
	particles.SpreadAngle = Vector2.new(180, 180)
	particles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	particles.LightEmission = 0.5
	particles.Parent = attachment

	auraAttachments[targetPlayer] = attachment
end

---------------------------------------------------------------------------
-- Power VFX handlers
---------------------------------------------------------------------------
local vfxHandlers = {
	SuperSpeed = function(char)
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then
			createParticleBurst(root.Position, Color3.fromRGB(255, 255, 0), 15, 10)
		end
	end,

	Invisibility = function(char)
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then
			createParticleBurst(root.Position, Color3.fromRGB(200, 200, 255), 20, 5)
		end
	end,

	ExplosionPunch = function(char)
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then
			local pos = root.Position + root.CFrame.LookVector * 5
			createRingWave(pos, Color3.fromRGB(255, 100, 0), 20)
			createParticleBurst(pos, Color3.fromRGB(255, 150, 0), 30, 25)
			startScreenShake(2, 0.5)
		end
	end,

	PullPlayers = function(char)
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then
			createRingWave(root.Position, Color3.fromRGB(150, 0, 255), 35)
		end
	end,

	FreezeNearby = function(char)
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then
			createRingWave(root.Position, Color3.fromRGB(100, 200, 255), 25)
			createParticleBurst(root.Position, Color3.fromRGB(150, 220, 255), 25, 15)
		end
	end,

	TeleportDash = function(char)
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then
			createParticleBurst(root.Position, Color3.fromRGB(0, 255, 200), 10, 8)
		end
	end,

	Shockwave = function(char)
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then
			createRingWave(root.Position, Color3.fromRGB(200, 200, 255), 30)
			startScreenShake(1.5, 0.4)
		end
	end,

	Shield = function(char)
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then
			-- Create a temporary shield sphere
			local shield = Instance.new("Part")
			shield.Shape = Enum.PartType.Ball
			shield.Size = Vector3.new(10, 10, 10)
			shield.Position = root.Position
			shield.Material = Enum.Material.ForceField
			shield.BrickColor = BrickColor.new("Cyan")
			shield.Transparency = 0.6
			shield.Anchored = true
			shield.CanCollide = false
			shield.Parent = workspace

			-- Follow player for duration
			local conn
			conn = RunService.Heartbeat:Connect(function()
				if root and root.Parent then
					shield.Position = root.Position
				else
					shield:Destroy()
					conn:Disconnect()
				end
			end)

			task.delay(5, function()
				conn:Disconnect()
				local fade = TweenService:Create(shield, TweenInfo.new(0.5), { Transparency = 1 })
				fade:Play()
				fade.Completed:Connect(function() shield:Destroy() end)
			end)
		end
	end,

	SuperJump = function(char)
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then
			createParticleBurst(root.Position, Color3.fromRGB(100, 255, 100), 15, 10)
		end
	end,

	TimeSlow = function(char)
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then
			createRingWave(root.Position, Color3.fromRGB(200, 150, 255), 30)
		end
	end,

	Earthquake = function(char)
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then
			createRingWave(root.Position, Color3.fromRGB(200, 100, 50), 40)
			startScreenShake(3, 0.8)
			createParticleBurst(root.Position, Color3.fromRGB(150, 100, 50), 30, 20)
		end
	end,

	PowerSteal = function(char)
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then
			createParticleBurst(root.Position, Color3.fromRGB(255, 200, 0), 20, 15)
		end
	end,
}

---------------------------------------------------------------------------
-- Event listeners
---------------------------------------------------------------------------
UsePower.OnClientEvent:Connect(function(targetPlayer, powerKey)
	if not targetPlayer or not targetPlayer.Character then return end
	local handler = vfxHandlers[powerKey]
	if handler then
		handler(targetPlayer.Character)
	end
end)

PowerChanged.OnClientEvent:Connect(function(targetPlayerOrKey, maybeKey)
	-- Handle both (player, key) and (key) signatures
	if typeof(targetPlayerOrKey) == "Instance" then
		updatePlayerAura(targetPlayerOrKey, maybeKey)
	end
end)

StealSuccess.OnClientEvent:Connect(function(attacker, victim, powerKey)
	if not attacker or not victim then return end

	-- Steal VFX: line of particles from victim to attacker
	if attacker.Character and victim.Character then
		local aRoot = attacker.Character:FindFirstChild("HumanoidRootPart")
		local vRoot = victim.Character:FindFirstChild("HumanoidRootPart")
		if aRoot and vRoot then
			local color = PowersConfig.GetRarityColor(powerKey)
			for i = 0, 1, 0.1 do
				local pos = vRoot.Position:Lerp(aRoot.Position, i)
				task.delay(i * 0.3, function()
					createParticleBurst(pos, color, 3, 5)
				end)
			end
		end
	end
end)

-- Clean up auras when players leave
Players.PlayerRemoving:Connect(function(p)
	if auraAttachments[p] then
		auraAttachments[p]:Destroy()
		auraAttachments[p] = nil
	end
end)
