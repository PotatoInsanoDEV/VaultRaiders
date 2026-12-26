-- Arqueiro: bows that grow from a crooked branch to winged star engines.
-- Limbs along Y, shooting towards +X, string on the -X side. The arrow rests just above the fist.

local v2, v3, rad = Vector2.new, Vector3.new, math.rad
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)
local WOOD, ASH = Color3.fromRGB(128, 78, 48), Color3.fromRGB(206, 160, 104)
local REST = 0.3 -- height of the arrow

local function along(path, t)
	local list = table.clone(path)
	for size = #list - 1, 1, -1 do
		for i = 1, size do
			list[i] = list[i]:Lerp(list[i + 1], t)
		end
	end
	return list[1]
end

local function taper(t)
	return t < 0.35 and 0.72 + 0.8 * t or 1 - ((t - 0.35) / 0.65) ^ 1.7
end

-- Outline of the upper limb: a band around a bezier `path` (Vector2, grip to tip).
-- o = { width, shape = taper, from = 0, to = 1, steps = 12, front / back = spikes on that
--       edge, sorted: { t, length, lean = how far along the limb it points, base = half its root } }
local function limb(path, o)
	local from, to = o.from or 0, o.to or 1
	local shape, steps = o.shape or taper, o.steps or 12
	local function at(t, sign, out)
		local tangent = (along(path, math.min(t + 0.01, 1)) - along(path, math.max(t - 0.01, 0))).Unit
		local wide = o.width / 2 * math.max(shape((t - from) / (to - from)), 0.02) + (out or 0)
		return along(path, t) + v2(tangent.Y, -tangent.X) * sign * wide
	end
	local function edge(sign, spikes)
		local list, last = {}, from - 0.001
		local function smooth(low, high)
			for i = 0, steps do
				local t = from + (to - from) * i / steps
				if t > low and t < high then
					table.insert(list, at(t, sign))
				end
			end
		end
		for _, spike in ipairs(spikes or {}) do
			local root = spike[4] or 0.05
			smooth(last, spike[1] - root)
			table.insert(list, at(spike[1] - root, sign))
			local lean = along(path, math.min(spike[1] + 0.02, 1)) - along(path, spike[1] - 0.02)
			table.insert(list, at(spike[1], sign, spike[2]) + lean.Unit * (spike[3] or 0))
			table.insert(list, at(spike[1] + root, sign))
			last = spike[1] + root
		end
		smooth(last, to + 0.001)
		return list
	end
	local outline = edge(1, o.front)
	local back = edge(-1, o.back)
	for i = #back, 1, -1 do
		table.insert(outline, back[i])
	end
	return outline
end

local function flipped(outline)
	local list = {}
	for i, p in ipairs(outline) do
		list[i] = v2(p.X, -p.Y)
	end
	return list
end

-- Bends a plate so that it is thick along the `path` and thin at its spikes, like a blade.
local function honed(path, width)
	local spine = {}
	for i = 0, 14 do
		spine[i + 1] = along(path, i / 14)
	end
	return function(p)
		local near, at = math.huge, v2(p.X, math.abs(p.Y))
		for _, q in ipairs(spine) do
			near = math.min(near, (q - at).Magnitude)
		end
		return v3(p.X, p.Y, p.Z * math.clamp(1.4 - near / width, 0.12, 1))
	end
end

-- The same plate on the upper and the lower limb.
local function pair(h, outline, o)
	h:plate("Left", outline, o)
	h:plate("Left", flipped(outline), o)
end

-- Riser around the hand from { height, front x, back x } rows going up from the middle.
local function riser(h, rows, o)
	local list = {}
	for i = #rows, 1, -1 do
		table.insert(list, v2(rows[i][2], -rows[i][1]))
	end
	for i = rows[1][1] == 0 and 2 or 1, #rows do
		table.insert(list, v2(rows[i][2], rows[i][1]))
	end
	for i = #rows, 1, -1 do
		table.insert(list, v2(rows[i][3], rows[i][1]))
	end
	for i = rows[1][1] == 0 and 2 or 1, #rows do
		table.insert(list, v2(rows[i][3], -rows[i][1]))
	end
	h:plate("Left", list, o)
end

local function cord(h, a, b, width, glow, color)
	local side = v2(a.Y - b.Y, b.X - a.X).Unit * width / 2
	h:plate("Left", { a + side, a - side, b - side, b + side }, { thick = width, bevel = width * 0.2, glow = glow, face = color, edge = color })
end

