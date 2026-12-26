-- The drawings of the 48 weapon skills and the marks of the ten elements, painted with
-- the brush of HudKit in the colours of the element. SkillCard shows them.
--   HudKit.picture(parent, SkillIcons.name(skill), props)     "skill/Mage/FlameEdge"
--   HudKit.picture(parent, "element/Fire", props)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WeaponSkills = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("WeaponSkills"))
local Kit = require(script.Parent:WaitForChild("HudKit"))

local SkillIcons = {}

local v2, rgb = Vector2.new, Color3.fromRGB
local Ink = Kit.Ink
local place, star, mirrored = Ink.place, Ink.star, Ink.mirrored

-- The light tone beside the colour of each element.
local LIGHT = {
	Steel = rgb(255, 232, 160), Royal = rgb(168, 216, 255), Blood = rgb(255, 138, 128), Ice = rgb(208, 246, 255), Fire = rgb(255, 212, 84),
	Storm = rgb(255, 244, 130), Void = rgb(236, 160, 255), Sun = rgb(255, 246, 180), Dragon = rgb(255, 176, 70), Star = rgb(255, 238, 160),
}
SkillIcons.Light = LIGHT
local DEEP = { Sun = rgb(206, 96, 14), Star = rgb(20, 104, 118) } -- a darkened yellow looks olive

---------------------------------------------------------------- pieces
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

-- its point at the lower end when degrees = 0, like the sword's
local function arrow(pen, x, y, degrees, size, light, dark)
	pen.shape(place(sized(Ink.arrow, size), x, y, degrees), light or pen.gold, dark or pen.glow)
end

-- half moon opening to the left when degrees = 0
local function moon(pen, x, y, reach, thick, degrees, light, dark)
	local points = {}
	for i = -7, 7 do
		local a = math.rad(i * 11.5)
		table.insert(points, v2(math.cos(a), math.sin(a)) * reach)
	end
	for i = 6, -6, -1 do
		local a = math.rad(i * 11.5)
		table.insert(points, v2(math.cos(a), math.sin(a)) * reach - v2(thick * math.cos(a * 1.1) ^ 0.7, 0))
	end
	pen.shape(place(points, x, y, degrees), light, dark)
end

local BOLT = { v2(10, -44), v2(-20, 6), v2(-3, 6), v2(-12, 44), v2(20, -10), v2(3, -10), v2(16, -44) }
local function bolt(pen, x, y, size, degrees, light, dark)
	pen.shape(place(sized(BOLT, size), x, y, degrees), light or pen.hot, dark)
end

local FLAME = { v2(-4, 30), v2(-20, 22), v2(-26, 4), v2(-18, -10), v2(-14, 0), v2(-10, -22), v2(4, -42), v2(4, -20), v2(14, -26), v2(14, -8), v2(24, -14), v2(26, 8), v2(18, 24), v2(4, 30) }
local function flame(pen, x, y, size, degrees)
	pen.shape(place(sized(FLAME, size), x, y, degrees), pen.glow, pen.deep)
	pen.shape(place(sized(FLAME, size * 0.62), x, y + size * 9, degrees), pen.gold)
	pen.shape(place(sized(FLAME, size * 0.32), x, y + size * 16, degrees), pen.hot)
end

local DROP = { v2(0, -40), v2(13, -12), v2(21, 8), v2(16, 25), v2(0, 32), v2(-16, 25), v2(-21, 8), v2(-13, -12) }
local function drop(pen, x, y, size, degrees)
	pen.shape(place(sized(DROP, size), x, y, degrees), pen.glow, pen.deep)
	pen.line(place(sized({ v2(-11, 8), v2(-7, 18), v2(1, 22) }, size), x, y, degrees), 5 * size, pen.gold)
end

-- cut crystal standing on (x, y)
local function crystal(pen, x, y, wide, tall, degrees)
	pen.shape(place({ v2(-wide * 0.6, 0), v2(-wide, -tall * 0.6), v2(0, -tall), v2(wide, -tall * 0.6), v2(wide * 0.6, 0) }, x, y, degrees), pen.gold, pen.glow)
	pen.shape(place({ v2(-wide * 0.42, -3), v2(-wide * 0.72, -tall * 0.6), v2(-wide * 0.05, -tall * 0.9), v2(-wide * 0.05, -3) }, x, y, degrees), pen.hot)
