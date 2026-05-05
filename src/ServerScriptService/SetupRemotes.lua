--[[
	SetupRemotes (Script)
	Place in: ServerScriptService > SetupRemotes
	Priority: Run FIRST (set RunContext or just ensure it's the first script)

	Creates all RemoteEvents and RemoteFunctions used by the game
	so they're available before any other script tries to access them.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local function getOrCreate(parent, className, name)
	local obj = parent:FindFirstChild(name)
	if not obj then
		obj = Instance.new(className)
		obj.Name = name
		obj.Parent = parent
	end
	return obj
end

-- Events folder
local Events = getOrCreate(ReplicatedStorage, "Folder", "Events")

-- Remote Events
local remoteEvents = {
	"PowerChanged",
	"UsePower",
	"StealAttempt",
	"StealSuccess",
	"ShieldActive",
	"CooldownUpdate",
	"Notification",
	"RoundInfo",
	"RandomEvent",
	"GameModeChanged",
}

for _, name in ipairs(remoteEvents) do
	getOrCreate(Events, "RemoteEvent", name)
end

-- Remote Functions
getOrCreate(Events, "RemoteFunction", "GetPower")

-- Game State folder
local GameState = getOrCreate(ReplicatedStorage, "Folder", "GameState")
getOrCreate(GameState, "NumberValue", "RoundTimer")
getOrCreate(GameState, "StringValue", "CurrentMode")
getOrCreate(GameState, "StringValue", "CurrentEvent")
getOrCreate(GameState, "BoolValue", "IsIntermission")

print("[SetupRemotes] All remotes and game state values created!")
