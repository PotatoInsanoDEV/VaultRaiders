
---------------------------------------------------------------- Mangual Giratório
-- Spiked ball, radius 1 without its spikes.
Art.draw("tankFlail", function(shape, p)
	Art.shells(shape, { { 1.17, p.dark } })
	Art.globe(shape, 1, function(at)
		return at.Y * 0.7 + math.noise(at.X * 1.7 + 4.1, at.Y * 1.7, at.Z * 1.7) * 0.5
	end, { { -0.35, p.deep }, { 0, p.main }, { 0.42, p.light }, { math.huge, p.white } }, false, 12)
	for turn = 0, 1 do -- two golden belts
		Art.strand(shape, function(t)
			local angle = t * TAU
			return CFrame.Angles(0, 0, rad(turn * 90 + 30)) * v3(sin(angle) * 1.03, 0, cos(angle) * 1.03)
		end, function()
			return 0.13
		end, 26, 5, { { p.dark, 1, 0.07 }, { p.rim, 1, 0 }, { p.white, 0.5, 0 } })
	end
	for i = 0, 15 do
		local y = 1 - (i + 0.5) / 16 * 2
		local angle, wide = i * 2.39996, math.sqrt(1 - y * y)
		local out = v3(cos(angle) * wide, y, sin(angle) * wide)
		Art.thorn(shape, { out * 0.85, out * 1.4, out * 1.95 }, 0.34, { p.dark, p.rim, p.light, p.white }, 4)
	end
end)

-- Chain of thick links, 10 long along -Z.
Art.draw("tankChain", function(shape, p)
	for link = 0, 6 do
		local middle = v3(0, 0, -0.72 - link * 1.43)
		local across = link % 2 == 0 and Vector3.xAxis or UP
		Art.strand(shape, function(t)
			local angle = t * TAU
			return middle + across * cos(angle) * 0.42 + v3(0, 0, sin(angle) * 0.86)
		end, function()
			return 0.16
		end, 14, 5, { { p.dark, 1, 0.1 }, { p.main, 1, 0 }, { p.light, 0.66, 0 } })
	end
end)

-- Light behind something that circles towards the left (a growing turn): radius 10, the
-- head at -Z, the tail 200 degrees long.
Art.draw("tankTail", function(shape, p)
	local function arc(from, to, radius, lift)
		return function(t)
			local angle = rad(from + (to - from) * t)
			return v3(sin(angle) * radius, lift * sin(math.pi * t), -cos(angle) * radius)
		end
	end
	Art.strand(shape, arc(200, 0, 10, 0), function(t)
		t = clamp(t, 0, 1)
		return 1.15 * t ^ 1.3 * (1 - clamp((t - 0.95) / 0.05, 0, 1) ^ 2 * 0.6) * (1 + 0.1 * sin(t * 70) * (1 - t))
	end, 44, 8, { { p.dark, 1, 0.2 }, { p.deep, 1, 0.05 }, { p.main, 0.92, 0 }, { p.light, 0.6, 0 }, { p.white, 0.38, 0 } })
	for i, line in ipairs({ { 150, 20, 11.5, 0.6 }, { 110, 8, 8.4, -0.4 }, { 190, 90, 10.8, -0.7 }, { 85, 12, 10.6, 1.1 } }) do
		Art.strand(shape, arc(line[1], line[2], line[3], line[4]), function(t)
			return 0.2 * sin(math.pi * clamp(t, 0, 1))
		end, 22, 5, { { p.dark, 1, 0.07 }, { i % 2 == 1 and p.rim or p.light, 1, 0 }, { p.white, 0.45, 0 } })
	end
end)

