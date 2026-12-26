
---------------------------------------------------------------- Colapso
-- Broken black column, 10 high, its foot at the origin, purple light in the cracks.
Art.draw("tankObelisk", function(shape, p)
	local ramp = { rgb(176, 84, 226), rgb(96, 30, 150), rgb(52, 10, 88), rgb(26, 4, 46) }
	hulk(shape, BOX, { { 0, 1.5, 1.5 }, { 0.9, 1.5, 1.5 }, { 1, 1.1, 1.1 }, { 4.2, 1, 1 }, { 4.4, 1.15, 1.15 }, { 4.8, 1.15, 1.15 }, { 5, 0.95, 0.95 }, { 7.8, 0.85, 0.85 }, { 9, 0.6, 0.7, 0.25 }, { 10, 0.12, 0.2, 0.5 } }, ramp, { { 0.34, p.light }, { 0.22, p.dark } }, function(row)
		return (row == 1 or row == 5) and p.main or nil
	end)
	for i, z in ipairs({ 1.12, -1.12 }) do
		seam(shape, { v3(-0.5 * i + 0.6, 1.2, z), v3(0.4, 2.4, z), v3(-0.35, 3.3, z), v3(0.3, 4.6, z * 1.1), v3(-0.3, 5.8, z), v3(0.25, 7, z * 0.95), v3(0, 8.4, z * 0.85) }, 0.2, p.dark, p.light, p.white)
	end
	Art.crystal(shape, v3(1.6, 0, 0.8), v3(0.5, 1, 0.2), 2.4, 0.42, p)
	Art.crystal(shape, v3(-1.6, 0, -0.6), v3(-0.5, 1, -0.2), 2, 0.4, p)
end)

-- Ring of torn teeth that point to the middle, radius 10.
Art.draw("tankPull", function(shape, p)
	local dice = Random.new(9)
	local teeth = {}
	for i = 1, 22 do
		teeth[i] = dice:NextNumber(4.4, 7)
	end
	for depth, layer in ipairs({ { 0.35, 1.08, p.dark }, { 0, 0.9, p.deep }, { -0.25, 0.72, p.main }, { -0.5, 0.46, p.light }, { -0.65, 0.22, p.white } }) do
		for i, tip in ipairs(teeth) do
			local angle, half = i / 22 * TAU, TAU / 44 * math.min(layer[2], 1)
			local function at(turn, radius)
				return shape:point(v3(sin(turn), 0, -cos(turn)) * radius + UP * depth * 0.05)
			end
			local lean = 0.32 -- the teeth are bent by the turning
			shape:tri(at(angle - half, 10 + layer[1]), at(angle + lean, tip - layer[1] * 1.6), at(angle + half, 10 + layer[1]), layer[3])
		end
	end
end, { flat = true })

-- Web of space that sags towards the middle, radius 10.
Art.draw("tankWeb", function(shape, p)
	local colors = { dark = p.dark, main = p.main, white = p.light }
	for i = 1, 14 do
		local points = {}
		for k = 0, 6 do
			local r = 10 - k * 1.45
			local angle = i / 14 * TAU + (k / 6) ^ 2 * 0.7
			points[k + 1] = v3(sin(angle), 0, -cos(angle)) * r
		end
		Art.inked(shape, colors, points, 0.2, false)
	end
	for _, r in ipairs({ 9.9, 8.1, 6.1, 4.2, 2.6 }) do
		Art.inked(shape, colors, Art.circle(r, 42), r > 9 and 0.46 or 0.2, true)
	end
end, { flat = true })

