--[[
	CombatSystem (Script)
	Place in: ServerScriptService > CombatSystem

	Handles melee tagging (steal attempts) via proximity detection
	and the client-fired StealAttempt event.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))

-- Wait for PowerManager to initialise
local Events = ReplicatedStorage:WaitForChild("Events")
local StealRequest = Events:WaitForChild("StealAttempt")
local StealSuccess = Events:WaitForChild("StealSuccess")
local Notification = Events:WaitForChild("Notification")

-- Steal cooldown tracker (separate from power cooldown)
local stealCooldowns = {} -- [Player] = tick

---------------------------------------------------------------------------
-- Client requests a steal (player clicks / taps near another player)
---------------------------------------------------------------------------
StealRequest.OnServerEvent:Connect(function(attacker, targetPlayer)
	-- Validate
	if not attacker or not targetPlayer then return end
	if not attacker.Character or not targetPlayer.Character then return end
	if attacker == targetPlayer then return end

	-- Cooldown check
	if (stealCooldowns[attacker] or 0) > tick() then
		return
	end
	stealCooldowns[attacker] = tick() + GameConfig.STEAL_COOLDOWN

	-- Distance check (anti-exploit)
	local aRoot = attacker.Character:FindFirstChild("HumanoidRootPart")
	local vRoot = targetPlayer.Character:FindFirstChild("HumanoidRootPart")
	if not aRoot or not vRoot then return end

	local dist = (aRoot.Position - vRoot.Position).Magnitude
	if dist > GameConfig.STEAL_RANGE * 1.5 then
		-- Too far; possible exploit, ignore silently
		return
	end

	-- Delegate to PowerManager
	local PowerManager = _G.PowerManager
	if PowerManager then
		local success = PowerManager.TrySteal(attacker, targetPlayer)
		if success then
			-- Fire leaderboard update
			local LeaderboardManager = _G.LeaderboardManager
			if LeaderboardManager then
				LeaderboardManager.RecordSteal(attacker)
			end
		end
	end
end)

---------------------------------------------------------------------------
-- Server-side proximity auto-tag (optional: runs every frame for nearby checks)
-- This provides a secondary "bump into someone to steal" mechanic
---------------------------------------------------------------------------
local BUMP_RANGE = GameConfig.STEAL_RANGE * 0.6 -- tighter range for auto-tag
local bumpCooldowns = {}

RunService.Heartbeat:Connect(function()
	local players = Players:GetPlayers()
	for i = 1, #players do
		local pA = players[i]
		if not pA.Character then continue end
		local rootA = pA.Character:FindFirstChild("HumanoidRootPart")
		if not rootA then continue end

		for j = i + 1, #players do
			local pB = players[j]
			if not pB.Character then continue end
			local rootB = pB.Character:FindFirstChild("HumanoidRootPart")
			if not rootB then continue end

			local dist = (rootA.Position - rootB.Position).Magnitude
			if dist <= BUMP_RANGE then
				-- Check bump cooldown for this pair
				local pairKey = pA.UserId < pB.UserId
					and (pA.UserId .. "_" .. pB.UserId)
					or  (pB.UserId .. "_" .. pA.UserId)

				if (bumpCooldowns[pairKey] or 0) > tick() then
					continue
				end
				bumpCooldowns[pairKey] = tick() + GameConfig.STEAL_COOLDOWN * 2

				-- Random who steals (whoever is moving faster "tags" the other)
				local speedA = rootA.AssemblyLinearVelocity.Magnitude
				local speedB = rootB.AssemblyLinearVelocity.Magnitude
				local attacker, victim
				if speedA >= speedB then
					attacker, victim = pA, pB
				else
					attacker, victim = pB, pA
				end

				local PowerManager = _G.PowerManager
				if PowerManager then
					local success = PowerManager.TrySteal(attacker, victim)
					if success then
						local LeaderboardManager = _G.LeaderboardManager
						if LeaderboardManager then
							LeaderboardManager.RecordSteal(attacker)
						end
					end
				end
			end
		end
	end
end)

---------------------------------------------------------------------------
-- Cleanup
---------------------------------------------------------------------------
Players.PlayerRemoving:Connect(function(player)
	stealCooldowns[player] = nil
end)