-- String between the nocks, pulled back a little when an arrow is waiting on it.
local function string(h, nock, pull, width, glow)
	local middle = v2(nock.X - pull, REST)
	local color = glow and h.c.coreLight or Color3.fromRGB(226, 214, 190)
	cord(h, nock, middle, width, glow, color)
	cord(h, middle, v2(nock.X, -nock.Y), width, glow, color)
	return middle
end

-- Arrow of light from the string forward. `head` = outline of the point around the
-- origin looking to +X; `size` scales it with the feathers.
local function arrow(h, tail, tip, size, head)
	local y = REST
	h:plate("Left", { v2(tail, y - 0.045 * size), v2(tip, y - 0.045 * size), v2(tip, y + 0.045 * size), v2(tail, y + 0.045 * size) }, { thick = 0.1 * size, bevel = 0.01, glow = true, face = h.c.coreLight })
	local point = {}
	for i, p in ipairs(head or { v2(-0.2, 0), v2(-0.36, 0.3), v2(0.1, 0.16), v2(0.62, 0), v2(0.1, -0.16), v2(-0.36, -0.3) }) do
		point[i] = p * size + v2(tip, y)
	end
	h:plate("Left", point, { thick = 0.16 * size, bevel = 0.05, trim = 0.05, glow = true, line = h.c.coreLight })
	for i = 0, 1 do
		for _, side in ipairs({ -1, 1 }) do
			local x = tail + 0.12 + i * 0.26 * size
			h:plate("Left", { v2(x, y), v2(x - 0.24 * size, y + side * 0.24 * size), v2(x + 0.1 * size, y + side * 0.22 * size), v2(x + 0.4 * size, y) }, { thick = 0.05, bevel = 0.015, glow = true })
		end
	end
end

-- Curved horns in space, mirrored above and below the hand.
local function horn(h, path, width, color, tip, normal)
	for _, side in ipairs({ -1, 1 }) do
		local list = {}
		for i, p in ipairs(path) do
			list[i] = p * v3(1, side, 1)
		end
		h.solid.Left:lock({ path = list, width = width, thick = width * 0.7, root = color, tip = tip, shade = color:Lerp(BLACK, 0.45), normal = normal or v3(0, 0, 1), start = 0.9, taper = 1.4, steps = 8 })
	end
end

local function disc(x, y, radius, count)
	local list = {}
	for i = 0, count - 1 do
		local a = i / count * math.pi * 2
		list[i + 1] = v2(x + math.sin(a) * radius, y + math.cos(a) * radius)
	end
	return list
end

local bows = {}

function bows.RustySword(h)
	local dark = WOOD:Lerp(BLACK, 0.35)
	h:plate("Left", limb({ v2(-0.05, 0.1), v2(0.5, 0.75), v2(0.1, 1.2), v2(-0.42, 1.85) }, { width = 0.27, shape = function(t)
		return 1 - 0.5 * t
	end, front = { { 0.55, 0.2, 0.1 } } }), { thick = 0.22, bevel = 0.07, face = WOOD, edge = dark })
	h:plate("Left", flipped(limb({ v2(-0.05, 0.1), v2(0.62, 0.6), v2(0.2, 1.2), v2(-0.42, 1.7) }, { width = 0.27, shape = function(t)
		return 1 - 0.45 * t
	end, back = { { 0.4, 0.16, 0.14 } } })), { thick = 0.22, bevel = 0.07, face = WOOD, edge = dark })
	h:plate("Left", { v2(0.06, 0.62), v2(0.44, 0.5), v2(0.5, 0.74), v2(0.12, 0.86) }, { thick = 0.3, face = h.c.guard, edge = h.c.guard:Lerp(WHITE, 0.25) }) -- rusty clamp
	cord(h, v2(-0.38, 1.74), v2(-0.44, 0), 0.045, false, Color3.fromRGB(196, 180, 150))
	cord(h, v2(-0.44, 0), v2(-0.38, -1.6), 0.045, false, Color3.fromRGB(196, 180, 150))
end

