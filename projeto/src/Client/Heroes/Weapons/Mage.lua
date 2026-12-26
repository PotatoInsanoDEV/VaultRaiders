-- Mago: staffs that grow from a cracked branch to a star caught in rings.
-- The staff stands along +Y, +X is its front, +Z the hero's right.

local v2, v3, rad = Vector2.new, Vector3.new, math.rad
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)
local TAU = math.pi * 2
-- flat heads are turned so that they show from behind, from the front and from the
-- side, with the half next to the hero's hat swung forwards
local FACE = CFrame.Angles(0, rad(-122), 0)

---------------------------------------------------------------- shared pieces
local function facing(h, y, draw)
	h:at("Right", CFrame.new(0, y, 0) * FACE, draw)
end

-- Round rod with collars. o = { radius, color, collar, collars = { heights } }
local function shaft(h, from, to, o)
	local radius, shape = o.radius, h.solid.Right
	shape:loft({
		{ y = from, w = radius * 1.4, d = radius * 1.4, r = 1, color = o.color }, { y = from + 0.4, w = radius * 2, d = radius * 2, r = 1, color = o.color },
		{ y = to - 0.3, w = radius * 2, d = radius * 2, r = 1, color = o.color }, { y = to, w = radius * 2.4, d = radius * 2.4, r = 1, color = o.color },
	}, { segments = 8 })
	for _, y in ipairs(o.collars or {}) do
		shape:loft({
			{ y = y - 0.13, w = radius * 2.1, d = radius * 2.1, r = 1, color = h.c.guardDark }, { y = y - 0.07, w = radius * 3.4, d = radius * 3.4, r = 1, color = o.collar },
			{ y = y + 0.07, w = radius * 3.4, d = radius * 3.4, r = 1, color = o.collar }, { y = y + 0.13, w = radius * 2.1, d = radius * 2.1, r = 1, color = h.c.guardDark },
		}, { segments = 10 })
	end
end

-- Spike pointing down, the foot of the noble staffs.
local function foot(h, y, size)
	h:at("Right", CFrame.new(0, y, 0) * FACE, function()
		h:plate("Right", h.mirrored({ v2(0, -size * 1.5), v2(size * 0.5, 0), v2(size * 0.8, size * 0.5), v2(size * 0.25, size * 0.5) }), { thick = size * 0.5, face = h.c.guardDark, edge = h.c.guard })
	end)
end

-- Cut crystal with facets of different tones. o = { up, down, colors }
local function crystal(shape, at, radius, o)
	shape:at(at, function(s)
		local top, bottom = s:point(v3(0, o.up, 0)), s:point(v3(0, -o.down, 0))
		local low, high = {}, {}
		for i = 0, 5 do
			local a = i / 6 * TAU
			low[i] = s:point(v3(math.sin(a) * radius * 0.8, -o.down * 0.3, math.cos(a) * radius * 0.8))
			high[i] = s:point(v3(math.sin(a) * radius, o.up * 0.35, math.cos(a) * radius))
		end
		for i = 0, 5 do
			local j, n = (i + 1) % 6, #o.colors
			s:quad(low[i], low[j], high[j], high[i], o.colors[i % n + 1])
			s:tri(high[i], high[j], top, o.colors[(i + 1) % n + 1])
			s:tri(bottom, low[j], low[i], o.colors[(i + 2) % n + 1])
		end
	end)
end

-- Ball of energy in hard bands: dark below, white-hot above.
local function orb(h, at, radius)
	local c = h.c
	h.glow.Right:at(at, function(shape)
		local rings = {}
		local function ring(angle, color)
			table.insert(rings, { y = math.sin(rad(angle)) * radius, w = math.cos(rad(angle)) * radius * 2 + 0.002, d = math.cos(rad(angle)) * radius * 2 + 0.002, r = 1, color = color })
		end
		local dark = c.core:Lerp(BLACK, 0.55)
		for _, band in ipairs({ { -90, -58, -34, dark }, { -33.5, -8, 20, c.core }, { 20.5, 34, 50, c.coreLight }, { 50.5, 68, 90, WHITE } }) do
			for i = 1, 3 do
				ring(band[i], band[4])
			end
		end
		shape:loft(rings, { segments = 16 })
	end)
end

