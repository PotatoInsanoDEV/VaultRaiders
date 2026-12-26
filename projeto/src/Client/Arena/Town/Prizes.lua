--!optimize 2
-- The prize wheel and the capsule machine, part of the area "Plaza". The slices follow
-- SpinData.Wheel. The disc stands at the "Angle" of workspace.PrizeCorner: the server sets it
-- at rest, Spin.client while it turns. The lettering on the slices is the server's.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local Quarry = require(script.Parent.Parent:WaitForChild("Quarry"))
local Trowel = require(script.Parent:WaitForChild("Trowel"))
local Chisel = require(script.Parent:WaitForChild("Chisel"))
local SpinData = require(Modules:WaitForChild("SpinData"))
local ItemData = require(Modules:WaitForChild("ItemData"))
local Plan = require(Modules:WaitForChild("CityPlan"))

local Prizes = {}

local v3, v2, rgb = Vector3.new, Vector2.new, Color3.fromRGB
local sin, cos, rad, floor = math.sin, math.cos, math.rad, math.floor
local face, block, sheet, grey = Quarry.face, Quarry.block, Quarry.sheet, Quarry.grey
local beam = Trowel.beam
local turned, hoop, circle = Chisel.turned, Chisel.hoop, Chisel.circle
local STONE, GOLD = Trowel.Stone, Chisel.Gold
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local TAU = math.pi * 2

local COUNT, RADIUS, HUB = #SpinData.Wheel, Plan.Plaza.Wheel.Radius, Plan.Plaza.Wheel.Hub
local SLICE = TAU / COUNT
local RIM = RADIUS + 1.4 -- outer edge of the frame that stands still
local PEGS = COUNT * 2
local BULBS, GROUPS = 24, 3 -- lamps on the rim; every third one lights up together

local ENAMEL = Trowel.tones(rgb(126, 134, 222), rgb(72, 80, 168), rgb(56, 60, 140), rgb(40, 40, 104), rgb(28, 26, 74))
local CRIMSON = Trowel.tones(rgb(255, 150, 140), rgb(226, 66, 84), rgb(190, 42, 72), rgb(126, 26, 64), rgb(80, 18, 50))
local VIOLET = Trowel.tones(rgb(214, 178, 255), rgb(150, 98, 218), rgb(118, 70, 186), rgb(78, 44, 138), rgb(48, 28, 92))
local NIGHT = Trowel.tones(rgb(92, 84, 176), rgb(58, 50, 128), rgb(44, 38, 104), rgb(32, 26, 80), rgb(22, 18, 58))

---------------------------------------------------------------- icons, 2.4 studs, up = to the rim
local INK = rgb(44, 24, 48)
local COIN = Trowel.tones(rgb(255, 248, 196), rgb(255, 214, 96), rgb(244, 176, 58), rgb(206, 116, 44), rgb(120, 62, 44))

-- Plate with a dark outline that sets it apart from the slice.
local function badge(shape, outline, o)
	local middle, wider = Vector2.zero, {}
	for _, p in ipairs(outline) do
		middle += p / #outline
	end
	for i, p in ipairs(outline) do
		wider[i] = p + (p - middle).Unit * 0.13
	end
	sheet(shape, wider, 0.03, INK)
	shape:plate(outline, { thick = o.thick or 0.34, bevel = o.bevel or 0.1, trim = o.trim, border = o.border, face = o.face, edge = o.edge, oneSided = true })
end

local function coin(shape, x, y, z, r)
	shape:at(CFrame.new(x, y, z), function()
		badge(shape, circle(r, 10), { thick = 0.3, bevel = r * 0.14, trim = r * 0.12, face = COIN.top, edge = COIN.light, border = COIN.dark })
		Chisel.star(shape, CFrame.new(0, 0, 0.12), 4, r * 0.62, r * 0.24, 0.1, { light = COIN.light, top = COIN.light, mid = COIN.light, dark = COIN.dark, black = COIN.dark })
	end)
end

local ICONS = {}

function ICONS.Gold(s, prize)
	local shape = s.stone
	if prize.Gold >= 600 then -- the jackpot wears a crown
		coin(shape, -0.85, -0.7, 0, 0.72)
		coin(shape, 0.85, -0.7, 0, 0.72)
		coin(shape, 0, -0.45, 0.16, 0.92)
		local crown = { v2(-0.95, 0.3), v2(0.95, 0.3), v2(1.2, 1.35), v2(0.58, 0.88), v2(0, 1.65), v2(-0.58, 0.88), v2(-1.2, 1.35) }
		shape:at(CFrame.new(0, 0.05, 0.26), function()
			badge(shape, crown, { face = COIN.top, edge = COIN.light })
			for i = -1, 1 do
				Chisel.gem(shape, CFrame.new(i * 0.6, 0.6, 0.16), 0.2, 0.1, { CRIMSON.light, CRIMSON.top, CRIMSON.dark, CRIMSON.light })
			end
		end)
	elseif prize.Gold >= 200 then
		coin(shape, -0.68, -0.5, 0, 0.82)
		coin(shape, 0.68, -0.5, 0.06, 0.82)
		coin(shape, 0, 0.55, 0.16, 0.92)
	elseif prize.Gold >= 80 then
		coin(shape, -0.5, -0.4, 0, 0.9)
		coin(shape, 0.5, 0.36, 0.14, 0.95)
	else
		coin(shape, 0, 0, 0.05, 1.12)
	end
