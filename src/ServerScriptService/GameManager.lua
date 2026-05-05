--[[
	GameManager (Script)
	Place in: ServerScriptService > GameManager

	Manages the round loop, game modes, random events,
	and win conditions.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))
local PowersConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("PowersConfig"))

local Events = ReplicatedStorage:WaitForChild("Events")

-- Create game-state events
local function getOrCreate(parent, className, name)
	local obj = parent:FindFirstChild(name)
	if not obj then
		obj = Instance.new(className)
		obj.Name = name
		obj.Parent = parent
	end
	return obj
end

local RoundInfo       = getOrCreate(Events, "RemoteEvent", "RoundInfo")
local RandomEvent     = getOrCreate(Events, "RemoteEvent", "RandomEvent")
local GameModeChanged = getOrCreate(Events, "RemoteEvent", "GameModeChanged")
local Notification    = Events:WaitForChild("Notification")

-- Game state values (replicated via a Folder in ReplicatedStorage)
local GameState = getOrCreate(ReplicatedStorage, "Folder", "GameState")
local RoundTimerVal = getOrCreate(GameState, "NumberValue", "RoundTimer")
local CurrentModeVal = getOrCreate(GameState, "StringValue", "CurrentMode")
local CurrentEventVal = getOrCreate(GameState, "StringValue", "CurrentEvent")
local IsIntermissionVal = getOrCreate(GameState, "BoolValue", "IsIntermission")

RoundTimerVal.Value = GameConfig.ROUND_TIME
CurrentModeVal.Value = GameConfig.DEFAULT_MODE
CurrentEventVal.Value = ""
IsIntermissionVal.Value = true

---------------------------------------------------------------------------
-- Random Event System
---------------------------------------------------------------------------
local activeEvent = nil
local eventEndTick = 0

local function clearEvent()
	if activeEvent == "LowGravity" then
		workspace.Gravity = 196.2
	elseif activeEvent == "DoubleSpeed" then
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Character then
				local h = p.Character:FindFirstChildOfClass("Humanoid")
				if h then h.WalkSpeed = 16 end
			end
		end
	elseif activeEvent == "GiantMode" then
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Character then
				local h = p.Character:FindFirstChildOfClass("Humanoid")
				if h then
					h.HeadScale.Value = 1
					h.BodyDepthScale.Value = 1
					h.BodyWidthScale.Value = 1
					h.BodyHeightScale.Value = 1
				end
			end
		end
	end
	activeEvent = nil
	CurrentEventVal.Value = ""
	RandomEvent:FireAllClients("", 0)
end