-- Slice of a ring, degrees clockwise from the top. `ends` = 0 pointed .. 1 as wide as the
-- middle, closed by a spear tip.
local function arc(radius, width, from, to, ends)
	local list, steps = {}, math.max(6, math.floor((to - from) / 16))
	local function add(degrees, r)
		local a = rad(degrees)
		table.insert(list, v2(math.sin(a), math.cos(a)) * r)
	end
	local function wide(i)
		return width * math.max(ends + (1 - ends) * math.sin(i / steps * math.pi) ^ 0.7, 0.06)
	end
	for i = 0, steps do
		add(from + (to - from) * i / steps, radius)
	end
	if ends > 0 then
		add(to + math.deg(wide(steps) / radius), radius - wide(steps) / 2)
	end
	for i = steps, 0, -1 do
		add(from + (to - from) * i / steps, radius - wide(i))
	end
	if ends > 0 then
		add(from - math.deg(wide(0) / radius), radius - wide(0) / 2)
	end
	return list
end

-- Closed ring standing in the XY plane.
local function hoop(shape, radius, width, thick, color, inner)
	shape:at(CFrame.Angles(rad(90), 0, 0), function(s)
		local rings = {}
		for i, corner in ipairs({ { -1, 1 }, { -1, 0 }, { 1, 0 }, { 1, 1 }, { -1, 1 } }) do
			local wide = (radius - width * corner[2]) * 2
			rings[i] = { y = corner[1] * thick / 2, w = wide, d = wide, r = 1, color = corner[2] == 0 and color or inner }
		end
		s:loft(rings, { segments = 28, top = false, bottom = false })
	end)
end

-- Moves an outline, optionally mirrored.
local function shift(outline, x, y, flip)
	local list = {}
	for i, p in ipairs(outline) do
		list[i] = v2(p.X * (flip and -1 or 1) + x, p.Y + y)
	end
	return list
end

local function star(size, waist)
	local list = {}
	for i = 0, 7 do
		local a, r = i / 8 * TAU, i % 2 == 1 and size * waist or (i % 4 == 0 and size or size * 0.72)
		list[i + 1] = v2(math.sin(a), math.cos(a)) * r
	end
	return list
end

-- Curved claws around a centre, evenly spread. o = { count, y, base, reach, rise, close, width, root, tip }
local function claws(h, o)
	for i = 0, o.count - 1 do
		h.solid.Right:at(CFrame.Angles(0, i / o.count * TAU + (o.turn or 0), 0), function(shape)
			shape:lock({ path = { v3(o.base, o.y, 0), v3(o.reach * 1.1, o.y + o.rise * 0.1, 0), v3(o.reach * 1.15, o.y + o.rise * 0.7, 0), v3(o.close, o.y + o.rise, 0) }, width = o.width, thick = o.width * 0.8, root = o.root, tip = o.tip, shade = h.c.guardDark, normal = v3(0.3, 0, 1), start = 0.9, taper = 1.5, steps = 7 })
		end)
	end
end

---------------------------------------------------------------- the twelve staffs
local staffs = {}

function staffs.RustySword(h)
	local wood, pale = Color3.fromRGB(132, 86, 60), Color3.fromRGB(186, 140, 104)
	local function branch(path, width, tip)
		h.solid.Right:lock({ path = path, width = width, thick = width, round = true, root = wood, tip = tip or pale, shade = wood:Lerp(BLACK, 0.3), normal = v3(1, 0, 0), start = 1, taper = 3, steps = 8 })
	end
	branch({ v3(0, 0.6, 0), v3(0.05, -0.6, 0.05), v3(-0.12, -1.3, 0), v3(0.06, -2, 0) }, 0.24, wood)
	branch({ v3(0, 0.3, 0), v3(0.02, 1.3, -0.1), v3(0, 1.8, 0.12), v3(0, 2.4, 0.05), v3(-0.1, 2.8, 0.5) }, 0.3)
	branch({ v3(0, 1.9, 0.03), v3(0.05, 2.3, -0.1), v3(0, 2.5, -0.42), v3(0, 3.2, -0.36), v3(0, 3.35, 0.05) }, 0.24)
	branch({ v3(0, 1.3, 0), v3(0.2, 1.5, 0.1), v3(0.4, 1.75, 0.2) }, 0.14)
	crystal(h.solid.Right, CFrame.new(0, 2.68, 0.02) * CFrame.Angles(0.2, 0.3, 0.15), 0.19, { up = 0.34, down = 0.3, colors = { h.c.blade, WHITE, h.c.bladeLight } })
	for i = 0, 2 do -- rusty wire holding the split wood
		h.solid.Right:at(CFrame.new(0, 1.75 + i * 0.12, 0.02) * CFrame.Angles(0.15 * (i - 1), 0, 0.12), function(shape)
			shape:loft({ { y = -0.03, w = 0.34, d = 0.34, r = 1, color = h.c.guardDark }, { y = 0.03, w = 0.36, d = 0.36, r = 1, color = h.c.guard } }, { segments = 10 })
		end)
	end
end

