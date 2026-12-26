-- The drawings of the 48 second skills and of the eight buffs that can be running, painted
-- with the brush of HudKit like those of SkillIcons. Requiring this module is enough:
--   HudKit.picture(parent, SkillIcons.name(skill), props)     "skill/Mage/FlameEdge2"
--   HudKit.picture(parent, BuffIcons.name("Power"), props)    "buff/Power"
--   BuffIcons.Colors[kind]   the colour of a buff on the screen, the same for every weapon

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WeaponSkills = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("WeaponSkills"))
local Kit = require(script.Parent:WaitForChild("HudKit"))
local SkillIcons = require(script.Parent:WaitForChild("SkillIcons"))

local BuffIcons = {}

local v2, rgb = Vector2.new, Color3.fromRGB
local sin, cos, rad = math.sin, math.cos, math.rad
local Ink = Kit.Ink
local place, star, mirrored = Ink.place, Ink.star, Ink.mirrored

---------------------------------------------------------------- pieces
-- { { x, y }, ... } around (0, 0) -> points; flip mirrors it left and right
local function put(list, x, y, size, degrees, flip)
	local points = {}
	for i, p in ipairs(list) do
		points[i] = v2(p[1] * size * (flip and -1 or 1), p[2] * size)
	end
	return place(points, x, y, degrees)
end
local function sized(points, size)
	local list = {}
	for i, p in ipairs(points) do
		list[i] = p * size
	end
	return list
end

local function sword(pen, x, y, degrees, size, light, dark)
	pen.shape(place(sized(Ink.blade, size), x, y, degrees), light or pen.pale, dark or pen.steel)
	pen.shape(place(sized(Ink.guard, size), x, y, degrees), pen.gold, pen.glow)
	pen.shape(place(sized(Ink.grip, size), x, y, degrees), pen.deep)
end
local function arrow(pen, x, y, degrees, size, light, dark)
	pen.shape(place(sized(Ink.arrow, size), x, y, degrees), light or pen.gold, dark or pen.glow)
end

local BOLT = { { 10, -44 }, { -20, 6 }, { -3, 6 }, { -12, 44 }, { 20, -10 }, { 3, -10 }, { 16, -44 } }
local function bolt(pen, x, y, size, degrees, light, dark)
	pen.shape(put(BOLT, x, y, size, degrees), light or pen.hot, dark)
end

local FLAME = { { -4, 30 }, { -20, 22 }, { -26, 4 }, { -18, -10 }, { -14, 0 }, { -10, -22 }, { 4, -42 }, { 4, -20 }, { 14, -26 }, { 14, -8 }, { 24, -14 }, { 26, 8 }, { 18, 24 }, { 4, 30 } }
local function flame(pen, x, y, size, degrees, flip)
	pen.shape(put(FLAME, x, y, size, degrees, flip), pen.glow, pen.deep)
	pen.shape(put(FLAME, x, y + size * 9, size * 0.62, degrees, flip), pen.gold)
	pen.shape(put(FLAME, x, y + size * 16, size * 0.32, degrees, flip), pen.hot)
end

local DROP = { { 0, -40 }, { 13, -12 }, { 21, 8 }, { 16, 25 }, { 0, 32 }, { -16, 25 }, { -21, 8 }, { -13, -12 } }
local function drop(pen, x, y, size, degrees)
	pen.shape(put(DROP, x, y, size, degrees), pen.glow, pen.deep)
	pen.line(put({ { -11, 8 }, { -7, 18 }, { 1, 22 } }, x, y, size, degrees), 5 * size, pen.gold)
end

local function crystal(pen, x, y, wide, tall, degrees)
	pen.shape(place({ v2(-wide * 0.6, 0), v2(-wide, -tall * 0.6), v2(0, -tall), v2(wide, -tall * 0.6), v2(wide * 0.6, 0) }, x, y, degrees), pen.gold, pen.glow)
	pen.shape(place({ v2(-wide * 0.42, -3), v2(-wide * 0.72, -tall * 0.6), v2(-wide * 0.05, -tall * 0.9), v2(-wide * 0.05, -3) }, x, y, degrees), pen.hot)
end

local function shield(pen, x, y, size, light, dark, inner)
	local function outline(k)
		local list = {}
		for i, p in ipairs(Ink.shield) do
			list[i] = v2(x, y) + (p - v2(50, 50)) * size * k
		end
		return list
	end
	pen.shape(outline(1), light or pen.gold, dark or pen.glow)
	pen.shape(outline(0.7), inner or pen.night, inner and pen.glow or pen.ink)
end

local function sparks(pen, list)
	for _, s in ipairs(list) do
		pen.shape(star(s[1], s[2], s[3], s[3] * 0.3, 4), pen.hot)
	end
end

local function rush(pen, list, color) -- speed strokes
	for _, r in ipairs(list) do
		pen.line({ v2(r[1], r[2]), v2(r[3], r[4]) }, 11, pen.ink)
		pen.line({ v2(r[1], r[2]), v2(r[3], r[4]) }, r[5] or 5, color or pen.glow)
	end
end

-- a gust that rolls up at its end: from the left edge to (x, y), with a curl of this radius
local function gust(pen, from, x, y, radius, color, down)
	local points = { v2(from, y) }
	local side = down and 1 or -1
	for i = 0, 11 do
		local a = rad(90 - i * 25)
		points[i + 2] = v2(x + cos(a) * radius, y + side * (radius - sin(a) * radius))
	end
	pen.line(points, 14, pen.ink)
	pen.line(points, 7.5, color)
end