Skills.VoidReaper = {
	energy = { "ring", "impact", "cracks", "slabs", "rocks", "glint" },
	pieces = { "tankObelisk", "tankPull", "tankWeb", "hole", "wake" },
	play = function(cast)
		local skill, big = cast.skill, cast.big
		local count = cast.detail > 0 and 15 or 10
		local waves = skill.Ticks
		local lead = 0.26
		local crush = cast.last + 0.28 -- when the ball breaks
		local ground = Art.floorOf(cast, cast.start)
		local look = math.atan2(-cast.look.X, -cast.look.Z)
		local function heart(age) -- the ball over his head; it swallows and swells
			return feet(cast) + UP * (10.5 + 0.3 * sin(age * 5)) * (0.8 + 0.2 * big)
		end
		cast.at(cast.contact - lead, function()
			show(cast, table.create(count, "tankObelisk"), crush - cast.contact + lead + 0.05, function(pieces)
				local list = {}
				for i, piece in ipairs(pieces) do
					local wave = (i * 2) % waves -- which blow takes it
					list[i] = { piece = piece, angle = look + (i + 0.5) / count * TAU, falls = lead + wave * skill.Interval, size = random:NextNumber(0.85, 1.25), spin = random:NextNumber(-3, 3) }
				end
				return function(age)
					local core = heart(age)
					for i, rock in ipairs(list) do
						local up = overshoot((age - i % 3 * 0.03) / 0.2)
						local gone1 = (age - rock.falls + 0.13) / 0.36 -- breaks loose just before the blow
						local base = CFrame.new(ground) * CFrame.Angles(0, rock.angle, 0) * CFrame.new(0, 0, -skill.Radius * 0.92)
						local size = rock.size * big
						if gone1 <= 0 then
							local fear = clamp(age / rock.falls, 0, 1)
							local frame = base * CFrame.new(0, -11 * size * (1 - up), 0) * CFrame.Angles(rad(8 * fear + sin(age * 50 + i) * 1.5 * fear), 0, rad(rock.spin * 2))
							place(rock.piece, frame, size, veil(cast, base.Position + UP * 3, 2))
						else -- topples and is dragged into the ball, end over end
							local t = clamp(gone1, 0, 1)
							local at = (base.Position + UP * 4 * size):Lerp(core, t ^ 1.7)
							local thin = size * math.max(1 - t ^ 3, 0.02)
							local frame = CFrame.new(at) * CFrame.Angles(0, rock.angle + t * 1.2, 0) * CFrame.Angles(rad(8 + 200 * t), 0, rock.spin * t * 0.4) * CFrame.new(0, -4 * thin, 0)
							place(rock.piece, frame, v3(thin, size * (1 + 0.5 * sin(math.pi * t)) * math.max(1 - t ^ 4, 0.02), thin), t >= 1 and 1 or veil(cast, at, 3))
						end
					end
				end
			end)
			local kinds = { "tankWeb", "tankPull", "tankPull", "hole" }
			for _ = 1, math.max(3, Art.many(cast, 8)) do
				table.insert(kinds, "wake")
			end
			show(cast, kinds, crush - cast.contact + lead, function(pieces)
				local life = crush - cast.contact + lead
				return function(age)
					local open = overshoot(age / 0.25) * clamp((life - age) / 0.12, 0.01, 1)
					local core = heart(age)
					local wide = skill.Radius / 10 * open
					place(pieces[1], CFrame.new(ground + UP * 0.12) * CFrame.Angles(0, age * 1.6, 0), v3(wide, 1, wide))
					for i = 2, 3 do -- closes on him with every blow
						local run = ((age - lead) / skill.Interval + (i - 2) * 0.5) % 1
						local far = skill.Radius / 10 * (1.12 - 0.92 * run) * open
						place(pieces[i], CFrame.new(ground + UP * (0.3 + 0.2 * i)) * CFrame.Angles(0, age * 2 + i, 0), v3(far, 1, far), run > 0.85 and (run - 0.85) / 0.15 or 0)
					end
					local fed = clamp((age - lead) / (waves * skill.Interval), 0, 1)
					local swallow = (age - lead) % skill.Interval / skill.Interval
					local size = (1.1 + 1.5 * fed + 0.35 * (1 - swallow) * (age > lead and 1 or 0)) * open * big
					size *= age > life - 0.12 and 0.4 or 1
					place(pieces[4], CFrame.new(core), math.max(size, 0.02), veil(cast, core, size))
					for i = 5, #pieces do
						local run = (age * 1.9 + i * 0.618) % 1
						local angle = i * 2.4 + run * 1.8 + math.floor(age * 1.9 + i * 0.618) * 1.9
						local far = skill.Radius * 0.95 * (1 - run) ^ 1.3 + size
						local at = core + v3(sin(angle) * far, -9 * (1 - run) ^ 1.6, cos(angle) * far)
						local thick = 0.55 * sin(math.pi * run) * open + 0.01
						place(pieces[i], CFrame.lookAt(at, core), v3(thick, thick, 0.2 + 0.5 * sin(math.pi * run)), veil(cast, at, 0.5))
					end
				end
			end)
		end)
		cast.hits(function(n)
			local at = feet(cast)
			Art.shake(cast, at, 0.5 + n * 0.08, 60)
			Energy.ring(heart(0), cast.palette, { radius = 5 + n, time = 0.3 })
			Energy.slabs(at, cast.palette, { radius = skill.Radius * (1 - n * 0.13), count = Art.many(cast, 6), time = 0.6, size = 1.1 })
			if n == 1 then
				Energy.cracks(at, cast.palette, { radius = skill.Radius, time = 2.2, slabs = 0, rocks = Art.many(cast, 5) })
			end
			if n % 2 == 1 then
				Art.dread(cast, at, 13, 3)
			end
		end)
		cast.at(crush, function() -- and lets everything go at once
			local at = feet(cast)
			Art.thunder(cast, at, 1.6)
			Art.blow(cast, heart(0), 10)
			Energy.ring(heart(0), cast.palette, { radius = 14, time = 0.45 })
			Energy.ring(at + UP * 0.6, cast.palette, { radius = skill.Radius * 1.1, time = 0.5 })
			Art.dread(cast, at, 14, 6)
			-- three splinters stay around him while he is protected
			orbit(cast, { "tankObelisk", "tankObelisk", "tankObelisk" }, math.max(skill.Duration - crush, 0.4), 2, function(i, age)
				local near = overshoot(age / 0.25)
				return (7 - 3.2 * near) * big, 1.2 + 0.4 * sin(age * 3 + i * 2), math.max(near, 0.02) * 0.36 * big, i / 3 * TAU + age * 2.4, 10
			end)
		end)
	end,
}

