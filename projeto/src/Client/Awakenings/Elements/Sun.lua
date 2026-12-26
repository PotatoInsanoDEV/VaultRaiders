-- Sol: a golden corona as wide as a gate, small suns on its rim and shafts of light.
local Forge = require(script.Parent.Parent:WaitForChild("Forge"))
local Brush = require(script.Parent.Parent:WaitForChild("Brush"))

local v3 = Vector3.new
local sin, cos = math.sin, math.cos
local TAU = math.pi * 2

local Sun = {
	aura = { height = 15.5, spread = 4.7, tongues = 10, width = 0.8, fan = 20, feet = 10, seed = 71 },
	stripes = { { "deep", 0.08 }, { "rim", 0.2 }, { "white", 0.46 }, { "light", 0.6 }, { "main", 0.86 }, { "deep", 0.95 }, { "dark", 1 } },
	motes = { mode = "rise", count = 7, size = 0.85 },
	rise = true,
	drawings = {},
}

-- Straight blade of light, or a waving one for every second i.
function Sun.ray(shape, c, long, wide, k, i)
	if i % 2 == 0 then
		Forge.kite(shape, 0, 0, long * 1.04 + 0.2, wide + 0.16, 0, c.dark, 0.22)
		Forge.kite(shape, 0, 0, long, wide, -0.05, c.deep, 0.22)
		Forge.kite(shape, 0, 0, long * 0.96, wide * 0.78, -0.1, c.main, 0.22)
		Forge.kite(shape, 0, 0.02 * long, long * 0.86, wide * 0.46, -0.15, c.light, 0.22)
		Forge.kite(shape, 0, 0.04 * long, long * 0.72, wide * 0.2, -0.2, c.white, 0.22)
	else
		Forge.painted(shape, function(s)
			return v3(wide * 0.5 * sin(s * 7 - (k or 0) * TAU) * s, long * 0.86 * s, 0)
		end, wide * 0.95, Forge.teardrop, { { c.dark, add = 0.15 }, { c.deep }, { c.main, size = 0.8 }, { c.light, size = 0.46, long = 0.82 }, { c.white, size = 0.2, long = 0.6 } }, 10, 0, 0.05)
	end
end

function Sun.solid(shape, c, path, width)
	Forge.strand(shape, { path = path, width = width, steps = 9, sides = 6, radius = function(s)
		return (1 - s ^ 1.4) * (s < 0.14 and 1.35 or 1)
	end, layers = { { c.dark, add = 0.09 }, { c.deep, add = 0.03 }, { c.main, size = 0.95 }, { c.light, size = 0.74 }, { c.white, size = 0.5, from = 0.16, to = 0.95 } } })
end

function Sun.core(shape, c, k)
	Brush.rings(shape, 0, { { 0, 1.14, c.dark }, { 0, 1.05, c.main }, { 0, 0.92, c.light }, { 0, 0.8, c.main } }, 40)
	for i = 1, 12 do
		Forge.kite(shape, (i + k) / 12 * TAU, 0.2, i % 2 == 0 and 0.8 or 0.64, 0.13, -0.2, i % 2 == 0 and c.rim or c.deep, 0.3)
	end
	Brush.rings(shape, -0.2, { { 0, 0.42, c.deep }, { 0, 0.36, c.light }, { 0, 0.24, c.white } }, 24)
end

local function smallSun(shape, c, r, z)
	for i = 1, 8 do
		Forge.kite(shape, i / 8 * TAU, r * 0.5, r * (i % 2 == 0 and 1.75 or 1.4), r * 0.4, z + 0.04, c.dark, 0.3)
		Forge.kite(shape, i / 8 * TAU, r * 0.5, r * (i % 2 == 0 and 1.6 or 1.25), r * 0.27, z, i % 2 == 0 and c.light or c.main, 0.3)
	end
	shape:at(CFrame.new(0, 0, z), function()
		Brush.rings(shape, 0, { { 0, r, c.dark }, { 0, r * 0.88, c.main }, { 0, r * 0.68, c.light }, { 0, r * 0.44, c.white } }, 20)
	end)
end

Sun.drawings.mote = { flat = true, draw = function(shape, c)
	smallSun(shape, c, 0.48, 0)
end }

