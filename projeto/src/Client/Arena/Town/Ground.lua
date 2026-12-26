--!optimize 2
-- Floor of the city: lawns in flat painted tones, curved streets and round squares of cut
-- stone, the canal with its bridges, the terraces and the floating rock below.
-- Heights: lawn -0.15, streets -0.02, squares 0.08, water -0.75; feet stand at 0.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Quarry = require(script.Parent.Parent:WaitForChild("Quarry"))
local Trowel = require(script.Parent:WaitForChild("Trowel"))
local Plan = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("CityPlan"))

local Ground = {}

local v3, v2, rgb = Vector3.new, Vector2.new, Color3.fromRGB
local sin, cos, rad = math.sin, math.cos, math.rad
local face, line, block, grey = Quarry.face, Quarry.line, Quarry.block, Quarry.grey
local facet, beam, slab, arcslab = Trowel.facet, Trowel.beam, Trowel.slab, Trowel.arcslab
local polar, STONE, GOLD = Plan.polar, Trowel.Stone, Trowel.Gold
local BELOW = v3(0, -1000, 0)
local PLAN, CANAL = Plan.Ground, Plan.Ground.Canal
local NEAR, FAR = CANAL.Radius - CANAL.Width / 2, CANAL.Radius + CANAL.Width / 2
local LAWN, STREET, SQUARE, WATER = -0.15, -0.02, 0.08, -0.75

-- grass, from sunlit to deep
local GRASS = { rgb(188, 220, 120), rgb(142, 192, 108), rgb(98, 156, 106), rgb(80, 132, 110) }
local BLADES = Trowel.tones(rgb(206, 226, 136), rgb(156, 198, 116), rgb(104, 160, 108), rgb(80, 130, 106), rgb(60, 104, 98))
local ROCK = Trowel.tones(rgb(226, 206, 212), rgb(182, 164, 190), rgb(150, 134, 174), rgb(106, 96, 148), rgb(70, 64, 114))
local MORTAR = rgb(140, 124, 152)

local function paving(top, light, dark)
	return Trowel.tones(light or rgb(228, 214, 200), top, top, dark or rgb(146, 134, 164), MORTAR)
end
local FLAGS = { paving(rgb(203, 188, 173)), paving(rgb(195, 179, 169)), paving(rgb(211, 197, 180)), paving(rgb(187, 171, 168)) }
local KERB = paving(rgb(230, 216, 198), rgb(250, 240, 222))
local BLUE = paving(rgb(132, 134, 178), rgb(178, 178, 214), rgb(88, 86, 136))

-- Flat strip between two radii.
local function arc(shape, r0, r1, from, to, y, color, step)
	local steps = math.ceil((to - from) / (step or 5))
	for i = 1, steps do
		local a, b = from + (to - from) * (i - 1) / steps, from + (to - from) * i / steps
		face(shape, { polar(a, r0, y), polar(b, r0, y), polar(b, r1, y), polar(a, r1, y) }, color, BELOW)
	end
end

---------------------------------------------------------------- where things are
local streets = {} -- every street but the ring: { width, inlay, path = samples { at, along } }
for _, street in ipairs(PLAN.Streets) do
	if street.Points then
		local points = {}
		for i, p in ipairs(street.Points) do
			points[i] = v3(p.X, 0, p.Y)
		end
		table.insert(streets, { width = street.Width, inlay = street.Inlay, path = Trowel.curve(points, 3.7) })
	end
end
local RING = PLAN.Streets[1]
local RING_IN, RING_OUT = RING.Ring - RING.Width / 2, RING.Ring + RING.Width / 2

local function inSquare(at, margin)
	for _, square in ipairs(PLAN.Plazas) do
		if (at - square.At).Magnitude < square.Radius + margin then
			return true
		end
	end
	return false
end

-- Grass grows here: no street, square or water within `margin`.
local function green(at, margin)
	local r = at.Magnitude
	if inSquare(at, margin) or (r > RING_IN - margin and r < RING_OUT + margin) then
		return false
	end
	local degrees = math.deg(math.atan2(at.Z, at.X)) % 360
	if degrees > CANAL.From - 2 and degrees < CANAL.To + 2 and r > NEAR - 1.5 - margin and r < FAR + 1.5 + margin then
		return false
	end
	for _, street in ipairs(streets) do
		for _, sample in ipairs(street.path) do
			if (at - sample.at).Magnitude < street.width / 2 + margin + 0.6 then
				return false
			end
		end
	end
	return true
end

