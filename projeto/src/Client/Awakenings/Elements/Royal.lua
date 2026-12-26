-- Safira: cut gems, golden settings and rings of royal runes.
local Forge = require(script.Parent.Parent:WaitForChild("Forge"))
local Brush = require(script.Parent.Parent:WaitForChild("Brush"))

local v3 = Vector3.new
local sin, cos = math.sin, math.cos
local TAU = math.pi * 2

local Royal = {
	aura = { height = 12, spread = 4.3, tongues = 8, width = 0.62, fan = 24, feet = 8, still = true, seed = 11 },
	stripes = { { "rim", 0.1 }, { "dark", 0.16 }, { "white", 0.3 }, { "light", 0.5 }, { "main", 0.8 }, { "deep", 0.9 }, { "rim", 1 } },
	motes = { mode = "orbit", count = 5, size = 0.85 },
	drawings = {},
}

-- Blade cut like a gem: a light side, a dark side and a bright table.
function Royal.ray(shape, c, long, wide)
	Brush.fill(shape, { 0, -0.06 * long, wide, 0.2 * long, wide * 0.74, 0.7 * long, 0, long, -wide * 0.74, 0.7 * long, -wide, 0.2 * long }, 0, c.dark, 0.14)
	Brush.fill(shape, { 0, -0.06 * long, wide, 0.2 * long, wide * 0.74, 0.7 * long, 0, long }, -0.04, c.deep)
	Brush.fill(shape, { 0, -0.06 * long, -wide, 0.2 * long, -wide * 0.74, 0.7 * long, 0, long }, -0.04, c.main)
	Brush.fill(shape, { 0, 0.1 * long, wide * 0.5, 0.28 * long, wide * 0.36, 0.62 * long, 0, 0.8 * long, -wide * 0.36, 0.62 * long, -wide * 0.5, 0.28 * long }, -0.08, c.light)
	Brush.fill(shape, { 0, 0.1 * long, -wide * 0.5, 0.28 * long, -wide * 0.36, 0.62 * long, 0, 0.8 * long }, -0.12, c.white)
end

function Royal.solid(shape, c, path, width)
	Forge.strand(shape, { path = path, width = width * 1.1, steps = 8, sides = 4, radius = function(s)
		return s < 0.7 and 0.7 + 0.4 * s or (1 - s) / 0.3 * 0.98
	end, layers = { { c.dark, add = 0.09 }, { c.deep, add = 0.02 }, { c.main, size = 0.9 }, { c.light, size = 0.62, from = 0.06, to = 0.94 }, { c.white, size = 0.34, from = 0.12, to = 0.86 } } })
end

-- Brilliant cut seen from above, in a golden ring.
function Royal.core(shape, c, k)
	Brush.rings(shape, 0, { { 0, 1.12, c.dark }, { 0, 1.03, c.rim }, { 0, 0.88, c.dark } }, 32)
	local function at(r, i)
		local a = i / 16 * TAU
		return sin(a) * r, cos(a) * r
	end
	for i = 0, 14, 2 do
		local ax, ay = at(0.84, i - 1)
		local bx, by = at(0.84, i + 1)
		local cx, cy = at(0.5, i)
		local dx, dy = at(0.5, i + 2)
		local shine = (i / 2 + math.floor(k * 4)) % 4
		Brush.fill(shape, { ax, ay, bx, by, cx, cy }, -0.16, shine == 0 and c.white or shine == 2 and c.deep or c.main)
		Brush.fill(shape, { bx, by, dx, dy, cx, cy }, -0.16, shine == 1 and c.light or c.deep)
	end
	Brush.fill(shape, { 0, 0.5, 0.35, 0.35, 0.5, 0, 0.35, -0.35, 0, -0.5, -0.35, -0.35, -0.5, 0, -0.35, 0.35 }, -0.2, c.light)
	Brush.fill(shape, { 0, 0.42, -0.3, 0.3, -0.42, 0, 0.1, -0.05 }, -0.24, c.white)
end