Skills.KnightBlade = {
	energy = { "ring", "impact", "slabs", "glint" },
	pieces = { "tankFlail", "tankChain", "tankTail" },
	play = function(cast)
		local skill = cast.skill
		local lead = 0.22
		local life = cast.last - cast.contact + lead + 0.4
		local turnTime = skill.Interval * 2 -- two balls: one of them passes ahead on every hit
		local kinds = { "tankFlail", "tankFlail", "tankChain", "tankChain", "tankTail", "tankTail" }
		local look = math.atan2(-cast.look.X, -cast.look.Z)
		local function angleAt(age)
			return look + ((age - lead) / turnTime) * TAU
		end
		cast.at(cast.contact - lead, function()
			show(cast, kinds, life, function(pieces)
				return function(age)
					if gone(cast) then
						return false
					end
					local center = Art.stand(cast).Position
					local out = clamp((age - life + 0.3) / 0.3, 0, 1)
					local reach = (skill.Radius - 1.4) * easeOut(age / lead) * (1 - 0.55 * out) * (cast.awake and 1.15 or 1)
					reach = math.max(reach, 0.6)
					for i = 1, 2 do
						local angle = angleAt(age) + (i - 1) * math.pi
						local high = i == 1 and 1.7 or -0.6 -- two planes, so they never touch
						local frame = CFrame.new(center + UP * 0.4) * CFrame.Angles(0, angle, 0) * CFrame.Angles(rad(high * 3), 0, 0)
						local ball = frame * CFrame.new(0, 0, -reach)
						local size = 1.35 * cast.big * (1 - out)
						place(pieces[i], ball * CFrame.Angles(age * 9, 0, age * 7), math.max(size, 0.02), veil(cast, ball.Position, 2))
						place(pieces[i + 2], frame * CFrame.new(0, 0, -0.6), v3(1, 1, math.max((reach - 1.4) / 10, 0.05)), math.max(out, veil(cast, (frame * CFrame.new(0, 0, -reach * 0.6)).Position, 1)))
						local wide = reach / 10
						place(pieces[i + 4], frame, v3(wide, (0.75 + 0.35 * sin(age * 40 + i)) * easeOut(age / lead), wide), out ^ 0.6)
					end
				end
			end)
		end)
		cast.hits(function(n)
			local ground = feet(cast)
			Energy.ring(ground + UP * 0.4, cast.palette, { radius = skill.Radius, time = 0.32 })
			local at = beside(cast, 0, skill.Radius - 1.6)
			Art.blow(cast, at + UP * 2.4, 4.4)
			Energy.slabs(at, cast.palette, { radius = 2, count = Art.many(cast, 4), time = 0.7, size = 0.7 })
			Art.shake(cast, ground, n == skill.Ticks and 0.9 or 0.45, 50)
			if n == 1 then
				Energy.ring(ground + UP * 0.6, cast.palette, { radius = skill.Taunt, time = 0.5 })
			end
			if n % 2 == 1 then
				Art.dread(cast, ground, 11, 3)
			end
		end)
	end,
}

---------------------------------------------------------------- Tremor de Redcliff
-- Cliff of red rock in strata, 10 high, leaning a little to -Z.
Art.draw("tankCliff", function(shape, p)
	local rock = { rgb(255, 150, 130), rgb(226, 62, 62), rgb(158, 20, 44), rgb(84, 6, 34) }
	local bands = { [1] = { p.white, p.white, p.light, p.light }, [2] = { p.light, p.light, p.main, p.main }, [5] = { rgb(96, 14, 38), rgb(96, 14, 38), rgb(58, 4, 26), rgb(40, 2, 18) }, [9] = { rgb(96, 14, 38), rgb(96, 14, 38), rgb(58, 4, 26), rgb(40, 2, 18) } }
	local function mesa(rows, count)
		hulk(shape, ngon(count, 0.16), rows, rock, { { 0.22, p.dark } }, function(row, _, normal)
			return bands[row] and tone(bands[row], normal)
		end)
	end
	mesa({ { -1, 2.6, 2.3 }, { 0.5, 2.5, 2.2 }, { 1.2, 2.15, 1.9, 0, -0.1 }, { 3, 2, 1.75, 0, -0.3 }, { 3.2, 2.3, 2, 0, -0.35 }, { 3.9, 2.2, 1.9, 0, -0.4 }, { 4.1, 1.8, 1.55, 0, -0.45 }, { 6.6, 1.5, 1.3, 0, -0.9 }, { 6.8, 1.75, 1.5, 0, -0.95 }, { 7.5, 1.6, 1.4, 0, -1.1 }, { 7.7, 1.2, 1, 0, -1.15 }, { 9.4, 0.8, 0.6, 0, -1.8 }, { 10, 0.2, 0.16, 0, -2.3 } }, 7)
	shape:at(CFrame.new(1.9, 0, -0.7) * CFrame.Angles(0, 1, rad(-14)), function()
		mesa({ { -1, 1.3, 1.2 }, { 0.4, 1.3, 1.1 }, { 1, 1.1, 0.95 }, { 2.4, 1, 0.85 }, { 2.6, 1.2, 1 }, { 3.1, 1.1, 0.95 }, { 3.3, 0.8, 0.7 }, { 5, 0.15, 0.12, 0, -0.4 } }, 6)
	end)
	shape:at(CFrame.new(-1.7, 0, -0.9) * CFrame.Angles(0, -0.8, rad(16)), function()
		mesa({ { -1, 1.1, 1 }, { 0.4, 1.1, 1 }, { 0.8, 0.95, 0.8 }, { 1.7, 0.85, 0.75 }, { 1.9, 1, 0.9 }, { 2.3, 0.95, 0.8 }, { 2.5, 0.7, 0.6 }, { 3.6, 0.1, 0.1, 0, -0.3 } }, 6)
	end)
end, { solid = true })