function staffs.IronSword(h)
	local wood = Color3.fromRGB(142, 88, 58)
	shaft(h, -2, 2.5, { radius = 0.135, color = wood, collar = h.c.guard, collars = { -1.7, 0.55, 2.4 } })
	facing(h, 3.1, function() -- shepherd's curl
		h.solid.Right:lock({ path = { v3(0, -0.65, 0), v3(-0.75, 0.1, 0), v3(-0.3, 1.1, 0), v3(0.75, 0.75, 0), v3(0.42, -0.05, 0) }, width = 0.3, thick = 0.24, round = true, root = wood, tip = wood:Lerp(WHITE, 0.25), shade = wood:Lerp(BLACK, 0.35), normal = v3(0, 0, 1), start = 0.9, taper = 2.6, steps = 12 })
		crystal(h.solid.Right, CFrame.new(0.06, 0.12, 0), 0.17, { up = 0.32, down = 0.32, colors = { h.c.bladeLight, h.c.blade, WHITE } })
	end)
end

function staffs.SoldierSword(h)
	local wood = Color3.fromRGB(112, 62, 48)
	shaft(h, -2, 2.6, { radius = 0.135, color = wood, collar = h.c.guard, collars = { -1.7, 0.55, 2.1, 2.55 } })
	foot(h, -2, 0.22)
	facing(h, 3.35, function()
		for _, side in ipairs({ 1, -1 }) do
			h:plate("Right", shift(arc(0.7, 0.22, 20, 168, 0.6), 0, 0, side < 0), { thick = 0.14, trim = 0.035, face = h.c.guard, edge = h.c.guard:Lerp(WHITE, 0.3), line = h.c.bladeLight })
			h:plate("Right", { v2(side * 0.62, -0.1), v2(side * 1.0, 0.36), v2(side * 0.64, 0.24) }, { thick = 0.14, face = h.c.guard, edge = h.c.bladeLight })
		end
		h:plate("Right", h.mirrored({ v2(0, 0.6), v2(0.16, 0.76), v2(0, 1.12) }), { thick = 0.18, face = h.c.blade, edge = h.c.bladeLight })
	end)
	h.solid.Right:at(CFrame.new(0, 3.35, 0), function(shape)
		shape:loft({ { y = -0.32, w = 0.02, d = 0.02, r = 1, color = h.c.bladeDark }, { y = -0.22, w = 0.46, d = 0.46, r = 1, color = h.c.bladeDark }, { y = 0, w = 0.64, d = 0.64, r = 1, color = h.c.blade }, { y = 0.22, w = 0.46, d = 0.46, r = 1, color = WHITE }, { y = 0.32, w = 0.02, d = 0.02, r = 1, color = WHITE } }, { segments = 14 })
	end)
end

function staffs.KnightBlade(h)
	local c = h.c
	shaft(h, -2, 2.7, { radius = 0.135, color = c.bladeDark:Lerp(c.core, 0.3), collar = c.guard, collars = { -1.7, 0.6, 1.9, 2.65 } })
	foot(h, -2, 0.24)
	claws(h, { count = 4, y = 2.75, base = 0.1, reach = 0.62, rise = 1.1, close = 0.36, width = 0.26, root = c.guard, tip = c.guard:Lerp(WHITE, 0.5), turn = rad(20) })
	facing(h, 2.75, function()
		for _, side in ipairs({ -1, 1 }) do
			h:plate("Right", { v2(side * 0.1, -0.24), v2(side * 0.6, -0.12), v2(side * 1.12, 0.5), v2(side * 0.7, 0.3), v2(side * 0.82, 0.62), v2(side * 0.4, 0.2), v2(side * 0.1, 0.14) }, { thick = 0.14, trim = 0.035, face = c.guardDark, edge = c.guard, line = c.guard:Lerp(WHITE, 0.4) })
		end
	end)
	crystal(h.glow.Right, CFrame.new(0, 3.55, 0), 0.4, { up = 1.05, down = 0.6, colors = { c.core, c.coreLight, c.core:Lerp(BLACK, 0.4) } })
end

