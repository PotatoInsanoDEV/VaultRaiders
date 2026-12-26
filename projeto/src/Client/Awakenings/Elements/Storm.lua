-- Raio: a ring of thunder drums on rolling clouds, with yellow bolts between them.
local Forge = require(script.Parent.Parent:WaitForChild("Forge"))
local Brush = require(script.Parent.Parent:WaitForChild("Brush"))

local v3 = Vector3.new
local sin, cos = math.sin, math.cos
local TAU = math.pi * 2

local Storm = {
	aura = { height = 15, spread = 4.6, tongues = 7, width = 0.95, fan = 14, feet = 8, seed = 51 },
	stripes = { { "dark", 0.1 }, { "rim", 0.2 }, { "white", 0.34 }, { "light", 0.5 }, { "main", 0.84, 0.2 }, { "dark", 1 } },
	motes = { mode = "spark", count = 7, size = 1.5 },
	drawings = {},
}

local function boltLayers(c, hot)
	return hot and { { c.dark, add = 0.15 }, { c.rim, add = 0.03 }, { c.white, size = 0.5 } } or { { c.dark, add = 0.15 }, { c.main, add = 0.04 }, { c.light, size = 0.62 }, { c.white, size = 0.28 } }
end

-- Zigzag from the origin up to (0, long); `dice` gives it its own corners.
local function zigzag(dice, long, sway, joints)
	local list = { v3(0, 0, 0) }
	for i = 1, joints - 1 do
		local side = i % 2 == 0 and 1 or -1
		table.insert(list, v3(side * sway * dice:NextNumber(0.6, 1.3), long * (i + side * -0.12) / joints, 0))
	end
	table.insert(list, v3(0, long, 0))
	return list
end

-- Lightning that strikes upwards; every drawing has other corners, so it crackles.
function Storm.ray(shape, c, long, wide, k, i)
	local dice = Random.new(i * 13 + math.floor((k or 0) * 8) * 7 + 1)
	local points = zigzag(dice, long, wide * 1.25, long > 6 and 5 or 3)
	local hot = i % 3 == 0
	Brush.zig(shape, points, wide * 1.05, 0, boltLayers(c, hot))
	if long < 3.5 then
		return
	end
	local root, way = points[3], points[3].X > 0 and 1 or -1
	Brush.zig(shape, { root, root + v3(way * wide * 1.3, long * 0.08, 0), root + v3(way * wide * 1.1, long * 0.15, 0), root + v3(way * wide * 2.3, long * 0.26, 0) }, wide * 0.36, 0.03, boltLayers(c, not hot))
end

-- Violet flame with broken edges, for the aura; the bolts stand in front of it.
local function charged(shape, c, long, wide, k, i)
	local dice = Random.new(i * 17 + math.floor(k * 8) * 5)
	local points = { v3(0, 0, 0) }
	for n = 1, 4 do
		points[n + 1] = v3((n % 2 == 0 and 1 or -1) * wide * dice:NextNumber(0.3, 0.85) * (n == 4 and 0.3 or 1), long * n / 4, 0)
	end
	Forge.painted(shape, Forge.polyline(points), wide * 1.15, Forge.teardrop, { { c.dark, add = 0.17 }, { c.deep, add = 0.05 }, { c.main, size = 0.82, long = 0.94 }, { c.light, size = 0.42, long = 0.74 }, { c.white, size = 0.16, long = 0.55 } }, 12, 0, 0.05)
end
Storm.aura.tongue, Storm.flare = charged, charged

function Storm.solid(shape, c, path, width)
	local points = {}
	for i = 0, 5 do
		local side = i == 0 and 0 or i == 5 and 0 or (i % 2 == 0 and 1 or -1)
		points[i + 1] = path(i / 5) + v3(side * width * 0.75, -side * width * 0.4, 0)
	end
	Forge.strand(shape, { path = Forge.polyline(points), width = width * 0.95, steps = 15, sides = 4, radius = function(s)
		return 1 - s ^ 1.6
	end, layers = { { c.dark, add = 0.09 }, { c.main, add = 0.02 }, { c.rim, size = 0.78 }, { c.white, size = 0.42, from = 0.05, to = 0.92 } } })
end

local function tomoe(shape, c, r, z, turn, color, count)
	for i = 1, count or 3 do
		local a = turn + i / (count or 3) * TAU
		Forge.painted(shape, function(s)
			local b, far = a + s * 1.75, r * (0.56 + 0.3 * s)
			return v3(sin(b) * far, cos(b) * far, 0)
		end, r * 0.27, function(s)
			return math.min(1, 0.75 + s * 2) * (1 - s) ^ 0.7
		end, { { color } }, 10, z, 0.02)
		Brush.spot(shape, sin(a) * r * 0.5, cos(a) * r * 0.5, r * 0.27, z, color, 16)
	end
end

function Storm.core(shape, c, k)
	Brush.rings(shape, 0, { { 0, 1.12, c.dark }, { 0, 1.03, c.rim }, { 0, 0.9, c.dark }, { 0, 0.82, c.main } }, 36)
	tomoe(shape, c, 0.8, -0.22, k / 3 * TAU, c.white)
end

Storm.drawings.mote = { frames = 3, flat = true, draw = function(shape, c, k)
	local dice = Random.new(math.floor(k * 3 + 0.5) + 3)
	shape:at(CFrame.new(0, -0.9, 0), function()
		Brush.zig(shape, zigzag(dice, 1.9, 0.4, 4), 0.17, 0, { { c.dark, add = 0.09 }, { c.rim, add = 0.02 }, { c.white, size = 0.45 } })
	end)
end }

