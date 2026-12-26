-- Guerreiro: swords that grow from a chipped blade to colossal greatswords.
-- Blade along +Y, cutting edge towards +X.

local v2, v3, rad = Vector2.new, Vector3.new, math.rad
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)

-- Cutting edge full of hooked teeth, from (x, y0) up to y1.
local function teeth(list, count, y0, y1, x0, x1, depth)
	for i = 0, count - 1 do
		local a, b = i / count, (i + 1) / count
		local xa, xb = x0 + (x1 - x0) * a, x0 + (x1 - x0) * b
		local ya, yb = y0 + (y1 - y0) * a, y0 + (y1 - y0) * b
		table.insert(list, v2(xa, ya))
		table.insert(list, v2(xb + depth, ya + (yb - ya) * 0.62))
		table.insert(list, v2(xb + depth * 0.35, ya + (yb - ya) * 0.8))
	end
end

-- Two curved horns sweeping from the guard.
local function horns(h, reach, rise, width, color, tip)
	for _, side in ipairs({ -1, 1 }) do
		h.solid.Right:lock({ path = { v3(side * 0.1, 0.5, 0), v3(side * reach * 0.7, 0.35, 0), v3(side * reach, 0.5 + rise * 0.4, 0), v3(side * reach * 0.86, 0.5 + rise, 0) }, width = width, thick = width * 0.7, root = color, tip = tip, shade = h.c.guardDark, normal = v3(0, 0, 1), start = 0.9, taper = 1.4, steps = 9 })
	end
end

local swords = {}

function swords.RustySword(h)
	h:plate("Right", { v2(-0.3, 0.5), v2(0.3, 0.5), v2(0.32, 1.25), v2(0.2, 1.36), v2(0.33, 1.5), v2(0.33, 2.3), v2(0.24, 2.38), v2(0.33, 2.52), v2(0.3, 3.1), v2(0.02, 3.45), v2(-0.04, 3.2), v2(-0.3, 3.36) }, { thick = 0.17, bevel = 0.09 })
	h:plate("Right", { v2(-0.07, 0.6), v2(0.07, 0.6), v2(0.06, 2.7), v2(-0.06, 2.7) }, { thick = 0.19, bevel = 0.02, face = h.c.bladeDark, edge = h.c.guard })
	h:plate("Right", { v2(-0.62, 0.34), v2(0.62, 0.34), v2(0.7, 0.56), v2(-0.7, 0.56) }, { thick = 0.26, face = h.c.guard, edge = h.c.guard:Lerp(WHITE, 0.25) })
end

function swords.IronSword(h)
	h:plate("Right", h.mirrored({ v2(0.36, 0.5), v2(0.38, 2.9), v2(0.26, 3.3), v2(0, 3.8) }), { thick = 0.18, bevel = 0.11 })
	h:plate("Right", h.mirrored({ v2(0.09, 0.6), v2(0.08, 2.7), v2(0, 2.95) }), { thick = 0.2, bevel = 0.02, face = h.c.bladeDark, edge = h.c.bladeDark })
	h:plate("Right", h.mirrored({ v2(0.5, 0.26), v2(0.86, 0.44), v2(0.86, 0.66), v2(0.44, 0.58), v2(0, 0.72) }), { thick = 0.28, face = h.c.guard, edge = h.c.guard:Lerp(WHITE, 0.3) })
end

function swords.SoldierSword(h)
	h:plate("Right", { v2(-0.34, 0.5), v2(0.36, 0.5), v2(0.34, 1.6), v2(0.54, 3.1), v2(0.42, 3.62), v2(-0.36, 4.15), v2(-0.42, 2.6) }, { thick = 0.2, bevel = 0.12 })
	h:plate("Right", { v2(-0.24, 0.8), v2(0, 0.8), v2(0.08, 3.1), v2(-0.24, 3.4) }, { thick = 0.23, bevel = 0.02, trim = 0.04, face = h.c.bladeDark, edge = h.c.guard })
	h:plate("Right", h.mirrored({ v2(0.4, 0.2), v2(0.72, 0.24), v2(0.98, 0.6), v2(0.5, 0.56), v2(0.3, 0.78), v2(0, 0.7) }), { thick = 0.32, trim = 0.03, face = h.c.guard, edge = h.c.guard:Lerp(WHITE, 0.35), line = h.c.bladeLight })
end

