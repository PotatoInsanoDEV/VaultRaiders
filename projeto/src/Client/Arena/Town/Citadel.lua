--!optimize 2
-- The citadel behind the portals: a keep with a rose of crystal and a golden halo, towers
-- that lean and curl, the curtain with its gate and springs, and the two gates to the
-- dungeons, drawn over the arches of Server/World/WorldKit.portal.

local Quarry = require(script.Parent.Parent:WaitForChild("Quarry"))
local Trowel = require(script.Parent:WaitForChild("Trowel"))
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local DungeonData = require(Modules:WaitForChild("DungeonData"))
local Plan = require(Modules:WaitForChild("CityPlan"))

local Citadel = {}

local v3, v2, rgb = Vector3.new, Vector2.new, Color3.fromRGB
local sin, cos, rad = math.sin, math.cos, math.rad
local face, line, block, grey = Quarry.face, Quarry.line, Quarry.block, Quarry.grey
local tower, band, beam = Trowel.tower, Trowel.band, Trowel.beam
local STONE, SLATE, GOLD, COAT = Trowel.Stone, Trowel.Slate, Trowel.Gold, Trowel.Coat
local WHITE = Color3.new(1, 1, 1)
local TAU = math.pi * 2

-- cream of the upper walls: brighter than the paving, so the citadel stands before the sky
local IVORY = Trowel.tones(rgb(255, 255, 246), rgb(255, 248, 232), rgb(255, 238, 220), rgb(186, 174, 216), rgb(116, 108, 164))
local NIGHT = Trowel.tones(rgb(206, 190, 240), rgb(150, 134, 200), rgb(118, 102, 172), rgb(80, 68, 132), rgb(48, 40, 88))

---------------------------------------------------------------- helpers
-- Tones of a cloth or enamel that keeps its colour whatever the coat of the copy is.
local function dyed(color)
	local own = {}
	for name, tone in pairs(COAT) do
		own[name] = Color3.new(color.R * tone.R, color.G * tone.G, color.B * tone.B)
	end
	return own
end

-- Draws on all the layers of `s`, then moves every new point: towers lean and roofs curl.
local function warp(s, map, draw)
	local first = {}
	for name, shape in pairs(s) do
		first[name] = #shape.points + 1
	end
	draw()
	for name, shape in pairs(s) do
		for i = first[name], #shape.points do
			shape.points[i] = map(shape.points[i])
		end
	end
end

local function place(s, cframe, draw)
	warp(s, function(p)
		return cframe * p
	end, draw)
end

-- Windows keep their lamplight next to crystals: they are painted instead of tinted.
local function warm(s, draw)
	local paint = s.paint
	local first = #paint.faces + 1
	draw({ stone = s.stone, coat = s.coat, glow = paint, shine = s.shine })
	for i = first, #paint.faces do
		local f = paint.faces[i]
		f.colors = Color3.new(f.colors.R * Trowel.Window.R, f.colors.G * Trowel.Window.G, f.colors.B * Trowel.Window.B)
	end
end

local function circle(radius, corners, turn)
	local list = {}
	for i = 0, corners - 1 do
		local a = i / corners * TAU + (turn or 0)
		list[i + 1] = v2(cos(a) * radius, sin(a) * radius)
	end
	return list
end

-- Star with `points` tips; every second tip may be shorter.
local function star(points, long, short, waist)
	local list = {}
	for i = 0, points * 2 - 1 do
		local a = i / points * math.pi
		local r = i % 2 == 1 and waist or i % 4 == 0 and long or short
		list[i + 1] = v2(sin(a) * r, cos(a) * r)
	end
	return list
end

-- Star in relief: every ray has a lit and a dark half.
local function relief(shape, frame, points, long, short, waist, high, tones)
	local list, core = star(points, long, short, waist), frame * v3(0, 0, -20)
	local top = frame * v3(0, 0, high)
	for i, p in ipairs(list) do
		local q = list[i % #list + 1]
		face(shape, { top, frame * v3(p.X, p.Y, 0), frame * v3(q.X, q.Y, 0) }, i % 2 == 0 and tones.light or tones.mid, core)
	end
end

local function merlons(shape, y, radius, count, tones, size)
	size = size or 1
	for i = 1, count do
		local a, half = i / count * TAU, TAU * 0.29 / count
		local list = {}
		for k, c in ipairs({ { -half, 0.55 }, { half, 0.55 }, { half, -0.55 }, { -half, -0.55 } }) do
			local r = radius + c[2] * size
			list[k] = v2(sin(a + c[1]) * r, cos(a + c[1]) * r)
		end
		block(shape, list, y, y + (i % 2 == 0 and 1.7 or 1.45) * size, { tones = tones, bevel = 0.3 * size, foot = 0.96 })
	end
end

-- Arched strut from the low outer foot to the high inner wall.
local function buttress(shape, low, high, width, tones)
	local knee, before = v3(low.X, high.Y + 0.4, low.Z), nil
	for i = 0, 5 do
		local t = i / 5
		local at = low:Lerp(knee, t):Lerp(knee:Lerp(high, t), t)
		if before then
			beam(shape, before, at, width, width, tones, { open = true, up = Vector3.yAxis:Cross(v3(high.X - low.X, 0, high.Z - low.Z)).Unit })
		end
		before = at
	end
end

-- Pointed hat of a turret: overlapping rings of tiles, much cheaper than Trowel.roof.
local function spire(s, x, z, y, radius, height, sides)
	local shape, rows, before = s.coat, 5, nil
	for r = 0, rows do
		local t = r / rows
		local reach = radius * (1 - t) ^ 1.7 + 0.02
		local low, high = {}, {}
		for i = 0, sides - 1 do
			local a = (i + 0.5) / sides * TAU
			local up = v3(sin(a), 0, cos(a))
			low[i + 1] = v3(x, y + height * t, z) + up * reach
			high[i + 1] = low[i + 1] + up * radius * 0.1 - v3(0, height * 0.03, 0)
		end
		if before then
			local core = v3(x, y + height * (t - 0.5 / rows), z)
			for i = 1, sides do
				local j = i % sides + 1
				local tone = Quarry.shade(before[i], before[j], low[j], core, COAT)
				face(shape, { before[i], before[j], low[j], low[i] }, (r + i) % 3 == 0 and tone:Lerp(COAT.light, 0.4) or tone, core)
				if r < rows then
					face(shape, { high[i], high[j], low[j], low[i] }, COAT.black, core + v3(0, height, 0))
				end
			end
		end
		before = high
	end
	-- gold rim that rises into a horn at every corner
	local core = v3(x, y, z)
	local function at(angle, reach, rise)
		return v3(x + sin(angle) * reach, y + rise, z + cos(angle) * reach)
	end
	for i = 0, sides - 1 do
		local a, b = (i + 0.5) / sides * TAU, (i + 1.5) / sides * TAU
		local wide = radius * 1.14
		face(s.stone, { at(a, wide, 0), at(b, wide, 0), at(b, wide, -radius * 0.17), at(a, wide, -radius * 0.17) }, sin((a + b) / 2) < 0.5 and GOLD.top or GOLD.dark, core)
		face(s.stone, { at(a, wide, -radius * 0.17), at(b, wide, -radius * 0.17), core - v3(0, radius * 0.1, 0) }, SLATE.black, core + v3(0, 9, 0))
		for _, side in ipairs({ -0.16, 0.16 }) do
			face(s.stone, { at(a + side, wide * 0.96, -radius * 0.1), at(a, wide * 1.04, -radius * 0.17), at(a, wide * 1.24, radius * 0.42) }, side < 0 and GOLD.light or GOLD.mid, at(a, 0, 0))
		end
	end
end

local function turret(s, x, z, y, radius, height, peak, o)
	o = o or {}
	local shape, sides, tones = s.stone, 8, o.tones or IVORY
	if o.ground then
		tower(shape, { { y, radius * 1.3 }, { y + 2, radius * 1.08 }, { y + height, radius } }, { sides = sides, tones = tones, x = x, z = z, courses = true, seed = o.seed })
	else -- grows out of a wall
		tower(shape, { { y - radius * 1.7, 0.2 }, { y - radius * 0.7, radius * 0.7 }, { y, radius * 1.05 } }, { sides = sides, tones = STONE, x = x, z = z })
		tower(shape, { { y, radius }, { y + height, radius * 0.96 } }, { sides = sides, tones = tones, x = x, z = z })
		band(shape, y - 0.3, y + 0.5, radius * 1.08, radius * 1.14, { sides = sides, tones = GOLD, x = x, z = z, lip = 0.2 })
	end
	band(shape, y + height - 1, y + height + 0.2, radius * 1.02, radius * 1.2, { sides = sides, tones = STONE, x = x, z = z })
	spire(s, x, z, y + height + 0.3, radius * 1.3, peak, 7)
	Trowel.finial(shape, CFrame.new(x, y + height + peak - 0.5, z), radius * 0.9)
	warm(s, function(w)
		for _, turn in ipairs(o.windows or { 0 }) do
			local a = rad(turn)
			Trowel.window(w, CFrame.new(x, y + height * 0.5, z) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, radius * 0.93), radius * 0.5, radius * 0.95, { bars = false, sill = false, wide = 0.24 })
		end
	end)
