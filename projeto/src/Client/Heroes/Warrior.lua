-- Guerreiro: black eclipse armour with burning trim, red scarf, white mane.

local v3, v2, rad = Vector3.new, Vector2.new, math.rad

return function(h, Body)
	local c, w = h.c, h.w
	h:suit()

	h:sides(function(side, arm, leg)
		local x, ax = 0.43 * side * w, 1.1 * side * w
		-- boots with stacked shin plates and a crescent knee
		h:boot(leg, x, 1.62)
		local front = CFrame.new(x, 1.02, -0.45)
		h:plate(leg, { v2(-0.26, -0.5), v2(0, -0.62), v2(0.26, -0.5), v2(0.36, 0.42), v2(0.14, 0.52), v2(0, 0.42), v2(-0.14, 0.52), v2(-0.36, 0.42) }, front, { curve = 0.42, thick = 0.16, neon = true })
		h:plate(leg, { v2(0, -0.42), v2(0.3, -0.05), v2(0.42, 0.42), v2(0.14, 0.24), v2(0, 0.5), v2(-0.14, 0.24), v2(-0.42, 0.42), v2(-0.3, -0.05) }, CFrame.new(x, 1.82, -0.42) * CFrame.Angles(rad(-8), 0, 0), { curve = 0.5, thick = 0.18 })
		h:gem(leg, CFrame.new(x, 1.84, -0.54), 0.15)
		h:plate(leg, { v2(-0.3, -0.18), v2(0, -0.3), v2(0.3, -0.18), v2(0.3, 0.1), v2(0, 0.2), v2(-0.3, 0.1) }, CFrame.new(x, 0.42, -0.74) * CFrame.Angles(rad(48), 0, 0), { thick = 0.14, trim = 0.04 })
		-- thigh guard
		h:plate(leg, { v2(-0.24, -0.42), v2(0.12, -0.52), v2(0.3, 0.3), v2(-0.22, 0.38) }, CFrame.new(x + side * 0.36 * w, 2.5, -0.06) * CFrame.Angles(0, rad(-side * 78), 0), { curve = 0.6, thick = 0.12 })

		-- gauntlet: flared, with a burning seam and a swept fin
		h:loft(arm, {
			{ y = 2.74, w = 0.52 * w, d = 0.58 * w, x = ax * 1.03, color = c.main }, { y = 2.86, w = 0.58 * w, d = 0.64 * w, x = ax * 1.03, color = c.trim }, { y = 2.9, w = 0.56 * w, d = 0.62 * w, x = ax * 1.03, color = c.main },
			{ y = 3.55, w = 0.74 * w, d = 0.8 * w, x = ax * 1.02, color = c.main }, { y = 3.62, w = 0.8 * w, d = 0.86 * w, x = ax * 1.02, color = c.trim }, { y = 3.7, w = 0.76 * w, d = 0.82 * w, x = ax * 1.02, color = c.trim },
			{ y = 3.64, w = 0.6 * w, d = 0.66 * w, x = ax * 1.02, color = c.dark },
		}, { top = false })
		h:plate(arm, { v2(-0.2, -0.42), v2(0.2, -0.42), v2(0.3, 0.3), v2(0, 0.62), v2(-0.3, 0.3) }, CFrame.new(ax * 1.02 + side * 0.36 * w, 3.26, 0) * CFrame.Angles(0, rad(-side * 90), 0) * CFrame.Angles(rad(12), 0, 0), { curve = 0.45, thick = 0.16, neon = true })
		h:lock(arm, { path = { v3(ax * 1.05 + side * 0.3, 3.5, 0.3), v3(ax * 1.1 + side * 0.5, 3.75, 0.5), v3(ax * 1.1 + side * 0.48, 4.15, 0.78) }, width = 0.3, thick = 0.12, root = c.main, tip = c.trim, shade = c.dark, normal = v3(side, 0, 0) })

		-- layered pauldrons, tilted outwards
		for layer = 0, 2 do
			local size = 1 - layer * 0.16
			local at = CFrame.new(side * (1.16 - layer * 0.015) * w, 4.78 - layer * 0.25, 0) * CFrame.Angles(0, 0, rad(-side * (24 - layer * 6)))
			h.solid[arm]:at(at, function(shape)
				shape:loft({
					{ y = -0.24 * size, w = 0.98 * size, d = 1.16 * size, r = 0.5, color = c.dark }, { y = -0.22 * size, w = 1.08 * size, d = 1.26 * size, r = 0.5, color = c.trim }, { y = -0.15 * size, w = 1.08 * size, d = 1.26 * size, r = 0.5, color = c.trim },
					{ y = -0.14 * size, w = 1.02 * size, d = 1.2 * size, r = 0.55, color = c.main }, { y = 0.08 * size, w = 0.96 * size, d = 1.1 * size, r = 0.6, color = c.main },
					{ y = 0.28 * size, w = 0.66 * size, d = 0.78 * size, r = 0.75, color = c.light }, { y = 0.36 * size, w = 0.2 * size, d = 0.26 * size, r = 1, color = c.light },
				}, { segments = 22 })
			end)
		end
		for i = 0, 1 do -- blades rising from the shoulder
			h:lock(arm, { path = { v3(side * (1.2 + i * 0.12) * w, 4.95 - i * 0.05, 0.05 + i * 0.3), v3(side * (1.6 + i * 0.1) * w, 5.2 - i * 0.1, 0.12 + i * 0.36), v3(side * (1.72 + i * 0.06) * w, 5.75 - i * 0.3, 0.2 + i * 0.5) }, width = 0.42 - i * 0.08, thick = 0.16, root = c.main, tip = c.glowLight, shade = c.dark, normal = v3(0, 0, -1), taper = 1.3 })
		end
	end)
	-- eclipse crest on the left shoulder
	h.glow.LArm:at(CFrame.new(-1.26 * w, 4.86, -0.52) * CFrame.Angles(rad(-20), rad(22), 0) * CFrame.Angles(rad(90), 0, rad(180)), function(shape)
		shape:crescent({ radius = 0.3, width = 0.2, from = -150, to = 150, bands = { { 0, c.glowLight }, { 0.4, c.glow } }, segments = 18 })
	end)

	-- cuirass: breastplate halves meeting over the core
	for _, side in ipairs({ -1, 1 }) do
		h:plate("Chest", { v2(0.02, -0.5), v2(side * 0.42, -0.36), v2(side * 0.72, 0.1), v2(side * 0.66, 0.42), v2(side * 0.3, 0.36), v2(side * 0.12, 0.2), v2(0.02, 0.16) }, CFrame.new(0, 4.36, -0.47 * w) * CFrame.Angles(rad(6), 0, 0), { curve = 0.95, thick = 0.2 })
		h:plate("Chest", { v2(side * 0.04, -0.32), v2(side * 0.34, -0.22), v2(side * 0.42, 0.14), v2(side * 0.04, 0.2) }, CFrame.new(0, 3.7, -0.4 * w), { curve = 0.7, thick = 0.12, face = c.dark, trim = 0.03 })
		h:plate("Chest", { v2(side * 0.06, -0.6), v2(side * 0.5, -0.3), v2(side * 0.74, 0.4), v2(side * 0.06, 0.5) }, CFrame.new(0, 4.28, 0.44 * w) * CFrame.Angles(0, rad(180), 0), { curve = 0.95, thick = 0.16 })
	end
	h:gem("Chest", CFrame.new(0, 4.28, -0.56 * w), 0.24)

	-- belt, eclipse buckle, armoured skirt and hanging cloth
	h:loft("Chest", {
		{ y = 3.02, w = 1.26 * w, d = 0.84 * w, color = c.leather }, { y = 3.06, w = 1.34 * w, d = 0.92 * w, color = c.leather }, { y = 3.24, w = 1.28 * w, d = 0.88 * w, color = c.leather }, { y = 3.28, w = 1.16 * w, d = 0.8 * w, color = c.leather },
	}, { segments = 22 })
	h.glow.Chest:at(CFrame.new(0, 3.16, -0.53 * w) * CFrame.Angles(rad(90), 0, 0), function(shape)
		shape:ring({ radius = 0.24, width = 0.08, bands = { { 0, c.glow }, { 0.5, c.glowLight } }, segments = 22 })
	end)
	h:plate("Chest", { v2(-0.2, 0), v2(-0.14, -0.14), v2(0, -0.2), v2(0.14, -0.14), v2(0.2, 0), v2(0.14, 0.14), v2(0, 0.2), v2(-0.14, 0.14) }, CFrame.new(0, 3.16, -0.47 * w), { thick = 0.1, trim = 0, face = c.dark, edge = c.dark })
	for i = 0, 5 do
		local a = rad(38 + i * 57)
		local out = v3(math.sin(a), 0, -math.cos(a))
		local at = CFrame.lookAt(v3(out.X * 0.6 * w, 2.72, out.Z * 0.44 * w), v3(out.X * 5, 3.9, out.Z * 5))
		h:plate("Chest", { v2(-0.24, 0.36), v2(0.24, 0.36), v2(0.3, -0.16), v2(0, -0.52), v2(-0.3, -0.16) }, at, { curve = 0.6, thick = 0.12, trim = 0.045 })
	end
	for _, z in ipairs({ -1, 1 }) do
		h:plate("Chest", { v2(-0.24, 0.6), v2(0.24, 0.6), v2(0.3, -0.7), v2(0.1, -0.55), v2(0, -0.95), v2(-0.12, -0.6), v2(-0.3, -0.75) }, CFrame.new(0, 2.5, z * 0.46 * w) * CFrame.Angles(rad(z * -6), z > 0 and math.pi or 0, 0), { curve = 1, thick = 0.07, trim = 0.04, face = c.cloth, edge = c.clothDark })
	end

	-- scarf: thick wrap and two torn tails flying behind
	h:loft("Chest", {
		{ y = 4.72, w = 1.0, d = 0.92, z = 0, r = 0.9, color = c.clothDark }, { y = 4.8, w = 1.26, d = 1.14, z = -0.02, r = 0.9, color = c.cloth }, { y = 4.95, w = 1.3, d = 1.2, z = -0.04, r = 0.9, color = c.cloth },
		{ y = 5.03, w = 1.12, d = 1.02, z = -0.02, r = 0.9, color = c.clothDark }, { y = 5.1, w = 1.18, d = 1.1, z = -0.02, r = 0.9, color = c.cloth }, { y = 5.24, w = 1.06, d = 1.02, z = 0, r = 0.9, color = c.cloth }, { y = 5.2, w = 0.8, d = 0.8, z = 0, r = 0.9, color = c.clothDark },
	}, { segments = 22, top = false, wave = function(angle)
		return math.sin(angle * 3 + 1) * 0.03
	end })
	for i, side in ipairs({ -1, 1, 0.2 }) do
		local long = 3.4 - i * 0.35
		h:lock("Cape", { path = { v3(side * 0.3, 4.95, 0.42), v3(side * 0.6, 4.7, 1), v3(side * 0.5, 4.95 - long * 0.5, 0.9), v3(side * 0.95, 4.9 - long, 1.5) }, width = 0.86, thick = 0.08, root = c.cloth, tip = c.cloth, shade = c.clothDark, normal = v3(0, 0.3, 1), steps = 12, taper = 2.4, start = 0.5 })
	end

	-- head
	h:face({ brow = 17, mouth = "smile" })
	h:scalp()
	local random = Random.new(11)
	for row = 0, 3 do -- swept-back mane in four layers
		local count = 11 - row * 2
		for i = 0, count - 1 do
			local yaw = 62 + (i + (row % 2) * 0.5) / (count - 0.5) * 236
			local rise = 2 + row * 22
			local _, out = Body.scalp(yaw, rise)
			local back = v3(0, 0, 0.55)
			h:hair({ yaw = yaw, rise = rise, dir = out + back + v3(0, 0.12 + row * 0.22, 0), length = 1.12 + random:NextNumber(-0.12, 0.3) + row * 0.08, width = 0.62, droop = 0.34 - row * 0.12, curl = random:NextNumber(-0.16, 0.16) })
		end
	end
	for _, spike in ipairs({ { -62, 48, -0.75, 1 }, { -36, 62, -0.42, 1.1 }, { -10, 66, -0.12, 1.25 }, { 16, 64, 0.25, 1.3 }, { 42, 58, 0.55, 1.1 }, { 66, 46, 0.8, 1 } }) do -- crown standing up
		h:hair({ yaw = spike[1], rise = spike[2], dir = v3(spike[3], 1, 0.12), length = spike[4], width = 0.66, droop = -0.05, curl = spike[3] * 0.3 })
	end
	for _, bang in ipairs({ { -58, 34, -0.42, 0.86, 0.46 }, { -34, 52, -0.4, 0.98, 0.5 }, { -10, 58, -0.12, 0.86, 0.46 }, { 10, 58, 0.3, 1.02, 0.5 }, { 34, 50, 0.4, 0.92, 0.48 }, { 58, 32, 0.4, 0.8, 0.44 } }) do
		h:hair({ yaw = bang[1], rise = bang[2], dir = v3(bang[3], -0.5, -0.62), length = bang[4], width = bang[5], droop = 0.3, curl = bang[3] * 0.25, thick = 0.18 })
	end
	h:sides(function(side) -- long side locks framing the face
		h:hair({ yaw = side * 78, rise = 14, dir = v3(side * 0.34, -1, -0.24), length = 1.15, width = 0.36, droop = 0, curl = 0.08 * side })
	end)
end
