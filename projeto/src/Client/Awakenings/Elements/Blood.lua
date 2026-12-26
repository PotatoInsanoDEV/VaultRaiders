-- Sangue: a red moon in a wreath of thorns, bats, and blood that crawls on the floor.
local Forge = require(script.Parent.Parent:WaitForChild("Forge"))
local Brush = require(script.Parent.Parent:WaitForChild("Brush"))

local v3 = Vector3.new
local sin, cos, rad = math.sin, math.cos, math.rad
local TAU = math.pi * 2

local Blood = {
	aura = { height = 14, spread = 4.4, tongues = 8, width = 1.15, fan = 12, feet = 9, seed = 21 },
	stripes = { { "dark", 0.12 }, { "deep", 0.34, 0.1 }, { "main", 0.7, 0.12 }, { "light", 0.8 }, { "dark", 1 } },
	motes = { mode = "flutter", count = 6, size = 1.05 },
	rise = true,
	skin = true, -- wings of a bat
	drawings = {},
}

local function fang(s)
	return math.min(1, 0.75 + s) * (1 - s) ^ 0.85
end

-- Hooked thorn with barbs on its back.
function Blood.ray(shape, c, long, wide, k, i)
	local way = i % 2 == 0 and 1 or -1
	local hook = way * wide * (1.5 + 0.5 * sin((k or 0) * TAU))
	local path = Forge.bezier({ v3(0, 0, 0), v3(-hook * 0.7, long * 0.4, 0), v3(-hook * 0.5, long * 0.75, 0), v3(hook, long, 0) })
	for _, s in ipairs({ 0.3, 0.52 }) do
		local root = path(s)
		local barb = Forge.bezier({ root, root + v3(-way * wide * 1.3, long * 0.03, 0), root + v3(-way * wide * 1.9, long * 0.15, 0) })
		Forge.painted(shape, barb, wide * 0.42, fang, { { c.dark, add = 0.12 }, { c.main } }, 4, 0.02, 0.05)
	end
	Forge.painted(shape, path, wide, fang, { { c.dark, add = 0.17 }, { c.rim, add = 0.03 }, { c.deep, size = 0.8, long = 0.97 }, { c.dark, size = 0.5, long = 0.9 }, { c.light, size = 0.1, long = 0.7 } }, 8, 0, 0.05)
end

-- Heavy red flame that drips upwards: aura and explosion, between the thorns.
local function gore(shape, c, long, wide, k, i)
	local function path(s)
		return v3(long * 0.06 * sin(TAU * (0.8 * s - k + i * 0.37)) * s, long * s, 0)
	end
	Forge.painted(shape, path, wide, Forge.teardrop, { { c.dark, add = 0.17 }, { c.rim, add = 0.04 }, { c.main, size = 0.88, long = 0.95 }, { c.deep, size = 0.6, long = 0.8 }, { c.dark, size = 0.3, long = 0.62 } }, 9, 0, 0.05)
	Brush.spot(shape, path(0.97).X + wide * 0.4, long * 1.04, wide * 0.2 + 0.06, 0, c.dark, 10)
	Brush.spot(shape, path(0.97).X + wide * 0.4, long * 1.04, wide * 0.2, -0.05, c.main, 10)
end
Blood.aura.tongue, Blood.flare = gore, gore

function Blood.solid(shape, c, path, width)
	Forge.strand(shape, { path = path, width = width, steps = 9, sides = 6, radius = fang, layers = { { c.dark, add = 0.1 }, { c.rim, add = 0.03 }, { c.deep, size = 0.92 }, { c.dark, size = 0.8, from = 0.02, to = 0.9 } } })
	for i = 1, 3 do
		local root = path(0.16 + i * 0.17)
		local out = (root - path(0)):Cross(v3(0, 0, 1))
		out = out.Magnitude > 0.01 and out.Unit or v3(1, 0, 0)
		Forge.strand(shape, { path = Forge.bezier({ root, root + out * width * 1.2, root + out * width * 1.9 + v3(0, width * 1.1, 0) }), width = width * 0.42, steps = 5, sides = 5, radius = fang, layers = { { c.dark, add = 0.06 }, { c.main }, { c.light, size = 0.45, to = 0.7 } } })
	end
