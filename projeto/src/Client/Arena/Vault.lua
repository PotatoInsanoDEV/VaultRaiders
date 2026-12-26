--!optimize 2
-- "Cofre de Cristal": a shattered platform of cut stone, laid out like the dial of
-- a colossal lock, afloat over a sea of clouds at dusk. Drawn over the solid parts of
-- Server/World/ArenaBuilder: the inside (radius 60) stays flat and clear.

local Quarry = require(script.Parent:WaitForChild("Quarry"))
local Sky = require(script.Parent:WaitForChild("Sky"))
local Rubble = require(script.Parent:WaitForChild("Rubble"))

local Vault = {}

local v3, v2, rgb = Vector3.new, Vector2.new, Color3.fromRGB
local sin, cos, rad = math.sin, math.cos, math.rad
local face, line, block, grey, STONE = Quarry.face, Quarry.line, Quarry.block, Quarry.grey, Quarry.Stone
local crack = Rubble.crack
local WHITE = Color3.new(1, 1, 1)
local TAU = math.pi * 2

local TEAL, VIOLET, RED, EMBER = rgb(64, 236, 226), rgb(176, 104, 255), rgb(255, 44, 40), rgb(255, 112, 30)
local TOPS = { rgb(106, 92, 98), rgb(98, 85, 92), rgb(113, 99, 102), rgb(92, 79, 88) }

local function polar(degrees, radius, y)
	local a = rad(degrees)
	return v3(cos(a) * radius, y or 0, sin(a) * radius)
end