end

-- burst ground: jagged crown of stones along the foot
local function ground(pen)
	pen.shape({ v2(3, 82), v2(18, 77), v2(13, 60), v2(30, 72), v2(35, 52), v2(50, 70), v2(66, 50), v2(69, 72), v2(88, 58), v2(81, 77), v2(97, 82), v2(80, 93), v2(20, 93) }, pen.glow, pen.deep)
	pen.shape({ v2(24, 85), v2(38, 77), v2(50, 82), v2(63, 76), v2(76, 85), v2(62, 90), v2(38, 90) }, pen.hot)
end

local function sun(pen, x, y, radius, tips)
	pen.shape(star(x, y, radius * 1.75, radius * 1.12, tips or 12), pen.glow, pen.deep)
	pen.disc(x, y, radius, pen.gold)
	pen.disc(x - radius * 0.1, y - radius * 0.12, radius * 0.62, pen.hot)
end

local function sparks(pen, list)
	for _, s in ipairs(list) do
		pen.shape(star(s[1], s[2], s[3], s[3] * 0.3, 4), pen.hot)
	end
end

local function shield(pen, x, y, size, light, dark)
	local points = {}
	for i, p in ipairs(Ink.shield) do
		points[i] = v2(x, y) + (p - v2(50, 50)) * size
	end
	pen.shape(points, light or pen.gold, dark or pen.glow)
	local inner = {}
	for i, p in ipairs(Ink.shield) do
		inner[i] = v2(x, y) + (p - v2(50, 50)) * size * 0.7
	end
	pen.shape(inner, pen.night, pen.ink)
end

local function hammer(pen, x, y, degrees, size)
	pen.shape(place(sized({ v2(-4, -14), v2(4, -14), v2(4, 46), v2(-4, 46) }, size), x, y, degrees), pen.deep)
	pen.shape(place(sized({ v2(-29, -36), v2(-22, -42), v2(22, -42), v2(29, -36), v2(29, -12), v2(22, -6), v2(-22, -6), v2(-29, -12) }, size), x, y, degrees), pen.pale, pen.steel)
	pen.shape(place(sized({ v2(-8, -36), v2(8, -36), v2(8, -12), v2(-8, -12) }, size), x, y, degrees), pen.hot, pen.gold)
end

-- Dragon's head in profile, roaring to the right, inside about 90 x 80.
local function dragon(pen, x, y, size, flip, light, dark)
	local side = flip and -1 or 1
	local function put(points)
		local list = {}
		for i, p in ipairs(points) do
			list[i] = v2(x + p[1] * size * side, y + p[2] * size)
		end
		return list
	end
	light, dark = light or pen.glow, dark or pen.deep
	pen.shape(put({ { -12, -16 }, { -30, -30 }, { -46, -34 }, { -34, -22 }, { -26, -8 } }), pen.gold, pen.glow) -- horns
	pen.shape(put({ { 0, -20 }, { -14, -38 }, { -30, -46 }, { -20, -28 }, { -12, -14 } }), pen.gold, pen.glow)
	pen.shape(put({ { -28, 40 }, { -40, 22 }, { -34, 2 }, { -24, -14 }, { -2, -24 }, { 18, -20 }, { 34, -14 }, { 46, -14 }, { 48, -2 }, { 38, 4 }, { 14, 4 }, { 4, 10 }, { 12, 16 }, { 34, 20 }, { 42, 28 }, { 22, 34 }, { 2, 32 }, { -6, 42 } }), light, dark)
	for _, tooth in ipairs({ { 40, 3, 1 }, { 28, 4, 1 }, { 32, 20, -1 }, { 20, 18, -1 } }) do
		pen.shape(put({ { tooth[1] - 4, tooth[2] }, { tooth[1] + 4, tooth[2] }, { tooth[1], tooth[2] + 10 * tooth[3] } }), pen.hot)
	end
	pen.shape(put({ { 2, -12 }, { 16, -10 }, { 10, -4 } }), pen.hot) -- eye
	pen.line(put({ { -24, 26 }, { -20, 8 }, { -8, 2 } }), 4 * size, pen.gold)
end

