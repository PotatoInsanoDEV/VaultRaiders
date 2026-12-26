-- Mestre Brasa, the blacksmith: a bald giant with bare arms, goggles on the forehead, a
-- scorched leather apron and a coal-black beard whose tips never stop burning.

local T = require(script.Parent:WaitForChild("Tailor"))

local v3, v2, rad = Vector3.new, Vector2.new, math.rad

local FLAME = { v2(0, -0.5), v2(0.3, -0.4), v2(0.42, -0.08), v2(0.28, 0.24), v2(0.2, 0.02), v2(0.08, 0.6), v2(-0.12, 0.26), v2(-0.24, 0.36), v2(-0.42, -0.06), v2(-0.3, -0.4) }

local function sized(outline, k)
	local list = {}
	for i, p in ipairs(outline) do
		list[i] = p * k
	end
	return list
end

-- Coal-black lock whose end burns.
local function ember(h, path, width, thick, normal, from)
	local c = h.c
	h:lock("Skull", { path = path, width = width, thick = thick, normal = normal, steps = 6, taper = 1.9, start = 0.62, root = c.hair, tip = c.hairTip, shade = c.hairShade })
	from = from or 0.58
	local tip = {}
	for i = 0, 3 do
		tip[i + 1] = T.along(path, from + (1 - from) * i / 3)
	end
	tip[4] += (tip[4] - tip[3]) * 0.5
	h:lock("Skull", { path = tip, width = width * 0.72, thick = thick * 1.2, normal = normal, steps = 5, taper = 1.2, start = 0.1, root = c.glow, tip = c.glowLight, shade = c.glow, neon = true })
end

local function limbs(h, arm, leg, side)
	local c, w = h.c, h.w
	local x, ax = 0.43 * w, 1.08 * w
	-- baggy trousers tucked into iron-capped boots
	h:loft(leg, {
		{ y = 1.42, w = 0.7 * w, d = 0.78 * w, x = x, color = T.dark(c.cloth, 0.55) }, { y = 1.66, w = 0.94 * w, d = 0.98 * w, x = x, color = c.shirt }, { y = 2.3, w = 0.86 * w, d = 0.94 * w, x = x, color = c.shirt }, { y = 3.1, w = 0.8 * w, d = 0.92 * w, x = x * 0.95, color = c.shirt },
	}, { segments = 14, top = false, bottom = false })
	T.boot(h, leg, x, 1.4, { color = T.dark(c.leather, 0.15), line = c.main })
	h:plate(leg, { v2(-0.4, -0.24), v2(0, -0.38), v2(0.4, -0.24), v2(0.38, 0.16), v2(0, 0.3), v2(-0.38, 0.16) }, CFrame.new(x, 0.42, -0.76) * CFrame.Angles(rad(48), 0, 0), { thick = 0.18, trim = 0.05 })
	h:plate(leg, { v2(-0.26, -0.36), v2(0, -0.5), v2(0.26, -0.36), v2(0.4, 0.3), v2(0, 0.46), v2(-0.4, 0.3) }, CFrame.new(x, 1.08, -0.54), { curve = 0.55, thick = 0.16 })

	-- bracers with iron studs
	h:loft(arm, {
		{ y = 2.74, w = 0.62, d = 0.68, x = ax * 1.04, color = c.trim }, { y = 2.84, w = 0.64, d = 0.7, x = ax * 1.04, color = c.trim }, { y = 2.86, w = 0.6, d = 0.66, x = ax * 1.04, color = c.leather }, { y = 3.36, w = 0.88, d = 0.94, x = ax * 1.03, color = c.leather },
		{ y = 3.38, w = 0.98, d = 1.04, x = ax * 1.03, color = c.trim }, { y = 3.5, w = 0.98, d = 1.04, x = ax * 1.03, color = c.trim }, { y = 3.46, w = 0.7, d = 0.76, x = ax * 1.03, color = c.dark },
	}, { segments = 16, top = false })
	h:plate(arm, { v2(-0.24, -0.26), v2(0, -0.36), v2(0.24, -0.26), v2(0.32, 0.18), v2(0, 0.42), v2(-0.32, 0.18) }, CFrame.new(ax * 1.03 + 0.42, 3.1, 0) * CFrame.Angles(0, rad(-90), 0) * CFrame.Angles(rad(14), 0, 0), { curve = 0.5, thick = 0.16 })
	-- shoulders: round muscle under a rolled sleeve; iron on the left one only
	h:loft(arm, { { y = 4.36, w = 1, d = 1.06, x = ax, color = c.shirt }, { y = 4.44, w = 1.08, d = 1.14, x = ax, color = c.shirt }, { y = 4.74, w = 0.98, d = 1.04, x = ax * 0.95, r = 0.7, color = c.shirt }, { y = 5.0, w = 0.46, d = 0.6, x = ax * 0.84, r = 0.8, color = c.shirt } }, { segments = 14 })
	if side < 0 then
		for layer = 1, 0, -1 do
			local k = 1 - layer * 0.14
			h.solid[arm]:at(CFrame.new(ax * 1.02, 4.86 - layer * 0.32, 0) * CFrame.Angles(0, 0, rad(-22 + layer * 7)), function(shape)
				T.drape(shape, {
					{ 0.44 * k, 0.3 * k, 0.4 * k, c.light }, { 0.4 * k, 0.8 * k, 0.96 * k, c.light }, { 0.16 * k, 1.3 * k, 1.5 * k, c.main }, { -0.14 * k, 1.5 * k, 1.72 * k, c.main }, { -0.15 * k, 1.62 * k, 1.84 * k, c.trim }, { -0.26 * k, 1.62 * k, 1.84 * k, c.trim }, { -0.24 * k, 1.3 * k, 1.5 * k, c.dark },
				}, { folds = 4 })
			end)
		end
		for i = -1, 1 do -- rivets like horns
			h:lock(arm, { path = { v3(ax + 0.34, 5.08, i * 0.42), v3(ax + 0.6, 5.3, i * 0.5), v3(ax + 0.62, 5.62 - math.abs(i) * 0.12, i * 0.56) }, width = 0.3, thick = 0.3, normal = v3(0, 0, -1), steps = 4, root = c.main, tip = c.light, shade = c.dark })
		end
	else -- the mark of the forge burns on the right arm
		h:loft(arm, { { y = 3.98, w = 0.92, d = 0.98, x = ax * 0.99, color = c.glow }, { y = 4.04, w = 0.93, d = 0.99, x = ax * 0.99, color = c.glow } }, { segments = 14, neon = true, top = false, bottom = false })
		h.glow[arm]:at(CFrame.new(ax + 0.5, 4.24, 0) * CFrame.Angles(0, rad(90), 0), function(shape)
			shape:plate(sized(FLAME, 0.26), { thick = 0.05, bevel = 0.02, oneSided = true, face = c.glowLight, edge = c.glow })
		end)
	end
