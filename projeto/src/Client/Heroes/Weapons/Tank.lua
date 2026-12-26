-- Tanque: a hammer, mace or morning star in the right hand and a shield on the
-- left forearm, growing from village junk to legendary relics.

local v2, v3, rad, rgb = Vector2.new, Vector3.new, math.rad, Color3.fromRGB
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)
-- turns a drawing made facing +Z (x sideways, y up) towards the front, +X
local FRONT = CFrame.fromMatrix(Vector3.zero, v3(0, 0, -1), v3(0, 1, 0), v3(1, 0, 0))

---------------------------------------------------------------- outlines (Vector2 lists, counter-clockwise)
local function circle(radius, count)
	local list = {}
	for i = 1, count do
		local a = i / count * math.pi * 2
		list[i] = v2(math.cos(a), math.sin(a)) * radius
	end
	return list
end

local function star(count, long, thin, short)
	local list = {}
	for i = 0, count * 2 - 1 do
		local a = i / (count * 2) * math.pi * 2
		local r = i % 2 == 1 and thin or (i % 4 == 0 and long or short or long)
		list[i + 1] = v2(-math.sin(a), math.cos(a)) * r
	end
	return list
end

local function box(half, corner, tall)
	local y = tall or half
	return { v2(half, -y + corner), v2(half, y - corner), v2(half - corner, y), v2(-half + corner, y), v2(-half, y - corner), v2(-half, -y + corner), v2(-half + corner, -y), v2(half - corner, -y) }
end