-- Bird diving to the lower right, wings swept up.
local function bird(pen, crest)
	pen.shape({ v2(48, 52), v2(20, 44), v2(4, 18), v2(22, 26), v2(16, 6), v2(36, 20), v2(38, 4), v2(54, 24), v2(62, 40) }, pen.glow, pen.deep)
	pen.shape({ v2(56, 46), v2(60, 22), v2(82, 4), v2(80, 20), v2(96, 18), v2(86, 32), v2(97, 38), v2(78, 48), v2(66, 58) }, pen.glow, pen.deep)
	pen.shape({ v2(44, 40), v2(26, 34), v2(16, 22), v2(34, 30), v2(38, 18), v2(50, 34) }, pen.gold)
	pen.shape({ v2(66, 44), v2(70, 28), v2(80, 18), v2(80, 30), v2(86, 32), v2(74, 42) }, pen.gold)
	if crest then -- a tail of fire
		pen.shape({ v2(48, 48), v2(26, 58), v2(6, 54), v2(18, 66), v2(4, 76), v2(26, 74), v2(22, 90), v2(42, 72), v2(56, 58) }, pen.glow, pen.deep)
		pen.shape({ v2(46, 54), v2(28, 64), v2(20, 72), v2(34, 70), v2(50, 60) }, pen.hot)
	else
		pen.shape({ v2(46, 48), v2(26, 60), v2(16, 74), v2(32, 72), v2(36, 82), v2(54, 62) }, pen.gold, pen.glow)
	end
	pen.shape({ v2(46, 44), v2(60, 42), v2(74, 58), v2(84, 66), v2(82, 80), v2(94, 90), v2(76, 88), v2(62, 78), v2(46, 58) }, crest and pen.gold or pen.pale, crest and pen.glow or pen.steel)
	pen.shape({ v2(82, 80), v2(94, 90), v2(78, 87) }, pen.gold)
	pen.disc(74, 71, 3, pen.ink)
end

-- Spiral arms running into the middle.
local function spiral(pen, x, y, reach, arms, width, color, turn)
	for arm = 1, arms do
		local points = {}
		for i = 0, 14 do
			local t = i / 14
			local a = math.rad((turn or 0)) + arm / arms * math.pi * 2 + t * 3.6
			points[i + 1] = v2(x + math.cos(a) * reach * (1 - t * 0.78), y + math.sin(a) * reach * (1 - t * 0.78))
		end
		pen.line(points, width + 6, pen.ink)
		pen.line(points, width, color)
	end
end

local function rush(pen, list, color) -- speed strokes
	for _, r in ipairs(list) do
		pen.line({ v2(r[1], r[2]), v2(r[3], r[4]) }, 11, pen.ink)
		pen.line({ v2(r[1], r[2]), v2(r[3], r[4]) }, r[5] or 5, color or pen.glow)
	end
end

---------------------------------------------------------------- the skills
local DRAW = {}

