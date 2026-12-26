-- Conselheira Íris, mistress of the guilds: raven hair pinned high, a monocle on a chain,
-- a white gown under a long navy coat with gold shoulders.

local T = require(script.Parent:WaitForChild("Tailor"))

local v3, v2, rad = Vector3.new, Vector2.new, math.rad

local function sleeves(h, arm)
	local c, w = h.c, h.w
	local ax = 1.08 * w
	h:loft(arm, { -- fitted navy sleeve opening into a wide white cuff
		{ y = 2.9, w = 0.62, d = 0.86, x = ax * 1.08, r = 0.8, color = c.clothDark }, { y = 2.78, w = 0.88, d = 1.16, x = ax * 1.12, r = 0.8, color = c.cloth }, { y = 2.98, w = 0.8, d = 1.02, x = ax * 1.09, r = 0.8, color = c.cloth },
		{ y = 3.2, w = 0.62, d = 0.72, x = ax * 1.04, color = c.cloth },
	}, { segments = 14, top = false, bottom = false })
	h:loft(arm, {
		{ y = 3.02, w = 0.86, d = 1.0, x = ax * 1.07, r = 0.7, color = c.trim }, { y = 3.12, w = 0.86, d = 1.0, x = ax * 1.07, r = 0.7, color = c.trim }, { y = 3.13, w = 0.78, d = 0.92, x = ax * 1.07, r = 0.7, color = c.main }, { y = 3.66, w = 0.58, d = 0.62, x = ax, color = c.main },
		{ y = 4.3, w = 0.68, d = 0.72, x = ax * 0.99, color = c.main }, { y = 4.8, w = 0.6, d = 0.66, x = ax * 0.92, color = c.main },
	}, { segments = 14, top = false, bottom = false })
	h:plate(arm, { v2(-0.14, -0.3), v2(0.14, -0.3), v2(0.18, 0.2), v2(0, 0.42), v2(-0.18, 0.2) }, CFrame.new(ax * 1.05 + 0.36, 3.5, 0) * CFrame.Angles(0, rad(-90), 0) * CFrame.Angles(rad(12), 0, 0), { curve = 0.4, thick = 0.1, trim = 0.045 })
	-- epaulette: a gold wing over the shoulder with a hanging fringe
	h.solid[arm]:at(CFrame.new(ax * 1.02, 4.8, 0) * CFrame.Angles(0, 0, rad(-20)), function(shape)
		T.drape(shape, {
			{ 0.32, 0.2, 0.3, c.light }, { 0.28, 0.6, 0.76, c.light }, { 0.06, 0.96, 1.14, c.main }, { 0.05, 1.08, 1.26, c.trim }, { -0.05, 1.1, 1.28, c.trim }, { -0.06, 1.02, 1.2, T.dark(c.trim, 0.4) },
		}, { folds = 4 })
		T.drape(shape, { { -0.04, 0.98, 1.16, c.trim }, { -0.36, 1.08, 1.26, c.trim, 0.035, 0.05 } }, { folds = 14, per = 2, shade = T.dark(c.trim, 0.65) })
	end)
	h:lock(arm, { path = { v3(ax * 0.9, 4.98, 0.02), v3(ax * 1.3, 5.2, 0.06), v3(ax * 1.62, 5.62, 0.26) }, width = 0.42, thick = 0.12, normal = v3(0, 0.6, -1), steps = 5, taper = 1.6, start = 0.7, root = c.trim, tip = T.pale(c.trim, 0.5), shade = T.dark(c.trim, 0.4) })
end

