--!optimize 2
-- Second box of brushes: hard-edged shapes the elements and the classes build their
-- drawings from. Flat shapes live in the XY plane and look towards -Z (smaller z = in
-- front), like those of Forge. Outlines are lists of x, y pairs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MeshKit = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("MeshKit"))
local Forge = require(script.Parent:WaitForChild("Forge"))

local Brush = {}

local v3, v2 = Vector3.new, Vector2.new
local sin, cos = math.sin, math.cos
local TAU = math.pi * 2

---------------------------------------------------------------- placing
function Brush.mirror(shape, draw) -- the same on both sides of the Y axis
	draw(shape)
	shape:at(CFrame.new(), draw, v3(-1, 1, 1))
end

function Brush.twoFaced(shape, draw) -- the same from behind, for pieces worn on the body
	draw(shape)
	shape:at(CFrame.new(), draw, v3(1, 1, -1))
end

-- Runs draw(shape) with +Y pointing away from the centre, `radius` from it. 0 = up, clockwise.
function Brush.out(shape, angle, radius, draw)
	shape:at(CFrame.Angles(0, 0, -angle) * CFrame.new(0, radius, 0), draw)
end

-- Page 1 is the right piece, page 2 its mirror image.
function Brush.pair(draw, flat)
	return { frames = 2, flat = flat, draw = function(shape, c, k)
		shape:at(CFrame.new(), function()
			draw(shape, c)
		end, v3(k == 0 and 1 or -1, 1, 1))
	end }
end

---------------------------------------------------------------- flat shapes
-- Outline seen whole from its middle, filled; `grow` studs larger all around.
function Brush.fill(shape, list, z, color, grow)
	local points, middle, area = {}, Vector2.zero, 0
	for i = 1, #list, 2 do
		points[(i + 1) / 2] = v2(list[i], list[i + 1])
	end
	local n = #points
	for i, p in ipairs(points) do
		middle += p / n
		local q = points[i % n + 1]
		area += p.X * q.Y - q.X * p.Y
	end
	grow = (grow or 0) * (area < 0 and 1 or -1)
	local ids, center = {}, shape:point(v3(middle.X, middle.Y, z))
	for i, p in ipairs(points) do
		if grow ~= 0 then
			local e1, e2 = (p - points[(i - 2) % n + 1]).Unit, (points[i % n + 1] - p).Unit
			local n1, n2 = v2(-e1.Y, e1.X), v2(-e2.Y, e2.X)
			p += (n1 + n2) / math.max(1 + n1:Dot(n2), 0.35) * grow
		end
		ids[i] = shape:point(v3(p.X, p.Y, z))
	end
	for i = 1, n do
		shape:tri(center, ids[i], ids[i % n + 1], color)
	end
end

function Brush.line(shape, a, b, width, z, color)
	local along = (b - a).Unit
	local side, d = v3(-along.Y, along.X, 0) * width / 2, v3(0, 0, z)
	shape:quad(shape:point(a - side + d), shape:point(b - side + d), shape:point(b + side + d), shape:point(a + side + d), color)
end

-- Bolt with sharp corners through `points` (Vector3), narrowing to its end.
-- layers = { { color, add = 0, size = 1 }, ... }, back to front.
function Brush.zig(shape, points, width, z, layers)
	local n = #points
	for depth, layer in ipairs(layers) do
		local before
		for i, at in ipairs(points) do
			local e1 = i > 1 and (at - points[i - 1]).Unit or (points[2] - at).Unit
			local e2 = i < n and (points[i + 1] - at).Unit or e1
			local n1, n2 = v3(-e1.Y, e1.X, 0), v3(-e2.Y, e2.X, 0)
			local wide = width * (layer.size or 1) * (1 - (i - 1) / (n - 1)) + (layer.add or 0)
			local side = (n1 + n2) / math.max(1 + n1:Dot(n2), 0.5) * wide
			local spot = at + v3(0, 0, z - depth * 0.04) + e2 * (i == n and (layer.add or 0) * 2.5 or 0)
			local row = { shape:point(spot + side), shape:point(spot - side) }
			if before then
				shape:quad(before[1], before[2], row[2], row[1], layer[1])
			end
			before = row
		end
	end
end