function bows.IronSword(h)
	local path = { v2(0, 0.2), v2(0.85, 0.9), v2(-0.75, 1.5), v2(-0.3, 2.05) }
	pair(h, limb(path, { width = 0.34, shape = function(t)
		return 1 - 0.55 * t
	end }), { thick = 0.22, bevel = 0.09, face = ASH, edge = ASH:Lerp(WHITE, 0.25) })
	pair(h, limb(path, { width = 0.46, from = 0.84, to = 1, shape = function(t)
		return 0.8 - 0.5 * t
	end, steps = 4 }), { thick = 0.28, face = h.c.guard, edge = h.c.blade }) -- iron caps
	pair(h, limb(path, { width = 0.44, from = 0.28, to = 0.42, shape = function()
		return 1
	end, steps = 3 }), { thick = 0.28, face = h.c.guard, edge = h.c.blade })
	string(h, v2(-0.36, 1.86), 0, 0.045)
end

function bows.SoldierSword(h)
	local path = { v2(0, 0.3), v2(1.05, 0.95), v2(-0.9, 1.6), v2(-0.3, 2.3) }
	pair(h, limb(path, { width = 0.42, back = { { 0.3, 0.2, 0.12, 0.07 } } }), { thick = 0.2, bevel = 0.05, trim = 0.05, face = Color3.fromRGB(64, 86, 66), edge = h.c.blade, line = h.c.guard })
	riser(h, { { 0, 0.14, -0.12 }, { 0.36, 0.18, -0.14 }, { 0.62, 0.44, 0.02 }, { 0.98, 0.42, 0.18 } }, { thick = 0.3, trim = 0.04, face = h.c.bladeDark, edge = h.c.blade, line = h.c.guard })
	string(h, v2(-0.42, 2.02), 0, 0.05)
end

function bows.KnightBlade(h)
	local path = { v2(0.02, 0.35), v2(1.35, 0.9), v2(-0.95, 1.8), v2(-0.5, 2.55) }
	pair(h, limb(path, { width = 0.5, front = { { 0.34, 0.26, 0.24, 0.07 } }, back = { { 0.82, 0.2, 0.2, 0.05 } } }), { map = honed(path, 0.5), thick = 0.22, bevel = 0.05, trim = 0.06, face = h.c.bladeDark, edge = h.c.bladeLight, line = h.c.blade })
	pair(h, limb(path, { width = 0.14, from = 0.16, to = 0.86 }), { thick = 0.3, bevel = 0.02, glow = true })
	riser(h, { { 0, 0.18, -0.14 }, { 0.34, 0.22, -0.16 }, { 0.66, 0.56, -0.02 }, { 1.06, 0.36, 0.24 } }, { thick = 0.32, trim = 0.05, face = h.c.guardDark, edge = h.c.guard, line = h.c.guard:Lerp(WHITE, 0.3) })
	pair(h, { v2(0.3, 0.44), v2(0.44, 0.6), v2(0.3, 0.84), v2(0.18, 0.6) }, { thick = 0.44, bevel = 0.05, glow = true })
	string(h, v2(-0.6, 2.18), 0, 0.055, true)
end

function bows.RedcliffSword(h)
	local path = { v2(0.02, 0.35), v2(1.6, 0.8), v2(-0.3, 2.1), v2(-1.05, 2.5) }
	pair(h, limb(path, { width = 0.56, front = { { 0.3, 0.3, 0.2, 0.06 }, { 0.5, 0.34, 0.26, 0.06 }, { 0.7, 0.3, 0.3, 0.06 } } }), { map = honed(path, 0.56), thick = 0.24, bevel = 0.05, trim = 0.06, face = h.c.core:Lerp(BLACK, 0.45), edge = h.c.bladeLight, line = h.c.guard })
	pair(h, limb(path, { width = 0.16, from = 0.14, to = 0.88 }), { thick = 0.32, bevel = 0.02, glow = true })
	riser(h, { { 0, 0.2, -0.14 }, { 0.36, 0.24, -0.18 }, { 0.6, 0.66, -0.12 }, { 0.92, 0.5, 0.2 } }, { thick = 0.36, trim = 0.05, face = h.c.guardDark, edge = h.c.guard, line = h.c.bladeLight })
	horn(h, { v3(0.2, 0.5, 0), v3(0.9, 0.42, 0), v3(1.25, 0.66, 0), v3(1.3, 1.1, 0) }, 0.26, h.c.guard, h.c.bladeLight)
	string(h, v2(-0.86, 2.36), 0, 0.055, true)
end

