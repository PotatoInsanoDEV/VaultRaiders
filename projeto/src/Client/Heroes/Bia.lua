-- Bia, keeper of the arsenal: coral twin tails, a bow like rabbit ears, teal vest over
-- cream puff sleeves and a backpack full of blades taller than her head.

local T = require(script.Parent:WaitForChild("Tailor"))

local v3, v2, rad = Vector3.new, Vector2.new, math.rad
local rgb = Color3.fromRGB

local STEEL, STEEL_DARK = rgb(206, 214, 232), rgb(120, 128, 158)
local PAPER = rgb(244, 226, 190)

local function limbs(h, arm, leg)
	local c, w = h.c, h.w
	local x, ax = 0.43 * w, 1.08 * w
	T.boot(h, leg, x, 1.35, { color = c.leather })
	h:plate(leg, { v2(-0.24, -0.36), v2(0, -0.5), v2(0.24, -0.36), v2(0.34, 0.3), v2(0, 0.46), v2(-0.34, 0.3) }, CFrame.new(x, 1.02, -0.43), { curve = 0.42, thick = 0.12, face = c.leather, edge = T.pale(c.leather, 0.2) })
	local stripes = {}
	for i = 0, 5 do -- striped stockings
		local y, color = 1.44 + i * 0.2, i % 2 == 0 and c.main or c.cloth
		table.insert(stripes, { y = y, w = 0.68 * w + i * 0.012, d = 0.74 * w + i * 0.012, x = x, color = color })
		table.insert(stripes, { y = y + 0.19, w = 0.68 * w + i * 0.012, d = 0.74 * w + i * 0.012, x = x, color = color })
	end
	h:loft(leg, stripes, { segments = 14, top = false, bottom = false })

	-- puff sleeve between two gold bands, then a glove with a wide cuff
	h:loft(arm, {
		{ y = 3.68, w = 0.62, d = 0.66, x = ax, color = c.trim }, { y = 3.78, w = 0.66, d = 0.7, x = ax, color = c.trim }, { y = 3.79, w = 0.56, d = 0.6, x = ax, color = c.clothDark }, { y = 3.92, w = 0.96, d = 1.0, x = ax * 1.03, r = 0.8, color = c.clothDark },
		{ y = 4.2, w = 1.18, d = 1.2, x = ax * 1.05, r = 0.8, color = c.cloth }, { y = 4.58, w = 1.1, d = 1.14, x = ax * 1.02, r = 0.8, color = c.cloth }, { y = 4.86, w = 0.74, d = 0.8, x = ax * 0.95, r = 0.8, color = c.cloth }, { y = 4.96, w = 0.3, d = 0.36, x = ax * 0.86, color = c.cloth },
	}, { segments = 18, wave = function(a, v)
		return math.cos(a * 6) * 0.045 * math.sin(math.clamp(v * 1.2, 0, 1) * math.pi)
	end })
	h:loft(arm, {
		{ y = 2.74, w = 0.46, d = 0.52, x = ax * 1.04, color = c.leather }, { y = 3.1, w = 0.56, d = 0.6, x = ax * 1.03, color = c.leather }, { y = 3.24, w = 0.76, d = 0.8, x = ax * 1.03, color = c.leather }, { y = 3.27, w = 0.8, d = 0.84, x = ax * 1.03, color = c.trim }, { y = 3.36, w = 0.8, d = 0.84, x = ax * 1.03, color = c.trim }, { y = 3.33, w = 0.56, d = 0.6, x = ax * 1.03, color = c.dark },
	}, { segments = 16, top = false })
end

