--!optimize 2
-- Shared brushes and colours of the city art (Quarry has the raw ones: face, line, block,
-- crystal, crack, disc, sheet, boulder; they take the tones below).
--
-- Colours: Trowel.Stone, Slate, Plaster, Wood, Gold, Iron, Coat, Leaf.<Jade|Blossom|Lilac|Gold>
--   are sets of tones { light, top, mid, dark, black } picked by the way a face looks.
--   Trowel.Coats.<Cobalt|Crimson|Teal|Plum|Amber> = colours for o.coat of set:add; draw what
--   takes them (roofs, cloth) in s.coat with the greys of Trowel.Coat.
--   Trowel.Window, Cyan, Violet = colours for o.glow.
-- `shape` is one layer (s.stone, s.coat, ...), `s` all of them. The front is +Z. `core` is any
-- point inside the solid: faces turn away from it.
--
--   facet(shape, points, core, tones)                 flat face, painted by the way it looks
--   beam(shape, a, b, w0, w1, tones, o)               tapered square bar; o = { up, sides = 4, flat = no cut
--                                                     corners, open = no caps, for ends inside something }
--   plate(shape, points2d, z0, z1, tones)             extruded XY outline, both faces
--   wall(s, o) -> at(side, x, y)                      storey with leaning walls; o = { y0, y1, w0, d0, w1, d1, x, z,
--                                                     tones, timber = tones or false, post = 0.8, braces }
--                                                     at("front"|"right"|"back"|"left", x, y) = frame on that wall, +Z outward
--   tower(shape, rings, o) -> at(degrees, y)          round tower through { { y, radius }, ... } from below to above;
--                                                     o = { sides = 10, tones, courses = true (stones), top, bottom, seed }
--   band(shape, y0, y1, r0, r1, o)                    ring around a tower, o = { sides, tones, lip = 0.4 }
--   roof(s, o) -> point(side, t, v, out)              curved roof of layered tiles with upturned eaves; o = { y, height,
--                                                     w, d, ridge = length, along = "z"|"x" | r, sides = 8 (round),
--                                                     x, z, over = 1.2, lift = 1, curve = 1.6, rows = 6, tile = 1.5,
--                                                     open = { front = true, back = true } (gables: see gable), gold = true, seed }
--   gable(s, o, point, side, tones, clear)            closes an open side of that roof with timber and trims it; no
--                                                     posts within `clear` studs of the middle (room for a window)
--   bricks(shape, frame, count, seed, tones)          patch of bare stones on a wall frame
--   window(s, frame, w, h, o)                         arched and lit, frame = middle of its sill; o = { frame = tones, bars, round, sill }
--   door(s, frame, w, h, o)                           arched planks and hinges, frame = middle of the threshold
--   arch(shape, frame, w, h, o)                       stone arch one can walk through; o = { thick = 1.2, depth = 2, tones, key = tones }
--   finial(shape, frame, height, tones)               gold point for roofs
--   cloth(shape, frame, w, h, o)                      banner hanging from the frame with hard folds; o = { folds = 3, tones,
--                                                     tail = "point"|"fork"|"flat", trim = shape for a gold hem, depth }
--   lamp(s, frame, size, o)                           crystal in a gold cage standing on the frame; o = { hang = length of its chain }
--   foliage(shape, clumps, tones, o)                  leaves; clumps = { { x, y, z, radius }, ... }, o = { seed, sides = 8, flat = 0.8, spikes = 10 }
--   grass(shape, at, size, tones, dice)               one tuft
--   slab(shape, corners, tone, gap, bevel, depth)     four-cornered flagstone lying at the height of its corners
--   arcslab(shape, r0, r1, a0, a1, y, tone, o)        the same between two radii and two degrees around the origin
--   curve(points, step) -> { { at, along }, ... }     even samples of a smooth curve through Vector3 points
--   blob(shape, at, rx, rz, color, seed, n)           flat painted patch on the ground

local Quarry = require(script.Parent.Parent:WaitForChild("Quarry"))
local MeshKit = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("MeshKit"))

local Trowel = {}

local v3, v2, rgb = Vector3.new, Vector2.new, Color3.fromRGB
local sin, cos, rad = math.sin, math.cos, math.rad
local face, line, shade, grey = Quarry.face, Quarry.line, Quarry.shade, Quarry.grey
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local TAU = math.pi * 2

---------------------------------------------------------------- colours
local function tones(light, top, mid, dark, black)
	return { light = light, top = top, mid = mid, dark = dark, black = black, gold = rgb(232, 176, 80) }
end
Trowel.tones = tones
Trowel.Stone = tones(rgb(252, 241, 222), rgb(224, 208, 194), rgb(200, 184, 188), rgb(146, 136, 174), rgb(92, 86, 132))
Trowel.Slate = tones(rgb(190, 190, 226), rgb(140, 142, 188), rgb(118, 118, 168), rgb(84, 82, 134), rgb(54, 50, 96))
Trowel.Plaster = tones(rgb(255, 248, 230), rgb(250, 236, 212), rgb(244, 224, 202), rgb(196, 176, 194), rgb(128, 114, 162))
Trowel.Wood = tones(rgb(206, 144, 100), rgb(156, 102, 78), rgb(128, 80, 70), rgb(86, 54, 66), rgb(50, 32, 52))
Trowel.Gold = tones(rgb(255, 232, 150), rgb(236, 184, 88), rgb(212, 148, 62), rgb(146, 90, 58), rgb(92, 52, 52))
Trowel.Iron = tones(rgb(128, 124, 160), rgb(78, 74, 108), rgb(58, 54, 86), rgb(38, 34, 62), rgb(24, 21, 42))
-- shadows of the coloured layer lean to blue, its lit side to warm white
Trowel.Coat = tones(Color3.new(1, 1, 0.94), Color3.new(0.9, 0.88, 0.86), Color3.new(0.7, 0.69, 0.74), Color3.new(0.44, 0.44, 0.58), Color3.new(0.26, 0.26, 0.4))
Trowel.Leaf = {
	Jade = tones(rgb(206, 232, 138), rgb(134, 196, 116), rgb(84, 156, 112), rgb(48, 108, 106), rgb(32, 72, 88)),
	Blossom = tones(rgb(255, 226, 232), rgb(250, 176, 200), rgb(228, 128, 172), rgb(168, 84, 150), rgb(108, 56, 122)),
	Lilac = tones(rgb(240, 222, 255), rgb(196, 162, 240), rgb(154, 118, 214), rgb(104, 76, 168), rgb(66, 50, 122)),
	Gold = tones(rgb(255, 238, 160), rgb(246, 196, 98), rgb(222, 146, 74), rgb(162, 92, 78), rgb(104, 58, 72)),
}
Trowel.Coats = { Cobalt = rgb(66, 108, 206), Crimson = rgb(206, 62, 78), Teal = rgb(42, 160, 164), Plum = rgb(132, 86, 190), Amber = rgb(232, 142, 62) }
Trowel.Window, Trowel.Cyan, Trowel.Violet = rgb(255, 186, 92), rgb(64, 232, 236), rgb(176, 112, 255)