DRAW.Warrior = {
	RustySword = function(pen)
		ground(pen)
		sword(pen, 48, 50, 14, 1.06)
	end,
	IronSword = function(pen)
		rush(pen, { { 4, 66, 40, 50 }, { 14, 88, 50, 72 }, { 6, 44, 30, 33 } })
		pen.shape({ v2(97, 14), v2(60, 60), v2(46, 34) }, pen.glow, pen.deep)
		sword(pen, 58, 42, -122, 1.15)
	end,
	SoldierSword = function(pen)
		for i = 0, 2 do
			local a = math.rad(i * 120 - 30)
			moon(pen, 50 + math.cos(a) * 6, 50 + math.sin(a) * 6, 42, 16, i * 120 - 30, i == 0 and pen.gold or pen.glow, pen.deep)
		end
		sword(pen, 50, 48, 38, 0.92)
	end,
	KnightBlade = function(pen)
		moon(pen, 40, 52, 54, 30, -28, pen.glow, pen.deep)
		moon(pen, 38, 53, 49, 17, -28, pen.hot, pen.gold)
		rush(pen, { { 6, 40, 38, 32 }, { 10, 76, 48, 62 } }, pen.gold)
	end,
	RedcliffSword = function(pen)
		pen.ring(50, 58, 45, 24, -12, 15, pen.ink)
		pen.ring(50, 58, 45, 24, -12, 9, pen.glow)
		drop(pen, 50, 46, 1.05, 0)
		pen.ring(50, 58, 45, 24, -12, 15, pen.ink, true)
		pen.ring(50, 58, 45, 24, -12, 9, pen.glow, true)
		pen.ring(50, 58, 45, 24, -12, 3.5, pen.hot, true)
	end,
	FrostFang = function(pen)
		crystal(pen, 24, 90, 11, 50, -24)
		crystal(pen, 76, 90, 11, 50, 24)
		crystal(pen, 36, 92, 12, 68, -9)
		crystal(pen, 66, 92, 12, 66, 10)
		crystal(pen, 51, 95, 15, 88, 1)
	end,
	FlameEdge = function(pen)
		flame(pen, 34, 60, 0.95, -52)
		rush(pen, { { 8, 92, 40, 72 } }, pen.gold)
		sword(pen, 60, 40, -132, 1.12)
	end,
	StormCleaver = function(pen)
		bolt(pen, 24, 50, 0.95, 16, pen.glow, pen.deep)
		bolt(pen, 78, 48, 0.95, -14, pen.glow, pen.deep)
		sword(pen, 50, 50, 0, 1.08)
		pen.line({ v2(42, 40), v2(54, 52), v2(46, 60), v2(56, 72) }, 5, pen.gold)
	end,
	VoidReaper = function(pen)
		spiral(pen, 50, 50, 46, 3, 7, pen.deep)
		pen.shape({ v2(58, 2), v2(66, 30), v2(74, 50), v2(62, 74), v2(44, 98), v2(36, 72), v2(27, 52), v2(38, 26) }, pen.gold, pen.glow)
		pen.shape({ v2(56, 14), v2(60, 36), v2(65, 50), v2(56, 70), v2(46, 86), v2(42, 66), v2(36, 52), v2(44, 32) }, pen.ink)
		sparks(pen, { { 50, 50, 13 }, { 86, 24, 9 }, { 15, 78, 9 } })
	end,
	SolarBrand = function(pen)
		ground(pen)
		sun(pen, 50, 40, 25)
		rush(pen, { { 18, 5, 26, 14 } }, pen.gold)
	end,
	DragonFury = function(pen)
		pen.shape(star(50, 52, 48, 30, 11, 6), pen.deep)
		dragon(pen, 48, 52, 0.92)
	end,
	CelestialEdge = function(pen)
		for _, s in ipairs({ { 22, 44, 0.66 }, { 80, 42, 0.66 }, { 49, 58, 0.92 } }) do
			pen.line({ v2(s[1] + 10, s[2] - 46 * s[3]), v2(s[1] + 4, s[2] - 10) }, 7, pen.glow)
			sword(pen, s[1], s[2], 12, s[3], pen.hot, pen.glow)
		end
		sparks(pen, { { 20, 80, 13 }, { 81, 80, 13 }, { 52, 8, 9 } })
	end,
}