Sun.drawings.floor = { flat = true, draw = function(shape, c)
	for i = 1, 24 do
		Brush.out(shape, i / 24 * TAU, 4.7, function()
			Sun.ray(shape, c, i % 4 == 0 and 2.3 or 1.4, 0.34, 0, i)
		end)
	end
	Brush.rings(shape, -0.1, { { 4.1, 5.05, c.dark }, { 4.2, 4.95, c.main }, { 4.38, 4.76, c.light }, { 4.5, 4.62, c.white }, { 2.6, 3, c.dark }, { 2.7, 2.9, c.light } })
	for i = 1, 16 do -- petals between the rings
		Brush.out(shape, i / 16 * TAU, 2.95, function()
			Forge.kite(shape, 0, 0, 1.2, 0.36, -0.1, c.dark, 0.5)
			Forge.kite(shape, 0, 0.1, 1.06, 0.24, -0.14, i % 2 == 0 and c.main or c.rim, 0.5)
		end)
	end
end }

Sun.drawings.corona = { frames = 3, flat = true, draw = function(shape, c, k)
	for i = 1, 32 do
		local long = (i % 4 == 0 and 5.4 or i % 2 == 0 and 3.6 or 3) * (1 + 0.05 * sin((k + i * 0.3) * TAU))
		Brush.out(shape, i / 32 * TAU, 5.6, function()
			Sun.ray(shape, c, long, i % 4 == 0 and 0.62 or 0.48, k, i)
		end)
	end
	Brush.rings(shape, -0.3, { { 4.8, 6.4, c.dark }, { 4.94, 6.26, c.deep }, { 5.1, 6.1, c.main }, { 5.36, 5.84, c.light }, { 5.52, 5.68, c.white } }, 64)
end }
Sun.drawings.gate = { flat = true, draw = function(shape, c) -- golden wheel with eight small suns
	Brush.rings(shape, 0, { { 3.9, 4.62, c.dark }, { 4.02, 4.5, c.deep }, { 4.18, 4.34, c.light } }, 56)
	for i = 1, 8 do
		Brush.out(shape, i / 8 * TAU, 4.34, function()
			smallSun(shape, c, 0.72, -0.2)
		end)
		Brush.out(shape, (i + 0.5) / 8 * TAU, 4.2, function() -- hanging points
			shape:at(CFrame.Angles(0, 0, math.pi), function()
				Forge.kite(shape, 0, 0, 1.5, 0.34, -0.1, c.dark, 0.3)
				Forge.kite(shape, 0, 0.05, 1.3, 0.22, -0.14, c.rim, 0.3)
			end)
		end)
	end
end }
Sun.drawings.shafts = { flat = true, draw = function(shape, c) -- light falling through the wheel
	for i = 1, 9 do
		local a = math.rad(-72 + i * 14.4)
		Brush.out(shape, a, 0, function()
			local long, wide = 15 + (i * 5) % 7, 0.5 + (i * 3) % 4 * 0.22
			Brush.fill(shape, { -0.1, 3, 0.1, 3, wide, long, -wide, long }, 0, i % 2 == 0 and c.main or c.light)
		end)
	end
end }

function Sun.dress(take)
	local corona, gate, shafts = take("corona"), take("gate"), take("shafts")
	return function(at)
		local back = at.back(12, 7)
		local grow = at.rise * (1 + 0.22 * at.burst)
		Forge.show(shafts, back * CFrame.new(0, -1, 1) * CFrame.Angles(0, 0, 0.06 * sin(at.clock * 0.7)), v3(1, 1 + 0.05 * sin(at.clock * 2), 1) * grow, 1, math.max(at.ghost, 0.66))
		Forge.show(corona, back * CFrame.new(0, 0, 0.4) * CFrame.Angles(0, 0, at.clock * 0.12), grow * (1 + 0.02 * sin(at.clock * 4)), math.floor(at.clock * 8), at.ghost)
		Forge.show(gate, back * CFrame.Angles(0, 0, -at.clock * 0.3), grow * (1.3 - 0.3 * at.rise), 1, at.ghost)
	end
end

return Sun