local function dress(h)
	local c, w = h.c, h.w
	-- petticoat below, pleated skirt with a gold hem above
	T.drape(h.solid.Chest, {
		{ 2.3, 1.8, 1.5, c.clothDark, 0.05 }, { 1.72, 2.3, 2.02, c.cloth, 0.12, 0.16 },
	}, { folds = 10, lining = c.clothDark, lined = 1, shade = c.clothDark, seam = 180 })
	T.drape(h.solid.Chest, {
		{ 3.12, 1.16, 0.8, c.main }, { 2.7, 1.8, 1.46, c.main, 0.07 }, { 2.19, 2.34, 2.06, c.main, 0.15, 0.12 }, { 2.18, 2.42, 2.14, c.trim, 0.15, 0.12 }, { 2.06, 2.46, 2.18, c.trim, 0.15, 0.12 },
	}, { folds = 10, lining = c.dark, shade = c.dark })
	-- vest: two boned halves over a laced cream front
	h:plate("Chest", { v2(-0.3, -0.62), v2(0.3, -0.62), v2(0.36, 0.42), v2(-0.36, 0.42) }, CFrame.new(0, 4.06, -0.41 * w) * CFrame.Angles(rad(5), 0, 0), { curve = 0.8, thick = 0.12, trim = 0, face = c.cloth, edge = c.cloth })
	for _, side in ipairs({ -1, 1 }) do
		h:plate("Chest", { v2(side * 0.12, -0.84), v2(side * 0.56, -0.72), v2(side * 0.5, -0.34), v2(side * 0.78, 0.2), v2(side * 0.62, 0.62), v2(side * 0.42, 0.66), v2(side * 0.32, 0.16), v2(side * 0.12, -0.24) }, CFrame.new(0, 4.1, -0.47 * w) * CFrame.Angles(rad(5), 0, 0), { curve = 0.86, thick = 0.16 })
	end
	for i = 0, 2 do
		h:plate("Chest", { v2(-0.17, -0.035), v2(0.17, -0.035), v2(0.17, 0.035), v2(-0.17, 0.035) }, CFrame.new(0, 3.5 + i * 0.2, -0.53 * w + i * -0.02), { thick = 0.06, trim = 0, face = c.trim, edge = c.trim })
	end
	h:plate("Chest", { v2(-0.6, -0.7), v2(0.6, -0.7), v2(0.76, 0.3), v2(0, 0.6), v2(-0.76, 0.3) }, CFrame.new(0, 4.12, 0.42 * w) * CFrame.Angles(0, math.pi, 0), { curve = 0.9, thick = 0.12 })
	-- wide collar and a bow with a coin
	for _, side in ipairs({ -1, 1 }) do
		h:plate("Chest", { v2(side * 0.02, 0.1), v2(side * 0.5, 0.26), v2(side * 0.74, 0.02), v2(side * 0.52, -0.3), v2(side * 0.3, -0.12) }, CFrame.new(0, 4.86, -0.4) * CFrame.Angles(rad(28), 0, 0), { curve = 0.56, thick = 0.08, trim = 0.035, face = c.cloth, edge = c.clothDark })
		h:plate("Chest", { v2(0, 0.06), v2(side * 0.26, 0.2), v2(side * 0.46, 0.17), v2(side * 0.42, -0.14), v2(side * 0.24, -0.12), v2(0, -0.06) }, CFrame.new(0, 4.6, -0.68), { curve = 1.4, thick = 0.14, trim = 0, face = rgb(236, 74, 82), edge = rgb(170, 34, 60) })
		h:plate("Chest", { v2(side * 0.02, 0), v2(side * 0.16, 0), v2(side * 0.3, -0.42), v2(side * 0.18, -0.36), v2(side * 0.08, -0.46) }, CFrame.new(0, 4.56, -0.64) * CFrame.Angles(rad(4), 0, 0), { thick = 0.08, trim = 0, face = rgb(206, 48, 66), edge = rgb(150, 28, 54) })
	end
	h:plate("Chest", T.round(12, 0.15), CFrame.new(0, 4.6, -0.78), { thick = 0.1, trim = 0.035, face = T.dark(c.trim, 0.12), edge = c.trim, line = T.pale(c.trim, 0.5) })
end