function bows.FrostFang(h)
	local path = { v2(0.02, 0.35), v2(1.55, 1), v2(0.1, 2.1), v2(-0.75, 2.75) }
	pair(h, limb(path, { width = 0.62, steps = 6, front = { { 0.24, 0.3, 0.34, 0.07 }, { 0.46, 0.42, 0.42, 0.07 }, { 0.7, 0.34, 0.4, 0.07 } }, back = { { 0.36, 0.22, 0.26, 0.06 }, { 0.62, 0.24, 0.3, 0.06 } } }), { map = honed(path, 0.62), thick = 0.34, bevel = 0.16, face = h.c.blade, edge = h.c.bladeLight })
	pair(h, limb(path, { width = 0.24, from = 0.1, to = 0.92, steps = 6 }), { thick = 0.42, bevel = 0.05, glow = true })
	riser(h, { { 0, 0.2, -0.16 }, { 0.36, 0.24, -0.2 }, { 0.62, 0.6, -0.1 }, { 0.98, 0.42, 0.2 } }, { thick = 0.38, bevel = 0.1, face = h.c.guard, edge = h.c.blade })
	for i, z in ipairs({ -1, 1 }) do -- crystals bursting to the sides
		horn(h, { v3(0.24, 0.55, z * 0.1), v3(0.4, 0.8, z * 0.4), v3(0.42, 1.2 - i * 0.12, z * 0.8) }, 0.3, h.c.guard, WHITE, v3(1, 0, 0))
		horn(h, { v3(0.3, 0.5, z * 0.05), v3(0.75, 0.55, z * 0.2), v3(1.15, 0.8, z * 0.34) }, 0.24, h.c.guard, h.c.coreLight)
	end
	arrow(h, string(h, v2(-0.6, 2.62), 0.3, 0.05, true).X, 1.5, 0.9, { v2(-0.3, 0), v2(-0.1, 0.24), v2(0.1, 0.12), v2(0.75, 0), v2(0.1, -0.12), v2(-0.1, -0.24) })
end

function bows.FlameEdge(h)
	local path = { v2(0.02, 0.4), v2(1.9, 0.9), v2(0.1, 2.2), v2(-1, 3) }
	pair(h, limb(path, { width = 0.72, front = { { 0.2, 0.34, 0.4, 0.07 }, { 0.38, 0.46, 0.6, 0.07 }, { 0.57, 0.42, 0.66, 0.07 }, { 0.76, 0.3, 0.6, 0.06 } }, back = { { 0.5, 0.2, 0.4, 0.07 }, { 0.72, 0.24, 0.44, 0.06 } } }), { map = honed(path, 0.72), thick = 0.28, bevel = 0.07, trim = 0.08, neon = true, face = h.c.blade, edge = h.c.guard })
	pair(h, limb(path, { width = 0.18, from = 0.12, to = 0.8 }), { thick = 0.32, bevel = 0.02, glow = true })
	riser(h, { { 0, 0.22, -0.16 }, { 0.38, 0.26, -0.2 }, { 0.66, 0.74, -0.2 }, { 1.04, 0.5, 0.22 } }, { thick = 0.4, trim = 0.06, face = h.c.guardDark, edge = h.c.guard, line = h.c.coreLight })
	pair(h, { v2(0.36, 0.48), v2(0.54, 0.66), v2(0.36, 0.94), v2(0.16, 0.66) }, { thick = 0.52, bevel = 0.06, glow = true })
	for _, z in ipairs({ -1, 1 }) do
		horn(h, { v3(0.2, 0.6, z * 0.1), v3(0.3, 0.8, z * 0.6), v3(0.1, 1.2, z * 0.8), v3(0.2, 1.7, z * 0.62) }, 0.28, h.c.guard, h.c.coreLight, v3(1, 0, 0))
	end
	arrow(h, string(h, v2(-0.84, 2.88), 0.35, 0.06, true).X, 1.7, 1.05, { v2(-0.24, 0), v2(-0.5, 0.36), v2(-0.05, 0.26), v2(0.1, 0.12), v2(0.8, 0), v2(0.1, -0.12), v2(-0.05, -0.26), v2(-0.5, -0.36) })
end

