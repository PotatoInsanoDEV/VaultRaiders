-- Sentinela Rui, guard of the portals: ivory plate with gold edges, a winged helmet, a
-- cobalt half cape and a halberd with a crystal from the vault.

local T = require(script.Parent:WaitForChild("Tailor"))

local v3, v2, rad = Vector3.new, Vector2.new, math.rad

local function limbs(h, arm, leg)
	local c, w = h.c, h.w
	local x, ax = 0.43 * w, 1.08 * w
	T.boot(h, leg, x, 1.5, { color = c.main })
	h:plate(leg, { v2(-0.26, -0.42), v2(0, -0.56), v2(0.26, -0.42), v2(0.36, 0.34), v2(0, 0.52), v2(-0.36, 0.34) }, CFrame.new(x, 1.06, -0.46), { curve = 0.46, thick = 0.15 })
	h:plate(leg, { v2(0, -0.4), v2(0.32, -0.08), v2(0.4, 0.34), v2(0, 0.6), v2(-0.4, 0.34), v2(-0.32, -0.08) }, CFrame.new(x, 1.78, -0.44) * CFrame.Angles(rad(-8), 0, 0), { curve = 0.5, thick = 0.18, face = c.cloth, edge = T.pale(c.cloth, 0.3) })
	h:plate(leg, { v2(-0.32, -0.18), v2(0, -0.3), v2(0.32, -0.18), v2(0.3, 0.12), v2(0, 0.22), v2(-0.3, 0.12) }, CFrame.new(x, 0.42, -0.74) * CFrame.Angles(rad(48), 0, 0), { thick = 0.14, trim = 0.04 })
	h:plate(leg, { v2(-0.26, -0.44), v2(0.12, -0.54), v2(0.32, 0.32), v2(-0.24, 0.4) }, CFrame.new(x + 0.36 * w, 2.48, -0.06) * CFrame.Angles(0, rad(-78), 0), { curve = 0.6, thick = 0.13 })
	h:loft(arm, { -- gauntlet
		{ y = 2.74, w = 0.52, d = 0.58, x = ax * 1.03, color = c.main }, { y = 2.86, w = 0.6, d = 0.66, x = ax * 1.03, color = c.trim }, { y = 2.92, w = 0.56, d = 0.62, x = ax * 1.03, color = c.main }, { y = 3.52, w = 0.78, d = 0.84, x = ax * 1.02, color = c.main },
		{ y = 3.54, w = 0.88, d = 0.94, x = ax * 1.02, color = c.trim }, { y = 3.64, w = 0.88, d = 0.94, x = ax * 1.02, color = c.trim }, { y = 3.6, w = 0.6, d = 0.66, x = ax * 1.02, color = c.dark },
	}, { segments = 14, top = false, bottom = false })
	h:plate(arm, { v2(-0.2, -0.36), v2(0.2, -0.36), v2(0.28, 0.24), v2(0, 0.7), v2(-0.28, 0.24) }, CFrame.new(ax * 1.02 + 0.38, 3.26, 0) * CFrame.Angles(0, rad(-90), 0) * CFrame.Angles(rad(12), 0, 0), { curve = 0.45, thick = 0.14, face = c.cloth, edge = T.pale(c.cloth, 0.3) })
	for layer = 2, 0, -1 do -- shoulders like folded wings
		local k = 1 - layer * 0.13
		h:plate(arm, { v2(-0.62, 0.1), v2(-0.3, 0.44), v2(0.3, 0.44), v2(0.62, 0.1), v2(0.5, -0.3), v2(0.16, -0.34), v2(0, -0.66), v2(-0.16, -0.34), v2(-0.5, -0.3) }, CFrame.new(ax * 1.0 + 0.36 - layer * 0.05, 4.7 - layer * 0.32, 0) * CFrame.Angles(0, rad(-90), 0) * CFrame.Angles(rad(38 - layer * 12), 0, 0) * CFrame.new(0, 0, layer * 0.03), { curve = 0.62 * k, thick = 0.18, trim = 0.06, face = layer == 1 and c.cloth or c.main, edge = c.light })
	end
	h.solid[arm]:at(CFrame.new(ax * 0.96, 4.72, 0) * CFrame.Angles(0, 0, rad(-20)), function(shape)
		T.drape(shape, { { 0.4, 0.14, 0.2, c.light }, { 0.34, 0.6, 0.76, c.light }, { 0.06, 0.94, 1.12, c.main }, { -0.1, 0.96, 1.14, c.main } }, { folds = 4 })
	end)
