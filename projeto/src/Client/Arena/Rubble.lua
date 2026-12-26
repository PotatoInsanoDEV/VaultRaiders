--!optimize 2
-- Pieces shared by the battle places: crystals, boulders and broken floor adrift.

local Quarry = require(script.Parent:WaitForChild("Quarry"))

local Rubble = {}

local v3, v2 = Vector3.new, Vector2.new
local sin, cos = math.sin, math.cos
local face, line, block, grey, STONE = Quarry.face, Quarry.line, Quarry.block, Quarry.grey, Quarry.Stone
local WHITE = Color3.new(1, 1, 1)
local TAU = math.pi * 2

-- Jagged lit crack across the stones.
function Rubble.crack(s, from, to, width, seed)
	local floor = from.Y
	local dice, points = Random.new(seed), {}
	local side = (to - from):Cross(Vector3.yAxis).Unit
	for i = 0, 6 do
		points[i + 1] = from:Lerp(to, i / 6) + side * (i > 0 and i < 6 and (i % 2 == 0 and 1 or -1) * dice:NextNumber(0.4, 1.3) or 0)
	end
	local function lay(shape, wide, y, color)
		local flat = {}
		for i, p in ipairs(points) do
			flat[i] = v3(p.X, floor + y, p.Z)
		end
		Quarry.crack(shape, flat, wide, color, Vector3.yAxis)
	end
	lay(s.stone, width * 2.6, 0.008, STONE.black)
	lay(s.glow, width, 0.016, grey(0.6))
	lay(s.glow, width * 0.4, 0.022, WHITE)
end

---------------------------------------------------------------- crystals and floating stone
Quarry.define("cluster", function(s)
	for i, c in ipairs({ { 0, 0, 0, 0, 8.4, 2.3 }, { 1.4, 0.5, -0.42, 0.14, 5.8, 1.7 }, { -1.3, 0.6, 0.44, 0.2, 5.2, 1.6 }, { 0.5, 1.5, -0.2, 0.62, 3.6, 1.3 }, { -0.7, -1.3, 0.24, -0.5, 4.4, 1.4 }, { 2.4, -0.5, -0.86, -0.2, 3, 1.1 } }) do
		Quarry.crystal(s, CFrame.new(c[1], -0.3, c[2]) * CFrame.Angles(c[4], 0, c[3]), c[5], c[6], { turn = i })
	end
	for i = 0, 5 do
		local a = i / 6 * TAU + 0.3
		s.stone:at(CFrame.new(cos(a) * 2.6, 0, sin(a) * 2.6) * CFrame.Angles(0.2, i, 0.16), function(shape)
			block(shape, Quarry.rectangle(1.9, 1.6), -0.3, 0.6 + (i % 3) * 0.35, { bevel = 0.2, foot = 1.1 })
		end)
	end
end)

Quarry.define("shard", function(s) -- floats alone; the origin is its middle
	Quarry.crystal(s, CFrame.new(0, -1.6, 0), 6.6, 2.5, { point = 0.42, waist = 0.26, neck = 0.66 })
end)

Quarry.define("rockA", function(s)
	Quarry.boulder(s, 4, 7, { { 1.1, 1.2 }, { 0.5, 1.9 }, { -0.8, 1.35 }, { -2, 0.7 }, { -3.2, 0.05 } }, nil, 0.3)
end)
Quarry.define("rockB", function(s)
	Quarry.boulder(s, 11, 6, { { 0.8, 0.9 }, { 0.3, 1.5 }, { -0.7, 1.25 }, { -1.5, 0.1 } }, v3(1.3, 1, 0.9), 0.35)
end)

-- A piece of the platform that drifted away.
Quarry.define("island", function(s)
	local outline = { v2(-4.4, -2.4), v2(-1.2, -3.8), v2(2.8, -3.1), v2(4.6, -0.4), v2(3.4, 2.8), v2(-0.4, 3.6), v2(-3.6, 2.2) }
	local dice = Random.new(3)
	local _, rim, low = block(s.stone, outline, -1.4, 0.4, { bevel = 0.3, foot = 0.96 })
	local core, deep, tip = v3(0, -1.6, 0), {}, v3(0.6, -7.4, 0.3)
	for i, p in ipairs(outline) do
		deep[i] = v3(p.X * 0.58, -3.6 + dice:NextNumber(-0.9, 0.9), p.Y * 0.58)
	end
	for i = 1, #outline do
		local j = i % #outline + 1
		face(s.stone, { low[i], low[j], deep[j], deep[i] }, i % 2 == 0 and STONE.dark or STONE.black, core)
		face(s.stone, { deep[i], deep[j], tip }, i % 2 == 0 and STONE.black or STONE.dark, core)
		line(s.glow, rim[i]:Lerp(low[i], 0.62), rim[j]:Lerp(low[j], 0.62), 0.2, grey(0.8), core, 0.03)
		if i % 2 == 1 then
			line(s.glow, low[i], deep[i], 0.26, grey(0.6), core, 0.05)
			line(s.glow, low[i], deep[i], 0.1, WHITE, core, 0.08)
		end
	end
	Rubble.crack(s, v3(-3, 0.4, -1.6), v3(2.4, 0.4, 1.8), 0.24, 4)
end)

return Rubble