-- Cliffs that break out in a row around a floor point and sink again, pushed outwards.
local function cliffs(cast, ground, radius, count, height, life, turn)
	show(cast, table.create(count, "tankCliff"), life, function(pieces)
		local list = {}
		for i, piece in ipairs(pieces) do
			local angle = (i + random:NextNumber(-0.2, 0.2)) / count * TAU + turn
			local base = CFrame.new(ground) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -radius * random:NextNumber(0.94, 1.06))
			local tall = height * random:NextNumber(0.8, 1.2)
			if Kit.isNear(base.Position, 3) then
				tall = math.min(tall, 2.2)
			end
			list[i] = { piece = piece, base = base, tall = tall, wide = (height * 0.62 + tall * 0.38) * 0.115 * random:NextNumber(0.9, 1.15), delay = random:NextNumber(0, 0.05) }
		end
		return function(age)
			for _, rock in ipairs(list) do
				local up = overshoot((age - rock.delay) / 0.13)
				local sink = clamp((age - life + 0.35) / 0.35, 0, 1) ^ 2
				place(rock.piece, rock.base * CFrame.new(0, -rock.tall * 1.1 * (1 - up + sink), -0.9 * easeOut(age / 0.3)) * CFrame.Angles(rad(-10 - 8 * easeOut(age / 0.25)), 0, 0), v3(rock.wide, rock.tall / 10, rock.wide), veil(cast, rock.base.Position + UP * 2, 1))
			end
		end
	end)
end

Skills.RedcliffSword = {
	energy = { "ring", "cracks", "slabs", "rocks", "impact", "glint" },
	pieces = { "tankCliff", "wake" },
	play = function(cast)
		local skill, big = cast.skill, cast.big
		cast.at(cast.contact, function()
			local ground = beside(cast, 0, 0.8)
			Art.thunder(cast, ground, 1.5)
			Energy.cracks(ground, cast.palette, { radius = skill.Radius * 1.1, time = 2, slabs = 0, rocks = Art.many(cast, 5) })
			Art.blow(cast, beside(cast, 0, 2.4) + UP, 5)
			Art.dread(cast, ground, 13, 6)
			local look = math.atan2(-cast.look.X, -cast.look.Z)
			-- the quake runs outwards in three rows, each one higher
			for i, row in ipairs({ { 5, 5, 3.4 }, { 9.5, 7, 6 }, { 14, 9, 8.6 } }) do
				task.delay((i - 1) * 0.07, function()
					if not cast.stopped then
						local count = cast.detail > 0 and row[2] or math.ceil(row[2] / 2)
						cliffs(cast, ground, row[1], count, row[3] * big, 0.75 + i * 0.13, look + i * 0.4)
						Energy.ring(ground + UP * (0.4 + i * 0.3), cast.palette, { radius = row[1] + 4, time = 0.36 })
					end
				end)
			end
		end)
		cast.at(cast.contact + 0.4, drink, cast, cast.start, 12, 8, 0.34) -- the life comes back
	end,
}

---------------------------------------------------------------- Baluarte Glacial
-- Wall of ice blocks on an arc of radius 8, 6.6 wide and 5.2 high, looking out along -Z.
Art.draw("tankRampart", function(shape, p)
	local function bend(at)
		local angle, r = at.X / 8, 8 - at.Z
		return v3(sin(angle) * r, at.Y, 8 - cos(angle) * r)
	end
	local top = {}
	for i = 3, -3, -1 do -- battlements, right to left
		local x = i * 1.1
		local high = i % 2 ~= 0 and 5.2 or 4
		if i < 3 then
			table.insert(top, v2(x + 0.55, high))
		end
		if i > -3 then
			table.insert(top, v2(x - 0.55, high))
		end
	end
	local outline = { v2(-3.3, 0), v2(-1.65, 0), v2(0, 0), v2(1.65, 0), v2(3.3, 0), v2(3.3, 5.2) }
	for _, at in ipairs(top) do
		table.insert(outline, at)
	end
	table.insert(outline, v2(-3.3, 5.2))
	inkPlate(shape, outline, 0.17, p.dark, { thick = 1.3, bevel = 0.16, trim = 0.18, edge = p.white, border = p.light, face = p.main, map = bend })
	for row = 0, 2 do -- blocks, each with its own light
		for i = 0, 2 do
			local x, y = -2.9 + i * 2 + row % 2 * 0.5, 0.42 + row * 1.14
			local wide = i == 2 and row % 2 == 1 and 1.3 or 1.75
			shape:plate({ v2(x, y), v2(x + wide, y), v2(x + wide - 0.12, y + 0.95), v2(x + 0.12, y + 0.9) }, { thick = 1.42, bevel = 0.14, edge = (i + row) % 2 == 0 and p.white or p.light, face = (i * 2 + row) % 3 == 0 and p.deep or (i + row) % 3 == 0 and p.light or rgb(96, 206, 255), map = bend })
		end
	end
	for i, foot in ipairs({ -2.9, -1.9, 0.3, 1.5, 2.8 }) do -- crystals pushed out at its foot
		Art.crystal(shape, v3(foot, -0.3, -0.5), v3(foot * 0.08, 0.75, -0.8 - i % 2 * 0.3), 2.2 + i % 3 * 0.8, 0.5, p)
	end
end)