end

-- Great rose window: petals of crystal in rings of stone and gold.
local function rose(s, frame, r)
	s.stone:at(frame, function(shape)
		shape:at(CFrame.new(0, 0, -1.2), function()
			shape:plate(circle(r * 1.3, 16, TAU / 32), { thick = 4.4, bevel = 0.4, face = STONE.mid, edge = IVORY.light, oneSided = true })
		end)
		shape:at(CFrame.new(0, 0, 0.9), function()
			shape:plate(circle(r * 1.14, 24), { thick = 1.2, bevel = 0.24, trim = r * 0.09, face = SLATE.black, edge = GOLD.light, border = GOLD.top, oneSided = true })
		end)
	end)
	local core = frame * v3(0, 0, -30)
	local function at(angle, radius, z)
		return frame * v3(sin(angle) * radius, cos(angle) * radius, z)
	end
	for i = 0, 11 do
		local a, half = i / 12 * TAU, TAU / 24
		local long = i % 2 == 0
		local function petal(r0, r1, wide, z, color)
			face(s.glow, { at(a, r0, z), at(a - half * wide, r0 + (r1 - r0) * 0.62, z), at(a, r1, z), at(a + half * wide, r0 + (r1 - r0) * 0.62, z) }, color, core)
		end
		petal(r * 0.3, r * 0.98, 0.86, 1.45, grey(long and 0.52 or 0.3))
		petal(r * 0.42, r * 0.86, 0.5, 1.5, grey(long and 0.86 or 0.56))
		line(s.stone, at(a + half, r * 0.3, 1.5), at(a + half, r * 1.02, 1.5), r * 0.05, GOLD.top, core, 0.03)
		relief(s.stone, frame * CFrame.Angles(0, 0, a) * CFrame.new(0, r * 1.22, 1.05), 4, r * 0.1, r * 0.1, r * 0.04, 0.2, GOLD)
	end
	s.stone:at(frame * CFrame.new(0, 0, 1.6), function(shape)
		shape:plate(circle(r * 0.33, 12), { thick = 0.5, bevel = 0.14, face = SLATE.black, edge = GOLD.light, oneSided = true })
	end)
	s.glow:at(frame * CFrame.new(0, 0, 1.92), function(shape)
		Quarry.sheet(shape, star(4, r * 0.62, r * 0.62, r * 0.12), 0, grey(0.8))
	end)
	s.shine:at(frame * CFrame.new(0, 0, 2), function(shape)
		Quarry.sheet(shape, star(4, r * 0.34, r * 0.34, r * 0.07), 0, WHITE)
	end)
end

---------------------------------------------------------------- keep
Quarry.define("citKeep", function(s)
	local shape = s.stone
	rose(s, CFrame.new(0, 34.3, 12), 5.1)
	warp(s, function(p) -- stout: everything but the rose is stretched sideways
		return p * v3(1.18, 1, 1.18)
	end, function()
		-- broad foot with its own battlement
		tower(shape, { { 0, 23 }, { 4, 21 }, { 18, 19 } }, { sides = 14, tones = STONE, courses = true, seed = 2 })
		band(shape, 17.4, 20.4, 19.2, 20.8, { sides = 14, tones = IVORY, lip = 0.7 })
		merlons(shape, 20.2, 19.7, 24, IVORY, 1.2)
		for _, side in ipairs({ -1, 1 }) do
			turret(s, side * 12, 16.6, 6, 3.5, 19, 9.5, { ground = true, seed = 5 + side, windows = { 0, side * 45 } })
		end

		local body = tower(shape, { { 19, 15.4 }, { 26, 12.2 } }, { sides = 12, tones = IVORY, courses = true, seed = 4 })
		band(shape, 25, 28.4, 12, 14.4, { sides = 12, tones = STONE, lip = 0.7 })
		band(shape, 28.2, 29, 13.7, 13.9, { sides = 12, tones = GOLD, lip = 0.25 })
		warm(s, function(w)
			for _, turn in ipairs({ -60, -30, 0, 30, 60 }) do
				Trowel.window(w, body(turn, 20.4), 2.5, 4, { wide = 0.5 })
			end
		end)

		-- drum with the rose
		local drum = tower(shape, { { 28, 11 }, { 40, 9.6 } }, { sides = 12, tones = IVORY, courses = true, seed = 9 })
		band(shape, 39, 41.2, 9.8, 11.4, { sides = 12, tones = GOLD, lip = 0.5 })
		warm(s, function(w)
			for _, turn in ipairs({ -90, 90 }) do
				Trowel.window(w, drum(turn, 31), 2.8, 6.4, { wide = 0.5 })
			end
		end)
		for i, turn in ipairs({ -52, 52, -128, 128 }) do
			local a = rad(turn)
			turret(s, sin(a) * 11.6, cos(a) * 11.4, 32 + i % 2, 2.7, 7.5, 10.5, { seed = i, windows = { turn > 0 and 45 or -45 } })
		end
		for _, turn in ipairs({ -96, -70, 70, 96 }) do
			local a = rad(turn)
			local out = v3(sin(a), 0, cos(a))
			buttress(shape, out * 19.6 + v3(0, 21, 0), out * 11 + v3(0, 31.6, 0), 1.7, STONE)
			tower(shape, { { 20, 1.6 }, { 25, 1.2 } }, { sides = 4, tones = IVORY, x = out.X * 19.8, z = out.Z * 19.8 })
			beam(shape, out * 19.8 + v3(0, 24.9, 0), out * 19.8 + v3(0, 30, 0), 2.5, 0.02, SLATE, { flat = true })
		end

		-- two roofs with a crystal burning between them; the whole hat curls a little
		warp(s, function(p)
			local t = math.max(p.Y - 41, 0) / 23
			return p + v3(1.5 * t * t * t, 0, 0)
		end, function()
			Trowel.roof(s, { y = 41, height = 19, r = 9.8, sides = 8, over = 2.7, lift = 2, curve = 1.75, rows = 7, tile = 2.1, hip = 0.95, board = 0.8, seed = 3 })
			tower(shape, { { 49.4, 3.6 }, { 51.6, 2.7 } }, { sides = 8, tones = IVORY })
			band(shape, 51.2, 52.2, 2.8, 3.5, { sides = 8, tones = GOLD, lip = 0.3 })
			Quarry.crystal(s, CFrame.new(0, 51.6, 0), 5.2, 3.2, { sides = 6 })
			for i = 0, 5 do
				local a = i / 6 * TAU
				beam(shape, v3(sin(a) * 2.7, 51.8, cos(a) * 2.7), v3(sin(a) * 2.6, 55.2, cos(a) * 2.6), 0.4, 0.4, GOLD, { flat = true, open = true })
			end
			Trowel.roof(s, { y = 55, height = 7.4, r = 2.8, sides = 6, over = 1.4, lift = 1, curve = 1.8, rows = 4, tile = 1.8, hip = 0.5, seed = 8 })
			Trowel.finial(shape, CFrame.new(0, 61.2, 0), 2.8)
		end)
		-- long banners on both sides of the rose
		for _, side in ipairs({ -1, 1 }) do
			local frame = body(side * 60, 25.6)
			Trowel.cloth(shape, CFrame.new(frame * v3(0, -0.4, 1.4)) * CFrame.Angles(0, rad(side * 60), 0), 3, 6.4, { tones = dyed(Trowel.Coats.Crimson), trim = shape, folds = 2, tail = "fork" })
		end
	end)
end)