local function gown(h)
	local c, w = h.c, h.w
	-- white gown, close at the knees and opening like a flower at the floor
	T.drape(h.solid.Chest, {
		{ 3.14, 1.1, 0.78, c.cloth }, { 2.7, 1.34, 1.06, c.cloth }, { 1.7, 1.24, 1.06, c.cloth, 0.02 }, { 1.0, 1.5, 1.36, c.cloth, 0.06 }, { 0.36, 2.24, 2.1, c.cloth, 0.14, 0.04 }, { 0.35, 2.3, 2.16, c.trim, 0.14, 0.04 }, { 0.24, 2.36, 2.22, c.trim, 0.14, 0.04 }, { 0.14, 2.42, 2.28, c.cloth, 0.14, 0.1 },
	}, { folds = 10, shade = c.clothDark, lining = c.clothDark, lined = 1 })
	-- coat: open in front, long behind, lined in light blue
	T.drape(h.solid.Chest, {
		{ 3.2, 1.2, 0.88, c.main }, { 2.7, 1.62, 1.34, c.main, 0.03 }, { 1.7, 2.0, 1.84, c.main, 0.07, 0, 0.12 }, { 0.74, 2.56, 2.5, c.main, 0.12, 0.1, 0.3 }, { 0.73, 2.64, 2.58, c.trim, 0.12, 0.1, 0.3 }, { 0.56, 2.7, 2.64, c.trim, 0.12, 0.1, 0.32 },
	}, { from = 42, to = 318, folds = 8, shade = c.dark, lining = c.light, lined = 5 })
	for _, side in ipairs({ -1, 1 }) do -- gold edges of the opening
		T.rod(h.solid.Chest, { v3(side * 0.44, 3.16, -0.4), v3(side * 0.62, 2.4, -0.62), v3(side * 0.74, 1.6, -0.6), v3(side * 0.94, 0.62, -0.68) }, { { 0, 0.03, c.trim }, { 0.3, 0.05, c.trim }, { 0.7, 0.055, c.trim }, { 1, 0.05, c.trim } }, 4)
	end
	h:plate("Chest", { v2(-0.17, 0.72), v2(0.17, 0.72), v2(0.24, -0.6), v2(0, -0.92), v2(-0.24, -0.6) }, CFrame.new(0, 2.36, -0.66) * CFrame.Angles(rad(3), 0, 0), { curve = 0.9, thick = 0.07, trim = 0.045, face = c.main, edge = c.light })
	h:plate("Chest", T.star(4, 0.17, 0.07), CFrame.new(0, 1.84, -0.73), { thick = 0.06, trim = 0, face = c.trim, edge = c.trim })
	-- bodice with a corset, lapels and rows of buttons
	for _, side in ipairs({ -1, 1 }) do
		h:plate("Chest", { v2(side * 0.16, -0.86), v2(side * 0.54, -0.76), v2(side * 0.46, -0.4), v2(side * 0.7, 0.14), v2(side * 0.66, 0.6), v2(side * 0.36, 0.7), v2(side * 0.36, 0.2), v2(side * 0.18, -0.2) }, CFrame.new(0, 4.12, -0.46 * w) * CFrame.Angles(rad(5), 0, 0), { curve = 0.85, thick = 0.15 })
		h:plate("Chest", { v2(side * 0.18, -0.16), v2(side * 0.38, 0.06), v2(side * 0.62, 0.2), v2(side * 0.5, 0.36), v2(side * 0.56, 0.62), v2(side * 0.34, 0.72), v2(side * 0.32, 0.24) }, CFrame.new(0, 4.12, -0.56 * w) * CFrame.Angles(rad(5), 0, 0), { curve = 0.85, thick = 0.08, trim = 0.035, face = c.light, edge = c.light })
		for i = 0, 2 do
			h:plate("Chest", T.round(6, 0.05), CFrame.new(side * 0.36, 3.46 + i * 0.2, -0.5), { thick = 0.1, trim = 0, face = T.pale(c.trim), edge = c.trim })
		end
	end
	h:plate("Chest", { v2(-0.7, -0.76), v2(0.7, -0.76), v2(0.78, 0.3), v2(0, 0.56), v2(-0.78, 0.3) }, CFrame.new(0, 4.1, 0.42 * w) * CFrame.Angles(0, math.pi, 0), { curve = 0.9, thick = 0.13 })
	h:loft("Chest", { { y = 3.1, w = 1.18 * w, d = 0.84 * w, color = c.trim }, { y = 3.18, w = 1.18 * w, d = 0.84 * w, color = c.trim }, { y = 3.19, w = 1.12 * w, d = 0.8 * w, color = c.dark }, { y = 3.34, w = 1.08 * w, d = 0.78 * w, color = c.dark }, { y = 3.35, w = 1.12 * w, d = 0.8 * w, color = c.trim }, { y = 3.41, w = 1.1 * w, d = 0.78 * w, color = c.trim } }, { segments = 16, top = false, bottom = false })
	h:gem("Chest", CFrame.new(0, 3.26, -0.47 * w), 0.18)
	-- cravat under a cyan gem, and a high collar standing behind the neck
	for i, fall in ipairs({ { 0.24, 0.6, -0.56 }, { 0.2, 0.42, -0.62 }, { 0.16, 0.24, -0.66 } }) do
		h:plate("Chest", { v2(-fall[1] * 0.5, 0.1), v2(fall[1] * 0.5, 0.1), v2(fall[1], -fall[2]), v2(0.04, -fall[2] - 0.1), v2(-fall[1], -fall[2]) }, CFrame.new(0, 4.78, fall[3]) * CFrame.Angles(rad(2), 0, 0), { thick = 0.07, trim = 0, face = i == 2 and c.clothDark or c.cloth, edge = c.clothDark })
	end
	h:gem("Chest", CFrame.new(0, 4.78, -0.72), 0.17)
	T.drape(h.solid.Chest, { { 5.5, 1.5, 1.36, T.pale(c.trim) }, { 5.42, 1.54, 1.4, c.trim }, { 5.4, 1.46, 1.32, c.main }, { 4.76, 1.06, 0.9, c.main } }, { from = 62, to = 298, folds = 4 })
	T.drape(h.solid.Chest, { { 5.5, 1.42, 1.28, c.light }, { 4.76, 0.98, 0.82, c.light } }, { from = 62, to = 298, folds = 4, lining = c.light })