end

function ICONS.MysticDust(s) -- a flask of glowing dust
	local shape = s.stone
	local glass = { v2(-0.34, 1.05), v2(0.34, 1.05), v2(0.34, 0.45), v2(0.92, 0), v2(1.05, -0.55), v2(0.7, -1.12), v2(-0.7, -1.12), v2(-1.05, -0.55), v2(-0.92, 0), v2(-0.34, 0.45) }
	badge(shape, glass, { thick = 0.4, bevel = 0.12, face = rgb(36, 44, 104), edge = rgb(222, 240, 255) })
	sheet(s.paint, { v2(-0.84, -0.22), v2(-0.3, -0.06), v2(0.3, -0.3), v2(0.84, -0.14), v2(0.9, -0.52), v2(0.6, -0.98), v2(-0.6, -0.98), v2(-0.9, -0.52) }, 0.24, rgb(88, 214, 236))
	sheet(s.paint, { v2(-0.7, -0.6), v2(0.7, -0.5), v2(0.54, -0.92), v2(-0.54, -0.92) }, 0.26, rgb(150, 110, 230))
	shape:at(CFrame.new(0, 1.22, 0.05), function()
		badge(shape, { v2(-0.4, -0.2), v2(0.4, -0.2), v2(0.32, 0.26), v2(-0.32, 0.26) }, { thick = 0.4, face = COIN.top, edge = COIN.light })
	end)
	for _, p in ipairs({ { -0.2, 0.3, 0.26 }, { 0.42, -0.5, 0.2 }, { -0.45, -0.42, 0.16 } }) do
		Chisel.star(s.paint, CFrame.new(p[1], p[2], 0.28), 4, p[3], p[3] * 0.3, 0.02, { light = WHITE, top = WHITE, mid = WHITE, dark = WHITE, black = WHITE })
	end
end

function ICONS.DragonScale(s)
	local shape = s.stone
	local outline = Quarry.mirror({ v2(0, 0.85), v2(0.62, 0.7), v2(0.8, 0.05), v2(0.5, -0.6), v2(0, -1.05) })
	for _, p in ipairs({ { -0.58, 0.45, 0, 0.3 }, { 0.58, 0.45, 0, -0.3 }, { 0, -0.12, 0.2, 0 } }) do
		shape:at(CFrame.new(p[1], p[2], p[3]) * CFrame.Angles(0, 0, p[4]), function()
			badge(shape, outline, { bevel = 0.12, trim = 0.09, border = rgb(24, 92, 92), face = p[1] == 0 and rgb(62, 206, 162) or rgb(40, 154, 136), edge = rgb(190, 255, 214) })
			sheet(shape, { v2(0, 0.55), v2(0.3, 0.05), v2(0, -0.72), v2(-0.06, 0.05) }, 0.16, rgb(140, 238, 188))
		end)
	end
end

function ICONS.IronShard(s)
	for _, p in ipairs({ { -0.62, -0.35, 0, 0.5, 0.78 }, { 0.66, -0.4, 0.05, -0.45, 0.72 }, { 0, 0.12, 0.2, 0.1, 1.1 } }) do
		s.stone:at(CFrame.new(p[1], p[2], p[3]) * CFrame.Angles(0, 0, p[4]), function(shape)
			local k = p[5]
			badge(shape, { v2(0.1 * k, 1.1 * k), v2(0.62 * k, 0.3 * k), v2(0.5 * k, -0.85 * k), v2(-0.42 * k, -0.95 * k), v2(-0.6 * k, 0.1 * k) }, { face = rgb(168, 182, 220), edge = rgb(240, 246, 255) })
			sheet(shape, { v2(0.08 * k, 0.88 * k), v2(0.46 * k, 0.24 * k), v2(0.36 * k, -0.7 * k), v2(0.02 * k, -0.2 * k) }, 0.18, rgb(98, 108, 160))
		end)
	end
end

function ICONS.VoidCrystal(s)
	for _, p in ipairs({ { -0.66, -0.4, 0, 0.42, 0.66 }, { 0.7, -0.45, 0.04, -0.46, 0.6 }, { 0, 0.1, 0.12, 0, 1.12 } }) do
		s.paint:at(CFrame.new(p[1], p[2], p[3]) * CFrame.Angles(0, 0, p[4]), function(shape)
			local k = p[5]
			local top, left, right, mid, low = v2(0, 1.2 * k), v2(-0.5 * k, 0.45 * k), v2(0.5 * k, 0.5 * k), v2(0.1 * k, 0.3 * k), v2(0, -1.1 * k)
			sheet(shape, { v2(0, 1.36 * k), v2(0.6 * k, 0.56 * k), v2(0.06 * k, -1.26 * k), v2(-0.06 * k, -1.26 * k), v2(-0.6 * k, 0.5 * k) }, 0.1, rgb(240, 214, 255))
			sheet(shape, { top, mid, left }, 0.13, rgb(196, 120, 255))
			sheet(shape, { top, right, mid }, 0.13, rgb(142, 74, 222))
			sheet(shape, { left, mid, low }, 0.13, rgb(108, 48, 188))
			sheet(shape, { mid, right, low }, 0.13, rgb(62, 26, 128))
		end)
	end