-- Part of a ring between two angles.
function Brush.arc(shape, inner, outer, from, to, z, color, segments)
	local before
	segments = segments or 24
	for i = 0, segments do
		local a = from + (to - from) * i / segments
		local dir = v3(sin(a), cos(a), 0)
		local row = { shape:point(dir * inner + v3(0, 0, z)), shape:point(dir * outer + v3(0, 0, z)) }
		if before then
			shape:quad(before[1], before[2], row[2], row[1], color)
		end
		before = row
	end
end

-- Nested rings: list of { inner, outer, color }, each a little in front of the last.
function Brush.rings(shape, z, list, segments)
	for i, ring in ipairs(list) do
		Forge.disc(shape, ring[1], ring[2], z - i * 0.04, ring[3], segments or 56)
	end
end

function Brush.spot(shape, x, y, radius, z, color, segments)
	shape:at(CFrame.new(x, y, z), function()
		Forge.disc(shape, 0, radius, 0, color, segments or 18)
	end)
end

function Brush.star(shape, x, y, size, z, c)
	Forge.glint(shape, v3(x, y, z), size, { c.light, c.white })
end

---------------------------------------------------------------- armour plate that looks towards -Z, any outline
-- o = { face, edge, line, trim, round, thick }
function Brush.plate(shape, c, list, z, o)
	local outline = {}
	for i = 1, #list, 2 do
		outline[(i + 1) / 2] = v2(-list[i], list[i + 1]) -- turned around below
	end
	if o.round then
		outline = MeshKit.smooth(outline, o.round == true and 5 or o.round)
	end
	shape:at(CFrame.new(0, 0, z) * CFrame.Angles(0, math.pi, 0), function()
		shape:plate(outline, { thick = o.thick or 0.3, bevel = 0.06, trim = o.trim or 0.15, face = o.face, edge = o.edge or c.main, border = o.line or c.light, oneSided = true })
	end)
end

