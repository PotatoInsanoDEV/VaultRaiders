--!optimize 2
-- Meshes of the buffs, added to the tool box of SkillArt/Kit under the names below. Used by
-- the casts (BuffArt) and by what a hero wears while a buff lasts (BuffLook).
--
--   up +Y, 1 high        buff.lick (flame)      10 high   buff.shaft (temple column) buff.pennant
--   standing, radius 1   buff.gale (torn wind around the feet, turns towards smaller angles)
--                        buff.hoop (ring of lightning)  buff.shellEdge buff.shellGlass (gem, 2.35 high)
--                        buff.serpent (dragon's body in a spiral, 1 high)
--   facing +Z and -Z     buff.cure (radius 1) buff.wingR buff.wingL (root at the origin, 5 wide)
--                        buff.scale (1 high) buff.eye buff.heart buff.nimbus buff.hunter (radius 1)
--   along -Z             buff.tear (1 long)
--   flat                 buff.dial buff.hand (radius 10)        ball   buff.puff (radius 1)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MeshKit = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("MeshKit"))
local Art = require(script.Parent:WaitForChild("SkillArt"):WaitForChild("Kit"))

local v2, v3 = Vector2.new, Vector3.new
local sin, cos, rad, clamp = math.sin, math.cos, math.rad, math.clamp
local TAU = math.pi * 2
local UP = Vector3.yAxis

local function draw(name, options, paint)
	Art.draw("buff." .. name, paint, options)
end
local FLAT, SOLID = { flat = true }, {}

---------------------------------------------------------------- wind and fire
draw("gale", FLAT, function(shape, p)
	local bands = { { -1, p.dark }, { -0.8, p.deep }, { -0.58, p.main }, { -0.2, p.light }, { 0.06, p.white }, { 0.46, p.light }, { 0.62, p.main }, { 0.8, p.dark }, { 1 } }
	local function arm(start, sweep, radius, low, rise, fat)
		local previous
		for i = 0, 26 do
			local t = i / 26
			local angle, wide = start + sweep * t, fat * sin(math.pi * t ^ 0.55) ^ 0.8
			local out, row = v3(sin(angle), 0, -cos(angle)), {}
			for b, band in ipairs(bands) do
				row[b] = shape:point(out * (radius * (1 - 0.1 * t) + band[1] * wide * 0.45) + UP * (low + rise * t + band[1] * wide))
			end
			for b = 1, previous and #bands - 1 or 0 do
				shape:quad(previous[b], previous[b + 1], row[b + 1], row[b], bands[b][2])
			end
			previous = row
		end
	end
	arm(0, 3.3, 1, 0.17, 0.34, 0.2)
	arm(2.7, 2.5, 0.86, 0.13, 0.16, 0.13)
	arm(4.7, 1.7, 1.12, 0.46, 0.12, 0.09)
end)