local HEART = { { 0, 40 }, { -24, 18 }, { -40, -4 }, { -40, -22 }, { -28, -36 }, { -13, -36 }, { 0, -22 }, { 13, -36 }, { 28, -36 }, { 40, -22 }, { 40, -4 }, { 24, 18 } }
local function heart(pen, x, y, size, light, dark)
	pen.shape(put(HEART, x, y, size), light or pen.glow, dark or pen.deep)
	pen.line(put({ { -29, -8 }, { -29, -19 }, { -21, -26 } }, x, y, size), 6 * size, pen.hot)
end

local function cross(pen, x, y, size, light, dark)
	pen.shape(put({ { -9, -28 }, { 9, -28 }, { 9, -9 }, { 28, -9 }, { 28, 9 }, { 9, 9 }, { 9, 28 }, { -9, 28 }, { -9, 9 }, { -28, 9 }, { -28, -9 }, { -9, -9 } }, x, y, size), light or pen.hot, dark or pen.gold)
end

-- spread wing, its root at (x, y), to the right (or left)
local function wing(pen, x, y, size, degrees, flip, light, dark)
	for i, f in ipairs({ { { 0, 8 }, { 16, 20 }, { 34, 22 }, { 18, 8 }, { 4, -4 } }, { { 0, 2 }, { 22, 10 }, { 46, 6 }, { 24, -4 }, { 4, -10 } }, { { 0, -6 }, { 24, -6 }, { 52, -16 }, { 26, -18 }, { 4, -18 } }, { { -2, -10 }, { 18, -22 }, { 48, -42 }, { 18, -36 }, { -4, -22 } } }) do
		pen.shape(put(f, x, y, size, degrees, flip), i % 2 == 0 and (light or pen.gold) or pen.hot, dark or pen.glow)
	end
end

-- boot running to the right, with an armoured cuff
local function boot(pen, x, y, size, degrees)
	pen.shape(put({ { -16, -34 }, { 8, -34 }, { 8, -4 }, { 26, 8 }, { 40, 14 }, { 42, 28 }, { -18, 28 }, { -20, 10 } }, x, y, size, degrees), pen.glow, pen.deep)
	pen.shape(put({ { -20, -40 }, { 13, -40 }, { 11, -26 }, { -18, -26 } }, x, y, size, degrees), pen.hot, pen.gold)
	pen.shape(put({ { -21, 22 }, { 43, 22 }, { 43, 31 }, { -21, 31 } }, x, y, size, degrees), pen.gold)
	pen.line(put({ { -10, -16 }, { -10, 6 } }, x, y, size, degrees), 5 * size, pen.gold)
end

local function eye(pen, x, y, size, slit)
	pen.shape(put({ { -47, 0 }, { -26, -19 }, { 0, -28 }, { 26, -19 }, { 47, 0 }, { 26, 19 }, { 0, 28 }, { -26, 19 } }, x, y, size), pen.hot, pen.gold)
	pen.disc(x, y, 20 * size, pen.glow)
	if slit then
		pen.shape(put({ { 0, -20 }, { 6, 0 }, { 0, 20 }, { -6, 0 } }, x, y, size), pen.ink)
	else
		pen.disc(x, y, 9 * size, pen.ink)
	end
	pen.disc(x - 7 * size, y - 8 * size, 4 * size, pen.hot)
end

-- hood with two burning eyes
local function hood(pen, x, y, size)
	pen.shape(put({ { 0, -46 }, { -22, -34 }, { -34, -10 }, { -34, 18 }, { -46, 44 }, { -20, 38 }, { 0, 46 }, { 20, 38 }, { 46, 44 }, { 34, 18 }, { 34, -10 }, { 22, -34 } }, x, y, size), pen.glow, pen.deep)
	pen.shape(put({ { 0, -28 }, { -16, -18 }, { -22, 2 }, { -14, 24 }, { 0, 32 }, { 14, 24 }, { 22, 2 }, { 16, -18 } }, x, y, size), pen.ink)
	for _, side in ipairs({ 1, -1 }) do
		pen.shape(put({ { 4, 6 }, { 17, -4 }, { 15, 6 }, { 7, 10 } }, x, y, size, 0, side == -1), pen.hot, pen.gold)
	end
end

-- dragon's face from the front
local function face(pen, x, y, size, light, dark)
	for _, flip in ipairs({ false, true }) do
		pen.shape(put({ { 12, -22 }, { 22, -46 }, { 44, -50 }, { 34, -36 }, { 30, -14 } }, x, y, size, 0, flip), pen.hot, pen.gold)
		pen.shape(put({ { 26, -12 }, { 48, -22 }, { 42, -4 }, { 50, 6 }, { 30, 12 } }, x, y, size, 0, flip), light or pen.glow, dark or pen.deep)
	end
	pen.shape(put({ { 0, -28 }, { -18, -24 }, { -32, -10 }, { -26, 10 }, { -15, 22 }, { -14, 38 }, { 0, 44 }, { 14, 38 }, { 15, 22 }, { 26, 10 }, { 32, -10 }, { 18, -24 } }, x, y, size), light or pen.glow, dark or pen.deep)
	pen.shape(put({ { 0, -22 }, { -7, -4 }, { -8, 22 }, { 0, 30 }, { 8, 22 }, { 7, -4 } }, x, y, size), pen.gold)
	for _, flip in ipairs({ false, true }) do
		pen.shape(put({ { 7, 2 }, { 25, -10 }, { 22, 2 }, { 12, 7 } }, x, y, size, 0, flip), pen.hot)
		pen.shape(put({ { 4, 37 }, { 13, 35 }, { 9, 49 } }, x, y, size, 0, flip), pen.hot)
	end
