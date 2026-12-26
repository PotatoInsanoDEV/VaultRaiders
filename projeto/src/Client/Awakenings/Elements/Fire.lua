-- Fogo: a phoenix opens its wings behind the hero and the floor burns.
local Forge = require(script.Parent.Parent:WaitForChild("Forge"))
local Brush = require(script.Parent.Parent:WaitForChild("Brush"))

local v3 = Vector3.new
local sin, cos, rad = math.sin, math.cos, math.rad
local TAU = math.pi * 2

local Fire = {
	aura = { height = 17, spread = 4.6, tongues = 9, width = 1.2, fan = 8, feet = 10, seed = 41 },
	stripes = { { "dark", 0.06 }, { "deep", 0.2, 0.1 }, { "main", 0.45, 0.16 }, { "light", 0.72, 0.16 }, { "white", 0.94 }, { "main", 1 } },
	motes = { mode = "rise", count = 8, size = 0.9 },
	rise = true,
	drawings = {},
}

local function layers(c)
	return { { c.dark, add = 0.16 }, { c.deep, add = 0.06 }, { c.main, size = 0.86, long = 0.93 }, { c.light, size = 0.56, long = 0.74 }, { c.white, size = 0.3, long = 0.5 } }
end

-- Tongue of flame with a curl that lets go of it.
function Fire.ray(shape, c, long, wide, k, i)
	k = k or 0
	local phase = i * 0.37
	local function path(s)
		return v3(long * 0.07 * s * sin(TAU * (1.1 * s - k + phase)) + (i % 2 == 0 and 1 or -1) * long * 0.05 * s * s, long * s, 0)
	end
	Forge.painted(shape, path, wide, Forge.teardrop, layers(c), 9, 0, 0.05)
	local way = i % 2 == 0 and 1 or -1
	local from = path(0.34)
	Forge.painted(shape, Forge.bezier({ from, from + v3(way * wide * 1.5, long * 0.02, 0), from + v3(way * wide * 1.9, long * 0.16, 0), from + v3(way * wide * 1.1, long * 0.3, 0) }), wide * 0.4, Forge.teardrop, { { c.dark, add = 0.12 }, { c.deep, add = 0.04 }, { c.main, size = 0.85 }, { c.light, size = 0.45, long = 0.7 } }, 5, 0.03, 0.05)
end

function Fire.feather(shape, c, long, wide) -- burning quill
	Forge.painted(shape, Forge.bezier({ v3(0, 0, 0), v3(-long * 0.08, long * 0.4, 0), v3(long * 0.03, long * 0.75, 0), v3(long * 0.24, long, 0) }), wide * 1.1, function(s)
		return math.min(1, 0.4 + s * 2) * (1 - s ^ 2.8) * (1 + 0.14 * sin(s * 20))
	end, { { c.dark, add = 0.11 }, { c.deep }, { c.main, size = 0.82, long = 0.96 }, { c.light, size = 0.5, long = 0.86 }, { c.white, size = 0.2, long = 0.7 } }, 9, 0, 0.05)
end

function Fire.solid(shape, c, path, width)
	Forge.strand(shape, { path = path, width = width, steps = 9, sides = 6, radius = function(s)
		return math.min(1, 0.62 + s * 1.6) * (1 - s ^ 1.7)
	end, layers = { { c.dark, add = 0.1 }, { c.deep, add = 0.03 }, { c.main, size = 0.88 }, { c.light, size = 0.64, from = 0.1, to = 0.92 }, { c.white, size = 0.42, from = 0.2, to = 0.86 } } })
	for i = 1, 3 do
		local root, ahead = path(0.14 + i * 0.18), (path(1) - path(0)).Unit
		local out = ahead:Cross(v3(0, 0, i == 2 and -1 or 1))
		Forge.strand(shape, { path = Forge.bezier({ root, root + out * width * 1.3, root + out * width * 1.6 + ahead * width * 1.6, root + out * width + ahead * width * 3.2 }), width = width * 0.5, steps = 6, sides = 5, layers = { { c.dark, add = 0.07 }, { c.main }, { c.light, size = 0.5, to = 0.7 } } })
	end
end

function Fire.core(shape, c, k) -- whirl of embers
	Brush.rings(shape, 0, { { 0, 1.12, c.dark }, { 0, 1.02, c.light }, { 0, 0.92, c.main }, { 0, 0.78, c.deep } }, 36)
	for i = 1, 6 do
		local turn = (i + k) / 6 * TAU
		Forge.painted(shape, function(s)
			local a, r = turn + s * 2, 0.78 - 0.62 * s
			return v3(sin(a) * r, cos(a) * r, 0)
		end, 0.2, Forge.teardrop, { { c.dark, add = 0.04 }, { c.main }, { c.light, size = 0.5, long = 0.8 } }, 8, -0.22, 0.03)
	end
	Brush.rings(shape, -0.36, { { 0, 0.3, c.light }, { 0, 0.2, c.white } }, 16)
