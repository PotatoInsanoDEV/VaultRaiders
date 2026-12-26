-- Dona Flora, the florist: a straw hat wider than her shoulders, a leaf-green braid and a
-- dress that opens like a bellflower. She strolls with a basket on her arm.

local T = require(script.Parent:WaitForChild("Tailor"))

local v3, v2, rad = Vector3.new, Vector2.new, math.rad
local rgb = Color3.fromRGB

local STRAW, STRAW_DARK = rgb(246, 210, 130), rgb(204, 148, 84)
local Flora = { rgb(255, 122, 156), rgb(255, 248, 238), rgb(188, 128, 246), rgb(255, 196, 78) }

-- Five-petalled flower on a limb, opening along -Z of `at`.
local function flower(h, limb, at, size, color)
	for i = 0, 4 do
		h:plate(limb, T.petal(size, size * 0.86, 0.6), at * CFrame.Angles(0, 0, rad(i * 72)) * CFrame.Angles(rad(-20), 0, 0), { thick = 0.06 * size + 0.03, trim = 0, bevel = 0.05 * size, face = color, edge = T.dark(color, 0.22) })
	end
	h:plate(limb, T.round(6, size * 0.3), at * CFrame.new(0, 0, -0.06 * size - 0.05), { thick = 0.2 * size, trim = 0, bevel = 0.08 * size, face = Flora[4], edge = T.dark(Flora[4], 0.25) })
end

local function leaf(h, limb, at, size)
	h:plate(limb, T.petal(size, size * 0.46), at, { both = true, thick = 0.05, trim = 0, bevel = size * 0.16, face = h.c.main, edge = h.c.light })
end

local function sleeves(h, arm)
	local c, w = h.c, h.w
	local ax = 1.08 * w
	h:loft(arm, { -- gardening gloves
		{ y = 2.74, w = 0.46, d = 0.52, x = ax * 1.04, color = c.main }, { y = 3.02, w = 0.56, d = 0.62, x = ax * 1.04, color = c.main }, { y = 3.22, w = 0.8, d = 0.86, x = ax * 1.03, color = c.light }, { y = 3.18, w = 0.56, d = 0.6, x = ax * 1.03, color = c.dark },
	}, { segments = 14, top = false, bottom = false })
	-- petals for sleeves
	h.solid[arm]:at(CFrame.new(ax * 0.99, 0, 0) * CFrame.new(0, 4.5, 0) * CFrame.Angles(0, 0, rad(10)), function(shape)
		T.drape(shape, { { 0.42, 0.36, 0.46, c.cloth }, { 0.3, 0.86, 0.94, c.cloth, 0.02 }, { -0.12, 1.16, 1.22, c.cloth, 0.05 }, { -0.36, 1.26, 1.34, c.cloth, 0.07, 0.16 }, { -0.42, 1.3, 1.38, c.clothDark, 0.07, 0.16 } }, { folds = 7, shade = c.clothDark, lining = c.clothDark, lined = 2 })
	end)
	T.hoop(h.solid[arm], CFrame.new(ax, 3.98, 0) * CFrame.Angles(rad(90), 0, 0), 0.29, 0.035, c.trim, 10)
end