function swords.KnightBlade(h)
	h:plate("Right", h.mirrored({ v2(0.24, 0.5), v2(0.24, 0.95), v2(0.56, 1.2), v2(0.4, 1.5), v2(0.46, 3.6), v2(0, 4.6) }), { thick = 0.22, bevel = 0.13 })
	h:plate("Right", h.mirrored({ v2(0.08, 1.2), v2(0.07, 3.3), v2(0, 3.8) }), { thick = 0.26, bevel = 0.02, glow = true })
	h:plate("Right", h.mirrored({ v2(0.3, 0.16), v2(0.9, 0.36), v2(1.16, 0.82), v2(0.62, 0.62), v2(0.3, 0.8), v2(0, 0.76) }), { thick = 0.34, trim = 0.05, face = h.c.guardDark, edge = h.c.guard, line = h.c.guard:Lerp(WHITE, 0.3) })
	h:gem("Right", 0, 0.5, 0.2, 0.4)
end

function swords.RedcliffSword(h)
	h:plate("Right", { v2(-0.26, 0.5), v2(0.3, 0.5), v2(0.36, 1.4), v2(0.66, 2.6), v2(0.7, 3.4), v2(0.34, 4.3), v2(-0.42, 5), v2(-0.22, 4.1), v2(-0.42, 3.95), v2(-0.2, 3.3), v2(-0.36, 2.2) }, { thick = 0.22, bevel = 0.08, trim = 0.06, face = h.c.core:Lerp(BLACK, 0.45), edge = h.c.bladeLight, line = h.c.guard })
	h:plate("Right", { v2(-0.1, 1), v2(0.06, 1), v2(0.28, 2.7), v2(0.12, 3.8), v2(0.02, 2.6) }, { thick = 0.28, bevel = 0.02, glow = true })
	horns(h, 0.95, 0.7, 0.3, h.c.guard, h.c.bladeLight)
	h:gem("Right", 0, 0.45, 0.24, 0.42)
end

function swords.FrostFang(h)
	h:plate("Right", { v2(-0.3, 0.6), v2(0.34, 0.6), v2(0.56, 1.5), v2(0.4, 1.7), v2(0.74, 2.7), v2(0.46, 2.9), v2(0.62, 3.8), v2(0.1, 5.2), v2(-0.2, 4), v2(-0.42, 3.9), v2(-0.3, 2.6), v2(-0.56, 2.5), v2(-0.34, 1.5) }, { thick = 0.3, bevel = 0.2, face = h.c.blade, edge = h.c.bladeLight })
	h:plate("Right", { v2(-0.12, 0.9), v2(0.12, 0.9), v2(0.24, 2.5), v2(0.1, 4.4), v2(-0.1, 2.7) }, { thick = 0.36, bevel = 0.08, glow = true })
	for i, spike in ipairs({ { 0.5, 1.5, 0.24 }, { -0.5, 1.35, 0.24 }, { 0.95, 1, 0.2 }, { -0.95, 0.85, 0.2 } }) do -- crystals bursting out of the guard
		h.solid.Right:lock({ path = { v3(spike[1] * 0.2, 0.4, 0), v3(spike[1] * 0.7, 0.6, 0), v3(spike[1] * 1.15, 0.5 + spike[2] * 0.7, 0) }, width = spike[3] * 1.4, thick = 0.3, root = h.c.guard, tip = i % 2 == 0 and h.c.coreLight or WHITE, shade = h.c.guardDark, normal = v3(0, 0, 1), start = 1, taper = 1.8, steps = 4 })
	end
	h:gem("Right", 0, 0.46, 0.24, 0.44)
end

function swords.FlameEdge(h)
	local outline = { v2(-0.3, 0.6) } -- flame-shaped blade
	for i = 0, 15 do
		local t = i / 15
		table.insert(outline, v2((0.52 + 0.14 * t) * (1 - t ^ 5) + 0.13 * math.sin(t * 17), 0.65 + t * 4.7))
	end
	table.insert(outline, v2(0.1, 5.75))
	for i = 15, 0, -1 do
		local t = i / 15
		table.insert(outline, v2(-(0.4 + 0.1 * t) * (1 - t ^ 5) + 0.13 * math.sin(t * 17), 0.65 + t * 4.55))
	end
	h:plate("Right", outline, { thick = 0.26, bevel = 0.05, trim = 0.1, neon = true, face = h.c.blade, edge = h.c.coreLight })
	h:plate("Right", { v2(-0.08, 1), v2(0.1, 1), v2(0.2, 2.1), v2(-0.02, 3), v2(0.14, 4.4), v2(-0.12, 3.1), v2(0.04, 2.1) }, { thick = 0.3, bevel = 0.02, glow = true, edge = h.c.core })
	horns(h, 1.15, 1.1, 0.36, h.c.guard, h.c.coreLight)
	horns(h, 0.75, -0.75, 0.24, h.c.guard, h.c.guardDark)
	h:gem("Right", 0, 0.42, 0.3, 0.46)
