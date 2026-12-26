-- Clothes and small things for the townsfolk (Bia, Brasa, Iris ...), on top of the
-- drawing tools of Heroes/Body. Same space: feet at y = 0, facing -Z, right hand on +X.
-- Angles go around the figure in degrees: 0 = front, 90 = its right, 180 = back.

local Tailor = {}

local v3, v2, rad = Vector3.new, Vector2.new, math.rad
local TAU = math.pi * 2
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)

function Tailor.dark(color, k)
	return color:Lerp(BLACK, k or 0.35)
end

function Tailor.pale(color, k)
	return color:Lerp(WHITE, k or 0.35)
end
local dark, pale = Tailor.dark, Tailor.pale

-- Draws into the solid and glowing shapes of a limb inside a transformed space.
function Tailor.place(h, limb, cframe, draw, scale)
	h.solid[limb]:at(cframe, function()
		h.glow[limb]:at(cframe, draw, scale)
	end, scale)
end
local place = Tailor.place

-- Runs draw(arm, leg) for both sides; it always draws the right one (+X).
function Tailor.both(h, draw)
	for _, side in ipairs({ 1, -1 }) do
		local arm, leg, flip = side > 0 and "RArm" or "LArm", side > 0 and "RLeg" or "LLeg", v3(side, 1, 1)
		place(h, arm, CFrame.identity, function()
			place(h, leg, CFrame.identity, function()
				draw(arm, leg, side)
			end, flip)
		end, flip)
	end
end

-- Both sides of the head or the chest.
function Tailor.mirror(h, limb, draw)
	for _, side in ipairs({ 1, -1 }) do
		place(h, limb, CFrame.identity, function()
			draw(side)
		end, v3(side, 1, 1))
	end
end

---------------------------------------------------------------- the body below the clothes
-- Lighter versions of the fist and boot of the heroes, for the right side.
function Tailor.fist(h, arm, x, color)
	local lit = pale(color, 0.12)
	h:loft(arm, {
		{ y = 2.3, w = 0.36, d = 0.42, x = x, r = 0.3, color = color }, { y = 2.4, w = 0.45, d = 0.53, x = x, r = 0.3, color = color }, { y = 2.66, w = 0.44, d = 0.52, x = x, r = 0.35, color = lit }, { y = 2.8, w = 0.34, d = 0.38, x = x, r = 0.6, color = color },
	}, { segments = 8, top = false })
	for finger = 0, 3 do
		local z = (finger - 1.5) * 0.125
		h:loft(arm, { { y = 2.3, w = 0.2, d = 0.1, x = x - 0.14, z = z, color = color }, { y = 2.41, w = 0.26, d = 0.12, x = x - 0.17, z = z, color = lit }, { y = 2.53, w = 0.18, d = 0.1, x = x - 0.14, z = z, color = color } }, { segments = 6 })
	end
	h:lock(arm, { path = { v3(x - 0.08, 2.7, -0.2), v3(x - 0.2, 2.62, -0.36), v3(x - 0.28, 2.46, -0.24) }, width = 0.17, thick = 0.17, root = lit, tip = color, shade = color, taper = 3, steps = 4, normal = v3(0, 0, -1) })
end

-- o = { color, sole, line = the cuff }
function Tailor.boot(h, leg, x, top, o)
	local c, w = h.c, h.w
	local main, line, sole = o.color, o.line or c.trim, o.sole or c.dark
	h:loft(leg, {
		{ y = 0, w = 0.72 * w, d = 1.32, x = x, z = -0.24, r = 0.45, color = sole }, { y = 0.14, w = 0.78 * w, d = 1.4, x = x, z = -0.25, r = 0.45, color = sole }, { y = 0.15, w = 0.72 * w, d = 1.32, x = x, z = -0.23, r = 0.5, color = main },
		{ y = 0.42, w = 0.72 * w, d = 1.12, x = x, z = -0.14, r = 0.55, color = main }, { y = 0.66, w = 0.61 * w, d = 0.76, x = x, color = main }, { y = 0.6 * top + 0.32, w = 0.72 * w, d = 0.78 * w, x = x, z = 0.05, color = main },
		{ y = top - 0.08, w = 0.8 * w, d = 0.86 * w, x = x, color = main }, { y = top - 0.06, w = 0.88 * w, d = 0.94 * w, x = x, color = line }, { y = top + 0.07, w = 0.88 * w, d = 0.94 * w, x = x, color = line }, { y = top + 0.03, w = 0.62 * w, d = 0.68 * w, x = x, color = dark(main, 0.5) },
	}, { segments = 14, top = false, bottom = false })
end

