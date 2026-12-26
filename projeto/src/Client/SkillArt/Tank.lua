--!optimize 2
-- Drawings of the Guardian's skills, one entry per id of WeaponSkills. The tools and how to
-- write one are in the header of Kit. A skill without an entry gets the simple effect of
-- its Kind from SkillFx.
--
-- First the solids of this class (hulk, inked plates), then for each skill its pieces and
-- its play. What stays around him for the whole Ward follows him, and `veil` hides the
-- pieces that would stand between the camera and my own hero.

local Client = script.Parent.Parent
local Kit = require(Client:WaitForChild("VfxKit"))
local Energy = require(Client:WaitForChild("Energy"))
local Art = require(script.Parent:WaitForChild("Kit"))

local v2, v3, rgb = Vector2.new, Vector3.new, Color3.fromRGB
local sin, cos, rad, clamp = math.sin, math.cos, math.rad, math.clamp
local TAU = math.pi * 2
local UP = Vector3.yAxis
local random = Kit.Random
local show, place, easeOut, overshoot = Art.show, Art.place, Art.easeOut, Art.overshoot

local Skills = {}

---------------------------------------------------------------- solids
-- Cross-sections for `hulk`: corners go round from +Z to +X.
local function ngon(count, wobble)
	local dice, list = Random.new(count * 7 + 3), {}
	for i = 1, count do
		local angle = i / count * TAU
		list[i] = v2(sin(angle), cos(angle)) * (1 + dice:NextNumber(-1, 1) * (wobble or 0))
	end
	return list
end
local BOX = { v2(0.72, 1), v2(1, 0.72), v2(1, -0.72), v2(0.72, -1), v2(-0.72, -1), v2(-1, -0.72), v2(-1, 0.72), v2(-0.72, 1) }

-- Neon has no shadows, so every face takes its band from where it looks: ramp = 4 colours,
-- lit to dark.
local function tone(ramp, normal)
	local lit = 0.62 * normal.Y + 0.3 * normal.X + 0.34 * math.abs(normal.Z)
	return ramp[lit > 0.5 and 1 or lit > 0.2 and 2 or lit > -0.12 and 3 or 4]
end