draw("lick", SOLID, function(shape, p)
	local function tongue(points, width)
		local path = Art.bezier(points)
		-- skins inside out around ever shorter cores: the tip stays dark, the foot is hot
		for _, core in ipairs({ { 1, { p.dark, 1, 0.026 }, { p.deep, 1, 0 }, { p.main, 0.8, 0 } }, { 0.76, { p.light, 0.56, 0 } }, { 0.46, { p.white, 0.36, 0 } } }) do
			local layers = table.move(core, 2, #core, 1, {})
			if core[1] > 0.5 then
				table.insert(layers, { p.main, 0, 0 }) -- nothing in front
			end
			Art.strand(shape, function(t)
				return path(clamp(t, -0.01, 1.01) * core[1])
			end, function(t)
				t = clamp(t, 0, 1)
				return width * (1 - t) ^ 0.75 * math.min(1, 0.45 + t * 3.4)
			end, 10, 7, layers)
		end
	end
	tongue({ v3(0, 0, 0), v3(0.1, 0.34, 0.02), v3(-0.16, 0.6, 0), v3(0.05, 1, 0) }, 0.2)
	tongue({ v3(0.07, 0.04, 0), v3(0.22, 0.22, 0), v3(0.12, 0.42, 0.04), v3(0.28, 0.62, 0) }, 0.11)
end)

---------------------------------------------------------------- lightning and gems
draw("hoop", SOLID, function(shape, p)
	local dice, points = Random.new(8), {}
	for i = 0, 25 do
		local angle, way = i / 26 * TAU, i % 2 == 0 and 1 or -1
		points[i + 1] = v3(sin(angle), 0, -cos(angle)) * (1 + way * dice:NextNumber(0.03, 0.1)) + UP * way * dice:NextNumber(0.02, 0.1)
	end
	Art.strand(shape, function(t) -- closed: goes on around past its ends
		local at = t % 1 * 26
		local i = math.floor(at)
		return points[i % 26 + 1]:Lerp(points[(i + 1) % 26 + 1], at - i)
	end, function(t)
		return 0.035 + 0.022 * sin(clamp(t, 0, 1) * TAU * 2) ^ 2
	end, 26, 5, { { p.dark, 1.1, 0.036 }, { p.main, 1.1, 0.012 }, { p.light, 0.8, 0 }, { p.white, 0.5, 0 } })
	for i = 1, 24, 6 do -- sparks that jump off
		local from = points[i]
		local way = (from.Unit + UP * (i % 4 == 1 and 0.8 or -0.8)).Unit
		local side = way:Cross(UP).Unit * 0.07
		Art.strand(shape, Art.polyline({ from, from + way * 0.1 + side, from + way * 0.19 - side, from + way * 0.34 }), function(t)
			return 0.034 * (1 - clamp(t, 0, 1)) ^ 0.7
		end, 3, 4, { { p.dark, 1, 0.026 }, { p.main, 1, 0.008 }, { p.white, 0.7, 0 } })
	end
end)

-- Cut gem around a hero: its panes and its edges apart.
local function gem(face, edge)
	local rows = {}
	for r, ring in ipairs({ { 0, 0.6, 0 }, { 0.5, 0.98, 0.5 }, { 1.36, 1, 0 }, { 2, 0.62, 0.5 } }) do
		rows[r] = {}
		for i = 1, 7 do
			local angle = (i + ring[3]) / 7 * TAU
			rows[r][i] = v3(sin(angle) * ring[2], ring[1], cos(angle) * ring[2])
		end
	end
	local top = UP * 2.35
	for i = 1, 7 do
		local j = i % 7 + 1
		for r = 1, 3 do
			local odd = r % 2 == 1 -- every other row is turned by half a pane
			local a, b, c, d = rows[r][i], rows[r][j], rows[r + 1][i], rows[r + 1][j]
			if odd then
				face(a, b, c, (i + r) % 3)
				face(b, d, c, (i + r + 1) % 3)
				edge(a, c)
				edge(b, c)
			else
				face(a, d, c, (i + r) % 3)
				face(a, b, d, (i + r + 1) % 3)
				edge(a, c)
				edge(a, d)
			end
			edge(c, d)
		end
		face(rows[4][i], rows[4][j], top, i % 3)
		edge(rows[4][i], top)
	end
end
draw("shellGlass", FLAT, function(shape, p)
	gem(function(a, b, c, tint)
		shape:tri(shape:point(a), shape:point(b), shape:point(c), tint == 0 and p.white or tint == 1 and p.light or p.main)
	end, function() end)
end)
draw("shellEdge", SOLID, function(shape, p)
	gem(function() end, function(a, b)
		Art.strand(shape, Art.polyline({ a, b }), function(t)
			return 0.014 + 0.014 * sin(clamp(t, 0, 1) * math.pi)
		end, 2, 4, { { p.dark, 1, 0.02 }, { p.main, 1, 0.006 }, { p.white, 0.7, 0 } })
	end)
end)

---------------------------------------------------------------- smoke, blood, healing
draw("puff", SOLID, function(shape, p)
	local balls = { { v3(0, 0, 0), 0.66 }, { v3(0.56, -0.14, 0.2), 0.42 }, { v3(-0.54, -0.1, 0.16), 0.44 }, { v3(0.1, -0.12, -0.56), 0.42 }, { v3(-0.12, 0.42, 0.24), 0.4 } }
	local soot, mist = p.dark:Lerp(p.deep, 0.35), p.deep:Lerp(p.main, 0.45)
	for _, ball in ipairs(balls) do
		shape:at(CFrame.new(ball[1]), function(part)
			Art.globe(part, ball[2] + 0.08, nil, { { math.huge, p.dark } }, true, 7)
			Art.globe(part, ball[2], function(at)
				return at.Y + at.X * 0.4 - at.Z * 0.2
			end, { { -0.1, soot }, { 0.62, p.deep }, { math.huge, mist } }, false, 8)
		end)
	end
end)

draw("tear", SOLID, function(shape, p)
	Art.strand(shape, function(t)
		return v3(0, 0.05 * sin(t * math.pi), 0.5 - t)
	end, function(t)
		t = clamp(t, 0, 1)
		return 0.17 * t ^ 0.8 * math.sqrt(1 - clamp((t - 0.72) / 0.28, 0, 1) ^ 2)
	end, 14, 8, { { p.dark, 1, 0.036 }, { p.deep, 1, 0 }, { p.main, 0.84, 0 }, { p.light, 0.44, 0 }, { p.white, 0.2, 0 } })
end)

local function cross(arm, wide)
	return { v2(wide, arm), v2(-wide, arm), v2(-wide, wide), v2(-arm, wide), v2(-arm, -wide), v2(-wide, -wide), v2(-wide, -arm), v2(wide, -arm), v2(wide, -wide), v2(arm, -wide), v2(arm, wide), v2(wide, wide) }
end
draw("cure", SOLID, function(shape, p)
	shape:plate(cross(1.12, 0.46), { thick = 0.24, bevel = 0.05, face = p.dark, edge = p.dark })
	shape:plate(cross(0.98, 0.32), { thick = 0.44, bevel = 0.13, face = p.white, edge = p.main })
end)

---------------------------------------------------------------- wings and dragons
-- Flat feather of stacked leaves in the XY plane, the same from both sides.
local function feather(shape, from, to, width, colors, z)
	local along = to - from
	local side = v3(-along.Y, along.X, 0).Unit * width
	for depth, color in ipairs(colors) do
		local k = ({ 1, 0.8, 0.54, 0.28 })[depth]
		local base = from + along * (depth - 1) * 0.04
		for _, face in ipairs({ 1, -1 }) do
			local outline = {}
			for i, corner in ipairs({ { 0, 0 }, { 0.25, -0.5 }, { 0.66, -0.62 }, { 1, 0 }, { 0.8, 0.62 }, { 0.46, 0.9 }, { 0.16, 0.6 } }) do
				outline[i] = shape:point(base + along * corner[1] * (k + 0.05 * (depth - 1)) + side * corner[2] * k + v3(0, 0, z + face * depth * 0.018))
			end
			for i = 2, #outline - 1 do
				shape:tri(outline[1], outline[face == 1 and i or i + 1], outline[face == 1 and i + 1 or i], color)
			end
		end
	end
end
local function wing(shape, p)
	for i = 0, 6 do -- long feathers, the lowest first
		local t = i / 6
		local angle = rad(-34 + 104 * t)
		local root = v3(0.3 + 1.5 * t, 0.05 + 1.15 * t, 0)
		local long = 2.5 + 1.5 * sin(t * 2.5)
		feather(shape, root, root + v3(cos(angle), sin(angle), 0) * long, 0.46, { p.dark, p.main, p.light, p.white }, -0.12 + i * 0.03)
	end
	for i = 0, 4 do -- short ones that cover their roots
		local t = i / 4
		local angle = rad(-20 + 86 * t)
		local root = v3(0.15 + 1.35 * t, 0.1 + 1.1 * t, 0)
		feather(shape, root, root + v3(cos(angle), sin(angle), 0) * (1.3 + 0.5 * t), 0.36, { p.dark, p.rim, p.white }, 0.1 + i * 0.03)
	end
end
draw("wingR", FLAT, wing)
draw("wingL", FLAT, function(shape, p)
	shape:at(CFrame.identity, function(half)
		wing(half, p)
	end, v3(-1, 1, 1))
end)

draw("serpent", SOLID, function(shape, p)
	local function path(t)
		local angle, r = t * TAU * 1.9, 1 - 0.36 * t
		return v3(sin(angle) * r, t, cos(angle) * r)
	end
	local function radius(t)
		return 0.13 * clamp(t * 2.4 + 0.08, 0, 1) ^ 0.7
	end
	Art.strand(shape, path, radius, 60, 8, { { p.dark, 1, 0.03 }, { p.deep, 1, 0 }, { p.main, 0.9, 0 }, { p.light, 0.5, 0 } })
	for i = 3, 28 do -- crest along the back
		local t = i / 29
		local at, out = path(t), v3(path(t).X, 0.5, path(t).Z).Unit
		local back = (path(t - 0.02) - path(t)).Unit
		local tall = radius(t) * 1.9
		Art.thorn(shape, { at + out * radius(t) * 0.7, at + out * tall, at + out * (tall + 0.06) + back * 0.12 }, radius(t) * 0.42, { p.dark, p.light, p.white }, 4)
	end
end)

local SCALE = { v2(0, -0.5), v2(0.3, -0.2), v2(0.4, 0.14), v2(0.28, 0.42), v2(0, 0.5) }
draw("scale", SOLID, function(shape, p)
	local function outline(grow)
		local half = {}
		for i, corner in ipairs(SCALE) do
			half[i] = corner * grow
		end
		return Art.mirrored(half)
	end
	shape:plate(outline(1.14), { thick = 0.08, bevel = 0.03, face = p.dark, edge = p.dark })
	shape:plate(outline(1), { thick = 0.14, bevel = 0.06, trim = 0.05, edge = p.light, border = p.rim, face = p.main })
	shape:plate({ v2(0, -0.34), v2(0.1, 0.02), v2(0, 0.3), v2(-0.1, 0.02) }, { thick = 0.2, bevel = 0.04, edge = p.light, face = p.white })
end)

---------------------------------------------------------------- signs
draw("eye", SOLID, function(shape, p)
	local function lid(grow)
		return MeshKit.smooth({ v2(1 + grow, 0.12), v2(0.45, 0.46 + grow), v2(-0.3, 0.4 + grow), v2(-1 - grow, -0.12), v2(-0.42, -0.4 - grow), v2(0.34, -0.36 - grow) }, 5)
	end
	local function round(radius)
		return MeshKit.starOutline(12, radius, radius)
	end
	for i = 0, 6 do -- lashes of light above
		local a = rad(-58 + i * 19)
		local foot, tip = v2(sin(a) * 0.62, cos(a) * 0.4 + 0.16), v2(sin(a) * 1.15, cos(a) * (i % 2 == 0 and 0.95 or 0.76) + 0.2)
		local side = v2(cos(a), -sin(a)) * 0.07
		shape:plate({ foot - side, foot + side, tip }, { thick = 0.06, bevel = 0.012, face = p.main, edge = p.dark })
	end
	shape:plate(lid(0.12), { thick = 0.1, bevel = 0.02, face = p.dark, edge = p.dark })
	shape:plate(lid(0.04), { thick = 0.14, bevel = 0.02, face = p.light, edge = p.main })
	shape:plate(lid(-0.05), { thick = 0.18, bevel = 0.02, face = p.white, edge = p.light })
	shape:plate(round(0.35), { thick = 0.22, bevel = 0.02, face = p.main, edge = p.dark })
	shape:plate(round(0.24), { thick = 0.26, bevel = 0.02, face = p.rim, edge = p.deep })
	shape:plate({ v2(0, -0.28), v2(0.08, 0), v2(0, 0.28), v2(-0.08, 0) }, { thick = 0.3, bevel = 0.02, face = p.dark, edge = p.dark })
	shape:plate(MeshKit.starOutline(4, 0.12, 0.05), { thick = 0.36, bevel = 0.02, face = p.white, edge = p.white })
end)

draw("heart", SOLID, function(shape, p)
	local function outline(k)
		local half = {}
		for i, corner in ipairs({ v2(0, -1), v2(0.52, -0.5), v2(0.94, 0.02), v2(0.98, 0.46), v2(0.72, 0.8), v2(0.36, 0.8), v2(0, 0.5) }) do
			half[i] = v2(corner.X, corner.Y + 0.05) * k
		end
		return Art.mirrored(half)
	end
	shape:plate(outline(1.16), { thick = 0.4, bevel = 0.14, face = p.dark, edge = p.dark })
	shape:plate(outline(1), { thick = 0.76, bevel = 0.28, face = p.main, edge = p.deep })
	for _, face in ipairs({ 1, -1 }) do -- molten veins
		for _, vein in ipairs({ { v2(0, 0.42), v2(0.1, 0.1), v2(-0.08, -0.16), v2(0.03, -0.7) }, { v2(0.08, 0.12), v2(0.32, 0.26), v2(0.42, 0.54) }, { v2(-0.06, -0.1), v2(-0.34, 0.08), v2(-0.44, 0.42) }, { v2(0, -0.3), v2(0.24, -0.26), v2(0.42, -0.06) } }) do
			local points = {}
			for i, at in ipairs(vein) do
				points[i] = v3(at.X, at.Y, face * 0.37)
			end
			Art.strand(shape, Art.polyline(points), function(t)
				return 0.075 * (1 - clamp(t, 0, 1) * 0.6)
			end, #points - 1, 5, { { p.light, 1, 0 }, { p.white, 0.74, 0 } })
		end
	end
end)

draw("nimbus", FLAT, function(shape, p)
	local function ray(angle, from, to, wide, color, z)
		local out, side = v3(sin(angle), cos(angle), 0), v3(cos(angle), -sin(angle), 0)
		local a, b, c, d = shape:point(out * from + v3(0, 0, z)), shape:point(out * (from + (to - from) * 0.4) + side * wide + v3(0, 0, z)), shape:point(out * to + v3(0, 0, z)), shape:point(out * (from + (to - from) * 0.4) - side * wide + v3(0, 0, z))
		shape:quad(a, b, c, d, color)
	end
	for i = 0, 23 do
		local angle, long = i / 24 * TAU, i % 2 == 0
		local tip = long and 1 or 0.8
		for depth, skin in ipairs({ { 0.035, p.dark }, { 0, long and p.main or p.rim }, { -0.026, p.white } }) do
			for _, face in ipairs({ 1, -1 }) do
				ray(angle, 0.52 - skin[1], tip + skin[1] * 2.4 - (depth == 3 and 0.12 or 0), (long and 0.062 or 0.045) + skin[1], skin[2], face * depth * 0.012)
			end
		end
	end
	for depth, ring in ipairs({ { 0.56, 0.36, p.dark }, { 0.53, 0.39, p.main }, { 0.49, 0.42, p.white } }) do
		local before
		for i = 0, 40 do
			local out = v3(sin(i / 40 * TAU), cos(i / 40 * TAU), 0)
			local row = {}
			for _, face in ipairs({ 1, -1 }) do
				table.insert(row, shape:point(out * ring[1] + v3(0, 0, face * (0.036 + depth * 0.012))))
				table.insert(row, shape:point(out * ring[2] + v3(0, 0, face * (0.036 + depth * 0.012))))
			end
			if before then
				shape:quad(before[1], row[1], row[2], before[2], ring[3])
				shape:quad(before[3], row[3], row[4], before[4], ring[3])
			end
			before = row
		end
	end
end)

-- The hunter drawn by the stars: joints and the lines between them.
local HUNTER = { v2(-0.1, 0.78), v2(-0.06, 0.5), v2(0.3, 0.52), v2(-0.42, 0.42), v2(-0.02, 0.04), v2(0.26, -0.36), v2(0.34, -0.86), v2(-0.34, -0.34), v2(-0.52, -0.84), v2(0.72, 0.52), v2(0.5, 0.98), v2(0.5, 0.06), v2(-0.78, 0.5), v2(1.1, 0.52) }
local LINES = { { 1, 2 }, { 2, 3 }, { 3, 10 }, { 2, 4 }, { 4, 13 }, { 2, 5 }, { 5, 6 }, { 6, 7 }, { 5, 8 }, { 8, 9 }, { 11, 10 }, { 10, 12 }, { 11, 13 }, { 12, 13 }, { 10, 14 } }
draw("hunter", SOLID, function(shape, p)
	local function joint(i)
		return v3(HUNTER[i].X, HUNTER[i].Y, 0)
	end
	for _, link in ipairs(LINES) do
		Art.strand(shape, Art.polyline({ joint(link[1]), joint(link[2]) }), function()
			return 0.016
		end, 1, 5, { { p.dark, 1, 0.022 }, { p.main, 1, 0.006 }, { p.white, 0.8, 0 } })
	end
	for i in ipairs(HUNTER) do
		local size = (i == 14 or i == 1) and 0.2 or 0.1 + i % 3 * 0.025
		shape:at(CFrame.new(joint(i)), function(star)
			star:plate(MeshKit.starOutline(4, size * 1.3, size * 0.52), { thick = 0.05, bevel = 0.01, face = p.dark, edge = p.dark })
			star:plate(MeshKit.starOutline(4, size, size * 0.34), { thick = 0.1, bevel = 0.03, face = p.white, edge = i % 2 == 0 and p.rim or p.light })
		end)
	end
end)

---------------------------------------------------------------- clock, column, banner
draw("dial", FLAT, function(shape, p)
	Art.inked(shape, p, Art.circle(9.5, 60), 0.9, true)
	Art.inked(shape, p, Art.circle(8.5, 54), 0.3, true)
	Art.inked(shape, p, Art.circle(5.2, 40), 0.4, true)
	Art.inked(shape, p, Art.polygram(5.2, 12, 5), 0.2, true)
	for hour = 1, 12 do
		local turn = CFrame.Angles(0, -hour / 12 * TAU, 0)
		local strokes = hour % 3 == 0 and { -0.42, 0, 0.42 } or { 0 }
		for _, x in ipairs(strokes) do
			Art.inked(shape, p, { turn * v3(x, 0, -5.9), turn * v3(x, 0, -7.9) }, hour % 3 == 0 and 0.32 or 0.5)
		end
		local mark = { turn * v3(0, 0, -9.95), turn * v3(0.4, 0, -9.5), turn * v3(0, 0, -9.05), turn * v3(-0.4, 0, -9.5) }
		for i, at in ipairs(mark) do
			mark[i] = shape:point(at + UP * 0.14)
		end
		shape:quad(mark[4], mark[3], mark[2], mark[1], hour % 3 == 0 and p.rim or p.white)
	end
end)
draw("hand", FLAT, function(shape, p)
	for depth, skin in ipairs({ { 0.3, p.dark }, { 0, p.rim }, { -0.22, p.white } }) do
		local g, ids = skin[1], {}
		for i, at in ipairs({ v2(0, 9.4 + g * 2), v2(0.62 + g, 6.4), v2(0.24 + g, 5.6), v2(0.34 + g, -1 - g), v2(-0.34 - g, -1 - g), v2(-0.24 - g, 5.6), v2(-0.62 - g, 6.4) }) do
			ids[i] = shape:point(v3(at.X, 0.1 + depth * 0.05, -at.Y))
		end
		for i = 2, #ids - 1 do
			shape:tri(ids[1], ids[i + 1], ids[i], skin[2])
		end
	end
end)

draw("shaft", SOLID, function(shape, p)
	for _, skin in ipairs({ { 0.14, true }, { 0, false } }) do
		local rings = {}
		for i, ring in ipairs({ { 0, 1.3 }, { 0.5, 1.3 }, { 0.56, 0.95 }, { 1.1, 0.78 }, { 8.5, 0.68 }, { 9, 0.95 }, { 9.1, 1.35 }, { 9.7, 1.4 }, { 10, 1.1 } }) do
			rings[i] = {}
			for k = 1, 16 do
				local angle, groove = k / 16 * TAU, (i > 3 and i < 6 and k % 2 == 0) and 0.76 or 1
				rings[i][k] = shape:point(v3(sin(angle) * (ring[2] * groove + skin[1]), ring[1] + (i > 5 and skin[1] or 0), cos(angle) * (ring[2] * groove + skin[1])))
			end
		end
		for i = 1, #rings - 1 do
			for k = 1, 16 do
				local j = k % 16 + 1
				local a, b, c, d = rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]
				if skin[2] then
					shape:quad(b, a, d, c, p.dark)
				else
					shape:quad(a, b, c, d, i == 4 and (k % 4 < 2 and p.white or p.light) or i % 2 == 0 and p.main or p.light)
				end
			end
		end
	end
end)

draw("pennant", SOLID, function(shape, p)
	shape:loft({ { y = 0, w = 0.3, d = 0.3, r = 1, color = p.dark }, { y = 0.06, w = 0.34, d = 0.34, r = 1, color = p.rim }, { y = 10, w = 0.3, d = 0.3, r = 1, color = p.white } }, { segments = 8 })
	for _, skin in ipairs({ { 0.16, 0.34, p.dark, p.dark }, { 0, 0.5, p.white, p.rim } }) do -- spear head and crossbar
		local g = skin[1]
		shape:plate(Art.mirrored({ v2(0, 9.7 - g), v2(0.55 + g, 10.5), v2(0, 12 + g * 2) }), { thick = skin[2], bevel = 0.1, face = skin[3], edge = skin[4] })
		shape:plate({ v2(-0.5 - g, 9.05 - g), v2(3.9 + g, 9.05 - g), v2(3.9 + g, 9.35 + g), v2(-0.5 - g, 9.35 + g) }, { thick = skin[2] * 0.8, bevel = 0.06, face = skin[4], edge = skin[4] })
	end
	local function wave(at)
		return v3(at.X, at.Y, at.Z + sin(at.X * 1.2 + at.Y * 0.55) * 0.2 * clamp((9.2 - at.Y) / 4, 0, 1))
	end
	local function cloth(g) -- swallow-tailed, cut in rows so that it can bend
		return { v2(0.2 - g, 9.1), v2(0.2 - g, 6.4), v2(0.2 - g, 3.2 - g * 2), v2(1, 4), v2(1.95, 4.9 - g * 1.6), v2(2.9, 4), v2(3.7 + g, 3.2 - g * 2), v2(3.7 + g, 6.4), v2(3.7 + g, 9.1) }
	end
	shape:plate(cloth(0.16), { thick = 0.03, bevel = 0.01, face = p.dark, edge = p.dark, map = wave })
	shape:plate(cloth(0), { thick = 0.34, bevel = 0.03, trim = 0.2, face = p.main, edge = p.rim, border = p.rim, map = wave })
	shape:at(CFrame.new(1.95, 7, 0.05), function(crest)
		crest:plate(MeshKit.starOutline(4, 1.3, 0.42), { thick = 0.66, bevel = 0.1, face = p.white, edge = p.light })
	end)
end)

return true