---------------------------------------------------------------- Aurora Protetora
-- Sun disc standing in the XY plane: an open ring of radius 1 with rays out to 1.9.
Art.draw("tankHalo", function(shape, p)
	for i = 0, 23 do
		local turn = CFrame.Angles(0, 0, i / 24 * TAU)
		local long = i % 2 == 0 and 0.94 or 0.52
		local ray
		if i % 2 == 0 then -- blades
			ray = { v2(-0.115, 0.95), v2(0.115, 0.95), v2(0.1, 1.1), v2(0, 1 + long), v2(-0.1, 1.1) }
		else -- flames
			ray = { v2(-0.1, 0.95), v2(0.1, 0.95), v2(0.12, 1.12), v2(0.03, 1.28), v2(0.1, 1 + long), v2(-0.05, 1.32), v2(-0.03, 1.16) }
		end
		shape:at(turn, function(half)
			inkPlate(half, ray, 0.035, p.dark, { thick = 0.07, bevel = 0.03, edge = i % 2 == 0 and p.light or p.main, face = i % 2 == 0 and p.white or p.light })
		end)
	end
	for _, side in ipairs({ 1, -1 }) do
		for depth, ring in ipairs({ { 1.08, 0.7, p.dark }, { 1.04, 0.96, p.main }, { 1, 0.88, p.white }, { 0.88, 0.84, p.dark }, { 0.84, 0.77, p.light }, { 0.77, 0.73, p.main } }) do
			rings(shape, Vector3.zero, 48, { ring }, side * (0.05 + (depth > 1 and 0.012 or 0)))
		end
		for i = 0, 11 do -- pearls on the ring
			local angle = i / 12 * TAU
			rings(shape, v3(sin(angle), cos(angle), 0) * 0.94, 8, { { 0.075, 0.045, p.dark }, { 0.045, 0, p.main } }, side * 0.07)
		end
	end
end, { flat = true })

-- Petal of light, 10 high, opening to -Z.
Art.draw("tankPetal", function(shape, p)
	local function bend(at)
		return v3(at.X, at.Y - 0.012 * at.Y * at.Y, at.Z + 0.12 * at.X * at.X - 0.045 * at.Y * at.Y)
	end
	inkPlate(shape, Art.mirrored({ v2(0, 0), v2(0.9, 0.6), v2(1.7, 2.2), v2(1.95, 4), v2(1.6, 6), v2(0.95, 7.8), v2(0.4, 9), v2(0, 10) }), 0.18, p.dark, { thick = 0.3, bevel = 0.12, trim = 0.3, edge = p.white, border = p.light, face = p.main, map = bend })
	shape:plate(Art.mirrored({ v2(0, 0.8), v2(0.7, 1.8), v2(1, 3.6), v2(0.8, 5.4), v2(0.3, 7), v2(0, 8) }), { thick = 0.38, bevel = 0.1, edge = p.main, face = p.light, map = bend })
	shape:plate(Art.mirrored({ v2(0, 1.4), v2(0.26, 2.6), v2(0.24, 4.2), v2(0, 6.6) }), { thick = 0.48, bevel = 0.1, edge = p.white, face = p.white, map = bend })
	inkPlate(shape, disc(0.34, 4, v2(0, 8.6)), 0.08, p.dark, { thick = 0.5, bevel = 0.08, edge = p.white, face = p.rim, map = bend })
end)

-- Curtain of dawn: a folded band on an arc of radius 10, 80 degrees wide and 10 high.
Art.draw("tankCurtain", function(shape, p)
	local steps, dice = 44, Random.new(15)
	local top = Art.ragged(dice, steps)
	local bands = { { 0, p.white }, { 0.1, p.light }, { 0.26, p.main }, { 0.5, p.rim }, { 0.74, rgb(255, 92, 150) } }
	local function at(i, high)
		local t = i / steps
		local angle = rad(-40 + 80 * t)
		local fold = 0.75 * sin(t * 27) * (0.5 + high * 0.5)
		local edge = sin(math.pi * t) ^ 0.5
		local tall = 10 * high * (0.55 + 0.45 * top[i]) * (0.25 + 0.75 * edge)
		return v3(sin(angle) * (10 + fold), tall, -cos(angle) * (10 + fold))
	end
	for i = 0, steps - 1 do
		for b, band in ipairs(bands) do
			local low, high = band[1], bands[b + 1] and bands[b + 1][1] or 1
			shape:quad(shape:point(at(i, low)), shape:point(at(i + 1, low)), shape:point(at(i + 1, high)), shape:point(at(i, high)), band[2])
		end
	end
end, { flat = true })

