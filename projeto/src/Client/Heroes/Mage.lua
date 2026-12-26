-- Mago: crooked moon hat, long two-tone hair, armoured mantle and split robe tails.

local v3, v2, rad = Vector3.new, Vector2.new, math.rad
local TAU = math.pi * 2
local BLACK = Color3.new()

---------------------------------------------------------------- drawing helpers
-- Draws into the solid and glowing shapes of a limb inside a transformed space.
local function place(h, limb, cframe, draw)
	h.solid[limb]:at(cframe, function()
		h.glow[limb]:at(cframe, draw)
	end)
end

-- Runs draw() and moves every point it made with map(point).
local function warp(h, limb, draw, map)
	local shapes = { h.solid[limb], h.glow[limb] }
	local first = { #shapes[1].points + 1, #shapes[2].points + 1 }
	draw()
	for i, shape in ipairs(shapes) do
		for p = first[i], #shape.points do
			shape.points[p] = map(shape.points[p])
		end
	end
end

local function bezier(path, t)
	local list = table.clone(path)
	for size = #list - 1, 1, -1 do
		for i = 1, size do
			list[i] = list[i]:Lerp(list[i + 1], t)
		end
	end
	return list[1]
end

-- Tapered tube along a curve. rings = { { t, radius, colour }, ... }
local function tube(shape, path, rings, segments)
	local previous
	for _, ring in ipairs(rings) do
		local t = ring[1]
		local tangent = (bezier(path, math.min(t + 0.02, 1)) - bezier(path, math.max(t - 0.02, 0))).Unit
		local out = tangent:Cross(Vector3.xAxis).Unit
		local side = out:Cross(tangent)
		local at, row = bezier(path, t), { color = ring[3] }
		for i = 0, segments - 1 do
			local a = i / segments * TAU
			row[i + 1] = shape:point(at + (side * math.cos(a) + out * math.sin(a)) * ring[2])
		end
		if previous then
			for i = 1, segments do
				local j = i % segments + 1
				shape:quad(previous[i], previous[j], row[j], row[i], { previous.color, previous.color, row.color, row.color })
			end
		end
		previous = row
	end
end

-- Hanging strip of cloth with metal edges, a glowing seam and runes.
-- o = { path, normal = side that is seen, from, to = widths at both ends, point = how far
-- the middle hangs below the corners, cup = how much the edges bend back, face, back, runes }
local function cloth(h, limb, o)
	local c, shape, glow = h.c, h.solid[limb], h.glow[limb]
	local normal, cup, point = o.normal.Unit, o.cup or 0.2, o.point or 0.2
	local function at(u, t, lift)
		local s = t * (1 - point * math.abs(u) ^ 1.3)
		local tangent = (bezier(o.path, math.min(s + 0.02, 1)) - bezier(o.path, math.max(s - 0.02, 0))).Unit
		local side = tangent:Cross(normal).Unit
		local out = side:Cross(tangent)
		local half = (o.from + (o.to - o.from) * t) / 2
		return bezier(o.path, s) + side * u * half + out * (lift - cup * half * u * u), half
	end
	local edge = 0.055
	local rows = { 0, 0.18, 0.36, 0.54, 0.72, 0.86, 0.96, 1 }
	for face = 1, -1, -2 do
		local lines = {}
		for i, t in ipairs(rows) do
			local _, half = at(0, t, 0)
			local trim = 1 - math.min(edge / half, 0.4)
			lines[i] = {}
			for k, u in ipairs({ -1, -trim, -0.5, 0, 0.5, trim, 1 }) do
				lines[i][k] = shape:point(at(u, t, 0.03 * face))
			end
		end
		for i = 1, #rows - 1 do
			for k = 1, 6 do
				local metal = k == 1 or k == 6 or i == #rows - 1
				local color = metal and c.trim or face == 1 and o.face or o.back
				local a, b, d, e = lines[i][k], lines[i][k + 1], lines[i + 1][k + 1], lines[i + 1][k]
				if face == 1 then
					shape:quad(a, b, d, e, color)
				else
					shape:quad(e, d, b, a, color)
				end
			end
		end
	end
	local function seam(u0, t0, u1, t1, width)
		local a, half = at(u0, t0, 0.05)
		local b, half2 = at(u1, t1, 0.05)
		local a2, b2 = at(u0 + width / half, t0, 0.05), at(u1 + width / half2, t1, 0.05)
		glow:quad(glow:point(a), glow:point(a2), glow:point(b2), glow:point(b), c.glow)
	end
	for _, u in ipairs({ -1, 1 }) do -- glowing line that follows the border
		for i = 1, #rows - 2 do
			local function inner(t)
				local _, half = at(0, t, 0)
				return u * (1 - 0.15 / half) - (u > 0 and 0.035 / half or 0)
			end
			seam(inner(rows[i]), rows[i], inner(rows[i + 1]), rows[i + 1], 0.035)
		end
	end
	for i = 1, o.runes or 0 do -- column of cut runes, larger towards the hem
		local t = 0.4 + 0.44 * (i - 1) / math.max(o.runes - 1, 1)
		local size = 0.07 + 0.025 * i
		local _, half = at(0, t, 0)
		local tall = size * 1.8 / (o.path[1] - o.path[#o.path]).Magnitude
		local function diamond(k)
			return { glow:point(at(0, t - tall * k, 0.055)), glow:point(at(size * k / half, t, 0.055)), glow:point(at(0, t + tall * k, 0.055)), glow:point(at(-size * k / half, t, 0.055)) }
		end
		local outer, inner, core = diamond(1), diamond(0.66), diamond(0.34)
		for k = 1, 4 do
			local n = k % 4 + 1
			glow:quad(outer[k], outer[n], inner[n], inner[k], c.glow)
		end
		glow:quad(core[1], core[2], core[3], core[4], c.glowLight)
	end
end

-- Crescent moon outline, horns up. `bite` 0..1 = how deep the dark disc cuts.
local function moon(radius, bite)
	local list, open = {}, rad(38)
	for i = 0, 14 do
		local a = open + (TAU - open * 2) * i / 14
		table.insert(list, v2(math.sin(a), math.cos(a)) * radius)
	end
	local tipX, tipY = math.sin(open) * radius, math.cos(open) * radius
	local low = radius * (1 - 2 * (1 - bite))
	for i = 1, 9 do
		local k = i / 10
		local x = -tipX + tipX * 2 * k
		table.insert(list, v2(x * (1 + 0.9 * math.sin(k * math.pi)), tipY - (tipY - low) * math.sin(k * math.pi) ^ 0.7))
	end
	return list
end

local STAR = { v2(0, 1), v2(0.2, 0.2), v2(0.75, 0), v2(0.2, -0.2), v2(0, -1), v2(-0.2, -0.2), v2(-0.75, 0), v2(-0.2, 0.2) }
local function star(size)
	local list = {}
	for i, p in ipairs(STAR) do
		list[i] = p * size
	end
	return list
end

---------------------------------------------------------------- pieces
local function legs(h)
	local c, w = h.c, h.w
	h:sides(function(side, _, leg)
		local x = 0.43 * side * w
		h:boot(leg, x, 2.12)
		h:plate(leg, { v2(0, -0.62), v2(0.2, -0.36), v2(0.3, 0.44), v2(0, 0.72), v2(-0.3, 0.44), v2(-0.2, -0.36) }, CFrame.new(x, 1.12, -0.4), { curve = 0.42, thick = 0.12, neon = true })
		h:plate(leg, { v2(0, -0.34), v2(0.34, 0.06), v2(0.4, 0.42), v2(0.14, 0.26), v2(0, 0.56), v2(-0.14, 0.26), v2(-0.4, 0.42), v2(-0.34, 0.06) }, CFrame.new(x, 2.06, -0.42) * CFrame.Angles(rad(-6), 0, 0), { curve = 0.46, thick = 0.14 })
		h:gem(leg, CFrame.new(x, 2.1, -0.5), 0.13)
		h:plate(leg, { v2(0, -0.3), v2(0.3, -0.06), v2(0.26, 0.16), v2(0, 0.08), v2(-0.26, 0.16), v2(-0.3, -0.06) }, CFrame.new(x, 0.4, -0.72) * CFrame.Angles(rad(48), 0, 0), { thick = 0.12, trim = 0.04 })
	end)
end

local function sleeves(h)
	local c, w = h.c, h.w
	h:sides(function(side, arm)
		local x = 1.08 * side * w
		-- fitted upper sleeve, then a bell that hangs lower behind the hand
		h:loft(arm, {
			{ y = 3.62, w = 0.6, d = 0.64, x = x, color = c.main }, { y = 3.7, w = 0.68, d = 0.72, x = x, color = c.trim }, { y = 3.78, w = 0.62, d = 0.66, x = x, color = c.trim }, { y = 3.8, w = 0.58, d = 0.62, x = x, color = c.main }, { y = 4.3, w = 0.64, d = 0.68, x = x, color = c.main },
		}, { segments = 16 })
		warp(h, arm, function()
			h:loft(arm, { -- lining, metal hem, then the outside
				{ y = 3.5, w = 0.5, d = 0.54, x = x * 1.02, color = c.under }, { y = 2.84, w = 0.98, d = 1.32, x = x * 1.14, r = 0.9, color = c.clothDark }, { y = 2.8, w = 1.06, d = 1.42, x = x * 1.14, r = 0.9, color = c.trim }, { y = 2.9, w = 1.04, d = 1.38, x = x * 1.13, r = 0.9, color = c.trim },
				{ y = 2.91, w = 1.0, d = 1.34, x = x * 1.13, r = 0.9, color = c.cloth }, { y = 3.2, w = 0.8, d = 0.98, x = x * 1.08, r = 0.8, color = c.cloth }, { y = 3.5, w = 0.64, d = 0.7, x = x * 1.02, r = 0.7, color = c.cloth }, { y = 3.68, w = 0.58, d = 0.62, x = x, color = c.clothDark },
			}, { segments = 16, top = false, bottom = false })
			h:loft(arm, {
				{ y = 2.95, w = 1.04, d = 1.38, x = x * 1.13, r = 0.9, color = c.glow }, { y = 3.02, w = 1.0, d = 1.31, x = x * 1.12, r = 0.9, color = c.glowLight },
			}, { segments = 16, neon = true, top = false, bottom = false })
		end, function(p)
			local low = math.clamp((3.6 - p.Y) / 0.8, 0, 1)
			return p - v3(0, math.max(p.Z + 0.2, 0) * 0.85 * low, -math.max(p.Z, 0) * 0.35 * low)
		end)
		-- bracer
		h:loft(arm, {
			{ y = 2.74, w = 0.5, d = 0.56, x = x * 1.04, color = c.trim }, { y = 2.82, w = 0.52, d = 0.58, x = x * 1.04, color = c.trim }, { y = 2.84, w = 0.48, d = 0.54, x = x * 1.04, color = c.main }, { y = 3.2, w = 0.54, d = 0.6, x = x * 1.03, color = c.main },
		}, { segments = 14 })
		-- shoulder: two shells and a standing moon
		for layer = 0, 1 do
			local size = 0.87 - layer * 0.13
			h.solid[arm]:at(CFrame.new(side * (1.08 + layer * 0.02) * w, 4.72 - layer * 0.26, 0) * CFrame.Angles(0, 0, rad(-side * (26 - layer * 8))), function(shape)
				shape:loft({
					{ y = -0.24 * size, w = 0.96 * size, d = 1.12 * size, color = c.dark }, { y = -0.22 * size, w = 1.06 * size, d = 1.22 * size, color = c.trim }, { y = -0.14 * size, w = 1.06 * size, d = 1.22 * size, color = c.trim },
					{ y = -0.13 * size, w = size, d = 1.16 * size, r = 0.6, color = c.main }, { y = 0.12 * size, w = 0.9 * size, d = 1.02 * size, r = 0.7, color = c.main }, { y = 0.32 * size, w = 0.56 * size, d = 0.64 * size, r = 0.9, color = c.light }, { y = 0.38 * size, w = 0.14, d = 0.16, r = 1, color = c.light },
				}, { segments = 16 })
			end)
		end
		h:plate(arm, moon(0.42, 0.62), CFrame.new(side * 1.34 * w, 5.12, -0.04) * CFrame.Angles(0, 0, rad(-side * 24)) * CFrame.Angles(0, rad(-side * 24), 0), { thick = 0.13, trim = 0.03, face = c.trim, edge = c.trim, line = c.trim:Lerp(Color3.new(1, 1, 1), 0.4) })
		h.glow[arm]:at(CFrame.new(side * 1.38 * w, 5.22, -0.04) * CFrame.Angles(0, 0, rad(-side * 24)), function(shape)
			shape:plate(star(0.17), { thick = 0.12, bevel = 0.03, face = c.glowLight, edge = c.glow })
		end)
	end)
end

local function robe(h)
	local c, w = h.c, h.w
	-- bodice: two fitted halves over a cloth front, laced by light
	for _, side in ipairs({ -1, 1 }) do
		h:plate("Chest", { v2(side * 0.05, -0.5), v2(side * 0.36, -0.4), v2(side * 0.66, 0.16), v2(side * 0.6, 0.5), v2(side * 0.3, 0.5), v2(side * 0.18, 0.12) }, CFrame.new(0, 4.24, -0.46 * w) * CFrame.Angles(rad(5), 0, 0), { curve = 0.9, thick = 0.16 })
		h:plate("Chest", { v2(side * 0.05, -0.34), v2(side * 0.5, -0.3), v2(side * 0.4, 0.06), v2(side * 0.46, 0.34), v2(side * 0.05, 0.2) }, CFrame.new(0, 3.6, -0.4 * w), { curve = 0.6, thick = 0.12, face = c.cloth, edge = c.clothDark, trim = 0.035 })
	end
	h:plate("Chest", { v2(-0.6, -0.5), v2(0, -0.8), v2(0.6, -0.5), v2(0.7, 0.4), v2(-0.7, 0.4) }, CFrame.new(0, 4.24, 0.42 * w) * CFrame.Angles(0, rad(180), 0), { curve = 0.9, thick = 0.14 })
	-- short mantle: overlapping points around the neck
	for i = 0, 6 do
		local yaw = -132 + i * 44
		local a = rad(yaw)
		local at = CFrame.new(math.sin(a) * 0.62, 4.82, -math.cos(a) * 0.48) * CFrame.Angles(0, -a, 0) * CFrame.Angles(rad(38), 0, 0)
		h:plate("Chest", { v2(-0.2, 0.3), v2(0.2, 0.3), v2(0.32, -0.08), v2(0, -0.5), v2(-0.32, -0.08) }, at, { curve = 0.7, thick = 0.1, trim = 0.045, neon = i == 3 })
	end
	h:plate("Chest", moon(0.27, 0.6), CFrame.new(0, 4.5, -0.74), { thick = 0.12, trim = 0, face = c.trim, edge = c.trim })
	h:gem("Chest", CFrame.new(0, 4.56, -0.78), 0.2)
	-- high collar, open in front
	warp(h, "Chest", function()
		h:loft("Chest", {
			{ y = 4.86, w = 0.98, d = 0.9, r = 0.9, color = c.main }, { y = 5.34, w = 1.42, d = 1.36, r = 0.9, color = c.main }, { y = 5.36, w = 1.5, d = 1.44, r = 0.9, color = c.trim }, { y = 5.44, w = 1.5, d = 1.44, r = 0.9, color = c.trim }, { y = 5.42, w = 1.38, d = 1.3, r = 0.9, color = c.cloth }, { y = 4.95, w = 0.8, d = 0.76, r = 0.9, color = c.clothDark },
		}, { segments = 28, top = false, bottom = false })
	end, function(p)
		local open = math.clamp((-p.Z - 0.12) / 0.5, 0, 1)
		return v3(p.X, p.Y - math.max(p.Y - 4.86, 0) * open * 0.95, p.Z + open * 0.1)
	end)
	-- belt with a moon buckle
	local leather = c.leather:Lerp(c.main, 0.45)
	h:loft("Chest", {
		{ y = 3.02, w = 1.2 * w, d = 0.82 * w, color = leather }, { y = 3.05, w = 1.3 * w, d = 0.9 * w, color = c.trim }, { y = 3.1, w = 1.3 * w, d = 0.9 * w, color = leather }, { y = 3.24, w = 1.24 * w, d = 0.86 * w, color = leather }, { y = 3.29, w = 1.22 * w, d = 0.84 * w, color = c.trim }, { y = 3.31, w = 1.1 * w, d = 0.76 * w, color = leather },
	}, { segments = 22 })
	h:plate("Chest", moon(0.24, 0.6), CFrame.new(0, 3.17, -0.5 * w), { thick = 0.12, trim = 0, face = c.trim, edge = c.trim })
	h:gem("Chest", CFrame.new(0, 3.2, -0.53 * w), 0.13)
	-- skirt: long at the sides, open in front so the legs show
	for _, side in ipairs({ -1, 1 }) do
		cloth(h, "Chest", { path = { v3(side * 0.5, 3.12, -0.1), v3(side * 0.86, 2.5, -0.1), v3(side * 1.0, 1.7, 0), v3(side * 1.24, 0.95, 0.12) }, normal = v3(side, 0.15, -0.35), from = 0.7, to = 0.95, point = 0.22, cup = 0.35, face = c.cloth, back = c.clothDark, runes = 3 })
		h:plate("Chest", { v2(-0.24, 0.3), v2(0.24, 0.3), v2(0.3, -0.1), v2(0, -0.5), v2(-0.3, -0.1) }, CFrame.new(side * 0.42 * w, 2.84, -0.42 * w) * CFrame.Angles(0, rad(-side * 34), 0) * CFrame.Angles(rad(12), 0, 0), { curve = 0.6, thick = 0.1, trim = 0.045 })
		h:plate("Chest", { v2(-0.26, 0.3), v2(0.26, 0.3), v2(0.32, -0.12), v2(0, -0.56), v2(-0.32, -0.12) }, CFrame.new(side * 0.64 * w, 2.86, 0.02) * CFrame.Angles(0, rad(-side * 92), 0) * CFrame.Angles(rad(14), 0, 0), { curve = 0.6, thick = 0.12, trim = 0.045, neon = true })
	end
	cloth(h, "Chest", { path = { v3(0, 3.05, -0.42), v3(0, 2.6, -0.56), v3(0, 2.05, -0.58) }, normal = v3(0, 0, -1), from = 0.34, to = 0.46, point = 0.3, cup = 0.2, face = c.cloth, back = c.clothDark, runes = 1 })
	-- split tails behind, over a shorter middle one
	for _, side in ipairs({ -1, 1 }) do
		cloth(h, "Cape", { path = { v3(side * 0.42, 4.75, 0.5), v3(side * 0.5, 3.4, 1.05), v3(side * 0.62, 2.2, 0.75), v3(side * 0.86, 0.5, 1.5) }, normal = v3(side * 0.25, 0.1, 1), from = 0.8, to = 1.3, point = 0.2, cup = 0.3, face = c.main, back = c.cloth, runes = 4 })
	end
	cloth(h, "Cape", { path = { v3(0, 4.7, 0.42), v3(0, 3.4, 0.85), v3(0, 2.4, 0.6), v3(0, 1.5, 0.95) }, normal = v3(0, 0.1, 1), from = 0.7, to = 0.9, point = 0.24, cup = 0.2, face = c.cloth, back = c.clothDark })
end

-- Open spell book floating in a rune ring by the left hip.
local function book(h)
	local c = h.c
	local paper = c.glowLight:Lerp(c.cloth, 0.28)
	place(h, "Chest", CFrame.new(-2.12, 3.05, -0.35) * CFrame.Angles(rad(28), rad(24), rad(8)), function()
		for _, turn in ipairs({ 90, -90 }) do -- the ring shows on both faces
			h.glow.Chest:at(CFrame.new(0, 0, 0.2) * CFrame.Angles(rad(turn), 0, 0), function(glow)
				glow:ring({ radius = 0.86, width = 0.09, bands = { { 0, c.glow }, { 0.5, c.glowLight } }, segments = 28 })
			end)
		end
		for i = 0, 3 do
			h.glow.Chest:at(CFrame.new(0, 0, 0.2) * CFrame.Angles(0, 0, rad(i * 90 + 45)) * CFrame.new(0, 0.82, 0), function(glow)
				glow:plate(star(0.2), { thick = 0.07, bevel = 0.02, face = c.glowLight, edge = c.glow })
			end)
		end
		for _, side in ipairs({ -1, 1 }) do
			local half = CFrame.Angles(0, rad(side * 24), 0)
			h:plate("Chest", { v2(0, -0.44), v2(side * 0.6, -0.44), v2(side * 0.6, 0.44), v2(0, 0.44) }, half * CFrame.new(0, 0, 0.1), { thick = 0.08, trim = 0.05 })
			h:plate("Chest", { v2(0, -0.37), v2(side * 0.53, -0.37), v2(side * 0.53, 0.37), v2(0, 0.37) }, half * CFrame.new(0, 0, 0.01), { thick = 0.13, trim = 0, face = paper, edge = paper:Lerp(c.trim, 0.4) })
		end
		local function mark(side, y, wide, tall, color, lift) -- diamond or bar lying on a page
			h.glow.Chest:at(CFrame.Angles(0, rad(side * 24), 0) * CFrame.new(-side * 0.28, y, -0.075 - (lift or 0)), function(glow)
				glow:quad(glow:point(v3(wide, 0, 0)), glow:point(v3(0, -tall, 0)), glow:point(v3(-wide, 0, 0)), glow:point(v3(0, tall, 0)), color)
			end)
		end
		mark(1, 0.06, 0.17, 0.25, c.glow)
		mark(1, 0.06, 0.08, 0.12, c.cloth, 0.02)
		mark(1, -0.28, 0.17, 0.03, c.glow)
		for line = 0, 3 do
			mark(-1, 0.24 - line * 0.16, 0.2 - line % 2 * 0.06, 0.04, line == 0 and c.cloth or c.glow)
		end
	end)
end

local function hair(h, Body)
	local c = h.c
	h:scalp()
	local random = Random.new(23)
	local violet = c.hair:Lerp(c.hairShade, 0.35)
	-- long lock that hugs the back, then flicks outwards
	local function fall(yaw, rise, drop, flare, width, root, tip)
		local from, out = Body.scalp(yaw, rise, 0.84)
		local flat = v3(out.X, 0, out.Z).Unit
		local curl = random:NextNumber(0.1, 0.26) * (yaw > 180 and -1 or 1)
		local side = v3(-flat.Z, 0, flat.X)
		h:lock("Skull", {
			path = { from, from + flat * 0.7 + v3(0, 0.1, 0), from + flat * 0.3 - v3(0, drop * 0.55, 0) - side * curl, from + flat * 0.2 - v3(0, drop * 0.95, 0) + side * curl, from + flat * (0.45 + flare) - v3(0, drop, 0) + side * curl * 2.4 },
			width = width, thick = width * 0.55, normal = flat, steps = 8, taper = 1.35, start = 0.7,
			root = root, tip = tip, shade = c.hairShade,
		})
	end
	for i = 0, 4 do -- light inner layer, longest in the middle
		fall(124 + i * 28, 0, 2.95 - math.abs(i - 2) * 0.3, 0.42, 0.7, c.hair, c.hairTip)
	end
	for i = 0, 5 do -- dark outer layer
		fall(112 + i * 27.2, 14, 2.1 - math.abs(i - 2.5) * 0.2 + random:NextNumber(-0.12, 0.12), 0.62, 0.6, i % 2 == 0 and c.hairShade:Lerp(c.hair, 0.3) or c.hair, i % 2 == 0 and c.hair or c.hairTip)
	end
	for _, bang in ipairs({ { -60, 24, -0.5, 0.78, 0.4 }, { -40, 32, -0.75, 0.66, 0.42 }, { -20, 36, -0.8, 0.56, 0.4 }, { 2, 36, 0.5, 0.5, 0.34 }, { 22, 36, 0.85, 0.62, 0.42 }, { 44, 30, 0.7, 0.72, 0.42 }, { 62, 22, 0.45, 0.8, 0.38 } }) do
		h:hair({ yaw = bang[1], rise = bang[2], dir = v3(bang[3], -0.45, -0.6), length = bang[4], width = bang[5], droop = 0.22, curl = bang[3] * 0.12, thick = 0.2 })
	end
	h:sides(function(side) -- side locks framing the face down to the chest
		for i, lock in ipairs({ { 0.7, -0.34, 2.15, 0.4 }, { 0.78, -0.02, 1.6, 0.42 } }) do
			local x, z, low = side * lock[1], lock[2], 6.2 - lock[3]
			h:lock("Skull", { path = { v3(x, 6.2, z), v3(x + side * 0.42, 5.9, z - 0.1), v3(x - side * 0.12, low + 0.8, z - 0.3), v3(x + side * 0.05, low + 0.15, z - 0.45), v3(x + side * 0.42, low, z - 0.3) }, width = lock[4], thick = 0.24, normal = v3(side * 0.75, 0, -0.65), steps = 8, taper = 1.3, start = 0.6, root = i == 1 and c.hair or violet, tip = c.hairTip, shade = c.hairShade })
		end
	end)
end

local function hat(h)
	local c = h.c
	place(h, "Skull", CFrame.new(0, 6.3, 0.1) * CFrame.Angles(rad(11), 0, rad(-7)), function()
		local solid, glow = h.solid.Skull, h.glow.Skull
		-- brim: wavy disc, metal rim, glowing ring on both faces
		local count = 32
		local function brim(a, f, lift)
			local reach = 0.7 + (0.92 + 0.1 * math.sin(a * 3 + 0.6) + 0.12 * math.max(-math.cos(a), 0)) * f
			local y = 0.1 * math.sin(a * 2 + 0.5) * f * f - 0.2 * math.abs(math.sin(a)) ^ 2 * f * f + 0.16 * f ^ 4
			return v3(math.sin(a) * reach, y + lift, -math.cos(a) * reach)
		end
		local function skin(shape, from, to, lift, up, color)
			local rows = {}
			for i = 0, count - 1 do
				local a = i / count * TAU
				rows[i] = { shape:point(brim(a, from, lift)), shape:point(brim(a, to, lift)) }
			end
			for i = 0, count - 1 do
				local p, q = rows[i], rows[(i + 1) % count]
				if up then
					shape:quad(p[1], q[1], q[2], p[2], color)
				else
					shape:quad(p[2], q[2], q[1], p[1], color)
				end
			end
		end
		local steps = { 0, 0.3, 0.62, 0.93 }
		for i = 1, 3 do
			skin(solid, steps[i], steps[i + 1], 0.05, true, c.main)
			skin(solid, steps[i], steps[i + 1], -0.03, false, c.cloth)
		end
		skin(solid, -0.7, 0, -0.03, false, c.clothDark)
		skin(glow, 0.8, 0.85, 0.075, true, c.glow)
		skin(glow, 0.8, 0.85, -0.05, false, c.glow)
		for i = 0, count - 1 do -- rounded metal rim
			local a, b = i / count * TAU, (i + 1) % count / count * TAU
			local profile = { { 0.92, 0.07 }, { 0.99, 0.06 }, { 1.03, 0.01 }, { 0.99, -0.05 }, { 0.92, -0.05 } }
			for k = 1, 4 do
				local p, q = profile[k], profile[k + 1]
				solid:quad(solid:point(brim(a, p[1], p[2])), solid:point(brim(b, p[1], p[2])), solid:point(brim(b, q[1], q[2])), solid:point(brim(a, q[1], q[2])), c.trim)
			end
		end
		-- crooked crown with folds
		local path = { v3(0, 0, 0), v3(0, 1.3, -0.1), v3(0.75, 2.1, -0.1), v3(0.1, 3.5, 0.75), v3(-1.5, 2.1, 1.35) }
		local fold = c.main:Lerp(BLACK, 0.35)
		tube(solid, path, {
			{ 0, 0.8, c.main }, { 0.14, 0.72, c.main }, { 0.24, 0.6, fold }, { 0.28, 0.65, c.light }, { 0.38, 0.5, c.main }, { 0.45, 0.39, fold }, { 0.49, 0.44, c.light }, { 0.6, 0.31, c.main }, { 0.67, 0.22, fold }, { 0.7, 0.26, c.light }, { 0.84, 0.14, c.main }, { 0.95, 0.05, c.light }, { 1, 0.01, c.trim },
		}, 18)
		-- pieces of a crown floating around it
		for _, yaw in ipairs({ -128, -58, 70, 142 }) do
			local a = rad(yaw)
			local at = CFrame.new(0.16, 1.06, -0.04) * CFrame.Angles(rad(8), 0, rad(-14)) * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -1.02)
			h:plate("Skull", { v2(-0.46, -0.02), v2(-0.2, -0.12), v2(0, -0.26), v2(0.2, -0.12), v2(0.46, -0.02), v2(0.2, 0.12), v2(0, 0.42), v2(-0.2, 0.12) }, at, { curve = 1.02, thick = 0.1, trim = 0.045, neon = true })
		end
		-- band
		h:loft("Skull", {
			{ y = 0.05, w = 1.7, d = 1.7, r = 1, color = c.trim }, { y = 0.12, w = 1.7, d = 1.7, r = 1, color = c.trim }, { y = 0.13, w = 1.64, d = 1.64, r = 1, color = c.cloth }, { y = 0.34, w = 1.6, d = 1.6, r = 1, color = c.cloth }, { y = 0.35, w = 1.64, d = 1.64, r = 1, color = c.trim }, { y = 0.41, w = 1.6, d = 1.6, r = 1, color = c.trim }, { y = 0.4, w = 1, d = 1, r = 1, color = c.trim },
		}, { segments = 20, bottom = false, top = false })
		-- moon and star on the front, a falling star at the tip
		h:plate("Skull", moon(0.5, 0.6), CFrame.new(-0.1, 0.56, -0.9) * CFrame.Angles(rad(8), 0, rad(24)), { thick = 0.14, trim = 0.03, face = c.trim, edge = c.trim, line = c.trim:Lerp(Color3.new(1, 1, 1), 0.45) })
		glow:at(CFrame.new(-0.02, 0.72, -0.92) * CFrame.Angles(rad(8), 0, rad(10)), function(shape)
			shape:plate(star(0.32), { thick = 0.16, bevel = 0.05, face = c.glowLight, edge = c.glow })
		end)
		glow:at(CFrame.new(-1.54, 1.78, 1.37), function(shape)
			shape:plate(star(0.28), { thick = 0.16, bevel = 0.05, face = c.glowLight, edge = c.glow })
		end)
	end)
end

return function(h, Body)
	h:suit()
	legs(h)
	sleeves(h)
	robe(h)
	book(h)
	h:face({ brow = 9, mouth = "smile" })
	hair(h, Body)
	hat(h)
end