function bows.StormCleaver(h)
	local path = { v2(0.2, 0.5), v2(1.5, 1), v2(0.6, 2.2), v2(-0.6, 3) }
	pair(h, { v2(0.05, 0.4), v2(0.5, 0.5), v2(1.28, 0.95), v2(0.92, 1.14), v2(1.3, 1.75), v2(0.7, 1.82), v2(0.92, 2.4), v2(0.2, 2.4), v2(0.2, 2.9), v2(-0.95, 3.2), v2(-0.3, 2.62), v2(-0.42, 2.3), v2(0.28, 1.98), v2(0.12, 1.62), v2(0.62, 1.38), v2(0.36, 1.06), v2(-0.05, 0.9) }, { map = honed(path, 0.62), thick = 0.28, bevel = 0.07, trim = 0.08, neon = true, face = h.c.blade:Lerp(BLACK, 0.45), edge = h.c.guard })
	pair(h, { v2(0.3, 0.62), v2(0.96, 0.96), v2(0.66, 1.1), v2(1.02, 1.62), v2(0.46, 1.68), v2(0.66, 2.2), v2(0.02, 2.36), v2(-0.3, 2.8), v2(-0.06, 2.24), v2(0.48, 2.08), v2(0.3, 1.58), v2(0.8, 1.48), v2(0.48, 1.02) }, { thick = 0.36, bevel = 0.02, glow = true, edge = h.c.coreLight })
	riser(h, { { 0, 0.24, -0.18 }, { 0.38, 0.28, -0.24 }, { 0.6, 0.62, -0.42 }, { 0.9, 0.44, 0.02 } }, { thick = 0.42, trim = 0.05, face = h.c.guardDark, edge = h.c.guard, line = h.c.coreLight })
	for _, z in ipairs({ -1, 1 }) do -- zigzag vanes to the sides
		h:at("Left", CFrame.new(0.1, 0, 0) * CFrame.Angles(0, rad(90), 0), function()
			for _, y in ipairs({ -1, 1 }) do
				h:plate("Left", { v2(z * 0.12, y * 0.42), v2(z * 0.62, y * 0.6), v2(z * 0.52, y * 0.82), v2(z * 1.1, y * 1.3), v2(z * 0.36, y * 0.96), v2(z * 0.44, y * 0.76), v2(z * 0.12, y * 0.7) }, { thick = 0.14, face = h.c.guard, edge = h.c.coreLight })
			end
		end)
	end
	arrow(h, string(h, v2(-0.8, 3.08), 0.35, 0.06, true).X, 1.8, 1.1, { v2(-0.3, 0.06), v2(-0.2, 0.36), v2(0, 0.12), v2(0.16, 0.2), v2(0.9, 0), v2(0.16, -0.2), v2(0, -0.12), v2(-0.2, -0.36), v2(-0.3, -0.06) })
end

function bows.VoidReaper(h)
	local path = { v2(0.05, 0.4), v2(2.3, 0.9), v2(0.5, 2.7), v2(-1.35, 3.35) }
	local hooks = {}
	for i = 0, 4 do
		hooks[i + 1] = { 0.2 + i * 0.145, 0.46 - i * 0.03, 0.42, 0.055 }
	end
	pair(h, limb(path, { width = 0.86, front = hooks, back = { { 0.6, 0.3, 0.5, 0.08 } } }), { map = honed(path, 0.86), thick = 0.34, bevel = 0.09, trim = 0.08, neon = true, face = h.c.blade, edge = h.c.guard })
	pair(h, limb(path, { width = 0.24, from = 0.1, to = 0.9 }), { thick = 0.38, bevel = 0.02, glow = true, edge = h.c.core })
	horn(h, { v3(-0.05, 0.5, 0), v3(-0.5, 0.7, 0), v3(-0.62, 1.2, 0), v3(-0.16, 1.7, 0) }, 0.34, h.c.guard, h.c.coreLight)
	riser(h, { { 0, 0.26, -0.18 }, { 0.4, 0.3, -0.26 }, { 0.68, 0.86, -0.24 }, { 1.1, 0.6, 0.2 } }, { thick = 0.46, trim = 0.06, neon = true, face = h.c.bladeDark, edge = h.c.guard })
	pair(h, { v2(0.36, 0.44), v2(0.66, 0.7), v2(0.36, 1.06), v2(0.1, 0.7) }, { thick = 0.62, bevel = 0.08, glow = true })
	for _, z in ipairs({ -1, 1 }) do -- claws holding the void
		horn(h, { v3(0.3, 0.7, z * 0.15), v3(0.5, 0.9, z * 0.85), v3(1, 0.75, z * 0.95), v3(1.5, 0.45, z * 0.4) }, 0.32, h.c.guard, h.c.coreLight, v3(0, 1, 0))
	end
	arrow(h, string(h, v2(-1.1, 3.24), 0.4, 0.07, true).X, 2.3, 1.3, { v2(-0.1, 0), v2(-0.66, 0.42), v2(0, 0.34), v2(0.16, 0.14), v2(0.95, 0), v2(0.16, -0.14), v2(0, -0.34), v2(-0.66, -0.42) })
end