DRAW.Mage = {
	RustySword = Ink.icons.Mage.Ability,
	IronSword = function(pen)
		for _, s in ipairs({ { 66, 24, 1 }, { 84, 58, 0.82 }, { 46, 66, 1.15 } }) do
			local x, y, k = s[1], s[2], s[3]
			pen.shape({ v2(x - 46 * k, y + 30 * k), v2(x - 8 * k, y - 11 * k), v2(x + 8 * k, y + 11 * k) }, pen.glow, pen.deep)
			pen.shape(star(x, y, 19 * k, 8 * k, 4, 20), pen.hot, pen.gold)
		end
	end,
	SoldierSword = function(pen)
		pen.shape({ v2(98, 2), v2(38, 74), v2(26, 62) }, pen.glow, pen.deep)
		pen.shape({ v2(94, 6), v2(38, 68), v2(32, 62) }, pen.hot)
		pen.ring(60, 40, 22, 8, 45, 9, pen.ink)
		pen.ring(60, 40, 22, 8, 45, 4.5, pen.gold)
		pen.disc(27, 73, 18, pen.glow)
		pen.disc(25, 71, 11, pen.hot)
	end,
	KnightBlade = function(pen)
		rush(pen, { { 2, 34, 34, 46 }, { 66, 42, 97, 14 }, { 68, 54, 98, 54 }, { 64, 62, 92, 90 } }, pen.gold)
		pen.shape({ v2(50, 6), v2(76, 32), v2(68, 78), v2(50, 95), v2(32, 78), v2(24, 32) }, pen.glow, pen.deep)
		pen.shape({ v2(50, 14), v2(66, 34), v2(50, 42), v2(34, 34) }, pen.hot)
		pen.shape({ v2(33, 40), v2(48, 48), v2(48, 84), v2(38, 74) }, pen.gold)
	end,
	RedcliffSword = function(pen)
		pen.shape(star(50, 50, 48, 33, 9, 12), pen.deep)
		for i = 0, 2 do
			local a = math.rad(i * 120 - 90)
			drop(pen, 50 + math.cos(a) * 28, 50 + math.sin(a) * 28, 0.5, i * 120 + 180)
		end
		pen.disc(50, 50, 19, pen.glow)
		pen.disc(47, 47, 12, pen.gold)
		pen.disc(45, 45, 6, pen.hot)
	end,
	FrostFang = function(pen)
		for i = 0, 2 do
			local function at(x, y)
				return place({ v2(x, y) }, 50, 50, i * 60)[1]
			end
			for _, w in ipairs({ { 14, pen.ink }, { 8, pen.glow }, { 3, pen.hot } }) do
				pen.line({ at(0, -45), at(0, 45) }, w[1], w[2])
				for _, end_ in ipairs({ -1, 1 }) do
					pen.line({ at(-13, end_ * 41), at(0, end_ * 27), at(13, end_ * 41) }, w[1] * 0.85, w[2])
				end
			end
		end
		pen.shape(star(50, 50, 18, 13, 6), pen.hot, pen.gold)
	end,
	FlameEdge = function(pen)
		pen.shape({ v2(97, 3), v2(82, 46), v2(64, 82), v2(20, 76), v2(18, 38), v2(54, 24), v2(48, 12), v2(72, 14) }, pen.glow, pen.deep)
		pen.shape({ v2(90, 10), v2(74, 46), v2(58, 74), v2(28, 66), v2(28, 46), v2(60, 32), v2(62, 22) }, pen.gold)
		pen.disc(38, 62, 27, pen.deep)
		pen.disc(43, 67, 19, pen.night)
		pen.line({ v2(24, 54), v2(36, 62), v2(32, 76), v2(46, 82) }, 5, pen.glow)
		pen.line({ v2(36, 62), v2(50, 56), v2(56, 66) }, 4, pen.gold)
	end,
	StormCleaver = function(pen)
		pen.ring(50, 26, 44, 14, 0, 14, pen.ink)
		pen.ring(50, 26, 44, 14, 0, 8, pen.glow)
		bolt(pen, 24, 60, 0.74, 8, pen.gold, pen.glow)
		bolt(pen, 78, 58, 0.74, -6, pen.gold, pen.glow)
		bolt(pen, 51, 54, 1.02, 0, pen.hot, pen.gold)
	end,
	VoidReaper = function(pen)
		pen.ring(50, 50, 47, 16, -20, 17, pen.ink)
		pen.ring(50, 50, 47, 16, -20, 11, pen.glow)
		pen.disc(50, 50, 28, pen.gold)
		pen.disc(50, 50, 23, pen.ink)
		pen.ring(50, 50, 47, 16, -20, 17, pen.ink, true)
		pen.ring(50, 50, 47, 16, -20, 11, pen.glow, true)
		pen.ring(50, 50, 47, 16, -20, 4, pen.hot, true)
		sparks(pen, { { 18, 18, 9 }, { 84, 84, 9 } })
	end,
	SolarBrand = function(pen)
		pen.shape(star(50, 50, 49, 20, 8), pen.glow, pen.deep)
		pen.shape(star(50, 50, 38, 20, 8, 22.5), pen.gold, pen.glow)
		pen.disc(50, 50, 19, pen.hot)
		pen.ring(50, 50, 44, 13, 24, 7, pen.ink)
		pen.ring(50, 50, 44, 13, 24, 3, pen.hot)
	end,
	DragonFury = function(pen)
		local body = {}
		for i = 0, 16 do
			local t = i / 16
			body[i + 1] = v2(6 + t * 56, 82 - t * 34 + math.sin(t * 7.4) * 15)
		end
		pen.line(body, 25, pen.ink)
		pen.line(body, 17, pen.deep)
		pen.line(body, 10, pen.glow)
		pen.line(body, 3.5, pen.gold)
		dragon(pen, 64, 36, 0.68)
	end,
	CelestialEdge = function(pen)
		local dots = { { 16, 30, 13 }, { 42, 14, 11 }, { 60, 42, 19 }, { 88, 28, 12 }, { 76, 72, 14 }, { 34, 66, 15 }, { 50, 92, 9 } }
		for _, w in ipairs({ { 10, pen.ink }, { 4.5, pen.glow } }) do
			for _, link in ipairs({ { 1, 2 }, { 2, 3 }, { 3, 4 }, { 3, 5 }, { 1, 6 }, { 6, 3 }, { 6, 7 }, { 7, 5 } }) do
				local a, b = dots[link[1]], dots[link[2]]
				pen.line({ v2(a[1], a[2]), v2(b[1], b[2]) }, w[1], w[2])
			end
		end
		for i, d in ipairs(dots) do
			pen.shape(star(d[1], d[2], d[3], d[3] * 0.38, 4), i % 2 == 1 and pen.gold or pen.hot, i % 2 == 1 and pen.glow or nil)
		end
	end,
}

