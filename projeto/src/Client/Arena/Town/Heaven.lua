--!optimize 2
-- Sky of the city at golden hour: hard bands from cobalt to cream, cut-out cumulus over a
-- sea of clouds, a colossal pale moon behind the citadel and islands with waterfalls.

local Quarry = require(script.Parent.Parent:WaitForChild("Quarry"))
local Sky = require(script.Parent.Parent:WaitForChild("Sky"))
local Trowel = require(script.Parent:WaitForChild("Trowel"))

local Heaven = {}

local v3, v2, rgb = Vector3.new, Vector2.new, Color3.fromRGB
local sin, cos, rad = math.sin, math.cos, math.rad
local face, line, block = Quarry.face, Quarry.line, Quarry.block
local mute = Sky.mute

Sky.dome("cityDome", {
	bands = {
		{ -90, rgb(74, 104, 178) },
		{ -26, rgb(108, 142, 210), 2 },
		{ -10, rgb(186, 190, 232), 1.6 },
		{ -2, rgb(255, 224, 204), 1 },
		{ 3, rgb(255, 238, 200), 1 },
		{ 3, rgb(255, 214, 172), 1 },
		{ 7.5, rgb(255, 190, 158), 1.6 },
		{ 7.5, rgb(196, 214, 206), 1.6 },
		{ 13, rgb(140, 214, 220), 2.2 },
		{ 13, rgb(100, 198, 222), 2.2 },
		{ 22, rgb(76, 176, 222), 3 },
		{ 22, rgb(58, 146, 214), 3 },
		{ 34, rgb(46, 122, 204), 4 },
		{ 34, rgb(36, 98, 190), 4 },
		{ 54, rgb(28, 76, 168), 4 },
		{ 90, rgb(20, 52, 140) },
	},
	streaks = {
		{ -40, 17, 40, 1.8, rgb(178, 228, 232) }, { 38, 15, 46, 1.6, rgb(176, 226, 232) }, { 12, 27, 52, 2.4, rgb(92, 178, 226) }, { -70, 30, 50, 2.6, rgb(88, 172, 224) },
		{ 96, 19, 44, 2, rgb(170, 224, 232) }, { 150, 16, 50, 1.8, rgb(178, 226, 230) }, { 205, 20, 48, 2.2, rgb(168, 222, 230) }, { -110, 17, 44, 1.8, rgb(178, 226, 230) },
		{ 70, 38, 56, 3, rgb(56, 126, 208) }, { 180, 40, 60, 3, rgb(56, 126, 208) }, { -30, 46, 60, 3, rgb(48, 112, 200) },
	},
})

Sky.cloudFamily("cityCloud", {
	{ rgb(255, 252, 240), 1, 0, 0 },
	{ rgb(255, 222, 200), 0.93, 0.05, -0.12 },
	{ rgb(226, 188, 212), 0.85, 0.11, -0.32 },
	{ rgb(164, 162, 222), 0.77, 0.17, -0.6 },
}, { rgb(152, 164, 222), rgb(206, 196, 228) })