-- Sun wheel that turns behind the roof, radius 12 without its rays.
Quarry.define("citHalo", function(s)
	local shape = s.stone
	local function hoop(layer, r0, r1, thick, count, tones, gap)
		for i = 1, count do
			local a, b = (i - 1) / count * TAU + (gap or 0), i / count * TAU - (gap or 0)
			local function at(angle, r, z)
				return v3(sin(angle) * r, cos(angle) * r, z)
			end
			local core = at((a + b) / 2, (r0 + r1) / 2, 0)
			for _, z in ipairs({ thick, -thick }) do
				local ridge = (r0 + r1) / 2
				face(layer, { at(a, ridge, z), at(b, ridge, z), at(b, r1, 0), at(a, r1, 0) }, z > 0 and tones.light or tones.dark, core)
				face(layer, { at(a, r0, 0), at(b, r0, 0), at(b, ridge, z), at(a, ridge, z) }, z > 0 and tones.top or tones.black, core)
			end
		end
	end
	hoop(shape, 10.8, 12.8, 0.7, 32, GOLD)
	hoop(s.glow, 9.3, 10.2, 0.3, 32, { light = grey(0.8), top = grey(0.56), dark = grey(0.4), black = grey(0.3) }, 0.03)
	for i = 0, 15 do
		local long = i % 4 == 0
		local turn = CFrame.Angles(0, 0, -i / 16 * TAU)
		local reach, wide = long and 3.4 or i % 2 == 0 and 2.2 or 1.2, long and 0.95 or 0.6
		for _, z in ipairs({ 1, -1 }) do
			for _, side in ipairs({ -1, 1 }) do
				face(shape, { turn * v3(0, 12.3, z * 0.5), turn * v3(side * wide, 12.5, 0), turn * v3(0, 12.4 + reach, 0) }, z > 0 and (side < 0 and GOLD.light or GOLD.mid) or GOLD.dark, turn * v3(0, 12.4, -z))
			end
		end
		if long then
			for _, z in ipairs({ 0.85, -0.85 }) do
				local list = { v3(0, 13.6, z), v3(1.05, 11.8, z), v3(0, 9.4, z), v3(-1.05, 11.8, z) }
				local core = turn * v3(0, 11.8, -z)
				face(s.glow, { turn * list[1], turn * list[2], turn * list[3] }, grey(0.42), core)
				face(s.glow, { turn * list[1], turn * list[4], turn * list[3] }, grey(0.9), core)
			end
		end
	end
end)

---------------------------------------------------------------- towers
-- Stout one with a lit gallery under a wide hat, radius 6.5, 40 high.
Quarry.define("citStout", function(s)
	local shape = s.stone
	warp(s, function(p)
		return p + v3(0.0016 * p.Y * p.Y, 0, 0)
	end, function()
		local wall = tower(shape, { { 0, 7.8 }, { 2.4, 6.4 }, { 13, 5.3 }, { 19, 5.5 } }, { sides = 10, tones = IVORY, courses = true, seed = 11 })
		band(shape, -0.1, 2, 8, 7.4, { tones = STONE })
		band(shape, 10.4, 11.6, 5.9, 6.1, { tones = STONE })
		band(shape, 18.2, 21.6, 5.3, 7.8, { tones = STONE, lip = 0.6 })
		merlons(shape, 21.4, 7.1, 12, IVORY, 0.9)
		local gallery = tower(shape, { { 21, 5.6 }, { 26.4, 5.3 } }, { sides = 10, tones = IVORY })
		warm(s, function(w)
			for i = -3, 3 do
				Trowel.window(w, gallery(i * 36, 22.6), 1.9, 3, { bars = false, sill = false, wide = 0.3 })
			end
			Trowel.window(w, wall(0, 13), 2, 3.8, { wide = 0.45 })
			Trowel.window(w, wall(-36, 4.6), 1.8, 3.4, { wide = 0.4 })
		end)
		band(shape, 25.6, 26.8, 5.4, 6.4, { tones = GOLD, lip = 0.3 })
		Trowel.roof(s, { y = 26.6, height = 13.4, r = 5.5, sides = 8, over = 2.2, lift = 1.6, curve = 1.8, rows = 5, tile = 1.9, hip = 0.7, board = 0.6, seed = 12 })
		Trowel.finial(shape, CFrame.new(0, 38.9, 0), 3.2)
		turret(s, 5.4, 2.6, 13.5, 2.1, 6.4, 6.4, { seed = 13, windows = { 45 } })
		-- stair winding up the wall
		for i = 0, 11 do
			local a, r = rad(-92 + i * 11), 6.1 - i * 0.04
			local at = CFrame.new(sin(a) * r, 2.4 + i * 0.72, cos(a) * r) * CFrame.Angles(0, a, 0)
			shape:at(at, function()
				block(shape, Quarry.rectangle(1.7, 2.4), -0.9, 0, { tones = STONE, bevel = 0.14, bottom = true, foot = 0.8 })
			end)
		end
	end)
end)