---------------------------------------------------------------- runes
-- Strokes on a 1 x 1 square, chained points.
local RUNES = {
	{ { -0.3, -0.5, -0.3, 0.5, 0.3, 0.1, -0.3, -0.1 } }, { { 0, -0.5, 0, 0.5 }, { -0.35, 0.15, 0, 0.5, 0.35, 0.15 } },
	{ { -0.3, -0.5, -0.3, 0.5, 0.3, -0.5, 0.3, 0.5 } }, { { 0, -0.5, 0.32, 0, 0, 0.5, -0.32, 0, 0, -0.5 } },
	{ { -0.3, 0.5, 0.25, 0.15, -0.25, -0.1, 0.3, -0.5 } }, { { 0, -0.5, 0, 0.5 }, { -0.32, 0.4, 0.32, 0 } },
}
function Brush.rune(shape, index, at, turn, size, z, color)
	local c, s = cos(turn), sin(turn)
	for _, chain in ipairs(RUNES[index % #RUNES + 1]) do
		local before
		for i = 1, #chain, 2 do
			local x, y = chain[i] * size, chain[i + 1] * size
			local here = at + v3(x * c - y * s, x * s + y * c, 0)
			if before then
				local along = (here - before).Unit * size * 0.05
				Brush.line(shape, before - along, here + along, size * 0.15, z, color)
			end
			before = here
		end
	end
end

---------------------------------------------------------------- wings of skin
-- Right wing, both faces. o = { shoulder, wrist, root (where the skin meets the body),
--   tips = { finger tips, highest first }, bone = 0.2, fill, band (colours) }
function Brush.membrane(shape, c, o)
	local wrist, bone = o.wrist, o.bone or 0.2
	Brush.twoFaced(shape, function()
		local edge = {}
		local function scallop(a, b, deep)
			local pull = a:Lerp(b, 0.5):Lerp(wrist, deep)
			for i = 0, 7 do
				table.insert(edge, a:Lerp(pull, i / 8):Lerp(pull:Lerp(b, i / 8), i / 8))
			end
		end
		for i = 1, #o.tips - 1 do
			scallop(o.tips[i], o.tips[i + 1], 0.32)
		end
		scallop(o.tips[#o.tips], o.root, 0.3)
		table.insert(edge, o.root)
		table.insert(edge, o.shoulder)
		for depth, layer in ipairs({ { 1, c.dark, 0.16 }, { 1, o.band or c.main, 0 }, { 0.86, o.fill or c.deep, 0 }, { 0.5, c.dark, 0 } }) do
			local center, before = shape:point(wrist - v3(0, 0, 0.01 * depth)), nil
			for _, at in ipairs(edge) do
				local out = at - wrist
				local here = shape:point(wrist + out * layer[1] + (out.Magnitude > 0 and out.Unit * layer[3] or out) - v3(0, 0, 0.01 * depth))
				if before then
					shape:tri(center, before, here, layer[2])
				end
				before = here
			end
		end
		for _, line in ipairs({ { c.dark, bone + 0.09, -0.06 }, { c.main, bone, -0.08 }, { c.light, bone * 0.5, -0.1 } }) do
			local function limb(a, b, sag, from, to)
				local middle = a:Lerp(b, 0.5) + v3(-(b - a).Y, (b - a).X, 0) * sag
				Forge.stroke(shape, Forge.bezier({ a, middle, b }), function(s)
					return line[2] * (from + (to - from) * s)
				end, 6, line[3], line[1])
			end
			limb(o.shoulder, wrist, -0.12, 1.5, 1.2)
			for i, tip in ipairs(o.tips) do
				limb(wrist, tip, 0.1 - i * 0.02, 1, 0.1)
			end
		end
		shape:at(CFrame.new(wrist) * CFrame.Angles(0, 0, 0.2), function() -- claw of the thumb
			for i, layer in ipairs({ { c.dark, 0.08 }, { c.light, 0 }, { c.white, -bone * 0.4 } }) do
				Forge.stroke(shape, Forge.bezier({ v3(0, -0.1, 0), v3(0.1, bone * 4, 0), v3(-bone * 3, bone * 6, 0) }), function(s)
					return math.max(bone * 1.2 * (1 - s) + layer[2], 0.01)
				end, 5, -0.1 - i * 0.02, layer[1])
			end
		end)
	end)
end

---------------------------------------------------------------- the aura of an element
-- Like Forge.aura, but the tongues are the element's own: `tongue` for the tall row
-- behind and `front` for the hotter one, both called as (shape, c, long, wide, k, i).
-- o = { height, spread, tongues, width, lean, feet, fan (degrees the outer ones open), seed,
--   still = true when it stands like crystal, still pieces only breathe }
function Brush.aura(shape, c, k, o, e)
	local dice = Random.new(o.seed or 5)
	local function tongue(draw, x, y, z, long, wide, tilt, phase, i)
		local life = (k + phase) % 1
		local breath = o.still and 0.96 + 0.05 * sin(life * TAU) or 0.88 + 0.16 * sin(life * TAU)
		shape:at(CFrame.new(x, y, z) * CFrame.Angles(0, 0, -tilt), function()
			draw(shape, c, long * breath, wide, life, i)
		end)
	end
	for row = 1, 2 do
		local draw = row == 1 and (o.tongue or e.ray) or o.front or e.ray
		for i = 1, o.tongues do
			local u = (i - 0.5) / o.tongues * 2 - 1
			if row == 2 then
				u = u * 0.86 + 0.5 / o.tongues
			end
			local share = (1 - 0.45 * math.abs(u) ^ 1.6) * dice:NextNumber(0.78, 1.14) * (row == 1 and 1 or 0.58)
			local wide = o.width * dice:NextNumber(0.8, 1.2) * (row == 1 and 1 or 0.72)
			tongue(draw, u * o.spread, -0.3, 4.3 - row * 0.8 - (i % 4) * 0.12, o.height * share, wide, u * math.rad(o.fan or 14), dice:NextNumber(), i + row * 20)
		end
	end
	for i = 1, o.feet do -- low ones in front of him, higher at the sides
		local u = ((i - 0.5) / o.feet * 2 - 1) * 1.15
		local a = u * 1.35
		local tall = (1 + 3.2 * u * u) * dice:NextNumber(0.8, 1.2) * o.height / 16
		tongue(o.front or e.ray, sin(a) * o.spread * 1.02, -0.25, -cos(a) * o.spread * 0.62, tall, 0.22 + tall * 0.14, u * 0.35, dice:NextNumber(), i + 50)
	end
end

return Brush