Skills.SolarBrand = {
	energy = { "ring", "impact", "cracks", "slabs", "wisps", "glint" },
	pieces = { "tankHalo", "tankPetal", "tankCurtain", "wake", "rune" },
	play = function(cast)
		local skill, big = cast.skill, cast.big
		local life = skill.Duration - 0.04
		-- the sun rises in front of him, stands behind his figure, then hangs over his head
		show(cast, { "tankHalo", "tankHalo" }, life, function(pieces)
			return function(age)
				if gone(cast) then
					return false
				end
				local rise = overshoot((age - 0.04) / 0.28)
				local over = Art.easeOut((age - 1.15) / 0.55)
				local out = clamp((age - life + 0.3) / 0.3, 0, 1)
				local flash = math.max(0, 1 - math.abs(age - cast.contact) / 0.16)
				local stage = Art.stand(cast)
				local size = (5.4 * (1 - over) + 2.5 * over) * big * (1 + 0.16 * flash + 0.5 * out)
				local frame = stage * CFrame.new(0, -9 * (1 - rise) + 3.4 * (1 - over) + (8.2 + 0.25 * sin(age * 2)) * big * over, -5.5 * (1 - over)) * CFrame.Angles(rad(78 * over), 0, 0)
				local hidden = math.max(out, cast.own and age > 0.7 and 0.3 or 0)
				place(pieces[1], frame * CFrame.Angles(0, 0, age * 0.7), math.max(size, 0.02), hidden)
				place(pieces[2], frame * CFrame.new(0, 0, 0.5) * CFrame.Angles(0, 0, -age * 1.1), math.max(size * 0.56, 0.02), hidden)
			end
		end)
		cast.at(cast.contact - 0.08, function() -- a flower of light opens and stays around him
			orbit(cast, table.create(8, "tankPetal"), life - cast.contact + 0.08, 4, function(i, age)
				local open = overshoot(age / 0.24)
				local rest = Art.easeOut((age - 0.9) / 0.5)
				local size = (0.92 - 0.4 * rest) * big
				return (2 + 2.6 * open - 0.3 * rest) * big, 0.1 * sin(age * 2.4 + i), v3(size, size * math.max(open, 0.02), size), i / 8 * TAU + age * 0.35, -4 - 26 * open + 14 * rest + 3 * sin(age * 2 + i)
			end)
		end)
		cast.at(cast.contact, function()
			local ground = feet(cast)
			Art.thunder(cast, ground, 1.6)
			Art.rune(cast, CFrame.new(ground + UP * 0.14), skill.Radius * 0.62, 2.2, 0.8)
			Energy.cracks(ground, cast.palette, { radius = skill.Radius, time = 1.8, slabs = Art.many(cast, 8), rocks = 0 })
			Energy.ring(ground + UP * 0.6, cast.palette, { radius = skill.Radius * 1.05, time = 0.5 })
			task.delay(0.12, Energy.ring, ground + UP * 0.8, cast.palette, { radius = skill.Taunt, time = 0.6 })
			Energy.wisps(cast.root or ground, cast.palette, { radius = 2.6, height = 9, count = Art.many(cast, 6), time = 1.8, drop = cast.root and cast.drop or 0 })
			Art.dread(cast, ground, 14, 7)
			show(cast, table.create(5, "tankCurtain"), 1.35, function(pieces) -- the dawn itself burns the rest
				return function(age)
					local far = skill.Radius / 10 * (0.3 + 0.7 * easeOut(age / 0.32))
					local tall = 0.95 * big * overshoot(age / 0.3) * clamp((1.35 - age) / 0.5, 0.02, 1)
					for i, piece in ipairs(pieces) do
						local frame = CFrame.new(ground) * CFrame.Angles(0, i / 5 * TAU + 0.6 + age * (i % 2 == 0 and 0.5 or 0.25), 0)
						local middle = (frame * CFrame.new(0, 0, -10 * far)).Position
						place(piece, frame, v3(far, tall * (i % 2 == 0 and 1 or 0.8), far), math.max(0.36 + 0.64 * clamp((age - 0.85) / 0.5, 0, 1), veil(cast, middle, 8)))
					end
				end
			end)
			for i, at in ipairs(around(ground, 6, skill.Radius * 0.6, 0.05)) do
				task.delay(0.04 + i * 0.03, function()
					if not cast.stopped then
						Art.blow(cast, at + UP * 2, 4.5)
					end
				end)
			end
		end)
		cast.at(cast.contact + 0.45, drink, cast, cast.start, 14, 10, 0.4)
		cast.at(life - 0.1, function()
			Energy.ring(feet(cast) + UP, cast.palette, { radius = 10 * big, time = 0.4 })
		end)
	end,
}

---------------------------------------------------------------- Pisada do Dragão
-- Leg of a giant dragon, 10 high: the sole at the origin, the toes towards -Z.
Art.draw("tankLeg", function(shape, p)
	local scale = { rgb(255, 96, 60), p.main, rgb(166, 10, 26), rgb(86, 2, 24) }
	local belly = { p.white, p.light, rgb(236, 128, 32), rgb(170, 62, 24) }
	local bone = { p.dark, rgb(196, 120, 40), p.rim, p.white }
	local ink = { { 0.17, p.dark } }
	-- metatarsus, ankle, calf, thigh: every second row stands out like a row of scales
	local rows, guide = {}, { { 0.05, 1.05, 1.2, -0.1 }, { 0.5, 1.3, 1.5, -0.15 }, { 1.3, 1.12, 1.2, 0.15 }, { 2.4, 0.9, 0.95, 0.75 }, { 3.6, 1, 1.05, 1.05 }, { 5.4, 1.5, 1.6, 0.8 }, { 7.4, 2, 2.2, 0.2 }, { 10, 2.5, 2.9, -0.5 } }
	for step = 0, 21 do
		local y = 0.05 + step / 21 * 9.95
		local k = 1
		while k < #guide - 1 and guide[k + 1][1] < y do
			k += 1
		end
		local a, b = guide[k], guide[k + 1]
		local t = clamp((y - a[1]) / (b[1] - a[1]), 0, 1)
		local fat = step % 2 == 0 and 1.07 or 0.97
		rows[step + 1] = { y, (a[2] + (b[2] - a[2]) * t) * fat, (a[3] + (b[3] - a[3]) * t) * fat, 0, a[4] + (b[4] - a[4]) * t }
	end
	hulk(shape, ngon(12), rows, scale, ink, function(row, side, normal)
		if side >= 5 and side <= 6 and row > 2 then -- broad plates down the front
			return row % 2 == 0 and belly[2] or belly[3]
		end
		return row % 2 == 1 and tone({ p.light, scale[1], p.main, scale[3] }, normal) or nil
	end)
	for i, toe in ipairs({ { -1, -30 }, { 0, 0 }, { 1, 30 } }) do
		shape:at(CFrame.new(toe[1] * 0.75, 0, -0.7) * CFrame.Angles(0, rad(-toe[2]), 0), function(half)
			local long = i == 2 and 1.2 or 1
			Art.strand(half, Art.bezier({ v3(0, 0.75, 0.5), v3(0, 1.35, -0.9 * long), v3(0, 0.95, -1.9 * long), v3(0, 0.5, -2.3 * long) }), function(t)
				return (0.62 - 0.14 * clamp(t, 0, 1)) * (1 + 0.08 * sin(t * 24))
			end, 12, 8, { { p.dark, 1, 0.16 }, { p.deep, 1, 0 }, { p.main, 0.94, 0 } })
			Art.thorn(half, { v3(0, 0.62, -2 * long), v3(0, 1.05, -3 * long), v3(0, 0.6, -3.8 * long), v3(0, -0.05, -4.1 * long) }, 0.58, bone, 7)
			Art.thorn(half, { v3(0, 1.25, -0.9 * long), v3(0, 1.8, -0.8 * long), v3(0, 2, -0.2 * long) }, 0.28, bone, 4)
		end)
	end
	Art.thorn(shape, { v3(0, 0.9, 1), v3(0, 0.9, 2.4), v3(0, -0.05, 3) }, 0.5, bone, 6) -- heel
	for i = 0, 3 do -- fins behind and spurs on the sides
		Art.thorn(shape, { v3(0, 2.6 + i * 1.8, 1.5 + i * 0.22), v3(0, 3.2 + i * 1.8, 2.8 + i * 0.3), v3(0, 4.6 + i * 1.8, 3.5 + i * 0.3) }, 0.5, { p.dark, p.deep, p.main, p.light }, 5)
	end
	for _, side in ipairs({ 1, -1 }) do
		Art.thorn(shape, { v3(side * 0.9, 3.4, 0.9), v3(side * 1.9, 3.8, 1), v3(side * 2.2, 5, 1.4) }, 0.42, bone, 5)
		Art.thorn(shape, { v3(side * 1.6, 6.8, 0.2), v3(side * 2.9, 7.4, 0.3), v3(side * 3.1, 8.8, 0.8) }, 0.5, bone, 5)
	end
end)

