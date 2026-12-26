--!optimize 2
-- Fountain, stage, lamps and garlands; Prizes has the wheel and the capsules. The portals
-- are drawn by Citadel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local Quarry = require(script.Parent.Parent:WaitForChild("Quarry"))
local Trowel = require(script.Parent:WaitForChild("Trowel"))
local Chisel = require(script.Parent:WaitForChild("Chisel"))
local Prizes = require(script.Parent:WaitForChild("Prizes"))
local Plan = require(Modules:WaitForChild("CityPlan"))

local Plaza = {}

local v3, v2, rgb = Vector3.new, Vector2.new, Color3.fromRGB
local sin, cos, rad = math.sin, math.cos, math.rad
local face, line, block, grey = Quarry.face, Quarry.line, Quarry.block, Quarry.grey
local facet, beam, arcslab = Trowel.facet, Trowel.beam, Trowel.arcslab
local turned, hoop, polar = Chisel.turned, Chisel.hoop, Plan.polar
local STONE, SLATE, GOLD, WOOD, IRON = Trowel.Stone, Trowel.Slate, Chisel.Gold, Trowel.Wood, Trowel.Iron
local WHITE = Color3.new(1, 1, 1)
local TAU = math.pi * 2
local BELOW = v3(0, -1000, 0)
local PLAN = Plan.Plaza
local ROSE = rgb(255, 132, 190)

local MOON = Trowel.tones(rgb(255, 252, 240), rgb(246, 236, 232), rgb(226, 214, 230), rgb(172, 158, 206), rgb(112, 100, 160))
local HEART = Trowel.tones(rgb(244, 180, 210), rgb(220, 108, 166), rgb(190, 64, 142), rgb(138, 44, 138), rgb(88, 34, 122))

-- Frame on a circle, +Z outwards.
local function outward(degrees, radius, y)
	return CFrame.new(polar(degrees, radius, y)) * CFrame.Angles(0, rad(90 - degrees), 0)
end