-- Slim one that carries a heavy chamber and two roofs, radius 6.5, 54 high.
Quarry.define("citSlim", function(s)
	local shape = s.stone
	warp(s, function(p)
		local t = p.Y / 50
		return p + v3(-2.6 * t * t + 1.8 * t * t * t * t, 0, 0)
	end, function()
		local wall = tower(shape, { { 0, 7.2 }, { 4, 5.6 }, { 22, 3.9 }, { 29, 4.2 } }, { sides = 10, tones = IVORY, courses = true, seed = 21 })
		band(shape, 14, 15.2, 5, 5.2, { tones = STONE })
		tower(shape, { { 24.6, 3.9 }, { 27, 4.6 }, { 30, 6.8 } }, { tones = STONE })
		band(shape, 29.4, 30.8, 6.8, 7.2, { tones = GOLD, lip = 0.35 })
		local room = tower(shape, { { 30.6, 6 }, { 37.6, 6.7 } }, { tones = IVORY })
		warm(s, function(w)
			for _, turn in ipairs({ -72, -36, 0, 36, 72 }) do
				Trowel.window(w, room(turn, 31.9), 2.3, 4.2, { wide = 0.4, sill = false })
			end
			Trowel.window(w, wall(0, 17.6), 1.8, 3.8, { wide = 0.4 })
			Trowel.window(w, wall(36, 9), 1.8, 3.4, { wide = 0.4 })
		end)
		Trowel.roof(s, { y = 37.6, height = 8, r = 6.4, sides = 8, over = 2, lift = 1.5, curve = 1.6, rows = 4, tile = 2, hip = 0.7, board = 0.6, seed = 22 })
		tower(shape, { { 40, 2.9 }, { 43.4, 2.6 } }, { sides = 8, tones = IVORY })
		warm(s, function(w)
			for _, turn in ipairs({ -45, 0, 45 }) do
				Trowel.window(w, CFrame.Angles(0, rad(turn), 0) * CFrame.new(0, 41.2, 2.55), 1, 1.7, { bars = false, sill = false, wide = 0.2 })
			end
		end)
		Trowel.roof(s, { y = 43.3, height = 10, r = 2.7, sides = 6, over = 1.4, lift = 1, curve = 1.8, rows = 4, tile = 1.6, hip = 0.5, board = 0.4, seed = 23 })
		Trowel.finial(shape, CFrame.new(0, 52.3, 0), 2.6)
		-- banner under the chamber
		beam(shape, v3(-1.9, 28.2, 6.2), v3(1.9, 28.2, 6.2), 0.4, 0.4, GOLD)
		Trowel.cloth(s.coat, CFrame.new(0, 28, 6.2), 3, 9, { trim = shape, folds = 2 })
	end)
end)

---------------------------------------------------------------- gate, front towards the avenue
Quarry.define("citGate", function(s)
	local shape = s.stone
	local wall = Trowel.wall(s, { y0 = -0.1, y1 = 15.6, w0 = 18, d0 = 8.4, w1 = 16, d1 = 7.4, tones = IVORY, timber = false, shadow = 0.9 })
	for _, side in ipairs({ -1, 1 }) do
		local x = side * 10.4
		local flank = tower(shape, { { -0.1, 6 }, { 2, 5 }, { 14, 4.2 }, { 17, 4.4 } }, { x = x, z = 0.6, tones = IVORY, courses = true, seed = 30 + side })
		band(shape, -0.1, 1.7, 6.2, 5.8, { x = x, z = 0.6, tones = STONE })
		band(shape, 15.6, 18.2, 4.3, 5.8, { x = x, z = 0.6, tones = STONE, lip = 0.5 })
		band(shape, 9.2, 10, 4.7, 4.8, { x = x, z = 0.6, tones = GOLD, lip = 0.25 })
		tower(shape, { { 18, 4.4 }, { 21, 4.2 } }, { x = x, z = 0.6, tones = IVORY })
		Trowel.roof(s, { x = x, z = 0.6, y = 21, height = 8.4, r = 4.4, sides = 8, over = 1.7, lift = 1.2, curve = 1.8, rows = 5, tile = 1.7, hip = 0.55, board = 0.5, seed = 31 })
		Trowel.finial(shape, CFrame.new(x, 28.6, 0.6), 2.6)
		warm(s, function(w)
			for _, turn in ipairs({ -36, 0, 36 }) do
				Trowel.window(w, CFrame.new(x, 18.5, 0.6) * CFrame.Angles(0, rad(turn), 0) * CFrame.new(0, 0, 4.1), 1.2, 1.9, { bars = false, sill = false, wide = 0.22 })
			end
			Trowel.window(w, flank(0, 11), 1.5, 3, { wide = 0.4 })
		end)
		beam(shape, v3(x - 1.5, 8.8, 5.7), v3(x + 1.5, 8.8, 5.7), 0.3, 0.3, GOLD)
		Trowel.cloth(s.coat, CFrame.new(x, 8.6, 5.7), 2.6, 5.8, { trim = shape, folds = 2 })
		relief(shape, CFrame.new(x, 5.8, 6.1), 4, 0.9, 0.9, 0.3, 0.2, GOLD)
	end

	-- great arch and its enamelled doors
	Trowel.arch(shape, CFrame.new(0, 0, 4.1), 9.6, 12.4, { thick = 1.8, depth = 2.6, tones = STONE, key = GOLD, steps = 9 })
	Trowel.arch(shape, CFrame.new(0, 0, 4.2), 9, 12.1, { thick = 0.5, depth = 2.9, tones = GOLD, steps = 9 })
	local function top(x)
		return 7.06 + math.sqrt(math.max(1 - (x / 4.5) ^ 2, 0)) * 5
	end
	local core = v3(0, 6, -20)
	for i = -3, 2 do
		local x0, x1 = i * 1.5 + 0.06, (i + 1) * 1.5 - 0.06
		face(s.coat, { v3(x0, 0, 4.3), v3(x1, 0, 4.3), v3(x1, top(x1), 4.3), v3(x0, top(x0), 4.3) }, i % 2 == 0 and COAT.top or COAT.mid, core)
	end
	face(shape, { v3(-4.6, 0, 4.24), v3(4.6, 0, 4.24), v3(4.6, 7, 4.24), v3(2.6, 11.2, 4.24), v3(0, 12.1, 4.24), v3(-2.6, 11.2, 4.24), v3(-4.6, 7, 4.24) }, SLATE.black, core)
	line(s.glow, v3(0, 0.2, 4.4), v3(0, 11.6, 4.4), 0.24, grey(0.8), core, 0.02)
	for _, y in ipairs({ 1.6, 9.2 }) do
		for _, side in ipairs({ -1, 1 }) do
			local reach = y > 7 and 3.7 or 4.4
			line(shape, v3(side * 0.3, y, 4.4), v3(side * reach, y, 4.4), 0.62, GOLD.mid, core, 0.02)
			line(shape, v3(side * 0.3, y + 0.16, 4.4), v3(side * reach, y + 0.16, 4.4), 0.24, GOLD.light, core, 0.04)
		end
	end
	shape:at(CFrame.new(0, 5.4, 4.5), function()
		shape:plate(circle(2.5, 20), { thick = 0.5, bevel = 0.14, trim = 0.34, face = SLATE.black, edge = GOLD.light, border = GOLD.top, oneSided = true })
	end)
	relief(shape, CFrame.new(0, 5.4, 4.72), 8, 2.2, 1.3, 0.62, 0.4, GOLD)
	s.glow:at(CFrame.new(0, 5.4, 5.2), function(glow)
		Quarry.sheet(glow, star(4, 0.95, 0.95, 0.3), 0, grey(0.85))
	end)
	-- shallow steps: they are not solid
	for i = 0, 1 do
		block(shape, Quarry.rectangle(13 - i * 1.8, 3 - i * 1.1, 0, 5.7 - i * 0.5), -0.2, 0.16 + i * 0.14, { tones = STONE, bevel = 0.12 })
	end

	-- gallery and swooping roof over the arch
	block(shape, Quarry.rectangle(18.4, 9.6), 14.8, 16, { tones = STONE, bevel = 0.4, bottom = true })
	for i = -4, 4 do
		block(shape, Quarry.rectangle(0.9, 1.1, i * 1.7, 4.2), 13.6, 14.9, { tones = STONE, bevel = 0.16, foot = 0.6, bottom = true })
	end
	local upper = Trowel.wall(s, { y0 = 15.9, y1 = 19.4, w0 = 15, d0 = 7.6, w1 = 15.6, d1 = 8, tones = IVORY, timber = false })
	warm(s, function(w)
		for _, x in ipairs({ -5.4, -3.2, 3.2, 5.4 }) do
			Trowel.window(w, upper("front", x, 16.4), 1.4, 2.2, { wide = 0.28, bars = false, sill = false })
		end
	end)
	Trowel.roof(s, { y = 19.4, height = 5, w = 15.6, d = 8, ridge = 11, along = "x", over = 1.9, lift = 1.3, curve = 1.5, rows = 4, tile = 1.8, hip = 0.6, seed = 33 })
	for _, x in ipairs({ -5.8, 5.8 }) do
		Trowel.finial(shape, CFrame.new(x, 24.2, 0) * CFrame.Angles(0, 0, x > 0 and -0.3 or 0.3), 2.2)
	end
	-- crest: crystal star on a shield before the eaves
	shape:at(CFrame.new(0, 18.4, 5.3), function()
		shape:plate({ v2(-2.6, 2.4), v2(0, 3.4), v2(2.6, 2.4), v2(2.4, -0.6), v2(0, -3.2), v2(-2.4, -0.6) }, { thick = 1, bevel = 0.22, trim = 0.3, face = SLATE.dark, edge = GOLD.light, border = GOLD.top })
	end)
	relief(s.glow, CFrame.new(0, 18.5, 5.8), 4, 2.3, 1.5, 0.5, 0.5, { light = grey(0.95), mid = grey(0.5) })
	Trowel.bricks(shape, wall("front", -6.4, 9), 5, 31)
	Trowel.bricks(shape, wall("front", 6.5, 10.4), 4, 32)
end)