local function dress(h)
	local c, w = h.c, h.w
	T.drape(h.solid.Chest, { -- white petticoat, then the bell of the dress in two tiers
		{ 1.2, 2.2, 2.06, c.clothDark, 0.06 }, { 0.42, 2.66, 2.5, rgb(255, 250, 240), 0.12, 0.12 }, { 0.36, 2.66, 2.5, c.clothDark, 0.12, 0.12 },
	}, { folds = 11, shade = rgb(214, 196, 222), lining = c.clothDark, lined = 1 })
	T.drape(h.solid.Chest, {
		{ 2.4, 1.9, 1.66, c.clothDark }, { 1.5, 2.4, 2.2, c.clothDark, 0.09 }, { 0.92, 2.8, 2.6, c.clothDark, 0.15, 0.2 }, { 0.91, 2.86, 2.66, c.trim, 0.15, 0.2 }, { 0.82, 2.88, 2.68, c.trim, 0.15, 0.2 },
	}, { folds = 9, shade = T.dark(c.clothDark, 0.3), lining = c.clothDark })
	T.drape(h.solid.Chest, {
		{ 3.16, 1.1, 0.78, c.cloth }, { 2.72, 1.76, 1.48, c.cloth, 0.06 }, { 2.1, 2.28, 2.06, c.cloth, 0.13, 0.12 }, { 1.7, 2.52, 2.32, c.cloth, 0.2, 0.44 }, { 1.62, 2.54, 2.34, T.pale(c.cloth, 0.5), 0.2, 0.44 },
	}, { folds = 9, shade = c.clothDark, lining = c.clothDark, seam = 180 })
	-- green bodice laced over a cream blouse
	h:plate("Chest", { v2(-0.3, -0.5), v2(0.3, -0.5), v2(0.46, 0.5), v2(-0.46, 0.5) }, CFrame.new(0, 4.24, -0.42 * w) * CFrame.Angles(rad(5), 0, 0), { curve = 0.85, thick = 0.1, trim = 0, face = rgb(255, 246, 232), edge = rgb(255, 246, 232) })
	for _, side in ipairs({ -1, 1 }) do
		h:plate("Chest", { v2(side * 0.08, -0.8), v2(side * 0.52, -0.72), v2(side * 0.46, -0.36), v2(side * 0.7, 0.1), v2(side * 0.56, 0.44), v2(side * 0.36, 0.3), v2(side * 0.12, -0.02) }, CFrame.new(0, 4.06, -0.47 * w) * CFrame.Angles(rad(5), 0, 0), { curve = 0.85, thick = 0.14 })
	end
	h:plate("Chest", { v2(-0.66, -0.7), v2(0.66, -0.7), v2(0.74, 0.24), v2(0, 0.5), v2(-0.74, 0.24) }, CFrame.new(0, 4.06, 0.54 * w) * CFrame.Angles(0, math.pi, 0), { curve = 0.9, thick = 0.12 })
	h:loft("Chest", { { y = 3.08, w = 1.16 * w, d = 0.84 * w, color = c.trim }, { y = 3.2, w = 1.18 * w, d = 0.86 * w, color = c.trim }, { y = 3.3, w = 1.08 * w, d = 0.78 * w, color = c.trim } }, { segments = 14, top = false, bottom = false })
	-- apron with a leaf hem
	h:plate("Chest", { v2(-0.42, 0.66), v2(0.42, 0.66), v2(0.62, -0.5), v2(0.36, -0.82), v2(0, -0.96), v2(-0.36, -0.82), v2(-0.62, -0.5) }, CFrame.new(0, 2.5, -0.86) * CFrame.Angles(rad(20), 0, 0), { curve = 1.2, thick = 0.08, trim = 0.05, face = rgb(255, 248, 232), edge = rgb(255, 248, 232), line = c.light })
	for i = -1, 1 do
		leaf(h, "Chest", CFrame.new(i * 0.16, 2.2 + math.abs(i) * 0.04, -1.03) * CFrame.Angles(rad(20), 0, rad(i * -42)), 0.44)
	end
	flower(h, "Chest", CFrame.new(0, 2.2, -1.1) * CFrame.Angles(rad(20), 0, 0), 0.17, Flora[1])
	-- neckerchief, and a big bow behind
	h:loft("Chest", { { y = 4.78, w = 0.86, d = 0.76, r = 0.9, color = c.main }, { y = 4.92, w = 0.96, d = 0.86, r = 0.9, color = c.main }, { y = 5.02, w = 0.6, d = 0.58, r = 0.9, color = c.light } }, { segments = 14, top = false, bottom = false })
	flower(h, "Chest", CFrame.new(0.02, 4.74, -0.62) * CFrame.Angles(rad(14), 0, 0), 0.2, Flora[2])
	for _, side in ipairs({ -1, 1 }) do
		h:lock("Chest", { path = { v3(0, 3.24, 0.44), v3(side * 0.7, 3.9, 0.9), v3(side * 1.0, 3.2, 0.96), v3(side * 0.16, 3.14, 0.6) }, width = 0.5, thick = 0.1, normal = v3(0, 0.2, 1), steps = 6, taper = 4, root = rgb(255, 248, 232), tip = rgb(255, 248, 232), shade = rgb(214, 196, 222) })
		h:lock("Chest", { path = { v3(side * 0.04, 3.2, 0.54), v3(side * 0.3, 2.7, 1.1), v3(side * 0.4, 1.9, 1.3) }, width = 0.4, thick = 0.08, normal = v3(0, 0.2, 1), steps = 5, taper = 4, root = rgb(255, 248, 232), tip = rgb(255, 248, 232), shade = rgb(214, 196, 222) })
	end