-- Pale moon with flat bands of light and a thin broken orbit, radius 10.
Quarry.define("cityMoon", function(s)
	local paint = s.paint
	Quarry.disc(paint, 0, 0, 0, 13, 13, mute(rgb(170, 222, 228)), 48)
	Quarry.disc(paint, 0, 0, 0.1, 11.4, 11.4, mute(rgb(216, 238, 226)), 48)
	Quarry.disc(paint, 0, 0, 0.2, 10, 10, mute(rgb(200, 204, 236)), 48)
	-- the lit part: a disc pushed up and to the left
	local lit = {}
	for i = 0, 47 do
		local a = i / 48 * math.pi * 2
		local p = v2(cos(a), sin(a)) * 10
		local q = v2(-1.5, 1.3) + v2(cos(a), sin(a)) * 9.6
		lit[i + 1] = q.Magnitude > 10 and q.Unit * 10 or (q:Dot(p) > 0 and q or p)
	end
	Quarry.sheet(paint, lit, 0.25, mute(rgb(255, 246, 226)))
	for _, c in ipairs({ { -4.4, 3.4, 2.2 }, { -0.6, -3.6, 2.7 }, { 3.2, 2.2, 1.3 }, { -6.6, -1.8, 1.1 }, { 0.4, 6.6, 1.4 }, { 4.6, -3, 0.9 }, { -3.6, -7, 1 }, { 6.4, 4.6, 0.7 } }) do
		Quarry.disc(paint, c[1], c[2], 0.3, c[3], c[3], mute(rgb(226, 214, 226)), 20)
		Quarry.disc(paint, c[1] + c[3] * 0.14, c[2] - c[3] * 0.14, 0.35, c[3] * 0.8, c[3] * 0.8, mute(rgb(240, 228, 222)), 20)
	end
	local function orbit(from, to, wide, z)
		local before
		for i = 0, 30 do
			local a = rad(from + (to - from) * i / 30)
			local out = v2(cos(a) * 17, sin(a) * 5.4)
			local p = v3(out.X * 0.94 - out.Y * 0.34, out.X * 0.34 + out.Y * 0.94, z)
			local side = v3(cos(a) * 0.94, cos(a) * 0.34 + sin(a), 0).Unit * wide * sin(i / 30 * math.pi) ^ 0.4
			if before then
				face(paint, { before[1], p - side, p + side, before[2] }, mute(rgb(255, 250, 236)), before[1] - v3(0, 0, 50))
			end
			before = { p - side, p + side }
		end
	end
	orbit(150, 385, 0.17, 0.5)
	orbit(28, 62, 0.14, -0.2)
	orbit(118, 146, 0.14, -0.2)
end)

---------------------------------------------------------------- islands
-- Far things take the colour of the air.
local function hazy(tones, amount)
	local air, far = rgb(196, 206, 232), {}
	for name, color in pairs(tones) do
		far[name] = color:Lerp(air, amount)
	end
	return far
end
local ROCK = hazy(Trowel.tones(rgb(240, 214, 212), rgb(196, 172, 192), rgb(160, 142, 182), rgb(112, 102, 156), rgb(76, 70, 124)), 0.18)
local LEAF, PINK, STONE, GOLD = hazy(Trowel.Leaf.Jade, 0.2), hazy(Trowel.Leaf.Blossom, 0.16), hazy(Trowel.Stone, 0.14), hazy(Trowel.Gold, 0.1)
local TILE = hazy(Trowel.tones(rgb(140, 176, 240), rgb(84, 124, 214), rgb(62, 98, 190), rgb(44, 66, 148), rgb(32, 46, 110)), 0.14)

local function rock(s, seed, reach, deep)
	local dice, sides, rows = Random.new(seed), 13, {}
	for r, row in ipairs({ { 1, 0 }, { 1.05, -0.12 }, { 0.8, -0.3 }, { 0.46, -0.62 }, { 0.14, -1 } }) do
		rows[r] = {}
		for i = 1, sides do
			local a = i / sides * math.pi * 2
			local far = reach * row[1] * (1 + 0.16 * sin(a * 2 + seed) + 0.1 * sin(a * 5)) + (r > 2 and dice:NextNumber(-2, 2) or 0)
			rows[r][i] = v3(sin(a) * far * 1.2, row[2] * deep + (r > 2 and (i % 2 * 5 - 2.5) or 0), cos(a) * far)
		end
	end
	for i = 1, sides do
		local j = i % sides + 1
		face(s.stone, { v3(0, 0.4, 0), rows[1][i], rows[1][j] }, i % 4 == 0 and LEAF.light or LEAF.top, v3(0, -9, 0))
		local lip = (rows[2][i] + rows[2][j]) / 2 * v3(1.03, 1, 1.03) - v3(0, deep * 0.1 + i % 3, 0)
		face(s.stone, { rows[1][i], rows[1][j], lip }, i % 2 == 0 and LEAF.mid or LEAF.top, v3(0, -9, 0))
		for r = 1, #rows - 1 do
			local core = v3(0, (rows[r][i].Y + rows[r + 1][i].Y) / 2, 0)
			Trowel.facet(s.stone, { rows[r][i], rows[r][j], rows[r + 1][j] }, core, ROCK)
			Trowel.facet(s.stone, { rows[r][i], rows[r + 1][j], rows[r + 1][i] }, core, ROCK)
		end
		if i % 4 == 1 then
			local core = v3(0, -deep / 3, 0)
			line(s.glow, rows[2][i], rows[3][i], 0.9, Quarry.grey(0.6), core, 0.2)
			line(s.glow, rows[3][i], rows[4][j], 0.7, Quarry.grey(0.8), core, 0.2)
		end
	end
	return rows