end

-- deeper and purer than the plain colours of the server; the rest keeps its own
local SLICES = {
	MysticDust = rgb(38, 132, 196), IronShard = rgb(92, 96, 148), VoidCrystal = rgb(78, 44, 156),
	[40] = rgb(62, 82, 176), [80] = rgb(34, 146, 122), [600] = rgb(206, 44, 74),
}

---------------------------------------------------------------- the disc that turns; origin = the hub
Quarry.define("plazaDisc", function(s)
	local shape = s.stone
	local behind = v3(0, 0, -60)
	for index, prize in ipairs(SpinData.Wheel) do
		local color = SLICES[prize.Material or prize.Gold] or prize.Color
		local spin = CFrame.Angles(0, 0, -(index - 1) * SLICE)
		local function at(a, r, z)
			return spin * v3(sin(a * SLICE) * r, cos(a * SLICE) * r, z)
		end
		-- carved in four levels: dark bed, two halves in light and shade, bright outer band
		local function strip(a0, a1, r0, r1, z, tone)
			local steps = math.max(1, floor((a1 - a0) * 6 + 0.5))
			for i = 1, steps do
				local a, b = a0 + (a1 - a0) * (i - 1) / steps, a0 + (a1 - a0) * i / steps
				face(shape, { at(a, r0, z), at(b, r0, z), at(b, r1, z), at(a, r1, z) }, tone, behind)
			end
		end
		strip(-0.5, 0.5, 1, RADIUS, 0.3, color:Lerp(BLACK, 0.55))
		strip(-0.43, 0, 1.4, RADIUS - 0.42, 0.42, color:Lerp(WHITE, 0.2))
		strip(0, 0.43, 1.4, RADIUS - 0.42, 0.42, color:Lerp(BLACK, 0.14))
		strip(-0.43, 0.43, RADIUS - 0.42, RADIUS - 0.24, 0.46, color:Lerp(WHITE, 0.55))
		-- a lighter field for the icon
		local bed = {}
		for i, p in ipairs(circle(1.62, 12)) do
			bed[i] = spin * v3(p.X, p.Y + RADIUS * 0.59, 0.45)
		end
		face(shape, bed, color:Lerp(BLACK, 0.42), behind)
		for i, p in ipairs(circle(1.48, 12)) do
			bed[i] = spin * v3(p.X, p.Y + RADIUS * 0.59, 0.47)
		end
		face(shape, bed, color:Lerp(WHITE, 0.42), behind)
		local icon = ICONS[prize.Material or "Gold"]
		if icon then
			Chisel.within(s, spin * CFrame.new(0, RADIUS * 0.59, 0.5), function()
				icon(s, prize)
			end)
		end
		-- gold bar to the next slice
		local bar = spin * CFrame.Angles(0, 0, -SLICE / 2)
		beam(shape, bar * v3(0, 1.2, 0.42), bar * v3(0, RADIUS - 0.2, 0.42), 0.2, 0.3, GOLD, { up = bar.ZVector, open = true })
	end
	hoop(shape, CFrame.new(), { { RADIUS - 0.26, 0.3 }, { RADIUS - 0.26, 0.62 }, { RADIUS - 0.04, 0.62 }, { RADIUS - 0.04, 0.3 } }, { count = 32 })
	for i = 0, PEGS - 1 do
		local a = (i + 0.5) / PEGS * TAU
		Chisel.gem(shape, CFrame.new(sin(a) * (RADIUS - 0.16), cos(a) * (RADIUS - 0.16), 0.6), 0.24, 0.34, { GOLD.light, GOLD.top, GOLD.dark, WHITE })
	end
	-- hub: a sun around a crystal
	Chisel.star(shape, CFrame.new(0, 0, 0.5), 16, 1.35, 0.95, 0.5, GOLD, 1.7)
	hoop(shape, CFrame.new(), { { 0.72, 0.5 }, { 0.78, 1.12 }, { 0.98, 1.05 }, { 1.06, 0.5 } }, { count = 16 })
	Chisel.gem(s.paint, CFrame.new(0, 0, 0.85), 0.8, 0.62, { rgb(226, 196, 255), rgb(168, 104, 240), rgb(98, 50, 186), rgb(204, 156, 255) })
end)