end

local function hair(h)
	local c = h.c
	h:scalp()
	for i = 0, 8 do -- combed up from the neck and the temples
		local yaw = 72 + i * 27
		local out = v3(math.sin(rad(yaw)), 0, -math.cos(rad(yaw)))
		local from = v3(0, 5.42, 0.06) + out * v3(0.62, 0, 0.56)
		h:lock("Skull", { path = { from, from + out * 0.32 + v3(0, 0.34, 0), v3(0, 6.3, 0.2) + out * 0.62, v3(0, 6.62, 0.4) }, width = 0.6, thick = 0.24, normal = out + v3(0, 0.2, 0), steps = 6, taper = 2.6, start = 0.7, root = c.hair, tip = c.hairTip, shade = c.hairShade })
	end
	-- high knot in three coils
	for i = 0, 2 do
		local list = {}
		for k = 0, 4 do
			local a = rad(i * 120 + k * 62)
			list[k + 1] = v3(math.sin(a) * 0.5, 6.62 + k * 0.1 + i * 0.05, 0.42 - math.cos(a) * 0.46)
		end
		h:lock("Skull", { path = list, width = 0.5, thick = 0.5, normal = v3(0, 1, 0), steps = 8, taper = 2.6, start = 0.7, root = c.hair, tip = c.hairTip, shade = c.hairShade })
	end
	h:loft("Skull", { { y = 6.5, w = 0.9, d = 0.86, z = 0.4, r = 1, color = c.hairShade }, { y = 6.8, w = 0.98, d = 0.94, z = 0.42, r = 1, color = c.hair }, { y = 7.06, w = 0.5, d = 0.48, z = 0.42, r = 1, color = c.hairTip } }, { segments = 12 })
	-- two long pins with cyan drops, and a gold comb
	for _, side in ipairs({ -1, 1 }) do
		local a, b = v3(side * -0.62, 6.5, 0.5), v3(side * 0.98, 7.36, 0.34)
		T.pole(h.solid.Skull, a, b, 0.035, c.trim, 6)
		h.glow.Skull:at(CFrame.new(b + v3(side * 0.04, 0.03, 0)), function(shape)
			shape:plate(T.star(4, 0.17, 0.09), { thick = 0.14, bevel = 0.04, face = c.glowLight, edge = c.glow })
		end)
		T.rod(h.solid.Skull, { b, b + v3(side * 0.05, -0.2, 0), b + v3(side * 0.05, -0.42, -0.02) }, { { 0, 0.018, c.trim }, { 1, 0.018, c.trim } }, 4)
		h:plate("Skull", { v2(0, 0.1), v2(0.07, 0), v2(0, -0.14), v2(-0.07, 0) }, CFrame.new(b + v3(side * 0.05, -0.52, -0.02)), { both = true, thick = 0.08, trim = 0, face = T.pale(c.trim), edge = c.trim })
	end
	for i = -2, 2 do
		h:plate("Skull", T.petal(0.5 - math.abs(i) * 0.07, 0.2), CFrame.new(i * 0.17, 6.56 - math.abs(i) * 0.04, -0.16) * CFrame.Angles(0, 0, rad(i * -16)) * CFrame.Angles(rad(-12), 0, 0), { both = true, thick = 0.07, trim = 0.025, face = c.trim, edge = c.trim, line = T.pale(c.trim, 0.5) })
	end
	-- one long wave swept over the brow, away from the monocle
	for _, lock in ipairs({
		{ { v3(0.3, 6.42, -0.34), v3(0.0, 6.6, -0.84), v3(-0.62, 6.1, -0.92), v3(-0.82, 5.5, -0.56), v3(-0.72, 4.86, -0.5) }, 0.58, c.hair },
		{ { v3(0.22, 6.46, -0.24), v3(-0.3, 6.6, -0.66), v3(-0.86, 6.1, -0.66), v3(-0.9, 5.4, -0.3), v3(-1.06, 4.5, -0.36) }, 0.56, c.hairShade },
		{ { v3(0.26, 6.42, -0.36), v3(0.4, 6.5, -0.76), v3(0.76, 6.24, -0.7), v3(0.82, 5.86, -0.36), v3(0.8, 5.5, -0.02) }, 0.46, c.hair },
		{ { v3(0.72, 5.98, -0.26), v3(0.96, 5.7, -0.36), v3(0.76, 5.1, -0.4), v3(1.0, 4.54, -0.4) }, 0.24, c.hair },
	}) do
		h:lock("Skull", { path = lock[1], width = lock[2], thick = 0.24, normal = v3(0, 0.25, -1), steps = 8, taper = 1.7, start = 0.6, root = lock[3], tip = c.hairTip, shade = c.hairShade })
	end
	-- a tail falls from the knot down her back
	for i, x in ipairs({ -0.26, 0.26, 0 }) do
		h:lock("Cape", { path = { v3(x * 0.5, 6.5, 0.66), v3(x, 6.3, 1.4), v3(x * 1.6, 4.4, 0.7), v3(x * 1.2, 3.4, 0.9), v3(x * 3, 2.5 + i * 0.16, 1.42) }, width = 0.62, thick = 0.3, normal = v3(x, 0.1, 1), steps = 9, taper = 1.8, start = 0.5, root = c.hair, tip = c.hairTip, shade = c.hairShade })
	end
	h:loft("Cape", { { y = 4.34, w = 0.66, d = 0.5, z = 0.86, r = 1, color = c.trim }, { y = 4.5, w = 0.72, d = 0.56, z = 0.88, r = 1, color = c.trim } }, { segments = 10 })
end

return function(h, Body)
	local c = h.c
	T.body(h, { arm = c.main, hand = c.cloth, leg = c.cloth, torso = c.cloth, slim = 0.88, legs = false })
	T.both(h, function(arm)
		sleeves(h, arm)
	end)
	gown(h)
	h:face({ brow = 6, mouth = "smile" })
	hair(h)
	-- monocle over her right eye, its chain running to the ear
	local eye = CFrame.new(0.37, 5.65, -0.72) * CFrame.Angles(0, rad(-18), 0)
	T.hoop(h.solid.Skull, eye, 0.25, 0.035, c.trim, 18)
	h.glow.Skull:at(eye, function(shape)
		shape:plate({ v2(0.05, 0.2), v2(0.14, 0.15), v2(0.2, 0.04), v2(0.1, 0.1) }, { thick = 0.03, bevel = 0.005, face = c.glowLight })
	end)
	T.rod(h.solid.Skull, { v3(0.6, 5.62, -0.62), v3(0.8, 5.0, -0.5), v3(0.84, 5.5, 0.02) }, { { 0, 0.022, c.trim }, { 1, 0.022, c.trim } }, 4)
end
