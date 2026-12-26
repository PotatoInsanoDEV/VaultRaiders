--!optimize 2
-- Drawings of the Warrior's skills, one entry per id of WeaponSkills. The tools and how to
-- write one are in the header of Kit. A skill without an entry gets the simple effect of
-- its Kind from SkillFx. The first half draws the pieces, the second half moves them.

local Client = script.Parent.Parent
local Kit = require(Client:WaitForChild("VfxKit"))
local Energy = require(Client:WaitForChild("Energy"))
local Art = require(script.Parent:WaitForChild("Kit"))

local v2, v3 = Vector2.new, Vector3.new
local sin, cos, rad, clamp = math.sin, math.cos, math.rad, math.clamp
local TAU = math.pi * 2
local UP = Vector3.yAxis
local random = Kit.Random
local place, easeOut, overshoot = Art.place, Art.easeOut, Art.overshoot

local Skills = {}

---------------------------------------------------------------- tools of the pieces
-- Triangle that looks away from `inner`, or towards it when `inside`.
local function face(shape, a, b, c, color, inner, inside)
	local out = (b - a):Cross(c - a):Dot((a + b + c) / 3 - inner) > 0
	if out == (inside == true) then
		b, c = c, b
	end
	shape:tri(shape:point(a), shape:point(b), shape:point(c), color)
end

