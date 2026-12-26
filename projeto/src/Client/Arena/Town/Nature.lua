--!optimize 2
-- What grows and drifts in the city: trees with crowns of layered leaves, flower beds,
-- hedges, benches, reeds, boats, birds, petals and small islands above the roofs.
-- "natureBeds" and "natureYard" are drawn at their places in the city, the others are copied.
-- Lamps, garlands and crates belong to Plaza and Market.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Quarry = require(script.Parent.Parent:WaitForChild("Quarry"))
local Trowel = require(script.Parent:WaitForChild("Trowel"))
local Plan = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("CityPlan"))

local Nature = {}

local v3, v2, rgb = Vector3.new, Vector2.new, Color3.fromRGB
local sin, cos, rad = math.sin, math.cos, math.rad
local face, line, block, shade = Quarry.face, Quarry.line, Quarry.block, Quarry.shade
local facet, beam, polar = Trowel.facet, Trowel.beam, Plan.polar
local STONE, WOOD, GOLD, IRON, LEAF = Trowel.Stone, Trowel.Wood, Trowel.Gold, Trowel.Iron, Trowel.Leaf
local TAU = math.pi * 2
local LIGHT = v3(-0.4, 0.75, 0.5).Unit
local WHITE = Color3.new(1, 1, 1)
local LAWN, WATER = -0.15, -0.75

local BARK = Trowel.tones(rgb(240, 192, 164), rgb(190, 138, 132), rgb(158, 108, 122), rgb(112, 78, 112), rgb(76, 54, 92))
-- the crowns are seen from below: their shadows stay in colour
local CHERRY = Trowel.tones(rgb(255, 238, 236), rgb(255, 202, 216), rgb(255, 172, 206), rgb(250, 132, 190), rgb(204, 94, 172))
local WISTERIA = Trowel.tones(rgb(252, 240, 255), rgb(226, 200, 255), rgb(192, 160, 255), rgb(156, 122, 244), rgb(116, 90, 208))
local PINE = Trowel.tones(rgb(224, 250, 146), rgb(146, 230, 140), rgb(80, 200, 150), rgb(46, 156, 152), rgb(36, 114, 138))
local HEDGE = Trowel.tones(rgb(222, 244, 140), rgb(156, 214, 120), rgb(104, 180, 116), rgb(66, 138, 118), rgb(44, 98, 108))
local ROCK = Trowel.tones(rgb(240, 220, 216), rgb(196, 176, 194), rgb(160, 142, 180), rgb(112, 102, 156), rgb(74, 68, 120))
-- the islands hang in front of the sky: their rock takes some of its colour
local ISLE = Trowel.tones(rgb(238, 224, 232), rgb(208, 196, 222), rgb(182, 170, 212), rgb(146, 140, 196), rgb(112, 108, 170))
local PETALS = {
	LEAF.Blossom,
	Trowel.tones(rgb(255, 250, 236), rgb(250, 236, 224), rgb(224, 204, 216), rgb(164, 146, 190), rgb(110, 98, 150)),
	LEAF.Gold,
	Trowel.tones(rgb(190, 214, 255), rgb(120, 154, 240), rgb(86, 116, 210), rgb(62, 78, 164), rgb(44, 52, 118)),
	Trowel.tones(rgb(255, 178, 160), rgb(236, 98, 100), rgb(204, 62, 88), rgb(146, 40, 82), rgb(96, 28, 68)),
	LEAF.Lilac,
}

---------------------------------------------------------------- crowns
-- From the top to the skirt: where a leaf begins, is widest and ends (degrees above the
-- waist of the clump), how many go around, and its tone.
local ROWS = {
	{ 90, 58, 26, 7, 1 },
	{ 62, 30, -4, 10, 2 },
	{ 34, 0, -32, 11, 3 },
	{ 4, -28, -62, 8, 4 },
}
local ORDER = { "light", "light", "top", "mid", "dark", "black", "black" }