end

local function hammer(pen, x, y, degrees, size)
	pen.shape(put({ { -4, -14 }, { 4, -14 }, { 4, 46 }, { -4, 46 } }, x, y, size, degrees), pen.pale, pen.steel)
	pen.shape(put({ { -29, -36 }, { -22, -42 }, { 22, -42 }, { 29, -36 }, { 29, -12 }, { 22, -6 }, { -22, -6 }, { -29, -12 } }, x, y, size, degrees), pen.glow, pen.deep)
	pen.shape(put({ { -8, -36 }, { 8, -36 }, { 8, -12 }, { -8, -12 } }, x, y, size, degrees), pen.hot, pen.gold)
end

local function ground(pen)
	pen.shape({ v2(3, 86), v2(18, 81), v2(13, 66), v2(30, 76), v2(35, 58), v2(50, 74), v2(66, 56), v2(69, 76), v2(88, 63), v2(81, 81), v2(97, 86), v2(80, 96), v2(20, 96) }, pen.glow, pen.deep)
	pen.shape({ v2(24, 88), v2(38, 81), v2(50, 85), v2(63, 80), v2(76, 88), v2(62, 93), v2(38, 93) }, pen.hot)
end

-- somebody running to the right
local function runner(pen, x, y, size, light, dark)
	pen.shape(put({ { 2, -20 }, { -14, -14 }, { -24, 2 }, { -16, 6 }, { -8, -4 }, { -8, 10 }, { -20, 28 }, { -36, 32 }, { -34, 42 }, { -12, 38 }, { 0, 20 }, { 12, 28 }, { 12, 46 }, { 24, 46 }, { 24, 20 }, { 10, 6 }, { 12, -6 }, { 24, 2 }, { 34, -6 }, { 28, -12 }, { 22, -8 }, { 14, -18 } }, x, y, size), light, dark)
	pen.disc(x + 10 * size, y - 32 * size, 10 * size, light)
end

local function moon(pen, x, y, reach, thick, degrees, light, dark)
	local points = {}
	for i = -7, 7 do
		local a = rad(i * 11.5)
		table.insert(points, v2(cos(a), sin(a)) * reach)
	end
	for i = 6, -6, -1 do
		local a = rad(i * 11.5)
		table.insert(points, v2(cos(a), sin(a)) * reach - v2(thick * cos(a * 1.1) ^ 0.7, 0))
	end
	pen.shape(place(points, x, y, degrees), light, dark)
end

---------------------------------------------------------------- the second skills
local DRAW = {}

DRAW.Warrior = {
	RustySword = function(pen) -- breath let go as wind
		gust(pen, 4, 66, 40, 15, pen.gold)
		gust(pen, 10, 80, 56, 12, pen.hot)
		gust(pen, 4, 56, 72, 12, pen.glow, true)
		pen.shape(star(20, 20, 15, 5, 4), pen.hot, pen.gold)
	end,
	IronSword = function(pen) -- a drop that boils
		flame(pen, 50, 38, 1.24, 0)
		pen.shape(put(DROP, 50, 62, 1), pen.hot, pen.gold)
		pen.shape(put(DROP, 50, 67, 0.62), pen.glow, pen.deep)
	end,
	SoldierSword = function(pen)
		shield(pen, 48, 52, 0.98)
		sword(pen, 50, 52, 52, 1)
	end,
	KnightBlade = function(pen) -- the sword raised before a crown of laurel
		for _, flip in ipairs({ false, true }) do
			for i = 0, 3 do
				local a = rad(58 - i * 32)
				pen.shape(put({ { -5, 0 }, { 4, -10 }, { 18, -14 }, { 14, 0 }, { 3, 7 } }, 50 + (flip and -1 or 1) * cos(a) * 30, 54 + sin(a) * 34, 1, (flip and 1 or -1) * (12 + i * 16), flip), i % 2 == 0 and pen.gold or pen.glow, pen.deep)
			end
		end
		sword(pen, 50, 56, 180, 0.94, pen.hot, pen.gold)
		sparks(pen, { { 50, 9, 12 } })
	end,
	RedcliffSword = function(pen) -- three cuts of claws
		for i, c in ipairs({ { 28, 20, 1 }, { 52, 8, 1.14 }, { 76, 20, 0.96 } }) do
			pen.shape(put({ { 6, 0 }, { 5, 26 }, { -4, 50 }, { -20, 74 }, { -10, 44 }, { -6, 22 } }, c[1], c[2], c[3]), i == 2 and pen.hot or pen.gold, pen.glow)
		end
		drop(pen, 78, 78, 0.5, 0)
	end,
	FrostFang = function(pen) -- wave of ice
		moon(pen, 34, 50, 52, 26, -16, pen.gold, pen.glow)
		moon(pen, 33, 51, 48, 13, -16, pen.hot, pen.gold)
		crystal(pen, 22, 94, 10, 42, -8)
		crystal(pen, 44, 96, 9, 32, 12)
		sparks(pen, { { 22, 22, 10 } })
	end,
	FlameEdge = function(pen) -- burning heart
		flame(pen, 34, 34, 0.86, -12, true)
		flame(pen, 66, 34, 0.86, 12)
		flame(pen, 50, 28, 0.8, 0)
		heart(pen, 50, 60, 0.94)
		pen.shape(put(FLAME, 50, 62, 0.5), pen.hot, pen.gold)
	end,
	StormCleaver = function(pen) -- boot on a bolt of lightning
		bolt(pen, 26, 58, 1, 30, pen.gold, pen.glow)
		boot(pen, 54, 48, 0.98, -10)
		rush(pen, { { 4, 26, 28, 22 }, { 2, 42, 24, 38 } }, pen.gold)
		bolt(pen, 80, 26, 0.5, 20, pen.hot, pen.gold)
	end,
	VoidReaper = function(pen) -- a sword that comes out of nowhere
		pen.ring(30, 50, 19, 44, 0, 18, pen.ink)
		pen.disc(30, 50, 14, pen.ink)
		pen.ring(30, 50, 19, 44, 0, 12, pen.glow)
		pen.ring(30, 50, 19, 44, 0, 4.5, pen.hot)
		sword(pen, 62, 50, -90, 1.24, pen.hot, pen.gold)
		rush(pen, { { 46, 24, 72, 24 }, { 46, 76, 80, 76 } })
	end,
	SolarBrand = function(pen) -- the sun that heals
		pen.shape(star(50, 50, 49, 31, 12), pen.glow, pen.deep)
		pen.shape(star(50, 50, 37, 29, 12, 15), pen.gold)
		pen.disc(50, 50, 25, pen.deep)
		cross(pen, 50, 50, 0.74)
	end,
	DragonFury = function(pen)
		flame(pen, 26, 38, 1, -18, true)
		flame(pen, 74, 38, 1, 18)
		face(pen, 50, 54, 0.92)
	end,
	CelestialEdge = function(pen) -- the star that rises on wings
		wing(pen, 60, 56, 0.76, -8)
		wing(pen, 40, 56, 0.76, 8, true)
		pen.shape({ v2(42, 98), v2(46, 62), v2(54, 62), v2(58, 98) }, pen.glow, pen.deep)
		pen.shape(star(50, 40, 32, 14, 5), pen.gold, pen.glow)
		pen.shape(star(50, 40, 16, 7, 5), pen.hot)
		sparks(pen, { { 18, 16, 9 }, { 84, 14, 9 } })
	end,
}