---------------------------------------------------------------- what stands still around it; origin = the floor
-- Hooded guardian in stone with wings, one hand on the rim: the bright cousin of the
-- keepers behind the vault. `side` = where the wheel is.
local function guardian(s, frame, side)
	local shape = s.stone
	local flat = v3(1, 1, 0.78)
	turned(shape, { { 0, 1.75, flute = 0.07, tones = GOLD }, { 0.3, 1.65, flute = 0.08 }, { 1.4, 1.25, flute = 0.1 }, { 3.1, 0.82, flute = 0.08 }, { 3.2, 0.92, tones = GOLD }, { 3.5, 0.84 }, { 4.5, 1.12 }, { 5.1, 0.6 } }, { sides = 12, frame = frame, stretch = flat, tones = STONE })
	-- hood with a dark opening, a gold brow and a halo
	turned(shape, { { 4.9, 0.55 }, { 5.35, 0.82 }, { 6, 0.78 }, { 6.6, 0.42 }, { 7.1, 0.03 } }, { sides = 8, frame = frame * CFrame.new(0, 0, 0.1) })
	local front = frame * v3(0, 5.6, -5)
	face(shape, { frame * v3(-0.46, 5.3, 0.84), frame * v3(0, 5, 0.86), frame * v3(0.46, 5.3, 0.84), frame * v3(0.4, 5.95, 0.86), frame * v3(0, 6.3, 0.84), frame * v3(-0.4, 5.95, 0.86) }, rgb(58, 50, 96), front)
	for _, x in ipairs({ -1, 1 }) do
		face(s.glow, { frame * v3(x * 0.1, 5.5, 0.92), frame * v3(x * 0.34, 5.62, 0.92), frame * v3(x * 0.28, 5.48, 0.92) }, WHITE, front)
	end
	hoop(shape, frame * CFrame.new(0, 6, -0.75), { { 1.15, -0.08 }, { 1.15, 0.08 }, { 1.4, 0 } }, { count = 16 })
	-- sash with a gem
	face(shape, { frame * v3(-0.3, 3.1, 0.86), frame * v3(0.3, 3.1, 0.86), frame * v3(0.42, 0.5, 1.36), frame * v3(0, 0.1, 1.44), frame * v3(-0.42, 0.5, 1.36) }, ENAMEL.top, frame * v3(0, 2, -5))
	Chisel.gem(s.glow, frame * CFrame.new(0, 4.1, 0.88), 0.3, 0.22, { WHITE, grey(0.7), grey(0.3), grey(0.95) })
	-- arms: one on the rim, one carries a light
	local reach, light = v3(side * 2, 5.9, 0.5), v3(-side * 1.75, 4.6, 1.1)
	for _, arm in ipairs({ { v3(side * 0.85, 4.5, 0.1), v3(side * 1.6, 4.4, 0.6), reach }, { v3(-side * 0.85, 4.5, 0.1), v3(-side * 1.5, 3.5, 0.6), light } }) do
		beam(shape, frame * arm[1], frame * arm[2], 0.7, 0.62, STONE, { open = true })
		beam(shape, frame * arm[2], frame * arm[3], 0.86, 0.4, STONE)
	end
	Quarry.crystal(s, frame * CFrame.new(light + v3(0, 0.15, 0)), 1.8, 0.8, { sides = 5, point = 0.2 })
	for _, x in ipairs({ -1, 1 }) do
		local toWheel = x == side
		Chisel.wing(shape, frame * CFrame.new(x * 0.3, 4.3, -0.7), x, { count = 4, length = toWheel and 2.6 or 5, wide = toWheel and 1.05 or 1.45, from = 78, to = toWheel and 30 or -28, tip = GOLD })
	end
end

