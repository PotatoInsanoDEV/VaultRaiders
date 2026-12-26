-- Arqueiro: elf ranger in leaf-shaped armour, half-cape of layered leaves on the
-- left shoulder, pauldron on the right one, quiver on the back, long ponytail.

local v3, v2, rad = Vector3.new, Vector2.new, math.rad
local BLACK = Color3.new()

local function bezier(points, t)
	local list = table.clone(points)
	for size = #list - 1, 1, -1 do
		for i = 1, size do
			list[i] = list[i]:Lerp(list[i + 1], t)
		end
	end
	return list[1]
end

-- Outline of a leaf: narrow stem, full belly, sharp tip. Straps stay even.
local function belly(t)
	return math.min(1, (0.34 + t * 1.9)) * (1 - t ^ 2.6)
end

local function even()
	return 1
end

-- Curved leaf or cloth panel along a bezier `path`, with a trim line on both
-- edges and a raised spine. o = { path, width, normal = outward side, face, back, line,
-- trim = 0.045, ridge = 0.06, thick = 0.05, steps = 6, shape = belly, vein = true (glowing) }
local function leaf(h, limb, o)
	local c, shape = h.c, h.solid[limb]
	local face, line = o.face or c.main, o.line or c.trim
	local back = o.back or c.dark
	local lit = face:Lerp(c.light, o.face and 0 or 0.3)
	local steps, width, trim = o.steps or 6, o.width / 2, o.trim or 0.045
	local ridge, thick, profile = o.ridge or 0.06, o.thick or 0.05, o.shape or belly
	local normal = o.normal.Unit
	local previous
	local spine = {}
	for step = 0, steps do
		local t = step / steps
		local at = bezier(o.path, t)
		local along = (bezier(o.path, math.min(t + 0.02, 1)) - bezier(o.path, math.max(t - 0.02, 0))).Unit
		local side = along:Cross(normal).Unit
		local out = side:Cross(along)
		local half = math.max(width * profile(t), 0.006)
		local inner = math.max(half - trim, half * 0.3)
		local rise = ridge * math.min(1, half / width * 1.4)
		local row = {
			shape:point(at - side * half), shape:point(at - side * inner + out * rise * 0.45), shape:point(at + out * rise),
			shape:point(at + side * inner + out * rise * 0.45), shape:point(at + side * half), shape:point(at - out * thick),
		}
		spine[step + 1] = { at + out * (rise + 0.012), side, half }
		if previous then
			for i, color in ipairs({ line, lit, face, line, back, back }) do
				local j = i % 6 + 1
				shape:quad(previous[i], previous[j], row[j], row[i], color)
			end
		else
			for i = 2, 5 do
				shape:tri(row[1], row[i + 1], row[i], line)
			end
		end
		previous = row
	end
	if o.vein then
		local glow, last = h.glow[limb], nil
		for i = 1, #spine - 1 do
			local at, side, half = table.unpack(spine[i])
			local w = half * 0.11 * (1 - (i / #spine) ^ 3) + 0.008
			local row = { glow:point(at - side * w), glow:point(at + side * w) }
			if last then
				glow:quad(last[1], last[2], row[2], row[1], i < #spine / 2 and c.glowLight or c.glow)
			end
			last = row
		end
	end
end

---------------------------------------------------------------- body
-- Slimmer than the shared suit: narrow waist, bare upper arms, thighs in dark cloth.
local function figure(h)
	local c, w = h.c, h.w
	h:loft("Chest", {
		{ y = 2.84, w = 0.86, d = 0.56, color = c.under }, { y = 3.08, w = 1.14, d = 0.74, color = c.under }, { y = 3.24, w = 1.02, d = 0.68, color = c.main }, { y = 3.5, w = 0.9, d = 0.64, color = c.dark },
		{ y = 3.95, w = 1.18, d = 0.8, z = -0.03, color = c.dark }, { y = 4.36, w = 1.38, d = 0.86, z = -0.04, color = c.dark }, { y = 4.38, w = 1.42, d = 0.9, z = -0.04, color = c.trim }, { y = 4.45, w = 1.4, d = 0.88, z = -0.04, color = c.trim },
		{ y = 4.46, w = 1.32, d = 0.78, z = -0.02, color = c.under }, { y = 4.72, w = 1.34, d = 0.7, color = c.under }, { y = 4.92, w = 0.9, d = 0.56, color = c.under }, { y = 4.94, w = 0.46, d = 0.44, r = 1, color = c.skin }, { y = 5.3, w = 0.4, d = 0.4, r = 1, color = c.skin },
	}, { segments = 16, bottom = false, top = false })
	h:sides(function(side, arm, leg)
		local x, ax = 0.43 * side * w, 1.08 * side * w
		h:loft(leg, {
			{ y = 2.2, w = 0.6, d = 0.64, x = x, color = c.under }, { y = 2.7, w = 0.68, d = 0.72, x = x, color = c.under }, { y = 3.14, w = 0.66, d = 0.72, x = x * 0.92, color = c.under },
		}, { segments = 16, bottom = false })
		h:loft(arm, {
			{ y = 3.62, w = 0.52, d = 0.54, x = ax * 1.01, color = c.skin }, { y = 3.9, w = 0.53, d = 0.56, x = ax * 1.01, color = c.skin }, { y = 4.15, w = 0.49, d = 0.55, x = ax * 0.98, r = 0.7, color = c.skin }, { y = 4.4, w = 0.54, d = 0.6, x = ax * 0.96, r = 0.7, color = c.skin },
			{ y = 4.7, w = 0.52, d = 0.58, x = ax * 0.93, r = 0.8, color = c.skin }, { y = 4.9, w = 0.26, d = 0.3, x = ax * 0.88, r = 1, color = c.skin },
		}, { segments = 14, bottom = false })
		h:fist(side, arm, ax * 1.05, c.dark)
	end)
end

local function thighBoot(h, side, leg)
	local c, w = h.c, h.w
	local x = 0.43 * side * w
	h:loft(leg, {
		{ y = 0, w = 0.5, d = 1.14, x = x, z = -0.24, r = 0.8, color = c.leather }, { y = 0.1, w = 0.6, d = 1.28, x = x, z = -0.26, r = 0.8, color = c.leather },
		{ y = 0.12, w = 0.55, d = 1.2, x = x, z = -0.25, r = 0.85, color = c.dark }, { y = 0.34, w = 0.54, d = 0.96, x = x, z = -0.14, r = 0.8, color = c.dark },
		{ y = 0.6, w = 0.48, d = 0.58, x = x, z = 0.02, r = 0.75, color = c.dark }, { y = 0.82, w = 0.48, d = 0.52, x = x, z = 0.05, r = 0.7, color = c.dark },
		{ y = 1.26, w = 0.66, d = 0.74, x = x, z = 0.06, r = 0.65, color = c.dark }, { y = 1.74, w = 0.65, d = 0.7, x = x, z = 0.02, r = 0.6, color = c.dark },
		{ y = 2.34, w = 0.76, d = 0.8, x = x, r = 0.6, color = c.dark }, { y = 2.36, w = 0.8, d = 0.85, x = x, r = 0.6, color = c.trim }, { y = 2.44, w = 0.81, d = 0.86, x = x, r = 0.6, color = c.trim },
		{ y = 2.42, w = 0.7, d = 0.74, x = x, r = 0.6, color = c.dark },
	}, { segments = 16, top = false })
	-- shin leaf, knee leaves and a leaf rising up the outside of the thigh
	leaf(h, leg, { path = { v3(x, 1.62, -0.36), v3(x, 1.2, -0.46), v3(x, 0.8, -0.34), v3(x, 0.42, -0.62) }, width = 0.5, normal = v3(0, 0, -1), vein = true, ridge = 0.1 })
	for i = -1, 1 do
		leaf(h, leg, { path = { v3(x + i * 0.1, 1.56, -0.34), v3(x + i * 0.2, 1.72, -0.46), v3(x + i * 0.34, 2.12 - math.abs(i) * 0.16, -0.4) }, width = 0.36, normal = v3(i * 0.5, 0, -1), steps = 6, ridge = 0.07 })
	end
	h:gem(leg, CFrame.new(x, 1.62, -0.46), 0.13)
	leaf(h, leg, { path = { v3(x + side * 0.3, 1.75, 0), v3(x + side * 0.5, 2.2, 0), v3(x + side * 0.46, 2.6, 0.02), v3(x + side * 0.62, 3.0, 0.1) }, width = 0.6, normal = v3(side, 0, -0.15), ridge = 0.08, vein = true })
	leaf(h, leg, { path = { v3(x, 0.5, -0.5), v3(x, 0.4, -0.72), v3(x, 0.14, -1.04) }, width = 0.44, normal = v3(0, 1, -0.6), steps = 6 })
	leaf(h, leg, { path = { v3(x + side * 0.22, 0.55, 0.06), v3(x + side * 0.34, 0.9, 0.2), v3(x + side * 0.42, 1.3, 0.5) }, width = 0.3, normal = v3(side, 0, 0), steps = 6 }) -- ankle wing
end

---------------------------------------------------------------- arms
local function sleeve(h, side, arm)
	local c, w = h.c, h.w
	local ax = 1.08 * side * w
	local rings = {} -- cloth wound around the forearm
	for i = 0, 4 do
		local y, fat = 2.76 + i * 0.16, 0.38 + i * 0.03
		local color = i % 2 == 0 and c.leather or c.leather:Lerp(BLACK, 0.28)
		table.insert(rings, { y = y, w = fat, d = fat + 0.04, x = ax * 1.03, color = color })
		table.insert(rings, { y = y + 0.12, w = fat + 0.05, d = fat + 0.09, x = ax * 1.03, color = color })
	end
	h:loft(arm, rings, { segments = 12, bottom = false, top = false })
	h:loft(arm, {
		{ y = 3.52, w = 0.52, d = 0.56, x = ax * 1.02, color = c.trim }, { y = 3.55, w = 0.6, d = 0.64, x = ax * 1.02, color = c.trim }, { y = 3.62, w = 0.6, d = 0.64, x = ax * 1.02, color = c.trim }, { y = 3.58, w = 0.38, d = 0.42, x = ax * 1.01, color = c.dark },
	}, { segments = 14, bottom = false })
	leaf(h, arm, { path = { v3(ax + side * 0.24, 3.86, -0.04), v3(ax + side * 0.38, 3.4, -0.08), v3(ax + side * 0.28, 3, -0.08), v3(ax + side * 0.36, 2.55, -0.14) }, width = 0.52, normal = v3(side, 0, -0.45), vein = true, ridge = 0.1 })
	for i = 0, 1 do -- feathers swept back from the elbow
		leaf(h, arm, { path = { v3(ax + side * 0.26, 3.55 - i * 0.24, 0.2), v3(ax + side * 0.42, 3.7 - i * 0.24, 0.5), v3(ax + side * 0.4, 4.05 - i * 0.34, 0.95 - i * 0.12) }, width = 0.3, normal = v3(side, 0.2, 0), steps = 6, face = c.cloth, back = c.clothDark })
	end
end

local function pauldron(h)
	local c, w = h.c, h.w
	local x = 1.04 * w
	h.solid.RArm:at(CFrame.new(x, 4.66, 0) * CFrame.Angles(0, 0, rad(-20)), function(shape)
		shape:loft({
			{ y = -0.2, w = 0.8, d = 0.9, r = 0.8, color = c.dark }, { y = 0.1, w = 0.86, d = 0.96, r = 0.8, color = c.main }, { y = 0.34, w = 0.62, d = 0.7, r = 0.9, color = c.main }, { y = 0.46, w = 0.2, d = 0.24, r = 1, color = c.main },
		}, { segments = 18 })
	end)
	for i, tip in ipairs({ v3(1.62, 3.66, -0.1), v3(1.98, 4.12, 0.06), v3(2.3, 4.72, 0.24) }) do
		local lift = (i - 1) * 0.12
		leaf(h, "RArm", { path = { v3(0.58, 4.84 + lift, -0.12), v3(1.06, 5.26 + lift, -0.1), v3(1.6, 5.02 + lift * 1.8, -0.06), tip }, width = 1.2 - i * 0.1, normal = v3(0.35, 0.9, -0.75), ridge = 0.14, trim = 0.06, vein = true, steps = 9 })
	end
	for _, z in ipairs({ -1, 1 }) do -- small leaves opening to the front and the back
		leaf(h, "RArm", { path = { v3(0.8, 4.95, z * 0.2), v3(1.1, 5.1, z * 0.5), v3(1.32, 4.75, z * 0.78), v3(1.42, 4.2, z * 0.72) }, width = 0.56, normal = v3(0.3, 0.6, z), ridge = 0.08 })
	end
end

---------------------------------------------------------------- cape, hood
local function halfCape(h)
	local c = h.c
	-- mantle draped over the left shoulder, moves with the arm
	for tier = 0, 1 do
		for i = 0, 4 - tier do
			local z = (i - (4 - tier) / 2) * 0.34
			z *= z < 0 and 0.62 or 1 -- short in front: it rises to the chin with the bow arm
			local drop = 3.75 + tier * 0.42 + math.abs(z) * 0.25
			leaf(h, "LArm", { path = { v3(-0.55, 5.02 + tier * 0.05, z * 0.5), v3(-1.1, 5.22 + tier * 0.08, z * 0.9), v3(-1.5 - tier * 0.04, 4.75 + tier * 0.1, z * 1.2), v3(-1.56 - tier * 0.06, drop, z * 1.35) }, width = 0.6, normal = v3(-0.5, 1, z * 0.8), face = tier == 0 and c.cloth:Lerp(c.clothDark, 0.6) or c.cloth, back = c.clothDark, ridge = 0.05, vein = tier == 1 and i ~= 1 and i ~= 2 })
		end
	end
	-- three tiers of long leaves behind
	for tier = 0, 2 do
		local count = 5 - tier
		for i = 0, count - 1 do
			local k = i / (count - 1)
			local x = -1.12 + k * 1.3
			local low = 0.95 + tier * 0.95 + k * 0.7 + (i % 2) * 0.22
			local z = 0.5 + tier * 0.07
			leaf(h, "Cape", { path = { v3(x * 0.8, 4.9, z - 0.06), v3(x, 4.5, z + 0.42), v3(x * 1.1 - 0.12, 3.4 + tier * 0.3, z + 0.26), v3(x * 1.35 - 0.4, low, z + 0.86 - tier * 0.1) }, width = 0.74, normal = v3(-0.15, 0.25, 1), face = tier == 1 and c.cloth or c.cloth:Lerp(c.clothDark, 0.35), back = c.clothDark, steps = 8, trim = 0.05, vein = tier == 2 })
		end
	end
end

local function hood(h)
	local c = h.c
	h.solid.Chest:at(CFrame.new(-0.04, 4.86, 0.04) * CFrame.Angles(rad(-15), 0, rad(-5)), function(shape)
		shape:loft({ -- rolled collar, lower in front
			{ y = -0.2, w = 1.2, d = 0.9, r = 0.9, color = c.clothDark }, { y = -0.1, w = 1.42, d = 1.14, r = 0.9, color = c.cloth }, { y = 0.06, w = 1.36, d = 1.14, r = 0.95, color = c.cloth },
			{ y = 0.18, w = 1.16, d = 1.04, r = 1, color = c.cloth }, { y = 0.2, w = 1.14, d = 1.02, r = 1, color = c.trim }, { y = 0.25, w = 1.08, d = 0.96, r = 1, color = c.trim }, { y = 0.1, w = 0.86, d = 0.8, r = 1, color = c.clothDark },
		}, { segments = 16, top = false, wave = function(angle)
			return math.sin(angle * 2 + 0.6) * 0.035
		end })
	end)
	h:loft("Chest", { -- hood fallen on the back, pointed at the bottom
		{ y = 3.72, w = 0.08, d = 0.06, x = -0.3, z = 0.72, r = 1, color = c.clothDark }, { y = 4.1, w = 0.6, d = 0.34, x = -0.22, z = 0.68, r = 1, color = c.cloth }, { y = 4.5, w = 1.1, d = 0.62, x = -0.12, z = 0.62, r = 0.95, color = c.cloth },
		{ y = 4.9, w = 1.36, d = 0.82, x = -0.04, z = 0.52, r = 0.9, color = c.cloth }, { y = 5.12, w = 1.34, d = 0.86, z = 0.46, r = 0.9, color = c.cloth }, { y = 5.14, w = 1.36, d = 0.88, z = 0.46, r = 0.9, color = c.trim },
		{ y = 5.2, w = 1.28, d = 0.82, z = 0.45, r = 0.9, color = c.trim }, { y = 5, w = 0.96, d = 0.54, z = 0.42, r = 0.9, color = c.clothDark },
	}, { segments = 16 })
	leaf(h, "Chest", { path = { v3(-0.62, 4.98, -0.42), v3(-0.4, 4.86, -0.66), v3(-0.02, 4.74, -0.66) }, width = 0.34, normal = v3(-0.2, 0.2, -1), steps = 6 }) -- brooch
	leaf(h, "Chest", { path = { v3(-0.62, 4.98, -0.42), v3(-0.56, 4.7, -0.64), v3(-0.4, 4.38, -0.6) }, width = 0.3, normal = v3(-0.2, 0, -1), steps = 6 })
	h:gem("Chest", CFrame.new(-0.58, 4.94, -0.56) * CFrame.Angles(0, rad(25), 0), 0.17)
end

---------------------------------------------------------------- torso
local function corset(h)
	local c = h.c
	for _, side in ipairs({ -1, 1 }) do
		for i = 0, 2 do -- leaves climbing from the middle seam to the ribs
			local y = 3.42 + i * 0.34
			leaf(h, "Chest", { path = { v3(side * 0.03, y - 0.1, -0.43 - i * 0.03), v3(side * 0.3, y + 0.06, -0.47 - i * 0.04), v3(side * (0.5 + i * 0.07), y + 0.32, -0.36 - i * 0.03), v3(side * (0.6 + i * 0.1), y + 0.62, -0.1) }, width = 0.42 + i * 0.05, normal = v3(side * 0.45, -0.1, -1), ridge = 0.07 })
		end
	end
	leaf(h, "Chest", { path = { v3(0, 4.44, -0.52), v3(0, 4.1, -0.62), v3(0, 3.7, -0.52), v3(0, 3.2, -0.52) }, width = 0.34, normal = v3(0, 0, -1), vein = true, ridge = 0.1, face = c.dark })
	-- quiver strap
	leaf(h, "Chest", { path = { v3(0.66, 4.98, 0.1), v3(0.62, 4.9, -0.85), v3(-0.1, 3.95, -0.8), v3(-0.62, 3.3, -0.24) }, width = 0.2, normal = v3(-0.1, 0.1, -1), shape = even, face = c.leather, back = c.leather, trim = 0.03, ridge = 0.02 })

	-- belt, leaf buckle and hanging leaves
	h:loft("Chest", {
		{ y = 3.0, w = 1.1, d = 0.74, color = c.leather }, { y = 3.03, w = 1.2, d = 0.82, color = c.leather }, { y = 3.18, w = 1.14, d = 0.8, color = c.leather }, { y = 3.21, w = 1, d = 0.7, color = c.leather },
	}, { segments = 18 })
	for _, side in ipairs({ -1, 1 }) do
		leaf(h, "Chest", { path = { v3(0, 3.12, -0.46), v3(side * 0.2, 3.2, -0.5), v3(side * 0.44, 3.24, -0.42) }, width = 0.24, normal = v3(0, 0, -1), steps = 5, face = c.trim })
	end
	h:gem("Chest", CFrame.new(0, 3.12, -0.5), 0.2)
	for _, p in ipairs({ { -48, 1.05 }, { -88, 1.5 }, { -128, 1.3 }, { 60, 0.85 }, { 98, 1.05 }, { 136, 0.95 } }) do -- longer on the cape side
		local out = v3(math.sin(rad(p[1])), 0, -math.cos(rad(p[1])))
		local at = v3(out.X * 0.6, 3.1, out.Z * 0.42)
		leaf(h, "Chest", { path = { at, at + out * 0.22 + v3(0, -p[2] * 0.3, 0), at + out * 0.26 + v3(0, -p[2] * 0.7, 0), at + out * 0.42 + v3(0, -p[2], 0) }, width = 0.6, normal = out, ridge = 0.07, vein = math.abs(p[1]) > 80 and math.abs(p[1]) < 100 })
	end
end

local function quiver(h)
	local c = h.c
	local at = CFrame.new(0.42, 3.95, 0.92) * CFrame.Angles(rad(6), 0, rad(-24))
	h.solid.Chest:at(at, function(shape)
		shape:loft({
			{ y = -1.42, w = 0.1, d = 0.1, r = 1, color = c.trim }, { y = -1.2, w = 0.4, d = 0.36, r = 1, color = c.trim }, { y = -1.1, w = 0.46, d = 0.4, r = 1, color = c.trim }, { y = -1.08, w = 0.42, d = 0.36, r = 1, color = c.leather },
			{ y = 0.1, w = 0.6, d = 0.48, r = 0.9, color = c.leather }, { y = 0.12, w = 0.66, d = 0.54, r = 0.9, color = c.trim }, { y = 0.2, w = 0.66, d = 0.54, r = 0.9, color = c.trim }, { y = 0.22, w = 0.6, d = 0.5, r = 0.9, color = c.leather },
			{ y = 0.82, w = 0.72, d = 0.58, r = 0.9, color = c.leather }, { y = 0.84, w = 0.8, d = 0.66, r = 0.9, color = c.trim }, { y = 0.96, w = 0.82, d = 0.68, r = 0.9, color = c.trim }, { y = 0.8, w = 0.6, d = 0.46, r = 0.9, color = c.dark },
		}, { segments = 18 })
		leaf(h, "Chest", { path = { v3(0, 0.95, 0.3), v3(0, 0.4, 0.38), v3(0, -0.3, 0.32), v3(0, -1, 0.26) }, width = 0.5, normal = v3(0, 0, 1), ridge = 0.08 })
	end)
	for i, p in ipairs({ { -0.2, 0.1, 1.75 }, { 0.03, -0.12, 2.1 }, { 0.22, 0.1, 1.85 } }) do -- arrows with glowing leaf fletching
		h.glow.Chest:at(at * CFrame.new(p[1], 0, p[2]) * CFrame.Angles(rad(p[2] * 30), rad(i * 40), rad(-p[1] * 40)), function(shape)
			local top = p[3]
			shape:loft({ { y = 0.7, w = 0.08, d = 0.08, color = c.glowLight }, { y = top, w = 0.08, d = 0.08, color = c.glowLight } }, { segments = 5, bottom = false })
			for vane = 0, 3 do
				local a = rad(vane * 90)
				local across = v3(math.cos(a), 0, math.sin(a))
				local function at2(x, y)
					return shape:point(across * x + v3(0, y, 0))
				end
				local o1, o2, o3, o4 = at2(0.02, top - 0.85), at2(0.24, top - 0.5), at2(0.27, top + 0.2), at2(0.02, top - 0.06)
				local i1, i2, i3, i4 = at2(0.03, top - 0.7), at2(0.17, top - 0.45), at2(0.19, top + 0.02), at2(0.03, top - 0.14)
				for _, q in ipairs({ { o1, o2, i2, i1, c.glowLight }, { o2, o3, i3, i2, c.glowLight }, { o3, o4, i4, i3, c.glowLight }, { i1, i2, i3, i4, c.glow } }) do
					shape:quad(q[1], q[2], q[3], q[4], q[5])
					shape:quad(q[4], q[3], q[2], q[1], q[5])
				end
			end
		end)
	end
end

---------------------------------------------------------------- hair
local function ponytail(h, Body)
	local c = h.c
	local tie = v3(0, 6.6, 0.62)
	local dim = c.hair:Lerp(c.hairShade, 0.45)
	-- hair pulled from the hairline up to the tie
	for i = 0, 13 do
		local yaw = 60 + i / 13 * 240
		local off = math.abs(180 - yaw)
		local low, out = Body.scalp(yaw, 2 + off * 0.12, off < 100 and 1.1 or 0.98)
		if off < 75 then
			low -= v3(0, 0.45, 0)
		end
		h:lock("Skull", { path = { low, Body.scalp(yaw, 24, off < 100 and 1.4 or 1.24), Body.scalp(yaw, 62, 1.36), tie + v3(0, 0.05, 0) }, width = 0.66, thick = 0.2, normal = out, root = i % 2 == 0 and dim or c.hair, tip = c.hair, shade = c.hairShade, start = 0.8, taper = 2.6, steps = 4 })
	end
	for i = -2, 2 do -- and from above the fringe
		local from, out = Body.scalp(i * 26, 58, 0.96)
		h:lock("Skull", { path = { from, Body.scalp(i * 28, 70, 1.3), Body.scalp(i * 60, 88, 1.3), tie + v3(0, 0.06, 0) }, width = 0.66, thick = 0.2, normal = out + v3(0, 1, 0), root = c.hair, tip = c.hair, shade = c.hairShade, start = 0.9, taper = 2.6, steps = 4 })
	end
	h.solid.Skull:at(CFrame.new(tie) * CFrame.Angles(rad(38), 0, rad(10)), function(shape)
		shape:loft({ { y = -0.1, w = 0.42, d = 0.42, r = 1, color = c.trim }, { y = -0.05, w = 0.56, d = 0.56, r = 1, color = c.trim }, { y = 0.12, w = 0.56, d = 0.56, r = 1, color = c.trim }, { y = 0.18, w = 0.42, d = 0.42, r = 1, color = c.trim } }, { segments = 14 })
	end)
	-- the tail: rises, arches over and flows down to the left, tips flicking up
	for _, s in ipairs({
		-- across, up, tip (x, y, z), width, tone: 0 = dark, 1 = plain, 2 = bright
		{ 0, -0.3, -1.2, -3.0, 1.5, 0.8, 0 }, { 0.3, -0.2, -0.45, -2.7, 1.3, 0.72, 0 }, { -0.34, -0.25, -2.1, -2.6, 1.1, 0.74, 0 },
		{ 0.34, 0.1, 0.05, -2.0, 1.8, 0.62, 1 }, { -0.4, 0.05, -2.9, -1.9, 1.2, 0.66, 1 }, { -0.12, 0.2, -2.0, -3.7, 1.9, 0.78, 1 }, { 0.12, 0.26, -1.1, -4.0, 1.9, 0.72, 2 },
		{ -0.26, 0.36, -2.7, -2.9, 2.0, 0.62, 2 }, { 0.24, 0.4, -0.5, -2.8, 2.4, 0.56, 2 }, { -0.02, 0.48, -1.6, -2.2, 2.6, 0.56, 1 },
	}) do
		local dx, dy, tip = s[1], s[2], v3(s[3], s[4], s[5])
		h:lock("Skull", {
			path = { tie, tie + v3(dx * 0.8 - 0.1, 1.1 + dy * 0.8, 0.5), tie + v3(dx * 1.7 - 0.7, 0.5 + dy * 1.3, 2.1 + dy), tie + tip * v3(0.42, 0.95, 0.3), tie + tip },
			width = s[6], thick = 0.36, normal = v3(dx, 0.4 + dy, 1), root = s[7] == 0 and c.hairShade or s[7] == 1 and dim or c.hair, tip = s[7] == 2 and c.hairTip or c.hair, shade = c.hairShade, start = 0.4, taper = 1.5, steps = 11,
		})
	end
	for _, p in ipairs({ v3(-0.5, 0.5, 0.3), v3(0.5, 0.72, 0.35) }) do -- short tufts around the tie
		h:lock("Skull", { path = { tie, tie + p * 0.6, tie + p + v3(0, 0.05, 0.3) }, width = 0.34, thick = 0.2, normal = v3(0, 1, -0.4), root = c.hair, tip = c.hairTip, shade = c.hairShade, taper = 1.4 })
	end
	for i, p in ipairs({ v3(0.95, 0.75, 0.6), v3(1.15, 0.3, 0.75) }) do -- feathers in the tie
		leaf(h, "Skull", { path = { tie + v3(0.15, 0, 0), tie + p * 0.6 + v3(0, 0.12, 0), tie + p }, width = 0.34, normal = v3(-0.2, 0.3, -1), steps = 6, face = i == 1 and c.cloth or c.light, back = c.clothDark, vein = true })
	end
end

local function fringe(h, Body)
	local c = h.c
	-- swept from the parting on the left across the forehead
	for _, b in ipairs({
		-- yaw, rise, direction, length, width, droop
		{ -64, 62, v3(-0.8, -0.5, -0.08), 1.15, 0.56, 0.34 }, { 64, 62, v3(0.8, -0.4, -0.06), 1.2, 0.56, 0.36 }, { -44, 70, v3(-0.72, -0.4, -0.34), 1.2, 0.58, 0.32 },
		{ 44, 70, v3(0.85, -0.34, -0.26), 1.38, 0.58, 0.36 }, { 20, 74, v3(0.74, -0.28, -0.5), 1.4, 0.6, 0.26 }, { -30, 74, v3(-0.36, -0.3, -0.62), 1.05, 0.54, 0.24 },
		{ 4, 76, v3(0.52, -0.26, -0.62), 1.24, 0.6, 0.22 }, { -14, 78, v3(0.2, -0.26, -0.66), 1.06, 0.58, 0.18 }, { 6, 62, v3(0.16, -0.5, -0.6), 0.62, 0.6, 0.1 },
	}) do
		h:hair({ yaw = b[1], rise = b[2], dir = b[3], length = b[4], width = b[5], droop = b[6], thick = 0.2, steps = 6 })
	end
	for _, s in ipairs({ { -30, 72, v3(-0.6, 0.55, -0.1), 0.6 }, { 8, 76, v3(0.25, 0.8, -0.2), 0.7 }, { 40, 68, v3(0.75, 0.5, 0), 0.62 } }) do -- loose spikes on the crown
		h:hair({ yaw = s[1], rise = s[2], dir = s[3], length = s[4], width = 0.38, droop = 0.12, steps = 5 })
	end
	h:sides(function(side) -- long locks in front of the ears
		h:hair({ yaw = side * 64, rise = 26, dir = v3(side * 0.32, -1, -0.24), length = side > 0 and 1.7 or 1.35, width = 0.38, droop = 0, curl = 0.12 * side })
		h:hair({ yaw = side * 80, rise = 16, dir = v3(side * 0.3, -1, 0.05), length = 1.05, width = 0.3, droop = 0, curl = -0.1 * side, steps = 5 })
		for i = 0, 1 do -- golden leaves above the ear
			leaf(h, "Skull", { path = { v3(side * 0.72, 5.98 + i * 0.1, -0.16), v3(side * 0.96, 6.14 + i * 0.16, 0.14), v3(side * 0.98, 6.34 + i * 0.26, 0.7 - i * 0.14) }, width = 0.26, normal = v3(side, 0.2, -0.2), steps = 5, face = c.trim, line = c.trim })
		end
	end)
end

return function(h, Body)
	figure(h)
	h:sides(function(side, arm, leg)
		thighBoot(h, side, leg)
		sleeve(h, side, arm)
	end)
	pauldron(h)
	corset(h)
	halfCape(h)
	hood(h)
	quiver(h)
	h:face({ elf = true, brow = 12, mouth = "smile" })
	h:scalp()
	ponytail(h, Body)
	fringe(h, Body)
end
