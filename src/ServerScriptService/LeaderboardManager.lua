--[[
	LeaderboardManager (Script)
	Place in: ServerScriptService > LeaderboardManager

	Tracks per-player stats: Steals, SurvivalTime, Wins.
	Creates leaderstats so the default Roblox leaderboard shows them.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))

local LeaderboardManager = {}

---------------------------------------------------------------------------
-- Per-player stat creation
---------------------------------------------------------------------------
local function createLeaderstats(player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	ls.Parent = player

	local steals = Instance.new("IntValue")
	steals.Name = GameConfig.STAT_STEALS
	steals.Value = 0
	steals.Parent = ls

	local survival = Instance.new("IntValue")
	survival.Name = GameConfig.STAT_SURVIVAL
	survival.Value = 0
	survival.Parent = ls

	local wins = Instance.new("IntValue")
	wins.Name = GameConfig.STAT_WINS
	wins.Value = 0
	wins.Parent = ls
end

---------------------------------------------------------------------------
-- Public API
---------------------------------------------------------------------------
function LeaderboardManager.RecordSteal(player)
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		local s = ls:FindFirstChild(GameConfig.STAT_STEALS)
		if s then
			s.Value = s.Value + 1
		end
	end
end

function LeaderboardManager.RecordWin(player)
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		local w = ls:FindFirstChild(GameConfig.STAT_WINS)
		if w then
			w.Value = w.Value + 1
		end
	end
end

function LeaderboardManager.GetSteals(player)
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		local s = ls:FindFirstChild(GameConfig.STAT_STEALS)
		if s then return s.Value end
	end
	return 0
end

function LeaderboardManager.ResetStats(player)
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		for _, stat in ipairs(ls:GetChildren()) do
			stat.Value = 0
		end
	end
end

---------------------------------------------------------------------------
-- Survival timer: +1 every second the player is alive
---------------------------------------------------------------------------
local alivePlayers = {}

local function onCharacterAdded(player, character)
	alivePlayers[player] = true
	local hum = character:WaitForChild("Humanoid")
	hum.Died:Connect(function()
		alivePlayers[player] = nil
	end)
end

local survivalAccum = 0
RunService.Heartbeat:Connect(function(dt)
	survivalAccum = survivalAccum + dt
	if survivalAccum >= 1 then
		survivalAccum = survivalAccum - 1
		for player, _ in pairs(alivePlayers) do
			if player.Parent then
				local ls = player:FindFirstChild("leaderstats")
				if ls then
					local sv = ls:FindFirstChild(GameConfig.STAT_SURVIVAL)
					if sv then
						sv.Value = sv.Value + 1
					end
				end
			else
				alivePlayers[player] = nil
			end
		end
	end
end)

---------------------------------------------------------------------------
-- Connections
---------------------------------------------------------------------------
local function onPlayerAdded(player)
	createLeaderstats(player)
	player.CharacterAdded:Connect(function(char)
		onCharacterAdded(player, char)
	end)
	if player.Character then
		onCharacterAdded(player, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player)
	alivePlayers[player] = nil
end)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, p)
end

-- Expose globally for other server scripts
_G.LeaderboardManager = LeaderboardManager

return LeaderboardManager