local STONE, PLASTER, WOOD, GOLD, COAT = Trowel.Stone, Trowel.Plaster, Trowel.Wood, Trowel.Gold, Trowel.Coat

local function dim(color, amount)
	return color:Lerp(BLACK, amount)
end

---------------------------------------------------------------- solids
function Trowel.facet(shape, list, core, tone)
	face(shape, list, shade(list[1], list[2], list[3], core, tone or STONE), core)
end
local facet = Trowel.facet

function Trowel.beam(shape, a, b, w0, w1, tone, o)
	o, tone = o or {}, tone or WOOD
	local along = (b - a).Unit
	local up = o.up or (math.abs(along.Y) > 0.9 and Vector3.zAxis or Vector3.yAxis)
	local side = along:Cross(up).Unit
	up = side:Cross(along).Unit
	local sides, rows = o.sides or 4, {}
	for r, at in ipairs({ a, b }) do
		local reach = (r == 1 and w0 or w1) / 2
		rows[r] = {}
		for i = 0, sides - 1 do
			local angle = (i + 0.5) / sides * TAU
			local x, y = cos(angle), sin(angle)
			local far = reach / cos(math.pi / sides)
			if o.flat or sides ~= 4 then
				table.insert(rows[r], at + (side * x + up * y) * far)
			else -- each corner is cut into two points
				local cut = 0.2 * math.sqrt(2)
				local sx, sy = math.sign(x) * reach, math.sign(y) * reach
				local first = i % 2 == 0
				table.insert(rows[r], at + side * (first and sx or sx * (1 - cut)) + up * (first and sy * (1 - cut) or sy))
				table.insert(rows[r], at + side * (first and sx * (1 - cut) or sx) + up * (first and sy or sy * (1 - cut)))
			end
		end
	end
	local core, n = (a + b) / 2, #rows[1]
	for i = 1, n do
		local j = i % n + 1
		local list = { rows[1][i], rows[1][j], rows[2][j], rows[2][i] }
		local color = shade(list[1], list[2], list[3], core, tone)
		if n == 8 and i % 2 == 1 then -- the cut corners catch the light
			color = (color == tone.top or color == tone.mid) and tone.light or tone.mid
		end
		face(shape, list, color, core)
	end
	if not o.open then
		facet(shape, rows[1], core, tone)
		if w1 > 0.02 then
			facet(shape, rows[2], core, tone)
		end
	end
end
local beam = Trowel.beam

function Trowel.plate(shape, outline, z0, z1, tone)
	tone = tone or STONE
	local first = #shape.faces + 1
	shape:at(CFrame.new(0, 0, (z0 + z1) / 2), function()
		shape:plate(outline, { thick = math.abs(z1 - z0), bevel = math.min(0.12, math.abs(z1 - z0) * 0.3), face = tone.mid, edge = tone.light })
	end)
	local core = Vector3.zero
	for _, p in ipairs(outline) do
		core += v3(p.X, p.Y, 0) / #outline
	end
	-- the narrow walls get their own shadow
	for i = first, #shape.faces do
		local f = shape.faces[i]
		local a, b, c = shape.points[f[1]], shape.points[f[2]], shape.points[f[3]]
		local normal = (b - a):Cross(c - a)
		if normal.Magnitude > 1e-6 and math.abs(normal.Unit.Z) < 0.3 then
			f.colors = shade(a, b, c, a - normal, tone)
		elseif normal.Z < 0 then
			f.colors = tone.dark
		end
	end
end

---------------------------------------------------------------- walls
local TURN = { front = 0, right = math.pi / 2, back = math.pi, left = -math.pi / 2 }

function Trowel.wall(s, o)
	local shape, tone, timber = s.stone, o.tones or PLASTER, o.timber == nil and WOOD or o.timber
	local x, z = o.x or 0, o.z or 0
	local core = v3(x, (o.y0 + o.y1) / 2, z)
	local function corner(sx, sz, top, grow)
		local w, d = top and o.w1 or o.w0, top and o.d1 or o.d0
		return v3(x + sx * (w / 2 + (grow or 0)), top and o.y1 or o.y0, z + sz * (d / 2 + (grow or 0)))
	end
	for _, c in ipairs({ { -1, 1, 1, 1 }, { 1, 1, 1, -1 }, { 1, -1, -1, -1 }, { -1, -1, -1, 1 } }) do
		local a, b, d, e = corner(c[1], c[2]), corner(c[3], c[4]), corner(c[3], c[4], true), corner(c[1], c[2], true)
		-- the upper part lies in the shadow of what is above it
		local rise = o.shadow or 0.82
		local f, g = a:Lerp(e, rise), b:Lerp(d, rise)
		local color = shade(a, b, d, core, tone)
		face(shape, { a, b, g, f }, color, core)
		face(shape, { f, g, d, e }, color:Lerp(tone.dark, 0.55), core)
	end
	local function at(side, across, y)
		local t = (y - o.y0) / (o.y1 - o.y0)
		local broad = side == "front" or side == "back"
		local d0, d1 = broad and o.d0 or o.w0, broad and o.d1 or o.w1
		local lean = math.atan2((d1 - d0) / 2, o.y1 - o.y0)
		return CFrame.new(x, 0, z) * CFrame.Angles(0, TURN[side], 0) * CFrame.new(across, y, (d0 + (d1 - d0) * t) / 2) * CFrame.Angles(lean, 0, 0)
	end
	if timber then
		local post = o.post or 0.8
		for _, c in ipairs({ { -1, 1 }, { 1, 1 }, { 1, -1 }, { -1, -1 } }) do
			beam(shape, corner(c[1], c[2]), corner(c[1], c[2], true), post, post * 0.86, timber, { open = true })
		end
		for _, c in ipairs({ { -1, 1, 1, 1 }, { 1, 1, 1, -1 }, { 1, -1, -1, -1 }, { -1, -1, -1, 1 } }) do
			beam(shape, corner(c[1], c[2], true, 0.1), corner(c[3], c[4], true, 0.1), post * 0.8, post * 0.8, timber, { open = true })
		end
		if o.braces then
			for _, side in ipairs({ "front", "right", "left" }) do
				local broad = side == "front"
				local half = (broad and o.w0 or o.d0) / 2 - post * 0.3
				for _, way in ipairs({ -1, 1 }) do
					local low = at(side, way * half * 0.98, o.y0 + (o.y1 - o.y0) * 0.45) * v3(0, 0, 0.06)
					local high = at(side, way * half * 0.55, o.y1 - 0.2) * v3(0, 0, 0.06)
					beam(shape, low, high, post * 0.5, post * 0.5, timber, { flat = true, open = true })
				end
			end
		end
	end
	return at