-- o = { arm, fore, hand, leg, torso = colours, bulk = 1 (thicker arms), legs = false }
function Tailor.body(h, o)
	local c, w = h.c, h.w
	local bulk = o.bulk or 1
	h.oneSided = true
	Tailor.both(h, function(arm, leg)
		local x, ax = 0.43 * w, 1.08 * w
		if o.legs ~= false then
			h:loft(leg, {
				{ y = 0.5, w = 0.54 * w, d = 0.58 * w, x = x, color = o.leg }, { y = 1.3, w = 0.64 * w, d = 0.7 * w, x = x, z = 0.03, color = o.leg },
				{ y = 1.75, w = 0.58 * w, d = 0.62 * w, x = x, z = -0.02, color = o.leg }, { y = 3.1, w = 0.74 * w, d = 0.8 * w, x = x * 0.94, color = o.leg },
			}, { segments = 14 })
		end
		local fore = o.fore or o.arm
		h:loft(arm, {
			{ y = 2.75, w = 0.4 * w, d = 0.44 * w, x = ax * 1.04, color = fore }, { y = 3.3, w = 0.52 * w * bulk, d = 0.56 * w * bulk, x = ax * 1.03, color = fore }, { y = 3.68, w = 0.47 * w * bulk, d = 0.5 * w * bulk, x = ax, color = fore },
			{ y = 3.72, w = 0.47 * w * bulk, d = 0.5 * w * bulk, x = ax, color = o.arm }, { y = 4.3, w = 0.6 * w * bulk, d = 0.64 * w * bulk, x = ax * 0.98, color = o.arm }, { y = 4.74, w = 0.56 * w, d = 0.6 * w, x = ax * 0.93, color = o.arm }, { y = 4.92, w = 0.3 * w, d = 0.36 * w, x = ax * 0.88, color = o.arm },
		}, { segments = 14 })
		Tailor.fist(h, arm, ax * 1.05, o.hand)
	end)
	local slim = o.slim or 1
	h:loft("Chest", {
		{ y = 2.86, w = 0.9 * w, d = 0.6 * w, color = o.torso }, { y = 3.1, w = 1.2 * w, d = 0.8 * w, color = o.torso }, { y = 3.55, w = 0.98 * w * slim, d = 0.68 * w * slim, color = o.torso },
		{ y = 4.15, w = 1.36 * w, d = 0.84 * w, z = -0.02, color = o.torso }, { y = 4.6, w = 1.52 * w, d = 0.84 * w, color = o.torso }, { y = 4.88, w = 1.16 * w, d = 0.66 * w, color = o.torso },
		{ y = 4.98, w = 0.5, d = 0.5, color = c.skin }, { y = 5.3, w = 0.44, d = 0.44, r = 1, color = c.skin },
	}, { segments = 16 })
end

---------------------------------------------------------------- cloth
-- Hanging cloth around the body, top to bottom.
-- row = { y, w, d, color, depth of the pleats, how far their ridges hang lower, z }
-- o = { folds = 10, per = 4 (steps in a pleat), from, to = degrees (all round without them),
--       shade = colour inside the pleats, lining = colour of the inner side, seam = degrees }
function Tailor.drape(shape, rows, o)
	local whole = o.from == nil
	local from, to = rad(o.from or 0), rad(o.to or 360)
	local folds, per = o.folds or 10, o.per or 4
	local count = folds * per
	local lines = {}
	for r, row in ipairs(rows) do
		local ids = {}
		for i = 0, whole and count - 1 or count do
			local a = from + (to - from) * i / count
			local k = math.cos(i / per * TAU + rad(o.seam or 0))
			local s, z = math.sin(a), -math.cos(a)
			local out = (row[5] or 0) * k
			ids[i + 1] = shape:point(v3(
				math.sign(s) * math.abs(s) ^ 0.9 * (row[2] / 2 + out), row[1] - (row[6] or 0) * (k + 1) / 2,
				math.sign(z) * math.abs(z) ^ 0.9 * (row[3] / 2 + out) + (row[7] or 0)))
		end
		lines[r] = ids
	end
	for r = 1, #rows - 1 do
		local up, low, color = lines[r], lines[r + 1], rows[r + 1][4]
		for i = 1, count do
			local j = whole and i % count + 1 or i + 1
			local deep = o.shade and rows[r + 1][5] and math.cos((i - 0.5) / per * TAU + rad(o.seam or 0)) < -0.1
			shape:quad(low[j], low[i], up[i], up[j], deep and color:Lerp(o.shade, 0.6) or color)
			if o.lining and r >= #rows - (o.lined or 2) then
				shape:quad(low[i], low[j], up[j], up[i], o.lining)
			end
		end
	end
end

-- Tube along a curve through 2 to 5 points. rings = { { t, radius, colour }, ... }
local function along(path, t)
	local list = table.clone(path)
	for size = #list - 1, 1, -1 do
		for i = 1, size do
			list[i] = list[i]:Lerp(list[i + 1], t)
		end
	end
	return list[1]