---------------------------------------------------------------- lawn
Quarry.define("cityLawn", function(s)
	local shape, dice = s.stone, Random.new(8)
	for i = 0, 71 do
		local a, b = i * 5, i * 5 + 5
		local wet = a >= CANAL.From and b <= CANAL.To
		for _, row in ipairs(wet and { { 20, 45 }, { 45, NEAR - 1 }, { FAR + 1, 92.5 } } or { { 20, 45 }, { 45, NEAR - 1 }, { NEAR - 1, 92.5 } }) do
			face(shape, { polar(a, row[1], LAWN), polar(b, row[1], LAWN), polar(b, row[2], LAWN), polar(a, row[2], LAWN) }, GRASS[2], BELOW)
		end
	end
	-- patch of brushed grass: its outline runs out in blades
	local function patch(at, size, wide, color, teeth)
		local rim, turn = {}, dice:NextNumber(0, 6)
		for k = 0, teeth * 2 - 1 do
			local a = turn + (k + dice:NextNumber(-0.3, 0.3)) / teeth * math.pi
			local reach = k % 2 == 0 and dice:NextNumber(0.94, 1.2) or dice:NextNumber(0.66, 0.8)
			rim[k] = shape:point(at + v3(cos(a) * size, 0, sin(a) * wide) * reach)
		end
		local middle = shape:point(at)
		for k = 0, teeth * 2 - 1 do
			shape:tri(middle, rim[(k + 1) % (teeth * 2)], rim[k], color)
		end
	end
	-- blades of deep green lean out from under every kerb
	local function fringe(a, b, out)
		local count = math.max(1, math.floor((b - a).Magnitude / 1.25 + 0.5))
		for k = 1, count do
			local p, q = a:Lerp(b, (k - 1) / count), a:Lerp(b, k / count)
			local tip = (p + q) / 2 + out * dice:NextNumber(0.8, 1.7) + (q - p) * dice:NextNumber(-0.4, 0.4)
			local y = v3(0, LAWN + 0.012, 0)
			if green(tip, -0.6) then
				face(shape, { p + y, q + y, tip + y }, GRASS[k % 4 == 0 and 4 or 3], BELOW)
			end
		end
	end
	for i = 0, 35 do
		for _, square in ipairs(PLAN.Plazas) do
			local r = square.Radius - 0.1
			fringe(square.At + polar(i * 10, r), square.At + polar(i * 10 + 10, r), polar(i * 10 + 5, 1))
		end
		fringe(polar(i * 10, RING_IN + 0.1), polar(i * 10 + 10, RING_IN + 0.1), -polar(i * 10 + 5, 1))
		fringe(polar(i * 10, RING_OUT - 0.1), polar(i * 10 + 10, RING_OUT - 0.1), polar(i * 10 + 5, 1))
	end
	for _, street in ipairs(streets) do
		for i = 1, #street.path - 1 do
			local a, b = street.path[i], street.path[i + 1]
			for _, side in ipairs({ -1, 1 }) do
				local out0, out1 = a.along:Cross(Vector3.yAxis).Unit * side, b.along:Cross(Vector3.yAxis).Unit * side
				local reach = street.width / 2 - 0.1
				fringe(a.at + out0 * reach, b.at + out1 * reach, out0)
			end
		end
	end
	local placed = 0
	for _ = 1, 900 do
		local at = polar(dice:NextNumber(0, 360), 27 + 64 * math.sqrt(dice:NextNumber()), LAWN)
		if placed < 125 and green(at, 0.8) then
			placed += 1
			local size, y = dice:NextNumber(2.4, 5.4), v3(0, 0.02 + placed % 5 * 0.004, 0)
			local wide, kind = size * dice:NextNumber(0.55, 0.85), placed % 3
			patch(at + y, size, wide, GRASS[kind == 0 and 3 or 1], 8)
			if kind > 0 then
				patch(at + v3(size * 0.1, 0.05, size * 0.06), size * 0.6, wide * 0.58, kind == 2 and rgb(222, 236, 150) or GRASS[2], 6)
			end
		end
	end
	-- drifts of tiny flowers, each in one colour
	local petals = { rgb(255, 246, 236), rgb(255, 196, 210), rgb(255, 226, 140), rgb(206, 186, 250) }
	for i = 1, 130 do
		local at = polar(dice:NextNumber(0, 360), 26 + 65 * math.sqrt(dice:NextNumber()), LAWN)
		if green(at, 1.4) then
			local long, wide, turn = dice:NextNumber(1.4, 3), dice:NextNumber(0.7, 1.4), dice:NextNumber(0, 6)
			for k = 1, 9 do
				local a, r = k * 2.4, math.sqrt(k / 9)
				local heart = at + CFrame.Angles(0, turn, 0) * v3(cos(a) * r * long, 0.3, sin(a) * r * wide)
				local size = dice:NextNumber(0.15, 0.27)
				for n = 0, 2 do
					local b, c = turn + n * 2.1, turn + n * 2.1 + 2.1
					face(shape, { heart, heart + v3(sin(b), -0.5, cos(b)) * size, heart + v3(sin(c), -0.5, cos(c)) * size }, k % 5 == 0 and petals[1] or petals[i % 4 + 1], heart - v3(0, 9, 0))
				end
			end
		end
	end
	-- tufts and small flowers, thickest along the kerbs
	for i = 1, 1150 do
		local at = polar(dice:NextNumber(0, 360), 26 + 65 * math.sqrt(dice:NextNumber()), LAWN)
		if green(at, 0.3) and (i % 3 == 0 or not green(at, 2.4)) then
			Trowel.grass(shape, at, dice:NextNumber(0.55, 1.05), BLADES, dice)
			if i % 4 == 0 then
				local heart, size = at + v3(0.4, 0.5, 0.2), dice:NextNumber(0.14, 0.24)
				local tone = petals[i // 4 % 4 + 1]
				for k = 0, 4 do
					local a, b = k / 5 * math.pi * 2, (k + 0.7) / 5 * math.pi * 2
					face(shape, { heart, heart + v3(sin(a), 0.2, cos(a)) * size * 1.7, heart + v3(sin(b), 0.2, cos(b)) * size * 1.7 }, tone, BELOW)
				end
			end
		end
	end
end)

---------------------------------------------------------------- streets
Quarry.define("cityStreets", function(s)
	local shape, dice = s.stone, Random.new(4)
	local function flag()
		return FLAGS[dice:NextInteger(1, #FLAGS)]
	end
	-- the ring: two rows of flags between kerbs
	arc(shape, RING_IN, RING_OUT, 0, 360, STREET - 0.07, MORTAR)
	local count = 88
	for i = 0, count - 1 do
		local a = i / count * 360
		local step = 360 / count
		if not inSquare(polar(a + step / 2, RING.Ring), -4.4) then
			local split = RING.Ring + dice:NextNumber(-0.9, 0.9)
			arcslab(shape, RING_IN + 0.9, split, a, a + step, STREET, flag())
			arcslab(shape, split, RING_OUT - 0.9, a + step * 0.45, a + step * 1.45, STREET, flag())
		end
		if i % 2 == 0 then
			for _, r in ipairs({ RING_IN, RING_OUT - 0.95 }) do
				if not inSquare(polar(a + step, r), -0.4) then
					arcslab(shape, r, r + 0.95, a, a + step * 2, STREET + 0.05, KERB, { bevel = 0.14 })
				end
			end
		end
	end
	for _, street in ipairs(streets) do
		local path, half = street.path, street.width / 2
		local function across(sample, x, y)
			return sample.at + sample.along:Cross(Vector3.yAxis).Unit * x + v3(0, y or STREET, 0)
		end
		for i = 1, #path - 1 do
			local a, b = path[i], path[i + 1]
			local middle = (a.at + b.at) / 2
			local r = middle.Magnitude
			local hidden = inSquare(middle, -1.6 - half * 0.4) or (r > RING_IN + 0.8 and r < RING_OUT - 0.8)
			if not hidden then
				face(shape, { across(a, -half, STREET - 0.07), across(a, half, STREET - 0.07), across(b, half, STREET - 0.07), across(b, -half, STREET - 0.07) }, MORTAR, BELOW)
				for _, side in ipairs({ -1, 1 }) do
					slab(shape, { across(a, side * half, STREET + 0.05), across(b, side * half, STREET + 0.05), across(b, side * (half - 0.95), STREET + 0.05), across(a, side * (half - 0.95), STREET + 0.05) }, KERB, 0.12, 0.14)
				end
				local inner = half - 0.95
				local stones = math.max(1, math.floor(inner * 2 / 3.3 + 0.5))
				local cuts = { [0] = -inner, [stones] = inner }
				for k = 1, stones - 1 do
					cuts[k] = -inner + inner * 2 * (k + dice:NextNumber(-0.2, 0.2) + (i % 2 - 0.5) * 0.36) / stones
				end
				-- a pointer over every second pair of rows
				if street.inlay and i % street.inlay == 1 and path[i + 2] then
					local y, up = STREET + 0.03, v3(0, 0.012, 0)
					local tail, tip = a.at:Lerp(b.at, 0.5) + v3(0, y, 0), path[i + 2].at + v3(0, y, 0)
					local side = a.along:Cross(Vector3.yAxis).Unit
					local belly = tail:Lerp(tip, 0.3)
					local along = (tip - tail).Unit
					face(shape, { tail - along * 0.5, belly + side * 1.55, tip + along * 1.1, belly - side * 1.55 }, GOLD.top, BELOW)
					face(shape, { tail + up, belly + side * 1.1 + up, tip + up }, rgb(142, 150, 200), BELOW)
					face(shape, { tail + up, belly - side * 1.1 + up, tip + up }, rgb(96, 100, 160), BELOW)
				end
				for k = 1, stones do
					slab(shape, { across(a, cuts[k - 1]), across(b, cuts[k - 1]), across(b, cuts[k]), across(a, cuts[k]) }, flag())
				end
			end
		end
	end
end)

---------------------------------------------------------------- squares
-- Long two-coloured ray of a compass star, lying flat.
local function ray(s, degrees, back, belly, tip, wide, y, light, dark)
	local function at(r, side)
		return polar(degrees, r, y) + polar(degrees + 90, side)
	end
	face(s.stone, { at(back - 0.6, 0), at(belly, -wide - 0.45), at(tip + 1.1, 0), at(belly, wide + 0.45) }, GOLD.top, BELOW)
	local up = v3(0, 0.012, 0)
	face(s.stone, { at(back, 0) + up, at(belly, wide) + up, at(tip, 0) + up }, light, BELOW)
	face(s.stone, { at(back, 0) + up, at(belly, -wide) + up, at(tip, 0) + up }, dark, BELOW)
end

-- A quarter of the square around the fountain, radius 26.
Quarry.define("cityHeart", function(s)
	local shape, dice = s.stone, Random.new(6)
	local function row(r0, r1, count, tone)
		local before = 0
		for i = 1, count do
			local cut = i < count and (i + dice:NextNumber(-0.16, 0.16)) / count * 90 or 90
			arcslab(shape, r0, r1, before, cut, SQUARE, tone or FLAGS[dice:NextInteger(1, #FLAGS)])
			before = cut
		end
	end
	arc(shape, 6, 26, 0, 90, SQUARE - 0.09, MORTAR)
	row(7, 11.4, 3, BLUE)
	row(12, 16.6, 5)
	row(16.6, 20.6, 7)
	row(21.2, 24.6, 8)
	row(24.6, 26, 8, KERB)
	arc(shape, 11.4, 12, 0, 90, SQUARE + 0.01, GOLD.top)
	arc(shape, 20.6, 21.2, 0, 90, SQUARE + 0.01, GOLD.top)
	arc(s.glow, 11.62, 11.78, 0, 90, SQUARE + 0.03, grey(0.9))
	for i = 0, 1 do
		local long = i == 0
		ray(s, i * 45, 12.2, long and 15 or 14.6, long and 24.4 or 20, long and 1.7 or 1.25, SQUARE + 0.02, rgb(142, 150, 200), rgb(96, 100, 160))
	end
	for i = 0, 1 do -- small stars between the rays
		local at = polar(22.5 + i * 45, 22.9, SQUARE + 0.025)
		for k = 0, 3 do
			local a = k * 90 + 22.5 + i * 45
			local tip, left, right = at + polar(a, 1.25), at + polar(a + 45, 0.36), at + polar(a - 45, 0.36)
			face(s.stone, { at, left, tip }, GOLD.light, BELOW)
			face(s.stone, { at, right, tip }, GOLD.mid, BELOW)
		end
	end
end)

-- Round square of a station, radius 10.
Quarry.define("citySquare", function(s)
	local shape, dice = s.stone, Random.new(9)
	local function row(r0, r1, count, turn, tone)
		for i = 0, count - 1 do
			arcslab(shape, r0, r1, turn + i / count * 360, turn + (i + 1) / count * 360, SQUARE, tone or FLAGS[dice:NextInteger(1, #FLAGS)], { step = 18 })
		end
	end
	arc(shape, 0.5, 10, 0, 360, SQUARE - 0.09, MORTAR, 10)
	row(0.3, 2.7, 4, 45, BLUE)
	row(3, 5.8, 9, 0)
	row(5.8, 8.4, 13, 14)
	row(8.8, 10, 18, 5, KERB)
	arc(shape, 2.7, 3, 0, 360, SQUARE + 0.01, GOLD.top, 15)
	arc(shape, 8.4, 8.8, 0, 360, SQUARE + 0.01, GOLD.top, 10)
	arc(s.glow, 8.54, 8.66, 0, 360, SQUARE + 0.03, grey(0.95), 10)
	for i = 0, 7 do
		local long = i % 2 == 0
		ray(s, i * 45, 0.2, 1, long and 2.5 or 1.7, long and 0.4 or 0.3, SQUARE + 0.02, rgb(250, 236, 214), rgb(196, 184, 204))
	end
end)

---------------------------------------------------------------- canal
Quarry.define("cityCanal", function(s)
	local shape, dice = s.stone, Random.new(3)
	local from, to = CANAL.From, CANAL.To
	local middle = CANAL.Radius
	-- water in flat bands with bright broken waves
	for _, band in ipairs({ { NEAR, NEAR + 1.1, rgb(58, 128, 172) }, { NEAR + 1.1, FAR - 1.4, rgb(78, 168, 198) }, { FAR - 1.4, FAR, rgb(58, 128, 172) } }) do
		arc(shape, band[1], band[2], from, to, WATER, band[3], 4)
	end
	for _ = 1, 74 do
		local a, r = dice:NextNumber(from + 2, to - 5), dice:NextNumber(NEAR + 0.7, FAR - 0.7)
		local long, wide = dice:NextNumber(1.2, 4), dice:NextNumber(0.1, 0.26)
		local p, q, m = polar(a, r, WATER + 0.02), polar(a + long, r, WATER + 0.02), a + long * dice:NextNumber(0.35, 0.65)
		face(shape, { p, polar(m, r - wide, WATER + 0.02), q, polar(m, r + wide, WATER + 0.02) }, dice:NextNumber() < 0.35 and rgb(226, 246, 244) or rgb(126, 208, 218), BELOW)
	end
	-- banks: courses of stone and a raised coping that stops at the bridges
	local function open(degrees)
		for _, bridge in ipairs(PLAN.Bridges) do
			if math.abs(degrees - bridge) < 3.6 then
				return false
			end
		end
		return true
	end
	local steps = 56
	for i = 0, steps - 1 do
		local a, b = from + (to - from) * i / steps, from + (to - from) * (i + 1) / steps
		for _, bank in ipairs({ { NEAR, 1 }, { FAR, -1 } }) do
			local r, inward = bank[1], bank[2]
			local core = polar((a + b) / 2, r - inward * 5, -1)
			face(shape, { polar(a, r, 0.1), polar(b, r, 0.1), polar(b, r, -0.45), polar(a, r, -0.45) }, i % 2 == 0 and STONE.mid or STONE.dark, core)
			face(shape, { polar(a, r, -0.45), polar(b, r, -0.45), polar(b, r, WATER - 0.1), polar(a, r, WATER - 0.1) }, STONE.black, core)
			if open((a + b) / 2) then
				local list = {}
				for _, corner in ipairs({ { a + 0.08, r + inward * 0.25 }, { b - 0.08, r + inward * 0.25 }, { b - 0.08, r - inward * 1.1 }, { a + 0.08, r - inward * 1.1 } }) do
					local p = polar(corner[1], corner[2])
					table.insert(list, v2(p.X, p.Z))
				end
				block(shape, list, -0.2, i % 7 == 3 and 0.62 or 0.34, { tones = STONE, bevel = 0.14 })
			end
		end
	end
	-- culverts at both ends
	for _, mouth in ipairs({ { from, -1 }, { to, 1 } }) do
		local frame = CFrame.new(polar(mouth[1], middle)) * CFrame.Angles(0, rad(-mouth[1] + (mouth[2] < 0 and 0 or 180)), 0)
		Trowel.arch(shape, frame * CFrame.new(0, -0.9, 0), 5, 2.9, { thick = 1.1, depth = 2.4, key = GOLD })
		s.stone:at(frame * CFrame.new(0, -0.9, -0.9), function(inner)
			Quarry.sheet(inner, Trowel.arched(5, 2.9, 8), 0, rgb(44, 40, 84))
		end)
	end
	-- lily pads and lotus
	for i = 1, 15 do
		local at = polar(from + 5 + (to - from - 10) * (i - 0.5) / 15 + dice:NextNumber(-2, 2), dice:NextNumber(NEAR + 1, FAR - 1), WATER + 0.05)
		local size, cut = dice:NextNumber(0.55, 1), dice:NextNumber(0, 6)
		for k = 0, 6 do
			local a, b = cut + k * 0.8, cut + k * 0.8 + 0.8
			face(shape, { at, at + v3(sin(a), 0, cos(a)) * size, at + v3(sin(b), 0, cos(b)) * size }, k % 2 == 0 and GRASS[2] or GRASS[3], BELOW)
		end
		if i % 3 == 0 then
			for k = 0, 5 do
				local a = k / 6 * math.pi * 2
				local out, side = v3(sin(a), 0, cos(a)), v3(cos(a), 0, -sin(a))
				face(shape, { at, at + out * 0.34 + side * 0.17 + v3(0, 0.26, 0), at + out * 0.52 + v3(0, 0.62, 0), at + out * 0.34 - side * 0.17 + v3(0, 0.26, 0) }, k % 2 == 0 and rgb(255, 206, 224) or rgb(240, 158, 196), at + out * 2 - v3(0, 1, 0))
			end
		end
	end
end)

-- Across the canal along Z, its middle at the origin.
Quarry.define("cityBridge", function(s)
	local shape, wide, reach = s.stone, PLAN.BridgeWidth, CANAL.Width / 2 + 1.7
	local function deck(z)
		return 0.02 + 0.2 * (1 - (z / reach) ^ 2)
	end
	for i = 0, 7 do
		local z0, z1 = -reach + reach * 2 * i / 8, -reach + reach * 2 * (i + 1) / 8
		face(shape, { v3(-wide / 2, deck(z0) - 0.08, z0), v3(wide / 2, deck(z0) - 0.08, z0), v3(wide / 2, deck(z1) - 0.08, z1), v3(-wide / 2, deck(z1) - 0.08, z1) }, MORTAR, BELOW)
		local shift = i % 2 == 0 and 0.7 or -0.7
		local cuts = { -wide / 2, -wide / 6 + shift, wide / 6 + shift, wide / 2 }
		for k = 1, 3 do
			slab(shape, { v3(cuts[k], deck(z0), z0), v3(cuts[k + 1], deck(z0), z0), v3(cuts[k + 1], deck(z1), z1), v3(cuts[k], deck(z1), z1) }, FLAGS[(i * 2 + k) % 4 + 1])
		end
	end
	for _, side in ipairs({ -1, 1 }) do
		local x = side * (wide / 2 + 0.55)
		-- parapet that swings down to scrolls at both ends
		local before
		local function rise(z)
			return 2.5 - 1.1 * math.abs(z / (reach + 1)) ^ 2.2
		end
		for i = 0, 10 do
			local z = (reach + 1) * (i / 5 - 1)
			if before then
				local y0, y1 = rise(before), rise(z)
				local core = v3(x, 0.6, (before + z) / 2)
				for _, face2 in ipairs({ -1, 1 }) do
					local out = x + face2 * 0.42
					face(shape, { v3(out, -1.1, before), v3(out, -1.1, z), v3(out * 1, y1 - 0.35, z), v3(out, y0 - 0.35, before) }, face2 < 0 and STONE.mid or STONE.dark, core)
					face(shape, { v3(x + face2 * 0.62, y0 - 0.35, before), v3(x + face2 * 0.62, y1 - 0.35, z), v3(x + face2 * 0.62, y1, z), v3(x + face2 * 0.62, y0, before) }, STONE.light, core)
					face(shape, { v3(x + face2 * 0.62, y0 - 0.35, before), v3(x + face2 * 0.62, y1 - 0.35, z), v3(out, y1 - 0.35, z), v3(out, y0 - 0.35, before) }, STONE.black, core + v3(0, 9, 0))
				end
				face(shape, { v3(x - 0.62, y0, before), v3(x + 0.62, y0, before), v3(x + 0.62, y1, z), v3(x - 0.62, y1, z) }, STONE.top, core)
				-- pierced ornament
				if i % 2 == 0 and i > 2 and i < 10 then
					local c = v3(x, 1, (before + z) / 2 - (z - before) / 2)
					for _, face2 in ipairs({ -1, 1 }) do
						local push = v3(face2 * 0.44, 0, 0)
						face(shape, { c + push + v3(0, 0.7, 0), c + push + v3(0, 0, 0.42), c + push - v3(0, 0.7, 0), c + push - v3(0, 0, 0.42) }, GOLD.mid, c)
						face(s.glow, { c + push * 1.05 + v3(0, 0.46, 0), c + push * 1.05 + v3(0, 0, 0.26), c + push * 1.05 - v3(0, 0.46, 0), c + push * 1.05 - v3(0, 0, 0.26) }, grey(0.7), c)
					end
				end
			end
			before = z
		end
		for _, z in ipairs({ -reach - 1.2, reach + 1.2 }) do
			shape:at(CFrame.new(x, 0, z), function()
				block(shape, Quarry.rectangle(1.9, 1.9), -0.4, 0.7, { tones = STONE, bevel = 0.2 })
				block(shape, Quarry.rectangle(1.35, 1.35), 0.6, 2.4, { tones = STONE, bevel = 0.14, foot = 1.1 })
				block(shape, Quarry.rectangle(1.8, 1.8), 2.3, 2.8, { tones = GOLD, bevel = 0.16, bottom = true })
			end)
			Quarry.crystal(s, CFrame.new(x, 2.7, z), 1.7, 0.75, { sides = 5 })
		end
		-- the arch over the water
		Trowel.arch(shape, CFrame.new(side * wide / 2, -1.6, 0) * CFrame.Angles(0, math.pi / 2, 0), CANAL.Width - 1, 1.5, { thick = 0.6, depth = 0.7 })
	end
end)

---------------------------------------------------------------- edge of the island
Quarry.define("cityRim", function(s)
	local shape, dice = s.stone, Random.new(12)
	local count = 90
	local function terrace(degrees)
		for _, t in ipairs(PLAN.Terraces) do
			if (degrees - t.From) % 360 <= t.To - t.From then
				return t
			end
		end
		return nil
	end
	local rows = {}
	-- every second row bulges out: ledges that catch some light
	for r, row in ipairs({ { 1, 0, 0 }, { 1.015, -3, 1.2 }, { 0.9, -8, 2 }, { 0.93, -11, 2.4 }, { 0.72, -19, 3 }, { 0.76, -23, 3 }, { 0.5, -35, 3.4 }, { 0.54, -40, 3.4 }, { 0.26, -56, 3 }, { 0.08, -78, 2 } }) do
		rows[r] = {}
		for i = 0, count - 1 do
			local degrees = i / count * 360
			local jag = (i % 2 == 0 and 1 or -1) * row[3] * 0.7 + dice:NextNumber(-1, 1) * row[3] * 0.6
			local ground = r <= 2 and terrace(degrees)
			rows[r][i] = polar(degrees, PLAN.rim(degrees) * row[1] + jag, (ground and r == 1 and ground.Height or row[2]) + (r > 1 and dice:NextNumber(-1, 1) * row[3] * 0.5 or 0) + LAWN)
		end
	end
	for i = 0, count - 1 do
		local j = (i + 1) % count
		local a0, a1 = i / count * 360, (i + 1) / count * 360
		local high = terrace((a0 + a1) / 2)
		local y = high and high.Height + LAWN or LAWN
		local inner = high and high.Near or 92.5
		local out0, out1 = polar(a0, PLAN.rim(a0) - 0.6, y), polar(a1, PLAN.rim(a1) - 0.6, y)
		-- grass on top with a lit lip along the edge, hanging over it in tongues
		face(shape, { polar(a0, inner, y), polar(a1, inner, y), out1, out0 }, GRASS[2], BELOW)
		if i % 4 == 0 and (out0 - polar(a0, inner, y)).Magnitude > 14 then
			Trowel.blob(shape, polar((a0 + a1) / 2, (PLAN.rim(a0) + inner) / 2, y + 0.03), 7, 4.6, i % 8 == 0 and GRASS[1] or GRASS[3], i)
		end
		local lip0, lip1 = polar(a0, PLAN.rim(a0) + 0.9, y - 0.5), polar(a1, PLAN.rim(a1) + 0.9, y - 0.5)
		local under = polar((a0 + a1) / 2, 60, y - 30)
		face(shape, { out0, out1, lip1, lip0 }, GRASS[1], under)
		local middle = polar((a0 + a1) / 2, PLAN.rim((a0 + a1) / 2) + 1.3, y - 1.2 - (i * 7 % 5) * 0.55)
		face(shape, { lip0, lip1, middle }, i % 2 == 0 and GRASS[3] or GRASS[2], under)
		-- cliff
		for r = 1, #rows - 1 do
			local a, b, c, d = rows[r][i], rows[r][j], rows[r + 1][j], rows[r + 1][i]
			local core = polar((a0 + a1) / 2, 20, (a.Y + c.Y) / 2 + 6)
			if r % 2 == 0 then -- undersides, in slabs of two or three shades
				local slabTone = (i // 2 * 7 + r * 3) % 5
				local tone = slabTone < 2 and ROCK.dark or slabTone < 4 and ROCK.dark:Lerp(ROCK.mid, 0.4) or ROCK.black
				face(shape, { a, b, c }, tone, core)
				face(shape, { a, c, d }, i % 2 == 0 and tone:Lerp(ROCK.black, 0.4) or tone, core)
			else
				face(shape, { a, b, c }, i % 3 == 0 and ROCK.light or ROCK.top, core)
				face(shape, { a, c, d }, ROCK.mid, core)
			end
			if r % 2 == 0 and r < 8 and (i * 5 + r * 3) % 17 == 0 then -- veins of crystal
				line(s.glow, a, c, 1.1, grey(0.42), core, 0.1)
				line(s.glow, a, c, 0.4, grey(0.95), core, 0.16)
			end
		end
	end
	-- splinters of rock hang from the ledges
	for i = 0, 25 do
		local degrees = i / 26 * 360 + dice:NextNumber(-5, 5)
		local deep = i % 2 == 0
		local at = polar(degrees, PLAN.rim(degrees) * (deep and 0.62 or 0.84), deep and -24 or -11)
		local wide, long = dice:NextNumber(4, 7), dice:NextNumber(13, 26)
		local tip = at + v3(dice:NextNumber(-2, 2), -long, dice:NextNumber(-2, 2))
		for k = 0, 4 do
			local a, b = rad(k * 72 + i * 20), rad(k * 72 + 72 + i * 20)
			face(shape, { at + v3(sin(a), 0, cos(a)) * wide, at + v3(sin(b), 0, cos(b)) * wide, tip }, k % 3 == 0 and ROCK.mid or k % 3 == 1 and ROCK.dark or ROCK.black, at - v3(0, 4, 0))
		end
	end
	-- the terraces: walls of cut stone with a coping
	for _, t in ipairs(PLAN.Terraces) do
		local steps = math.floor((t.To - t.From) / 4 + 0.5)
		for i = 0, steps - 1 do
			local a, b = t.From + (t.To - t.From) * i / steps, t.From + (t.To - t.From) * (i + 1) / steps
			local core = polar((a + b) / 2, t.Near + 9, 0)
			for k = 0, 2 do
				local y0, y1 = t.Height * k / 3, t.Height * (k + 1) / 3
				local lean0, lean1 = (1 - k / 3) * 0.9, (1 - (k + 1) / 3) * 0.9
				local cut = (i + k) % 2 == 0 and 0.36 or 0.62
				for _, piece in ipairs({ { 0, cut }, { cut, 1 } }) do
					local p, q = a + (b - a) * piece[1], a + (b - a) * piece[2]
					local tone = dice:NextNumber() < 0.34 and STONE.top or dice:NextNumber() < 0.18 and STONE.dark or STONE.mid
					face(shape, { polar(p, t.Near - lean0, y0), polar(q, t.Near - lean0, y0), polar(q, t.Near - lean1, y1), polar(p, t.Near - lean1, y1) }, tone, core)
				end
				line(shape, polar(a, t.Near - lean1, y1), polar(b, t.Near - lean1, y1), 0.14, STONE.light, core, 0.04)
			end
			local list = {}
			for _, corner in ipairs({ { a, t.Near - 0.8 }, { b, t.Near - 0.8 }, { b, t.Near + 1.2 }, { a, t.Near + 1.2 } }) do
				local p = polar(corner[1], corner[2])
				table.insert(list, v2(p.X, p.Z))
			end
			block(shape, list, t.Height - 0.5, t.Height + (i % 3 == 1 and 1.5 or 0.8), { tones = STONE, bevel = 0.22, bottom = true })
		end
		for _, degrees in ipairs({ t.From, t.To }) do -- ends of the terrace
			local out = PLAN.rim(degrees)
			local side = degrees == t.From and -1 or 1
			face(shape, { polar(degrees, t.Near - 0.9, LAWN), polar(degrees, out, LAWN), polar(degrees, out, t.Height), polar(degrees, t.Near, t.Height) }, STONE.dark, polar(degrees - side * 10, t.Near + 6, 0))
		end
	end
	-- balustrade where one can look down
	for i = 0, 89 do
		local a = i * 4
		local north = math.abs((a - 270 + 180) % 360 - 180) < 32
		if not terrace(a + 2) and not terrace(a) and not north then
			local foot = CFrame.new(polar(a, 94)) * CFrame.Angles(0, rad(90 - a), 0)
			shape:at(foot, function()
				block(shape, Quarry.rectangle(1.3, 1.3), -0.4, 2.3, { tones = STONE, bevel = 0.16, foot = 1.14 })
				block(shape, Quarry.rectangle(1.7, 1.7), 2.2, 2.65, { tones = i % 3 == 0 and GOLD or STONE, bevel = 0.16, bottom = true })
			end)
			local p, q = polar(a + 0.45, 94, 1.9), polar(a + 3.55, 94, 1.9)
			beam(shape, p, q, 0.62, 0.62, STONE)
			beam(shape, p - v3(0, 1.6, 0), q - v3(0, 1.6, 0), 0.6, 0.6, STONE, { flat = true })
			for k = 1, 3 do
				local at = p:Lerp(q, k / 4)
				beam(shape, at - v3(0, 1.5, 0), at - v3(0, 0.2, 0), 0.5, 0.3, STONE, { flat = true })
			end
		end
	end
	-- crystals that grow out of the rock
	for i, c in ipairs({ { 12, -7, 9 }, { 58, -10, 11 }, { 84, -6, 8 }, { 121, -12, 12 }, { 163, -8, 9 }, { 205, -10, 12 }, { 238, -7, 9 }, { 300, -8, 10 }, { 338, -12, 12 } }) do
		local foot = polar(c[1], PLAN.rim(c[1]) - 4, c[2])
		for k = -1, 1 do
			local out = polar(c[1] + k * 34, 1, k == 0 and 0.5 or 0.15)
			Quarry.crystal(s, CFrame.lookAt(foot, foot + out) * CFrame.Angles(-math.pi / 2, 0, 0), c[3] * (k == 0 and 1 or 0.62), c[3] * 0.26, { turn = i })
		end
	end
	-- the canal leaves the rock and falls into the clouds
	for _, degrees in ipairs({ CANAL.From - 3, CANAL.To + 3 }) do
		local out = PLAN.rim(degrees)
		local before
		for k = 0, 7 do
			local t = k / 7
			local r, y, wide = out - 4 + 9 * math.sqrt(t), -4 - 62 * t ^ 1.7, 4 + t * 3.4
			local row = {}
			for c = 0, 6 do
				row[c] = polar(degrees, r, y) + polar(degrees + 90, (c / 6 * 2 - 1) * wide)
			end
			if before then
				for c = 1, 6 do
					local color = ({ rgb(120, 198, 214), rgb(214, 240, 242), rgb(150, 216, 226), rgb(236, 250, 250), rgb(120, 198, 214), rgb(190, 230, 236) })[(c + (k % 3 == 0 and 1 or 0)) % 6 + 1]
					face(shape, { before[c - 1], before[c], row[c], row[c - 1] }, color, polar(degrees, 0, y))
				end
			end
			before = row
		end
	end
end)

---------------------------------------------------------------- placing
Quarry.join("cityFloor", { { "cityLawn", CFrame.identity }, { "cityStreets", CFrame.identity } })
Quarry.join("cityEdge", { { "cityRim", CFrame.identity }, { "cityCanal", CFrame.identity } })

function Ground.build(set, base, plan)
	if not set:add("cityFloor", base) then
		return false
	end
	for i = 0, 3 do
		set:add("cityHeart", base * CFrame.Angles(0, i * math.pi / 2, 0), { glow = Trowel.Cyan })
	end
	for _, square in ipairs(plan.Ground.Plazas) do
		if square.Kind ~= "Heart" then
			set:add("citySquare", base * plan.frame(square), { scale = square.Radius / 10, glow = square.Glow })
		end
	end
	for _, degrees in ipairs(plan.Ground.Bridges) do
		set:add("cityBridge", base * plan.frame({ At = polar(degrees, CANAL.Radius) }), { glow = Trowel.Cyan, shadow = true })
	end
	set:add("cityEdge", base, { glow = Trowel.Cyan })
	return true
end

return Ground