-- Leather apron with a stitched pocket, tools and a coin crest; belt with keys.
local function apron(h)
	local c, w = h.c, h.w
	h:loft("Chest", {
		{ y = 3.02, w = 1.2 * w, d = 0.84 * w, color = c.leather }, { y = 3.06, w = 1.3 * w, d = 0.92 * w, color = c.leather }, { y = 3.25, w = 1.22 * w, d = 0.88 * w, color = c.leather }, { y = 3.29, w = 1.08 * w, d = 0.76 * w, color = c.leather },
	}, { segments = 20 })
	h:plate("Chest", { v2(-0.4, 0.62), v2(0.4, 0.62), v2(0.62, -0.36), v2(0.4, -0.66), v2(0, -0.76), v2(-0.4, -0.66), v2(-0.62, -0.36) }, CFrame.new(0, 2.58, -0.76) * CFrame.Angles(rad(22), 0, 0), { curve = 1.05, thick = 0.1, trim = 0.05, face = c.leather, edge = T.pale(c.leather, 0.2) })
	h:plate("Chest", T.round(16, 0.25), CFrame.new(0, 2.5, -0.88) * CFrame.Angles(rad(22), 0, 0), { thick = 0.12, trim = 0.05, face = T.dark(c.trim, 0.2), edge = c.trim, line = T.pale(c.trim, 0.5) })
	h:plate("Chest", T.star(4, 0.19, 0.08), CFrame.new(0, 2.5, -0.92) * CFrame.Angles(rad(22), 0, 0), { thick = 0.1, trim = 0, face = T.pale(c.trim, 0.6), edge = c.trim })
	h:plate("Chest", { v2(-0.16, -0.13), v2(0.16, -0.13), v2(0.2, 0.13), v2(-0.2, 0.13) }, CFrame.new(0, 3.16, -0.47 * w), { thick = 0.12, trim = 0.05, face = c.dark, edge = c.trim })
	-- pouch on one hip, a ring of keys on the other
	h:plate("Chest", { v2(-0.26, -0.3), v2(0.26, -0.3), v2(0.3, 0.2), v2(-0.3, 0.2) }, T.around(74, 0.86, 2.82, 0.6, 14), { thick = 0.34, trim = 0.04, face = c.leather, edge = T.dark(c.leather, 0.3) })
	h:plate("Chest", { v2(-0.32, 0.18), v2(0.32, 0.18), v2(0.28, -0.06), v2(0, -0.2), v2(-0.28, -0.06) }, T.around(74, 0.9, 2.92, 0.64, 14), { thick = 0.36, trim = 0.04, face = T.pale(c.leather, 0.12), edge = c.leather })
	local ring = T.around(-66, 0.84, 2.84, 0.62, 14)
	T.hoop(h.solid.Chest, ring, 0.17, 0.03, c.trim, 14)
	for i = -1, 1 do
		h:plate("Chest", { v2(-0.03, 0), v2(0.03, 0), v2(0.03, -0.3), v2(0.12, -0.3), v2(0.12, -0.42), v2(-0.03, -0.42) }, ring * CFrame.Angles(0, 0, rad(i * 26)) * CFrame.new(0, -0.15, -0.03), { thick = 0.05, trim = 0, bevel = 0.01, face = i == 0 and STEEL or c.trim, edge = STEEL_DARK })
	end
end

-- Sword standing in the backpack, blade down; `at` = middle of its guard.
local function hilt(h, at, metal, wrap, stone)
	T.place(h, "Chest", at, function()
		local solid = { trim = 0, both = true, face = metal, edge = T.dark(metal, 0.3), thick = 0.24 }
		h:plate("Chest", { v2(-0.24, 0), v2(0.24, 0), v2(0.22, -1.7), v2(-0.22, -1.7) }, CFrame.identity, { both = true, thick = 0.1, trim = 0, face = STEEL, edge = STEEL_DARK })
		T.rod(h.solid.Chest, { v3(0, 0, 0), v3(0, 0.9, 0) }, { { 0, 0.11, wrap }, { 0.3, 0.09, wrap }, { 0.34, 0.12, T.pale(wrap, 0.2) }, { 0.6, 0.09, wrap }, { 0.64, 0.12, T.pale(wrap, 0.2) }, { 1, 0.09, wrap } }, 8)
		h:plate("Chest", { v2(0, 0.2), v2(0.26, 0.1), v2(0.74, 0.32), v2(0.62, -0.02), v2(0.2, -0.18), v2(-0.2, -0.18), v2(-0.62, -0.02), v2(-0.74, 0.32), v2(-0.26, 0.1) }, CFrame.identity, solid)
		h:plate("Chest", T.star(4, 0.28, 0.18), CFrame.new(0, 1.02, 0), solid)
		h.glow.Chest:at(CFrame.new(0, 0.02, 0), function(shape)
			shape:plate(T.star(4, 0.15, 0.09), { thick = 0.32, bevel = 0.03, face = stone, edge = stone })
		end)
	end)
end