---------------------------------------------------------------- curtain, bridges, falls and banners
-- painted (Neon), so the colours are muted
local WATER, DEEP, FOAM = rgb(74, 134, 154), rgb(52, 106, 138), rgb(158, 186, 190)
-- Point of the falling sheet: `x` -1 to 1 across, `t` 0 to 1 from the spout to the basin.
local function falling(x, t)
	return v3(x * (1.45 + 0.75 * t), 7.6 - 6.4 * t ^ 1.7, 2.6 + 2.1 * math.sqrt(t))
end
-- Pointed streak on the sheet between two heights.
local function streak(shape, x, t0, t1, wide, color, lift)
	local core, out = v3(0, 4, -20), v3(0, 0, lift)
	for k = 0, 3 do
		local a, b = t0 + (t1 - t0) * k / 4, t0 + (t1 - t0) * (k + 1) / 4
		local w0, w1 = wide * sin(k / 4 * math.pi) ^ 0.7, wide * sin((k + 1) / 4 * math.pi) ^ 0.7
		face(shape, { falling(x - w0, a) + out, falling(x + w0 + 0.01, a) + out, falling(x + w1 + 0.01, b) + out, falling(x - w1, b) + out }, color, core)
	end
end
-- Spout in a wall, its fall and the basin below, on the frame of the wall.
local function spring(s)
	local shape = s.stone
	face(shape, { v3(-1.9, 7.4, 2.5), v3(1.9, 7.4, 2.5), v3(1.9, 9.4, 2.4), v3(1, 10.6, 2.35), v3(-1, 10.6, 2.35), v3(-1.9, 9.4, 2.4) }, SLATE.black, v3(0, 8, -9))
	Trowel.arch(shape, CFrame.new(0, 7.3, 2.4), 3.6, 3.4, { thick = 0.9, depth = 2, tones = STONE, key = GOLD, steps = 6 })
	block(shape, Quarry.rectangle(5.8, 2.6, 0, 2.6), 6.2, 7.3, { tones = STONE, bevel = 0.3, foot = 0.8, bottom = true })
	for k = 0, 6 do
		for c = -2, 2 do
			local a, b, x0, x1 = k / 7, (k + 1) / 7, (c - 0.5) / 2.5, (c + 0.5) / 2.5
			face(s.paint, { falling(x0, a), falling(x1, a), falling(x1, b), falling(x0, b) }, (c == -1 or c == 2) and DEEP or WATER, v3(0, 4, -20))
		end
	end
	for _, c in ipairs({ { -0.92, 0, 0.98, 0.09 }, { 0.92, 0, 0.96, 0.09 }, { -0.5, 0.06, 0.8, 0.09 }, { 0.12, 0, 0.62, 0.07 }, { 0.42, 0.3, 1, 0.1 }, { -0.16, 0.5, 1, 0.08 } }) do
		streak(s.paint, c[1], c[2], c[3], c[4], FOAM, 0.05)
	end
	band(shape, -0.1, 1.5, 3.4, 3.7, { sides = 10, z = 4.6, tones = STONE, lip = 0.3 })
	Quarry.crystal(s, CFrame.new(-3.6, -0.2, 5.4) * CFrame.Angles(0.1, 0, 0.35), 4.4, 1.7, { sides = 5 })
	Quarry.crystal(s, CFrame.new(3.8, -0.2, 5) * CFrame.Angles(0.1, 0, -0.4), 3.2, 1.4, { sides = 5 })
	local water, foam = Trowel.ring(10, 3.2, 1.2, 0, 4.6), {}
	for i = 0, 11 do
		local a, reach = i / 12 * TAU, i % 2 == 0 and 2.3 or 1.6
		foam[i + 1] = v3(sin(a) * reach, 1.26, 5.6 + cos(a) * reach * 0.8)
	end
	face(s.paint, water, WATER, Vector3.zero)
	for i = 1, 12 do
		face(s.paint, { v3(0, 1.26, 5.6), foam[i], foam[i % 12 + 1] }, FOAM, Vector3.zero)
	end
end

-- Frame in the middle of a wall of the plan, its front to the city.
local function wallFrame(wall)
	local along = (wall.To - wall.From).Unit
	local out = v3(-along.Z, 0, along.X)
	out = out.Z < 0 and -out or out
	return CFrame.fromMatrix((wall.From + wall.To) / 2, Vector3.yAxis:Cross(out), Vector3.yAxis, out)
end

