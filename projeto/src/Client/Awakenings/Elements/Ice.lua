-- Gelo: a throne of crystal, a great snowflake and a floor frozen solid.
local Forge = require(script.Parent.Parent:WaitForChild("Forge"))
local Brush = require(script.Parent.Parent:WaitForChild("Brush"))

local v3 = Vector3.new
local sin, cos, rad = math.sin, math.cos, math.rad
local TAU = math.pi * 2

local Ice = {
	aura = { height = 10.5, spread = 4.5, tongues = 9, width = 0.62, fan = 26, feet = 9, still = true, seed = 31 },
	stripes = { { "white", 0.2 }, { "light", 0.45, 0.14 }, { "main", 0.72, 0.1 }, { "white", 0.8 }, { "deep", 0.92 }, { "dark", 1 } },
	motes = { mode = "fall", count = 8, size = 0.62 },
	drawings = {},
}

-- Crystal with a slanted tip, three faces and a splinter at its foot.
function Ice.ray(shape, c, long, wide, _, i)
	local way = i % 2 == 0 and 1 or -1
	local function crystal(x, l, w, z)
		local function outline(from, to)
			local points = { { -0.7, 0 }, { -1, 0.18 }, { -0.82, 0.76 }, { 0.1, 1 }, { 0.84, 0.66 }, { 0.92, 0.16 }, { 0.6, 0 } }
			local list = {}
			for n = from, to do
				table.insert(list, x + points[n][1] * w * way)
				table.insert(list, points[n][2] * l)
			end
			return list
		end
		Brush.fill(shape, outline(1, 7), z, c.dark, 0.14)
		Brush.fill(shape, outline(1, 7), z - 0.04, c.main)
		Brush.fill(shape, { x - 0.7 * w * way, 0, x - w * way, 0.18 * l, x - 0.82 * w * way, 0.76 * l, x + 0.1 * w * way, l, x - 0.25 * w * way, 0.66 * l, x - 0.3 * w * way, 0 }, z - 0.08, c.light)
		Brush.fill(shape, { x + 0.1 * w * way, l, x + 0.84 * w * way, 0.66 * l, x + 0.92 * w * way, 0.16 * l, x + 0.6 * w * way, 0, x + 0.42 * w * way, 0, x + 0.45 * w * way, 0.58 * l }, z - 0.08, c.deep)
		Brush.fill(shape, { x + 0.1 * w * way, l, x - 0.25 * w * way, 0.66 * l, x + 0.45 * w * way, 0.58 * l }, z - 0.12, c.white)
		Brush.fill(shape, { x - 0.72 * w * way, 0.2 * l, x - 0.6 * w * way, 0.66 * l, x - 0.5 * w * way, 0.2 * l }, z - 0.12, c.white)
	end
	crystal(-way * wide * 0.95, long * 0.42, wide * 0.62, 0.06)
	crystal(0, long, wide, 0)
end

function Ice.solid(shape, c, path, width)
	Forge.strand(shape, { path = path, width = width * 1.05, steps = 7, sides = 5, radius = function(s)
		return s < 0.72 and 1 - 0.3 * s or (1 - s) / 0.28 * 0.78
	end, layers = { { c.dark, add = 0.09 }, { c.main, add = 0.015 }, { c.light, size = 0.84 }, { c.white, size = 0.5, from = 0.05, to = 0.92 } } })
	for i = 1, 2 do
		local root = path(0.12 + i * 0.22)
		local out = (path(1) - path(0)).Unit:Cross(v3(0, 0, i == 1 and 1 or -1))
		Forge.strand(shape, { path = Forge.polyline({ root, root + (path(1) - path(0)) * 0.12 + out * width * 1.1, root + (path(1) - path(0)) * 0.22 + out * width * 1.7 }), width = width * 0.5, steps = 5, sides = 4, radius = function(s)
			return 1 - s
		end, layers = { { c.dark, add = 0.06 }, { c.main }, { c.white, size = 0.55, to = 0.8 } } })
	end
end

local function snowflake(shape, c, r, wide, z, grow, color, twigs)
	for i = 1, 6 do
		Brush.out(shape, i / 6 * TAU, 0, function()
			Brush.line(shape, v3(0, 0, 0), v3(0, r + grow, 0), wide + grow * 2, z, color)
			for n = 1, twigs do
				local y, reach = r * (0.24 + n * 0.6 / twigs), r * (0.36 - n * 0.07)
				Brush.mirror(shape, function()
					Brush.line(shape, v3(0, y, 0), v3(reach + grow * 0.7, y + reach * 0.8 + grow * 0.7, 0), wide * 0.8 + grow * 2, z, color)
				end)
			end
			Forge.kite(shape, 0, r * 0.94, r * 1.12 + grow * 2, wide * 0.9 + grow, z, color, 0.5)
		end)
	end
