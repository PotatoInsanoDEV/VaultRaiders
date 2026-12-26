--!optimize 2
-- Houses of the city: chunky and crooked, under swooping tiled roofs in the coat colour of
-- the copy. Every style has its own silhouette, trade and hanging sign:
--   Gable = flower shop, Tall = star seer with a turret, Wide = inn with a balcony,
--   Round = alchemist in a fat tower, Baker = loaf of a roof over an awning,
--   Crooked = two gables leaning apart, Mill = windmill of the terraces (sails turn).
-- Storeys are drawn straight and bent afterwards (see bend), so that windows, posts and
-- tiles lean together.

local Quarry = require(script.Parent.Parent:WaitForChild("Quarry"))
local Trowel = require(script.Parent:WaitForChild("Trowel"))
local Plan = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("CityPlan"))

local Houses = {}

local v3, v2, rgb = Vector3.new, Vector2.new, Color3.fromRGB
local sin, cos = math.sin, math.cos
local TAU = math.pi * 2
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local block, line, face, shade, grey = Quarry.block, Quarry.line, Quarry.face, Quarry.shade, Quarry.grey
local beam, facet, tower, window = Trowel.beam, Trowel.facet, Trowel.tower, Trowel.window
local STONE, SLATE, WOOD, GOLD, IRON, COAT = Trowel.Stone, Trowel.Slate, Trowel.Wood, Trowel.Gold, Trowel.Iron, Trowel.Coat
local LEAF = Trowel.Leaf

-- the walls are lighter than Trowel.Plaster: most of them face away from the sun
local PLASTER = Trowel.tones(rgb(255, 251, 238), rgb(255, 245, 226), rgb(255, 238, 216), rgb(210, 190, 206), rgb(134, 120, 168))
local HORN = Trowel.tones(rgb(255, 238, 168), rgb(250, 206, 108), rgb(236, 180, 84), rgb(204, 138, 66), rgb(120, 70, 58)) -- small gold against the sky
local BLUSH = Trowel.tones(rgb(255, 238, 226), rgb(255, 230, 220), rgb(255, 218, 210), rgb(204, 160, 188), rgb(130, 102, 156))
local LILAC = Trowel.tones(rgb(248, 240, 255), rgb(242, 234, 255), rgb(234, 224, 252), rgb(170, 160, 208), rgb(112, 102, 162))
local BREAD = Trowel.tones(rgb(255, 224, 150), rgb(240, 176, 92), rgb(214, 136, 66), rgb(156, 86, 58), rgb(96, 50, 48))
local PLUMWOOD = Trowel.tones(rgb(184, 150, 190), rgb(122, 92, 136), rgb(98, 70, 116), rgb(66, 46, 90), rgb(42, 30, 66))
local NIGHT = rgb(50, 48, 98)

---------------------------------------------------------------- shaping
-- Runs `draw` and moves every point it made.
local function bend(s, draw, move)
	local first = {}
	for layer, shape in pairs(s) do
		first[layer] = #shape.points + 1
	end
	draw()
	for layer, shape in pairs(s) do
		for i = first[layer], #shape.points do
			shape.points[i] = move(shape.points[i])
		end
	end
end

-- Lean of `side` studs per stud of height, with a twist and a tip that hooks over above `y`.
local function crooked(side, twist, y, height, hook)
	return function(p)
		local a = p.Y * twist
		local over = math.max((p.Y - y) / height, 0) ^ 2
		return v3(p.X * cos(a) + p.Z * sin(a) + p.Y * side + over * hook.X, p.Y, p.Z * cos(a) - p.X * sin(a) + over * hook.Z)
	end
end

-- Rectangle with cut corners.
local function outline(w, d, cut, x, z)
	local a, b = w / 2, d / 2
	local list = { v2(cut - a, b), v2(a - cut, b), v2(a, b - cut), v2(a, cut - b), v2(a - cut, -b), v2(cut - a, -b), v2(-a, cut - b), v2(-a, b - cut) }
	for i, p in ipairs(list) do
		list[i] = p + v2(x or 0, z or 0)
	end
	return list
end

local OUT = { front = { 0, 1 }, right = { 1, 0 }, back = { 0, -1 }, left = { -1, 0 } }

-- Storey through rings { y, width, depth, x, z } from below to above, with cut corners.
-- o = { tones, cut = 1, timber = tones, wood = shape of the timber, post = 0.9, belts = rings with a beam }
-- Returns at(side, across, y), a frame on that wall with +Z outward.
local function hull(s, rings, o)
	local shape, tone, cut, rows = s.stone, o.tones or PLASTER, o.cut or 1, {}
	for r, row in ipairs(rings) do
		rows[r] = {}
		for i, p in ipairs(outline(row[2], row[3], cut, row[4], row[5])) do
			rows[r][i] = v3(p.X, row[1], p.Y)
		end
	end
	local wood, post = o.wood or shape, o.post or 0.9
	for r = 1, #rows - 1 do
		local a, b = rows[r], rows[r + 1]
		local core = (a[1] + a[5] + b[1] + b[5]) / 4
		for i = 1, 8 do
			local j = i % 8 + 1
			local color = shade(a[i], a[j], b[j], core, tone)
			local function on(u, top)
				return top and b[i]:Lerp(b[j], u) or a[i]:Lerp(a[j], u)
			end
			if r == #rows - 1 then -- the cove under the next storey lies in shadow
				face(shape, { a[i], a[j], b[j], b[i] }, color:Lerp(tone.dark, 0.6), core)
			elseif r == #rows - 2 and i % 2 == 1 and i ~= 5 then -- a slanting ray of sun
				local x = i == 1 and 0.3 or 0.16
				face(shape, { on(0), on(x), on(x + 0.2, true), on(0, true) }, color, core)
				face(shape, { on(x), on(x + 0.3), on(x + 0.5, true), on(x + 0.2, true) }, color:Lerp(tone.light, i == 1 and 0.75 or 0.4), core)
				face(shape, { on(x + 0.3), on(1), on(1, true), on(x + 0.5, true) }, color, core)
			else
				face(shape, { a[i], a[j], b[j], b[i] }, color, core)
			end
		end
		if o.timber then
			for i = 2, 8, 2 do
				local j = i % 8 + 1
				beam(wood, (a[i] + a[j]) / 2, (b[i] + b[j]) / 2, post, post, o.timber, { open = true, flat = i == 4 or i == 6 })
			end
		end
	end
	for _, r in ipairs(o.belts or {}) do
		for i = 1, 7, 2 do
			beam(wood, rows[r][i], rows[r][i + 1], post, post, o.timber, { open = true, flat = i ~= 1 })
		end
	end
	return function(side, across, y)
		local r = 1
		while r < #rings - 1 and y > rings[r + 1][1] do
			r += 1
		end
		local low, high, out = rings[r], rings[r + 1], OUT[side]
		local function middle(row)
			return v3((row[4] or 0) + out[1] * row[2] / 2, row[1], (row[5] or 0) + out[2] * row[3] / 2)
		end
		local a, b = middle(low), middle(high)
		local up, right = (b - a).Unit, v3(out[2], 0, -out[1])
		return CFrame.fromMatrix(a:Lerp(b, (y - low[1]) / (high[1] - low[1])) + right * across, right, up, right:Cross(up))
	end
end

-- Two beams on a wall frame, from the foot at `x` to the top nearer to the middle.
local function brace(shape, at, side, x, y0, y1, lean, tone, wide)
	for _, way in ipairs({ -1, 1 }) do
		beam(shape, at(side, way * x, y0) * v3(0, 0, 0.05), at(side, way * (x - lean), y1) * v3(0, 0, 0.05), wide or 0.5, wide or 0.5, tone, { flat = true, open = true })
	end
end

-- Uneven stones around the foot of a house, none in front of the door.
local function footing(shape, w, d, door0, door1, seed)
	local dice = Random.new(seed)
	local function row(long, place, skip0, skip1)
		local x = -long / 2
		while x < long / 2 - 0.6 do
			local wide = math.min(dice:NextNumber(1.7, 3), long / 2 + 0.4 - x)
			if not skip0 or x + wide < skip0 or x > skip1 then
				local deep, tall = dice:NextNumber(1.3, 1.8), dice:NextNumber(0.75, 1.9)
				local cx, cz, turned = place(x + wide / 2)
				block(shape, Quarry.rectangle(turned and deep or wide * 0.95, turned and wide * 0.95 or deep, cx, cz), -0.2, tall, { tones = STONE, bevel = 0.24, foot = 1.08, slope = v2(dice:NextNumber(-0.06, 0.06), 0.05) })
			end
			x += wide
		end
	end
	row(w, function(x) return x, d / 2 end, door0, door1)
	row(d, function(z) return w / 2, -z, true end)
	row(d, function(z) return -w / 2, z, true end)
end