function staffs.RedcliffSword(h)
	local c = h.c
	shaft(h, -2, 3, { radius = 0.145, color = c.core:Lerp(BLACK, 0.6), collar = c.guard, collars = { -1.7, 0.6, 2, 2.9 } })
	foot(h, -2, 0.26)
	facing(h, 3.85, function() -- open crescent holding a red eye
		local moon = {}
		for i = 0, 16 do
			local a = rad(28 + 304 * i / 16)
			table.insert(moon, v2(math.sin(a), math.cos(a)) * 1.02)
		end
		for i = 0, 10 do
			local a = rad(322 - 284 * i / 10)
			table.insert(moon, v2(math.sin(a) * 0.72, math.cos(a) * 0.72 + 0.2))
		end
		h:plate("Right", moon, { thick = 0.19, bevel = 0.06, trim = 0.05, face = c.core:Lerp(BLACK, 0.5), edge = c.blade, line = c.guard })
		for _, side in ipairs({ -1, 1 }) do
			h:plate("Right", { v2(side * 0.9, -0.55), v2(side * 1.5, -0.45), v2(side * 1.02, -0.1) }, { thick = 0.18, face = c.guard, edge = c.bladeLight })
			h:plate("Right", { v2(side * 0.4, -0.95), v2(side * 0.82, -1.35), v2(side * 0.72, -0.72) }, { thick = 0.18, face = c.guard, edge = c.bladeLight })
		end
		h:plate("Right", h.mirrored({ v2(0, -0.42), v2(0.3, 0.16), v2(0, 1.3) }), { thick = 0.3, bevel = 0.14, glow = true, edge = c.core:Lerp(WHITE, 0.3) })
	end)
end

function staffs.FrostFang(h)
	local c = h.c
	shaft(h, -2, 3, { radius = 0.145, color = c.guardDark, collar = c.blade, collars = { -1.7, 0.6, 2.2 } })
	foot(h, -2, 0.28)
	local ice = { c.blade, WHITE, c.guard, c.bladeLight }
	for i, spike in ipairs({ { 0, 20, 1.5, 0.26 }, { 62, 48, 1.15, 0.2 }, { 118, 30, 1.35, 0.22 }, { 180, 52, 1.2, 0.2 }, { 236, 28, 1.45, 0.24 }, { 300, 55, 1.1, 0.19 } }) do
		crystal(h.solid.Right, CFrame.new(0, 2.85, 0) * CFrame.Angles(0, rad(spike[1]), 0) * CFrame.Angles(0, 0, rad(-spike[2])) * CFrame.new(0, 0.3, 0), spike[4], { up = spike[3], down = 0.4, colors = i % 2 == 0 and ice or { c.bladeLight, c.core, c.blade } })
	end
	crystal(h.glow.Right, CFrame.new(0, 4.1, 0) * CFrame.Angles(0, 0.3, 0), 0.34, { up = 1.3, down = 0.7, colors = { c.core, c.coreLight, c.core:Lerp(c.guard, 0.45) } })
	facing(h, 4.15, function() -- snowflake halo in six floating pieces
		for i = 0, 5 do
			h:plate("Right", arc(1.12, 0.17, i * 60 + 14, i * 60 + 46, 0.6), { thick = 0.13, bevel = 0.04, face = c.blade, edge = WHITE })
			h:at("Right", CFrame.Angles(0, 0, rad(i * 60)), function()
				h:plate("Right", h.mirrored({ v2(0, 0.98), v2(0.14, 1.2), v2(0, 1.62) }), { thick = 0.12, bevel = 0.04, glow = true })
			end)
		end
	end)
end

function staffs.FlameEdge(h)
	local c = h.c
	shaft(h, -2, 3, { radius = 0.155, color = c.blade, collar = c.guard, collars = { -1.7, 0.65, 1.7, 2.9 } })
	foot(h, -2, 0.3)
	claws(h, { count = 5, y = 2.95, base = 0.1, reach = 0.86, rise = 1.25, close = 0.86, width = 0.34, root = c.blade, tip = c.guard })
	-- fire in shells: dark tongues outside, white-hot heart
	local yellow = c.core:Lerp(Color3.new(1, 0.95, 0.35), 0.6)
	local function flames(count, y, spread, tall, width, root, tip, turn)
		for i = 0, count - 1 do
			local k = i % 2 == 0 and 1 or 0.78
			h.glow.Right:at(CFrame.new(0, y, 0) * CFrame.Angles(0, i / count * TAU + turn, 0), function(shape)
				shape:lock({ path = { v3(spread * 0.2, 0, 0), v3(spread * 1.5, tall * 0.25 * k, 0.12), v3(spread * 0.5, tall * 0.6 * k, -0.25), v3(spread * 0.75, tall * k, 0.2) }, width = width, thick = width * 0.6, root = root, tip = tip, shade = root, normal = v3(1, 0, 0), start = 0.6, taper = 1.2, steps = 7 })
			end)
		end
	end
	flames(6, 3.15, 0.62, 2.1, 0.62, c.core:Lerp(BLACK, 0.55), c.core, 0)
	flames(6, 3.2, 0.72, 1.5, 0.5, c.core, yellow, 0.52)
	h.glow.Right:lock({ path = { v3(0, 3.1, 0), v3(0.2, 4, 0.1), v3(-0.2, 4.8, -0.1), v3(0.05, 5.7, 0.05) }, width = 0.95, thick = 0.95, round = true, root = yellow, tip = WHITE, shade = yellow, normal = v3(1, 0, 0), start = 0.6, taper = 1.1, steps = 9 })
	orb(h, CFrame.new(0, 3.65, 0), 0.5)
	for i = 0, 2 do -- embers
		local a = i / 3 * TAU + 0.6
		crystal(h.glow.Right, CFrame.new(math.cos(a) * 1.05, 4.6 + i * 0.35, math.sin(a) * 1.05) * CFrame.Angles(0.3, i, 0.3), 0.1, { up = 0.24, down = 0.18, colors = { yellow, c.core } })
	end
