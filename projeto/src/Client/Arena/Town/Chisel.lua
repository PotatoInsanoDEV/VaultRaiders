--!optimize 2
-- Finer brushes for the monuments of the city. They take the tones of Trowel.
--
--   turned(shape, rings, o)                   lathe work around Y through { { y, radius, flute = 0..0.2, tones =, core = }, ... };
--                                             o = { sides = 12, tones, frame, stretch, top, bottom }. `core` is the height of the
--                                             point inside the solid, for steps that look straight up (-50) or down (50)
--   hoop(shape, frame, section, o)            ring in the XY plane of the frame; section = closed outline { { radius, z, tones }, ... },
--                                             o = { count = 32, tones, from, to (degrees), reach = function(degrees) -> added radius }
--   horn(shape, path, radii, tones, o)        curved, pointed limb; o = { sides = 5, flat = 1 (thickness), normal }
--   leaf(shape, root, belly, tip, wide, out, tones)   folded petal, `out` = the side its ridge looks to
--   feather(shape, root, tip, wide, out, tones, back) flat blade with a ridge
--   wing(shape, frame, side, o)               fan of feathers from the frame, side = -1 | 1; o = { count = 5, length, wide, from, to, tones, tip }
--   star(shape, frame, points, outer, inner, height, tones, long)   raised star with cut facets, `long` = reach of the four main points
--   gem(shape, frame, radius, height, colors)         cut stone lying on the frame
--   circle(radius, corners, turn) -> outline          Vector2 list
--   swag(s, a, b, sag, deep, front)           cloth hanging between two points, gold hem
--   Chisel.Gold                               brighter gold than Trowel.Gold, for landmarks
--   within(s, frame, draw)                    draws on all layers around the frame

local Quarry = require(script.Parent.Parent:WaitForChild("Quarry"))
local Trowel = require(script.Parent:WaitForChild("Trowel"))

local Chisel = {}

local v3, v2 = Vector3.new, Vector2.new
local sin, cos, rad = math.sin, math.cos, math.rad
local face, facet = Quarry.face, Trowel.facet
local STONE, COAT = Trowel.Stone, Trowel.Coat
local GOLD = Trowel.tones(Color3.fromRGB(255, 244, 186), Color3.fromRGB(252, 208, 104), Color3.fromRGB(236, 172, 74), Color3.fromRGB(192, 118, 62), Color3.fromRGB(126, 72, 60))
Chisel.Gold = GOLD
local TAU = math.pi * 2

function Chisel.within(s, frame, draw)
	local first = {}
	for layer, shape in pairs(s) do
		first[layer] = #shape.points + 1
	end
	draw()
	for layer, shape in pairs(s) do
		for i = first[layer], #shape.points do
			shape.points[i] = frame * shape.points[i]
		end
	end
end

