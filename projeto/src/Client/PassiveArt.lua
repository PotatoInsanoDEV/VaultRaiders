--!optimize 2
-- Paintings of the passive tree: node plates, living branches, the night sky behind them
-- and one inked icon per node. Everything is painted once, a few milliseconds per frame,
-- and shared by every picture that asks for it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local PaintKit = require(Modules:WaitForChild("PaintKit"))
local PassiveTree = require(Modules:WaitForChild("PassiveTree"))

local PassiveArt = {}

local rgb, v2 = Color3.fromRGB, Vector2.new
local noise, clamp, abs, sqrt, sin, cos = math.noise, math.clamp, math.abs, math.sqrt, math.sin, math.cos
local TAU = math.pi * 2
local BLACK, WHITE, INK = Color3.new(), Color3.new(1, 1, 1), rgb(13, 9, 16)
local HOT = rgb(255, 253, 240)

-- colour, light and deep shade of a branch, or of the VIP nodes
local TONES = { Vip = { glow = rgb(255, 184, 48), light = rgb(255, 238, 160), deep = rgb(84, 34, 128), night = rgb(38, 14, 64) } }
for id, branch in pairs(PassiveTree.Branches) do
	TONES[id] = { glow = branch.Color, light = branch.Light, deep = branch.Color:Lerp(BLACK, 0.55), night = branch.Color:Lerp(INK, 0.78) }
end
PassiveArt.Tones = TONES

---------------------------------------------------------------- painting
local SLICE = 0.004 -- seconds of painting per frame

