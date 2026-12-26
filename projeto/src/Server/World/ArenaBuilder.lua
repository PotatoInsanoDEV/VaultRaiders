-- Wave dungeon "Cofre de Cristal": a broken platform of dark stone afloat in a dusk sky.
-- Built around the origin and then shifted to the dungeon's Origin. Floor top stays at y = 0.
--
-- Solid parts are what players and enemies touch. Everything in the "Plain" folder is
-- the simple look: clients that can make meshes hide it under the art of
-- Client/Arena/Vault, which is drawn over the same measures.
-- Enemies walk in straight lines, so solid scenery stays outside radius 60.

local Kit = require(script.Parent.WorldKit)

local ArenaBuilder = {}

local WALL_RADIUS = 70
local WALL_SEGMENTS = 32

local rgb = Color3.fromRGB
local v3 = Vector3.new

local STONE = rgb(84, 72, 78)
local STONE_LIGHT = rgb(112, 98, 102)
local STONE_DARK = rgb(50, 41, 47)
local BLACK = rgb(26, 20, 25)
local GOLD = rgb(222, 164, 72)
local TEAL = rgb(64, 236, 226)
local VIOLET = rgb(176, 104, 255)

local SMOOTH, NEON = Enum.Material.SmoothPlastic, Enum.Material.Neon

local rng
local arena, plain -- folders: solid parts, simple look

local function box(cframe, size, color, material)
	return Kit.box(plain, cframe, size, color, material)
end

local function column(cframe, height, diameter, color, material)
	return Kit.column(plain, cframe, height, diameter, color, material)
end

local function solidBox(cframe, size, color)
	return Kit.solid(Kit.box(arena, cframe, size, color, SMOOTH))
end

-- position on a circle, facing the arena centre (-Z of the CFrame points inward)
local function ringCFrame(degrees, radius, y)
	local a = math.rad(degrees)
	local position = v3(math.cos(a) * radius, y, math.sin(a) * radius)
	return CFrame.lookAt(position, v3(0, y, 0))
end

---------------------------------------------------------------------------
-- Building blocks
---------------------------------------------------------------------------

-- a crystal with a chisel tip; its base sits at `cframe`
local function shard(cframe, height, width, color)
	box(cframe * CFrame.new(0, height / 2, 0), v3(width, height, width), color, NEON)
	for side = 0, 1 do
		Kit.part(plain, {
			Size = v3(width, width * 1.3, width / 2),
			CFrame = cframe * CFrame.new(0, height + width * 0.65, 0) * CFrame.Angles(0, side * math.pi, 0) * CFrame.new(0, 0, -width / 4),
			Color = color:Lerp(Color3.new(1, 1, 1), 0.4),
			Material = NEON,
		}, "WedgePart")
	end
end

local function pillar(position, height, broken)
	local base = CFrame.new(position)
	solidBox(base * CFrame.new(0, 0.75, 0), v3(6, 1.5, 6), STONE_DARK)
	Kit.solid(Kit.column(arena, base * CFrame.new(0, 2 + height / 2, 0), height, 3.6, STONE))
	for i = 0, 3 do
		box(base * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 1 + height / 2, -1.8), v3(0.3, height - 2, 0.3), TEAL, NEON)
	end
	if not broken then
		box(base * CFrame.new(0, height + 2.6, 0), v3(5, 1.2, 5), STONE_LIGHT)
		shard(base * CFrame.new(0, height + 3.2, 0), 2, 1.3, TEAL)
	end
end

local function gate(degrees, color)
	local cframe = ringCFrame(degrees, 67, 0)
	for _, side in ipairs({ -1, 1 }) do
		solidBox(cframe * CFrame.new(side * 8, 7, 0), v3(3.5, 14, 4), STONE)
		box(cframe * CFrame.new(side * 8, 0.8, 0), v3(4.5, 1.6, 5), STONE_DARK)
		box(cframe * CFrame.new(side * 6.1, 7, -2.05), v3(0.4, 12, 0.2), color, NEON)
		box(cframe * CFrame.new(side * 5, 17.6, 0) * CFrame.Angles(0, 0, side * math.rad(42)), v3(3, 11, 3.4), STONE_DARK)
	end
	box(cframe * CFrame.new(0, 7, 1), v3(12.5, 14, 0.3), color, Enum.Material.ForceField)
end

local function vaultDoor()
	local cframe = ringCFrame(270, 67.5, 0)
	local function disc(diameter, z, color, material)
		Kit.part(plain, {
			Shape = Enum.PartType.Cylinder,
			CFrame = cframe * CFrame.new(0, 11.5, z) * CFrame.Angles(0, math.rad(90), 0),
			Size = v3(0.6, diameter, diameter),
			Color = color,
			Material = material or SMOOTH,
		})
	end
	solidBox(cframe * CFrame.new(0, 11, 0.8), v3(26, 22, 2), STONE_DARK)
	disc(21, -0.4, STONE_LIGHT)
	disc(18, -0.6, GOLD)
	disc(17.4, -0.7, BLACK)
	disc(10.6, -0.9, GOLD)
	disc(10, -1, BLACK)
	for i = 0, 7 do
		box(cframe * CFrame.new(0, 11.5, -1.1) * CFrame.Angles(0, 0, i * math.pi / 4) * CFrame.new(0, 7, 0), v3(0.7, 2.6, 0.4), TEAL, NEON)
	end
	box(cframe * CFrame.new(0, 11.5, -1.4) * CFrame.Angles(0, 0, math.rad(45)), v3(2.8, 2.8, 0.6), TEAL, NEON)
	for _, side in ipairs({ -1, 1 }) do
		pillar((cframe * CFrame.new(side * 15, 0, -0.5)).Position, 20, false)
	end
