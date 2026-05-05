--[[
	MapManager (Script)
	Place in: ServerScriptService > MapManager

	Creates and manages the game map procedurally:
	- Floating Islands with gaps
	- Moving platforms
	- Lava floor hazard
	- Kill bricks
	Spawns are placed on the main platform.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))

---------------------------------------------------------------------------
-- Helper: Create a Part
---------------------------------------------------------------------------
local function makePart(props)
	local part = Instance.new("Part")
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		part[k] = v
	end
	part.Parent = workspace
	return part
end

---------------------------------------------------------------------------
-- Map Folder
---------------------------------------------------------------------------
local mapFolder = Instance.new("Folder")
mapFolder.Name = "GameMap"
mapFolder.Parent = workspace

---------------------------------------------------------------------------
-- Spawn Locations
---------------------------------------------------------------------------
local function createSpawnLocation(position)
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = position
	spawn.Material = Enum.Material.Neon
	spawn.BrickColor = BrickColor.new("White")
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.BottomSurface = Enum.SurfaceType.Smooth
	spawn.CanCollide = true
	spawn.Parent = mapFolder
	return spawn
end

---------------------------------------------------------------------------
-- Build: Main Arena Platform
---------------------------------------------------------------------------
local mainPlatform = makePart({
	Name = "MainPlatform",
	Size = Vector3.new(160, 4, 160),
	Position = Vector3.new(0, 0, 0),
	Material = Enum.Material.SmoothPlastic,
	BrickColor = BrickColor.new("Medium stone grey"),
	Parent = mapFolder,
})

-- Spawn locations on the main platform
local spawnPositions = {
	Vector3.new(-30, 2, -30),
	Vector3.new(30, 2, -30),
	Vector3.new(-30, 2, 30),
	Vector3.new(30, 2, 30),
	Vector3.new(0, 2, 0),
	Vector3.new(-50, 2, 0),
	Vector3.new(50, 2, 0),
	Vector3.new(0, 2, -50),
	Vector3.new(0, 2, 50),
}
for _, pos in ipairs(spawnPositions) do
	createSpawnLocation(pos)
end

---------------------------------------------------------------------------
-- Build: Floating Islands
---------------------------------------------------------------------------
local islands = {}
local islandPositions = {
	{ pos = Vector3.new(120, 30, 0),   size = Vector3.new(40, 5, 40) },
	{ pos = Vector3.new(-120, 25, 0),  size = Vector3.new(35, 5, 35) },
	{ pos = Vector3.new(0, 35, 120),   size = Vector3.new(45, 5, 30) },
	{ pos = Vector3.new(0, 20, -120),  size = Vector3.new(30, 5, 45) },
	{ pos = Vector3.new(90, 45, 90),   size = Vector3.new(25, 5, 25) },
	{ pos = Vector3.new(-90, 40, -90), size = Vector3.new(30, 5, 30) },
	{ pos = Vector3.new(60, 55, -60),  size = Vector3.new(20, 4, 20) },
	{ pos = Vector3.new(-60, 50, 60),  size = Vector3.new(22, 4, 22) },
}

for i, data in ipairs(islandPositions) do
	local island = makePart({
		Name = "Island_" .. i,
		Size = data.size,
		Position = data.pos,
		Material = Enum.Material.Grass,
		BrickColor = BrickColor.new("Bright green"),
		Parent = mapFolder,
	})
	table.insert(islands, island)

	-- Add a ramp / connector on some islands
	if i % 2 == 0 then
		makePart({
			Name = "IslandRamp_" .. i,
			Size = Vector3.new(6, 1, 20),
			CFrame = CFrame.new(data.pos + Vector3.new(0, -3, data.size.Z / 2 + 8))
				* CFrame.Angles(math.rad(-20), 0, 0),
			Material = Enum.Material.Wood,
			BrickColor = BrickColor.new("Brown"),
			Parent = mapFolder,
		})
	end
end

---------------------------------------------------------------------------
-- Build: Moving Platforms
---------------------------------------------------------------------------
local movingPlatforms = {}

local platformDefs = {
	{
		size = Vector3.new(14, 3, 14),
		startPos = Vector3.new(70, 10, 0),
		endPos = Vector3.new(70, 10, 80),
		speed = 15,
		material = Enum.Material.Neon,
		color = BrickColor.new("Cyan"),
	},
	{
		size = Vector3.new(12, 3, 12),
		startPos = Vector3.new(-70, 15, -20),
		endPos = Vector3.new(-70, 15, 60),
		speed = 12,
		material = Enum.Material.Neon,
		color = BrickColor.new("Lime green"),
	},
	{
		size = Vector3.new(10, 3, 10),
		startPos = Vector3.new(0, 20, 70),
		endPos = Vector3.new(60, 40, 70),
		speed = 10,
		material = Enum.Material.Neon,
		color = BrickColor.new("New Yeller"),
	},
	{
		size = Vector3.new(16, 3, 8),
		startPos = Vector3.new(-40, 8, -80),
		endPos = Vector3.new(40, 8, -80),
		speed = 18,
		material = Enum.Material.Neon,
		color = BrickColor.new("Hot pink"),
	},
}

