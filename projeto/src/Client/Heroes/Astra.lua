-- Astra, who reads the capsules: a star veil over rose hair, half her face behind a mask of
-- cloth, a golden halo at her back. She has no feet to show: her robe hangs in the air.

local T = require(script.Parent:WaitForChild("Tailor"))

local v3, v2, rad = Vector3.new, Vector2.new, math.rad

-- Small star lying on cloth.
local function spark(h, limb, at, size, big)
	local c = h.c
	h.glow[limb]:at(at * CFrame.Angles(0, math.pi, 0), function(shape)
		shape:plate(T.star(4, size, size * 0.3), { thick = 0.03, bevel = 0.004, oneSided = true, face = big and c.glowLight or c.glow })
	end)
end

local function sleeves(h, arm)
	local c, w = h.c, h.w
	local ax = 1.08 * w
	-- bare shoulder, then a sleeve that opens like a bell
	T.hoop(h.solid[arm], CFrame.new(ax * 0.98, 4.4, 0) * CFrame.Angles(rad(90), 0, 0), 0.32, 0.05, c.trim, 12)
	h.solid[arm]:at(CFrame.new(ax * 1.06, 0, 0.06), function(shape)
		T.drape(shape, {
			{ 4.12, 0.66, 0.7, c.trim }, { 4.02, 0.68, 0.72, c.trim }, { 4.01, 0.6, 0.64, c.cloth }, { 3.5, 0.74, 0.86, c.cloth, 0.02 }, { 2.98, 0.94, 1.2, c.cloth, 0.04, 0, 0.08 }, { 2.66, 1.14, 1.56, c.clothDark, 0.05, 0.1, 0.17 }, { 2.65, 1.2, 1.62, c.trim, 0.05, 0.1, 0.17 }, { 2.54, 1.22, 1.66, c.trim, 0.05, 0.1, 0.18 },
		}, { folds = 6, shade = c.clothDark, lining = c.main, lined = 5 })
	end)
	T.hoop(h.solid[arm], CFrame.new(ax * 1.05, 2.86, 0) * CFrame.Angles(rad(90), 0, 0), 0.25, 0.045, c.trim, 10)
	spark(h, arm, CFrame.new(ax * 1.06 + 0.56, 3.0, 0.1) * CFrame.Angles(0, rad(-90), 0) * CFrame.Angles(rad(24), 0, 0), 0.2, true)
end