-- Rounded clumps of overlapping pointed leaves. clumps = { { x, y, z, radius, flatness = 0.62 }, ... };
-- leaves buried in a neighbour are left out.
local function crown(shape, clumps, tones, seed)
	local dice = Random.new(seed)
	for n, clump in ipairs(clumps) do
		local middle, r, flat = v3(clump[1], clump[2], clump[3]), clump[4], clump[5] or 0.62
		local small, leaves = r < 1.3, math.clamp(r / 2.6, 0.55, 1.2) -- leaves of one size
		local function on(turn, high, grow)
			local level = cos(rad(high)) * r * grow
			return middle + v3(sin(turn) * level, sin(rad(high)) * r * flat * grow, cos(turn) * level)
		end
		local function buried(p)
			for m, other in ipairs(clumps) do
				if m ~= n then
					local d = p - v3(other[1], other[2], other[3])
					if v3(d.X, d.Y / (other[5] or 0.62), d.Z).Magnitude < other[4] * 0.8 then
						return true
					end
				end
			end
			return false
		end
		local turn = dice:NextNumber(0, TAU)
		for k, row in ipairs(ROWS) do
			local count = math.max(5, math.floor(row[4] * leaves + 0.5))
			local step = TAU / count
			-- one closed skirt of a flat tone; its hem of leaves lies over the next one
			local hem = {}
			for i = 0, count - 1 do
				hem[i] = turn + (i + k * 0.5 + dice:NextNumber(-0.16, 0.16)) * step
			end
			hem[count] = hem[0] + TAU
			for i = 0, count - 1 do
				local a0, a1 = hem[i], hem[i + 1]
				local a = (a0 + a1) / 2
				local heart = on(a, row[2], 1.02)
				if not (small and k == 4) and not buried(heart) then
					local b, c = on(a0, row[2], 1), on(a1, row[2], 1)
					local tip = on(a + dice:NextNumber(-0.1, 0.1), row[2] + (row[3] - row[2]) * dice:NextNumber(0.85, 1.35), 1.19)
					local sun = (heart - middle).Unit:Dot(LIGHT)
					local tone = row[5] + (sun > 0.38 and -1 or sun < -0.35 and 1 or 0)
					local color, next = tones[ORDER[tone + 1]], tones[ORDER[tone + 2]]
					face(shape, k > 1 and { on(a0, row[1], 0.93), on(a1, row[1], 0.93), c, b } or { middle + v3(0, r * flat, 0), c, b }, color, middle)
					local fold = on(a, row[2], 1.05)
					face(shape, { b, fold, tip }, color, middle)
					face(shape, { fold, c, tip }, color:Lerp(next, 0.4), middle)
				end
			end
		end
		-- small groups of leaves that catch the light
		for i = 1, small and 0 or 2 do
			local a, high = turn + i * 2.2, dice:NextNumber(-14, 34)
			if not buried(on(a, high, 1.05)) then
				for c = 0, 2 do
					local x, y = a + (c - 1) * 0.42 / leaves, high + (c % 2) * 13
					local wide, long = 0.15 / leaves, 15 / leaves
					face(shape, { on(x - wide, y, 1.06), on(x, y + long * 0.7, 1.05), on(x + wide, y, 1.06), on(x, y - long, 1.16) }, high > 14 and tones.light or tones.top, middle)
				end
			end
		end
		-- the hollow below, in two shades
		local root = middle - v3(0, r * flat * 0.8, 0)
		for i = 0, 6 do
			local p, q = on(turn + i / 7 * TAU, small and 6 or -20, 0.95), on(turn + (i + 1) / 7 * TAU, small and 6 or -20, 0.95)
			face(shape, { root, p, q }, i % 2 == 0 and tones.black or tones.black:Lerp(tones.dark, 0.4), middle)
		end
	end
end

