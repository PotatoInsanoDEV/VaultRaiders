--!optimize 2
-- "Catacumbas Estelares": a roofless crypt inside the ribs of a dead giant, under a
-- deep teal sky full of stars. Drawn over the walls of Server/World/CatacombBuilder
-- (same measures); the rooms stay empty.

local Quarry = require(script.Parent:WaitForChild("Quarry"))
local Sky = require(script.Parent:WaitForChild("Sky"))
require(script.Parent:WaitForChild("Rubble"))

local Catacombs = {}

local v3, v2, rgb = Vector3.new, Vector2.new, Color3.fromRGB
local sin, cos, rad = math.sin, math.cos, math.rad
local face, line, block, grey, STONE = Quarry.face, Quarry.line, Quarry.block, Quarry.grey, Quarry.Stone
local WHITE = Color3.new(1, 1, 1)
local TAU = math.pi * 2
local BELOW = v3(0, -100, 0)

local TEAL, VIOLET = rgb(48, 230, 206), rgb(168, 96, 255)
local ROSE, RED = rgb(255, 52, 150), rgb(255, 48, 72)
local TOPS = { rgb(106, 92, 98), rgb(97, 84, 91), rgb(112, 98, 102), rgb(90, 78, 86) }

local ROOM, HALL, CORRIDOR = 56, 36, 20 -- as in CatacombBuilder