Quarry.define("plazaWheel", function(s)
	local shape = s.stone
	-- plinth in two steps with cut corners
	local function octagon(w, d, cut)
		return { v2(-w + cut, d), v2(w - cut, d), v2(w, d - cut), v2(w, cut - d), v2(w - cut, -d), v2(cut - w, -d), v2(-w, cut - d), v2(-w, d - cut) }
	end
	block(shape, octagon(10.8, 2.9, 1.2), -0.1, 0.62, { tones = STONE, bevel = 0.2, foot = 1.03 })
	block(shape, octagon(6.6, 2.1, 0.9), 0.6, 1.25, { tones = STONE, bevel = 0.2 })
	for i = -2, 2 do
		local x = i * 2.3
		shape:at(CFrame.new(x, 0.92, 2.1), function()
			Chisel.gem(shape, CFrame.new(), 0.36, 0.16, i % 2 == 0 and { GOLD.light, GOLD.top, GOLD.dark, GOLD.light } or { ENAMEL.light, ENAMEL.top, ENAMEL.dark, ENAMEL.light })
		end)
	end
	local hub = CFrame.new(0, HUB, 0)
	-- cradle: two crescents hold the rim
	for _, side in ipairs({ -1, 1 }) do
		local path, radii = {}, {}
		for i = 0, 7 do
			local a = rad(-88 + i * 11)
			path[i + 1] = hub * v3(cos(a) * (RIM + 0.35 + i * 0.05) * side, sin(a) * (RIM + 0.35 + i * 0.05), 0)
			radii[i + 1] = 1.05 - i * 0.14
		end
		Chisel.horn(shape, path, radii, STONE, { sides = 6, normal = Vector3.zAxis })
		block(shape, Quarry.rectangle(3.7, 3.3, side * (RADIUS + 2.1), -0.4), 0.5, 1.2, { tones = STONE, bevel = 0.2 })
		guardian(s, CFrame.new(side * (RADIUS + 2.1), 1.15, -0.4) * CFrame.Angles(0, -side * 0.16, 0), -side)
	end
	-- rim: gold lips and an enamel channel for the lamps
	hoop(shape, hub, {
		{ RADIUS + 0.02, -0.5 }, { RADIUS + 0.02, 0.74 }, { RADIUS + 0.26, 0.96 }, { RADIUS + 0.42, 0.62, ENAMEL }, { RIM - 0.34, 0.62 }, { RIM - 0.2, 1 }, { RIM, 0.66 }, { RIM, -0.5, ENAMEL },
	}, { count = 40 })
	for i = 0, BULBS - 1 do
		local a = (i + 0.5) / BULBS * TAU
		Chisel.gem(shape, hub * CFrame.new(sin(a) * (RADIUS + 0.78), cos(a) * (RADIUS + 0.78), 0.6), 0.46, 0.18, { GOLD.light, GOLD.top, GOLD.dark, GOLD.mid })
	end
	-- crest of three leaves on every eighth of the rim, the top belongs to the pointer
	for i = 1, 7 do
		local spin = hub * CFrame.Angles(0, 0, -i * TAU / 8)
		for k = -1, 1 do
			local out = spin * CFrame.new(0, RIM - 0.15, 0.2) * CFrame.Angles(0, 0, -k * 0.7)
			Chisel.feather(shape, out.Position, out * v3(0, k == 0 and 1.5 or 1.05, 0), 0.62, hub.ZVector, GOLD)
		end
	end
	-- back of the wheel
	local back = hub * CFrame.Angles(0, math.pi, 0)
	local plate = {}
	for i, p in ipairs(circle(RADIUS + 0.1, 24)) do
		plate[i] = back * v3(p.X, p.Y, 0.35)
	end
	face(shape, plate, NIGHT.mid, hub * v3(0, 0, 20))
	Chisel.star(shape, back * CFrame.new(0, 0, 0.36), 16, 3.4, 2.4, 0.5, GOLD, 6)
	hoop(shape, back, { { 4.4, 0.34 }, { 4.5, 0.5 }, { 4.8, 0.34 } }, { count = 24 })
	-- desk with a lever
	block(shape, Quarry.rectangle(2.7, 1.5, 0, 3.5), -0.1, 0.5, { tones = STONE, bevel = 0.16, foot = 1.08 })
	block(shape, Quarry.rectangle(2, 1, 0, 3.5), 0.4, 1.7, { tones = STONE, bevel = 0.1, foot = 1.14 })
	block(shape, Quarry.rectangle(2.9, 1.5, 0, 3.5), 1.6, 2.35, { tones = GOLD, bevel = 0.18, slope = v2(0, -0.3), foot = 0.8, bottom = true })
	Chisel.gem(s.glow, CFrame.new(0, 1.05, 4.06), 0.36, 0.2, { WHITE, grey(0.7), grey(0.3), grey(0.95) })
	Chisel.horn(shape, { v3(1.2, 1.9, 3.4), v3(1.75, 2.7, 3.4), v3(1.9, 3.5, 3.5) }, { 0.16, 0.12, 0.09 }, GOLD, { sides = 5 })
	turned(shape, { { -0.36, 0.05 }, { -0.12, 0.34 }, { 0.16, 0.32 }, { 0.36, 0.05 } }, { sides = 6, tones = CRIMSON, frame = CFrame.new(1.92, 3.72, 3.5) })
end)

-- One third of the lamps on the rim; origin = the hub.
Quarry.define("plazaBulbs", function(s)
	for i = 0, BULBS / GROUPS - 1 do
		local a = (i * GROUPS + 0.5) / BULBS * TAU
		Chisel.gem(s.glow, CFrame.new(sin(a) * (RADIUS + 0.78), cos(a) * (RADIUS + 0.78), 0.72), 0.31, 0.3, { WHITE, grey(0.82), grey(0.5), WHITE })
	end
end)

-- Winged pointer, hanging from its origin.
Quarry.define("plazaPointer", function(s)
	local shape = s.stone
	for _, side in ipairs({ -1, 1 }) do
		Chisel.wing(shape, CFrame.new(side * 0.3, 0.15, 0.1), side, { count = 5, length = 3.7, wide = 1.25, from = 48, to = -26, tip = GOLD })
	end
	shape:at(CFrame.new(0, 0, 0.3), function()
		shape:plate({ v2(0, -2.2), v2(0.85, -0.85), v2(0.95, 0.35), v2(0.5, 0.95), v2(0, 1.5), v2(-0.5, 0.95), v2(-0.95, 0.35), v2(-0.85, -0.85) }, { thick = 0.5, bevel = 0.1, trim = 0.16, face = CRIMSON.mid, edge = GOLD.light, border = GOLD.top })
	end)
	local core, ridge = v3(0, -0.5, -3), v3(0, -0.6, 0.85)
	for _, side in ipairs({ -1, 1 }) do
		face(shape, { ridge, v3(0, -1.8, 0.56), v3(side * 0.6, -0.78, 0.56) }, side < 0 and CRIMSON.light or CRIMSON.mid, core)
		face(shape, { ridge, v3(side * 0.6, -0.78, 0.56), v3(side * 0.62, 0.2, 0.56), v3(0, 0.2, 0.6) }, side < 0 and CRIMSON.top or CRIMSON.dark, core)
	end
	Chisel.gem(s.glow, CFrame.new(0, 0.52, 0.55), 0.42, 0.3, { WHITE, grey(0.72), grey(0.3), WHITE })
end)