end
Tailor.along = along

function Tailor.rod(shape, path, rings, segments)
	segments = segments or 8
	local previous
	for _, ring in ipairs(rings) do
		local t = ring[1]
		local ahead = (along(path, math.min(t + 0.02, 1)) - along(path, math.max(t - 0.02, 0))).Unit
		local out = ahead:Cross(math.abs(ahead.X) > 0.9 and Vector3.yAxis or Vector3.xAxis).Unit
		local side = out:Cross(ahead)
		local at, row = along(path, t), { color = ring[3] }
		for i = 0, segments - 1 do
			local a = i / segments * TAU
			row[i + 1] = shape:point(at + (side * math.cos(a) + out * math.sin(a)) * ring[2])
		end
		for i = 1, previous and segments or 0 do
			local j = i % segments + 1
			shape:quad(previous[i], previous[j], row[j], row[i], ring[3])
		end
		previous = row
	end
end

-- Straight tube of one thickness with closed ends.
function Tailor.pole(shape, a, b, radius, color, segments)
	Tailor.rod(shape, { a, b }, { { 0, 0.001, color }, { 0, radius, color }, { 1, radius, color }, { 1, 0.001, color } }, segments)
end

-- Ring of metal in the XY plane of `at`.
function Tailor.hoop(shape, at, radius, thick, color, segments, from, to)
	segments = segments or 20
	from, to = rad(from or 0), rad(to or 360)
	local whole = to - from > TAU - 0.01
	local profile = { v2(0, thick), v2(-thick, 0), v2(0, -thick), v2(thick, 0) } -- radial, along Z
	local tones = { color, dark(color, 0.3), dark(color, 0.45), pale(color, 0.35) }
	shape:at(at, function()
		local rows = {}
		for i = 0, whole and segments - 1 or segments do
			local a = from + (to - from) * i / segments
			local out, row = v3(math.sin(a), math.cos(a), 0), {}
			for k, p in ipairs(profile) do
				row[k] = shape:point(out * (radius + p.X) + v3(0, 0, -p.Y))
			end
			rows[i] = row
		end
		for i = 0, segments - 1 do
			local a, b = rows[i], rows[whole and (i + 1) % segments or i + 1]
			for k = 1, 4 do
				local n = k % 4 + 1
				shape:quad(a[k], a[n], b[n], b[k], tones[k])
			end
		end
	end)
end

---------------------------------------------------------------- outlines (Vector2 lists)
function Tailor.star(tips, outer, inner, turn)
	local list = {}
	for i = 0, tips * 2 - 1 do
		local a, r = i / (tips * 2) * TAU + rad(turn or 0), i % 2 == 0 and outer or inner
		list[i + 1] = v2(math.sin(a), math.cos(a)) * r
	end
	return list
end

function Tailor.round(sides, rx, ry, turn)
	local list = {}
	for i = 0, sides - 1 do
		local a = i / sides * TAU + rad(turn or 0)
		list[i + 1] = v2(math.sin(a) * rx, math.cos(a) * (ry or rx))
	end
	return list
end

-- Leaf, feather or petal standing on its foot at (0, 0).
function Tailor.petal(length, width, belly)
	belly = belly or 0.45
	return { v2(0, 0), v2(width * 0.34, length * belly * 0.4), v2(width * 0.5, length * belly), v2(width * 0.36, length * (belly + 1) * 0.5), v2(0, length), v2(-width * 0.36, length * (belly + 1) * 0.5), v2(-width * 0.5, length * belly), v2(-width * 0.34, length * belly * 0.4) }
end

-- Frame on the body at `degrees` around it, -Z looking outwards, tilted `lean` degrees up.
function Tailor.around(degrees, rx, y, rz, lean)
	local a = rad(degrees)
	return CFrame.new(math.sin(a) * rx, y, -math.cos(a) * rz) * CFrame.Angles(0, -a, 0) * CFrame.Angles(rad(lean or 0), 0, 0)
end

-- Point on the painted head: 0 = front, 90 = its right; `lift` studs above the skin.
local HEAD = { { 5.02, 0.34, 0.3, -0.24, 1 }, { 5.06, 0.6, 0.62, -0.18, 0.9 }, { 5.2, 0.98, 1, -0.06, 0.7 }, { 5.42, 1.26, 1.2, 0, 0.6 }, { 5.72, 1.36, 1.28, 0, 0.55 }, { 6.02, 1.34, 1.28, 0.02, 0.6 }, { 6.28, 1.12, 1.1, 0.03, 0.75 } }
function Tailor.onHead(yaw, y, lift)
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

return Tailor
