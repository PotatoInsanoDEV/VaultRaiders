--!optimize 2
-- Tool box of every skill drawing: baked pieces on loan, the cast, and effects made of
-- them. Used by the four files beside it (one per class), SkillFx and Vfx.client.
--
-- HOW TO WRITE A SKILL. A class file returns a table, one entry per skill id:
--
--	function DRAW.mySpear(shape, p) ... end        -- only when no piece below fits
--	Art.draw("mySpear", DRAW.mySpear, { flat = true })
--	Skills.IronSword = {
--		energy = { "slash", "impact", "cracks", "slabs" }, -- groups of Energy, baked ahead
--		pieces = { "beam", "fang" },                       -- pieces of this file, baked ahead
--		play = function(cast)
--			Art.beam(cast, cast.start, cast.target, { width = 2 * cast.big, time = 0.5 })
--			cast.hits(function(n)                          -- at the moment of every damage tick
--				Art.blow(cast, cast.target, 6, true)
--			end)
--		end,
--	}
--
-- The server fixes the damage times and places (WeaponSkills): the drawing has to land on
-- cast.hits and fill the real Radius, Range and Width. Never wait() in play: use cast.at.
--
-- cast = { skill, class, palette, start (root position), target (point Range ahead, at root
--   height), look (flat unit vector), root (or nil), aimed (monsters, may be empty), awake, own,
--   quiet, big (1.35 when awakened), detail (0, 0.5, 1: use Art.many for small pieces),
--   contact, last (seconds of the first and last hit) }
--   cast.at(seconds, f, ...)   f runs that long after the cast began
--   cast.hits(f, lead)         f(n) runs `lead` seconds (0) before damage tick n
--   cast.stop()                ends what is still to come
-- Art.slash and Art.blow already grow with cast.big; multiply by it yourself elsewhere.
--
-- PLACES   Art.stand(cast) CFrame of the hero now, towards the target; Art.floorOf(cast, point)
--   Art.scatter(cast, center, radius) random floor point; Art.preys(cast, count) list of
--   { at, hit = true when a monster is there } for Chain and Volley, never empty
-- PIECES (palette colours; origin and size as drawn)
--   along -Z, 10 long   wake coil beam breath | hawk (9 wide) dragon dragonJaw (about 5 long)
--   up +Y, 10 high      fang ice (cluster) bolt1 bolt2
--   point at the origin, 10 up   sword lance
--   radius 1            shield shieldGlass dome1..4 glass1..4 sun corona hole star, iceEdge iceGlass (2.2 high)
--   flat, radius 10     rune whirl
-- RAW      Art.show(cast, { pieces }, life, function(parts) return function(age) Art.place(part, frame, scale, fade) end end)
-- EFFECTS  (options in the comment of each function)
--   blow dread fangs rune gate trace shoot slash arrow dome thunder shake muzzle
--   beam breath fall bolt chain vortex freeze sun dragon blaze
-- Energy.* works too: Energy.ring(position, cast.palette, { ... }) and so on.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local MeshKit = require(Modules:WaitForChild("MeshKit"))
local Client = script.Parent.Parent
local Kit = require(Client:WaitForChild("VfxKit"))
local Energy = require(Client:WaitForChild("Energy"))

local v2, v3, rgb = Vector2.new, Vector3.new, Color3.fromRGB
local sin, cos, rad, clamp = math.sin, math.cos, math.rad, math.clamp
local TAU = math.pi * 2
local UP = Vector3.yAxis
local random = Kit.Random

local Art = {}

-- The hero runs through a Dash: seconds before Contact that he starts, and how long it takes.
Art.DASH_LEAD, Art.DASH_TIME = 0.12, 0.24

---------------------------------------------------------------- colours of the elements
Art.PALETTES = {
	Steel = { white = rgb(255, 253, 246), light = rgb(214, 226, 242), main = rgb(255, 156, 52), deep = rgb(92, 58, 66), dark = rgb(14, 11, 16), rim = rgb(134, 176, 226) },
	Royal = { white = rgb(244, 249, 255), light = rgb(126, 196, 255), main = rgb(38, 98, 255), deep = rgb(24, 24, 146), dark = rgb(6, 8, 30), rim = rgb(255, 212, 92) },
	Blood = { white = rgb(255, 236, 238), light = rgb(255, 122, 146), main = rgb(214, 8, 52), deep = rgb(92, 0, 40), dark = rgb(18, 2, 9), rim = rgb(255, 58, 122) },
	Ice = { white = rgb(250, 255, 255), light = rgb(150, 234, 255), main = rgb(58, 184, 255), deep = rgb(22, 92, 190), dark = rgb(7, 17, 42), rim = rgb(206, 188, 255) },
	Fire = { white = rgb(255, 252, 222), light = rgb(255, 220, 80), main = rgb(255, 108, 14), deep = rgb(186, 24, 12), dark = rgb(20, 6, 7), rim = rgb(255, 58, 40) },
	Storm = { white = rgb(252, 250, 255), light = rgb(184, 170, 255), main = rgb(92, 66, 255), deep = rgb(46, 20, 164), dark = rgb(9, 6, 30), rim = rgb(255, 234, 84) },
	Void = { white = rgb(255, 240, 255), light = rgb(238, 126, 255), main = rgb(160, 26, 250), deep = rgb(66, 0, 126), dark = rgb(8, 2, 15), rim = rgb(255, 48, 168) },
	Sun = { white = rgb(255, 255, 238), light = rgb(255, 242, 134), main = rgb(255, 188, 20), deep = rgb(222, 96, 10), dark = rgb(34, 14, 6), rim = rgb(255, 124, 78) },
	Dragon = { white = rgb(255, 248, 206), light = rgb(255, 172, 44), main = rgb(238, 24, 22), deep = rgb(108, 2, 24), dark = rgb(16, 3, 7), rim = rgb(255, 214, 84) },
	Star = { white = rgb(248, 255, 255), light = rgb(172, 255, 240), main = rgb(34, 226, 210), deep = rgb(20, 84, 176), dark = rgb(6, 10, 34), rim = rgb(255, 118, 226) },
}

-- Colours of a skill of the WeaponSkills table.
function Art.palette(skill)
	return Art.PALETTES[skill.Element] or Energy.palette(rgb(255, 170, 70))
end

---------------------------------------------------------------- drawing tools
-- Flat line through `points` in the XZ plane, `width` wide; `closed` joins its ends.
local function line(shape, points, width, height, color, closed)
	local n, rows = #points, {}
	for i, at in ipairs(points) do
		local before = points[i - 1] or closed and points[n] or at
		local after = points[i + 1] or closed and points[1] or at
		local a, b = at - before, after - at
		a, b = a.Magnitude > 0 and a.Unit or b.Unit, b.Magnitude > 0 and b.Unit or a.Unit
		local along = (a + b).Unit
		local side = v3(-along.Z, 0, along.X) * (width / 2 / math.max(along:Dot(a), 0.45))
		rows[i] = { shape:point(at - side + UP * height), shape:point(at + side + UP * height) }
	end
	for i = 1, closed and n or n - 1 do
		local a, b = rows[i], rows[i % n + 1]
		shape:quad(a[1], b[1], b[2], a[2], color)
	end
end

local function circle(radius, count, center)
	local points = {}
	for i = 1, count do
		local angle = i / count * TAU
		points[i] = (center or Vector3.zero) + v3(sin(angle), 0, -cos(angle)) * radius
	end
	return points
end

-- Tapering strand of nested skins, widest first. All but the last are inside out, so
-- only their far side shows and every angle has clean bands: { colour, size, extra }.
local function strand(shape, path, radius, steps, sides, layers)
	for index, layer in ipairs(layers) do
		local previous
		for i = 0, steps do
			local t = i / steps
			local along = (path(t + 0.01) - path(t - 0.01)).Unit
			local side = along:Cross(math.abs(along.Y) > 0.9 and Vector3.xAxis or UP).Unit
			local out, r = side:Cross(along), radius(t) * layer[2] + layer[3]
			local row = {}
			for k = 1, sides do
				local angle = k / sides * TAU
				row[k] = shape:point(path(t) + side * cos(angle) * r + out * sin(angle) * r)
			end
			for k = 1, previous and sides or 0 do
				local j = k % sides + 1
				if index < #layers then
					shape:quad(previous[k], previous[j], row[j], row[k], layer[1])
				else
					shape:quad(previous[j], previous[k], row[k], row[j], layer[1])
				end
			end
			previous = row
		end
	end
end

-- Closed outline from its right half, bottom to top (for shape:plate).
local function mirrored(half)
	local list = table.clone(half)
	for i = #half, 1, -1 do
		if half[i].X > 0.001 then
			table.insert(list, v2(-half[i].X, half[i].Y))
		end
	end
	return list
end

-- Closed star polygon with `points` corners, joining every `skip`th one.
local function polygram(radius, points, skip, turn)
	local list = {}
	for i = 0, points - 1 do
		local angle = (i * skip / points + (turn or 0)) * TAU
		list[i + 1] = v3(sin(angle), 0, -cos(angle)) * radius
	end
	return list
end

-- Line of a magic circle: black below, coloured, white in the middle.
local function inked(shape, p, points, width, closed)
	line(shape, points, width + 0.4, 0, p.dark, closed)
	line(shape, points, width, 0.05, p.main, closed)
	line(shape, points, width * 0.36, 0.1, p.white, closed)
end