-- Tower between two walls, 9 high.
Art.draw("tankTurret", function(shape, p)
	local ramp = { p.white, p.light, p.main, p.deep }
	hulk(shape, ngon(8), { { 0, 1.6 }, { 0.6, 1.35 }, { 5.4, 1.12 }, { 5.9, 1.65 }, { 6.6, 1.65 } }, ramp, { { 0.17, p.dark } }, function(row)
		return row == 4 and p.white or nil
	end)
	for i = 0, 3 do
		local out = v3(sin(i / 4 * TAU + 0.4), 0, cos(i / 4 * TAU + 0.4))
		Art.crystal(shape, out * 1.15 + UP * 6.4, out * 0.14 + UP, 1.5, 0.36, p)
		Art.crystal(shape, out * 1.1 - UP * 0.3, out * 0.6 + UP, 2.6, 0.5, p)
	end
	Art.crystal(shape, UP * 6.4, UP, 3.4, 0.72, p)
end)

-- Snowflake on the floor, radius 10.
Art.draw("tankFrost", function(shape, p)
	Art.inked(shape, p, Art.circle(3, 6), 0.5, true)
	Art.inked(shape, p, Art.polygram(9.4, 12, 1), 0.3, true)
	for i = 0, 5 do
		local turn = CFrame.Angles(0, i / 6 * TAU, 0)
		Art.inked(shape, p, { turn * v3(0, 0, -1), turn * v3(0, 0, -9.8) }, 0.6, false)
		for _, twig in ipairs({ { 4.4, 2 }, { 6.2, 2.4 }, { 8, 1.5 } }) do
			Art.inked(shape, p, { turn * v3(-twig[2], 0, -twig[1] - twig[2] * 0.75), turn * v3(0, 0, -twig[1]), turn * v3(twig[2], 0, -twig[1] - twig[2] * 0.75) }, 0.42, false)
		end
		local mark = {}
		for k, at in ipairs({ v3(0, 0.12, -10.6), v3(0.6, 0.12, -9.6), v3(0, 0.12, -8.6), v3(-0.6, 0.12, -9.6) }) do
			mark[k] = shape:point(turn * at)
		end
		shape:quad(mark[4], mark[3], mark[2], mark[1], p.rim)
	end
end, { flat = true })

Skills.FrostFang = {
	energy = { "ring", "impact", "glint", "cracks", "slabs" },
	pieces = { "tankRampart", "tankTurret", "tankFrost", "ice" },
	play = function(cast)
		local skill, big = cast.skill, cast.big
		local stay = 1.7 -- the fortress stands; then its walls shrink and go with him
		cast.at(cast.contact, function()
			local ground = feet(cast)
			Art.thunder(cast, ground, 1.2)
			Energy.ring(ground + UP * 0.8, cast.palette, { radius = skill.Taunt, time = 0.6 })
			Energy.ring(ground + UP * 0.4, cast.palette, { radius = skill.Radius, time = 0.36 })
			Art.fangs(cast, ground, skill.Radius * 0.86, 10, 6.5 * big, 1.5, "ice") -- what wounds
			Art.dread(cast, ground, 13, 6)
			show(cast, { "tankFrost" }, skill.Slow[2], function(pieces) -- and what makes them slow
				return function(age)
					local wide = skill.Radius / 10 * overshoot(age / 0.2) * clamp((skill.Slow[2] - age) / 0.25, 0.01, 1)
					place(pieces[1], CFrame.new(ground + UP * 0.14) * CFrame.Angles(0, 0.2 + age * 0.12, 0), v3(wide, 1, wide), 0.25 * clamp(age - 1, 0, 1))
				end
			end)
			local count = 6
			show(cast, table.create(count, "tankTurret"), stay + 0.3, function(pieces)
				return function(age)
					local sink = clamp((age - stay) / 0.3, 0, 1) ^ 2
					for i, piece in ipairs(pieces) do
						local frame = CFrame.new(ground) * CFrame.Angles(0, i / count * TAU, 0) * CFrame.new(0, 0, -8 * big)
						local tall = 0.92 * big * overshoot((age - 0.05 - i % 3 * 0.02) / 0.16) * (1 - sink)
						place(piece, frame, v3(0.95 * big, math.max(tall, 0.02), 0.95 * big), math.max(veil(cast, frame.Position + UP * 3, 1.4), Kit.isNear(frame.Position) and cast.own and 0.3 or 0))
					end
				end
			end)
			orbit(cast, table.create(count, "tankRampart"), skill.Duration - cast.contact, 2.4, function(i, age)
				local loose = easeOut((age - stay - i * 0.03) / 0.35)
				local up = overshoot((age - i % 2 * 0.03) / 0.16)
				local turn = (i - 0.5) / count * TAU + math.max(age - stay, 0) * 1.1 * loose
				local size = big * (1 - 0.62 * loose)
				return (8 - 3.6 * loose) * big, loose * (1.3 + 0.25 * sin(age * 2.6 + i * 2)), v3(size, size * math.max(up, 0.02), size), turn, -6 * loose
			end)
			for i, at in ipairs(around(ground, 4, 9, 0.12)) do
				task.delay(0.05 + i * 0.05, Energy.glint, at + UP * 5, cast.palette, { size = 3.4, time = 0.4 })
			end
		end)
		cast.at(cast.contact + stay, function()
			Energy.ring(feet(cast) + UP, cast.palette, { radius = 9 * big, time = 0.4 })
		end)
	end,
}