end

function staffs.StormCleaver(h)
	local c = h.c
	shaft(h, -2, 2.9, { radius = 0.155, color = c.guardDark, collar = c.blade, collars = { -1.7, 0.65, 1.8, 2.8 } })
	foot(h, -2, 0.3)
	facing(h, 2.9, function() -- two lightning prongs
		for _, side in ipairs({ -1, 1 }) do
			local k = side > 0 and 1 or 0.86
			h:plate("Right", { v2(side * 0.04, -0.3), v2(side * 0.7, 0), v2(side * 1.16, 0.85 * k), v2(side * 0.95, 0.95 * k), v2(side * 1.4, 1.9 * k), v2(side * 1.12, 1.95 * k), v2(side * 1.3, 3.1 * k), v2(side * 0.66, 1.75 * k), v2(side * 0.9, 1.65 * k), v2(side * 0.5, 0.8 * k), v2(side * 0.72, 0.7 * k), v2(side * 0.36, 0.34), v2(side * 0.04, 0.2) }, { thick = 0.2, bevel = 0.05, trim = 0.07, neon = true, face = c.guardDark, edge = c.bladeLight })
			h:plate("Right", { v2(side * 0.4, -0.3), v2(side * 1.3, -0.5), v2(side * 0.9, -0.12), v2(side * 1.6, 0.2), v2(side * 0.7, 0.1) }, { thick = 0.18, face = c.guard, edge = c.coreLight })
		end
		h:plate("Right", { v2(-0.1, 2.05), v2(0.16, 2.1), v2(0.08, 2.5), v2(0.3, 2.55), v2(-0.08, 3.5), v2(0, 2.8), v2(-0.2, 2.76) }, { thick = 0.14, bevel = 0.03, glow = true, edge = WHITE })
	end)
	orb(h, CFrame.new(0, 4.15, 0), 0.54)
end

function staffs.VoidReaper(h)
	local c = h.c
	shaft(h, -2, 3.1, { radius = 0.17, color = c.blade, collar = c.guard, collars = { -1.7, 0.7, 1.7, 3 } })
	foot(h, -2, 0.32)
	facing(h, 4.75, function() -- broken black halo around an eclipse
		for i, piece in ipairs({ { 30, 122, 1.62, 0.5 }, { 142, 218, 1.5, 0.36 }, { 238, 330, 1.62, 0.5 } }) do
			h:plate("Right", arc(piece[3], piece[4], piece[1], piece[2], i == 2 and 0.75 or 0.5), { thick = 0.23, bevel = 0.05, trim = 0.07, neon = true, face = c.blade, edge = c.guard })
		end
		for _, side in ipairs({ -1, 1 }) do -- hooks outside the halo
			h:plate("Right", { v2(side * 1.52, -0.5), v2(side * 2.05, 0.1), v2(side * 2.0, 1.15), v2(side * 1.78, 0.4), v2(side * 1.6, 0.1) }, { thick = 0.16, bevel = 0.05, face = c.guard, edge = c.core })
			h:plate("Right", { v2(side * 0.1, -1.7), v2(side * 0.8, -1.62), v2(side * 1.3, -1.1), v2(side * 0.7, -1.3), v2(side * 0.1, -1.3) }, { thick = 0.2, bevel = 0.05, face = c.guard, edge = c.core })
		end
		h:plate("Right", h.mirrored({ v2(0, 0.95), v2(0.2, 1.35), v2(0.1, 1.6), v2(0, 2.3) }), { thick = 0.17, bevel = 0.06, trim = 0.05, neon = true, face = c.blade, edge = c.guard })
		hoop(h.glow.Right, 0.88, 0.17, 0.16, c.core, c.coreLight)
	end)
	h.solid.Right:at(CFrame.new(0, 4.75, 0), function(shape) -- the black sun
		local rings = {}
		for i = 0, 8 do
			local a = rad(-90 + i * 22.5)
			table.insert(rings, { y = math.sin(a) * 0.6, w = math.cos(a) * 1.2 + 0.002, d = math.cos(a) * 1.2 + 0.002, r = 1, color = i > 5 and c.guard or c.blade:Lerp(BLACK, 0.6) })
		end
		shape:loft(rings, { segments = 18 })
	end)
	for i = 0, 3 do -- splinters drifting under the halo
		local a = i / 4 * TAU + 0.5
		crystal(h.glow.Right, CFrame.new(math.cos(a) * 0.62, 2.3 + i * 0.24, math.sin(a) * 0.62) * CFrame.Angles(0.2, i, -0.25), 0.12, { up = 0.36, down = 0.3, colors = { c.core, c.guard, c.coreLight } })
	end
