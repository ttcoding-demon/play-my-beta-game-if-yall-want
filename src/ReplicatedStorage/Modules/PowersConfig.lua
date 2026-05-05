--[[
	PowersConfig (ModuleScript)
	Place in: ReplicatedStorage > Modules > PowersConfig

	Defines every power in the game: stats, cooldowns, descriptions, rarity, and VFX hints.
]]

local PowersConfig = {}

-- Rarity tiers control spawn weighting
PowersConfig.Rarity = {
	Common   = { Weight = 40, Color = Color3.fromRGB(200, 200, 200) },
	Uncommon = { Weight = 25, Color = Color3.fromRGB(0, 200, 0) },
	Rare     = { Weight = 15, Color = Color3.fromRGB(0, 120, 255) },
	Epic     = { Weight = 10, Color = Color3.fromRGB(180, 0, 255) },
	Legendary = { Weight = 5, Color = Color3.fromRGB(255, 200, 0) },
}

--[[
	Each power entry:
		Name        : display name
		Icon        : emoji / texture id for UI
		Description : short tooltip
		Rarity      : key into PowersConfig.Rarity
		Cooldown    : seconds between uses
		Duration    : how long the effect lasts (0 = instant)
		Params      : power-specific numbers consumed by the server handler
]]
PowersConfig.Powers = {
	SuperSpeed = {
		Name        = "Super Speed",
		Icon        = "rbxassetid://0", -- replace with your own icon
		Emoji       = "\u{26A1}",
		Description = "Gain a massive speed boost!",
		Rarity      = "Common",
		Cooldown    = 8,
		Duration    = 3,
		Params      = { SpeedMultiplier = 2.5 },
	},

	Invisibility = {
		Name        = "Invisibility",
		Icon        = "rbxassetid://0",
		Emoji       = "\u{1FAE5}",
		Description = "Turn invisible for a short time.",
		Rarity      = "Uncommon",
		Cooldown    = 12,
		Duration    = 5,
		Params      = { Transparency = 1 },
	},

	ExplosionPunch = {
		Name        = "Explosion Punch",
		Icon        = "rbxassetid://0",
		Emoji       = "\u{1F4A5}",
		Description = "Your next hit causes an explosion!",
		Rarity      = "Rare",
		Cooldown    = 10,
		Duration    = 0,
		Params      = { Radius = 20, Knockback = 80 },
	},

	PullPlayers = {
		Name        = "Gravitational Pull",
		Icon        = "rbxassetid://0",
		Emoji       = "\u{1F9F2}",
		Description = "Pull nearby players toward you.",
		Rarity      = "Uncommon",
		Cooldown    = 14,
		Duration    = 0,
		Params      = { Radius = 35, Force = 60 },
	},

	FreezeNearby = {
		Name        = "Frost Nova",
		Icon        = "rbxassetid://0",
		Emoji       = "\u{1F9CA}",
		Description = "Freeze all nearby players in place.",
		Rarity      = "Rare",
		Cooldown    = 16,
		Duration    = 3,
		Params      = { Radius = 25 },
	},

	TeleportDash = {
		Name        = "Teleport Dash",
		Icon        = "rbxassetid://0",
		Emoji       = "\u{1F6F8}",
		Description = "Instantly teleport forward a short distance.",
		Rarity      = "Common",
		Cooldown    = 6,
		Duration    = 0,
		Params      = { Distance = 50 },
	},

	Shockwave = {
		Name        = "Shockwave",
		Icon        = "rbxassetid://0",
		Emoji       = "\u{1F300}",
		Description = "Send out a shockwave that pushes everyone away.",
		Rarity      = "Uncommon",
		Cooldown    = 12,
		Duration    = 0,
		Params      = { Radius = 30, Knockback = 100 },
	},

	Shield = {
		Name        = "Energy Shield",
		Icon        = "rbxassetid://0",
		Emoji       = "\u{1F6E1}",
		Description = "Block the next incoming steal attempt.",
		Rarity      = "Rare",
		Cooldown    = 18,
		Duration    = 5,
		Params      = {},
	},

	SuperJump = {
		Name        = "Super Jump",
		Icon        = "rbxassetid://0",
		Emoji       = "\u{1F680}",
		Description = "Launch yourself sky-high!",
		Rarity      = "Common",
		Cooldown    = 7,
		Duration    = 0,
		Params      = { JumpMultiplier = 4 },
	},

	TimeSlow = {
		Name        = "Time Warp",
		Icon        = "rbxassetid://0",
		Emoji       = "\u{23F3}",
		Description = "Slow down all nearby players.",
		Rarity      = "Epic",
		Cooldown    = 20,
		Duration    = 4,
		Params      = { Radius = 30, SlowMultiplier = 0.3 },
	},

	Earthquake = {
		Name        = "Earthquake",
		Icon        = "rbxassetid://0",
		Emoji       = "\u{1F30B}",
		Description = "Shake the ground and trip nearby players!",
		Rarity      = "Epic",
		Cooldown    = 22,
		Duration    = 0,
		Params      = { Radius = 40, StunDuration = 2 },
	},

	PowerSteal = {
		Name        = "Power Snatch",
		Icon        = "rbxassetid://0",
		Emoji       = "\u{1F91A}",
		Description = "Steal a power from range without touching!",
		Rarity      = "Legendary",
		Cooldown    = 25,
		Duration    = 0,
		Params      = { Range = 50 },
	},
}

-- Build a list of power keys for random selection
PowersConfig.PowerKeys = {}
for key, _ in pairs(PowersConfig.Powers) do
	table.insert(PowersConfig.PowerKeys, key)
end

-- Weighted random selection based on rarity
function PowersConfig.GetRandomPowerKey()
	local totalWeight = 0
	for _, key in ipairs(PowersConfig.PowerKeys) do
		local power = PowersConfig.Powers[key]
		local rarity = PowersConfig.Rarity[power.Rarity]
		totalWeight = totalWeight + rarity.Weight
	end

	local roll = math.random() * totalWeight
	local cumulative = 0
	for _, key in ipairs(PowersConfig.PowerKeys) do
		local power = PowersConfig.Powers[key]
		local rarity = PowersConfig.Rarity[power.Rarity]
		cumulative = cumulative + rarity.Weight
		if roll <= cumulative then
			return key
		end
	end

	return PowersConfig.PowerKeys[1]
end

function PowersConfig.GetPower(key)
	return PowersConfig.Powers[key]
end

function PowersConfig.GetRarityColor(key)
	local power = PowersConfig.Powers[key]
	if power then
		return PowersConfig.Rarity[power.Rarity].Color
	end
	return Color3.fromRGB(255, 255, 255)
end

return PowersConfig