-- shade(x, y) -> r, g, b, alpha (0 to 1) for every pixel
local function shadeAll(canvas, shade)
	local pixels, width = canvas.pixels, canvas.width
	local started = os.clock()
	for y = 0, canvas.height - 1 do
		for x = 0, width - 1 do
			local r, g, b, a = shade(x + 0.5, y + 0.5)
			local at = (y * width + x) * 4
			buffer.writeu8(pixels, at, clamp(r * 255, 0, 255) // 1)
			buffer.writeu8(pixels, at + 1, clamp(g * 255, 0, 255) // 1)
			buffer.writeu8(pixels, at + 2, clamp(b * 255, 0, 255) // 1)
			buffer.writeu8(pixels, at + 3, clamp(a * 255, 0, 255) // 1)
		end
		if os.clock() - started > SLICE then
			task.wait()
			started = os.clock()
		end
	end
end

-- Hard colour bands by distance to the edge: { start, colour, alpha }, from outside in.
local function ramp(bands)
	return function(d)
		local first = bands[1]
		local r, g, b, a = first[2].R, first[2].G, first[2].B, 0
		for _, band in ipairs(bands) do
			local k = clamp(d - band[1] + 0.5, 0, 1)
			if k <= 0 then
				break
			end
			local color = band[2]
			r, g, b, a = r + (color.R - r) * k, g + (color.G - g) * k, b + (color.B - b) * k, a + ((band[3] or 1) - a) * k
		end
		return r, g, b, a
	end
end

---------------------------------------------------------------- plates of the nodes
-- Outline of each branch's plates: a ring of wind, a clover, a war shield.
local PLATE = 136
local OUTLINES = {
	Reach = function(angle)
		return 49 + 1.6 * sin(angle * 9)
	end,
	Luck = function(angle)
		return 46.5 + 5 * abs(cos(angle * 2)) ^ 0.6
	end,
	Damage = function(angle)
		local part = (angle / TAU * 6) % 1 - 0.5
		return 45.5 / cos(part * TAU / 6) - 1.5
	end,
	Vip = function(angle)
		local part = abs((angle / TAU * 8) % 1 * 2 - 1)
		return 44 + 8.5 * part ^ 1.6
	end,
}

local function plate(kind, full)
	local tone, outline = TONES[kind], OUTLINES[kind]
	local color = ramp({
		{ -13, tone.deep, 0.14 }, { -8, tone.glow, 0.34 }, { -3.5, INK }, { 0, tone.deep }, { 1.2, tone.glow }, { 3, HOT }, { 5.4, tone.light }, { 7, tone.glow }, { 8.6, tone.deep }, { 10.5, INK },
	})
	local dark, lit = full and tone.deep or INK, full and tone.glow or tone.night
	return function(x, y)
		local dx, dy = x - PLATE / 2, y - PLATE / 2
		local radius = sqrt(dx * dx + dy * dy)
		local d = outline(math.atan2(dy, dx) + math.pi / 2) - radius
		local r, g, b, a = color(d)
		if d > 11 then
			local mark = noise((x + y) * 0.02, (x - y) * 0.16, 3.5) -- dry bristles across the plate
			local k = clamp((d - 11) / 1.5, 0, 1)
			local low = dx * 0.45 + dy + noise(x * 0.05, y * 0.05, 8.5) * 14
			local tint = low > 13 and dark or lit
			if mark > 0.16 then
				tint = tint:Lerp(full and tone.light or tone.glow, full and 0.24 or 0.1)
			elseif mark < -0.24 then
				tint = tint:Lerp(INK, 0.4)
			end
			if full and d < 13.5 and dx + dy < 0 then
				tint = tone.light
			end
			r, g, b = r + (tint.R - r) * k, g + (tint.G - g) * k, b + (tint.B - b) * k
		end
		return r, g, b, a
	end
end

---------------------------------------------------------------- branches between the nodes
local VINE_W, VINE_H, VINE_BOW = 256, 80, 11
PassiveArt.Bow = VINE_BOW / VINE_H -- how far its middle rises, in heights

-- half the thickness along the branch (u from 0 to 1)
local BODIES = {
	Reach = function(u) -- smooth as a gust, with a second ribbon around it
		return 7.5 - 2 * u, 15 * sin(u * TAU * 1.5) * sin(u * math.pi)
	end,
	Luck = function(u) -- buds open along it
		local bud = abs((u * 5) % 1 * 2 - 1)
		return 5.6 - u + 5.5 * math.max(0, 1 - bud * 2.6) ^ 0.7
	end,
	Damage = function(u) -- thorns
		local thorn = (u * 6) % 1
		return 5.2 - u + 8 * math.max(0, thorn < 0.8 and thorn - 0.3 or (1 - thorn) * 2.5) ^ 1.2 * 1.7
	end,
	Vip = function(u)
		local gem = abs((u * 3) % 1 * 2 - 1)
		return 4 + 7 * math.max(0, 1 - gem * 4.5)
	end,
}

local function vine(kind)
	local tone, body = TONES[kind], BODIES[kind]
	local color = ramp({ { -11, tone.glow, 0.12 }, { -6, tone.glow, 0.3 }, { -2.6, INK }, { 0, tone.deep }, { 1, tone.glow }, { 2.8, tone.light }, { 4.6, HOT } })
	return function(x, y)
		local u = clamp((x - 12) / (VINE_W - 24), 0, 1)
		local middle = VINE_H / 2 - VINE_BOW * sin(u * math.pi) + noise(u * 7, 3.5, 1.5) * 3 * sin(u * math.pi)
		local half, second = body(u)
		half += noise(u * 16, 9.5, 2.5) * 1.1
		local d = half - abs(y - middle)
		if second then
			d = math.max(d, 3.4 - abs(y - middle - second) * 0.8)
		end
		d = math.min(d, x - 3, VINE_W - 3 - x)
		return color(d)
	end
end

---------------------------------------------------------------- sky
local SKY_W, SKY_H = 400, 225

-- Brush strokes of ink bursting out of the core, in the colour of the branch that grows there.
local function sky()
	local base = rgb(12, 8, 20)
	local tints = { TONES.Reach.glow, rgb(255, 128, 24), TONES.Damage.glow }
	return function(x, y)
		local dx, dy = (x / SKY_W - 0.39) * 1.78, 0.93 - y / SKY_H
		local far = sqrt(dx * dx + dy * dy)
		local angle = math.atan2(dx, math.max(dy, -0.05) + 0.05) -- 0 straight up
		local stroke = noise(angle * 5.5, far * 0.9, 1.5) + noise(angle * 17, far * 1.7, 4.5) * 0.45
		local tone = 0.05 + 0.09 * clamp((stroke + 0.14) * 9, 0, 1) + 0.12 * clamp((stroke - 0.12) * 11, 0, 1) + 0.1 * clamp((stroke - 0.36) * 14, 0, 1)
		tone *= clamp(1.35 - far * 0.85, 0.12, 1)
		local side = clamp(angle * 1.15, -1, 1)
		local tint = tints[2]:Lerp(side < 0 and tints[1] or tints[3], abs(side) ^ 0.6)
		return base.R + tint.R * tone, base.G + tint.G * tone, base.B + tint.B * tone, 1
	end
end

---------------------------------------------------------------- icons
-- Drawn in a 100 x 100 space: bold shapes, ink around, two hard tones and a lit edge.
local ICON = 96

local function place(points, x, y, degrees, size)
	local c, s = cos(math.rad(degrees or 0)) * (size or 1), sin(math.rad(degrees or 0)) * (size or 1)
	local list = {}
	for i, p in ipairs(points) do
		list[i] = v2(x + p.X * c - p.Y * s, y + p.X * s + p.Y * c)
	end
	return list
end

local function star(x, y, outer, inner, tips, degrees)
	local list = {}
	for i = 0, tips * 2 - 1 do
		local angle, reach = math.rad((degrees or 0) - 90) + i * math.pi / tips, i % 2 == 0 and outer or inner
		list[i + 1] = v2(x + cos(angle) * reach, y + sin(angle) * reach)
	end
	return list
end

local function mirrored(points)
	local list = table.clone(points)
	for i = #points, 1, -1 do
		table.insert(list, v2(100 - points[i].X, points[i].Y))
	end
	return list
end

-- moon-shaped blow around the origin, its back towards +X
local function crescent(radius, thick)
	local list = {}
	for i = 0, 10 do
		local angle = math.rad(-75 + i * 15)
		table.insert(list, v2(cos(angle) * radius, sin(angle) * radius))
	end
	for i = 9, 1, -1 do
		local angle = math.rad(-75 + i * 15)
		local reach = radius - thick * sin(i / 10 * math.pi)
		table.insert(list, v2(cos(angle) * reach, sin(angle) * reach))
	end
	return list
end

local BLADE = { v2(-7, -30), v2(-9, 8), v2(-5, 16), v2(0, 36), v2(5, 16), v2(9, 8), v2(7, -30) }
local GUARD = { v2(-19, -40), v2(-9, -34), v2(9, -34), v2(19, -40), v2(14, -26), v2(-14, -26) }
local GRIP = { v2(-3.5, -52), v2(3.5, -52), v2(3.5, -34), v2(-3.5, -34) }
local GEM = { v2(0, -44), v2(26, -14), v2(0, 44), v2(-26, -14) }
local HEART = { v2(0, 34), v2(-20, 16), v2(-31, -2), v2(-28, -20), v2(-14, -27), v2(0, -16), v2(14, -27), v2(28, -20), v2(31, -2), v2(20, 16) }
local HEAD = { v2(0, -48), v2(17, -27), v2(7, -28), v2(7, -15), v2(-7, -15), v2(-7, -28), v2(-17, -27) } -- arrow pointing out
local CROWN = { v2(-40, -22), v2(-21, -4), v2(0, -34), v2(21, -4), v2(40, -22), v2(31, 26), v2(-31, 26) }

local ICONS = {}

function ICONS.ReachRoot(pen)
	for i, radius in ipairs({ 44, 31 }) do
		pen.arc(50, 50, radius, -48, 48, 11, i == 1 and pen.glow or pen.light)
		pen.arc(50, 50, radius, 132, 228, 11, i == 1 and pen.glow or pen.light)
	end
	pen.shape(star(50, 50, 24, 9, 4), pen.hot, pen.light)
end

function ICONS.ReachStep(pen)
	pen.shape({ v2(42, 30), v2(4, 8), v2(12, 28), v2(2, 32), v2(14, 45), v2(6, 50), v2(24, 60), v2(42, 58) }, pen.hot, pen.light)
	pen.shape({ v2(36, 14), v2(62, 12), v2(62, 46), v2(88, 60), v2(94, 78), v2(34, 78), v2(38, 48) }, pen.glow, pen.deep)
	pen.shape({ v2(32, 78), v2(95, 78), v2(94, 90), v2(32, 90) }, pen.light, pen.glow)
	pen.line({ v2(42, 28), v2(58, 27) }, 5, pen.light)
end

function ICONS.ReachWave(pen)
	pen.shape(PaintKit.curve({ v2(4, 90), v2(8, 52), v2(30, 20), v2(62, 10), v2(88, 26), v2(94, 48), v2(78, 36), v2(60, 40), v2(52, 56), v2(62, 74), v2(96, 90) }, 4), pen.glow, pen.deep)
	pen.line(PaintKit.curve({ v2(16, 80), v2(20, 54), v2(38, 30), v2(62, 21), v2(80, 27) }, 4), 7, pen.light)
	pen.line(PaintKit.curve({ v2(33, 82), v2(35, 60), v2(48, 42) }, 4), 5, pen.hot)
	pen.disc(80, 60, 6, pen.hot)
	pen.disc(92, 70, 3.5, pen.light)
end

function ICONS.ReachArm(pen)
	pen.arc(30, 70, 58, -84, -48, 7, pen.glow)
	pen.arc(30, 70, 58, -42, -6, 7, pen.glow)
	pen.stick(v2(8, 92), v2(64, 36), 9, pen.light)
	pen.shape(place({ v2(0, -44), v2(16, -8), v2(9, 8), v2(-9, 8), v2(-16, -8) }, 66, 34, 45), pen.hot, pen.glow)
	pen.line({ v2(88, 12), v2(66, 34) }, 4, pen.deep)
end

function ICONS.ReachMind(pen)
	pen.shape({ v2(26, 18), v2(74, 18), v2(72, 34), v2(56, 50), v2(72, 66), v2(74, 82), v2(26, 82), v2(28, 66), v2(44, 50), v2(28, 34) }, pen.deep, pen.night)
	pen.shape({ v2(34, 28), v2(66, 28), v2(50, 47) }, pen.light)
	pen.shape({ v2(32, 79), v2(50, 58), v2(68, 79) }, pen.hot, pen.light)
	pen.shape({ v2(18, 7), v2(82, 7), v2(82, 20), v2(18, 20) }, pen.glow, pen.deep)
	pen.shape({ v2(18, 80), v2(82, 80), v2(82, 93), v2(18, 93) }, pen.glow, pen.deep)
end

function ICONS.ReachWind(pen)
	pen.shape(place(crescent(44, 20), 26, 66, -38), pen.deep)
	pen.shape(place(crescent(46, 20), 36, 58, -38), pen.glow, pen.deep)
	pen.shape(place(crescent(48, 22), 48, 49, -38), pen.hot, pen.light)
end

function ICONS.ReachSky(pen)
	for turn = 0, 3 do
		pen.shape(place(HEAD, 50, 50, turn * 90), turn % 3 == 0 and pen.light or pen.glow, pen.glow)
	end
	pen.disc(50, 50, 14, pen.hot)
	pen.disc(50, 50, 7, pen.glow)
end

function ICONS.ReachFlow(pen)
	for i, row in ipairs({ { 52, 86, 7, 5 }, { 44, 73, 14, 7 }, { 54, 58, 22, 9 }, { 45, 40, 32, 11 }, { 52, 20, 43, 13 } }) do
		pen.oval(row[1], row[2], row[3], row[4], i % 2 == 0 and pen.glow or pen.light)
		pen.oval(row[1] + row[3] * 0.12, row[2] - row[4] * 0.1, row[3] * 0.62, row[4] * 0.42, i == 5 and pen.night or pen.deep)
	end
	pen.shape(star(86, 58, 12, 4, 4), pen.hot)
end

function ICONS.ReachSea(pen)
	pen.disc(50, 50, 43, pen.night)
	pen.disc(62, 34, 15, pen.hot)
	pen.disc(55, 30, 12, pen.night)
	pen.shape({ v2(9, 60), v2(20, 48), v2(30, 57), v2(42, 46), v2(54, 57), v2(67, 47), v2(78, 57), v2(91, 52), v2(86, 73), v2(68, 88), v2(50, 92), v2(30, 88), v2(14, 74) }, pen.glow, pen.deep)
	pen.line({ v2(18, 72), v2(30, 65), v2(42, 73), v2(54, 65), v2(68, 73), v2(80, 66) }, 5, pen.light)
end

function ICONS.ReachEcho(pen)
	for i, row in ipairs({ { 20, 78, 13, 7 }, { 37, 62, 21, 8 }, { 60, 40, 33, 11 } }) do
		pen.arc(row[1], row[2], row[3], 0, 360, row[4], i == 1 and pen.deep or i == 2 and pen.glow or pen.light)
	end
	pen.shape(star(60, 40, 27, 9, 4), pen.hot, pen.light)
end

local function wing(pen, side, x)
	for i, feather in ipairs({ v2(84, 4), v2(86, 26), v2(76, 47), v2(58, 66) }) do
		local tip, root = v2(x + side * feather.X, 4 + feather.Y), v2(x + side * 6, 40 + i * 9)
		pen.shape({ root, root:Lerp(tip, 0.45) + v2(0, -9), tip, root:Lerp(tip, 0.55) + v2(side * 2, 10), root + v2(0, 9) }, i % 2 == 0 and pen.glow or pen.light, pen.glow)
	end
end
function ICONS.ReachVipWind(pen)
	wing(pen, 1, 8)
	pen.disc(14, 62, 10, pen.hot)
end

function ICONS.ReachVipTrail(pen)
	for i, foot in ipairs({ v2(28, 62), v2(66, 30) }) do
		pen.oval(foot.X, foot.Y, 13, 19, i == 1 and pen.glow or pen.light)
		pen.oval(foot.X - 4, foot.Y + 30, 9, 9, i == 1 and pen.glow or pen.light)
	end
	pen.shape(star(82, 80, 16, 5, 4), pen.hot)
	pen.shape(star(24, 20, 13, 4, 4), pen.hot)
	pen.shape(star(56, 90, 8, 3, 4), pen.light)
end

function ICONS.LuckRoot(pen)
	pen.line(PaintKit.curve({ v2(50, 50), v2(58, 74), v2(76, 94) }, 5), 14, pen.ink)
	pen.line(PaintKit.curve({ v2(50, 50), v2(58, 74), v2(76, 94) }, 5), 7, pen.deep)
	for turn = 0, 3 do
		local angle = math.rad(turn * 90 + 45)
		local x, y = 50 + sin(angle) * 25, 46 - cos(angle) * 25
		pen.shape(place(HEART, x, y, turn * 90 + 45, 0.72), pen.light, pen.glow)
		pen.line({ v2(50, 46), v2(50 + sin(angle) * 28, 46 - cos(angle) * 28) }, 4, pen.hot)
	end
end

function ICONS.LuckPurse(pen)
	pen.shape({ v2(24, 8), v2(38, 14), v2(50, 7), v2(62, 14), v2(76, 8), v2(64, 34), v2(36, 34) }, pen.glow, pen.deep)
	pen.shape(PaintKit.curve({ v2(37, 32), v2(16, 54), v2(12, 78), v2(28, 93), v2(72, 93), v2(88, 78), v2(84, 54), v2(63, 32) }, 4), pen.glow, pen.deep)
	pen.stick(v2(33, 33), v2(67, 33), 7, pen.hot)
	pen.disc(50, 66, 18, pen.light)
	pen.shape(star(50, 66, 13, 5, 4), pen.deep)
end

function ICONS.LuckNose(pen)
	pen.stick(v2(20, 90), v2(60, 32), 9, pen.deep)
	pen.shape(place(PaintKit.curve({ v2(-48, 16), v2(-30, -8), v2(0, -17), v2(30, -8), v2(48, 16), v2(26, 4), v2(0, 0), v2(-26, 4) }, 3), 60, 30, 35), pen.light, pen.glow)
	pen.shape(place(GEM, 78, 76, 12, 0.42), pen.hot, pen.glow)
	pen.shape(star(28, 26, 12, 4, 4), pen.hot)
end

function ICONS.LuckMidas(pen)
	for i = 1, 4 do
		local x, y = 50 + (i % 2 == 0 and 5 or -4), 98 - i * 15
		pen.oval(x, y, 36, 13, pen.deep)
		pen.oval(x, y - 6, 36, 13, i == 4 and pen.light or pen.glow)
	end
	pen.oval(55, 32, 24, 7, pen.glow)
	pen.shape(star(74, 18, 17, 5, 4), pen.hot)
	pen.shape(star(22, 24, 10, 3, 4), pen.hot)
end

function ICONS.LuckPupil(pen)
	pen.shape({ v2(4, 28), v2(50, 38), v2(96, 28), v2(96, 86), v2(50, 95), v2(4, 86) }, pen.glow, pen.deep)
	for side = 0, 1 do
		local function at(x, y)
			return v2(side == 0 and x or 100 - x, y)
		end
		pen.shape({ at(12, 20), at(34, 20), at(49, 32), at(49, 85), at(32, 76), at(12, 76) }, pen.hot, pen.light)
		pen.line({ at(19, 36), at(33, 37), at(41, 42) }, 4, pen.deep)
		pen.line({ at(19, 50), at(33, 51), at(41, 56) }, 4, pen.deep)
	end
	pen.shape(star(50, 15, 16, 5, 4), pen.light)
end

function ICONS.LuckChest(pen)
	pen.shape(star(50, 40, 47, 17, 9), pen.hot, pen.light)
	pen.shape({ v2(12, 30), v2(20, 12), v2(80, 12), v2(88, 30), v2(84, 40), v2(16, 40) }, pen.glow, pen.deep)
	pen.shape({ v2(12, 56), v2(88, 56), v2(84, 92), v2(16, 92) }, pen.glow, pen.deep)
	pen.line({ v2(28, 60), v2(29, 89) }, 6, pen.light)
	pen.line({ v2(72, 60), v2(71, 89) }, 6, pen.light)
	pen.shape({ v2(41, 52), v2(59, 52), v2(59, 70), v2(50, 77), v2(41, 70) }, pen.hot, pen.light)
end

function ICONS.LuckStar(pen)
	pen.shape({ v2(97, 3), v2(76, 62), v2(62, 52), v2(56, 40), v2(38, 24) }, pen.deep)
	pen.shape({ v2(93, 7), v2(68, 58), v2(45, 34) }, pen.glow)
	pen.shape(star(38, 62, 37, 16, 5, -14), pen.light, pen.glow)
	pen.shape(star(38, 62, 18, 8, 5, -14), pen.hot)
	pen.shape(star(82, 80, 12, 4, 4), pen.hot)
end

function ICONS.LuckMemory(pen)
	pen.shape({ v2(24, 18), v2(78, 18), v2(78, 80), v2(24, 80) }, pen.hot, pen.light)
	pen.oval(51, 17, 36, 9, pen.glow)
	pen.oval(51, 83, 36, 9, pen.glow)
	pen.line({ v2(34, 38), v2(66, 38) }, 5, pen.deep)
	pen.line({ v2(34, 51), v2(60, 51) }, 5, pen.deep)
	pen.shape(star(60, 62, 14, 5, 4), pen.glow)
end

function ICONS.LuckTwin(pen)
	for i, spot in ipairs({ v2(34, 54), v2(66, 46) }) do
		pen.shape(place(GEM, spot.X, spot.Y, i == 1 and -8 or 8), i == 1 and pen.glow or pen.light, i == 1 and pen.deep or pen.glow)
		pen.shape(place({ v2(0, -36), v2(12, -13), v2(0, 14), v2(-14, -13) }, spot.X, spot.Y, i == 1 and -8 or 8), i == 1 and pen.light or pen.hot)
	end
	pen.shape(star(88, 84, 12, 4, 4), pen.hot)
	pen.shape(star(12, 14, 12, 4, 4), pen.hot)
end

local function die(pen, x, y, size, degrees, bright)
	local function at(px, py)
		return place({ v2(px, py) }, x, y, degrees, size)[1]
	end
	local top, left, right, middle, low = at(0, -30), at(-27, -15), at(27, -15), at(0, 0), at(0, 32)
	pen.shape({ top, right, middle, left }, pen.hot)
	pen.shape({ left, middle, low, at(-27, 16) }, bright and pen.light or pen.glow)
	pen.shape({ right, middle, low, at(27, 16) }, bright and pen.glow or pen.deep)
	for _, spot in ipairs({ at(0, -15), at(-19, 0), at(-8, 16), at(9, 16), at(19, 0) }) do
		pen.dot(spot.X, spot.Y, 4 * size, pen.ink)
	end
end
function ICONS.LuckSecond(pen)
	die(pen, 32, 64, 0.95, -14)
	die(pen, 66, 36, 1.12, 12, true)
	pen.shape(star(84, 82, 14, 4, 4), pen.hot)
	pen.shape(star(18, 18, 14, 4, 4), pen.hot)
end

function ICONS.LuckVipTithe(pen)
	pen.disc(50, 50, 43, pen.glow)
	pen.disc(50, 50, 34, pen.light)
	pen.shape(place(CROWN, 50, 52, 0, 0.62), pen.hot, pen.glow)
end

function ICONS.LuckVipCrown(pen)
	pen.shape({ v2(24, 46), v2(76, 46), v2(76, 72), v2(50, 84), v2(24, 72) }, pen.glow, pen.deep)
	pen.shape({ v2(50, 14), v2(97, 38), v2(50, 62), v2(3, 38) }, pen.light, pen.glow)
	pen.line({ v2(50, 38), v2(86, 46), v2(86, 70) }, 5, pen.hot)
	pen.disc(86, 76, 7, pen.hot)
end

function ICONS.DamageRoot(pen)
	pen.shape(PaintKit.curve({ v2(54, 3), v2(64, 26), v2(84, 40), v2(88, 66), v2(72, 90), v2(48, 96), v2(24, 88), v2(12, 64), v2(20, 38), v2(33, 50), v2(38, 26) }, 3), pen.glow, pen.deep)
	pen.shape(PaintKit.curve({ v2(54, 36), v2(68, 56), v2(70, 74), v2(52, 88), v2(32, 78), v2(30, 62), v2(42, 64) }, 3), pen.light)
	pen.shape({ v2(53, 58), v2(60, 72), v2(50, 84), v2(42, 74) }, pen.hot)
end

function ICONS.DamageFist(pen)
	pen.shape(star(50, 52, 49, 33, 11), pen.deep)
	pen.shape({ v2(18, 32), v2(34, 24), v2(66, 24), v2(82, 32), v2(84, 60), v2(72, 86), v2(34, 86), v2(18, 64) }, pen.light, pen.glow)
	for x = 34, 67, 16 do
		pen.line({ v2(x, 27), v2(x, 52) }, 4, pen.ink)
	end
	pen.shape({ v2(16, 52), v2(56, 50), v2(62, 58), v2(56, 68), v2(26, 70) }, pen.hot, pen.light)
end

function ICONS.DamageEye(pen)
	pen.arc(50, 50, 43, 0, 360, 7, pen.glow)
	for turn = 0, 3 do
		pen.shape(place({ v2(-4, -50), v2(4, -50), v2(2.5, -31), v2(-2.5, -31) }, 50, 50, turn * 90), pen.light)
	end
	pen.shape(PaintKit.curve({ v2(14, 50), v2(32, 35), v2(50, 30), v2(68, 35), v2(86, 50), v2(68, 65), v2(50, 70), v2(32, 65) }, 3), pen.hot, pen.light)
	pen.disc(50, 50, 15, pen.glow)
	pen.shape({ v2(50, 36), v2(54, 50), v2(50, 64), v2(46, 50) }, pen.ink)
end

function ICONS.DamageCut(pen)
	for i = 1, 3 do
		local x = 8 + i * 21
		pen.shape({ v2(x + 24, 4 + i * 3), v2(x + 10, 48), v2(x - 18, 92 + i), v2(x - 7, 44) }, i == 2 and pen.hot or pen.light, pen.glow)
	end
	pen.shape({ v2(80, 74), v2(90, 86), v2(80, 96), v2(70, 86) }, pen.glow)
end

function ICONS.DamageHunter(pen)
	pen.shape(mirrored({ v2(50, 34), v2(32, 34), v2(18, 26), v2(12, 4), v2(2, 28), v2(10, 48), v2(26, 56) }), pen.glow, pen.deep)
	pen.shape(mirrored({ v2(50, 20), v2(32, 26), v2(22, 46), v2(27, 66), v2(36, 70), v2(36, 88), v2(50, 92) }), pen.hot, pen.light)
	pen.shape(mirrored({ v2(45, 58), v2(31, 46), v2(31, 60), v2(39, 66) }), pen.deep)
	pen.line({ v2(50, 66), v2(50, 73) }, 5, pen.ink)
	pen.line({ v2(43, 80), v2(43, 90) }, 4, pen.ink)
	pen.line({ v2(57, 80), v2(57, 90) }, 4, pen.ink)
end

function ICONS.DamageTwin(pen)
	for side = -1, 1, 2 do
		pen.shape(place(BLADE, 50 - side * 5, 46, 180 + side * 42, 1.15), side == 1 and pen.hot or pen.light, pen.glow)
		pen.shape(place(GUARD, 50 - side * 5, 46, 180 + side * 42, 1.15), pen.glow, pen.deep)
		pen.shape(place(GRIP, 50 - side * 5, 46, 180 + side * 42, 1.15), pen.deep)
	end
	pen.shape(star(50, 38, 15, 5, 4), pen.hot)
end

function ICONS.DamageBurst(pen)
	pen.shape(star(50, 50, 49, 24, 11, 8), pen.deep)
	pen.shape(star(50, 50, 40, 20, 11, 8), pen.glow)
	pen.shape(star(50, 50, 28, 14, 8), pen.light)
	pen.shape({ v2(58, 18), v2(34, 54), v2(48, 54), v2(40, 86), v2(68, 44), v2(53, 44) }, pen.hot)
end

function ICONS.DamageForm(pen)
	pen.shape({ v2(50, 0), v2(60, 18), v2(76, 6), v2(78, 28), v2(97, 26), v2(86, 48), v2(98, 62), v2(82, 70), v2(74, 92), v2(50, 98), v2(26, 92), v2(18, 70), v2(2, 62), v2(14, 48), v2(3, 26), v2(22, 28), v2(24, 6), v2(40, 18) }, pen.glow, pen.deep)
	pen.shape(mirrored({ v2(50, 30), v2(30, 38), v2(26, 58), v2(36, 80), v2(50, 88) }), pen.ink)
	pen.shape(mirrored({ v2(47, 60), v2(30, 48), v2(32, 59), v2(42, 64) }), pen.hot)
	pen.line({ v2(40, 76), v2(50, 72), v2(60, 76) }, 4, pen.light)
end

function ICONS.DamageHeart(pen)
	pen.shape({ v2(24, 40), v2(22, 14), v2(36, 24), v2(48, 2), v2(58, 22), v2(74, 10), v2(78, 40) }, pen.light, pen.glow)
	pen.shape(place(PaintKit.curve({ v2(0, 40), v2(-30, 12), v2(-38, -8), v2(-28, -26), v2(-10, -24), v2(0, -12), v2(10, -24), v2(28, -26), v2(38, -8), v2(30, 12), v2(0, 40) }, 2), 50, 56), pen.glow, pen.deep)
	pen.line({ v2(54, 44), v2(44, 58), v2(56, 66), v2(48, 82) }, 5, pen.hot)
	pen.line({ v2(24, 44), v2(22, 54), v2(28, 64) }, 6, pen.light)
end

function ICONS.DamageBlood(pen)
	pen.shape(PaintKit.curve({ v2(50, 3), v2(62, 30), v2(80, 54), v2(80, 76), v2(64, 94), v2(36, 94), v2(20, 76), v2(20, 54), v2(38, 30), v2(50, 3) }, 3), pen.glow, pen.deep)
	pen.line(PaintKit.curve({ v2(32, 58), v2(30, 72), v2(40, 84) }, 4), 7, pen.light)
	pen.shape({ v2(98, 12), v2(58, 58), v2(2, 88), v2(44, 46) }, pen.hot, pen.light)
	pen.shape(star(52, 50, 20, 6, 4, 10), pen.hot)
end

function ICONS.DamageVipHunt(pen)
	pen.arc(24, 32, 15, 80, 280, 7, pen.glow)
	pen.arc(76, 32, 15, -100, 100, 7, pen.glow)
	pen.shape(mirrored({ v2(50, 10), v2(22, 10), v2(26, 42), v2(42, 60), v2(44, 74), v2(50, 74) }), pen.light, pen.glow)
	pen.shape({ v2(28, 74), v2(72, 74), v2(78, 92), v2(22, 92) }, pen.glow, pen.deep)
	pen.shape(star(50, 34, 17, 7, 5), pen.hot)
end

function ICONS.DamageVipGlow(pen)
	pen.shape(star(50, 48, 48, 33, 16), pen.light, pen.glow)
	pen.disc(50, 48, 30, pen.hot)
	pen.shape({ v2(18, 96), v2(24, 70), v2(40, 60), v2(60, 60), v2(76, 70), v2(82, 96) }, pen.deep, pen.ink)
	pen.shape({ v2(50, 20), v2(65, 34), v2(62, 54), v2(50, 64), v2(38, 54), v2(35, 34) }, pen.deep, pen.ink)
end

function ICONS.Lock(pen)
	pen.arc(50, 40, 21, 170, 370, 12, pen.light)
	pen.shape({ v2(20, 42), v2(80, 42), v2(76, 92), v2(24, 92) }, pen.light, pen.glow)
	pen.disc(50, 62, 8, pen.ink)
	pen.shape({ v2(46, 62), v2(54, 62), v2(56, 80), v2(44, 80) }, pen.ink)
end

function ICONS.Crown(pen)
	pen.shape(place(CROWN, 50, 48, 0, 1.12), pen.light, pen.glow)
	pen.shape({ v2(16, 74), v2(84, 74), v2(82, 88), v2(18, 88) }, pen.glow, pen.deep)
	for i, spot in ipairs({ v2(6, 22), v2(50, 9), v2(94, 22) }) do
		pen.disc(spot.X, spot.Y, i == 2 and 7 or 5, pen.hot)
	end
	pen.shape(place(GEM, 50, 58, 0, 0.3), pen.hot)
end

-- there is more this way
function ICONS.More(pen)
	for i = 0, 1 do
		pen.shape({ v2(50, 8 + i * 38), v2(92, 44 + i * 38), v2(92, 60 + i * 38), v2(50, 28 + i * 38), v2(8, 60 + i * 38), v2(8, 44 + i * 38) }, i == 0 and pen.hot or pen.light)
	end
end

-- the tree itself, with one fruit of each branch
function ICONS.Tree(pen)
	pen.shape(PaintKit.curve({ v2(30, 97), v2(43, 80), v2(42, 62), v2(22, 48), v2(14, 34), v2(28, 42), v2(43, 50), v2(45, 26), v2(50, 8), v2(55, 26), v2(57, 50), v2(72, 42), v2(86, 34), v2(78, 48), v2(58, 62), v2(57, 80), v2(70, 97) }, 3), pen.hot, pen.light)
	for i, id in ipairs(PassiveTree.Order) do
		local x, y = 50 + (i - 2) * 33, i == 2 and 21 or 36
		pen.disc(x, y, i == 2 and 16 or 13, TONES[id].glow)
		pen.dot(x - 4, y - 5, 5.5, TONES[id].light)
	end
end

local LOCK = { glow = rgb(122, 112, 138), light = rgb(196, 188, 210), deep = rgb(60, 52, 74), night = rgb(34, 28, 44) }

local function newPen(canvas, tone)
	local k = ICON / 100
	local pen = { hot = HOT, light = tone.light, glow = tone.glow, deep = tone.deep, night = tone.night, ink = INK }
	local started = os.clock()
	local function breathe()
		if os.clock() - started > SLICE then
			task.wait()
			started = os.clock()
		end
	end
	-- lit on the upper left, `dark` on the lower right, one ink line around everything
	function pen.shape(points, color, dark)
		local n, px, py = #points, {}, {}
		local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
		for i, p in ipairs(points) do
			local x, y = p.X * k, p.Y * k
			px[i], py[i] = x, y
			x0, y0, x1, y1 = math.min(x0, x), math.min(y0, y), math.max(x1, x), math.max(y1, y)
		end
		local split = (x0 + x1) * 0.28 + (y0 + y1) * 0.55
		local lit = color:Lerp(WHITE, 0.45)
		local ink, inside = 3.4 * k, 0
		canvas:fill(x0 - 5, y0 - 5, x1 + 5, y1 + 5, function(x, y)
			local best, sign, j = math.huge, 1, n
			for i = 1, n do
				local ax, ay, bx, by = px[i], py[i], px[j], py[j]
				local ex, ey, wx, wy = bx - ax, by - ay, x - ax, y - ay
				local h = clamp((wx * ex + wy * ey) / math.max(ex * ex + ey * ey, 1e-9), 0, 1)
				local dx, dy = wx - ex * h, wy - ey * h
				best = math.min(best, dx * dx + dy * dy)
				local up, down, left = y >= ay, y < by, ex * wy > ey * wx
				if (up and down and left) or (not up and not down and not left) then
					sign = -sign
				end
				j = i
			end
			inside = -sign * sqrt(best)
			return -inside - ink
		end, function(x, y)
			local tint = dark and x * 0.5 + y > split and dark or color
			if inside > 0.6 and inside < 2.6 and x * 0.8 + y < split * 0.86 then
				tint = lit
			end
			return inside >= 0.5 and tint or INK:Lerp(tint, clamp(inside + 0.5, 0, 1))
		end)
		breathe()
	end
	function pen.oval(x, y, rx, ry, color)
		canvas:ellipse(x * k, y * k, (rx + 3.4) * k, (ry + 3.4) * k, INK)
		canvas:ellipse(x * k, y * k, rx * k, ry * k, color)
		breathe()
	end
	function pen.disc(x, y, radius, color)
		pen.oval(x, y, radius, radius, color)
	end
	function pen.dot(x, y, radius, color)
		canvas:ellipse(x * k, y * k, radius * k, radius * k, color)
	end
	function pen.line(points, width, color)
		local list = {}
		for i, p in ipairs(points) do
			list[i] = p * k
		end
		canvas:stroke(list, width * k, color)
		breathe()
	end
	-- line with ink around it
	function pen.stick(from, to, width, color)
		pen.line({ from, to }, width + 7, INK)
		pen.line({ from, to }, width, color)
	end
	function pen.arc(x, y, radius, from, to, width, color)
		local points = {}
		local steps = math.ceil((to - from) / 14)
		for i = 0, steps do
			local angle = math.rad(from + (to - from) * i / steps)
			points[i + 1] = v2(x + cos(angle) * radius, y + sin(angle) * radius)
		end
		pen.line(points, width + 7, INK)
		pen.line(points, width, color)
	end
	return pen
end

---------------------------------------------------------------- what can be asked for
local TEXTURES = {
	sky = { SKY_W, SKY_H, sky },
	-- soft light, any colour
	halo = { 96, 96, function()
		return function(x, y)
			local far = sqrt((x - 48) ^ 2 + (y - 48) ^ 2) / 47
			return 1, 1, 1, far < 1 and (1 - far) ^ 1.8 or 0
		end
	end },
	-- broken ring that turns around whatever can be learnt, any colour
	ring = { 160, 160, function()
		return function(x, y)
			local dx, dy = x - 80, y - 80
			local radius = sqrt(dx * dx + dy * dy)
			local part = (math.atan2(dy, dx) / TAU * 4) % 1
			local tip = clamp(math.min(part, 0.72 - part) * radius * TAU / 4 * 0.5, 0, 4) -- pointed ends
			local d = tip - abs(radius - 71)
			return 1, 1, 1, clamp(d + 0.5, 0, 1)
		end
	end },
}
for kind in pairs(TONES) do
	TEXTURES["plate/" .. kind] = { PLATE, PLATE, function()
		return plate(kind, false)
	end }
	TEXTURES["full/" .. kind] = { PLATE, PLATE, function()
		return plate(kind, true)
	end }
	TEXTURES["vine/" .. kind] = { VINE_W, VINE_H, function()
		return vine(kind)
	end }
end

local function painted(name)
	local texture = TEXTURES[name]
	if texture then
		return PaintKit.texture("passives/" .. name, texture[1], texture[2], nil, function(canvas)
			shadeAll(canvas, texture[3]())
		end)
	end
	local id = string.sub(name, 6) -- "icon/..."
	local node = PassiveTree.Get(id)
	local tone = node and TONES[node.Vip and "Vip" or node.Branch] or id == "Lock" and LOCK or TONES.Luck
	return PaintKit.texture("passives/" .. name, ICON, ICON, nil, function(canvas)
		ICONS[id](newPen(canvas, tone))
	end)
end

-- ImageLabel with one of the paintings; calls ready() when it can be seen.
function PassiveArt.picture(parent, name, props, ready)
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency, image.BorderSizePixel, image.Size = 1, 0, UDim2.fromScale(1, 1)
	for key, value in pairs(props or {}) do
		image[key] = value
	end
	image.Parent = parent
	PassiveArt.set(image, name, ready)
	return image
end

-- Puts another painting into the ImageLabel; the last one asked for wins.
local wanted = setmetatable({}, { __mode = "k" })
function PassiveArt.set(image, name, ready)
	if wanted[image] == name then
		return
	end
	wanted[image] = name
	task.spawn(function()
		local ok, content = pcall(painted, name)
		if not ok then
			warn("[PassiveArt] " .. tostring(content))
		elseif wanted[image] == name then
			image.ImageContent = content
			if ready then
				ready()
			end
		end
	end)
end

-- Paints everything, one after the other, so that the tree opens finished. Yields.
function PassiveArt.warm()
	local names = { "icon/Tree", "sky", "halo", "ring" }
	for _, kind in ipairs({ "Reach", "Luck", "Damage", "Vip" }) do
		for _, what in ipairs({ "plate/", "full/", "vine/" }) do
			table.insert(names, what .. kind)
		end
	end
	for _, id in ipairs({ "Lock", "Crown", "More" }) do
		table.insert(names, "icon/" .. id)
	end
	for _, node in ipairs(PassiveTree.Nodes) do
		table.insert(names, "icon/" .. node.Icon)
	end
	for _, name in ipairs(names) do
		pcall(painted, name)
		task.wait()
	end
end

return PassiveArt