for i, def in ipairs(platformDefs) do
	local plat = makePart({
		Name = "MovingPlatform_" .. i,
		Size = def.size,
		Position = def.startPos,
		Material = def.material,
		BrickColor = def.color,
		Parent = mapFolder,
	})

	table.insert(movingPlatforms, {
		part = plat,
		startPos = def.startPos,
		endPos = def.endPos,
		speed = def.speed,
		progress = 0,
		direction = 1,
	})
end

-- Animate moving platforms
RunService.Heartbeat:Connect(function(dt)
	for _, mp in ipairs(movingPlatforms) do
		mp.progress = mp.progress + (dt * mp.speed / (mp.endPos - mp.startPos).Magnitude) * mp.direction
		if mp.progress >= 1 then
			mp.progress = 1
			mp.direction = -1
		elseif mp.progress <= 0 then
			mp.progress = 0
			mp.direction = 1
		end
		mp.part.Position = mp.startPos:Lerp(mp.endPos, mp.progress)
	end
end)

---------------------------------------------------------------------------
-- Build: Lava Floor (below the map)
---------------------------------------------------------------------------
local lavaFloor = makePart({
	Name = "LavaFloor",
	Size = Vector3.new(500, 2, 500),
	Position = Vector3.new(0, GameConfig.KILL_ON_FALL_Y + 5, 0),
	Material = Enum.Material.Neon,
	BrickColor = BrickColor.new("Really red"),
	CanCollide = false,
	Transparency = 0.3,
	Parent = mapFolder,
})

-- Lava damage on touch
lavaFloor.Touched:Connect(function(hit)
	local character = hit.Parent
	if character then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			humanoid.Health = 0
		end
	end
end)

---------------------------------------------------------------------------
-- Build: Decorative walls / boundaries
---------------------------------------------------------------------------
local wallHeight = 30
local wallThickness = 4
local arenaSize = 160

local walls = {
	{ pos = Vector3.new(arenaSize/2 + wallThickness/2, wallHeight/2, 0), size = Vector3.new(wallThickness, wallHeight, arenaSize + wallThickness*2) },
	{ pos = Vector3.new(-(arenaSize/2 + wallThickness/2), wallHeight/2, 0), size = Vector3.new(wallThickness, wallHeight, arenaSize + wallThickness*2) },
	{ pos = Vector3.new(0, wallHeight/2, arenaSize/2 + wallThickness/2), size = Vector3.new(arenaSize + wallThickness*2, wallHeight, wallThickness) },
	{ pos = Vector3.new(0, wallHeight/2, -(arenaSize/2 + wallThickness/2)), size = Vector3.new(arenaSize + wallThickness*2, wallHeight, wallThickness) },
}

for i, w in ipairs(walls) do
	makePart({
		Name = "Wall_" .. i,
		Size = w.size,
		Position = w.pos,
		Material = Enum.Material.ForceField,
		BrickColor = BrickColor.new("Institutional white"),
		Transparency = 0.7,
		CanCollide = true,
		Parent = mapFolder,
	})
end

---------------------------------------------------------------------------
-- Build: Obstacles / Cover
---------------------------------------------------------------------------
local obstacles = {
	{ pos = Vector3.new(20, 5, 20), size = Vector3.new(8, 10, 8) },
	{ pos = Vector3.new(-20, 5, -20), size = Vector3.new(10, 8, 6) },
	{ pos = Vector3.new(40, 4, -30), size = Vector3.new(6, 8, 12) },
	{ pos = Vector3.new(-40, 6, 35), size = Vector3.new(12, 12, 4) },
	{ pos = Vector3.new(0, 3, -60), size = Vector3.new(20, 6, 4) },
	{ pos = Vector3.new(55, 4, 55), size = Vector3.new(8, 8, 8) },
	{ pos = Vector3.new(-55, 5, -55), size = Vector3.new(10, 10, 10) },
}

for i, obs in ipairs(obstacles) do
	makePart({
		Name = "Obstacle_" .. i,
		Size = obs.size,
		Position = obs.pos,
		Material = Enum.Material.Concrete,
		BrickColor = BrickColor.new("Dark stone grey"),
		Parent = mapFolder,
	})
end

---------------------------------------------------------------------------
-- Build: Jump pads
---------------------------------------------------------------------------
local jumpPadPositions = {
	Vector3.new(0, 1, 40),
	Vector3.new(0, 1, -40),
	Vector3.new(40, 1, 0),
	Vector3.new(-40, 1, 0),
}

for i, pos in ipairs(jumpPadPositions) do
	local pad = makePart({
		Name = "JumpPad_" .. i,
		Size = Vector3.new(8, 1, 8),
		Position = pos,
		Material = Enum.Material.Neon,
		BrickColor = BrickColor.new("Lime green"),
		Parent = mapFolder,
	})

	pad.Touched:Connect(function(hit)
		local char = hit.Parent
		if char then
			local root = char:FindFirstChild("HumanoidRootPart")
			local hum = char:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 then
				root.AssemblyLinearVelocity = Vector3.new(
					root.AssemblyLinearVelocity.X,
					120,
					root.AssemblyLinearVelocity.Z
				)
			end
		end
	end)
end

print("[MapManager] Map built successfully!")
