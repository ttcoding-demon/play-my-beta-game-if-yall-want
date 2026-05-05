--[[
	GameConfig (ModuleScript)
	Place in: ReplicatedStorage > Modules > GameConfig

	Global game settings and constants.
]]

local GameConfig = {}

-- General
GameConfig.GAME_NAME = "Steal a Power"
GameConfig.MAX_PLAYERS = 20

-- Combat / Stealing
GameConfig.STEAL_RANGE = 8             -- studs; how close you need to be to tag someone
GameConfig.STEAL_COOLDOWN = 1.5        -- seconds between steal attempts
GameConfig.HIT_DAMAGE = 0              -- no HP damage; stealing IS the attack
GameConfig.KILL_ON_FALL_Y = -50        -- Y position below which a player is "dead"

-- Respawn
GameConfig.RESPAWN_TIME = 3            -- seconds before respawn
GameConfig.SPAWN_PROTECTION = 2        -- seconds of invincibility after spawn

-- Game Modes
GameConfig.MODE_FFA = "FreeForAll"
GameConfig.MODE_LAST_POWER = "LastPowerStanding"
GameConfig.MODE_TEAMS = "Teams"
GameConfig.MODE_BOSS = "BossMode"

GameConfig.DEFAULT_MODE = GameConfig.MODE_FFA

-- Round settings
GameConfig.ROUND_TIME = 180            -- seconds per round
GameConfig.INTERMISSION_TIME = 15      -- seconds between rounds

-- Random Events
GameConfig.EVENTS_ENABLED = true
GameConfig.EVENT_INTERVAL = { Min = 30, Max = 60 }
GameConfig.EVENTS = {
	"LowGravity",
	"PowerFrenzy",      -- everyone gets a new power every 5 seconds
	"DoubleSpeed",
	"GiantMode",
}
GameConfig.EVENT_DURATION = 15         -- seconds

-- Leaderboard
GameConfig.STAT_STEALS = "Steals"
GameConfig.STAT_SURVIVAL = "SurvivalTime"
GameConfig.STAT_WINS = "Wins"

-- Map
GameConfig.MAP_NAMES = {
	"FloatingIslands",
	"CityRooftops",
	"LavaArena",
}

return GameConfig