DRAW.Mage = {
	RustySword = function(pen) -- the flow around the orb
		for turn = 0, 1 do
			local points = {}
			for i = 0, 10 do
				local a = rad(turn * 180 - 72 + i * 13.5)
				points[i + 1] = v2(50 + cos(a) * 37, 50 + sin(a) * 37)
			end
			pen.line(points, 19, pen.ink)
			pen.line(points, 12, turn == 0 and pen.gold or pen.glow)
			local a = rad(turn * 180 + 80)
			pen.shape(place({ v2(-15, -5), v2(15, -5), v2(0, 19) }, 50 + cos(a) * 37, 50 + sin(a) * 37, turn * 180 + 84), turn == 0 and pen.gold or pen.glow)
		end
		pen.disc(50, 50, 17, pen.glow)
		pen.disc(47, 47, 10, pen.hot)
	end,
	IronSword = function(pen) -- the body stays behind
		runner(pen, 26, 48, 0.9, pen.deep)
		runner(pen, 42, 49, 0.94, pen.glow, pen.deep)
		runner(pen, 60, 50, 1, pen.hot, pen.gold)
	end,
	SoldierSword = function(pen) -- pane of light
		pen.shape(star(50, 50, 48, 41.6, 3, 0), pen.gold, pen.glow)
		pen.shape(star(50, 50, 37, 32, 3, 0), pen.night, pen.ink)
		for i = 0, 5 do
			local a = rad(i * 60)
			pen.shape(star(50 + cos(a) * 20, 50 + sin(a) * 20, 9.4, 8.2, 3, 0), i % 2 == 0 and pen.glow or pen.gold)
		end
		pen.shape(star(50, 50, 13, 11, 3, 0), pen.hot)
	end,
	KnightBlade = function(pen) -- light gathered in one gem
		for i = 0, 5 do
			local a = rad(i * 60 + 30)
			pen.shape(place({ v2(-7, 48), v2(7, 48), v2(0, 25) }, 50, 50, i * 60 + 30), i % 2 == 0 and pen.gold or pen.glow)
			if a > 7 then
				break
			end
		end
		pen.shape({ v2(34, 30), v2(66, 30), v2(78, 46), v2(50, 80), v2(22, 46) }, pen.glow, pen.deep)
		pen.shape({ v2(38, 34), v2(61, 34), v2(65, 46), v2(50, 68), v2(35, 46) }, pen.gold)
		pen.shape({ v2(40, 35), v2(50, 35), v2(50, 60), v2(37, 46) }, pen.hot)
	end,
	RedcliffSword = function(pen) -- seal signed with blood
		pen.disc(50, 50, 45, pen.glow)
		pen.disc(50, 50, 37, pen.ink)
		for _, w in ipairs({ { 7, pen.glow }, { 2.6, pen.gold } }) do
			pen.line({ v2(50, 14), v2(71, 79), v2(16, 39), v2(84, 39), v2(29, 79), v2(50, 14) }, w[1], w[2])
		end
		drop(pen, 50, 52, 0.72, 0)
	end,
	FrostFang = function(pen) -- crystals burst in every direction
		for i = 0, 7 do
			local a = rad(i * 45)
			crystal(pen, 50 + sin(a) * 9, 50 - cos(a) * 9, i % 2 == 0 and 10 or 7.5, i % 2 == 0 and 40 or 31, i * 45)
		end
		pen.shape(star(50, 50, 17, 10, 6), pen.hot, pen.gold)
	end,
	FlameEdge = function(pen) -- wall of fire over burning bricks
		flame(pen, 22, 46, 0.84, -6, true)
		flame(pen, 78, 46, 0.84, 6)
		flame(pen, 50, 40, 1.16, 0)
		for i, b in ipairs({ { 4, 70, 30 }, { 36, 70, 28 }, { 66, 70, 30 }, { 14, 84, 32 }, { 50, 84, 36 } }) do
			pen.shape({ v2(b[1], b[2]), v2(b[1] + b[3], b[2]), v2(b[1] + b[3], b[2] + 12), v2(b[1], b[2] + 12) }, i % 2 == 0 and pen.gold or pen.glow, pen.deep)
		end
	end,
	StormCleaver = function(pen) -- the orb that cannot hold any more
		for i = 0, 5 do
			local a = rad(i * 60 + 20)
			bolt(pen, 50 + cos(a) * 31, 50 + sin(a) * 31, 0.48, i * 60 + 104, i % 2 == 0 and pen.gold or pen.glow)
		end
		pen.disc(50, 50, 24, pen.glow)
		pen.disc(50, 50, 18, pen.night)
		bolt(pen, 50, 50, 0.44, 8, pen.hot, pen.gold)
	end,
	VoidReaper = function(pen) -- half of him is in the other world
		pen.shape({ v2(60, 2), v2(74, 26), v2(70, 50), v2(78, 74), v2(62, 98), v2(50, 76), v2(56, 50), v2(48, 26) }, pen.gold, pen.glow)
		pen.shape({ v2(61, 14), v2(68, 28), v2(64, 50), v2(71, 74), v2(62, 86), v2(56, 74), v2(61, 50), v2(54, 28) }, pen.ink)
		runner(pen, 36, 52, 1.02, pen.hot, pen.glow)
		for _, s in ipairs({ { 10, 30, 5 }, { 16, 50, 4 }, { 6, 66, 4.5 }, { 88, 40, 5 }, { 90, 62, 4 } }) do
			pen.shape(star(s[1], s[2], s[3] * 1.5, s[3], 2), pen.glow)
		end
	end,
	SolarBrand = function(pen) -- dawn over the circle
		for i = 0, 6 do
			pen.shape(place({ v2(-6, -26), v2(0, i % 2 == 0 and -54 or -44), v2(6, -26) }, 50, 58, -78 + i * 26), i % 2 == 0 and pen.gold or pen.glow)
		end
		pen.disc(50, 58, 23, pen.gold)
		pen.disc(48, 55, 14, pen.hot)
		pen.ring(50, 74, 45, 17, 0, 15, pen.ink)
		pen.ring(50, 74, 45, 17, 0, 9, pen.glow)
		pen.ring(50, 74, 45, 17, 0, 3.5, pen.hot)
		cross(pen, 50, 76, 0.36)
	end,
	DragonFury = function(pen) -- skin of scales
		local function scale(x, y, light, dark)
			pen.shape({ v2(x - 16, y - 14), v2(x + 16, y - 14), v2(x + 17, y + 6), v2(x, y + 22), v2(x - 17, y + 6) }, light, dark)
			pen.line({ v2(x, y - 8), v2(x, y + 10) }, 4.5, pen.hot)
		end
		for i, s in ipairs({ { 50, 77 }, { 34, 58 }, { 66, 58 }, { 18, 39 }, { 50, 39 }, { 82, 39 }, { 34, 20 }, { 66, 20 } }) do -- the upper ones lie over the lower
			local bright = i == 1 or i == 5 or i == 7
			scale(s[1], s[2], bright and pen.gold or pen.glow, bright and pen.glow or pen.deep)
		end
	end,
	CelestialEdge = function(pen) -- the clock of the stars
		pen.disc(50, 50, 45, pen.gold)
		pen.disc(50, 50, 38, pen.ink)
		for i = 0, 11 do
			local a = rad(i * 30)
			pen.line({ v2(50 + sin(a) * 30, 50 - cos(a) * 30), v2(50 + sin(a) * (i % 3 == 0 and 22 or 27), 50 - cos(a) * (i % 3 == 0 and 22 or 27)) }, i % 3 == 0 and 5.5 or 3.5, pen.glow)
		end
		pen.shape(place({ v2(-5, 6), v2(0, -32), v2(5, 6) }, 50, 50, -34), pen.hot, pen.gold)
		pen.shape(place({ v2(-5, 6), v2(0, -23), v2(5, 6) }, 50, 50, 62), pen.hot, pen.gold)
		pen.shape(star(50, 50, 13, 5, 4), pen.hot)
		sparks(pen, { { 14, 14, 13 }, { 88, 86, 12 } })
	end,
}