-- Flat ring of `n` corners whose radius swings by `wave`, fanned from the middle.
local function pool(shape, radius, wave, lobes, y, color, n)
	n = n or 40
	for i = 0, n - 1 do
		local list = { v3(0, y, 0) }
		for k = i, i + 1 do
			local a = k / n * TAU
			list[#list + 1] = v3(cos(a), 0, sin(a)) * (radius + sin(a * lobes) * wave) + v3(0, y, 0)
		end
		face(shape, list, color, BELOW)
	end
end

---------------------------------------------------------------- fountain
local WATER = { rgb(58, 128, 172), rgb(78, 168, 198), rgb(134, 210, 222), rgb(232, 248, 246) }

Quarry.define("plazaFountain", function(s)
	local shape = s.stone
	for i = 0, 7 do
		-- eight curved walls that swell in the middle, with a chipped coping
		for _, row in ipairs({ { 7.75, 8, 6.6, -0.1, 1.2, STONE, 0.12 }, { 8, 8.35, 6.35, 1.1, 1.62, STONE, 0.2 } }) do
			local list = {}
			for k = 0, 4 do
				local p = polar(i * 45 + 6 + 33 * k / 4, row[1] + (row[2] - row[1]) * sin(k / 4 * math.pi))
				table.insert(list, v2(p.X, p.Z))
			end
			for k = 4, 0, -2 do
				local p = polar(i * 45 + 6 + 33 * k / 4, row[3])
				table.insert(list, v2(p.X, p.Z))
			end
			block(shape, list, row[4], row[5], { tones = row[6], bevel = row[7], bottom = row[4] > 0 })
		end
		local wall = outward(i * 45 + 22.5, 8.02, 0.62)
		Chisel.gem(shape, wall, 0.56, 0.12, { GOLD.light, GOLD.top, GOLD.dark, GOLD.top })
		Chisel.gem(s.glow, wall * CFrame.new(0, 0, 0.1), 0.32, 0.12, { WHITE, grey(0.7), grey(0.3), grey(0.95) })
		-- pier between two walls, with a crystal or a gold bud
		Chisel.within(s, outward(i * 45, 7.45), function()
			block(shape, Quarry.rectangle(2, 2.3), -0.1, 1.7, { tones = STONE, bevel = 0.16, foot = 1.08 })
			block(shape, Quarry.rectangle(2.3, 2.6), 1.62, 2.1, { tones = i % 2 == 0 and GOLD or STONE, bevel = 0.2, bottom = true })
			if i % 2 == 0 then
				Quarry.crystal(s, CFrame.new(0, 2, 0), 2.7, 1.15, { turn = i })
				Quarry.crystal(s, CFrame.new(0.55, 1.95, 0.2) * CFrame.Angles(0, 0, -0.4), 1.5, 0.65, { sides = 5 })
			else
				turned(shape, { { 2.05, 0.5 }, { 2.4, 0.3 }, { 2.9, 0.62 }, { 3.3, 0.5 }, { 4, 0.02 } }, { sides = 6, tones = GOLD })
			end
		end)
	end
	-- water in hard bands
	pool(shape, 6.7, 0, 1, 1.3, WATER[1], 24)
	pool(shape, 5.9, 0.22, 9, 1.315, WATER[2])
	pool(shape, 4.3, 0.2, 7, 1.33, WATER[3])
	pool(shape, 3.7, 0.2, 7, 1.345, WATER[2])

	-- stem: a lotus that carries the upper bowl
	turned(shape, { { 0.8, 3.1, flute = 0.08 }, { 1.9, 2.1, flute = 0.1 }, { 3.2, 1.3, flute = 0.08 }, { 4.3, 1.2, tones = GOLD }, { 4.5, 1.6, tones = GOLD }, { 4.8, 1.6 } }, { sides = 16, tones = STONE })
	for ringIndex, row in ipairs({ { 1.9, 1.1, 3.1, 2.5, 3.6, 4, 2.1, 0.5 }, { 1.4, 1.6, 2.3, 3.4, 2.2, 5, 1.7, 0 } }) do
		for i = 0, 7 do
			local a = (i + row[8]) * 45
			Chisel.leaf(shape, polar(a, row[1], row[2]), polar(a, row[3], row[4]), polar(a, row[5], row[6]), row[7], polar(a, 1, 0.4), ringIndex == 1 and STONE or SLATE)
		end
	end
	turned(shape, { { 4.7, 1.5 }, { 5.3, 3.1, flute = 0.02 }, { 6.1, 4.2, flute = 0.035 }, { 6.35, 4.4, tones = GOLD }, { 6.7, 4.65, tones = GOLD }, { 6.9, 4.45, tones = GOLD, core = -50 }, { 6.75, 4, core = -50 }, { 6.5, 3.8 } }, { sides = 16, tones = STONE })
	pool(shape, 4, 0, 1, 6.62, WATER[2], 16)
	pool(shape, 2.9, 0.16, 6, 6.64, WATER[3], 30)
	-- gold claws around the light of the heart
	for i = 0, 5 do
		local a = i * 60 + 30
		Chisel.horn(shape, { polar(a, 1.6, 6.4), polar(a, 2.8, 6.9), polar(a, 3.5, 7.7), polar(a, 3.5, 8.7), polar(a, 3, 9.5) }, { 0.42, 0.4, 0.32, 0.2, 0.02 }, GOLD, { sides = 5 })
	end
	Quarry.crystal(s, CFrame.new(0, 6.5, 0), 1.3, 1.2, { sides = 6 })
end)

-- Water that spirals down from the bowl and the loose crystals about the heart; it turns, so
-- the ribbons seem to run.
Quarry.define("plazaFalls", function(s)
	local shape = s.paint
	local cuts, tones = { -1, -0.62, -0.2, 0.2, 0.55, 1 }, { rgb(74, 150, 186), rgb(200, 226, 232), rgb(118, 184, 206), rgb(60, 132, 176), rgb(164, 210, 222) }
	for j = 0, 7 do
		local rows = {}
		for i = 0, 6 do
			local t = i / 6
			local row = {}
			for c, cut in ipairs(cuts) do
				row[c] = polar(j * 45 + 48 * t + cut * (15 - 5 * t), 4.62 + 0.75 * t ^ 0.6, 6.86 - 5.5 * t ^ 1.7)
			end
			rows[i] = row
		end
		for i = 1, 6 do
			for c = 1, #cuts - 1 do
				local list = { rows[i - 1][c], rows[i - 1][c + 1], rows[i][c + 1], rows[i][c] }
				local core = v3(0, list[1].Y, 0)
				face(shape, list, tones[c], core)
				face(shape, list, WATER[1], core, true)
			end
		end
		-- foam where it lands
		for k = 0, 2 do
			local at = polar(j * 45 + 40 + k * 8, 5.45 + (k % 2) * 0.3, 1.36 + k * 0.004)
			local size = k == 1 and 0.95 or 0.65
			for n = 0, 5 do
				local a, b = n / 6 * TAU, (n + 1) / 6 * TAU
				face(shape, { at + v3(0, 0.3 * size, 0), at + v3(cos(a), 0, sin(a)) * size, at + v3(cos(b), 0, sin(b)) * size }, n % 2 == 0 and WATER[4] or rgb(196, 230, 236), at - v3(0, 1, 0))
			end
		end
		for n = 0, 3 do -- a ripple runs ahead of it
			local a = j * 45 + 58 + n * 6
			local w0, w1 = 0.2 * sin(n / 4 * math.pi), 0.2 * sin((n + 1) / 4 * math.pi)
			face(shape, { polar(a, 6.1 - w0, 1.34), polar(a + 6, 6.1 - w1, 1.34), polar(a + 6, 6.1 + w1, 1.34), polar(a, 6.1 + w0, 1.34) }, WATER[4], BELOW)
		end
	end
	for i = 0, 6 do
		local long = 1.2 + (i * 5 % 3) * 0.45
		local frame = outward(i / 7 * 360, 4.6 + (i % 3) * 0.4, 9.4 + sin(i * 2.4) * 1.3) * CFrame.Angles(0.2, 0, 0.35)
		Quarry.crystal(s, frame * CFrame.new(0, -long * 0.3, 0), long, long * 0.36, { sides = 5, point = 0.5 })
	end
end)

-- Faceted heart, 7.4 wide; the origin is its middle.
Quarry.define("plazaHeart", function(s)
	local half = { v2(0, 1.7), v2(0.8, 2.75), v2(2, 3.1), v2(3.1, 2.6), v2(3.7, 1.4), v2(3.4, -0.1), v2(2.4, -1.7), v2(1.2, -3), v2(0, -4) }
	local rim = Quarry.mirror(half)
	local core = Vector3.zero
	for _, side in ipairs({ 1, -1 }) do
		local table_, belly = {}, {}
		for i, p in ipairs(rim) do
			belly[i] = v3(p.X * 0.86, p.Y * 0.86, side * 0.95)
			table_[i] = v3(p.X * 0.5, p.Y * 0.5 + 0.15, side * 1.7)
		end
		local peak = v3(0, 0.1, side * 1.9)
		for i, p in ipairs(rim) do
			local j = i % #rim + 1
			local a, b = v3(p.X, p.Y, 0), v3(rim[j].X, rim[j].Y, 0)
			local own = i % 3 == 0 and HEART.light or i % 3 == 1 and HEART.dark or HEART.mid
			local function tone(x, y, z, much)
				return Quarry.shade(x, y, z, core, HEART):Lerp(own, much)
			end
			face(s.paint, { a, b, belly[j], belly[i] }, tone(a, b, belly[j], 0.12), core)
			face(s.paint, { belly[i], belly[j], table_[j] }, tone(belly[i], belly[j], table_[j], 0.3), core)
			face(s.paint, { belly[i], table_[j], table_[i] }, tone(belly[i], table_[j], table_[i], 0.16), core)
			face(s.paint, { table_[i], table_[j], peak }, tone(table_[i], table_[j], peak, 0.36), core)
			if i % 2 == 1 then
				line(s.shine, belly[i], table_[i], 0.09, WHITE, core, 0.03)
			end
			if p.X < 0 and p.Y > 0 then
				line(s.shine, belly[i], belly[j], 0.13, WHITE, core, 0.03)
			end
		end
	end
	-- a gold crescent holds it from below, with four buds
	hoop(s.stone, CFrame.new(0, -0.6, 0), { { 4.75, -0.2 }, { 4.75, 0.2 }, { 5.15, 0 } }, { from = 200, to = 340, count = 16, reach = function(degrees)
		return -0.5 * math.abs(degrees - 270) / 70
	end })
	for _, degrees in ipairs({ 200, 340 }) do
		local out = v3(cos(rad(degrees)), sin(rad(degrees)), 0)
		Chisel.star(s.stone, CFrame.new(out * 4.5 + v3(0, -0.6, 0)), 4, 0.95, 0.3, 0.25, GOLD)
		Chisel.star(s.stone, CFrame.new(out * 4.5 + v3(0, -0.6, 0)) * CFrame.Angles(0, math.pi, 0), 4, 0.95, 0.3, 0.25, GOLD)
	end
end)

---------------------------------------------------------------- stage; +Z looks to the fountain
local BOARDS = { Trowel.tones(rgb(240, 228, 216), rgb(214, 198, 190), rgb(214, 198, 190), rgb(150, 134, 170), rgb(120, 104, 146)), Trowel.tones(rgb(232, 218, 212), rgb(204, 186, 186), rgb(204, 186, 186), rgb(146, 130, 166), rgb(120, 104, 146)) }
local VELVET = Trowel.tones(rgb(206, 176, 226), rgb(158, 122, 188), rgb(158, 122, 188), rgb(104, 78, 146), rgb(84, 62, 126))
local STAGE = PLAN.Stage

Quarry.define("plazaStage", function(s)
	local shape = s.stone
	-- two round steps of cut stone
	for _, step in ipairs({ { 13, 10, 0.5, 20 }, { 10, 8.6, 1, 16 } }) do
		turned(shape, { { -0.1, step[1] + 0.06 }, { step[3] - 0.16, step[1] - 0.04 } }, { sides = 40, tones = STONE })
		for i = 0, step[4] - 1 do
			arcslab(shape, step[2], step[1], i / step[4] * 360, (i + 1) / step[4] * 360, step[3], step[1] == 13 and (i % 2 == 0 and VELVET or BOARDS[1]) or STONE, { step = 18, bevel = 0.2, gap = 0.05 })
		end
	end
	for i = 0, 11 do
		arcslab(shape, 3.2, 8, i * 30, i * 30 + 30, 1, BOARDS[i % 2 + 1], { step = 15 })
	end
	local function ringBand(r0, r1, y, color, target)
		for i = 0, 35 do
			face(target or shape, { polar(i * 10, r0, y), polar(i * 10 + 10, r0, y), polar(i * 10 + 10, r1, y), polar(i * 10, r1, y) }, color, BELOW)
		end
	end
	ringBand(2.6, 3.2, 0.9, VELVET.dark)
	ringBand(8, 8.6, 1.01, GOLD.top)
	ringBand(8.22, 8.38, 1.03, grey(0.9), s.glow)
	-- great star in the middle
	for i = 0, 15 do
		local long, a = i % 2 == 0, i * 22.5
		local reach, wide = long and (i % 4 == 0 and 7.7 or 6.2) or 4.4, long and 1.25 or 0.8
		local up = long and 1.03 or 1.02
		for grow = 1, 0, -1 do
			local y = up - grow * 0.012
			local tip, belly, back = polar(a, reach + grow * 0.5, y), polar(a, 2.6, y), polar(a, 0, y)
			local side = polar(a + 90, wide + grow * 0.16)
			face(shape, { back, belly + side, tip }, grow == 1 and GOLD.top or rgb(238, 170, 200), BELOW)
			face(shape, { back, belly - side, tip }, grow == 1 and GOLD.top or rgb(176, 104, 168), BELOW)
		end
	end
	-- footlights on small bastions, open to the front
	for _, a in ipairs({ -8, 24, 52, 128, 156, 188 }) do
		Chisel.within(s, outward(a, 12.1), function()
			turned(shape, { { 0.3, 1.25 }, { 0.8, 1.12, tones = GOLD }, { 1.05, 1.2, tones = GOLD }, { 1.15, 0.9, core = -50 }, { 1.2, 0.3 } }, { sides = 8 })
			Quarry.crystal(s, CFrame.new(0, 1.05, 0), 1.9, 0.95, { turn = a })
			for k = 0, 3 do
				local out = v3(sin(k * TAU / 4 + 0.78), 0, cos(k * TAU / 4 + 0.78))
				Chisel.leaf(shape, out * 0.7 + v3(0, 1.05, 0), out * 0.95 + v3(0, 1.6, 0), out * 1.2 + v3(0, 2.1, 0), 0.6, out, GOLD)
			end
		end)
	end

	-- moon gate: a tilted crescent inside a thin gold orbit
	local gate = CFrame.new(0, 9, -9)
	local lean, R, r, d = 54, 8.5, 7.3, 2
	local before
	for i = 0, 26 do
		local phi = 48 + (312 - 48) * i / 26
		local inner = d * cos(rad(phi)) + math.sqrt(r * r - (d * sin(rad(phi))) ^ 2)
		local thick = math.max(R - inner, 0.02)
		local out = v3(cos(rad(phi + lean)), sin(rad(phi + lean)), 0)
		local deep = math.min(thick * 0.5, 0.95) + 0.12
		local row = { gate * (out * R + v3(0, 0, deep * 0.6)), gate * (out * (R - thick * 0.42) + v3(0, 0, deep)), gate * (out * (R - thick) + v3(0, 0, deep * 0.5)), gate * (out * (R - thick) - v3(0, 0, deep * 0.5)), gate * (out * (R - thick * 0.42) - v3(0, 0, deep)), gate * (out * R - v3(0, 0, deep * 0.6)) }
		row.core = gate * (out * (R - thick / 2))
		if before then
			local core = (row.core + before.core) / 2
			for k = 1, 6 do
				local n = k % 6 + 1
				facet(shape, { before[k], before[n], row[n], row[k] }, core, MOON)
			end
			line(shape, before[2], row[2], 0.13, MOON.light, core, 0.03)
			line(s.glow, before[3], row[3], 0.2, grey(0.9), core, 0.03)
		end
		before = row
	end
	for _, c in ipairs({ { 200, 7.2, 0.95 }, { 226, 7.5, 0.5 }, { 170, 7.35, 0.55 }, { 250, 7, 0.75 }, { 143, 7.7, 0.4 } }) do -- craters
		local at = gate * CFrame.new(cos(rad(c[1] + 20)) * c[2], sin(rad(c[1] + 20)) * c[2], 1.12)
		for k, tone in ipairs({ MOON.dark, MOON.mid:Lerp(MOON.dark, 0.4) }) do
			local list = {}
			for i, p in ipairs(Chisel.circle(c[3] * (1 - (k - 1) * 0.3), 9)) do
				list[i] = at * v3(p.X + (k - 1) * 0.08, p.Y - (k - 1) * 0.08, k * 0.015)
			end
			face(shape, list, tone, at * v3(0, 0, -20))
		end
	end
	hoop(shape, gate, { { 9, -0.2 }, { 9, 0.2 }, { 9.32, 0 } }, { count = 40 })
	for i = 0, 7 do
		local a = i * 45 + 10
		local out = v3(cos(rad(a)), sin(rad(a)), 0)
		if i ~= 5 and i ~= 6 then
			for turn = 0, 1 do
				Chisel.star(shape, gate * CFrame.new(out * 9.2) * CFrame.Angles(0, turn * math.pi, 0), 4, i % 2 == 0 and 1.1 or 0.75, 0.3, 0.28, GOLD)
			end
		end
	end
	-- the star that hangs in the moon
	local star = gate * CFrame.new(cos(rad(lean)) * 2.4, sin(rad(lean)) * 2.4 + 0.2, 0)
	beam(shape, star * v3(0, 1.8, 0), v3(star.X, 9 + math.sqrt(9.1 ^ 2 - star.X ^ 2), -9), 0.1, 0.1, GOLD, { flat = true, open = true })
	for turn = 0, 1 do
		Chisel.star(shape, star * CFrame.Angles(0, turn * math.pi, 0), 8, 1.5, 0.75, 0.3, GOLD, 2.3)
		Chisel.star(s.glow, star * CFrame.Angles(0, turn * math.pi, 0) * CFrame.new(0, 0, 0.12), 8, 1, 0.5, 0.42, { light = WHITE, top = WHITE, mid = grey(0.8), dark = grey(0.5), black = grey(0.35) }, 1.5)
	end

	-- pillars, and the velvet that falls from the top of the orbit over them
	for _, side in ipairs({ -1, 1 }) do
		local foot = CFrame.new(side * 10.4, 0, -8.6)
		turned(shape, { { 0.4, 1.7 }, { 1, 1.55 }, { 1.2, 1.15, flute = 0.06 }, { 5.6, 0.86, flute = 0.08 }, { 9.8, 0.92, tones = GOLD }, { 10.1, 1.35, tones = GOLD }, { 10.6, 1.45, tones = GOLD, core = -50 }, { 10.7, 1.1 } }, { sides = 12, tones = STONE, frame = foot })
		turned(shape, { { 4.6, 1.08 }, { 4.9, 1.2 }, { 5.2, 1.05 } }, { sides = 8, tones = GOLD, frame = foot })
		Trowel.lamp(s, foot * CFrame.new(0, 10.9, 0), 1.5)
		Chisel.swag(s, v3(side * 0.7, 18.1, -10), v3(side * 10.2, 10.9, -9.6), 1.1, 2.1, v3(0, 0, 1))
		Trowel.cloth(s.coat, foot * CFrame.new(side * 1.5, 10.3, -0.7) * CFrame.Angles(0, side * 0.35, 0), 3, 8.6, { folds = 3, tail = "fork", trim = shape })
	end
	Chisel.star(shape, CFrame.new(0, 18.2, -8.9), 8, 1.3, 0.6, 0.4, GOLD, 2)
	Chisel.gem(s.glow, CFrame.new(0, 18.2, -8.6), 0.5, 0.26, { WHITE, grey(0.7), grey(0.3), WHITE })
end)

---------------------------------------------------------------- lamps and garlands
Quarry.define("plazaLamp", function(s)
	local shape = s.stone
	turned(shape, { { -0.1, 0.95, tones = STONE }, { 0.5, 0.8, tones = STONE }, { 0.7, 0.45 }, { 1.4, 0.3 }, { 3.6, 0.18, tones = GOLD }, { 3.8, 0.32, tones = GOLD }, { 4, 0.18, tones = SLATE }, { 6.7, 0.14, tones = GOLD }, { 6.9, 0.5, tones = GOLD }, { 7.1, 0.3 } }, { sides = 6, tones = SLATE })
	for _, side in ipairs({ -1, 1 }) do -- scrolls under the lantern
		Chisel.horn(shape, { v3(0, 5.6, 0), v3(side * 0.7, 6, 0), v3(side * 1.05, 6.7, 0), v3(side * 0.8, 7.2, 0) }, { 0.1, 0.12, 0.12, 0.02 }, GOLD, { sides = 4, normal = Vector3.zAxis })
	end
	-- the lantern has no white lines of its own: one part less for each lamp
	Trowel.lamp({ stone = shape, glow = s.glow, shine = s.glow }, CFrame.new(0, 7.1, 0), 1.25)
end)

local LANTERNS = { { rgb(255, 214, 130), rgb(240, 160, 74) }, { rgb(255, 168, 186), rgb(222, 88, 132) }, { rgb(150, 226, 232), rgb(62, 158, 190) }, { rgb(214, 186, 255), rgb(138, 100, 210) } }

Quarry.define("plazaGarlands", function(s)
	local shape, count = s.stone, 0
	for _, row in ipairs(PLAN.Posts) do
		for i, at in ipairs(row) do
			local tall = PLAN.PostHeight
			turned(shape, { { -0.1, 0.8, tones = STONE }, { 0.7, 0.62, tones = STONE }, { 0.8, 0.36 }, { tall - 1, 0.24, tones = GOLD }, { tall - 0.6, 0.42, tones = GOLD }, { tall - 0.2, 0.3, tones = GOLD }, { tall + 1, 0.02 } }, { sides = 6, tones = WOOD, frame = CFrame.new(at) })
			local next = row[i + 1]
			if next then
				local a, b = at + v3(0, tall - 0.8, 0), next + v3(0, tall - 0.8, 0)
				local before
				for k = 0, 10 do
					local t = k / 10
					local p = a:Lerp(b, t) - v3(0, 4 * t * (1 - t) * 2.6, 0)
					if before then
						beam(shape, before, p, 0.13, 0.13, IRON, { sides = 3, open = true })
					end
					before = p
					if k % 2 == 1 then -- paper lantern cut like a gem
						count += 1
						local tone = LANTERNS[count % #LANTERNS + 1]
						local size, frame = count % 3 == 0 and 0.85 or 0.66, CFrame.new(p - v3(0, 0.2, 0)) * CFrame.Angles(0, k, 0)
						turned(shape, { { -2.3 * size, 0.02 }, { -1.75 * size, 0.42 * size }, { -1.7 * size, 0.42 * size } }, { sides = 6, tones = GOLD, frame = frame })
						local rows = {}
						for n, ringRow in ipairs({ { -1.7, 0.42 }, { -1.1, 0.95 }, { -0.62, 0.95 }, { -0.1, 0.42 } }) do
							rows[n] = {}
							for c = 0, 5 do
								rows[n][c] = frame * v3(sin(c / 6 * TAU) * ringRow[2] * size, ringRow[1] * size, cos(c / 6 * TAU) * ringRow[2] * size)
							end
						end
						local core = frame * v3(0, -0.9 * size, 0)
						for n = 1, 3 do
							for c = 0, 5 do
								local d = (c + 1) % 6
								face(s.paint, { rows[n][c], rows[n][d], rows[n + 1][d], rows[n + 1][c] }, n == 2 and tone[1] or tone[2], core)
							end
						end
						turned(shape, { { -0.12 * size, 0.46 * size }, { 0.15 * size, 0.1 } }, { sides = 6, tones = GOLD, frame = frame })
					end
				end
			end
		end
	end
end)

---------------------------------------------------------------- the whole area
-- all that stands still, baked together
Quarry.join("plazaStill", {
	{ "plazaFountain", Plan.frame(PLAN.Fountain), { glow = Trowel.Cyan } },
	{ "plazaStage", Plan.frame(STAGE), { glow = ROSE, coat = Trowel.Coats.Crimson } },
	{ "plazaWheel", Plan.frame(PLAN.Wheel), { glow = Trowel.Cyan } },
	{ "plazaCapsules", Plan.frame(PLAN.Capsules), { glow = Trowel.Cyan } },
	{ "plazaGarlands", CFrame.identity },
})

-- The heart floats low over the bowl: from the spawn the keep must show above it.
local HEART_SIZE = 0.62
local float -- the heart: { frame, parts }

function Plaza.build(set, base, plan)
	if not set:add("plazaStill", base, { shadow = true }) or not Prizes.build(set, base, plan) then
		return false
	end
	local plaza = plan.Plaza
	local fountain = base * plan.frame(plaza.Fountain)
	local heart = fountain * CFrame.new(0, plaza.Fountain.Height - 3.1 * HEART_SIZE, 0)
	set:add("plazaFalls", fountain, { glow = Trowel.Cyan, spin = -0.6, axis = Vector3.yAxis })
	local parts = set:add("plazaHeart", heart, { scale = HEART_SIZE, shadow = true })
	if parts then
		float = { frame = heart, parts = {} }
		for _, part in pairs(parts) do
			table.insert(float.parts, { part, part.PivotOffset:Inverse() })
		end
	end
	set:light(heart.Position, rgb(255, 170, 214), nil, 26, 0.8)
	set:sparks(fountain * CFrame.new(0, 7, 0), v3(9, 1, 9), rgb(255, 206, 232), nil, 7)

	local stage = base * plan.frame(STAGE)
	set:light((stage * CFrame.new(0, 9, -5)).Position, rgb(255, 196, 214), nil, 26, 0.9)
	for _, lamp in ipairs(plaza.Lamps) do
		set:add("plazaLamp", base * plan.frame(lamp), { glow = Trowel.Window })
	end
	return true
end

function Plaza.step(set, time)
	if float then -- the heart only sways, so it always reads as one
		local frame = float.frame * CFrame.new(0, 0.3 * sin(time * 0.9), 0) * CFrame.Angles(0, 0.55 * sin(time * 0.5), 0)
		for _, item in ipairs(float.parts) do
			item[1].CFrame = frame * item[2]
		end
	end
	Prizes.step(set, time)
end

return Plaza