-- Long four-sided crystal from point to point, widest at `middle` (0..1), with a black
-- outline of `ink` studs. `flat` makes it thinner towards `normal`.
local function shard(shape, from, to, width, colors, dark, ink, middle, normal, flat)
	local along = (to - from).Unit
	normal = normal or math.abs(along.Y) > 0.9 and Vector3.xAxis or UP
	local side = along:Cross(normal).Unit
	local out = side:Cross(along)
	for _, skin in ipairs({ { ink, true }, { 0, false } }) do
		local grow, inside = skin[1], skin[2]
		local low, high = from - along * grow * 2, to + along * grow * 3
		local heart = from:Lerp(to, middle or 0.4)
		local rim = {}
		for i = 0, 3 do
			local wide = (i % 2 == 0 and width or width * (flat or 1)) / 2 + grow
			rim[i] = heart + (i % 2 == 0 and side or out) * (i < 2 and wide or -wide)
		end
		for i = 0, 3 do
			local a, b = rim[i], rim[(i + 1) % 4]
			face(shape, low, a, b, inside and dark or colors[i % 2 + 1], heart, inside)
			face(shape, high, a, b, inside and dark or colors[(i + 1) % 2 + #colors - 1], heart, inside)
		end
	end
end

-- Tongue of fire or blood: wide foot, needle tip, bands from the outline to the core.
local function tongue(shape, points, width, colors, steps)
	local layers = {}
	for i, color in ipairs(colors) do
		layers[i] = { color, ({ 1.3, 1, 0.7, 0.4 })[i], i == 1 and 0.05 or 0 }
	end
	Art.strand(shape, Art.bezier(points), function(t)
		t = clamp(t, 0, 1)
		return width * (1 - t) ^ 1.05 * (0.72 + 0.6 * sin(math.pi * math.min(t * 1.7, 1)))
	end, steps or 9, 6, layers)
end

-- Crescent in the XZ plane, its middle towards -Z when from = -to. `bands` from the outer
-- edge to the inner one: { colour, up to this share of the width, how ragged }.
-- { radius, width, thick, from, to (degrees), peak = 1, power = 0.8, rise = 0 (climbs by),
--   shrink = 0 (its end comes nearer by), seed, steps = 44, bands }
local function crescent(shape, o)
	local steps, bands = o.steps or 44, o.bands
	local jag = Art.ragged(Random.new(o.seed or 1), steps)
	for _, side in ipairs({ 1, -1 }) do
		local previous
		for i = 0, steps do
			local t = i / steps
			local angle = rad(o.from + (o.to - o.from) * t)
			local wide = o.width * sin(math.pi * clamp(t, 0.001, 0.999) ^ (o.peak or 1)) ^ (o.power or 0.8)
			local row = {}
			for b = 0, #bands do
				local share = b == 0 and 0 or bands[b][2] - (bands[b][3] or 0) * jag[i]
				local r = o.radius - (o.shrink or 0) * t - wide * share
				local fat = o.thick * wide / o.width * 4 * clamp(share, 0, 1) * (1 - clamp(share, 0, 1))
				row[b] = shape:point(v3(sin(angle) * r, (o.rise or 0) * t + side * fat, -cos(angle) * r))
			end
			for b = 1, previous and #bands or 0 do
				if side == 1 then
					shape:quad(previous[b - 1], previous[b], row[b], row[b - 1], bands[b][1])
				else
					shape:quad(row[b - 1], row[b], previous[b], previous[b - 1], bands[b][1])
				end
			end
			previous = row
		end
	end
end

-- Flat kite on the floor, skins on top of each other: { colour, grow }.
local function kite(shape, from, to, width, middle, height, skins)
	local along = (to - from).Unit
	local side = v3(-along.Z, 0, along.X)
	for i, skin in ipairs(skins) do
		local grow, lift = skin[2], UP * (height + i * 0.05)
		local heart = from:Lerp(to, middle)
		local a, c = from - along * grow * 1.6 + lift, to + along * grow * 2.6 + lift
		local b, d = heart + side * (width / 2 + grow) + lift, heart - side * (width / 2 + grow) + lift
		shape:quad(shape:point(a), shape:point(d), shape:point(c), shape:point(b), skin[1])
	end
end

-- Ragged glowing cut in the floor, 10 long towards -Z and about 1 to each side.
local function scar(shape, layers, seed, steps)
	local dice = Random.new(seed)
	local left, right = {}, {}
	for i = 0, steps do
		left[i], right[i] = dice:NextNumber(0.45, 1), dice:NextNumber(0.45, 1)
	end
	for index, layer in ipairs(layers) do
		local previous
		for i = 0, steps do
			local t = i / steps
			local wide = layer[2] * math.min(1, t * 7 + 0.15, (1 - t) * 7)
			local row = { shape:point(v3(-left[i] * wide, index * 0.04, -10 * t)), shape:point(v3(right[i] * wide, index * 0.04, -10 * t)) }
			if previous then
				shape:quad(previous[1], previous[2], row[2], row[1], layer[1])
			end
			previous = row
		end
	end
end

---------------------------------------------------------------- steel
-- Ghost of a blade that thrusts: point at -10, four wings of steel behind it.
Art.draw("warriorEstoc", function(shape, p)
	shard(shape, v3(0, 0, 1), v3(0, 0, -10), 2.3, { p.white, p.light }, p.dark, 0.16, 0.34, UP, 0.62)
	for i = 0, 3 do
		local out = CFrame.Angles(0, 0, rad(45 + i * 90)) * UP
		shard(shape, out * 0.8 + v3(0, 0, -5), out * 2.6 + v3(0, 0, 4.4), 1.15, { p.light, p.main }, p.dark, 0.13, 0.5, out:Cross(Vector3.zAxis), 0.4)
	end
end, { solid = true })
Art.draw("warriorScar", function(shape, p)
	scar(shape, { { p.dark, 1.25 }, { p.main, 0.86 }, { p.light, 0.6 }, { p.white, 0.36 } }, 5, 26)
end, { flat = true })
-- Three arms of wind that climb around the hero, radius 10, open in the middle.
Art.draw("warriorGale", function(shape, p)
	for i = 0, 2 do
		local bands = { { p.dark, 0.09 }, { p.white, 0.26, 0.04 }, { p.light, 0.52, 0.12 }, { p.rim, 0.76, 0.18 }, { p.dark, 1, 0.3 } }
		crescent(shape, { radius = 10, width = 2.7, thick = 0.4, from = i * 120, to = i * 120 + 138, peak = 1.6, rise = 1.5, shrink = 1.4, seed = i + 3, steps = 26, bands = bands })
		crescent(shape, { radius = 7.4, width = 0.5, thick = 0.1, from = i * 120 + 50, to = i * 120 + 128, rise = 0.8, seed = i + 9, steps = 12, bands = { { p.main, 0.6 }, { p.dark, 1 } } })
	end
end)

---------------------------------------------------------------- sapphire and blood
-- Half moon, radius 10, with a golden back and a jewel in the middle.
Art.draw("warriorMoon", function(shape, p)
	crescent(shape, { radius = 10, width = 5, thick = 0.9, from = -112, to = 112, power = 0.9, seed = 4, steps = 60, bands = {
		{ p.dark, 0.05 }, { p.white, 0.3, 0.03 }, { p.light, 0.46, 0.08 }, { p.main, 0.68, 0.12 }, { p.deep, 0.84, 0.06 }, { p.rim, 0.93 }, { p.dark, 1 },
	} })
	for i = -3, 3 do -- golden thorns inside the bow
		local turn = CFrame.Angles(0, -i * rad(23), 0)
		local long = 3.6 - math.abs(i) * 0.5
		shard(shape, turn * v3(0, 0, -5.9 - math.abs(i) * 0.35), turn * v3(0, 0, -5.7 + long * 0.75), 0.85, { p.white, p.rim }, p.dark, 0.14, 0.3)
	end
	shard(shape, v3(0, 0, -8.9), v3(0, 0, -4.4), 1.9, { p.white, p.light }, p.dark, 0.2, 0.45)
end)
-- Crown of blood thrown up around a point, radius 10 at its lips.
Art.draw("warriorCrown", function(shape, p)
	local dice = Random.new(21)
	crescent(shape, { radius = 9.4, width = 3.4, thick = 0.9, from = 0, to = 360, power = 0, steps = 60, seed = 8, bands = { { p.dark, 0.1 }, { p.main, 0.34 }, { p.light, 0.52, 0.1 }, { p.main, 0.7, 0.14 }, { p.dark, 1, 0.3 } } })
	for i = 0, 17 do
		local angle = (i + dice:NextNumber(-0.25, 0.25)) / 18 * TAU
		local out, side = v3(sin(angle), 0, -cos(angle)), v3(cos(angle), 0, sin(angle))
		local tall = (i % 3 == 0 and 6.4 or i % 3 == 1 and 4.2 or 2.8) * dice:NextNumber(0.85, 1.15)
		tongue(shape, { out * 7.4 - UP * 0.5, out * 9.8 + UP * tall * 0.3, out * 10.8 + UP * tall * 0.9 + side * 1.2, out * 9 + UP * tall * 1.2 + side * 3 }, 1.35, { p.dark, p.deep, p.main, p.light }, 9)
		if i % 3 == 0 then -- a drop leaves the lip
			local at = out * 9.6 + UP * (tall * 1.2 + 1) + side * 3.6
			shard(shape, at - UP * 0.5, at + UP * 0.9 + side * 0.3, 0.75, { p.light, p.main }, p.dark, 0.12, 0.35)
		end
	end
end)
-- Drop with a long tail, head at the origin, 10 long towards +Z.
Art.draw("warriorDrop", function(shape, p)
	Art.strand(shape, function(t)
		return v3(0, 0, 10 - 10 * t)
	end, function(t)
		t = clamp(t, 0, 1)
		return t ^ 1.6 * math.sqrt(math.max(0, 1 - clamp((t - 0.86) / 0.14, 0, 1) ^ 2))
	end, 16, 7, { { p.dark, 1, 0.22 }, { p.deep, 1, 0.06 }, { p.main, 0.9, 0 }, { p.light, 0.55, 0 }, { p.white, 0.3, 0 } })
end)

---------------------------------------------------------------- ice
-- Snowflake of frost over the floor, radius 10.
Art.draw("warriorFlake", function(shape, p)
	local skins = { { p.dark, 0.24 }, { p.main, 0.08 }, { p.light, -0.08 }, { p.white, -0.24 } }
	for i = 0, 5 do
		shape:at(CFrame.Angles(0, i / 6 * TAU, 0), function(arm)
			kite(arm, v3(0, 0, 0), v3(0, 0, -9.6), 1.1, 0.5, 0, skins)
			for _, twig in ipairs({ { 3.4, 2.6 }, { 5.4, 3 }, { 7.4, 1.7 } }) do
				for _, side in ipairs({ 1, -1 }) do
					kite(arm, v3(0, 0, -twig[1]), v3(side * twig[2] * 0.82, 0, -twig[1] - twig[2] * 0.7), 0.8, 0.45, 0.01, skins)
				end
			end
		end)
		shape:at(CFrame.Angles(0, (i + 0.5) / 6 * TAU, 0), function(arm)
			kite(arm, v3(0, 0, -1), v3(0, 0, -4.6), 0.9, 0.5, 0, skins)
			kite(arm, v3(0, 0, -7.4), v3(0, 0, -9.4), 0.8, 0.5, 0, skins)
		end)
	end
end, { flat = true })

---------------------------------------------------------------- fire
-- Wall of flames, 10 long towards -Z and about 10 high, licking back to +Z.
Art.draw("warriorWall", function(shape, p)
	local dice = Random.new(33)
	for i = 0, 8 do
		local z, tall = -0.5 - i * 1.12, (i % 2 == 0 and 9.6 or 5.6) * dice:NextNumber(0.8, 1.05)
		local x, lean = dice:NextNumber(-0.5, 0.5), dice:NextNumber(0.4, 1.3)
		tongue(shape, { v3(x, -1.4, z), v3(x * 2, tall * 0.35, z - 1.8), v3(-x, tall * 0.7, z + 2.4 * lean), v3(x, tall * 1.1, z + 1.6 * lean) }, i % 2 == 0 and 1.5 or 1.1, { p.dark, p.deep, p.main, p.light }, 10)
	end
end)
-- Fire around somebody who runs towards -Z: tongues from a ring in front to 10 behind.
Art.draw("warriorFlare", function(shape, p)
	local dice = Random.new(17)
	for i = 0, 10 do
		local angle = i / 11 * TAU
		local out, long = v3(sin(angle), cos(angle), 0), i % 2 == 0 and 10 or 6.4
		long *= dice:NextNumber(0.85, 1.05)
		local side = v3(out.Y, -out.X, 0) * 1.1
		tongue(shape, { out * 0.7 - v3(0, 0, 3.6), out * 3.8 + v3(0, 0, -1.8), out * 2.8 + side * 1.4 + v3(0, 0, long * 0.5), out * 2.6 - side + v3(0, 0, long) }, 1.05, { p.dark, p.deep, p.main, p.light }, 10)
	end
end)

---------------------------------------------------------------- lightning
-- The sign of the thunder: point at the origin, 10 high, flat towards +Z and -Z.
Art.draw("warriorZap", function(shape, p)
	local function sign(g)
		return { v2(0, -g * 3), v2(2.3 + g * 1.5, 5.1 + g), v2(0.75 + g, 5 + g), v2(2 + g * 1.6, 10 + g), v2(-0.2 - g * 0.6, 10.4 + g), v2(-1.9 - g * 1.4, 4.2 - g), v2(-0.3 - g, 4.3 - g) }
	end
	shape:plate(sign(0.42), { thick = 0.3, bevel = 0.04, face = p.dark, edge = p.dark })
	shape:plate(sign(0.22), { thick = 0.5, bevel = 0.06, face = p.rim, edge = p.rim })
	shape:plate(sign(0), { thick = 0.9, bevel = 0.16, trim = 0.3, edge = p.white, border = p.main, face = p.light })
end)

---------------------------------------------------------------- void
-- Tear in the air: lens in the XY plane, 10 high and about 3 wide, a night inside.
Art.draw("warriorRift", function(shape, p)
	local dice, ROWS = Random.new(52), 22
	local jag = { Art.ragged(dice, ROWS), Art.ragged(dice, ROWS) }
	for _, front in ipairs({ 1, -1 }) do
		for index, layer in ipairs({ { p.dark, 0.34, 1.5 }, { p.rim, 0.2, 1.15 }, { p.dark, 0.1, 0.8 }, { p.main, 0.06, 0.45 }, { p.white, -0.08, 0.16 }, { p.light, -0.2, 0.06 }, { p.deep, -0.3, 0 }, { p.dark, -0.5, -0.12 } }) do
			local previous
			for i = 0, ROWS do
				local t = i / ROWS
				local wide = 1.35 * sin(math.pi * t) ^ 1.25
				local bend = 0.35 * sin(t * 9)
				local row, z = {}, front * index * 0.03
				for side = 1, 2 do
					local reach = math.max(wide * (index > 5 and 1 + layer[2] or 1) + (index <= 5 and layer[2] or 0) * math.min(1, wide * 2) + layer[3] * jag[side][i] * wide * 0.7, 0)
					row[side] = shape:point(v3(bend + (side == 1 and -reach or reach), (t * 10 - 5) * (1 + math.max(layer[2], 0) * 0.3), z))
				end
				if previous then
					if front == 1 then
						shape:quad(previous[1], previous[2], row[2], row[1], layer[1])
					else
						shape:quad(previous[2], previous[1], row[1], row[2], layer[1])
					end
				end
				previous = row
			end
		end
		for _ = 1, 9 do -- stars of the other side
			local y = dice:NextNumber(-2.8, 2.8)
			local at = v3(0.35 * sin((y + 5) * 0.9) + dice:NextNumber(-0.4, 0.4), y, front * 0.3)
			local r = dice:NextNumber(0.06, 0.16)
			local a, b, c, d = shape:point(at - UP * r * 2), shape:point(at + Vector3.xAxis * r), shape:point(at + UP * r * 2), shape:point(at - Vector3.xAxis * r)
			if front == 1 then
				shape:quad(a, b, c, d, p.white)
			else
				shape:quad(d, c, b, a, p.white)
			end
		end
	end
end)
-- Splinters of broken space around the tear, in the XY plane, radius about 10.
Art.draw("warriorSplinters", function(shape, p)
	local dice = Random.new(77)
	for i = 0, 15 do
		local angle = (i + dice:NextNumber(-0.3, 0.3)) / 16 * TAU
		local out = v3(sin(angle) * 0.72, cos(angle), dice:NextNumber(-0.2, 0.2)).Unit
		local from = dice:NextNumber(3, 5) + math.abs(out.Y) * 2
		local long = dice:NextNumber(1.4, 3.6)
		shard(shape, out * from, out * (from + long), long * 0.42, i % 3 == 0 and { p.rim, p.light } or { p.main, p.deep }, p.dark, 0.13, 0.36, Vector3.zAxis, 0.35)
	end
end)

---------------------------------------------------------------- sun
-- Seal of the sun on the floor, radius 10: straight and curved rays around two circles.
Art.draw("warriorDial", function(shape, p)
	Art.inked(shape, p, Art.circle(5.5, 44), 0.7, true)
	Art.inked(shape, p, Art.circle(4.2, 36), 0.36, true)
	Art.inked(shape, p, Art.polygram(4.2, 8, 3), 0.26, true)
	for i = 0, 15 do
		local turn = CFrame.Angles(0, i / 16 * TAU, 0)
		local long = i % 2 == 0 and 9.7 or 7.9
		kite(shape, turn * v3(0, 0, -6), turn * v3(i % 2 == 0 and 0 or 0.7, 0, -long), 1.35, 0.3, 0, { { p.dark, 0.22 }, { p.main, 0.04 }, { p.light, -0.16 }, { p.white, -0.36 } })
	end
end, { flat = true })
-- Burst of blades of light over the floor, radius 10.
Art.draw("warriorRays", function(shape, p)
	local dice = Random.new(8)
	for i = 0, 25 do
		local y = 0.04 + 0.96 * (i + 0.5) / 26
		local angle, wide = i * 2.39996, math.sqrt(1 - y * y)
		local out = v3(cos(angle) * wide, y, sin(angle) * wide)
		local long = i % 2 == 0 and 10 or 7
		shard(shape, out * 2.4, out * long * dice:NextNumber(0.86, 1.08), 1.05, i % 3 == 0 and { p.white, p.main } or { p.white, p.light }, p.deep, 0.16, 0.3)
	end
end)

---------------------------------------------------------------- dragon
-- Neck of the great dragon in the YZ plane: out of the floor at the origin, back, and
-- over to the front. The head goes on NECK_END. About 11 high.
local NECK = Art.bezier({ v3(0, -5, 1), v3(0, 3, 4.6), v3(0, 9, 6.6), v3(0, 13.4, 1.6), v3(0, 10.6, -3) })
local NECK_END = CFrame.new(0, 10.75, -2.7) * CFrame.Angles(rad(-20), 0, 0)
Art.draw("warriorNeck", function(shape, p)
	local ROWS, SIDES = 30, 10
	local across = Vector3.xAxis
	for _, skin in ipairs({ { 0.16, true }, { 0, false } }) do
		local grow, inside = skin[1], skin[2]
		local previous
		for i = 0, ROWS do
			local t = i / ROWS
			local along = (NECK(t + 0.01) - NECK(t - 0.01)).Unit
			local back = across:Cross(along) -- away from the belly
			local r = (2.1 - 0.95 * t) * (1 + (i % 2) * 0.07) + grow -- scales overlap like rings
			local row = {}
			for k = 0, SIDES - 1 do
				local angle = (k + 0.5) / SIDES * TAU
				row[k] = shape:point(NECK(t) + across * sin(angle) * r * 0.86 + back * cos(angle) * r)
			end
			for k = 0, previous and SIDES - 1 or -1 do
				local j = (k + 1) % SIDES
				local far = math.min((k + 1) % SIDES, SIDES - 1 - k) -- 0 on the crest, 4 or 5 on the belly
				local color = inside and p.dark or far >= 4 and (i % 2 == 0 and p.rim or p.light) or far == 0 and p.deep or i % 2 == 0 and p.main or far >= 3 and p.deep or p.main:Lerp(p.deep, 0.35)
				if inside then
					shape:quad(previous[j], previous[k], row[k], row[j], color)
				else
					shape:quad(previous[k], previous[j], row[j], row[k], color)
				end
			end
			previous = row
		end
	end
	for i = 5, 27, 2 do -- crest
		local t = i / ROWS
		local along = (NECK(t + 0.01) - NECK(t - 0.01)).Unit
		local back = across:Cross(along)
		local root, long = NECK(t) + back * (1.9 - 0.95 * t), i % 4 == 1 and 2.5 or 1.7
		Art.thorn(shape, { root, root + back * long * 0.7 + along * 0.2, root + back * long - along * 1.3 }, 0.5, { p.dark, p.main, p.light, p.rim }, 6)
	end
end)

---------------------------------------------------------------- stars
-- Sword of a star: point at the origin, 10 high, flat towards +Z and -Z.
Art.draw("warriorStarSword", function(shape, p)
	local function blade(g)
		return Art.mirrored({ v2(0, -g * 3), v2(0.66 + g, 1.6), v2(0.46 + g, 3.6), v2(0.8 + g, 6.4 + g) })
	end
	shape:plate(blade(0.14), { thick = 0.26, bevel = 0.04, face = p.dark, edge = p.dark })
	shape:plate(blade(0), { thick = 0.44, bevel = 0.16, trim = 0.08, edge = p.white, border = p.main, face = p.light })
	local function star(g) -- guard: a star of four long points
		local list = {}
		for i = 0, 7 do
			local angle, r = i / 8 * TAU, i % 2 == 1 and 0.62 + g * 0.7 or (i % 4 == 0 and 1.75 or 2) + g * 1.8
			list[i + 1] = v2(sin(angle) * r, 7 + cos(angle) * r)
		end
		return list
	end
	shape:plate(star(0.14), { thick = 0.4, bevel = 0.04, face = p.dark, edge = p.dark })
	shape:plate(star(0), { thick = 0.72, bevel = 0.18, trim = 0.1, edge = p.rim, border = p.rim, face = p.white })
	shape:plate(Art.mirrored({ v2(0, 8.2), v2(0.17, 8.2), v2(0.14, 9.5), v2(0, 10.2) }), { thick = 0.36, bevel = 0.06, face = p.deep, edge = p.main })
end)
-- Circle of the sky, radius 10: twelve signs and the lines of a constellation.
Art.draw("warriorZodiac", function(shape, p)
	Art.inked(shape, p, Art.circle(9.7, 64), 0.5, true)
	Art.inked(shape, p, Art.circle(7.2, 48), 0.3, true)
	Art.inked(shape, p, Art.polygram(7.2, 12, 5), 0.2, true)
	for i = 0, 11 do
		local turn = CFrame.Angles(0, i / 12 * TAU, 0)
		local center, big = turn * v3(0, 0, -8.45), i % 3 == 0 and 1.15 or 0.7
		for _, arm in ipairs({ 0, 1 }) do -- four-point star
			local way = turn * (arm == 0 and v3(0, 0, big) or v3(big * 0.7, 0, 0))
			kite(shape, center - way, center + way, 0.5 * big, 0.5, 0.12, { { p.dark, 0.1 }, { i % 3 == 0 and p.rim or p.light, 0 }, { p.white, -0.1 } })
		end
	end
end, { flat = true })

---------------------------------------------------------------- tools of the skills
local function frameOf(cast, point) -- on a floor point, looking ahead
	return CFrame.lookAt(point, point + cast.look)
end

-- Where the hero is in a Dash: where(age since the start) -> root position, studs done.
-- Stays at the end of the run even when he walks on. Without a hero it follows the plan.
local function runner(cast)
	local far = 0
	return function(age)
		if age < Art.DASH_TIME + 0.06 then
			local gone = cast.root and cast.root.Parent and (cast.root.Position - cast.start):Dot(cast.look)
			far = math.max(far, gone or easeOut(age / Art.DASH_TIME) * (cast.target - cast.start).Magnitude)
		end
		return cast.start + cast.look * far, far
	end
end

-- Lower in front of the camera: share of the height left at this place.
local function lowered(position)
	return clamp((Kit.viewDistance(position) - 5) / 15, 0.18, 1)
end

-- Glint that never covers the screen.
local function spark(cast, position, size, time)
	if Kit.viewDistance(position) > 13 then
		Energy.glint(position, cast.palette, { size = Art.fit(position, size), time = time })
	end
end

-- Burst of a hit like Art.blow, with fewer pieces (streaks, one glint), for skills that
-- strike many times. `ring` adds the ring.
local function strike(cast, position, size, streaks, ring)
	if cast.stopped then
		return
	end
	size = Art.fit(position, size * cast.big * clamp(Kit.viewDistance(position) / 24, 1, 1.6))
	position = v3(position.X, math.max(position.Y, cast.start.Y - cast.drop + size * 0.55), position.Z)
	Energy.impact(position, cast.palette, { size = size, streaks = Art.many(cast, streaks), glints = streaks > 3 and Art.many(cast, 1) or 0, ring = ring == true })
end

-- Cut that runs along the floor behind a moving point: far(age) = studs from the start.
local function groundCut(cast, life, width, far)
	Art.show(cast, { "warriorScar" }, life, function(pieces)
		local frame = frameOf(cast, Art.floorOf(cast, cast.start) + UP * 0.1)
		return function(age)
			local thin = clamp((life - age) / 0.35, 0.02, 1)
			place(pieces[1], frame, v3(width * thin, 1, math.max(far(age), 0.2) / 10))
		end
	end)
end

---------------------------------------------------------------- common
-- Investida Sísmica: leap, colossal vertical crescent, quake.
Skills.RustySword = {
	energy = { "ring", "slabs", "slash", "cracks", "rocks", "impact" },
	pieces = { "fang" },
	play = function(cast)
		local radius = cast.skill.Radius
		local ground = Art.floorOf(cast, cast.start)
		Energy.ring(ground + UP * 0.4, cast.palette, { radius = 6 * cast.big, time = 0.32 })
		cast.at(cast.contact - 0.14, function()
			Art.slash(cast, 80, -1, 13, { turn = 30, right = 6, high = 4, time = 0.5 })
		end)
		cast.hits(function()
			ground = Art.floorOf(cast, Art.stand(cast).Position)
			Art.thunder(cast, ground, 1.4)
			Energy.cracks(ground, cast.palette, { radius = radius * 1.1 * cast.big, time = 1.2, slabs = 0, rocks = 0 })
			Energy.slabs(ground, cast.palette, { radius = radius * 0.62, count = Art.many(cast, 7), time = 1, size = 0.72 * cast.big })
			Energy.ring(ground + UP * 0.8, cast.palette, { radius = radius * 1.1 * cast.big, time = 0.5 })
			strike(cast, ground + cast.look * 4 + UP * 3, 6, 5)
			Art.fangs(cast, ground, radius * 0.86, 7, 6 * cast.big, 1.1)
			Art.dread(cast, ground, radius, 8)
		end)
	end,
}

-- Estocada de Ferro: the ghost of a blade runs ahead of the hero through rings of air.
Skills.IronSword = {
	energy = { "ring", "impact" },
	pieces = { "warriorEstoc", "warriorScar", "wake" },
	play = function(cast)
		local width = cast.skill.Width
		local go = cast.contact - Art.DASH_LEAD
		cast.at(0.05, function() -- the point gathers light beside the hip
			local at = (Art.stand(cast) * CFrame.new(1.5, -0.4, -1.4)).Position
			Energy.ring(at, cast.palette, { radius = 2.6, time = 0.24, normal = cast.look })
			Energy.glint(at, cast.palette, { size = 3.4, time = go - 0.05 })
		end)
		cast.at(go, function()
			local where, life = runner(cast), 0.62
			Art.show(cast, { "warriorEstoc", "wake", "wake" }, life, function(pieces)
				local spread = width * 0.5 * cast.big
				return function(age)
					local at = where(age)
					local gone = clamp((age - 0.3) / (life - 0.3), 0, 1) -- then the thrust flies on
					local size = 1.35 * cast.big * overshoot(age / 0.1)
					local frame = frameOf(cast, at + UP * 0.3 + cast.look * (1.5 + 5 * easeOut(gone)))
					place(pieces[1], frame * CFrame.Angles(0, 0, age * 5), v3(size * (1 - gone), size * (1 - gone), size * (1 + gone * 0.7)))
					for i = 2, 3 do -- cut air on both sides
						local side = i == 2 and 1 or -1
						local long = clamp((at - cast.start).Magnitude / 10, 0.05, 1.6) * (1 - gone)
						place(pieces[i], frame * CFrame.new(side * spread, -0.5, 2 + long * 10), v3(0.5 * (1 - gone) + 0.01, 0.5 * (1 - gone) + 0.01, long + 0.01))
					end
				end
			end)
			local follow = runner(cast)
			groundCut(cast, 1, 0.62 * cast.big, function(age)
				return select(2, follow(age))
			end)
			for i = 1, 3 do
				task.delay(i * 0.055, function()
					Energy.ring(where(0.05) - cast.look + UP * 0.4, cast.palette, { radius = (2.6 + i * 0.8) * cast.big, time = 0.36, normal = cast.look })
				end)
			end
		end)
		cast.hits(function()
			Art.shake(cast, cast.target, 0.7, 50)
			for i = 1, 3 do
				task.delay((i - 1) * 0.045, strike, cast, cast.start:Lerp(cast.target, i / 3 - 0.06) + UP * 0.6, 3.6 + i * 0.5, i + 1)
			end
			Art.dread(cast, Art.floorOf(cast, cast.target), 6, 4)
		end)
	end,
}

-- Redemoinho de Aço: two belts of wind turn around him, every tick one bright cut more.
Skills.SoldierSword = {
	energy = { "ring", "slash", "glint" },
	pieces = { "warriorGale" },
	play = function(cast)
		local radius = cast.skill.Radius * cast.big
		local begin = cast.contact - 0.18
		cast.at(begin, function()
			local life = cast.last - begin + 0.34
			Art.show(cast, { "warriorGale", "warriorGale" }, life, function(pieces)
				return function(age)
					local ground = Art.floorOf(cast, Art.stand(cast).Position)
					local open, out = overshoot(age / 0.2), clamp((life - age) / 0.26, 0, 1)
					local wide = radius / 10 * open * (1 + 0.35 * (1 - out))
					for i, piece in ipairs(pieces) do
						local size = wide * (i == 1 and 1 or 0.66)
						local high = i == 1 and 0.7 or 3.4 + 0.3 * sin(age * 9)
						place(piece, CFrame.new(ground + UP * high) * CFrame.Angles(rad(i == 1 and 0 or 5) * sin(age * 7), -age * (i == 1 and 15 or 19) + i, 0), v3(size, math.max(1.2 * open * out, 0.02), size), clamp(1 - out * 2.5, 0, 1))
					end
				end
			end)
		end)
		cast.hits(function(n)
			local tilt = n % 2 == 0 and -10 or 10
			Art.slash(cast, tilt, 1, cast.skill.Radius * 0.96, { turn = n * 95 - 95, dip = 4, high = -0.4, time = 0.32 })
			Energy.ring(Art.floorOf(cast, Art.stand(cast).Position) + UP * 0.3, cast.palette, { radius = radius, time = 0.3 })
			for i = 1, Art.many(cast, 2) do -- sparks on the edge
				local angle = n * 1.7 + i * math.pi
				spark(cast, Art.stand(cast).Position + v3(sin(angle), 0.1, cos(angle)) * radius * 0.85, 2)
			end
			Art.shake(cast, cast.start, n == cast.skill.Ticks and 0.7 or 0.35, 40)
			Art.dread(cast, Art.floorOf(cast, Art.stand(cast).Position), radius, 2)
		end, 0.05)
	end,
}

---------------------------------------------------------------- rare
-- Lâmina Crescente: the cut of the slam stands up as a half moon and opens the floor.
Skills.KnightBlade = {
	energy = { "ring", "slash", "impact", "slabs" },
	pieces = { "warriorMoon", "warriorScar" },
	play = function(cast)
		local width, range = cast.skill.Width * cast.big, cast.skill.Range
		local fly, lead = 0.34, 0.1
		Energy.ring(Art.floorOf(cast, cast.start) + UP * 0.4, cast.palette, { radius = 5, time = 0.3 })
		cast.at(cast.contact - lead, function()
			Art.slash(cast, 74, -1, 7, { turn = 20, right = 2.4, high = 2, time = 0.24 })
			local life = fly + 0.24
			Art.show(cast, { "warriorMoon", "warriorMoon", "warriorMoon" }, life, function(pieces)
				local floor = frameOf(cast, Art.floorOf(cast, cast.start))
				return function(age)
					for i, piece in ipairs(pieces) do -- two lights follow the moon
						local t = clamp((age - (i - 1) * 0.045) / fly, 0, 1)
						local out = clamp((age - (i - 1) * 0.03 - fly) / (life - fly), 0, 1)
						local grow = overshoot((age - (i - 1) * 0.045) / 0.12)
						local size = width / 12.5 * (1 - (i - 1) * 0.17) * math.max(grow, 0.02) * (1 + out * 0.35)
						-- upright and leaning, so that its bow is seen from behind
						local frame = floor * CFrame.new(0, 2 + size * 2.4, -2 - (range - 2) * t) * CFrame.Angles(0, 0, rad(-16)) * CFrame.Angles(rad(62), 0, 0)
						place(piece, frame, v3(size, size * (1 - out) + 0.01, size), math.max(out, (i - 1) * 0.36))
					end
				end
			end)
			groundCut(cast, 1.25, 1.5 * cast.big, function(age)
				return range * clamp(age / fly, 0, 1)
			end)
		end)
		cast.hits(function()
			Art.thunder(cast, cast.start + cast.look * 6, 1.1)
			for i = 0, 3 do
				task.delay(i * 0.06, function()
					local at = cast.start + cast.look * range * (0.2 + i * 0.25)
					Energy.slabs(Art.floorOf(cast, at), cast.palette, { radius = 3.4, count = Art.many(cast, 3), time = 0.9, size = 0.9 })
					strike(cast, at + UP + cast.look:Cross(UP) * (i % 2 - 0.5) * 3, 4.6, i == 3 and 6 or 3, i == 3)
				end)
			end
			Art.dread(cast, Art.floorOf(cast, cast.target), 6, 5)
		end)
	end,
}

-- Sede de Redcliff: a crown of blood breaks out all around, then its drops come back to him.
Skills.RedcliffSword = {
	energy = { "ring", "slash", "impact", "cracks", "glint" },
	pieces = { "warriorCrown", "warriorDrop" },
	play = function(cast)
		local grow = cast.awake and 1.1 or 1 -- it already reaches the camera
		local radius = cast.skill.Radius * grow
		cast.at(cast.contact - 0.1, function()
			Art.slash(cast, 6, 1, radius / cast.big, { turn = 0, dip = 3, time = 0.42 })
			Art.slash(cast, -6, 1, radius / cast.big, { turn = 180, dip = 3, time = 0.42 })
		end)
		cast.hits(function()
			local ground = Art.floorOf(cast, Art.stand(cast).Position)
			Art.thunder(cast, ground, 1.2)
			Energy.cracks(ground, cast.palette, { radius = radius, time = 1.15, slabs = 0, rocks = 0 })
			Energy.ring(ground + UP * 0.6, cast.palette, { radius = radius * 1.1, time = 0.45 })
			for i = 1, 3 do
				local angle = i / 3 * TAU + 0.5
				strike(cast, ground + v3(sin(angle), 0, cos(angle)) * radius * 0.62 + UP * 2.4, 3.8, 4)
			end
			Art.show(cast, { "warriorCrown" }, 0.66, function(pieces)
				local turn = random:NextNumber(0, TAU)
				return function(age)
					local wide = radius / 10 * (0.35 + 0.56 * easeOut(age / 0.24))
					local tall = overshoot(age / 0.2) * (1 - clamp((age - 0.36) / 0.3, 0, 1) ^ 2) * 0.62 * cast.big
					place(pieces[1], CFrame.new(ground) * CFrame.Angles(0, turn + age * 0.8, 0), v3(wide, math.max(tall, 0.02), wide))
				end
			end)
			-- the drink: drops rise in a spiral and end in his chest
			local kinds = table.create(math.max(5, Art.many(cast, 14)), "warriorDrop")
			task.delay(0.3, Art.show, cast, kinds, 0.86, function(pieces)
				local list = {}
				for i in ipairs(pieces) do
					list[i] = { angle = i / #pieces * TAU, delay = i % 5 * 0.06, high = random:NextNumber(2.5, 6), far = radius * random:NextNumber(0.75, 1) }
				end
				return function(age)
					local heart = Art.stand(cast).Position + UP * 0.4
					for i, piece in ipairs(pieces) do
						local one = list[i]
						local t = clamp((age - one.delay) / 0.56, 0, 1)
						local function at(s)
							local far = one.far * (1 - s ^ 1.7)
							local angle = one.angle + s * 1.9
							return heart + v3(sin(angle) * far, one.high * sin(math.pi * s ^ 0.8) * (1 - s * 0.4) - (1 - s) * 2.6, cos(angle) * far)
						end
						local size = 0.5 * math.min(1, t * 6) * (t >= 1 and 0.01 or 1) + 0.01
						place(piece, CFrame.lookAt(at(t), at(t + 0.03)), v3(size, size, size * 0.72))
					end
				end
			end)
			task.delay(0.86, function()
				if not cast.stopped then
					local heart = Art.stand(cast).Position + UP * 0.4
					Energy.ring(heart, cast.palette, { radius = 4.4 * cast.big, time = 0.36 })
					Energy.glint(heart + UP * 2.8, cast.palette, { size = 4 })
				end
			end)
			Art.dread(cast, ground, radius, 6)
		end)
	end,
}

-- Prisão Glacial: a snowflake opens on the floor and three waves of crystals end in a cage.
Skills.FrostFang = {
	energy = { "ring", "impact", "glint" },
	pieces = { "warriorFlake", "ice", "lance" },
	play = function(cast)
		local radius = cast.skill.Radius * cast.big
		local ground = Art.floorOf(cast, cast.start)
		cast.at(0.06, function() -- cold gathers below the leap
			Energy.ring(ground + UP * 0.4, cast.palette, { radius = 5, time = 0.3 })
		end)
		cast.at(cast.contact - 0.05, function()
			ground = Art.floorOf(cast, Art.stand(cast).Position)
			Art.show(cast, { "warriorFlake" }, 1.24, function(pieces)
				return function(age)
					local wide = radius * 1.04 / 10 * easeOut(age / 0.2) * clamp((1.24 - age) / 0.25, 0.01, 1)
					place(pieces[1], frameOf(cast, ground + UP * 0.1), v3(wide, 1, wide))
				end
			end)
		end)
		cast.hits(function()
			Art.thunder(cast, ground, 1.4)
			Energy.ring(ground + UP * 0.8, cast.palette, { radius = radius * 1.12, time = 0.5 })
			Art.blow(cast, ground + cast.look * 4 + UP * 2.4, 5.4)
			local kinds, list = {}, {}
			for wave, ring in ipairs({ { 6, 0.36, 3 }, { 9, 0.68, 5 }, { 12, 1, 9.4 } }) do
				local count = math.max(4, Art.many(cast, ring[1]))
				for i = 1, count do
					table.insert(kinds, "ice")
					table.insert(list, { angle = (i + wave * 0.5 + random:NextNumber(-0.14, 0.14)) / count * TAU, far = radius * ring[2], tall = ring[3] * random:NextNumber(0.84, 1.14) * (i % 2 == 0 and 1 or 0.74), delay = (wave - 1) * 0.055, wave = wave })
				end
			end
			local life = 1.02
			Art.show(cast, kinds, life, function(pieces)
				for _, one in ipairs(list) do
					local base = frameOf(cast, ground) * CFrame.Angles(0, one.angle, 0) * CFrame.new(0, 0, -one.far)
					one.tall = math.max(one.tall * lowered(base.Position), 1.2) * cast.big
					-- the cage bends over the prey, the others point outwards
					one.base = base * CFrame.Angles(rad(one.wave == 3 and 20 or -24), random:NextNumber(0, TAU), 0)
				end
				return function(age)
					for i, one in ipairs(list) do
						local up = overshoot((age - one.delay) / 0.13)
						local out = clamp((age - life + 0.16) / 0.16, 0, 1)
						local wide = one.tall * (one.wave == 3 and 0.085 or 0.13) * (1 - out)
						place(pieces[i], one.base * CFrame.new(0, -one.tall * (1.05 - up), 0), v3(wide + 0.01, one.tall / 10 * math.max(up, 0.02), wide + 0.01))
					end
				end
			end)
			task.delay(life - 0.12, function() -- the cage breaks
				if cast.stopped then
					return
				end
				for i = 1, Art.many(cast, 5) do
					local angle = i / 5 * TAU
					spark(cast, ground + v3(sin(angle), 0, cos(angle)) * radius + UP * 4, 3.4)
				end
				Art.show(cast, table.create(math.max(4, Art.many(cast, 9)), "lance"), 0.32, function(pieces)
					local ways = {}
					for i in ipairs(pieces) do
						local angle = (i + random:NextNumber(-0.3, 0.3)) / #pieces * TAU
						ways[i] = { from = ground + v3(sin(angle), 0, cos(angle)) * radius + UP * 3, go = v3(sin(angle) * 7, random:NextNumber(3, 9), cos(angle) * 7), turn = random:NextNumber(0, TAU) }
					end
					return function(age)
						local t = age / 0.32
						for i, piece in ipairs(pieces) do
							local way, size = ways[i], 0.2 * (1 - t) + 0.01
							place(piece, CFrame.new(way.from + way.go * easeOut(t) - UP * 9 * t * t) * CFrame.Angles(way.turn + age * 14, way.turn, age * 9), size)
						end
					end
				end)
			end)
			Art.dread(cast, ground, radius, 6)
		end)
	end,
}

---------------------------------------------------------------- epic
-- Rastro Infernal: he runs inside a comet and two walls of fire close the road behind him.
Skills.FlameEdge = {
	energy = { "ring", "impact", "flames", "slash", "rocks" },
	pieces = { "warriorFlare", "warriorWall", "warriorScar" },
	play = function(cast)
		local width, range = cast.skill.Width * cast.big, cast.skill.Range
		local go = cast.contact - Art.DASH_LEAD
		local ground = Art.floorOf(cast, cast.start)
		Energy.flames(ground, cast.palette, { style = "body", radius = 2.2, height = 3.4, count = Art.many(cast, 6), time = go, drop = 0 })
		cast.at(go - 0.1, function()
			Energy.ring(ground + UP * 0.5, cast.palette, { radius = 6, time = 0.3 })
		end)
		cast.at(go, function()
			local where = runner(cast)
			local life = 0.6
			Art.show(cast, { "warriorFlare", "warriorFlare" }, life, function(pieces)
				return function(age)
					local at = where(age)
					local out = clamp((age - 0.28) / (life - 0.28), 0, 1)
					for i, piece in ipairs(pieces) do
						local size = (i == 1 and 1.12 or 0.8) * cast.big * overshoot(age / 0.1 + 0.2) * (1 - out)
						place(piece, frameOf(cast, at + cast.look * (1 + out * 9)) * CFrame.Angles(0, 0, (i == 1 and 7 or -9) * age + i), v3(size, size, size * (1.1 + out)) + Vector3.one * 0.01)
					end
				end
			end)
			-- road: a burning cut and three pieces of wall on each side, lit as he passes
			local follow = runner(cast)
			local burn = 1.36
			local kinds = { "warriorScar" }
			for _ = 1, 6 do
				table.insert(kinds, "warriorWall")
			end
			Art.show(cast, kinds, burn, function(pieces)
				local road = frameOf(cast, ground + UP * 0.1)
				local part = range / 3
				local lit = {}
				return function(age)
					local _, far = follow(age)
					local out = clamp((burn - age) / 0.4, 0, 1)
					place(pieces[1], road, v3(width * 0.4 * math.max(out, 0.02), 1, math.max(far, 0.2) / 10))
					for i = 2, 7 do
						local slot, side = math.floor((i - 2) / 2), i % 2 == 0 and 1 or -1
						if not lit[i] and far > part * (slot + 0.45) then
							lit[i] = age
						end
						if lit[i] then
							local base = road * CFrame.new(side * width * 0.5, 0, -part * slot)
							local since = age - lit[i]
							local beat = math.floor(since / 0.09) % 2 -- two drawings in one: it turns round
							local tall = 0.66 * cast.big * overshoot(since / 0.18) * out ^ 0.7 * (1 + 0.1 * sin(age * 21 + i * 2)) * lowered((base * CFrame.new(0, 3, -part * 0.3)).Position)
							local frame = beat == 0 and base or base * CFrame.new(0, 0, -part) * CFrame.Angles(0, math.pi, 0)
							place(pieces[i], frame * CFrame.Angles(0, 0, rad(beat == 0 and -side * 10 or side * 10)), v3(0.85, math.max(tall, 0.02), part / 10))
						end
					end
				end
			end)
		end)
		cast.hits(function()
			Art.thunder(cast, cast.start + cast.look * range * 0.6, 1.2)
			for i = 1, 4 do
				task.delay((i - 1) * 0.04, strike, cast, cast.start:Lerp(cast.target, i / 4 - 0.05) + UP, 4.4 + i * 0.5, 4, i == 4)
			end
			for i = 1, 2 do
				Art.slash(cast, i == 1 and 14 or -14, i == 1 and 1 or -1, cast.skill.Width * 0.9, { ahead = 2, time = 0.36, hold = 0.06, velocity = cast.look * 26 })
			end
			Energy.rocks(ground + cast.look * range * 0.5, cast.palette, { radius = 7, height = 5, count = Art.many(cast, 5), size = 0.8, time = 0.9, drop = 0 })
			Art.dread(cast, Art.floorOf(cast, cast.target), 8, 8)
		end)
	end,
}

-- Passo do Relâmpago: the thunder steps from prey to prey and leaves its sign on each.
Skills.StormCleaver = {
	energy = { "ring", "slash", "impact", "arcs", "cracks" },
	pieces = { "bolt1", "bolt2", "warriorZap" },
	play = function(cast)
		local ground = Art.floorOf(cast, cast.start)
		cast.at(0.1, function() -- a bolt of the sky charges the raised blade
			local blade = Art.stand(cast).Position + UP * 9
			Art.bolt(cast, blade + v3(4, 30, 0) + cast.look * 8, blade, { width = 0.75 * cast.big, time = 0.24 })
			Energy.ring(blade, cast.palette, { radius = 4.4, time = 0.28 })
		end)
		cast.at(cast.contact - 0.1, function()
			Art.slash(cast, 82, -1, 11, { turn = 25, right = 4, high = 3, time = 0.36 })
		end)
		cast.hits(function()
			Art.thunder(cast, ground, 1.5)
			Energy.cracks(ground + cast.look * 3, cast.palette, { radius = 6 * cast.big, time = 1, slabs = 0, rocks = 0 })
			local preys = Art.preys(cast, cast.skill.Hits)
			local points, signs, seen = { ground + cast.look * 3 + UP * 1.5 }, {}, {}
			for i, prey in ipairs(preys) do
				points[i + 1] = prey.at
				if not (prey.model and seen[prey.model]) then -- one sign for each monster
					seen[prey.model or i] = true
					table.insert(signs, { at = Art.floorOf(cast, prey.at), delay = (i - 1) * 0.035 })
				end
			end
			Art.chain(cast, points, { width = 1.35 * cast.big, time = 0.5, step = 0.035, each = function(i, at)
				strike(cast, at + UP * 0.6, 5.2, 2)
				local way = CFrame.lookAt(at + UP * 0.8, at + UP * 0.8 + cast.look)
				if i <= 4 then -- the cleaver cuts on the first steps
					Energy.slash(way * CFrame.new(0, 0, 2.4) * CFrame.Angles(rad(20), 0, rad(i % 2 == 0 and 58 or -58)), cast.palette, { radius = 5.4 * cast.big, side = i % 2 == 0 and 1 or -1, time = 0.34 })
				end
			end })
			local life, kinds = 0.95, table.create(#signs, "warriorZap")
			Art.show(cast, kinds, life, function(pieces)
				return function(age)
					local eye = workspace.CurrentCamera.CFrame.Position
					for i, piece in ipairs(pieces) do
						local sign = signs[i]
						local fall = clamp((age - sign.delay) / 0.09, 0, 1)
						if fall > 0 then -- falls out of the sky, stands, breaks into thin light
							local out = clamp((age - life + 0.16) / 0.16, 0, 1)
							local size = 1.5 * cast.big * (fall < 1 and 1.3 or 1 + 0.12 * (1 - clamp((age - sign.delay - 0.09) / 0.12, 0, 1)))
							local flat = v3(eye.X - sign.at.X, 0, eye.Z - sign.at.Z)
							local frame = CFrame.lookAt(sign.at, sign.at - (flat.Magnitude > 0.1 and flat or cast.look)) * CFrame.Angles(0, 0, rad(i % 2 == 0 and -9 or 9))
							place(piece, frame * CFrame.new(0, 26 * (1 - fall) - 0.6, 0), v3(size * (1 - out) + 0.01, size * (1 + out * 1.4), size))
						end
					end
				end
			end)
			for i, sign in ipairs(signs) do
				task.delay(sign.delay + 0.06, function()
					if cast.stopped then
						return
					end
					Art.bolt(cast, sign.at + UP * 40 + v3(random:NextNumber(-8, 8), 0, random:NextNumber(-8, 8)), sign.at + UP * 14, { width = 0.8 * cast.big, time = 0.26 })
					Energy.ring(sign.at + UP * 0.5, cast.palette, { radius = 6.5 * cast.big, time = 0.42 })
					if i <= 3 then
						Energy.cracks(sign.at, cast.palette, { radius = 6 * cast.big, time = 1, slabs = 0, rocks = 0 })
						Energy.arcs(sign.at + UP * 2.6, cast.palette, { radius = 2.6, height = 6, count = Art.many(cast, 2), drop = 2.6, time = 0.6 })
					end
				end)
			end
			Art.dread(cast, ground, 10, 8)
		end)
	end,
}

---------------------------------------------------------------- legendary
-- Fenda do Nada: the blade tears the air open; the tear drinks everything and slams shut.
Skills.VoidReaper = {
	energy = { "ring", "slash", "impact", "cracks", "slabs", "rocks", "glint" },
	pieces = { "warriorRift", "warriorSplinters", "whirl", "wake" },
	play = function(cast)
		local radius = cast.skill.Radius * cast.big
		local center = Art.floorOf(cast, cast.target)
		local heart = center + UP * 8.8
		local begin = cast.contact - 0.12
		local life = cast.last - begin + 0.42
		cast.at(begin - 0.05, function()
			Art.slash(cast, 78, -1, 12, { turn = 20, right = 3, high = 3.6, ahead = 2, time = 0.4 })
		end)
		cast.at(begin, function()
			local kinds = { "warriorRift", "warriorSplinters", "whirl", "whirl" }
			for _ = 1, math.max(4, Art.many(cast, 12)) do
				table.insert(kinds, "wake")
			end
			Art.show(cast, kinds, life, function(pieces)
				local turned = CFrame.lookAt(heart, heart - cast.look) * CFrame.Angles(0, rad(-12), rad(-13))
				return function(age)
					local open = overshoot(age / 0.26)
					local shut = clamp((life - age) / 0.13, 0, 1) -- slams shut at the end
					local beat = 1 + 0.13 * math.max(0, sin((age - 0.12) / cast.skill.Interval * TAU)) -- drinks on every tick
					local tall = 1.72 * cast.big * math.min(1, age / 0.09)
					place(pieces[1], turned, v3(math.max(2.1 * cast.big * open * beat * shut, 0.02), tall * (1 + (1 - shut) * 0.3), 1.4))
					local burst = 1.12 * cast.big * (0.5 + 0.5 * open) * (1 + 0.06 * sin(age * 13)) * (0.3 + 0.7 * shut)
					place(pieces[2], turned * CFrame.new(0, 0, -0.3) * CFrame.Angles(0, 0, 0.1 * sin(age * 3)), v3(burst, burst, burst))
					local wide = radius / 10 * open * (0.25 + 0.75 * shut)
					place(pieces[3], CFrame.new(center + UP * 0.14) * CFrame.Angles(0, age * 5, 0), v3(wide, 1, wide))
					place(pieces[4], CFrame.new(center + UP * 0.7) * CFrame.Angles(0, age * 8.5 + 1, 0), v3(wide * 0.56, 1, wide * 0.56))
					for i = 5, #pieces do -- light dragged along the floor and up into the tear
						local cycle = age * 1.6 + i * 0.618
						local run = cycle % 1
						local function at(s)
							local angle = i * 2.4 + math.floor(cycle) * 1.9 + s * 2
							local far = radius * 1.05 * (1 - s) ^ 1.2
							return center + v3(sin(angle) * far, 1 + (heart.Y - center.Y - 1 + (i % 3 - 1) * 2.4) * s ^ 2, cos(angle) * far)
						end
						local thick = 0.42 * sin(math.pi * run) * shut + 0.01
						place(pieces[i], CFrame.lookAt(at(run), at(run + 0.04)), v3(thick, thick, 0.2 + 0.42 * sin(math.pi * run)))
					end
				end
			end)
		end)
		cast.hits(function(n)
			if n == 1 then
				Art.thunder(cast, heart, 1.3)
				Energy.cracks(center, cast.palette, { radius = radius * 0.8, time = cast.last - cast.contact + 0.6, slabs = Art.many(cast, 8), rocks = Art.many(cast, 8) })
			end
			Art.shake(cast, heart, 0.45, 60)
			-- claws of the void reach out of the tear, one side after the other
			local side = n % 2 == 0 and 1 or -1
			Energy.slash(CFrame.lookAt(center + UP * (2 + n % 3), center + UP * (2 + n % 3) + cast.look) * CFrame.Angles(0, n * 1.1, side * rad(24)), cast.palette, { radius = radius * 0.66, side = side, time = 0.32 })
			Energy.ring(center + UP * 0.8, cast.palette, { radius = radius * (0.55 + 0.08 * n), time = 0.3 })
			strike(cast, center + v3(sin(n * 2.4), 0, cos(n * 2.4)) * radius * 0.42 + UP * 2.2, 4, 4)
			Art.dread(cast, center, radius, 2)
		end)
		cast.at(begin + life - 0.05, function() -- shut
			Art.thunder(cast, heart, 1.8)
			Energy.glint(heart, cast.palette, { size = 17, time = 0.45 })
			Energy.ring(heart, cast.palette, { radius = 12 * cast.big, time = 0.42, normal = cast.look })
			Energy.ring(center + UP * 0.8, cast.palette, { radius = radius * 1.1, time = 0.5 })
			Art.blow(cast, heart, 7)
		end)
	end,
}

-- Queda do Sol: he brings the sun down with the blade; it breaks into blades of light.
Skills.SolarBrand = {
	energy = { "ring", "impact", "cracks", "slabs", "rocks", "pillar", "flames", "wisps", "glint" },
	pieces = { "warriorDial", "warriorRays", "sun", "corona" },
	play = function(cast)
		local radius = cast.skill.Radius * cast.big
		local ground = Art.floorOf(cast, cast.target)
		local size = 5.6 * cast.big
		local sky = ground + UP * 27 + cast.look * 4
		Art.show(cast, { "warriorDial" }, 1.5, function(pieces)
			return function(age)
				local wide = radius / 10 * overshoot(age / 0.24) * clamp((1.5 - age) / 0.25, 0.01, 1)
				place(pieces[1], CFrame.new(ground + UP * 0.12) * CFrame.Angles(0, age * 0.9, 0), v3(wide, 1, wide))
			end
		end)
		Art.sun(cast, cast.contact + 0.3, function(age)
			if age < cast.contact then
				local fall = clamp((age - 0.16) / (cast.contact - 0.16), 0, 1) ^ 2
				return sky:Lerp(ground + UP * size * 0.35, fall), size * overshoot(age / 0.2)
			end
			local t = (age - cast.contact) / 0.3 -- swells half sunk in the floor, then is gone
			return ground, size * (1 + 0.55 * easeOut(t * 1.6)) * clamp((1 - t) * 4, 0.02, 1)
		end)
		cast.hits(function()
			Art.thunder(cast, ground, 2.4)
			Energy.cracks(ground, cast.palette, { radius = radius * 1.1, time = 1.2, slabs = Art.many(cast, 9), rocks = Art.many(cast, 5) })
			Energy.ring(ground + UP * 0.8, cast.palette, { radius = radius * 1.15, time = 0.55 })
			task.delay(0.12, Energy.ring, ground + UP * 2.4, cast.palette, { radius = radius * 0.8, time = 0.5 })
			Art.show(cast, { "warriorRays", "warriorRays" }, 0.62, function(pieces)
				return function(age)
					for i, piece in ipairs(pieces) do
						local t = clamp((age - (i - 1) * 0.1) / 0.5, 0, 1)
						local far = radius / 10 * (i == 1 and 0.95 or 0.75) * (0.25 + 0.75 * easeOut(t * 1.5))
						local thin = 1 - clamp((t - 0.45) / 0.55, 0, 1) ^ 1.5
						place(piece, CFrame.new(ground) * CFrame.Angles(0, i * 1.3 + age * 0.7, 0), math.max(far * (i == 2 and t == 0 and 0 or 1), 0.01), 1 - thin)
					end
				end
			end)
			task.delay(0.16, function()
				if cast.stopped then
					return
				end
				Energy.pillar(ground, cast.palette, { radius = 4.4 * cast.big, height = 70, time = 0.85 })
				Art.blow(cast, ground + UP * 5, 9)
				local points = {}
				for i = 1, 5 do
					local angle = i / 5 * TAU
					points[i] = ground + v3(sin(angle), 0, cos(angle)) * radius * 0.72
				end
				Art.blaze(cast, points, { radius = 1.8, height = 5.6, time = 0.7, count = 3 })
				Energy.wisps(cast.root or cast.start, cast.palette, { radius = 2.4, height = 6, count = Art.many(cast, 5), drop = cast.drop, time = 0.7 }) -- the light heals
			end)
			Art.dread(cast, ground, radius, 10)
		end)
	end,
}

---------------------------------------------------------------- mythic
-- Rugido do Dragão: a dragon breaks out of the floor beside him, bends over his head and
-- breathes along the whole road.
Skills.DragonFury = {
	energy = { "ring", "impact", "slash", "cracks", "slabs", "rocks", "flames" },
	pieces = { "rune", "warriorNeck", "dragon", "dragonJaw", "breath" },
	play = function(cast)
		local range, width = cast.skill.Range, cast.skill.Width * cast.big
		local floor = frameOf(cast, Art.floorOf(cast, cast.start))
		local size = 1.12 * (1 + (cast.big - 1) * 0.5)
		local base = floor * CFrame.new(-10, 0, -2.5) * CFrame.Angles(0, rad(-30), 0)
		local life = cast.last + 0.62
		Art.rune(cast, base * CFrame.new(0, 0.14, 0), 5, life, 3)
		cast.at(0.06, function()
			Energy.cracks(base.Position, cast.palette, { radius = 6, time = 1.8, slabs = Art.many(cast, 5), rocks = 0 })
		end)

		-- mouth(age) -> CFrame of the head, how far the jaw is open
		local function pose(age)
			local rise = overshoot((age - 0.04) / 0.26)
			local gone = clamp((age - cast.last - 0.34) / 0.28, 0, 1) ^ 2
			local sway = sin(age * 5) * rad(3)
			local body = base * CFrame.new(0, -15 * (1 - rise) * size - 17 * gone * size, 0) * CFrame.Angles(sin(age * 7) * rad(2), sway, 0)
			local neck = body * CFrame.new(NECK_END.Position * size)
			local open = age < cast.contact - 0.08 and 0.15 or age < cast.last + 0.24 and 0.92 + 0.08 * sin(age * 40) or 0.2
			local jolt = 0
			for n = 0, cast.skill.Ticks - 1 do -- the head recoils on every blast
				local since = age - cast.contact - n * cast.skill.Interval
				if since > 0 then
					jolt = math.max(jolt, 1 - since / 0.16)
				end
			end
			local aim = Art.floorOf(cast, cast.start) + cast.look * range * 0.62
			local goal = aim + cast.look:Cross(UP) * sin(age * 4.2) * width * 0.12
			local head = CFrame.lookAt(neck.Position, goal) * CFrame.Angles(rad(9) * jolt + (age < cast.contact and rad(24) * (1 - clamp((age - 0.24) / 0.1, 0, 1)) or 0), 0, 0) * CFrame.new(0, 0, jolt * 0.7)
			return body, head, open
		end
		Art.show(cast, { "warriorNeck" }, life, function(pieces)
			return function(age)
				place(pieces[1], (pose(age)), size)
			end
		end)
		local bigger = 1.95 * size
		Art.dragon(cast, life, function(age)
			local _, head, open = pose(age)
			return head * CFrame.new(0, 0, -1.4 * bigger), bigger, open
		end)

		cast.at(cast.contact - 0.07, function()
			local since = cast.contact - 0.07
			local flames = cast.last - since + 0.3
			Art.show(cast, { "breath", "breath", "breath" }, flames, function(pieces)
				return function(age)
					local _, head = pose(age + since)
					local mouth = head * CFrame.new(0, -0.2 * bigger, -3.7 * bigger)
					local ends = cast.start + cast.look * (range + 1)
					local long = (v3(ends.X, floor.Y + 2, ends.Z) - mouth.Position).Magnitude
					local out = clamp((flames - age) / 0.2, 0.02, 1)
					for i, piece in ipairs(pieces) do
						local run = (age * 2.6 + i / 3) % 1
						local far = math.min(1, age / 0.12) * (0.66 + 0.34 * run)
						local wide = width * 0.42 * (0.7 + 0.34 * run) * out * math.min(1, age / 0.1 + 0.1)
						place(piece, mouth * CFrame.Angles(0, 0, i * 2.1 + age * 5), v3(wide, wide * 0.62, long / 10 * far * out))
					end
				end
			end)
		end)
		cast.hits(function(n)
			if n == 1 then
				Art.thunder(cast, cast.start + cast.look * 10, 1.8)
			end
			Art.shake(cast, cast.start, 0.7, 60)
			local right = cast.look:Cross(UP)
			local spots = {}
			for i = 1, 3 do -- a wave of explosions runs down the road
				local side = (i + n) % 2 == 0 and 1 or -1
				spots[i] = cast.start + cast.look * range * (i / 3 - 0.08) + right * side * width * (0.24 + 0.06 * i)
				task.delay((i - 1) * 0.05, strike, cast, spots[i] + UP * 0.6, 4.6 + i * 0.7, i == 3 and 4 or 2)
			end
			Energy.ring(Art.floorOf(cast, cast.start + cast.look * range * 0.62) + UP * 0.8, cast.palette, { radius = width * 0.62, time = 0.36 })
			-- and a roller of fire as wide as the road
			Energy.slash(frameOf(cast, Art.floorOf(cast, cast.start) + cast.look * 4 + UP * 1.4) * CFrame.Angles(rad(-4), 0, rad(n % 2 == 0 and 5 or -5)), cast.palette, { radius = width * 0.5, side = n % 2 == 0 and 1 or -1, time = 0.3, hold = 0.14, velocity = cast.look * range * 1.9 })
			if n == 1 or n == 3 then
				local fires = {}
				for i = 1, 2 do
					fires[i] = Art.floorOf(cast, spots[i])
				end
				Art.blaze(cast, fires, { radius = 2, height = 6.5, time = cast.last - cast.contact - (n - 1) * cast.skill.Interval + 0.6, count = 4 })
				Energy.cracks(Art.floorOf(cast, cast.start + cast.look * range * (0.25 + n * 0.13)), cast.palette, { radius = width * 0.5, time = 1.4, slabs = Art.many(cast, 3), rocks = 0 })
			end
			Art.dread(cast, Art.floorOf(cast, cast.start + cast.look * range * 0.6), width * 0.5, 2)
		end)
	end,
}

-- Mil Cortes Celestiais: a circle of stars opens above the prey, its swords rain down one
-- after the other, and at last the greatest of them falls into the middle.
Skills.CelestialEdge = {
	energy = { "ring", "slash", "impact", "cracks", "glint", "slabs", "rocks" },
	pieces = { "warriorZodiac", "warriorStarSword", "wake" },
	play = function(cast)
		local skill = cast.skill
		local radius = skill.Radius * cast.big
		local center = Art.floorOf(cast, cast.target)
		local HIGH, FALL = 24, 0.17
		local life = cast.last + 0.95
		local sky = CFrame.new(center + UP * HIGH) * CFrame.lookAt(Vector3.zero, cast.look).Rotation * CFrame.Angles(rad(10), 0, 0)
		local each = cast.detail == 1 and 2 or 1
		local count = skill.Ticks * each

		Art.show(cast, { "warriorZodiac", "warriorZodiac" }, life, function(pieces)
			return function(age)
				local out = clamp((life - age) / 0.3, 0.01, 1)
				local wide = radius / 10 * overshoot((age - 0.05) / 0.26) * out
				place(pieces[1], sky * CFrame.Angles(0, age * 0.8, 0), v3(math.max(wide * 0.86, 0.01), 1, math.max(wide * 0.86, 0.01)))
				place(pieces[2], CFrame.new(center + UP * 0.12) * CFrame.Angles(0, -age * 0.5, 0), v3(math.max(wide, 0.01), 1, math.max(wide, 0.01)))
			end
		end)

		-- the swords wait below the circle, fall on their tick and stay in the floor
		local swords, kinds = {}, {}
		for i = 1, count do
			local tick = math.ceil(i / each)
			local angle = i * 2.39996
			local far = radius * (0.3 + 0.62 * math.sqrt(((i * 7) % count + 0.5) / count))
			local to = center + v3(sin(angle), 0, cos(angle)) * far
			swords[i] = { to = to, from = to:Lerp(center, 0.2) + UP * (HIGH - 9), land = cast.contact + (tick - 1) * skill.Interval, turn = random:NextNumber(0, TAU), lean = v3(sin(angle), 0, cos(angle)), show = 0.08 + i * 0.012, size = 0.78 * cast.big * random:NextNumber(0.85, 1.15) }
			kinds[i] = "warriorStarSword"
		end
		for i = 1, 4 do
			kinds[count + i] = "wake"
		end
		Art.show(cast, kinds, cast.last + 0.62, function(pieces)
			for _, sword in ipairs(swords) do
				if Kit.isNear(sword.to) then
					sword.size *= 0.5 -- low around me and in front of the camera
				end
			end
			return function(age)
				local lights = 0
				local lift = clamp((age - cast.last - 0.3) / 0.3, 0, 1) -- at the end they go back to the sky
				for i, sword in ipairs(swords) do
					local drop = clamp((age - sword.land + FALL) / FALL, 0, 1)
					local still = drop >= 1 and lift == 0 and age > sword.land + 0.2
					if not (still and sword.still) and age > sword.show then
						sword.still = still
						local grow = overshoot((age - sword.show) / 0.16)
						local at = sword.from:Lerp(sword.to, drop ^ 1.5)
						local stuck = drop >= 1 and 0.9 * sword.size or 0
						local shiver = drop >= 1 and 0.16 * math.max(0, 1 - (age - sword.land) / 0.2) * sin(age * 90) or 0
						local tilt = CFrame.Angles(sword.lean.Z * 0.24, 0, -sword.lean.X * 0.24 + shiver)
						local thin = 1 - lift
						place(pieces[i], CFrame.new(at - UP * stuck + UP * lift * 9) * tilt * CFrame.Angles(0, drop < 1 and drop > 0 and sword.turn + age * 20 or sword.turn, 0), v3(sword.size * grow * thin + 0.01, sword.size * grow * (1 + lift), sword.size * grow * thin + 0.01))
					end
					if drop > 0 and age < sword.land + 0.09 and lights < 4 then
						lights += 1
						local tail = sword.to:Lerp(sword.from, math.min(1, 1 - drop + 0.75) * (1 - clamp((age - sword.land) / 0.09, 0, 1)))
						local head = sword.from:Lerp(sword.to, drop ^ 1.5) + UP * 5 * sword.size
						local long = math.max((tail - head).Magnitude, 0.2)
						place(pieces[count + lights], CFrame.lookAt(tail + UP * 5, head - UP * 0.01), v3(0.55, 0.55, long / 10))
					end
				end
				for i = lights + 1, 4 do
					place(pieces[count + i], CFrame.new(center - UP * 60), 0.01)
				end
			end
		end)

		cast.hits(function(n)
			for i = (n - 1) * each + 1, n * each do
				local at = swords[i].to
				if Kit.viewDistance(at) > 14 then
					Energy.ring(at + UP * 0.5, cast.palette, { radius = 4.6, time = 0.32 })
					strike(cast, at + UP * 1.6, 3.8, 3)
				end
			end
			-- a cut through the whole circle, every time from another side
			local way = CFrame.new(center + UP * (2.6 + n % 3 * 1.3)) * CFrame.Angles(0, n * 2.1, 0) * CFrame.Angles(0, 0, rad(n % 2 == 0 and 26 or -22))
			Energy.slash(way * CFrame.new(0, 0, radius * 0.25), cast.palette, { radius = skill.Radius * 0.78, side = n % 2 == 0 and 1 or -1, time = 0.3 })
			Art.shake(cast, center, 0.4, 70)
			Art.dread(cast, center, radius, 1)
		end)

		-- the last tick: the great sword
		local huge = 3 * cast.big
		cast.at(cast.last - 0.3, function()
			Art.show(cast, { "warriorStarSword" }, 1.2, function(pieces)
				local turn = CFrame.lookAt(Vector3.zero, cast.look).Rotation
				return function(age)
					local fall = clamp((age - 0.12) / 0.18, 0, 1) ^ 1.8
					local grow = overshoot(age / 0.14)
					local out = clamp((age - 0.94) / 0.26, 0, 1)
					place(pieces[1], CFrame.new(center + UP * (21 * (1 - fall) - 2 * fall)) * turn * CFrame.Angles(0, (1 - fall) * 4, 0), v3(huge * grow * (1 - out) + 0.01, huge * grow * (1 + out * 0.4), huge * grow * (1 - out) + 0.01))
				end
			end)
		end)
		cast.at(cast.last, function()
			Art.thunder(cast, center, 2.4)
			Energy.cracks(center, cast.palette, { radius = radius * 0.8, time = 1.1, slabs = Art.many(cast, 8), rocks = Art.many(cast, 4) })
			for i = 0, 2 do
				task.delay(i * 0.08, Energy.ring, center + UP * (0.8 + i * 2.6), cast.palette, { radius = radius * (1.12 - i * 0.26), time = 0.55 })
			end
			Art.blow(cast, center + UP * 4, 9)
			Energy.glint(center + UP * 17, cast.palette, { size = 14, time = 0.6 })
			Art.dread(cast, center, radius, 10)
		end)
	end,
}

return Skills