function bows.SolarBrand(h)
	local path = { v2(0.3, 0.7), v2(2.1, 1.3), v2(0.6, 2.7), v2(-1, 3.6) }
	pair(h, limb(path, { width = 0.74, back = { { 0.8, 0.26, 0.4, 0.06 } } }), { map = honed(path, 0.74), thick = 0.32, bevel = 0.09, trim = 0.09, neon = true, face = h.c.guard, edge = h.c.guard })
	for i = 0, 4 do -- feathers of light opening along the limb
		local at, size = along(path, 0.16 + i * 0.16), 1 - i * 0.13
		local out = v2(1, 0.36 + i * 0.3).Unit
		local side = v2(-out.Y, out.X)
		pair(h, { at - side * 0.18, at + out * 0.5 * size - side * 0.2, at + out * 1.15 * size, at + out * 0.5 * size + side * 0.2, at + side * 0.18 }, { thick = 0.14, bevel = 0.05, trim = 0.05, face = h.c.blade, edge = h.c.guard, line = h.c.guard })
	end
	pair(h, limb(path, { width = 0.2, from = 0.08, to = 0.86 }), { thick = 0.38, bevel = 0.02, glow = true, edge = WHITE })
	-- sun disc turned to the enemy, its rays around the hand
	local rays = {}
	for i = 0, 23 do
		local a, r = i / 24 * math.pi * 2, i % 2 == 1 and 0.74 or (i % 4 == 0 and 1.34 or 1.02)
		rays[i + 1] = v2(math.sin(a) * r, math.cos(a) * r)
	end
	h:at("Left", CFrame.new(0.42, 0, 0) * CFrame.Angles(0, rad(90), 0), function()
		h:plate("Left", rays, { thick = 0.16, bevel = 0.05, face = h.c.guard, edge = h.c.bladeLight })
		h:plate("Left", disc(0, 0, 0.62, 20), { thick = 0.26, trim = 0.07, face = h.c.guardDark, edge = h.c.guard })
		h:plate("Left", disc(0, 0, 0.42, 18), { thick = 0.36, bevel = 0.1, glow = true })
	end)
	riser(h, { { 0, 0.3, -0.16 }, { 0.38, 0.34, -0.2 }, { 0.8, 0.7, -0.05 }, { 1.2, 0.8, 0.4 } }, { thick = 0.4, trim = 0.06, face = h.c.guard, edge = h.c.bladeLight, line = WHITE })
	arrow(h, string(h, v2(-0.76, 3.44), 0.4, 0.07, true).X, 2.3, 1.35, { v2(-0.3, 0), v2(-0.2, 0.2), v2(-0.42, 0.44), v2(0.02, 0.26), v2(0.24, 0.12), v2(1, 0), v2(0.24, -0.12), v2(0.02, -0.26), v2(-0.42, -0.44), v2(-0.2, -0.2) })
end