end

local function tree(s, x, z, size, tones)
	Trowel.beam(s.stone, v3(x, 0, z), v3(x + size * 0.2, size * 1.1, z), size * 0.34, size * 0.2, ROCK, { flat = true })
	Trowel.foliage(s.stone, { { x, size * 1.6, z, size }, { x + size * 0.7, size * 1.25, z + size * 0.2, size * 0.66 }, { x - size * 0.7, size * 1.2, z, size * 0.6 } }, tones, { seed = x, sides = 6, spikes = 3 })
end

-- Pagoda that tapers in storeys.
local function pagoda(s, x, z, size)
	local y = 0
	for k = 0, 2 do
		local w = size * (1 - k * 0.24)
		block(s.stone, Quarry.rectangle(w, w, x, z), y, y + size * 0.6, { tones = STONE, foot = 1.12, bevel = 0.2 })
		local top, over = y + size * 0.62, w * 0.92
		local peak = v3(x, top + size * 0.62, z)
		local corners = { v3(x - over, top + 0.6, z - over), v3(x + over, top + 0.6, z - over), v3(x + over, top + 0.6, z + over), v3(x - over, top + 0.6, z + over) }
		for i = 1, 4 do
			local a, b = corners[i], corners[i % 4 + 1]
			local sag = (a + b) / 2 - v3(0, 1, 0)
			for _, half in ipairs({ { a, sag }, { sag, b } }) do
				face(s.stone, { half[1], half[2], peak }, i == 3 and TILE.top or i == 4 and TILE.mid or TILE.dark, v3(x, y, z))
				face(s.stone, { half[1], half[2], half[2] - v3(0, 0.7, 0), half[1] - v3(0, 0.7, 0) }, GOLD.top, v3(x, top, z))
			end
		end
		y += size * 0.86
	end
	Trowel.beam(s.stone, v3(x, y, z), v3(x, y + size, z), size * 0.14, 0.05, GOLD, { flat = true })
end

