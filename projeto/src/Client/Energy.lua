--!optimize 2
-- Shared energy toolkit: hard-banded anime shapes for skills, skins and awakenings.
-- Every shape is a baked mesh (MeshKit) that is only moved, turned, stretched or
-- swapped like the drawings of a flip-book, so nothing is built during a fight.
--
--   local palette = Energy.palette(Color3)       colours, cached; never change the table
--       { white, light, main, deep, dark, rim }  rim (second colour) is optional in your own tables
--   Energy.prepare(palette, { "slash", ... })    bakes ahead in the background; nil = every group:
--       slash impact (with ring and glint) ring glint cracks slabs rocks pillar flames wisps
--       ribbon thorns arcs orb arrow comet. Energy.cracks uses cracks + slabs + rocks.
--
-- One-shot effects (return at once, clean themselves up; every option may be left out):
--   Energy.slash(cframe, palette, { radius = 6, side = 1 or -1, time = 0.4, hold = 0, velocity = Vector3 })
--       sweeps in the XZ plane of `cframe`, middle towards its -Z; side 1 = left to right
--   Energy.impact(position, palette, { size = 5, streaks = 7, glints = 3, ring = true, normal = up })
--   Energy.glint(position, palette, { size = 2, time = 0.3 })
--   Energy.ring(position, palette, { radius = 12, time = 0.45, normal = up })
--   Energy.cracks(ground, palette, { radius = 12, time = 2.4, slabs = 9, rocks = 5 })   0 = none
--   Energy.slabs(ground, palette, { radius = 8, count = 9, time = 1.6, size = 1 })
--   Energy.pillar(ground, palette, { radius = 4, height = 70, time = 1.1 })
--   Energy.thorns(from, to, palette, { width = 1, time = 0.35 })   black branch lightning
--   Energy.arc(from, to, palette, { width = 1, time = 0.25 })      pale electric arc
--
-- Lasting effects. `target` is a BasePart, CFrame or Vector3 (upright, follows position only).
-- They return a handle: :follow(target)  :strength(0..1)  :stop(). With `time` they stop alone,
-- and always when the part they follow is gone.
--   Energy.flames(target, palette, { style = "foot" | "body" | "evolution", radius, height, count, drop, time })
--       drop = studs from the target down to the floor (2.8 for a HumanoidRootPart)
--   Energy.rocks(target, palette, { radius = 6, height = 5, count = 6, size = 1, drop, time })
--   Energy.wisps(target, palette, { radius = 2.4, height = 6, count = 5, drop, time })
--   Energy.ribbon(target, palette, { radius = 4, count = 2, speed = 1, tilt = 22, drop, time })
--   Energy.arcs(target, palette, { radius = 2, height = 5, count = 3, black = false, drop, time })
--
-- Projectile bodies, flying towards -Z of their CFrame. Handle: :place(cframe)
-- :fly(from, to, seconds, done, lift)  :strength(0..1)  :stop()
--   Energy.projectile("orb" | "arrow" | "comet", palette, { size = 1 })

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local MeshKit = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("MeshKit"))
local Kit = require(script.Parent:WaitForChild("VfxKit"))

local Energy = {}

local v3 = Vector3.new
local rad, sin, cos, clamp = math.rad, math.sin, math.cos, math.clamp
local TAU = math.pi * 2
local UP = Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)
local random = Kit.Random

-- colours that do not depend on the palette
local STONE = { stone = Color3.fromRGB(50, 42, 48), stoneLight = Color3.fromRGB(74, 62, 68), stoneDark = Color3.fromRGB(25, 19, 25) }

---------------------------------------------------------------- palettes
local palettes = {} -- [hex] = palette
local names = setmetatable({}, { __mode = "k" }) -- [palette] = text that identifies its colours

-- Hue moved towards `goal` (both 0..1) the short way round.
local function towards(hue, goal, amount)
	local gap = (goal - hue + 0.5) % 1 - 0.5
	return (hue + clamp(gap, -amount, amount)) % 1
end

function Energy.palette(color)
	local key = color:ToHex()
	if not palettes[key] then
		local hue, saturation, value = color:ToHSV()
		local grey = saturation < 0.12
		saturation = grey and saturation or math.max(saturation, 0.84)
		value = math.max(value, 0.9)
		local warm = hue < 0.2 or hue > 0.9
		palettes[key] = {
			white = WHITE:Lerp(color, 0.03),
			light = Color3.fromHSV(towards(hue, warm and 0.155 or 0.5, warm and 0.07 or 0.04), saturation * (warm and 0.36 or 0.5), 1),
			main = Color3.fromHSV(towards(hue, warm and hue or 0.72, 0.025), warm and saturation or math.min(1, saturation * 1.1), value),
			deep = Color3.fromHSV(towards(hue, warm and 0.95 or 0.74, 0.05), math.min(1, saturation * 1.1), value * (warm and 0.52 or 0.46)),
			dark = Color3.fromRGB(13, 7, 13):Lerp(color, 0.03),
			rim = Color3.fromHSV(towards(hue, warm and 0.93 or 0.8, 0.13), grey and saturation or 0.85, 1),
		}
	end
	return palettes[key]
end

local function nameOf(palette)
	if not names[palette] then
		local list = {}
		for i, role in ipairs({ "white", "light", "main", "deep", "dark", "rim" }) do
			list[i] = (palette[role] or palette.light):ToHex()
		end
		names[palette] = table.concat(list)
	end
	return names[palette]
end

---------------------------------------------------------------- drawing
-- Shapes are drawn once with the names of colours; each palette then bakes its own
-- copy. A colour is a name, or { from, to, mix } for a gradient.
local function tone(color, palette)
	if type(color) == "string" then
		return STONE[color] or palette[color] or palette.light
	end
	return tone(color[1], palette):Lerp(tone(color[2], palette), color[3])
end

-- `colors`: one name, or a list with one colour per corner.
local function quad(shape, a, b, c, d, colors)
	local one = type(colors) == "string"
	shape:tri(a, b, c, one and colors or { colors[1], colors[2], colors[3] })
	shape:tri(a, c, d, one and colors or { colors[1], colors[3], colors[4] })
end

local function bezier(points)
	return function(t)
		local list = table.clone(points)
		t = clamp(t, 0, 1)
		for size = #list - 1, 1, -1 do
			for i = 1, size do
				list[i] = list[i]:Lerp(list[i + 1], t)
			end
		end
		return list[1]
	end
end