---------------------------------------------------------------- floor
-- Curved flagstone between two radii and two angles; its top is y = 0.
local function flagstone(shape, r0, r1, a0, a1, top, y, chip)
	local steps = math.max(2, math.ceil((a1 - a0) / 6))
	local gap, bevel, drop = 0.15, 0.24, 0.2
	local function row(inset)
		local list = { {}, {} }
		for side, r in ipairs({ r0 + inset, r1 - inset }) do
			local slack = math.deg(inset / r)
			for i = 0, steps do
				local reach = side == 2 and chip and r + chip[i % #chip + 1] or r
				list[side][i] = polar(a0 + slack + (a1 - a0 - slack * 2) * i / steps, reach, y)
			end
		end
		return list
	end
	local lid, rim = row(gap + bevel), row(gap)
	local under, down, up = polar((a0 + a1) / 2, (r0 + r1) / 2, y - 40), v3(0, -drop, 0), STONE.dark
	for i = 1, steps do
		face(shape, { lid[1][i - 1], lid[1][i], lid[2][i], lid[2][i - 1] }, top, under)
		for side = 1, 2 do
			face(shape, { lid[side][i - 1], lid[side][i], rim[side][i] + down, rim[side][i - 1] + down }, up, under)
		end
	end
	for _, i in ipairs({ 0, steps }) do
		face(shape, { lid[1][i], lid[2][i], rim[2][i] + down, rim[1][i] + down }, up, under)
	end
end

local function arc(shape, radius, width, from, to, y, color)
	local before
	local steps = math.ceil((to - from) / 5)
	for i = 0, steps do
		local a = from + (to - from) * i / steps
		local row = { polar(a, radius - width / 2, y), polar(a, radius + width / 2, y) }
		if before then
			face(shape, { before[1], before[2], row[2], row[1] }, color, v3(0, -100, 0))
		end
		before = row
	end
end

-- A quarter of the floor from the dial outwards.
Quarry.define("floor", function(s)
	local dice = Random.new(4)
	local rings = { { 14, 25, 3 }, { 25, 37, 4 }, { 37, 40, 9 }, { 40, 53, 5 }, { 53, 64, 6 }, { 64, 74, 7 } }
	for index, ring in ipairs(rings) do
		local count, dial = ring[3], index == 3
		local cuts = {}
		for i = 0, count do
			local loose = i > 0 and i < count and not dial
			cuts[i] = (i + (loose and dice:NextNumber(-0.2, 0.2) or 0)) / count * 90
		end
		for i = 1, count do
			local top = dial and (i % 3 == 1 and STONE.dark or STONE.mid) or TOPS[dice:NextInteger(1, #TOPS)]
			if index == #rings then
				flagstone(s.stone, ring[1], ring[2], cuts[i - 1], cuts[i], top, 0, { dice:NextNumber(-1.4, 0.6), dice:NextNumber(-1, 1), dice:NextNumber(-2, 0) })
			elseif not dial and dice:NextNumber() < 0.4 then
				local middle = ring[1] + (ring[2] - ring[1]) * dice:NextNumber(0.35, 0.65)
				flagstone(s.stone, ring[1], middle, cuts[i - 1], cuts[i], top, 0)
				flagstone(s.stone, middle, ring[2], cuts[i - 1], cuts[i], TOPS[dice:NextInteger(1, #TOPS)], 0)
			else
				flagstone(s.stone, ring[1], ring[2], cuts[i - 1], cuts[i], top, 0)
			end
		end
	end
	for i = 0, 17 do -- mortar
		face(s.stone, { polar(i * 5, 12, -0.34), polar(i * 5 + 5, 12, -0.34), polar(i * 5 + 5, 73, -0.34), polar(i * 5, 73, -0.34) }, rgb(32, 25, 30), v3(0, -100, 0))
	end
	-- light rises through a few joints only: the middle stays calm
	arc(s.glow, 64, 0.34, 0, 90, -0.13, grey(0.7))
	arc(s.glow, 40, 0.24, 6, 34, -0.13, grey(0.34))
	arc(s.glow, 40, 0.24, 58, 76, -0.13, grey(0.34))
	arc(s.glow, 14, 0.26, 0, 90, -0.13, grey(0.5))
	crack(s, polar(17, 73), polar(24, 56), 0.5, 3)
	crack(s, polar(20, 64), polar(13, 57), 0.34, 5)
	crack(s, polar(61, 73), polar(55, 59), 0.44, 8)
end)

-- The dial in the middle.
Quarry.define("dial", function(s)
	for i = 0, 11 do
		flagstone(s.stone, 9.4, 14, i * 30, i * 30 + 30, i % 3 == 0 and STONE.mid or TOPS[i % 2 + 1], 0)
	end
	for i = 0, 5 do
		flagstone(s.stone, 1.2, 9.4, i * 60 + 15, i * 60 + 75, TOPS[i % 2 + 2], 0)
	end
	local below = v3(0, -100, 0)
	for i = 0, 23 do
		face(s.stone, { v3(0, -0.3, 0), polar(i * 15, 14, -0.3), polar(i * 15 + 15, 14, -0.3) }, STONE.black, below)
	end
	for i = 0, 7 do -- carved star
		local long = i % 2 == 0
		local a, reach = i * 45, long and 8.6 or 5.4
		local wide = long and 1 or 0.7
		local tip, back = polar(a, reach, 0.012), polar(a, 1.6, 0.012)
		local side = polar(a + 90, wide, 0)
		local belly = polar(a, 3, 0.012)
		face(s.stone, { back, belly + side, tip }, STONE.dark, below)
		face(s.stone, { back, belly - side, tip }, STONE.mid, below)
	end
	arc(s.glow, 9.4, 0.22, 0, 360, -0.13, grey(0.46))
	arc(s.glow, 1.3, 0.3, 0, 360, 0.01, grey(0.8))
end)

-- A quarter of the broken edge: low battlement and the cliff below.
Quarry.define("rim", function(s)
	local dice = Random.new(12)
	local heights = { 1.5, 3, 0, 2.2, 1, 3.6, 2.4, 0, 1.7, 2.9 }
	for i, height in ipairs(heights) do
		if height > 0 then
			local a0, a1 = (i - 1) * 9 + dice:NextNumber(0.3, 1.2), i * 9 - dice:NextNumber(0.2, 1.4)
			local list = {}
			for _, corner in ipairs({ { a0, 71.2 }, { (a0 + a1) / 2, 71.2 }, { a1, 71.2 }, { a1, 74.4 }, { (a0 + a1) / 2, 74.8 }, { a0, 74.4 } }) do
				local p = polar(corner[1], corner[2])
				table.insert(list, v2(p.X, p.Z))
			end
			local lean = polar(dice:NextNumber(0, 360), 0.09)
			local _, rim, low, core = block(s.stone, list, -0.6, height, { bevel = 0.34, slope = v2(lean.X, lean.Z), foot = 1.04 })
			if i % 2 == 0 then
				for k = 1, 2 do
					line(s.glow, rim[k]:Lerp(low[k], 0.36), rim[k + 1]:Lerp(low[k + 1], 0.36), 0.2, grey(0.85), core, 0.02)
				end
			end
		end
	end
	local rows, core = {}, polar(45, 40, -4)
	for r, row in ipairs({ { 74, -0.3 }, { 75.5, -4 }, { 70, -11 }, { 56, -21 }, { 34, -30 } }) do
		rows[r] = {}
		for i = 0, 10 do
			local edge = i == 0 or i == 10
			rows[r][i] = polar(i * 9, row[1] + (edge and 0 or dice:NextNumber(-3, 1.5)), row[2] + (edge and 0 or dice:NextNumber(-3, 1.5) * (r > 1 and 1 or 0)))
		end
	end
	for r = 1, #rows - 1 do
		for i = 1, 10 do
			local a, b, c, d = rows[r][i - 1], rows[r][i], rows[r + 1][i], rows[r + 1][i - 1]
			local tone = r == 1 and STONE.mid or (i + r) % 3 == 0 and STONE.black or STONE.dark
			face(s.stone, { a, b, c }, tone, core)
			face(s.stone, { a, c, d }, STONE.dark, core)
			if (i * 5 + r * 3) % 7 < 2 then
				line(s.glow, a, c, 0.5, grey(0.6), core, 0.06)
				line(s.glow, a, c, 0.2, WHITE, core, 0.1)
			end
		end
	end
end)

---------------------------------------------------------------- things that stand on the edge
-- Square shaft around the solid column, with a lit groove on every face.
local function shaft(s, y0, y1, wide0, wide1, groove)
	local core = v3(0, (y0 + y1) / 2, 0)
	for turn = 0, 3 do
		local spin = CFrame.Angles(0, turn * math.pi / 2, 0)
		local function at(x, y, out)
			local half = (wide0 + (wide1 - wide0) * (y - y0) / (y1 - y0)) / 2
			return spin * v3(x * half, y, half + (out or 0))
		end
		local tone = turn < 2 and STONE.mid or STONE.dark
		local cut = 0.72
		for _, side in ipairs({ -1, 1 }) do
			face(s.stone, { at(side * cut, y0), at(side * 0.24, y0), at(side * 0.24, y1), at(side * cut, y1) }, tone, core)
		end
		local a, b = at(cut, y0), at(cut, y1)
		local other = CFrame.Angles(0, math.pi / 2, 0)
		local function next(y)
			local half = (wide0 + (wide1 - wide0) * (y - y0) / (y1 - y0)) / 2
			return spin * other * v3(-cut * half, y, half)
		end
		face(s.stone, { a, next(y0), next(y1), b }, STONE.light, core) -- cut corner
		face(s.stone, { at(-0.24, y0, -0.1), at(0.24, y0, -0.1), at(0.24, y1, -0.1), at(-0.24, y1, -0.1) }, STONE.black, core)
		if groove then
			face(s.glow, { at(-0.11, y0 + 0.4, -0.05), at(0.11, y0 + 0.4, -0.05), at(0.11, y1 - 0.5, -0.05), at(-0.11, y1 - 0.5, -0.05) }, { grey(0.35), grey(0.35), grey(0.9) }, core)
			face(s.shine, { at(-0.035, y0 + 3, -0.02), at(0.035, y0 + 3, -0.02), at(0.035, y1 - 0.8, -0.02), at(-0.035, y1 - 0.8, -0.02) }, WHITE, core)
		end
	end
end

local function plinth(s)
	block(s.stone, Quarry.rectangle(6.3, 6.3), -0.1, 1.6, { bevel = 0.35 })
	block(s.stone, Quarry.rectangle(5.2, 5.2), 1.5, 2.5, { bevel = 0.3 })
end

Quarry.define("pillar", function(s)
	plinth(s)
	shaft(s, 2.4, 13.4, 4.7, 4.3, true)
	block(s.stone, Quarry.rectangle(5.4, 5.4), 13.2, 14.5, { bevel = 0.3, bottom = true })
	line(s.glow, v3(-2.72, 13.7, 2.72), v3(2.72, 13.7, 2.72), 0.16, grey(0.9), v3(0, 13.7, 0), 0.02)
	block(s.stone, Quarry.rectangle(4.2, 4.2), 14.4, 17, { bevel = 0.3, slope = v2(0.3, 0.16) })
	-- the broken point hovers over its own light
	Quarry.crystal(s, CFrame.new(0, 16.3, 0), 3.4, 1.7, { sides = 5 })
	s.stone:at(CFrame.new(0.2, 20.2, 0) * CFrame.Angles(0.12, 0.4, -0.14), function(shape)
		local tip = v3(0, 4.6, 0)
		local low, core = {}, v3(0, 1, 0)
		for i, c in ipairs({ v2(-1.7, -1.7), v2(1.7, -1.7), v2(1.7, 1.7), v2(-1.7, 1.7) }) do
			low[i] = v3(c.X, (i % 2) * 0.7, c.Y)
		end
		for i = 1, 4 do
			local j = i % 4 + 1
			face(shape, { low[i], low[j], tip }, i % 2 == 0 and STONE.mid or STONE.top, core)
		end
		face(shape, low, STONE.black, core)
	end)
end)

Quarry.define("stump", function(s)
	plinth(s)
	shaft(s, 2.4, 6.2, 4.7, 4.5, true)
	-- snapped top in slanted splinters
	for _, p in ipairs({ { -1.1, -1, 2.2, 2.4, 10.4, 0.5 }, { 1.1, -1.1, 2.3, 2.2, 8.6, -0.4 }, { 1, 1.1, 2.4, 2.3, 9.6, 0.6 }, { -1.2, 1.1, 2.1, 2.2, 8.5, -0.3 } }) do
		block(s.stone, Quarry.rectangle(p[3], p[4], p[1], p[2]), 6, p[5], { bevel = 0.22, slope = v2(p[6], -p[6] * 0.7) })
	end
	for i, p in ipairs({ { 1, 11.2, 0.4, 1.5 }, { -0.9, 13.2, -0.3, 1.1 }, { 0.5, 15, 0.2, 0.7 } }) do
		s.stone:at(CFrame.new(p[1], p[2], p[3]) * CFrame.Angles(i, i * 2, 0.4), function(shape)
			block(shape, Quarry.rectangle(p[4], p[4] * 0.8), -p[4] / 2, p[4] / 2, { bevel = 0.16, bottom = true, foot = 0.8 })
		end)
	end
	Quarry.crystal(s, CFrame.new(0, 6.4, 0), 4.6, 1.5, { sides = 5 })
end)

-- Pointed gate: two curved fangs of stone around a sheet of light. +Z looks inward.
Quarry.define("gate", function(s)
	for _, side in ipairs({ -1, 1 }) do
		s.stone:at(CFrame.new(side * 8, 0, 0), function(shape)
			block(shape, Quarry.rectangle(5.2, 5.8), -0.1, 2, { bevel = 0.4 })
			block(shape, Quarry.rectangle(4.2, 4.8), 1.9, 14.4, { bevel = 0.35, foot = 1.08 })
		end)
		local core = v3(side * 8, 8, 0)
		line(s.glow, v3(side * 6.1, 2.4, 2.45), v3(side * 6.1, 13.8, 2.45), 0.34, grey(0.75), core, 0.04)
		line(s.shine, v3(side * 6.1, 4, 2.48), v3(side * 6.1, 13, 2.48), 0.1, WHITE, core, 0.06)
		-- fang
		local rows = {}
		local spine = { v3(8, 14.2, 0), v3(8.6, 18, 0), v3(7.4, 22, 0), v3(4.2, 26, 0), v3(0.5, 28.6, 0) }
		for i, at in ipairs(spine) do
			local fat = 2.5 * (1 - (i - 1) / #spine) + 0.1
			local out = (v3(1, 0.35 * (i - 1), 0)).Unit
			local p = v3(at.X * side, at.Y, 0)
			out = v3(out.X * side, out.Y, 0)
			rows[i] = { p + out * fat, p + v3(0, 0, fat), p - out * fat, p - v3(0, 0, fat) }
		end
		for i = 1, #rows - 1 do
			local middle = (rows[i][1] + rows[i][3] + rows[i + 1][1] + rows[i + 1][3]) / 4
			for k = 1, 4 do
				local n = k % 4 + 1
				face(s.stone, { rows[i][k], rows[i][n], rows[i + 1][n], rows[i + 1][k] }, k == 1 and STONE.top or k == 2 and STONE.mid or STONE.dark, middle)
			end
			line(s.glow, rows[i][2]:Lerp(rows[i][3], 0.62), rows[i + 1][2]:Lerp(rows[i + 1][3], 0.62), 0.42 - i * 0.05, grey(0.75), middle, 0.05)
			line(s.shine, rows[i][2]:Lerp(rows[i][3], 0.62), rows[i + 1][2]:Lerp(rows[i + 1][3], 0.62), 0.12, WHITE, middle, 0.08)
		end
	end
	-- the way through: hard arches of light, darker towards the middle
	local function pointed(scale)
		return Quarry.mirror({ v2(0, 26 * scale), v2(3.4 * scale, 22.6 * scale), v2(5.6 * scale, 18 * scale), v2(6.1 * scale, 13 * scale), v2(6.1 * scale, 0) })
	end
	for i, layer in ipairs({ { 1, 0.5 }, { 0.93, 0.9 }, { 0.87, 0.34 }, { 0.72, 0.18 }, { 0.5, 0.08 } }) do
		Quarry.sheet(s.glow, pointed(layer[1]), -0.6 + i * 0.05, grey(layer[2]))
	end
	for _, bolt in ipairs({ { -2.4, 3, 9, 0.5 }, { 2.2, 5, 15, 0.42 }, { -0.4, 10, 19, 0.34 } }) do
		Quarry.sheet(s.glow, { v2(bolt[1], bolt[2]), v2(bolt[1] + bolt[4], (bolt[2] + bolt[3]) / 2), v2(bolt[1], bolt[3]), v2(bolt[1] - bolt[4], (bolt[2] + bolt[3]) / 2) }, -0.2, grey(0.8))
	end
end)

---------------------------------------------------------------- the vault door
local function circle(radius, corners, turn)
	local list = {}
	for i = 0, corners - 1 do
		local a = i / corners * TAU + (turn or 0)
		list[i + 1] = v2(cos(a) * radius, sin(a) * radius)
	end
	return list
end

local function gear(outer, inner, teeth)
	local list = {}
	for i = 0, teeth - 1 do
		for _, k in ipairs({ { 0.04, inner }, { 0.14, outer }, { 0.5, outer }, { 0.6, inner } }) do
			local a = (i + k[1]) / teeth * TAU
			table.insert(list, v2(cos(a) * k[2], sin(a) * k[2]))
		end
	end
	return list
end

Quarry.define("door", function(s)
	local stone = s.stone
	-- cracked wall around the solid slab (26 x 22)
	local wall = { v2(-15, 0), v2(15, 0), v2(14.4, 13), v2(15.6, 19), v2(11, 25.4), v2(4.5, 27.4), v2(1.4, 25.6), v2(-3, 29.6), v2(-10.4, 26.4), v2(-15.4, 20), v2(-14.2, 9) }
	stone:at(CFrame.new(0, -0.1, -0.9), function(shape)
		shape:plate(wall, { thick = 3.6, bevel = 0.7, face = STONE.dark, edge = STONE.mid })
	end)
	stone:at(CFrame.new(0, 11.5, 0), function(shape)
		local function disc(outline, z, thick, color, edge, trim, border)
			shape:at(CFrame.new(0, 0, z), function()
				shape:plate(outline, { thick = thick, bevel = 0.18, trim = trim, face = color, edge = edge, border = border or STONE.gold, oneSided = true })
			end)
		end
		disc(gear(12.4, 11.2, 14), 1, 1.4, STONE.mid, STONE.light)
		disc(circle(10.3, 30), 1.7, 1.2, STONE.black, STONE.gold, 0.28)
		disc(circle(8.6, 8, math.pi / 8), 2.3, 1.2, STONE.mid, STONE.light, 0.16)
		disc(circle(5.4, 24), 3, 1.2, STONE.black, STONE.gold, 0.22)
	end)
	local middle = v3(0, 11.5, -6)
	for i = 0, 7 do
		local spin = CFrame.new(0, 11.5, 0) * CFrame.Angles(0, 0, i * math.pi / 4)
		-- bolts of the lock
		stone:at(spin * CFrame.new(0, 9.4, 2.6), function(shape)
			shape:plate({ v2(-0.8, -1.5), v2(0.8, -1.5), v2(1, 1.4), v2(0, 2.2), v2(-1, 1.4) }, { thick = 0.9, bevel = 0.16, face = STONE.mid, edge = STONE.light, oneSided = true })
		end)
		line(s.glow, spin * v3(0, 8.3, 3.1), spin * v3(0, 10.9, 3.1), 0.42, grey(0.8), middle, 0.04)
		line(s.shine, spin * v3(0, 8.6, 3.12), spin * v3(0, 10.6, 3.12), 0.13, WHITE, middle, 0.08)
		local turn = spin * CFrame.Angles(0, 0, math.pi / 8)
		line(s.glow, turn * v3(0, 5.8, 2.95), turn * v3(0, 7.6, 2.95), 0.24, grey(0.55), middle, 0.05)
	end
	-- crystal heart
	s.glow:at(CFrame.new(0, 11.5, 3.62), function(shape)
		for i, layer in ipairs({ { 4.4, 1.2, 0.34 }, { 3.7, 0.95, 0.75 }, { 2.4, 0.6, 1 } }) do
			local list = {}
			for k = 0, 7 do
				local a = k / 8 * TAU
				local r = k % 2 == 0 and (k % 4 == 0 and layer[1] * 0.72 or layer[1]) or layer[2]
				list[k + 1] = v2(cos(a) * r, sin(a) * r)
			end
			Quarry.sheet(shape, list, i * 0.05, grey(layer[3]))
		end
	end)
	Quarry.sheet(s.shine, { v2(-0.55, 11.5), v2(0, 9.9), v2(0.55, 11.5), v2(0, 13.1) }, 3.85, WHITE)
	-- cracks from the door into the wall, and crystals that broke through it
	for i, c in ipairs({ { 11.6, 17, 14.6, 24 }, { -11.4, 16.4, -14, 23.5 }, { -5, 23, -4, 28.6 }, { 12.6, 7, 14.2, 2 } }) do
		local a, b = v3(c[1], c[2], 0.92), v3(c[3], c[4], 0.92)
		local bend = a:Lerp(b, 0.5) + v3(i % 2 == 0 and 1 or -1, 0.4, 0)
		for _, pair in ipairs({ { a, bend }, { bend, b } }) do
			line(s.glow, pair[1], pair[2], 0.36, grey(0.7), v3(0, 0, -20), 0.02)
			line(s.shine, pair[1], pair[2], 0.1, WHITE, v3(0, 0, -20), 0.05)
		end
	end
	for _, c in ipairs({ { 10, 23, -1, -0.5, 9, 3 }, { 13, 19, -1, -0.95, 7, 2.2 }, { 6.6, 25, -1.4, -0.12, 6, 2 }, { -12.6, 21, -1, 0.7, 8, 2.6 }, { -8.6, 25.6, -1.4, 0.3, 6.4, 2 } }) do
		Quarry.crystal(s, CFrame.new(c[1], c[2], c[3]) * CFrame.Angles(0.12, 0, c[4]), c[5], c[6])
	end
end)

---------------------------------------------------------------- far away
-- A third of a colossal lock ring, radius 10.
Quarry.define("ring", function(s)
	local function curve(r0, r1, from, to, steps, notches)
		local list = {}
		for i = 0, steps do
			local a = rad(from + (to - from) * i / steps)
			local r = r1 + (notches and i % 4 < 2 and 0.62 or 0)
			table.insert(list, v2(cos(a) * r, sin(a) * r))
		end
		for i = steps, 0, -2 do
			local a = rad(from + (to - from) * i / steps)
			table.insert(list, v2(cos(a) * r0, sin(a) * r0))
		end
		return list
	end
	s.stone:plate(curve(8, 9.5, 4, 104, 30, true), { thick = 1.1, bevel = 0.14, trim = 0.12, face = STONE.dark, edge = STONE.mid, border = STONE.gold })
	for _, z in ipairs({ 1, -1 }) do
		for i = 0, 15 do
			local a0, a1 = rad(10 + i * 5.6), rad(10 + i * 5.6 + (i % 4 == 3 and 2.4 or 5.6))
			line(s.glow, v3(cos(a0) * 8.75, sin(a0) * 8.75, z * 0.4), v3(cos(a1) * 8.75, sin(a1) * 8.75, z * 0.4), 0.26, grey(0.75), v3(0, 0, -z * 60), 0.03)
			line(s.glow, v3(cos(a0) * 8.75, sin(a0) * 8.75, z * 0.4), v3(cos(a1) * 8.75, sin(a1) * 8.75, z * 0.4), 0.09, WHITE, v3(0, 0, -z * 60), 0.06)
		end
	end
end)

-- Colossal hooded keeper leaning on his sword, 30 high, fading into the clouds.
Quarry.define("keeper", function(s)
	local edge, body, fold, low = rgb(222, 104, 112), rgb(56, 28, 70), rgb(38, 19, 54), rgb(110, 46, 96)
	local function fade(top)
		return function(_, y)
			return top:Lerp(low, math.clamp((9 - y) / 9, 0, 1))
		end
	end
	local half = { v2(0, 30.5), v2(1.5, 28.8), v2(2.5, 26), v2(2.8, 23.6), v2(4.6, 23.4), v2(7.2, 21.4), v2(7.6, 18.6), v2(6.6, 17.4), v2(7.4, 12), v2(9, 5), v2(10, 0) }
	local outline = Quarry.mirror(half)
	s.paint:at(CFrame.new(-0.42, 0.35, 0), function(shape)
		Quarry.sheet(shape, outline, 0, fade(edge))
	end)
	Quarry.sheet(s.paint, outline, 0.1, fade(body))
	Quarry.sheet(s.paint, Quarry.mirror({ v2(0, 28), v2(1.3, 26.4), v2(1.7, 24.2), v2(0, 22.4) }), 0.2, rgb(20, 9, 30))
	for _, side in ipairs({ -1, 1 }) do
		local eye = { v2(side * 0.35, 25.1), v2(side * 1.2, 25.7), v2(side * 0.9, 25) }
		Quarry.sheet(s.shine, eye, 0.3, rgb(255, 246, 220))
		Quarry.sheet(s.paint, { v2(side * 2.6, 22.4), v2(side * 6.4, 19.6), v2(side * 5.2, 17.6), v2(side * 1.4, 18.4) }, 0.2, fade(fold))
		Quarry.sheet(s.paint, { v2(side * 2.4, 16), v2(side * 4, 15.4), v2(side * 5.6, 1), v2(side * 3.4, 1) }, 0.2, fade(fold))
	end
	-- sword
	Quarry.sheet(s.paint, { v2(-0.9, 16.4), v2(0.9, 16.4), v2(0.7, 2), v2(0, 0.4), v2(-0.7, 2) }, 0.3, rgb(20, 9, 30))
	Quarry.sheet(s.paint, { v2(-3, 16.2), v2(3, 16.2), v2(2.4, 17.2), v2(-2.4, 17.2) }, 0.4, rgb(20, 9, 30))
	Quarry.sheet(s.glow, { v2(-0.24, 15.8), v2(0.24, 15.8), v2(0, 2) }, 0.45, WHITE)
	Quarry.sheet(s.paint, { v2(-0.5, 17), v2(0.5, 17), v2(0.5, 19.6), v2(-0.5, 19.6) }, 0.4, rgb(20, 9, 30))
end)

Sky.dome("duskDome", {
	seed = 5,
	stars = 46,
	star = rgb(255, 236, 226),
	bands = {
		{ -90, rgb(30, 15, 46) },
		{ -24, rgb(52, 25, 70), 2 },
		{ -9, rgb(96, 40, 92), 2 },
		{ -1, rgb(178, 72, 100), 1.4 },
		{ 4, rgb(250, 146, 92), 1.2 },
		{ 4, rgb(206, 88, 98), 1.2 },
		{ 9, rgb(158, 58, 104), 2 },
		{ 9, rgb(126, 46, 102), 2 },
		{ 18, rgb(94, 38, 100), 3 },
		{ 18, rgb(74, 31, 90), 3 },
		{ 32, rgb(50, 25, 78), 4 },
		{ 32, rgb(39, 21, 67), 4 },
		{ 54, rgb(24, 15, 50), 4 },
		{ 90, rgb(14, 10, 34) },
	},
	streaks = {
		{ -34, 27, 46, 3.4, rgb(104, 42, 100) }, { -20, 38, 60, 2.6, rgb(62, 31, 86) }, { 40, 24, 38, 2.6, rgb(122, 50, 102) },
		{ 62, 41, 54, 3.2, rgb(64, 32, 88) }, { 128, 30, 50, 3, rgb(104, 42, 100) }, { 170, 44, 60, 2.8, rgb(62, 31, 86) },
		{ -110, 26, 46, 3, rgb(110, 45, 102) }, { -150, 38, 40, 2.2, rgb(64, 32, 88) }, { 10, 57, 70, 3.4, rgb(38, 21, 68) },
	},
})

---------------------------------------------------------------- the whole place
function Vault.build(set, def)
	local origin = def.Origin
	local base = CFrame.new(origin)
	local SKY_BOSS = rgb(236, 112, 100)
	-- piece on a circle, looking at the middle
	local function ring(degrees, radius, y)
		local at = polar(degrees, radius, y or 0)
		return base * Quarry.toward(at, v3(0, at.Y, 0))
	end

	-- the floor first: without it the plain parts stay
	for i = 0, 3 do
		if not set:add("floor", base * CFrame.Angles(0, i * math.pi / 2, 0), { glow = TEAL, boss = RED }) then
			return false
		end
	end
	set:add("dial", base, { glow = TEAL, boss = RED })
	set:add("duskDome", base, { scale = Sky.Radius / 48, boss = SKY_BOSS })
	for i = 0, 3 do
		set:add("rim", base * CFrame.Angles(0, i * math.pi / 2, 0), { glow = TEAL, boss = RED })
	end
	set:add("door", ring(270, 67.5), { glow = TEAL, boss = RED, shadow = true })
	for i = 0, 15 do
		if i % 4 ~= 0 then
			local spot = polar(i * 22.5, 64.5)
			set:add(i % 3 == 0 and "stump" or "pillar", base * CFrame.new(spot), { glow = i % 2 == 0 and VIOLET or TEAL, boss = i % 2 == 0 and EMBER or RED, shadow = true })
		end
	end
	for _, side in ipairs({ -15, 15 }) do
		set:add("pillar", ring(270, 67) * CFrame.new(side, 0, 0), { glow = TEAL, boss = RED, scale = 1.3, shadow = true })
	end
	for i, degrees in ipairs({ 0, 90, 180 }) do
		set:add("gate", ring(degrees, 67), { glow = i == 2 and TEAL or VIOLET, boss = i == 2 and EMBER or RED, shadow = true })
	end

	for i, c in ipairs({ { 12, 0.8 }, { 34, 0.9 }, { 56, 1 }, { 78, 0.7 }, { 102, 0.8 }, { 124, 0.95 }, { 146, 0.9 }, { 168, 0.8 }, { 214, 1 }, { 236, 0.8 }, { 304, 0.85 }, { 326, 1 }, { 348, 0.8 } }) do
		local violet = i % 2 == 0
		set:add("cluster", ring(c[1], 66.5) * CFrame.Angles(0, i, 0), { scale = c[2], glow = violet and VIOLET or TEAL, boss = violet and EMBER or RED })
		if i % 2 == 1 then
			set:light(origin + polar(c[1], 62, 5), violet and VIOLET or TEAL, RED, 26, 1.4)
		end
	end
	set:light(origin + polar(270, 58, 11), TEAL, RED, 34, 1.6)

	-- drifting pieces of the platform; near the edge they stay low, out of the camera
	local dice = Random.new(21)
	for i = 0, 15 do
		local degrees, far = i * 22.5 + dice:NextNumber(-7, 7), i % 2 == 0
		local radius = far and dice:NextNumber(118, 165) or dice:NextNumber(86, 100)
		local y = far and dice:NextNumber(4, 44) or dice:NextNumber(-12, -4)
		local kind = i % 4 == 0 and "island" or i % 4 == 2 and "rockA" or i % 4 == 1 and "island" or "rockB"
		set:add(kind, base * CFrame.new(polar(degrees, radius, y)) * CFrame.Angles(dice:NextNumber(-0.2, 0.2), dice:NextNumber(0, 6), dice:NextNumber(-0.2, 0.2)),
			{ scale = far and dice:NextNumber(2.6, 4.4) or dice:NextNumber(1.1, 1.9), glow = i % 3 == 0 and VIOLET or TEAL, boss = RED, bob = far and 2.4 or 0.9 })
	end
	for i, c in ipairs({ { 292, 120, 20, 5 }, { 250, 132, 34, 6.4 }, { 316, 150, 48, 5.4 }, { 222, 140, 22, 7 }, { 20, 140, 26, 6 }, { 62, 128, 40, 4.6 }, { 112, 142, 24, 6.6 }, { 154, 132, 44, 5 }, { 190, 150, 30, 6 } }) do
		set:add("shard", base * CFrame.new(polar(c[1], c[2], c[3])) * CFrame.Angles(sin(i * 2) * 0.35, i, cos(i * 3) * 0.35), { scale = c[4], glow = i % 2 == 0 and TEAL or VIOLET, boss = i % 2 == 0 and RED or EMBER, bob = 3 })
	end

	-- broken rings of the lock behind the door
	for i, c in ipairs({ { 0, 6.4, 0.035 }, { 125, 6.4, 0.035 }, { 246, 6.4, 0.035 }, { 60, 4.1, -0.06 }, { 200, 4.1, -0.06 } }) do
		local outer = i <= 3
		local frame = base * CFrame.new(outer and 0 or 6, outer and 46 or 44, outer and -150 or -138) * CFrame.Angles(outer and 0.2 or -0.24, outer and 0.22 or -0.34, 0) * CFrame.Angles(0, 0, rad(c[1]))
		set:add("ring", frame, { scale = c[2], glow = outer and TEAL or VIOLET, boss = outer and RED or EMBER, spin = c[3] })
	end

	set:add("moon", Quarry.toward(Sky.spot(origin, 13, 24, 465), origin), { scale = 6.4, boss = rgb(255, 96, 80) })
	for i, c in ipairs({ { 318, 300, 5.6 }, { 212, 320, 6.2 }, { 24, 310, 6 }, { 122, 300, 5.6 }, { 160, 350, 4.6 } }) do
		set:add("keeper", ring(c[1], c[2], -52 - i * 2), { scale = c[3], glow = TEAL, boss = SKY_BOSS })
	end
	Sky.clouds(set, origin, {
		{ "Tower", -38, -5, 17 }, { "Bank", -8, -5, 15 }, { "Tower", 46, -6, 20 }, { "Bank", 80, -5, 14 }, { "Tower", 112, -6, 16 },
		{ "Bank", 146, -5, 17 }, { "Tower", 184, -6, 19 }, { "Bank", 218, -5, 15 }, { "Tower", 254, -6, 17 }, { "Bank", 292, -5, 15 },
		{ "Wisp", -22, 17, 15 }, { "Wisp", 34, 30, 13 }, { "Wisp", 96, 22, 16 }, { "Wisp", 160, 26, 14 }, { "Wisp", 236, 20, 16 },
		-- the sea of clouds below the edge
		{ "Bank", 0, -13, 19, 330 }, { "Bank", 52, -14, 20, 320 }, { "Bank", 104, -13, 19, 330 }, { "Bank", 156, -14, 20, 320 },
		{ "Bank", 208, -13, 19, 330 }, { "Bank", 260, -14, 20, 320 }, { "Bank", 310, -13, 19, 330 },
	}, nil, SKY_BOSS)

	for i, c in ipairs({ { -52, 24, 11 }, { 72, 21, 13 }, { 200, 23, 9 } }) do
		local at = Sky.spot(origin, c[1], c[2], 455)
		set:add("skyBolt", Quarry.toward(at, v3(origin.X, at.Y, origin.Z)), { scale = 15, boss = SKY_BOSS, flash = c[3] })
	end

	set:sparks(base * CFrame.new(0, 1, 0), v3(120, 1, 120), rgb(150, 255, 246), rgb(255, 130, 70), 14)
	return true
end

-- Light of the place, calm and under a boss. Names match Mood.
Vault.mood = {
	calm = {
		ClockTime = 15.4, Latitude = 30, Brightness = 2.1, Exposure = 0,
		Ambient = rgb(92, 78, 88), OutdoorAmbient = rgb(128, 108, 122), ColorShift_Top = rgb(255, 206, 178),
		Diffuse = 0.2, Specular = 0.25,
		Haze = rgb(170, 96, 140), Decay = rgb(110, 50, 100), Density = 0.06, PlainDensity = 0.36,
		Bloom = 0.22, BloomThreshold = 2, Saturation = -0.04, Contrast = 0.03, Tint = WHITE,
		Clouds = rgb(150, 84, 140), Cover = 0.7,
	},
	boss = {
		Brightness = 1.9, Ambient = rgb(94, 62, 66), OutdoorAmbient = rgb(134, 88, 92), ColorShift_Top = rgb(255, 150, 120),
		Haze = rgb(170, 44, 44), Decay = rgb(110, 20, 28), Contrast = 0.05, Saturation = -0.14, Tint = rgb(255, 238, 234), Clouds = rgb(150, 40, 46),
	},
}

return Vault
