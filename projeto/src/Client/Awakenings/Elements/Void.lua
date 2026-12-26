-- Vazio: a black sun has broken the sky; its splinters float around the hole.
local Forge = require(script.Parent.Parent:WaitForChild("Forge"))
local Brush = require(script.Parent.Parent:WaitForChild("Brush"))

local v3 = Vector3.new
local sin, cos = math.sin, math.cos
local TAU = math.pi * 2

local Void = {
	aura = { height = 14, spread = 4.6, tongues = 8, width = 0.85, fan = 18, feet = 9, seed = 61 },
	stripes = { { "rim", 0.06 }, { "white", 0.11 }, { "dark", 0.62 }, { "deep", 0.74, 0.12 }, { "main", 0.92, 0.1 }, { "light", 1 } },
	stars = 14,
	motes = { mode = "shatter", count = 8, size = 0.9, pick = true },
	drawings = {},
}

-- Splinter of black glass: glowing edge, one lit side, space inside.
local function glass(shape, c, list, z, i)
	Brush.fill(shape, list, z, c.dark, 0.17)
	Brush.fill(shape, list, z - 0.04, i % 3 == 0 and c.rim or c.light, 0.05)
	Brush.fill(shape, list, z - 0.08, c.main, -0.03)
	Brush.fill(shape, list, z - 0.12, i % 2 == 0 and c.dark or c.deep, -0.12)
end

-- Broken spike: three pieces that drift apart towards the tip.
function Void.ray(shape, c, long, wide, k, i)
	local way = i % 2 == 0 and 1 or -1
	local gap = 0.03 + 0.03 * sin(((k or 0) + i * 0.3) * TAU)
	local w, x = wide * way, 0
	glass(shape, c, { -w * 0.8, 0, w * 0.8, 0.04 * long, w * 0.95, 0.24 * long, -w * 0.72, 0.36 * long }, 0, i)
	x = w * gap * 6
	glass(shape, c, { x - w * 0.66, (0.4 + gap) * long, x + w * 0.9, (0.28 + gap) * long, x + w * 0.62, (0.6 + gap) * long, x - w * 0.42, (0.66 + gap) * long }, 0, i + 1)
	x = -w * gap * 7
	glass(shape, c, { x - w * 0.4, (0.71 + gap * 2) * long, x + w * 0.56, (0.64 + gap * 2) * long, x + w * 0.1, (1 + gap * 2) * long }, 0, i)
end

-- Smoke of nothing, curling: the tall row of the aura.
local function tendril(shape, c, long, wide, k, i)
	local way = i % 2 == 0 and 1 or -1
	Forge.painted(shape, function(s)
		return v3(way * long * (0.09 * sin(TAU * (0.8 * s - k)) * s + 0.12 * s ^ 4), long * (s - 0.08 * s ^ 6), 0)
	end, wide * 1.25, Forge.teardrop, { { c.main, add = 0.16 }, { c.light, add = 0.07 }, { c.dark, add = 0.01 }, { c.deep, size = 0.5, long = 0.7 }, { c.dark, size = 0.3, long = 0.6 } }, 10, 0, 0.05)
end
Void.aura.tongue, Void.flare = tendril, tendril

function Void.solid(shape, c, path, width)
	for i, part in ipairs({ { 0, 0.4 }, { 0.44, 0.72 }, { 0.76, 1 } }) do
		local from, to = part[1], part[2]
		Forge.strand(shape, { path = function(s)
			return path(from + (to - from) * s) + v3(0, 0, (i - 2) * width * 0.25)
		end, width = width * 1.05, steps = 5, sides = 4, radius = function(s)
			local t = from + (to - from) * s
			return (1 - t ^ 1.5) * (i == 3 and 1 - s * 0.6 or 1) + 0.05
		end, layers = { { c.dark, add = 0.12 }, { c.light, add = 0.05 }, { c.main, add = 0.01 }, { c.dark, size = 0.8 } } })
	end
end