local function curtain(s, item, seed)
	local long, height, wet = (item.To - item.From).Magnitude, item.Height, item.Spring
	place(s, wallFrame(item), function()
		local shape = s.stone
		local wall = Trowel.wall(s, { y0 = -0.2, y1 = height - 0.6, w0 = long + 1, d0 = 5.4, w1 = long + 1, d1 = 3.6, tones = IVORY, timber = false, shadow = 0.86 })
		block(shape, Quarry.rectangle(long + 1, 6.4), -0.2, 1.5, { tones = STONE, bevel = 0.36, foot = 1.02 })
		block(shape, Quarry.rectangle(long + 1, 5), height - 0.9, height + 0.2, { tones = STONE, bevel = 0.3, bottom = true })
		local teeth = math.floor(long / 2.3)
		for i = 1, teeth do
			local x = (i - 0.5) / teeth * long - long / 2
			block(shape, Quarry.rectangle(1.35, 1.2, x, 1.7), height, height + (i % 2 == 0 and 1.7 or 1.4), { tones = IVORY, bevel = 0.28 })
		end
		local count = math.floor(long / 6)
		for i = 0, count do -- buttresses with slate caps
			local x = (i / count - 0.5) * (long - 2)
			if wet and i > 0 and i < count then
				continue
			end
			block(shape, Quarry.rectangle(1.9, 2, x, 2.2), -0.2, height * 0.7, { tones = IVORY, bevel = 0.2, foot = 1.35 })
			block(shape, Quarry.rectangle(2.3, 2.4, x, 2.2), height * 0.7, height * 0.7 + 1.5, { tones = SLATE, bevel = 0.7, bottom = true })
			if i > 0 and not wet then
				local middle = x - (long - 2) / count / 2
				warm(s, function(w)
					Trowel.window(w, wall("front", middle, height * 0.42), 1.5, 3.4, { wide = 0.42 })
				end)
				Trowel.bricks(shape, wall("front", middle + 0.4, 2.2), 4, seed + i)
			end
		end
		if wet then
			spring(s)
			Trowel.bricks(shape, wall("front", -4, 6), 5, seed)
			Trowel.bricks(shape, wall("front", 4.2, 3), 5, seed + 1)
		end
	end)
end

local function bridge(s, from, to, spans)
	local shape, flat = s.stone, v3(to.X - from.X, 0, to.Z - from.Z)
	local out = Vector3.yAxis:Cross(flat.Unit)
	out = out.Z < 0 and -out or out
	local side = Vector3.yAxis:Cross(out)
	for i = 1, spans do
		local a, b = from:Lerp(to, (i - 1) / spans), from:Lerp(to, i / spans)
		local wide = (b - a).Magnitude - 1.5
		Trowel.arch(shape, CFrame.fromMatrix((a + b) / 2 - v3(0, 5.6, 0), side, Vector3.yAxis, out), wide, 4.8, { thick = 0.75, depth = 2.4, tones = IVORY, steps = 6, key = GOLD })
		if i < spans then
			beam(shape, b - v3(0, 11, 0), b - v3(0, 0.6, 0), 1.1, 1.9, STONE)
		end
	end
	beam(shape, from, to, 1.3, 1.3, STONE)
	for _, z in ipairs({ 1.1, -1.1 }) do
		beam(shape, from + out * z + v3(0, 1, 0), to + out * z + v3(0, 1, 0), 0.7, 0.7, IVORY, { flat = true })
	end
end

-- Leaves that hang over an edge, with a few blossoms; the frame looks out of the wall.
local function ivy(shape, frame, width, drop, seed)
	local dice, green, pink = Random.new(seed), Trowel.Leaf.Jade, Trowel.Leaf.Blossom
	for i = 1, 46 do
		local t = dice:NextNumber() ^ 1.4
		local x = dice:NextNumber(-0.5, 0.5) * width * (1 - t * 0.6) + sin(seed + t * 5) * 0.5
		local tones, size = i % 7 == 0 and pink or green, dice:NextNumber(0.55, 0.95)
		local leaf = frame * CFrame.new(x, 0.4 - t * drop, (1 - t) * 0.5 + dice:NextNumber(0, 0.3)) * CFrame.Angles(-0.45, 0, dice:NextNumber(-0.7, 0.7))
		local core = leaf * v3(0, 0, -9)
		local tip, back = leaf * v3(0, -size, 0.1), leaf * v3(0, size * 0.6, 0)
		face(shape, { back, leaf * v3(-size * 0.62, 0, -0.1), tip }, t < 0.35 and tones.light or tones.top, core)
		face(shape, { back, leaf * v3(size * 0.62, 0, -0.1), tip }, t < 0.35 and tones.top or tones.mid, core)
	end
end

-- Drops that slide down the sheet; they are moved along it by Citadel.step.
Quarry.define("citDrops", function(s)
	for i, x in ipairs({ -0.7, -0.3, 0.05, 0.3, 0.66 }) do
		local t = (i * 0.37) % 0.3
		streak(s.paint, x, t, t + 0.32, 0.06, FOAM, 0.12)
	end
end)

local function banner(s, item)
	place(s, Plan.frame(item), function()
		local shape = s.stone
		band(shape, -0.1, 0.9, 1.3, 1, { sides = 8, tones = STONE })
		tower(shape, { { 0.8, 0.34 }, { 12, 0.26 } }, { sides = 6, tones = GOLD })
		beam(shape, v3(-1.9, 11.2, 0.3), v3(1.9, 11.2, 0.3), 0.36, 0.36, GOLD)
		Trowel.finial(shape, CFrame.new(0, 11.8, 0), 2)
		Trowel.cloth(shape, CFrame.new(0, 11, 0.55), 3.2, 7.6, { tones = dyed(Trowel.Coats[item.Coat]), trim = shape, folds = 3, tail = "fork" })
		relief(shape, CFrame.new(0, 7.9, 1), 4, 1.25, 1.25, 0.4, 0.2, GOLD)
	end)
end

Quarry.define("citCurtain", function(s)
	local plan = Plan.Citadel
	for i, wall in ipairs(plan.Walls) do
		curtain(s, wall, i * 10)
	end
	for _, item in ipairs(plan.Banners) do
		banner(s, item)
	end
	-- from the chamber of the slim tower and the battlement of the other to the keep
	local keep = plan.Keep.At
	bridge(s, plan.Towers[3].At + v3(4, 28, -2), keep + v3(-13, 28.6, 7), 2)
	bridge(s, plan.Towers[4].At + v3(-4, 23.4, -3), keep + v3(13, 24, 7), 1)
	-- ivy over the battlement, clear of the windows
	for i, c in ipairs({ { -15.4, 15.6, 3.4, 9 }, { -21, 15.4, 2.6, 6 }, { -27.4, 15.4, 3, 8 }, { 16, 15.4, 2.6, 6 }, { 21, 15.6, 3.2, 9 }, { 28, 15.4, 3, 7 } }) do
		ivy(s.stone, CFrame.new(c[1], c[2], -89.35 - (math.abs(c[1]) - 12) / 18), c[3], c[4], i)
	end
end)

---------------------------------------------------------------- gates to the dungeons
-- Both keep the opening of WorldKit.portal (9.6 wide, 15 high) and hide its solid posts.
local WIDE, HIGH = 9.4, 15

