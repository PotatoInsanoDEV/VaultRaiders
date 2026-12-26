-- Dragão: the spirit of an old dragon coils behind the hero, opens its wings and
-- roars over his head while the sky catches fire.
local Forge = require(script.Parent.Parent:WaitForChild("Forge"))
local Brush = require(script.Parent.Parent:WaitForChild("Brush"))

local v3 = Vector3.new
local sin, cos, rad = math.sin, math.cos, math.rad
local TAU = math.pi * 2

local Dragon = {
	aura = { height = 16, spread = 4.9, tongues = 9, width = 1.15, fan = 10, feet = 10, seed = 81 },
	stripes = { { "dark", 0.08 }, { "light", 0.18 }, { "deep", 0.3 }, { "main", 0.62, 0.14 }, { "rim", 0.8, 0.1 }, { "light", 0.92 }, { "dark", 1 } },
	motes = { mode = "rise", count = 9, size = 0.8 },
	rise = true,
	skin = true,
	drawings = {},
}

local function claw(s)
	return math.min(1, 0.8 + s) * (1 - s ^ 1.5)
end

-- Horn with golden rings, bent like a claw.
function Dragon.ray(shape, c, long, wide, _, i)
	local way = i % 2 == 0 and 1 or -1
	local path = Forge.bezier({ v3(0, 0, 0), v3(-way * wide * 0.9, long * 0.45, 0), v3(-way * wide * 0.3, long * 0.8, 0), v3(way * wide * 1.3, long, 0) })
	Forge.painted(shape, path, wide, claw, { { c.dark, add = 0.15 }, { c.main, add = 0.03 }, { c.deep, size = 0.84, long = 0.97 }, { c.dark, size = 0.44, long = 0.8 } }, 9, 0, 0.05)
	for n = 1, 4 do -- rings
		local s = 0.06 + n * 0.13
		local a, b = path(s), path(s + 0.02)
		local side = v3((b - a).Y, -(b - a).X, 0).Unit * wide * claw(s) * 0.98
		shape:quad(shape:point(a - side - v3(0, 0, 0.22)), shape:point(a + side - v3(0, 0, 0.22)), shape:point(b + side * 0.96 - v3(0, 0, 0.22)), shape:point(b - side * 0.96 - v3(0, 0, 0.22)), c.light)
	end
	Forge.stroke(shape, function(s)
		return path(0.6 + 0.4 * s)
	end, function(s)
		return wide * claw(0.6 + 0.4 * s) * 0.92
	end, 4, -0.24, c.light)
	Forge.stroke(shape, function(s)
		return path(0.7 + 0.29 * s)
	end, function(s)
		return wide * claw(0.7) * 0.45 * (1 - s)
	end, 4, -0.28, c.white)
end

-- Fire with a thorny edge, for the aura.
local function blaze(shape, c, long, wide, k, i)
	local phase, way = i * 0.41, i % 2 == 0 and 1 or -1
	local function path(s)
		return v3(long * 0.06 * s * sin(TAU * (s - k + phase)) + way * long * 0.07 * s ^ 3, long * s, 0)
	end
	Forge.painted(shape, path, wide, Forge.teardrop, { { c.dark, add = 0.17 }, { c.deep, add = 0.06 }, { c.main, size = 0.84, long = 0.94 }, { c.rim, size = 0.52, long = 0.76 }, { c.light, size = 0.34, long = 0.6 }, { c.white, size = 0.16, long = 0.42 } }, 9, 0, 0.05)
	for n = 1, 2 do
		local from = path(0.22 + n * 0.17)
		Forge.painted(shape, Forge.bezier({ from, from + v3(-way * wide * 1.2, long * 0.02, 0), from + v3(-way * wide * 1.4, long * 0.14, 0) }), wide * 0.3, claw, { { c.dark, add = 0.1 }, { c.main }, { c.rim, size = 0.45 } }, 4, 0.03, 0.04)
	end
end
Dragon.aura.tongue, Dragon.aura.front, Dragon.flare = blaze, blaze, blaze

