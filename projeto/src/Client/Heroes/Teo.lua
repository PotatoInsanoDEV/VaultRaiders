-- Téo, the letter boy: aviator cap with little wings, a yellow scarf longer than he is and
-- a satchel overflowing with mail. Always late.

local T = require(script.Parent:WaitForChild("Tailor"))

local v3, v2, rad = Vector3.new, Vector2.new, math.rad
local PAPER, WAX = Color3.fromRGB(250, 240, 220), Color3.fromRGB(226, 62, 70)

-- Three feathers on a limb; `at` looks along its -Z, feathers point up and back.
local function wing(h, limb, at, size)
	local c = h.c
	for i = 0, 2 do
		h:plate(limb, T.petal((1 - i * 0.22) * size, 0.42 * size), at * CFrame.new(0, -i * 0.12 * size, i * -0.02) * CFrame.Angles(0, 0, rad(-28 - i * 26)), { both = true, thick = 0.08, trim = 0.03, face = c.cloth, edge = c.clothDark, line = c.trim })
	end
end

local function limbs(h, arm, leg)
	local c, w = h.c, h.w
	local x, ax = 0.43 * w, 1.08 * w
	T.boot(h, leg, x, 1.12, { color = c.leather })
	h:plate(leg, { v2(-0.24, -0.26), v2(0.24, -0.26), v2(0.3, 0.2), v2(0, 0.34), v2(-0.3, 0.2) }, CFrame.new(x, 0.86, -0.42), { curve = 0.4, thick = 0.12, face = T.pale(c.leather, 0.15), edge = c.leather })
	wing(h, leg, CFrame.new(x + 0.4, 0.94, 0.1) * CFrame.Angles(0, rad(-90), 0), 0.72)
	h:loft(leg, { { y = 1.2, w = 0.66 * w, d = 0.7 * w, x = x, color = c.cloth }, { y = 1.42, w = 0.68 * w, d = 0.72 * w, x = x, z = 0.02, color = c.cloth } }, { segments = 12, top = false, bottom = false })
	h:loft(leg, { -- rolled shorts
		{ y = 1.98, w = 0.7 * w, d = 0.76 * w, x = x, color = c.dark }, { y = 1.94, w = 1.02 * w, d = 1.08 * w, x = x, color = c.trim }, { y = 2.06, w = 1.02 * w, d = 1.08 * w, x = x, color = c.trim }, { y = 2.08, w = 0.94 * w, d = 1.0 * w, x = x, color = c.shirt }, { y = 3.1, w = 0.8 * w, d = 0.9 * w, x = x * 0.95, color = c.shirt },
	}, { segments = 14, top = false, bottom = false })
	-- short flight jacket: sleeve with a striped cuff, bare hands in open gloves
	h:loft(arm, {
		{ y = 2.76, w = 0.5, d = 0.56, x = ax * 1.04, color = c.leather }, { y = 2.98, w = 0.54, d = 0.6, x = ax * 1.04, color = c.leather }, { y = 3.0, w = 0.74, d = 0.78, x = ax * 1.03, color = c.trim }, { y = 3.12, w = 0.74, d = 0.78, x = ax * 1.03, color = c.trim }, { y = 3.13, w = 0.68, d = 0.72, x = ax * 1.03, color = c.cloth }, { y = 3.3, w = 0.7, d = 0.74, x = ax * 1.03, color = c.cloth },
		{ y = 3.31, w = 0.74, d = 0.78, x = ax * 1.03, color = c.main }, { y = 4.3, w = 0.78, d = 0.82, x = ax, color = c.main }, { y = 4.74, w = 0.74, d = 0.8, x = ax * 0.94, r = 0.7, color = c.main }, { y = 4.96, w = 0.34, d = 0.42, x = ax * 0.86, color = c.light },
	}, { segments = 14, top = false, bottom = false })
	h:plate(arm, { v2(-0.2, -0.26), v2(0, -0.36), v2(0.2, -0.26), v2(0.24, 0.24), v2(-0.24, 0.24) }, CFrame.new(ax + 0.38, 4.24, 0) * CFrame.Angles(0, rad(-90), 0), { curve = 0.5, thick = 0.1, trim = 0.045, face = c.cloth, edge = c.clothDark })
end