end

Fire.drawings.mote = { flat = true, draw = function(shape, c) -- burning feather
	Forge.twoFaced(shape, Forge.bezier({ v3(-0.1, -0.8, 0), v3(0.35, -0.2, 0), v3(-0.25, 0.4, 0), v3(0.2, 1, 0) }), 0.3, Forge.spindle, { { c.dark, add = 0.09 }, { c.main }, { c.light, size = 0.6 }, { c.white, size = 0.24 } }, 8, 0.02)
end }

Fire.drawings.floor = { frames = 3, flat = true, draw = function(shape, c, k)
	Brush.rings(shape, 0, { { 3.1, 5, c.dark }, { 3.4, 4.7, c.deep }, { 3.75, 4.5, c.main }, { 4, 4.3, c.light } }, 48)
	for i = 1, 20 do -- flames lie outwards and inwards
		Brush.out(shape, i / 20 * TAU, 4.3, function()
			Fire.ray(shape, c, (i % 2 == 0 and 2.4 or 1.6) * (0.9 + 0.15 * sin((k + i * 0.37) * TAU)), 0.36, k, i)
		end)
		Brush.out(shape, (i + 0.5) / 20 * TAU, 3.7, function()
			shape:at(CFrame.Angles(0, 0, math.pi + 0.5), function()
				Forge.painted(shape, Forge.bezier({ v3(0, 0, 0), v3(0.2, 0.5, 0), v3(0, 1.1 + 0.3 * sin((k + i * 0.6) * TAU), 0) }), 0.24, Forge.teardrop, { { c.dark, add = 0.1 }, { c.main }, { c.light, size = 0.5, long = 0.7 } }, 5, 0, 0.04)
			end)
		end)
	end
end }

---------------------------------------------------------------- the phoenix
local function plume(shape, c, from, degrees, long, wide, depth, curl)
	local a = rad(degrees)
	local out, across = v3(cos(a), sin(a), 0), v3(sin(a), -cos(a), 0)
	local path = Forge.bezier({ from, from + out * long * 0.4 - across * long * 0.1, from + out * long * 0.72 + across * long * 0.08, from + out * long + across * long * (curl or 0.24) })
	Forge.painted(shape, path, wide, function(s)
		return math.min(1, 0.4 + s * 2) * (1 - s ^ 2.6) * (1 + 0.12 * sin(s * 22))
	end, { { c.dark, add = 0.16 }, { c.deep }, { c.main, size = 0.8, long = 0.96 }, { c.light, size = 0.5, long = 0.85 }, { c.white, size = 0.2, long = 0.7 } }, 9, depth, 0.03)
end

local function arm(t) -- right wing: 0 shoulder, 1 wrist, 2 tip
	if t <= 1 then
		return v3(0.6 + 4 * t, 0.4 + 3.6 * t + sin(t * math.pi) * 0.9, 0)
	end
	return v3(4.6 + 2 * (t - 1), 4 + 1.8 * (t - 1), 0)
end

Fire.drawings.wing = Brush.pair(function(shape, c)
	for i = 0, 8 do
		plume(shape, c, arm(1 + i / 8), -58 + 128 * i / 8, 5 + sin(i / 8 * 2.8) * 2.4, 0.62, 0.6 - i * 0.05)
	end
	for i = 0, 6 do
		plume(shape, c, arm(0.12 + 0.95 * i / 6), -84 + 22 * i / 6, 3 + 2.2 * i / 6, 0.58, 0.1 - i * 0.05)
	end
	for i = 0, 9 do
		local t = i / 9 * 1.95
		plume(shape, c, arm(t) + v3(0, 0.15, 0), t < 1 and -70 + 34 * t or -36 + (t - 1) * 88, 1.9, 0.42, -0.32 - i * 0.02)
	end
end, true)