-- Straight pieces between the points: path(0..1) for `strand`, keeps sharp corners.
local function polyline(points)
	return function(t)
		local at = clamp(t, 0, 1) * (#points - 1)
		local i = math.min(math.floor(at), #points - 2)
		return points[i + 1]:Lerp(points[i + 2], at - i) + (points[#points] - points[1]).Unit * (t - clamp(t, 0, 1))
	end
end

local function bezier(points)
	return function(t)
		local list = table.clone(points)
		for size = #list - 1, 1, -1 do
			for i = 1, size do
				list[i] = list[i]:Lerp(list[i + 1], t)
			end
		end
		return list[1]
	end
end

-- Curved spike with a black outline, thick at its foot: horns, teeth, manes.
local function thorn(shape, points, width, colors, steps)
	local layers = {}
	for i, color in ipairs(colors) do -- first the outline
		layers[i] = i == 1 and { color, 1, width * 0.22 + 0.03 } or { color, ({ 1, 0.68, 0.42 })[i - 1], 0 }
	end
	strand(shape, bezier(points), function(t)
		t = clamp(t, 0, 1)
		return width * (1 - t) ^ 0.8 * math.min(1, 0.55 + t * 3)
	end, steps or 7, 6, layers)
end

-- Uneven teeth, 0 to 1, that rise at once and die away: ragged edges of light.
local function ragged(dice, count)
	local list, at = {}, 0
	while at <= count do
		local length, height = dice:NextInteger(2, 6), dice:NextNumber(0.3, 1)
		for i = 0, length - 1 do
			list[at + i] = height * (1 - i / length) ^ 1.2
		end
		at += length
	end
	return list
end

-- Ball, radius 1, with smooth coloured areas: field(direction) -> number and `areas` =
-- { up to this value, colour } from low to high. inside = true turns it inside out.
local function globe(shape, radius, field, areas, inside, rows)
	rows = rows or 14
	local columns = rows * 2
	local function corner(row, column)
		local a, b = column / columns * TAU, row / rows * math.pi
		local at = v3(sin(b) * cos(a), cos(b), sin(b) * sin(a))
		return { at = at, value = field and field(at) or 0 }
	end
	local function clip(polygon, level, side) -- keeps the part on one side of a level
		local kept = {}
		for i, one in ipairs(polygon) do
			local two = polygon[i % #polygon + 1]
			local d1, d2 = (one.value - level) * side, (two.value - level) * side
			if d1 >= 0 then
				table.insert(kept, one)
			end
			if (d1 >= 0) ~= (d2 >= 0) then
				table.insert(kept, { at = one.at:Lerp(two.at, d1 / (d1 - d2)), value = level })
			end
		end
		return kept
	end
	local function triangle(a, b, c)
		local low = -math.huge
		for _, area in ipairs(areas) do
			local polygon = low == -math.huge and { a, b, c } or clip({ a, b, c }, low, 1)
			polygon = area[1] == math.huge and polygon or clip(polygon, area[1], -1)
			for i = 3, #polygon do
				local q, r, s = shape:point(polygon[1].at * radius), shape:point(polygon[i - 1].at * radius), shape:point(polygon[i].at * radius)
				shape:tri(q, inside and s or r, inside and r or s, area[2])
			end
			low = area[1]
		end
	end
	for row = 0, rows - 1 do
		for column = 0, columns - 1 do
			local a, b, c, d = corner(row, column), corner(row, column + 1), corner(row + 1, column + 1), corner(row + 1, column)
			if row > 0 then
				triangle(a, b, c)
			end
			if row < rows - 1 then
				triangle(a, c, d)
			end
		end
	end
end
-- Coloured rims around a ball: shells inside out, { radius, colour }.
local function shells(shape, list)
	for _, shell in ipairs(list) do
		globe(shape, shell[1], nil, { { math.huge, shell[2] } }, true, 10)
	end
end

-- Faceted crystal from `foot` along `way` with a black outline; `start` = share of its
-- width at the foot (0.62).
local function crystal(shape, foot, way, long, radius, p, start)
	way = way.Unit
	local side = way:Cross(math.abs(way.Y) > 0.9 and Vector3.xAxis or UP).Unit
	local out = side:Cross(way)
	local colors = { p.white, p.light, p.main, p.deep, p.main, p.light }
	for _, skin in ipairs({ { radius * 0.12 + 0.05, true }, { 0, false } }) do
		local grow, inside = skin[1], skin[2]
		local rows = { {}, {} }
		local tip, base = shape:point(foot + way * (long + grow * 3)), shape:point(foot - way * grow)
		for i = 1, 6 do
			local angle = (i + (i % 2 == 0 and 0.16 or 0)) / 6 * TAU
			local wide = i % 2 == 0 and 1 or 0.86
			local ray = side * cos(angle) + out * sin(angle)
			rows[1][i] = shape:point(foot + ray * (radius * (start or 0.62) * wide + grow))
			rows[2][i] = shape:point(foot + ray * (radius * wide + grow) + way * long * (i % 3 == 0 and 0.56 or 0.68))
		end
		local function face(a, b, c, color)
			shape:tri(a, inside and b or c, inside and c or b, color)
		end
		for i = 1, 6 do
			local j = i % 6 + 1
			local color = inside and p.dark or colors[i]
			face(rows[1][i], rows[1][j], rows[2][j], color)
			face(rows[1][i], rows[2][j], rows[2][i], color)
			face(rows[2][i], rows[2][j], tip, inside and p.dark or colors[(i + 1) % 6 + 1])
			face(base, rows[1][j], rows[1][i], inside and p.dark or p.deep)
		end
	end
end

Art.line, Art.circle, Art.strand, Art.mirrored, Art.polygram, Art.inked = line, circle, strand, mirrored, polygram, inked
Art.polyline, Art.bezier, Art.thorn, Art.ragged, Art.globe, Art.shells, Art.crystal = polyline, bezier, thorn, ragged, globe, shells, crystal

---------------------------------------------------------------- the pieces, by name
local DRAW = {}

-- Light left behind by an arrow or a sphere: 10 long towards -Z, head in front.
function DRAW.wake(shape, p)
	strand(shape, function(t)
		return v3(0, 0, -10 * t)
	end, function(t)
		return math.max(t, 0) ^ 0.8 * (1 - clamp((t - 0.72) / 0.28, 0, 1) ^ 2)
	end, 14, 8, { { p.dark, 1, 0.22 }, { p.deep, 1, 0.08 }, { p.main, 0.92, 0 }, { p.light, 0.62, 0 }, { p.white, 0.4, 0 } })
end
function DRAW.coil(shape, p)
	for half = 0, 1 do
		strand(shape, function(t)
			local a = t * TAU * 2.2 + half * math.pi
			local r = 1.5 - 0.5 * t
			return v3(cos(a) * r, sin(a) * r, -10 * t)
		end, function(t)
			return 0.34 * sin(math.pi * clamp(t, 0, 1)) ^ 0.7
		end, 40, 6, { { p.dark, 1, 0.12 }, { half == 0 and p.rim or p.main, 1, 0.02 }, { half == 0 and p.white or p.light, 0.6, 0 } })
	end
end

-- Magic circle, radius 10: every line is black below, coloured, white in the middle.
function DRAW.rune(shape, p)
	inked(shape, p, circle(9.5, 60), 0.8, true)
	inked(shape, p, circle(7.7, 48), 0.4, true)
	inked(shape, p, circle(3.5, 30), 0.5, true)
	for way = 0, 1 do
		local triangle = {}
		for i, at in ipairs(circle(7.7, 3)) do
			triangle[i] = CFrame.Angles(0, math.pi * way, 0) * at
		end
		inked(shape, p, triangle, 0.46, true)
	end
	for i = 0, 17 do -- marks between the two outer circles
		local turn = CFrame.Angles(0, i / 18 * TAU, 0)
		local tall = i % 3 == 0 and 0.62 or 0.36
		local mark = { turn * v3(0, 0, -8.6 - tall), turn * v3(0.24, 0, -8.6), turn * v3(0, 0, -8.6 + tall), turn * v3(-0.24, 0, -8.6) }
		for corner, at in ipairs(mark) do
			mark[corner] = shape:point(at + UP * 0.05)
		end
		shape:quad(mark[4], mark[3], mark[2], mark[1], i % 3 == 0 and p.rim or p.light)
	end
	for i = 0, 5 do -- a small moon on each corner of the star
		inked(shape, p, circle(1.1, 14, CFrame.Angles(0, i / 6 * TAU, 0) * v3(0, 0, -7.7)), 0.36, true)
	end
	local rim, middle = {}, shape:point(UP * 0.05)
	for i, at in ipairs(circle(1, 32)) do -- four-point star in the centre
		rim[i] = shape:point(at * 2.7 / (math.abs(at.X) ^ 0.55 + math.abs(at.Z) ^ 0.55) ^ 1.8 + UP * 0.05)
	end
	for i = 1, 32 do
		shape:tri(middle, rim[i % 32 + 1], rim[i], p.light)
	end
end

-- Curved black fang, 10 high, white-hot at the foot, bright along its edges.
function DRAW.fang(shape, p)
	local sides, foot = 5, { 0, 0.07, 0.14, 0.22, 0.34, 1 }
	local body = { p.white, p.light, p.main, p.deep, p.dark }
	local across = { 0, 0.1, 0.16, 0.84, 0.9, 1 }
	local uneven = { 0.7, 1.3, 0.85, 1.2, 1 }
	local function corner(i, row)
		local h = foot[row]
		h = row < 6 and h * uneven[i % sides + 1] or h
		local angle, r = i / sides * TAU, 1.8 * (1 - h) ^ 0.85
		return v3(sin(angle) * r, h * 10, cos(angle) * r - 1.8 * h * h)
	end
	for i = 0, sides - 1 do
		for row = 1, 5 do
			for band = 1, 5 do
				local color = band == 3 and body[row] or band % 4 == 1 and (row < 3 and p.light or p.main) or p.deep
				local a, b, c, d = corner(i, row), corner(i + 1, row), corner(i + 1, row + 1), corner(i, row + 1)
				local from, to = across[band], across[band + 1]
				local low1, low2 = shape:point(a:Lerp(b, from)), shape:point(a:Lerp(b, to))
				if row == 5 then
					shape:tri(low1, low2, shape:point(c), color)
				else
					shape:quad(low1, low2, shape:point(d:Lerp(c, to)), shape:point(d:Lerp(c, from)), color)
				end
			end
		end
	end
end

-- Flat feather made of stacked leaves, the same from both sides.
local function feather(shape, from, to, width, normal, colors)
	local along = to - from
	local side = along:Cross(normal).Unit * width
	for _, face in ipairs({ 1, -1 }) do
		for depth, color in ipairs(colors) do
			local k = ({ 1, 0.8, 0.54, 0.3 })[depth]
			local base = from + along * (depth - 1) * 0.05 + normal * face * depth * 0.02
			local outline = {}
			for i, corner in ipairs({ { 0, 0 }, { 0.2, 0.7 }, { 0.5, 1 }, { 0.78, 0.66 }, { 1, 0 }, { 0.7, -0.4 }, { 0.3, -0.5 } }) do
				outline[i] = shape:point(base + along * corner[1] * (k + 0.04 * (depth - 1)) + side * corner[2] * k)
			end
			for i = 2, #outline - 1 do
				local b, c = outline[i], outline[i + 1]
				shape:tri(outline[1], face == 1 and c or b, face == 1 and b or c, color)
			end
		end
	end
end

-- Spirit hawk that wraps an arrow; flies towards -Z, wings 9 studs across.
function DRAW.hawk(shape, p)
	local colors = { p.dark, p.main, p.light, p.white }
	local function wing(half)
		for i = 0, 4 do -- long feathers, the front one last
			local t = 1 - i / 4
			local root = v3(0.4 + 0.9 * (1 - t), 0.2 + i * 0.05, -1.6 + t * 2)
			local tip = v3(5.4 - 3.4 * t, 2 - 1.6 * t, 0.6 + 4.2 * t)
			feather(half, root, tip, 0.85, v3(-0.35, 1, 0).Unit, colors)
		end
		feather(half, v3(0.2, 0.55, -2.2), v3(3.4, 1.7, -0.4), 0.6, v3(-0.35, 1, 0).Unit, { p.dark, p.light, p.white }) -- shoulder
		feather(half, v3(0.15, 0, 2), v3(1.2, 0.1, 6.4), 0.5, UP, colors) -- tail
	end
	shape:at(CFrame.identity, wing)
	shape:at(CFrame.identity, wing, v3(-1, 1, 1))
	strand(shape, function(t) -- body, from the tail to the beak
		return v3(0, 0.25 - 0.35 * t * t, 2.6 - 6.8 * t)
	end, function(t)
		t = clamp(t, 0, 1)
		return 0.42 * sin(math.pi * t ^ 1.5) ^ 0.8
	end, 12, 8, { { p.dark, 1, 0.12 }, { p.main, 1, 0 }, { p.light, 0.72, 0 }, { p.white, 0.45, 0 } })
end

-- Hexagon border of flat rings; `at(x, y)` bends the plane, radius 1.
local function hexagon(shape, at, rings)
	local function corner(i, r)
		return shape:point(at(sin(i / 6 * TAU) * r, cos(i / 6 * TAU) * r))
	end
	for _, ring in ipairs(rings) do
		for i = 0, 5 do
			shape:quad(corner(i, ring[1]), corner(i + 1, ring[1]), corner(i + 1, ring[2]), corner(i, ring[2]), ring[3])
		end
	end
end

local function bulge(x, y)
	return v3(x, y, (x * x + y * y) * 0.22)
end

-- Shield of light, radius 1, bulging towards -Z.
function DRAW.shield(shape, p)
	hexagon(shape, bulge, { { 1, 0.95, p.dark }, { 0.95, 0.88, p.main }, { 0.88, 0.8, p.white }, { 0.8, 0.74, p.main }, { 0.74, 0.7, p.dark }, { 0.5, 0.46, p.main }, { 0.46, 0.41, p.white }, { 0.41, 0.37, p.main } })
	for i = 0, 5 do -- spokes, and a sun in the middle
		local turn = CFrame.Angles(0, 0, i / 6 * TAU)
		local function at(x, y)
			local q = turn * v3(x, y, 0)
			return shape:point(bulge(q.X, q.Y))
		end
		shape:quad(at(-0.035, 0.5), at(-0.02, 0.7), at(0.02, 0.7), at(0.035, 0.5), p.light)
		shape:tri(at(-0.09, 0.1), at(0, 0.33), at(0.09, 0.1), p.light)
		shape:tri(at(0, 0), at(-0.1, 0.12), at(0.1, 0.12), p.white)
	end
end
function DRAW.shieldGlass(shape, p)
	hexagon(shape, bulge, { { 0.7, 0.5, p.main }, { 0.37, 0, p.light } })
end

-- Dome of hexagons, radius 1, in four belts from the floor to the top. The honeycomb
-- is laid on a Mercator map, so its cells shrink towards the pole and keep their shape.
local BELTS = { { 0 }, { 1 }, { 2 }, { 3, 4, 5 } }
local CELLS = 9
local function honeycomb(shape, belt, rings)
	local wide = TAU / CELLS
	for _, row in ipairs(BELTS[belt]) do
		for i = 0, CELLS - 1 do
			local x0, y0 = (i + row % 2 / 2) * wide, -0.13 + row * wide * 0.866
			hexagon(shape, function(x, y)
				local around, height = x0 + x * wide * 0.565, 2 * math.atan(math.exp(y0 + y * wide * 0.565)) - math.pi / 2
				return v3(sin(around) * cos(height), sin(height), -cos(around) * cos(height))
			end, rings(i))
		end
	end
end
for belt = 1, 4 do
	DRAW["dome" .. belt] = function(shape, p)
		honeycomb(shape, belt, function(i)
			local rings = { { 0.99, 0.93, p.dark }, { 0.93, 0.88, p.main }, { 0.88, 0.81, p.white }, { 0.81, 0.76, p.main }, { 0.76, 0.71, p.dark } }
			if (i + belt) % 3 == 0 and belt < 4 then
				table.insert(rings, { 0.36, 0.28, p.main })
				table.insert(rings, { 0.2, 0, p.light })
			end
			return rings
		end)
	end
	DRAW["glass" .. belt] = function(shape, p)
		honeycomb(shape, belt, function(i)
			return { { 0.71, 0, i % 2 == 0 and p.main or p.light } }
		end)
	end
end
---- light and fire, along -Z
-- Column of light: hard ragged bands around a white core, round head, thin tail.
function DRAW.beam(shape, p)
	local ROWS, SIDES = 26, 12
	local dice, lobes = Random.new(41), {}
	for i = 1, SIDES do
		lobes[i] = ragged(dice, ROWS)
	end
	for index, layer in ipairs({ { p.dark, 0.98, 0.5 }, { p.deep, 0.92, 0.34 }, { p.main, 0.84, 0.18 }, { p.light, 0.6, 0.12 }, { p.white, 0.42, 0.04 } }) do
		local previous
		for row = 0, ROWS do
			local t = row / ROWS
			local fat = math.min(1, 0.12 + t * 5) * math.sqrt(math.max(0, 1 - clamp((t - 0.88) / 0.12, 0, 1) ^ 2))
			local ring = {}
			for i = 1, SIDES do
				local angle, r = i / SIDES * TAU, (layer[2] + layer[3] * lobes[i][ROWS - row]) * fat
				ring[i] = shape:point(v3(cos(angle) * r, sin(angle) * r, -10 * t - (1 - layer[2]) * -0.12))
			end
			for i = 1, previous and SIDES or 0 do
				local j = i % SIDES + 1
				if index < 5 then
					shape:quad(previous[j], ring[j], ring[i], previous[i], layer[1])
				else
					shape:quad(previous[i], ring[i], ring[j], previous[j], layer[1])
				end
			end
			previous = ring
		end
	end
end

-- Cone of fire out of a mouth at the origin, radius 1 at its far end, torn into tongues.
function DRAW.breath(shape, p)
	local ROWS, SIDES = 14, 18
	local dice, reach, wave = Random.new(6), {}, {}
	for i = 1, SIDES do
		reach[i], wave[i] = i % 2 == 0 and dice:NextNumber(0.86, 1) or dice:NextNumber(0.5, 0.68), dice:NextNumber(0, TAU)
	end
	for index, layer in ipairs({ { p.dark, 1.08, 1.02 }, { p.deep, 1, 1 }, { p.main, 0.9, 0.93 }, { p.light, 0.66, 0.8 }, { p.white, 0.4, 0.62 } }) do
		local previous
		for row = 0, ROWS do
			local t, ring = row / ROWS, {}
			for i = 1, SIDES do
				local angle = i / SIDES * TAU + t * 0.7
				local r = layer[2] * (0.1 + 0.86 * t ^ 0.85) * (1 + 0.1 * sin(t * 9 + wave[i])) * (i % 2 == 0 and 1 or 1 - 0.28 * t)
				ring[i] = shape:point(v3(cos(angle) * r, sin(angle) * r, -10 * t * (1 - (1 - reach[i]) * t ^ 2) * layer[3]))
			end
			for i = 1, previous and SIDES or 0 do
				local j = i % SIDES + 1
				if index < 5 then
					shape:quad(previous[j], ring[j], ring[i], previous[i], layer[1])
				else
					shape:quad(previous[i], ring[i], ring[j], previous[j], layer[1])
				end
			end
			previous = ring
		end
	end
end

---- blades, ice, lightning
-- Great sword of light: point at the origin, 10 high, flat towards +Z and -Z.
function DRAW.sword(shape, p)
	local function blade(grow)
		return mirrored({ v2(0, -grow * 2.4), v2(0.62 + grow, 1.3), v2(0.5 + grow, 2.6), v2(0.74 + grow, 5.4), v2(0.6 + grow, 6.4 + grow) })
	end
	shape:plate(blade(0.12), { thick = 0.3, bevel = 0.04, face = p.dark, edge = p.dark })
	shape:plate(blade(0), { thick = 0.42, bevel = 0.2, trim = 0.1, edge = p.white, border = p.main, face = p.light })
	shape:plate(mirrored({ v2(0, 0.9), v2(0.13, 2), v2(0.1, 6) }), { thick = 0.56, bevel = 0.05, edge = p.main, face = p.deep })
	for _, skin in ipairs({ { 0.12, 0.42, p.dark, p.dark }, { 0, 0.6, p.main, p.rim } }) do -- winged guard
		local g = skin[1]
		shape:plate(mirrored({ v2(0, 5.7 - g), v2(0.5, 6 - g), v2(1.5 + g, 5.5 - g * 2), v2(2.1 + g * 1.6, 6.2), v2(1.9 + g, 7.5 + g * 2), v2(1.3, 6.7 + g), v2(0.4 + g, 7 + g) }), { thick = skin[2], bevel = 0.08, face = skin[3], edge = skin[4] })
	end
	shape:plate({ v2(0, 5.9), v2(0.42, 6.45), v2(0, 7), v2(-0.42, 6.45) }, { thick = 0.84, bevel = 0.12, edge = p.light, face = p.white })
	shape:plate(mirrored({ v2(0, 6.8), v2(0.2, 6.8), v2(0.2, 9.2) }), { thick = 0.38, bevel = 0.06, face = p.deep, edge = p.dark })
	shape:plate({ v2(0, 9), v2(0.44, 9.5), v2(0, 10.1), v2(-0.44, 9.5) }, { thick = 0.6, bevel = 0.12, trim = 0.06, edge = p.dark, border = p.main, face = p.white })
end

function DRAW.lance(shape, p) -- falling crystal
	crystal(shape, UP * 10, -UP, 10, 0.95, p, 0.1)
end
function DRAW.ice(shape, p) -- crystals growing out of the floor
	crystal(shape, v3(0, -0.4, 0), v3(0.05, 1, -0.1), 10.2, 1.45, p)
	for i, small in ipairs({ { 0.62, 0.95 }, { 0.42, 0.8 }, { 0.54, 0.86 }, { 0.32, 0.7 }, { 0.46, 0.8 } }) do
		local angle = i / 5 * TAU + 0.5
		local out = v3(sin(angle), 0, cos(angle))
		crystal(shape, out * 0.8 - UP * 0.3, out * 0.55 + UP, 10 * small[1], small[2], p)
	end
end

-- Block of ice around something, radius 1, 2.2 high: panes and their edges apart.
local function block(face, edge)
	local dice, rows = Random.new(12), {}
	for r, ring in ipairs({ { 0, 1.02 }, { 0.7, 1.1 }, { 1.6, 0.92 }, { 2.05, 0.5 } }) do
		rows[r] = {}
		for i = 1, 7 do
			local angle, wide = (i + r * 0.5 + dice:NextNumber(-0.12, 0.12)) / 7 * TAU, ring[2] * dice:NextNumber(0.92, 1.06)
			rows[r][i] = v3(sin(angle) * wide, ring[1] + (r > 1 and dice:NextNumber(-0.1, 0.1) or 0), cos(angle) * wide)
		end
	end
	local top = UP * 2.2
	for i = 1, 7 do
		local j = i % 7 + 1
		for r = 1, 3 do
			face(rows[r][i], rows[r][j], rows[r + 1][i], (i + r) % 3)
			face(rows[r][j], rows[r + 1][j], rows[r + 1][i], (i + r + 1) % 3)
			edge(rows[r][i], rows[r + 1][i])
			edge(rows[r][j], rows[r + 1][i])
		end
		edge(rows[3][i], rows[3][j])
		edge(rows[4][i], rows[4][j])
		face(rows[4][i], rows[4][j], top, i % 2)
	end
end
function DRAW.iceGlass(shape, p)
	block(function(a, b, c, tint)
		shape:tri(shape:point(a), shape:point(b), shape:point(c), tint == 0 and p.white or tint == 1 and p.light or p.main)
	end, function() end)
end
function DRAW.iceEdge(shape, p)
	block(function() end, function(a, b)
		strand(shape, polyline({ a, b }), function(t)
			return 0.034 + 0.016 * sin(clamp(t, 0, 1) * math.pi)
		end, 1, 5, { { p.dark, 1, 0.03 }, { p.white, 1, 0 } })
	end)
end

local function zigzag(dice, from, to, count, sway)
	local points, along = { from }, to - from
	local side = along:Cross(math.abs(along.Unit.Z) > 0.9 and UP or Vector3.zAxis).Unit
	for i = 1, count - 1 do
		local way = (i % 2 == 0 and 1 or -1) * dice:NextNumber(0.45, 1)
		points[i + 1] = from + along * ((i + dice:NextNumber(-0.28, 0.28)) / count) + side * way * sway + v3(0, 0, dice:NextNumber(-1, 1) * sway * 0.8)
	end
	points[count + 1] = to
	return points
end
-- Fat comic lightning, +Y from 0 to 10, with forks.
for drawing = 1, 2 do
	DRAW["bolt" .. drawing] = function(shape, p)
		local dice = Random.new(60 + drawing * 7)
		local function limb(points, width, sharp)
			strand(shape, polyline(points), function(t)
				t = clamp(t, 0, 1)
				return width * (sharp and (1 - t) ^ 0.7 or 0.5 + 0.5 * sin(math.pi * t) ^ 0.6)
			end, #points - 1, 5, { { p.dark, 1.1, 0.24 }, { p.main, 1.1, 0.09 }, { p.light, 0.8, 0 }, { p.white, 0.5, 0 } })
		end
		local spine = zigzag(dice, Vector3.zero, UP * 10, 8, 0.85)
		limb(spine, 0.32)
		for i = 2, 7 do -- forks run on towards the ground
			if i % 2 == drawing % 2 or i == 4 then
				local angle = dice:NextNumber(0, TAU)
				local way = v3(sin(angle), -0.75, cos(angle)).Unit
				limb(zigzag(dice, spine[i], spine[i] + way * dice:NextNumber(1.8, 3), 4, 0.35), 0.2, true)
			end
		end
	end
end

---- dragon, about 5 long, looking towards -Z
local HULL = { v2(0, 1), v2(0.72, 0.78), v2(1, 0.1), v2(0.74, -0.7), v2(0, -1), v2(-0.74, -0.7), v2(-1, 0.1), v2(-0.72, 0.78) }
-- Skin over cross-sections from back to front: { z, y, half width, up, down }. `paint` =
-- colours of the four sides from the crest to the belly.
local function hull(shape, sections, paint, ink)
	for _, skin in ipairs({ { 0.1, true }, { 0, false } }) do
		local grow, inside = skin[1], skin[2]
		local rows = {}
		for s, section in ipairs(sections) do
			rows[s] = {}
			local z = section[1] + (s == 1 and grow or s == #sections and -grow or 0)
			for i, corner in ipairs(HULL) do
				rows[s][i] = shape:point(v3(corner.X * (section[3] + grow), section[2] + corner.Y * ((corner.Y > 0 and section[4] or section[5]) + grow), z))
			end
		end
		local function face(a, b, c, color)
			shape:tri(a, inside and c or b, inside and b or c, inside and ink or color)
		end
		for s = 1, #rows - 1 do
			for i = 1, 8 do
				local j = i % 8 + 1
				local color = paint[i <= 4 and i or 9 - i]
				face(rows[s][i], rows[s][j], rows[s + 1][j], color)
				face(rows[s][i], rows[s + 1][j], rows[s + 1][i], color)
			end
		end
		for i = 2, 7 do
			face(rows[1][1], rows[1][i + 1], rows[1][i], paint[4])
			face(rows[#rows][1], rows[#rows][i], rows[#rows][i + 1], paint[2])
		end
	end
end
function DRAW.dragon(shape, p)
	hull(shape, { { 1.7, 0.3, 0.7, 0.66, 0.6 }, { 0.9, 0.42, 1, 0.84, 0.72 }, { 0, 0.42, 1.04, 0.9, 0.6 }, { -0.7, 0.28, 0.72, 0.6, 0.5 }, { -1.6, 0.14, 0.52, 0.4, 0.42 }, { -2.3, 0.14, 0.5, 0.44, 0.4 }, { -2.75, 0.02, 0.28, 0.24, 0.28 } }, { p.light, p.main, p.main, p.deep }, p.dark)
	for _, side in ipairs({ 1, -1 }) do
		shape:at(CFrame.identity, function(half)
			local horn, flame = { p.dark, p.light, p.white }, { p.dark, p.deep, p.main, p.light }
			thorn(half, { v3(0.5, 1.05, 0.5), v3(0.9, 2.1, 1.1), v3(1.5, 2.1, 2.5), v3(1.3, 2.9, 4) }, 0.34, horn, 9)
			thorn(half, { v3(0.95, 0.5, 0.8), v3(1.7, 0.7, 1.2), v3(2, 0.3, 2.4) }, 0.24, horn)
			thorn(half, { v3(0.8, -0.1, 0.7), v3(1.4, -0.4, 1.1), v3(1.5, -0.5, 2) }, 0.18, horn)
			thorn(half, { v3(0.12, 0.5, -2.2), v3(0.3, 1, -2.1), v3(0.34, 1.1, -1.5) }, 0.14, horn) -- nose
			thorn(half, { v3(0.24, 0.82, -1.1), v3(0.8, 1.2, -0.7), v3(1.3, 1.36, 0.5) }, 0.2, { p.dark, p.deep, p.main }) -- brow
			strand(half, bezier({ v3(0.5, 0.62, -0.98), v3(0.84, 0.72, -0.66), v3(1.04, 0.86, -0.14) }), function(t) -- eye
				return 0.16 * sin(math.pi * clamp(t, 0, 1)) ^ 0.7
			end, 7, 6, { { p.dark, 1, 0.08 }, { p.rim, 1, 0.02 }, { p.white, 0.72, 0 } })
			for i = 0, 4 do -- mane
				local angle = 0.35 + i * 0.52
				local out = v3(sin(angle), cos(angle), 0)
				thorn(half, { out * 0.7 + v3(0, 0.3, 1.2), out * 1.5 + v3(0, 0.3, 2), out * 0.9 + v3(0, 0.4, 3.2), out * 1.5 + v3(0, 0.6, 4.2 + i % 2 * 0.9) }, 0.42, flame, 8)
			end
			for i = 0, 4 do -- teeth
				local z = -2.45 + i * 0.44
				local long = i % 2 == 0 and 0.62 or 0.36
				thorn(half, { v3(0.4 - (i == 0 and 0.1 or 0), -0.1, z), v3(0.46, -0.3, z), v3(0.38, -0.2 - long, z + 0.12) }, 0.12, { p.dark, p.white }, 4)
			end
		end, v3(side, 1, 1))
	end
end
function DRAW.dragonJaw(shape, p) -- hinge at the origin
	hull(shape, { { 0.3, -0.14, 0.62, 0.2, 0.34 }, { -0.8, -0.14, 0.46, 0.14, 0.28 }, { -1.9, -0.06, 0.4, 0.14, 0.22 }, { -2.7, 0.06, 0.2, 0.12, 0.14 } }, { p.deep, p.rim, p.main, p.deep }, p.dark)
	for _, side in ipairs({ 1, -1 }) do
		for i = 0, 3 do
			local z = -2.4 + i * 0.5
			thorn(shape, { v3(side * 0.32, 0, z), v3(side * 0.38, 0.2, z), v3(side * 0.32, i == 0 and 0.62 or 0.4, z + 0.1) }, 0.11, { p.dark, p.white }, 4)
		end
		thorn(shape, { v3(side * 0.4, -0.2, -0.4), v3(side * 0.7, -0.6, 0), v3(side * 0.6, -0.9, 0.9) }, 0.2, { p.dark, p.main, p.light })
	end
	thorn(shape, { v3(0, -0.15, -2.3), v3(0, -0.7, -2.1), v3(0, -1, -1.2) }, 0.18, { p.dark, p.main, p.light })
end

---- sky
-- Fat five-point star, radius 1, the same from +Z and -Z: each arm half lit, half dark.
function DRAW.star(shape, p)
	local function corner(i, k, z)
		local angle, r = i / 10 * TAU, i % 2 == 0 and 1 or 0.48
		return shape:point(v3(sin(angle) * r * k, cos(angle) * r * k, z))
	end
	for _, face in ipairs({ 1, -1 }) do
		for _, layer in ipairs({ { 1.3, p.dark, p.dark, 0.05, 0.05 }, { 1.12, p.main, p.main, 0.12, 0.12 }, { 0.92, p.white, p.light, 0.2, 0.42 } }) do
			for i = 0, 9 do
				local a, b, c = shape:point(v3(0, 0, face * layer[5])), corner(i, layer[1], face * layer[4]), corner(i + 1, layer[1], face * layer[4])
				shape:tri(a, face == 1 and c or b, face == 1 and b or c, i % 2 == 0 and layer[2] or layer[3])
			end
		end
	end
end

function DRAW.sun(shape, p) -- boiling ball, radius 1
	shells(shape, { { 1.2, p.dark }, { 1.13, p.deep }, { 1.06, p.main } })
	globe(shape, 1, function(at)
		return math.noise(at.X * 2.1 + 3.3, at.Y * 2.1 + at.X * 0.9, at.Z * 2.1 + 7.7)
	end, { { -0.24, p.deep }, { -0.1, p.main }, { 0.12, p.light }, { math.huge, p.white } }, false, 16)
end
function DRAW.corona(shape, p) -- flames all around it
	for i = 0, 25 do
		local y = 1 - (i + 0.5) / 26 * 2
		local angle, wide = i * 2.39996, math.sqrt(1 - y * y)
		local out = v3(cos(angle) * wide, y, sin(angle) * wide)
		local side = out:Cross(math.abs(out.Y) > 0.9 and Vector3.xAxis or UP).Unit
		local long = i % 3 == 0 and 1.1 or 0.6
		thorn(shape, { out * 0.86, out * (1 + long * 0.4) + side * 0.34, out * (1 + long * 0.7) - side * 0.12, out * (1 + long) + side * 0.4 }, 0.2, { p.deep, p.main, p.light, p.white }, 7)
	end
end

function DRAW.hole(shape, p) -- black ball, radius 1, in burning rims
	shells(shape, { { 1.46, p.dark }, { 1.36, p.deep }, { 1.27, p.main }, { 1.17, p.light }, { 1.08, p.white } })
	globe(shape, 1, nil, { { math.huge, p.dark } }, false, 12)
end
-- Whirl of torn light, radius 10; it turns towards smaller angles.
function DRAW.whirl(shape, p)
	local function arm(start, sweep, far, near, width, height, bands)
		local previous
		for i = 0, 34 do
			local t = i / 34
			local angle, r = start + sweep * t, far + (near - far) * t ^ 0.75
			local fat, row = width * sin(math.pi * t ^ 0.7) ^ 0.75 * (1 - 0.4 * t), {}
			for b = 0, #bands do
				local reach = r + fat * (0.5 - b / #bands)
				row[b] = shape:point(v3(sin(angle) * reach, height, -cos(angle) * reach))
			end
			for b = 1, previous and #bands or 0 do
				shape:quad(previous[b - 1], previous[b], row[b], row[b - 1], bands[b])
			end
			previous = row
		end
	end
	for i = 0, 3 do
		local start = i / 4 * TAU
		arm(start, 3.6, 9.5, 1.6, 2.5, i * 0.05, { p.dark, p.deep, p.main, p.main, p.light, p.white })
		arm(start + 0.8, 2.4, 10, 4.6, 0.75, 0.24 + i * 0.03, { p.dark, p.rim, p.rim, p.dark })
		arm(start + 0.3, 2.6, 6.8, 2, 0.6, 0.36 + i * 0.03, { p.main, p.white, p.white })
	end
end

local OPTIONS = {} -- [piece] = { flat = seen from both sides, solid = hidden around the camera }
for _, kind in ipairs({ "rune", "hawk", "shield", "shieldGlass", "whirl", "star", "iceGlass" }) do
	OPTIONS[kind] = { flat = true }
end
for belt = 1, 4 do
	OPTIONS["dome" .. belt], OPTIONS["glass" .. belt] = { flat = true }, { flat = true }
end
for _, kind in ipairs({ "beam", "breath", "sun", "corona", "hole", "ice", "sword" }) do
	OPTIONS[kind] = { flat = OPTIONS[kind] ~= nil, solid = true }
end

-- New piece of a class file: paint(shape, palette) draws it once per palette.
function Art.draw(kind, paint, options)
	assert(not DRAW[kind], "piece drawn twice: " .. kind)
	DRAW[kind], OPTIONS[kind] = paint, options or {}
end

---------------------------------------------------------------- parts on loan
local MAX_SCENES = 60
local MAX_LENT = 220 -- parts on screen at the same time
local MAX_SPARE = 24 -- of one drawing kept for the next cast
local shelves = {} -- [kind .. colours] = { size, center, spare parts... }
local lent = 0

local function shelfOf(kind, palette)
	return kind .. "/" .. palette.main:ToHex() .. palette.light:ToHex()
end

local function newPart(kind, palette)
	return MeshKit.part("Vfx/" .. shelfOf(kind, palette), function(shape)
		DRAW[kind](shape, palette)
	end, { twoSided = OPTIONS[kind] ~= nil and OPTIONS[kind].flat == true })
end

-- Bakes a drawing the first time (yields). False when meshes cannot be made here.
local function ready(kind, palette)
	local key = shelfOf(kind, palette)
	if not shelves[key] then
		if not DRAW[kind] then
			error("no piece called " .. tostring(kind), 2)
		end
		local ok, part = pcall(newPart, kind, palette)
		if not ok then
			warn("[Skill] " .. tostring(part))
			return false
		end
		shelves[key] = shelves[key] or { size = part.Size, center = -part.PivotOffset.Position }
		part:Destroy()
	end
	return true
end
Art.ready = ready

local folder = Instance.new("Folder")
folder.Name = "SkillShapes"
folder.Parent = workspace
Art.folder = folder

local function take(kind, palette)
	local shelf = shelves[shelfOf(kind, palette)]
	local part = table.remove(shelf)
	if not part then
		part = newPart(kind, palette)
		part.Anchored, part.CastShadow = true, false
		part.Material = Enum.Material.Neon
	end
	part.Transparency = 1
	part.Parent = folder
	lent += 1
	return { part = part, shelf = shelf, solid = OPTIONS[kind] and OPTIONS[kind].solid }
end

local function give(piece)
	lent -= 1
	if #piece.shelf < MAX_SPARE then
		piece.part.Parent = nil
		table.insert(piece.shelf, piece.part)
	else
		piece.part:Destroy()
	end
end

local scenes, clock = {}, nil
local moving, frames = {}, {}

-- `scale` is a number or a Vector3; `fade` is the transparency (0 when left out).
local function place(piece, frame, scale, fade)
	scale = type(scale) == "number" and Vector3.one * scale or scale
	local size = (piece.shelf.size * scale):Max(Vector3.one * 0.02)
	local at = frame * CFrame.new(piece.shelf.center * scale)
	if piece.solid then -- never show the inside of a shape that wraps the camera
		local eye = at:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position):Abs() - size / 2
		fade = math.max(eye.X, eye.Y, eye.Z) < 0.5 and 1 or fade
	end
	piece.part.Size = size
	piece.part.Transparency = fade or 0
	table.insert(moving, piece.part)
	table.insert(frames, at)
end

local function step()
	local now = os.clock()
	for i = #scenes, 1, -1 do
		local scene = scenes[i]
		local age = now - scene.began
		local ok, alive = true, false
		if age < scene.life and not scene.cast.stopped then
			ok, alive = pcall(scene.draw, age)
			if not ok then
				warn("[Skill] " .. tostring(alive))
			end
		end
		if not ok or alive == false then
			for _, piece in ipairs(scene.pieces) do
				give(piece)
			end
			table.remove(scenes, i)
		end
	end
	if #moving > 0 then
		workspace:BulkMoveTo(moving, frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moving)
		table.clear(frames)
	end
	if #scenes == 0 then
		clock:Disconnect()
		clock = nil
	end
end

-- Lends the pieces to `body(pieces)`, which returns draw(age); false ends it early.
-- A late bake does not shift the moment: `age` counts from this call.
local function show(cast, kinds, life, body)
	local began = os.clock()
	task.spawn(function()
		for _, kind in ipairs(kinds) do
			if not ready(kind, cast.palette) then
				return
			end
		end
		if #scenes >= MAX_SCENES or lent + #kinds > MAX_LENT or os.clock() - began > life or cast.stopped then
			return
		end
		local pieces = {}
		for i, kind in ipairs(kinds) do
			pieces[i] = take(kind, cast.palette)
		end
		table.insert(scenes, { began = began, life = life, pieces = pieces, draw = body(pieces), cast = cast })
		clock = clock or RunService.RenderStepped:Connect(step)
	end)
end
Art.show, Art.place = show, place

local function easeOut(t)
	return 1 - (1 - clamp(t, 0, 1)) ^ 3
end

local function overshoot(t)
	t = clamp(t, 0, 1) - 1
	return 1 + 2.7 * t ^ 3 + 1.7 * t ^ 2
end
Art.easeOut, Art.overshoot = easeOut, overshoot

---------------------------------------------------------------- who is casting
-- Share of the small pieces to draw: my own moves in full, less for others when they
-- are far away or when many cast at the same time.
local load, loadAt = 0, 0
local function detailOf(position, own)
	local now = os.clock()
	load = math.max(0, load - (now - loadAt) * 4) + 1
	loadAt = now
	if own then
		return 1
	end
	local far = Kit.viewDistance(position)
	return (far > 160 or load > 16) and 0 or (far > 80 or load > 8) and 0.5 or 1
end

-- `character` is nil when the caster has not reached this client, or in a demonstration.
-- options = { skill, class, aimed, quiet = no shake, flash or camera kick }
function Art.castOf(origin, target, palette, character, options)
	local o = options or {}
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local flat = v3(target.X - origin.Position.X, 0, target.Z - origin.Position.Z)
	local ahead = v3(origin.LookVector.X, 0, origin.LookVector.Z)
	local awake = character ~= nil and character:GetAttribute("Awakened") ~= nil
	local own = root ~= nil and character == Players.LocalPlayer.Character
	local skill, began = o.skill, os.clock()
	local cast = {
		root = root,
		class = o.class or character and character:GetAttribute("Class"),
		action = character and character:GetAttribute("Action"),
		palette = palette,
		start = origin.Position,
		target = target,
		look = flat.Magnitude > 0.1 and flat.Unit or ahead.Magnitude > 0.01 and ahead.Unit or -Vector3.zAxis,
		drop = o.drop or humanoid and root and humanoid.HipHeight + root.Size.Y / 2 or 2.8,
		awake = awake,
		big = awake and 1.35 or 1,
		own = own,
		quiet = o.quiet == true,
		detail = o.quiet and 1 or detailOf(origin.Position, own),
		aimed = o.aimed or {},
		skill = skill,
		contact = skill and skill.Contact or 0,
	}
	local ticks = skill and skill.Ticks or 1
	local interval = skill and skill.Interval or 0
	cast.last = cast.contact + (ticks - 1) * interval

	local function guarded(f, ...)
		if cast.stopped then
			return
		end
		local ok, message = pcall(f, ...)
		if not ok then
			warn("[Skill] " .. tostring(message))
			if cast.failed then
				cast.failed()
			end
		end
	end
	function cast.at(seconds, f, ...)
		local wait = seconds - (os.clock() - began)
		if wait <= 0 then
			task.spawn(guarded, f, ...)
		else
			task.delay(wait, guarded, f, ...)
		end
	end
	function cast.hits(f, lead)
		for n = 1, ticks do
			cast.at(cast.contact + (n - 1) * interval - (lead or 0), f, n)
		end
	end
	function cast.stop()
		cast.stopped = true
	end
	return cast
end

-- Where the caster is now, looking at the target of the cast.
local function stand(cast)
	local at = cast.root and cast.root.Parent and cast.root.Position or cast.start
	return CFrame.lookAt(at, at + cast.look)
end

local function floorOf(cast, point)
	return v3(point.X, cast.start.Y - cast.drop, point.Z)
end

local function many(cast, count)
	return math.floor(count * cast.detail + 0.5)
end
Art.stand, Art.floorOf, Art.many = stand, floorOf, many

-- Nothing may fill the screen: size of a shape that faces the camera.
local function fit(position, size)
	return math.min(size, Kit.viewDistance(position) * 0.4)
end
Art.fit = fit

-- Random floor point inside a circle.
function Art.scatter(cast, center, radius)
	local angle, far = random:NextNumber(0, TAU), radius * math.sqrt(random:NextNumber())
	return floorOf(cast, center) + v3(sin(angle), 0, cos(angle)) * far
end

-- Where a Chain or a Volley goes: the monsters the server aimed at (repeated ones stay
-- repeated), or points fanned out ahead when there is none.
function Art.preys(cast, count)
	local list = {}
	for _, prey in ipairs(cast.aimed) do
		if prey.Parent and #list < count then
			table.insert(list, { at = prey:GetPivot().Position, hit = true, model = prey })
		end
	end
	if #list == 0 then
		local reach = cast.skill and cast.skill.Range or 30
		for i = 1, count do
			local spread = count > 1 and (i - (count + 1) / 2) / ((count - 1) / 2) or 0 -- -1 to 1
			local way = (CFrame.lookAt(Vector3.zero, cast.look) * CFrame.Angles(0, -spread * rad(50), 0)).LookVector
			list[i] = { at = floorOf(cast, cast.start) + way * reach * 0.8 + UP * 2, hit = false }
		end
	end
	return list
end

---------------------------------------------------------------- camera
function Art.shake(cast, position, strength, range)
	if not cast.quiet then
		Kit.shake(position, strength, range)
	end
end

-- The big moment of a skill: flash, camera kick, shake and light.
function Art.thunder(cast, position, shake)
	if not cast.quiet then
		Kit.flash(position, cast.palette.main, 0.24)
		Kit.fovPunch(position, 10)
		Kit.shake(position, shake)
	end
	if cast.detail > 0 then
		Kit.light(Kit.anchor(position + UP * 3, 0.7), cast.palette.main, 44, 5, 0.7)
	end
end

---------------------------------------------------------------- effects shared with the basic blows
function Art.blow(cast, position, size, ring)
	size = fit(position, size * cast.big * clamp(Kit.viewDistance(position) / 24, 1, 1.6)) -- still readable far away
	position = v3(position.X, math.max(position.Y, cast.start.Y - cast.drop + size * 0.55), position.Z)
	Energy.impact(position, cast.palette, { size = size, streaks = many(cast, 6), glints = many(cast, 2), ring = ring == true })
	if cast.detail == 1 then
		Kit.light(Kit.anchor(position, 0.35), cast.palette.main, 14 + size * 2, 3, 0.35)
	end
end

-- Black lightning of an awakened hero, falling around a point.
function Art.dread(cast, ground, radius, count)
	if not cast.awake then
		return
	end
	for i = 1, math.max(1, many(cast, count)) do
		task.delay((i - 1) * 0.05, function()
			local angle = (i + random:NextNumber(-0.3, 0.3)) / count * TAU
			local foot = ground + v3(sin(angle), 0, cos(angle)) * radius * random:NextNumber(0.5, 1)
			if Kit.viewDistance(foot) > 13 then -- never across the screen
				Energy.thorns(foot + v3(random:NextNumber(-3, 3), radius * 1.1 + 3, random:NextNumber(-3, 3)), foot, cast.palette, { width = 0.55 + radius * 0.02, time = 0.32 })
			end
		end)
	end
end

-- Spikes breaking out of the floor in a circle and sinking back: kind "fang" (left out)
-- or "ice", or any piece that is 10 high.
function Art.fangs(cast, ground, radius, count, height, life, kind)
	local kinds = table.create(math.max(3, many(cast, count)), kind or "fang")
	show(cast, kinds, life, function(pieces)
		local list = {}
		for i, piece in ipairs(pieces) do
			local angle = (i + random:NextNumber(-0.25, 0.25)) / #pieces * TAU
			local base = CFrame.new(ground) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -radius * random:NextNumber(0.85, 1.1))
			local tall = height * (i % 2 == 0 and 1 or 0.66) * random:NextNumber(0.85, 1.15)
			if Kit.isNear(base.Position) then
				tall = math.min(tall, 2.4) -- low in front of the camera and around me
			end
			list[i] = { piece = piece, base = base * CFrame.Angles(rad(random:NextNumber(-14, 2)), random:NextNumber(-0.4, 0.4), 0), tall = tall, delay = random:NextNumber(0, 0.07) }
		end
		return function(age)
			for _, fang in ipairs(list) do
				local up = overshoot((age - fang.delay) / 0.14) * (1 - clamp((age - life + 0.3) / 0.3, 0, 1) ^ 2)
				place(fang.piece, fang.base * CFrame.new(0, -fang.tall * (1.05 - up), 0), v3(fang.tall * 0.12, fang.tall / 10, fang.tall * 0.12))
			end
		end
	end)
end

-- Magic circle; `frame` has its face up.
function Art.rune(cast, frame, radius, life, spin)
	show(cast, { "rune" }, life, function(pieces)
		return function(age)
			local wide = radius / 10 * overshoot(age / 0.16) * clamp((life - age) / 0.14, 0.01, 1)
			place(pieces[1], frame * CFrame.Angles(0, age * spin, 0), v3(wide, 1, wide))
		end
	end)
end

-- Magic circle standing in front of the caster, drawn side towards him.
function Art.gate(cast, at, radius, life)
	Art.rune(cast, CFrame.lookAt(at, at + cast.look) * CFrame.Angles(rad(90), 0, 0), radius, life, 7)
end

-- Point beside the staff or bow of the caster.
function Art.muzzle(cast, right, up, ahead)
	return (stand(cast) * CFrame.new(right, up, -ahead)).Position
end

-- Light that a projectile leaves on its way ("wake" or "coil"): grows with it, then its
-- tail catches up.
function Art.trace(cast, kind, from, to, seconds, width)
	local life, length = seconds + 0.2, (to - from).Magnitude
	show(cast, { kind }, life, function(pieces)
		return function(age)
			local head, tail = clamp(age / seconds, 0.03, 1), easeOut((age - seconds * 0.8) / (life - seconds * 0.8)) * 0.97
			local thick = width * (1 - 0.7 * clamp((age - seconds) / 0.2, 0, 1))
			place(pieces[1], CFrame.lookAt(from:Lerp(to, tail), to) * CFrame.Angles(0, 0, age * 9), v3(thick, thick, length / 10 * math.max(head - tail, 0.02)))
		end
	end)
end

-- Moves an Energy.projectile along a curve pushed aside by `bend`, then calls done().
function Art.shoot(body, from, to, seconds, bend, done)
	local control = from:Lerp(to, 0.5) + bend
	Kit.animate(seconds, function(alpha)
		local a, b = from:Lerp(control, alpha), control:Lerp(to, alpha)
		if (b - a).Magnitude > 0.01 then
			local at = a:Lerp(b, alpha)
			body:place(CFrame.lookAt(at, at + b - a))
		end
	end, function()
		body:stop()
		if done then
			done()
		end
	end)
end

-- Cut of the weapon. `roll` = degrees the right side is raised; side -1 cuts from right to
-- left. options = { right, high, ahead (studs), dip, turn (degrees), time, hold, velocity }
function Art.slash(cast, roll, side, radius, options)
	local o = options or {}
	Energy.slash(stand(cast) * CFrame.new(o.right or 0, o.high or 0.4, -(o.ahead or 0)) * CFrame.Angles(rad(o.dip or 8), rad(o.turn or 0), rad(roll)), cast.palette, {
		radius = radius * cast.big, side = side, time = (o.time or 0.36) * (cast.awake and 0.85 or 1), hold = o.hold, velocity = o.velocity,
	})
end

-- Spirit arrow and its light; `hawk` gives it wings, banked by so many degrees.
-- done() runs when it arrives.
function Art.arrow(cast, from, to, seconds, size, hawk, done)
	Art.trace(cast, "wake", from, to, seconds, size * 0.55)
	if hawk then
		show(cast, { "hawk" }, seconds, function(pieces)
			return function(age)
				local at = from:Lerp(to, age / seconds)
				local spread = size * 0.85 * easeOut(age / 0.1)
				place(pieces[1], CFrame.lookAt(at, at + to - from) * CFrame.Angles(0, 0, rad(hawk)), v3(spread, size * 0.85, size))
			end
		end)
	end
	Art.shoot(Energy.projectile("arrow", cast.palette, { size = size }), from, to, seconds, Vector3.zero, done)
end

-- Dome of hexagons that follows the caster and bursts at the end of `life`.
Art.DOME = { "dome1", "dome2", "dome3", "dome4", "glass1", "glass2", "glass3", "glass4" }
function Art.dome(cast, life, size)
	local radius = (size or 7.4) * cast.big
	local glass = cast.own and 0.88 or 0.74 -- the owner has to see through it
	show(cast, Art.DOME, life, function(pieces)
		return function(age)
			if cast.root and not cast.root.Parent then
				return false
			end
			local center = stand(cast).Position
			local open = clamp((age - life + 0.3) / 0.3, 0, 1) -- bursts at the end
			for belt = 1, 4 do
				local rise = overshoot((age - belt * 0.05) / 0.2)
				local way = belt % 2 == 0 and -1 or 1
				local frame = CFrame.new(center - UP * (1 - rise) * radius) * CFrame.Angles(0, way * (age * 0.16 + (1 - rise) * 1.4), 0)
				local pulse = 1 + 0.012 * sin(age * 5 - belt) + open * (0.2 + belt * 0.06)
				local wide = radius * math.max(rise, 0.05) * pulse
				local settled = cast.own and 0.35 * clamp((age - 0.6) / 0.4, 0, 1) or 0
				place(pieces[belt], frame, wide, settled + (1 - settled) * open ^ 2)
				-- a band of light climbs the dome
				local shine = math.max(0, 1 - math.abs((age * 1.1 % 2) * 4 - belt) * 1.2) * 0.22
				place(pieces[belt + 4], frame, wide * 0.985, glass - shine + (1 - glass + shine) * open)
			end
		end
	end)
end

---------------------------------------------------------------- effects for the skills
-- Column of light from one point to another. o = { width = 2 (radius), time = 0.5, grow =
-- 0.08 (seconds to reach the end), coil = true (spiral around it) }
function Art.beam(cast, from, to, options)
	local o = options or {}
	local width, life, grow = o.width or 2, o.time or 0.5, o.grow or 0.08
	local length = (to - from).Magnitude
	show(cast, o.coil == false and { "beam" } or { "beam", "coil", "coil" }, life, function(pieces)
		return function(age)
			local head = clamp(age / grow, 0.04, 1)
			local thin = clamp((life - age) / math.min(0.2, life * 0.4), 0, 1) ^ 0.7
			local beat = 1 + 0.12 * sin(age * 60)
			local frame, long = CFrame.lookAt(from, to), length / 10 * head
			local fat = math.max(width * thin * beat * (age < grow * 2 and 1.25 or 1), 0.02)
			place(pieces[1], frame * CFrame.Angles(0, 0, math.floor(age / 0.05) * 2.1), v3(fat, fat, long))
			for i = 2, #pieces do
				local way = i == 2 and 1 or -1
				local wide = width * (0.9 + age / life * 0.7) * thin
				place(pieces[i], frame * CFrame.Angles(0, 0, way * age * 16), v3(wide, wide, long * 0.98))
			end
		end
	end)
end

-- Stream of fire. mouth(age) -> CFrame looking where it goes; `width` = radius at the end.
function Art.breath(cast, life, width, length, mouth)
	show(cast, { "breath", "breath", "breath" }, life, function(pieces)
		return function(age)
			local frame = mouth(age)
			local fade = clamp((life - age) / 0.18, 0.02, 1)
			for i, piece in ipairs(pieces) do -- one after another they run out of the mouth
				local run = (age * 2.6 + i / 3) % 1
				local far = math.min(1, age / 0.14) * (0.62 + 0.38 * run)
				local wide = width * (0.72 + 0.34 * run) * fade * math.min(1, age / 0.1 + 0.1)
				place(piece, frame * CFrame.Angles(0, 0, i * 2.1 + age * 5), v3(wide, wide, length / 10 * far * fade))
			end
		end
	end)
end

-- Something falls out of the sky and lands `seconds` after this call: "lance", "sword"
-- (10 studs high at size 1), "star" (size = radius) or a piece with its point at the origin.
-- o = { seconds = 0.2, size = 1, from = offset it starts at, stay = 0 (seconds it stays
-- planted), light = width of its trail (0 = none), done = function at the landing }
function Art.fall(cast, kind, to, options)
	local o = options or {}
	local seconds, size, stay = o.seconds or 0.2, o.size or 1, o.stay or 0
	local offset = o.from or UP * 30 - cast.look * 7
	local star = kind == "star"
	local from = to + offset
	if (o.light or 1) > 0 then
		Art.trace(cast, "wake", from, to, seconds, (o.light or 1) * size * (star and 1.1 or 1.3))
	end
	show(cast, { kind }, seconds + stay + 0.12, function(pieces)
		local along = CFrame.lookAt(Vector3.zero, offset) * CFrame.Angles(rad(-90), 0, 0) -- +Y points back
		local spin = random:NextNumber(0, TAU)
		return function(age)
			local at = from:Lerp(to, clamp(age / seconds, 0, 1) ^ 1.4)
			local out = 1 - clamp((age - seconds - stay) / 0.12, 0, 1)
			if star then
				place(pieces[1], CFrame.lookAt(at, workspace.CurrentCamera.CFrame.Position) * CFrame.Angles(0, 0, spin + age * 14), size * math.max(out, 0.02))
			else
				local sunk = age > seconds and size * 1.1 or 0
				place(pieces[1], CFrame.new(at) * along * CFrame.Angles(0, spin, 0) * CFrame.new(0, -sunk - (1 - out) * size * 5, 0), v3(size * math.max(out, 0.02), size, size * math.max(out, 0.02)))
			end
		end
	end)
	if o.done then
		task.delay(seconds, function()
			if not cast.stopped then
				o.done(to)
			end
		end)
	end
end

-- Fat lightning between two points. o = { width = 1, time = 0.3 }
function Art.bolt(cast, from, to, options)
	local o = options or {}
	local width, life = o.width or 1, o.time or 0.3
	if (to - from).Magnitude < 0.1 then
		return
	end
	show(cast, { "bolt1", "bolt2" }, life, function(pieces)
		local base, length = CFrame.lookAt(from, to) * CFrame.Angles(rad(-90), 0, 0), (to - from).Magnitude
		local beat, turn = -1, 0
		return function(age)
			local now = math.floor(age / 0.05)
			if now ~= beat then
				beat, turn = now, random:NextNumber(0, TAU)
			end
			local t = age / life
			local thick = width * (0.55 + length * 0.03) * (t < 0.15 and 1.5 or t < 0.5 and 1 or math.max(1 - (t - 0.5) / 0.5, 0.05))
			for i, piece in ipairs(pieces) do
				local shown = beat % 2 + 1 == i
				place(piece, base * CFrame.Angles(0, turn, 0), v3(thick, length / 10, thick), shown and 0 or 1)
			end
		end
	end)
end

-- Lightning that jumps from point to point. o = { width, time, step = 0.03 seconds between
-- jumps, each = function(i, point) when it arrives at point i (2 = the first jump) }
function Art.chain(cast, points, options)
	local o = options or {}
	for i = 2, #points do
		task.delay((i - 2) * (o.step or 0.03), function()
			if cast.stopped then
				return
			end
			Art.bolt(cast, points[i - 1], points[i], { width = o.width, time = o.time or 0.35 })
			if o.each then
				o.each(i, points[i])
			end
		end)
	end
end

-- Black hole over a whirl that drags light in; collapses at the end of `life`.
-- o = { radius, size = 2.6 (of the ball), height = 5, whirl = true, done = function }
function Art.vortex(cast, center, life, options)
	local o = options or {}
	local radius, size, height = o.radius or 14, o.size or 2.6, o.height or 5
	local ground = floorOf(cast, center)
	local heart = ground + UP * height
	local kinds = { "hole", "whirl", "whirl", "whirl" }
	for _ = 1, math.max(3, many(cast, 9)) do
		table.insert(kinds, "wake")
	end
	show(cast, kinds, life, function(pieces)
		local tilt = CFrame.lookAt(Vector3.zero, cast.look) * CFrame.Angles(rad(-20), 0, rad(16))
		return function(age)
			local open = overshoot(age / 0.24) * clamp((life - age) / 0.16, 0.01, 1)
			local beat = 1 + 0.05 * sin(age * 24)
			place(pieces[1], CFrame.new(heart), size * open * beat)
			local wide = radius / 10 * open
			local flat = o.whirl == false and 1 or 0
			place(pieces[2], CFrame.new(ground + UP * 0.12) * CFrame.Angles(0, age * 5, 0), v3(wide, 1, wide), flat)
			place(pieces[3], CFrame.new(ground + UP * 0.6) * CFrame.Angles(0, age * 8 + 1, 0), v3(wide * 0.62, 1, wide * 0.62), flat)
			local disc = size * 0.34 * open
			place(pieces[4], CFrame.new(heart) * tilt * CFrame.Angles(0, age * 11, 0), v3(disc, disc, disc))
			for i = 5, #pieces do
				local run = (age * 1.7 + i * 0.618) % 1
				local angle = i * 2.4 + run * 1.5 + math.floor(age * 1.7 + i * 0.618) * 1.9
				local far = radius * 1.05 * (1 - run) ^ 1.3 + size
				local at = heart + v3(sin(angle) * far, (i % 4 - 1) * 1.7 * (1 - run), cos(angle) * far)
				local thick = 0.5 * sin(math.pi * run) * open + 0.01
				place(pieces[i], CFrame.lookAt(at, heart), v3(thick, thick, (0.18 + 0.5 * sin(math.pi * run)) * radius / 14))
			end
		end
	end)
	if o.done then
		task.delay(life, function()
			if not cast.stopped then
				o.done(heart)
			end
		end)
	end
end

-- Block of ice that shuts around a point of the floor and bursts at the end of `life`.
-- size = its radius.
function Art.freeze(cast, ground, size, life)
	show(cast, { "iceEdge", "iceGlass" }, life, function(pieces)
		local frame = CFrame.new(ground - UP * 0.2) * CFrame.Angles(0, random:NextNumber(0, TAU), 0)
		return function(age)
			local grow = size * overshoot(age / 0.14) * (1 + 0.25 * clamp((age - life + 0.12) / 0.12, 0, 1))
			local fade = clamp((age - life + 0.12) / 0.12, 0, 1)
			place(pieces[1], frame, grow, fade)
			place(pieces[2], frame, grow * 0.99, 0.42 + 0.58 * fade)
		end
	end)
	task.delay(life - 0.1, function()
		if not cast.stopped then
			for _ = 1, many(cast, 3) do
				Energy.glint(ground + UP * size + random:NextUnitVector() * size, cast.palette, { size = size * 0.9 })
			end
		end
	end)
end

-- Burning sun. where(age) -> position, radius.
function Art.sun(cast, life, where)
	show(cast, { "sun", "corona", "corona" }, life, function(pieces)
		return function(age)
			local at, size = where(age)
			local beat = 1 + 0.06 * sin(age * 19)
			place(pieces[1], CFrame.new(at) * CFrame.Angles(0.3, age * 1.2, 0), size)
			place(pieces[2], CFrame.new(at) * CFrame.Angles(age * 0.9, age * 1.7, 0), size * beat)
			place(pieces[3], CFrame.new(at) * CFrame.Angles(2 - age * 1.3, age * 0.8, 1), size * (2.02 - beat) * 0.95)
		end
	end)
end

-- Dragon head. at(age) -> CFrame looking ahead, size (1 = about 5 studs long), jaw open 0..1
-- (left out: it snaps). wake = true: light trails behind it.
function Art.dragon(cast, life, at, wake)
	show(cast, wake and { "dragon", "dragonJaw", "wake" } or { "dragon", "dragonJaw" }, life, function(pieces)
		return function(age)
			local frame, size, open = at(age)
			open = open or 0.5 + 0.5 * sin(age * 18)
			local shown = size * clamp(age / 0.1 + 0.1, 0, 1) * clamp((life - age) / 0.1, 0.02, 1)
			place(pieces[1], frame * CFrame.Angles(rad(9) * open, 0, 0), shown)
			place(pieces[2], frame * CFrame.new(0, -0.22 * shown, 0) * CFrame.Angles(rad(-8 - 32 * open), 0, 0), shown)
			if pieces[3] then
				place(pieces[3], frame * CFrame.new(0, 0.2 * shown, 11 * shown) * CFrame.Angles(0, 0, age * 9), v3(1.25 * shown, 1.25 * shown, shown * 1.05))
			end
		end
	end)
end

-- Fire left burning on floor points. o = { radius = 2, height = 6, time = 1.5, count = 6 }
function Art.blaze(cast, points, options)
	local o = options or {}
	for i, ground in ipairs(points) do
		if cast.detail > 0 or i % 2 == 1 then
			Energy.flames(ground, cast.palette, { style = "body", radius = o.radius or 2, height = Kit.isNear(ground) and 2 or o.height or 6, count = many(cast, o.count or 6), time = o.time or 1.5, drop = 0 })
		end
	end
end

return Art