local function clothes(h)
	local c, w = h.c, h.w
	h:loft("Chest", { -- jacket over a white shirt
		{ y = 3.2, w = 1.3 * w, d = 0.92 * w, color = c.trim }, { y = 3.32, w = 1.3 * w, d = 0.92 * w, color = c.trim }, { y = 3.33, w = 1.24 * w, d = 0.86 * w, color = c.main }, { y = 4.15, w = 1.5 * w, d = 0.98 * w, color = c.main }, { y = 4.6, w = 1.6 * w, d = 0.96 * w, color = c.main }, { y = 4.92, w = 1.06 * w, d = 0.74 * w, color = c.light },
	}, { segments = 16 })
	h:plate("Chest", { v2(-0.16, -0.72), v2(0.16, -0.72), v2(0.34, 0.6), v2(-0.34, 0.6) }, CFrame.new(0, 4.06, -0.5 * w) * CFrame.Angles(rad(4), 0, 0), { curve = 0.9, thick = 0.08, trim = 0.05, face = c.cloth, edge = c.cloth })
	for _, side in ipairs({ -1, 1 }) do
		h:plate("Chest", { v2(side * 0.16, -0.74), v2(side * 0.56, -0.66), v2(side * 0.78, 0.1), v2(side * 0.7, 0.56), v2(side * 0.4, 0.62) }, CFrame.new(0, 4.06, -0.54 * w) * CFrame.Angles(rad(4), 0, 0), { curve = 0.9, thick = 0.14, trim = 0.055 })
		h:plate("Chest", { v2(side * 0.34, -0.42), v2(side * 0.56, -0.38), v2(side * 0.6, -0.16), v2(side * 0.36, -0.2) }, CFrame.new(0, 4.02, -0.62 * w) * CFrame.Angles(rad(4), 0, 0), { curve = 0.9, thick = 0.08, trim = 0.03, face = c.light, edge = c.light })
	end
	h:plate("Chest", { v2(-0.5, -0.6), v2(0.5, -0.6), v2(0.66, 0.3), v2(-0.66, 0.3) }, CFrame.new(0, 4.1, 0.5 * w) * CFrame.Angles(0, math.pi, 0), { curve = 1, thick = 0.12, trim = 0.055 })
	h:loft("Chest", { { y = 2.98, w = 1.2 * w, d = 0.86 * w, color = c.leather }, { y = 3.2, w = 1.22 * w, d = 0.88 * w, color = c.leather } }, { segments = 14 })
	h:plate("Chest", T.round(6, 0.17), CFrame.new(0, 3.1, -0.46 * w), { thick = 0.12, trim = 0.05, face = c.dark, edge = c.trim })
	-- satchel on the left hip, its strap across the chest
	h:plate("Chest", { v2(-0.09, -1.16), v2(0.09, -1.16), v2(0.09, 1.0), v2(-0.09, 1.0) }, CFrame.new(-0.04, 4.02, -0.55 * w) * CFrame.Angles(0, 0, rad(-38)) * CFrame.Angles(rad(4), 0, 0), { curve = 3, thick = 0.1, trim = 0.03, face = c.leather, edge = T.pale(c.leather, 0.2) })
	T.place(h, "Chest", T.around(-94, 1.12, 2.78, 0.6, 6), function()
		h:loft("Chest", { { y = -0.44, w = 0.98, d = 0.4, r = 0.3, color = T.dark(c.leather, 0.2) }, { y = 0.34, w = 1.1, d = 0.52, r = 0.3, color = c.leather }, { y = 0.36, w = 0.94, d = 0.4, r = 0.3, color = c.dark } }, { segments = 12 })
		h:plate("Chest", { v2(-0.56, 0.4), v2(0.56, 0.4), v2(0.54, -0.08), v2(0, -0.3), v2(-0.54, -0.08) }, CFrame.new(0, 0.02, -0.29), { thick = 0.1, trim = 0.05, face = T.pale(c.leather, 0.12), edge = c.leather })
		h:plate("Chest", { v2(-0.17, -0.12), v2(0.17, -0.12), v2(0.17, 0.12), v2(-0.17, 0.12) }, CFrame.new(0, 0, -0.38), { thick = 0.06, trim = 0.03, face = PAPER, edge = PAPER, line = WAX })
		for i, letter in ipairs({ { -0.3, 12 }, { 0.02, -8 }, { 0.32, 16 } }) do
			local at = CFrame.new(letter[1], 0.5, 0.02 + i % 2 * 0.12) * CFrame.Angles(0, 0, rad(letter[2]))
			h:plate("Chest", { v2(-0.24, -0.3), v2(0.24, -0.3), v2(0.24, 0.22), v2(-0.24, 0.22) }, at, { both = true, thick = 0.04, trim = 0, face = PAPER, edge = T.dark(PAPER, 0.15) })
			h:plate("Chest", T.round(6, 0.06), at * CFrame.new(0, 0.06, -0.03), { thick = 0.04, trim = 0, face = WAX, edge = WAX })
		end
	end)
	-- scarf: a fat wrap and two tails that fly
	h:loft("Chest", {
		{ y = 4.7, w = 1.06, d = 0.96, r = 0.9, color = c.hairTip }, { y = 4.84, w = 1.36, d = 1.24, z = -0.03, r = 0.9, color = c.glow }, { y = 5.0, w = 1.28, d = 1.16, z = -0.02, r = 0.9, color = T.dark(c.glow, 0.18) }, { y = 5.1, w = 1.24, d = 1.14, z = -0.02, r = 0.9, color = c.glow }, { y = 5.26, w = 1.04, d = 1.0, r = 0.9, color = c.glow }, { y = 5.2, w = 0.8, d = 0.8, r = 0.9, color = T.dark(c.glow, 0.4) },
	}, { segments = 16, top = false, bottom = false })
	for i, side in ipairs({ 1, -0.6 }) do
		local path = { v3(side * 0.3, 4.96, 0.46), v3(side * 0.7, 4.9, 1.2), v3(side * 0.4, 3.9 - i * 0.2, 1.3), v3(side * 1.0, 3.1 + i * 0.3, 2.1) }
		h:lock("Cape", { path = path, width = 0.72, thick = 0.09, normal = v3(0, 0.4, 1), steps = 9, taper = 4, start = 0.6, root = c.glow, tip = c.glow, shade = T.dark(c.glow, 0.3) })
	end