Storm.drawings.floor = { frames = 3, flat = true, draw = function(shape, c, k)
	local page = math.floor(k * 3 + 0.5)
	Brush.rings(shape, 0, { { 4.2, 5, c.dark }, { 4.4, 4.8, c.main }, { 4.54, 4.66, c.white }, { 2.5, 2.9, c.dark }, { 2.62, 2.78, c.rim } })
	tomoe(shape, c, 2.5, -0.2, 0.3, c.dark)
	tomoe(shape, c, 2.2, -0.24, 0.36, c.main)
	for i = 1, 14 do
		local dice = Random.new(i * 5 + page)
		Brush.out(shape, (i + dice:NextNumber(-0.3, 0.3)) / 14 * TAU, 4.6, function()
			Brush.zig(shape, zigzag(dice, dice:NextNumber(1.2, 3.1), 0.34, 4), 0.2, -0.25, boltLayers(c, i % 2 == 0))
		end)
	end
end }

---------------------------------------------------------------- the drums
local RING, DRUMS = 6.3, 8
local function drum(shape, c, r)
	shape:at(CFrame.new(0.16 * r, -0.2 * r, 0.12), function() -- barrel seen from the side
		Brush.rings(shape, 0.1, { { 0, r * 1.14, c.dark }, { 0, r * 1.05, c.deep } }, 28)
	end)
	Brush.rings(shape, 0, { { 0, r * 1.13, c.dark }, { 0, r * 1.05, c.rim }, { 0, r * 0.84, c.dark }, { 0, r * 0.77, c.white } }, 28)
	for i = 1, 10 do
		local a = i / 10 * TAU
		Brush.spot(shape, sin(a) * r * 0.95, cos(a) * r * 0.95, r * 0.075, -0.22, c.dark, 8)
	end
	tomoe(shape, c, r * 0.7, -0.24, 0.5, c.dark)
	tomoe(shape, c, r * 0.64, -0.27, 0.5, c.main)
end

Storm.drawings.drums = { flat = true, draw = function(shape, c)
	Brush.rings(shape, 0.5, { { RING - 0.34, RING + 0.34, c.dark }, { RING - 0.2, RING + 0.2, c.deep }, { RING - 0.06, RING + 0.06, c.rim } }, 64)
	for i = 1, DRUMS do
		Brush.out(shape, i / DRUMS * TAU, RING, function()
			drum(shape, c, 1.42)
		end)
	end
end }
Storm.drawings.clouds = { flat = true, draw = function(shape, c) -- swirls between the drums, outside the ring
	for i = 1, DRUMS * 2 do
		local big = i % 2 == 0
		Brush.out(shape, (i + 0.5) / DRUMS / 2 * TAU, RING + (big and 1.15 or 0.5), function()
			local r = big and 1.35 or 1
			for depth, layer in ipairs({ { r + 0.14, c.dark }, { r, c.main }, { r * 0.78, c.deep } }) do
				Forge.disc(shape, 0, layer[1], 0.9 - depth * 0.04 - (big and 0 or 0.15), layer[2], 24)
			end
			Forge.stroke(shape, function(s) -- curl of the cloud
				local a, far = s * 7.5, r * (0.72 - 0.6 * s)
				return v3(sin(a) * far, cos(a) * far, 0)
			end, function(s)
				return 0.1 * (1 - s * 0.6)
			end, 20, 0.6, c.light)
		end)
	end
end }
Storm.drawings.charge = { frames = 3, flat = true, draw = function(shape, c, k)
	local page = math.floor(k * 3 + 0.5)
	for i = 1, DRUMS do
		local dice = Random.new(i * 11 + page * 3)
		if (i + page) % 3 ~= 0 then
			Brush.out(shape, i / DRUMS * TAU, RING + 1.3, function()
				shape:at(CFrame.Angles(0, 0, dice:NextNumber(-0.4, 0.4)), function()
					Storm.ray(shape, c, dice:NextNumber(3, 5.6), 0.42, dice:NextNumber(), i)
				end)
			end)
		else -- from drum to drum
			local a, b = i / DRUMS * TAU, (i + 1) / DRUMS * TAU
			local from, to = v3(sin(a), cos(a), 0) * (RING - 1.2), v3(sin(b), cos(b), 0) * (RING - 1.2)
			local middle = (from + to) / 2 * dice:NextNumber(0.72, 0.9)
			Brush.zig(shape, { from, from:Lerp(middle, 0.6) + v3(0.3, 0.3, 0), middle, middle:Lerp(to, 0.4) - v3(0.3, 0.3, 0), to }, 0.32, -0.4, boltLayers(c, true))
		end
	end
end }

function Storm.dress(take)
	local drums, clouds, charge = take("drums"), take("clouds"), take("charge")
	return function(at)
		local beat = math.max(0, 1 - (at.clock * 1.6 % 1) * 3) -- the drums are struck
		local grow = at.rise * (1 + 0.22 * at.burst)
		local back = at.back(10, 6.6)
		local turn = CFrame.Angles(0, 0, -at.clock * 0.4)
		Forge.show(clouds, back * CFrame.new(0, 0, 0.3) * CFrame.Angles(0, 0, at.clock * 0.16), grow, 1, at.ghost)
		Forge.show(drums, back * turn, grow * (1 + 0.045 * beat), 1, at.ghost)
		if at.rise > 0.5 and (beat > 0.05 or at.burst > 0.2) then
			Forge.show(charge, back * turn, grow, math.floor(at.clock * 14))
		else
			Forge.hide(charge)
		end
	end
end

return Storm