---------------------------------------------------------------- Forja Viva
local EMBER = { rgb(214, 104, 60), rgb(132, 50, 40), rgb(82, 26, 30), rgb(48, 14, 22) }

-- Gauntlet of black iron on fire inside, knuckles down at the origin, 7 high, thumb to +X.
Art.draw("tankFist", function(shape, p)
	local skins = { { 0.3, p.main }, { 0.17, p.dark } }
	hulk(shape, BOX, { { 0.25, 1.35, 1.1 }, { 0.7, 1.62, 1.35 }, { 2.4, 1.6, 1.3 }, { 2.9, 1.1, 1 }, { 3.5, 1.05, 0.95 } }, EMBER, skins)
	hulk(shape, ngon(10), { { 3.2, 1.45, 1.4 }, { 3.6, 1.85, 1.75 }, { 4.2, 1.7, 1.6 }, { 6.2, 2.15, 2.05 }, { 6.5, 2.45, 2.35 }, { 7, 2.3, 2.2 } }, EMBER, skins, function(row)
		return (row == 1 or row == 5) and p.main or row == 6 and p.light or nil
	end)
	for i = 0, 3 do -- fingers folded over the front
		local x = -1.2 + i * 0.8
		for _, joint in ipairs({ { 0.1, 1.05, -1.35 }, { 1.2, 1.95, -1.45 } }) do
			shape:at(CFrame.new(x, joint[1], joint[3]), function(half)
				hulk(half, BOX, { { 0, 0.34, 0.42 }, { 0.12, 0.38, 0.5 }, { joint[2] - joint[1] - 0.1, 0.38, 0.5 }, { joint[2] - joint[1], 0.3, 0.4 } }, EMBER, { { 0.09, p.dark } })
			end)
		end
		hulk(shape, BOX, { { -0.05, 0.3, 0.9, x }, { 0.3, 0.36, 1, x } }, { p.white, p.white, p.light, p.main }, { { 0.1, p.dark } }) -- white-hot knuckles
	end
	shape:at(CFrame.new(1.75, 0.9, -0.7) * CFrame.Angles(rad(-20), 0, rad(8)), function(half)
		hulk(half, BOX, { { 0, 0.36, 0.42 }, { 1.7, 0.42, 0.46 } }, EMBER, { { 0.1, p.dark } })
	end)
	for _, z in ipairs({ 1.36, -1.78 }) do -- lava in the cracks
		local far = z > 0
		seam(shape, { v3(-1.1, far and 0.8 or 3.9, z), v3(-0.5, far and 1.3 or 4.4, z), v3(-0.7, far and 1.8 or 4.9, z * 1.05), v3(0.2, far and 2.4 or 5.5, z * 1.08), v3(-0.1, far and 2.6 or 6, z * 1.13) }, 0.13, p.dark, p.main, p.white)
		seam(shape, { v3(1, far and 1 or 4, z), v3(0.5, far and 1.6 or 4.6, z * 1.03), v3(0.9, far and 2.2 or 5.3, z * 1.08) }, 0.11, p.dark, p.main, p.white)
	end
	for i = 0, 5 do -- spikes on the cuff
		local out = v3(sin(i / 6 * TAU), 0, cos(i / 6 * TAU))
		Art.thorn(shape, { out * 2 + UP * 6.5, out * 2.9 + UP * 6.9, out * 3.1 + UP * 8.3 }, 0.36, { p.dark, p.deep, p.main, p.light }, 5)
	end
end)