-- Bent round wood through `points`, from radius r0 to r1; `flare` widens its foot.
local function bough(shape, points, r0, r1, o)
	o = o or {}
	local sides, tones, rows = o.sides or 5, o.tones or BARK, {}
	local path = Trowel.curve(points, o.step or 1.5)
	for k, sample in ipairs(path) do
		local t = (k - 1) / (#path - 1)
		local side = sample.along:Cross(math.abs(sample.along.Z) > 0.8 and Vector3.xAxis or Vector3.zAxis).Unit
		local up = side:Cross(sample.along).Unit
		local radius = r0 + (r1 - r0) * t + (o.flare or 0) * math.max(0, 1 - t * 4) ^ 2
		rows[k] = {}
		for i = 1, sides do
			local a = (i + k * (o.twist or 0)) / sides * TAU
			rows[k][i] = sample.at + (side * sin(a) + up * cos(a)) * radius * (i % 2 == 0 and 1 or 0.86)
		end
	end
	for k = 1, #rows - 1 do
		local core = (path[k].at + path[k + 1].at) / 2
		for i = 1, sides do
			local j = i % sides + 1
			local a, b, c, d = rows[k][i], rows[k][j], rows[k + 1][j], rows[k + 1][i]
			local color = shade(a, b, c, core, tones)
			face(shape, { a, b, c }, color, core)
			face(shape, { a, c, d }, color, core)
			if o.ridges and i % 2 == 0 and color ~= tones.black then -- bark catches the light
				line(shape, a, d, 0.09, tones.light, core, 0.03)
			end
		end
	end
end

local function roots(shape, count, reach, seed)
	local dice = Random.new(seed)
	for i = 1, count do
		local a = (i + dice:NextNumber(-0.2, 0.2)) / count * TAU
		local out = v3(sin(a), 0, cos(a))
		bough(shape, { out * 0.35 + v3(0, 1.3, 0), out * reach * 0.55 + v3(0, 0.45, 0), out * reach * dice:NextNumber(0.9, 1.2) - v3(0, 0.35, 0) }, 0.5, 0.12, { sides = 4, step = 1.1 })
	end
end

---------------------------------------------------------------- trees
-- Cherry: flat clouds of blossom on a bent trunk.
Quarry.define("treeBlossom", function(s)
	local shape = s.stone
	bough(shape, { v3(0, -0.4, 0), v3(0.9, 2.6, 0.2), v3(-0.6, 5.8, 0), v3(0.5, 9, 0.2), v3(0, 12.4, 0) }, 0.95, 0.4, { sides = 7, flare = 0.7, twist = 0.12, ridges = true })
	bough(shape, { v3(-0.5, 5.4, 0), v3(-2.9, 7.6, 0.7), v3(-5, 10.6, 1) }, 0.52, 0.2)
	bough(shape, { v3(0.2, 7.2, 0), v3(2.7, 8.4, -0.5), v3(5.2, 11.2, -0.8) }, 0.5, 0.2)
	bough(shape, { v3(0.4, 8.6, 0), v3(0.3, 10, -2.2), v3(0.8, 12, -4) }, 0.4, 0.18)
	bough(shape, { v3(0.1, 7.8, 0.2), v3(-0.8, 9.2, 2), v3(-1, 11.6, 3.8) }, 0.4, 0.18)
	roots(shape, 5, 2.5, 4)
	crown(shape, {
		{ 0.2, 14.4, 0, 3.7, 0.68 }, { -4.9, 11.7, 1, 3, 0.62 }, { 5.2, 12.4, -0.8, 3, 0.62 }, { 0.8, 12.9, -4.2, 2.8 }, { -0.9, 12.5, 4, 2.8 },
		{ 3, 11.1, 3.2, 1.7 }, { -3.6, 13.6, -2.8, 2 }, { -7.6, 10.6, -0.4, 1.5 }, { 7.9, 11.4, 0.7, 1.5 }, { 3.4, 15.4, -1.8, 1.8 }, { -1.8, 16.6, 0.8, 1.7 },
	}, CHERRY, 5)
end)

-- Wisteria: a wide umbrella with long hanging strands.
Quarry.define("treeLilac", function(s)
	local shape, dice = s.stone, Random.new(3)
	bough(shape, { v3(0.5, -0.4, 0.2), v3(-0.6, 2.8, 0.6), v3(0.5, 6, -0.5), v3(-0.2, 9.4, 0.3), v3(0, 12.4, 0) }, 0.8, 0.45, { sides = 6, flare = 0.6, ridges = true })
	bough(shape, { v3(-0.6, -0.4, -0.3), v3(0.7, 2.6, -0.5), v3(-0.6, 5.8, 0.5), v3(0.5, 9, -0.2) }, 0.6, 0.35, { flare = 0.4 })
	roots(shape, 5, 2.4, 9)
	local clumps = { { 0, 14.2, 0, 4.2, 0.56 }, { 1.6, 16, -0.6, 2.2 }, { -1.9, 15.6, 0.9, 1.8 } }
	for i = 0, 5 do
		local a = i / 6 * TAU + 0.3
		local reach = i % 2 == 0 and 5 or 4.2
		local at = v3(sin(a) * reach, 12.2 + (i % 3) * 0.5, cos(a) * reach)
		bough(shape, { v3(0, 9 + (i % 2) * 0.8, 0), v3(at.X * 0.5, 10.4, at.Z * 0.5), at }, 0.34, 0.14, { sides = 4 })
		table.insert(clumps, { at.X, at.Y, at.Z, i % 2 == 0 and 2.7 or 2.2, 0.55 })
	end
	crown(shape, clumps, WISTERIA, 8)
	-- strands: skirts of petals that get smaller and paler
	for i = 0, 19 do
		local a, reach = i / 20 * TAU + dice:NextNumber(-0.1, 0.1), dice:NextNumber(4.4, 6.9)
		local at, tiers = v3(sin(a) * reach, 11.5, cos(a) * reach), 4 + i % 2
		for k = 0, tiers - 1 do
			local wide, y = 0.68 * (1 - k / (tiers + 1)), at.Y - k * 0.72
			local tone = k == 0 and WISTERIA.dark or k < tiers - 2 and WISTERIA.mid or k < tiers - 1 and WISTERIA.top or WISTERIA.light
			for c = 0, 2 do
				local p, q = (c + k * 0.5) / 3 * TAU, (c + 1 + k * 0.5) / 3 * TAU
				local top = v3(at.X, y, at.Z)
				face(shape, { top, top + v3(sin(p) * wide, -0.62, cos(p) * wide), top + v3(sin((p + q) / 2) * wide * 0.7, -1.2, cos((p + q) / 2) * wide * 0.7), top + v3(sin(q) * wide, -0.62, cos(q) * wide) }, c % 2 == 0 and tone or tone:Lerp(WISTERIA.dark, 0.28), top - v3(0, 0.6, 0))
			end
		end
	end
end)

-- Cloud pine: flat pads that climb around a leaning trunk.
Quarry.define("treeJade", function(s)
	local shape = s.stone
	bough(shape, { v3(0, -0.4, 0), v3(-1, 3, 0.3), v3(1.1, 6.6, 0), v3(-0.9, 10.4, 0.2), v3(0.8, 14, 0), v3(0.2, 17, 0) }, 0.95, 0.28, { sides = 7, flare = 0.7, twist = 0.1, ridges = true })
	roots(shape, 5, 2.4, 6)
	bough(shape, { v3(0.9, 6.4, 0), v3(3, 7.6, 0.8), v3(4.6, 9.6, 1.4) }, 0.45, 0.2)
	bough(shape, { v3(-0.6, 9.2, 0), v3(-2.8, 10.2, -0.7), v3(-4.4, 11.8, -1.2) }, 0.4, 0.2)
	bough(shape, { v3(0.2, 12, 0), v3(1.8, 13, -0.8), v3(3.2, 14.2, -1.2) }, 0.34, 0.18)
	crown(shape, {
		{ 4.4, 10.4, 1.4, 3.3, 0.42 }, { -4.2, 12.6, -1.2, 3.2, 0.42 }, { 2.8, 14.9, -1.1, 2.8, 0.44 }, { -1.1, 16.6, 0.8, 2.5, 0.46 }, { 0.5, 18.6, 0, 1.9, 0.62 },
		{ -1.6, 10.6, 3, 2, 0.46 }, { 0.6, 12.4, -3.4, 1.9, 0.46 }, { 7.4, 9.9, 0.3, 1.4, 0.5 }, { -7, 12, -0.4, 1.4, 0.5 },
	}, PINE, 11)
end)

---------------------------------------------------------------- flowers and beds
local BELOW = v3(0, -1000, 0)

-- Open flower of folded petals, `out` = where it looks.
local function flower(shape, at, r, tones, out, turn)
	local side = out:Cross(math.abs(out.Z) > 0.8 and Vector3.xAxis or Vector3.zAxis).Unit
	local up = side:Cross(out).Unit
	local function on(a, reach, rise)
		return at + (side * sin(a) + up * cos(a)) * reach * r + out * rise * r
	end
	local back = at - out * 9
	for i = 0, 4 do
		local a = (turn or 0) + i / 5 * TAU
		local tip = on(a, 1, 0.12)
		face(shape, { at, on(a - 0.46, 0.68, 0.34), tip }, tones.top, back)
		face(shape, { at, on(a + 0.46, 0.68, 0.34), tip }, tones.light, back)
	end
	face(shape, { on(0, 0.26, 0.24), on(TAU / 3, 0.26, 0.24), on(TAU / 1.5, 0.26, 0.24) }, GOLD.light, back)
end

local function stem(shape, a, b)
	beam(shape, a, b, 0.13, 0.09, HEDGE, { sides = 3, open = true })
end

-- Tall spire of bells.
local function spire(shape, at, height, tones, turn)
	stem(shape, at, at + v3(0, height * 0.5, 0))
	for k = 0, 4 do
		local wide, y = 0.42 * (1 - k * 0.17), at.Y + height * (0.36 + k * 0.13)
		for c = 0, 3 do
			local p, q = (c + k * 0.5) / 4 * TAU + turn, (c + 1 + k * 0.5) / 4 * TAU + turn
			local low, tip = v3(at.X, y, at.Z), v3(at.X, y + height * 0.22, at.Z)
			local a, b = low + v3(sin(p) * wide, 0, cos(p) * wide), low + v3(sin(q) * wide, 0, cos(q) * wide)
			face(shape, { a, b, tip }, k > 2 and tones.light or c % 2 == 0 and tones.top or tones.mid, low)
		end
	end
end

local function tulip(shape, at, height, tones, turn)
	stem(shape, at, at + v3(0, height, 0))
	for i = 0, 3 do
		local a = turn + i / 4 * TAU
		local out, side = v3(sin(a), 0, cos(a)), v3(cos(a), 0, -sin(a))
		local foot = at + v3(0, height - 0.1, 0)
		face(shape, { foot, foot + out * 0.42 + side * 0.34 + v3(0, 0.44, 0), foot + out * 0.3 + v3(0, 1.1, 0), foot + out * 0.42 - side * 0.34 + v3(0, 0.44, 0) }, i % 2 == 0 and tones.top or tones.mid, foot + v3(0, 0.4, 0))
	end
end

local function rock(shape, at, size, seed)
	shape:at(CFrame.new(at), function()
		Quarry.boulder({ stone = shape }, seed, 6, { { 0.62 * size, 0.55 * size }, { 0.34 * size, 0.95 * size }, { -0.3 * size, 1.05 * size } }, v3(1.15, 1, 0.9), 0, ROCK)
	end)
end

local function bed(s, at, size, index)
	local shape, dice = s.stone, Random.new(index * 7)
	local first = PETALS[index % #PETALS + 1]
	local second, third = PETALS[(index + 1) % #PETALS + 1], PETALS[(index + 3) % #PETALS + 1]
	local reach, stones = 3.1 * size, 8
	local wide = v3(1.16, 1, 0.9)
	local function on(a, r, y)
		return at + v3(sin(a) * r, y, cos(a) * r) * wide
	end
	-- rim of rough stones around a green mound
	for i = 0, stones - 1 do
		local a0, a1 = (i + 0.04) / stones * TAU, (i + 0.96 + dice:NextNumber(-0.06, 0)) / stones * TAU
		local list = {}
		for _, c in ipairs({ { a0, reach * 0.9 }, { a1, reach * 0.9 }, { a1, reach * dice:NextNumber(1.05, 1.12) }, { a0, reach * 1.08 } }) do
			local p = on(c[1], c[2], 0)
			table.insert(list, v2(p.X, p.Z))
		end
		block(shape, list, LAWN - 0.1, dice:NextNumber(0.14, 0.46), { tones = STONE, bevel = 0.13 })
	end
	local crest = at + v3(0, 0.7, 0)
	for i = 0, stones - 1 do
		face(shape, { crest, on(i / stones * TAU, reach * 0.97, 0.1), on((i + 1) / stones * TAU, reach * 0.97, 0.1) }, i % 2 == 0 and HEDGE.dark or HEDGE.black, BELOW)
	end
	-- something tall behind the middle
	local kind, turn = index % 3, dice:NextNumber(0, TAU)
	if kind == 0 then
		for k, c in ipairs({ { 0, 0, 0, 3.6, 1 }, { 0.8, 0.4, -0.4, 2.3, 0.74 }, { -0.6, 0.5, 0.44, 1.8, 0.62 } }) do
			Quarry.crystal(s, CFrame.new(at + v3(c[1], 0.3, c[2])) * CFrame.Angles(0.1, 0, c[3]), c[4] * size, c[5] * size, { sides = 5, turn = k })
		end
	elseif kind == 1 then
		rock(shape, at + v3(0.2, 0.7, -0.4), 1.5 * size, index)
		for k = 0, 2 do
			spire(shape, on(turn + k * 1.2, 1.5, 0.4), dice:NextNumber(2.6, 3.4) * size, k == 1 and first or third, k)
		end
	else
		for k = 0, 5 do
			spire(shape, on(turn + k * 1.05, k == 0 and 0 or 1, 0.4), dice:NextNumber(2.8, 4) * size, k % 2 == 0 and first or third, k)
		end
	end
	-- bushes in bloom, then the flowers in groups of one colour
	for k = 0, 1 do
		local a, r = turn + 1 + k * 2.6, (k == 0 and 1.4 or 1.1) * size
		local heart = on(a, reach * 0.56, 0.3 + r * 0.45)
		crown(shape, { { heart.X, heart.Y, heart.Z, r, 0.8 } }, HEDGE, index + k)
		for i = 0, 2 do
			local b = turn + i * 2.1
			local out = v3(sin(b) * 0.62, 0.72, cos(b) * 0.62).Unit
			flower(shape, heart + out * v3(1, 0.86, 1) * r * 1.08, 0.56, k == 0 and second or first, out, i)
		end
	end
	for i = 0, 8 do
		local a = turn + 3.4 + i / 9 * TAU
		local spot, high = on(a, reach * (i % 2 == 0 and 0.78 or 0.48), 0.2), dice:NextNumber(0.7, 1.3) + i % 2 * 0.5
		if i < 6 then
			stem(shape, spot, spot + v3(0, high, 0))
			flower(shape, spot + v3(0, high, 0), dice:NextNumber(0.62, 0.86), i % 3 == 0 and third or first, v3(sin(a) * 0.45, 1, cos(a) * 0.45).Unit, i)
		else
			tulip(shape, spot, high, second, a)
		end
		if i % 2 == 0 then
			Trowel.grass(shape, spot, dice:NextNumber(1.1, 1.6), HEDGE, dice)
		end
	end
end

Quarry.define("natureBeds", function(s)
	for i, item in ipairs(Plan.Nature.Beds) do
		bed(s, item.At, item.Size, i)
	end
end)

---------------------------------------------------------------- hedges, benches, reeds, fallen petals
local function bench(shape)
	for _, x in ipairs({ -2.3, 2.3 }) do
		block(shape, Quarry.rectangle(0.9, 1.7, x, 0), -0.2, 1.15, { tones = STONE, bevel = 0.14, foot = 0.78 })
		-- the arm curls into a gold scroll
		bough(shape, { v3(x * 1.1, 1.1, -0.75), v3(x * 1.22, 2.3, -1), v3(x * 1.14, 3.1, -1.25), v3(x * 0.96, 2.9, -1.2) }, 0.24, 0.13, { sides = 4, tones = GOLD, step = 0.9 })
	end
	for i = 0, 2 do
		beam(shape, v3(-2.9, 1.3, -0.55 + i * 0.58), v3(2.9, 1.3, -0.55 + i * 0.58), 0.5, 0.46, WOOD, { flat = true })
	end
	for i = 0, 1 do
		local y = 1.95 + i * 0.62
		beam(shape, v3(-2.55, y, -0.95 - i * 0.14), v3(0, y + 0.3, -1 - i * 0.14), 0.4, 0.46, WOOD, { open = true })
		beam(shape, v3(2.55, y, -0.95 - i * 0.14), v3(0, y + 0.3, -1 - i * 0.14), 0.4, 0.46, WOOD, { open = true })
	end
end

local function reeds(shape, at, dice)
	for i = 1, 7 do
		local a, long = dice:NextNumber(0, TAU), dice:NextNumber(1.7, 3)
		local foot = at + v3(sin(a), 0, cos(a)) * dice:NextNumber(0.1, 0.6)
		local lean = v3(sin(a) * 0.5, long, cos(a) * 0.5)
		local side = v3(cos(a), 0, -sin(a)) * 0.13
		for _, way in ipairs({ 1, -1 }) do
			face(shape, { foot - side, foot + side, foot + lean }, i % 2 == 0 and HEDGE.top or HEDGE.mid, foot - v3(sin(a), 0, cos(a)) * way * 9)
		end
		if i % 3 == 0 then
			beam(shape, foot + lean * 0.94, foot + lean * 1.3, 0.3, 0.2, WOOD, { sides = 4, flat = true, open = true })
		end
	end
end

Quarry.define("natureYard", function(s)
	local shape, dice, nature, canal = s.stone, Random.new(21), Plan.Nature, Plan.Ground.Canal
	for n, hedge in ipairs(nature.Hedges) do
		local clumps, long = {}, rad(hedge[3] - hedge[2]) * hedge[1]
		local count = math.floor(long / 2.3 + 0.5)
		for i = 0, count do
			local at = polar(hedge[2] + (hedge[3] - hedge[2]) * i / count, hedge[1])
			local last = i == 0 or i == count
			table.insert(clumps, { at.X, last and 1.4 or 0.85, at.Z, last and 1.55 or 1.3, last and 0.95 or 0.8 })
		end
		crown(shape, clumps, HEDGE, n)
		for i = 0, count - 1 do
			local at = polar(hedge[2] + (hedge[3] - hedge[2]) * (i + 0.5) / count, hedge[1] - 0.5, 1.75)
			flower(shape, at, 0.36, PETALS[n % #PETALS + 1], v3(-at.X * 0.004, 1, -at.Z * 0.004).Unit, i)
		end
	end
	for _, item in ipairs(nature.Benches) do
		shape:at(Plan.frame(item), bench)
	end
	-- along both banks, away from the bridges
	for i = 0, 21 do
		local degrees = canal.From + 6 + (canal.To - canal.From - 12) * i / 21 + dice:NextNumber(-1.4, 1.4)
		local clear = true
		for _, bridge in ipairs(Plan.Ground.Bridges) do
			clear = clear and math.abs(degrees - bridge) > 6
		end
		if clear then
			local side = i % 2 == 0 and 1 or -1
			reeds(shape, polar(degrees, canal.Radius + side * (canal.Width / 2 - 0.7), WATER), dice)
			if i % 3 == 0 then
				rock(shape, polar(degrees + 1.3, canal.Radius + side * (canal.Width / 2 - 0.5), WATER + 0.1), 0.8, i)
			end
		end
	end
	-- carpets of petals under the trees in bloom
	for i, tree in ipairs(nature.Trees) do
		if tree.At.Y == 0 and tree.Style ~= "Jade" then
			local tones = LEAF[tree.Style]
			Trowel.blob(shape, tree.At + v3(0.6, LAWN + 0.075, 0.4), 5.2, 4.4, tones.top, i, 8)
			Trowel.blob(shape, tree.At + v3(-0.4, LAWN + 0.09, 0), 3.4, 3, tones.light, i + 9, 7)
			for _ = 1, 16 do
				local a, r = dice:NextNumber(0, TAU), dice:NextNumber(3.6, 7.6)
				local at, turn = tree.At + v3(sin(a) * r, LAWN + 0.17, cos(a) * r), dice:NextNumber(0, TAU)
				local along, side = v3(sin(turn), 0.12, cos(turn)) * 0.34, v3(cos(turn), 0, -sin(turn)) * 0.17
				face(shape, { at - along, at + side, at + along, at - side }, dice:NextNumber() < 0.5 and tones.light or tones.mid, BELOW)
			end
		end
	end
end)

---------------------------------------------------------------- boat
-- Slender, along Z, floating at the origin.
Quarry.define("natureBoat", function(s)
	local shape = s.stone
	local rows = {}
	for i, r in ipairs({ { -3.9, 0.06, 1.5, 0.9 }, { -3.1, 0.62, 0.95, 0.1 }, { -1.6, 1.16, 0.66, -0.4 }, { 0.6, 1.26, 0.6, -0.5 }, { 2.4, 0.9, 0.84, -0.3 }, { 3.7, 0.4, 1.5, 0.5 }, { 4.5, 0.05, 2.5, 1.7 } }) do
		rows[i] = { gun = v3(r[2], r[3], r[1]), chine = v3(r[2] * 0.72, (r[3] + r[4]) / 2 - 0.1, r[1]), keel = v3(0, r[4], r[1]) }
	end
	local core = v3(0, 0.3, 0)
	for i = 1, #rows - 1 do
		local a, b = rows[i], rows[i + 1]
		for _, side in ipairs({ -1, 1 }) do
			local m = v3(side, 1, 1)
			local middle = v3(0, core.Y, (a.keel.Z + b.keel.Z) / 2)
			face(s.coat, { a.gun * m, b.gun * m, b.chine * m, a.chine * m }, side < 0 and Trowel.Coat.top or Trowel.Coat.mid, middle)
			face(shape, { a.chine * m, b.chine * m, b.keel, a.keel }, WOOD.dark, middle)
			face(shape, { a.gun * m, b.gun * m, b.chine * m * v3(0.9, 1, 1), a.chine * m * v3(0.9, 1, 1) }, side < 0 and WOOD.dark or WOOD.mid, middle, true)
			beam(shape, a.gun * m, b.gun * m, 0.24, 0.24, GOLD, { flat = true, open = true })
		end
		face(shape, { a.chine * v3(-0.9, 1, 1), a.chine * v3(0.9, 1, 1), b.chine * v3(0.9, 1, 1), b.chine * v3(-0.9, 1, 1) }, WOOD.top, BELOW)
	end
	bough(shape, { v3(0, 2.3, 4.4), v3(0, 3.4, 4.9), v3(0, 3.8, 4.2), v3(0, 3.3, 3.9) }, 0.2, 0.08, { sides = 4, tones = GOLD, step = 0.8 })
	for _, z in ipairs({ -2.2, 1.9 }) do
		beam(shape, v3(-1.05, 0.62, z), v3(1.05, 0.62, z), 0.5, 0.5, WOOD)
	end
	-- cargo of flowers and a lantern on the stern
	crown(shape, { { 0, 0.75, -0.4, 1, 0.7 } }, HEDGE, 4)
	for i = 0, 5 do
		local a = i / 6 * TAU
		flower(shape, v3(sin(a) * 0.62, 1.35, -0.4 + cos(a) * 0.62), 0.4, i % 2 == 0 and LEAF.Blossom or PETALS[2], v3(sin(a) * 0.5, 1, cos(a) * 0.5).Unit, i)
	end
	flower(shape, v3(0, 1.55, -0.4), 0.46, LEAF.Gold, Vector3.yAxis, 0)
	Quarry.crystal(s, CFrame.new(0, 1.35, -3.7), 1.1, 0.5, { sides = 5 })
end)

---------------------------------------------------------------- small islands
Quarry.define("natureIslet", function(s)
	local shape, dice, sides, rows = s.stone, Random.new(14), 11, {}
	for r, row in ipairs({ { 1, 0 }, { 1.07, -1 }, { 0.74, -3.4 }, { 0.8, -4.4 }, { 0.4, -8 }, { 0.06, -13 } }) do
		rows[r] = {}
		for i = 1, sides do
			local a = i / sides * TAU
			local reach = 8 * row[1] * (1 + 0.12 * sin(a * 2 + 1) + 0.1 * sin(a * 5)) + (r > 2 and dice:NextNumber(-0.7, 0.7) or 0)
			rows[r][i] = v3(sin(a) * reach * 1.15, row[2] + (r > 2 and dice:NextNumber(-0.8, 0.8) or 0), cos(a) * reach)
		end
	end
	for i = 1, sides do
		local j = i % sides + 1
		face(shape, { v3(0, 0.3, 0), rows[1][i], rows[1][j] }, i % 4 == 0 and HEDGE.light or HEDGE.top, BELOW)
		local core = v3(0, -4, 0)
		face(shape, { rows[1][i], rows[1][j], rows[2][j], rows[2][i] }, HEDGE.light, core)
		face(shape, { rows[2][i], rows[2][j], (rows[2][i] + rows[2][j]) / 2 * v3(1.02, 1, 1.02) - v3(0, 1.2 + i % 3 * 0.5, 0) }, i % 2 == 0 and HEDGE.mid or HEDGE.top, core)
		for r = 2, #rows - 1 do
			core = v3(0, (rows[r][i].Y + rows[r + 1][i].Y) / 2, 0)
			facet(shape, { rows[r][i], rows[r][j], rows[r + 1][j] }, core, ISLE)
			facet(shape, { rows[r][i], rows[r + 1][j], rows[r + 1][i] }, core, ISLE)
		end
	end
	-- round hut with a tall swooping hat
	local x, z = 2.6, -1.4
	Trowel.tower(shape, { { 0, 2.2 }, { 0.7, 2 }, { 3.6, 2.3 } }, { sides = 8, tones = Trowel.Plaster, x = x, z = z })
	Trowel.band(shape, 0, 0.7, 2.5, 2.3, { sides = 8, x = x, z = z, lip = 0.2 })
	local hat = {}
	for k, r in ipairs({ { 3.2, 3.6 }, { 4.3, 2.3 }, { 6.2, 1.1 }, { 9.4, 0.08 } }) do
		hat[k] = Trowel.ring(8, r[2], r[1], x + (k == 4 and 0.7 or 0), z)
	end
	for i = 1, 8 do
		local j = i % 8 + 1
		for k = 1, 3 do
			local core = v3(x, hat[k][i].Y - 1, z)
			local list = { hat[k][i], hat[k][j], hat[k + 1][j], hat[k + 1][i] }
			local tone = shade(list[1], list[2], list[3], core, Trowel.Coat)
			face(s.coat, list, i % 2 == 0 and tone or tone:Lerp(Trowel.Coat.light, 0.25), core)
			line(s.coat, hat[k][i], hat[k][j], 0.3, k == 1 and Trowel.Coat.light or Trowel.Coat.dark, core, 0.05)
		end
		face(shape, { hat[1][i], hat[1][j], v3(x, 3.6, z) }, IRON.mid, v3(x, 9, z))
	end
	Trowel.finial(shape, CFrame.new(x + 0.7, 9, z), 1.8)
	local front = CFrame.new(x, 0, z)
	Trowel.window(s, front * CFrame.Angles(0, -math.pi / 4, 0) * CFrame.new(0, 1.3, 1.98), 1, 1.5, { bars = false, sill = false })
	Trowel.window(s, front * CFrame.new(0, 0.2, 1.94), 1.4, 2.4, { bars = false, sill = false })
	-- a tree, crystals and a thread of water
	bough(shape, { v3(-3.4, 0, 0.6), v3(-4.4, 2.4, 0.6), v3(-3.2, 5, 0.4) }, 0.5, 0.24, { flare = 0.4 })
	crown(shape, { { -3.4, 6.8, 0.4, 2.7, 0.66 }, { -5.6, 5.6, 1, 1.9 }, { -1.5, 5.8, -0.2, 1.7 }, { -3.2, 5.6, 2.4, 1.7 } }, CHERRY, 2)
	Quarry.crystal(s, CFrame.new(1, -6, 1) * CFrame.Angles(math.pi - 0.1, 0, 0.16), 9, 2.4, { sides = 5 })
	Quarry.crystal(s, CFrame.new(-3, -4.5, 3) * CFrame.Angles(math.pi - 0.5, 0, -0.4), 5, 1.4, { sides = 5 })
	local before
	for k = 0, 6 do
		local t = math.max(k - 1, 0) / 5
		local row = {}
		for c = 0, 3 do
			row[c] = v3(0.4 + (c / 3 * 2 - 1) * (1 + t * 0.5), k == 0 and 0.42 or 0.36 - 19 * t ^ 1.7 - (k == 6 and c % 2 * 3 or 0), k == 0 and 4 or 8.8 + 1.8 * math.sqrt(t))
		end
		if before then
			for c = 1, 3 do
				face(shape, { before[c - 1], before[c], row[c], row[c - 1] }, c == 2 and rgb(240, 250, 248) or c == 1 and rgb(134, 206, 222) or rgb(172, 226, 232), v3(0, k == 1 and -90 or before[0].Y - 6, 0))
			end
		end
		before = row
	end
end)

---------------------------------------------------------------- birds and petals
local FEATHER = Trowel.tones(rgb(236, 236, 240), rgb(236, 236, 240), rgb(222, 226, 240), rgb(222, 226, 240), rgb(198, 206, 230))

-- A flock with the wings raised: squeezing its height beats them.
Quarry.define("natureBirds", function(s)
	local shape = s.paint -- flat: lit from above they would be dark specks
	for i, at in ipairs({ v2(0, 0), v2(-6, 5), v2(6.6, 4.4), v2(-12.6, 9.4), v2(12, 10), v2(2, 11) }) do
		local size = 1 - i * 0.05
		local function on(x, y, z)
			return v3(at.X + x * size, y * size, at.Y + z * size)
		end
		for _, side in ipairs({ -1, 1 }) do
			local root0, root1 = on(0, 0, -0.7), on(0, 0, 0.8)
			local joint0, joint1 = on(side * 1.9, 1.3, -0.9), on(side * 1.8, 1.25, 0.5)
			local tip = on(side * 4.4, 1.5, 0.9)
			for _, way in ipairs({ 1, -1 }) do
				local core = on(0, 1, 0) - v3(0, way * 60, 0)
				local lit = way == 1 and rgb(236, 236, 240) or rgb(222, 226, 240)
				face(shape, { root0, joint0, joint1, root1 }, lit, core)
				face(shape, { joint0, tip, joint1 }, way == 1 and rgb(120, 136, 196) or rgb(132, 146, 204), core)
			end
		end
		beam(shape, on(0, 0, -1.7), on(0, 0, 0.6), 0.16 * size, 0.6 * size, FEATHER, { flat = true, open = true })
		beam(shape, on(0, 0, 0.6), on(0, 0, 2), 0.6 * size, 0.1, FEATHER, { flat = true, open = true })
	end
end)

-- Handful of petals in the air, greys for the colour of the tree.
Quarry.define("naturePetals", function(s)
	local dice = Random.new(17)
	for i = 1, 15 do
		local at = v3(dice:NextNumber(-3.6, 3.6), dice:NextNumber(-3, 3), dice:NextNumber(-3.6, 3.6))
		local frame = CFrame.new(at) * CFrame.Angles(dice:NextNumber(0, 6), dice:NextNumber(0, 6), dice:NextNumber(0, 6))
		local size = dice:NextNumber(0.24, 0.4)
		for _, way in ipairs({ 1, -1 }) do
			local color = way == 1 and WHITE or Trowel.Coat.top
			local core = frame * v3(0, 0, -way * 9)
			face(s.coat, { frame * v3(0, -size, 0), frame * v3(size * 0.6, 0, size * 0.3), frame * v3(0, size, 0) }, color, core)
			face(s.coat, { frame * v3(0, -size, 0), frame * v3(-size * 0.6, 0, size * 0.3), frame * v3(0, size, 0) }, i % 2 == 0 and color or Trowel.Coat.mid, core)
		end
	end
end)

---------------------------------------------------------------- placing
Quarry.join("natureGarden", { { "natureBeds", CFrame.identity }, { "natureYard", CFrame.identity } })

local flocks, falling = {}, {}
local FALL = 12 -- seconds from the crown to the grass

function Nature.build(set, base, plan)
	local nature = plan.Nature
	for _, tree in ipairs(nature.Trees) do
		if not set:add("tree" .. tree.Style, base * plan.frame(tree), { scale = tree.Size, shadow = true }) then
			return false
		end
	end
	set:add("natureGarden", base, { glow = Trowel.Violet, shadow = true })
	for _, boat in ipairs(nature.Boats) do
		local at = plan.polar(boat.Degrees, plan.Ground.Canal.Radius, WATER)
		set:add("natureBoat", base * CFrame.new(at) * CFrame.Angles(0, rad(-boat.Degrees + boat.Turn), 0), { coat = Trowel.Coats[boat.Coat], glow = Trowel.Cyan, bob = 0.1 })
	end
	for i, isle in ipairs(nature.Islets) do
		local a = rad(isle.Around)
		local at = v3(sin(a) * isle.Distance, isle.Y, -cos(a) * isle.Distance)
		set:add("natureIslet", base * Quarry.toward(at, v3(0, at.Y, 0)) * CFrame.Angles(0, rad(isle.Turn), 0),
			{ scale = isle.Size, coat = Trowel.Coats[isle.Coat], glow = i % 2 == 0 and Trowel.Violet or Trowel.Cyan, bob = 1.2 })
	end

	local center = base.Position
	for i, flock in ipairs({ { 120, 46, 0.05 }, { 165, 62, -0.036 } }) do
		local parts = set:add("natureBirds", base * CFrame.new(0, flock[2], -flock[1]))
		if parts then
			local part = parts.paint
			table.insert(flocks, { part = part, size = part.Size, center = center, radius = flock[1], y = flock[2], speed = flock[3], phase = i * 2.4 })
		end
	end
	for i, tree in ipairs(nature.Trees) do
		if tree.At.Y == 0 and tree.Style ~= "Jade" then
			local parts = set:add("naturePetals", base * CFrame.new(tree.At), { coat = LEAF[tree.Style].light })
			if parts then
				table.insert(falling, { part = parts.coat, offset = parts.coat.PivotOffset:Inverse(), at = center + tree.At, high = 11 * tree.Size, phase = i * 0.37 })
			end
		end
	end
	return true
end

local parts, frames = {}, {}
function Nature.step(_, time)
	table.clear(parts)
	table.clear(frames)
	for _, flock in ipairs(flocks) do
		local a = time * flock.speed + flock.phase
		local at = flock.center + v3(cos(a) * flock.radius, flock.y + sin(time * 0.3 + flock.phase) * 3, sin(a) * flock.radius)
		local ahead = v3(-sin(a), 0, cos(a)) * math.sign(flock.speed)
		flock.part.Size = flock.size * v3(1, 0.62 + 0.38 * sin(time * 5 + flock.phase), 1)
		table.insert(parts, flock.part)
		table.insert(frames, CFrame.lookAt(at, at + ahead) * CFrame.Angles(0, 0, flock.speed > 0 and 0.2 or -0.2))
	end
	-- a handful leaves the crown, sways down and sinks into the grass, then starts again
	for _, petals in ipairs(falling) do
		local t = (time / FALL + petals.phase) % 1
		local sway = time * 0.8 + petals.phase * 9
		local at = petals.at + v3(sin(sway) * 1.6 + t * 3, petals.high - t * (petals.high + 3.4), cos(sway * 0.7) * 1.6)
		table.insert(parts, petals.part)
		table.insert(frames, CFrame.new(at) * CFrame.Angles(sin(sway) * 0.3, sway * 0.6, 0) * petals.offset)
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return Nature