-- Bands of light behind the turning discs, seen from both sides.
local function veil(s)
	for _, turn in ipairs({ 0, math.pi }) do
		s.glow:at(CFrame.Angles(0, turn, 0), function(shape)
			for i, layer in ipairs({ { 1, 0.3 }, { 0.84, 0.17 }, { 0.62, 0.09 } }) do
				Quarry.sheet(shape, Trowel.arched(WIDE * layer[1], HIGH * (0.5 + layer[1] / 2), 10), -0.1 + i * 0.03, grey(layer[2]))
			end
		end)
	end
end

local function steps(shape, tones)
	for i = 0, 1 do
		block(shape, Quarry.rectangle(17 - i * 2.4, 8.6 - i * 2.2), -0.2, 0.14 + i * 0.12, { tones = tones, bevel = 0.12 })
	end
end

-- "Cofre de Cristal": the lock of a vault, broken open by its crystals.
Quarry.define("citVaultGate", function(s)
	local shape = s.stone
	steps(shape, STONE)
	local pale = table.clone(IVORY)
	pale.mid = STONE.top -- the stones of the arch take turns
	Trowel.arch(shape, CFrame.new(), WIDE, HIGH, { thick = 3, depth = 3.8, tones = pale, steps = 9 })
	Trowel.arch(shape, CFrame.new(), WIDE - 0.1, HIGH, { thick = 0.6, depth = 4.5, tones = GOLD, steps = 9 })
	veil(s)
	for _, side in ipairs({ -1, 1 }) do
		block(shape, Quarry.rectangle(5, 5.4, side * 6.6, 0), -0.1, 2, { tones = STONE, bevel = 0.4, foot = 1.05 })
		block(shape, Quarry.rectangle(4.3, 4.7, side * 6.5, 0), 1.9, 2.8, { tones = GOLD, bevel = 0.24 })
		block(shape, Quarry.rectangle(4.4, 4.8, side * 6.5, 0), 9, 10.2, { tones = SLATE, bevel = 0.3, bottom = true })
		line(s.glow, v3(side * 6.4, 3.4, 1.9), v3(side * 6.4, 8.6, 1.9), 0.5, grey(0.55), v3(side * 6.4, 6, 0), 0.05)
		line(s.shine, v3(side * 6.4, 4, 1.9), v3(side * 6.4, 8, 1.9), 0.12, WHITE, v3(side * 6.4, 6, 0), 0.08)
	end
	-- teeth of the lock around the arch
	for i, a in ipairs({ -1.5, -1.06, -0.62, 0.62, 1.06, 1.5 }) do
		shape:at(CFrame.new(sin(a) * 8.7, 9.7 + cos(a) * 8.9, 0) * CFrame.Angles(0, 0, -a), function()
			shape:plate({ v2(-1.5, -1.2), v2(1.5, -1.2), v2(1.05, 1), v2(-1.05, 1) }, { thick = 3, bevel = 0.26, face = i % 2 == 0 and GOLD.top or SLATE.mid, edge = i % 2 == 0 and GOLD.light or SLATE.light })
		end)
	end
	-- keyhole on the crown
	shape:at(CFrame.new(0, 15.7, 2), function()
		shape:plate(circle(1.75, 8, math.pi / 8), { thick = 1.2, bevel = 0.22, trim = 0.26, face = SLATE.black, edge = GOLD.light, border = GOLD.top })
	end)
	for i, scale in ipairs({ 1, 0.6 }) do
		s.glow:at(CFrame.new(0, 15.7, 2.66 + i * 0.05), function(glow)
			Quarry.disc(glow, 0, 0.35, 0, 0.62 * scale, 0.62 * scale, grey(i == 1 and 0.7 or 1), 10)
			Quarry.sheet(glow, { v2(-0.24 * scale, 0.2), v2(0.24 * scale, 0.2), v2(0.5 * scale, -1.1 * scale), v2(-0.5 * scale, -1.1 * scale) }, 0, grey(i == 1 and 0.7 or 1))
		end)
	end
	for _, c in ipairs({
		-- x, y, z, lean, height, width
		{ -9.6, -0.3, 0.4, 0.2, 12.5, 3.6 }, { -11.6, -0.3, 1.4, 0.42, 7.4, 2.5 }, { -9, -0.3, 3, 0.16, 5, 1.9 }, { -8.4, 11, -1, 0.5, 11, 3 }, { -6.4, 14.4, -1.6, 0.3, 8, 2.2 },
		{ 9.8, -0.3, 0.2, -0.24, 9.6, 3.2 }, { 10.8, -0.3, 1.6, -0.3, 5.4, 2.1 }, { 8.8, -0.3, 3, -0.12, 4.2, 1.7 }, { 8.2, 11.6, -1, -0.42, 12, 3.2 }, { 5.8, 14.8, -1.8, -0.2, 6.4, 1.9 },
	}) do
		Quarry.crystal(s, CFrame.new(c[1], c[2], c[3]) * CFrame.Angles(0.06, 0, c[4]), c[5], c[6], { sides = 5, turn = c[1] })
	end
end)