DRAW.Archer = {
	RustySword = function(pen) -- winged foot
		wing(pen, 36, 34, 0.72, 0, true)
		boot(pen, 58, 54, 1.02, -8)
	end,
	IronSword = function(pen)
		eye(pen, 50, 52, 0.94)
		pen.shape({ v2(2, 28), v2(30, 12), v2(66, 10), v2(97, 26), v2(66, 21), v2(32, 23) }, pen.glow, pen.deep)
		for i = 0, 3 do
			pen.line({ v2(50 + sin(rad(i * 90 + 45)) * 32, 52 - cos(rad(i * 90 + 45)) * 32), v2(50 + sin(rad(i * 90 + 45)) * 46, 52 - cos(rad(i * 90 + 45)) * 46) }, 6, pen.gold)
		end
	end,
	SoldierSword = function(pen) -- three in the time of one
		rush(pen, { { 2, 24, 30, 24 }, { 2, 50, 38, 50 }, { 2, 76, 30, 76 } })
		arrow(pen, 58, 24, -90, 1.32, pen.gold, pen.glow)
		arrow(pen, 58, 76, -90, 1.32, pen.gold, pen.glow)
		arrow(pen, 66, 50, -90, 1.6, pen.hot, pen.gold)
	end,
	KnightBlade = function(pen) -- the falcon leaps
		wing(pen, 34, 66, 1.14, -8, false, pen.gold, pen.glow)
		pen.shape(put({ { -30, 24 }, { -18, 4 }, { 4, -8 }, { 18, -8 }, { 30, 2 }, { 16, 6 }, { 2, 18 } }, 40, 74, 1, -14), pen.pale, pen.steel)
		pen.disc(56, 62, 3.4, pen.ink)
		rush(pen, { { 6, 28, 22, 12 }, { 4, 48, 24, 28 } })
	end,
	RedcliffSword = function(pen) -- paw of the hunter
		pen.shape(put({ { 0, -14 }, { -18, -6 }, { -28, 12 }, { -20, 28 }, { 0, 24 }, { 20, 28 }, { 28, 12 }, { 18, -6 } }, 50, 66, 1), pen.glow, pen.deep)
		for _, t in ipairs({ { 18, 46, -24 }, { 37, 28, -8 }, { 63, 28, 8 }, { 82, 46, 24 } }) do
			pen.shape(put({ { 0, -13 }, { -9, -2 }, { -8, 11 }, { 0, 15 }, { 8, 11 }, { 9, -2 } }, t[1], t[2], 1, t[3]), pen.glow, pen.deep)
			pen.shape(put({ { -5, -10 }, { 0, -25 }, { 5, -10 } }, t[1], t[2], 1, t[3]), pen.hot, pen.gold)
		end
		drop(pen, 50, 68, 0.42, 0)
	end,
	FrostFang = function(pen) -- jaws of ice around a crystal
		crystal(pen, 50, 72, 13, 62, 0)
		for _, flip in ipairs({ false, true }) do
			pen.shape(put({ { 4, 34 }, { 30, 28 }, { 44, 8 }, { 46, -20 }, { 34, -34 }, { 36, -20 }, { 24, -22 }, { 32, -4 }, { 18, -4 }, { 24, 10 }, { 8, 12 }, { 12, 22 } }, 50, 58, 1, 0, flip), pen.gold, pen.glow)
		end
		pen.disc(50, 88, 8, pen.steel)
	end,
	FlameEdge = function(pen) -- arrow on fire
		flame(pen, 40, 58, 1.24, -128)
		flame(pen, 28, 50, 0.7, -118, true)
		arrow(pen, 60, 38, -132, 1.72, pen.hot, pen.gold)
	end,
	StormCleaver = function(pen) -- whirlwind
		for i, r in ipairs({ { 50, 16, 43, 12 }, { 54, 36, 33, 10 }, { 47, 55, 24, 8 }, { 52, 72, 16, 6 }, { 49, 88, 9, 4 } }) do
			pen.ring(r[1], r[2], r[3], r[4], -4, 15, pen.ink)
			pen.ring(r[1], r[2], r[3], r[4], -4, 9, i % 2 == 0 and pen.gold or pen.glow)
		end
		bolt(pen, 70, 66, 0.72, 14, pen.hot, pen.gold)
		bolt(pen, 24, 70, 0.46, -10, pen.hot, pen.gold)
	end,
	VoidReaper = function(pen)
		hood(pen, 50, 50, 1)
	end,
	SolarBrand = function(pen) -- wings around the sun
		wing(pen, 56, 58, 0.86, -16)
		wing(pen, 44, 58, 0.86, 16, true)
		pen.shape(star(50, 54, 30, 18, 10), pen.glow, pen.deep)
		pen.disc(50, 54, 15, pen.gold)
		pen.disc(48, 52, 9, pen.hot)
	end,
	DragonFury = function(pen) -- an arrow whose head is the dragon, his body around the shaft
		for _, flip in ipairs({ false, true }) do
			pen.shape(put({ { 2, 78 }, { 16, 68 }, { 19, 84 }, { 5, 97 } }, 50, 0, 1, 0, flip), pen.gold, pen.glow)
		end
		pen.line({ v2(50, 40), v2(50, 95) }, 11, pen.ink)
		pen.line({ v2(50, 40), v2(50, 94) }, 5.5, pen.hot)
		for i, y in ipairs({ 82, 66 }) do -- the turns that pass in front
			local body = { v2(24, y - 1), v2(38, y + 3), v2(60, y - 4), v2(76, y - 13) }
			pen.line(body, 16 - i, pen.ink)
			pen.line(body, 10.5 - i, pen.glow)
			pen.line(body, 3.4, pen.gold)
		end
		face(pen, 50, 32, 0.66)
	end,
	CelestialEdge = function(pen) -- a bow made of stars
		local bow = { { 34, 8, 12 }, { 62, 20, 9 }, { 76, 48, 13 }, { 64, 78, 9 }, { 38, 93, 12 } }
		for _, w in ipairs({ { 11, pen.ink }, { 5, pen.glow } }) do
			for i = 1, 4 do
				pen.line({ v2(bow[i][1], bow[i][2]), v2(bow[i + 1][1], bow[i + 1][2]) }, w[1], w[2])
			end
			pen.line({ v2(34, 8), v2(20, 50), v2(38, 93) }, w[1] * 0.7, w[1] > 6 and pen.ink or pen.gold)
		end
		arrow(pen, 54, 50, -90, 1.4, pen.hot, pen.gold)
		for i, d in ipairs(bow) do
			pen.shape(star(d[1], d[2], d[3], d[3] * 0.38, 4), i % 2 == 1 and pen.gold or pen.hot, i % 2 == 1 and pen.glow or nil)
		end
	end,
}