local function robe(h)
	local c, w = h.c, h.w
	-- robe in three veils of darker cloth, torn into points above the ground
	T.drape(h.solid.Chest, {
		{ 1.5, 1.7, 1.6, c.main, 0.06 }, { 0.5, 1.7, 1.66, c.main, 0.16, 0.3, 0.14 }, { -0.1, 1.3, 1.36, c.dark, 0.2, 0.9, 0.34 },
	}, { folds = 7, shade = c.dark, lining = c.dark, lined = 2 })
	T.drape(h.solid.Chest, {
		{ 3.1, 1.12, 0.8, c.cloth }, { 2.5, 1.62, 1.34, c.cloth, 0.03 }, { 1.7, 2.1, 1.9, c.cloth, 0.08, 0, 0.06 }, { 1.12, 2.5, 2.36, c.clothDark, 0.13, 0.3, 0.12 }, { 1.11, 2.58, 2.44, c.trim, 0.13, 0.3, 0.12 }, { 1.0, 2.62, 2.48, c.trim, 0.13, 0.3, 0.12 },
	}, { folds = 8, shade = c.clothDark, lining = c.main })
	h:plate("Chest", { v2(-0.24, 0.7), v2(0.24, 0.7), v2(0.32, -0.7), v2(0, -1.12), v2(-0.32, -0.7) }, CFrame.new(0, 2.32, -0.78) * CFrame.Angles(rad(15), 0, 0), { curve = 1, thick = 0.08, trim = 0.05, face = c.main, edge = c.light })
	for i, size in ipairs({ 0.11, 0.15, 0.21 }) do
		spark(h, "Chest", CFrame.new(0, 2.94 - i * 0.44, -0.78 - i * 0.115) * CFrame.Angles(rad(15), 0, 0), size, i == 3)
	end
	-- bodice: crossed bands under a collar of gold rays
	for _, side in ipairs({ -1, 1 }) do
		h:plate("Chest", { v2(side * -0.1, -0.66), v2(side * 0.52, -0.6), v2(side * 0.48, -0.24), v2(side * 0.72, 0.16), v2(side * 0.58, 0.5), v2(side * 0.3, 0.42), v2(side * -0.14, -0.3) }, CFrame.new(0, 4.02, -0.46 * w - (side > 0 and 0.03 or 0)) * CFrame.Angles(rad(5), 0, 0), { curve = 0.85, thick = 0.13, face = side > 0 and c.cloth or c.main, edge = c.light })
	end
	h:plate("Chest", { v2(-0.7, -0.7), v2(0.7, -0.7), v2(0.76, 0.3), v2(-0.76, 0.3) }, CFrame.new(0, 4.02, 0.4 * w) * CFrame.Angles(0, math.pi, 0), { curve = 0.9, thick = 0.12 })
	for i = -3, 3 do
		h:plate("Chest", T.petal(0.62 - math.abs(i) * 0.05, 0.26, 0.5), T.around(i * 27, 0.4, 4.86, 0.36, 40) * CFrame.Angles(0, 0, math.pi), { thick = 0.07, trim = 0.03, face = i % 2 == 0 and c.trim or c.main, edge = c.trim, line = T.pale(c.trim, 0.3) })
	end
	h:loft("Chest", { { y = 4.84, w = 0.7, d = 0.66, r = 1, color = c.trim }, { y = 4.94, w = 0.66, d = 0.62, r = 1, color = c.trim }, { y = 5.0, w = 0.54, d = 0.52, r = 1, color = c.trim } }, { segments = 12, top = false, bottom = false })
	h:gem("Chest", CFrame.new(0, 4.52, -0.72), 0.2)
	-- sash with hanging moons
	h:loft("Chest", { { y = 3.04, w = 1.22 * w, d = 0.88 * w, color = c.main }, { y = 3.1, w = 1.28 * w, d = 0.94 * w, color = c.trim }, { y = 3.16, w = 1.28 * w, d = 0.94 * w, color = c.trim }, { y = 3.17, w = 1.2 * w, d = 0.86 * w, color = c.main }, { y = 3.4, w = 1.08 * w, d = 0.78 * w, color = c.main } }, { segments = 16, top = false, bottom = false })
	for _, spot in ipairs({ { 38, 0.5 }, { -38, 0.5 }, { 72, 0.7 }, { -72, 0.7 } }) do
		local at = T.around(spot[1], 0.7, 3.06, 0.56, 10)
		T.pole(h.solid.Chest, at.Position, at * v3(0, -spot[2], -0.06), 0.018, c.trim, 4)
		T.hoop(h.solid.Chest, at * CFrame.new(0, -spot[2] - 0.13, -0.08) * CFrame.Angles(0, 0, rad(-30)), 0.12, 0.035, c.trim, 10, 40, 320)
	end
end