-- Curved plate of armour on an arc of radius 3, about 4 wide and 3 high.
Art.draw("tankMail", function(shape, p)
	local function bend(at)
		local angle, r = at.X / 3, 3 - at.Z
		return v3(sin(angle) * r, at.Y, 3 - cos(angle) * r)
	end
	local outline = Art.mirrored({ v2(0, -1.7), v2(0.7, -1.2), v2(1.5, -0.8), v2(1.9, 0.2), v2(1.7, 1.2), v2(0.8, 0.95), v2(0, 1.35) })
	inkPlate(shape, grown(outline, 0.1), 0.13, p.main, { thick = 0.3, bevel = 0.03, edge = p.dark, face = p.dark, map = bend })
	shape:plate(outline, { thick = 0.46, bevel = 0.1, trim = 0.16, edge = p.light, border = p.main, face = EMBER[3], map = bend })
	shape:plate(Art.mirrored({ v2(0, -1), v2(0.8, -0.5), v2(1.1, 0.3), v2(0, 0.7) }), { thick = 0.56, bevel = 0.14, edge = EMBER[1], face = EMBER[2], map = bend })
	for _, side in ipairs({ 1, -1 }) do
		seam(shape, { bend(v3(0, -1.2, -0.3)), bend(v3(side * 0.5, -0.4, -0.32)), bend(v3(side * 0.3, 0.2, -0.32)), bend(v3(side * 1.2, 0.7, -0.3)) }, 0.1, p.dark, p.main, p.white)
	end
end)

-- Floor of the forge: a cogwheel of embers, radius 10.
Art.draw("tankCog", function(shape, p)
	local function cog(radius, tooth, count)
		local points = {}
		for i = 0, count - 1 do
			for _, corner in ipairs({ { 0, 0 }, { 0.12, 1 }, { 0.42, 1 }, { 0.54, 0 } }) do
				local angle = (i + corner[1]) / count * TAU
				table.insert(points, v3(sin(angle), 0, -cos(angle)) * (radius + corner[2] * tooth))
			end
		end
		return points
	end
	Art.inked(shape, p, cog(8.4, 1.3, 14), 0.5, true)
	Art.inked(shape, p, Art.circle(6.8, 44), 0.34, true)
	Art.inked(shape, p, cog(3.2, 0.8, 8), 0.4, true)
	for i = 0, 5 do -- spokes of dripping metal
		local turn = CFrame.Angles(0, i / 6 * TAU, 0)
		Art.inked(shape, p, { turn * v3(0, 0, -4.2), turn * v3(0.5, 0, -5), turn * v3(-0.4, 0, -5.8), turn * v3(0, 0, -6.6) }, 0.44, false)
	end
end, { flat = true })