end

local function apron(h)
	local c, w = h.c, h.w
	local hide, edge = c.cloth, T.pale(c.cloth, 0.22)
	-- bib and its straps
	h:plate("Chest", { v2(-0.5, 0.62), v2(0.5, 0.62), v2(0.62, 0.3), v2(0.92, -0.1), v2(0.86, -0.72), v2(-0.86, -0.72), v2(-0.92, -0.1), v2(-0.62, 0.3) }, CFrame.new(0, 4.1, -0.52 * w) * CFrame.Angles(rad(5), 0, 0), { curve = 1.15, thick = 0.16, trim = 0.07, face = hide, edge = edge })
	T.mirror(h, "Chest", function()
		h:plate("Chest", { v2(-0.13, -0.4), v2(0.13, -0.4), v2(0.13, 0.42), v2(-0.13, 0.42) }, CFrame.new(0.52, 4.82, -0.42) * CFrame.Angles(rad(34), 0, 0), { curve = 0.8, thick = 0.12, trim = 0.03, face = c.leather, edge = edge })
		h:plate("Chest", T.round(8, 0.13, 0.13, 22.5), CFrame.new(0.52, 4.58, -0.7), { thick = 0.14, trim = 0.03, face = c.dark, edge = c.trim })
	end)
	h:plate("Chest", T.round(10, 0.38), CFrame.new(0, 3.84, -0.72), { thick = 0.14, trim = 0.05, face = c.dark, edge = c.main })
	h.glow.Chest:at(CFrame.new(0, 3.84, -0.8) * CFrame.Angles(0, math.pi, 0), function(shape)
		shape:plate(sized(FLAME, 0.5), { thick = 0.1, bevel = 0.04, oneSided = true, face = c.glow, edge = c.glow })
		shape:at(CFrame.new(0.01, -0.07, 0.05), function()
			shape:plate(sized(FLAME, 0.27), { thick = 0.08, bevel = 0.03, oneSided = true, face = c.glowLight, edge = c.glowLight })
		end)
	end)
	-- back: crossed straps over the shirt
	for _, side in ipairs({ -1, 1 }) do
		h:plate("Chest", { v2(-0.12, -0.9), v2(0.12, -0.9), v2(0.12, 0.86), v2(-0.12, 0.86) }, CFrame.new(0, 4.1, 0.55 * w) * CFrame.Angles(0, math.pi, rad(side * 32)), { curve = 1.3, thick = 0.1, trim = 0.03, face = c.leather, edge = edge })
	end
	-- skirt of the apron: three heavy panels, the front one scorched and still glowing
	for _, side in ipairs({ -1, 1 }) do
		h:plate("Chest", { v2(-0.42, 0.62), v2(0.42, 0.62), v2(0.5, -0.5), v2(0.1, -0.8), v2(-0.5, -0.6) }, T.around(side * 62, 0.86, 2.6, 0.66, 12), { curve = 1.1, thick = 0.12, trim = 0.06, face = T.dark(hide, 0.22), edge = edge })
	end
	h:plate("Chest", { v2(-0.66, 0.86), v2(0.66, 0.86), v2(0.8, -0.72), v2(0.5, -0.96), v2(0.32, -0.78), v2(0.06, -1.12), v2(-0.2, -0.84), v2(-0.52, -1.04), v2(-0.8, -0.74) }, CFrame.new(0, 2.34, -0.74) * CFrame.Angles(rad(9), 0, 0), { curve = 1.5, thick = 0.14, trim = 0.07, face = hide, edge = edge })
	for _, crack in ipairs({ { v2(0.06, -0.94), v2(0.16, -0.6), v2(0.02, -0.36), v2(0.12, -0.1) }, { v2(-0.48, -0.88), v2(-0.36, -0.62), v2(-0.46, -0.42) }, { v2(0.5, -0.82), v2(0.42, -0.52), v2(0.54, -0.28) } }) do
		h.glow.Chest:at(CFrame.new(0, 2.34, -0.86) * CFrame.Angles(rad(9), 0, 0) * CFrame.Angles(rad(-90), 0, 0), function(shape)
			local list = {}
			for i, p in ipairs(crack) do
				list[i] = v3(p.X, -0.02 - p.X * p.X * 0.34, p.Y)
			end
			shape:crack(list, 0.13, c.glow)
		end)
	end
	-- belt, buckle and tools
	h:loft("Chest", {
		{ y = 2.98, w = 1.3 * w, d = 1.02 * w, color = c.leather }, { y = 3.02, w = 1.38 * w, d = 1.08 * w, color = c.leather }, { y = 3.32, w = 1.32 * w, d = 1.02 * w, color = c.leather }, { y = 3.36, w = 1.1 * w, d = 0.8 * w, color = c.leather },
	}, { segments = 18 })
	h:plate("Chest", { v2(-0.3, -0.24), v2(0.3, -0.24), v2(0.36, 0), v2(0.3, 0.24), v2(-0.3, 0.24), v2(-0.36, 0) }, CFrame.new(0, 3.17, -0.6 * w), { thick = 0.18, trim = 0.07 })
	h:plate("Chest", { v2(-0.3, -0.36), v2(0.3, -0.36), v2(0.34, 0.26), v2(-0.34, 0.26) }, T.around(96, 0.96, 2.8, 0.7, 6), { thick = 0.4, trim = 0.05, face = c.leather, edge = T.dark(c.leather, 0.3) })
	T.place(h, "Chest", T.around(-92, 1.02, 2.9, 0.7, 4), function() -- tongs
		for _, side in ipairs({ -1, 1 }) do
			T.rod(h.solid.Chest, { v3(side * 0.05, 0.5, 0), v3(side * 0.26, 0, 0), v3(side * -0.16, -0.5, 0), v3(side * -0.2, -1.2, 0) }, { { 0, 0.05, c.light }, { 0.4, 0.06, c.light }, { 1, 0.055, c.main } }, 6)
		end
	end)