-- What the foot leaves behind, 10 = its length: a burning print with four claws.
local function printReach(angle)
	local reach = 2.5
	for _, toe in ipairs({ { 0, 7.4, 0.17 }, { 0.62, 6.4, 0.17 }, { -0.62, 6.4, 0.17 }, { math.pi, 3.6, 0.22 } }) do
		local apart = math.abs((angle - toe[1] + math.pi) % TAU - math.pi)
		reach = math.max(reach, toe[2] * math.max(0, 1 - (apart / toe[3]) ^ 2) + 2.5 * math.max(0, 1 - apart / 0.5))
	end
	return reach
end
Art.draw("tankPrint", function(shape, p)
	polar(shape, printReach, 90, { { 0.7, p.dark }, { 0.25, p.deep }, { -0.05, p.main }, { -0.45, p.light }, { -0.9, p.white } })
end, { flat = true })
Art.draw("tankShade", function(shape, p) -- its shadow, before it lands
	polar(shape, function(angle)
		return printReach(angle) + 1
	end, 90, { { 0.35, p.main }, { 0, p.dark } })
end, { flat = true })

Skills.DragonFury = {
	energy = { "ring", "impact", "cracks", "slabs", "rocks", "flames", "glint" },
	pieces = { "tankLeg", "tankPrint", "tankShade", "dragon", "dragonJaw", "wake" },
	play = function(cast)
		local skill, big = cast.skill, cast.big
		local origin = CFrame.lookAt(cast.start, cast.start + cast.look)
		-- right, left, then the great one in the middle: { right, ahead, size, turn }
		local steps = { { 8.5, 7.5, 2.5, -16 }, { -9, 9, 2.6, 18 }, { 0, 14, 3.3, 0 } }
		local fall, stay, rise = 0.17, 0.16, 0.24
		local function soil(step)
			return Art.floorOf(cast, (origin * CFrame.new(step[1], 0, -step[2])).Position)
		end
		for n = 1, skill.Ticks do
			local step = steps[(n - 1) % #steps + 1]
			local size = step[3] * (0.75 + 0.25 * big)
			local at = soil(step)
			local base = CFrame.lookAt(at, at + cast.look) * CFrame.Angles(0, rad(step[4]), 0)
			local moment = cast.contact + (n - 1) * skill.Interval
			local warn = math.min(moment, 0.36)
			cast.at(moment - warn, function() -- the shadow grows, the print burns afterwards
				show(cast, { "tankShade", "tankPrint" }, warn + 1.5, function(pieces)
					return function(age)
						local dark = clamp(age / warn, 0.05, 1) * size * 0.46
						place(pieces[1], base * CFrame.new(0, 0.16, 0), v3(dark, 1, dark), age > warn + 0.1 and 1 or 0)
						local burnt = size * 0.46 * overshoot((age - warn) / 0.1)
						local cold = clamp((age - warn - 1) / 0.5, 0, 1)
						place(pieces[2], base * CFrame.new(0, 0.2, 0), v3(math.max(burnt, 0.02) * (1 - cold * 0.4), 1, math.max(burnt, 0.02) * (1 - cold * 0.4)), age < warn and 1 or cold)
					end
				end)
			end)
			cast.at(moment - fall, function()
				show(cast, { "tankLeg" }, fall + stay + rise, function(pieces)
					local hidden = veil(cast, at + UP * 6, 4)
					return function(age)
						local down = clamp(age / fall, 0, 1) ^ 1.6
						local up = clamp((age - fall - stay) / rise, 0, 1)
						local squash = sin(clamp((age - fall) / 0.13, 0, 1) * math.pi) * 0.1
						local high = 34 * (1 - down) + 40 * up ^ 2
						place(pieces[1], base * CFrame.new(0, high, (1 - down) * 7 + up * 4) * CFrame.Angles(rad(-26 * (1 - down) - 20 * up), 0, 0), v3(size * (1 + squash), size * (1 - squash), size * (1 + squash)), math.max(hidden, clamp((up - 0.7) / 0.3, 0, 1)))
					end
				end)
			end)
			cast.at(moment, function()
				local great = n == skill.Ticks
				Art.thunder(cast, at, great and 2.4 or 1.6)
				Energy.cracks(at, cast.palette, { radius = great and skill.Radius or 14, time = great and 2.2 or 1.4, slabs = Art.many(cast, great and 10 or 7), rocks = Art.many(cast, great and 7 or 3) })
				Energy.ring(feet(cast) + UP * 0.6, cast.palette, { radius = skill.Radius * 1.05, time = 0.5 }) -- the real reach
				Energy.ring(at + UP * 1.4, cast.palette, { radius = 5 * size, time = 0.38 })
				local tongues = {}
				for i, point in ipairs(around(at, great and 7 or 4, 2.6 * size, n * 0.1)) do
					if (point - cast.start).Magnitude > 5.5 then
						table.insert(tongues, point)
					end
				end
				Art.blaze(cast, tongues, { radius = 1.4, height = great and 9 or 6, time = great and 1.5 or 0.9, count = 4 })
				Art.dread(cast, at, 11, 4)
			end)
		end
		-- the dragon itself looks out of the sky and roars with the last one
		cast.at(cast.contact + skill.Interval, function()
			local life = cast.last - cast.contact - skill.Interval + 0.95
			Art.dragon(cast, life, function(age)
				local come = easeOut(age / 0.3)
				local leave = clamp((age - life + 0.3) / 0.3, 0, 1)
				local roar = clamp((age - skill.Interval + 0.08) / 0.1, 0, 1)
				local frame = origin * CFrame.new(sin(age * 60) * 0.12 * roar, 30 - 11 * come + 12 * leave ^ 2, -27 - 3 * roar) * CFrame.Angles(0, rad(180), 0) * CFrame.Angles(rad(-24 + 12 * roar), 0, 0)
				return frame, 2.6 * big, 0.15 + 0.85 * roar
			end)
		end)
	end,
}

---------------------------------------------------------------- Égide das Estrelas
-- Round shield of the stars, radius 1, standing in the XY plane, open between its lines.
Art.draw("tankAegis", function(shape, p)
	local function star(points, outer, inner, turn)
		local list = {}
		for i = 0, points * 2 - 1 do
			local angle, r = (i / (points * 2) + (turn or 0)) * TAU, i % 2 == 0 and outer or inner
			list[i + 1] = v2(sin(angle), cos(angle)) * r
		end
		return list
	end
	for i = 0, 9 do -- crown of points around it
		shape:at(CFrame.Angles(0, 0, i / 10 * TAU), function(half)
			local long = i % 2 == 0 and 1.42 or 1.24
			inkPlate(half, { v2(-0.13, 0.95), v2(0.13, 0.95), v2(0, long) }, 0.035, p.dark, { thick = 0.08, bevel = 0.03, edge = i % 2 == 0 and p.white or p.light, face = i % 2 == 0 and p.light or p.rim })
		end)
	end
	inkPlate(shape, star(5, 0.86, 0.36), 0.05, p.dark, { thick = 0.16, bevel = 0.05, trim = 0.05, edge = p.white, border = p.light, face = p.main })
	inkPlate(shape, star(5, 0.4, 0.17), 0.03, p.dark, { thick = 0.24, bevel = 0.05, edge = p.white, face = p.white })
	for _, side in ipairs({ 1, -1 }) do
		for depth, ring in ipairs({ { 1.09, 0.78, p.dark }, { 1.05, 0.98, p.main }, { 0.98, 0.9, p.white }, { 0.9, 0.86, p.main }, { 0.84, 0.81, p.rim } }) do
			rings(shape, Vector3.zero, 50, { ring }, side * (0.045 + (depth > 1 and 0.012 or 0)))
		end
		for i = 0, 4 do -- small stars between the arms
			local angle = (i + 0.5) / 5 * TAU
			rings(shape, v3(sin(angle), cos(angle), 0) * 0.6, 4, { { 0.11, 0.07, p.dark }, { 0.07, 0, p.rim } }, side * 0.05)
		end
	end
end, { flat = true })

-- Cutting star with four hooked blades, radius 1, lying in the XZ plane.
Art.draw("tankBlade", function(shape, p)
	shape:at(CFrame.Angles(rad(90), 0, 0), function(half)
		local function hooked(k)
			local list = {}
			for i = 0, 3 do
				for _, corner in ipairs({ { 0, 1 }, { 0.09, 0.62 }, { 0.17, 0.34 }, { 0.215, 0.52 } }) do
					local angle = (i / 4 + corner[1]) * TAU
					table.insert(list, v2(sin(angle), cos(angle)) * corner[2] * k)
				end
			end
			return list
		end
		inkPlate(half, hooked(1), 0.09, p.dark, { thick = 0.2, bevel = 0.07, edge = p.white, face = p.light })
		half:plate(hooked(0.6), { thick = 0.3, bevel = 0.05, edge = p.main, face = p.main })
		half:plate(disc(0.17, 8), { thick = 0.42, bevel = 0.06, edge = p.dark, face = p.white })
	end)
end)

-- Half a globe of constellations, radius 1: bright knots joined by thin lines.
Art.draw("tankSky", function(shape, p)
	local dice, knots = Random.new(21), {}
	for i = 0, 25 do
		local y = 1 - (i + 0.4) / 26 * 1.02
		local angle, wide = i * 2.39996 + dice:NextNumber(-0.2, 0.2), math.sqrt(math.max(1 - y * y, 0))
		knots[i + 1] = v3(cos(angle) * wide, y, sin(angle) * wide)
	end
	local drawn = {}
	for i, a in ipairs(knots) do
		local near = {}
		for j, b in ipairs(knots) do
			if i ~= j then
				table.insert(near, { j, (a - b).Magnitude })
			end
		end
		table.sort(near, function(x, y)
			return x[2] < y[2]
		end)
		for k = 1, i % 3 == 0 and 3 or 2 do
			local j = near[k][1]
			local key = math.min(i, j) * 100 + math.max(i, j)
			if not drawn[key] then
				drawn[key] = true
				Art.strand(shape, function(t)
					return a:Lerp(knots[j], t).Unit
				end, function()
					return 0.011
				end, 4, 4, { { p.dark, 1, 0.012 }, { p.main, 1, 0.003 }, { p.white, 0.7, 0 } })
			end
		end
		local size = i % 4 == 0 and 0.13 or 0.075 -- the knot, a small star facing outwards
		shape:at(CFrame.lookAt(a, a * 2), function(half)
			for depth, layer in ipairs({ { 1.45, p.dark }, { 1, i % 4 == 0 and p.rim or p.main }, { 0.6, p.white } }) do
				local middle, rim = half:point(v3(0, 0, -0.004 * depth)), {}
				for c = 0, 7 do
					local angle = c / 8 * TAU
					rim[c] = half:point(v3(sin(angle), cos(angle), 0) * size * layer[1] * (c % 2 == 0 and 1 or 0.42) + v3(0, 0, -0.004 * depth))
				end
				for c = 0, 7 do
					half:tri(middle, rim[c], rim[(c + 1) % 8], layer[2])
				end
			end
		end)
	end
end, { flat = true })

-- Floor of the sky, radius 10: a zodiac around a galaxy.
Art.draw("tankZodiac", function(shape, p)
	Art.inked(shape, p, Art.circle(9.6, 60), 0.5, true)
	Art.inked(shape, p, Art.circle(8, 50), 0.26, true)
	for half = 0, 1 do
		Art.inked(shape, p, Art.polygram(7.9, 5, 2, half * 0.1), half == 0 and 0.36 or 0.2, true)
	end
	for i = 0, 11 do -- a sign in every house
		local turn = CFrame.Angles(0, i / 12 * TAU, 0)
		Art.inked(shape, p, { turn * v3(0, 0, -8), turn * v3(0, 0, -9.6) }, 0.2, false)
		local house = CFrame.Angles(0, (i + 0.5) / 12 * TAU, 0) * CFrame.new(0, 0, -8.8)
		local dice, sign = Random.new(i + 40), {}
		for k = 1, 4 do
			sign[k] = house * v3(-1.5 + k * 0.6, 0, dice:NextNumber(-0.42, 0.42))
		end
		Art.inked(shape, { dark = p.dark, main = p.rim, white = p.white }, sign, 0.16, false)
	end
	for arm = 0, 2 do -- galaxy
		local points = {}
		for k = 0, 16 do
			local angle = arm / 3 * TAU + k * 0.17
			points[k + 1] = v3(sin(angle), 0, -cos(angle)) * (0.7 + k * 0.19)
		end
		Art.inked(shape, p, points, 0.44, false)
	end
end, { flat = true })

Skills.CelestialEdge = {
	energy = { "ring", "impact", "cracks", "slabs", "glint", "wisps" },
	pieces = { "tankAegis", "tankBlade", "tankSky", "tankZodiac", "tankTail", "star", "wake" },
	play = function(cast)
		local skill, big = cast.skill, cast.big
		local life = skill.Duration - 0.04
		local wait = skill.Interval
		local look = math.atan2(-cast.look.X, -cast.look.Z)
		-- 1 at every blow, then it fades until the next one
		local function beat(age)
			return age < cast.contact and 0 or age > cast.last + 0.4 and 0 or 1 - easeOut((age - cast.contact) % wait / (wait * 0.8))
		end
		show(cast, { "tankZodiac", "tankSky", "tankSky" }, life, function(pieces)
			return function(age)
				if gone(cast) then
					return false
				end
				local ground = feet(cast)
				local out = clamp((age - life + 0.3) / 0.3, 0, 1)
				local grow = overshoot((age - 0.08) / 0.24)
				local wide = math.max(skill.Radius / 10 * 0.94 * grow * (1 - out), 0.02)
				place(pieces[1], CFrame.new(ground + UP * 0.14) * CFrame.Angles(0, age * 0.22, 0), v3(wide, 1, wide), 0.3 * clamp(age - 1, 0, 1))
				local size = 7.6 * big * math.max(grow, 0.02) * (1 + 0.03 * beat(age) + 0.35 * out)
				local clear = cast.own and 0.45 or 0.1
				place(pieces[2], CFrame.new(ground) * CFrame.Angles(0, age * 0.3, 0), size, clear + (1 - clear) * out)
				place(pieces[3], CFrame.new(ground) * CFrame.Angles(0, -age * 0.45 + 2, 0), size * 0.8, 0.4 + 0.6 * out)
			end
		end)
		-- the great shield falls into place before him, then breaks into three that keep watch
		show(cast, { "tankAegis", "tankAegis", "tankAegis" }, life, function(pieces)
			return function(age)
				if gone(cast) then
					return false
				end
				local stage = Art.stand(cast)
				local out = clamp((age - life + 0.3) / 0.3, 0, 1)
				local down = clamp((age - 0.06) / (cast.contact - 0.06), 0, 1) ^ 2
				local part = easeOut((age - 1.25) / 0.5)
				for i, piece in ipairs(pieces) do
					local turn = look + (i - 1) / 3 * TAU * part + math.max(age - 1.25, 0) * 0.8
					local far = (6.2 + 2.6 * part + 4 * out) * big
					local size = (5 * (1 - part) + 2.3 * part) * big * (0.5 + 0.5 * down) * (1 + 0.08 * beat(age))
					local frame = CFrame.new(stage.Position + UP * ((1 - down) * 22 + 2.4 * (1 - part) + (0.8 + 0.4 * sin(age * 2 + i * 2)) * part)) * CFrame.Angles(0, turn, 0) * CFrame.new(0, 0, -far) * CFrame.Angles(0, 0, age * (0.5 + 0.3 * i) * part)
					local solid = cast.own and 0.35 * (1 - part) * clamp((age - 0.6) / 0.3, 0, 1) or 0
					place(piece, frame, math.max(size, 0.02), i > 1 and part < 0.02 and 1 or math.max(solid, out, veil(cast, frame.Position, size)))
				end
			end
		end)
		-- two rings of cutting stars: every blow throws them out to the edge
		local inner, outer = 5, cast.detail > 0 and 7 or 5
		local kinds = table.create(inner + outer, "tankBlade")
		for _ = 1, 4 do
			table.insert(kinds, "tankTail")
		end
		cast.at(cast.contact - 0.16, function()
			local began = cast.contact - 0.16
			show(cast, kinds, cast.last + 0.75 - began, function(pieces)
				return function(age)
					if gone(cast) then
						return false
					end
					local now = age + began
					local ground = feet(cast)
					local leave = clamp((now - cast.last - 0.25) / 0.5, 0, 1)
					local push = beat(now)
					local open = overshoot(age / 0.24)
					for i = 1, inner + outer do
						local near = i <= inner
						local count = near and inner or outer
						local radius = ((near and 10.5 or 15.5) + (near and 2.5 or 4) * push) * open + 9 * leave ^ 2
						local angle = (near and 1 or -1) * (now * (near and 2.6 or 2)) + i / count * TAU
						local height = (near and 3.4 or 1.8) + 0.8 * sin(angle * 2 + now)
						local frame = CFrame.new(ground + UP * height) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -radius) * CFrame.Angles(rad(near and -14 or 12), 0, 0)
						local size = (near and 1.35 or 1.9) * big * (1 + 0.25 * push) * math.max(open, 0.02) * (1 - leave ^ 2)
						place(pieces[i], frame * CFrame.Angles(0, age * (near and 16 or -13), 0), math.max(size, 0.02), veil(cast, frame.Position, size))
					end
					for k = 1, 4 do -- light behind them
						local near = k <= 2
						local piece = pieces[inner + outer + k]
						local count = near and inner or outer
						local i = near and k * 2 or inner + k * 2 - 4
						local radius = (((near and 10.5 or 15.5) + (near and 2.5 or 4) * push) * open + 9 * leave ^ 2) / 10
						local angle = (near and 1 or -1) * (now * (near and 2.6 or 2)) + i / count * TAU
						local thin = 0.42 * math.max(1 - leave, 0.02)
						place(piece, CFrame.new(ground + UP * (near and 3.4 or 1.8)) * CFrame.Angles(0, angle, 0), v3(near and radius or -radius, thin, radius):Abs(), leave)
					end
				end
			end)
		end)
		cast.at(cast.contact, function()
			local ground = feet(cast)
			Art.thunder(cast, ground, 2)
			Energy.cracks(ground, cast.palette, { radius = 13 * big, time = 1.8, slabs = Art.many(cast, 9), rocks = 0 })
			Energy.ring(ground + UP * 0.6, cast.palette, { radius = skill.Taunt, time = 0.7 })
			Energy.wisps(cast.root or ground, cast.palette, { radius = 2.6, height = 9, count = Art.many(cast, 6), time = 1.8, drop = cast.root and cast.drop or 0 })
			Art.dread(cast, ground, 14, 7)
		end)
		cast.hits(function(n)
			local ground = feet(cast)
			Energy.ring(ground + UP * 1.6, cast.palette, { radius = skill.Radius, time = 0.45 })
			Art.shake(cast, ground, 0.45, 50)
			for i, at in ipairs(around(ground, 3, skill.Radius * 0.66, n * 0.21)) do
				if Kit.viewDistance(at) > 9 then
					Art.fall(cast, "star", at + UP * 1.2, { seconds = 0.01 + i * 0.04, size = 1.5 * big, from = UP * 16 + v3(random:NextNumber(-6, 6), 0, random:NextNumber(-6, 6)), light = 0.7, done = function(point)
						Art.blow(cast, point + UP * 0.6, 4)
					end })
				end
			end
		end)
	end,
}

return Skills