-- "Catacumbas Estelares": a crescent moon that carries the gate between its horns.
Quarry.define("citStarGate", function(s)
	local shape = s.stone
	steps(shape, NIGHT)
	Trowel.arch(shape, CFrame.new(), WIDE, HIGH, { thick = 2.8, depth = 3.8, tones = NIGHT, steps = 9 })
	Trowel.arch(shape, CFrame.new(), WIDE - 0.1, HIGH, { thick = 0.55, depth = 4.5, tones = GOLD, steps = 9 })
	veil(s)
	-- the moon
	local moon = {}
	for i = 0, 20 do
		local a = rad(-148 + 296 * i / 20)
		moon[i + 1] = v2(-sin(a) * 12.4, 10.6 - cos(a) * 12.4)
	end
	for i = 19, 1, -1 do
		local a = rad(-140 + 280 * i / 20)
		moon[#moon + 1] = v2(-sin(a) * 9.7, 12.4 - cos(a) * 9.7)
	end
	shape:at(CFrame.new(0, 0, -1.5), function()
		shape:plate(moon, { thick = 1.5, bevel = 0.3, trim = 0.3, face = NIGHT.light, edge = GOLD.light, border = GOLD.top })
	end)
	for _, side in ipairs({ -1, 1 }) do
		block(shape, Quarry.rectangle(4.8, 5.2, side * 6.5, 0), -0.1, 1.8, { tones = NIGHT, bevel = 0.4, foot = 1.06 })
		block(shape, Quarry.rectangle(4.2, 4.6, side * 6.4, 0), 1.7, 2.5, { tones = GOLD, bevel = 0.24 })
		block(shape, Quarry.rectangle(4.2, 4.6, side * 6.4, 0), 9.2, 10.2, { tones = GOLD, bevel = 0.3, bottom = true })
		-- stars let into the posts
		for i, y in ipairs({ 4.4, 7 }) do
			relief(s.glow, CFrame.new(side * 6.3, y, 1.95), 4, 1.2 - i * 0.2, 0.7, 0.24, 0.25, { light = grey(0.95), mid = grey(0.5) })
		end
		-- lanterns at the horns
		Trowel.lamp(s, CFrame.new(side * 10.6, 9.4, 1.2), 1.5, { hang = 2 })
		beam(shape, v3(side * 9.4, 13.6, -0.9), v3(side * 10.6, 14.2, 1.2), 0.5, 0.3, GOLD)
		for _, c in ipairs({ { 9.4, 1.6, 5.4, 1.9, 0.2 }, { 10.9, 0.6, 3.6, 1.5, 0.45 } }) do
			Quarry.crystal(s, CFrame.new(side * c[1], -0.3, c[2]) * CFrame.Angles(0.1, 0, -side * c[5]), c[3], c[4], { sides = 5 })
		end
	end
	-- star of the crown and small ones along the arch
	relief(shape, CFrame.new(0, 15.5, 2.1), 8, 2.3, 1.5, 0.8, 0.5, GOLD)
	relief(s.glow, CFrame.new(0, 15.5, 2.5), 4, 1.5, 1.5, 0.42, 0.45, { light = grey(1), mid = grey(0.55) })
	for _, a in ipairs({ -1.2, -0.75, 0.75, 1.2 }) do
		relief(shape, CFrame.new(sin(a) * 6.1, 10.2 + cos(a) * 6.1, 1.95), 4, 0.9, 0.9, 0.26, 0.2, GOLD)
	end
end)

-- Whirl of five hard arms, radius 7.2; the frame of the gate cuts its rim.
Quarry.define("citWhirl", function(s)
	for _, turn in ipairs({ 0, math.pi }) do
		s.glow:at(CFrame.Angles(0, turn, 0), function(shape)
			local core = v3(0, 0, -20)
			for arm = 0, 4 do
				for _, layer in ipairs({ { 0, 0.62, 0.36, 0.1 }, { 0.1, 0.34, 0.62, 0.13 }, { 0.17, 0.12, 0.96, 0.16 } }) do
					local before
					for k = 0, 9 do
						local t = k / 9
						local r = 7.2 * (1 - t) ^ 1.15 + 0.3
						local a = arm / 5 * TAU + layer[1] + t * 3.4
						local wide = layer[2] * sin(math.min(t * 1.25 + 0.2, 1) * math.pi * 0.5) * (1 - t * 0.35)
						local row = { v3(sin(a) * r, cos(a) * r, layer[4]), v3(sin(a + wide) * r, cos(a + wide) * r, layer[4]) }
						if before then
							face(shape, { before[1], before[2], row[2], row[1] }, grey(layer[3]), core)
						end
						before = row
					end
				end
			end
			Quarry.disc(shape, 0, 0, 0.18, 1.15, 1.15, grey(0.8), 10)
		end)
		s.shine:at(CFrame.Angles(0, turn, 0), function(shape)
			Quarry.sheet(shape, star(4, 1.9, 1.1, 0.42), 0.24, WHITE)
		end)
	end
end)

-- Stars and dashes that circle in front of the whirl, radius 6.6.
Quarry.define("citSpark", function(s)
	for _, turn in ipairs({ 0, math.pi }) do
		s.glow:at(CFrame.Angles(0, turn, 0), function(shape)
			for i = 0, 8 do
				local a, r = i * 2.4, 2.6 + (i * 1.7) % 4
				local size = 0.34 + (i % 3) * 0.17
				shape:at(CFrame.new(sin(a) * r, cos(a) * r, 0.3) * CFrame.Angles(0, 0, a), function()
					Quarry.sheet(shape, star(4, size, size, size * 0.24), 0, WHITE)
				end)
			end
			local core = v3(0, 0, -20)
			for i = 0, 5 do
				local r, a = 3.4 + i % 3 * 1.3, i * 1.9
				for k = 0, 2 do
					local b, c = a + k * 0.16, a + (k + 1) * 0.16
					local w0, w1 = 0.07 * (3 - k), 0.07 * (2 - k)
					face(shape, { v3(sin(b) * (r - w0), cos(b) * (r - w0), 0.27), v3(sin(b) * (r + w0), cos(b) * (r + w0), 0.27), v3(sin(c) * (r + w1 + 0.01), cos(c) * (r + w1 + 0.01), 0.27), v3(sin(c) * (r - w1), cos(c) * (r - w1), 0.27) }, grey(0.8), core)
				end
			end
		end)
	end
end)

---------------------------------------------------------------- placing
local GATES = {
	{ Drawing = "citVaultGate", Glow = Trowel.Cyan, Turn = 0.5 },
	{ Drawing = "citStarGate", Glow = Trowel.Violet, Turn = -0.42 },
}
local TOWER = { Stout = { "citStout", 40 }, Slim = { "citSlim", 54 } }

-- the air pales what stands farther away
local function coat(name, amount)
	return Trowel.Coats[name]:Lerp(rgb(176, 214, 255), amount)
end

local still = {
	{ "citGate", Plan.frame(Plan.Citadel.Gate), { coat = coat(Plan.Citadel.Gate.Coat, 0.06), glow = Trowel.Cyan } },
	{ "citCurtain", CFrame.identity, { glow = Trowel.Cyan } },
	{ "citKeep", Plan.frame(Plan.Citadel.Keep), { coat = coat(Plan.Citadel.Keep.Coat, 0.2), glow = Trowel.Cyan } },
}
for i, gate in ipairs(GATES) do
	table.insert(still, { gate.Drawing, CFrame.new(DungeonData[i].PortalPosition), { glow = gate.Glow } })
end
Quarry.join("citStill", still)

local drops = {}

function Citadel.build(set, base, plan)
	local citadel = plan.Citadel
	if not set:add("citStill", base, { shadow = true }) then
		return false
	end
	for i, gate in ipairs(GATES) do
		local at = base * CFrame.new(DungeonData[i].PortalPosition)
		local middle = at * CFrame.new(0, 7.4, 0)
		set:add("citWhirl", middle, { glow = gate.Glow, spin = gate.Turn })
		set:add("citSpark", middle, { glow = gate.Glow:Lerp(WHITE, 0.45), spin = gate.Turn * 0.45 })
		set:light((at * CFrame.new(0, 7, 5)).Position, gate.Glow, nil, 22, 1.1)
		set:sparks(at * CFrame.new(0, 0.6, 2), v3(9, 0.4, 3), gate.Glow:Lerp(WHITE, 0.3), nil, 6)
	end

	drops = {}
	for _, wall in ipairs(citadel.Walls) do
		if wall.Spring then
			local frame = base * wallFrame(wall)
			local parts = set:add("citDrops", frame)
			if parts then
				table.insert(drops, { part = parts.paint, frame = frame })
			end
		end
	end
	set:add("citHalo", base * plan.frame(citadel.Keep) * CFrame.new(0.4, 43.6, -4), { scale = 1.24, glow = Trowel.Cyan, spin = -0.07 })
	for _, item in ipairs(citadel.Towers) do
		local style = TOWER[item.Style]
		set:add(style[1], base * plan.frame(item), { scale = item.Height / style[2], coat = coat(item.Coat, item.At.Z < -100 and 0.18 or 0.08), glow = Trowel.Cyan, shadow = true })
	end
	return true
end

-- the drops fall, fade out and start again
function Citadel.step(_, time)
	for i, item in ipairs(drops) do
		local t = (time * 0.9 + i * 0.4) % 1
		item.part.CFrame = item.frame * CFrame.new(0, 0.4 - 3.4 * t * t, 0.5 * t) * item.part.PivotOffset:Inverse()
		item.part.Transparency = math.clamp(math.abs(t - 0.45) * 5 - 1.4, 0, 1)
	end
end

return Citadel