end

local function head(h, Body)
	local c = h.c
	-- dark hair left around the back, a knot on top that burns like the beard
	for i = 0, 6 do
		local yaw = 98 + i * 27
		h:hair({ yaw = yaw, rise = -6, dir = v3(math.sin(rad(yaw)) * 0.4, -1, 0.3), length = 0.72, width = 0.56, droop = 0, curl = (i % 2 - 0.5) * 0.24, steps = 4 })
		h:hair({ yaw = yaw, rise = 10, dir = v3(math.sin(rad(yaw)) * 0.8, -0.8, 0.5), length = 0.66, width = 0.58, droop = 0.2, curl = (i % 2 - 0.5) * -0.24, steps = 4 })
	end
	h:loft("Skull", { { y = 6.4, w = 0.42, d = 0.42, z = 0.34, r = 1, color = c.trim }, { y = 6.52, w = 0.46, d = 0.46, z = 0.36, r = 1, color = c.trim }, { y = 6.62, w = 0.3, d = 0.3, z = 0.38, r = 1, color = c.trim } }, { segments = 10 })
	for _, lock in ipairs({ { 0, 1.2, 0.5 }, { -0.42, 0.95, 0.42 }, { 0.42, 0.95, 0.42 }, { 0.05, 0.8, 0.44 } }) do
		local x, tall = lock[1], lock[2]
		local back = tall < 0.9 and 0.9 or 0.35
		ember(h, { v3(x * 0.2, 6.5, 0.36), v3(x * 0.9, 6.9, 0.3), v3(x * 1.2, 6.6 + tall * 0.7, 0.4 + back * 0.4), v3(x * 1.5, 6.5 + tall, 0.4 + back) }, lock[3], 0.26, v3(0, 0.2, -1), 0.5)
	end

	-- goggles pushed up on the forehead
	h:loft("Skull", { { y = 6.02, w = 1.44, d = 1.36, z = 0.02, r = 0.6, color = c.leather }, { y = 6.2, w = 1.36, d = 1.3, z = 0.03, r = 0.68, color = c.leather } }, { segments = 18, top = false, bottom = false })
	T.mirror(h, "Skull", function()
		local lens = CFrame.new(0.3, 6.16, -0.72) * CFrame.Angles(0, rad(-16), 0) * CFrame.Angles(rad(18), 0, 0)
		h:plate("Skull", T.round(10, 0.31), lens, { thick = 0.26, trim = 0.07, face = c.dark, edge = c.trim, line = T.pale(c.trim, 0.25) })
		h.glow.Skull:at(lens * CFrame.new(0, 0, -0.11) * CFrame.Angles(0, math.pi, 0), function(shape)
			shape:plate(T.round(10, 0.2), { thick = 0.06, bevel = 0.03, oneSided = true, face = c.glow, edge = c.glow })
			shape:at(CFrame.new(-0.05, 0.05, 0.04), function()
				shape:plate({ v2(-0.1, -0.02), v2(0.02, 0.1), v2(0.07, 0.07), v2(-0.05, -0.06) }, { thick = 0.03, bevel = 0.005, oneSided = true, face = c.glowLight })
			end)
		end)
		-- heavy brows and gold rings in the ears
		h:lock("Skull", { path = { T.onHead(9, 5.86, 0.02), T.onHead(26, 6.02, 0.1), T.onHead(52, 5.98, 0.1) }, width = 0.24, thick = 0.18, normal = v3(0.3, 0, -1), steps = 5, taper = 1.6, start = 0.8, root = c.hair, tip = c.hairTip, shade = c.hairShade })
		T.hoop(h.solid.Skull, CFrame.new(0.82, 5.46, 0.1) * CFrame.Angles(0, rad(70), 0), 0.11, 0.03, c.trim, 10)
	end)

	-- beard: three layers falling from cheek to cheek
	for i = 0, 6 do
		local k = (i - 3) / 3
		local yaw, long = k * 82, 1.42 - math.abs(k) * 0.6 - i % 2 * 0.16
		local from = T.onHead(yaw, 5.24 + math.abs(k) * 0.36, -0.06)
		local out = v3(from.X, 0, from.Z).Unit
		ember(h, { from, from + out * 0.42 - v3(0, 0.3, 0), from + out * 0.34 - v3(0, long * 0.62, 0), from + out * (0.2 + math.abs(k) * 0.3) + v3(k * 0.14, -long, 0) }, 0.6, 0.36, out + v3(0, 0.2, 0), 0.62)
	end
	for i = 0, 5 do
		local k = (i - 2.5) / 2.5
		local from = T.onHead(k * 62, 5.2 + math.abs(k) * 0.2, 0)
		local out = v3(from.X, 0, from.Z).Unit
		h:lock("Skull", { path = { from, from + out * 0.4 - v3(0, 0.12, 0), from + out * 0.36 + v3(k * 0.1, -0.78 + math.abs(k) * 0.2, 0) }, width = 0.5, thick = 0.3, normal = out, steps = 5, taper = 1.7, root = T.pale(c.hair, 0.1), tip = c.hair, shade = c.hairShade })
	end
	T.mirror(h, "Skull", function() -- moustache curling up
		h:lock("Skull", { path = { v3(-0.03, 5.36, -0.64), v3(0.34, 5.36, -0.98), v3(0.66, 5.0, -0.92), v3(1.04, 5.16, -0.62), v3(1.0, 5.56, -0.6) }, width = 0.34, thick = 0.26, normal = v3(0.2, 0.3, -1), steps = 8, taper = 1.8, start = 0.6, root = T.pale(c.hair, 0.22), tip = c.hairTip, shade = c.hairShade })
	end)
end

return function(h, Body)
	local c = h.c
	T.body(h, { arm = c.skin, hand = c.skin, leg = c.shirt, torso = c.shirt, bulk = 1.18, slim = 1.12 })
	T.both(h, function(arm, leg, side)
		limbs(h, arm, leg, side)
	end)
	apron(h)
	h:face({ brow = 12, mouth = "smile", bald = true })
	head(h, Body)
end