---------------------------------------------------------------- floors
-- Cut slabs in uneven rows over a rectangle from (x0, z0); tops at y = 0.
local function paving(s, x0, z0, width, length, seed, inside)
	local dice = Random.new(seed)
	local function slab(x, z, w, l)
		if inside and not inside(x, z, w, l) then
			return
		end
		local gap, bevel = 0.14, 0.24
		local function corners(inset, y)
			return { v3(x + inset, y, z + inset), v3(x + w - inset, y, z + inset), v3(x + w - inset, y, z + l - inset), v3(x + inset, y, z + l - inset) }
		end
		local lid, rim = corners(gap + bevel, 0), corners(gap, -0.2)
		face(s.stone, lid, TOPS[dice:NextInteger(1, #TOPS)], BELOW)
		for i = 1, 4 do
			local j = i % 4 + 1
			face(s.stone, { lid[i], lid[j], rim[j], rim[i] }, STONE.dark, BELOW)
		end
	end
	local z = 0
	while z < length - 0.01 do
		local deep = dice:NextNumber(5, 8)
		if length - z - deep < 4 then
			deep = length - z
		end
		local x = 0
		while x < width - 0.01 do
			local wide = dice:NextNumber(5, 10)
			if width - x - wide < 4 then
				wide = width - x
			end
			slab(x0 + x, z0 + z, wide, deep)
			x += wide
		end
		z += deep
	end
	face(s.stone, { v3(x0, -0.34, z0), v3(x0 + width, -0.34, z0), v3(x0 + width, -0.34, z0 + length), v3(x0, -0.34, z0 + length) }, rgb(48, 40, 47), BELOW)
end

-- Flat strip. Two of a drawing lie at different heights: a mesh needs some thickness.
local function lane(s, x, z, width, length, color, y)
	face(s, { v3(x, y, z), v3(x + width, y, z), v3(x + width, y, z + length), v3(x, y, z + length) }, color, BELOW)
end

-- A quarter of a room; the star wheel covers the middle.
Quarry.define("cryptRoom", function(s)
	paving(s, 0, 0, 24.6, 24.6, 6, function(x, z, w, l)
		return (v2(x + w, z + l)).Magnitude > 12
	end)
	paving(s, 25, 0, 3, 28, 2)
	paving(s, 0, 25, 25, 3, 3)
	lane(s.glow, 24.68, 0, 0.24, 24.9, grey(0.55), -0.1)
	lane(s.glow, 0, 24.68, 24.9, 0.24, grey(0.55), -0.13)
end)
Quarry.define("cryptLane", function(s) -- corridor, 16 x 20
	paving(s, -8, -10, 2, 20, 4)
	paving(s, 6, -10, 2, 20, 5)
	paving(s, -5.8, -10, 11.6, 20, 9)
	lane(s.glow, -5.98, -10, 0.2, 20, grey(0.55), -0.1)
	lane(s.glow, 5.78, -10, 0.2, 20, grey(0.55), -0.13)
end)
Quarry.define("cryptHall", function(s) -- a quarter of the entrance hall
	paving(s, 0, 0, 16, 18, 14)
end)

-- Wheel of constellations in the middle of a room, flat.
Quarry.define("starWheel", function(s)
	local function ring(shape, r0, r1, y, color, steps)
		for i = 0, steps - 1 do
			local a, b = i / steps * TAU, (i + 1) / steps * TAU
			local p, q = v3(cos(a), 0, sin(a)), v3(cos(b), 0, sin(b))
			local up = v3(0, y, 0)
			face(shape, { p * r0 + up, p * r1 + up, q * r1 + up, q * r0 + up }, color, BELOW)
		end
	end
	ring(s.stone, 0.01, 13, 0.008, STONE.dark, 32)
	ring(s.stone, 9.6, 12.6, 0.014, TOPS[2], 32)
	ring(s.stone, 0.01, 9.2, 0.014, STONE.mid, 32)
	ring(s.glow, 12.62, 12.84, 0.02, grey(0.6), 32)
	for i = 0, 11 do
		local a = i / 12 * TAU
		local out, side = v3(cos(a), 0, sin(a)), v3(-sin(a), 0, cos(a))
		local up = v3(0, 0.02, 0)
		local size = i % 3 == 0 and 1.1 or 0.6
		face(s.stone, { out * (11.1 - size) + up, out * 11.1 + side * size * 0.4 + up, out * (11.1 + size) + up, out * 11.1 - side * size * 0.4 + up }, STONE.dark, BELOW)
	end
	-- a constellation, faint
	local stars = { v2(-6, -3), v2(-3.4, -5.2), v2(-1, -2.4), v2(2.4, -4), v2(5.6, -1.4), v2(3, 1.6), v2(-0.6, 1), v2(-3.8, 3), v2(0.6, 5.4), v2(4.6, 5) }
	for _, pair in ipairs({ { 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 5 }, { 5, 6 }, { 6, 7 }, { 7, 3 }, { 7, 8 }, { 6, 9 }, { 9, 10 } }) do
		local a, b = stars[pair[1]], stars[pair[2]]
		line(s.glow, v3(a.X, 0.014, a.Y), v3(b.X, 0.014, b.Y), 0.09, grey(0.34), BELOW, 0.004)
	end
	for i, p in ipairs(stars) do
		local size = i % 3 == 0 and 0.8 or 0.5
		for turn = 0, 1 do
			local long, thin = turn == 0 and v3(size, 0, 0) or v3(0, 0, size), turn == 0 and v3(0, 0, size * 0.2) or v3(size * 0.2, 0, 0)
			local at = v3(p.X, 0.022, p.Y)
			face(s.glow, { at + long, at + thin, at - long, at - thin }, grey(0.75), BELOW)
		end
	end
end)

---------------------------------------------------------------- walls; the wall face is z = 0, +Z looks into the room
-- Pointed niche with a sealed coffin standing in it, 12 wide and 15 high.
local function pointed(width, spring, top)
	return Quarry.mirror({ v2(0, top), v2(width * 0.26, top - (top - spring) * 0.28), v2(width * 0.42, spring + (top - spring) * 0.36), v2(width / 2, spring), v2(width / 2, 0) })
end

Quarry.define("niche", function(s)
	-- frame: outer arch, inner arch, as one band with depth
	local outer, inner = pointed(11.4, 9, 15.4), pointed(8, 8.6, 13)
	local core = v3(0, 7, -6)
	for i = 1, #outer - 1 do
		local a, b, c, d = outer[i], outer[i + 1], inner[i + 1], inner[i]
		if not (a.Y == 0 and b.Y == 0) then
			local middle = v3((a.X + b.X + c.X + d.X) / 4, (a.Y + b.Y + c.Y + d.Y) / 4, 0)
			local function up(p, z)
				return v3(p.X, p.Y, z)
			end
			face(s.stone, { up(a, 0.7), up(b, 0.7), up(c, 0.7), up(d, 0.7) }, i % 2 == 0 and STONE.mid or STONE.top, core)
			face(s.stone, { up(a, 0), up(b, 0), up(b, 0.7), up(a, 0.7) }, STONE.light, middle)
			face(s.stone, { up(d, 0.02), up(c, 0.02), up(c, 0.7), up(d, 0.7) }, STONE.dark, middle)
			line(s.glow, up(d:Lerp(a, 0.2), 0.7), up(c:Lerp(b, 0.2), 0.7), 0.16, grey(0.75), core, 0.02)
		end
	end
	Quarry.sheet(s.stone, inner, 0.03, STONE.black)
	-- coffin
	local coffin = Quarry.mirror({ v2(0, 11), v2(1.3, 10.8), v2(2.6, 8.4), v2(1.7, 0.6) })
	s.stone:at(CFrame.new(0, 0, 0.35), function(shape)
		shape:plate(coffin, { thick = 0.9, bevel = 0.2, trim = 0.16, face = STONE.dark, edge = STONE.mid, border = STONE.gold, oneSided = true })
	end)
	line(s.glow, v3(0, 1.4, 0.72), v3(0, 6.4, 0.72), 0.2, grey(0.6), core, 0.02)
	line(s.shine, v3(0, 3, 0.72), v3(0, 6.2, 0.72), 0.06, WHITE, core, 0.04)
	for i, size in ipairs({ 1.5, 1.05, 0.5 }) do
		local star = {}
		for k = 0, 7 do
			local a, r = k / 8 * TAU, k % 2 == 0 and size or size * 0.3
			star[k + 1] = v2(cos(a) * r, 8.2 + sin(a) * r)
		end
		Quarry.sheet(i == 3 and s.shine or s.glow, star, 0.76 + i * 0.03, grey(({ 0.4, 0.95, 1 })[i]))
	end
	block(s.stone, Quarry.rectangle(9.4, 1.3, 0, 0.5), -0.1, 0.7, { bevel = 0.18 })
end)

-- Pillar between niches that ends in a claw over the wall.
Quarry.define("claw", function(s)
	block(s.stone, Quarry.rectangle(3.2, 1.5, 0, 0.6), -0.1, 1.8, { bevel = 0.25 })
	block(s.stone, Quarry.rectangle(2.3, 1.1, 0, 0.45), 1.7, 15.6, { bevel = 0.22, foot = 1.05 })
	block(s.stone, Quarry.rectangle(3, 2.6, 0, -0.2), 15.5, 17.6, { bevel = 0.3, bottom = true })
	line(s.glow, v3(0, 4, 1), v3(0, 13.6, 1), 0.3, grey(0.62), v3(0, 9, -9), 0.03)
	line(s.glow, v3(0, 6, 1), v3(0, 12.6, 1), 0.1, WHITE, v3(0, 9, -9), 0.05)
	local path = { v3(0, 17.4, -0.4), v3(0, 20.6, -1.2), v3(0, 23.6, -0.6), v3(0, 25.6, 1.4) }
	for i = 1, 3 do
		local fat, next = 1.15 - i * 0.24, i == 3 and 0.02 or 0.91 - i * 0.24
		local a, b = path[i], path[i + 1]
		local core = (a + b) / 2
		local function rim(at, size)
			return { at + v3(size, 0, 0), at + v3(0, 0, size), at - v3(size, 0, 0), at - v3(0, 0, size) }
		end
		local p, q = rim(a, fat), rim(b, next)
		for k = 1, 4 do
			local n = k % 4 + 1
			face(s.stone, { p[k], p[n], q[n], q[k] }, k <= 2 and STONE.mid or STONE.dark, core)
		end
		line(s.glow, p[2], q[2], 0.18, grey(0.7), core, 0.03)
	end
end)

-- Doorway: the opening is 16 wide and the wall 2 deep; seen from both sides.
Quarry.define("portal", function(s)
	local outer = { v2(0, 27), v2(3.4, 24.6), v2(7, 21), v2(9.6, 16.4), v2(10.4, 0) }
	local inner = { v2(0, 23.4), v2(3, 21.6), v2(5.8, 18.8), v2(7.7, 15.4), v2(8, 0) }
	for _, side in ipairs({ -1, 1 }) do
		for i = 1, #outer - 1 do
			local a, b, c, d = outer[i], outer[i + 1], inner[i + 1], inner[i]
			local core = v3((a.X + b.X + c.X + d.X) / 4 * side, (a.Y + b.Y + c.Y + d.Y) / 4, 0)
			local function up(p, z)
				return v3(p.X * side, p.Y, z)
			end
			for _, z in ipairs({ -1.5, 1.5 }) do
				face(s.stone, { up(a, z), up(b, z), up(c, z), up(d, z) }, i % 2 == 0 and STONE.mid or STONE.top, core)
				line(s.glow, up(d:Lerp(a, 0.32), z), up(c:Lerp(b, 0.32), z), 0.26, grey(0.8), core, 0.03)
				line(s.shine, up(d:Lerp(a, 0.32), z), up(c:Lerp(b, 0.32), z), 0.08, WHITE, core, 0.05)
			end
			face(s.stone, { up(a, -1.5), up(b, -1.5), up(b, 1.5), up(a, 1.5) }, STONE.light, core)
			face(s.stone, { up(d, -1.5), up(c, -1.5), up(c, 1.5), up(d, 1.5) }, STONE.dark, core)
		end
	end
	Quarry.crystal(s, CFrame.new(0, 26, 0), 6, 2.2, { sides = 6 })
	for _, side in ipairs({ -1, 1 }) do
		Quarry.crystal(s, CFrame.new(side * 1.6, 25.4, 0) * CFrame.Angles(0, 0, -side * 0.6), 3.6, 1.3, { sides = 5 })
	end
end)

-- Broken spikes along the top of a wall, 14 long.
Quarry.define("crest", function(s)
	local dice = Random.new(8)
	for i = 0, 5 do
		local x = -5.8 + i * 2.33
		local height = i == 3 and 0.7 or dice:NextNumber(1.8, 3)
		local low, core = {}, v3(x, 17.4, -1)
		for k, c in ipairs({ v2(-0.62, 0), v2(0, -0.62), v2(0.62, 0), v2(0, 0.62) }) do
			low[k] = v3(x + c.X, 16.7, -1 + c.Y)
		end
		for k = 1, 4 do
			face(s.stone, { low[k], low[k % 4 + 1], v3(x + 0.1, 16.8 + height, -1) }, k % 2 == 0 and STONE.mid or STONE.dark, core)
		end
	end
	block(s.stone, Quarry.rectangle(14, 2.9, 0, -1), 16, 17, { bevel = 0.24, bottom = true })
end)

---------------------------------------------------------------- fire and seals
Quarry.define("brazier", function(s)
	for i = 0, 2 do
		local a = i / 3 * TAU + 0.5
		s.stone:lock({ path = { v3(cos(a) * 1.5, -0.1, sin(a) * 1.5), v3(cos(a) * 0.3, 1.6, sin(a) * 0.3), v3(cos(a) * 0.9, 3.4, sin(a) * 0.9), v3(cos(a) * 1.9, 4.9, sin(a) * 1.9) }, width = 0.6, thick = 0.5, normal = v3(cos(a), 0.2, sin(a)), root = STONE.mid, tip = STONE.gold, steps = 3, taper = 2 })
	end
	s.stone:loft({ { y = 2.7, w = 0.9, d = 0.9, r = 1, color = STONE.black }, { y = 3.3, w = 2.3, d = 2.3, r = 1, color = STONE.dark }, { y = 3.9, w = 2.9, d = 2.9, r = 1, color = STONE.mid }, { y = 4.05, w = 2.9, d = 2.9, r = 1, color = STONE.gold }, { y = 4.1, w = 2.3, d = 2.3, r = 1, color = STONE.black } }, { segments = 8, bottom = false })
end)
Quarry.define("wraith", function(s) -- twisted flame, turns on itself
	local function tongue(shape, turn, height, width, color, tip, root)
		local out = CFrame.Angles(0, turn, 0)
		shape:lock({ path = { out * v3(0.35, root or 0, 0), out * v3(1.35, height * 0.4, 0.2), out * v3(0.1, height * 0.6, 0.9), out * v3(0.9, height, 0.5) }, width = width, thick = width * 0.85, normal = out * v3(0, 0, 1), root = color, tip = tip, shade = color, steps = 5, start = 0.8 })
	end
	for i = 0, 3 do
		tongue(s.glow, i / 4 * TAU, 2.4 + (i * 3 % 4) * 0.75, 0.95, grey(0.85), grey(0.3))
	end
	tongue(s.shine, 0.6, 2.2, 0.8, WHITE, WHITE, 0.2)
end)

-- Rune wheel on a closed gate, 16 x 16 around its middle. Flat, seen from both sides.
Quarry.define("seal", function(s)
	local function wheel(shape)
		local function hoop(r0, r1, z, color, steps)
			for i = 0, steps - 1 do
				local a, b = i / steps * TAU, (i + 1) / steps * TAU
				local p, q = v3(cos(a), sin(a), 0), v3(cos(b), sin(b), 0)
				face(shape, { p * r0 + v3(0, 0, z), p * r1 + v3(0, 0, z), q * r1 + v3(0, 0, z), q * r0 + v3(0, 0, z) }, color, v3(0, 0, -100))
			end
		end
		hoop(6.6, 7.5, 0.6, grey(0.1), 32)
		hoop(6.9, 7.2, 0.64, WHITE, 32)
		hoop(4.6, 5, 0.6, grey(0.7), 28)
		for _, turn in ipairs({ 0, math.pi / 4 }) do
			for i = 0, 3 do
				local a, b = turn + i * math.pi / 2, turn + (i + 1) * math.pi / 2
				line(shape, v3(cos(a) * 6.7, sin(a) * 6.7, 0.62), v3(cos(b) * 6.7, sin(b) * 6.7, 0.62), 0.26, grey(0.75), v3(0, 0, -100), 0.02)
			end
		end
		for i, size in ipairs({ 3.4, 2.7, 1.6 }) do
			local star = {}
			for k = 0, 7 do
				local a, r = k / 8 * TAU, k % 2 == 0 and size or size * 0.3
				star[k + 1] = v2(cos(a) * r, sin(a) * r)
			end
			Quarry.sheet(shape, star, 0.6 + i * 0.06, grey(({ 0.1, 0.8, 1 })[i]))
		end
	end
	wheel(s.glow)
	s.glow:at(CFrame.Angles(0, math.pi, 0), wheel)
end)

---------------------------------------------------------------- the giant
-- One rib: rises outside the wall and bends over it towards +X. 64 high.
Quarry.define("rib", function(s)
	local path = { v3(0, -30, 0), v3(-7, -6, 0), v3(-9, 18, 0), v3(-4, 38, 0), v3(8, 53, 0), v3(22, 61, 0), v3(34, 62, 0) }
	local bone, shade, deep = rgb(206, 190, 188), rgb(138, 122, 134), rgb(74, 62, 82)
	local rows = {}
	for i, at in ipairs(path) do
		local ahead = ((path[i + 1] or at) - (path[i - 1] or at)).Unit
		local out, fat = ahead:Cross(Vector3.zAxis), 4.6 * (1 - ((i - 1) / #path) ^ 2.2) + 0.1
		rows[i] = {}
		for k = 0, 5 do
			local a = k / 6 * TAU
			rows[i][k + 1] = at + out * cos(a) * fat * (i % 2 == 0 and 1.12 or 0.94) + v3(0, 0, sin(a) * fat * 0.8)
		end
	end
	for i = 1, #rows - 1 do
		local core = (path[i] + path[i + 1]) / 2
		for k = 1, 6 do
			local n = k % 6 + 1
			face(s.stone, { rows[i][k], rows[i][n], rows[i + 1][n], rows[i + 1][k] }, (k == 1 or k == 6) and shade or (k == 3 or k == 4) and bone or deep, core)
		end
	end
	for i = 2, 5 do
		line(s.glow, rows[i][3], rows[i][4]:Lerp(rows[i + 1][3], 0.6), 0.6, grey(0.7), path[i], 0.1)
		line(s.glow, rows[i][4]:Lerp(rows[i + 1][3], 0.6), rows[i + 1][4], 0.5, grey(0.5), path[i], 0.1)
	end
end)

-- The horned skull beyond the last room, 34 high, sinking into the mist.
Quarry.define("skull", function(s)
	local edge, bone, shade, dark = rgb(120, 226, 208), rgb(40, 74, 92), rgb(27, 50, 70), rgb(9, 14, 28)
	local mist = rgb(26, 74, 92)
	local function fade(top)
		return function(_, y)
			return top:Lerp(mist, math.clamp((8 - y) / 9, 0, 1))
		end
	end
	local half = { v2(0, 27.6), v2(4, 27), v2(7.4, 25), v2(10.6, 25.6), v2(15, 28.6), v2(17.4, 33), v2(17.2, 38), v2(20.4, 32.6), v2(20.2, 26.4), v2(16.6, 21.6), v2(11.2, 19.4), v2(11.4, 15.6), v2(12.4, 13), v2(9.6, 9.6), v2(8.4, 6.6), v2(8.6, 1), v2(6, -4) }
	local outline = Quarry.mirror(half)
	s.paint:at(CFrame.new(-0.5, 0.42, 0), function(shape)
		Quarry.sheet(shape, outline, 0, fade(edge))
	end)
	Quarry.sheet(s.paint, outline, 0.1, fade(bone))
	for _, side in ipairs({ -1, 1 }) do
		local function mirrored(list)
			local result = {}
			for i, p in ipairs(list) do
				result[i] = v2(p[1] * side, p[2])
			end
			return result
		end
		Quarry.sheet(s.paint, mirrored({ { 0.6, 24 }, { 5, 24.4 }, { 10, 21.4 }, { 8, 20 }, { 1.4, 21 } }), 0.2, shade)
		Quarry.sheet(s.paint, mirrored({ { 1.9, 17 }, { 4.6, 19.6 }, { 9.4, 19.2 }, { 9.8, 16 }, { 7.6, 13 }, { 3.4, 13.6 } }), 0.3, dark)
		Quarry.sheet(s.paint, mirrored({ { 0.2, 13.4 }, { 1.7, 9.6 }, { 0.3, 10.2 } }), 0.3, dark)
		Quarry.sheet(s.paint, mirrored({ { 9.4, 12.6 }, { 11.4, 13.6 }, { 8, 9 }, { 7.6, 3 }, { 6.6, 6 } }), 0.2, fade(shade))
		Quarry.sheet(s.glow, mirrored({ { 4.3, 16.4 }, { 6.2, 18 }, { 8.2, 17 }, { 6.4, 15 } }), 0.4, grey(0.55))
		Quarry.sheet(s.glow, mirrored({ { 5, 16.5 }, { 6.2, 17.4 }, { 7.4, 16.8 }, { 6.3, 15.7 } }), 0.5, WHITE)
		for i = 0, 3 do
			local x = 0.9 + i * 1.8
			Quarry.sheet(s.paint, mirrored({ { x - 0.75, 7.4 }, { x + 0.75, 7.4 }, { x + 0.5, 3.4 }, { x - 0.5, 3.2 } }), 0.3, fade(edge:Lerp(bone, 0.45)))
		end
		Quarry.sheet(s.paint, mirrored({ { 10.4, 24.6 }, { 15.6, 28.4 }, { 18.2, 33.6 }, { 18.6, 28 }, { 15.8, 23.4 }, { 11.2, 21 } }), 0.2, shade)
	end
end)

-- Dead planet with a ring, radius 10.
Quarry.define("planet", function(s)
	local rim, body, dusk, night = rgb(150, 244, 224), rgb(52, 134, 146), rgb(38, 82, 122), rgb(30, 40, 84)
	Quarry.disc(s.paint, 0, 0, 0, 12.2, 12.2, rgb(18, 48, 74), 40)
	local tilt = CFrame.Angles(0, 0, 0.42)
	local function hoop(from, to, z)
		for i, band in ipairs({ { 16.4, 15.4, rgb(150, 110, 230) }, { 15.1, 13.6, rgb(84, 60, 160) }, { 13.3, 12.6, rgb(196, 160, 255) } }) do
			local before
			for k = 0, 20 do
				local a = rad(from + (to - from) * k / 20)
				local function at(r)
					return s.paint:point(tilt * v3(cos(a) * r, sin(a) * r * 0.24, z + i * 0.02))
				end
				local row = { at(band[1]), at(band[2]) }
				if before then
					s.paint:quad(before[1], row[1], row[2], before[2], band[3])
				end
				before = row
			end
		end
	end
	hoop(0, 180, 0.1)
	for i, layer in ipairs({ { 10, 0, 0, rim }, { 9.8, 0.5, -0.4, body }, { 9.2, 1.4, -1.2, dusk }, { 7.9, 2.8, -2.4, night } }) do
		Quarry.disc(s.paint, layer[2], layer[3], 0.2 + i * 0.05, layer[1], layer[1], layer[4], 36)
	end
	for _, c in ipairs({ { -5, 3.4, 1.5 }, { -2, 6.4, 1 }, { -6.4, -1.6, 0.9 }, { -1.4, 1.2, 1.2 } }) do
		Quarry.disc(s.paint, c[1], c[2], 0.5, c[3], c[3] * 0.85, rgb(30, 92, 118), 14)
	end
	hoop(180, 360, 0.6)
end)

-- the same sky in cold and in blood
local function dome(name, colours, streaks)
	local bands = {}
	for i, band in ipairs({ { -90 }, { -14, 2 }, { -2, 1.5 }, { 5, 1.5 }, { 5, 1.5 }, { 14, 3 }, { 14, 3 }, { 27, 4 }, { 27, 4 }, { 46, 5 }, { 46, 5 }, { 90 } }) do
		bands[i] = { band[1], colours[i], band[2] }
	end
	local arcs = {}
	for i, arc in ipairs({
		{ -40, 30, 70, 6, 1 }, { -28, 34, 50, 3, 2 }, { 30, 42, 60, 5, 1 }, { 44, 45, 40, 2.4, 2 }, { 120, 28, 60, 5, 1 }, { 132, 32, 36, 2.4, 2 },
		{ -120, 34, 64, 5, 1 }, { -130, 38, 40, 2.2, 2 }, { 180, 46, 60, 4, 1 }, { 70, 20, 40, 2, 3 }, { -76, 19, 44, 2, 3 },
	}) do
		arcs[i] = { arc[1], arc[2], arc[3], arc[4], streaks[arc[5]] }
	end
	Sky.dome(name, { seed = 9, stars = 120, star = colours.star, bands = bands, streaks = arcs })
end
dome("cryptDome", {
	rgb(6, 9, 22), rgb(14, 34, 52), rgb(24, 78, 92), rgb(44, 134, 132), rgb(30, 100, 114), rgb(24, 72, 98),
	rgb(28, 54, 90), rgb(34, 38, 84), rgb(26, 28, 68), rgb(20, 18, 52), rgb(15, 13, 42), rgb(8, 7, 26), star = rgb(206, 255, 246),
}, { rgb(54, 33, 108), rgb(92, 50, 156), rgb(34, 96, 116) })
dome("bloodDome", {
	rgb(16, 4, 14), rgb(48, 10, 32), rgb(116, 20, 52), rgb(206, 44, 70), rgb(154, 28, 62), rgb(112, 22, 62),
	rgb(90, 18, 60), rgb(66, 16, 54), rgb(52, 13, 46), rgb(36, 10, 36), rgb(28, 8, 32), rgb(14, 5, 20), star = rgb(255, 214, 206),
}, { rgb(98, 18, 62), rgb(160, 34, 84), rgb(150, 30, 60) })

---------------------------------------------------------------- the whole place
-- The seal is there while the server keeps the gate closed; gates may stream in late.
local function followGate(folder, name, seal)
	local function watch(gate)
		if gate.Name ~= name then
			return
		end
		local function update()
			seal.Transparency = gate.Transparency >= 1 and 1 or 0
		end
		gate:GetPropertyChangedSignal("Transparency"):Connect(update)
		update()
	end
	folder.ChildAdded:Connect(watch)
	for _, child in ipairs(folder:GetChildren()) do
		watch(child)
	end
end

Catacombs.stone = rgb(214, 218, 255)

function Catacombs.build(set, def)
	local base = CFrame.new(def.Origin)
	local folder = workspace:WaitForChild(def.Id, 10)
	local count = #def.Sections
	local length = HALL + count * (CORRIDOR + ROOM)
	local SKY_BOSS = rgb(255, 92, 128)
	local function quarters(name, z, o)
		for i = 0, 3 do
			local ok = set:add(name, base * CFrame.new(0, 0, z) * CFrame.Angles(0, i * math.pi / 2, 0), o)
			if not ok then
				return false
			end
		end
		return true
	end
	local seams = { glow = TEAL, boss = ROSE }
	if not quarters("cryptRoom", -HALL - CORRIDOR - ROOM / 2, seams) then
		return false
	end
	local middle = def.Origin + v3(0, 0, -length / 2)
	set:add("cryptDome", CFrame.new(middle), { scale = Sky.Radius / 48 })
	set:add("bloodDome", CFrame.new(middle), { scale = Sky.Radius / 48 * 0.99, veil = true })

	-- a wall seen from inside: `at` on its inner face, +Z into the room
	local function wall(name, x, z, degrees, o)
		set:add(name, base * CFrame.new(x, 0, z) * CFrame.Angles(0, rad(degrees), 0), o)
	end
	local coffin, claw = { glow = VIOLET, boss = RED }, { glow = TEAL, boss = ROSE }
	local function fire(x, z)
		set:add("brazier", base * CFrame.new(x, 0, z), nil)
		set:add("wraith", base * CFrame.new(x, 3.9, z), { glow = TEAL, boss = ROSE, spin = 2.6, axis = Vector3.yAxis })
		set:light(def.Origin + v3(x, 6, z), TEAL, ROSE, 28, 1.3)
	end

	-- entrance hall
	for _, corner in ipairs({ { 0, 0, 0 }, { 0, -18, 0 }, { -16, 0, 0 }, { -16, -18, 0 } }) do
		set:add("cryptHall", base * CFrame.new(corner[1], 0, corner[2] - 18), seams)
	end
	for _, side in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -9.5, -26.5 }) do
			wall("niche", side * 16, z, -side * 90, coffin)
			wall("crest", side * 16, z, -side * 90)
		end
		wall("claw", side * 16, -18, -side * 90, claw)
		wall("niche", side * 8, 0, 180, coffin)
		wall("crest", side * 8, 0, 180)
		fire(side * 12, -8)
	end
	set:add("portal", base * CFrame.new(0, 0, -HALL + 1), claw)

	for index = 1, count do
		local near = -HALL - (index - 1) * (CORRIDOR + ROOM) - CORRIDOR
		local far, center = near - ROOM, near - ROOM / 2
		set:add("cryptLane", base * CFrame.new(0, 0, near + CORRIDOR / 2), seams)
		if index > 1 then
			quarters("cryptRoom", center, seams)
		end
		set:add("starWheel", base * CFrame.new(0, 0, center) * CFrame.Angles(0, index * 1.4, 0), index == count and { glow = VIOLET, boss = RED } or seams)
		set:add("portal", base * CFrame.new(0, 0, near - 1), claw)
		if index < count then
			set:add("portal", base * CFrame.new(0, 0, far + 1), { glow = VIOLET, boss = RED })
			local seal = set:add("seal", base * CFrame.new(0, 9, far + 1), { glow = VIOLET, boss = RED, spin = 0.3 })
			if seal and folder then
				followGate(folder, "Gate" .. index, seal.glow)
			end
		end
		for _, side in ipairs({ -1, 1 }) do
			wall("niche", side * 8, near + CORRIDOR / 2, -side * 90, coffin)
			wall("crest", side * 8, near + CORRIDOR / 2, -side * 90)
			for i = -2, 1 do
				wall("niche", side * 28, center + 7 + i * 14, -side * 90, coffin)
				wall("crest", side * 28, center + 7 + i * 14, -side * 90)
			end
			for i = -1, 1 do
				wall("claw", side * 28, center + i * 14, -side * 90, claw)
			end
			wall("niche", side * 19, near - 2, 180, coffin)
			wall("crest", side * 19, near - 2, 180)
			if index < count then
				wall("niche", side * 19, far + 2, 0, coffin)
				wall("crest", side * 19, far + 2, 0)
			else
				wall("niche", side * 20, far, 0, coffin)
				wall("crest", side * 20, far, 0)
				wall("claw", side * 12.6, far, 0, claw)
			end
			fire(side * 25, near - 5)
			fire(side * 25, far + 5)
		end
	end
	-- the hoard behind the boss
	for i, c in ipairs({ { 0, 1.9 }, { -7, 1.2 }, { 7, 1.2 } }) do
		set:add("cluster", base * CFrame.new(c[1], 0, -length + 2.4) * CFrame.Angles(0, i, 0), { scale = c[2], glow = i == 1 and VIOLET or TEAL, boss = i == 1 and RED or ROSE })
	end

	-- the giant that lies around the crypt
	for i = 0, math.floor(length / 38) - 1 do
		local z = 12 - i * 38
		set:add("rib", base * CFrame.new(-46, 0, z), { glow = VIOLET, boss = RED })
		set:add("rib", base * CFrame.new(46, 0, z) * CFrame.Angles(0, math.pi, 0), { glow = VIOLET, boss = RED })
	end
	local head = def.Origin + v3(0, 0, -length - 230)
	set:add("skull", Quarry.toward(head, v3(def.Origin.X, head.Y, def.Origin.Z)), { scale = 6.4, glow = TEAL, boss = SKY_BOSS })
	local far = Sky.spot(middle, 38, 34, 470)
	set:add("planet", Quarry.toward(far, middle), { scale = 5.4, boss = SKY_BOSS })
	set:add("moon", Quarry.toward(Sky.spot(middle, -140, 32, 470), middle), { scale = 3.4, tint = rgb(130, 210, 255), boss = SKY_BOSS })

	local mist = rgb(76, 150, 190)
	Sky.clouds(set, middle, {
		{ "Tower", -46, 0, 18 }, { "Bank", -18, 1, 15 }, { "Bank", 22, 1, 16 }, { "Tower", 56, 0, 17 }, { "Bank", 92, 2, 16 },
		{ "Tower", 132, 0, 18 }, { "Bank", 172, 2, 16 }, { "Tower", 214, 0, 17 }, { "Bank", 256, 2, 16 }, { "Wisp", -60, 26, 15 }, { "Wisp", 8, 30, 14 }, { "Wisp", 100, 27, 15 }, { "Wisp", 200, 28, 15 },
	}, mist, SKY_BOSS)
	local dice = Random.new(4)
	for i = 0, 11 do
		local side = i % 2 == 0 and -1 or 1
		local at = v3(side * dice:NextNumber(66, 110), dice:NextNumber(26, 58), -i * length / 11 + dice:NextNumber(-10, 10))
		set:add(i % 3 == 0 and "shard" or i % 3 == 1 and "rockA" or "island", base * CFrame.new(at) * CFrame.Angles(dice:NextNumber(-0.3, 0.3), i, dice:NextNumber(-0.3, 0.3)),
			{ scale = dice:NextNumber(2.4, 4), glow = i % 2 == 0 and TEAL or VIOLET, boss = RED, bob = 2.2 })
	end
	set:sparks(base * CFrame.new(0, 1, -length / 2), v3(56, 1, length), rgb(130, 255, 232), rgb(255, 90, 150), 22)
	return true
end

Catacombs.mood = {
	calm = {
		ClockTime = 14.2, Latitude = 30, Brightness = 1.4, Exposure = 0,
		Ambient = rgb(88, 94, 112), OutdoorAmbient = rgb(126, 130, 154), ColorShift_Top = rgb(196, 214, 255),
		Diffuse = 0.15, Specular = 0.2,
		Haze = rgb(40, 110, 124), Decay = rgb(30, 30, 80), Density = 0.05, PlainDensity = 0.38,
		Bloom = 0.25, BloomThreshold = 2, Saturation = -0.02, Contrast = 0.03, Tint = WHITE,
		Clouds = rgb(50, 90, 120), Cover = 0.7,
	},
	boss = {
		Brightness = 1.3, Ambient = rgb(100, 68, 92), OutdoorAmbient = rgb(142, 98, 126), ColorShift_Top = rgb(255, 170, 190),
		Haze = rgb(130, 34, 78), Decay = rgb(70, 14, 50), Contrast = 0.05, Saturation = -0.12, Tint = rgb(255, 232, 238), Clouds = rgb(120, 36, 74),
	},
}

return Catacombs