DRAW.Archer = {
	RustySword = Ink.icons.Archer.Ability,
	IronSword = function(pen)
		pen.ring(62, 38, 25, 11, 48, 15, pen.ink)
		pen.ring(62, 38, 25, 11, 48, 9, pen.glow)
		rush(pen, { { 4, 76, 30, 56 }, { 24, 96, 46, 76 } })
		arrow(pen, 54, 46, -132, 1.75)
		pen.ring(62, 38, 25, 11, 48, 9, pen.gold, true)
	end,
	SoldierSword = function(pen)
		pen.shape(star(50, 62, 46, 20, 9, 8), pen.glow, pen.deep)
		pen.shape(star(50, 62, 25, 13, 9), pen.hot, pen.gold)
		for _, s in ipairs({ { 14, 26, 40 }, { 86, 28, -30 }, { 90, 84, 200 }, { 12, 86, 140 } }) do
			pen.shape(place({ v2(-7, 5), v2(2, -11), v2(8, 6) }, s[1], s[2], s[3]), pen.gold)
		end
		arrow(pen, 50, 32, 0, 1.15, pen.pale, pen.steel)
	end,
	KnightBlade = function(pen)
		bird(pen)
	end,
	RedcliffSword = function(pen)
		drop(pen, 32, 66, 0.86, 45)
		rush(pen, { { 58, 92, 74, 70 } }, pen.glow)
		arrow(pen, 58, 42, -132, 1.7, pen.gold, pen.glow)
		sparks(pen, { { 18, 24, 9 } })
	end,
	FrostFang = function(pen)
		crystal(pen, 26, 94, 14, 62, -30)
		crystal(pen, 78, 94, 14, 62, 26)
		crystal(pen, 52, 96, 21, 74, 0)
		arrow(pen, 50, 44, 0, 1.6, pen.pale, pen.steel)
	end,
	FlameEdge = function(pen)
		bird(pen, true)
	end,
	StormCleaver = function(pen)
		bolt(pen, 22, 56, 0.8, 14, pen.glow, pen.deep)
		bolt(pen, 82, 44, 0.8, 14, pen.glow, pen.deep)
		for _, s in ipairs({ { 38, 34, 1.05 }, { 66, 62, 1.25 } }) do
			pen.line({ v2(s[1] + 9, s[2] - 40), v2(s[1] + 4, s[2] - 12) }, 5, pen.gold)
			arrow(pen, s[1], s[2], 14, s[3], pen.hot, pen.gold)
		end
	end,
	VoidReaper = function(pen)
		pen.shape(star(50, 50, 49, 33, 12), pen.deep)
		pen.shape({ v2(3, 50), v2(24, 30), v2(50, 21), v2(76, 30), v2(97, 50), v2(76, 70), v2(50, 79), v2(24, 70) }, pen.gold, pen.glow)
		pen.disc(50, 50, 21, pen.ink)
		pen.ring(50, 50, 15, 15, 0, 5, pen.glow)
		pen.shape({ v2(50, 34), v2(56, 50), v2(50, 66), v2(44, 50) }, pen.hot)
	end,
	SolarBrand = function(pen)
		sun(pen, 50, 32, 21)
		pen.shape({ v2(39, 98), v2(42, 60), v2(58, 60), v2(61, 98) }, pen.glow, pen.deep)
		arrow(pen, 50, 52, 180, 1.6, pen.hot, pen.gold)
	end,
	DragonFury = function(pen)
		dragon(pen, 32, 24, 0.48)
		dragon(pen, 30, 78, 0.48)
		dragon(pen, 62, 52, 0.72)
	end,
	CelestialEdge = function(pen)
		spiral(pen, 50, 50, 47, 2, 13, pen.deep, 20)
		spiral(pen, 50, 50, 47, 2, 6, pen.glow, 20)
		pen.disc(50, 50, 14, pen.gold)
		pen.shape(star(50, 50, 21, 7, 4), pen.hot)
		sparks(pen, { { 20, 18, 11 }, { 84, 26, 8 }, { 82, 84, 11 }, { 18, 74, 8 } })
	end,
}