-- Door with two steps. `frame` = on the wall just above its flared foot.
local function entry(s, frame, w, h)
	local shape = s.stone
	Trowel.door(s, frame * CFrame.new(0, -0.5, 0.2), w, h)
	local x, z = frame.X, frame.Z
	w += 0.2
	for i = 0, 1 do
		local a, b = w / 2 + 0.7 - i * 0.55, 1.5 - i * 0.6
		block(shape, { v2(x - a, z), v2(x + a, z), v2(x + a * 0.78, z + b), v2(x - a * 0.78, z + b) }, -0.2, 0.32 + i * 0.32, { tones = STONE, bevel = 0.14 })
	end
end

---------------------------------------------------------------- roofs
-- Pointed roof of revolution in rows of round tiles. o = { x, y, z, rows = { { height, radius }, ... },
-- sides = 10, wall = radius below the eaves, bend = how far the tip hangs over, ribbon = row with a gold band, seed }. Returns the tip.
local function hat(s, o)
	local shape, dice = s.coat, Random.new(o.seed or 3)
	local sides, rows = o.sides or 10, o.rows
	local foot, tall, over = v3(o.x or 0, o.y, o.z or 0), rows[#rows][1], o.bend or Vector3.zero
	local function on(k, y, r)
		local a = k / sides * TAU
		return foot + over * math.max(y / tall, 0) ^ 2 + v3(sin(a) * r, y, cos(a) * r)
	end
	for r = 1, #rows - 1 do
		local low, high = rows[r], rows[r + 1]
		local drop, core = (high[1] - low[1]) * 0.14, on(0, low[1], 0) - v3(0, 1.5, 0)
		for i = 1, sides do
			local k = i + r * 0.5
			local a, b = on(k, low[1] - drop, low[2] + 0.24), on(k + 1, low[1] - drop, low[2] + 0.24)
			local belly = on(k + 0.5, low[1] - drop * 2.4, low[2] + 0.3)
			local c, d = on(k + 1, high[1], high[2]), on(k, high[1], high[2])
			local own, chance = shade(a, b, c, core, COAT), dice:NextNumber()
			own = chance < 0.16 and own:Lerp(COAT.light, 0.5) or chance < 0.4 and own:Lerp(BLACK, 0.14) or own
			own = r <= 2 and own:Lerp(COAT.light, 0.3) or own
			face(shape, { a, belly, b, c, d }, own, core)
			local down = v3(0, -0.42, 0)
			face(shape, { a, belly, b, b + down, a + down }, COAT.black, (c + d) / 2)
		end
	end
	if o.ribbon then
		local low, high = rows[o.ribbon], rows[o.ribbon + 1]
		local y, r, slope = low[1], low[2] + 0.42, (low[2] - high[2]) / (high[1] - low[1])
		for i = 1, sides do
			local core = on(0, y, 0)
			face(s.stone, { on(i, y, r), on(i + 1, y, r), on(i + 1, y + 0.75, r - slope * 0.75), on(i, y + 0.75, r - slope * 0.75) }, i % 2 == 0 and HORN.top or HORN.mid, core)
			face(s.stone, { on(i, y + 0.75, r - slope * 0.75), on(i + 1, y + 0.75, r - slope * 0.75), on(i + 1, y + 0.75, r - 1.2), on(i, y + 0.75, r - 1.2) }, HORN.light, core)
			face(s.stone, { on(i, y, r), on(i + 1, y, r), on(i + 1, y - 0.05, r - 0.7), on(i, y - 0.05, r - 0.7) }, HORN.black, core + v3(0, 9, 0))
		end
	end
	local reach, wall = rows[1][2], o.wall or rows[1][2] * 0.7
	for i = 1, sides do
		local a, b = on(i, -0.35, reach + 0.12), on(i + 1, -0.35, reach + 0.12)
		local down = v3(0, -0.42, 0)
		face(s.stone, { a, b, b + down, a + down }, shade(a, b, b + down, foot, GOLD), foot)
		face(s.stone, { a + down, b + down, on(i + 1, -0.5, wall), on(i, -0.5, wall) }, rgb(70, 56, 98), foot + v3(0, 30, 0))
	end
	return on(0, tall, 0)
end

-- Roll of tiles along the ridge of a Trowel roof that sweeps up into two gold horns.
local function crest(s, o, rise)
	local along = o.along == "x" and Vector3.xAxis or Vector3.zAxis
	local top = v3(o.x or 0, o.y + o.height + 0.3, o.z or 0)
	local before
	for i = -3, 3 do
		local t = i / 3
		local at = top + along * t * (o.ridge / 2 + 1) + v3(0, math.abs(t) ^ 3 * rise, 0)
		if before then
			beam(s.coat, before, at, 0.85, 0.85, COAT, { sides = 5, open = true })
		end
		before = at
	end
	for _, way in ipairs({ -1, 1 }) do
		local at = top + along * way * (o.ridge / 2 + 1) + v3(0, rise, 0)
		local knee = at + along * way * 0.35 + v3(0, 0.5, 0)
		beam(s.stone, at - along * way * 0.3 - v3(0, 0.15, 0), knee, 1.15, 0.8, HORN, { sides = 5 })
		beam(s.stone, knee, knee + along * way * 0.1 + v3(0, 1.7, 0), 0.62, 0.02, HORN, { sides = 5 })
	end
end

-- Frame on the leaning wall that Trowel.gable puts into the front of roof `o`, between two heights.
local function facade(o, point, y0, y1)
	local function depth(y)
		local v = 1
		while v > 0.02 and point("front", 0, v).Y > y do
			v -= 0.02
		end
		return point("front", 0, v).Z - (o.over or 1.2) * 0.8 + 0.08
	end
	local z0, z1 = depth(y0), depth(y1)
	return CFrame.new(o.x or 0, y0, z0) * CFrame.Angles(math.atan2(z1 - z0, y1 - y0), 0, 0)
end

-- Window with its own little gable, standing out of a slope. `frame` = middle of its foot.
local function dormer(s, frame, w, h, deep, tone)
	tone = tone or PLASTER
	local half, rise, core = w / 2, w * 0.85, frame * v3(0, h * 0.5, -deep / 2)
	local function at(x, y, z)
		return frame * v3(x, y, z)
	end
	face(s.stone, { at(-half, -1.4, 0), at(half, -1.4, 0), at(half, h, 0), at(0, h + rise * 0.8, 0), at(-half, h, 0) }, tone.mid, core)
	for _, way in ipairs({ -1, 1 }) do
		facet(s.stone, { at(way * half, -1.4, 0), at(way * half, h, 0), at(way * half, h, -deep), at(way * half, -1.4, -deep) }, core, tone)
		local before
		for k = 0, 3 do
			local t = k / 3
			local p = v2(way * (1 - t) * (half + 0.75), h - 0.5 + rise * 1.25 * t ^ 1.4 + (k == 0 and 0.12 or 0))
			if before then
				local a, b = before, p
				local own = shade(at(a.X, a.Y, 0), at(b.X, b.Y, 0), at(b.X, b.Y, -1), core, COAT)
				face(s.coat, { at(a.X, a.Y, 0.75), at(b.X, b.Y, 0.75), at(b.X, b.Y, -deep), at(a.X, a.Y, -deep) }, k == 1 and own:Lerp(COAT.light, 0.4) or own, core)
				face(s.stone, { at(a.X, a.Y + 0.1, 0.8), at(b.X, b.Y + 0.1, 0.8), at(b.X, b.Y - 0.42, 0.8), at(a.X, a.Y - 0.42, 0.8) }, k % 2 == 0 and GOLD.top or GOLD.light, core)
				face(s.stone, { at(a.X, a.Y - 0.42, 0.8), at(b.X, b.Y - 0.42, 0.8), at(b.X, b.Y - 0.42, 0), at(a.X, a.Y - 0.42, 0) }, WOOD.black, core + v3(0, 40, 0))
			end
			before = p
		end
	end
	beam(s.stone, at(0, h - 0.6 + rise * 1.25, 0.6), at(0, h + rise * 1.25 + 1, 0.9), 0.5, 0.02, GOLD, { sides = 5 })
	window(s, frame * CFrame.new(0, 0.2, 0.02), w * 0.56, h + rise * 0.2, { wide = 0.3 })
end

-- Bottle-shaped chimney on `frame`.
local function chimney(shape, frame, height, size, seed)
	shape:at(frame, function()
		tower(shape, { { 0, size * 1.3 }, { height * 0.4, size }, { height * 0.82, size * 0.86 }, { height * 0.87, size * 1.3 }, { height * 0.95, size * 1.22 }, { height, size * 0.8 } }, { sides = 6, courses = true, seed = seed })
		face(shape, Trowel.ring(6, size * 0.8, height), STONE.black, Vector3.zero)
		tower(shape, { { height, size * 0.42 }, { height + size, size * 0.34 }, { height + size * 1.05, size * 0.52 }, { height + size * 1.4, size * 0.46 } }, { sides = 6, tones = GOLD, top = true })
	end)
end

---------------------------------------------------------------- street furniture
-- Striped awning hanging from `frame` (its middle at the wall), wider at the front.
local function awning(s, frame, w, reach, drop, stripes, plain)
	local before
	for i = 0, stripes do
		local x = (i / stripes - 0.5) * w
		local row = { frame * v3(x, 0, 0), frame * v3(x * 1.06, -drop * 0.3, reach * 0.55), frame * v3(x * 1.12, -drop, reach) }
		if before then
			local tinted = plain or i % 2 == 1
			local target, tone = tinted and s.coat or s.stone, tinted and COAT or PLASTER
			local core = frame * v3(0, -drop - 3, 0)
			face(target, { before[1], row[1], row[2], before[2] }, tone.light, core)
			face(target, { before[2], row[2], row[3], before[3] }, tone.top, core)
			local down = frame:VectorToWorldSpace(v3(0, -0.75, 0))
			face(target, { before[3], row[3], row[3] + down * 0.55, (before[3] + row[3]) / 2 + down * 1.35, before[3] + down * 0.55 }, tone.mid, core)
			face(s.stone, { before[1], row[1], row[3], before[3] }, rgb(104, 84, 122), frame * v3(0, 40, 0))
		end
		before = row
	end
end

local BLOOMS = { rgb(255, 128, 160), rgb(255, 214, 96), rgb(255, 246, 240), rgb(188, 140, 246) }

-- Row of pointed leaves with flowers, `frame` = middle of its foot.
local function hedge(shape, frame, w, size, dice)
	local count = math.max(2, math.floor(w / size + 0.5))
	for i = 1, count do
		local x = ((i - 0.5) / count - 0.5) * w
		local r, tall = w / count * 0.62, size * dice:NextNumber(0.75, 1.1)
		local tip, core = frame * v3(x + dice:NextNumber(-0.1, 0.1), tall, 0.1), frame * v3(x, 0, 0)
		local foot = { frame * v3(x - r, 0, 0), frame * v3(x - r * 0.4, tall * 0.35, size * 0.55), frame * v3(x + r * 0.5, tall * 0.2, size * 0.6), frame * v3(x + r, 0, 0), frame * v3(x, tall * 0.2, -size * 0.5) }
		for k = 1, 5 do
			facet(shape, { foot[k], foot[k % 5 + 1], tip }, core, LEAF.Jade)
		end
		local at, color, out = frame * v3(x + dice:NextNumber(-0.2, 0.2), tall * 0.62, size * 0.5), BLOOMS[dice:NextInteger(1, #BLOOMS)], size * 0.3
		local top = at + frame:VectorToWorldSpace(v3(0, 0.1, 0.18) * size)
		for k = 1, 4 do
			local a, b = k / 4 * TAU, (k + 1) / 4 * TAU
			face(shape, { at + frame:VectorToWorldSpace(v3(cos(a), sin(a), 0) * out), at + frame:VectorToWorldSpace(v3(cos(b), sin(b), 0) * out), top }, k > 2 and color:Lerp(rgb(150, 60, 150), 0.3) or color, at - frame:VectorToWorldSpace(v3(0, 0, 1)))
		end
	end
end

-- Flower box hanging on a wall frame.
local function planter(shape, frame, w, dice)
	beam(shape, frame * v3(-w / 2, 0, 0.45), frame * v3(w / 2, 0, 0.45), 0.8, 0.8, WOOD)
	hedge(shape, frame * CFrame.new(0, 0.36, 0.5), w, 0.85, dice)
end

-- Leaves climbing a wall: `at` = frames of a storey, along `path` = { { side, x, y }, ... }.
local function ivy(shape, at, side, points, count, dice, tone)
	for i = 0, count - 1 do
		local t = i / (count - 1) * (#points - 1)
		local k = math.min(math.floor(t) + 1, #points - 1)
		local p = points[k]:Lerp(points[k + 1], t - k + 1)
		local wide = (1 - i / count) * 0.9 + 0.35
		local frame = at(side, p.X + dice:NextNumber(-wide, wide), p.Y + dice:NextNumber(-0.3, 0.3)) * CFrame.Angles(0, 0, dice:NextNumber(-0.7, 0.7))
		local size = dice:NextNumber(0.55, 0.85)
		local core, tip = frame * v3(0, 0, -3), frame * v3(0, -size, 0.22)
		local ridge = frame * v3(0, size * 0.5, 0.34)
		local color = dice:NextNumber() < 0.4 and tone.light or tone.top
		face(shape, { ridge, frame * v3(-size * 0.6, 0, 0.08), tip }, color, core)
		face(shape, { ridge, frame * v3(size * 0.6, 0, 0.08), tip }, tone.mid, core)
	end
end

-- Six-sided lantern, `frame` = where it hangs from.
local function lantern(s, frame, size)
	local function at(k, y, r)
		local a = k / 6 * TAU
		return frame * v3(sin(a) * r * size, y * size, cos(a) * r * size)
	end
	local core = frame * v3(0, -1.2 * size, 0)
	for k = 1, 6 do
		face(s.glow, { at(k, -1.7, 0.36), at(k + 1, -1.7, 0.36), at(k + 1, -0.7, 0.5), at(k, -0.7, 0.5) }, grey(k % 2 == 0 and 0.9 or 0.6), core)
		line(s.stone, at(k, -1.7, 0.38), at(k, -0.7, 0.52), 0.12 * size, GOLD.top, core, 0.03)
		facet(s.stone, { at(k, -0.75, 0.78), at(k + 1, -0.75, 0.78), at(k, 0, 0) }, core, GOLD)
		face(s.stone, { at(k, -0.75, 0.78), at(k + 1, -0.75, 0.78), core }, GOLD.black, frame.Position)
		facet(s.stone, { at(k, -1.68, 0.42), at(k + 1, -1.68, 0.42), at(k, -2.1, 0) }, core, GOLD)
	end
end

-- Iron arm out of a wall frame; returns the frame at its end, upright.
local function arm(shape, frame, reach)
	local tip = frame * v3(0, 0.5, reach)
	beam(shape, frame * v3(0, 0.2, -0.2), tip, 0.36, 0.26, IRON, { flat = true })
	beam(shape, frame * v3(0, -1.3, 0), frame * v3(0, 0.3, reach * 0.62), 0.24, 0.2, IRON, { flat = true, open = true })
	return tip
end

-- Hanging board with a painted picture on both faces; `at` = where the chains start.
-- picture(poly, dot) paints in a square from -1 to 1.
local function sign(s, at, turn, size, picture)
	local rim, field = {}, {}
	for i = 1, 10 do
		local a = (i + 0.5) / 10 * TAU
		rim[i], field[i] = v2(sin(a), cos(a) * 1.08) * size, v2(sin(a), cos(a) * 1.08) * size * 0.84
	end
	for _, back in ipairs({ 0, math.pi }) do
		local frame = CFrame.new(at - v3(0, size * 1.08 + 0.7, 0)) * CFrame.Angles(0, turn + back, 0)
		local core = frame * v3(0, 0, -4)
		local function poly(list, color, z)
			local points = {}
			for i, p in ipairs(list) do
				points[i] = frame * v3(p.X, p.Y, 0.2 + (z or 0) * 0.03)
			end
			face(s.stone, points, color, core)
		end
		poly(rim, GOLD.top)
		poly(field, NIGHT, 1)
		for i = 1, 10 do
			local a, b = rim[i], rim[i % 10 + 1]
			facet(s.stone, { frame * v3(a.X, a.Y, 0.2), frame * v3(b.X, b.Y, 0.2), frame * v3(b.X, b.Y, 0), frame * v3(a.X, a.Y, 0) }, frame.Position, GOLD)
		end
		picture(function(list, color, z)
			for i, p in ipairs(list) do
				list[i] = p * size * 0.8
			end
			poly(list, color, 2 + (z or 0))
		end, function(x, y, r, color, z, sides)
			local list = {}
			for i = 1, sides or 8 do
				local a = i / (sides or 8) * TAU
				list[i] = v2(x + sin(a) * r, y + cos(a) * r) * size * 0.8
			end
			poly(list, color, 2 + (z or 0))
		end)
	end
	for _, way in ipairs({ -1, 1 }) do
		local hook = CFrame.Angles(0, turn, 0) * v3(way * size * 0.5, 0, 0) + at
		beam(s.stone, hook, hook - v3(0, 1.1, 0), 0.14, 0.14, IRON, { flat = true, open = true })
	end
	local bar = CFrame.Angles(0, turn, 0) * v3(size * 0.75, 0, 0)
	beam(s.stone, at - bar, at + bar, 0.24, 0.24, IRON, { flat = true })
end

local function barrel(shape, x, z, size)
	tower(shape, { { 0, 0.72 * size }, { 0.95 * size, 0.98 * size }, { 1.9 * size, 0.74 * size } }, { sides = 7, tones = WOOD, x = x, z = z, top = true })
	for _, y in ipairs({ 0.45, 1.45 }) do
		tower(shape, { { (y - 0.12) * size, 0.94 * size }, { (y + 0.12) * size, 0.95 * size } }, { sides = 7, tones = GOLD, x = x, z = z })
	end
end

-- Crystal of a fixed colour: the glow layer belongs to the windows.
local function gem(s, frame, height, width, color, o)
	local first = #s.paint.faces + 1
	Quarry.crystal({ glow = s.paint, shine = s.shine }, frame, height, width, o)
	local function dyed(value)
		return Color3.new(value.R * color.R, value.G * color.G, value.B * color.B)
	end
	for i = first, #s.paint.faces do
		local f = s.paint.faces[i]
		f.colors = type(f.colors) == "table" and { dyed(f.colors[1]), dyed(f.colors[2]), dyed(f.colors[3]) } or dyed(f.colors)
	end
end

-- Railing through floor points, with round-shouldered posts.
local function railing(shape, points, height, gap, tone)
	for i = 1, #points - 1 do
		local a, b, up = points[i], points[i + 1], v3(0, height, 0)
		beam(shape, a + up, b + up, 0.5, 0.5, tone, { open = true })
		local count = math.max(1, math.floor((b - a).Magnitude / gap + 0.5))
		for k = 0, count - (i < #points - 1 and 1 or 0) do
			local at = a:Lerp(b, k / count)
			beam(shape, at, at + up * 0.55, 0.5, 0.24, tone, { flat = true, open = true })
			beam(shape, at + up * 0.55, at + up, 0.24, 0.5, tone, { flat = true, open = true })
		end
	end
end

---------------------------------------------------------------- Tall: three storeys, a turret and a hooked roof
Quarry.define("houseTall", function(s)
	local shape, dice = s.stone, Random.new(11)
	bend(s, function()
		local low = hull(s, { { 0, 10.8, 9.4 }, { 1, 9.7, 8.4 }, { 5.4, 9.5, 8.3 }, { 6.5, 11, 9.8 } }, { tones = STONE })
		block(shape, outline(11.6, 10.4, 1.1), 6.4, 7, { tones = GOLD, bevel = 0.2, bottom = true })
		local mid = hull(s, { { 7, 10.4, 9.2 }, { 11.4, 10, 8.8 }, { 12.5, 11.4, 10.2 } }, { tones = LILAC, timber = COAT, wood = s.coat, belts = { 1, 3 } })
		local high = hull(s, { { 12.6, 11, 9.8 }, { 16.8, 10.4, 9 }, { 17.8, 11.6, 10.4 } }, { tones = LILAC, timber = COAT, wood = s.coat, belts = { 1 } })
		brace(s.coat, high, "front", 4.4, 12.9, 16.6, 1.7, COAT)
		brace(s.coat, mid, "left", 3.7, 7.4, 11.2, 1.6, COAT)
		local o = { y = 17.8, height = 13.5, w = 11, d = 9.8, ridge = 0.5, along = "x", over = 1.5, lift = 1.7, curve = 1.8, rows = 6, tile = 2.3, seed = 9, thick = 0.3 }
		local point = Trowel.roof(s, o)
		Trowel.finial(shape, CFrame.new(0, 31, 0), 3.4)
		dormer(s, CFrame.new(point("front", 0.32, 0.18) + v3(0, 0.1, 0.5)), 3.1, 2.3, 3.2, LILAC)

		footing(shape, 10, 8.8, -3.4, 0.4, 4)
		entry(s, low("front", -1.5, 1.05), 2.9, 4.6)
		window(s, low("front", 2.4, 2), 1.7, 2.7)
		window(s, mid("front", -2.4, 8), 2.5, 3.1)
		window(s, high("front", -1.7, 13.4), 2.2, 2.9)
		planter(shape, mid("front", -2.4, 7.6) * CFrame.new(0, 0, 0.2), 3.6, dice)
		window(s, mid("back", 0, 8), 2.4, 3, { bars = false })
		Trowel.bricks(shape, low("back", 1.6, 2), 6, 4)
		for _, side in ipairs({ "left", "right" }) do
			window(s, low(side, 0, 2.2), 1.8, 2.7, { bars = false })
			window(s, mid(side, 0, 8), 2.2, 3, { sill = false })
			window(s, high(side, 0, 13.3), 2, 2.8, { sill = false })
		end
		Trowel.bricks(shape, low("front", 3.8, 1.2), 4, 3)
		Trowel.bricks(shape, low("left", -2.4, 2.4), 6, 5)
		Trowel.bricks(shape, low("right", 2.4, 2.2), 6, 6)

		-- turret hanging on the corner
		local at = tower(shape, { { 6.2, 0.2 }, { 8, 1.7 }, { 9.4, 2.5 }, { 10, 3 }, { 10.7, 2.7 }, { 17.6, 2.55 }, { 18.8, 3.2 } }, { sides = 8, x = 4.5, z = 3.9, courses = true, seed = 8 })
		Trowel.band(shape, 9.7, 10.5, 3.15, 3.15, { sides = 8, tones = GOLD, x = 4.5, z = 3.9 })
		for _, degrees in ipairs({ 0, 45, 90 }) do
			window(s, at(degrees, 12.2), 1.25, 3.8, { wide = 0.28, bars = false })
		end
		local tip = hat(s, { x = 4.5, y = 19, z = 3.9, sides = 8, wall = 3, bend = v3(0.9, 0, 0.3), seed = 5, rows = { { 0, 4.3 }, { 1.3, 3.2 }, { 3.1, 2.3 }, { 5.3, 1.5 }, { 8, 0.8 }, { 10.6, 0.05 } } })
		Trowel.finial(shape, CFrame.new(tip - v3(0, 0.5, 0)), 2.6)
		Trowel.cloth(s.coat, CFrame.new(tip + v3(0.1, 1.6, 0)) * CFrame.Angles(0, 0, math.pi / 2), 1.3, 2.8, { folds = 1, tail = "fork" })
		chimney(shape, CFrame.new(-3.2, 19.5, -2.6) * CFrame.Angles(0, 0, 0.06), 8, 1.15, 7)

		lantern(s, CFrame.new(arm(shape, low("front", 0.6, 5.2) * CFrame.new(0, 0, 0.4), 1.4)), 0.85)
		sign(s, arm(shape, mid("front", -4.7, 10.6) * CFrame.Angles(0, -0.5, 0), 3) + v3(0, 0, -0.4), 0.45, 1.6, function(poly, dot)
			dot(-0.1, 0, 0.72, GOLD.light, 0, 10)
			dot(0.2, 0.14, 0.6, NIGHT, 1, 10)
			for i = 0, 3 do
				local a = i / 4 * TAU
				local out, side = v2(sin(a), cos(a)), v2(cos(a), -sin(a))
				poly({ v2(0.3, 0.2) + out * 0.42, v2(0.3, 0.2) + side * 0.12, v2(0.3, 0.2) - side * 0.12 }, WHITE, 2)
			end
		end)
	end, crooked(-0.028, 0.006, 17, 14, v3(-1.6, 0, 0.6)))
end)

---------------------------------------------------------------- Wide: inn with a balcony
Quarry.define("houseWide", function(s)
	local shape, dice = s.stone, Random.new(21)
	bend(s, function()
		local low = hull(s, { { 0, 16.6, 10 }, { 1.1, 15.4, 9 }, { 6, 15.2, 8.8 }, { 7, 16.2, 10 } }, { tones = STONE, cut = 1.4 })
		local high = hull(s, { { 7, 15.6, 9.4 }, { 11.4, 15.2, 9 }, { 12.4, 16.6, 10.4 } }, { tones = PLASTER, timber = WOOD, belts = { 1, 3 }, cut = 1.3, post = 1 })
		brace(shape, high, "front", 6.2, 7.4, 11.4, 1.3, WOOD)
		brace(shape, high, "left", 3.5, 7.4, 11.4, 1.6, WOOD)
		local o = { y = 12.3, height = 8.6, w = 15.8, d = 9.8, ridge = 9.5, along = "x", over = 1.7, lift = 1.9, curve = 1.35, rows = 6, tile = 2.1, seed = 13, thick = 0.32 }
		local point = Trowel.roof(s, o)
		crest(s, o, 1.1)
		dormer(s, CFrame.new(point("front", 0.24, 0.2) + v3(0, 0, 0.4)), 2.9, 1.9, 3.4)
		dormer(s, CFrame.new(point("front", 0.76, 0.2) + v3(0, 0, 0.4)), 2.9, 1.9, 3.4)
		dormer(s, CFrame.new(point("front", 0.5, 0.12) + v3(0, 0, 0.6)), 4.2, 3, 5)

		footing(shape, 15.8, 9.4, -2.6, 2.6, 14)
		entry(s, low("front", 0, 1.15), 3.8, 5)
		for _, x in ipairs({ -4.9, 4.9 }) do
			window(s, low("front", x, 2), 2.9, 3.2, { wide = 0.46 })
		end
		for _, x in ipairs({ -4.6, 0, 4.6 }) do
			window(s, high("front", x, 7.7), 2.3, 3.5)
		end
		for _, side in ipairs({ "left", "right" }) do
			window(s, high(side, 0, 8), 2.4, 3, { sill = false })
		end
		window(s, low("left", 0, 2.2), 2.4, 2.9)
		for _, x in ipairs({ -3.6, 3.6 }) do
			window(s, high("back", x, 7.9), 2.4, 3.1, { bars = false })
		end
		Trowel.bricks(shape, low("back", 2, 2), 8, 6)
		Trowel.bricks(shape, low("front", -2.9, 1.8), 6, 3)
		Trowel.bricks(shape, low("front", 2.7, 3.6), 4, 5)
		Trowel.bricks(shape, low("left", 2.8, 2.2), 5, 5)

		-- balcony on three brackets, bowed to the street
		local floor = { v2(-5.6, 4.4), v2(-4.4, 6.9), v2(-1.6, 7.5), v2(1.6, 7.5), v2(4.4, 6.9), v2(5.6, 4.4) }
		block(shape, floor, 6.9, 7.5, { tones = WOOD, bevel = 0.18, bottom = true })
		local rail = {}
		for i, p in ipairs(floor) do
			rail[i] = v3(p.X * 0.95, 7.5, p.Y - 0.2)
		end
		railing(shape, rail, 1.7, 1.5, STONE)
		for _, x in ipairs({ -3.7, 0, 3.7 }) do
			beam(shape, v3(x, 5, 4.5), v3(x, 6.9, 6.4), 0.8, 0.7, WOOD, { open = true })
		end
		for _, x in ipairs({ -2.9, 2.9 }) do
			hedge(shape, CFrame.new(x, 9.3, 7.1) * CFrame.Angles(0, x < 0 and -0.2 or 0.2, 0), 2.6, 0.9, dice)
		end

		-- the great chimney climbs the gable end
		shape:at(CFrame.new(8.4, 0, -0.6), function()
			tower(shape, { { 0, 2.3 }, { 3.6, 2 }, { 6.4, 1.25 }, { 17.6, 1.1 }, { 18.2, 1.6 }, { 19.2, 1.5 } }, { sides = 6, courses = true, seed = 5 })
			face(shape, Trowel.ring(6, 1.5, 19.2), STONE.black, Vector3.zero)
			tower(shape, { { 19.2, 0.6 }, { 20.6, 0.5 }, { 20.7, 0.75 }, { 21.1, 0.66 } }, { sides = 6, tones = GOLD, top = true })
		end)
		barrel(shape, -7.1, 5.7, 1.1)
		barrel(shape, -5.4, 6.1, 0.85)
		lantern(s, CFrame.new(-2.7, 6.7, 6.1), 0.9)
		lantern(s, CFrame.new(2.7, 6.7, 6.1), 0.9)
		sign(s, arm(shape, high("front", -7, 10.6) * CFrame.Angles(0, -0.5, 0), 3), 0.45, 1.75, function(poly, dot)
			poly({ v2(0.42, 0.2), v2(0.86, 0.2), v2(0.86, -0.42), v2(0.42, -0.42) }, BREAD.top)
			poly({ v2(0.42, 0.02), v2(0.68, 0.02), v2(0.68, -0.24), v2(0.42, -0.24) }, NIGHT, 1)
			poly({ v2(-0.56, 0.34), v2(0.46, 0.34), v2(0.4, -0.7), v2(-0.5, -0.7) }, BREAD.top, 1)
			poly({ v2(-0.56, 0.34), v2(-0.24, 0.34), v2(-0.24, -0.7), v2(-0.5, -0.7) }, BREAD.light, 2)
			for i, x in ipairs({ -0.46, -0.06, 0.36 }) do
				dot(x, 0.42 + (i % 2) * 0.08, 0.27, WHITE, 3, 7)
			end
		end)
	end, crooked(0.012, -0.003, 12, 9, v3(0.5, 0, 0.3)))
end)

---------------------------------------------------------------- Round: alchemist under a witch's hat
Quarry.define("houseRound", function(s)
	local shape = s.stone
	bend(s, function()
		local low = tower(shape, { { 0, 6.3 }, { 1, 5.6 }, { 5.6, 5.3 }, { 6.8, 6 } }, { sides = 12, courses = true, seed = 6 })
		Trowel.band(shape, 6.6, 7.3, 6.25, 6.25, { sides = 12, tones = GOLD })
		local high = tower(shape, { { 7.2, 5.8 }, { 11.4, 5.7 }, { 12.7, 6.9 } }, { sides = 12, tones = BLUSH })
		for i = 0, 11 do
			local a = (i + 0.5) / 12 * TAU
			local out = v3(sin(a), 0, cos(a))
			if i % 2 == 0 then
				beam(shape, out * 5.85 + v3(0, 7.2, 0), out * 5.75 + v3(0, 11.4, 0), 0.8, 0.7, PLUMWOOD, { open = true })
			end
			beam(shape, out * 5.6 + v3(0, 11, 0), out * 7.6 + v3(0, 12.6, 0), 0.7, 0.6, PLUMWOOD, { flat = true, open = true })
		end
		local tip = hat(s, { y = 12.9, sides = 12, wall = 6.6, bend = v3(5.6, 0, 1.6), ribbon = 4, seed = 5, rows = { { 0, 9 }, { 1.2, 7.4 }, { 2.9, 5.9 }, { 5, 4.6 }, { 7.6, 3.5 }, { 10.4, 2.3 }, { 13, 1.2 }, { 15.2, 0.05 } } })
		Trowel.finial(shape, CFrame.new(tip - v3(0.4, 0.4, 0)) * CFrame.Angles(0.15, 0, -0.7), 2.6)
		dormer(s, CFrame.new(-1.4, 14.6, 6.2) * CFrame.Angles(0, -0.25, 0), 3, 2, 3.4, BLUSH)

		entry(s, low(0, 1.05), 2.8, 4.6)
		awning(s, low(0, 6.1) * CFrame.new(0, 0, 0.1), 4.4, 2.3, 0.9, 5, true)
		for _, degrees in ipairs({ 60, -60, 120 }) do
			window(s, low(degrees, 2.2), 1.7, 2.8)
		end
		window(s, high(180, 7.9), 1.9, 3, { bars = false })
		for _, degrees in ipairs({ -30, 0, 30, 90 }) do
			window(s, high(degrees, 7.9), 1.9, 3)
		end

		-- small tower grown out of the side
		local at = tower(shape, { { 1.8, 0.3 }, { 4.4, 1.7 }, { 5.6, 2.4 }, { 10, 2.3 }, { 11, 2.8 } }, { sides = 8, x = -5.9, z = 1.6, tones = STONE, seed = 4, courses = true })
		window(s, at(0, 6.6), 1.2, 2.6, { wide = 0.28, bars = false })
		window(s, at(-90, 6.6), 1.2, 2.6, { wide = 0.28, bars = false })
		local small = hat(s, { x = -5.9, y = 11.2, z = 1.6, sides = 8, wall = 2.6, bend = v3(-0.8, 0, 0.2), seed = 8, rows = { { 0, 3.8 }, { 1.1, 2.7 }, { 2.7, 1.8 }, { 4.8, 0.9 }, { 7, 0.05 } } })
		beam(shape, small - v3(0, 0.6, 0), small + v3(-0.2, 1, 0), 0.5, 0.02, GOLD, { sides = 5 })

		-- brass eye for the stars, crystals that were left over
		shape:at(CFrame.new(4.7, 15.2, 4.4) * CFrame.Angles(-0.75, 0.7, 0), function()
			beam(shape, v3(0, 0, -1), v3(0, 0, 2), 1.1, 1.1, HORN, { sides = 7 })
			beam(shape, v3(0, 0, 1.8), v3(0, 0, 3.8), 1.45, 1.6, SLATE, { sides = 7 })
			beam(shape, v3(0, 0, 3.7), v3(0, 0, 4.3), 1.9, 2, HORN, { sides = 7 })
			local lens = {}
			for i = 1, 7 do
				lens[i] = v3(sin(i / 7 * TAU) * 0.72, cos(i / 7 * TAU) * 0.72, 4.33)
			end
			face(s.paint, lens, rgb(110, 214, 226), Vector3.zero)
		end)
		for i, c in ipairs({ { 4.3, 4.6, 2.9, 1.1, 0.2 }, { 5.1, 3.9, 1.9, 0.8, 0.5 }, { 3.6, 5.2, 1.5, 0.7, -0.1 } }) do
			gem(s, CFrame.new(c[1], 0, c[2]) * CFrame.Angles(0.15, 0, -c[5]), c[3], c[4], i == 2 and Trowel.Violet or Trowel.Cyan, { sides = 5 })
		end
		chimney(shape, CFrame.new(-1.6, 15.5, -4.2) * CFrame.Angles(0, 0, 0.12), 6.4, 1.05, 3)
		lantern(s, CFrame.new(arm(shape, low(30, 5.6), 1.5)), 0.85)
		sign(s, arm(shape, high(60, 10.6), 3), 0.5, 1.5, function(poly, dot)
			dot(0, -0.22, 0.62, rgb(214, 232, 255), 0, 9)
			poly({ v2(-0.2, 0.2), v2(0.2, 0.2), v2(0.2, 0.62), v2(-0.2, 0.62) }, rgb(214, 232, 255))
			poly({ v2(-0.3, 0.6), v2(0.3, 0.6), v2(0.24, 0.84), v2(-0.24, 0.84) }, BREAD.top, 1)
			poly({ v2(-0.52, -0.2), v2(0.52, -0.2), v2(0.4, -0.58), v2(0, -0.76), v2(-0.4, -0.58) }, rgb(226, 92, 190), 1)
			dot(-0.14, -0.36, 0.12, WHITE, 2, 6)
			dot(0.16, 0.02, 0.09, rgb(226, 92, 190), 2, 6)
		end)
	end, crooked(0.02, 0, 30, 1, Vector3.zero))
end)

---------------------------------------------------------------- Baker: a loaf of a roof over an awning
Quarry.define("houseBaker", function(s)
	local shape, dice = s.stone, Random.new(31)
	bend(s, function()
		local at = hull(s, { { 0, 13.4, 9.6, 0, -0.8 }, { 1, 12.4, 8.6, 0, -0.8 }, { 6.4, 12.8, 9, 0, -0.8 }, { 7.6, 14, 10.4, 0, -0.8 } }, { tones = BLUSH, timber = WOOD, belts = { 4 }, cut = 1.5, post = 1.1 })
		local o = { y = 7.7, height = 8.6, w = 13.2, d = 9.8, z = -0.8, ridge = 5.6, along = "x", over = 1.7, lift = 1.6, curve = 0.72, rows = 6, tile = 2.1, seed = 3, thick = 0.34 }
		local point = Trowel.roof(s, o)
		crest(s, o, 1)
		dormer(s, CFrame.new(point("front", 0.66, 0.12) + v3(0, 0.2, 0.5)), 4.4, 2.6, 5, BLUSH)
		footing(shape, 12.9, 9.2, -5.4, 20, 9)

		-- shop window over a counter of bread
		window(s, at("front", 2, 2.4), 5.6, 3.3, { wide = 0.5, sill = false })
		block(shape, outline(7, 1.9, 0.4, 2, 4.6), 0, 2.3, { tones = WOOD, bevel = 0.2, foot = 0.92 })
		for i = 0, 6 do -- boards of the counter
			local x = -1 + i
			face(shape, { v3(x - 0.42, 0.3, 5.56), v3(x + 0.42, 0.3, 5.56), v3(x + 0.42, 1.85, 5.62), v3(x - 0.42, 1.85, 5.62) }, i % 2 == 0 and WOOD.light or WOOD.top, v3(2, 1, 0))
		end
		beam(shape, v3(-1.7, 2.2, 5.6), v3(5.7, 2.2, 5.6), 0.4, 0.4, HORN, { flat = true })
		for i = 0, 5 do
			local x, z = -0.6 + i * 1.06, 4.5 + (i % 2) * 0.35
			local long = 0.55 + (i % 3) * 0.12
			for _, way in ipairs({ -1, 1 }) do
				beam(shape, v3(x, 2.6, z), v3(x + way * long, 2.52, z + way * 0.15), 0.72, 0.36, BREAD, { sides = 5 })
			end
		end
		awning(s, at("front", 2, 7) * CFrame.new(0, 0, 0.2), 7.6, 3, 1.5, 7)
		entry(s, at("front", -3.6, 1.05), 2.8, 4.7)
		window(s, at("left", 1, 2.4), 2.4, 3)
		window(s, at("right", 0.6, 2.4), 2.4, 3)
		window(s, at("back", 2.4, 2.6), 3, 2.8, { bars = false })
		Trowel.bricks(shape, at("back", -1.6, 1.8), 7, 5)

		-- oven and its fat chimney
		shape:at(CFrame.new(-6.9, 0, -2.2), function()
			tower(shape, { { 0, 2.8 }, { 1.6, 2.9 }, { 4, 2.3 }, { 6.4, 1.5 }, { 15.4, 1.25 }, { 16.1, 1.95 }, { 17.3, 1.8 } }, { sides = 7, courses = true, seed = 12 })
			face(shape, Trowel.ring(7, 1.8, 17.3), STONE.black, Vector3.zero)
			tower(shape, { { 17.2, 0.9 }, { 18.4, 0.7 }, { 18.5, 1.05 }, { 18.9, 0.9 } }, { sides = 6, tones = GOLD, top = true })
		end)
		barrel(shape, -6, 4.2, 0.95)
		planter(shape, CFrame.new(point("front", 0.66, 0.12) + v3(0, 0.1, 0.7)), 3.4, dice)
		hedge(shape, CFrame.new(-6, 1.7, 4.2), 1.3, 1, dice)
		lantern(s, CFrame.new(arm(shape, at("front", -1.7, 5.9), 1.6)), 0.85)
		sign(s, arm(shape, CFrame.new(-3.4, 13.3, 1.4), 4.1), 0.15, 1.6, function(poly, dot)
			-- slice of bread
			for i, tone in ipairs({ BREAD.mid, BREAD.light }) do
				local k = i == 1 and 1 or 0.78
				dot(-0.3, 0.26, 0.44 * k, tone, i, 8)
				dot(0.3, 0.26, 0.44 * k, tone, i, 8)
				poly({ v2(-0.54 * k, 0.4), v2(0.54 * k, 0.4), v2(0.54 * k, -0.72 * k), v2(-0.54 * k, -0.72 * k) }, tone, i)
			end
			for i = -1, 1 do
				poly({ v2(i * 0.26 - 0.08, 0.3), v2(i * 0.26 + 0.04, 0.34), v2(i * 0.26 + 0.12, -0.1), v2(i * 0.26, -0.14) }, BREAD.top, 3)
			end
		end)
	end, crooked(0, 0, 7, 9, v3(0.9, 0, 0)))
end)

---------------------------------------------------------------- Crooked: two gables that cannot stand each other
Quarry.define("houseCrooked", function(s)
	local shape, dice = s.stone, Random.new(41)
	-- the tall half leans to the left
	bend(s, function()
		local low = hull(s, { { 0, 7.8, 9.6, -3.4 }, { 1, 7, 8.8, -3.4 }, { 5.6, 6.8, 8.6, -3.4 }, { 6.6, 8, 10, -3.4 } }, { tones = STONE })
		local high = hull(s, { { 6.6, 7.6, 9.6, -3.4 }, { 13.6, 7.2, 9.2, -3.4 }, { 14.6, 8.2, 10.2, -3.4 } }, { tones = PLASTER, timber = PLUMWOOD, belts = { 1, 3 } })
		brace(shape, high, "left", 3.8, 7, 11, 2, PLUMWOOD)
		local o = { x = -3.4, y = 14.4, height = 10, w = 7.8, d = 9.6, ridge = 12, along = "z", over = 1.4, lift = 1.3, curve = 1.6, rows = 6, tile = 2, open = { front = true, back = true }, seed = 6, thick = 0.3 }
		local point = Trowel.roof(s, o)
		Trowel.gable(s, o, point, "back", nil, 99)
		Trowel.gable(s, o, point, "front", nil, 1.5)
		crest(s, o, 0.9)
		local eye = facade(o, point, 16.2, 18.6)
		window(s, eye, 2.3, 2.4, { round = true, wide = 0.4 })
		entry(s, low("front", -0.2, 1.05), 2.9, 4.7)
		window(s, high("front", 0, 8), 3.4, 4, { wide = 0.46 })
		planter(shape, high("front", 0, 7.5) * CFrame.new(0, 0, 0.3), 4.4, dice)
		window(s, high("left", 0.4, 8.4), 2.2, 3.2, { sill = false })
		window(s, low("left", 0, 2.2), 2, 2.8)
		window(s, high("back", 0, 8.4), 2.4, 3.4, { bars = false })
		Trowel.bricks(shape, low("back", 0.6, 1.8), 6, 8)
		ivy(shape, low, "left", { v2(3, 0.8), v2(3.2, 3), v2(2.4, 5.4) }, 16, dice, LEAF.Jade)
		Trowel.bricks(shape, low("left", -2.4, 2), 6, 5)
		sign(s, arm(shape, high("front", -3.4, 12.4) * CFrame.Angles(0, -0.45, 0), 3), 0.4, 1.6, function(poly, dot)
			-- open book with a ribbon
			for _, way in ipairs({ -1, 1 }) do
				poly({ v2(0, 0.42), v2(way * 0.78, 0.56), v2(way * 0.78, -0.42), v2(0, -0.58) }, BREAD.dark)
				poly({ v2(0, 0.44), v2(way * 0.7, 0.62), v2(way * 0.7, -0.32), v2(0, -0.46) }, way < 0 and WHITE or PLASTER.mid, 1)
				for i = 0, 2 do
					poly({ v2(way * 0.14, 0.24 - i * 0.24), v2(way * 0.58, 0.34 - i * 0.24), v2(way * 0.58, 0.26 - i * 0.24), v2(way * 0.14, 0.16 - i * 0.24) }, rgb(140, 120, 180), 2)
				end
			end
			poly({ v2(0.24, 0.48), v2(0.4, 0.52), v2(0.4, -0.7), v2(0.32, -0.6), v2(0.24, -0.7) }, rgb(226, 72, 92), 3)
		end)
	end, crooked(-0.055, 0, 14, 10, v3(-0.7, 0, 0.3)))
	-- the low one leans away from it, on a crutch
	bend(s, function()
		local low = hull(s, { { 0, 7.6, 9, 3.6, 0.4 }, { 1, 6.8, 8.2, 3.6, 0.4 }, { 3.8, 6.8, 8.2, 3.6, 0.4 }, { 4.6, 7.8, 9.4, 3.6, 0.4 } }, { tones = STONE })
		local high = hull(s, { { 4.6, 7.4, 9, 3.6, 0.4 }, { 8.4, 7.4, 9, 3.6, 0.4 }, { 9.4, 8.4, 10, 3.6, 0.4 } }, { tones = PLASTER, timber = PLUMWOOD, belts = { 1, 3 } })
		local o = { x = 3.8, y = 9.2, z = 0.4, height = 8, w = 8, d = 9.4, ridge = 12, along = "z", over = 1.4, lift = 1.3, curve = 1.5, rows = 5, tile = 2, open = { front = true, back = true }, seed = 16, thick = 0.3 }
		local point = Trowel.roof(s, o)
		Trowel.gable(s, o, point, "back", nil, 99)
		Trowel.gable(s, o, point, "front", nil, 1.4)
		crest(s, o, 0.8)
		window(s, facade(o, point, 10.8, 13), 2, 2.1, { round = true, wide = 0.38 })
		window(s, low("front", 0, 1.3), 3.4, 2.4, { wide = 0.42 })
		for _, x in ipairs({ -1.6, 1.6 }) do
			window(s, high("front", x, 5.2), 1.9, 3)
		end
		window(s, high("right", 0, 5.2), 2.2, 2.9)
		window(s, high("back", 0, 5.3), 2.6, 2.7, { bars = false })
		for i, c in ipairs({ { 7.2, 3.4, 1.5, 2.6, 1.5 }, { 7.3, 0.6, 1.4, 2.4, 1 }, { 7.2, -2.4, 1.6, 3, 1.7 }, { 0.8, 4.8, 1.6, 1.5, 1.3 }, { 6.6, 4.9, 1.8, 1.5, 1.1 } }) do
			block(shape, Quarry.rectangle(c[3], c[4], c[1], c[2]), -0.2, c[5], { tones = STONE, bevel = 0.24, foot = 1.08, slope = v2((i % 3 - 1) * 0.05, 0.04) })
		end
		beam(shape, v3(8.4, 0, 3), v3(6.9, 5.6, 3), 0.8, 0.7, PLUMWOOD)
		lantern(s, CFrame.new(arm(shape, high("front", 3.4, 7.4), 1.6)), 0.85)
	end, crooked(0.05, 0, 9, 8, v3(0.8, 0, 0)))
	chimney(shape, CFrame.new(0.8, 13, -2) * CFrame.Angles(0, 0, -0.08), 7.4, 1.2, 9)
end)

---------------------------------------------------------------- Gable: flower shop with a skirt of tiles
Quarry.define("houseGable", function(s)
	local shape, dice = s.stone, Random.new(51)
	bend(s, function()
		local low = hull(s, { { 0, 11.4, 9.6 }, { 1, 10.4, 8.6 }, { 5.6, 10.4, 8.6 }, { 6.6, 11.8, 10 } }, { tones = STONE })
		local high = hull(s, { { 6.6, 11.6, 9.8 }, { 11.2, 11.2, 9.4 }, { 12.2, 12.4, 10.6 } }, { tones = PLASTER, timber = WOOD, belts = { 1, 3 }, post = 1 })
		brace(shape, high, "front", 4.7, 7, 11, 1.5, WOOD)
		brace(shape, high, "left", 3.8, 7, 11, 1.8, WOOD)
		local o = { y = 12.1, height = 10.6, w = 11.8, d = 9.8, ridge = 12.4, along = "z", over = 1.6, lift = 1.7, curve = 1.6, rows = 6, tile = 2.1, open = { front = true, back = true }, seed = 4, thick = 0.32 }
		local point = Trowel.roof(s, o)
		Trowel.gable(s, o, point, "back", nil, 99)
		Trowel.gable(s, o, point, "front", nil, 2)
		crest(s, o, 1.1)
		local rose = facade(o, point, 14.1, 17.1)
		window(s, rose, 3, 3, { round = true, wide = 0.46 })
		for i = -1, 1 do -- gold rays over it
			local out = v3(sin(i * 0.5), cos(i * 0.5), 0)
			local foot, side = v3(0, 1.5, 0.15) + out * 2.15, v3(out.Y, -out.X, 0) * 0.24
			face(shape, { rose * (foot - side), rose * (foot + out * (i == 0 and 1.9 or 1.2)), rose * (foot + side), rose * (foot - out * 0.3) }, i == 0 and GOLD.light or GOLD.top, rose * v3(0, 1, -5))
		end
		entry(s, low("front", 2.7, 1.05), 2.9, 4.7)
		window(s, low("front", -2.1, 1.9), 3.6, 3.2, { wide = 0.46 })
		for _, x in ipairs({ -2.7, 2.7 }) do
			window(s, high("front", x, 7.8), 2.7, 3.2)
			planter(shape, high("front", x, 7.3) * CFrame.new(0, 0, 0.2), 3.6, dice)
		end
		for _, side in ipairs({ "left", "right" }) do
			window(s, high(side, 0, 7.8), 2.4, 3.1, { sill = false })
			window(s, low(side, 1, 2.1), 2.2, 2.8, { bars = false })
		end
		footing(shape, 10.8, 9, -5.4, 4.6, 14)
		window(s, high("back", 0, 7.8), 2.8, 3.1, { bars = false })
		Trowel.bricks(shape, low("back", 1.6, 2), 7, 9)
		Trowel.bricks(shape, low("left", -2.4, 2), 6, 5)
		Trowel.bricks(shape, low("right", -2.4, 2), 6, 7)
		ivy(shape, low, "left", { v2(2.8, 0.8), v2(3.4, 3), v2(3, 5.4) }, 12, dice, LEAF.Jade)
		awning(s, low("front", -2.1, 6.1) * CFrame.new(0, 0, 0.1), 5.6, 2.2, 1, 5)
		for i = 0, 2 do -- buckets of flowers on steps
			local x, z, y = -4.6 + i * 1.7, 5.2, i == 1 and 0.9 or 0.3
			block(shape, outline(1.5, 1.4, 0.3, x, z), 0, y, { tones = WOOD, bevel = 0.12 })
			tower(shape, { { y, 0.42 }, { y + 0.9, 0.62 } }, { sides = 6, tones = SLATE, x = x, z = z })
			hedge(shape, CFrame.new(x, y + 0.8, z), 1.3, 1.15, dice)
		end
		chimney(shape, CFrame.new(3.4, 14.4, -2) * CFrame.Angles(0, 0, -0.08), 7.4, 1.15, 7)
		lantern(s, CFrame.new(arm(shape, low("front", 0.8, 5.5), 1.6)), 0.85)
		sign(s, arm(shape, high("front", -5.1, 10.6) * CFrame.Angles(0, -0.45, 0), 3), 0.4, 1.6, function(poly, dot)
			poly({ v2(-0.07, 0), v2(0.07, 0), v2(0.1, -0.86), v2(-0.04, -0.86) }, LEAF.Jade.top)
			poly({ v2(0.04, -0.7), v2(0.2, -0.36), v2(0.56, -0.32), v2(0.36, -0.64) }, LEAF.Jade.light)
			for i = 0, 4 do
				local a = i / 5 * TAU
				dot(sin(a) * 0.36, 0.22 + cos(a) * 0.36, 0.27, i % 2 == 0 and BLOOMS[1] or rgb(255, 160, 184), 1, 7)
			end
			dot(0, 0.22, 0.22, GOLD.light, 2, 7)
		end)
	end, crooked(0.03, 0.004, 12, 11, v3(0.9, 0, 0.8)))
end)

---------------------------------------------------------------- Mill: landmark of the west terrace
Quarry.define("houseMill", function(s)
	local shape = s.stone
	local at = tower(shape, { { 0, 6.4 }, { 1.2, 5.6 }, { 7.6, 4.9 }, { 8.4, 5.6 } }, { sides = 10, courses = true, seed = 2 })
	Trowel.band(shape, 8.2, 9, 6.6, 6.8, { sides = 10, tones = WOOD })
	local high = tower(shape, { { 8.6, 4.8 }, { 18, 3.9 }, { 19, 4.7 } }, { sides = 10, tones = PLASTER })
	for i = 0, 9 do
		local a = (i + 0.5) / 10 * TAU
		local out = v3(sin(a), 0, cos(a))
		beam(shape, out * 4.8 + v3(0, 8.8, 0), out * 3.95 + v3(0, 18, 0), 0.7, 0.6, WOOD, { flat = true, open = true })
	end
	local rail = {}
	for i = 0, 10 do
		local a = (i + 0.5) / 10 * TAU
		rail[i + 1] = v3(sin(a) * 6.3, 9, cos(a) * 6.3)
	end
	railing(shape, rail, 1.6, 2, STONE)
	local tip = hat(s, { y = 19.2, sides = 10, wall = 4.4, bend = v3(0, 0, -1.2), seed = 2, rows = { { 0, 5.9 }, { 1.4, 5.2 }, { 3.2, 4.3 }, { 5.2, 3 }, { 7.2, 1.5 }, { 9.4, 0.05 } } })
	Trowel.finial(shape, CFrame.new(tip - v3(0, 0.5, 0)), 3)
	entry(s, at(0, 1.25), 2.9, 4.9)
	for _, degrees in ipairs({ -72, 72 }) do
		window(s, at(degrees, 2.6), 1.8, 3)
	end
	for _, degrees in ipairs({ -36, 36, 108 }) do
		window(s, high(degrees, 10.4), 1.8, 3.2)
	end
	beam(shape, v3(0, 20.4, 3), v3(0, 20.4, 6.9), 1.7, 1.3, WOOD, { sides = 6 })
end)

Quarry.define("houseSails", function(s)
	for i = 0, 3 do
		local frame = CFrame.Angles(0, 0, i / 4 * TAU)
		beam(s.stone, frame * v3(0, 0, 0), frame * v3(0, 12, 0), 0.8, 0.45, WOOD, { open = true })
		for k = 0, 4 do
			local y = 2.6 + k * 2.2
			beam(s.stone, frame * v3(-0.3, y, 0), frame * v3(3.1, y, 0), 0.3, 0.3, WOOD, { flat = true })
		end
		beam(s.stone, frame * v3(3, 2.4, 0), frame * v3(3, 11.6, 0), 0.36, 0.36, GOLD, { flat = true })
		for k = 0, 3 do -- cloth in hard folds, one sheet per rung
			local y = 2.7 + k * 2.2
			for _, side in ipairs({ -1, 1 }) do
				local core = frame * v3(1.6, y, -side * 9)
				local a, b, c, d = frame * v3(0.3, y, side * 0.05), frame * v3(2.9, y, 0.3 + side * 0.05), frame * v3(2.9, y + 2, 0.3 + side * 0.05), frame * v3(0.3, y + 2, side * 0.05)
				face(s.coat, { a, b, c }, k % 2 == 0 and COAT.light or COAT.top, core)
				face(s.coat, { a, c, d }, k % 2 == 0 and COAT.top or COAT.mid, core)
			end
		end
	end
	beam(s.stone, v3(0, 0, -0.6), v3(0, 0, 0.9), 2.2, 1.8, GOLD, { sides = 8 })
	beam(s.stone, v3(0, 0, 0.9), v3(0, 0, 2.2), 1.3, 0.05, GOLD, { sides = 8 })
end)

---------------------------------------------------------------- between the houses
-- Pennants on a rope, 10 studs long, from (-5, 0, 0) to (5, 0, 0).
Quarry.define("houseBunting", function(s)
	local function rope(t)
		return v3((t - 0.5) * 10, -1.5 * (1 - (2 * t - 1) ^ 2), 0)
	end
	for i = 1, 9 do
		local a, b = rope((i - 1) / 9), rope(i / 9)
		beam(s.stone, a, b, 0.12, 0.12, WOOD, { flat = true, open = true })
		local target, tone = s.stone, i % 3 == 1 and GOLD or PLASTER
		if i % 3 == 0 then
			target, tone = s.coat, COAT
		end
		local p, q = a:Lerp(b, 0.12), a:Lerp(b, 0.88)
		local tip = (p + q) / 2 + v3(0, -1.25, 0.12)
		local fold = (p + q) / 2 + v3(0, 0, 0.12)
		for _, side in ipairs({ -1, 1 }) do
			local core = (p + q) / 2 - v3(0, 0, side * 5)
			face(target, { p, fold, tip }, tone.light, core)
			face(target, { fold, q, tip }, tone.mid, core)
		end
	end
end)

-- Curl of smoke over a chimney.
local STEAM = Trowel.tones(rgb(255, 252, 248), rgb(255, 246, 246), rgb(238, 226, 242), rgb(204, 194, 230), rgb(176, 168, 216))
Quarry.define("houseSmoke", function(s)
	local before, center
	for _, ring in ipairs({ { 0, 0, 0.3 }, { 0.1, 0.8, 0.75 }, { 0.6, 1.9, 0.62 }, { 0.7, 2.9, 1.15 }, { 0.1, 4.2, 1.35 }, { -0.5, 5.4, 0.9 }, { -0.1, 6.3, 1 }, { 1, 7.2, 1.05 }, { 2.3, 7.6, 0.6 }, { 3.4, 7.5, 0.05 } }) do
		local at, row = v3(ring[1], ring[2], 0), {}
		local along = center and (at - center).Unit or Vector3.yAxis
		local side = along:Cross(Vector3.zAxis).Unit
		for i = 1, 7 do
			local a = i / 7 * TAU
			row[i] = at + (side * cos(a) + Vector3.zAxis * sin(a)) * ring[3]
		end
		if before then
			for i = 1, 7 do
				local j = i % 7 + 1
				facet(s.stone, { before[i], before[j], row[j], row[i] }, (at + center) / 2, STEAM)
			end
		end
		before, center = row, at
	end
end)

---------------------------------------------------------------- the town
-- where the smoke leaves, in studs of the drawing
local FLUES = { Tall = v3(-4.6, 29.4, -2), Wide = v3(9, 21.4, -0.6), Round = v3(-1.8, 23.8, -4.2), Baker = v3(-6.8, 19.2, -2.2), Crooked = v3(1.4, 22.2, -2), Gable = v3(5, 23.6, -1.8) }
-- light tints of the walls, so that copies of a style differ
local WALLS = { Cream = WHITE, Rose = rgb(255, 236, 232), Sky = rgb(232, 240, 255), Mint = rgb(236, 250, 236), Honey = rgb(255, 244, 216) }

-- ropes of pennants between neighbours
local town, ropes = Plan.Houses, {}
for _, rope in ipairs(town.Ropes) do
	local a, b = town.List[rope[1]], town.List[rope[2]]
	local from = Plan.frame(a) * (v3(town.Footprint[a.Style].X / 2, rope[3], 3) * a.Size)
	local to = Plan.frame(b) * (v3(-town.Footprint[b.Style].X / 2, rope[4], 3) * b.Size)
	local side = (to - from).Unit
	local out = side:Cross(Vector3.yAxis).Unit
	table.insert(ropes, { "houseBunting", CFrame.fromMatrix((from + to) / 2, side, out:Cross(side), out), { scale = (to - from).Magnitude / 10, coat = Trowel.Coats[rope[5]] } })
end
Quarry.join("houseRopes", ropes)

function Houses.build(set, base, plan)
	for _, house in ipairs(town.List) do
		local frame, coat = base * plan.frame(house), Trowel.Coats[house.Coat]
		local parts = set:add("house" .. house.Style, frame, { scale = house.Size, coat = coat, glow = Trowel.Window, shadow = true })
		if not parts then
			return false
		end
		parts.stone.Color = WALLS[house.Walls]
		if house.Style == "Mill" then
			set:add("houseSails", frame * CFrame.new(v3(0, 20.4, 7.2) * house.Size) * CFrame.Angles(-0.06, 0, 0), { scale = house.Size, coat = coat, spin = 0.22, shadow = true })
		elseif house.Smoke then
			set:add("houseSmoke", frame * CFrame.new(FLUES[house.Style] * house.Size), { scale = house.Size, bob = 0.35 })
		end
	end
	set:add("houseRopes", base)
	return true
end

return Houses