end

local function hair(h)
	local c = h.c
	h:scalp()
	for i = 0, 5 do
		local yaw = 95 + i * 34
		h:hair({ yaw = yaw, rise = 4, dir = v3(math.sin(rad(yaw)) * 0.5, -1, 0.4), length = 0.9, width = 0.6, droop = 0, curl = (i % 2 - 0.5) * 0.3, steps = 5 })
	end
	for _, bang in ipairs({ { -60, 22, -0.4, 0.92, 0.42 }, { -38, 32, -0.7, 0.86, 0.46 }, { -14, 38, -0.5, 0.74, 0.44 }, { 10, 38, 0.4, 0.7, 0.42 }, { 34, 34, 0.7, 0.86, 0.46 }, { 58, 24, 0.5, 0.92, 0.42 } }) do
		h:hair({ yaw = bang[1], rise = bang[2], dir = v3(bang[3], -0.5, -0.6), length = bang[4], width = bang[5], droop = 0.26, curl = bang[3] * 0.24, thick = 0.2, steps = 6 })
	end
	T.mirror(h, "Skull", function(side)
		h:hair({ yaw = 80, rise = 8, dir = v3(0.2, -1, -0.24), length = side > 0 and 1.5 or 1.1, width = 0.34, droop = 0, curl = 0.16, steps = 6 })
	end)
	-- one thick braid over her left shoulder: links crossing each other
	local path = { v3(-0.6, 5.6, 0.3), v3(-1.16, 5.3, -0.24), v3(-0.62, 4.4, -1.02), v3(-0.62, 3.2, -0.9), v3(-0.86, 2.4, -1.02) }
	for i = 0, 8 do
		local a, b = T.along(path, i * 0.1), T.along(path, i * 0.1 + 0.22)
		local side = i % 2 == 0 and 0.17 or -0.17
		h:lock("Skull", { path = { a + v3(side, 0, 0), a:Lerp(b, 0.5) + v3(side * 1.5, 0, -0.08), b + v3(-side * 0.7, 0, 0) }, width = 0.42 - i * 0.014, thick = 0.4 - i * 0.014, normal = v3(-0.4, 0, -1), steps = 3, taper = 2.4, start = 0.5, root = i % 2 == 0 and c.hair or c.hair:Lerp(c.hairShade, 0.25), tip = c.hairTip, shade = c.hairShade })
	end
	local foot = T.along(path, 0.98)
	h:lock("Skull", { path = { foot + v3(0, 0.1, 0), foot + v3(-0.2, -0.3, -0.12), foot + v3(-0.02, -0.76, -0.1) }, width = 0.42, thick = 0.34, normal = v3(0, 0, -1), steps = 5, root = c.hair, tip = c.hairTip, shade = c.hairShade })
	h:loft("Skull", { { y = foot.Y - 0.06, w = 0.36, d = 0.34, x = foot.X, z = foot.Z, r = 1, color = c.trim }, { y = foot.Y + 0.1, w = 0.4, d = 0.38, x = foot.X, z = foot.Z, r = 1, color = c.trim } }, { segments = 8 })
	flower(h, "Skull", CFrame.new(T.along(path, 0.5) + v3(-0.1, 0, -0.26)) * CFrame.Angles(0, rad(16), 0), 0.17, Flora[1])