local function hair(h, Body)
	local c = h.c
	h:scalp()
	for _, bang in ipairs({ { -58, 24, -0.4, 0.92, 0.42 }, { -36, 34, -0.7, 0.86, 0.46 }, { -14, 40, -0.6, 0.72, 0.42 }, { 14, 40, 0.6, 0.72, 0.42 }, { 36, 34, 0.7, 0.86, 0.46 }, { 58, 24, 0.4, 0.92, 0.42 } }) do
		h:hair({ yaw = bang[1], rise = bang[2], dir = v3(bang[3], -0.5, -0.6), length = bang[4], width = bang[5], droop = 0.26, curl = bang[3] * 0.16, thick = 0.2, steps = 6 })
	end
	T.mirror(h, "Skull", function() -- two long waves over the shoulders
		h:lock("Skull", { path = { v3(0.66, 6.1, -0.3), v3(1.16, 5.6, -0.5), v3(0.62, 4.7, -0.72), v3(0.86, 3.8, -0.86), v3(0.56, 3.0, -0.96) }, width = 0.52, thick = 0.3, normal = v3(0.4, 0, -1), steps = 10, taper = 1.8, start = 0.6, root = c.hair, tip = c.hairTip, shade = c.hairShade })
		h:lock("Skull", { path = { v3(0.68, 6.0, -0.06), v3(1.2, 5.3, -0.24), v3(0.8, 4.5, -0.44), v3(1.18, 3.9, -0.5) }, width = 0.4, thick = 0.24, normal = v3(0.8, 0, -0.6), steps = 7, taper = 1.6, start = 0.6, root = c.hairShade:Lerp(c.hair, 0.4), tip = c.hair, shade = c.hairShade })
	end)
end

-- The veil: a hood seen from outside and inside, then a long train down her back.
local function veil(h)
	local c = h.c
	local night, inner = c.main, c.cloth
	local function shell(a, b, lift) -- a: -1..1 from ear to ear over the crown, b: 0 = brow, 1 = nape
		local turn, lean = a * rad(98), rad(-34 + b * 150)
		local up = v3(math.sin(turn), math.cos(turn), 0)
		local reach = 0.94 + lift + 0.12 * b
		return v3(up.X * reach, 5.82 + up.Y * reach * math.cos(lean) - math.max(b - 0.75, 0) * 0.5, 0.12 + up.Y * reach * 0.98 * math.sin(lean) + b * (1 - up.Y) * 0.7)
	end
	local solid = h.solid.Skull
	local rows, across = 7, 12
	for _, side in ipairs({ 1, -1 }) do
		local before
		for r = 0, rows do
			local ids = {}
			for i = 0, across do
				ids[i] = solid:point(shell(i / across * 2 - 1, r / rows, side > 0 and 0.03 or -0.03))
			end
			for i = 0, before and across - 1 or -1 do
				local color = side < 0 and inner or r == 1 and c.trim or night
				if side > 0 then
					solid:quad(before[i], ids[i], ids[i + 1], before[i + 1], color)
				else
					solid:quad(before[i + 1], ids[i + 1], ids[i], before[i], color)
				end
			end
			before = ids
		end
	end
	for _, spot in ipairs({ { -0.5, 0.3, 0.17 }, { 0.36, 0.42, 0.13 }, { -0.1, 0.62, 0.2 }, { 0.62, 0.7, 0.16 }, { -0.66, 0.74, 0.12 }, { 0.12, 0.28, 0.1 } }) do
		local at = shell(spot[1], spot[2], 0.06)
		spark(h, "Skull", CFrame.lookAt(at, at + (at - v3(0, 5.75, 0.2))), spot[3], spot[3] > 0.15)
	end
	-- drops along the edge, a star on the brow
	for i = -3, 3 do
		if i ~= 0 then
			local at = shell(i / 4.2, 0, 0) + v3(0, -0.06, -0.05)
			h:plate("Skull", { v2(0, 0.06), v2(0.06, -0.06), v2(0, -0.2), v2(-0.06, -0.06) }, CFrame.new(at), { thick = 0.08, trim = 0, face = T.pale(c.trim), edge = c.trim })
		end
	end
	h:plate("Skull", T.star(8, 0.36, 0.16), CFrame.new(0, 6.66, -0.62) * CFrame.Angles(rad(14), 0, 0), { thick = 0.12, trim = 0, face = c.trim, edge = T.pale(c.trim) })
	h:gem("Skull", CFrame.new(0, 6.66, -0.69) * CFrame.Angles(rad(14), 0, 0), 0.17)

	local cape = h.solid.Cape
	local function train(u, v)
		local wide = 0.78 + 0.62 * v
		local fold = math.cos(u * 9.5)
		return v3(u * wide, 5.3 - v * 4.5 - fold * 0.24 * v, 0.88 + 0.5 * v * v - u * u * 0.4 + fold * 0.12 * (0.3 + v))
	end
	local levels = { 0, 0.3, 0.62, 0.9, 0.94, 0.97 }
	local before
	for r, v in ipairs(levels) do
		local ids = {}
		for i = 0, 16 do
			ids[i] = cape:point(train(i / 8 - 1, v))
		end
		for i = 0, before and 15 or -1 do
			local deep = math.cos((i + 0.5) / 8 * 9.5 - 9.5) < -0.1
			cape:quad(ids[i], ids[i + 1], before[i + 1], before[i], r == 5 and c.trim or r == 6 and c.cloth or deep and c.dark or night)
		end
		before = ids
	end
	for i, spot in ipairs({ { -0.4, 0.2, 0.18 }, { 0.42, 0.32, 0.24 }, { -0.2, 0.5, 0.3 }, { 0.6, 0.6, 0.18 }, { -0.66, 0.68, 0.22 }, { 0.16, 0.76, 0.2 } }) do
		local at = train(spot[1], spot[2])
		spark(h, "Cape", CFrame.lookAt(at, at + v3(0, 0.1, 1)) * CFrame.new(0, 0, -0.07), spot[3], i % 2 == 1)
	end