Fire.drawings.bird = { frames = 2, flat = true, draw = function(shape, c, k)
	for i = -2, 2 do -- tail with an eye at each tip
		local tip = v3(i * 1.9, -9 + math.abs(i) * 1.5, 0)
		local path = Forge.bezier({ v3(0, -1, 0), v3(i * 0.3, -4, 0), v3(i * 2.2, -5, 0), tip })
		Forge.painted(shape, path, 0.5, Forge.spindle, { { c.dark, add = 0.15 }, { c.main }, { c.light, size = 0.5 } }, 10, 0.8 + math.abs(i) * 0.1, 0.05)
	end
	for i = 1, 11 do -- ruff of flames around the neck
		local a = rad(-125 + i * 21)
		shape:at(CFrame.new(0, 1.6, 0.3) * CFrame.Angles(0, 0, -a), function()
			Fire.ray(shape, c, 2.8 + 0.5 * sin(i * 2 + k * TAU), 0.55, k, i)
		end)
	end
	Brush.plate(shape, c, { -1.5, 1.4, -1.2, -0.8, 0, -2.8, 1.2, -0.8, 1.5, 1.4, 0.8, 2.6, -0.8, 2.6 }, 0, { face = c.main, edge = c.dark, line = c.light, round = 3, trim = 0.14 })
	for row = 0, 2 do -- breast feathers
		for i = -1 + row * 0.5, 1 - row * 0.5 do
			Forge.painted(shape, Forge.bezier({ v3(i * 0.85, 1.7 - row * 0.95, 0), v3(i * 0.8, 1.1 - row * 0.95, 0), v3(i * 0.7, 0.3 - row * 0.95, 0) }), 0.36, Forge.teardrop, { { c.deep, add = 0.08 }, { c.light }, { c.white, size = 0.5 } }, 5, -0.2 - row * 0.05, 0.04)
		end
	end
	-- neck and head turned to one side, beak open
	Forge.painted(shape, Forge.bezier({ v3(-0.1, 1.2, 0), v3(-1.6, 3.4, 0), v3(-0.9, 5, 0), v3(0.7, 5.4, 0) }), 1.15, function(s)
		return 1 - 0.45 * s
	end, { { c.dark, add = 0.17 }, { c.deep }, { c.main, size = 0.84 }, { c.light, size = 0.36 } }, 12, -0.3, 0.05)
	for i = 1, 5 do -- feathers down the neck
		local at = Forge.bezier({ v3(-0.1, 1.2, 0), v3(-1.6, 3.4, 0), v3(-0.9, 5, 0) })(i / 6)
		shape:at(CFrame.new(at.X - 0.45, at.Y, -0.52 - i * 0.02) * CFrame.Angles(0, 0, rad(118 - i * 9)), function()
			Fire.ray(shape, c, 1.9, 0.34, k, i)
		end)
	end
	for i = 1, 4 do -- crest
		shape:at(CFrame.new(0.4 - i * 0.42, 6.75 - i * 0.3, -0.55) * CFrame.Angles(0, 0, rad(2 + i * 21)), function()
			Fire.ray(shape, c, 4.6 - i * 0.45, 0.5, k, i)
		end)
	end
	local first = #shape.points + 1
	Brush.plate(shape, c, { -0.9, 4.6, 0.1, 4.3, 1.3, 4.6, 1.7, 5.2, 1.2, 5.9, 0.2, 6.3, -0.7, 5.9, -1.1, 5.2 }, -0.62, { face = c.main, edge = c.dark, line = c.light, round = 3, trim = 0.12 })
	for depth, layer in ipairs({ { c.dark, 0.13 }, { c.light, 0 } }) do -- hooked beak
		Brush.fill(shape, { 1.2, 4.95, 1.9, 4.8, 2.2, 4.35, 1.6, 4.4, 1, 4.6 }, -0.74 - depth * 0.04, layer[1], layer[2])
		Brush.fill(shape, { 1.1, 5.85, 2.1, 5.7, 2.75, 5.15, 2.72, 4.5, 2.2, 5.02, 1.3, 5.1 }, -0.82 - depth * 0.04, layer[1], layer[2])
	end
	Brush.fill(shape, { 1.4, 5.65, 2.1, 5.5, 2.4, 5.25, 1.5, 5.35 }, -0.95, c.white)
	Brush.fill(shape, { -0.35, 5.95, 0.95, 5.5, 0.75, 5.05, 0.1, 5.05 }, -0.88, c.dark, 0.1)
	Brush.fill(shape, { -0.05, 5.7, 0.8, 5.42, 0.65, 5.15, 0.2, 5.18 }, -0.92, c.white)
	for i = first, #shape.points do -- a big head reads from afar
		local at = shape.points[i] - v3(0.3, 5.1, 0)
		shape.points[i] = v3(0.3 + at.X * 1.35, 5.3 + at.Y * 1.35, at.Z)
	end
end }

function Fire.dress(take)
	local bird, wings = take("bird"), { take("wing", nil, 1), take("wing", nil, 2) }
	return function(at)
		local grow = at.rise * (0.92 + 0.25 * at.burst)
		local flap = sin(at.clock * 2.6)
		local body = at.back(9.6 + flap * 0.25, 6.4)
		Forge.show(bird, body * CFrame.new(0, 0, -0.3), grow, math.floor(at.clock * 5), at.ghost)
		for page, side in ipairs({ 1, -1 }) do
			local open = (1 - at.rise) * -1.1 + flap * 0.13 + at.burst * 0.25
			Forge.show(wings[page], body * CFrame.new(side * 0.5 * grow, 0.6 * grow, 0.4) * CFrame.Angles(0, side * (0.18 - flap * 0.12), side * open), grow, 1, at.ghost)
		end
	end
end

return Fire