function Chisel.turned(shape, rings, o)
	o = o or {}
	local sides, frame, stretch = o.sides or 12, o.frame or CFrame.new(), o.stretch or Vector3.one
	local rows = {}
	for r, ring in ipairs(rings) do
		rows[r] = {}
		for i = 1, sides do
			local a = (i - 0.5) / sides * TAU
			local reach = ring[2] * (1 + (i % 2 == 0 and 1 or -1) * (ring.flute or 0))
			rows[r][i] = frame * (v3(sin(a) * reach, ring[1], cos(a) * reach) * stretch)
		end
	end
	for r = 1, #rings - 1 do
		local core = frame * (v3(0, rings[r].core or (rings[r][1] + rings[r + 1][1]) / 2, 0) * stretch)
		for i = 1, sides do
			local j = i % sides + 1
			facet(shape, { rows[r][i], rows[r][j], rows[r + 1][j], rows[r + 1][i] }, core, rings[r].tones or o.tones)
		end
	end
	local middle = frame * v3(0, (rings[1][1] + rings[#rings][1]) / 2 * stretch.Y, 0)
	if o.top then
		facet(shape, rows[#rows], middle, rings[#rings].tones or o.tones)
	end
	if o.bottom then
		facet(shape, rows[1], middle, o.tones)
	end
	return rows
end

function Chisel.hoop(shape, frame, section, o)
	o = o or {}
	local count, from, to = o.count or 32, o.from or 0, o.to or 360
	local middle = Vector2.zero
	for _, p in ipairs(section) do
		middle += v2(p[1], p[2]) / #section
	end
	local rows = {}
	for i = 0, count do
		local degrees = from + (to - from) * i / count
		local out, add = v3(cos(rad(degrees)), sin(rad(degrees)), 0), o.reach and o.reach(degrees) or 0
		rows[i] = { core = frame * (out * (middle.X + add) + v3(0, 0, middle.Y)) }
		for k, p in ipairs(section) do
			rows[i][k] = frame * (out * (p[1] + add) + v3(0, 0, p[2]))
		end
	end
	for i = 1, count do
		local a, b = rows[i - 1], rows[i]
		for k, p in ipairs(section) do
			local n = k % #section + 1
			facet(shape, { a[k], b[k], b[n], a[n] }, (a.core + b.core) / 2, p[3] or o.tones or GOLD)
		end
	end
end

function Chisel.horn(shape, path, radii, tones, o)
	o = o or {}
	local sides, before = o.sides or 5, nil
	for i, at in ipairs(path) do
		local along = ((path[i + 1] or at) - (path[i - 1] or at)).Unit
		local side = along:Cross(o.normal or (math.abs(along.Y) > 0.95 and Vector3.zAxis or Vector3.yAxis)).Unit
		local up = side:Cross(along).Unit
		local row = { at = at }
		for k = 1, sides do
			local a = (k - 0.5) / sides * TAU
			row[k] = at + side * cos(a) * radii[i] + up * sin(a) * radii[i] * (o.flat or 1)
		end
		if before then
			for k = 1, sides do
				local n = k % sides + 1
				facet(shape, { before[k], before[n], row[n], row[k] }, (before.at + at) / 2, tones)
			end
		end
		before = row
	end
end

function Chisel.leaf(shape, root, belly, tip, wide, out, tones)
	local side = (tip - root):Cross(out).Unit * wide / 2
	local a, b, ridge = belly - side, belly + side, belly + out.Unit * wide * 0.22
	local inside, outside = belly - out.Unit * 9, belly + out.Unit * 9
	for _, list in ipairs({ { root, a, ridge }, { root, b, ridge }, { a, tip, ridge }, { b, tip, ridge } }) do
		facet(shape, list, inside, tones)
	end
	facet(shape, { root, a, b }, outside, tones)
	facet(shape, { a, b, tip }, outside, tones)
end

function Chisel.feather(shape, root, tip, wide, out, tones, back)
	local along = tip - root
	local side = along:Cross(out).Unit * wide / 2
	side = side.Y < 0 and -side or side
	local belly = root + along * 0.62
	local ridge, behind, before = belly + out * wide * 0.16, belly + out * 50, belly - out * 50
	face(shape, { root, belly + side, tip, ridge }, tones.light, before)
	face(shape, { root, belly - side * 0.8, tip, ridge }, tones.mid, before)
	if back ~= false then
		face(shape, { root, belly + side, tip, belly - side * 0.8 }, tones.dark, behind)
	end
end

function Chisel.wing(shape, frame, side, o)
	local count = o.count or 5
	for i = 0, count - 1 do
		local t = i / math.max(count - 1, 1)
		local a = rad(o.from + (o.to - o.from) * t)
		local long = o.length * (1 - 0.46 * t)
		local out = v3(cos(a) * side, sin(a), 0)
		-- the shorter feathers lie in front of the longer ones
		local root = v3(side * o.length * 0.03 * i, -o.length * 0.05 * i, i * 0.06 * o.wide)
		local tones = i % 2 == 1 and o.tip or o.tones or STONE
		Chisel.feather(shape, frame * root, frame * (root + out * long), o.wide * (1 - 0.3 * t), frame.ZVector, tones, o.back)
	end
end

function Chisel.star(shape, frame, points, outer, inner, height, tones, long)
	local core, peak = frame * v3(0, 0, -height), frame * v3(0, 0, height)
	local function at(i, r)
		local a = i / (points * 2) * TAU
		return frame * v3(sin(a) * r, cos(a) * r, 0)
	end
	for i = 0, points - 1 do
		local reach = long and i % (points / 4) == 0 and long or outer
		facet(shape, { peak, at(i * 2, reach), at(i * 2 + 1, inner) }, core, tones or GOLD)
		facet(shape, { peak, at(i * 2, reach), at(i * 2 - 1, inner) }, core, tones or GOLD)
	end
end

function Chisel.circle(radius, corners, turn)
	local list = {}
	for i = 0, corners - 1 do
		local a = (i + (turn or 0)) / corners * TAU
		list[i + 1] = v2(sin(a) * radius, cos(a) * radius)
	end
	return list
end

-- colors = { bright, middle, deep, table }
function Chisel.gem(shape, frame, radius, height, colors)
	local core, low, high = frame * v3(0, 0, -height), {}, {}
	for i = 0, 5 do
		local a = i / 6 * TAU
		low[i + 1] = frame * v3(sin(a) * radius, cos(a) * radius, 0)
		high[i + 1] = frame * v3(sin(a) * radius * 0.5, cos(a) * radius * 0.5, height)
	end
	for i = 1, 6 do
		local j = i % 6 + 1
		face(shape, { low[i], low[j], high[j], high[i] }, (i == 6 or i == 5) and colors[1] or (i == 2 or i == 3) and colors[3] or colors[2], core)
	end
	face(shape, high, colors[4], core)
end

function Chisel.swag(s, a, b, sag, deep, front)
	local steps, folds, rows = 9, 4, {}
	for i = 0, steps do
		local t = i / steps
		rows[i] = {}
		for k = 0, folds do
			local drop = 4 * t * (1 - t) * (sag + deep * k / folds) + k * 0.12
			rows[i][k] = a:Lerp(b, t) - v3(0, drop, 0) + front * ((k % 2) * 0.5 + 4 * t * (1 - t) * 0.5)
		end
	end
	for i = 1, steps do
		for k = 1, folds do
			local list = { rows[i - 1][k - 1], rows[i][k - 1], rows[i][k], rows[i - 1][k] }
			local target, color = s.coat, k % 2 == 1 and COAT.top or COAT.dark
			if k == folds then
				target, color = s.stone, i % 2 == 0 and GOLD.top or GOLD.mid
			end
			face(target, list, color, list[1] - front * 60)
			face(target, list, k == folds and GOLD.dark or COAT.mid, list[1] + front * 60)
		end
	end
end

return Chisel