end

function staffs.SolarBrand(h)
	local c = h.c
	shaft(h, -2, 3.1, { radius = 0.17, color = c.guardDark, collar = c.guard, collars = { -1.7, 0.7, 1.3, 2.2, 3 } })
	foot(h, -2, 0.32)
	facing(h, 4.9, function()
		local rays = {}
		for i = 0, 23 do
			local a, r = i / 24 * TAU, i % 2 == 1 and 0.98 or (i % 4 == 0 and 1.5 or 1.24)
			table.insert(rays, v2(math.sin(a), math.cos(a)) * r)
		end
		h:plate("Right", rays, { thick = 0.17, bevel = 0.06, face = c.guard, edge = c.bladeLight })
		hoop(h.solid.Right, 1, 0.1, 0.42, c.guard, c.bladeLight)
		hoop(h.solid.Right, 0.9, 0.2, 0.3, c.guardDark, c.guardDark)
		for i = 0, 7 do -- floating blades of the outer sun
			h:at("Right", CFrame.Angles(0, 0, rad(i * 45 + 22.5)), function()
				local long = (i == 0 or i == 7) and 2.55 or 2.2
				h:plate("Right", h.mirrored({ v2(0, 1.45), v2(0.2, 1.78), v2(0, long) }), { thick = 0.14, bevel = 0.05, trim = 0.045, neon = true, face = c.guard, edge = WHITE })
			end)
		end
		for _, side in ipairs({ -1, 1 }) do -- wings under the disc
			h:plate("Right", { v2(side * 0.12, -1.9), v2(side * 0.7, -1.75), v2(side * 1.5, -1), v2(side * 1.05, -1.2), v2(side * 1.15, -0.9), v2(side * 0.6, -1.3), v2(side * 0.12, -1.35) }, { thick = 0.19, bevel = 0.05, trim = 0.045, face = c.guard, edge = c.bladeLight, line = WHITE })
		end
	end)
	orb(h, CFrame.new(0, 4.9, 0), 0.68)
end