local function backpack(h)
	local c = h.c
	T.place(h, "Chest", CFrame.new(0, 3.42, 0.98) * CFrame.Angles(rad(-5), 0, 0), function()
		h:loft("Chest", { -- soft sack, a little wider than her back
			{ y = -0.62, w = 1.1, d = 0.66, r = 0.4, color = T.dark(c.leather, 0.3) }, { y = -0.5, w = 1.5, d = 0.92, r = 0.4, color = c.leather }, { y = 0.3, w = 1.7, d = 1.04, r = 0.45, color = c.leather }, { y = 1.14, w = 1.56, d = 0.94, r = 0.4, color = c.leather },
			{ y = 1.16, w = 1.68, d = 1.06, r = 0.4, color = c.trim }, { y = 1.3, w = 1.68, d = 1.06, r = 0.4, color = c.trim }, { y = 1.28, w = 1.46, d = 0.84, r = 0.4, color = c.dark },
		}, { segments = 20 })
		h:plate("Chest", { v2(-0.5, -0.36), v2(0.5, -0.36), v2(0.56, 0.3), v2(-0.56, 0.3) }, CFrame.new(0, 0.02, 0.54) * CFrame.Angles(0, math.pi, 0), { thick = 0.3, trim = 0.05, face = T.pale(c.leather, 0.1), edge = c.leather })
		h:plate("Chest", T.star(4, 0.26, 0.11), CFrame.new(0, 0, 0.74) * CFrame.Angles(0, math.pi, 0), { thick = 0.08, trim = 0, face = c.trim, edge = T.dark(c.trim, 0.3) })
		T.mirror(h, "Chest", function(side)
			h:loft("Chest", { { y = -0.4, w = 0.3, d = 0.6, x = 0.92, color = T.dark(c.leather, 0.2) }, { y = 0.3, w = 0.36, d = 0.66, x = 0.94, color = T.dark(c.leather, 0.1) }, { y = 0.32, w = 0.42, d = 0.72, x = 0.94, color = c.main }, { y = 0.52, w = 0.38, d = 0.66, x = 0.92, color = c.main }, { y = 0.6, w = 0.2, d = 0.4, x = 0.9, color = c.main } }, { segments = 12 })
			if side > 0 then -- rolled maps
				for i, spot in ipairs({ v3(-0.1, 1.95, 0.16), v3(0.3, 1.8, 0.26) }) do
					local foot, tip = v3(spot.X * 0.7, 0.9, 0.1), spot + v3(spot.X * 0.3, i * -0.1, 0)
					T.rod(h.solid.Chest, { foot, tip }, { { 0, 0.15, PAPER }, { 1, 0.15, PAPER }, { 1, 0.17, T.pale(PAPER, 0.4) }, { 0.99, 0.09, rgb(176, 132, 96) }, { 0.97, 0.01, rgb(120, 82, 66) } }, 10)
					T.rod(h.solid.Chest, { foot, tip }, { { 0.6, 0.15, c.trim }, { 0.6, 0.18, i == 1 and rgb(236, 74, 82) or c.main }, { 0.74, 0.18, i == 1 and rgb(236, 74, 82) or c.main }, { 0.74, 0.15, c.trim } }, 10)
				end
			end
		end)
		hilt(h, CFrame.new(-1.46, 2.52, 0.1) * CFrame.Angles(0, 0, rad(38)), c.trim, rgb(150, 40, 58), rgb(255, 96, 70))
		hilt(h, CFrame.new(1.2, 2.34, 0.3) * CFrame.Angles(rad(8), 0, rad(-30)), STEEL, c.dark, rgb(90, 220, 255))
	end)
	T.mirror(h, "Chest", function() -- straps over the shoulders
		h:plate("Chest", { v2(-0.1, -0.62), v2(0.1, -0.62), v2(0.1, 0.62), v2(-0.1, 0.62) }, CFrame.new(0.52, 4.38, -0.42) * CFrame.Angles(rad(12), 0, 0), { curve = 1, thick = 0.12, trim = 0.03, face = c.leather, edge = T.dark(c.leather, 0.3) })
	end)
end