DRAW.Tank = {
	RustySword = function(pen) -- the shield meets the floor
		ground(pen)
		pen.shape(star(50, 68, 34, 15, 9, 8), pen.hot, pen.gold)
		shield(pen, 50, 38, 0.82)
		pen.shape({ v2(50, 20), v2(59, 36), v2(50, 58), v2(41, 36) }, pen.gold, pen.glow)
	end,
	IronSword = function(pen) -- iron breastplate
		pen.shape(mirrored({ v2(50, 22), v2(38, 18), v2(30, 8), v2(10, 16), v2(6, 40), v2(20, 46), v2(24, 72), v2(34, 92), v2(50, 96) }), pen.pale, pen.steel)
		pen.line({ v2(50, 26), v2(50, 88) }, 5, pen.ink)
		pen.line({ v2(26, 50), v2(40, 58), v2(60, 58), v2(74, 50) }, 5, pen.ink)
		pen.line({ v2(33, 74), v2(67, 74) }, 5, pen.ink)
		pen.shape(star(50, 40, 15, 6, 4), pen.hot, pen.gold)
		sparks(pen, { { 88, 12, 11 }, { 12, 66, 9 } })
	end,
	SoldierSword = function(pen) -- all of them march
		boot(pen, 30, 60, 0.66, -8)
		boot(pen, 58, 66, 0.86, -8)
		for i = 0, 1 do
			pen.shape(put({ { -14, -16 }, { 0, -16 }, { 14, 0 }, { 0, 16 }, { -14, 16 }, { 0, 0 } }, 56 + i * 24, 20, 1), i == 1 and pen.hot or pen.gold, pen.glow)
		end
		rush(pen, { { 4, 18, 34, 18 } })
	end,
	KnightBlade = function(pen) -- royal standard
		pen.shape({ v2(18, 14), v2(25, 14), v2(27, 97), v2(20, 97) }, pen.pale, pen.steel)
		pen.shape({ v2(27, 16), v2(60, 12), v2(92, 20), v2(88, 44), v2(94, 72), v2(74, 60), v2(58, 74), v2(28, 66) }, pen.glow, pen.deep)
		pen.shape({ v2(40, 52), v2(38, 30), v2(48, 38), v2(58, 25), v2(67, 39), v2(78, 32), v2(74, 53) }, pen.gold, pen.hot)
		pen.shape(star(21, 10, 13, 5, 4), pen.hot, pen.gold)
	end,
	RedcliffSword = function(pen)
		heart(pen, 50, 54, 1.16)
		cross(pen, 50, 52, 0.7)
	end,
	FrostFang = function(pen) -- snow that rolls down
		pen.shape({ v2(3, 12), v2(34, 32), v2(62, 62), v2(97, 84), v2(97, 97), v2(3, 97) }, pen.glow, pen.deep)
		for _, b in ipairs({ { 30, 22, 15 }, { 52, 40, 20 }, { 78, 64, 16 }, { 82, 34, 9 }, { 58, 10, 8 } }) do
			pen.disc(b[1], b[2], b[3], pen.gold)
			pen.disc(b[1] - b[3] * 0.2, b[2] - b[3] * 0.22, b[3] * 0.64, pen.hot)
		end
		crystal(pen, 22, 96, 9, 34, -10)
		crystal(pen, 46, 97, 8, 26, 10)
	end,
	FlameEdge = function(pen) -- hammer out of the fire
		flame(pen, 34, 34, 1.06, -14, true)
		flame(pen, 70, 32, 1.06, 14)
		hammer(pen, 52, 50, -16, 1.06)
		sparks(pen, { { 14, 74, 10 }, { 86, 78, 12 } })
	end,
	StormCleaver = function(pen) -- shield charging with the thunder
		rush(pen, { { 2, 30, 34, 30, 7 }, { 2, 72, 36, 72, 7 } }, pen.gold)
		bolt(pen, 24, 52, 0.84, 78, pen.gold, pen.glow)
		shield(pen, 66, 50, 0.9)
		bolt(pen, 66, 49, 0.62, 8, pen.hot, pen.gold)
	end,
	VoidReaper = function(pen) -- body of nothing
		pen.ring(50, 46, 47, 15, -14, 13, pen.ink)
		pen.ring(50, 46, 47, 15, -14, 7, pen.gold)
		pen.shape(mirrored({ v2(50, 8), v2(38, 12), v2(33, 26), v2(37, 40), v2(16, 48), v2(6, 66), v2(8, 97), v2(50, 97) }), pen.glow, pen.deep)
		pen.shape(mirrored({ v2(50, 14), v2(41, 18), v2(38, 27), v2(42, 36), v2(50, 40) }), pen.ink)
		for _, flip in ipairs({ false, true }) do
			pen.shape(put({ { 3, 0 }, { 11, -5 }, { 9, 2 } }, 50, 27, 1, 0, flip), pen.hot)
		end
		pen.disc(50, 73, 15, pen.gold)
		pen.disc(50, 73, 11, pen.ink)
		pen.shape(star(50, 73, 9, 3, 4), pen.hot)
		pen.ring(50, 46, 47, 15, -14, 13, pen.ink, true)
		pen.ring(50, 46, 47, 15, -14, 7, pen.gold, true)
	end,
	SolarBrand = function(pen) -- golden temple
		pen.shape(star(50, 30, 30, 18, 10), pen.glow, pen.deep)
		pen.shape({ v2(50, 14), v2(94, 40), v2(6, 40) }, pen.gold, pen.glow)
		pen.disc(50, 32, 7, pen.hot)
		for _, x in ipairs({ 16, 38, 62, 84 }) do
			pen.shape({ v2(x - 6, 45), v2(x + 6, 45), v2(x + 6, 80), v2(x - 6, 80) }, pen.hot, pen.gold)
		end
		pen.shape({ v2(6, 82), v2(94, 82), v2(98, 95), v2(2, 95) }, pen.gold, pen.glow)
	end,
	DragonFury = function(pen) -- heart with horns and the eye of a dragon
		for _, flip in ipairs({ false, true }) do
			pen.shape(put({ { 16, -26 }, { 20, -46 }, { 42, -52 }, { 36, -36 }, { 40, -18 } }, 50, 56, 1, 0, flip), pen.hot, pen.gold)
		end
		heart(pen, 50, 60, 1.06)
		pen.shape(put({ { -30, -2 }, { 0, -17 }, { 30, -2 }, { 0, 13 } }, 50, 58, 1), pen.hot, pen.gold)
		pen.shape(put({ { 0, -15 }, { 6, -2 }, { 0, 11 }, { -6, -2 } }, 50, 58, 1), pen.ink)
	end,
	CelestialEdge = function(pen) -- the titan crowned by stars
		pen.shape(mirrored({ v2(50, 26), v2(36, 30), v2(32, 48), v2(36, 60), v2(14, 64), v2(3, 78), v2(5, 97), v2(50, 97) }), pen.glow, pen.deep)
		pen.shape(mirrored({ v2(50, 34), v2(42, 38), v2(41, 50), v2(50, 58) }), pen.ink)
		pen.line({ v2(43, 45), v2(57, 45) }, 5, pen.hot)
		pen.shape(star(50, 80, 14, 6, 5), pen.hot, pen.gold)
		for i, s in ipairs({ { 14, 44, 10 }, { 27, 20, 12 }, { 50, 10, 15 }, { 73, 20, 12 }, { 86, 44, 10 } }) do
			pen.shape(star(s[1], s[2], s[3], s[3] * 0.42, 5), i % 2 == 1 and pen.gold or pen.hot, pen.glow)
		end
	end,
}

