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

-- Bevelled plate over a thinner black one: the outline of a comic.
local function inkPlate(shape, outline, ink, dark, o)
	shape:plate(grown(outline, ink), { thick = o.thick * 0.6, bevel = 0.02, face = dark, edge = dark, map = o.map })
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
			fade = math.max(fade, 1 - clamp((aside - 1) / 3, 0, 1))
		end
	end
	return fade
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

-- Life coming back: lights fly from around him into his chest.
local function drink(cast, center, radius, count, seconds)
	for i = 1, math.max(3, Art.many(cast, count)) do
		task.delay(i * 0.035, function()
			if not cast.stopped then
				local angle = i / count * TAU + random:NextNumber(-0.2, 0.2)
				local from = center + v3(sin(angle) * radius, random:NextNumber(0.5, 4), cos(angle) * radius)
				Art.trace(cast, "wake", from, Art.stand(cast).Position + UP * 0.4, seconds, 0.6 * cast.big)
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
		return v3(at.X, at.Y, at.Z + 0.13 * at.X * at.X)
	end
	local body = Art.mirrored({ v2(0, 0), v2(0.7, 0.12), v2(1.3, 0.5), v2(1.45, 0.9), v2(1.45, 3), v2(1.2, 3.42), v2(0.55, 3.3), v2(0, 3.7) })
	inkPlate(shape, body, 0.14, p.dark, { thick = 0.44, bevel = 0.1, trim = 0.2, edge = IRON[1], border = IRON[2], face = IRON[4], map = bend })
	for _, x in ipairs({ -0.62, 0.62 }) do -- planks of darker iron
		shape:plate({ v2(x - 0.26, 0.75), v2(x + 0.26, 0.75), v2(x + 0.26, 3), v2(x - 0.26, 3) }, { thick = 0.48, bevel = 0.08, edge = IRON[3], face = IRON[3], map = bend })
	end
	inkPlate(shape, { v2(-1.4, 1.62), v2(1.4, 1.62), v2(1.4, 2.12), v2(-1.4, 2.12) }, 0.07, p.dark, { thick = 0.56, bevel = 0.08, edge = p.white, face = p.main, map = bend })
	inkPlate(shape, { v2(-0.2, 0.25), v2(0.2, 0.25), v2(0.2, 3.4), v2(-0.2, 3.4) }, 0.07, p.dark, { thick = 0.6, bevel = 0.08, edge = p.white, face = p.main, map = bend })
	inkPlate(shape, disc(0.62, 12, v2(0, 1.87)), 0.1, p.dark, { thick = 0.86, bevel = 0.16, trim = 0.08, edge = IRON[1], border = p.dark, face = p.main })
	shape:plate({ v2(0, 1.5), v2(0.24, 1.87), v2(0, 2.24), v2(-0.24, 1.87) }, { thick = 1, bevel = 0.1, edge = p.white, face = p.white })
	for _, at in ipairs({ v2(-1.12, 0.85), v2(1.12, 0.85), v2(-1.12, 2.9), v2(1.12, 2.9) }) do -- rivets
		shape:plate(disc(0.13, 6, at), { thick = 0.62, bevel = 0.05, edge = p.dark, face = p.white, map = bend })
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
		return v3(at.X, at.Y, at.Z + 0.12 * at.X * at.X + 0.04 * at.Y * at.Y)
	end
	inkPlate(shape, Art.mirrored({ v2(0, -3), v2(1.1, -2.1), v2(2, -0.7), v2(2.3, 1), v2(2.2, 2.3), v2(1.1, 2.05), v2(0, 2.6) }), 0.17, p.dark, { thick = 0.5, bevel = 0.1, trim = 0.26, edge = p.white, border = p.main, face = IRON[4], map = bend })
	inkPlate(shape, Art.mirrored({ v2(0, -2.2), v2(0.85, -1.4), v2(1.45, -0.4), v2(1.6, 1.5), v2(0, 1.8) }), 0.06, p.dark, { thick = 0.6, bevel = 0.1, edge = IRON[2], face = IRON[3], map = bend })
	shape:at(CFrame.new(0, 0.2, -0.1) * CFrame.Angles(rad(-90), 0, 0), function(head) -- its +Y runs ahead, its +Z is up
		hulk(head, ngon(8), { { 0, 1.05, 1.05, 0, 0.1 }, { 0.8, 1, 0.95, 0, 0.2 }, { 1.5, 0.72, 0.7, 0, 0 }, { 2.3, 0.5, 0.5, 0, -0.34 }, { 2.7, 0.34, 0.34, 0, -0.42 } }, IRON, { { 0.13, p.dark } }, function(row, side)
			return row == 4 and p.main or side > 2 and side < 6 and row < 4 and row > 0 and IRON[3] or nil
		end)
	end)
	for _, side in ipairs({ 1, -1 }) do
		shape:at(CFrame.identity, function(half)
			Art.strand(half, function(t) -- curled horn
				local angle, r = -0.2 + t * TAU * 1.18, 1.35 - 0.85 * t
				return v3(0.75 + 1.5 * t ^ 0.8, 0.5 + cos(angle) * r - 0.4 * t, -0.7 + sin(angle) * r)
			end, function(t)
				t = clamp(t, 0, 1)
				return 0.56 * (1 - t) ^ 0.6 * (1 + 0.1 * sin(t * 60)) + 0.03
			end, 26, 7, { { p.dark, 1, 0.13 }, { p.deep, 1, 0 }, { p.main, 0.86, 0 }, { p.light, 0.6, 0 } })
			Art.strand(half, Art.bezier({ v3(0.42, 0.62, -1.5), v3(0.66, 0.74, -1.2), v3(0.9, 0.86, -0.7) }), function(t)
				return 0.17 * sin(math.pi * clamp(t, 0, 1)) ^ 0.7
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
					local size = 1.15 * cast.big * overshoot(age / 0.12) * (1 + 0.35 * after)
					local center = cast.start + cast.look * (far + 3.4 + 1.2 * after) + UP * 0.7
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
	for ring, row in ipairs({ { 17, 0.9, 2.9, 1.7, 0.56 }, { 15, 1.05, 2.3, 0.5, 0.5 } }) do -- mane, the far row first
		for i = 1, row[1] do
			local angle = (i + ring * 0.5) / row[1] * TAU
			local out = v3(sin(angle), cos(angle), 0)
			local long = row[3] * (i % 2 == 0 and 1 or 0.78) * (out.Y < -0.3 and 1.12 or 1)
			local side = v3(out.Y, -out.X, 0) * 0.35
			Art.thorn(shape, { out * row[2] + v3(0, 0, -0.4), out * (row[2] + long * 0.35) + v3(0, 0, -0.5), out * (row[2] + long * 0.6) + side + v3(0, 0, row[4] * 0.5), out * long + side * 1.6 + v3(0, 0, row[4]) }, row[5], ring == 1 and { p.dark, p.deep, rgb(206, 88, 30), p.main } or { p.dark, p.main, GOLD[2], GOLD[1] }, 6)
		end
	end
	shape:at(CFrame.Angles(rad(-90), 0, 0), function(head) -- its +Y runs ahead, its +Z is up
		hulk(head, ngon(10), { { -0.8, 0.9, 0.9 }, { 0, 1.32, 1.25 }, { 0.8, 1.2, 1.12, 0, 0.05 }, { 1.2, 0.9, 0.8, 0, -0.02 } }, GOLD, ink)
		hulk(head, BOX, { { 0.9, 0.66, 0.5, 0, -0.1 }, { 1.7, 0.6, 0.44, 0, -0.12 }, { 2.05, 0.42, 0.32, 0, -0.08 } }, { GOLD[1], GOLD[1], GOLD[2], GOLD[3] }, ink)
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
	for depth, layer in ipairs({ { 0.05, 0.05, p.dark }, { 0, 0, p.main }, { -0.05, 0.05, p.white } }) do
		for i = 0, count - 1 do
			if i % 12 < 9 then -- six arcs
				local function rim(k)
					local along = clamp((k % 12) / 9, 0, 1)
					along = k % 12 == 0 and k > i and 1 or along
					local fat = sin(math.pi * clamp(along, 0.04, 0.96)) ^ 0.6
					local tooth = k % 3 == 1 and 0.12 or 0
					local angle = k / count * TAU
					local ray = v3(cos(angle), sin(angle), 0)
					local z = v3(0, 0, depth * 0.01)
					return shape:point(ray * (0.86 + (0.1 + tooth) * fat + layer[1]) + z), shape:point(ray * (0.86 - 0.12 * fat - layer[2] * (depth == 1 and 1 or -1)) + z)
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
						place(pieces[1], frame * CFrame.new(0, -1.4 * t, -13 * easeOut(t)) * CFrame.Angles(0, 0, i * 0.5 + t), v3(1, 1, 3) * (2 + 6.5 * easeOut(t)) * cast.big, t ^ 3)
					end
				end)
				Energy.ring(feet(cast) + UP * 0.5, cast.palette, { radius = skill.Taunt * (1 - i * 0.22), time = 0.5 })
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