function staffs.DragonFury(h)
	local c = h.c
	local bone = c.guard:Lerp(WHITE, 0.75)
	shaft(h, -2, 3, { radius = 0.18, color = c.blade, collar = c.guard, collars = { -1.7, 0.7, 1.6, 2.4 } })
	foot(h, -2, 0.34)
	local solid, glow = h.solid.Right, h.glow.Right
	-- neck rising from the staff, with a crest of spines
	solid:lock({ path = { v3(0, 2.3, 0), v3(-0.1, 3.4, 0), v3(-0.75, 3.9, 0), v3(-0.7, 5, 0), v3(0.35, 5.35, 0) }, width = 0.95, thick = 1.05, round = true, root = c.blade, tip = c.guard, shade = c.blade:Lerp(BLACK, 0.4), normal = v3(-1, 0, 0), start = 0.4, taper = 4, steps = 10 })
	for i = 0, 4 do
		local at = v3(-0.42 - math.sin(i / 4 * math.pi) * 0.42, 3.2 + i * 0.48, 0)
		solid:lock({ path = { at, at + v3(-0.35, 0.1, 0), at + v3(-0.72, 0.5, 0) }, width = 0.34, thick = 0.16, root = c.guard, tip = c.coreLight, shade = c.guardDark, normal = v3(0, 0, 1), start = 0.9, taper = 1.4, steps = 4 })
	end
	for _, scute in ipairs({ { 0.24, 2.9, 0.22 }, { 0.2, 3.38, 0.32 }, { 0.03, 3.88, 0.36 }, { 0, 4.38, 0.34 } }) do -- burning belly plates
		h:at("Right", CFrame.new(scute[1], scute[2], 0) * CFrame.Angles(0, rad(90), 0), function()
			local wide = scute[3]
			h:plate("Right", { v2(0, -0.3), v2(wide, 0), v2(wide * 0.9, 0.24), v2(0, 0.06), v2(-wide * 0.9, 0.24), v2(-wide, 0) }, { thick = 0.16, bevel = 0.03, trim = 0.05, neon = true, face = c.guardDark, edge = c.guard })
		end)
	end
	h:at("Right", CFrame.new(0.05, 5.3, 0) * CFrame.Angles(0, 0, rad(8)), function()
		local along = CFrame.Angles(0, 0, rad(-90)) -- rings stacked towards the snout
		solid:at(along, function(shape)
			shape:loft({
				{ y = -0.62, w = 0.5, d = 0.6, x = 0, r = 0.8, color = c.blade }, { y = -0.3, w = 0.86, d = 1.06, x = -0.06, r = 0.6, color = c.guard }, { y = 0.12, w = 0.84, d = 1.1, x = -0.12, r = 0.55, color = c.guard },
				{ y = 0.42, w = 0.56, d = 0.74, x = -0.06, r = 0.5, color = c.guardDark }, { y = 0.95, w = 0.42, d = 0.58, x = -0.02, r = 0.5, color = c.guard }, { y = 1.32, w = 0.46, d = 0.6, x = -0.06, r = 0.6, color = c.guard }, { y = 1.52, w = 0.24, d = 0.36, x = 0, r = 0.8, color = c.guardDark },
			}, { segments = 14 })
		end)
		h:at("Right", CFrame.new(-0.1, -0.3, 0) * CFrame.Angles(0, 0, rad(-30)), function() -- open lower jaw
			solid:at(along, function(shape)
				shape:loft({ { y = -0.3, w = 0.36, d = 0.66, r = 0.7, color = c.blade }, { y = 0.3, w = 0.34, d = 0.7, r = 0.6, color = c.guard }, { y = 1.0, w = 0.24, d = 0.46, r = 0.6, color = c.guard }, { y = 1.36, w = 0.12, d = 0.22, x = -0.08, r = 0.8, color = c.guardDark } }, { segments = 12 })
			end)
			for _, side in ipairs({ -1, 1 }) do
				for i = 0, 2 do
					local x = 0.62 + i * 0.28
					solid:lock({ path = { v3(x, 0.05, side * (0.24 - i * 0.05)), v3(x + 0.02, 0.2, side * (0.25 - i * 0.05)), v3(x - 0.05, 0.4 + i * 0.06, side * (0.2 - i * 0.04)) }, width = 0.15, thick = 0.14, root = bone, tip = WHITE, normal = v3(0, 0, side), start = 1, steps = 3 })
				end
			end
		end)
		for _, side in ipairs({ -1, 1 }) do
			for i = 0, 3 do -- upper fangs
				local x = 0.55 + i * 0.26
				solid:lock({ path = { v3(x, -0.12, side * 0.26), v3(x + 0.03, -0.3, side * 0.28), v3(x - 0.06, -0.42 - (i == 3 and 0.18 or 0), side * 0.22) }, width = 0.16, thick = 0.14, root = bone, tip = WHITE, normal = v3(0, 0, side), start = 1, steps = 3 })
			end
			-- burning eye under an angry brow
			glow:at(CFrame.new(0.3, 0.17, side * 0.53) * CFrame.Angles(0, rad(side * -14), rad(-20)), function(shape)
				shape:plate({ v2(-0.32, 0), v2(0, -0.16), v2(0.34, -0.02), v2(0.02, 0.15) }, { thick = 0.14, bevel = 0.04, face = Color3.new(1, 0.95, 0.5), edge = c.core })
			end)
			solid:lock({ path = { v3(0.75, 0.16, side * 0.34), v3(0.35, 0.4, side * 0.62), v3(-0.1, 0.52, side * 0.62), v3(-0.6, 0.95, side * 0.78) }, width = 0.26, thick = 0.22, root = c.guardDark, tip = c.guard, shade = c.blade, normal = v3(0, 0, side), start = 0.7, taper = 1.6, steps = 6 })
			-- great horns, cheek horns
			solid:lock({ path = { v3(-0.15, 0.4, side * 0.3), v3(-0.75, 0.7, side * 0.75), v3(-1.25, 1.1, side * 1.25), v3(-0.75, 1.9, side * 1.15), v3(-0.35, 2.35, side * 0.85) }, width = 0.42, thick = 0.4, round = true, root = c.blade, tip = c.coreLight, shade = c.blade:Lerp(BLACK, 0.4), normal = v3(0, 1, 0), start = 1, taper = 1.6, steps = 10 })
			solid:lock({ path = { v3(-0.2, -0.1, side * 0.45), v3(-0.6, -0.2, side * 0.8), v3(-1.1, 0.15, side * 1.0) }, width = 0.3, thick = 0.2, root = c.guard, tip = c.coreLight, shade = c.guardDark, normal = v3(0, 1, 0), start = 1, taper = 1.4, steps = 5 })
		end
		orb(h, CFrame.new(1.05, -0.42, 0), 0.36)
	end)
	for _, side in ipairs({ -1, 1 }) do -- wings: one spread, the one next to the hat folded back
		h:at("Right", CFrame.new(-0.35, 3.3, side * 0.25) * CFrame.Angles(0, rad(side > 0 and -112 or 172), 0), function()
			h:plate("Right", { v2(0, -0.3), v2(0.5, -0.75), v2(0.62, -0.15), v2(1.15, -0.5), v2(1.2, 0.15), v2(1.75, 0.05), v2(1.6, 0.7), v2(2.0, 1.75), v2(1.05, 1.15), v2(0.35, 0.35) }, { thick = 0.16, bevel = 0.03, trim = 0.07, neon = true, face = c.blade, edge = c.guard })
			h:plate("Right", { v2(0, 0), v2(1.0, 0.95), v2(1.95, 1.75), v2(1.1, 1.22), v2(0.2, 0.34) }, { thick = 0.19, bevel = 0.05, face = c.guard, edge = c.guard:Lerp(WHITE, 0.25) })
		end)
	end