function Dragon.solid(shape, c, path, width)
	Forge.strand(shape, { path = path, width = width * 1.12, steps = 10, sides = 6, radius = function(s)
		return (1 - s ^ 1.6) * (s < 0.7 and 1 + 0.16 * (1 - (s * 5) % 1) or 1)
	end, layers = { { c.dark, add = 0.1 }, { c.light, add = 0.035 }, { c.main, size = 0.96, to = 0.72 }, { c.light, size = 0.84, from = 0.4 }, { c.white, size = 0.55, from = 0.62, to = 0.97 } } })
	for i = 1, 2 do
		local root, ahead = path(0.12 + i * 0.16), (path(1) - path(0)).Unit
		local out = ahead:Cross(v3(0, 0, 1))
		Forge.strand(shape, { path = Forge.bezier({ root, root + out * width * 1.4, root + out * width * 1.9 + ahead * width * 1.7 }), width = width * 0.48, steps = 6, sides = 5, radius = claw, layers = { { c.dark, add = 0.07 }, { c.rim }, { c.light, size = 0.6, to = 0.8 } } })
	end
end

local function slit(shape, half, high, z, color)
	Forge.stroke(shape, function(s)
		return v3(0, (s - 0.5) * 2 * high, 0)
	end, function(s)
		return half * sin(math.pi * math.clamp(s, 0, 1)) ^ 0.8
	end, 12, z, color)
end

function Dragon.core(shape, c, k) -- eye of the dragon
	Brush.rings(shape, 0, { { 0, 1.14, c.dark }, { 0, 1.04, c.light }, { 0, 0.93, c.deep }, { 0, 0.8, c.main }, { 0, 0.62, c.rim }, { 0, 0.42, c.light } }, 36)
	for i = 1, 14 do
		Forge.kite(shape, i / 14 * TAU, 0.3, 0.86, 0.06, -0.28, i % 2 == 0 and c.deep or c.light, 0.4)
	end
	slit(shape, 0.24 + 0.03 * sin(k * TAU), 0.84, -0.32, c.dark)
	slit(shape, 0.05, 0.6, -0.36, c.white)
end

Dragon.drawings.mote = { flat = true, draw = function(shape, c) -- glowing scale
	local list = { 0, -0.8, 0.5, -0.1, 0.42, 0.45, 0, 0.7, -0.42, 0.45, -0.5, -0.1 }
	Brush.fill(shape, list, 0, c.dark, 0.12)
	Brush.fill(shape, list, -0.04, c.light)
	Brush.fill(shape, list, -0.08, c.main, -0.12)
	Brush.fill(shape, { 0, -0.5, 0.2, 0, 0, 0.4, -0.2, 0 }, -0.12, c.rim)
end }

Dragon.drawings.floor = { flat = true, draw = function(shape, c)
	Brush.rings(shape, 0, { { 3.7, 5.3, c.dark }, { 3.85, 5.15, c.deep } })
	for i = 1, 26 do -- a ring of scales
		for row = 0, 1 do
			Brush.out(shape, (i + row * 0.5) / 26 * TAU, 4.75 - row * 0.5, function()
				local s = 0.62
				Brush.fill(shape, { -0.5 * s, -0.4 * s, 0.5 * s, -0.4 * s, 0.52 * s, 0.4 * s, 0, s, -0.52 * s, 0.4 * s }, -0.1 - row * 0.1, c.dark, 0.06)
				Brush.fill(shape, { -0.5 * s, -0.4 * s, 0.5 * s, -0.4 * s, 0.52 * s, 0.4 * s, 0, s, -0.52 * s, 0.4 * s }, -0.14 - row * 0.1, row == 0 and c.main or c.rim)
				Brush.fill(shape, { -0.24 * s, 0, 0.24 * s, 0, 0, 0.7 * s }, -0.18 - row * 0.1, c.light)
			end)
		end
	end
	for i = 1, 5 do -- footprint of claws
		local a = i / 5 * TAU
		for n = -1, 1 do
			shape:at(CFrame.Angles(0, 0, -a + n * 0.2) * CFrame.new(0, 5.1 - math.abs(n) * 0.2, 0), function()
				Dragon.ray(shape, c, n == 0 and 2.9 or 2.2, 0.36, 0, n + 2)
			end)
		end
	end
	Brush.rings(shape, -0.1, { { 3.3, 3.6, c.dark }, { 3.38, 3.52, c.light } })
end }