end

function swords.StormCleaver(h)
	h:plate("Right", { v2(-0.36, 0.6), v2(0.4, 0.6), v2(0.5, 1.2), v2(0.9, 1.5), v2(1.02, 4.4), v2(0.72, 5.1), v2(-0.1, 5.8), v2(-0.44, 5.1), v2(-0.2, 4.6), v2(-0.52, 4.2), v2(-0.52, 2.2), v2(-0.24, 1.9), v2(-0.5, 1.4) }, { thick = 0.3, bevel = 0.08, trim = 0.1, neon = true, face = h.c.blade, edge = h.c.bladeLight })
	h:plate("Right", { v2(-0.1, 1.1), v2(0.2, 1.7), v2(0.02, 1.8), v2(0.42, 2.8), v2(0.18, 2.9), v2(0.5, 4.6), v2(-0.06, 3.1), v2(0.14, 3), v2(-0.2, 2), v2(0, 1.9) }, { thick = 0.36, bevel = 0.02, glow = true, edge = h.c.coreLight })
	for _, side in ipairs({ -1, 1 }) do -- zigzag wings
		h:plate("Right", { v2(side * 0.1, 0.2), v2(side * 0.7, 0.36), v2(side * 0.62, 0.62), v2(side * 1.42, 1.1), v2(side * 0.72, 0.92), v2(side * 0.8, 0.72), v2(side * 0.1, 0.7) }, { thick = 0.34, face = h.c.guard, edge = h.c.coreLight })
	end
	h:gem("Right", 0, 0.46, 0.3, 0.5)
end

function swords.VoidReaper(h)
	local outline = { v2(-0.42, 0.65), v2(0.42, 0.65), v2(0.55, 1.1) }
	teeth(outline, 8, 1.2, 5.6, 0.5, 0.62, 0.42)
	for _, p in ipairs({ v2(0.66, 5.7), v2(0.3, 6.5), v2(-0.34, 7), v2(-0.2, 6.2), v2(-0.52, 5.4), v2(-0.62, 2.6) }) do
		table.insert(outline, p)
	end
	h:plate("Right", outline, { thick = 0.34, bevel = 0.05, trim = 0.08, neon = true, face = h.c.blade, edge = h.c.bladeLight })
	h:plate("Right", { v2(-0.2, 1.1), v2(0.02, 1.1), v2(0.1, 2.6), v2(-0.02, 2.9), v2(0.12, 4.4), v2(-0.12, 5.9), v2(-0.2, 4.2), v2(-0.3, 2.9) }, { thick = 0.38, bevel = 0.02, glow = true, edge = h.c.core })
	horns(h, 1.2, 1.25, 0.42, h.c.bladeDark, h.c.core)
	horns(h, 0.9, -0.95, 0.3, h.c.guard, h.c.coreLight)
	h:gem("Right", 0, 0.46, 0.34, 0.56)
end