function Void.core(shape, c, k) -- pupil in a hole
	Brush.rings(shape, 0, { { 0, 1.14, c.dark }, { 0, 1.05, c.light }, { 0, 1, c.white }, { 0, 0.94, c.dark } }, 36)
	for i = 1, 8 do
		local turn = (i - k) / 8 * TAU
		Forge.painted(shape, function(s)
			local a, r = turn + s * 1.5, 0.92 - 0.5 * s
			return v3(sin(a) * r, cos(a) * r, 0)
		end, 0.07, Forge.teardrop, { { c.main }, { c.rim, size = 0.5 } }, 7, -0.2, 0.03)
	end
	Forge.stroke(shape, function(s)
		return v3(0, (s - 0.5) * 1.1, 0)
	end, function(s)
		return 0.15 * Forge.spindle(s)
	end, 8, -0.28, c.rim)
	Forge.stroke(shape, function(s)
		return v3(0, (s - 0.5) * 0.8, 0)
	end, function(s)
		return 0.06 * Forge.spindle(s)
	end, 8, -0.32, c.white)
end

Void.drawings.mote = { frames = 3, flat = true, draw = function(shape, c, k)
	local i = math.floor(k * 3 + 0.5) + 1
	glass(shape, c, ({ { -0.5, -0.6, 0.55, -0.25, 0.15, 0.9 }, { -0.6, -0.1, 0.1, -0.8, 0.6, 0.2, -0.1, 0.75 }, { -0.35, -0.8, 0.45, -0.1, 0.3, 0.6, -0.4, 0.4 } })[i], 0, i)
end }
Void.drawings.shard = { flat = true, draw = function(shape, c)
	glass(shape, c, { -0.5, -0.6, 0.55, -0.25, 0.15, 0.9 }, 0, 1)
end }

local function night(shape, c, dice, count, near, far, z)
	for i = 1, count do
		local a, r = dice:NextNumber(0, TAU), dice:NextNumber(near, far)
		Forge.glint(shape, v3(sin(a) * r, cos(a) * r, z), dice:NextNumber(0.2, 0.5), { i % 3 == 0 and c.light or c.white })
	end
end

Void.drawings.floor = { flat = true, draw = function(shape, c)
	local dice = Random.new(3)
	for i = 1, 13 do -- plates of floor hang over the hole
		local a, b = (i + dice:NextNumber(-0.2, 0.2)) / 13 * TAU, (i + 0.82) / 13 * TAU
		local r1, r2 = dice:NextNumber(3.7, 4.4), dice:NextNumber(5.2, 6.8)
		glass(shape, c, { sin(a) * r1, cos(a) * r1, sin(a) * r2, cos(a) * r2, sin(b) * r2 * 0.92, cos(b) * r2 * 0.92, sin(b) * r1, cos(b) * r1 }, 0, i)
	end
	Brush.rings(shape, -0.05, { { 0, 3.85, c.dark }, { 0, 3.6, c.main }, { 0, 3.45, c.light }, { 0, 3.35, c.dark } }, 40)
	for i = 1, 9 do
		local turn = i / 9 * TAU
		Forge.painted(shape, function(s)
			local a, r = turn + s * 1.9, 3.3 - 2.3 * s
			return v3(sin(a) * r, cos(a) * r, 0)
		end, 0.24, Forge.teardrop, { { c.deep, add = 0.1 }, { c.main }, { c.rim, size = 0.4 } }, 10, -0.25, 0.03)
	end
	night(shape, c, dice, 9, 0.6, 3, -0.4)
end }