end

local function hat(h)
	local c = h.c
	T.place(h, "Skull", CFrame.new(0, 6.34, 0.14) * CFrame.Angles(rad(13), 0, rad(6)), function()
		local solid = h.solid.Skull
		-- wide brim, waving, woven in rings of two straws
		local function brim(a, k, lift)
			local reach = 0.72 + (1.12 + 0.09 * math.sin(a * 3)) * k
			return v3(math.sin(a) * reach, 0.05 * math.sin(a * 2 + 1) * k - 0.26 * k * k + 0.1 * math.sin(a * 5) * k * k + lift, -math.cos(a) * reach * 0.98)
		end
		local count, levels = 26, { 0, 0.32, 0.62, 0.88, 1 }
		for r = 1, #levels - 1 do
			for i = 0, count - 1 do
				local a, b = i / count * math.pi * 2, (i + 1) / count * math.pi * 2
				local p, q, s, t = levels[r], levels[r + 1], 0.05, -0.04
				solid:quad(solid:point(brim(a, p, s)), solid:point(brim(b, p, s)), solid:point(brim(b, q, r == 4 and 0 or s)), solid:point(brim(a, q, r == 4 and 0 or s)), r == 4 and c.trim or r % 2 == 0 and STRAW_DARK:Lerp(STRAW, 0.55) or STRAW)
				solid:quad(solid:point(brim(a, q, r == 4 and 0 or t)), solid:point(brim(b, q, r == 4 and 0 or t)), solid:point(brim(b, p, t)), solid:point(brim(a, p, t)), STRAW_DARK)
			end
		end
		h:loft("Skull", {
			{ y = 0, w = 1.6, d = 1.6, r = 1, color = c.cloth }, { y = 0.26, w = 1.52, d = 1.52, r = 1, color = c.cloth }, { y = 0.27, w = 1.46, d = 1.46, r = 1, color = STRAW_DARK }, { y = 0.6, w = 1.34, d = 1.36, r = 0.95, color = STRAW }, { y = 0.84, w = 0.96, d = 1.0, r = 0.95, color = STRAW }, { y = 0.9, w = 0.2, d = 0.2, r = 1, color = STRAW },
		}, { segments = 16, bottom = false })
		-- flowers along the band
		for _, spot in ipairs({ { 28, 0.38, 1 }, { 58, 0.3, 2 }, { 6, 0.28, 3 }, { 84, 0.24, 1 }, { -16, 0.2, 2 } }) do
			local at = T.around(spot[1], 0.92, 0.26, 0.92, 24)
			leaf(h, "Skull", at * CFrame.new(0.06, -0.04, 0.07) * CFrame.Angles(0, 0, rad(-70)), spot[2] * 1.7)
			leaf(h, "Skull", at * CFrame.new(-0.06, 0, 0.07) * CFrame.Angles(0, 0, rad(56)), spot[2] * 1.6)
			flower(h, "Skull", at, spot[2], Flora[spot[3]])
		end
		for _, side in ipairs({ -0.5, 0.5 }) do -- ribbon behind
			h:lock("Skull", { path = { v3(0, 0.14, 0.8), v3(side, 0.2, 1.8), v3(side * 1.4, -0.6, 2.0), v3(side * 1.2, -1.3, 2.3) }, width = 0.34, thick = 0.06, normal = v3(0, 1, 0.6), steps = 6, taper = 4, root = c.cloth, tip = c.cloth, shade = c.clothDark })
		end
	end)
end

return function(h)
	local c = h.c
	T.body(h, { arm = c.skin, hand = c.main, leg = c.clothDark, torso = rgb(255, 246, 232), slim = 0.9, legs = false })
	T.both(h, function(arm, leg)
		sleeves(h, arm)
		T.boot(h, leg, 0.4 * h.w, 0.9, { color = c.leather })
	end)
	dress(h)
	h:face({ brow = -4, mouth = "smile" })
	hair(h)
	hat(h)
end