local function hair(h)
	local c = h.c
	h:scalp()
	for i = 0, 5 do -- short back
		h:hair({ yaw = 105 + i * 30, rise = 10, dir = v3(math.sin(rad(105 + i * 30)) * 0.5, -1, 0.45), length = 0.98, width = 0.62, droop = 0.05, curl = (i % 2 - 0.5) * 0.3, steps = 5 })
	end
	for i = 0, 6 do -- smooth crown, parted in the middle
		local yaw = 60 + i * 40
		h:hair({ yaw = yaw, rise = 52, dir = v3(math.sin(rad(yaw)), -0.35, -math.cos(rad(yaw))), length = 0.98, width = 0.74, droop = 0.42, curl = 0.05, steps = 5 })
	end
	for i = 0, 4 do
		local yaw = i * 72
		h:hair({ yaw = yaw, rise = 78, dir = v3(math.sin(rad(yaw)), 0.05, -math.cos(rad(yaw))), length = 0.86, width = 0.76, droop = 0.34, steps = 5 })
	end
	for _, bang in ipairs({ { -62, 26, -0.5, 0.9, 0.42 }, { -40, 40, -0.62, 0.92, 0.48 }, { -17, 46, -0.42, 0.84, 0.46 }, { 6, 48, 0.12, 0.72, 0.4 }, { 24, 44, 0.62, 0.86, 0.48 }, { 46, 36, 0.66, 0.9, 0.46 }, { 64, 26, 0.45, 0.84, 0.4 } }) do
		h:hair({ yaw = bang[1], rise = bang[2], dir = v3(bang[3], -0.5, -0.62), length = bang[4], width = bang[5], droop = 0.3, curl = bang[3] * 0.2, thick = 0.2, steps = 6 })
	end
	h:hair({ yaw = 8, rise = 78, dir = v3(0.35, 0.9, -0.45), length = 0.7, width = 0.24, droop = 0.7, curl = 0.3, steps = 6 }) -- the lock that never lies down
	T.mirror(h, "Skull", function()
		-- twin tails: three fat curls out of a gold ring
		local root = v3(0.82, 6.12, 0.2)
		T.hoop(h.solid.Skull, CFrame.new(root) * CFrame.Angles(0, rad(90), 0) * CFrame.Angles(rad(12), 0, 0), 0.24, 0.09, c.trim, 14)
		for _, curl in ipairs({
			{ { v3(0, 0, 0), v3(1.1, 0.7, 0.1), v3(1.35, -0.9, 0.1), v3(0.62, -1.55, -0.1), v3(1.42, -2.1, -0.25) }, 0.66 },
			{ { v3(0, 0, 0.06), v3(0.8, 0.55, 0.5), v3(1.2, -0.6, 0.6), v3(0.5, -1.2, 0.4), v3(0.95, -1.75, 0.66) }, 0.6 },
			{ { v3(0, 0, -0.06), v3(0.9, 0.35, -0.35), v3(0.86, -0.7, -0.36), v3(0.36, -1.0, -0.4), v3(0.72, -1.46, -0.5) }, 0.46 },
		}) do
			local path = {}
			for i, p in ipairs(curl[1]) do
				path[i] = root + p
			end
			h:lock("Skull", { path = path, width = curl[2], thick = curl[2] * 0.62, normal = v3(0.5, 0, -1), steps = 9, taper = 1.7, start = 0.55, root = c.hair, tip = c.hairTip, shade = c.hairShade })
		end
		h:hair({ yaw = 80, rise = 10, dir = v3(0.22, -1, -0.3), length = 1.02, width = 0.3, droop = 0, curl = 0.1, steps = 6 })
	end)
	-- bow standing up like rabbit ears, one of them bent
	T.place(h, "Skull", CFrame.new(0, 6.52, 0.2) * CFrame.Angles(rad(-14), 0, 0), function()
		for _, side in ipairs({ 1, -1 }) do
			local ear = CFrame.Angles(0, 0, rad(side * -30))
			local tall = side > 0 and { v3(0, 0, 0), v3(0.1, 0.7, -0.1), v3(0.2, 1.3, 0), v3(0.85, 1.5, 0.1) } or { v3(0, 0, 0), v3(-0.1, 0.7, -0.1), v3(-0.2, 1.4, 0), v3(-0.3, 1.9, 0.3) }
			for _, layer in ipairs({ { 0.86, c.trim, 0 }, { 0.68, c.main, -0.09 }, { 0.68, c.main, 0.09 } }) do
				local path = {}
				for i, p in ipairs(tall) do
					path[i] = ear * (p + v3(0, 0, layer[3]))
				end
				h:lock("Skull", { path = path, width = layer[1], thick = 0.2, normal = v3(0, 0, layer[3] > 0 and 1 or -1), steps = 6, taper = 2.2, start = 0.3, root = layer[2], tip = layer[2] == c.main and c.light or layer[2], shade = T.dark(layer[2], 0.35) })
			end
			h:lock("Skull", { path = { v3(0, 0, 0.1), v3(side * 0.5, 0.1, 0.4), v3(side * 0.62, -0.5, 0.5) }, width = 0.4, thick = 0.1, normal = v3(0, 0.4, 1), steps = 4, taper = 3, root = c.main, tip = c.main, shade = c.dark })
		end
		h:loft("Skull", { { y = -0.16, w = 0.3, d = 0.4, color = c.trim }, { y = 0.02, w = 0.46, d = 0.5, color = c.trim }, { y = 0.2, w = 0.3, d = 0.36, color = T.pale(c.trim) } }, { segments = 10 })
	end)
end

return function(h, Body)
	local c = h.c
	T.body(h, { arm = c.skin, hand = c.leather, leg = c.cloth, torso = c.cloth, slim = 0.94 })
	T.both(h, function(arm, leg)
		limbs(h, arm, leg)
	end)
	dress(h)
	apron(h)
	backpack(h)
	h:face({ brow = -5, mouth = "open" })
	hair(h, Body)
end