-- An island that pours a river into the clouds, towards +Z.
Quarry.define("cityIsle", function(s)
	rock(s, 5, 19, 30)
	tree(s, -13, 0, 5.4, LEAF)
	tree(s, 13, -3, 4.8, PINK)
	pagoda(s, 11, 8, 5.6)
	tree(s, 8, -9, 4, LEAF)
	for i, p in ipairs({ { -5, -9, 9, 5 }, { 0, -11, 14, 6 }, { 6, -8, 7, 4.4 } }) do -- peaks at the spring
		local tip = v3(p[1] + 1, p[3], p[2])
		for k = 0, 4 do
			local a, b = k / 5 * math.pi * 2 + i, (k + 1) / 5 * math.pi * 2 + i
			local foot, heel = v3(p[1] + sin(a) * p[4], 0, p[2] + cos(a) * p[4]), v3(p[1] + sin(b) * p[4], 0, p[2] + cos(b) * p[4])
			Trowel.facet(s.stone, { foot, heel, tip }, v3(p[1], 2, p[2]), ROCK)
			face(s.stone, { foot:Lerp(tip, 0.7), heel:Lerp(tip, 0.62), tip + v3(0, 0.1, 0) }, STONE.light, v3(p[1], 2, p[2]))
		end
	end
	local before
	for k = 0, 9 do
		local t = math.max((k - 3) / 6, 0)
		local z = k <= 3 and -5 + k * 8.4 or 20.2 + 5 * math.sqrt(t)
		local y, wide = k <= 3 and 0.7 - k * 0.1 or 0.2 - 46 * t ^ 1.6, 2.4 + (k <= 3 and k * 0.3 or 1 + t * 1.6)
		local row = {}
		for c = 0, 5 do
			row[c] = v3((c / 5 * 2 - 1) * wide + sin(k) * 0.4, y - ((k == 9 and c % 2 == 0) and 8 or 0), z)
		end
		if before then
			for c = 1, 5 do
				local color = ({ rgb(126, 200, 218), rgb(228, 246, 246), rgb(160, 220, 230), rgb(244, 252, 250), rgb(136, 206, 222) })[c]
				face(s.stone, { before[c - 1], before[c], row[c], row[c - 1] }, color, v3(0, y - 20, 0))
			end
		end
		before = row
	end
	Quarry.crystal(s, CFrame.new(-7, -15, 4) * CFrame.Angles(math.pi, 0, -0.3), 13, 4, { sides = 5 })
end)

---------------------------------------------------------------- placing
-- The moon rises right behind the keep, whose roofs stand out against it from the spawn.
Quarry.join("citySky", {
	{ "cityDome", CFrame.identity, { scale = Sky.Radius / 48 } },
	{ "cityMoon", Quarry.toward(Sky.spot(Vector3.zero, 0, 9.5, 468), Vector3.zero), { scale = 11 } },
})

function Heaven.build(set, base, plan)
	local center = base.Position
	if not set:add("citySky", base) then
		return false
	end
	Sky.clouds(set, center, {
		-- on the horizon
		{ "Tower", -52, -4, 17 }, { "Bank", -27, -4, 14 }, { "Tower", 41, -4, 15 }, { "Bank", 66, -4, 15 }, { "Tower", 92, -5, 18 }, { "Bank", 124, -4, 16 },
		{ "Tower", 154, -5, 17 }, { "Bank", 186, -4, 16 }, { "Tower", 216, -5, 19 }, { "Bank", 248, -4, 15 }, { "Tower", 282, -5, 17 },
		{ "Wisp", -36, 14, 13 }, { "Wisp", 33, 18, 15 }, { "Wisp", 78, 22, 15 }, { "Wisp", 134, 18, 15 }, { "Wisp", 200, 24, 16 }, { "Wisp", 262, 19, 14 },
		-- the sea below
		{ "Bank", 0, -12, 21, 340 }, { "Bank", 46, -13, 20, 320 }, { "Bank", 94, -12, 21, 340 }, { "Bank", 140, -13, 20, 320 },
		{ "Bank", 188, -12, 21, 340 }, { "Bank", 234, -13, 20, 320 }, { "Bank", 282, -12, 21, 340 }, { "Bank", 326, -13, 20, 320 },
		{ "Bank", 24, -27, 22, 290 }, { "Bank", 96, -27, 22, 290 }, { "Bank", 168, -27, 22, 290 }, { "Bank", 240, -27, 22, 290 }, { "Bank", 312, -27, 22, 290 },
	}, nil, nil, "cityCloud")
	for i, isle in ipairs(plan.Islands) do
		local a = rad(isle.Around)
		local at = v3(sin(a) * isle.Distance, isle.Y, -cos(a) * isle.Distance)
		local toCity = Quarry.toward(at, v3(0, at.Y, 0))
		set:add("cityIsle", base * toCity * CFrame.Angles(0, rad(isle.Turn * 0.2), 0),
			{ scale = isle.Size, glow = i % 2 == 0 and Trowel.Violet or Trowel.Cyan, bob = 1.6 })
	end
	return true
end

return Heaven