function swords.SolarBrand(h)
	h:plate("Right", h.mirrored({ v2(0.3, 1), v2(0.36, 1.7), v2(0.66, 2.2), v2(0.52, 2.6), v2(0.74, 5.2), v2(0.9, 5.7), v2(0.48, 6), v2(0, 7) }), { thick = 0.34, bevel = 0.07, trim = 0.1, neon = true, face = h.c.blade, edge = WHITE })
	h:plate("Right", h.mirrored({ v2(0.14, 1.4), v2(0.1, 3.2), v2(0.2, 4), v2(0.08, 4.4), v2(0, 5.8) }), { thick = 0.4, bevel = 0.03, face = h.c.guard, edge = h.c.bladeLight })
	-- sun disc around the guard
	local rays = {}
	for i = 0, 23 do
		local a, r = i / 24 * math.pi * 2, i % 2 == 1 and 0.72 or (i % 4 == 0 and 1.3 or 1)
		table.insert(rays, v2(-math.sin(a) * r, 0.75 + math.cos(a) * r))
	end
	h:plate("Right", rays, { thick = 0.3, bevel = 0.06, face = h.c.guard, edge = h.c.bladeLight })
	local disc, core = {}, {}
	for i = 0, 19 do
		local a = i / 20 * math.pi * 2
		disc[i + 1], core[i + 1] = v2(-math.sin(a) * 0.56, 0.75 + math.cos(a) * 0.56), v2(-math.sin(a) * 0.36, 0.75 + math.cos(a) * 0.36)
	end
	h:plate("Right", disc, { thick = 0.46, trim = 0.06, face = h.c.guardDark, edge = h.c.guard })
	h:plate("Right", core, { thick = 0.54, bevel = 0.12, glow = true })
end

function swords.DragonFury(h)
	local outline = { v2(-0.5, 0.7), v2(0.5, 0.7), v2(0.7, 1.3) }
	teeth(outline, 6, 1.4, 5.7, 0.62, 0.86, 0.5)
	for _, p in ipairs({ v2(0.95, 5.8), v2(0.86, 6.6), v2(0.2, 7.4), v2(-0.9, 7.9), v2(-0.36, 7), v2(-0.8, 6.8), v2(-0.5, 5.9), v2(-0.86, 5.6), v2(-0.58, 4.6), v2(-0.92, 4.2), v2(-0.62, 3.2), v2(-0.7, 1.6) }) do
		table.insert(outline, p)
	end
	h:plate("Right", outline, { thick = 0.4, bevel = 0.06, trim = 0.09, neon = true, face = h.c.blade, edge = h.c.guard })
	for i = 0, 6 do -- glowing scales climbing the blade
		local y, s = 1.5 + i * 0.76, 0.34 - i * 0.018
		h:plate("Right", { v2(-s, y), v2(0, y - 0.22), v2(s, y), v2(0, y + 0.42) }, { thick = 0.46, bevel = 0.04, trim = 0.05, neon = true, face = h.c.guardDark, edge = h.c.guard })
	end
	horns(h, 1.5, 1.7, 0.52, h.c.guard, h.c.coreLight)
	horns(h, 1.1, 0.7, 0.36, h.c.guardDark, h.c.core)
	horns(h, 0.95, -1, 0.34, h.c.guard, h.c.coreLight)
	h:gem("Right", 0, 0.5, 0.4, 0.66)
end

function swords.CelestialEdge(h)
	for _, side in ipairs({ -1, 1 }) do -- split blade around a floating core
		h:plate("Right", { v2(side * 0.12, 1.1), v2(side * 0.56, 0.9), v2(side * 0.62, 1.7), v2(side * 0.98, 2.3), v2(side * 0.7, 2.7), v2(side * 0.82, 5.2), v2(side * 0.62, 6.5), v2(side * 0.1, 7.8), v2(side * 0.26, 6.2), v2(side * 0.2, 4), v2(side * 0.34, 2.6) }, { thick = 0.34, bevel = 0.06, trim = 0.08, neon = true, face = h.c.blade, edge = WHITE })
	end
	h:plate("Right", h.mirrored({ v2(0, 1.3), v2(0.17, 2.4), v2(0.08, 3.6), v2(0.12, 4.8), v2(0, 6.6) }), { thick = 0.24, bevel = 0.05, glow = true })
	h:plate("Right", { v2(0, -0.35), v2(0.28, 0.42), v2(1.3, 0.7), v2(0.28, 0.98), v2(0, 1.9), v2(-0.28, 0.98), v2(-1.3, 0.7), v2(-0.28, 0.42) }, { thick = 0.44, bevel = 0.07, trim = 0.05, face = h.c.guard, edge = h.c.guard:Lerp(WHITE, 0.4), line = WHITE })
	horns(h, 1.35, 1.6, 0.3, h.c.blade, h.c.coreLight)
	h:gem("Right", 0, 0.7, 0.36, 0.6)
end

return function(h)
	swords[h.id](h)
	h:grip("Right", -0.75 - h.rank * 0.06, 0.4, { radius = 0.12, pommel = 0.18 + h.rank * 0.012 })
	h.rest.Right = 52
end