Royal.drawings.mote = { flat = true, draw = function(shape, c) -- hanging gem with a golden cap
	shape:at(CFrame.new(0, -0.9, 0), function()
		Royal.ray(shape, c, 1.8, 0.52)
		Brush.fill(shape, { -0.36, 1.42, 0.36, 1.42, 0.2, 1.72, 0, 2, -0.2, 1.72 }, -0.16, c.dark, 0.07)
		Brush.fill(shape, { -0.36, 1.42, 0.36, 1.42, 0.2, 1.72, 0, 2, -0.2, 1.72 }, -0.2, c.rim)
	end)
end }

local function hexagram(shape, c, r, z)
	for depth, line in ipairs({ { 0.5, c.dark }, { 0.28, c.main }, { 0.1, c.white } }) do
		for i = 1, 6 do
			local a, b = i / 6 * TAU, (i + 2) / 6 * TAU
			Brush.line(shape, v3(sin(a), cos(a), 0) * r, v3(sin(b), cos(b), 0) * r, line[1], z - depth * 0.03, line[2])
		end
	end
end

local function runes(shape, c, r, count, size, z)
	for i = 1, count do
		local a = i / count * TAU
		Brush.rune(shape, i * 5, v3(sin(a), cos(a), 0) * r, -a, size, z, i % 3 == 0 and c.rim or c.light)
	end
end

Royal.drawings.floor = { flat = true, draw = function(shape, c)
	Brush.rings(shape, 0, { { 4.35, 6, c.dark }, { 5.7, 5.86, c.rim }, { 5.52, 5.6, c.light }, { 4.48, 4.62, c.light }, { 3.05, 3.3, c.dark }, { 3.12, 3.22, c.main } })
	runes(shape, c, 5.07, 18, 0.62, -0.3)
	hexagram(shape, c, 4.4, -0.2)
	for i = 1, 6 do
		Brush.out(shape, i / 6 * TAU, 5.5, function()
			Royal.ray(shape, c, 1.7, 0.4)
		end)
	end
end }

-- Two great wheels behind him, turning against each other.
Royal.drawings.seal = { flat = true, draw = function(shape, c)
	Brush.rings(shape, 0, { { 5.75, 7.25, c.dark }, { 7, 7.14, c.rim }, { 6.84, 6.92, c.light }, { 5.86, 6, c.rim } }, 64)
	runes(shape, c, 6.42, 24, 0.66, -0.3)
	for i = 1, 6 do
		Brush.out(shape, i / 6 * TAU, 7, function()
			Royal.ray(shape, c, 3, 0.62)
			Brush.fill(shape, { -0.7, 0.2, 0, -0.5, 0.7, 0.2, 0.34, 0.24, 0, 0.62, -0.34, 0.24 }, -0.3, c.dark, 0.1)
			Brush.fill(shape, { -0.7, 0.2, 0, -0.5, 0.7, 0.2, 0.34, 0.24, 0, 0.62, -0.34, 0.24 }, -0.34, c.rim)
		end)
		Brush.out(shape, (i + 0.5) / 6 * TAU, 7.1, function()
			Forge.kite(shape, 0, 0, 1.5, 0.3, 0, c.dark)
			Forge.kite(shape, 0, 0.1, 1.2, 0.17, -0.05, c.rim)
		end)
	end
end }
Royal.drawings.inner = { flat = true, draw = function(shape, c)
	Brush.rings(shape, 0, { { 4.5, 5.35, c.dark }, { 5.12, 5.24, c.light }, { 4.6, 4.72, c.main } }, 56)
	hexagram(shape, c, 4.6, 0.1)
	for i = 1, 12 do
		Brush.out(shape, i / 12 * TAU, 4.6, function()
			Forge.kite(shape, 0, 0, i % 2 == 0 and 1.1 or 0.7, 0.2, -0.2, i % 2 == 0 and c.rim or c.white, 0.5)
		end)
	end
end }

function Royal.dress(take)
	local seal, inner = take("seal"), take("inner")
	return function(at)
		local grow = at.rise * (1 + 0.25 * at.burst)
		local back = at.back(9.4, 6.4)
		Forge.show(seal, back * CFrame.Angles(0, 0, at.clock * 0.35), grow, 1, at.ghost)
		Forge.show(inner, back * CFrame.new(0, 0, -0.5) * CFrame.Angles(0, 0, -at.clock * 0.6), grow * (0.6 + 0.4 * at.rise), 1, at.ghost)
	end
end

return Royal
