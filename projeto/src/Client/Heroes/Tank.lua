-- Tanque: young lion guardian. Shoulder shields, sun-lion crest, fur collar and a
-- short heavy cape. Broad on top, slim at the waist.

local v3, v2, rad = Vector3.new, Vector2.new, math.rad
local WHITE = Color3.new(1, 1, 1)

-- Round shell whose rows may dip and stick out: row = { y, w, d, color, drop, push },
-- top to bottom. dip(angle) is 0..1; angle 0 = back, 90 = the hero's right, 180 = front.
local function around(row, a, dip)
	local s, c = math.sin(a), math.cos(a)
	local k = dip(a)
	return v3(math.sign(s) * math.abs(s) ^ 0.8 * (row[2] / 2 + (row[6] or 0) * k), row[1] - (row[5] or 0) * k, math.sign(c) * math.abs(c) ^ 0.8 * row[3] / 2)
end

local function bell(shape, rows, count, dip)
	local before
	for index, row in ipairs(rows) do
		local ids = {}
		for i = 0, count - 1 do
			ids[i + 1] = shape:point(around(row, i / count * math.pi * 2, dip))
		end
		for i = 1, count do
			local j = i % count + 1
			if before then
				shape:quad(ids[i], ids[j], before[j], before[i], row[4])
			elseif i < count - 1 then
				shape:tri(ids[1], ids[i + 1], ids[i + 2], row[4])
			end
		end
		before = ids
	end
end