DRAW.Tank = {
	RustySword = Ink.icons.Tank.Ability,
	IronSword = function(pen)
		rush(pen, { { 2, 28, 40, 28 }, { 2, 50, 34, 50, 7 }, { 6, 74, 42, 74 } })
		shield(pen, 62, 50, 0.92)
		pen.shape({ v2(48, 40), v2(66, 40), v2(66, 30), v2(84, 50), v2(66, 70), v2(66, 60), v2(48, 60) }, pen.hot, pen.gold)
	end,
	SoldierSword = function(pen)
		for i, reach in ipairs({ 46, 34, 22 }) do
			for _, side in ipairs({ -1, 1 }) do
				local points = {}
				for step = -5, 5 do
					local a = math.rad(step * 9)
					points[step + 6] = v2(50 + side * (8 + math.cos(a) * reach), 50 + math.sin(a) * reach)
				end
				pen.line(points, 12, pen.ink)
				pen.line(points, 6, i == 2 and pen.gold or pen.glow)
			end
		end
		shield(pen, 50, 50, 0.7)
		pen.shape(star(50, 48, 14, 6, 5), pen.hot, pen.gold)
	end,
	KnightBlade = function(pen)
		moon(pen, 50, 50, 46, 15, 200, pen.glow, pen.deep)
		for i = 0, 5 do
			pen.disc(20 + i * 6.4, 88 - i * 7.4, 3.6, pen.pale)
		end
		pen.shape(star(65, 36, 33, 21, 9, 10), pen.gold, pen.glow)
		pen.disc(65, 36, 17, pen.steel)
		pen.disc(61, 31, 9, pen.hot)
	end,
	RedcliffSword = function(pen)
		ground(pen)
		hammer(pen, 48, 62, 180, 0.98)
	end,
	FrostFang = function(pen)
		crystal(pen, 20, 88, 13, 66, -14)
		crystal(pen, 80, 88, 13, 66, 14)
		crystal(pen, 50, 70, 17, 68, 0)
		shield(pen, 50, 64, 0.68)
		pen.shape({ v2(50, 48), v2(58, 62), v2(50, 80), v2(42, 62) }, pen.hot)
	end,
	FlameEdge = function(pen)
		flame(pen, 50, 46, 1.35, 0)
		shield(pen, 50, 66, 0.62)
		pen.shape({ v2(50, 52), v2(58, 64), v2(50, 82), v2(42, 64) }, pen.hot, pen.gold)
	end,
	StormCleaver = function(pen)
		bolt(pen, 26, 58, 0.9, 20, pen.glow, pen.deep)
		bolt(pen, 80, 58, 0.9, -14, pen.gold, pen.glow)
		hammer(pen, 50, 50, 24, 1.02)
	end,
	VoidReaper = function(pen)
		for i = 0, 7 do -- everything falls inwards
			pen.shape(place({ v2(-9, -49), v2(0, -43), v2(9, -49), v2(0, -24) }, 50, 50, i * 45), i % 2 == 0 and pen.gold or pen.glow, pen.deep)
		end
		pen.disc(50, 50, 22, pen.glow)
		pen.disc(50, 50, 16, pen.ink)
		pen.shape(star(50, 50, 11, 3.5, 4), pen.hot)
	end,
	SolarBrand = function(pen)
		sun(pen, 50, 42, 26, 14)
		shield(pen, 50, 64, 0.68)
		pen.line({ v2(33, 66), v2(42, 57), v2(50, 54), v2(58, 57), v2(67, 66) }, 5, pen.gold)
		pen.line({ v2(50, 60), v2(50, 80) }, 5, pen.hot)
	end,
	DragonFury = function(pen)
		ground(pen)
		pen.shape({ v2(34, 66), v2(30, 44), v2(38, 30), v2(62, 30), v2(70, 44), v2(66, 66) }, pen.glow, pen.deep)
		for _, c in ipairs({ { 32, 62, 14 }, { 50, 68, 0 }, { 68, 62, -14 } }) do -- claws
			pen.shape(place({ v2(-9, -14), v2(9, -14), v2(7, 6), v2(0, 24), v2(-7, 6) }, c[1], c[2], c[3]), pen.hot, pen.gold)
		end
		pen.shape({ v2(38, 32), v2(40, 4), v2(60, 4), v2(62, 32) }, pen.glow, pen.deep)
		pen.line({ v2(41, 14), v2(50, 18), v2(59, 14) }, 4, pen.gold)
		pen.line({ v2(41, 26), v2(50, 30), v2(59, 26) }, 4, pen.gold)
	end,
	CelestialEdge = function(pen)
		pen.ring(50, 52, 47, 17, -16, 13, pen.ink)
		pen.ring(50, 52, 47, 17, -16, 7, pen.glow)
		shield(pen, 50, 50, 0.84)
		pen.shape(star(50, 48, 24, 10, 5), pen.hot, pen.gold)
		pen.ring(50, 52, 47, 17, -16, 13, pen.ink, true)
		pen.ring(50, 52, 47, 17, -16, 7, pen.glow, true)
		sparks(pen, { { 10, 64, 14 }, { 90, 38, 14 }, { 64, 72, 11 } })
	end,
}