end

---------------------------------------------------------------------------
-- Scene sections
---------------------------------------------------------------------------

local function buildFloor()
	-- the slab that everybody stands on is wider than the round platform one sees
	local floor = solidBox(CFrame.new(0, -1, 0), v3(148, 2, 148), STONE_DARK)
	floor.Name = "Floor"
	floor.CanTouch = true
	floor.Transparency = 1
	floor.CastShadow = false

	column(CFrame.new(0, -1.5, 0), 3, 149, STONE)
	column(CFrame.new(0, -6, 0), 6, 132, STONE_DARK)
	column(CFrame.new(0, -13, 0), 9, 96, BLACK)

	local function flat(diameter, top, color, material)
		column(CFrame.new(0, top - 0.05, 0), 0.1, diameter, color, material)
	end
	flat(129, 0.008, TEAL, NEON)
	flat(128, 0.014, STONE)
	flat(80, 0.018, STONE_DARK)
	flat(74, 0.022, STONE)
	flat(28, 0.026, STONE_DARK)
	flat(27, 0.03, STONE_LIGHT)
	for i = 0, 31 do
		box(ringCFrame(i * 11.25, 52, -0.03), v3(0.3, 0.12, 23), STONE_DARK)
	end
end

local function buildWalls()
	local width = 2 * (WALL_RADIUS + 1) * math.tan(math.pi / WALL_SEGMENTS) + 0.2
	for i = 0, WALL_SEGMENTS - 1 do
		local cframe = ringCFrame(i / WALL_SEGMENTS * 360, WALL_RADIUS + 1, 0)
		-- one stops at the edge without seeing why: only a low broken battlement shows
		local wall = solidBox(cframe * CFrame.new(0, 4, 0), v3(width, 8, 2.5), STONE)
		wall.Name = "WallSegment"
		wall.Transparency = 1
		wall.CastShadow = false
		wall.CanQuery = false -- the camera may be outside: clicks on monsters go through
		if i % 4 ~= 1 then
			local height = rng:NextNumber(1, 3.4)
			box(cframe * CFrame.new(0, height / 2, -0.4) * CFrame.Angles(0, 0, rng:NextNumber(-0.05, 0.05)), v3(width * rng:NextNumber(0.6, 0.95), height, 2.6), i % 2 == 0 and STONE or STONE_DARK)
		end
		-- invisible barrier so nobody hops out of the arena
		local barrier = solidBox(cframe * CFrame.new(0, 18, 0.5), v3(width, 36, 1), STONE)
		barrier.Transparency = 1
		barrier.CastShadow = false
		barrier.CanQuery = false
	end
end

local function buildScenery()
	-- colonnade between the gates (0/90/180) and the vault (270)
	for i = 0, 15 do
		if i % 4 ~= 0 then
			local broken = i % 3 == 0
			pillar(ringCFrame(i * 22.5, 64.5, 0).Position, broken and 6 or 14, broken)
		end
	end
	gate(0, VIOLET)
	gate(90, TEAL)
	gate(180, VIOLET)
	vaultDoor()

	for i, degrees in ipairs({ 12, 34, 56, 78, 102, 124, 146, 168, 214, 236, 304, 326, 348 }) do
		local color = i % 2 == 0 and VIOLET or TEAL
		local foot = ringCFrame(degrees, 66.5, 0)
		shard(foot, 5, 1.6, color)
		shard(foot * CFrame.Angles(0.3, 0, 0.4), 3.4, 1.1, color)
		shard(foot * CFrame.Angles(-0.2, 1, -0.5), 3, 1, color)
	end
	-- adrift around the platform
	for i = 0, 11 do
		local cframe = ringCFrame(i * 30 + rng:NextNumber(-8, 8), rng:NextNumber(110, 160), rng:NextNumber(2, 44))
		if i % 2 == 0 then
			box(cframe * CFrame.Angles(0.2, i, 0.15), v3(20, 7, 15), STONE_DARK)
			box(cframe * CFrame.Angles(0.2, i, 0.15), v3(20.4, 0.5, 15.4), TEAL, NEON)
		else
			shard(cframe * CFrame.Angles(0.3, i, 0.2), 22, 7, i % 4 == 1 and VIOLET or TEAL)
		end
	end
end

---------------------------------------------------------------------------

-- returns the layout DungeonService / WaveService work with
function ArenaBuilder.Build(def)
	rng = Random.new(7)
	arena = Instance.new("Folder")
	arena.Name = def.Id
	plain = Instance.new("Folder")
	plain.Name = "Plain"
	plain.Parent = arena

	buildFloor()

	local spawnPoints = Instance.new("Folder")
	spawnPoints.Name = "SpawnPoints"
	spawnPoints.Parent = arena
	for i = 0, 7 do
		local marker = Kit.box(spawnPoints, ringCFrame(i * 45, 55, 4), v3(1, 1, 1), STONE)
		marker.Name = "SpawnPoint" .. i
		marker.Transparency = 1
	end

	buildWalls()
	buildScenery()

	for _, object in ipairs(arena:GetDescendants()) do
		if object:IsA("BasePart") then
			object.CFrame += def.Origin
		end
	end
	arena.Parent = workspace

	local spawns = {}
	for _, marker in ipairs(spawnPoints:GetChildren()) do
		table.insert(spawns, marker.CFrame)
	end

	return {
		Entry = CFrame.lookAt(def.Origin + v3(0, 4, 30), def.Origin + v3(0, 4, 0)),
		ExitPosition = def.Origin + v3(0, 0, 61),
		Spawns = spawns,
	}
end

return ArenaBuilder