---------------------------------------------------------------- capsule machine
local ORB = v3(0, 7.1, 0) -- middle of the globe

local SHELL = Trowel.tones(rgb(255, 252, 240), rgb(232, 224, 236), rgb(204, 194, 222), rgb(150, 138, 190), rgb(104, 92, 150))
local function capsule(shape, frame, r, tones)
	turned(shape, {
		{ -r, r * 0.35, tones = tones }, { -r * 0.6, r * 0.86, tones = tones }, { -r * 0.12, r, tones = GOLD }, { r * 0.12, r, tones = SHELL }, { r * 0.6, r * 0.86, tones = SHELL }, { r, r * 0.35 },
	}, { sides = 7, frame = frame, bottom = true, top = true, tones = tones })
end

-- Night sky in a ball with capsules of every rarity around it; turns slowly.
Quarry.define("plazaOrbs", function(s)
	turned(s.stone, { { -1.7, 0.4 }, { -1, 1.4 }, { 0, 1.75 }, { 1, 1.4 }, { 1.7, 0.4 } }, { sides = 10, tones = NIGHT, top = true, bottom = true })
	local mix = { 1, 1, 2, 1, 3, 1, 2, 1, 4, 2, 1, 1, 3, 2, 1, 2 }
	for i, rarity in ipairs(mix) do
		local y = 1 - (i - 0.5) / #mix * 2
		local a, r = i * 2.399, math.sqrt(1 - y * y)
		local at = v3(cos(a) * r, y, sin(a) * r) * 1.98
		local color = ItemData.Rarity[SpinData.Rarities[rarity].Id].Color
		if rarity == 1 then
			color = rgb(92, 168, 236)
		end
		local tones = Trowel.tones(color:Lerp(WHITE, 0.6), color:Lerp(WHITE, 0.3), color, color:Lerp(rgb(40, 20, 90), 0.3), color:Lerp(rgb(30, 16, 70), 0.5))
		capsule(s.paint, CFrame.new(at) * CFrame.Angles(i * 1.3, i * 0.7, i), 0.68, tones)
	end
	-- leaning ring of an armillary sphere with stars on it
	local tilt = CFrame.Angles(0.42, 0, 0.2) * CFrame.Angles(math.pi / 2, 0, 0)
	hoop(s.stone, tilt, { { 3.5, -0.14 }, { 3.5, 0.14 }, { 3.78, 0.2 }, { 3.78, -0.2 } }, { count = 32 })
	for i = 0, 7 do
		local a = i / 8 * TAU
		Quarry.crystal(s, tilt * CFrame.new(cos(a) * 3.64, sin(a) * 3.64, 0) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.new(0, -0.1, 0), i % 2 == 0 and 0.85 or 0.5, i % 2 == 0 and 0.5 or 0.36, { sides = 4, point = 0.6 })
	end
end)