-- Solid along +Y with thick outlines. rows = { y, half width, half depth, x, z } from the
-- foot to the top; skins = { { grow, colour }, ... } widest first; paint(row, side, normal)
-- may return a colour of its own.
local function hulk(shape, outline, rows, ramp, skins, paint)
	local count = #outline
	for layer = 1, #skins + 1 do
		local skin = skins[layer]
		local grow = skin and skin[1] or 0
		local at, ids = {}, {}
		for r, row in ipairs(rows) do
			at[r], ids[r] = {}, {}
			local y = row[1] + (r == 1 and -grow or r == #rows and grow or 0)
			for i, corner in ipairs(outline) do
				at[r][i] = v3((row[4] or 0) + corner.X * (row[2] + grow), y, (row[5] or 0) + corner.Y * ((row[3] or row[2]) + grow))
				ids[r][i] = shape:point(at[r][i])
			end
		end
		local function face(a, b, c, color)
			shape:tri(a, skin and c or b, skin and b or c, color)
		end
		for r = 1, #rows - 1 do
			for i = 1, count do
				local j = i % count + 1
				local color = skin and skin[2]
				if not color then
					local normal = (at[r][j] - at[r][i]):Cross(at[r + 1][i] - at[r][i])
					normal = normal.Magnitude > 1e-6 and normal.Unit or UP
					color = paint and paint(r, i, normal) or tone(ramp, normal)
				end
				face(ids[r][i], ids[r][j], ids[r + 1][j], color)
				face(ids[r][i], ids[r + 1][j], ids[r + 1][i], color)
			end
		end
		for i = 2, count - 1 do
			local top = #rows
			face(ids[top][1], ids[top][i], ids[top][i + 1], skin and skin[2] or paint and paint(top, i, UP) or ramp[1])
			face(ids[1][1], ids[1][i + 1], ids[1][i], skin and skin[2] or paint and paint(0, i, -UP) or ramp[4])
		end
	end
end

-- The outline moved outwards by the same distance everywhere.
local function grown(outline, by)
	local count, area, list = #outline, 0, {}
	for i, a in ipairs(outline) do
		local b = outline[i % count + 1]
		area += a.X * b.Y - b.X * a.Y
	end
	local way = area > 0 and 1 or -1
	for i, at in ipairs(outline) do
		local before, after = (at - outline[(i - 2) % count + 1]).Unit, (outline[i % count + 1] - at).Unit
		local n1, n2 = v2(before.Y, -before.X) * way, v2(after.Y, -after.X) * way
		local middle = n1 + n2
		middle = middle.Magnitude > 0.05 and middle.Unit or n1
		list[i] = at + middle * (by / math.max(middle:Dot(n1), 0.42))
	end
	return list
end

-- Bevelled plate with a black frame around it: the outline of a comic.
local function inkFrame(shape, outline, ink, dark, half, map)
	local rows = {}
	for i, list in ipairs({ grown(outline, ink), grown(outline, -0.05) }) do -- only a frame: a bent plate would cut through it
		rows[i], rows[i + 2] = {}, {}
		for k, at in ipairs(list) do
			local front, back = v3(at.X, at.Y, half), v3(at.X, at.Y, -half)
			rows[i][k], rows[i + 2][k] = shape:point(map and map(front) or front), shape:point(map and map(back) or back)
		end
	end
	for k = 1, #outline do
		local j = k % #outline + 1
		for _, pair in ipairs({ { rows[1], rows[2] }, { rows[2], rows[1] }, { rows[3], rows[4] }, { rows[4], rows[3] }, { rows[1], rows[3] }, { rows[3], rows[1] } }) do
			shape:quad(pair[1][k], pair[1][j], pair[2][j], pair[2][k], dark)
		end
	end
end

local function inkPlate(shape, outline, ink, dark, o)
	inkFrame(shape, outline, ink, dark, o.thick * 0.3, o.map)
	shape:plate(outline, o)
end

local function disc(radius, count, center)
	local list = {}
	for i = 1, count do
		local angle = i / count * TAU
		list[i] = (center or Vector2.zero) + v2(cos(angle), sin(angle)) * radius
	end
	return list
end

-- Flat rings standing in the XY plane: { outer, inner, colour }, `z` apart.
local function rings(shape, center, count, list, z)
	for _, ring in ipairs(list) do
		for i = 1, count do
			local a, b = i / count * TAU, (i + 1) / count * TAU
			local p, q = v3(cos(a), sin(a), 0), v3(cos(b), sin(b), 0)
			local base = center + v3(0, 0, z or 0)
			shape:quad(shape:point(base + p * ring[1]), shape:point(base + q * ring[1]), shape:point(base + q * ring[2]), shape:point(base + p * ring[2]), ring[3])
		end
	end
end

-- Glowing crack over a surface: points with ink, colour and a white heart.
local function seam(shape, points, width, dark, main, white)
	Art.strand(shape, Art.polyline(points), function(t)
		return width * (0.45 + 0.55 * sin(math.pi * clamp(t, 0, 1)))
	end, #points - 1, 4, { { dark, 1.1, width * 0.5 }, { main, 1, 0 }, { white, 0.55, 0 } })
end

-- Flat drawing seen from above: nested outlines { grow, colour } of a polar curve.
local function polar(shape, reach, count, layers)
	for depth, layer in ipairs(layers) do
		local middle, rim = shape:point(UP * depth * 0.04), {}
		for i = 1, count do
			local angle = i / count * TAU
			rim[i] = shape:point(v3(sin(angle), 0, -cos(angle)) * math.max(reach(angle) + layer[1], 0.02) + UP * depth * 0.04)
		end
		for i = 1, count do
			shape:tri(middle, rim[i % count + 1], rim[i], layer[2])
		end
	end
end

---------------------------------------------------------------- what several skills use
-- 0 = in full view, 1 = hidden: the piece stands before my eyes, or between them and my hero.
local function veil(cast, at, reach)
	local eye = workspace.CurrentCamera.CFrame.Position
	local gap = (at - eye).Magnitude - reach
	local fade = 1 - clamp((gap - 3) / 4, 0, 1)
	if cast.own and cast.root then
		local way = cast.root.Position - eye
		way = v3(way.X, 0, way.Z)
		local flat = v3(at.X - eye.X, 0, at.Z - eye.Z)
		local along = way.Magnitude > 0.1 and flat:Dot(way) / way:Dot(way) or 1
		if along < 0.94 then
			local aside = (flat - way * math.max(along, 0)).Magnitude - reach
			fade = math.max(fade, 1 - clamp((aside - 0.4) / 1.6, 0, 1))
		end
	end
	return clamp(fade * 4 - 1.5, 0, 1) -- half faded pieces look dirty: a quick change
end

-- The Ward ends with its caster.
local function gone(cast)
	return cast.root ~= nil and not cast.root.Parent
end

local function feet(cast)
	return Art.floorOf(cast, Art.stand(cast).Position)
end

-- Point of the floor beside the caster: studs to the right and ahead of him.
local function beside(cast, right, ahead)
	return Art.floorOf(cast, (Art.stand(cast) * CFrame.new(right, 0, -ahead)).Position)
end

-- Pieces that go around the caster until `life` ends: at(i, age) -> radius, height, scale,
-- turn on the way (radians), tilt (degrees). They look outwards and fly off at the end.
local function orbit(cast, kinds, life, reach, at)
	show(cast, kinds, life, function(pieces)
		return function(age)
			if gone(cast) then
				return false
			end
			local ground = feet(cast)
			local out = clamp((age - life + 0.25) / 0.25, 0, 1)
			for i, piece in ipairs(pieces) do
				local radius, height, scale, turn, tilt = at(i, age)
				local frame = CFrame.new(ground) * CFrame.Angles(0, turn, 0) * CFrame.new(0, height + out * 2, -radius - out * 5) * CFrame.Angles(rad(tilt or 0), 0, 0)
				local size = type(scale) == "number" and scale or scale.X
				local hidden = veil(cast, frame.Position + UP * size * reach * 0.6, size * reach)
				place(piece, frame, scale, 1 - (1 - hidden) * (1 - out ^ 2))
			end
		end
	end)
end

-- Life coming back: lights fly from in front and beside him into his chest.
local function drink(cast, center, radius, count, seconds)
	local look = math.atan2(cast.look.X, cast.look.Z)
	for i = 1, math.max(3, Art.many(cast, count)) do
		task.delay(i * 0.035, function()
			if not cast.stopped then
				local angle = look + ((i * 3 % count + 0.5) / count - 0.5) * 3.8 + random:NextNumber(-0.15, 0.15)
				local from = center + v3(sin(angle) * radius, random:NextNumber(0.5, 4), cos(angle) * radius)
				Art.trace(cast, "wake", from, Art.stand(cast).Position + UP * 0.4, seconds, 0.36 * cast.big)
			end
		end)
	end
	cast.at(cast.contact + seconds + 0.3, function()
		if cast.root or cast.quiet then
			Energy.glint(Art.stand(cast).Position + UP * 0.5, cast.palette, { size = 4 * cast.big, time = 0.4 })
		end
	end)
end

-- Fire or sparks on points around a floor point.
local function around(ground, count, radius, turn)
	local list = {}
	for i = 1, count do
		local angle = (i / count + (turn or 0)) * TAU
		list[i] = ground + v3(sin(angle), 0, cos(angle)) * radius
	end
	return list
end

---------------------------------------------------------------- Muralha de Ferro
local IRON = { rgb(214, 226, 242), rgb(140, 160, 196), rgb(84, 98, 134), rgb(46, 54, 82) }

-- Tower shield 3 wide and 3.7 high, its foot at the origin, looking out along -Z.
Art.draw("tankTower", function(shape, p)
	local function bend(at)
		return v3(at.X, at.Y, at.Z + 0.08 * at.X * at.X)
	end
	local body = Art.mirrored({ v2(0, 0), v2(0.7, 0.12), v2(1.3, 0.5), v2(1.45, 0.9), v2(1.45, 3), v2(1.2, 3.42), v2(0.55, 3.3), v2(0, 3.7) })
	inkPlate(shape, body, 0.14, p.dark, { thick = 0.44, bevel = 0.1, trim = 0.2, edge = IRON[1], border = IRON[2], face = IRON[4], map = bend })
	for _, x in ipairs({ -0.62, 0.62 }) do -- planks of darker iron
		shape:plate({ v2(x - 0.26, 0.75), v2(x + 0.26, 0.75), v2(x + 0.26, 3), v2(x - 0.26, 3) }, { thick = 0.6, bevel = 0.08, edge = IRON[2], face = IRON[3], map = bend })
	end
	inkPlate(shape, { v2(-1.4, 1.62), v2(1.4, 1.62), v2(1.4, 2.12), v2(-1.4, 2.12) }, 0.07, p.dark, { thick = 0.78, bevel = 0.08, edge = p.white, face = p.main, map = bend })
	inkPlate(shape, { v2(-0.2, 0.25), v2(0.2, 0.25), v2(0.2, 3.4), v2(-0.2, 3.4) }, 0.07, p.dark, { thick = 0.84, bevel = 0.08, edge = p.white, face = p.main, map = bend })
	inkPlate(shape, disc(0.62, 12, v2(0, 1.87)), 0.1, p.dark, { thick = 1.04, bevel = 0.16, trim = 0.08, edge = IRON[1], border = p.dark, face = p.main })
	shape:plate({ v2(0, 1.5), v2(0.24, 1.87), v2(0, 2.24), v2(-0.24, 1.87) }, { thick = 1.16, bevel = 0.1, edge = p.white, face = p.white })
	for _, at in ipairs({ v2(-1.12, 0.85), v2(1.12, 0.85), v2(-1.12, 2.9), v2(1.12, 2.9) }) do -- rivets
		shape:plate(disc(0.13, 6, at), { thick = 0.76, bevel = 0.05, edge = p.dark, face = p.white, map = bend })
	end
end)

-- The shield is planted: six more fall around him, lock, and then guard him in a slow round.
Skills.RustySword = {
	energy = { "ring", "slabs", "glint" },
	pieces = { "tankTower" },
	play = function(cast)
		local skill, count = cast.skill, 6
		local kinds = table.create(count, "tankTower")
		local fall = 0.2
		cast.at(cast.contact - fall, function()
			local life = skill.Duration - cast.contact + fall
			orbit(cast, kinds, life, 2, function(i, age)
				local down = clamp(age / fall - i % 2 * 0.12, 0, 1) ^ 2
				local loose = Art.easeOut((age - fall - 0.75) / 0.4) -- the wall opens and starts to turn
				local size = (1.72 - 0.72 * loose) * cast.big * (0.6 + 0.4 * down)
				local bump = age < fall + 0.12 and sin(clamp((age - fall) / 0.12, 0, 1) * math.pi) * 0.4 or 0
				local height = (1 - down) * 13 - bump + loose * (1 + 0.25 * sin(age * 2.4 + i * 2))
				return (5.4 + 0.2 * loose) * cast.big, height, size, i / count * TAU + math.pi / count + math.max(age - fall - 0.75, 0) * 0.9 * loose, -4 - 6 * loose
			end)
		end)
		cast.at(cast.contact, function()
			local ground = feet(cast)
			Art.shake(cast, ground, 0.9, 60)
			Energy.slabs(ground, cast.palette, { radius = 6.6 * cast.big, count = Art.many(cast, 8), time = 1.1, size = 0.8 })
			Energy.ring(ground + UP * 0.5, cast.palette, { radius = 9 * cast.big, time = 0.4 })
			task.delay(0.08, Energy.ring, ground + UP * 0.5, cast.palette, { radius = skill.Taunt, time = 0.55 }) -- the taunt, to its real reach
			for i, at in ipairs(around(ground, 6, 5.6 * cast.big, 0.25 / 6)) do
				if i % 2 == 0 then
					Energy.glint(at + UP * 4, cast.palette, { size = 3, time = 0.3 })
				end
			end
			Art.dread(cast, ground, 11, 6)
		end)
	end,
}

---------------------------------------------------------------- Investida de Escudo
-- Heater shield with the head of a ram, looking along -Z, 5 studs high around the origin.
Art.draw("tankRam", function(shape, p)
	local function bend(at)
		return v3(at.X, at.Y, at.Z + 0.07 * at.X * at.X + 0.02 * at.Y * at.Y)
	end
	inkPlate(shape, Art.mirrored({ v2(0, -3), v2(1.1, -2.1), v2(2, -0.7), v2(2.3, 1), v2(2.2, 2.3), v2(1.1, 2.05), v2(0, 2.6) }), 0.17, p.dark, { thick = 0.5, bevel = 0.1, trim = 0.26, edge = p.white, border = p.main, face = IRON[4], map = bend })
	inkPlate(shape, Art.mirrored({ v2(0, -2.2), v2(0.85, -1.4), v2(1.45, -0.4), v2(1.6, 1.5), v2(0, 1.8) }), 0.06, p.dark, { thick = 0.6, bevel = 0.1, edge = IRON[2], face = IRON[3], map = bend })
	shape:at(CFrame.new(0, 0.2, -0.1) * CFrame.Angles(rad(-90), 0, 0), function(head) -- its +Y runs ahead, its +Z is up
		hulk(head, ngon(8), { { 0, 1.05, 1.05, 0, 0.1 }, { 0.8, 1, 0.95, 0, 0.2 }, { 1.5, 0.72, 0.7, 0, 0 }, { 2.3, 0.5, 0.5, 0, -0.34 }, { 2.7, 0.34, 0.34, 0, -0.42 } }, { rgb(172, 188, 218), IRON[2], IRON[2], IRON[3] }, { { 0.13, p.dark } }, function(row, side)
			return row == 4 and p.main or side > 2 and side < 6 and row < 4 and row > 0 and IRON[3] or nil
		end)
	end)
	for _, side in ipairs({ 1, -1 }) do
		shape:at(CFrame.identity, function(half)
			-- curled horn; drawn lying down, because a strand turns over where it runs straight up
			local flat = CFrame.Angles(rad(-90), 0, 0)
			half:at(flat:Inverse(), function(horn)
				Art.strand(horn, function(t)
					local angle, r = rad(165 - 430 * t), 1.3 - 0.8 * t
					return flat * v3(1.75 + cos(angle) * r, 0.75 + sin(angle) * r - 0.35 * t, -0.9 - 1.1 * t)
				end, function(t)
					t = clamp(t, 0, 1)
					return 0.5 * (1 - t) ^ 0.6 * (1 + 0.1 * sin(t * 60)) + 0.03
				end, 26, 7, { { p.dark, 1, 0.13 }, { p.deep, 1, 0 }, { p.main, 0.86, 0 }, { p.light, 0.6, 0 } })
			end)
			Art.strand(half, Art.bezier({ v3(0.52, 0.26, -2), v3(0.74, 0.36, -1.7), v3(0.94, 0.46, -1.2) }), function(t)
				return 0.15 * sin(math.pi * clamp(t, 0, 1)) ^ 0.7
			end, 6, 5, { { p.dark, 1, 0.08 }, { p.main, 1, 0.02 }, { p.white, 0.7, 0 } }) -- eye
		end, v3(side, 1, 1))
	end
end)

-- Air pushed aside by something that charges towards -Z: about 9 wide and 9 long.
Art.draw("tankPlow", function(shape, p)
	for _, side in ipairs({ 1, -1 }) do
		for i, row in ipairs({ { 2.4, 5.4, 8.6, 0.9 }, { 0.6, 4.6, 7.4, 0.8 }, { -1.2, 4.2, 8, 0.95 }, { -2.3, 2.4, 6, 0.6 } }) do
			local y, wide, long, fat = row[1], row[2], row[3], row[4]
			Art.thorn(shape, { v3(side * 1.1, y * 0.5, -2.4 + i * 0.1), v3(side * 3.4, y * 0.9, -1.8), v3(side * wide * 0.8, y, long * 0.5), v3(side * wide, y * 1.25, long) }, fat, { p.dark, i % 2 == 0 and p.rim or p.main, i % 2 == 0 and p.light or p.main, p.white }, 9)
		end
	end
end)

Skills.IronSword = {
	energy = { "impact", "cracks", "slabs", "ring", "glint" },
	pieces = { "tankRam", "tankPlow" },
	play = function(cast)
		local lead = Art.DASH_LEAD + 0.1 -- the shield grows while he still leans back
		local path = cast.target - cast.start
		cast.at(cast.contact - lead, function()
			show(cast, { "tankRam", "tankPlow" }, lead + 0.62, function(pieces)
				local came = 0
				return function(age)
					local t = clamp((age - 0.1) / Art.DASH_TIME, 0, 1)
					local far = path.Magnitude * t
					if cast.own and cast.root then -- my hero may have been stopped by a wall
						came = math.max(came, (cast.root.Position - cast.start):Dot(cast.look))
						far = came
					end
					local after = clamp((age - 0.1 - Art.DASH_TIME) / 0.28, 0, 1)
					local size = 1.4 * cast.big * overshoot(age / 0.12) * (1 + 0.35 * after)
					local center = cast.start + cast.look * (far + 3.8 + 1.4 * after) + UP * 1
					local frame = CFrame.lookAt(center, center + cast.look)
					place(pieces[1], frame, math.max(size, 0.02), after ^ 2)
					local gust = clamp((age - 0.1) / 0.08, 0.02, 1)
					place(pieces[2], frame * CFrame.new(0, -0.5, 0.3 - 3 * after), v3(0.95 * gust * cast.big, (0.95 - 0.5 * after) * gust, (1.25 + 0.3 * sin(age * 70) * (1 - after)) * gust), after)
				end
			end)
		end)
		cast.at(cast.contact - 0.1, Energy.slabs, Art.floorOf(cast, cast.start), cast.palette, { radius = 2.6, count = Art.many(cast, 4), time = 0.8, size = 0.7 })
		for i = 1, 3 do -- everything on the way is run over
			cast.at(cast.contact + (i - 1) * 0.05, function()
				local at = cast.start + path * (i / 3 - 0.06)
				Energy.cracks(Art.floorOf(cast, at), cast.palette, { radius = (i == 3 and 8 or 5.4) * cast.big, time = 1.3, slabs = Art.many(cast, i == 3 and 6 or 3), rocks = 0 })
				Art.blow(cast, at + UP * 0.8, i == 3 and 6.5 or 4, i == 3)
				if i == 3 then
					Art.shake(cast, at, 1, 60)
					Energy.ring(at + UP * 0.6, cast.palette, { radius = cast.skill.Width * 0.9, time = 0.34, normal = cast.look })
					Art.dread(cast, Art.floorOf(cast, at), 6, 4)
				end
			end)
		end
	end,
}

---------------------------------------------------------------- Brado da Guarda
local GOLD = { rgb(255, 250, 214), rgb(255, 214, 104), rgb(255, 156, 52), rgb(176, 78, 40) }

-- Head of a lion with its mane, looking along -Z, about 6 across; the jaw is apart.
Art.draw("tankLion", function(shape, p)
	local ink = { { 0.13, p.dark } }
	local fur = { GOLD[2], p.main, p.main, GOLD[4] }
	-- mane: { hairs, radius of their roots, length, how far they are blown back, width, z of the roots }
	for ring, row in ipairs({ { 17, 0.9, 2.9, 1.7, 0.56, -0.4 }, { 15, 1.05, 2.3, 0.5, 0.5, -0.4 }, { 11, 0.62, 2, 2.9, 0.66, 0.4 }, { 5, 0.15, 1.1, 3.4, 0.62, 0.6 } }) do
		for i = 1, row[1] do
			local angle = (i + ring * 0.5) / row[1] * TAU
			local out = v3(sin(angle), cos(angle), 0)
			local long = row[3] * (i % 2 == 0 and 1 or 0.78) * (out.Y < -0.3 and 1.12 or 1)
			local side = v3(out.Y, -out.X, 0) * 0.35
			Art.thorn(shape, { out * row[2] + v3(0, 0, row[6]), out * (row[2] + long * 0.35) + v3(0, 0, row[6] - 0.1), out * (row[2] + long * 0.6) + side + v3(0, 0, row[4] * 0.5), out * long + side * 1.6 + v3(0, 0, row[4]) }, row[5], ring % 2 == 1 and { p.dark, p.deep, rgb(206, 88, 30), p.main } or { p.dark, GOLD[4], p.main, GOLD[2] }, 6)
		end
	end
	shape:at(CFrame.Angles(rad(-90), 0, 0), function(head) -- its +Y runs ahead, its +Z is up
		hulk(head, ngon(10), { { -0.6, 0.8, 0.8 }, { 0, 1.32, 1.25 }, { 0.8, 1.2, 1.12, 0, 0.05 }, { 1.2, 0.9, 0.8, 0, -0.02 } }, fur, ink)
		hulk(head, BOX, { { 0.9, 0.66, 0.5, 0, -0.1 }, { 1.7, 0.6, 0.44, 0, -0.12 }, { 2.05, 0.42, 0.32, 0, -0.08 } }, { GOLD[1], GOLD[2], GOLD[2], GOLD[3] }, ink)
		hulk(head, ngon(6), { { 1.9, 0.3, 0.17, 0, 0.2 }, { 2.16, 0.24, 0.13, 0, 0.2 } }, { p.dark, p.dark, p.dark, p.dark }, {})
	end)
	for _, side in ipairs({ 1, -1 }) do
		shape:at(CFrame.identity, function(half)
			Art.thorn(half, { v3(0.95, 0.95, -0.1), v3(1.5, 1.7, -0.1), v3(1.35, 2.1, 0.1) }, 0.46, { p.dark, p.main, GOLD[1] }, 5) -- ear
			Art.thorn(half, { v3(0.16, 0.42, -1.55), v3(0.7, 0.72, -1.36), v3(1.3, 1.12, -0.7) }, 0.24, { p.dark, p.deep, p.main }, 6) -- brow
			Art.strand(half, Art.bezier({ v3(0.34, 0.3, -1.42), v3(0.62, 0.42, -1.3), v3(0.98, 0.6, -0.96) }), function(t)
				return 0.17 * sin(math.pi * clamp(t, 0, 1)) ^ 0.7
			end, 6, 6, { { p.dark, 1, 0.09 }, { p.rim, 1, 0.02 }, { p.white, 0.75, 0 } }) -- eye
			Art.thorn(half, { v3(0.42, -0.35, -1.8), v3(0.46, -0.7, -1.86), v3(0.38, -1.12, -1.7) }, 0.19, { p.dark, p.white }, 4) -- fang
			Art.thorn(half, { v3(0.5, -0.4, -1.3), v3(0.54, -0.6, -1.3), v3(0.5, -0.8, -1.25) }, 0.14, { p.dark, p.white }, 3)
		end, v3(side, 1, 1))
	end
end)
Art.draw("tankLionJaw", function(shape, p) -- hinge at the origin
	shape:at(CFrame.Angles(rad(-90), 0, 0), function(head)
		hulk(head, BOX, { { -0.1, 0.72, 0.24, 0, -0.1 }, { 0.9, 0.56, 0.2, 0, -0.06 }, { 1.4, 0.36, 0.16, 0, 0 } }, { p.deep, GOLD[2], GOLD[3], GOLD[4] }, { { 0.12, p.dark } })
	end)
	for i = -1, 1 do
		Art.thorn(shape, { v3(i * 0.34, -0.24, -0.9), v3(i * 0.44, -0.9, -0.8), v3(i * 0.3, -1.6 + math.abs(i) * 0.4, -0.2) }, 0.32, { p.dark, p.main, GOLD[2], GOLD[1] }, 5)
	end
	for _, side in ipairs({ 1, -1 }) do
		Art.thorn(shape, { v3(side * 0.32, 0.04, -1.2), v3(side * 0.38, 0.3, -1.24), v3(side * 0.32, 0.62, -1.14) }, 0.14, { p.dark, p.white }, 4)
	end
end)

-- Wave of a roar, standing in the XY plane, radius 1: broken arcs with ragged outer teeth.
Art.draw("tankRoar", function(shape, p)
	local count = 72
	for depth, layer in ipairs({ { 0.05, 0.05, p.dark }, { 0, 0, p.main }, { -0.05, 0.05, p.white }, { 0, 0, p.main }, { -0.05, 0.05, p.white } }) do
		for i = 0, count - 1 do
			if i % 12 < 9 then -- six arcs
				local function rim(k)
					local along = clamp((k % 12) / 9, 0, 1)
					along = k % 12 == 0 and k > i and 1 or along
					local fat = sin(math.pi * clamp(along, 0.04, 0.96)) ^ 0.6
					local tooth = k % 3 == 1 and 0.12 or 0
					local angle = k / count * TAU
					local ray = v3(cos(angle), sin(angle), 0)
					local z = v3(0, 0, ({ 0, 0.02, 0.04, -0.02, -0.04 })[depth])
					return shape:point(ray * (0.88 + (0.06 + tooth * 0.8) * fat + layer[1] * 0.7) + z), shape:point(ray * (0.88 - 0.08 * fat - layer[2] * 0.6 * (depth == 1 and 1 or -1)) + z)
				end
				local a, b = rim(i)
				local c, d = rim(i + 1)
				shape:quad(a, c, d, b, layer[3])
			end
		end
	end
end, { flat = true })

-- Crest of the guard, 2 wide, its middle at the origin, looking along -Z.
Art.draw("tankCrest", function(shape, p)
	inkPlate(shape, Art.mirrored({ v2(0, -1.5), v2(0.62, -1), v2(1.02, -0.2), v2(1.1, 0.95), v2(0.5, 0.82), v2(0, 1.05) }), 0.12, p.dark, { thick = 0.32, bevel = 0.07, trim = 0.13, edge = GOLD[1], border = GOLD[2], face = IRON[3] })
	inkPlate(shape, Art.mirrored({ v2(0, -0.95), v2(0.5, -0.42), v2(0.5, -0.02), v2(0, -0.5) }), 0.05, p.dark, { thick = 0.44, bevel = 0.05, edge = p.white, face = p.main })
	inkPlate(shape, Art.mirrored({ v2(0, -0.08), v2(0.56, -0.02), v2(0.66, 0.6), v2(0.34, 0.3), v2(0, 0.72) }), 0.05, p.dark, { thick = 0.46, bevel = 0.05, edge = p.white, face = GOLD[2] })
end)

Skills.SoldierSword = {
	energy = { "ring", "glint", "wisps", "cracks" },
	pieces = { "tankLion", "tankLionJaw", "tankRoar", "tankCrest" },
	play = function(cast)
		local skill = cast.skill
		local lead, life = 0.24, 1.35
		cast.at(cast.contact - lead, function() -- the head rises over him and opens its mouth on the hit
			show(cast, { "tankLion", "tankLionJaw" }, life, function(pieces)
				return function(age)
					local away = clamp((age - life + 0.25) / 0.25, 0, 1)
					local open = clamp((age - lead + 0.08) / 0.1, 0, 1) * (1 - clamp((age - life + 0.4) / 0.15, 0, 1))
					local size = 1.05 * cast.big * overshoot(age / 0.2) * (1 + 0.12 * open + 0.5 * away)
					local shiver = open * 0.07
					local frame = Art.stand(cast) * CFrame.new(sin(age * 90) * shiver, 5.6 + 1.2 * easeOut(age / 0.24) + cos(age * 77) * shiver, -1.4 - open * 0.8) * CFrame.Angles(rad(-4 + 16 * open), 0, 0)
					place(pieces[1], frame, size, away ^ 2)
					place(pieces[2], frame * CFrame.new(0, -0.34 * size, -0.35 * size) * CFrame.Angles(rad(-6 - 34 * open), 0, 0), size, away ^ 2)
				end
			end)
		end)
		for i = 0, 2 do -- three waves of sound
			cast.at(cast.contact + i * 0.16, function()
				local frame = Art.stand(cast) * CFrame.new(0, 6.2, -4)
				show(cast, { "tankRoar" }, 0.42, function(pieces)
					return function(age)
						local t = age / 0.42
						local wave, wide = frame * CFrame.new(0, -1.4 * t, -13 * easeOut(t)), (2 + 6.5 * easeOut(t)) * cast.big
						place(pieces[1], wave * CFrame.Angles(0, 0, i * 0.5 + t), v3(wide, wide, wide * 3), math.max(t ^ 3, veil(cast, wave.Position, wide)))
					end
				end)
				if i < 2 then
					Energy.ring(feet(cast) + UP * 0.5, cast.palette, { radius = skill.Taunt * (1 - i * 0.4), time = 0.5 })
				end
			end)
		end
		cast.at(cast.contact, function()
			local ground = feet(cast)
			Art.shake(cast, ground, 1.1, 60)
			Energy.cracks(ground, cast.palette, { radius = 7 * cast.big, time = 1.6, slabs = 0, rocks = 0 })
			Energy.wisps(cast.root or ground, cast.palette, { radius = 2.4, height = 7, count = Art.many(cast, 5), time = 1.6, drop = cast.root and cast.drop or 0 })
			Art.dread(cast, ground, 11, 6)
			-- two crests stay at his sides, like guards
			orbit(cast, { "tankCrest", "tankCrest" }, skill.Duration - cast.contact, 1.4, function(i, age)
				local near = overshoot((age - 0.15) / 0.3)
				local side = i == 1 and 1 or -1
				local look = math.atan2(-cast.look.X, -cast.look.Z)
				local pulse = 1 + 0.1 * math.max(0, sin(age * 4)) ^ 6
				return 8 - 4.2 * near, 3 + 0.3 * sin(age * 2.2 + i), math.max(near, 0.02) * 1.15 * cast.big * pulse, look + side * rad(68), 0
			end)
		end)
	end,
}

---------------------------------------------------------------- Mangual Giratório
-- Spiked ball, radius 1 without its spikes.
Art.draw("tankFlail", function(shape, p)
	Art.shells(shape, { { 1.17, p.dark } })
	Art.globe(shape, 1, function(at)
		return at.Y * 0.7 + math.noise(at.X * 1.7 + 4.1, at.Y * 1.7, at.Z * 1.7) * 0.5
	end, { { -0.3, p.deep }, { 0.36, p.main }, { 0.66, p.light }, { math.huge, p.white } }, false, 12)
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
		Art.thorn(shape, { out * 0.85, out * 1.4, out * 1.95 }, 0.34, { p.dark, rgb(214, 140, 40), p.rim, p.white }, 4)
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
						place(pieces[i + 4], frame, v3(wide, (0.6 + 0.25 * sin(age * 40 + i)) * easeOut(age / lead), wide), out ^ 0.6)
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
-- Crag of red rock in strata, 10 high, leaning to -Z.
Art.draw("tankCliff", function(shape, p)
	local rock = { rgb(255, 128, 104), rgb(222, 52, 56), rgb(156, 18, 44), rgb(86, 6, 34) }
	local bands = { [1] = { p.white, p.white, p.light, p.light }, [2] = { p.light, p.light, p.main, p.main } }
	local vein = { rgb(255, 176, 150), rgb(110, 12, 40), rgb(74, 4, 30), rgb(46, 2, 22) }
	local dice = Random.new(33)
	-- foot, then layers of rock with thin dark veins between them, up to a slanted edge
	local function crag(count, wide, tall, lean)
		local rows = { { -1, wide, wide * 0.85 }, { 0.5, wide * 0.97, wide * 0.8 }, { 1.1, wide * 0.86, wide * 0.7, 0, -lean * 0.06 } }
		local y = 1.1
		while y < tall * 0.8 do
			for _, step in ipairs({ dice:NextNumber(1.2, 2), 0.3 }) do
				y += step
				local t = y / tall
				table.insert(rows, { y, wide * (0.92 - 0.72 * t ^ 1.3) * dice:NextNumber(0.9, 1.12), wide * (0.74 - 0.56 * t ^ 1.3) * dice:NextNumber(0.9, 1.12), dice:NextNumber(-0.12, 0.12) * wide * 0.6, -lean * t ^ 1.4 })
			end
		end
		table.insert(rows, { tall, 0.12, 0.05, wide * 0.24, -lean * 1.15 })
		hulk(shape, ngon(count, 0.24), rows, rock, { { 0.2, p.dark } }, function(row, _, normal)
			return bands[row] and tone(bands[row], normal) or row > 3 and row % 2 == 0 and row < #rows - 1 and tone(vein, normal) or nil
		end)
	end
	crag(6, 2.5, 10, 2.6)
	shape:at(CFrame.new(1.8, 0, -0.9) * CFrame.Angles(0, 0.7, rad(-17)), function()
		crag(5, 1.5, 6.2, 1.2)
	end)
	shape:at(CFrame.new(-1.8, 0, -0.8) * CFrame.Angles(0, -0.8, rad(20)), function()
		crag(5, 1.3, 4.6, 0.8)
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
			Energy.cracks(ground, cast.palette, { radius = skill.Radius * 1.1, time = 2, slabs = 0, rocks = 0 })
			Energy.rocks(ground, cast.palette, { radius = 6, height = 5, count = Art.many(cast, 5), size = 0.8, time = 1.6, drop = 0 })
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
	local frame, x = { v2(-3.3, 0) }, -3.3
	local top = {}
	for i = -3, 3 do -- battlements: a narrow plate for each, so that the wall can bend
		local to, high = math.min(i * 1.1 + 0.55, 3.3), i % 2 ~= 0 and 5.2 or 4
		shape:plate({ v2(x, 0), v2(to, 0), v2(to, high), v2(x, high) }, { thick = 1.3, bevel = 0.05, edge = p.white, face = i % 2 ~= 0 and p.main or rgb(40, 150, 232), map = bend })
		table.insert(frame, v2(to, 0))
		table.insert(top, 1, v2(x, high))
		table.insert(top, 1, v2(to, high))
		x = to
	end
	for _, at in ipairs(top) do
		table.insert(frame, at)
	end
	inkFrame(shape, frame, 0.17, p.dark, 0.5, bend)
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
		local stay = 1.4 -- the fortress stands; then its walls shrink and go with him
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
						local tall = (cast.own and 0.7 or 0.92) * big * overshoot((age - 0.05 - i % 3 * 0.02) / 0.16) * (1 - sink)
						place(piece, frame, v3(0.95 * big, math.max(tall, 0.02), 0.95 * big), math.max(veil(cast, frame.Position + UP * 3, 1.4), Kit.isNear(frame.Position) and cast.own and 0.3 or 0))
					end
				end
			end)
			orbit(cast, table.create(count, "tankRampart"), skill.Duration - cast.contact, 2.4, function(i, age)
				local loose = easeOut((age - stay - i * 0.03) / 0.35)
				local up = overshoot((age - i % 2 * 0.03) / 0.16)
				local turn = (i - 0.5) / count * TAU + math.max(age - stay, 0) * 1.1 * loose
				local size = big * (1 - 0.62 * loose)
				return (8 - 3.6 * loose) * big, loose * (1.3 + 0.25 * sin(age * 2.6 + i * 2)), v3(size, size * math.max(up, 0.02) * (cast.own and 0.75 + 0.25 * loose or 1), size), turn, -6 * loose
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
local EMBER = { rgb(232, 112, 62), rgb(124, 44, 40), rgb(66, 20, 28), rgb(34, 10, 18) }

-- Gauntlet of black iron on fire inside, knuckles down at the origin, 7 high, thumb to +X.
Art.draw("tankFist", function(shape, p)
	local skins = { { 0.3, p.main }, { 0.17, p.dark } }
	hulk(shape, BOX, { { 0.25, 1.35, 1.1 }, { 0.7, 1.62, 1.35 }, { 2.4, 1.6, 1.3 }, { 2.9, 1.1, 1 }, { 3.5, 1.05, 0.95 } }, EMBER, skins)
	hulk(shape, ngon(10), { { 3.2, 1.45, 1.4 }, { 3.6, 1.85, 1.75 }, { 4.2, 1.7, 1.6 }, { 6.2, 2.15, 2.05 }, { 6.5, 2.45, 2.35 }, { 7, 2.3, 2.2 } }, EMBER, skins, function(row)
		return (row == 1 or row == 5) and p.main or row == 6 and EMBER[4] or nil
	end)
	for i = 1, 7 do -- the fire inside comes out of the cuff
		local angle = i / 7 * TAU
		local out = v3(sin(angle), 0, cos(angle)) * (i % 2 == 0 and 1.5 or 0.8)
		local tall = i % 2 == 0 and 2.6 or 4.2
		Art.thorn(shape, { out + UP * 6.6, out * 1.3 + UP * (6.8 + tall * 0.4), out * 0.7 + UP * (6.8 + tall * 0.7), out * 1.1 + UP * (6.8 + tall) }, 0.75, { p.deep, p.main, p.light, p.white }, 6)
	end
	for i = 0, 3 do -- fingers folded over the front
		local x = -1.2 + i * 0.8
		for _, joint in ipairs({ { 0.1, 1.05, -1.35 }, { 1.2, 1.95, -1.45 } }) do
			shape:at(CFrame.new(x, joint[1], joint[3]), function(half)
				hulk(half, BOX, { { 0, 0.34, 0.42 }, { 0.12, 0.38, 0.5 }, { joint[2] - joint[1] - 0.1, 0.38, 0.5 }, { joint[2] - joint[1], 0.3, 0.4 } }, { rgb(255, 150, 84), rgb(156, 60, 44), EMBER[3], EMBER[4] }, { { 0.13, p.main }, { 0.07, p.dark } })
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
	inkFrame(shape, grown(outline, 0.12), 0.12, p.main, 0.12, bend)
	inkFrame(shape, outline, 0.13, p.dark, 0.14, bend)
	for _, side in ipairs({ 1, -1 }) do -- in halves, so that it can bend
		shape:plate({ v2(0, -1.7), v2(side * 0.7, -1.2), v2(side * 1.5, -0.8), v2(side * 1.9, 0.2), v2(side * 1.7, 1.2), v2(side * 0.8, 0.95), v2(0, 1.35) }, { thick = 0.46, bevel = 0.12, trim = 0.12, edge = p.light, border = p.main, face = EMBER[3], map = bend })
		shape:plate({ v2(side * 0.12, -1), v2(side * 0.8, -0.5), v2(side * 1.2, 0.3), v2(side * 0.12, 0.7) }, { thick = 0.62, bevel = 0.14, edge = EMBER[1], face = EMBER[2], map = bend })
	end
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
	local steel = { p.light, rgb(128, 108, 255), p.main, p.deep }
	local gold = { rgb(255, 236, 110), rgb(255, 206, 50), rgb(232, 148, 30), rgb(140, 72, 40) }
	shape:at(CFrame.Angles(rad(-90), 0, 0), function(half) -- handle
		hulk(half, ngon(8), { { -1.2, 0.3 }, { -0.8, 0.75 }, { -0.1, 0.75 }, { 0.2, 0.42 }, { 5, 0.42 }, { 5.1, 0.62 }, { 5.7, 0.62 }, { 5.8, 0.42 }, { 11, 0.46 }, { 11.2, 0.85 }, { 13.4, 1.05 } }, { p.main, p.main, p.deep, p.deep }, { { 0.17, p.dark } }, function(row, _, normal)
			return row == 0 and p.rim or (row <= 3 or row == 6 or row >= 10) and tone(gold, normal) or nil
		end)
	end)
	shape:at(CFrame.new(0, 0, -16), function(head)
		hulk(head, BOX, { { -4, 2, 2 }, { -3.7, 2.6, 2.6 }, { -2.5, 2.6, 2.6 }, { -2.2, 2.1, 2.1 }, { -1.5, 1.85, 1.85 }, { 1.5, 1.85, 1.85 }, { 2.2, 2.1, 2.1 }, { 2.5, 2.6, 2.6 }, { 3.7, 2.6, 2.6 }, { 4, 2, 2 } }, steel, ink, function(row, _, normal)
			return (row == 2 or row == 8) and tone(gold, normal) or (row == 1 or row == 9) and p.light or nil
		end)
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
end, { solid = true })

Skills.StormCleaver = {
	energy = { "ring", "impact", "cracks", "slabs", "rocks", "glint" },
	pieces = { "tankHammer", "bolt1", "bolt2", "rune" },
	play = function(cast)
		local skill, big = cast.skill, cast.big
		local ground = Art.floorOf(cast, cast.target)
		local grip = Art.floorOf(cast, cast.start)
		local lead, stay = 0.28, 0.62
		cast.at(cast.contact - lead, function()
			Art.rune(cast, CFrame.new(ground + UP * 26) * CFrame.Angles(math.pi, 0, 0), 9 * big, lead + 0.45, 6) -- the sky opens
			show(cast, { "tankHammer" }, lead + stay + 0.25, function(pieces)
				-- swung from his right side by a giant that nobody sees
				local size = 1.3 * (0.8 + 0.2 * big)
				local hand = grip + cast.look:Cross(UP) * 6 + UP * 9 - cast.look * 1.5
				local reach = (ground + UP * 4 * size - hand).Magnitude / 16
				return function(age)
					local wind = easeOut(age / 0.14)
					local fall = clamp((age - 0.13) / (lead - 0.13), 0, 1) ^ 2.2
					local after = clamp((age - lead - stay) / 0.25, 0, 1)
					local bounce = sin(clamp((age - lead) / 0.12, 0, 1) * math.pi) * 3.5
					local tilt = (98 + 14 * wind) * (1 - fall) + bounce -- degrees above where it ends
					local fat = size * math.min(1, 0.3 + wind) * (1 - 0.9 * after)
					place(pieces[1], CFrame.lookAt(hand, ground + UP * 4 * size) * CFrame.Angles(rad(tilt), 0, 0), v3(fat, fat, reach * (0.4 + 0.6 * wind)), after)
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

---------------------------------------------------------------- Colapso
-- Broken black column, 10 high, its foot at the origin, purple light in the cracks.
Art.draw("tankObelisk", function(shape, p)
	local ramp = { rgb(150, 60, 210), rgb(62, 16, 100), rgb(36, 8, 62), rgb(18, 3, 34) }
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
					local around = (i + 0.5) / count * TAU
					-- those at my back would fall through my own eyes: they are left out
					list[i] = { piece = piece, away = cast.own and cos(around) < -0.1, angle = look + around, falls = lead + wave * skill.Interval, size = random:NextNumber(0.85, 1.25), spin = random:NextNumber(-3, 3) }
				end
				return function(age)
					local core = heart(age)
					for i, rock in ipairs(list) do
						local up = overshoot((age - i % 3 * 0.03) / 0.2)
						local gone1 = (age - rock.falls + 0.13) / 0.36 -- breaks loose just before the blow
						local base = CFrame.new(ground) * CFrame.Angles(0, rock.angle, 0) * CFrame.new(0, 0, -skill.Radius * 0.92)
						local size = rock.size * big
						if rock.away then
							place(rock.piece, base, 0.02, 1)
						elseif gone1 <= 0 then
							local fear = clamp(age / rock.falls, 0, 1)
							local frame = base * CFrame.new(0, -11 * size * (1 - up), 0) * CFrame.Angles(rad(8 * fear + sin(age * 50 + i) * 1.5 * fear), 0, rad(rock.spin * 2))
							place(rock.piece, frame, size, veil(cast, base.Position + UP * 3, 2))
						else -- topples and is dragged into the ball, end over end
							local t = clamp(gone1, 0, 1)
							local at = (base.Position + UP * 4 * size):Lerp(core, t ^ 1.7)
							local thin = size * math.max(1 - t ^ 1.6, 0.02)
							local frame = CFrame.new(at) * CFrame.Angles(0, rock.angle + t * 1.2, 0) * CFrame.Angles(rad(8 + 200 * t), 0, rock.spin * t * 0.4) * CFrame.new(0, -4 * thin, 0)
							place(rock.piece, frame, v3(thin, size * (1 + 0.5 * sin(math.pi * t)) * math.max(1 - t ^ 2.2, 0.02), thin), t >= 1 and 1 or veil(cast, at, 3))
						end
					end
				end
			end)
			local kinds = { "tankWeb", "tankPull", "hole" }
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
					local run = (age - lead) / skill.Interval % 1 -- closes on him with every blow
					local far = skill.Radius / 10 * (1.12 - 0.92 * run) * open
					place(pieces[2], CFrame.new(ground + UP * 0.6) * CFrame.Angles(0, age * 2, 0), v3(far, 1, far), run > 0.85 and (run - 0.85) / 0.15 or 0)
					local fed = clamp((age - lead) / (waves * skill.Interval), 0, 1)
					local swallow = (age - lead) % skill.Interval / skill.Interval
					local size = (1.1 + 1.5 * fed + 0.35 * (1 - swallow) * (age > lead and 1 or 0)) * open * big
					size *= age > life - 0.12 and 0.4 or 1
					place(pieces[3], CFrame.new(core), math.max(size, 0.02), veil(cast, core, size))
					for i = 4, #pieces do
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
			Energy.slabs(at, cast.palette, { radius = 11 - n * 1.4, count = Art.many(cast, 6), time = 0.6, size = 0.9 })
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
			Energy.cracks(at, cast.palette, { radius = skill.Radius, time = 1.4, slabs = 0, rocks = 0 })
			Energy.rocks(at, cast.palette, { radius = 5, height = 5, count = Art.many(cast, 6), size = 0.8, time = 1.4, drop = 0 })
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
	pieces = { "tankHalo", "tankPetal", "tankCurtain", "wake" },
	play = function(cast)
		local skill, big = cast.skill, cast.big
		local life = skill.Duration - 0.04
		-- the sun rises in front of him, stands behind his figure, then hangs over his head
		show(cast, { "tankHalo" }, life, function(pieces)
			return function(age)
				if gone(cast) then
					return false
				end
				local rise = overshoot((age - 0.04) / 0.28)
				local over = Art.easeOut((age - 1.15) / 0.55)
				local out = clamp((age - life + 0.3) / 0.3, 0, 1)
				local flash = math.max(0, 1 - math.abs(age - cast.contact) / 0.16)
				local stage = Art.stand(cast)
				local size = (5.8 * (1 - over) + 2.5 * over) * big * (1 + 0.16 * flash + 0.5 * out)
				local frame = stage * CFrame.new(0, -9 * (1 - rise) + 3.4 * (1 - over) + (8.2 + 0.25 * sin(age * 2)) * big * over, -5.5 * (1 - over)) * CFrame.Angles(rad(78 * over), 0, 0)
				local hidden = math.max(out, cast.own and age > 0.7 and 0.3 or 0)
				place(pieces[1], frame * CFrame.Angles(0, 0, age * 0.7), math.max(size, 0.02), hidden)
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
			Energy.cracks(ground, cast.palette, { radius = skill.Radius, time = 1.8, slabs = 0, rocks = 0 })
			Energy.slabs(ground, cast.palette, { radius = 8.4, count = Art.many(cast, 7), time = 1.2, size = 1 })
			Energy.ring(ground + UP * 0.6, cast.palette, { radius = skill.Radius * 1.05, time = 0.5 })
			task.delay(0.12, Energy.ring, ground + UP * 0.8, cast.palette, { radius = skill.Taunt, time = 0.6 })
			Energy.wisps(cast.root or ground, cast.palette, { radius = 2.6, height = 9, count = Art.many(cast, 4), time = 1.6, drop = cast.root and cast.drop or 0 })
			Art.dread(cast, ground, 14, 7)
			show(cast, table.create(5, "tankCurtain"), 1.35, function(pieces) -- the dawn itself burns the rest
				return function(age)
					local far = skill.Radius / 10 * (0.3 + 0.7 * easeOut(age / 0.32))
					local tall = 1.5 * big * overshoot(age / 0.3) * clamp((1.35 - age) / 0.5, 0.02, 1)
					for i, piece in ipairs(pieces) do
						local frame = CFrame.new(ground) * CFrame.Angles(0, i / 5 * TAU + 0.6 + age * (i % 2 == 0 and 0.5 or 0.25), 0)
						local middle = (frame * CFrame.new(0, 0, -10 * far)).Position
						place(piece, frame, v3(far, tall * (i % 2 == 0 and 1 or 0.8), far), math.max(0.36 + 0.64 * clamp((age - 0.85) / 0.5, 0, 1), veil(cast, middle, 11)))
					end
				end
			end)
			for i, at in ipairs(around(ground, Art.many(cast, 4), skill.Radius * 0.6, 0.1)) do
				task.delay(0.04 + i * 0.03, function()
					if not cast.stopped then
						Art.blow(cast, at + UP * 2, 4.5)
					end
				end)
			end
		end)
		cast.at(cast.contact + 0.45, drink, cast, cast.start, 14, 7, 0.4)
		cast.at(life - 0.1, function()
			Energy.ring(feet(cast) + UP, cast.palette, { radius = 10 * big, time = 0.4 })
		end)
	end,
}

---------------------------------------------------------------- Pisada do Dragão
-- Leg of a giant dragon, 10 high: the sole at the origin, the toes towards -Z.
Art.draw("tankLeg", function(shape, p)
	local scale = { rgb(255, 78, 48), p.main, rgb(166, 10, 26), rgb(86, 2, 24) }
	local belly = { p.white, p.light, rgb(224, 112, 30), rgb(170, 62, 24) }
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
		return tone(row % 2 == 1 and { scale[1], p.main, rgb(204, 14, 26), scale[3] } or { p.main, rgb(204, 14, 26), scale[3], scale[4] }, normal)
	end)
	for i = 1, 12 do -- it comes out of a cloud of fire
		local angle = i / 12 * TAU
		local out, tall = v3(sin(angle), 0, cos(angle)), i % 2 == 0 and 5.4 or 3.6
		Art.thorn(shape, { out * 2 + UP * 8.6, out * 3.1 + UP * 9.8, out * 2 + UP * (10 + tall * 0.6), out * 2.7 + UP * (10 + tall) }, 0.95, { p.dark, p.main, p.light, p.white }, 6)
	end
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
	for _, toe in ipairs({ { 0, 7.4, 0.24 }, { 0.62, 6.4, 0.26 }, { -0.62, 6.4, 0.26 }, { math.pi, 3.6, 0.3 } }) do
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
				Energy.cracks(at, cast.palette, { radius = great and skill.Radius or 14, time = great and 1.8 or 1.1, slabs = 0, rocks = Art.many(cast, great and 4 or 2) })
				Energy.slabs(at, cast.palette, { radius = 3.4 * size, count = Art.many(cast, great and 8 or 5), time = great and 1.6 or 0.8, size = great and 1.7 or 1.3 })
				Energy.ring(feet(cast) + UP * 0.6, cast.palette, { radius = skill.Radius * 1.05, time = 0.5 }) -- the real reach
				Energy.ring(at + UP * 1.4, cast.palette, { radius = 5 * size, time = 0.38 })
				local tongues = {}
				for i, point in ipairs(around(at, great and 5 or 3, 2.6 * size, n * 0.1)) do
					if (point - cast.start).Magnitude > 5.5 then
						table.insert(tongues, point)
					end
				end
				Art.blaze(cast, tongues, { radius = 1.4, height = great and 9 or 6, time = great and 1.4 or 0.7, count = 3 })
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
				local frame = origin * CFrame.new(-12 + sin(age * 60) * 0.15 * roar, 24 - 13.5 * come + 20 * leave ^ 2, -36 + 7 * roar) * CFrame.Angles(0, rad(196), 0) * CFrame.Angles(rad(-20 + 14 * roar), 0, 0)
				return frame, 4.6 * big, 0.15 + 0.85 * roar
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
		for side = 0, 1 do
			shape:at(CFrame.lookAt(a, a * 2) * CFrame.Angles(0, side * math.pi, 0), function(half)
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
	end
end)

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
	energy = { "ring", "impact", "slabs", "glint", "wisps" },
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
				place(pieces[1], CFrame.new(ground + UP * 0.14) * CFrame.Angles(0, age * 0.22, 0), v3(wide, 1, wide), (cast.own and 0.5 or 0.25) * clamp(age - 1, 0, 1))
				local size = 7.6 * big * math.max(grow, 0.02) * (1 + 0.03 * beat(age) + 0.35 * out)
				local clear = cast.own and 0.3 + 0.35 * clamp(age - 0.8, 0, 1) or 0.1
				place(pieces[2], CFrame.new(ground) * CFrame.Angles(0, age * 0.3, 0), size, clear + (1 - clear) * out)
				place(pieces[3], CFrame.new(ground) * CFrame.Angles(0, -age * 0.45 + 2, 0), size * 1.16, cast.own and 1 or 0.4 + 0.6 * out)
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
						local size = (near and 1.8 or 2.6) * big * (1 + 0.25 * push) * math.max(open, 0.02) * (1 - leave ^ 2)
						place(pieces[i], frame * CFrame.Angles(0, age * (near and 16 or -13), 0), math.max(size, 0.02), veil(cast, frame.Position, size))
					end
					for k = 1, 4 do -- light behind them
						local near = k <= 2
						local piece = pieces[inner + outer + k]
						local count = near and inner or outer
						local i = near and k * 2 or inner + k * 2 - 4
						local radius = (((near and 10.5 or 15.5) + (near and 2.5 or 4) * push) * open + 9 * leave ^ 2) / 10
						local angle = (near and 1 or -1) * (now * (near and 2.6 or 2)) + i / count * TAU
						local thin = 0.3 * math.max(1 - leave, 0.02)
						place(piece, CFrame.new(ground + UP * (near and 3.4 or 1.8)) * CFrame.Angles(0, angle, 0), v3(near and radius or -radius, thin, radius):Abs(), leave)
					end
				end
			end)
		end)
		cast.at(cast.contact, function()
			local ground = feet(cast)
			Art.thunder(cast, ground, 2)
			Energy.slabs(ground, cast.palette, { radius = 10 * big, count = Art.many(cast, 10), time = 1.3, size = 1.2 })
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