end

local function cuirass(h)
	local c, w = h.c, h.w
	h:loft("Chest", {
		{ y = 3.3, w = 1.1 * w, d = 0.74 * w, color = c.dark }, { y = 3.62, w = 1.12 * w, d = 0.78 * w, color = c.dark }, { y = 4.2, w = 1.5 * w, d = 0.94 * w, color = c.main }, { y = 4.62, w = 1.56 * w, d = 0.92 * w, color = c.main }, { y = 4.92, w = 1.04 * w, d = 0.7 * w, color = c.dark },
	}, { segments = 16 })
	for _, side in ipairs({ -1, 1 }) do
		h:plate("Chest", { v2(side * 0.02, -0.6), v2(side * 0.46, -0.44), v2(side * 0.82, 0.08), v2(side * 0.76, 0.44), v2(side * 0.34, 0.46), v2(side * 0.02, 0.2) }, CFrame.new(0, 4.36, -0.5 * w) * CFrame.Angles(rad(6), 0, 0), { curve = 1.02, thick = 0.2 })
		h:plate("Chest", { v2(side * 0.04, -0.3), v2(side * 0.36, -0.22), v2(side * 0.46, 0.18), v2(side * 0.04, 0.22) }, CFrame.new(0, 3.64, -0.42 * w), { curve = 0.7, thick = 0.12, trim = 0.035, face = c.cloth, edge = T.pale(c.cloth, 0.3) })
		-- wings of the city crest
		for i = 0, 2 do
			h:plate("Chest", T.petal(0.5 - i * 0.1, 0.17), CFrame.new(side * -0.12, 4.42 - i * 0.1, -0.68 * w) * CFrame.Angles(0, rad(side * 14), 0) * CFrame.Angles(0, 0, rad(side * (62 + i * 24))), { thick = 0.07, trim = 0, face = c.trim, edge = T.pale(c.trim, 0.4) })
		end
	end
	h:gem("Chest", CFrame.new(0, 4.36, -0.7 * w), 0.25)
	h:plate("Chest", { v2(-0.7, -0.76), v2(0.7, -0.76), v2(0.84, 0.36), v2(0, 0.6), v2(-0.84, 0.36) }, CFrame.new(0, 4.2, 0.46 * w) * CFrame.Angles(0, math.pi, 0), { curve = 1, thick = 0.14 })
	h:loft("Chest", { { y = 4.8, w = 0.98, d = 0.86, r = 0.9, color = c.cloth }, { y = 5.02, w = 1.1, d = 1.0, r = 0.9, color = c.cloth }, { y = 5.12, w = 0.9, d = 0.84, r = 0.9, color = c.cloth } }, { segments = 14, top = false, bottom = false })
	-- belt, tassets and a long tabard
	h:loft("Chest", { { y = 3.02, w = 1.26 * w, d = 0.88 * w, color = c.leather }, { y = 3.26, w = 1.24 * w, d = 0.86 * w, color = c.leather }, { y = 3.3, w = 1.1 * w, d = 0.78 * w, color = c.leather } }, { segments = 16 })
	h:plate("Chest", T.star(8, 0.27, 0.19), CFrame.new(0, 3.16, -0.5 * w), { thick = 0.12, trim = 0.04, face = c.dark, edge = c.trim })
	for _, a in ipairs({ 40, 86, 140, 220, 274, 320 }) do
		h:plate("Chest", { v2(-0.3, 0.4), v2(0.3, 0.4), v2(0.36, -0.24), v2(0, -0.58), v2(-0.36, -0.24) }, T.around(a, 0.66 * w, 2.76, 0.5 * w, 15), { curve = 0.7, thick = 0.14, trim = 0.05 })
	end
	for _, z in ipairs({ -1, 1 }) do
		h:plate("Chest", { v2(-0.25, 0.6), v2(0.25, 0.6), v2(0.32, -0.8), v2(0, -1.12), v2(-0.32, -0.8) }, CFrame.new(0, 2.46, z * 0.5 * w) * CFrame.Angles(rad(z * -6), z > 0 and math.pi or 0, 0), { curve = 1, thick = 0.07, trim = 0.05, face = c.cloth, edge = c.clothDark })
	end
	h:plate("Chest", T.star(4, 0.2, 0.08), CFrame.new(0, 2.0, -0.6 * w) * CFrame.Angles(rad(6), 0, 0), { thick = 0.06, trim = 0, face = c.trim, edge = c.trim })
	-- half cape from the left shoulder
	local cape, before = h.solid.Cape, nil
	for r, v in ipairs({ 0, 0.1, 0.4, 0.72, 0.93, 0.97, 1 }) do
		local ids = {}
		for i = 0, 14 do
			local u = i / 7 - 1
			local fold = math.cos(u * 10)
			ids[i] = cape:point(v3(-0.3 + u * (0.62 + 0.34 * v), 5.0 - v * (3.1 - u * 0.36) - fold * 0.08 * v, 0.44 + 0.34 * math.min(v * 6, 1) + 0.4 * v - u * u * 0.22 + fold * 0.13 * v))
		end
		for i = 0, before and 13 or -1 do
			local deep = math.cos(((i + 0.5) / 7 - 1) * 10) < -0.1
			cape:quad(ids[i], ids[i + 1], before[i + 1], before[i], r == 6 and c.trim or deep and c.clothDark or c.cloth)
		end
		before = ids
	end