end

local function craters(shape, c, r, z)
	for i, one in ipairs({ { -0.35, 0.3, 0.24 }, { 0.3, 0.42, 0.13 }, { 0.42, -0.08, 0.2 }, { -0.1, -0.42, 0.18 }, { -0.55, -0.2, 0.12 }, { 0.1, 0.1, 0.09 }, { 0.28, -0.52, 0.1 } }) do
		Brush.spot(shape, one[1] * r, one[2] * r, one[3] * r, z, c.dark, 20)
		Brush.spot(shape, one[1] * r + 0.03 * r, one[2] * r - 0.03 * r, one[3] * r * 0.84, z - 0.04, c.deep, 20)
		Brush.spot(shape, one[1] * r + 0.06 * r, one[2] * r - 0.06 * r, one[3] * r * 0.5, z - 0.08, c.dark, 14)
	end
end

local function moon(shape, c, r, z)
	Brush.rings(shape, z, { { 0, r * 1.07, c.dark }, { 0, r * 1.02, c.light }, { 0, r * 0.96, c.rim } }, 48)
	shape:at(CFrame.new(r * 0.13, -r * 0.1, 0), function()
		Forge.disc(shape, 0, r * 0.82, z - 0.18, c.main, 44)
	end)
	craters(shape, c, r * 0.94, z - 0.24)
end

function Blood.core(shape, c, k) -- the eye of the demon in a small moon
	moon(shape, c, 1, 0)
	local open = 0.3 + 0.08 * sin(k * TAU)
	for i, layer in ipairs({ { 0.82, open + 0.1, c.dark }, { 0.72, open, c.light }, { 0.24, open * 0.95, c.main }, { 0.08, open * 0.9, c.dark } }) do
		Forge.stroke(shape, function(s)
			return v3((s - 0.5) * 2 * layer[1], 0, 0)
		end, function(s)
			return layer[2] * sin(math.pi * math.clamp(s, 0, 1)) ^ (i > 2 and 0.6 or 0.9)
		end, 10, -0.34 - i * 0.04, layer[3])
	end
end

-- Bat, wings up and wings down.
Blood.drawings.mote = { frames = 2, flat = true, draw = function(shape, c, k)
	local lift = k == 0 and 0.55 or -0.3
	Brush.mirror(shape, function()
		local outline = { 0, 0.25, 0.3, 0.12, 0.75, 0.15 + lift, 1.6, 0.05 + lift * 0.7, 1.4, -0.3 + lift * 0.5, 1.12, -0.18 + lift * 0.45, 0.9, -0.48 + lift * 0.3, 0.62, -0.25 + lift * 0.2, 0.34, -0.5, 0, -0.3 }
		for depth, layer in ipairs({ { c.rim, 0.1 }, { c.dark, 0 } }) do
			Brush.plate(shape, c, outline, 0.3 - depth * 0.2, { face = layer[1], edge = layer[1], line = layer[1], trim = 0, thick = 0.02 + layer[2] })
		end
		Forge.stroke(shape, Forge.polyline({ v3(0.2, 0.1, 0), v3(0.75, 0.05 + lift, 0), v3(1.5, 0.03 + lift * 0.7, 0) }), function(s)
			return 0.075 * (1 - s) + 0.015
		end, 6, -0.22, c.rim)
		Brush.fill(shape, { 0.04, 0.2, 0.24, 0.62, 0.26, 0.15 }, -0.2, c.dark, 0.03) -- ear
		Brush.fill(shape, { 0.05, 0.12, 0.2, 0.2, 0.16, 0.06 }, -0.26, c.white) -- eye
	end)
end }