local function triggerRandomEvent()
	if not GameConfig.EVENTS_ENABLED then return end

	local eventName = GameConfig.EVENTS[math.random(#GameConfig.EVENTS)]
	activeEvent = eventName
	eventEndTick = tick() + GameConfig.EVENT_DURATION
	CurrentEventVal.Value = eventName

	-- Apply effect
	if eventName == "LowGravity" then
		workspace.Gravity = 60
	elseif eventName == "PowerFrenzy" then
		-- Give everyone a new power every 5 seconds (handled in loop below)
	elseif eventName == "DoubleSpeed" then
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Character then
				local h = p.Character:FindFirstChildOfClass("Humanoid")
				if h then h.WalkSpeed = 32 end
			end
		end
	elseif eventName == "GiantMode" then
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Character then
				local h = p.Character:FindFirstChildOfClass("Humanoid")
				if h then
					-- Scale up using Humanoid description scales
					local function scaleVal(name, val)
						local sv = h:FindFirstChild(name)
						if sv then sv.Value = val end
					end
					scaleVal("HeadScale", 2)
					scaleVal("BodyDepthScale", 2)
					scaleVal("BodyWidthScale", 2)
					scaleVal("BodyHeightScale", 2)
				end
			end
		end
	end

	-- Notify everyone
	local displayNames = {
		LowGravity = "LOW GRAVITY!",
		PowerFrenzy = "POWER FRENZY!",
		DoubleSpeed = "DOUBLE SPEED!",
		GiantMode = "GIANT MODE!",
	}
	local display = displayNames[eventName] or eventName
	RandomEvent:FireAllClients(display, GameConfig.EVENT_DURATION)
	for _, p in ipairs(Players:GetPlayers()) do
		Notification:FireClient(p, "Random Event: " .. display, Color3.fromRGB(255, 200, 0))
	end
end

---------------------------------------------------------------------------
-- Win condition checkers
---------------------------------------------------------------------------
local function checkWinFFA()
	-- FFA: most steals at end of round wins
	local bestPlayer = nil
	local bestSteals = -1
	local LM = _G.LeaderboardManager
	if not LM then return end

	for _, p in ipairs(Players:GetPlayers()) do
		local steals = LM.GetSteals(p)
		if steals > bestSteals then
			bestSteals = steals
			bestPlayer = p
		end
	end
	if bestPlayer then
		LM.RecordWin(bestPlayer)
		for _, p in ipairs(Players:GetPlayers()) do
			if p == bestPlayer then
				Notification:FireClient(p, "YOU WON THE ROUND!", Color3.fromRGB(255, 215, 0))
			else
				Notification:FireClient(p, bestPlayer.Name .. " won the round!", Color3.fromRGB(200, 200, 200))
			end
		end
	end
end

local function checkWinLastPower()
	-- Last player alive with a power wins
	local alivePlayers = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			local h = p.Character:FindFirstChildOfClass("Humanoid")
			if h and h.Health > 0 then
				table.insert(alivePlayers, p)
			end
		end
	end
	if #alivePlayers == 1 then
		local winner = alivePlayers[1]
		local LM = _G.LeaderboardManager
		if LM then LM.RecordWin(winner) end
		for _, p in ipairs(Players:GetPlayers()) do
			Notification:FireClient(p, winner.Name .. " is the LAST PLAYER STANDING!", Color3.fromRGB(255, 215, 0))
		end
		return true -- round ends early
	end
	return false
end

---------------------------------------------------------------------------
-- Power Frenzy sub-loop
---------------------------------------------------------------------------
local frenzyAccum = 0

---------------------------------------------------------------------------
-- Main Round Loop
---------------------------------------------------------------------------
local function runRound()
	local mode = CurrentModeVal.Value
	local timeLeft = GameConfig.ROUND_TIME
	RoundTimerVal.Value = timeLeft

	-- Next random event timer
	local nextEventIn = math.random(
		GameConfig.EVENT_INTERVAL.Min,
		GameConfig.EVENT_INTERVAL.Max
	)

	-- Broadcast round start
	RoundInfo:FireAllClients("RoundStart", mode, timeLeft)
	GameModeChanged:FireAllClients(mode)

	frenzyAccum = 0

	while timeLeft > 0 do
		task.wait(1)
		timeLeft = timeLeft - 1
		RoundTimerVal.Value = timeLeft
		RoundInfo:FireAllClients("Timer", mode, timeLeft)

		-- Random events
		nextEventIn = nextEventIn - 1
		if nextEventIn <= 0 and not activeEvent then
			triggerRandomEvent()
			nextEventIn = math.random(
				GameConfig.EVENT_INTERVAL.Min,
				GameConfig.EVENT_INTERVAL.Max
			)
		end

		-- Clear expired event
		if activeEvent and tick() >= eventEndTick then
			clearEvent()
		end

		-- Power Frenzy: give a new power every 5 seconds
		if activeEvent == "PowerFrenzy" then
			frenzyAccum = frenzyAccum + 1
			if frenzyAccum >= 5 then
				frenzyAccum = 0
				local PM = _G.PowerManager
				if PM then
					for _, p in ipairs(Players:GetPlayers()) do
						PM.AssignPower(p)
					end
				end
			end
		end

		-- Last Power Standing check
		if mode == GameConfig.MODE_LAST_POWER then
			if checkWinLastPower() then
				break
			end
		end
	end

	-- Clear any active event
	if activeEvent then
		clearEvent()
	end

	-- Determine winner
	if mode == GameConfig.MODE_FFA or mode == GameConfig.MODE_TEAMS then
		checkWinFFA()
	end

	RoundInfo:FireAllClients("RoundEnd", mode, 0)
end

local function intermission()
	IsIntermissionVal.Value = true
	RoundInfo:FireAllClients("Intermission", "", GameConfig.INTERMISSION_TIME)

	for _, p in ipairs(Players:GetPlayers()) do
		Notification:FireClient(p, "Next round starting in " .. GameConfig.INTERMISSION_TIME .. "s...", Color3.fromRGB(200, 200, 255))
	end

	task.wait(GameConfig.INTERMISSION_TIME)

	-- Cycle game mode randomly for variety
	local modes = { GameConfig.MODE_FFA, GameConfig.MODE_LAST_POWER }
	CurrentModeVal.Value = modes[math.random(#modes)]
	IsIntermissionVal.Value = false
end

---------------------------------------------------------------------------
-- Fall-death detection
---------------------------------------------------------------------------
RunService.Heartbeat:Connect(function()
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			local root = player.Character:FindFirstChild("HumanoidRootPart")
			local hum = player.Character:FindFirstChildOfClass("Humanoid")
			if root and hum and root.Position.Y < GameConfig.KILL_ON_FALL_Y then
				hum.Health = 0
			end
		end
	end
end)

---------------------------------------------------------------------------
-- Game Loop (runs forever)
---------------------------------------------------------------------------
task.spawn(function()
	-- Wait for at least 1 player
	while #Players:GetPlayers() == 0 do
		task.wait(1)
	end
	task.wait(3) -- brief delay on first start

	while true do
		intermission()
		runRound()
	end
end)