end

local function helmet(h)
	local c = h.c
	h:scalp()
	for _, bang in ipairs({ { -40, 22, -0.4, 0.62, 0.42 }, { -14, 28, 0.4, 0.62, 0.46 }, { 14, 26, 0.7, 0.62, 0.44 }, { 42, 20, 0.6, 0.6, 0.4 } }) do
		h:hair({ yaw = bang[1], rise = bang[2], dir = v3(bang[3], -0.4, -0.7), length = bang[4], width = bang[5], droop = 0.3, curl = bang[3] * 0.3, thick = 0.2, steps = 5 })
	end
	for i = 0, 4 do
		local yaw = 110 + i * 35
		h:hair({ yaw = yaw, rise = -8, dir = v3(math.sin(rad(yaw)) * 0.6, -0.8, 0.5), length = 0.66, width = 0.54, droop = -0.1, curl = (i % 2 - 0.5) * 0.3, steps = 4 })
	end
	h:loft("Skull", { -- open helmet
		{ y = 6.1, w = 1.66, d = 1.7, z = 0.14, r = 0.8, color = c.trim }, { y = 6.22, w = 1.68, d = 1.72, z = 0.13, r = 0.8, color = c.trim }, { y = 6.23, w = 1.6, d = 1.64, z = 0.13, r = 0.8, color = c.main }, { y = 6.5, w = 1.46, d = 1.52, z = 0.12, r = 0.9, color = c.main }, { y = 6.78, w = 0.96, d = 1.02, z = 0.12, r = 1, color = c.light }, { y = 6.9, w = 0.2, d = 0.24, z = 0.12, r = 1, color = c.light },
	}, { segments = 18, bottom = false })
	for i = -1, 1 do -- neck guard
		h:plate("Skull", { v2(-0.36, 0.3), v2(0.36, 0.3), v2(0.34, -0.3), v2(0, -0.46), v2(-0.34, -0.3) }, T.around(180 + i * 44, 0.78, 5.98, 0.9, 14), { both = true, curve = 0.9, thick = 0.12, trim = 0.045 })
	end
	h:plate("Skull", { v2(0, -0.34), v2(0.2, -0.04), v2(0.6, 0.02), v2(0.4, 0.24), v2(0.14, 0.26), v2(0, 0.62), v2(-0.14, 0.26), v2(-0.4, 0.24), v2(-0.6, 0.02), v2(-0.2, -0.04) }, CFrame.new(0, 6.24, -0.76) * CFrame.Angles(rad(12), 0, 0), { curve = 0.95, thick = 0.14, trim = 0.045, face = c.cloth, edge = T.pale(c.cloth, 0.3) })
	h:gem("Skull", CFrame.new(0, 6.32, -0.86) * CFrame.Angles(rad(12), 0, 0), 0.16)
	T.mirror(h, "Skull", function()
		-- cheek guards and three swept feathers
		h:plate("Skull", { v2(-0.26, 0.42), v2(0.26, 0.42), v2(0.24, -0.1), v2(-0.06, -0.52), v2(-0.24, -0.1) }, CFrame.new(0.8, 5.78, 0.04) * CFrame.Angles(0, rad(-82), 0), { both = true, curve = 1, thick = 0.12, trim = 0.045 })
		for i = 0, 2 do
			h:plate("Skull", T.petal(1.5 - i * 0.34, 0.44, 0.5), CFrame.new(0.88, 6.28 - i * 0.12, 0.08 + i * 0.02) * CFrame.Angles(0, rad(-62), 0) * CFrame.Angles(0, 0, rad(-24 - i * 25)), { both = true, thick = 0.1, trim = 0.045, face = i == 1 and T.pale(c.cloth, 0.12) or c.main, edge = c.light })
		end
		h:plate("Skull", T.round(8, 0.19), CFrame.new(0.92, 6.2, 0.06) * CFrame.Angles(0, rad(-80), 0), { thick = 0.16, trim = 0.05, face = c.dark, edge = c.trim })
		-- grey moustache and beard cut square
		h:lock("Skull", { path = { v3(-0.02, 5.38, -0.63), v3(0.26, 5.42, -0.82), v3(0.5, 5.22, -0.7) }, width = 0.17, thick = 0.14, normal = v3(0, 0.3, -1), steps = 5, taper = 1.8, start = 0.7, root = c.hair, tip = c.hairTip, shade = c.hairShade })
		for i, yaw in ipairs({ 8, 30, 54 }) do
			local from = T.onHead(yaw, 5.18 + i * 0.05, -0.02)
			h:lock("Skull", { path = { from, from + v3(0.02, -0.1, -0.16), from + v3(-0.02, -0.44 + i * 0.07, -0.12) }, width = 0.3, thick = 0.2, normal = v3(from.X, 0, from.Z), steps = 4, taper = 2, start = 0.8, root = c.hair, tip = c.hairTip, shade = c.hairShade })
		end
	end)
	-- crest from brow to nape
	for i = 0, 5 do
		local a = rad(-34 + i * 30)
		local from = v3(0, 6.2 + math.cos(a) * 0.6, 0.12 + math.sin(a) * 0.76)
		h:lock("Skull", { path = { from, from + v3(0, 0.5 * math.cos(a) + 0.12, 0.3 + math.sin(a) * 0.24), from + v3(0, 0.42 * math.cos(a) - 0.1, 1.0 + math.sin(a) * 0.1) }, width = 0.3, thick = 0.34, normal = v3(1, 0, 0), steps = 5, taper = 1.8, start = 0.7, root = c.cloth, tip = T.pale(c.cloth, 0.3), shade = c.clothDark })
	end
end

return function(h)
	local c = h.c
	T.body(h, { arm = c.under, hand = c.leather, leg = c.under, torso = c.under })
	T.both(h, function(arm, leg)
		limbs(h, arm, leg)
	end)
	cuirass(h)
	h:face({ brow = 10, mouth = "firm" })
	helmet(h)
end