Blood.drawings.shard = { flat = true, draw = function(shape, c) -- drop of blood
	Forge.painted(shape, Forge.bezier({ v3(0, -0.6, 0), v3(0.1, 0, 0), v3(0, 1, 0) }), 0.42, Forge.teardrop, { { c.dark, add = 0.12 }, { c.main }, { c.light, size = 0.4, long = 0.6 } }, 7, 0, 0.04)
end }

Blood.drawings.floor = { flat = true, draw = function(shape, c)
	local dice = Random.new(8)
	local function pool(grow, z, color)
		local list = {}
		for i = 0, 35 do
			local a = i / 36 * TAU
			local r = 3.5 + 0.35 * sin(a * 5 + 1) + 0.25 * sin(a * 9) + grow
			table.insert(list, sin(a) * r)
			table.insert(list, cos(a) * r)
		end
		Brush.fill(shape, list, z, color)
	end
	pool(0.3, 0, c.dark)
	pool(0, -0.05, c.main)
	pool(-0.35, -0.1, c.deep)
	pool(-1.6, -0.15, c.dark)
	for i = 1, 11 do -- roots of thorn crawl out of the pool
		Brush.out(shape, (i + dice:NextNumber(-0.25, 0.25)) / 11 * TAU, 3.1, function()
			Blood.ray(shape, c, dice:NextNumber(2.4, 3.8), 0.34, 0, i)
		end)
	end
	for i = 1, 9 do
		local a, r = dice:NextNumber(0, TAU), dice:NextNumber(4.6, 6)
		Brush.spot(shape, sin(a) * r, cos(a) * r, 0.24 + i % 3 * 0.08, 0, c.dark, 12)
		Brush.spot(shape, sin(a) * r, cos(a) * r, 0.14 + i % 3 * 0.08, -0.05, c.main, 12)
	end
end }

Blood.drawings.moon = { flat = true, draw = function(shape, c)
	moon(shape, c, 5.6, 0)
	for i = 1, 5 do -- it bleeds
		local x = -3.6 + i * 1.25
		local y = -math.sqrt(5.6 ^ 2 - x * x) + 0.3
		local long = i % 2 == 0 and 2.6 or 1.5
		Forge.painted(shape, Forge.bezier({ v3(x, y - long, 0), v3(x, y - long * 0.4, 0), v3(x, y + 0.4, 0) }), 0.3, Forge.teardrop, { { c.dark, add = 0.13 }, { c.main }, { c.light, size = 0.35, long = 0.6 } }, 7, -0.4, 0.05)
	end
end }
Blood.drawings.wreath = { flat = true, draw = function(shape, c)
	for strand = 0, 1 do -- two vines wound around each other
		local function path(s)
			local a = s * TAU
			local r = 6.3 + 0.36 * sin(a * 7 + strand * math.pi)
			return v3(sin(a) * r, cos(a) * r, 0.14 * cos(a * 7 + strand * math.pi))
		end
		for depth, layer in ipairs({ { 0.4, c.dark }, { 0.27, c.rim }, { 0.2, c.dark }, { 0.07, c.main } }) do
			Forge.stroke(shape, path, function()
				return layer[1]
			end, 84, -depth * 0.05, layer[2])
		end
	end
	for i = 1, 22 do
		local a = i / 22 * TAU
		shape:at(CFrame.Angles(0, 0, -a) * CFrame.new(0, 6.4, 0.1) * CFrame.Angles(0, 0, i % 2 == 0 and -0.5 or 0.3), function()
			Blood.ray(shape, c, i % 3 == 0 and 2.7 or 1.6, i % 3 == 0 and 0.4 or 0.3, 0, i)
		end)
	end
end }

function Blood.dress(take)
	local disc, wreath = take("moon"), take("wreath")
	return function(at)
		local grow = at.rise * (1 + 0.2 * at.burst)
		local back = at.back(10, 6.6)
		Forge.show(disc, back, grow, 1, at.ghost)
		Forge.show(wreath, back * CFrame.new(0, 0, -0.6) * CFrame.Angles(0, 0, -at.clock * 0.22), grow * (1.5 - 0.5 * at.rise), 1, at.ghost)
	end
end

return Blood