-- Glowing line following a bell between two of its rows; `path` = { angle in degrees, row 0..1 }.
local function seam(shape, high, low, dip, path, width, color)
	local before
	for i = 0, #path * 5 do
		local index = i // 5 % #path + 1
		local from, to, t = path[index], path[index % #path + 1], i % 5 / 5
		local a, r = from[1] + (to[1] - from[1]) * t, from[2] + (to[2] - from[2]) * t
		local ids = {}
		for k = 1, 2 do
			local shrink = k == 1 and 1 or 1 - width
			local angle, row = rad(90 + (a - 90) * shrink), 0.5 + (r - 0.5) * shrink
			local at = around(high, angle, dip):Lerp(around(low, angle, dip), row)
			ids[k] = shape:point(at + (at * v3(1, 0, 1)).Unit * 0.025 + v3(0, 0.02, 0))
		end
		if before then
			shape:quad(before[1], before[2], ids[2], ids[1], color)
		end
		before = ids
	end
end

local function rays(count, long, short, thin)
	local list = {}
	for i = 0, count * 2 - 1 do
		local a = i / (count * 2) * math.pi * 2
		local r = i % 2 == 1 and thin or (i % 4 == 0 and long or short)
		table.insert(list, v2(math.sin(a), math.cos(a)) * r)
	end
	return list
end

-- Lion face inside a sun, facing -Z of `at`.
local function lion(h, limb, at, size)
	local c = h.c
	local gold, pale = c.trim, c.trim:Lerp(c.glowLight, 0.6)
	local function scaled(list)
		local result = {}
		for i, p in ipairs(list) do
			result[i] = p * size
		end
		return result
	end
	local function layer(outline, z, face, edge, thick, glow, solid)
		h[glow and "glow" or "solid"][limb]:at(at * CFrame.new(0, 0, -z * size) * CFrame.Angles(0, math.pi, 0), function(shape)
			shape:plate(scaled(outline), { thick = thick * size, bevel = 0.05 * size, face = face, edge = edge, oneSided = not solid })
		end)
	end
	layer(rays(12, 1.06, 0.88, 0.62), 0, gold, pale, 0.24, false, true)
	layer({ v2(0, -0.62), v2(0.24, -0.52), v2(0.34, -0.2), v2(0.54, 0.02), v2(0.56, 0.36), v2(0.36, 0.54), v2(0.14, 0.44), v2(0, 0.5), v2(-0.14, 0.44), v2(-0.36, 0.54), v2(-0.56, 0.36), v2(-0.54, 0.02), v2(-0.34, -0.2), v2(-0.24, -0.52) }, 0.16, c.dark, pale, 0.2)
	layer({ v2(0, -0.46), v2(0.2, -0.36), v2(0.22, -0.14), v2(0.1, 0.06), v2(0.12, 0.36), v2(0, 0.44), v2(-0.12, 0.36), v2(-0.1, 0.06), v2(-0.22, -0.14), v2(-0.2, -0.36) }, 0.28, gold, pale, 0.2)
	layer({ v2(0, -0.2), v2(0.13, -0.04), v2(-0.13, -0.04) }, 0.4, c.dark, c.dark, 0.1)
	for _, side in ipairs({ -1, 1 }) do
		layer({ v2(side * 0.12, 0.16), v2(side * 0.5, 0.34), v2(side * 0.46, 0.46), v2(side * 0.1, 0.32) }, 0.3, gold, pale, 0.16)
		layer({ v2(side * 0.15, 0.04), v2(side * 0.42, 0.24), v2(side * 0.36, 0.06), v2(side * 0.22, -0.02) }, 0.28, c.glowLight, c.glow, 0.1, true)
	end
end

local function armour(h, arm, leg)
	local c, w = h.c, h.w
	local x, ax = 0.43 * w, 1.1 * w

	-- greaves: stacked shin plates, sun knee, toe cap
	h:boot(leg, x, 1.5)
	h.solid[leg]:at(CFrame.new(x, 0, 0.02), function(shape)
		bell(shape, {
			{ 1.5, 0.72, 0.78, c.dark }, { 1.72, 0.92, 1, c.dark, -0.14 }, { 1.74, 1, 1.08, c.trim, -0.18 }, { 1.64, 1.02, 1.1, c.trim, -0.18 }, { 1.62, 0.94, 1.02, c.main, -0.18 },
			{ 1.2, 0.88, 0.94, c.main }, { 0.86, 0.8, 0.84, c.main }, { 0.85, 0.9, 0.94, c.trim }, { 0.75, 0.9, 0.96, c.trim }, { 0.74, 0.7, 0.76, c.dark },
		}, 16, function(a)
			return math.max(math.sin(a), 0) ^ 2
		end)
	end)
	h:plate(leg, { v2(-0.24, -0.4), v2(0, -0.56), v2(0.24, -0.4), v2(0.38, 0.32), v2(0, 0.5), v2(-0.38, 0.32) }, CFrame.new(x, 1.12, -0.54), { curve = 0.55, thick = 0.18, neon = true })
	h:plate(leg, { v2(0, -0.46), v2(0.36, -0.12), v2(0.52, 0.42), v2(0.2, 0.3), v2(0, 0.62), v2(-0.2, 0.3), v2(-0.52, 0.42), v2(-0.36, -0.12) }, CFrame.new(x, 1.78, -0.5) * CFrame.Angles(rad(-8), 0, 0), { curve = 0.6, thick = 0.22, trim = 0.06 })
	h:gem(leg, CFrame.new(x, 1.8, -0.66), 0.18)
	h:plate(leg, { v2(-0.36, -0.2), v2(0, -0.34), v2(0.36, -0.2), v2(0.36, 0.14), v2(0, 0.26), v2(-0.36, 0.14) }, CFrame.new(x, 0.44, -0.76) * CFrame.Angles(rad(48), 0, 0), { thick = 0.18, trim = 0.05 })
	h:plate(leg, { v2(-0.3, -0.5), v2(0.1, -0.62), v2(0.36, 0.34), v2(-0.28, 0.42) }, CFrame.new(x + 0.4 * w, 2.42, -0.06) * CFrame.Angles(0, rad(-78), 0), { curve = 0.7, thick = 0.14 })

	-- gauntlets: heavy flared cuff, shield plate and knuckle guard
	h.solid[arm]:at(CFrame.new(ax * 1.03, 0, 0), function(shape)
		bell(shape, {
			{ 3.4, 0.74, 0.8, c.dark }, { 3.7, 1.02, 1.1, c.dark, -0.16 }, { 3.72, 1.16, 1.24, c.trim, -0.2 }, { 3.6, 1.18, 1.26, c.trim, -0.2 }, { 3.58, 1.08, 1.16, c.main, -0.2 },
			{ 3.2, 0.88, 0.94, c.main, -0.04 }, { 2.98, 0.74, 0.8, c.main }, { 2.97, 0.86, 0.92, c.trim }, { 2.86, 0.86, 0.92, c.trim }, { 2.85, 0.74, 0.8, c.dark }, { 2.72, 0.68, 0.74, c.dark },
		}, 18, function(a)
			return math.max(math.sin(a), 0) ^ 2
		end)
	end)
	h:plate(arm, { v2(-0.24, -0.36), v2(0, -0.52), v2(0.24, -0.36), v2(0.4, 0.26), v2(0, 0.86), v2(-0.4, 0.26) }, CFrame.new(ax * 1.03 + 0.5, 3.3, 0) * CFrame.Angles(0, rad(-90), 0) * CFrame.Angles(rad(14), 0, 0), { curve = 0.6, thick = 0.2, neon = true })
	h:plate(arm, { v2(-0.3, -0.16), v2(0, -0.26), v2(0.3, -0.16), v2(0.34, 0.2), v2(-0.34, 0.2) }, CFrame.new(ax * 1.05 + 0.27, 2.54, 0) * CFrame.Angles(0, rad(-90), 0), { thick = 0.16, trim = 0.05 })

	-- three shoulder shields with swept points, and a wall guarding the neck
	local function dip(a)
		return math.max(math.sin(a), 0) ^ 5
	end
	for layer = 2, 0, -1 do
		local k = 1 - layer * 0.15
		local at = CFrame.new(1.4 - layer * 0.03, 4.86 - layer * 0.3, 0) * CFrame.Angles(0, 0, rad(-12 + layer * 5))
		local brow, hem = { 0.24 * k, 1.12 * k, 1.36 * k, c.main, 0.02 }, { -0.12 * k, 1.4 * k, 1.66 * k, c.main, 0.1, 0.3 }
		h.solid[arm]:at(at, function(shape)
			local rows = {
				{ 0.4 * k, 0.46 * k, 0.6 * k, c.light }, { 0.36 * k, 0.78 * k, 1 * k, c.light }, brow, hem,
				{ -0.13 * k, 1.5 * k, 1.76 * k, c.trim, 0.09, 0.36 }, { -0.23 * k, 1.52 * k, 1.78 * k, c.trim, 0.11, 0.36 }, { -0.24 * k, 1.34 * k, 1.6 * k, c.dark, 0.11, 0.3 }, { 0.1, 0.9 * k, 1 * k, c.dark },
			}
			bell(shape, layer == 0 and rows or { table.unpack(rows, 4) }, 20, dip)
		end)
		if layer == 0 then
			h.glow[arm]:at(at, function(shape)
				for _, side in ipairs({ -1, 1 }) do
					seam(shape, brow, hem, dip, { { 90 + side * 16, 0.1 }, { 90 + side * 62, 0.1 }, { 90 + side * 56, 0.9 }, { 90 + side * 10, 0.9 } }, 0.16, c.glow)
				end
			end)
			lion(h, arm, at * CFrame.lookAt(v3(0.5, 0.3, 0), v3(3, 2.6, 0)), 0.42)
		end
	end
	h:plate(arm, { v2(-0.62, -0.3), v2(0.62, -0.3), v2(0.74, 0.16), v2(0.3, 0.18), v2(0, 0.36), v2(-0.3, 0.18), v2(-0.74, 0.16) }, CFrame.new(1.02, 5.16, 0.1) * CFrame.Angles(0, rad(-90), 0) * CFrame.Angles(rad(-14), 0, 0), { curve = 0.9, thick = 0.14, trim = 0.06 })
end

-- Point on the painted head. yaw: 0 = front, 90 = the hero's right.
local HEAD = { { 5.02, 0.34, 0.3, -0.24, 1 }, { 5.06, 0.6, 0.62, -0.18, 0.9 }, { 5.2, 0.98, 1, -0.06, 0.7 }, { 5.42, 1.26, 1.2, 0, 0.6 }, { 5.72, 1.36, 1.28, 0, 0.55 }, { 6.02, 1.34, 1.28, 0.02, 0.6 } }
local function onHead(yaw, y, lift)
	local low, high = HEAD[1], HEAD[2]
	for i = 2, #HEAD do
		low, high = HEAD[i - 1], HEAD[i]
		if y <= high[1] then
			break
		end
	end
	local t = math.clamp((y - low[1]) / (high[1] - low[1]), 0, 1)
	local function mix(k)
		return low[k] + (high[k] - low[k]) * t
	end
	local power = 0.28 + 0.72 * mix(5)
	local s, c = math.sin(rad(yaw)), math.cos(rad(yaw))
	return v3(math.sign(s) * math.abs(s) ^ power * (mix(2) / 2 + lift), y, mix(4) - math.sign(c) * math.abs(c) ^ power * (mix(3) / 2 + lift))
end

return function(h, Body)
	local c, w = table.clone(h.c), h.w
	c.main, c.light = c.main:Lerp(c.dark, 0.4), c.light:Lerp(c.main, 0.45)
	c.hairTip = c.hairTip:Lerp(c.trim, 0.45) -- golden ends, like a lion
	h.c = c
	h:suit()
	h:sides(function(side, arm, leg)
		local function mirrored(limb, draw)
			local flip = v3(side, 1, 1)
			h.solid[limb]:at(CFrame.identity, function()
				h.glow[limb]:at(CFrame.identity, draw, flip)
			end, flip)
		end
		mirrored(arm, function()
			mirrored(leg, function()
				armour(h, arm, leg)
			end)
		end)
	end)

	-- cuirass: barrel of steel narrowing to the waist, breast plates, sun-lion crest
	h:loft("Chest", {
		{ y = 3.3, w = 1.12 * w, d = 0.76 * w, color = c.dark }, { y = 3.6, w = 1.1 * w, d = 0.76 * w, color = c.dark }, { y = 4, w = 1.46 * w, d = 0.92 * w, color = c.main },
		{ y = 4.45, w = 1.76 * w, d = 1.02 * w, color = c.main }, { y = 4.75, w = 1.6 * w, d = 0.92 * w, color = c.light }, { y = 4.94, w = 1.1 * w, d = 0.7 * w, color = c.dark },
	}, { segments = 20 })
	for _, side in ipairs({ -1, 1 }) do
		h:plate("Chest", { v2(0.02, -0.56), v2(side * 0.5, -0.46), v2(side * 0.94, 0.04), v2(side * 0.9, 0.44), v2(side * 0.4, 0.46), v2(0.02, 0.3) }, CFrame.new(0, 4.4, -0.56 * w) * CFrame.Angles(rad(6), 0, 0), { curve = 1.2, thick = 0.22, trim = 0.06 })
	end
	local lames = {}
	for i = 0, 2 do
		local y, k = 4.02 - i * 0.2, 1 - i * 0.05
		for _, row in ipairs({ { 0, 1.28, 0.84, c.main }, { -0.14, 1.22, 0.82, c.main }, { -0.145, 1.27, 0.87, c.trim }, { -0.19, 1.27, 0.87, c.trim } }) do
			table.insert(lames, { y + row[1], row[2] * k * w, row[3] * k * w, row[4], 0.12 })
		end
	end
	bell(h.solid.Chest, lames, 16, function(a)
		return math.max(-math.cos(a), 0) ^ 4
	end)
	lion(h, "Chest", CFrame.new(0, 4.3, -0.76 * w), 0.6)

	-- belt and armoured skirt, open at the front
	h:loft("Chest", {
		{ y = 3.04, w = 1.24 * w, d = 0.84 * w, color = c.leather }, { y = 3.08, w = 1.32 * w, d = 0.92 * w, color = c.leather }, { y = 3.28, w = 1.26 * w, d = 0.88 * w, color = c.leather }, { y = 3.32, w = 1.12 * w, d = 0.78 * w, color = c.leather },
	}, { segments = 22 })
	h:gem("Chest", CFrame.new(0, 3.18, -0.5 * w), 0.26)
	for _, a in ipairs({ 34, 78, 124, 236, 282, 326 }) do
		local out = v3(math.sin(rad(a)), 0, -math.cos(rad(a)))
		local at = CFrame.lookAt(v3(out.X * 0.66 * w, 2.76, out.Z * 0.48 * w), v3(out.X * 5, 4.2, out.Z * 5))
		h:plate("Chest", { v2(-0.32, 0.4), v2(0.32, 0.4), v2(0.38, -0.26), v2(0, -0.66), v2(-0.38, -0.26) }, at, { curve = 0.7, thick = 0.16, trim = 0.055 })
	end
	h:plate("Chest", { v2(-0.24, 0.6), v2(0.24, 0.6), v2(0.3, -0.72), v2(0, -1), v2(-0.3, -0.72) }, CFrame.new(0, 2.5, -0.47 * w) * CFrame.Angles(rad(6), 0, 0), { curve = 1, thick = 0.07, trim = 0.05, face = c.cloth, edge = c.clothDark })

	-- fur collar, lower at the throat so the beard shows
	local fur = c.glowLight:Lerp(WHITE, 0.5)
	local shade = fur:Lerp(c.hairShade, 0.45)
	local random = Random.new(5)
	for row = 0, 1 do
		for i = 0, 13 do
			local a = (i + row * 0.5) / 14 * math.pi * 2
			local out = v3(math.sin(a), 0, -math.cos(a))
			local back = (1 - math.cos(a)) / 2
			local from = out * v3(0.44, 0, 0.42) + v3(0, 4.76 + back * 0.3 + row * 0.12, 0)
			local reach = (1.02 - row * 0.2) * random:NextNumber(0.92, 1.14)
			h:lock("Chest", { path = { from, from + out * reach * 0.45 + v3(0, 0.12 + back * 0.12, 0), out * v3(reach, 0, reach * (0.8 + back * 0.12)) + v3(0, 4.5 + back * 0.14 + row * 0.12, 0) }, width = 0.54, thick = 0.26, root = fur:Lerp(shade, 0.5), tip = fur:Lerp(WHITE, 0.4), shade = shade, normal = v3(0, 1, 0), steps = 3, start = 0.9, taper = 1.8 })
		end
	end

	-- cape: heavy folds, a trim hem and the sun on its back
	local function sheet(u, v)
		local drop = math.min(v / 0.16, 1)
		local wide = 0.76 + 0.3 * drop + 0.42 * v
		local fold = math.cos(u * 11)
		return v3(u * wide, 5.02 - v * (2.95 + 0.2 * math.cos(u * 11 + 0.4)) - u * u * 0.12, 0.4 + 0.36 * drop + 0.42 * v - u * u * 0.26 + fold * 0.22 * math.max(v - 0.5, 0))
	end
	local cape = h.solid.Cape
	local levels = { 0, 0.08, 0.16, 0.4, 0.64, 0.86, 0.9, 0.97, 1 }
	local before
	for r, v in ipairs(levels) do
		local ids = {}
		for i = 0, 28 do
			ids[i] = cape:point(sheet(i / 14 - 1, v))
		end
		for i = 0, before and 27 or -1 do
			local function tone(k)
				return v == 0.97 and c.trim or c.cloth:Lerp(c.clothDark, 0.5 - 0.5 * math.cos((k / 14 - 1) * 11))
			end
			cape:quad(ids[i], ids[i + 1], before[i + 1], before[i], { tone(i), tone(i + 1), tone(i + 1), tone(i) })
		end
		before = ids
	end
	local function emblem(shape, outline, lift, color)
		shape:plate(outline, { thick = 0.04, bevel = 0.02, face = color, edge = color, oneSided = true, map = function(p)
			return sheet(p.X / 1.1, 0.4 - p.Y / 2.95) + v3(0, 0, p.Z + lift)
		end })
	end
	emblem(cape, rays(12, 0.7, 0.56, 0.42), 0.05, c.trim)
	emblem(cape, rays(6, 0.36, 0.36, 0.36), 0.09, c.clothDark)
	emblem(h.glow.Cape, rays(4, 0.32, 0.18, 0.11), 0.12, c.glow)

	-- head: swept-up mane, thick brows, sideburns running into a small beard
	h:face({ brow = 15, mouth = "smile", noEars = true })
	h:scalp()
	for row = 0, 3 do -- lion mane: wide at the jaw, flowing back
		local count = 11 - row * 2
		for i = 0, count - 1 do
			local yaw = 66 + (i + (row % 2) * 0.5) / (count - 0.5) * 228
			local rise = -8 + row * 20
			local _, out = Body.scalp(yaw, rise)
			h:hair({ yaw = yaw, rise = rise, dir = out * v3(1.1, 1, 1) + v3(0, -0.25 + row * 0.16, 0.45), length = 0.95 + random:NextNumber(-0.1, 0.2), width = 0.66, droop = 0.36 - row * 0.1, curl = random:NextNumber(-0.16, 0.16), steps = 4 })
		end
	end
	for i, s in ipairs({ { -68, 16, -1.2, 0.95 }, { -48, 27, -0.85, 1.05 }, { -25, 34, -0.42, 1.2 }, { 0, 36, 0.08, 1.35 }, { 25, 34, 0.5, 1.25 }, { 48, 27, 0.9, 1.05 }, { 68, 16, 1.2, 0.95 } }) do -- brow locks swept over the head
		h:hair({ yaw = s[1], rise = s[2], dir = v3(s[3], 0.72, 0.42 - i % 2 * 0.2), length = s[4], width = 0.7, droop = 0.16, curl = s[3] * 0.15, steps = 5 })
	end
	h:hair({ yaw = -30, rise = 34, dir = v3(-0.8, 0.12, -0.6), length = 0.62, width = 0.3, droop = 0.3, curl = 0, thick = 0.14, steps = 5 })
	local function whisker(path, width, thick, color, taper)
		h:lock("Skull", { path = path, width = width, thick = thick, root = color or c.hair, tip = color or c.hairTip, shade = color or c.hairShade, normal = (path[1] - v3(0, path[1].Y, 0.1)), steps = 5, start = 0.7, taper = taper or 1.5 })
	end
	h:sides(function(side)
		whisker({ onHead(side * 12, 5.86, 0.02), onHead(side * 26, 5.95, 0.03), onHead(side * 46, 5.98, 0) }, 0.12, 0.08, c.hairShade)
		for i = 0, 2 do -- sideburns stop above the jaw
			local yaw, y = side * (92 - i * 9), 5.74 - i * 0.12
			whisker({ onHead(yaw, y, -0.02), onHead(yaw - side * 2, y - 0.16, 0.08), onHead(yaw - side * 12, y - 0.34 + i * 0.03, 0.03) }, 0.24, 0.14)
		end
	end)
	for _, k in ipairs({ -1, 1, 0 }) do -- goatee
		whisker({ v3(k * 0.13, 5.2, -0.48), v3(k * 0.22, 5.06, -0.68), v3(k * 0.16, 4.74 + math.abs(k) * 0.16, -0.76) }, 0.3 - math.abs(k) * 0.06, 0.2 - math.abs(k) * 0.06, nil, 1.1)
	end
	whisker({ onHead(-52, 5.6, 0.005), onHead(-46, 5.48, 0.012), onHead(-34, 5.36, 0.005) }, 0.05, 0.03, c.skin:Lerp(WHITE, 0.45)) -- old scar
end