---------------------------------------------------------------- the serpent
local COIL = 6.2
local function body(t) -- one and a quarter turn that ends at the neck
	local a = rad(-128 + 468 * t)
	local r = COIL + 1.5 * (t - 0.5) + 0.25 * sin(t * 26)
	return v3(sin(a) * r, cos(a) * r, 0.9 - t * 2.2)
end
local function girth(t)
	return 1.12 * math.min(1, 0.1 + t * 2.1) * (t > 0.92 and 1 - (t - 0.92) * 2 or 1)
end

Dragon.drawings.coil = { flat = true, draw = function(shape, c)
	local steps = 96
	for depth, layer in ipairs({ { 1.2, -1.2, c.dark }, { 1, -1, c.deep }, { 0.9, -0.35, c.main }, { -0.42, -0.94, c.light } }) do
		local before
		local grow = depth == 1 and 0.12 or 0
		for i = 0, steps do
			local t = i / steps
			local at, ahead = body(t), (body(t + 0.004) - body(t - 0.004)).Unit
			local out, fat = v3(-ahead.Y, ahead.X, 0).Unit, girth(t)
			local row = { shape:point(at + out * (layer[1] * fat + grow) - v3(0, 0, depth * 0.05)), shape:point(at + out * (layer[2] * fat - grow) - v3(0, 0, depth * 0.05)) }
			if before then
				shape:quad(before[1], row[1], row[2], before[2], layer[3])
			end
			before = row
		end
	end
	for i = 2, 76 do -- scales on the back, seams on the belly, flames along the spine
		local t = i / 77
		local at, ahead = body(t), (body(t + 0.004) - body(t - 0.004)).Unit
		local turn, fat = math.atan2(ahead.Y, ahead.X), girth(t)
		shape:at(CFrame.new(at) * CFrame.Angles(0, 0, turn), function()
			Brush.line(shape, v3(0, -0.94 * fat, 0), v3(0.12, -0.42 * fat, 0), 0.09, -0.26, c.deep)
			for row = 0, 1 do
				local y = (0.05 + row * 0.42) * fat
				local x = (i % 2) * 0.1 + row * 0.2
				Brush.fill(shape, { x - 0.28, y, x, y + 0.2 * fat, x + 0.1, y, x, y - 0.2 * fat }, -0.25, c.deep)
				Brush.fill(shape, { x - 0.16, y, x, y + 0.11 * fat, x + 0.03, y, x, y - 0.11 * fat }, -0.28, c.rim)
			end
			if i % 3 == 0 then
				shape:at(CFrame.new(0, 0.86 * fat, 0.1) * CFrame.Angles(0, 0, 0.75), function()
					Forge.painted(shape, Forge.bezier({ v3(0, 0, 0), v3(0.2, 0.7 * fat, 0), v3(-0.15, 1.6 * fat, 0) }), 0.36 * fat, claw, { { c.dark, add = 0.11 }, { c.rim }, { c.light, size = 0.5 } }, 5, 0, 0.04)
				end)
			end
		end)
	end
	local tip = body(0) -- flame at the end of the tail
	for i = -1, 1 do
		shape:at(CFrame.new(tip) * CFrame.Angles(0, 0, rad(200 + i * 34)), function()
			blaze(shape, c, i == 0 and 2.6 or 1.8, 0.45, 0.2, i + 3)
		end)
	end
end }