-- Straight pieces between the points: keeps the corners of lightning sharp.
local function polyline(points)
	return function(t)
		local at = clamp(t, 0, 1) * (#points - 1)
		local i = math.min(math.floor(at), #points - 2)
		return points[i + 1]:Lerp(points[i + 2], at - i)
	end
end

local function teardrop(s)
	return 2 * s ^ 0.5 * (1 - s) ^ 1.25
end

local function spindle(s)
	return sin(s * math.pi) ^ 0.7
end

-- Closed tapering strand made of nested skins, outermost first. All but the last
-- are turned inside out: only their far side shows, so from every angle the
-- strand has clean bands of colour around its core.
-- { path = function(t), width, flat = 1 (depth / width), normal, radius = function(s),
--   steps, sides, layers = { { color, size = 1, add = 0, from = 0, to = 1, shift = 0 }, ... } }
local function strand(shape, o)
	local steps, sides, radius = o.steps or 9, o.sides or 6, o.radius or teardrop
	local flat = o.flat or 1
	for index, layer in ipairs(o.layers) do
		local from, to, add = layer.from or 0, layer.to or 1, layer.add or 0
		local color = layer[1]
		local function tint(s)
			return type(color) == "function" and color(s) or color
		end
		local function face(a, b, c, colors)
			if index < #o.layers then
				b, c = c, b
				colors = type(colors) == "table" and { colors[1], colors[3], colors[2] } or colors
			end
			shape:tri(a, b, c, colors)
		end
		local function frame(s)
			local t = from + (to - from) * s
			local tangent = (o.path(t + 0.02) - o.path(t - 0.02)).Unit
			local normal = type(o.normal) == "function" and o.normal(t) or o.normal or v3(0, 0, -1)
			local side = tangent:Cross(normal).Unit
			return o.path(t), tangent, side, side:Cross(tangent)
		end
		local at, tangent = frame(0)
		local first = shape:point(at - tangent * add * 1.4)
		local previous, before
		for step = 1, steps - 1 do
			local s = step / steps
			local center, _, side, out = frame(s)
			local fat = o.width * radius(s)
			center += side * fat * (layer.shift or 0)
			local r = fat * (layer.size or 1) + add
			local row, now = {}, tint(s)
			for i = 0, sides - 1 do
				local angle = i / sides * TAU
				row[i + 1] = shape:point(center + side * cos(angle) * r + out * sin(angle) * (fat * (layer.size or 1) * flat + add))
			end
			for i = 1, sides do
				local j = i % sides + 1
				if previous then
					local plain = type(now) == "string"
					face(previous[j], previous[i], row[i], plain and now or { before, before, now })
					face(previous[j], row[i], row[j], plain and now or { before, now, now })
				else
					face(first, row[i], row[j], type(now) == "string" and now or { now, now, now })
				end
			end
			previous, before = row, now
		end
		at, tangent = frame(1)
		local last = shape:point(at + tangent * add * 1.4)
		for i = 1, sides do
			face(previous[i % sides + 1], previous[i], last, type(before) == "string" and before or { before, before, before })
		end
	end
end

local function ball(shape, center, radius, color, inside)
	local rows, columns = 9, 16
	local function at(row, column)
		local a, b = column / columns * TAU, row / rows * math.pi
		return shape:point(center + v3(sin(b) * cos(a), cos(b), sin(b) * sin(a)) * radius)
	end
	for row = 0, rows - 1 do
		for column = 0, columns - 1 do
			local a, b, c, d = at(row, column), at(row, column + 1), at(row + 1, column + 1), at(row + 1, column)
			if inside then
				quad(shape, d, c, b, a, color)
			else
				quad(shape, a, b, c, d, color)
			end
		end
	end
end

-- Uneven teeth along `count` steps: each rises at once and dies away.
local function teeth(seed, count, closed)
	local dice, list, at = Random.new(seed), {}, 0
	while at <= count do
		local length, height = dice:NextInteger(3, 8), dice:NextNumber(0.3, 1)
		for i = 0, length - 1 do
			list[at + i] = height * (1 - i / length) ^ 1.3
		end
		at += length
	end
	if closed then
		list[count] = list[0]
	end
	return list
end

-- Thick brush stroke around the Y axis: a high ridge near the outer edge that slopes inwards.
-- Angles in degrees, 0 = forward (-Z), positive = right; it moves towards `to`.
-- { radius, width, thick, from, to, peak = 1 (above 1 = heavier head), lean = degrees the
--   inner side drags behind, closed, seed, steps, lift = 0 (studs above the surface),
--   bands = { { color, until, tooth = 0 }, ... } }   until: 0 outer edge .. 1 inner edge
local function stroke(shape, o)
	local steps = o.steps or 52
	local ragged = {}
	for b, band in ipairs(o.bands) do
		-- the last band is a rim that follows the one before it
		ragged[b] = b == #o.bands and ragged[b - 1] or teeth((o.seed or 1) * 7 + b, steps, o.closed)
	end
	for _, up in ipairs({ 1, -1 }) do
		local previous
		for s = 0, steps do
			local t = s / steps
			local fat = o.closed and 1 or math.max(sin(math.pi * t ^ (o.peak or 1)), 0) ^ 0.7
			local angle = o.from + (o.to - o.from) * t
			local last = o.bands[#o.bands]
			local finish = last[2] + (last.tooth or 0) * ragged[#o.bands][s]
			local row = {}
			for b = 0, #o.bands do
				local band = o.bands[b]
				local f = band and band[2] + (band.tooth or 0) * ragged[b][s] or 0
				local turn = rad(angle - (o.lean or 0) * f * f * (o.closed and 1 or t))
				local rise = o.thick * fat * sin(math.pi * clamp(f / finish, 0, 1) ^ 0.45) ^ 0.8 + (o.lift or 0) * fat
				row[b] = shape:point(v3(sin(turn), 0, -cos(turn)) * (o.radius - o.width * fat * f) + UP * rise * up)
			end
			if previous then
				for b, band in ipairs(o.bands) do
					quad(shape, previous[b - 1], previous[b], row[b], row[b - 1], band[1])
				end
			end
			previous = row
		end
	end
end

-- Kite from the centre outwards in the XY plane, front towards -Z.
local function kite(shape, angle, from, to, width, z, color)
	local out = v3(sin(angle), cos(angle), 0)
	local side = v3(out.Y, -out.X, 0)
	local belly = out * (from + (to - from) * 0.3)
	local depth = v3(0, 0, z)
	quad(shape, shape:point(out * from + depth), shape:point(belly + side * width + depth), shape:point(out * to + depth), shape:point(belly - side * width + depth), color)
end

-- Uneven comic star: `spikes` = list of { angle, length }, layers stack towards -Z.
-- layer = { color, tip, valley, hole = 0 }
local function star(shape, spikes, layers)
	for depth, layer in ipairs(layers) do
		local rim = {}
		for i, spike in ipairs(spikes) do
			local after = spikes[i % #spikes + 1]
			local gap = (after[1] - spike[1]) % TAU
			table.insert(rim, { spike[1], spike[2] * layer[2] })
			table.insert(rim, { spike[1] + gap * 0.5, layer[3] })
		end
		local hole = layer.hole or 0
		local function at(corner, k)
			return shape:point(v3(sin(corner[1]) * corner[2] * k, cos(corner[1]) * corner[2] * k, -depth * 0.06))
		end
		for i, corner in ipairs(rim) do
			local after = rim[i % #rim + 1]
			if hole > 0 then -- the hole follows the star, only blunter
				local a, b = { corner[1], math.min(corner[2], layer[3] * 1.35) }, { after[1], math.min(after[2], layer[3] * 1.35) }
				quad(shape, at(a, hole), at(corner, 1), at(after, 1), at(b, hole), layer[1])
			else
				shape:tri(at(corner, 0), at(corner, 1), at(after, 1), layer[1])
			end
		end
	end
end

local function spikeList(seed, count, long, short)
	local dice, list = Random.new(seed), {}
	for i = 1, count do
		local length = i % 2 == 0 and dice:NextNumber(long * 0.8, long) or dice:NextNumber(short * 0.8, short * 1.15)
		list[i] = { (i + dice:NextNumber(-0.22, 0.22)) / count * TAU, length }
	end
	return list
end

-- Flat jagged strip on the ground, thinner towards its end. points.before / .after are
-- the neighbours of a strip that continues in another piece.
local function strip(shape, points, from, to, height, color)
	local previous
	for i, at in ipairs(points) do
		local ahead = ((points[i + 1] or points.after or at) - (points[i - 1] or points.before or at)).Unit
		local side = v3(-ahead.Z, 0, ahead.X) * (from + (to - from) * (i - 1) / (#points - 1)) / 2
		local row = { shape:point(at - side + UP * height), shape:point(at + side + UP * height) }
		if previous then
			quad(shape, previous[1], row[1], row[2], previous[2], color)
		end
		previous = row
	end
end

-- Faceted boulder: rings of corners from top to bottom, flat drawn shadows, bright edges.
-- rings = { { height, radius }, ... }, the last one is a point.
local function boulder(shape, seed, sides, rings)
	local dice = Random.new(seed)
	local rows = {}
	for r, ring in ipairs(rings) do
		rows[r] = {}
		for i = 1, sides do
			local angle = (i + dice:NextNumber(-0.25, 0.25) + r * 0.3) / sides * TAU
			local reach = ring[2] * dice:NextNumber(0.78, 1.15)
			rows[r][i] = v3(sin(angle) * reach, ring[1] + dice:NextNumber(-0.12, 0.12) * math.abs(rings[1][1] - rings[2][1]), cos(angle) * reach)
		end
	end
	local function facet(a, b, c)
		local normal = (b - a):Cross(c - a)
		if normal.Magnitude < 1e-4 then
			return
		end
		normal = normal.Unit
		local lit = normal:Dot(v3(-0.4, 0.75, -0.5).Unit)
		shape:tri(shape:point(a), shape:point(b), shape:point(c), lit > 0.45 and "stoneLight" or lit > -0.1 and "stone" or "stoneDark")
	end
	local function edge(a, b, width)
		strand(shape, { path = polyline({ a, a:Lerp(b, 0.5), b }), steps = 4, sides = 4, width = width, radius = spindle, normal = v3(0.3, 0.2, 1), layers = { { "main", size = 1.9 }, { "light" } } })
	end
	for i = 1, sides do
		local j = i % sides + 1
		facet(v3(0, rings[1][1], 0), rows[1][i], rows[1][j])
		edge(rows[1][i], rows[1][j], 0.035)
		for r = 1, #rows - 1 do
			local a, b, c, d = rows[r][i], rows[r + 1][i], rows[r + 1][j], rows[r][j]
			facet(a, b, c)
			facet(a, c, d)
			if dice:NextNumber() < 0.45 then
				edge(a, b, 0.045)
			end
		end
	end
end

local function jagged(seed, from, to, count, sway)
	local dice, points = Random.new(seed), { from }
	local along = to - from
	local side = along:Cross(v3(0, 0, 1)).Unit
	for i = 1, count - 1 do
		local way = (i % 2 == 0 and 1 or -1) * dice:NextNumber(0.35, 1)
		points[i + 1] = from + along * ((i + dice:NextNumber(-0.25, 0.25)) / count) + side * way * sway + v3(0, 0, dice:NextNumber(-1, 1) * sway)
	end
	points[count + 1] = to
	return points
end

-- Lightning along +Y (0 to 10) with side branches and, for thorns, hooks at the corners.
local function branch(shape, seed, o)
	local dice = Random.new(seed)
	local function limb(points, width, depth)
		strand(shape, { path = polyline(points), steps = #points - 1, sides = 5, width = width, radius = o.radius, layers = o.layers })
		for i = 2, #points - 1 do
			local before, at = points[i - 1], points[i]
			local bend = (at - before).Unit
			local out = (bend + (at - points[i + 1]).Unit)
			out = out.Magnitude > 1e-3 and out.Unit or v3(1, 0, 0)
			if o.hooks then
				strand(shape, { path = bezier({ at - bend * width * 0.4, at + out * width * 2.2, at + out * width * 3.4 + UP * width * 2.6 }), steps = 4, sides = 4, width = width * 0.75, radius = teardrop, layers = o.layers })
			end
			if depth < o.depth and dice:NextNumber() < o.forks then
				local reach = dice:NextNumber(1.6, 3) / depth
				limb(jagged(dice:NextInteger(1, 9999), at, at + (out + UP * 0.7).Unit * reach, 3, 0.35), width * 0.6, depth + 1)
			end
		end
	end
	limb(jagged(seed, v3(0, 0, 0), v3(0, 10, 0), o.count, o.sway), o.width, 1)
end

local FLAME = { { "deep", add = 0.2 }, { "main", size = 0.94 }, { "light", size = 0.58, from = 0.02, to = 0.68 }, { "white", size = 0.3, from = 0.05, to = 0.44 } }
local LICK = { { "deep", add = 0.17 }, { "main", size = 0.92 }, { "light", size = 0.55, from = 0.05, to = 0.7 } }

-- Flame tongue along +Y, 10 high; `licks` are side tongues: { start on the body, width, points... }
local function tongue(shape, points, width, licks)
	local body = bezier(points)
	strand(shape, { path = body, width = width, layers = FLAME, steps = 9, sides = 6 })
	for _, lick in ipairs(licks) do
		local root = body(lick[1])
		strand(shape, { path = bezier({ root, root + lick[3], root + lick[4], root + lick[5] }), width = lick[2], layers = LICK, steps = 6, sides = 5 })
	end
end

local BLADE = { { "main", 0.008 }, { "white", 0.25, tooth = 0.04 }, { "light", 0.36, tooth = 0.08 }, { "main", 0.54, tooth = 0.18 }, { "dark", 0.82, tooth = 0.24 }, { "rim", 0.88, tooth = 0.25 } }

local function cut(shape, o)
	o.radius, o.thick, o.lean, o.bands = 10, 1.1, 16, BLADE
	stroke(shape, o)
end

local function dash(shape, radius, from, to, width, colors, lift)
	stroke(shape, { radius = radius, width = width, thick = 0.12, from = from, to = to, peak = 1.6, steps = 14, lift = lift or 0, bands = { { colors[1], 0.55 }, { colors[2] or colors[1], 1 } } })
end

---------------------------------------------------------------- the drawings, by name
local DRAW = {}

function DRAW.slash1(shape)
	cut(shape, { width = 3.2, from = -118, to = -28, peak = 1.7, seed = 1, steps = 34 })
end
function DRAW.slash2(shape)
	cut(shape, { width = 5, from = -116, to = 48, peak = 1.5, seed = 2, steps = 48 })
	dash(shape, 8.2, -70, 20, 0.24, { "main" }, 1.05)
end
function DRAW.slash3(shape)
	cut(shape, { width = 5.8, from = -108, to = 116, peak = 1.2, seed = 3, steps = 60 })
	dash(shape, 7.7, -62, 40, 0.3, { "main" }, 1.1)
	dash(shape, 7.1, -20, 84, 0.22, { "rim" }, 1.05)
	dash(shape, 9.0, -80, -8, 0.2, { "white" }, 0.75)
end
function DRAW.slash4(shape)
	cut(shape, { width = 4.8, from = -64, to = 121, peak = 1.35, seed = 4, steps = 52 })
	dash(shape, 7.5, 0, 88, 0.24, { "rim" }, 1.05)
	dash(shape, 9.6, -104, -52, 0.5, { "white", "main" })
	dash(shape, 8.4, -92, -46, 0.4, { "main", "dark" })
	dash(shape, 7.2, -70, -28, 0.34, { "dark", "rim" })
end
function DRAW.slash5(shape)
	cut(shape, { width = 2.8, from = -6, to = 124, peak = 1.3, seed = 5, steps = 40 })
	dash(shape, 9.7, -66, 2, 0.46, { "white", "main" })
	dash(shape, 8.3, -50, 26, 0.44, { "main", "dark" })
	dash(shape, 7.3, -14, 60, 0.36, { "dark", "rim" })
	dash(shape, 7.7, 44, 96, 0.3, { "main", "dark" })
end
function DRAW.slash6(shape)
	dash(shape, 10, 34, 126, 0.62, { "white", "main" })
	dash(shape, 9.2, 10, 78, 0.34, { "main", "dark" })
	dash(shape, 8.3, 40, 100, 0.26, { "dark", "rim" })
	dash(shape, 9.8, -22, 24, 0.24, { "light", "main" })
end

function DRAW.burst1(shape)
	star(shape, spikeList(3, 11, 6.4, 4.4), { { "dark", 1.12, 3.5 }, { "main", 0.98, 3 }, { "light", 0.82, 2.6 }, { "white", 0.66, 2.2 } })
end
function DRAW.burst2(shape)
	local dice = Random.new(8)
	for i = 1, 9 do -- ink needles behind the star, with a bright rim
		local angle = (i + dice:NextNumber(-0.3, 0.3)) / 9 * TAU
		local reach, width = dice:NextNumber(8.6, 11.4), dice:NextNumber(0.5, 0.85)
		kite(shape, angle, 0, reach + 0.9, width + 0.24, 0.12, i % 3 == 0 and "rim" or "main")
		kite(shape, angle, 0, reach, width, 0.06, "dark")
	end
	star(shape, spikeList(12, 13, 8.4, 5), { { "dark", 1.08, 3.5 }, { "main", 0.98, 3.1 }, { "light", 0.76, 2.6 }, { "white", 0.58, 2.05 } })
end
function DRAW.burst3(shape)
	local dice = Random.new(9)
	for i = 1, 11 do
		local angle = (i + dice:NextNumber(-0.3, 0.3)) / 11 * TAU
		local reach = dice:NextNumber(9, 12)
		kite(shape, angle, 4.4, reach + 0.7, 0.62, 0.12, i % 3 == 0 and "rim" or "main")
		kite(shape, angle, 4.4, reach, 0.4, 0.06, "dark")
	end
	star(shape, spikeList(14, 13, 9, 5.8), { { "dark", 1.06, 4.5, hole = 0.72 }, { "main", 0.96, 4.2, hole = 0.8 }, { "white", 0.8, 3.95, hole = 0.9 } })
end
function DRAW.burst4(shape)
	local dice = Random.new(10)
	for i = 1, 15 do
		local angle = (i + dice:NextNumber(-0.35, 0.35)) / 15 * TAU
		local from = dice:NextNumber(6.6, 8.4)
		local reach = from + dice:NextNumber(2, 4.4)
		kite(shape, angle, from - 0.5, reach + 0.5, 0.42, 0.06, "dark")
		kite(shape, angle, from, reach, 0.22, 0, i % 3 == 0 and "rim" or i % 3 == 1 and "white" or "main")
	end
end

function DRAW.glint(shape)
	for depth, layer in ipairs({ { "main", 1, 0.5 }, { "white", 0.9, 0.42 } }) do
		local count = 32
		local center = shape:point(v3(0, 0, -depth * 0.05))
		local rim = {}
		for i = 1, count do
			local a = i / count * TAU
			local x, y = sin(a), cos(a)
			local r = layer[2] * 5 / (math.abs(x) ^ layer[3] + math.abs(y) ^ layer[3]) ^ (1 / layer[3])
			rim[i] = shape:point(v3(x * r * 0.72, y * r, -depth * 0.05))
		end
		for i = 1, count do
			shape:tri(center, rim[i], rim[i % count + 1], layer[1])
		end
	end
end
function DRAW.streak(shape)
	strand(shape, { path = polyline({ v3(0, 0, 0), v3(0, 5, 0), v3(0, 10, 0) }), width = 0.42, steps = 8, sides = 6, radius = function(s)
		return 1.9 * s ^ 1.3 * (1 - s) ^ 0.55
	end, layers = { { "dark", add = 0.13 }, { "main" }, { "light", size = 0.62, from = 0.2, to = 0.98 }, { "white", size = 0.4, from = 0.3, to = 0.96 } } })
end

local HOOP = { { "main", 0.006 }, { "white", 0.26, tooth = 0.05 }, { "light", 0.42, tooth = 0.1 }, { "main", 0.62, tooth = 0.2 }, { "dark", 0.88, tooth = 0.4 }, { "rim", 0.94, tooth = 0.42 } }
function DRAW.ring1(shape)
	stroke(shape, { radius = 10, width = 3.4, thick = 0.8, from = 0, to = 360, closed = true, lean = 10, seed = 3, steps = 84, bands = HOOP })
end
function DRAW.ring2(shape)
	stroke(shape, { radius = 10, width = 1.7, thick = 0.45, from = 0, to = 360, closed = true, lean = 10, seed = 5, steps = 84, bands = HOOP })
end
function DRAW.ring3(shape)
	for i = 0, 5 do
		dash(shape, 10 - i % 2 * 0.5, i * 60, i * 60 + 40 + i % 3 * 9, 0.6, { "white", "main" })
		dash(shape, 9.1 - i % 2 * 0.3, i * 60 + 22, i * 60 + 58, 0.4, { "main", "dark" })
	end
end

-- The crack web, drawn once: list of { points, width at both ends, stage 1..3 }.
local web
local function cracks()
	if web then
		return web
	end
	web = {}
	local dice = Random.new(21)
	local arms = 9
	local knots = {}
	for arm = 1, arms do
		local angle = (arm + dice:NextNumber(-0.25, 0.25)) / arms * TAU
		local reach = arm % 2 == 0 and 10 or dice:NextNumber(7.4, 8.8)
		local count = 12
		local points, bend = {}, 0
		for i = 0, count do
			bend = bend * 0.5 + dice:NextNumber(-0.2, 0.2)
			local r = reach * i / count
			local a = angle + (i > 0 and bend or 0) * (1.2 - i / count * 0.7)
			points[i + 1] = v3(sin(a) * r, 0, cos(a) * r)
		end
		knots[arm] = points
		for stage = 1, 3 do
			local first = (stage - 1) * 4
			local piece = table.move(points, first + 1, first + 5, 1, { before = points[first], after = points[first + 6] })
			table.insert(web, { piece, 1 - first / count, 1 - (first + 4) / count, stage })
		end
		for fork = 1, 3 do -- side branches
			local root = points[fork * 3 + 1]
			local ahead = (points[fork * 3 + 2] - root).Unit
			local way = fork % 2 == 0 and 1 or -1
			local twig, at = { root }, root
			for i = 1, 4 do
				local turn = way * (0.5 + 0.12 * i) + dice:NextNumber(-0.4, 0.4)
				at += (CFrame.Angles(0, turn, 0) * ahead) * dice:NextNumber(0.4, 0.85) * (1.15 - fork * 0.12)
				twig[i + 1] = at
			end
			table.insert(web, { twig, 0.55 - fork * 0.1, 0.02, fork })
		end
	end
	for arm = 1, arms do -- links between the arms: the ground breaks in plates
		local after = knots[arm % arms + 1]
		for stage, i in ipairs({ 4, 7 }) do
			if (arm + stage) % 3 ~= 0 then
				local a, b = knots[arm][i], after[i + stage - 1]
				local middle = a:Lerp(b, 0.5) * dice:NextNumber(1, 1.16)
				table.insert(web, { { a, a:Lerp(middle, 0.55) * 1.05, middle, middle:Lerp(b, 0.5) * 0.97, b }, 0.4 - stage * 0.08, 0.28 - stage * 0.06, stage + (stage == 2 and 1 or 0) })
			end
		end
	end
	return web
end
local function crackStage(shape, stage, layers)
	for _, line in ipairs(cracks()) do
		if line[4] == stage then
			for _, layer in ipairs(layers) do
				strip(shape, line[1], line[2] * layer[2] + layer[3], line[3] * layer[2] + layer[3], layer[4], layer[1])
			end
		end
	end
end
for stage = 1, 3 do
	DRAW["crust" .. stage] = function(shape)
		crackStage(shape, stage, { { "dark", 0.95, 0.34, 0 }, { "deep", 0.55, 0.12, 0.05 } })
	end
	DRAW["heat" .. stage] = function(shape)
		crackStage(shape, stage, { { "main", 0.55, 0.14, 0.1 }, { "light", 0.34, 0.03, 0.15 }, { "white", 0.17, 0, 0.2 } })
	end
end

-- Broken floor tile, lying in XZ with its outer side towards -Z; the break glows.
local function tile(shape, seed, outline)
	local dice, n = Random.new(seed), #outline
	local rows = { {}, {}, {}, {}, {} }
	for i, p in ipairs(outline) do
		local deep = dice:NextNumber(0.7, 1.3)
		local function at(k, y)
			return v3(p.X * k, y, p.Y * k)
		end
		rows[1][i], rows[2][i], rows[3][i] = at(0.86, 0.42), at(1, 0.24), at(0.97, -0.12 * deep)
		rows[4][i], rows[5][i] = at(0.93, -0.24 * deep), at(0.5, -deep)
	end
	local function face(a, b, c, color)
		shape:tri(shape:point(a), shape:point(b), shape:point(c), color)
	end
	local lid, foot = v3(0, 0.42, 0), v3(0, -1.2, 0)
	local colors = { "stoneLight", "stoneDark", "main", "stoneDark" }
	for i = 1, n do
		local j = i % n + 1
		face(lid, rows[1][i], rows[1][j], "stone")
		for r, color in ipairs(colors) do
			face(rows[r][i], rows[r + 1][i], rows[r + 1][j], color)
			face(rows[r][i], rows[r + 1][j], rows[r][j], color)
		end
		face(rows[5][j], rows[5][i], foot, "main")
	end
	local a, b = outline[1]:Lerp(outline[2], 0.5), outline[4]:Lerp(outline[5], 0.4) -- a crack across the top
	local line = { v3(a.X, 0, a.Y) * 0.86, v3(a.X * 0.4 + 0.3, 0, a.Y * 0.4), v3(-0.15, 0, 0.1), v3(b.X * 0.5, 0, b.Y * 0.4), v3(b.X, 0, b.Y) * 0.7 }
	strip(shape, line, 0.3, 0.12, 0.45, "dark")
	strip(shape, line, 0.14, 0.02, 0.48, "main")
end
local v2 = Vector2.new
function DRAW.slab1(shape)
	tile(shape, 2, { v2(-2.1, -0.7), v2(-0.9, -1.1), v2(-0.4, -1.7), v2(1.5, -1.2), v2(2, 0.5), v2(0.9, 0.7), v2(0.3, 1.5), v2(-1.4, 1) })
end
function DRAW.slab2(shape)
	tile(shape, 5, { v2(-1.4, -1.5), v2(0.4, -1.1), v2(1.8, -1.3), v2(1.5, 0.3), v2(0.7, 1.5), v2(-0.5, 0.9), v2(-1.9, 1) })
end
function DRAW.rock1(shape)
	boulder(shape, 4, 6, { { 0.6, 0.8 }, { 0.2, 1.15 }, { -0.7, 0.7 }, { -1.7, 0.02 } })
end
function DRAW.rock2(shape)
	boulder(shape, 9, 5, { { 0.9, 0.5 }, { 0.3, 1 }, { -0.5, 0.9 }, { -1.1, 0.02 } })
end

-- Sky pillar, radius 1 and 10 high (stretched about 7 times).
local function column(shape, layers)
	local rows, sides = 40, 14
	local lobes = {}
	for i = 0, sides - 1 do
		lobes[i] = teeth(40 + i, rows)
	end
	for index, layer in ipairs(layers) do
		local previous
		for row = 0, rows do
			local h = row / rows
			local flare = 1 + 0.9 * math.max(0, 1 - h * 14) ^ 2
			local ring = {}
			for i = 0, sides - 1 do
				local a = i / sides * TAU
				local r = (layer[2] + (layer.tooth or 0) * lobes[i][row]) * flare
				ring[i + 1] = shape:point(v3(cos(a) * r, h * 10, sin(a) * r))
			end
			if previous then
				for i = 1, sides do
					local j = i % sides + 1
					if index < #layers or layer.inside then
						quad(shape, previous[i], previous[j], ring[j], ring[i], layer[1])
					else
						quad(shape, previous[j], previous[i], ring[i], ring[j], layer[1])
					end
				end
			end
			previous = ring
		end
	end
end
function DRAW.column(shape)
	column(shape, { { "dark", 0.98, tooth = 0.42 }, { "deep", 0.92, tooth = 0.32 }, { "main", 0.84, tooth = 0.2, inside = true } })
end
function DRAW.core(shape)
	column(shape, { { "light", 0.6, tooth = 0.18 }, { "white", 0.48, tooth = 0.06 } })
end
local INKED = { { "rim", add = 0.09 }, { "dark" } }
function DRAW.bolt(shape)
	branch(shape, 31, { count = 15, sway = 1.1, width = 0.34, depth = 2, forks = 0.4, radius = spindle, layers = { { "main", add = 0.08 }, { "dark" } } })
end

function DRAW.flame1(shape)
	tongue(shape, { v3(0, 0, 0), v3(-3, 2.4, 0.6), v3(3.6, 5, -0.9), v3(-2.6, 7.6, 0.6), v3(1.6, 10, 0) }, 1.55, { { 0.22, 0.75, v3(1.4, 0.8, 0), v3(1.9, 2.2, 0.2), v3(1.3, 4.2, 0) } })
end
function DRAW.flame2(shape)
	tongue(shape, { v3(0, 0, 0), v3(3.2, 2, 0.7), v3(-3, 4.6, 0.8), v3(3, 7.6, -0.8), v3(-1.4, 10, 0) }, 1.4, { { 0.3, 0.6, v3(-1.2, 0.8, 0.2), v3(-1.7, 2, 0), v3(-1, 3.8, 0) } })
end
function DRAW.ember(shape) -- a lick that broke off
	strand(shape, { path = bezier({ v3(0, 0, 0), v3(-0.9, 1.2, 0), v3(0.8, 2.4, 0), v3(0.2, 4, 0) }), width = 0.62, layers = LICK, steps = 7, sides = 6 })
end

local PALE = { { "main", add = 0.07 }, { "light", size = 1 }, { "white", size = 0.6 } }
function DRAW.wisp1(shape)
	strand(shape, { path = function(t)
		local a = t * TAU * 0.8
		return v3(sin(a) * (1 - t * 0.35), t * 4, cos(a) * (1 - t * 0.35)) * 2.4
	end, normal = UP, width = 0.17, radius = spindle, steps = 26, sides = 5, layers = PALE })
end
function DRAW.wisp2(shape)
	strand(shape, { path = bezier({ v3(0, 0, 0), v3(3, 2, 0.6), v3(-3.4, 4.4, -0.4), v3(2.4, 6.6, 0.5), v3(0, 10, 0) }), width = 0.19, radius = spindle, steps = 22, sides = 5, layers = PALE })
end

-- Brush swoosh around the Y axis, radius 10, climbing as it turns and leaning like a
-- dish; three colours along it and loose bristles beside it.
function DRAW.ribbon(shape)
	local function swoosh(from, to, high, far, width, layers, steps)
		local function angle(t)
			return rad(from + (to - from) * t)
		end
		strand(shape, { path = function(t)
			local a = angle(t)
			return v3(sin(a) * far, high + (math.deg(a) + 110) / 220 * 5 - 2.5, -cos(a) * far)
		end, normal = function(t)
			return v3(sin(angle(t)), 0.9, -cos(angle(t)))
		end, width = width, flat = 0.1, steps = steps, sides = 6, radius = function(s)
			return 1.05 * sin(math.pi * s ^ 1.4) ^ 1.3
		end, layers = layers })
	end
	local function gradient(s)
		return s < 0.5 and { "rim", "main", s * 2 } or { "main", "light", s * 2 - 1 }
	end
	swoosh(-125, 115, 0, 10, 2.1, { { "rim", add = 0.2 }, { "dark", add = 0.1 }, { gradient, size = 0.8, shift = -0.2 }, { "light", size = 0.36, shift = -0.55, from = 0.12, to = 0.97 }, { "white", size = 0.2, shift = -0.66, from = 0.22, to = 0.95 } }, 32)
	swoosh(-150, 10, 1.9, 9.6, 0.5, { { "dark", add = 0.1 }, { gradient } }, 20)
	swoosh(-60, 128, -1.9, 10.5, 0.42, { { "dark", add = 0.1 }, { "light" } }, 22)
	swoosh(-30, 100, 2.4, 9.2, 0.26, { { "main", add = 0.06 }, { "white" } }, 18)
end

for i = 1, 2 do
	DRAW["thorn" .. i] = function(shape)
		branch(shape, 50 + i * 3, { count = 8, sway = 0.95, width = 0.36, depth = 2, forks = 0.55, hooks = true, radius = spindle, layers = INKED })
	end
	DRAW["arc" .. i] = function(shape)
		branch(shape, 70 + i, { count = 9, sway = 0.75, width = 0.13, depth = 2, forks = 0.35, radius = spindle, layers = { { "main", add = 0.1 }, { "light", add = 0.03 }, { "white", size = 0.8 } } })
	end
end

-- Projectiles are about 1 stud in radius and fly towards -Z.
function DRAW.orb(shape)
	for _, skin in ipairs({ { 1.22, "dark" }, { 1.14, "deep" }, { 1.07, "main" }, { 0.98, "light" } }) do
		ball(shape, Vector3.zero, skin[1], skin[2], true)
	end
	ball(shape, Vector3.zero, 0.86, "white")
	for i = 0, 2 do -- dark currents winding from pole to pole
		strand(shape, { path = function(t)
			local a, b = i / 3 * TAU + t * 3.6, 0.3 + t * 2.5
			return v3(sin(b) * cos(a), cos(b), sin(b) * sin(a)) * 0.86
		end, normal = function(t)
			local a, b = i / 3 * TAU + t * 3.6, 0.3 + t * 2.5
			return v3(sin(b) * cos(a), cos(b), sin(b) * sin(a))
		end, width = 0.2, flat = 0.3, radius = spindle, steps = 14, sides = 6, layers = { { "main", add = 0.05 }, { "dark" } } })
	end
end
function DRAW.halo(shape)
	stroke(shape, { radius = 2.1, width = 0.42, thick = 0.09, from = 0, to = 360, closed = true, lean = 6, seed = 8, steps = 60, bands = { { "main", 0.1 }, { "white", 0.42 }, { "main", 0.62, tooth = 0.2 }, { "dark", 0.95, tooth = 0.4 } } })
end
function DRAW.arrow(shape)
	local ahead = polyline({ v3(0, 0, 4), v3(0, 0, 0), v3(0, 0, -4) })
	local layers = { { "dark", add = 0.1 }, { "main", add = 0.02 }, { "light", size = 0.7, from = 0.12, to = 0.95 }, { "white", size = 0.42, from = 0.3, to = 0.92 } }
	strand(shape, { path = ahead, width = 0.62, normal = UP, steps = 16, sides = 4, layers = layers, radius = function(s) -- long shaft, broad head
		return s < 0.68 and 0.16 + 0.14 * s or 0.98 * ((1 - s) / 0.32) ^ 0.85
	end })
	for i = 0, 3 do -- barbs swept back, and feathers at the tail
		local out = CFrame.Angles(0, 0, i / 4 * TAU) * UP
		strand(shape, { path = bezier({ out * 0.3 + v3(0, 0, -2.1), out * 0.95 + v3(0, 0, -1.5), out * 1.15 + v3(0, 0, 0.1) }), normal = out, width = 0.2, steps = 6, sides = 5, layers = { { "dark", add = 0.08 }, { "main" }, { "white", size = 0.5 } } })
		strand(shape, { path = bezier({ v3(0, 0, 1.8), out * 0.6 + v3(0, 0, 2.6), out * 0.8 + v3(0, 0, 3.8), out * 0.3 + v3(0, 0, 5.8) }), normal = out, width = 0.24, steps = 7, sides = 5, layers = { { "deep", add = 0.08 }, { "main" }, { "light", size = 0.55 } } })
	end
end
function DRAW.comet(shape)
	ball(shape, Vector3.zero, 1.12, "dark", true)
	ball(shape, Vector3.zero, 0.98, "main", true)
	ball(shape, Vector3.zero, 0.86, "light", true)
	ball(shape, Vector3.zero, 0.7, "white")
	local dice = Random.new(17)
	strand(shape, { path = bezier({ v3(0, 0, -0.9), v3(0.4, 0.3, 3), v3(-0.6, -0.3, 6), v3(0.2, 0.2, 9.5) }), normal = UP, width = 1.18, steps = 11, sides = 9, layers = { { "deep", add = 0.12 }, { "main", size = 0.95 }, { "light", size = 0.7, to = 0.8 }, { "white", size = 0.5, to = 0.6 } } })
	for i = 0, 4 do -- burning mane, and ink splinters torn off with it
		local out = CFrame.Angles(0, 0, i / 5 * TAU) * UP
		local side = CFrame.Angles(0, 0, 1.2) * out
		local length = dice:NextNumber(3.4, 6.4)
		strand(shape, { path = bezier({ out * 0.7 + v3(0, 0, -0.3), out * 1.6 + v3(0, 0, 0.9), (out + side) * 0.9 + v3(0, 0, length * 0.6), out * 1.1 + side * 0.9 + v3(0, 0, length) }), normal = out, width = 0.46, steps = 8, sides = 6,
			layers = { { "deep", add = 0.08 }, { "main", size = 0.94 }, { "light", size = 0.5, to = 0.7 } } })
		local far = CFrame.Angles(0, 0, 0.6) * out * dice:NextNumber(1.4, 1.8)
		local back = dice:NextNumber(0.2, 2.6)
		strand(shape, { path = polyline({ far + v3(0, 0, back), far * 1.02 + v3(0, 0, back + 0.8), far * 1.08 + v3(0, 0, back + 2) }), normal = far, width = 0.15, steps = 4, sides = 4, layers = { { "rim", add = 0.06 }, { "dark" } } })
	end
end

local GROUPS = {
	slash = { "slash1", "slash2", "slash3", "slash4", "slash5", "slash6" },
	impact = { "burst1", "burst2", "burst3", "burst4", "glint", "streak", "ring1", "ring2", "ring3" },
	glint = { "glint" },
	ring = { "ring1", "ring2", "ring3" },
	cracks = { "crust1", "crust2", "crust3", "heat1", "heat2", "heat3" },
	slabs = { "slab1", "slab2" },
	rocks = { "rock1", "rock2" },
	pillar = { "column", "core", "bolt", "flame1", "flame2" },
	flames = { "flame1", "flame2", "ember" },
	wisps = { "wisp1", "wisp2" },
	ribbon = { "ribbon" },
	thorns = { "thorn1", "thorn2" },
	arcs = { "arc1", "arc2" },
	orb = { "orb", "halo" },
	arrow = { "arrow" },
	comet = { "comet" },
}
local FLAT = { burst = true, glint = true, slash = true, ring = true, crust = true, heat = true, halo = true, slab = true } -- seen from both sides

---------------------------------------------------------------- baked parts: pool and cap
local MAX_PARTS = 240 -- moving at the same time, whole client
local MAX_EXTRAS = 170 -- above this, streaks, rocks and the like are left out
local MAX_SPARE = 200 -- kept for the next cast

local drawings = {} -- [kind] = shape with colour names
local stock = {} -- [kind .. colours] = { size, center, spare = { parts } }
local used, spares = 0, 0

local folder
local function container()
	if not folder or not folder.Parent then
		folder = Instance.new("Folder")
		folder.Name = "EnergyLocal"
		folder.Parent = workspace
	end
	return folder
end

local function bake(kind, palette)
	return MeshKit.part("Energy/" .. kind .. "/" .. nameOf(palette), function(shape)
		if not drawings[kind] then
			local drawing = MeshKit.shape()
			DRAW[kind](drawing)
			drawings[kind] = drawing
		end
		shape.points = drawings[kind].points
		for i, face in ipairs(drawings[kind].faces) do
			local colors = face.colors
			shape.faces[i] = { face[1], face[2], face[3], colors = type(colors) == "string" and tone(colors, palette)
				or { tone(colors[1], palette), tone(colors[2], palette), tone(colors[3], palette) } }
		end
	end, { twoSided = FLAT[kind:match("%a+")] == true })
end

local function shelf(kind, palette)
	return stock[kind .. nameOf(palette)]
end

-- Makes sure the kinds exist in these colours. Yields only the first time. False when
-- meshes cannot be made here (switched off, or no memory): the effect is left out.
local warned = false
local function ready(palette, kinds)
	for _, kind in ipairs(kinds) do
		if not shelf(kind, palette) then
			local ok, part = pcall(bake, kind, palette)
			if not ok then
				if not warned then
					warned = true
					warn("[Energy] " .. tostring(part))
				end
				return false
			end
			if not shelf(kind, palette) then
				stock[kind .. nameOf(palette)] = { size = part.Size, center = -part.PivotOffset.Position, spare = {} }
			end
			part:Destroy()
		end
	end
	return true
end

local function newPart(kind, palette)
	local part = bake(kind, palette)
	part.Anchored = true
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Transparency = 1
	part.Parent = container()
	return part
end

-- A piece is one part on loan. nil when the screen is already full: every
-- function below accepts nil and skips it.
local function take(kind, palette, extra)
	if used >= (extra and MAX_EXTRAS or MAX_PARTS) then
		return nil
	end
	local home = shelf(kind, palette)
	local part = table.remove(home.spare)
	if part then
		spares -= 1
	end
	if not part or not part.Parent then
		part = newPart(kind, palette)
	end
	used += 1
	return { part = part, home = home, size = part.Size, hidden = true }
end

local function give(piece)
	if not piece or not piece.part then
		return
	end
	used -= 1
	if spares < MAX_SPARE then
		piece.part.Transparency = 1
		table.insert(piece.home.spare, piece.part)
		spares += 1
	else
		piece.part:Destroy()
	end
	piece.part = nil
end

local moving, frames = {}, {} -- filled by place, applied once per frame

-- Puts the origin of the drawing at `frame`, stretched by `scale` (Vector3 or number).
local function place(piece, frame, scale)
	if not piece or not piece.part then
		return
	end
	local home, part = piece.home, piece.part
	scale = type(scale) == "number" and v3(scale, scale, scale) or scale
	local size = (home.size * scale):Max(v3(0.02, 0.02, 0.02))
	local at = frame * CFrame.new(home.center * scale)
	-- never show the inside of a shape that wraps the camera
	local eye = at:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position):Abs() - size / 2
	local hidden = math.max(eye.X, eye.Y, eye.Z) < 0.5
	if hidden ~= piece.hidden then
		part.Transparency = hidden and 1 or 0
		piece.hidden = hidden
	end
	if (size - piece.size).Magnitude > 0.002 then
		part.Size = size
		piece.size = size
	end
	table.insert(moving, part)
	table.insert(frames, at)
end

---------------------------------------------------------------- the clock
local running, clock = {}, nil

local function finish(effect)
	for _, piece in ipairs(effect.pieces) do
		give(piece)
	end
end

local function step(dt)
	for i = #running, 1, -1 do
		local effect = running[i]
		effect.age += dt
		local ok, alive = pcall(effect.step, effect.age, dt)
		if not ok then
			warn("[Energy] " .. tostring(alive))
		end
		if not ok or not alive then
			finish(effect)
			table.remove(running, i)
		end
	end
	if #moving > 0 then
		workspace:BulkMoveTo(moving, frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moving)
		table.clear(frames)
	end
	if #running == 0 and clock then
		clock:Disconnect()
		clock = nil
	end
end

-- Runs `body(effect)` once its meshes exist; it returns step(age, dt) -> still alive.
-- `patient` effects start however long the meshes took.
-- effect:take(kind, extra) lends parts that go back when the effect ends.
local Effect = {}
Effect.__index = Effect
function Effect:take(kind, extra)
	local piece = take(kind, self.palette, extra)
	if piece then
		table.insert(self.pieces, piece)
	end
	return piece
end

local LATE = 0.6 -- seconds; a blow that waited longer for its meshes is left out
local function start(palette, groups, body, patient)
	local asked = os.clock()
	task.spawn(function()
		for _, group in ipairs(groups) do
			if not ready(palette, GROUPS[group]) then
				return
			end
		end
		if not patient and os.clock() - asked > LATE then
			return
		end
		local effect = setmetatable({ palette = palette, pieces = {}, age = 0 }, Effect)
		effect.step = body(effect)
		table.insert(running, effect)
		clock = clock or RunService.RenderStepped:Connect(step)
	end)
end

-- Shows one drawing of a flip-book at a time.
local function flip(effect, kind)
	if effect.page ~= kind then
		give(effect.shown)
		effect.page = kind
		effect.shown = take(kind, effect.palette)
		table.insert(effect.pieces, effect.shown)
	end
	return effect.shown
end

function Energy.prepare(palette, groups)
	if not groups then
		groups = {}
		for group in pairs(GROUPS) do
			table.insert(groups, group)
		end
	end
	task.spawn(function()
		for _, group in ipairs(groups) do
			for _, kind in ipairs(GROUPS[group]) do
				ready(palette, { kind })
				task.wait()
			end
		end
	end)
end

---------------------------------------------------------------- small maths
local function easeOut(t)
	return 1 - (1 - clamp(t, 0, 1)) ^ 3
end

local function overshoot(t)
	t = clamp(t, 0, 1) - 1
	return 1 + 2.7 * t ^ 3 + 1.7 * t ^ 2
end

-- 0 to 1 at the start, back to 0 at the end; both ramps in the same unit as `age`.
local function swell(age, life, rise, fall)
	return clamp(age / rise, 0, 1) * clamp((life - age) / fall, 0, 1)
end

local function facing(position, roll)
	return CFrame.lookAt(position, workspace.CurrentCamera.CFrame.Position) * CFrame.Angles(0, 0, roll)
end

-- Frame whose Y axis is `up`.
local function upright(position, up)
	up = up.Unit
	return CFrame.fromMatrix(position, up:Cross(math.abs(up.Y) > 0.99 and Vector3.zAxis or UP).Unit, up)
end

---------------------------------------------------------------- one-shot effects
local SLASH_TIMES = { 0.09, 0.18, 0.44, 0.62, 0.82, 1 } -- when each drawing ends

function Energy.slash(cframe, palette, options)
	local o = options or {}
	local time, hold = o.time or 0.4, o.hold or 0
	local scale = (o.radius or 6) / 10
	local side = o.side == -1 and -1 or 1
	local base = side == 1 and cframe or cframe * CFrame.Angles(0, 0, math.pi)
	start(palette, { "slash" }, function(effect)
		return function(age)
			local moved = o.velocity and o.velocity * age or Vector3.zero
			local opened = time * SLASH_TIMES[2]
			-- the open drawing stays longer when the slash is held
			local drawn = age < opened + hold and math.min(age, opened) or age - hold
			local t = drawn / time
			local page = 1
			while page < 6 and t >= SLASH_TIMES[page] do
				page += 1
			end
			if hold > 0 and age >= opened and age < opened + hold then
				page = 3
			end
			local drift = easeOut(age / (time + hold))
			place(flip(effect, "slash" .. page), (base + moved) * CFrame.Angles(0, rad(12 - 26 * drift), 0), scale * (0.93 + 0.1 * drift))
			return t < 1
		end
	end)
end

function Energy.glint(position, palette, options)
	local o = options or {}
	local size, time, roll = (o.size or 2) / 10, o.time or 0.3, random:NextNumber(-0.3, 0.3)
	start(palette, { "glint" }, function(effect)
		local piece = effect:take("glint", true)
		return function(age)
			local t = age / time
			local grow = t < 0.3 and overshoot(t / 0.3) or (1 - (t - 0.3) / 0.7) ^ 0.7
			place(piece, facing(position, roll + t * 0.6), size * 2 * math.max(grow, 0.01))
			return t < 1
		end
	end)
end

function Energy.ring(position, palette, options)
	local o = options or {}
	local radius, time = (o.radius or 12) / 10, o.time or 0.45
	local base = upright(position, o.normal or UP) * CFrame.Angles(0, random:NextNumber(0, TAU), 0)
	start(palette, { "ring" }, function(effect)
		return function(age)
			local t = age / time
			local grow = 0.22 + 0.78 * easeOut(t)
			local piece = flip(effect, t < 0.34 and "ring1" or t < 0.66 and "ring2" or "ring3")
			place(piece, base * CFrame.Angles(0, -t * 0.7, 0), v3(grow * radius, radius, grow * radius))
			return t < 1
		end
	end)
end

local BURST_TIMES = { 0.16, 0.5, 0.74, 1 }

function Energy.impact(position, palette, options)
	local o = options or {}
	local size = o.size or 5
	local time = 0.3
	if o.ring ~= false then
		Energy.ring(position, palette, { radius = size * 1.35, time = 0.36, normal = o.normal })
	end
	for i = 1, o.glints or 3 do
		task.delay(0.05 + i * 0.05, Energy.glint, position + random:NextUnitVector() * size * random:NextNumber(0.5, 0.95), palette, { size = size * random:NextNumber(0.35, 0.7) })
	end
	start(palette, { "impact" }, function(effect)
		local roll = random:NextNumber(0, TAU)
		local streaks = {}
		for i = 1, o.streaks or 7 do
			local out = random:NextUnitVector()
			streaks[i] = { piece = effect:take("streak", true), frame = upright(position, (out + (o.normal or Vector3.zero) * 0.7).Unit), reach = size * random:NextNumber(1.1, 1.8) }
		end
		return function(age)
			local t = age / time
			local page = 1
			while page < 4 and t >= BURST_TIMES[page] do
				page += 1
			end
			local eye = workspace.CurrentCamera.CFrame.Position
			local front = position + (eye - position).Unit * math.min(size * 0.3, (eye - position).Magnitude * 0.3)
			place(flip(effect, "burst" .. page), facing(front, roll), size / 10 * (0.82 + 0.3 * easeOut(t)))
			for _, streak in ipairs(streaks) do
				local far = easeOut(t) * streak.reach
				local length = size * 0.95 * sin(math.pi * clamp(t * 0.85 + 0.1, 0, 1))
				place(streak.piece, streak.frame * CFrame.new(0, far, 0), v3(size * 0.09, length / 10, size * 0.09))
			end
			return t < 1
		end
	end)
end

function Energy.slabs(ground, palette, options)
	local o = options or {}
	local radius, count, time, big = o.radius or 8, o.count or 9, o.time or 1.6, o.size or 1
	start(palette, { "slabs" }, function(effect)
		local list = {}
		for i = 1, count do
			local angle = (i + random:NextNumber(-0.25, 0.25)) / count * TAU
			local size = big * random:NextNumber(0.7, 1.25)
			list[i] = {
				piece = effect:take(i % 2 == 0 and "slab1" or "slab2", true), size = size, delay = random:NextNumber(0, 0.08), lift = random:NextNumber(0.5, 1.5) * size,
				base = CFrame.new(ground) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -radius * random:NextNumber(0.85, 1.1)), tilt = rad(random:NextNumber(24, 48)), roll = random:NextNumber(-0.25, 0.25),
			}
		end
		return function(age)
			for _, slab in ipairs(list) do
				local up = overshoot((age - slab.delay) / 0.2)
				local sink = clamp((age - time + 0.4) / 0.4, 0, 1) ^ 2
				local height = -1.2 * slab.size + (slab.lift + 1.2 * slab.size) * up - sink * 3 * slab.size
				place(slab.piece, slab.base * CFrame.new(0, height, 0) * CFrame.Angles(slab.tilt * up, 0, slab.roll), slab.size)
			end
			return age < time
		end
	end)
end

function Energy.cracks(ground, palette, options)
	local o = options or {}
	local radius, time = o.radius or 12, o.time or 2.4
	if (o.slabs or 9) > 0 then
		Energy.slabs(ground, palette, { radius = radius * 0.62, count = o.slabs, time = time * 0.8, size = clamp(radius / 11, 0.6, 2.2) })
	end
	if (o.rocks or 5) > 0 then
		Energy.rocks(ground, palette, { radius = radius * 0.6, height = radius * 0.4, count = o.rocks or 5, time = time, drop = 0, size = clamp(radius / 14, 0.5, 1.8) })
	end
	start(palette, { "cracks" }, function(effect)
		local crust, heat = {}, {}
		for stage = 1, 3 do
			crust[stage], heat[stage] = effect:take("crust" .. stage), effect:take("heat" .. stage)
		end
		local base = CFrame.new(ground) * CFrame.Angles(0, random:NextNumber(0, TAU), 0)
		return function(age)
			for stage = 1, 3 do
				local t = (age - (stage - 1) * 0.06) / 0.08
				if t > 0 then
					local reach = radius / 10 * (0.7 + 0.3 * easeOut(t))
					local scale = v3(reach, 1, reach)
					-- cools from the tips to the middle: the hot layers sink below the dark one
					local cold = clamp((age - time * (0.68 - stage * 0.1)) / (time * 0.22), 0, 1)
					place(crust[stage], base * CFrame.new(0, 0.06, 0), scale)
					place(heat[stage], base * CFrame.new(0, 0.06 - cold * 0.6, 0), scale)
					local fade = clamp((age - time * 0.8) / (time * 0.2), 0, 1)
					if fade > 0 and crust[stage] and not crust[stage].hidden then
						crust[stage].part.Transparency = fade
					end
				end
			end
			return age < time
		end
	end)
end

function Energy.pillar(ground, palette, options)
	local o = options or {}
	local radius, height, time = o.radius or 4, o.height or 70, o.time or 1.1
	start(palette, { "pillar" }, function(effect)
		local column, core, bolt = effect:take("column"), effect:take("core"), effect:take("bolt")
		local skirt = {}
		for i = 1, 11 do
			skirt[i] = { piece = effect:take(i % 2 == 0 and "flame1" or "flame2", true), angle = i / 11 * TAU, size = random:NextNumber(0.65, 1.25), spin = random:NextNumber(0, TAU) }
		end
		return function(age)
			local wide = age < 0.16 and 0.12 + overshoot(age / 0.16) * 0.88 or 1 + 0.05 * sin(age * 47)
			wide *= clamp((time - age) / 0.28, 0, 1) ^ 0.8
			local r = radius * wide
			local base = CFrame.new(ground)
			local tall = height / 10 * clamp(age / 0.08, 0.05, 1) -- shoots up
			place(column, base * CFrame.Angles(0, age * 5, 0), v3(r, tall, r))
			place(core, base * CFrame.Angles(0, -age * 7, 0), v3(r, tall, r))
			local eye = workspace.CurrentCamera.CFrame.Position
			local flat = v3(eye.X - ground.X, 0, eye.Z - ground.Z)
			if flat.Magnitude > radius * 1.5 then
				local beat = math.floor(age / 0.07)
				local front = CFrame.lookAt(ground + flat.Unit * r * 0.62, ground + flat) * CFrame.Angles(0, beat % 2 * math.pi, 0)
				place(bolt, front * CFrame.new(0, -beat % 3 * height * 0.06, 0), v3(r * 0.36, tall * 1.1, r * 0.16))
			end
			for _, flame in ipairs(skirt) do
				local grow = swell(age, time, 0.12, 0.3) * flame.size
				local beat = 0.85 + 0.25 * sin(age * 16 + flame.spin * 5)
				place(flame.piece, CFrame.new(ground) * CFrame.Angles(0, flame.angle + age * 1.5, 0) * CFrame.new(0, -0.2, -radius * 1.05) * CFrame.Angles(rad(-26), flame.spin + age * 6, 0), v3(radius * 0.2 * grow, radius * 0.24 * grow * beat, radius * 0.2 * grow))
			end
			return age < time
		end
	end)
end

-- Lightning between two points; jumps between two drawings and turns while it lives.
local function lightning(from, to, palette, group, kind, width, time)
	if (to - from).Magnitude < 0.05 then
		return
	end
	start(palette, { group }, function(effect)
		local length, base = (to - from).Magnitude, upright(from, to - from)
		local beat, turn = -1, 0
		return function(age)
			local now = math.floor(age / 0.05)
			if now ~= beat then
				beat, turn = now, random:NextNumber(0, TAU)
			end
			local t = age / time
			local thick = width * (t < 0.6 and 1 or 1 - (t - 0.6) / 0.4 * 0.7) * (0.4 + length * 0.05)
			place(flip(effect, kind .. beat % 2 + 1), base * CFrame.Angles(0, turn, 0), v3(thick, length / 10, thick))
			return t < 1
		end
	end)
end

function Energy.thorns(from, to, palette, options)
	local o = options or {}
	lightning(from, to, palette, "thorns", "thorn", o.width or 1, o.time or 0.35)
end

function Energy.arc(from, to, palette, options)
	local o = options or {}
	lightning(from, to, palette, "arcs", "arc", o.width or 1, o.time or 0.25)
end

---------------------------------------------------------------- lasting effects
local Handle = {}
Handle.__index = Handle

function Handle:follow(target)
	self.target = target
end

function Handle:strength(amount)
	self.goal = clamp(amount, 0, 1)
end

function Handle:stop()
	self.goal, self.stopped = 0, true
end

-- Position of the target, or nil when it is gone.
local function locate(target)
	if typeof(target) == "Vector3" then
		return target
	elseif typeof(target) == "CFrame" then
		return target.Position
	end
	return target.Parent and target.Position or nil
end

-- `body(effect)` returns draw(floor position, level 0..1, age, dt).
local function lasting(target, palette, groups, o, body)
	local handle = setmetatable({ target = target, goal = 1, level = 0 }, Handle)
	local drop = o.drop or typeof(target) == "Instance" and 2.8 or 0
	start(palette, groups, function(effect)
		local draw = body(effect)
		local last = Vector3.zero
		return function(age, dt)
			local position = locate(handle.target)
			if not position or (o.time and age > o.time) then
				handle:stop()
			end
			last = position or last
			handle.level += clamp(handle.goal - handle.level, -dt * 4, dt * 5)
			draw(last - UP * drop, handle.level, age, dt)
			return not handle.stopped or handle.level > 0.01
		end
	end, true)
	return handle
end

local FLAMES = {
	foot = { radius = 0.45, height = 2, count = 5, rate = 1.9 },
	body = { radius = 2.2, height = 7.6, count = 14, rate = 1.15 },
	evolution = { radius = 3.6, height = 20, count = 22, rate = 0.85 },
}

function Energy.flames(target, palette, options)
	local o = options or {}
	local style = FLAMES[o.style or "body"]
	local radius, height, count = o.radius or style.radius, o.height or style.height, o.count or style.count
	local low = clamp(2 / height, 0.05, 0.25) -- share of the height left in front of the hero
	return lasting(target, palette, { "flames" }, o, function(effect)
		local tongues, embers = {}, {}
		for i = 1, count do
			tongues[i] = { piece = effect:take(i % 2 == 0 and "flame1" or "flame2", i > 4), phase = i * 0.618 % 1, angle = i / count * TAU, size = 0.75 + (i * 0.377 % 1) * 0.5, turn = i * 2.4 }
		end
		for i = 1, math.floor(count / 3) do
			embers[i] = { piece = effect:take("ember", true), phase = i * 0.618 % 1, angle = i * 2.4 }
		end
		return function(floor, level, age)
			local eye = workspace.CurrentCamera.CFrame.Position - floor
			local view = v3(eye.X, 0, eye.Z + 0.01).Unit
			for _, tongue in ipairs(tongues) do
				local life = (tongue.phase + age * style.rate) % 1
				local angle = tongue.angle + age * 0.5
				local out = v3(sin(angle), 0, cos(angle))
				-- low in front of the hero, tall behind and at the sides
				local tall = 1.05 - (1.05 - low) * clamp(out:Dot(view) * 1.4 + 0.3, 0, 1)
				local wide = sin(math.pi * life ^ 0.6) ^ 0.6 * level * tongue.size
				local long = (0.55 + 0.55 * easeOut(life * 1.4)) * tall * (0.35 + 0.65 * level) * tongue.size
				local base = floor + out * radius * (1 - 0.2 * life) + UP * height * (life ^ 2 * 0.3 * tall - 0.03)
				local lean = CFrame.fromAxisAngle(out:Cross(UP), rad(7 * life - 5))
				place(tongue.piece, CFrame.new(base) * lean * CFrame.Angles(0, tongue.turn + age * 2.2, 0), v3(height * 0.082 * wide * (0.55 + 0.45 * tall), height * 0.1 * long, height * 0.082 * wide * (0.55 + 0.45 * tall)))
			end
			for _, ember in ipairs(embers) do
				local life = (ember.phase + age * style.rate * 0.8) % 1
				local angle = ember.angle + age
				local wide = sin(math.pi * life) ^ 0.7 * level * height * 0.05
				place(ember.piece, CFrame.new(floor + v3(sin(angle), 0, cos(angle)) * radius * (1.15 - 0.5 * life) + UP * height * (0.45 + 0.75 * life)) * CFrame.Angles(0, angle * 3, sin(age * 5 + ember.angle) * 0.3), v3(wide, wide * 1.1, wide))
			end
		end
	end)
end

function Energy.rocks(target, palette, options)
	local o = options or {}
	local radius, height, big = o.radius or 6, o.height or 5, o.size or 1
	return lasting(target, palette, { "rocks" }, o, function(effect)
		local list = {}
		for i = 1, o.count or 6 do
			list[i] = {
				piece = effect:take(i % 2 == 0 and "rock1" or "rock2", true), angle = i / (o.count or 6) * TAU + random:NextNumber(-0.4, 0.4), far = radius * random:NextNumber(0.6, 1.1),
				high = height * random:NextNumber(0.35, 1), size = big * random:NextNumber(0.35, 1), delay = random:NextNumber(0, 0.25), spin = random:NextNumber(-0.7, 0.7),
			}
		end
		return function(floor, level, age)
			for _, rock in ipairs(list) do
				local up = easeOut((age - rock.delay) / 0.7)
				local angle = rock.angle + age * 0.25
				local bob = sin(age * 1.8 + rock.angle * 3) * 0.25
				place(rock.piece, CFrame.new(floor + v3(sin(angle) * rock.far, rock.high * up * (0.3 + 0.7 * level) + bob, cos(angle) * rock.far)) * CFrame.Angles(rock.spin * 0.6 + age * rock.spin * 0.5, age * rock.spin, rock.spin * 0.5), rock.size * math.max(level, 0.01) * math.min(1, up * 2 + 0.01))
			end
		end
	end)
end

function Energy.wisps(target, palette, options)
	local o = options or {}
	local radius, height, count = o.radius or 2.4, o.height or 6, o.count or 5
	return lasting(target, palette, { "wisps" }, o, function(effect)
		local list = {}
		for i = 1, count do
			list[i] = { piece = effect:take(i % 2 == 0 and "wisp1" or "wisp2", true), phase = i * 0.618 % 1, angle = i / count * TAU, curl = i % 2 == 0 }
		end
		return function(floor, level, age)
			for _, wisp in ipairs(list) do
				local life = (wisp.phase + age * 0.7) % 1
				local thin = sin(math.pi * life) * level
				local turn = CFrame.Angles(0, wisp.angle + age * 2.6, 0)
				if wisp.curl then -- winds around the body
					place(wisp.piece, CFrame.new(floor + UP * height * life * 0.55) * turn, v3(radius / 2.4 * (0.8 + life * 0.4), height / 16 * thin + 0.01, radius / 2.4 * (0.8 + life * 0.4)))
				else -- rises beside it
					place(wisp.piece, CFrame.new(floor + UP * height * life * 0.4) * turn * CFrame.new(0, 0, -radius) * CFrame.Angles(0, age * 2, 0), v3(height * 0.08 * thin + 0.01, height * 0.08 * thin + 0.01, height * 0.08 * thin + 0.01))
				end
			end
		end
	end)
end

function Energy.ribbon(target, palette, options)
	local o = options or {}
	local radius, count, tilt = (o.radius or 4) / 10, o.count or 2, rad(o.tilt or 22)
	return lasting(target, palette, { "ribbon" }, o, function(effect)
		local list = {}
		for i = 1, count do
			list[i] = effect:take("ribbon")
		end
		return function(floor, level, age)
			for i, piece in ipairs(list) do
				local way = i / count * TAU
				local grow = radius * (0.5 + 0.5 * level) * (1 - (i - 1) * 0.16)
				-- with a real level of 0 the band is as thin as a thread
				place(piece, CFrame.new(floor + UP * (2.8 + (i - 1) * 0.7)) * CFrame.Angles(0, way, 0) * CFrame.Angles(tilt, 0, 0) * CFrame.Angles(0, way - age * 5 * (o.speed or 1), 0), v3(grow, grow * math.max(level, 0.01), grow))
			end
		end
	end)
end

function Energy.arcs(target, palette, options)
	local o = options or {}
	local radius, height, count = o.radius or 2, o.height or 5, o.count or 3
	local kind = o.black and "thorn" or "arc"
	return lasting(target, palette, { o.black and "thorns" or "arcs" }, o, function(effect)
		local list = {}
		for i = 1, count do
			list[i] = { next = i * 0.05 }
			for drawing = 1, 2 do
				list[i][drawing] = effect:take(kind .. drawing, true)
			end
		end
		local function spot(angle)
			return v3(sin(angle) * radius, random:NextNumber(0.1, 1) * height, cos(angle) * radius)
		end
		return function(floor, level, age)
			for _, arc in ipairs(list) do
				if age >= arc.next then -- jump somewhere else
					local angle = random:NextNumber(0, TAU)
					arc.next = age + random:NextNumber(0.07, 0.16)
					arc.from, arc.to = spot(angle), spot(angle + random:NextNumber(0.6, 1.5))
					arc.drawing = arc.drawing == 1 and 2 or 1
					arc.turn = random:NextNumber(0, TAU)
				end
				if arc.from then
					local length = (arc.to - arc.from).Magnitude
					local thick = level * ((o.black and 0.6 or 0.25) + length * 0.05)
					place(arc[arc.drawing], upright(floor + arc.from, arc.to - arc.from) * CFrame.Angles(0, arc.turn, 0), v3(thick, length / 10, thick) + v3(0.01, 0.01, 0.01))
					place(arc[3 - arc.drawing], CFrame.new(floor), 0.001)
				end
			end
		end
	end)
end

---------------------------------------------------------------- projectiles
function Handle:place(cframe)
	self.target = cframe
end

function Handle:fly(from, to, seconds, done, lift)
	local control = from:Lerp(to, 0.5) + UP * (lift or 0)
	Kit.animate(seconds, function(alpha)
		local a, b = from:Lerp(control, alpha), control:Lerp(to, alpha)
		if (b - a).Magnitude > 0.01 then
			self:place(CFrame.lookAt(a:Lerp(b, alpha), a:Lerp(b, alpha) + (b - a)))
		end
	end, function()
		self:stop()
		if done then
			done()
		end
	end)
end

local PROJECTILE = {}

function PROJECTILE.orb(effect)
	local core, one, two = effect:take("orb"), effect:take("halo"), effect:take("halo", true)
	return function(at, size, age)
		local pulse = size * (1 + 0.05 * sin(age * 22))
		place(core, at * CFrame.Angles(age * 3, age * 5, 0.4), pulse)
		place(one, at * CFrame.Angles(0.5, 0, 0.5) * CFrame.Angles(0, age * 7, 0), size)
		place(two, at * CFrame.Angles(-0.9, 0, -0.7) * CFrame.Angles(0, -age * 9, 0), size * 0.84)
	end
end

function PROJECTILE.arrow(effect)
	local body = effect:take("arrow")
	return function(at, size, age)
		place(body, at * CFrame.Angles(0, 0, age * 14), v3(size, size, size * (1 + 0.08 * sin(age * 40))))
	end
end

function PROJECTILE.comet(effect)
	local body, wake = effect:take("comet"), effect:take("comet", true)
	return function(at, size, age)
		place(body, at * CFrame.Angles(0, 0, age * 9), v3(size, size, size * (1 + 0.12 * sin(age * 31))))
		place(wake, at * CFrame.new(0, 0, size * 0.5) * CFrame.Angles(0, 0, -age * 6), v3(size * 0.8, size * 0.8, size * (1.25 + 0.15 * sin(age * 23))))
	end
end

function Energy.projectile(kind, palette, options)
	local size = options and options.size or 1
	local handle = setmetatable({ goal = 1, level = 0 }, Handle)
	start(palette, { kind }, function(effect)
		local draw = PROJECTILE[kind](effect)
		return function(age, dt)
			handle.level += clamp(handle.goal - handle.level, -dt * 9, dt * 9)
			if handle.target then
				draw(handle.target, size * math.max(handle.level, 0.01), age)
			end
			return not handle.stopped or handle.level > 0.01
		end
	end, true)
	return handle
end

return Energy
