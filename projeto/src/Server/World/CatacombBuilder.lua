-- Map dungeon "Catacumbas Estelares": entrance hall, then one walled room per
-- section linked by short corridors, each exit closed by a magic gate. Runs
-- toward -Z from def.Origin. Rooms are kept empty inside (straight-line AI).
-- The "Plain" folder is the simple look: clients that can make meshes hide it under
-- the art of Client/Arena/Catacombs, which repeats the measures below.

local Kit = require(script.Parent.WorldKit)

local CatacombBuilder = {}

local ROOM = 56
local HALL = 36 -- entrance length
local CORRIDOR = 20
local DOOR = 16
local WALL_HEIGHT = 16

local WALL = Color3.fromRGB(66, 58, 78)
local TRIM = Color3.fromRGB(92, 84, 108)
local FLOOR = Color3.fromRGB(44, 37, 50)
local TILE = Color3.fromRGB(80, 71, 88)
local TEAL = Color3.fromRGB(48, 230, 206)

function CatacombBuilder.Build(def)
	local model = Instance.new("Folder")
	model.Name = def.Id
	local plain = Instance.new("Folder")
	plain.Name = "Plain"
	plain.Parent = model
	local origin = def.Origin
	local color = def.Color

	local function at(x, y, z)
		return CFrame.new(origin + Vector3.new(x, y, z))
	end

	local function wall(x, z, sizeX, sizeZ)
		Kit.solid(Kit.box(model, at(x, WALL_HEIGHT / 2, z), Vector3.new(sizeX, WALL_HEIGHT, sizeZ), WALL))
		Kit.box(plain, at(x, WALL_HEIGHT + 0.4, z), Vector3.new(sizeX + 0.6, 0.8, sizeZ + 0.6), TRIM)
		local barrier = Kit.solid(Kit.box(model, at(x, WALL_HEIGHT + 14, z), Vector3.new(sizeX, 28, sizeZ), WALL))
		barrier.Transparency = 1
		barrier.CastShadow = false
		barrier.CanQuery = false
	end

	local function floor(z, width, length)
		local slab = Kit.solid(Kit.box(model, at(0, -1, z), Vector3.new(width, 2, length), FLOOR))
		slab.Transparency = 1
		Kit.box(plain, at(0, -1, z), Vector3.new(width, 2, length), FLOOR)
		Kit.box(plain, at(0, -0.04, z), Vector3.new(width - 7, 0.1, length - 4), TILE)
		for _, x in ipairs({ -width / 2 + 3, width / 2 - 3 }) do
			Kit.box(plain, at(x, -0.03, z), Vector3.new(0.3, 0.1, length - 4), TEAL, Enum.Material.Neon)
		end
	end

	-- end wall across a room with a doorway in the middle
	local function doorway(z, width)
		local side = (width - DOOR) / 2
		wall(-(DOOR + side) / 2, z, side, 2)
		wall((DOOR + side) / 2, z, side, 2)
	end

	local function brazier(x, z)
		Kit.column(plain, at(x, 2, z), 4, 1.2, TRIM)
		local flame = Kit.ball(plain, origin + Vector3.new(x, 5, z), 1.8, TEAL, Enum.Material.Neon)
		Kit.light(flame, TEAL, 28, 1.3)
		Kit.sparkles(flame, TEAL, 8)
	end

	local function sides(z, width, length)
		wall(-width / 2 - 1, z, 2, length)
		wall(width / 2 + 1, z, 2, length)
	end

	-- entrance hall spans z = 0 .. -HALL
	floor(-HALL / 2, 32, HALL)
	sides(-HALL / 2, 32, HALL)
	wall(0, 1, 36, 2)
	doorway(-HALL + 1, 32)
	brazier(-12, -8)
	brazier(12, -8)

	local rooms, gates = {}, {}
	local z = -HALL -- where the next corridor starts
	for index = 1, #def.Sections do
		floor(z - CORRIDOR / 2, DOOR, CORRIDOR)
		sides(z - CORRIDOR / 2, DOOR, CORRIDOR)

		local near = z - CORRIDOR
		local far = near - ROOM
		local middle = near - ROOM / 2
		floor(middle, ROOM, ROOM)
		sides(middle, ROOM, ROOM)
		doorway(near - 1, ROOM)
		for _, x in ipairs({ -ROOM / 2 + 3, ROOM / 2 - 3 }) do
			brazier(x, near - 5)
			brazier(x, far + 5)
		end
		-- floor sigil
		Kit.column(plain, at(0, -0.03, middle), 0.1, 25, color, Enum.Material.Neon)
		Kit.column(plain, at(0, -0.02, middle), 0.1, 24, FLOOR)

		local spawns = {}
		for i, offset in ipairs({ { 0, -16 }, { -14, -12 }, { 14, -12 }, { -18, 0 }, { 18, 0 }, { -8, -20 }, { 8, -20 }, { 0, -4 } }) do
			spawns[i] = at(offset[1], 4, middle + offset[2])
		end

		rooms[index] = {
			Min = origin + Vector3.new(-ROOM / 2, 0, far),
			Max = origin + Vector3.new(ROOM / 2, 0, near - 2),
			Spawns = spawns,
			-- late joiners arrive here once this room is cleared
			Checkpoint = CFrame.lookAt(origin + Vector3.new(0, 4, middle), origin + Vector3.new(0, 4, far)),
		}

		if index < #def.Sections then
			doorway(far + 1, ROOM)
			local gate = Kit.solid(Kit.box(model, at(0, WALL_HEIGHT / 2, far + 1), Vector3.new(DOOR, WALL_HEIGHT, 1), color, Enum.Material.ForceField))
			gate.Name = "Gate" .. index
			gate:SetAttribute("ClosedTransparency", 0)
			Kit.light(gate, color, 20, 1.5)
			Kit.sparkles(gate, color, 14)
			gates[index] = gate
		else
			wall(0, far - 1, ROOM + 4, 2)
			-- treasure behind the boss
			for i = -2, 2 do
				Kit.box(plain, at(i * 5, 4 - math.abs(i), far + 3) * CFrame.Angles(0, math.rad(45), math.rad(i * 8)), Vector3.new(2, 9 - math.abs(i) * 2, 2), color, Enum.Material.Neon)
			end
		end
		z = far
	end

	model.Parent = workspace

	return {
		-- far enough from the exit portal for the camera to start in front of its arch
		Entry = CFrame.lookAt(origin + Vector3.new(0, 4, -27), origin + Vector3.new(0, 4, -60)),
		ExitPosition = origin + Vector3.new(0, 0, -4),
		Rooms = rooms,
		Gates = gates,
	}
end

return CatacombBuilder