-- Head in profile, looking along +X; page 2 roars. The neck ends at the origin.
Dragon.drawings.head = { frames = 2, flat = true, draw = function(shape, c, k)
	local open = k == 0 and 0.1 or 0.46
	for i = 1, 7 do -- mane of fire
		shape:at(CFrame.new(-0.9 + i * 0.05, 1.1 - i * 0.36, 0.5 + i * 0.02) * CFrame.Angles(0, 0, rad(38 + i * 17)), function()
			blaze(shape, c, 4.4 - math.abs(i - 3) * 0.42, 0.72, i * 0.13, i)
		end)
	end
	shape:at(CFrame.new(-0.5, 1.7, 0.2) * CFrame.Angles(0, 0, rad(62)), function() -- far horn
		Dragon.ray(shape, c, 3.6, 0.4, 0, 1)
	end)
	-- lower jaw
	shape:at(CFrame.new(0.4, -0.5, 0) * CFrame.Angles(0, 0, -open), function()
		Brush.plate(shape, c, { -1.2, 0.5, 0.2, 0.2, 1.4, -0.2, 2.6, -0.32, 3.5, -0.05, 3.5, -0.6, 2.6, -1.05, 1.1, -1.05, -0.2, -0.8, -1.4, -0.3 }, 0, { face = c.main, edge = c.dark, line = c.light, trim = 0.13 })
		for i, x in ipairs({ 3.15, 2.5, 1.9, 1.35 }) do
			Brush.fill(shape, { x - 0.2, -0.24, x + 0.2, -0.24, x + 0.1, i == 1 and 0.75 or 0.3 }, -0.1, c.dark, 0.07)
			Brush.fill(shape, { x - 0.2, -0.24, x + 0.2, -0.24, x + 0.1, i == 1 and 0.75 or 0.3 }, -0.14, c.white)
		end
		for i = 0, 2 do -- beard
			shape:at(CFrame.new(1.9 - i * 0.8, -0.95, 0.1) * CFrame.Angles(0, 0, rad(200 - i * 14)), function()
				blaze(shape, c, 1.7 - i * 0.2, 0.3, i * 0.3, i)
			end)
		end
	end)
	-- fire in the throat
	Brush.fill(shape, { -0.2, 0.2, 3.4, 0.1, 3.2 - open, -0.4 - open * 5, 0.4, -0.7 }, 0.2, c.dark)
	Brush.fill(shape, { 0.2, 0, 2.6, 0, 2.3 - open, -0.3 - open * 3.6, 0.5, -0.5 }, 0.16, c.rim)
	Brush.fill(shape, { 0.3, 0, 1.9, 0, 1.6, -0.2 - open * 2.4, 0.5, -0.4 }, 0.12, c.white)
	-- skull and snout
	Brush.plate(shape, c, { -2, -0.5, -2.1, 1.1, -1, 2, 0.3, 2, 1.1, 1.55, 2.2, 1.35, 3.1, 1.5, 3.9, 1.35, 4.3, 0.7, 4.1, 0, 3.3, 0.02, 2.2, 0.16, 1.2, -0.05, 0.5, -0.6, -0.7, -0.95 }, -0.1, { face = c.main, edge = c.dark, line = c.light, trim = 0.14 })
	for i, x in ipairs({ 3.65, 3, 2.4, 1.8 }) do
		Brush.fill(shape, { x - 0.22, 0.2, x + 0.22, 0.2, x + 0.05, i == 1 and -1.05 or -0.42 }, -0.32, c.dark, 0.07)
		Brush.fill(shape, { x - 0.22, 0.2, x + 0.22, 0.2, x + 0.05, i == 1 and -1.05 or -0.42 }, -0.36, c.white)
	end
	Brush.fill(shape, { 1.5, 0.95, 2.5, 0.85, 3.6, 0.95, 3.5, 0.5, 2.4, 0.42, 1.5, 0.45 }, -0.3, c.rim)
	Brush.fill(shape, { 3.55, 1.18, 4, 1.1, 3.95, 0.85, 3.65, 0.88 }, -0.36, c.dark)
	Brush.fill(shape, { -1.7, 0.7, -0.8, 1.5, -0.2, 0.7, -0.9, -0.3, -1.6, -0.2 }, -0.3, c.deep)
	for i = 0, 2 do -- cheek spikes
		shape:at(CFrame.new(-0.7 - i * 0.35, -0.5 + i * 0.5, -0.34 - i * 0.03) * CFrame.Angles(0, 0, rad(118 - i * 14)), function()
			Dragon.ray(shape, c, 1.9, 0.3, 0, 1)
		end)
	end
	-- eye under a heavy brow
	Brush.fill(shape, { 0.05, 1.18, 1.35, 0.72, 1, 0.38, 0.25, 0.5 }, -0.36, c.dark, 0.1)
	Brush.fill(shape, { 0.15, 1.08, 1.2, 0.72, 0.92, 0.46, 0.32, 0.55 }, -0.4, c.white)
	Brush.fill(shape, { 0.66, 0.95, 0.8, 0.84, 0.72, 0.46, 0.6, 0.48 }, -0.44, c.dark)
	Brush.fill(shape, { -0.5, 1.75, 0.5, 1.6, 1.65, 0.95, 1.4, 0.75, 0.3, 1.2, -0.4, 1.3 }, -0.48, c.dark, 0.08)
	Brush.fill(shape, { -0.5, 1.75, 0.5, 1.6, 1.65, 0.95, 1.4, 0.75, 0.3, 1.2, -0.4, 1.3 }, -0.52, c.light)
	shape:at(CFrame.new(-0.2, 1.8, -0.5) * CFrame.Angles(0, 0, rad(50)), function() -- near horn
		Dragon.ray(shape, c, 4.6, 0.52, 0, 1)
	end)
	for i, way in ipairs({ 1, -1 }) do -- whiskers
		local root = v3(3.7, 0.55, 0)
		Forge.painted(shape, Forge.bezier({ root, root + v3(1.8, way * 1.4, 0), root + v3(1.2, way * 3.4 + 0.6, 0), root + v3(-1.6, way * 3.2 + 1, 0), root + v3(-2.2, way * 4.4 + 1, 0) }), 0.15, claw, { { c.dark, add = 0.09 }, { c.light } }, 14, -0.5 - i * 0.03, 0.04)
	end
end }