Skills.FlameEdge = {
	energy = { "ring", "impact", "cracks", "flames", "glint" },
	pieces = { "tankFist", "tankMail", "tankCog" },
	play = function(cast)
		local skill, big = cast.skill, cast.big
		local life = cast.last + 0.7
		local wait = skill.Interval
		-- seconds to the nearest blow of a hand: 1 = left, 2 = right; the last one is of both
		local function blowOf(hand, age)
			local best = -math.huge
			for n = 1, skill.Ticks do
				if n == skill.Ticks or n % 2 == hand % 2 then
					local apart = age - (cast.contact + (n - 1) * wait)
					if apart > -0.36 or best == -math.huge then
						best = apart
					end
				end
			end
			return best
		end
		show(cast, { "tankFist", "tankFist", "tankMail", "tankMail", "tankMail", "tankCog" }, life, function(pieces)
			return function(age)
				if gone(cast) then
					return false
				end
				local ground, frame = feet(cast), Art.stand(cast)
				local grow = overshoot((age - 0.02) / 0.2)
				local out = clamp((age - life + 0.3) / 0.3, 0, 1)
				local heat = math.max(0, 1 - (age - cast.contact) % wait * 2.4) * (age > cast.contact and 1 or 0)
				for hand = 1, 2 do
					local side = hand == 1 and -1 or 1
					local apart = blowOf(hand, age)
					local lift, reach -- the arm rises, falls on the hit, stays a moment, goes back
					if apart < -0.1 then
						lift = clamp((apart + 0.36) / 0.26, 0, 1)
						lift = 1 + 0.5 * easeOut(lift)
						reach = 0.4 * easeOut(clamp((apart + 0.36) / 0.26, 0, 1))
					elseif apart < 0 then
						lift, reach = 1.5 * (1 - ((apart + 0.1) / 0.1) ^ 2), 1
					else
						lift, reach = easeOut((apart - 0.22) / 0.4), 1 - easeOut((apart - 0.22) / 0.4)
					end
					local at = frame * CFrame.new(side * (6 + 0.6 * reach) * big, 0, -1 - 3.4 * reach)
					local height = ground.Y + (3.6 * lift + 0.22 * sin(age * 3 + hand)) * big
					local wrist = CFrame.lookAt(v3(at.X, height, at.Z), v3(at.X, height, at.Z) + cast.look) * CFrame.Angles(0, 0, rad(side * (-14 * lift + 4)))
					local size = 0.9 * big * math.max(grow, 0.02) * (1 + 0.3 * out)
					place(pieces[hand], wrist, v3(side * -1 > 0 and size or size, size, size), math.max(out, 0.9 * veil(cast, wrist.Position + UP * 3, 2.4)))
				end
				for i = 1, 3 do -- the armour itself, beating with every blow
					local mail = CFrame.new(frame.Position + UP * (0.1 + 0.12 * sin(age * 3 + i))) * CFrame.Angles(0, i / 3 * TAU + age * 1.3, 0) * CFrame.new(0, 0, -(3.3 + 0.7 * heat + 3 * out) * big)
					place(pieces[i + 2], mail, 0.95 * big * math.max(grow, 0.02), math.max(out, veil(cast, mail.Position, 1.4)))
				end
				local wide = skill.Radius * 0.62 / 10 * math.max(grow, 0.02) * (1 + 0.1 * heat) * (1 - out)
				place(pieces[6], CFrame.new(ground + UP * 0.13) * CFrame.Angles(0, math.floor(age / wait * 4) * 0.16 + easeOut(age / wait * 4 % 1) * 0.16, 0), v3(math.max(wide, 0.02), 1, math.max(wide, 0.02)))
			end
		end)
		cast.at(cast.contact, function()
			local ground = feet(cast)
			Art.thunder(cast, ground, 1.3)
			Energy.ring(ground + UP * 0.6, cast.palette, { radius = skill.Taunt, time = 0.6 })
			Energy.flames(cast.root or ground, cast.palette, { style = "body", radius = 2, height = 6, count = Art.many(cast, 7), time = life - cast.contact, drop = cast.root and cast.drop or 0 })
			Art.dread(cast, ground, 12, 6)
		end)
		cast.hits(function(n)
			local ground = feet(cast)
			Energy.ring(ground + UP * 0.6, cast.palette, { radius = skill.Radius, time = 0.4 })
			for hand = 1, 2 do
				if n == skill.Ticks or n % 2 == hand % 2 then
					local at = beside(cast, (hand == 1 and -1 or 1) * 6.6 * big, 4.4)
					Art.blow(cast, at + UP * 1.2, 5)
					Energy.cracks(at, cast.palette, { radius = 5.5 * big, time = 1, slabs = 0, rocks = 0 })
				end
			end
			Art.shake(cast, ground, 0.7, 50)
			-- tongues of fire run to the edge of the heat
			for i, at in ipairs(around(ground, Art.many(cast, 5), skill.Radius * 0.72, n * 0.13)) do
				task.delay(0.06 + i * 0.02, Energy.flames, at, cast.palette, { style = "foot", radius = 0.9, height = Kit.isNear(at) and 1.6 or 4.4, count = 3, drop = 0, time = 0.5 })
			end
		end)
	end,
}

---------------------------------------------------------------- Martelo do Trovão
-- War hammer lying along -Z: the hand at the origin, the head 16 ahead, 8 high in Y.
Art.draw("tankHammer", function(shape, p)
	local ink = { { 0.3, p.rim }, { 0.2, p.dark } }
	local steel = { p.white, p.light, p.main, p.deep }
	local gold = { rgb(255, 250, 200), rgb(255, 234, 84), rgb(240, 170, 40), rgb(150, 84, 40) }
	shape:at(CFrame.Angles(rad(-90), 0, 0), function(half) -- handle
		hulk(half, ngon(8), { { -1.2, 0.3 }, { -0.8, 0.75 }, { -0.1, 0.75 }, { 0.2, 0.42 }, { 5, 0.42 }, { 5.1, 0.62 }, { 5.7, 0.62 }, { 5.8, 0.42 }, { 11, 0.46 }, { 11.2, 0.85 }, { 13.4, 1.05 } }, { p.main, p.main, p.deep, p.deep }, { { 0.17, p.dark } }, function(row, _, normal)
			return (row <= 3 or row == 6 or row >= 10) and tone(gold, normal) or nil
		end)
	end)
	shape:at(CFrame.new(0, 0, -16), function(head)
		hulk(head, BOX, { { -4, 2, 2 }, { -3.7, 2.6, 2.6 }, { -2.5, 2.6, 2.6 }, { -2.2, 2.1, 2.1 }, { -1.5, 1.85, 1.85 }, { 1.5, 1.85, 1.85 }, { 2.2, 2.1, 2.1 }, { 2.5, 2.6, 2.6 }, { 3.7, 2.6, 2.6 }, { 4, 2, 2 } }, steel, ink, function(row, _, normal)
			return (row == 2 or row == 8) and tone(gold, normal) or (row == 1 or row == 9) and p.white or nil
		end)
		for turn = 0, 3 do -- a bolt cut into each side
			shape:at(CFrame.new(0, 0, -16) * CFrame.Angles(0, turn * TAU / 4, 0) * CFrame.new(0, 0, 1.9), function(side)
				inkPlate(side, { v2(0.5, 1.5), v2(-0.75, -0.2), v2(-0.05, -0.1), v2(-0.45, -1.5), v2(0.8, 0.35), v2(0.1, 0.25) }, 0.13, p.dark, { thick = 0.34, bevel = 0.06, edge = p.white, face = gold[2] })
			end)
			local out = v3(sin((turn + 0.5) * TAU / 4), 0, cos((turn + 0.5) * TAU / 4))
			for _, up in ipairs({ 1, -1 }) do
				Art.thorn(shape, { v3(0, up * 1.9, -16) + out * 2.4, v3(0, up * 2.6, -16) + out * 4, v3(0, up * 4.2, -16) + out * 4.3 }, 0.5, { p.dark, gold[3], gold[2], p.white }, 5)
			end
		end
	end)
end, { solid = true })