Quarry.define("plazaCapsules", function(s)
	local shape = s.stone
	-- foot of eight cut stones, then a fluted bell in enamel between gold ribs
	for i = 0, 7 do
		shape:at(CFrame.Angles(0, (i + 0.5) * TAU / 8, 0) * CFrame.new(0, 0, 2.75), function()
			block(shape, { v2(-1.28, 0.6), v2(1.28, 0.6), v2(0.86, -0.5), v2(-0.86, -0.5) }, -0.1, i % 2 == 0 and 0.95 or 0.75, { tones = STONE, bevel = 0.2, foot = 1.04 })
		end)
	end
	turned(shape, { { 0.6, 2.7, tones = GOLD }, { 1, 2.6, flute = 0.03 }, { 2, 2.05, flute = 0.05 }, { 3, 1.85, flute = 0.05 }, { 3.6, 2.1, tones = GOLD }, { 3.75, 2.4, tones = GOLD }, { 4.05, 2.5, tones = GOLD, core = -50 }, { 4.1, 1.8 } }, { sides = 16, tones = VIOLET })
	for i = 0, 7 do
		local a = (i + 0.5) / 8 * TAU
		local out = v3(sin(a), 0, cos(a))
		Chisel.horn(shape, { out * 2.75 + v3(0, 0.8, 0), out * 2.2 + v3(0, 1.8, 0), out * 1.98 + v3(0, 2.8, 0), out * 2.35 + v3(0, 3.7, 0) }, { 0.22, 0.17, 0.15, 0.2 }, GOLD, { sides = 4 })
		-- claws of the cup hold the globe
		Chisel.leaf(shape, out * 2.1 + v3(0, 3.9, 0), out * 2.8 + v3(0, 4.6, 0), out * 3.05 + v3(0, i % 2 == 0 and 5.7 or 5.1, 0), 1.15, out, i % 2 == 0 and GOLD or VIOLET)
	end
	-- mouth with a capsule on a gold tongue, and the crank
	local mouth = CFrame.new(0, 0.85, 2.2) * CFrame.Angles(-0.16, 0, 0)
	Trowel.arch(shape, mouth, 1.7, 1.9, { thick = 0.42, depth = 0.9, tones = GOLD, steps = 6 })
	shape:at(mouth * CFrame.new(0, 0, 0.2), function()
		sheet(shape, Trowel.arched(1.7, 1.9, 6), 0, rgb(34, 24, 66))
	end)
	sheet(s.glow, { v2(-0.7, 0.95), v2(0.7, 0.95), v2(0.5, 1.5), v2(-0.5, 1.5) }, 2.62, grey(0.4))
	block(shape, { v2(-1.1, 2.3), v2(1.1, 2.3), v2(0.8, 3.7), v2(-0.8, 3.7) }, 0.5, 0.98, { tones = GOLD, bevel = 0.14, bottom = true })
	capsule(s.paint, CFrame.new(0, 1.7, 3) * CFrame.Angles(-1.15, 0.3, 0.45), 0.76, Trowel.tones(rgb(255, 238, 170), rgb(255, 200, 84), rgb(236, 158, 54), rgb(168, 92, 50), rgb(110, 54, 50)))
	local crank = CFrame.new(1.72, 2.3, 1.72) * CFrame.Angles(0, math.pi / 4, 0)
	hoop(shape, crank * CFrame.new(0, 0, 0.5), { { 0.6, -0.1 }, { 0.6, 0.1 }, { 0.82, 0 } }, { count = 12 })
	for i = 0, 2 do
		local a = i / 3 * TAU
		local tip = crank * v3(sin(a) * 0.72, cos(a) * 0.72, 0.5)
		beam(shape, crank * v3(0, 0, 0.5), tip, 0.16, 0.16, GOLD, { flat = true, open = true })
		Chisel.gem(shape, crank * CFrame.new(sin(a) * 0.72, cos(a) * 0.72, 0.52), 0.26, 0.26, { CRIMSON.light, CRIMSON.top, CRIMSON.dark, CRIMSON.light })
	end
	-- cage of the globe
	for i = 0, 2 do
		hoop(shape, CFrame.new(ORB) * CFrame.Angles(0, i * math.pi / 3 + math.pi / 6, 0), { { 2.86, -0.13 }, { 2.86, 0.13 }, { 3.06, 0.08 }, { 3.06, -0.08 } }, { count = 24 })
	end
	hoop(shape, CFrame.new(ORB) * CFrame.Angles(math.pi / 2, 0, 0), { { 2.84, -0.26 }, { 2.84, 0.26 }, { 3.14, 0.16 }, { 3.14, -0.16 } }, { count = 24 })
	-- hard glints of the glass
	local function glint(from, to, low, high)
		for i = 0, 4 do
			local function at(k, t)
				local a, wide = rad(from + (to - from) * k / 5), sin(k / 5 * math.pi)
				local b = rad(low + (high - low) * (0.5 + (t - 0.5) * wide))
				return ORB + v3(sin(b) * cos(a), sin(a), cos(b) * cos(a)) * 2.92
			end
			face(s.shine, { at(i, 0), at(i, 1), at(i + 1, 1), at(i + 1, 0) }, WHITE, ORB)
		end
	end
	glint(8, 58, -46, -34)
	glint(20, 48, -30, -25)
	-- crown of stars
	local top = ORB + v3(0, 2.8, 0)
	turned(shape, { { 0, 1.35, tones = GOLD }, { 0.5, 1.5, tones = GOLD }, { 0.55, 1.2, core = -50 }, { 1.3, 0.35 }, { 1.5, 0.3 } }, { sides = 10, tones = VIOLET, frame = CFrame.new(top) })
	for i = 0, 4 do
		local a = i / 5 * TAU
		local out = v3(sin(a), 0, cos(a))
		Chisel.leaf(shape, top + out * 1.4 + v3(0, 0.3, 0), top + out * 1.62 + v3(0, 0.9, 0), top + out * 1.95 + v3(0, 1.7, 0), 0.75, out, GOLD)
		Chisel.gem(s.glow, CFrame.new(top + out * 1.44 + v3(0, 0.26, 0)) * CFrame.Angles(0, a, 0), 0.2, 0.14, { WHITE, grey(0.7), grey(0.3), WHITE })
	end
	for turn = 0, 1 do
		Chisel.star(shape, CFrame.new(top + v3(0, 3, 0)) * CFrame.Angles(0, turn * math.pi, 0), 8, 1, 0.5, 0.34, GOLD, 1.75)
	end
	Chisel.gem(s.glow, CFrame.new(top + v3(0, 3, 0.26)), 0.42, 0.24, { WHITE, grey(0.72), grey(0.3), WHITE })
	-- telescope of the observatory
	local eye = CFrame.new(2.2, 4.1, -0.9) * CFrame.Angles(0, 0.3, 0) * CFrame.Angles(0, 0, -0.95)
	turned(shape, { { -0.9, 0.3, tones = GOLD }, { -0.6, 0.42, tones = VIOLET }, { 0.9, 0.46, tones = GOLD }, { 1.1, 0.6, tones = GOLD }, { 1.3, 0.56 }, { 2.8, 0.62, tones = GOLD }, { 3, 0.84, tones = GOLD }, { 3.4, 0.86, tones = GOLD }, { 3.45, 0.6 } }, { sides = 8, tones = STONE, frame = eye, bottom = true })
	local lens = {}
	for i, p in ipairs(circle(0.62, 8)) do
		lens[i] = eye * v3(p.X, 3.44, p.Y)
	end
	face(s.glow, lens, grey(0.8), eye * v3(0, 0, 0))
	beam(shape, v3(1.8, 3.4, -1), eye * v3(0, 0.2, 0), 0.5, 0.4, GOLD, { open = true })
end)