end

return function(h, Body)
	local c = h.c
	T.body(h, { arm = c.skin, hand = c.skin, leg = c.main, torso = c.main, slim = 0.86, legs = false })
	T.both(h, function(arm)
		sleeves(h, arm)
	end)
	robe(h)
	h:face({ brow = 4, mouth = "smile", noEars = true })
	hair(h, Body)
	veil(h)
	-- mask of cloth from the nose to the collar, on a gold chain
	local mask, lines = h.solid.Skull, {}
	for r, row in ipairs({ { 5.5, 0.04, 66 }, { 5.45, 0.06, 66 }, { 5.2, 0.1, 58 }, { 4.98, 0.2, 40 }, { 4.72, 0.3, 24 } }) do
		lines[r] = {}
		for i = 0, 10 do
			local k = i / 5 - 1
			local at = T.onHead(k * row[3], math.max(row[1], 5.1), row[2])
			local fold = r > 2 and math.cos(i * 2.2) * 0.05 or 0
			lines[r][i] = mask:point(v3(at.X, row[1] - (r == 5 and (1 - math.abs(k)) * 0.16 or 0), at.Z - fold))
		end
		for i = 0, r > 1 and 9 or -1 do
			local a, b = lines[r - 1], lines[r]
			mask:quad(b[i + 1], b[i], a[i], a[i + 1], r == 2 and c.trim or i % 3 == 1 and c.clothDark or c.cloth)
		end
	end
	-- halo: a broken gold ring with rays, standing behind the head
	T.place(h, "Skull", CFrame.new(0, 6.0, 1.06) * CFrame.Angles(rad(-6), 0, 0), function()
		T.hoop(h.solid.Skull, CFrame.identity, 1.62, 0.07, c.trim, 32)
		T.hoop(h.glow.Skull, CFrame.identity, 1.42, 0.025, c.glow, 32)
		for i = 0, 11 do
			local long = i % 3 == 0 and 0.78 or 0.42
			h:plate("Skull", { v2(-0.12, 0), v2(0, -0.12), v2(0.12, 0), v2(0, long) }, CFrame.Angles(0, 0, rad(i * 30)) * CFrame.new(0, 1.66, 0), { both = true, thick = 0.12, trim = 0, face = T.pale(c.trim, 0.2), edge = c.trim })
		end
		for i = 0, 3 do
			h.glow.Skull:at(CFrame.Angles(0, 0, rad(i * 90 + 45)) * CFrame.new(0, 1.62, 0), function(shape)
				shape:plate(T.star(4, 0.22, 0.09), { thick = 0.16, bevel = 0.03, face = c.glowLight, edge = c.glow })
			end)
		end
	end)
end