function bows.DragonFury(h)
	-- wings: arm bone, three fingers and burning membranes between them
	local root, wrist = v2(0.15, 0.55), v2(1.5, 1.75)
	local tips = { v2(-1.3, 4), v2(0.35, 3.75), v2(1.7, 3.55), v2(2.5, 2.7) }
	pair(h, { root, v2(1.2, 1.1), v2(1.75, 1.7), tips[4], v2(1.95, 2.8), tips[3], v2(1.15, 2.95), tips[2], v2(0.1, 3.05), tips[1], v2(-0.3, 2.6), v2(0.1, 1.5) }, { thick = 0.16, bevel = 0.04, trim = 0.08, neon = true, face = h.c.blade, edge = h.c.core })
	for i, tip in ipairs(tips) do
		local bend = wrist:Lerp(tip, 0.5) + v2(i == 1 and 0.55 or 0.14, 0.2)
		h.solid.Left:lock({ path = { v3(wrist.X, wrist.Y, 0), v3(bend.X, bend.Y, 0), v3(tip.X, tip.Y, 0) * 1.03 }, width = 0.3, thick = 0.4, root = h.c.guard, tip = h.c.coreLight, shade = h.c.guardDark, normal = v3(0, 0, 1), start = 1, steps = 7 })
		h.solid.Left:lock({ path = { v3(wrist.X, -wrist.Y, 0), v3(bend.X, -bend.Y, 0), v3(tip.X, -tip.Y, 0) * 1.03 }, width = 0.3, thick = 0.4, root = h.c.guard, tip = h.c.coreLight, shade = h.c.guardDark, normal = v3(0, 0, 1), start = 1, steps = 7 })
	end
	pair(h, { v2(0, 0.5), v2(0.5, 0.45), v2(1.3, 1.1), v2(1.95, 1.5), v2(1.62, 1.98), v2(1.2, 1.7), v2(0.7, 1.2), v2(0.1, 0.95) }, { map = honed({ v2(0.1, 0.7), v2(0.8, 0.9), v2(1.2, 1.4), v2(1.9, 1.7) }, 0.42), thick = 0.46, bevel = 0.08, trim = 0.05, face = h.c.guardDark, edge = h.c.guard, line = h.c.guard })
	for i = 0, 2 do -- scales up the arm
		local at, s = v2(0.42, 0.78):Lerp(v2(1.45, 1.6), i / 2), 0.2 - i * 0.02
		pair(h, { at + v2(-s, 0), at + v2(0, -s), at + v2(s * 1.3, s * 1.3), at + v2(0, s) }, { thick = 0.56, bevel = 0.04, glow = true })
	end
	-- dragon head biting on the arrow
	local function muzzle(p) -- narrower towards the nose
		return v3(p.X, p.Y + REST, p.Z * (1.25 - 0.4 * p.X))
	end
	h:plate("Left", { v2(0, 0.1), v2(0.8, 0.14), v2(0.92, -0.02), v2(1.1, 0.16), v2(1.3, 0.16), v2(1.46, -0.06), v2(1.66, 0.2), v2(1.98, 0.02), v2(2, 0.4), v2(1.82, 0.62), v2(1.3, 0.56), v2(0.98, 0.86), v2(0.5, 0.92), v2(-0.1, 0.7) }, { thick = 0.62, bevel = 0.12, trim = 0.05, face = h.c.guardDark, edge = h.c.guard, line = h.c.guard, map = muzzle })
	h:plate("Left", { v2(0, -0.1), v2(0.7, -0.14), v2(0.84, 0.02), v2(1, -0.16), v2(1.3, -0.18), v2(1.46, 0), v2(1.62, -0.26), v2(1.4, -0.52), v2(0.7, -0.5), v2(-0.1, -0.7) }, { thick = 0.56, bevel = 0.12, trim = 0.05, face = h.c.guardDark, edge = h.c.guard, line = h.c.guard, map = muzzle })
	h:plate("Left", { v2(0.66, 0.4), v2(1.16, 0.46), v2(0.86, 0.68), v2(0.6, 0.66) }, { thick = 0.7, bevel = 0.03, glow = true, face = h.c.coreLight, map = muzzle }) -- eyes
	for _, z in ipairs({ -1, 1 }) do
		h.solid.Left:lock({ path = { v3(0.4, 0.7, z * 0.2), v3(0.2, 1.1, z * 0.6), v3(-0.3, 1.2, z * 0.8), v3(-0.9, 0.95, z * 0.66) }, width = 0.3, thick = 0.24, root = h.c.guard, tip = h.c.coreLight, shade = h.c.guardDark, normal = v3(0, 1, 0), start = 1, taper = 1.5, steps = 8 })
		h.solid.Left:lock({ path = { v3(0.4, -0.1, z * 0.2), v3(0.2, -0.5, z * 0.55), v3(-0.2, -0.6, z * 0.7), v3(-0.7, -0.4, z * 0.6) }, width = 0.24, thick = 0.2, root = h.c.guard, tip = h.c.coreLight, shade = h.c.guardDark, normal = v3(0, -1, 0), start = 1, taper = 1.5, steps = 7 })
	end
	riser(h, { { 0, 0.26, -0.2 }, { 0.42, 0.3, -0.26 }, { 0.72, 0.5, -0.3 } }, { thick = 0.4, face = h.c.guardDark, edge = h.c.guard })
	arrow(h, string(h, v2(-1.1, 3.72), 0.45, 0.08, true).X, 2.85, 1.5, { v2(-0.14, 0), v2(-0.6, 0.4), v2(-0.1, 0.34), v2(0, 0.2), v2(0.3, 0.26), v2(1, 0), v2(0.3, -0.26), v2(0, -0.2), v2(-0.1, -0.34), v2(-0.6, -0.4) })
end