---------------------------------------------------------------- the black sun
Void.drawings.hole = { frames = 4, flat = true, draw = function(shape, c, k)
	for i = 1, 22 do -- light that cannot get away
		local turn, phase = i / 22 * TAU, i * 0.31
		Forge.painted(shape, function(s)
			local a = turn + 0.75 * s + 0.05 * sin((s - k + phase) * TAU)
			local r = 4.2 + (i % 2 == 0 and 2.5 or 1.5) * s
			return v3(sin(a) * r, cos(a) * r, 0)
		end, 0.6, Forge.teardrop, { { c.dark, add = 0.17 }, { c.main }, { c.rim, size = 0.55, long = 0.8 }, { c.white, size = 0.25, long = 0.5 } }, 9, 0, 0.05)
	end
	Brush.rings(shape, -0.3, { { 0, 4.75, c.main }, { 0, 4.58, c.white }, { 0, 4.4, c.dark } }, 60)
	night(shape, c, Random.new(5), 12, 3, 4.1, -0.5)
	for i, layer in ipairs({ { 3.1, 0.95, c.rim }, { 2.95, 0.78, c.dark }, { 0.95, 0.72, c.light }, { 0.32, 0.72, c.white } }) do -- it looks back
		Forge.stroke(shape, function(s)
			return v3((s - 0.5) * 2 * layer[1], 0, 0)
		end, function(s)
			return layer[2] * sin(math.pi * math.clamp(s, 0, 1)) ^ 1.1 * (0.92 + 0.08 * sin(k * TAU))
		end, 16, -0.5 - i * 0.05, layer[3])
	end
end }
-- Splinters of sky, three groups on their own orbits.
Void.drawings.sky = { frames = 3, flat = true, draw = function(shape, c, k)
	local group = math.floor(k * 3 + 0.5)
	local dice = Random.new(20 + group)
	for i = 1, 7 do -- cracks in the sky
		if group == 0 then
			Brush.out(shape, (i + dice:NextNumber(-0.3, 0.3)) / 7 * TAU, 4.6, function()
				local list = { v3(0, 0, 0) }
				for n = 1, 5 do
					list[n + 1] = v3((n % 2 == 0 and 1 or -1) * dice:NextNumber(0.2, 0.7), n * 1.25, 0)
				end
				Brush.zig(shape, list, 0.3, 0.5, { { c.dark, add = 0.14 }, { c.light, add = 0.02 }, { c.white, size = 0.45 } })
				Brush.zig(shape, { list[3], list[3] + v3(0.9, 0.5, 0), list[3] + v3(1.1, 1.5, 0) }, 0.16, 0.55, { { c.dark, add = 0.12 }, { c.light, add = 0.02 } })
			end)
		end
	end
	for i = 1, 8 do
		Brush.out(shape, (i + group / 3 + dice:NextNumber(-0.12, 0.12)) / 8 * TAU, 6.4 + group * 1, function()
			local tall, wide = dice:NextNumber(1.9, 3.5), dice:NextNumber(0.8, 1.45)
			local lean = dice:NextNumber(-0.5, 0.5)
			local list = { -wide, 0.35, lean * 0.4, -0.35, wide * 0.9, 0.2, wide * 1.1 + lean, tall * 0.6, lean, tall, -wide * 0.7 + lean * 0.5, tall * 0.7 }
			glass(shape, c, list, group * 0.3, i + group)
			for n = 1, 2 do
				Forge.glint(shape, v3(lean * 0.5 + dice:NextNumber(-0.4, 0.4), tall * (0.2 + n * 0.22), group * 0.3 - 0.14), dice:NextNumber(0.25, 0.5), { c.white })
			end
		end)
	end
end }

function Void.dress(take)
	local hole, sky = take("hole"), { take("sky", nil, 1), take("sky", nil, 2), take("sky", nil, 3) }
	return function(at)
		local back = at.back(11.6, 7)
		local grow = at.rise * (1 + 0.2 * at.burst)
		Forge.show(hole, back, grow * (1 + 0.02 * sin(at.clock * 5)), at.beat, at.ghost)
		for i, piece in ipairs(sky) do
			local drift = 1 + 0.05 * sin(at.clock * 1.3 + i * 2) + 0.35 * at.burst + 0.5 * (1 - at.rise)
			Forge.show(piece, back * CFrame.new(0, 0, 0.5) * CFrame.Angles(0, 0, at.clock * (i == 2 and -0.2 or 0.12 + i * 0.03)), at.rise * drift, 1, at.ghost)
		end
	end
end

return Void
