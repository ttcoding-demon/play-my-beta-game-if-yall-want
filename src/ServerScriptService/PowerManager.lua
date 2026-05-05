--[[
	PowerManager (Script)
	Place in: ServerScriptService > PowerManager

	Manages power assignment, stealing, cooldowns, shield blocking,
	and broadcasts changes to clients.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PowersConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("PowersConfig"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))

---------------------------------------------------------------------------
-- Remote Events (created at runtime)
---------------------------------------------------------------------------
local function getOrCreate(parent, className, name)
	local obj = parent:FindFirstChild(name)
	if not obj then
		obj = Instance.new(className)
		obj.Name = name
		obj.Parent = parent
	end
	return obj
end

local Events = getOrCreate(ReplicatedStorage, "Folder", "Events")

local PowerChanged    = getOrCreate(Events, "RemoteEvent",    "PowerChanged")
local UsePower        = getOrCreate(Events, "RemoteEvent",    "UsePower")
local StealAttempt    = getOrCreate(Events, "RemoteEvent",    "StealAttempt")
local StealSuccess    = getOrCreate(Events, "RemoteEvent",    "StealSuccess")
local ShieldActive    = getOrCreate(Events, "RemoteEvent",    "ShieldActive")
local CooldownUpdate  = getOrCreate(Events, "RemoteEvent",    "CooldownUpdate")
local Notification    = getOrCreate(Events, "RemoteEvent",    "Notification")
local GetPower        = getOrCreate(Events, "RemoteFunction", "GetPower")

---------------------------------------------------------------------------
-- State
---------------------------------------------------------------------------
local playerPowers   = {}   -- [Player] = powerKey (string)
local playerCooldowns = {}  -- [Player] = endTick
local playerShields  = {}   -- [Player] = endTick (shield expiry)
local spawnProtection = {}  -- [Player] = endTick

local PowerManager = {}

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
function PowerManager.AssignPower(player, powerKey)
	powerKey = powerKey or PowersConfig.GetRandomPowerKey()
	playerPowers[player] = powerKey
	playerCooldowns[player] = 0
	PowerChanged:FireClient(player, powerKey)
	-- Let everyone know for VFX aura
	PowerChanged:FireAllClients(player, powerKey)
end

function PowerManager.GetPlayerPower(player)
	return playerPowers[player]
end

function PowerManager.IsOnCooldown(player)
	return (playerCooldowns[player] or 0) > tick()
end

function PowerManager.StartCooldown(player)
	local key = playerPowers[player]
	if not key then return end
	local cfg = PowersConfig.GetPower(key)
	if not cfg then return end
	playerCooldowns[player] = tick() + cfg.Cooldown
	CooldownUpdate:FireClient(player, cfg.Cooldown)
end

function PowerManager.HasShield(player)
	return (playerShields[player] or 0) > tick()
end

function PowerManager.ActivateShield(player, duration)
	playerShields[player] = tick() + duration
	ShieldActive:FireClient(player, duration)
end

function PowerManager.SetSpawnProtection(player)
	spawnProtection[player] = tick() + GameConfig.SPAWN_PROTECTION
end

function PowerManager.HasSpawnProtection(player)
	return (spawnProtection[player] or 0) > tick()
end

---------------------------------------------------------------------------
-- Steal logic
---------------------------------------------------------------------------
function PowerManager.TrySteal(attacker, victim)
	if not attacker.Character or not victim.Character then return false end
	if PowerManager.HasSpawnProtection(victim) then
		Notification:FireClient(attacker, "That player has spawn protection!", Color3.fromRGB(255, 200, 0))
		return false
	end

	-- Shield blocks the steal
	if PowerManager.HasShield(victim) then
		playerShields[victim] = 0
		Notification:FireClient(victim, "Your shield blocked a steal!", Color3.fromRGB(0, 200, 255))
		Notification:FireClient(attacker, "Their shield blocked your steal!", Color3.fromRGB(255, 100, 100))
		StealAttempt:FireAllClients(attacker, victim, false)
		return false
	end

	local stolenKey = playerPowers[victim]
	if not stolenKey then return false end

	-- Attacker gets victim's power
	local attackerOldKey = playerPowers[attacker]
	PowerManager.AssignPower(attacker, stolenKey)

	-- Victim gets a new random power (reset on steal)
	PowerManager.AssignPower(victim, PowersConfig.GetRandomPowerKey())

	-- Notify
	local powerName = PowersConfig.GetPower(stolenKey).Name
	Notification:FireClient(attacker, "You stole " .. powerName .. "!", Color3.fromRGB(0, 255, 100))
	Notification:FireClient(victim, attacker.Name .. " stole your " .. powerName .. "!", Color3.fromRGB(255, 80, 80))
	StealSuccess:FireAllClients(attacker, victim, stolenKey)

	return true
end

---------------------------------------------------------------------------
-- Power usage (activate ability)
---------------------------------------------------------------------------
function PowerManager.ActivatePower(player)
	local key = playerPowers[player]
	if not key then return end
	if PowerManager.IsOnCooldown(player) then return end

	local cfg = PowersConfig.GetPower(key)
	if not cfg then return end

	local char = player.Character
	if not char then return end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	local rootPart = char:FindFirstChild("HumanoidRootPart")
	if not humanoid or not rootPart then return end

	PowerManager.StartCooldown(player)

	-- ---- Handle each power ----
	if key == "SuperSpeed" then
		local originalSpeed = humanoid.WalkSpeed
		humanoid.WalkSpeed = 16 * cfg.Params.SpeedMultiplier
		task.delay(cfg.Duration, function()
			if humanoid and humanoid.Parent then
				humanoid.WalkSpeed = originalSpeed
			end
		end)

	elseif key == "Invisibility" then
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				part.Transparency = cfg.Params.Transparency
			elseif part:IsA("Decal") or part:IsA("Texture") then
				part.Transparency = cfg.Params.Transparency
			end
		end
		task.delay(cfg.Duration, function()
			if char and char.Parent then
				for _, part in ipairs(char:GetDescendants()) do
					if part:IsA("BasePart") then
						if part.Name == "HumanoidRootPart" then
							part.Transparency = 1
						else
							part.Transparency = 0
						end
					elseif part:IsA("Decal") or part:IsA("Texture") then
						part.Transparency = 0
					end
				end
			end
		end)

	elseif key == "ExplosionPunch" then
		local explosion = Instance.new("Explosion")
		explosion.Position = rootPart.Position + rootPart.CFrame.LookVector * 5
		explosion.BlastRadius = cfg.Params.Radius
		explosion.BlastPressure = 0 -- no destruction
		explosion.Parent = workspace
		-- Knockback nearby players
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and other.Character then
				local otherRoot = other.Character:FindFirstChild("HumanoidRootPart")
				if otherRoot then
					local dist = (otherRoot.Position - explosion.Position).Magnitude
					if dist <= cfg.Params.Radius then
						local dir = (otherRoot.Position - rootPart.Position).Unit
						otherRoot.AssemblyLinearVelocity = dir * cfg.Params.Knockback + Vector3.new(0, 40, 0)
					end
				end
			end
		end

	elseif key == "PullPlayers" then
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and other.Character then
				local otherRoot = other.Character:FindFirstChild("HumanoidRootPart")
				if otherRoot then
					local dist = (otherRoot.Position - rootPart.Position).Magnitude
					if dist <= cfg.Params.Radius then
						local dir = (rootPart.Position - otherRoot.Position).Unit
						otherRoot.AssemblyLinearVelocity = dir * cfg.Params.Force + Vector3.new(0, 20, 0)
					end
				end
			end
		end

	elseif key == "FreezeNearby" then
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and other.Character then
				local otherRoot = other.Character:FindFirstChild("HumanoidRootPart")
				local otherHum = other.Character:FindFirstChildOfClass("Humanoid")
				if otherRoot and otherHum then
					local dist = (otherRoot.Position - rootPart.Position).Magnitude
					if dist <= cfg.Params.Radius then
						local anchor = otherRoot.Anchored
						otherRoot.Anchored = true
						otherHum.WalkSpeed = 0
						otherHum.JumpPower = 0
						Notification:FireClient(other, "You've been frozen!", Color3.fromRGB(100, 200, 255))
						task.delay(cfg.Duration, function()
							if otherRoot and otherRoot.Parent then
								otherRoot.Anchored = anchor
							end
							if otherHum and otherHum.Parent then
								otherHum.WalkSpeed = 16
								otherHum.JumpPower = 50
							end
						end)
					end
				end
			end
		end

	elseif key == "TeleportDash" then
		local destination = rootPart.Position + rootPart.CFrame.LookVector * cfg.Params.Distance
		rootPart.CFrame = CFrame.new(destination) * (rootPart.CFrame - rootPart.CFrame.Position)

	elseif key == "Shockwave" then
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and other.Character then
				local otherRoot = other.Character:FindFirstChild("HumanoidRootPart")
				if otherRoot then
					local dist = (otherRoot.Position - rootPart.Position).Magnitude
					if dist <= cfg.Params.Radius then
						local dir = (otherRoot.Position - rootPart.Position).Unit
						otherRoot.AssemblyLinearVelocity = dir * cfg.Params.Knockback + Vector3.new(0, 50, 0)
					end
				end
			end
		end

	elseif key == "Shield" then
		PowerManager.ActivateShield(player, cfg.Duration)
		Notification:FireClient(player, "Shield activated!", Color3.fromRGB(0, 200, 255))

	elseif key == "SuperJump" then
		humanoid.JumpPower = 50 * cfg.Params.JumpMultiplier
		humanoid.Jump = true
		task.delay(0.5, function()
			if humanoid and humanoid.Parent then
				humanoid.JumpPower = 50
			end
		end)

	elseif key == "TimeSlow" then
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and other.Character then
				local otherRoot = other.Character:FindFirstChild("HumanoidRootPart")
				local otherHum = other.Character:FindFirstChildOfClass("Humanoid")
				if otherRoot and otherHum then
					local dist = (otherRoot.Position - rootPart.Position).Magnitude
					if dist <= cfg.Params.Radius then
						local origSpeed = otherHum.WalkSpeed
						otherHum.WalkSpeed = origSpeed * cfg.Params.SlowMultiplier
						Notification:FireClient(other, "Time slowed around you!", Color3.fromRGB(200, 150, 255))
						task.delay(cfg.Duration, function()
							if otherHum and otherHum.Parent then
								otherHum.WalkSpeed = 16
							end
						end)
					end
				end
			end
		end

	elseif key == "Earthquake" then
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and other.Character then
				local otherRoot = other.Character:FindFirstChild("HumanoidRootPart")
				local otherHum = other.Character:FindFirstChildOfClass("Humanoid")
				if otherRoot and otherHum then
					local dist = (otherRoot.Position - rootPart.Position).Magnitude
					if dist <= cfg.Params.Radius then
						-- Ragdoll / stun: sit them and launch slightly
						otherHum.Sit = true
						otherRoot.AssemblyLinearVelocity = Vector3.new(
							math.random(-20, 20), 30, math.random(-20, 20)
						)
						Notification:FireClient(other, "Earthquake!", Color3.fromRGB(200, 100, 50))
						task.delay(cfg.Params.StunDuration, function()
							if otherHum and otherHum.Parent then
								otherHum.Sit = false
							end
						end)
					end
				end
			end
		end

	elseif key == "PowerSteal" then
		-- Ranged steal: find the closest player in front within range
		local bestTarget = nil
		local bestDist = cfg.Params.Range
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and other.Character then
				local otherRoot = other.Character:FindFirstChild("HumanoidRootPart")
				if otherRoot then
					local toTarget = (otherRoot.Position - rootPart.Position)
					local dist = toTarget.Magnitude
					local dot = rootPart.CFrame.LookVector:Dot(toTarget.Unit)
					if dist <= bestDist and dot > 0.5 then
						bestDist = dist
						bestTarget = other
					end
				end
			end
		end
		if bestTarget then
			PowerManager.TrySteal(player, bestTarget)
		else
			Notification:FireClient(player, "No target in range!", Color3.fromRGB(255, 200, 0))
			-- Refund cooldown
			playerCooldowns[player] = 0
			CooldownUpdate:FireClient(player, 0)
		end
	end

	-- Fire VFX event to all clients
	UsePower:FireAllClients(player, key)
end

---------------------------------------------------------------------------
-- Death / Respawn
---------------------------------------------------------------------------
local function onPlayerDeath(player)
	playerShields[player] = nil
	-- Will get a new random power on respawn
end

local function onCharacterAdded(player, character)
	PowerManager.SetSpawnProtection(player)
	PowerManager.AssignPower(player)

	local humanoid = character:WaitForChild("Humanoid")
	humanoid.Died:Connect(function()
		onPlayerDeath(player)
	end)
end

---------------------------------------------------------------------------
-- Connections
---------------------------------------------------------------------------
local function onPlayerAdded(player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		onCharacterAdded(player, player.Character)
	end
end

local function onPlayerRemoving(player)
	playerPowers[player] = nil
	playerCooldowns[player] = nil
	playerShields[player] = nil
	spawnProtection[player] = nil
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

-- Client requests to use their power
UsePower.OnServerEvent:Connect(function(player)
	PowerManager.ActivatePower(player)
end)

-- RemoteFunction: client queries current power
GetPower.OnServerInvoke = function(player)
	return playerPowers[player]
end

-- Expose for other server scripts
_G.PowerManager = PowerManager

return PowerManager