function bows.CelestialEdge(h)
	-- two nested crescents that never touch, tied by a star
	local outer = { v2(0.55, 0.75), v2(2.7, 1.2), v2(1.1, 3.1), v2(-1.2, 4.05) }
	local inner = { v2(0, 0.4), v2(1.5, 1), v2(0.5, 2.4), v2(-1, 3.1) }
	pair(h, limb(outer, { width = 0.66, front = { { 0.34, 0.5, 0.5, 0.06 }, { 0.62, 0.42, 0.6, 0.06 } } }), { map = honed(outer, 0.66), thick = 0.32, bevel = 0.09, trim = 0.08, neon = true, face = h.c.blade, edge = h.c.coreLight })
	pair(h, limb(inner, { width = 0.44, back = { { 0.55, 0.24, 0.4, 0.07 } } }), { map = honed(inner, 0.44), thick = 0.26, bevel = 0.04, trim = 0.05, face = h.c.guard, edge = h.c.guard:Lerp(WHITE, 0.4), line = WHITE })
	pair(h, limb(outer, { width = 0.16, from = 0.14, to = 0.84 }), { thick = 0.38, bevel = 0.02, glow = true })
	for i = 0, 2 do -- small stars floating between the crescents
		local at, s = along(outer, 0.4 + i * 0.2):Lerp(along(inner, 0.42 + i * 0.2), 0.5), 0.26 - i * 0.05
		pair(h, { at + v2(0, s * 1.4), at + v2(s * 0.24, s * 0.24), at + v2(s, 0), at + v2(s * 0.24, -s * 0.24), at + v2(0, -s * 1.4), at + v2(-s * 0.24, -s * 0.24), at + v2(-s, 0), at + v2(-s * 0.24, s * 0.24) }, { thick = 0.14, bevel = 0.04, glow = true, face = h.c.coreLight })
	end
	for _, z in ipairs({ -1, 1 }) do -- wings of light to the sides
		for i = 0, 2 do
			horn(h, { v3(0.2, 0.5 + i * 0.1, z * 0.1), v3(0.1, 0.9 + i * 0.26, z * (1.0 - i * 0.2)), v3(-0.3, 1.5 + i * 0.44, z * (1.36 - i * 0.26)) }, 0.36, h.c.blade, h.c.core, v3(1, 0, 0))
		end
	end
	riser(h, { { 0, 0.26, -0.18 }, { 0.4, 0.3, -0.24 }, { 0.76, 0.66, -0.2 }, { 1.2, 0.5, 0.2 } }, { thick = 0.44, trim = 0.06, face = h.c.guard, edge = h.c.guard:Lerp(WHITE, 0.4), line = WHITE })
	-- the star itself, facing forward, inside a halo
	h:at("Left", CFrame.new(0.5, 0, 0) * CFrame.Angles(0, rad(90), 0), function()
		local star = {}
		for i = 0, 15 do
			local a = i / 16 * math.pi * 2
			local r = i % 2 == 1 and 0.34 or (i % 4 == 0 and 1.3 or 0.74)
			star[i + 1] = v2(math.sin(a) * r, math.cos(a) * r)
		end
		h:plate("Left", star, { thick = 0.2, bevel = 0.08, face = h.c.guard, edge = h.c.guard:Lerp(WHITE, 0.4) })
		h:plate("Left", disc(0, 0, 0.32, 16), { thick = 0.4, bevel = 0.1, glow = true })
	end)
	h:at("Left", CFrame.new(0.5, 0, 0) * CFrame.Angles(0, 0, rad(90)), function(shape)
		shape:ring({ radius = 1.02, width = 0.12, bands = { { 0, h.c.coreLight }, { 0.5, h.c.core } }, segments = 36 })
		shape:at(CFrame.Angles(math.pi, 0, 0), function()
			shape:ring({ radius = 1.02, width = 0.12, bands = { { 0, h.c.coreLight }, { 0.5, h.c.core } }, segments = 36 })
		end)
	end)
	arrow(h, string(h, v2(-0.9, 3.9), 0.45, 0.08, true).X, 2.7, 1.6, { v2(-0.2, 0), v2(-0.14, 0.14), v2(-0.3, 0.46), v2(0.1, 0.14), v2(1.05, 0), v2(0.1, -0.14), v2(-0.3, -0.46), v2(-0.14, -0.14) })
end

return function(h)
	-- the colossal ones are drawn larger and shrunk, or they would dig into the floor
	local size = h.rank > 8 and 1 - (h.rank - 8) * 0.03 or 1
	h:at("Left", CFrame.identity, function()
		bows[h.id](h)
	end, Vector3.one * size)
	h:grip("Left", -0.42, 0.42, { radius = 0.13, pommel = false })
	h.rest.Left = 90
end