Dragon.drawings.wing = Brush.pair(function(shape, c)
	Brush.membrane(shape, c, { shoulder = v3(0, 0, 0), wrist = v3(5, 4.4, 0), root = v3(0.6, -3, 0), bone = 0.34, tips = { v3(8.4, 7.6, 0), v3(11, 3.4, 0), v3(9.4, -1.2, 0), v3(5.4, -3.6, 0) } })
end, true)

-- Hole burnt into the clouds, for the moment of the strike.
Dragon.drawings.sky = { flat = true, draw = function(shape, c)
	for i = 1, 26 do
		Brush.out(shape, i / 26 * TAU, 7, function()
			shape:at(CFrame.Angles(0, 0, 0.7), function()
				blaze(shape, c, i % 2 == 0 and 8 or 5.5, 1.5, i * 0.17, i)
			end)
		end)
	end
	Brush.rings(shape, -0.4, { { 6.2, 8, c.dark }, { 6.4, 7.7, c.main }, { 6.6, 7.2, c.light }, { 0, 6.5, c.deep }, { 0, 5.6, c.dark } }, 48)
	for i = 1, 9 do
		Forge.painted(shape, function(s)
			local a, r = i / 9 * TAU + s * 2.2, 6.2 - 5 * s
			return v3(sin(a) * r, cos(a) * r, 0)
		end, 0.7, Forge.teardrop, { { c.deep }, { c.main, size = 0.6 }, { c.light, size = 0.25 } }, 10, -0.7, 0.04)
	end
end }

function Dragon.dress(take, form)
	local coil, head = take("coil"), take("head")
	local wings = form.class ~= "Archer" and { take("wing", nil, 1), take("wing", nil, 2) } or {} -- the archer wears his own
	return function(at)
		local grow = at.rise * (0.98 + 0.22 * at.burst)
		local flap = sin(at.clock * 1.9)
		local back = at.back(9.8 + 0.25 * sin(at.clock * 1.3), 7)
		Forge.show(coil, back * CFrame.Angles(0, 0, 0.05 * sin(at.clock * 0.9) + (1 - at.rise) * 2.5), grow, 1, at.ghost)
		local neck = back * CFrame.new(v3(-1.1, 7, -2) * grow)
		local roar = at.age < at.strike + 1.7 or at.clock % 5 > 4
		Forge.show(head, neck * CFrame.Angles(0, 0, -0.2 + 0.07 * sin(at.clock * 1.3) + (roar and 0.16 or 0)), grow * 1.12, roar and 2 or 1, at.ghost * 0.75)
		for page, side in ipairs({ 1, -1 }) do
			local open = side * (0.1 + flap * 0.12 + at.burst * 0.2 - (1 - at.rise) * 1.2)
			Forge.show(wings[page], back * CFrame.new(side * 2.4 * grow, 0.4 * grow, 1.4) * CFrame.Angles(0, side * (0.2 - flap * 0.14), open), grow, 1, at.ghost)
		end
	end
end

return Dragon