-- Outline of a shield from its right half, listed top to bottom; long edges are
-- split so that the bent shape stays smooth.
local function whole(half)
	local outline, list = {}, {}
	for i = 1, #half do
		if half[i].X > 0.001 then
			table.insert(outline, half[i] * v2(-1, 1))
		end
	end
	for i = #half, 1, -1 do
		table.insert(outline, half[i])
	end
	for i, a in ipairs(outline) do
		local b = outline[i % #outline + 1]
		local parts = math.max(1, math.ceil((b - a).Magnitude / 0.5))
		for k = 0, parts - 1 do
			table.insert(list, a:Lerp(b, k / parts))
		end
	end
	return list
end

local function inset(outline, distance)
	local result = {}
	for i, at in ipairs(outline) do
		local e1 = (at - outline[(i - 2) % #outline + 1]).Unit
		local e2 = (outline[i % #outline + 1] - at).Unit
		local n1, n2 = v2(-e1.Y, e1.X), v2(-e2.Y, e2.X)
		result[i] = at + (n1 + n2) / math.max(1 + n1:Dot(n2), 0.5) * distance
	end
	return result
end

---------------------------------------------------------------- relief
-- Stacks insets of an outline into a relief facing +Z, in hard colour bands.
-- row = { inset, z, color, glow = bool, scale = 1 }; the last one is closed.
-- o = { bend = depth lost per squared stud from the middle, shade = 0..1 darker at the bottom }
local function relief(h, hand, outline, rows, o)
	o = o or {}
	local low, high = math.huge, -math.huge
	for _, p in ipairs(outline) do
		low, high = math.min(low, p.Y), math.max(high, p.Y)
	end
	local function tone(color, y)
		return color:Lerp(BLACK, (o.shade or 0) * math.clamp((high - y) / (high - low), 0, 1))
	end
	local function ring(shape, row)
		local ids, flat = {}, row[1] == 0 and outline or inset(outline, row[1])
		for i, p in ipairs(flat) do
			p *= row.scale or 1
			ids[i] = shape:point(v3(p.X, p.Y, row[2] - (o.bend or 0) * (p.X * p.X + p.Y * p.Y * 0.35)))
		end
		return ids
	end
	local known, before = nil, nil
	for index, row in ipairs(rows) do
		local shape = row.glow and h.glow[hand] or h.solid[hand]
		local outer = index > 1 and (known == shape and before or ring(shape, rows[index - 1]))
		local inner = ring(shape, row)
		if outer then
			for i = 1, #inner do
				local j = i % #inner + 1
				local up, down = tone(row[3], shape.points[outer[i]].Y), tone(row[3], shape.points[outer[j]].Y)
				shape:quad(outer[i], outer[j], inner[j], inner[i], { up, down, down, up })
			end
		end
		known, before = shape, inner
	end
	local last = rows[#rows]
	local middle = known:point(v3(0, 0, last[2]))
	for i = 1, #before do
		known:tri(middle, before[i], before[i % #before + 1], tone(last[3], 0))
	end
end

-- The same drawing on both ends of the hammer: facing +X and facing -X.
local function twice(h, draw)
	h:at("Right", FRONT, draw)
	h:at("Right", FRONT * CFrame.Angles(0, math.pi, 0), draw)
end

local function lift(h, hand, z, draw)
	h:at(hand, CFrame.new(0, 0, z), draw)
end

---------------------------------------------------------------- shared pieces
-- Like h:plate, for things lying on the shield: only the visible side is drawn.
local function badge(h, outline, o)
	local c = h.c
	h[o.glow and "glow" or "solid"].Left:plate(outline, {
		thick = o.thick, bevel = o.bevel, trim = o.trim, face = o.face or c.core, edge = o.edge, border = o.line or (o.neon and c.core or c.guard),
		borderTo = o.neon and h.glow.Left or nil, oneSided = true,
	})
end

-- Shield body: front relief, a braced back and the arm straps. `middle` is where
-- its centre stands above the hand. o = { thick, bend, trim, neon, face, rim, line, dome, shade }
-- `emblem()` draws on it, z = 0 being the face.
local function shield(h, outline, middle, o, emblem)
	local c = h.c
	local thick, trim = o.thick or 0.2, o.trim or 0.12
	local face, rim, line = o.face or c.blade, o.rim or c.guard, o.line or c.guard:Lerp(WHITE, 0.35)
	local options = { bend = o.bend or 0.1, shade = o.shade or 0.4 }
	h:at("Left", CFrame.new(0.62 + thick / 2, middle, o.out or -0.35) * FRONT, function()
		local rows = { { 0, 0, line }, { 0.05, thick / 2, line }, { trim, thick / 2, rim }, { trim + 0.03, thick * 0.2, c.guardDark } }
		if o.neon then
			table.insert(rows, { trim + 0.1, thick * 0.2, c.core, glow = true })
			table.insert(rows, { trim + 0.13, thick * 0.28, c.coreLight, glow = true })
		end
		local at = rows[#rows][1] + 0.03
		table.insert(rows, { at, thick * 0.3, face:Lerp(BLACK, 0.35) })
		for _, step in ipairs({ 0.72, 0.4 }) do
			table.insert(rows, { at, thick * 0.3 + (o.dome or 0.14) * (1 - step * step), face, scale = step })
		end
		relief(h, "Left", outline, rows, options)
		h:at("Left", CFrame.Angles(0, math.pi, 0), function() -- back, seen by the player
			local mirrored = {}
			for i = #outline, 1, -1 do
				table.insert(mirrored, outline[i] * v2(-1, 1))
			end
			local back = { bend = -options.bend, shade = options.shade }
			local deep = c.guardDark:Lerp(BLACK, 0.45)
			local inner = { { 0, 0, line }, { 0.05, thick / 2, line }, { trim, thick / 2, rim }, { trim + 0.04, thick * 0.1, c.guardDark } }
			if o.neon then
				table.insert(inner, { trim + 0.09, thick * 0.12, c.core, glow = true })
			end
			table.insert(inner, { trim + 0.09, thick * 0.1, deep })
			table.insert(inner, { trim + 0.09, thick * 0.1, deep, scale = 0.6 })
			relief(h, "Left", mirrored, inner, { bend = -options.bend, shade = options.shade })
			badge(h, h.mirrored({ v2(0, -0.8), v2(0.2, -0.58), v2(0.13, 0), v2(0.2, 0.58), v2(0, 0.8) }), { thick = 0.2, bevel = 0.05, face = rim, edge = line })
			for _, y in ipairs({ -0.35, 0.35 }) do
				h:at("Left", CFrame.new(0, y, 0.1), function()
					badge(h, box(0.5, 0.05, 0.1), { thick = 0.3, bevel = 0.04, face = c.leather, edge = c.leather:Lerp(WHITE, 0.2) })
				end)
			end
		end)
		lift(h, "Left", thick * 0.3 + (o.dome or 0.14), emblem)
	end)
end

-- Reinforced shaft with rings, up to `top`.
local function shaft(h, top, radius, o)
	o = o or {}
	local c = h.c
	h:grip("Right", -0.85 - h.rank * 0.05, 0.7, { radius = radius * 1.05, pommel = 0.17 + h.rank * 0.014 })
	local rings = {}
	for i = 0, 5 do
		local y = 0.7 + (top - 0.7) * i / 5
		table.insert(rings, { y = y, w = radius * 1.8, d = radius * 1.8, r = 1, color = o.color or c.guardDark })
	end
	h.solid.Right:loft(rings, { segments = 8 })
	for _, y in ipairs(o.rings or { 0.75, top - 0.15 }) do
		h.solid.Right:loft({ { y = y - 0.09, w = radius * 2, d = radius * 2, r = 1, color = c.guard }, { y = y - 0.04, w = radius * 3.1, d = radius * 3.1, r = 1, color = c.guard }, { y = y + 0.04, w = radius * 3.1, d = radius * 3.1, r = 1, color = c.guard:Lerp(WHITE, 0.3) }, { y = y + 0.09, w = radius * 2, d = radius * 2, r = 1, color = c.guard } }, { segments = 10 })
	end
end

local function head(h, y, size, draw)
	h:at("Right", CFrame.new(0, y, 0), draw, Vector3.one * size)
end

-- Curved horn or crystal inside the XY plane of the current space.
local function horn(h, hand, path, width, root, tip, o)
	o = o or {}
	h[o.glow and "glow" or "solid"][hand]:lock({ path = path, width = width, thick = o.thick or width * 0.75, root = root, tip = tip, shade = o.shade or root:Lerp(BLACK, 0.4), normal = o.normal or v3(0, 0, 1), start = o.start or 1, taper = o.taper or 1.4, steps = o.steps or 6 })
end

---------------------------------------------------------------- the twelve sets
local sets = {}

-- Bands of a hammer half: neck, glowing slit, thick collar, striking face.
local function halfHead(length, c, o)
	o = o or {}
	local main, rim, line = o.main or c.blade, o.rim or c.guard, o.line or c.guard:Lerp(WHITE, 0.4)
	local rows = { { 0.06, 0, c.guardDark }, { 0.06, length * 0.12, c.guardDark }, { 0, length * 0.14, line }, { 0, length * 0.46, main }, { -0.08, length * 0.5, line }, { -0.12, length * 0.56, rim }, { -0.12, length * 0.9, rim }, { -0.02, length, line }, { 0.09, length, line }, { 0.12, length * 0.93, c.guardDark } }
	if o.neon then
		table.insert(rows, { 0.18, length * 0.93, c.core, glow = true })
		table.insert(rows, { 0.22, length * 0.95, c.coreLight, glow = true })
	end
	table.insert(rows, { 0.26, length * 0.95, o.face or main })
	table.insert(rows, { 0.26, length * 1.02, o.face or main, scale = 0.5 })
	return rows
end

function sets.RustySword(h) -- club with a rusty lump and bent nails; cracked plank buckler
	local c = h.c
	local wood = rgb(122, 82, 54)
	shaft(h, 2.2, 0.12, { color = wood, rings = { 1.9 } })
	h.solid.Right:loft({ { y = 1.95, w = 0.42, d = 0.42, r = 0.9, color = c.guardDark }, { y = 2.1, w = 0.8, d = 0.74, r = 0.8, x = 0.03, color = c.guard }, { y = 2.45, w = 0.92, d = 0.86, r = 0.7, color = c.guard }, { y = 2.5, w = 0.84, d = 0.78, r = 0.7, color = c.guardDark }, { y = 2.58, w = 0.88, d = 0.8, r = 0.7, x = -0.03, color = c.guard }, { y = 2.82, w = 0.62, d = 0.6, r = 0.8, color = c.guard:Lerp(WHITE, 0.2) } }, { segments = 9 })
	for i = 0, 8 do
		local a, y = i * 2.4, 2.18 + i % 3 * 0.24
		local out = v3(math.cos(a), 0, math.sin(a))
		horn(h, "Right", { out * 0.36 + v3(0, y, 0), out * 0.62 + v3(0, y, 0), out * 0.8 + v3(0, y + 0.16 * (i % 2 * 2 - 1), 0) }, 0.17, c.bladeDark, c.bladeLight, { normal = Vector3.yAxis, steps = 3, taper = 2 })
	end
	local rim = circle(0.98, 14)
	rim[3] *= 0.84
	rim[4] *= 0.93
	shield(h, rim, 0.45, { thick = 0.16, trim = 0.1, bend = 0.05, dome = 0.03, face = wood:Lerp(BLACK, 0.45), rim = c.guard, line = c.guard:Lerp(WHITE, 0.2) }, function()
		for i, x in ipairs({ -0.56, -0.19, 0.19, 0.56 }) do
			local top, low = 0.9 - math.abs(x) * 0.45, -0.88 + math.abs(x) * 0.45
			badge(h, { v2(x - 0.17, low), v2(x + 0.17, low + 0.06), v2(x + 0.17, top - 0.05 * i % 0.13), v2(x + 0.02, top - 0.08), v2(x - 0.17, top) }, { thick = 0.1, bevel = 0.03, face = wood:Lerp(BLACK, i % 2 * 0.15), edge = wood:Lerp(WHITE, 0.2) })
		end
		badge(h, { v2(-0.85, 0.2), v2(0.8, 0.34), v2(0.8, 0.5), v2(-0.85, 0.36) }, { thick = 0.16, bevel = 0.03, face = c.guard, edge = c.guard:Lerp(WHITE, 0.25) })
		relief(h, "Left", circle(0.32, 10), { { 0, 0, c.bladeDark }, { 0, 0.1, c.bladeDark }, { 0.06, 0.16, c.blade }, { 0.06, 0.26, c.blade, scale = 0.6 } })
	end)
end

-- Mace head: `count` flanges around a core, drawn from their outer half outline.
local function flanges(h, count, outline, o)
	for i = 0, count - 1 do
		h:at("Right", CFrame.Angles(0, i / count * math.pi * 2, 0), function()
			h:plate("Right", outline, o)
		end)
	end
end

function sets.IronSword(h) -- flanged iron mace; banded round shield
	local c = h.c
	shaft(h, 2.3, 0.12)
	h.solid.Right:loft({ { y = 2.1, w = 0.4, d = 0.4, r = 1, color = c.guardDark }, { y = 2.3, w = 0.62, d = 0.62, r = 1, color = c.guard }, { y = 2.95, w = 0.6, d = 0.6, r = 1, color = c.guard }, { y = 3.12, w = 0.36, d = 0.36, r = 1, color = c.bladeLight }, { y = 3.36, w = 0.06, d = 0.06, r = 1, color = c.bladeLight } }, { segments = 10 })
	flanges(h, 6, { v2(0.16, 2.14), v2(0.5, 2.26), v2(0.72, 2.56), v2(0.6, 2.92), v2(0.18, 3.12) }, { thick = 0.15, bevel = 0.05 })
	shield(h, circle(1.12, 20), 0.5, { bend = 0.12, face = c.blade, rim = c.guard }, function()
		badge(h, star(4, 0.98, 0.2), { thick = 0.16, bevel = 0.05, face = c.guard, edge = c.bladeLight })
		relief(h, "Left", circle(0.4, 14), { { 0, 0, c.guardDark }, { 0, 0.14, c.guard }, { 0.08, 0.17, c.bladeLight }, { 0.1, 0.13, c.guardDark }, { 0.1, 0.3, c.blade, scale = 0.6 } })
	end)
end

local HEATER = whole({ v2(0, 1.42), v2(1, 1.25), v2(1.06, 0.2), v2(0.72, -0.8), v2(0, -1.6) })

function sets.SoldierSword(h) -- crowned mace of the guard; heater shield with chevrons
	local c = h.c
	shaft(h, 2.4, 0.13, { rings = { 0.75, 1.5, 2.2 } })
	h.solid.Right:loft({ { y = 2.2, w = 0.4, d = 0.4, r = 1, color = c.guardDark }, { y = 2.36, w = 0.7, d = 0.7, r = 1, color = c.guard }, { y = 3.2, w = 0.7, d = 0.7, r = 1, color = c.guard }, { y = 3.34, w = 0.44, d = 0.44, r = 1, color = c.guard:Lerp(WHITE, 0.35) }, { y = 3.75, w = 0.05, d = 0.05, r = 1, color = c.bladeLight } }, { segments = 12 })
	flanges(h, 8, { v2(0.2, 2.26), v2(0.62, 2.24), v2(0.84, 2.5), v2(0.68, 2.76), v2(0.92, 3.1), v2(0.5, 3.24), v2(0.2, 3.3) }, { thick = 0.15, bevel = 0.05 })
	shield(h, HEATER, 0.55, { bend = 0.13, face = c.bladeDark }, function()
		for i = 0, 1 do
			local y = 0.5 - i * 0.62
			badge(h, { v2(0, y), v2(0.74 - i * 0.12, y - 0.42), v2(0.74 - i * 0.18, y - 0.16), v2(0, y + 0.28), v2(-0.74 + i * 0.18, y - 0.16), v2(-0.74 + i * 0.12, y - 0.42) }, { thick = 0.2, bevel = 0.05, face = c.guard, edge = c.guard:Lerp(WHITE, 0.4) })
		end
	end)
end

function sets.KnightBlade(h) -- flail with a sapphire heart; kite shield with a burning cross
	local c = h.c
	shaft(h, 2.7, 0.13, { rings = { 0.75, 1.6, 2.5 } })
	horn(h, "Right", { v3(0, 2.6, 0), v3(0, 3, 0), v3(0.1, 3.3, 0) }, 0.34, c.guard, c.guard:Lerp(WHITE, 0.4), { steps = 4 })
	local links = { v3(0.1, 2.75, 0), v3(0.36, 2.98, 0), v3(0.66, 3, 0), v3(0.92, 2.82, 0), v3(1.1, 2.55, 0) }
	for i, at in ipairs(links) do -- hanging chain
		local ahead = links[i + 1] or v3(1.2, 2.25, 0)
		h:at("Right", CFrame.lookAt(at, ahead) * CFrame.Angles(rad(-90), 0, 0) * CFrame.Angles(0, rad(i * 90), 0), function()
			h:plate("Right", box(0.13, 0.05, 0.19), { thick = 0.1, bevel = 0.03, trim = 0.04, face = BLACK, edge = c.bladeLight, line = c.blade })
		end)
	end
	local ball = v3(1.38, 1.9, 0)
	h:at("Right", CFrame.new(ball), function()
		h.solid.Right:loft({ { y = -0.6, w = 0.3, d = 0.3, r = 1, color = c.bladeDark }, { y = -0.42, w = 0.88, d = 0.88, r = 1, color = c.blade }, { y = -0.1, w = 1.2, d = 1.2, r = 1, color = c.blade }, { y = 0.1, w = 1.2, d = 1.2, r = 1, color = c.blade }, { y = 0.42, w = 0.88, d = 0.88, r = 1, color = c.bladeLight }, { y = 0.6, w = 0.3, d = 0.3, r = 1, color = c.bladeLight } }, { segments = 14 })
		h.glow.Right:loft({ { y = -0.07, w = 1.23, d = 1.23, r = 1, color = c.core }, { y = 0.07, w = 1.23, d = 1.23, r = 1, color = c.coreLight } }, { segments = 14, top = false, bottom = false })
		for i = 0, 11 do
			local y = 1 - (i + 0.5) / 6
			local a, flat = i * 2.4, math.sqrt(1 - y * y)
			local out = v3(math.cos(a) * flat, y, math.sin(a) * flat)
			horn(h, "Right", { out * 0.45, out * 0.75, out * 1.02 }, 0.32, c.guard, c.guard:Lerp(WHITE, 0.7), { steps = 3, normal = math.abs(y) > 0.8 and Vector3.xAxis or Vector3.yAxis, thick = 0.3, taper = 0.7 })
		end
	end)
	shield(h, whole({ v2(0, 1.6), v2(0.7, 1.35), v2(1.12, 0.9), v2(1.02, -0.2), v2(0.6, -1.15), v2(0, -1.95) }), 0.55, { bend = 0.14, face = c.core:Lerp(BLACK, 0.55), trim = 0.14 }, function()
		badge(h, h.mirrored({ v2(0, -1.55), v2(0.24, -1.2), v2(0.17, -0.06), v2(0.66, -0.12), v2(0.84, 0.14), v2(0.66, 0.4), v2(0.17, 0.34), v2(0.24, 1), v2(0, 1.24) }), { thick = 0.2, bevel = 0.04, trim = 0.05, neon = true, face = c.blade, edge = c.guard })
		h:gem("Left", 0, 0.14, 0.32, 0.4)
	end)
end

function sets.RedcliffSword(h) -- red war hammer with a beak; shield with the three cliffs
	local c = h.c
	local red = c.core:Lerp(BLACK, 0.5)
	shaft(h, 2.9, 0.14, { rings = { 0.75, 1.6, 2.35 } })
	head(h, 3, 1.05, function()
		h:at("Right", FRONT, function()
			relief(h, "Right", box(0.46, 0.14), halfHead(1.05, c, { main = c.guardDark, rim = red, line = c.guard, face = c.blade }))
		end)
		for _, side in ipairs({ -1, 1 }) do -- double beak
			horn(h, "Right", { v3(0.1, 0.12 * side, 0), v3(-0.6, 0.3 * side, 0), v3(-0.95, 0.16 * side, 0), v3(-1.25, -0.2 + 0.1 * side, 0) }, 0.5, c.guard, c.bladeLight, { thick = 0.5 })
		end
		h:plate("Right", { v2(-0.34, -0.5), v2(0.34, -0.5), v2(0.4, 0.5), v2(0, 1.05), v2(-0.4, 0.5) }, { thick = 1.02, bevel = 0.05, trim = 0.07, face = red, edge = c.guardDark })
		h:gem("Right", 0, 0.05, 0.3, 1.1)
	end)
	shield(h, whole({ v2(0, 1.36), v2(0.95, 1.2), v2(1.3, 1.5), v2(1.16, 0.1), v2(0.76, -0.95), v2(0, -1.75) }), 0.6, { bend = 0.12, face = red, trim = 0.15 }, function()
		badge(h, { v2(0.8, -0.2), v2(0.52, 0.42), v2(0.4, 0.2), v2(0, 0.95), v2(-0.4, 0.2), v2(-0.52, 0.42), v2(-0.8, -0.2), v2(-0.3, -0.34), v2(0, -1.2), v2(0.3, -0.34) }, { thick = 0.22, bevel = 0.05, trim = 0.05, face = c.guardDark, edge = c.guard })
		h:gem("Left", 0, 0.08, 0.3, 0.36)
	end)
end

function sets.FrostFang(h) -- burst of ice crystals; shield grown out of a snowflake
	local c = h.c
	shaft(h, 3, 0.14, { rings = { 0.75, 1.7, 2.5 } })
	head(h, 3.4, 1.25, function()
		h.glow.Right:loft({ { y = -0.5, w = 0.3, d = 0.3, r = 0.8, color = c.core }, { y = 0, w = 1, d = 1, r = 0.8, color = c.core }, { y = 0.5, w = 0.3, d = 0.3, r = 0.8, color = c.coreLight } }, { segments = 6 })
		for i = 0, 15 do
			local y = 1 - (i + 0.5) / 8
			local a, flat = i * 2.4, math.sqrt(1 - y * y)
			local out = v3(math.cos(a) * flat, y, math.sin(a) * flat)
			local long = i % 3 == 0 and 1.42 or i % 3 == 1 and 1 or 0.78
			horn(h, "Right", { out * 0.2, out * long * 0.75, out * long }, i % 3 == 0 and 0.52 or 0.42, c.core:Lerp(c.guard, i % 2 * 0.5 + 0.15), c.coreLight, { shade = c.guard, steps = 3, taper = 2.6, start = 0.6, thick = 0.44, normal = math.abs(y) > 0.8 and Vector3.xAxis or Vector3.yAxis })
		end
	end)
	shield(h, whole({ v2(0, 1.95), v2(0.5, 1.2), v2(0.95, 1.75), v2(1.02, 0.9), v2(1.42, 0.5), v2(1.02, 0.05), v2(1.18, -0.6), v2(0.6, -0.95), v2(0, -2) }), 0.55, { bend = 0.1, face = c.guard, rim = c.blade, line = WHITE, trim = 0.16, neon = true, dome = 0.24 }, function()
		for i = 0, 5 do
			h:at("Left", CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, rad(i * 60)), function()
				badge(h, { v2(0.05, 0.1), v2(0.05, 0.42), v2(0.24, 0.6), v2(0.05, 0.56), v2(0, 0.86), v2(-0.05, 0.56), v2(-0.24, 0.6), v2(-0.05, 0.42), v2(-0.05, 0.1) }, { thick = 0.18, bevel = 0.03, glow = true, face = c.coreLight, edge = c.core })
			end)
		end
		badge(h, circle(0.24, 6), { thick = 0.34, bevel = 0.08, face = c.blade, edge = WHITE })
	end)
end

-- Tongues of fire: dark, saturated and pale layers of the same flame.
local FLAME = { v2(0, -1), v2(0.5, -0.72), v2(0.72, -0.2), v2(0.6, 0.35), v2(0.44, 0.1), v2(0.36, 0.62), v2(0.14, 0.4), v2(0.04, 1.2), v2(-0.2, 0.5), v2(-0.36, 0.74), v2(-0.44, 0.16), v2(-0.64, 0.42), v2(-0.72, -0.2), v2(-0.5, -0.72) }
local function flame(h, hand, size, thick)
	for i, color in ipairs({ h.c.core:Lerp(BLACK, 0.25), h.c.core, h.c.coreLight }) do
		local list, k = {}, size * (1.25 - i * 0.28)
		for n, p in ipairs(FLAME) do
			list[n] = p * k + v2(0, -size * 0.14 * (i - 1))
		end
		h:plate(hand, list, { thick = thick + i * 0.07, bevel = 0.02, glow = true, face = color, edge = color })
	end
end

function sets.FlameEdge(h) -- furnace hammer trailing fire; shield shaped like a blaze
	local c = h.c
	shaft(h, 3.1, 0.15, { rings = { 0.75, 1.7, 2.45 } })
	head(h, 3.3, 1.05, function()
		h:at("Right", FRONT, function()
			relief(h, "Right", box(0.6, 0.18), halfHead(1.2, c, { neon = true, face = c.core:Lerp(BLACK, 0.45) }))
		end)
		h:plate("Right", { v2(-0.5, -0.66), v2(0.34, -0.66), v2(0.34, 0.66), v2(-0.2, 0.84), v2(-0.62, 0.5) }, { thick = 1.24, bevel = 0.1, trim = 0.07, neon = true, face = c.blade, edge = c.guard })
		h:at("Right", CFrame.new(-0.06, -0.06, 0), function()
			flame(h, "Right", 0.42, 1.22)
		end)
		for i, y in ipairs({ -0.45, -0.1, 0.28, 0.6 }) do -- fire streaming from the back
			for _, side in ipairs({ -1, 1 }) do
				local z, long = side * 0.26, 1.1 + i * 0.16
				horn(h, "Right", { v3(-0.35, y, z), v3(-0.35 - long * 0.5, y - 0.1, z * 1.6), v3(-0.35 - long * 0.7, y + 0.25, z * 1.2), v3(-0.5 - long, y + 0.5, z * 0.8) }, 0.46, i % 2 == 0 and c.core or c.guard, c.coreLight, { glow = i % 2 == 0, shade = c.core, taper = 1 })
			end
		end
	end)
	shield(h, whole({ v2(0, 2.15), v2(0.38, 1.2), v2(0.78, 1.75), v2(0.92, 0.95), v2(1.42, 1.3), v2(1.2, 0.5), v2(1.16, -0.35), v2(0.72, -1.2), v2(0, -1.85) }), 0.6, { neon = true, dome = 0.2 }, function()
		flame(h, "Left", 0.86, 0.1)
	end)
end

local BOLT = { v2(0.1, 1), v2(-0.34, 0.06), v2(-0.04, 0.06), v2(-0.22, -1), v2(0.36, 0.2), v2(0.06, 0.2), v2(0.42, 1) }
local function bolt(size)
	local list = {}
	for i, p in ipairs(BOLT) do
		list[i] = p * size
	end
	return list
end

function sets.StormCleaver(h) -- block of thunder; split hexagon joined by lightning
	local c = h.c
	shaft(h, 3.3, 0.16, { rings = { 0.75, 1.7, 2.5 } })
	head(h, 3.7, 1.12, function()
		twice(h, function()
			relief(h, "Right", box(0.68, 0.24), halfHead(1.35, c, { neon = true, main = c.bladeDark, rim = c.blade, line = c.bladeLight, face = c.guardDark }))
		end)
		h:plate("Right", { v2(-0.42, -0.86), v2(0.42, -0.86), v2(0.52, 0.8), v2(0.2, 1.02), v2(-0.2, 1.02), v2(-0.52, 0.8) }, { thick = 1.5, bevel = 0.1, trim = 0.08, neon = true, face = c.guardDark, edge = c.bladeLight })
		h:plate("Right", bolt(0.62), { thick = 1.62, bevel = 0.02, glow = true, face = c.coreLight, edge = c.core })
		for _, side in ipairs({ -1, 1 }) do -- lightning horns
			h:plate("Right", { v2(side * 0.34, 0.8), v2(side * 0.92, 0.94), v2(side * 0.8, 1.22), v2(side * 1.55, 1.75), v2(side * 0.6, 1.4), v2(side * 0.7, 1.16), v2(side * 0.2, 1.1) }, { thick = 0.28, bevel = 0.05, glow = true, face = c.core, edge = c.coreLight })
		end
	end)
	shield(h, whole({ v2(0, 1.55), v2(0.72, 1.9), v2(1.34, 1.2), v2(1.12, 0.5), v2(1.36, -0.5), v2(0.7, -1.7), v2(0, -2.1) }), 0.65, { neon = true, bend = 0.12, face = c.guardDark, rim = c.blade, line = c.bladeLight }, function()
		badge(h, bolt(1.36), { thick = 0.16, bevel = 0.03, face = c.blade, edge = c.bladeLight })
		badge(h, bolt(1.14), { thick = 0.26, bevel = 0.02, glow = true, face = c.coreLight, edge = c.core })
	end)
end

function sets.VoidReaper(h) -- a broken world held by claws; tower shield with an eye
	local c = h.c
	shaft(h, 3.4, 0.18, { rings = { 0.75, 1.8, 2.6 } })
	head(h, 4.3, 1.2, function()
		h.glow.Right:loft({ { y = -0.72, w = 0.4, d = 0.4, r = 1, color = c.core }, { y = -0.4, w = 1.26, d = 1.26, r = 1, color = c.core }, { y = 0, w = 1.5, d = 1.5, r = 1, color = c.coreLight }, { y = 0.4, w = 1.26, d = 1.26, r = 1, color = c.core }, { y = 0.72, w = 0.4, d = 0.4, r = 1, color = c.core } }, { segments = 14 })
		twice(h, function() -- the two halves drift apart around the core
			relief(h, "Right", { v2(0.86, -0.5), v2(1.02, 0.1), v2(0.8, 0.62), v2(0.36, 1.02), v2(-0.24, 0.92), v2(-0.78, 0.7), v2(-1, 0), v2(-0.74, -0.66), v2(-0.2, -1), v2(0.46, -0.86) }, {
				{ 0.1, 0.24, c.bladeDark }, { 0, 0.34, c.guard }, { -0.02, 0.62, c.blade }, { 0.06, 0.66, c.core, glow = true }, { 0.08, 0.72, c.core, glow = true }, { 0.04, 0.76, c.guard }, { 0.02, 1.2, c.blade }, { 0.16, 1.46, c.guard }, { 0.22, 1.46, c.core, glow = true }, { 0.27, 1.5, c.coreLight, glow = true }, { 0.32, 1.4, c.bladeDark }, { 0.32, 1.32, c.blade, scale = 0.62 }, { 0.32, 1.32, c.core, glow = true, scale = 0.56 }, { 0.32, 1.36, c.core, glow = true, scale = 0.4 }, { 0.32, 1.38, c.coreLight, glow = true, scale = 0.3 },
			})
		end)
		for i = 0, 3 do -- claws
			local a = rad(45 + i * 90)
			local out = v3(math.cos(a) * 0.5, 0, math.sin(a))
			horn(h, "Right", { v3(0, -1.1, 0), out * 1.4 + v3(0, -1.05, 0), out * 1.75 + v3(0, 0.3, 0), out * 0.7 + v3(0, 1.45, 0) }, 0.46, c.guard, c.coreLight, { normal = out, steps = 7 })
		end
		for i = 0, 4 do -- floating debris
			local a = i * 1.26 + 0.4
			horn(h, "Right", { v3(math.sin(a) * 1.5, 1.05 + i % 2 * 0.4, math.cos(a) * 0.9), v3(math.sin(a) * 1.6, 1.3 + i % 2 * 0.4, math.cos(a)), v3(math.sin(a) * 1.5, 1.6 + i % 2 * 0.5, math.cos(a) * 0.95) }, 0.3, c.guard, c.core, { steps = 3 })
		end
	end)
	shield(h, whole({ v2(0, 1.8), v2(0.6, 2.1), v2(1.3, 2.75), v2(1.22, 1.6), v2(1.56, 1.1), v2(1.24, 0.5), v2(1.42, -0.5), v2(0.96, -1.2), v2(0.8, -1.9), v2(0, -2.5) }), 0.4, { out = -0.6, neon = true, bend = 0.1, trim = 0.16, dome = 0.24 }, function()
		badge(h, { v2(0, -1), v2(0.44, -0.4), v2(0.72, 0.2), v2(0.44, 0.8), v2(0, 1.4), v2(-0.44, 0.8), v2(-0.72, 0.2), v2(-0.44, -0.4) }, { thick = 0.24, bevel = 0.05, trim = 0.09, face = BLACK, edge = c.guard, line = c.guard })
		badge(h, { v2(0, -0.66), v2(0.38, -0.12), v2(0.5, 0.2), v2(0.38, 0.52), v2(0, 1.06), v2(-0.38, 0.52), v2(-0.5, 0.2), v2(-0.38, -0.12) }, { thick = 0.3, bevel = 0.05, glow = true, face = c.core, edge = c.core })
		badge(h, { v2(0, -0.44), v2(0.15, 0.2), v2(0, 0.84), v2(-0.15, 0.2) }, { thick = 0.42, bevel = 0.03, face = BLACK, edge = c.bladeDark })
		for _, side in ipairs({ -1, 1 }) do
			local rise = side < 0 and 0.5 or 1 -- the one next to the face stays low
			horn(h, "Left", { v3(side * 0.6, 1.5, -0.1), v3(side * 1.5, 1.6 + rise * 0.1, 0.3), v3(side * 1.75, 1.6 + rise * 0.7, 0.25), v3(side * 1.4, 1.6 + rise * 1.35, 0.15) }, 0.42, c.guard, c.coreLight, { steps = 7 })
			horn(h, "Left", { v3(side * 0.7, -0.9, -0.1), v3(side * 1.3, -1.2, 0.25), v3(side * 1.3, -1.9, 0.25), v3(side * 0.8, -2.3, 0.1) }, 0.34, c.guard, c.coreLight, { steps = 6 })
		end
	end)
end

function sets.SolarBrand(h) -- drum of the sun; shield of rays
	local c = h.c
	local gold, deep = c.guard, c.guardDark
	shaft(h, 4, 0.19, { rings = { 0.75, 1.8, 2.7 }, color = deep })
	head(h, 4.6, 1.2, function()
		twice(h, function()
			relief(h, "Right", circle(0.86, 20), { { 0.1, 0, deep }, { 0.1, 0.2, deep }, { 0, 0.24, WHITE }, { 0, 0.62, c.blade }, { 0.06, 0.64, c.core, glow = true }, { 0.06, 0.78, c.core, glow = true }, { -0.06, 0.8, WHITE }, { -0.1, 0.88, gold }, { -0.1, 1.3, gold }, { 0, 1.42, WHITE }, { 0.12, 1.42, gold }, { 0.16, 1.34, deep }, { 0.24, 1.34, deep }, { 0.26, 1.36, c.core, glow = true }, { 0.36, 1.42, c.core, glow = true }, { 0.38, 1.44, c.coreLight, glow = true }, { 0.5, 1.48, c.coreLight, glow = true } })
			lift(h, "Right", 1.42, function()
				h:plate("Right", star(8, 0.5, 0.2, 0.36), { thick = 0.16, bevel = 0.05, face = gold, edge = WHITE })
			end)
			lift(h, "Right", 1.08, function() -- crown of rays around the striking face
				h:plate("Right", star(12, 1.66, 0.9, 1.34), { thick = 0.26, bevel = 0.08, face = gold, edge = c.bladeLight })
			end)
		end)
		h:plate("Right", star(8, 1.3, 0.62, 0.95), { thick = 1.5, bevel = 0.08, trim = 0.05, neon = true, face = deep, edge = gold })
		h:plate("Right", circle(0.36, 14), { thick = 1.7, bevel = 0.1, glow = true })
	end)
	shield(h, circle(1.36, 28), 0.4, { out = -0.6, neon = true, bend = 0, trim = 0.16, dome = 0.24, face = c.blade:Lerp(gold, 0.35), rim = gold, line = WHITE }, function()
		lift(h, "Left", -0.32, function()
			h:plate("Left", star(16, 2.3, 1.3, 1.8), { thick = 0.1, bevel = 0.06, face = gold, edge = c.bladeLight })
		end)
		badge(h, star(8, 1.1, 0.5, 0.8), { thick = 0.26, bevel = 0.07, face = gold, edge = WHITE })
		relief(h, "Left", circle(0.52, 18), { { 0, 0.05, deep }, { 0, 0.22, WHITE }, { 0.08, 0.26, gold }, { 0.1, 0.2, deep }, { 0.14, 0.2, c.core, glow = true }, { 0.16, 0.34, c.coreLight, glow = true, scale = 0.6 } })
	end)
end

function sets.DragonFury(h) -- the head of a dragon on a shaft; scaled shield with its eye
	local c = h.c
	local bone = rgb(214, 176, 128)
	shaft(h, 3.9, 0.21, { rings = { 0.75, 1.8, 2.8 } })
	head(h, 4.7, 1.25, function()
		h:plate("Right", { v2(-1, -0.7), v2(-0.1, -0.95), v2(0.3, -0.3), v2(0.9, -0.12), v2(1.7, -0.2), v2(2, 0.16), v2(1.84, 0.52), v2(1.1, 0.6), v2(0.62, 0.98), v2(-0.3, 1.1), v2(-1.05, 0.7) }, { thick = 1.14, bevel = 0.2, face = c.blade, edge = c.guard }) -- skull and upper jaw
		h:plate("Right", { v2(-0.7, -0.6), v2(-0.2, -1.2), v2(0.7, -1.16), v2(1.6, -0.94), v2(1.74, -0.66), v2(0.9, -0.76), v2(0.2, -0.6) }, { thick = 0.94, bevel = 0.14, face = c.blade, edge = c.guard }) -- lower jaw
		h:plate("Right", { v2(0.1, -0.7), v2(1, -0.72), v2(1.3, -0.46), v2(1, -0.14), v2(0.3, -0.16) }, { thick = 0.7, bevel = 0.12, glow = true, face = c.core, edge = c.coreLight }) -- fire in the mouth
		for _, side in ipairs({ -1, 1 }) do
			local z = side * 0.42
			h:plate("Right", { v2(0.2, 0.34), v2(0.92, 0.3), v2(1.05, 0.44), v2(0.3, 0.84), v2(-0.06, 0.76) }, { thick = 1.3, bevel = 0.06, face = c.guard, edge = bone })
			h:plate("Right", { v2(0.26, 0.38), v2(0.74, 0.36), v2(0.36, 0.62) }, { thick = 1.4, bevel = 0.02, glow = true, face = c.coreLight, edge = c.core })
			for i, x in ipairs({ 1.7, 1.36, 1.04, 0.74 }) do -- teeth
				horn(h, "Right", { v3(x, -0.12, z), v3(x, -0.3, z), v3(x - 0.06, -0.52 + i * 0.03, z) }, 0.2, bone, WHITE, { steps = 2 })
				horn(h, "Right", { v3(x - 0.16, -0.78, z * 0.9), v3(x - 0.16, -0.62, z * 0.9), v3(x - 0.12, -0.44, z * 0.9) }, 0.17, bone, WHITE, { steps = 2 })
			end
			horn(h, "Right", { v3(-0.1, 0.8, z), v3(-0.9, 1.3, side * 0.8), v3(-1.7, 1.1, side * 1.1), v3(-2.2, 1.9, side * 0.9) }, 0.56, bone, c.coreLight, { steps = 8, normal = v3(0, 1, 0), shade = c.guardDark })
			horn(h, "Right", { v3(-0.5, 0.2, z), v3(-1.1, 0.3, side * 0.9), v3(-1.6, 0, side * 1), v3(-1.9, 0.4, side * 0.9) }, 0.4, bone, c.coreLight, { steps = 6, normal = v3(0, 1, 0), shade = c.guardDark })
			horn(h, "Right", { v3(-0.4, -0.5, z), v3(-0.9, -0.6, side * 0.75), v3(-1.4, -0.9, side * 0.7) }, 0.34, c.guard, c.coreLight, { steps = 5, normal = v3(0, 1, 0) })
		end
		for i = 0, 3 do -- crest
			horn(h, "Right", { v3(0.5 - i * 0.4, 0.8 + i * 0.04, 0), v3(0.3 - i * 0.42, 1.3, 0), v3(-0.05 - i * 0.46, 1.6 - i * 0.12, 0) }, 0.36, c.guard, c.coreLight, { steps = 4, thick = 0.2 })
		end
	end)
	shield(h, whole({ v2(0, 2.2), v2(0.5, 1.9), v2(1, 2.5), v2(1.14, 1.75), v2(1.7, 1.8), v2(1.4, 1), v2(1.8, 0.5), v2(1.34, 0.1), v2(1.56, -0.7), v2(1.04, -0.95), v2(0.94, -1.8), v2(0.44, -1.8), v2(0, -2.6) }), 0.45, { out = -0.65, neon = true, bend = 0.1, trim = 0.15, dome = 0.2, thick = 0.24 }, function()
		for row = 0, 4 do -- overlapping scales
			local y, count = 1.3 - row * 0.52, row % 2 == 0 and 3 or 2
			for i = 0, count - 1 do
				local x = (i - (count - 1) / 2) * 0.62
				local s = 0.38 - math.max(0, row - 2) * 0.04
				lift(h, "Left", -(x * x + y * y * 0.35) * 0.1 + (4 - row) * 0.012, function()
					badge(h, { v2(x - s, y + 0.2), v2(x - s * 0.8, y - 0.2), v2(x, y - 0.5), v2(x + s * 0.8, y - 0.2), v2(x + s, y + 0.2), v2(x, y + 0.34) }, { thick = 0.16, bevel = 0.05, trim = 0.04, face = c.guardDark, edge = c.guard, line = c.guard:Lerp(BLACK, 0.2) })
				end)
			end
		end
		badge(h, { v2(0.86, 0.16), v2(0.4, 0.62), v2(0, 0.74), v2(-0.4, 0.62), v2(-0.86, 0.16), v2(-0.4, -0.3), v2(0, -0.42), v2(0.4, -0.3) }, { thick = 0.4, bevel = 0.1, face = c.guardDark, edge = bone })
		badge(h, { v2(0.62, 0.16), v2(0.3, 0.44), v2(0, 0.52), v2(-0.3, 0.44), v2(-0.62, 0.16), v2(-0.3, -0.12), v2(0, -0.2), v2(0.3, -0.12) }, { thick = 0.48, bevel = 0.05, glow = true, face = c.coreLight, edge = c.core })
		badge(h, { v2(0.11, 0.16), v2(0, 0.5), v2(-0.11, 0.16), v2(0, -0.18) }, { thick = 0.58, bevel = 0.03, face = BLACK, edge = c.bladeDark })
		for _, side in ipairs({ -1, 1 }) do
			local rise = side < 0 and 0.45 or 1 -- the one next to the face stays low
			horn(h, "Left", { v3(side * 0.6, 1.3, -0.1), v3(side * 1.7, 1.3 + rise * 0.2, 0.45), v3(side * 2.1, 1.3 + rise * 0.8, 0.4), v3(side * 1.5, 1.3 + rise * 1.7, 0.3) }, 0.5, bone, c.coreLight, { steps = 8, shade = c.guardDark })
			horn(h, "Left", { v3(side * 0.7, -1, -0.1), v3(side * 1.4, -1.3, 0.35), v3(side * 1.4, -2, 0.35), v3(side * 0.7, -2.6, 0.2) }, 0.38, bone, c.coreLight, { steps = 7, shade = c.guardDark })
		end
	end)
end

function sets.CelestialEdge(h) -- star hammer inside a halo; the winged aegis
	local c = h.c
	local gold, pale = c.guard, c.guard:Lerp(WHITE, 0.45)
	shaft(h, 4.2, 0.2, { rings = { 0.75, 1.8, 2.8 }, color = c.blade })
	head(h, 5, 1.25, function()
		h:plate("Right", { v2(0, -1), v2(0.3, -0.3), v2(0.3, 0.3), v2(0, 1), v2(-0.3, 0.3), v2(-0.3, -0.3) }, { thick = 0.9, bevel = 0.24, glow = true, face = c.coreLight, edge = c.core })
		twice(h, function() -- floating halves with star faces
			relief(h, "Right", box(0.84, 0.36), { { 0.3, 0.3, gold }, { 0, 0.44, pale }, { 0, 0.7, c.blade }, { 0.06, 0.72, c.core, glow = true }, { 0.06, 0.84, c.core, glow = true }, { -0.06, 0.86, gold }, { -0.12, 0.94, gold }, { -0.12, 1.42, c.blade }, { 0, 1.58, gold }, { 0.12, 1.58, gold }, { 0.16, 1.5, c.core, glow = true }, { 0.22, 1.5, c.core, glow = true }, { 0.24, 1.54, c.blade }, { 0.24, 1.6, c.blade, scale = 0.5 } })
			lift(h, "Right", 1.56, function()
				h:plate("Right", star(4, 0.82, 0.2), { thick = 0.3, bevel = 0.08, face = gold, edge = WHITE })
			end)
		end)
		h:plate("Right", star(4, 1.75, 0.34, 1.3), { thick = 0.34, bevel = 0.09, trim = 0.06, neon = true, face = gold, edge = WHITE })
		h.glow.Right:at(CFrame.Angles(rad(90), 0, 0), function(shape) -- halo
			for _, turn in ipairs({ 0, 180 }) do
				shape:at(CFrame.Angles(rad(turn), 0, 0), function()
					shape:ring({ radius = 2.05, width = 0.2, lift = 0.06, bands = { { 0, c.core }, { 0.45, c.coreLight } }, segments = 40 })
				end)
			end
		end)
		for _, side in ipairs({ -1, 1 }) do -- feathers
			for i = 0, 2 do
				horn(h, "Right", { v3(side * 0.9, 0.7, 0), v3(side * (1.5 + i * 0.1), 0.9 + i * 0.3, 0), v3(side * (1.9 - i * 0.24), 1.6 + i * 0.42, 0) }, 0.42, c.blade, c.coreLight, { steps = 5, thick = 0.16, shade = pale })
			end
		end
	end)
	shield(h, whole({ v2(0, 2.2), v2(0.62, 1.7), v2(1.02, 1.2), v2(1.1, 0.2), v2(0.86, -1), v2(0, -2.5) }), 0.45, { out = -0.65, neon = true, bend = 0.12, trim = 0.16, dome = 0.26, rim = gold, line = WHITE }, function()
		for _, side in ipairs({ -1, 1 }) do -- wings opening behind the shield
			for i = side < 0 and 2 or 0, 5 do -- shorter next to the face
				local k = i / 5
				horn(h, "Left", { v3(side * 0.7, 0.9 - k * 1.7, -0.5), v3(side * (1.5 - k * 0.2), 1.5 - k * 2.2, -0.3), v3(side * (1.95 - k * 0.5), 2.7 - k * 3.6, -0.35), v3(side * (1.8 - k * 0.2), 3.5 - k * 4.7, -0.45) }, 0.62 - k * 0.1, i % 2 == 0 and c.blade or pale, i % 2 == 0 and c.coreLight or WHITE, { steps = 6, thick = 0.14, shade = gold, taper = 1.6, start = 0.7 })
			end
		end
		badge(h, star(4, 1.3, 0.26, 0.8), { thick = 0.28, bevel = 0.07, trim = 0.05, face = gold, edge = WHITE, line = pale })
		h:at("Left", CFrame.Angles(0, 0, rad(45)), function()
			badge(h, star(4, 0.62, 0.2), { thick = 0.22, bevel = 0.05, face = gold, edge = pale })
		end)
		h:gem("Left", 0, 0, 0.42, 0.44)
		h.glow.Left:at(CFrame.new(0, 0, 0.02) * CFrame.Angles(rad(90), 0, 0), function(shape)
			shape:ring({ radius = 0.86, width = 0.13, bands = { { 0, c.core }, { 0.5, c.coreLight } }, segments = 32 })
		end)
	end)
end

return function(h)
	sets[h.id](h)
	h.rest.Right, h.rest.Left = 45, 90
end