for class, list in pairs(DRAW) do
	for id, draw in pairs(list) do
		Kit.define("skill/" .. class .. "/" .. id .. "2", SkillIcons.look(WeaponSkills.ElementOf[id]), draw)
	end
end

---------------------------------------------------------------- what is running
local BUFFS = {
	Power = { rgb(255, 84, 28), rgb(255, 206, 84), function(pen)
		flame(pen, 50, 46, 1.36, 0)
		sword(pen, 50, 56, 180, 0.94, pen.hot, pen.gold)
	end },
	Speed = { rgb(36, 206, 142), rgb(178, 255, 208), DRAW.Archer.RustySword },
	Haste = { rgb(244, 178, 20), rgb(255, 244, 130), function(pen)
		for i = 0, 1 do
			pen.shape(put({ { -22, -34 }, { 0, -34 }, { 24, 0 }, { 0, 34 }, { -22, 34 }, { 0, 0 } }, 32 + i * 38, 50, 1.14), i == 1 and pen.hot or pen.gold, pen.glow)
		end
	end },
	Steal = { rgb(224, 20, 58), rgb(255, 148, 150), function(pen)
		drop(pen, 50, 58, 1.02, 0)
		for _, flip in ipairs({ false, true }) do -- fangs over it
			pen.shape(put({ { 5, -44 }, { 38, -44 }, { 32, -24 }, { 24, 6 }, { 16, -22 } }, 50, 50, 1, 0, flip), pen.hot, pen.pale)
		end
	end },
	Regen = { rgb(48, 190, 74), rgb(168, 246, 140), function(pen)
		cross(pen, 50, 50, 1.6, pen.gold, pen.glow)
		cross(pen, 50, 50, 0.92, pen.hot)
	end },
	Immune = { rgb(255, 186, 28), rgb(255, 242, 150), function(pen)
		pen.shape({ v2(50, 3), v2(82, 22), v2(92, 56), v2(72, 88), v2(50, 97), v2(28, 88), v2(8, 56), v2(18, 22) }, pen.glow, pen.deep)
		pen.shape({ v2(50, 12), v2(74, 26), v2(50, 50), v2(26, 26) }, pen.hot)
		pen.shape({ v2(22, 32), v2(46, 54), v2(48, 86), v2(18, 56) }, pen.gold)
		pen.shape({ v2(78, 32), v2(54, 54), v2(52, 86), v2(82, 56) }, pen.gold, pen.glow)
	end },
	Hidden = { rgb(150, 60, 238), rgb(226, 162, 255), DRAW.Archer.VoidReaper },
	Guard = { rgb(52, 132, 246), rgb(168, 220, 255), function(pen)
		shield(pen, 50, 50, 1.1, pen.hot, pen.gold, pen.glow)
		pen.shape({ v2(50, 28), v2(62, 48), v2(50, 74), v2(38, 48) }, pen.hot, pen.gold)
	end },
}
BuffIcons.Colors = {}
for kind, look in pairs(BUFFS) do
	BuffIcons.Colors[kind] = look[1]
	Kit.define("buff/" .. kind, { glow = look[1], glowLight = look[2] }, look[3])
end

function BuffIcons.name(kind)
	return "buff/" .. kind
end

return BuffIcons