---------------------------------------------------------------- placing and motion
local LIT, DIM, HOT = rgb(255, 226, 150), rgb(158, 84, 44), rgb(255, 248, 226)
local wheel -- { model, hub, disc, pointer, bulbs, frame, angle, peg, kick, lit, moved }

-- Moves the parts of one copy, as Quarry does with its own movers.
local function pieces(parts)
	local list = {}
	for _, part in pairs(parts) do
		table.insert(list, { part, part.PivotOffset:Inverse() })
	end
	return list
end
local function pose(list, frame)
	for _, item in ipairs(list) do
		item[1].CFrame = frame * item[2]
	end
end

local function buildWheel(set)
	local model = workspace:WaitForChild("PrizeCorner", 10)
	local hub = model and model:GetAttribute("Hub")
	if not hub then
		return false
	end
	local disc = set:add("plazaDisc", hub, { shadow = true })
	local above = hub * CFrame.new(0, RIM + 0.6, 1.1)
	local pointer = disc and set:add("plazaPointer", above, { glow = Trowel.Cyan, shadow = true })
	if not pointer then
		return false
	end
	local bulbs = {}
	for k = 0, GROUPS - 1 do
		bulbs[k] = set:add("plazaBulbs", hub * CFrame.Angles(0, 0, -k / BULBS * TAU), { glow = DIM })
	end
	wheel = { model = model, hub = hub, disc = pieces(disc), pointer = pieces(pointer), above = above, bulbs = bulbs, angle = 0, peg = 0, kick = 0, moved = -10, now = 0 }
	-- at once, so the art never trails behind the lettering of the server
	local function turn()
		pose(wheel.disc, hub * CFrame.Angles(0, 0, model:GetAttribute("Angle") or 0))
	end
	model:GetAttributeChangedSignal("Angle"):Connect(turn)
	turn()
	set:light((hub * CFrame.new(0, 0, 6)).Position, rgb(255, 206, 130), nil, 20, 0.8)
	return true
end

-- The stand of the wheel and the capsule machine are baked by Plaza; here comes what turns.
function Prizes.build(set, base, plan)
	local capsules = base * plan.frame(plan.Plaza.Capsules)
	if not buildWheel(set) then
		return false
	end
	set:add("plazaOrbs", capsules * CFrame.new(ORB), { glow = Trowel.Violet, spin = 0.35, axis = Vector3.yAxis })
	set:light((capsules * CFrame.new(0, 7, 5)).Position, rgb(206, 150, 255), nil, 20, 0.9)
	return true
end

function Prizes.step(_, time)
	if not wheel then
		return
	end
	local dt = time - wheel.now
	wheel.now = time
	local angle = wheel.model:GetAttribute("Angle") or 0
	local moved = (angle - wheel.angle) % TAU
	wheel.angle = angle
	if moved > 1e-4 and moved < TAU - 1e-4 then
		wheel.moved = time
	end
	local rest = time - wheel.moved -- seconds since it stopped

	-- every peg that passes under the pointer kicks it aside
	local peg = floor(angle / TAU * PEGS)
	if peg ~= wheel.peg then
		wheel.peg, wheel.kick = peg, rest < 0.1 and 1 or 0
	end
	if wheel.kick > 0 then
		wheel.kick = math.max(0, wheel.kick - dt * 7)
		pose(wheel.pointer, wheel.above * CFrame.Angles(0, 0, -0.3 * wheel.kick))
	end

	-- lamps: a slow walk, a chase while it spins, all together for the prize
	local state
	if rest < 0.1 then
		state = floor(time * 14) % GROUPS
	elseif rest < 2 then
		state = floor(time * 8) % 2 == 0 and "all" or "none"
	else
		state = floor(time * 1.4) % GROUPS
	end
	if state ~= wheel.lit then
		wheel.lit = state
		for k, parts in pairs(wheel.bulbs) do
			parts.glow.Color = state == "all" and HOT or state == k and LIT or DIM
		end
	end
end

return Prizes