end

function staffs.CelestialEdge(h)
	local c = h.c
	local gold = c.guard:Lerp(WHITE, 0.45)
	shaft(h, -2, 3, { radius = 0.17, color = c.blade, collar = c.guard, collars = { -1.7, 0.7, 1.3, 2.1, 2.9 } })
	foot(h, -2, 0.34)
	facing(h, 5.1, function()
		for _, side in ipairs({ -1, 1 }) do -- white crescents opening like wings
			h:plate("Right", shift(arc(1.95, 0.64, 34, 150, 0.4), 0, 0, side < 0), { thick = 0.24, bevel = 0.06, trim = 0.07, neon = true, face = c.blade, edge = c.guard })
			for i = 0, 2 do
				local a = rad(62 + i * 30)
				local out, along = v2(math.sin(a) * side, math.cos(a)), v2(math.cos(a) * side, -math.sin(a))
				h:plate("Right", { out * 2.05 + along * 0.2, out * (2.95 - i * 0.28) - along * 0.42, out * 2.05 - along * 0.16 }, { thick = 0.18, bevel = 0.05, face = c.guard, edge = gold })
			end
			h:plate("Right", { v2(side * 0.1, -2.15), v2(side * 0.75, -2.3), v2(side * 0.5, -1.95), v2(side * 0.95, -1.55), v2(side * 0.1, -1.7) }, { thick = 0.22, bevel = 0.05, face = c.guard, edge = gold })
		end
		h:plate("Right", h.mirrored({ v2(0, 1.75), v2(0.2, 2.15), v2(0, 3.05) }), { thick = 0.16, bevel = 0.07, glow = true })
		h:plate("Right", star(1.55, 0.17), { thick = 0.24, bevel = 0.08, glow = true, face = c.coreLight, edge = c.core })
	end)
	h:at("Right", CFrame.new(0, 5.1, 0) * FACE * CFrame.Angles(0, rad(90), 0), function()
		h:plate("Right", star(1.2, 0.17), { thick = 0.22, bevel = 0.08, glow = true, face = c.coreLight, edge = c.core })
	end)
	orb(h, CFrame.new(0, 5.1, 0), 0.4)
	for i, tilt in ipairs({ CFrame.Angles(rad(66), 0, rad(32)), CFrame.Angles(rad(66), 0, rad(-32)) }) do -- orbits
		h:at("Right", CFrame.new(0, 5.1, 0) * FACE * tilt, function()
			for k = 0, 1 do
				h:plate("Right", arc(1.34 - i * 0.14, 0.15, k * 180 + 16, k * 180 + 164, 0.6), { thick = 0.14, bevel = 0.03, face = c.guard, edge = gold })
			end
			crystal(h.glow.Right, CFrame.new(1.27 - i * 0.14, 0, 0), 0.14, { up = 0.26, down = 0.26, colors = { c.core, WHITE, c.coreLight } })
		end)
	end
end

return function(h)
	local lean = CFrame.Angles(rad(8 + h.rank * 0.6), 0, 0) -- outwards, clear of the hat
	h:at("Right", lean, function()
		staffs[h.id](h)
		h:grip("Right", -0.36, 0.42, { radius = 0.15 + h.rank * 0.004, pommel = false })
	end)
	h.rest.Right = 64
end