Skills.StormCleaver = {
	energy = { "ring", "impact", "cracks", "slabs", "rocks", "glint" },
	pieces = { "tankHammer", "bolt1", "bolt2", "rune" },
	play = function(cast)
		local skill, big = cast.skill, cast.big
		local ground = Art.floorOf(cast, cast.target)
		local grip = Art.floorOf(cast, cast.start)
		local lead, stay = 0.28, 0.5
		cast.at(cast.contact - lead, function()
			Art.rune(cast, CFrame.new(ground + UP * 26) * CFrame.Angles(math.pi, 0, 0), 9 * big, lead + 0.45, 6) -- the sky opens
			show(cast, { "tankHammer" }, lead + stay + 0.25, function(pieces)
				local size = skill.Range / 16
				return function(age)
					local wind = easeOut(age / 0.14)
					local fall = clamp((age - 0.13) / (lead - 0.13), 0, 1) ^ 2.2
					local after = clamp((age - lead - stay) / 0.25, 0, 1)
					local bounce = sin(clamp((age - lead) / 0.12, 0, 1) * math.pi) * 3.5
					local tilt = 96 + 14 * wind - (110 - bounce) * fall
					if age < 0.13 then
						tilt = 96 + 14 * wind
					end
					local fat = size * math.min(1, 0.3 + wind) * (1 + 0.16 * (big - 1)) * (1 - 0.9 * after)
					local hand = grip + UP * (4 * size + 1.5 * (1 - fall)) -- the head lies flat on the floor at the end
					place(pieces[1], CFrame.lookAt(hand, hand + cast.look) * CFrame.Angles(rad(tilt), 0, 0), v3(fat, fat, size * (0.4 + 0.6 * wind)), after)
				end
			end)
		end)
		cast.at(cast.contact - 0.05, function() -- the lightning meets the hammer
			for i = 1, 3 do
				local top = ground + v3(random:NextNumber(-7, 7), 46, random:NextNumber(-7, 7))
				Art.bolt(cast, top, ground + v3(random:NextNumber(-2, 2), 1, random:NextNumber(-2, 2)), { width = (i == 1 and 2 or 1.1) * big, time = 0.36 + i * 0.06 })
			end
		end)
		cast.at(cast.contact, function()
			Art.thunder(cast, ground, 1.8)
			Energy.cracks(ground, cast.palette, { radius = skill.Radius * 1.08, time = 1.8, slabs = Art.many(cast, 9), rocks = Art.many(cast, 6) })
			Energy.ring(ground + UP * 0.8, cast.palette, { radius = skill.Radius * 1.15, time = 0.5 })
			task.delay(0.1, Energy.ring, ground + UP * 2, cast.palette, { radius = skill.Radius * 0.8, time = 0.4 })
			Art.blow(cast, ground + UP * 2, 8)
			Art.dread(cast, ground, skill.Radius, 6)
		end)
		for wave = 0, 2 do -- it runs along the floor while they are stunned
			cast.at(cast.contact + 0.04 + wave * 0.2, function()
				local count = math.max(3, Art.many(cast, wave == 0 and 7 or 5))
				for i, at in ipairs(around(ground, count, skill.Radius * (0.95 - wave * 0.1), random:NextNumber())) do
					Art.bolt(cast, ground + UP * 1.2, at + UP * 0.7, { width = 0.9 * big, time = 0.24 })
					if i % 2 == 0 then
						Energy.glint(at + UP, cast.palette, { size = 2.6, time = 0.3 })
					end
				end
			end)
		end
	end,
}