end

local function head(h)
	local c = h.c
	h:scalp()
	for i = 0, 7 do -- tufts escaping under the cap
		local yaw = 80 + i * 28.5
		h:hair({ yaw = yaw, rise = 0, dir = v3(math.sin(rad(yaw)), -0.7, -math.cos(rad(yaw)) + 0.2), length = 0.72 + i % 2 * 0.16, width = 0.5, droop = 0.05, curl = (i % 2 - 0.5) * 0.5, steps = 4 })
	end
	for _, bang in ipairs({ { -56, 26, -0.7, 0.78, 0.42 }, { -32, 36, -0.5, 0.84, 0.48 }, { -8, 40, 0.3, 0.8, 0.5 }, { 18, 38, 0.6, 0.86, 0.48 }, { 44, 30, 0.8, 0.8, 0.44 } }) do
		h:hair({ yaw = bang[1], rise = bang[2], dir = v3(bang[3], -0.3, -0.7), length = bang[4], width = bang[5], droop = 0.26, curl = bang[3] * 0.4, thick = 0.22, steps = 5 })
	end
	T.place(h, "Skull", CFrame.new(0, 6.14, 0.14) * CFrame.Angles(rad(12), 0, rad(-5)), function()
		h:loft("Skull", { -- cap in leather with a wool rim
			{ y = -0.1, w = 1.62, d = 1.66, r = 0.85, color = c.clothDark }, { y = 0, w = 1.82, d = 1.86, r = 0.85, color = c.cloth }, { y = 0.2, w = 1.78, d = 1.82, r = 0.85, color = c.cloth }, { y = 0.26, w = 1.6, d = 1.64, r = 0.85, color = c.clothDark }, { y = 0.27, w = 1.66, d = 1.68, r = 0.9, color = c.leather }, { y = 0.6, w = 1.42, d = 1.46, r = 0.95, color = c.leather }, { y = 0.86, w = 0.86, d = 0.9, r = 1, color = T.pale(c.leather, 0.12) }, { y = 0.94, w = 0.2, d = 0.2, r = 1, color = T.pale(c.leather, 0.12) },
		}, { segments = 18, bottom = false })
		h:lock("Skull", { path = { v3(0, 0.36, -0.86), v3(0, 1.1, -0.6), v3(0, 1.06, 0.4), v3(0, 0.3, 0.9) }, width = 0.14, thick = 0.1, normal = v3(0, 1, 0), steps = 6, taper = 6, root = c.trim, tip = c.trim })
		T.mirror(h, "Skull", function()
			wing(h, "Skull", CFrame.new(0.86, 0.3, 0.1) * CFrame.Angles(0, rad(-64), 0), 1.15)
			h:plate("Skull", T.round(8, 0.2), CFrame.new(0.88, 0.22, -0.02) * CFrame.Angles(0, rad(-84), 0), { thick = 0.16, trim = 0.05, face = c.main, edge = c.trim })
			-- goggles
			local lens = CFrame.new(0.32, 0.36, -0.86) * CFrame.Angles(0, rad(-18), 0) * CFrame.Angles(rad(16), 0, 0)
			h:plate("Skull", T.round(10, 0.29), lens, { thick = 0.22, trim = 0.06, face = c.main, edge = c.trim })
			h:plate("Skull", { v2(-0.12, 0), v2(0.02, 0.14), v2(0.09, 0.09), v2(-0.05, -0.06) }, lens * CFrame.new(0, 0, -0.06), { thick = 0.08, trim = 0, face = c.light, edge = c.light })
		end)
	end)
end

return function(h)
	local c = h.c
	T.body(h, { arm = c.main, hand = c.skin, leg = c.skin, torso = c.cloth })
	T.both(h, function(arm, leg)
		limbs(h, arm, leg)
	end)
	clothes(h)
	h:face({ brow = 2, mouth = "open" })
	head(h)
end