end

-- Points of a level ring; one side of it faces +Z.
local function ring(sides, radius, y, x, z)
	local list = {}
	for i = 0, sides - 1 do
		local angle = (i + 0.5) / sides * TAU
		list[i + 1] = v3((x or 0) + sin(angle) * radius, y, (z or 0) + cos(angle) * radius)
	end
	return list
end
Trowel.ring = ring

function Trowel.tower(shape, rings, o)
	o = o or {}
	local sides, tone, dice = o.sides or 10, o.tones or STONE, Random.new(o.seed or 3)
	local rows = {}
	for r, row in ipairs(rings) do
		rows[r] = ring(sides, row[2], row[1], o.x, o.z)
	end
	for r = 1, #rows - 1 do
		local core = v3(o.x or 0, (rings[r][1] + rings[r + 1][1]) / 2, o.z or 0)
		for i = 1, sides do
			local j = i % sides + 1
			local a, b, c, d = rows[r][i], rows[r][j], rows[r + 1][j], rows[r + 1][i]
			facet(shape, { a, b, c, d }, core, tone)
			if o.courses then -- a few stones stand out of the wall
				local rise = rings[r + 1][1] - rings[r][1]
				for _ = 1, math.floor(rise / 5 + dice:NextNumber()) do
					local u, v = dice:NextNumber(0.05, 0.5), dice:NextNumber(0.06, 0.9)
					local wide, tall = dice:NextNumber(0.28, 0.45), math.min(1.1 / rise, 0.4)
					local function on(p, q)
						return a:Lerp(b, p):Lerp(d:Lerp(c, p), q)
					end
					local list = { on(u, v), on(u + wide, v), on(u + wide, v + tall), on(u, v + tall) }
					local out = (list[2] - list[1]):Cross(list[3] - list[1]).Unit
					if out:Dot(list[1] - core) < 0 then
						out = -out
					end
					local raised = {}
					for k, p in ipairs(list) do
						raised[k] = p + out * 0.12
					end
					local color = shade(a, b, c, core, tone)
					face(shape, raised, color:Lerp(dice:NextNumber() < 0.5 and tone.light or tone.dark, 0.3), core)
					face(shape, { list[4], list[3], raised[3], raised[4] }, tone.light, core - out * 9 - v3(0, 9, 0))
					face(shape, { list[1], list[2], raised[2], raised[1] }, tone.black, core - out * 9 + v3(0, 9, 0))
				end
			end
		end
	end
	local core = v3(o.x or 0, (rings[1][1] + rings[#rings][1]) / 2, o.z or 0)
	if o.top then
		facet(shape, rows[#rows], core, tone)
	end
	if o.bottom then
		facet(shape, rows[1], core, tone)
	end
	-- frame on the flat side nearest to `degrees` (0 = +Z, 90 = +X)
	return function(degrees, y)
		local r = 1
		while r < #rings - 1 and y > rings[r + 1][1] do
			r += 1
		end
		local t = (y - rings[r][1]) / (rings[r + 1][1] - rings[r][1])
		local radius = (rings[r][2] + (rings[r + 1][2] - rings[r][2]) * t) * cos(math.pi / sides)
		local lean = math.atan2((rings[r + 1][2] - rings[r][2]) * cos(math.pi / sides), rings[r + 1][1] - rings[r][1])
		local turn = math.floor(degrees / 360 * sides + 0.5) / sides * TAU
		return CFrame.new(o.x or 0, 0, o.z or 0) * CFrame.Angles(0, turn, 0) * CFrame.new(0, y, radius) * CFrame.Angles(lean, 0, 0)
	end
end

function Trowel.band(shape, y0, y1, r0, r1, o)
	o = o or {}
	local sides, tone, lip = o.sides or 10, o.tones or STONE, math.min(o.lip or 0.4, (y1 - y0) * 0.45)
	local core = v3(o.x or 0, (y0 + y1) / 2, o.z or 0)
	local a, b, c, d, e = ring(sides, r0 * 0.9, y0, o.x, o.z), ring(sides, r0, y0, o.x, o.z), ring(sides, r1, y1 - lip, o.x, o.z), ring(sides, r1 - lip, y1, o.x, o.z), ring(sides, math.min(r0, r1) * 0.7, y1, o.x, o.z)
	for i = 1, sides do
		local j = i % sides + 1
		face(shape, { a[i], a[j], b[j], b[i] }, tone.black, core)
		facet(shape, { b[i], b[j], c[j], c[i] }, core, tone)
		face(shape, { c[i], c[j], d[j], d[i] }, tone.light, core)
		face(shape, { d[i], d[j], e[j], e[i] }, tone.top, core)
	end
end

---------------------------------------------------------------- roofs
function Trowel.roof(s, o)
	local shape, dice = s.coat, Random.new(o.seed or 7)
	local x, z, over = o.x or 0, o.z or 0, o.over or 1.2
	local lift, bend, rows, height = o.lift or 1, o.curve or 1.6, o.rows or 6, o.height
	local eaves, tops, names = {}, {}, {}
	if o.r then
		eaves = ring(o.sides or 8, o.r + over, o.y, x, z)
		for i = 1, #eaves do
			tops[i], names[i] = v3(x, o.y, z), i
		end
	else
		local a, b, half = o.w / 2 + over, o.d / 2 + over, (o.ridge or 0) / 2
		local ridge = o.along == "x" and v3(half, 0, 0) or v3(0, 0, half)
		for i, c in ipairs({ { -1, 1, "front" }, { 1, 1, "right" }, { 1, -1, "back" }, { -1, -1, "left" } }) do
			eaves[i] = v3(x + c[1] * a, o.y, z + c[2] * b)
			tops[i] = v3(x, o.y, z) + ridge * (o.along == "x" and c[1] or c[2])
			names[c[3]] = i
			names[i] = c[3]
		end
	end
	local count, center = #eaves, v3(x, o.y, z)
	local core = center - v3(0, 4, 0)
	local function point(side, t, v, out)
		local i = type(side) == "string" and names[side] or side
		local j = i % count + 1
		local function on(p, q)
			local low, high = eaves[i]:Lerp(eaves[j], p), tops[i]:Lerp(tops[j], p)
			local corner = math.abs(2 * p - 1) ^ 3 * (1 - q) ^ 2
			local at = low:Lerp(high, q) + v3(0, height * q ^ bend, 0)
			local push = eaves[p < 0.5 and i or j] - center
			return at + v3(0, lift * corner, 0) + v3(push.X, 0, push.Z).Unit * lift * 0.45 * corner
		end
		local at = on(t, v)
		if out and out ~= 0 then
			local across, up = on(math.min(t + 0.02, 1), v) - on(math.max(t - 0.02, 0), v), on(t, math.min(v + 0.03, 1)) - on(t, math.max(v - 0.03, 0))
			local normal = across:Cross(up)
			normal = normal.Magnitude > 1e-6 and normal.Unit or Vector3.yAxis
			at += (normal.Y < 0 and -normal or normal) * out
		end
		return at
	end

	local thick = o.thick or 0.24
	for i = 1, count do
		if not (o.open and o.open[names[i]]) then
			local width = (eaves[i] - eaves[i % count + 1]).Magnitude
			for r = 1, rows do
				local v0, v1 = (r - 1) / rows, r / rows
				-- fewer tiles where the roof gets narrow
				local span = (point(i, 0, v0) - point(i, 1, v0)).Magnitude
				local columns = math.max(1, math.floor(math.max(span, width * 0.12) / (o.tile or 1.5) + 0.5))
				for c = 1, columns do
					local t0, t1 = (c - 1) / columns, c / columns
					local a, b = point(i, t0, v0, thick), point(i, t1, v0, thick)
					local d, e = point(i, t1, v1, 0.02), point(i, t0, v1, 0.02)
					local belly = point(i, (t0 + t1) / 2, math.max(v0 - 0.22 / rows, 0), thick) + (r == 1 and v3(0, -0.18, 0) or Vector3.zero)
					local own = shade(a, b, d, core, COAT)
					local tint = dice:NextNumber()
					own = tint < 0.16 and own:Lerp(COAT.light, 0.5) or tint < 0.4 and dim(own, 0.14) or own
					-- the flared foot catches the sky, the steep top does not
					local high = v0 + (c % 3) * 0.06
					own = high < 0.34 and own:Lerp(COAT.light, 0.34) or high > 0.72 and dim(own, 0.14) or own
					face(shape, { a, belly, b, d, e }, own, core)
					local low = v3(0, -thick * 1.7, 0)
					face(shape, { a, belly, b, b + low, a + low }, COAT.black, (d + e) / 2)
				end
			end
			-- board under the eaves and the dark ceiling behind it
			local steps = math.max(2, math.floor(width / 2.4 + 0.5))
			for c = 1, steps do
				local t0, t1 = (c - 1) / steps, c / steps
				local a, b = point(i, t0, 0) - v3(0, 0.12, 0), point(i, t1, 0) - v3(0, 0.12, 0)
				local drop = v3(0, -(o.board or 0.5), 0)
				local inside = v3(center.X, a.Y, center.Z)
				face(s.stone, { a, b, b + drop, a + drop }, o.gold == false and WOOD.mid or shade(a, b, b + drop, inside, GOLD), inside)
				local function under(p)
					return v3(center.X, o.y - 0.1, center.Z) + v3(p.X - center.X, 0, p.Z - center.Z) * (1 - over * 1.25 / math.max((eaves[i] - center).Magnitude, 1))
				end
				face(s.stone, { a + drop, b + drop, under(b), under(a) }, rgb(70, 56, 98), center + v3(0, 30, 0))
			end
		end
	end
	-- hips: rolls of light tiles that end in a raised horn
	local bar = o.hip or 0.62
	for i = 1, count do
		if not (o.open and (o.open[names[i]] or o.open[names[(i - 2) % count + 1]])) then
			local before
			for k = 0, 5 do
				local at = point(i, 0, k / 5, 0) + v3(0, 0.1, 0)
				if before then
					beam(shape, before, at, bar * (1 - (k - 1) * 0.09), bar * (1 - k * 0.09), COAT, { sides = 5, open = true })
				end
				before = at
			end
			local a, b = point(i, 0, 0), point(i, 0, 0.12)
			local out = v3(a.X - b.X, 0, a.Z - b.Z).Unit
			local knee = a + out * 0.5 + v3(0, 0.3, 0)
			beam(s.stone, a - out * 0.4 + v3(0, 0.05, 0), knee, bar * 1.15, bar * 0.9, GOLD, { sides = 5 })
			beam(s.stone, knee, knee + out * 0.35 + v3(0, 0.95, 0), bar * 0.9, 0.02, GOLD, { sides = 5 })
		end
	end
	if not o.r and (o.ridge or 0) > 0 then
		local along = o.along == "x" and Vector3.xAxis or Vector3.zAxis
		local top, half = center + v3(0, height + 0.15, 0), o.ridge / 2 + 0.3
		beam(shape, top - along * half, top + along * half, bar * 1.25, bar * 1.25, COAT, { sides = 6 })
	end
	return point
end

function Trowel.gable(s, o, point, side, tone, clear)
	tone = tone or PLASTER
	local count, a, b = 6, {}, {}
	local out = point(side, 0.5, 0) - v3(o.x or 0, o.y, o.z or 0)
	out = v3(out.X, 0, out.Z).Unit
	local back = -out * (o.over or 1.2) * 0.8
	for k = 0, count do
		a[k], b[k] = point(side, 0, k / count), point(side, 1, k / count)
	end
	local middle = v3(o.x or 0, o.y, o.z or 0)
	local core = middle + v3(0, o.height * 0.3, 0)
	-- the wall is no wider than the house, and reaches down to it
	local across = b[0] - a[0]
	local half = (across.X ^ 2 > across.Z ^ 2 and o.w or o.d) / 2 - 0.1
	across = v3(across.X, 0, across.Z).Unit
	local function inner(p)
		local x = (p - middle):Dot(across)
		return p + across * (math.clamp(x, -half, half) - x) + back
	end
	local foot = v3(0, o.y - 0.3 - a[0].Y, 0)
	face(s.stone, { inner(a[0]) + foot, inner(b[0]) + foot, inner(b[0]), inner(a[0]) }, tone.mid, core)
	local front = out * 0.16
	beam(s.stone, inner(a[0]) + foot + v3(0, 0.35, 0) + front, inner(b[0]) + foot + v3(0, 0.35, 0) + front, 0.95, 0.95, WOOD)
	for i = -3, 3 do
		local x = i / 3.6 * half
		if math.abs(x) >= (clear or 0) then
			local top = o.y
			for k = 0, count do -- where the curve of the roof passes over the post
				if math.abs((a[k] - middle):Dot(across)) >= math.abs(x) then
					top = a[k].Y
				end
			end
			local at = middle + out * ((a[0] + back - middle):Dot(out)) + across * x + front * 0.6
			beam(s.stone, at + v3(0, 0.3, 0), at + v3(0, top - o.y - 0.2, 0), 0.5, 0.5, WOOD, { flat = true, open = true })
		end
	end
	for k = 1, count do
		face(s.stone, { inner(a[k - 1]), inner(b[k - 1]), inner(b[k]), inner(a[k]) }, k > count - 3 and tone.dark or tone.mid, core)
		for _, row in ipairs({ a, b }) do
			-- curved board along the edge, gold outside and wood below
			local p, q = row[k - 1] + out * 0.1, row[k] + out * 0.1
			local down, rim = v3(0, -0.85, 0), v3(0, 0.55, 0)
			face(s.stone, { p + rim, q + rim, q + down * 0.35, p + down * 0.35 }, GOLD.top, core)
			face(s.stone, { p + rim, q + rim, q + rim - out * 0.8, p + rim - out * 0.8 }, GOLD.light, core)
			face(s.stone, { p + down * 0.35, q + down * 0.35, q + down, p + down }, WOOD.mid, core)
			face(s.stone, { p + down, q + down, q + down + back * 1.1, p + down + back * 1.1 }, WOOD.black, core + v3(0, 40, 0))
		end
	end
end

function Trowel.bricks(shape, frame, count, seed, tone)
	tone = tone or STONE
	local dice, core = Random.new(seed), frame * v3(0, 0, -6)
	for i = 0, count - 1 do
		local row = i // 2
		local w, h = dice:NextNumber(0.8, 1.35), 0.56
		local x, y = (i % 2 - 0.5) * 1.4 + (row % 2 - 0.5) * 0.7 + dice:NextNumber(-0.1, 0.1), row * 0.68
		local function at(px, py, pz)
			return frame * v3(x + px * w / 2, y + py * h / 2, pz)
		end
		face(shape, { at(-0.9, -0.8, 0.16), at(0.9, -0.8, 0.16), at(0.9, 0.8, 0.16), at(-0.9, 0.8, 0.16) }, i % 3 == 0 and tone.top or tone.mid, core)
		face(shape, { at(-0.9, 0.8, 0.16), at(0.9, 0.8, 0.16), at(1, 1, 0), at(-1, 1, 0) }, tone.light, core)
		face(shape, { at(-0.9, -0.8, 0.16), at(0.9, -0.8, 0.16), at(1, -1, 0), at(-1, -1, 0) }, tone.black, core)
	end
end

---------------------------------------------------------------- openings
-- Arched outline from the left foot over the top to the right foot.
local function arched(w, h, steps)
	local list, spring = { v2(-w / 2, 0) }, math.max(h - w * 0.56, h * 0.3)
	for i = 0, steps do
		local a = i / steps * math.pi
		table.insert(list, v2(-cos(a) * w / 2, spring + sin(a) ^ 0.9 * (h - spring)))
	end
	table.insert(list, v2(w / 2, 0))
	return list
end
Trowel.arched = arched

local function oval(w, h, steps)
	local list = {}
	for i = 0, steps - 1 do
		local a = (i + 0.5) / steps * TAU
		list[i + 1] = v2(-cos(a) * w / 2, h / 2 + sin(a) * h / 2)
	end
	return list
end

-- Flat convex cut-out on a wall frame: much cheaper than Quarry.sheet.
local function pane(shape, frame, outline, z, color)
	local points = {}
	for i, p in ipairs(outline) do
		points[i] = frame * v3(p.X, p.Y, z)
	end
	face(shape, points, color, frame * v3(0, outline[1].Y, z - 5))
end

-- Frame of cut stones around an opening.
local function surround(shape, frame, outline, wide, thick, tone, closed)
	local middle = Vector2.zero
	for _, p in ipairs(outline) do
		middle += p / #outline
	end
	local core = frame * v3(middle.X, middle.Y, -2)
	local axis = frame * v3(middle.X, middle.Y, thick)
	local outer = {}
	for i, p in ipairs(outline) do
		local foot = not closed and (i == 1 or i == #outline)
		local way = foot and v2(p.X < 0 and -1 or 1, 0) or (p - middle).Unit
		outer[i] = p + way * wide
	end
	for i = 1, closed and #outline or #outline - 1 do
		local j = i % #outline + 1
		local a, b, c, d = outline[i], outline[j], outer[j], outer[i]
		local function at(p, z)
			return frame * v3(p.X, p.Y, z)
		end
		local stone = i % 2 == 0 and tone.light or tone.top
		if (a.Y + b.Y) / 2 < middle.Y * 0.8 and closed then
			stone = i % 2 == 0 and tone.mid or tone.dark
		end
		face(shape, { at(a, thick), at(b, thick), at(c, thick * 0.8), at(d, thick * 0.8) }, stone, core)
		facet(shape, { at(d, thick * 0.8), at(c, thick * 0.8), at(c, -0.1), at(d, -0.1) }, core, tone)
		face(shape, { at(a, thick), at(b, thick), at(b, 0), at(a, 0) }, tone.black, axis, true)
	end
end

function Trowel.window(s, frame, w, h, o)
	o = o or {}
	local tone = o.frame or STONE
	local outline = o.round and oval(w, h, 10) or arched(w, h, 5)
	surround(s.stone, frame, outline, o.wide or 0.36, 0.34, tone, o.round)
	-- lit panes in hard bands
	local top, foot = {}, {}
	for _, p in ipairs(outline) do
		if p.Y >= h * 0.6 then
			table.insert(top, p)
		elseif o.round and p.Y <= h * 0.3 then
			table.insert(foot, p)
		end
	end
	if not o.round then
		foot = { v2(-w / 2, 0), v2(-w / 2, h * 0.2), v2(w / 2, h * 0.2), v2(w / 2, 0) }
	end
	pane(s.glow, frame, outline, 0.03, grey(0.66))
	pane(s.glow, frame, top, 0.05, grey(0.86))
	pane(s.glow, frame, foot, 0.05, grey(0.4))
	pane(s.glow, frame, { v2(-w * 0.34, h * 0.2), v2(-w * 0.12, h * 0.2), v2(w * 0.26, h * 0.8), v2(w * 0.04, h * 0.8) }, 0.07, WHITE)
	if o.bars ~= false then
		local core = frame * v3(0, h / 2, -5)
		line(s.stone, frame * v3(0, 0, 0.13), frame * v3(0, h, 0.13), 0.16, WOOD.dark, core, 0.02)
		line(s.stone, frame * v3(-w / 2, h * 0.5, 0.13), frame * v3(w / 2, h * 0.5, 0.13), 0.16, WOOD.dark, core, 0.02)
	end
	if o.sill ~= false and not o.round then
		beam(s.stone, frame * v3(-w / 2 - 0.55, -0.16, 0.24), frame * v3(w / 2 + 0.55, -0.16, 0.24), 0.46, 0.46, tone, { flat = true })
	end
end

function Trowel.door(s, frame, w, h, o)
	o = o or {}
	local outline = arched(w, h, 6)
	surround(s.stone, frame, outline, o.wide or 0.55, 0.5, o.frame or STONE)
	local core = frame * v3(0, h / 2, -5)
	pane(s.stone, frame, outline, 0.05, WOOD.black)
	local planks, spring = 5, math.max(h - w * 0.56, h * 0.3)
	local function top(x)
		return spring + math.sqrt(math.max(1 - (x / (w / 2)) ^ 2, 0)) * (h - spring) - 0.12
	end
	for i = 0, planks - 1 do
		local x0, x1 = -w / 2 + w * i / planks + 0.05, -w / 2 + w * (i + 1) / planks - 0.05
		pane(s.stone, frame, { v2(x0, 0.05), v2(x1, 0.05), v2(x1, top(x1)), v2(x0, top(x0)) }, 0.12, i % 2 == 0 and WOOD.top or WOOD.mid)
	end
	for _, y in ipairs({ h * 0.2, h * 0.62 }) do
		line(s.stone, frame * v3(-w / 2, y, 0.2), frame * v3(w * 0.3, y, 0.2), 0.26, GOLD.mid, core, 0.02)
		line(s.stone, frame * v3(-w / 2, y + 0.06, 0.2), frame * v3(w * 0.3, y + 0.06, 0.2), 0.1, GOLD.light, core, 0.03)
	end
	beam(s.stone, frame * v3(w * 0.3, h * 0.42, 0.1), frame * v3(w * 0.3, h * 0.42, 0.42), 0.3, 0.36, GOLD, { sides = 6 })
end

function Trowel.arch(shape, frame, w, h, o)
	o = o or {}
	local thick, half, tone = o.thick or 1.2, (o.depth or 2) / 2, o.tones or STONE
	local list = arched(w, h, o.steps or 8)
	local spring = list[2].Y
	local outer = {}
	for i, p in ipairs(list) do
		outer[i] = p.Y <= spring + 0.01 and p + v2(p.X < 0 and -thick or thick, 0) or p + (p - v2(0, spring)).Unit * thick
	end
	local keystone = math.floor(#list / 2)
	for i = 1, #list - 1 do
		local color = (o.key and i == keystone) and o.key or tone
		local a, b, c, d = list[i], list[i + 1], outer[i + 1], outer[i]
		local core = frame * v3((a.X + c.X) / 2, (a.Y + b.Y + c.Y + d.Y) / 4, 0)
		local function at(p, z)
			return frame * v3(p.X, p.Y, z)
		end
		local bright = i % 2 == 0 and color.top or color.mid
		face(shape, { at(a, half), at(b, half), at(c, half), at(d, half) }, bright, core)
		face(shape, { at(a, -half), at(b, -half), at(c, -half), at(d, -half) }, color.dark, core)
		facet(shape, { at(c, half), at(d, half), at(d, -half), at(c, -half) }, core, color)
		face(shape, { at(a, half), at(b, half), at(b, -half), at(a, -half) }, color.black, core)
		line(shape, at(a, half), at(b, half), 0.16, color.light, core, 0.03)
		line(shape, at(d, half), at(c, half), 0.16, color.light, core, 0.03)
	end
end

---------------------------------------------------------------- ornaments
function Trowel.finial(shape, frame, height, tone)
	tone = tone or GOLD
	local rows = {}
	for i, r in ipairs({ { 0, 0.28 }, { 0.14, 0.12 }, { 0.32, 0.1 }, { 0.43, 0.26 }, { 0.54, 0.1 }, { 1, 0.005 } }) do
		rows[i] = {}
		for k = 0, 5 do
			local angle = k / 6 * TAU
			rows[i][k + 1] = frame * v3(sin(angle) * r[2] * height * 0.6, r[1] * height, cos(angle) * r[2] * height * 0.6)
		end
	end
	for i = 1, #rows - 1 do
		local core = (rows[i][1] + rows[i][4] + rows[i + 1][1] + rows[i + 1][4]) / 4
		for k = 1, 6 do
			local j = k % 6 + 1
			facet(shape, { rows[i][k], rows[i][j], rows[i + 1][j], rows[i + 1][k] }, core, tone)
		end
	end
end

function Trowel.cloth(shape, frame, w, h, o)
	o = o or {}
	local folds, tone, tail = (o.folds or 3) * 2, o.tones or COAT, o.tail or "point"
	local depth = o.depth or w * 0.09
	local top, low = {}, {}
	for i = 0, folds do
		local t = i / folds
		local wave = (i % 2 == 0 and 1 or -1) * depth
		local reach = tail == "point" and 0.8 + 0.2 * (1 - math.abs(2 * t - 1)) or tail == "fork" and 0.78 + 0.22 * math.abs(2 * t - 1) or 1
		top[i] = v3((t - 0.5) * w, 0, wave * 0.4)
		low[i] = v3((t - 0.5) * w * 0.94, -h * reach, wave)
	end
	for i = 1, folds do
		local bright = i % 2 == 0
		for _, side in ipairs({ 1, -1 }) do
			local color = side == 1 and (bright and tone.top or tone.mid) or (bright and tone.dark or tone.mid)
			local lift = v3(0, 0, side * 0.03)
			local a, b, c, d = top[i - 1] + lift, top[i] + lift, low[i] + lift, low[i - 1] + lift
			local core = frame * ((a + c) / 2 - v3(0, 0, side * 9))
			face(shape, { frame * a, frame * b, frame * c, frame * d }, color, core)
			local e, f = a:Lerp(d, 0.14), b:Lerp(c, 0.14)
			face(shape, { frame * (a + lift), frame * (b + lift), frame * (f + lift), frame * (e + lift) }, tone.dark, core) -- shadow of the bar
			if o.trim then
				local g, k = d:Lerp(a, 0.7 / h), c:Lerp(b, 0.7 / h)
				face(o.trim, { frame * (d + lift), frame * (c + lift), frame * (k + lift), frame * (g + lift) }, bright and GOLD.top or GOLD.mid, core)
			end
		end
	end
end

function Trowel.lamp(s, frame, size, o)
	o = o or {}
	local tone = o.tones or GOLD
	local function at(x, y, z)
		return frame * v3(x * size, y * size, z * size)
	end
	Quarry.crystal(s, frame * CFrame.new(0, 0.12 * size, 0), 1.25 * size, 0.62 * size, { sides = 5, point = 0.08 })
	local low, high, brim, cap = {}, {}, {}, {}
	for i = 0, 5 do
		local angle = (i + 0.5) / 6 * TAU
		local x, z = sin(angle), cos(angle)
		low[i + 1], high[i + 1] = at(x * 0.42, 0.08, z * 0.42), at(x * 0.52, 1.3, z * 0.52)
		brim[i + 1], cap[i + 1] = at(x * 0.86, 1.22, z * 0.86), at(x * 0.2, 1.62, z * 0.2)
		beam(s.stone, low[i + 1], high[i + 1], 0.07 * size, 0.07 * size, tone, { flat = true, up = at(0, 0.6, 0) - at(x, 0.6, z) })
	end
	local core = at(0, 0.02, 0)
	for i = 1, 6 do
		local j = i % 6 + 1
		face(s.stone, { low[i], low[j], at(0, 0.1, 0) }, tone.light, at(0, -1, 0))
		facet(s.stone, { low[i], low[j], at(0, -0.24, 0) }, core, tone)
		facet(s.stone, { brim[i], brim[j], cap[j], cap[i] }, at(0, 1.2, 0), tone)
		face(s.stone, { brim[i], brim[j], at(0, 1.42, 0) }, tone.black, at(0, 3, 0))
	end
	Trowel.finial(s.stone, frame * CFrame.new(0, 1.56 * size, 0), 0.6 * size, tone)
	if o.hang then
		beam(s.stone, at(0, 1.9, 0), at(0, 1.9, 0) + v3(0, o.hang, 0), 0.08 * size, 0.08 * size, Trowel.Iron, { flat = true })
	end
end

---------------------------------------------------------------- plants
function Trowel.foliage(shape, clumps, tone, o)
	o = o or {}
	local dice, sides, squash = Random.new(o.seed or 5), o.sides or 8, o.flat or 0.8
	for _, clump in ipairs(clumps) do
		local middle, r = v3(clump[1], clump[2], clump[3]), clump[4]
		local rows, turn = {}, dice:NextNumber(0, 1)
		for k, row in ipairs({ { 0.86, 0.5 }, { 0.38, 0.95 }, { -0.24, 1 }, { -0.72, 0.62 } }) do
			rows[k] = {}
			for i = 1, sides do
				local angle = (i + turn + k * 0.5) / sides * TAU
				local reach = r * row[2] * dice:NextNumber(0.88, 1.1)
				rows[k][i] = middle + v3(sin(angle) * reach, (row[1] + dice:NextNumber(-0.08, 0.08)) * r * squash, cos(angle) * reach)
			end
		end
		local crown, root = middle + v3(0, r * squash, 0), middle - v3(0, r * squash * 0.9, 0)
		for i = 1, sides do
			local j = i % sides + 1
			face(shape, { crown, rows[1][i], rows[1][j] }, tone.light, middle)
			for k = 1, 3 do
				local a, b, c, d = rows[k][i], rows[k + 1][i], rows[k + 1][j], rows[k][j]
				facet(shape, { a, b, c }, middle, tone)
				facet(shape, { a, c, d }, middle, tone)
			end
			face(shape, { root, rows[4][i], rows[4][j] }, tone.black, middle)
		end
		-- leaves that break the outline
		for _ = 1, o.spikes or 10 do
			local angle, high = dice:NextNumber(0, TAU), dice:NextNumber(-0.5, 0.8)
			local flat = math.sqrt(1 - high * high)
			local out = v3(sin(angle) * flat, high, cos(angle) * flat)
			local foot = middle + out * v3(1, squash, 1) * r * 0.86
			local side = out:Cross(Vector3.yAxis)
			side = side.Magnitude > 0.01 and side.Unit or Vector3.xAxis
			local long, wide = r * dice:NextNumber(0.3, 0.46), r * 0.17
			local tip = foot + (out + v3(0, -0.35, 0)).Unit * long
			local up = side:Cross(out).Unit * wide * 0.6
			local lit = shade(foot, foot + side, foot + up, foot - out, tone)
			face(shape, { foot - side * wide, foot + up, tip }, lit, foot - out - up)
			face(shape, { foot + side * wide, foot + up, tip }, lit:Lerp(tone.light, 0.3), foot - out - up)
			face(shape, { foot - side * wide, foot + side * wide, tip }, tone.dark, foot + up * 9)
		end
	end
end

function Trowel.grass(shape, at, size, tone, dice)
	-- the blades spread outwards: upright ones would turn their back to the light
	local turn = dice:NextNumber(0, TAU)
	for i = 1, 5 do
		local angle = turn + i / 5 * TAU + dice:NextNumber(-0.3, 0.3)
		local out, side = v3(sin(angle), 0, cos(angle)), v3(cos(angle), 0, -sin(angle)) * size * 0.16
		local long = dice:NextNumber(0.65, 1.05) * size
		local foot, tip = at + out * size * 0.08, at + out * long * 0.8 + v3(0, long * 0.72, 0)
		face(shape, { foot - side, foot + side, tip }, i % 3 == 0 and tone.light or i % 3 == 1 and tone.top or tone.mid, at - v3(0, 50, 0))
		face(shape, { foot - side, foot + side, tip }, tone.mid, at + v3(0, 50, 0))
	end
end

---------------------------------------------------------------- floors
local BELOW = v3(0, -1000, 0)

function Trowel.slab(shape, corners, tone, gap, bevel, depth)
	gap, bevel, depth = gap or 0.12, bevel or 0.2, depth or 0.14
	local function inset(amount, down)
		local list = {}
		for i = 1, 4 do
			local p = corners[i]
			local a, b = corners[i % 4 + 1] - p, corners[(i - 2) % 4 + 1] - p
			list[i] = p + a.Unit * math.min(amount, a.Magnitude * 0.45) + b.Unit * math.min(amount, b.Magnitude * 0.45) - v3(0, down, 0)
		end
		return list
	end
	local lid, rim = inset(gap + bevel, 0), inset(gap, depth)
	face(shape, lid, tone.top, BELOW)
	for i = 1, 4 do
		local j = i % 4 + 1
		-- edges towards the light are bright, the others dark
		local out = (lid[i] + lid[j]) / 2 - (lid[1] + lid[2] + lid[3] + lid[4]) / 4
		face(shape, { lid[i], lid[j], rim[j], rim[i] }, out.Z * 0.5 - out.X * 0.4 > 0 and tone.light or tone.dark, BELOW)
	end
end

function Trowel.arcslab(shape, r0, r1, a0, a1, y, tone, o)
	o = o or {}
	local gap, bevel, depth = o.gap or 0.12, o.bevel or 0.2, o.depth or 0.14
	local steps = math.max(1, math.ceil((a1 - a0) / (o.step or 9)))
	local function row(inset, down)
		local list = { {}, {} }
		for side, r in ipairs({ r0 + inset, r1 - inset }) do
			local slack = math.deg(inset / math.max(r, 0.5))
			for i = 0, steps do
				local a = rad(a0 + slack + (a1 - a0 - slack * 2) * i / steps)
				list[side][i] = v3(cos(a) * r, y - down, sin(a) * r)
			end
		end
		return list
	end
	local lid, rim = row(gap + bevel, 0), row(gap, depth)
	local function edge(a, b, c, d, out)
		face(shape, { a, b, c, d }, out.Z * 0.5 - out.X * 0.4 > 0 and tone.light or tone.dark, BELOW)
	end
	for i = 1, steps do
		face(shape, { lid[1][i - 1], lid[1][i], lid[2][i], lid[2][i - 1] }, tone.top, BELOW)
		edge(lid[1][i - 1], lid[1][i], rim[1][i], rim[1][i - 1], -lid[1][i])
		edge(lid[2][i - 1], lid[2][i], rim[2][i], rim[2][i - 1], lid[2][i])
	end
	edge(lid[1][0], lid[2][0], rim[2][0], rim[1][0], lid[1][0] - lid[1][1])
	edge(lid[1][steps], lid[2][steps], rim[2][steps], rim[1][steps], lid[1][steps] - lid[1][steps - 1])
end

function Trowel.curve(points, step)
	local fine = {}
	for i = 1, #points - 1 do
		local p1, p2 = points[i], points[i + 1]
		local p0, p3 = points[i - 1] or p1 * 2 - p2, points[i + 2] or p2 * 2 - p1
		for k = 0, 11 do
			local t = k / 12
			table.insert(fine, (p1 * 2 + (p2 - p0) * t + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t * t + (p1 * 3 - p0 - p2 * 3 + p3) * t * t * t) / 2)
		end
	end
	table.insert(fine, points[#points])
	local total = 0
	for i = 2, #fine do
		total += (fine[i] - fine[i - 1]).Magnitude
	end
	local count = math.max(1, math.floor(total / step + 0.5))
	local result, index, walked = {}, 2, 0
	for k = 0, count do
		local goal = total * k / count
		while index < #fine and walked + (fine[index] - fine[index - 1]).Magnitude < goal do
			walked += (fine[index] - fine[index - 1]).Magnitude
			index += 1
		end
		local piece = fine[index] - fine[index - 1]
		table.insert(result, { at = fine[index - 1] + piece.Unit * math.min(goal - walked, piece.Magnitude), along = piece.Unit })
	end
	return result
end

function Trowel.blob(shape, at, rx, rz, color, seed, n)
	local dice, list = Random.new(seed or 1), {}
	n = n or 7
	for i = 1, n do
		local a, r = i / n * TAU, dice:NextNumber(0.72, 1.12)
		list[i] = v2(cos(a) * rx * r, sin(a) * rz * r)
	end
	local rim = {}
	for i, p in ipairs(MeshKit.smooth(list, 3)) do
		rim[i] = shape:point(at + v3(p.X, 0, p.Y))
	end
	local middle = shape:point(at)
	for i = 1, #rim do
		shape:tri(middle, rim[i % #rim + 1], rim[i], color)
	end
end

return Trowel