end

function Ice.core(shape, c, k)
	Brush.rings(shape, 0, { { 0, 1.1, c.dark }, { 0, 1.02, c.white }, { 0, 0.94, c.main }, { 0, 0.8, c.deep } }, 36)
	snowflake(shape, c, 0.74, 0.11, -0.2, 0.05, c.dark, 2)
	snowflake(shape, c, 0.74, 0.11, -0.24, 0, k < 0.5 and c.white or c.light, 2)
end

Ice.drawings.mote = { flat = true, draw = function(shape, c)
	snowflake(shape, c, 0.85, 0.1, 0, 0.08, c.dark, 2)
	snowflake(shape, c, 0.85, 0.1, -0.05, 0, c.white, 2)
end }

Ice.drawings.shard = { flat = true, draw = function(shape, c)
	shape:at(CFrame.new(0, -0.8, 0), function()
		Ice.ray(shape, c, 1.7, 0.42, 0, 2)
	end)
end }

-- Frozen lake: sheets of ice with white seams and crystals along the shore.
Ice.drawings.floor = { flat = true, draw = function(shape, c)
	local dice, rim, middle = Random.new(4), {}, {}
	for i = 1, 14 do
		local a = i / 14 * TAU
		local r = dice:NextNumber(5, 6.6)
		rim[i] = { sin(a) * r, cos(a) * r }
		middle[i] = { sin(a) * r * dice:NextNumber(0.42, 0.62), cos(a) * r * dice:NextNumber(0.42, 0.62) }
	end
	local tones = { c.main, c.light, c.deep, c.main, c.light }
	local shore = {}
	for i = 1, 14 do
		table.insert(shore, rim[i][1])
		table.insert(shore, rim[i][2])
	end
	Brush.fill(shape, shore, 0, c.dark, 0.3)
	Brush.fill(shape, shore, -0.04, c.white, 0.08)
	for i = 1, 14 do
		local j = i % 14 + 1
		Brush.fill(shape, { rim[i][1], rim[i][2], rim[j][1], rim[j][2], middle[j][1], middle[j][2], middle[i][1], middle[i][2] }, -0.08, tones[i % 5 + 1], -0.07)
		Brush.fill(shape, { 0, 0, middle[i][1], middle[i][2], middle[j][1], middle[j][2] }, -0.08, tones[(i * 2) % 5 + 1]:Lerp(c.white, 0.25), -0.06)
	end
	for i = 1, 14 do
		Brush.out(shape, (i + 0.5) / 14 * TAU, 5.1, function()
			Ice.ray(shape, c, 1.5 + i % 3 * 0.5, 0.36, 0, i)
		end)
	end
end }

Ice.drawings.throne = { flat = true, draw = function(shape, c)
	for i, one in ipairs({ { 62, 7 }, { 44, 9.6 }, { 28, 12.4 }, { 13, 15 }, { 53, 6 }, { 36, 7.6 }, { 20, 9.4 } }) do
		Brush.mirror(shape, function()
			shape:at(CFrame.new(1.2 + one[1] * 0.045, -0.4, i * -0.22) * CFrame.Angles(0, 0, -rad(one[1])), function()
				Ice.ray(shape, c, one[2], 0.62 + one[2] * 0.05, 0, i)
			end)
		end)
	end
end }
Ice.drawings.flake = { flat = true, draw = function(shape, c)
	snowflake(shape, c, 4.3, 0.42, 0, 0.16, c.dark, 3)
	snowflake(shape, c, 4.3, 0.42, -0.05, 0, c.main, 3)
	snowflake(shape, c, 4.3, 0.14, -0.1, 0, c.white, 3)
	for i = 1, 6 do
		Brush.out(shape, (i + 0.5) / 6 * TAU, 1, function()
			Ice.ray(shape, c, 1.9, 0.36, 0, i)
		end)
	end
	Brush.rings(shape, -0.1, { { 0, 1.2, c.dark }, { 0, 1.05, c.light }, { 0, 0.7, c.white } }, 6)
end }

function Ice.dress(take)
	local throne, flake = take("throne"), take("flake")
	return function(at)
		Forge.show(throne, at.far * CFrame.new(0, -0.4, 5.6), v3(at.rise, at.rise ^ 0.6 * (1 + 0.15 * at.burst), 1) * math.min(at.rise * 4, 1), 1, at.ghost)
		Forge.show(flake, at.back(12.4, 6.6) * CFrame.Angles(0, 0, at.clock * 0.4), at.rise * (1 + 0.2 * at.burst), 1, at.ghost)
	end
end

return Ice