---------------------------------------------------------------- the elements
local MARK = {
	Steel = function(pen)
		sword(pen, 50, 52, 38, 1.2)
	end,
	Royal = function(pen)
		pen.shape({ v2(28, 14), v2(72, 14), v2(94, 40), v2(50, 94), v2(6, 40) }, pen.glow, pen.deep)
		pen.shape({ v2(33, 22), v2(66, 22), v2(74, 40), v2(50, 78), v2(26, 40) }, pen.gold)
	end,
	Blood = function(pen)
		drop(pen, 50, 54, 1.3, 0)
	end,
	Ice = DRAW.Mage.FrostFang,
	Fire = function(pen)
		flame(pen, 50, 56, 1.3, 0)
	end,
	Storm = function(pen)
		bolt(pen, 50, 50, 1.08, 0, pen.gold, pen.glow)
	end,
	Void = function(pen)
		pen.disc(50, 50, 42, pen.glow)
		pen.disc(50, 50, 31, pen.ink)
		pen.shape(star(50, 50, 26, 8, 4), pen.gold)
	end,
	Sun = function(pen)
		sun(pen, 50, 50, 27, 10)
	end,
	Dragon = function(pen)
		dragon(pen, 50, 52, 1)
	end,
	Star = function(pen)
		pen.shape(star(50, 54, 48, 21, 5), pen.gold, pen.glow)
		pen.shape(star(50, 54, 24, 11, 5), pen.hot)
	end,
}

function SkillIcons.look(element)
	return { glow = WeaponSkills.Elements[element].Color, glowLight = LIGHT[element], deep = DEEP[element] }
end

function SkillIcons.name(skill)
	return "skill/" .. skill.Class .. "/" .. skill.Id
end

for class, list in pairs(DRAW) do
	for id, draw in pairs(list) do
		Kit.define("skill/" .. class .. "/" .. id, SkillIcons.look(WeaponSkills.ElementOf[id]), draw)
	end
end
for element, draw in pairs(MARK) do
	Kit.define("element/" .. element, SkillIcons.look(element), draw)
end

return SkillIcons
