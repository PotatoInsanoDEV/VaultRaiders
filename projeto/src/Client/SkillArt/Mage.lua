--!optimize 2
-- Drawings of the Mage's skills, one entry per id of WeaponSkills. The tools and how to
-- write one are in the header of Kit. A skill without an entry gets the simple effect of
-- its Kind from SkillFx.
-- First the pieces that only the Mage has ("mage..."), then the skills from the weakest
-- weapon to the strongest. Small things that move together are drawn into one piece.

local Client = script.Parent.Parent
local Kit = require(Client:WaitForChild("VfxKit"))
local Energy = require(Client:WaitForChild("Energy"))
local Art = require(script.Parent:WaitForChild("Kit"))

local v2, v3, rgb = Vector2.new, Vector3.new, Color3.fromRGB
local sin, cos, rad, clamp = math.sin, math.cos, math.rad, math.clamp
local TAU = math.pi * 2
local UP = Vector3.yAxis
local show, place, easeOut, overshoot = Art.show, Art.place, Art.easeOut, Art.overshoot
local strand, thorn, inked, circle, globe = Art.strand, Art.thorn, Art.inked, Art.circle, Art.globe
local random = Kit.Random

local Skills = {}

---------------------------------------------------------------- drawing tools
-- Four corners seen from both sides.
local function sheet(shape, a, b, c, d, front, back)
	a, b, c, d = shape:point(a), shape:point(b), shape:point(c), shape:point(d)
	shape:quad(a, b, c, d, front)
	shape:quad(d, c, b, a, back or front)
end

-- Straight thin bar between two points, black outside.
local function wire(shape, a, b, width, colors)
	local layers = {}
	for i, color in ipairs(colors) do
		layers[i] = { color, i == 1 and 1 or ({ 1, 0.5 })[i - 1], i == 1 and width * 0.6 or 0 }
	end
	strand(shape, Art.polyline({ a, b }), function()
		return width
	end, 1, 5, layers)
end

-- Directions spread evenly over a ball.
local function around(count, i)
	local y = 1 - (i - 0.5) / count * 2
	local angle, wide = i * 2.39996, math.sqrt(1 - y * y)
	return v3(cos(angle) * wide, y, sin(angle) * wide)
end

-- Puff of a cartoon cloud with its outline; `areas` from its underside to its top.
local function puff(shape, at, radius, ink, areas, seed, rows)
	shape:at(CFrame.new(at), function(one)
		globe(one, radius * 1.1 + 0.02, nil, { { math.huge, ink } }, true, rows or 7)
		globe(one, radius, function(way)
			return way.Y + math.noise(way.X * 2 + seed, way.Y * 2, way.Z * 2 + seed) * 0.8
		end, areas, false, rows or 8)
	end)
end

---------------------------------------------------------------- pieces: plain light
-- Clean ray, 10 long towards -Z, radius 1.
Art.draw("mageRay", function(shape, p)
	strand(shape, function(t)
		return v3(0, 0, -10 * t)
	end, function()
		return 1
	end, 1, 6, { { p.dark, 1, 0.34 }, { p.main, 1, 0 }, { p.light, 0.7, 0 }, { p.white, 0.44, 0 } })
end)

-- Cross of light, radius 10, facing -Z.
Art.draw("mageFlare", function(shape, p)
	for depth, layer in ipairs({ { p.deep, 1, 1 }, { p.main, 0.94, 0.8 }, { p.light, 0.8, 0.55 }, { p.white, 0.62, 0.32 } }) do
		local middle, ring = shape:point(v3(0, 0, -depth * 0.12)), {}
		for i = 0, 15 do
			local angle = i / 16 * TAU
			local reach = i % 4 == 0 and 10 * layer[2] or i % 4 == 2 and 5 * layer[2] or 1.25 * layer[3]
			ring[i] = shape:point(v3(sin(angle) * reach, cos(angle) * reach, -depth * 0.12))
		end
		for i = 0, 15 do
			shape:tri(middle, ring[i], ring[(i + 1) % 16], layer[1])
		end
	end
end, { flat = true })

-- Ring of teeth that closes on its middle, flat, radius 10.
Art.draw("mageHoop", function(shape, p)
	inked(shape, p, circle(9.5, 56), 0.7, true)
	for i = 0, 27 do
		local turn, long = CFrame.Angles(0, i / 28 * TAU, 0), i % 2 == 0 and 3.4 or 1.8
		for depth, tooth in ipairs({ { p.dark, 0.62, long + 0.5 }, { p.main, 0.42, long }, { p.white, 0.2, long * 0.6 } }) do
			local high = UP * depth * 0.04
			shape:tri(shape:point(turn * v3(-tooth[2], 0, -9.3) + high), shape:point(turn * v3(tooth[2] * 1.4, 0, -9.3 + tooth[3]) + high), shape:point(turn * v3(tooth[2], 0, -9.3) + high), tooth[1])
		end
	end
end, { flat = true })

---------------------------------------------------------------- pieces: sparks, lance, prism
-- Three-cornered seal, flat, radius 10: a small circle on each corner.
Art.draw("mageTrine", function(shape, p)
	inked(shape, p, circle(8, 3), 0.8, true)
	inked(shape, p, circle(4.6, 30), 0.5, true)
	for i = 0, 2 do
		inked(shape, p, circle(2, 18, CFrame.Angles(0, i / 3 * TAU, 0) * v3(0, 0, -8)), 0.6, true)
	end
	inked(shape, p, Art.polygram(3.6, 5, 2), 0.36, true)
end, { flat = true })

-- Dart of light that flies towards -Z, about 4 long.
Art.draw("mageSpark", function(shape, p)
	Art.crystal(shape, v3(0, 0, 1), -Vector3.zAxis, 2.9, 0.62, p)
	for i = 0, 3 do
		local angle = (i + 0.5) / 4 * TAU
		local out = v3(cos(angle), sin(angle), 0)
		thorn(shape, { out * 0.3 + v3(0, 0, -0.5), out * 1.9 + v3(0, 0, 0), out * 1.2 + v3(0, 0, 3.2) }, 0.36, { p.dark, p.main, p.light, p.white }, 8)
	end
end)

-- Knight's lance made of light: point at z = -10, winged guard at the origin.
Art.draw("mageLance", function(shape, p)
	local function wide(t)
		return 0.98 * (1 - clamp(t, 0, 1)) ^ 0.85 + 0.03
	end
	strand(shape, function(t)
		return v3(0, 0, -10 * t)
	end, wide, 12, 10, { { p.dark, 1, 0.16 }, { p.light, 1, 0 } })
	for half = 0, 1 do -- grooves that wind around the cone
		strand(shape, function(t)
			local angle, r = t * TAU * 2.6 + half * math.pi, wide(t) * 0.97
			return v3(cos(angle) * r, sin(angle) * r, -9.4 * t)
		end, function(t)
			return 0.22 * (1 - 0.8 * clamp(t, 0, 1))
		end, 46, 6, { { half == 0 and p.deep or p.dark, 1, 0.05 }, { half == 0 and p.main or p.white, 1, 0 } })
	end
	strand(shape, function(t)
		return v3(cos(t * TAU) * 1.2, sin(t * TAU) * 1.2, 0.1)
	end, function()
		return 0.24
	end, 24, 6, { { p.dark, 1, 0.12 }, { p.main, 1, 0 } })
	for i = 0, 5 do -- wings of the guard
		local angle = i / 6 * TAU
		local out = v3(cos(angle), sin(angle), 0)
		thorn(shape, { out * 1.1 + v3(0, 0, -0.3), out * 2.1 - v3(0, 0, 0.5), out * (i % 3 == 0 and 3.4 or 2.3) + v3(0, 0, i % 3 == 0 and 2.6 or 1.5) }, 0.4, { p.dark, p.main, p.light, p.white }, 7)
	end
	strand(shape, function(t)
		return v3(0, 0, 0.1 + 3 * t)
	end, function(t)
		return 0.26 + 0.14 * clamp(t - 0.8, 0, 1) * 5
	end, 6, 8, { { p.dark, 1, 0.12 }, { p.rim, 1, 0 } })
end)

-- Cut sapphire in a golden frame, radius 1, from -1.9 to 1.9.
Art.draw("magePrism", function(shape, p)
	local colors = { p.white, p.light, p.main, p.deep, p.main, p.light }
	local function rows(grow)
		local list = { {}, {} }
		for i = 1, 6 do
			local angle = i / 6 * TAU
			local out = v3(sin(angle), 0, cos(angle)) * (1 + grow)
			list[1][i], list[2][i] = out + UP * (0.55 + grow * 0.3), out - UP * (0.35 + grow * 0.3)
		end
		return list, UP * (1.9 + grow * 1.6), -UP * (1.9 + grow * 1.6)
	end
	for _, skin in ipairs({ { 0.14, true }, { 0, false } }) do
		local list, top, foot = rows(skin[1])
		local function face(a, b, c, color)
			a, b, c = shape:point(a), shape:point(b), shape:point(c)
			shape:tri(a, skin[2] and c or b, skin[2] and b or c, skin[2] and p.dark or color)
		end
		for i = 1, 6 do
			local j = i % 6 + 1
			local a, b, c, d = list[1][i], list[1][j], list[2][j], list[2][i]
			local heart = (a + b + top) / 3
			face(a, b, heart, colors[i])
			face(b, top, heart, colors[i % 6 + 1])
			face(top, a, heart, colors[(i + 1) % 6 + 1])
			face(d, b, a, colors[(i + 2) % 6 + 1])
			face(d, c, b, colors[(i + 3) % 6 + 1])
			face(c, d, foot, i % 2 == 0 and p.deep or p.main)
		end
	end
	local list, top, foot = rows(0.02)
	for i = 1, 6 do
		local j = i % 6 + 1
		for _, edge in ipairs({ { list[1][i], top }, { list[1][i], list[1][j] }, { list[1][i], list[2][i] }, { list[2][i], list[2][j] }, { list[2][i], foot } }) do
			wire(shape, edge[1], edge[2], 0.045, { p.dark, p.rim })
		end
	end
end)

---------------------------------------------------------------- pieces: blood
Art.draw("mageBlood", function(shape, p) -- boiling ball, radius 1
	Art.shells(shape, { { 1.14, p.dark }, { 1.05, p.deep } })
	globe(shape, 1, function(at)
		return math.noise(at.X * 1.8 + 5.2, at.Y * 1.8 + at.Z * 0.8, at.Z * 1.8 + 1.4) + at.Y * 0.25
	end, { { -0.2, p.deep }, { 0.14, p.main }, { 0.3, p.light }, { math.huge, p.white } }, false, 14)
end)

-- Crown of a splash, radius about 1.2 and 1.3 high.
Art.draw("mageCrown", function(shape, p)
	local COUNT = 11
	local function wall(i, high)
		local angle = i / (COUNT * 4) * TAU
		local r = 0.5 + 0.42 * high
		return v3(sin(angle) * r, high * (0.6 + 0.2 * cos(angle * COUNT)), cos(angle) * r)
	end
	for i = 0, COUNT * 4 - 1 do
		for _, band in ipairs({ { 0, 0.45, p.deep, p.main }, { 0.45, 0.78, p.main, p.light }, { 0.78, 0.9, p.light, p.white }, { 0.9, 1, p.dark, p.dark } }) do
			sheet(shape, wall(i, band[1]), wall(i + 1, band[1]), wall(i + 1, band[2]), wall(i, band[2]), band[3], band[4])
		end
	end
	for i = 0, COUNT - 1 do
		local angle, high = i / COUNT * TAU, 0.95 + 0.3 * (i * 0.618 % 1)
		local out = v3(sin(angle), 0, cos(angle))
		thorn(shape, { out * 0.6 + UP * 0.1, out * 0.86 + UP * 0.45, out * 1.02 + UP * 0.7, out * 1.16 + UP * high }, 0.13, { p.dark, p.deep, p.main, p.light }, 7)
		shape:at(CFrame.new(out * 1.2 + UP * (high + 0.12)), function(drop)
			globe(drop, 0.115, nil, { { math.huge, p.dark } }, true, 5)
			globe(drop, 0.08, function(at)
				return at.Y
			end, { { 0.1, p.main }, { math.huge, p.light } }, false, 6)
		end)
	end
end)

-- Arm of blood, 10 high, whose claw bends towards -Z.
Art.draw("mageArm", function(shape, p)
	local colors = { p.dark, p.deep, p.main, p.light }
	thorn(shape, { v3(0, -0.5, 0), v3(0, 4, 3), v3(0, 9.5, 3.4), v3(0, 9.6, -3) }, 1.05, colors, 14)
	for i = 0, 2 do -- hooks on its back
		local at = v3(0, 3 + i * 2, 1.7 + i * 0.35)
		thorn(shape, { at, at + v3(0, 0.6, 1.2), at + v3(0, 2, 1.2) }, 0.36, colors, 5)
	end
end)

-- Clot that flies towards -Z, about 4 long.
Art.draw("mageClot", function(shape, p)
	strand(shape, function(t)
		return v3(0.24 * sin(t * 9) * (1 - t), 0, 2.6 - 3.6 * t)
	end, function(t)
		t = clamp(t, 0, 1)
		return 0.8 * t ^ 1.3 * math.sqrt(math.max(0, 1 - clamp((t - 0.78) / 0.22, 0, 1) ^ 2)) + 0.01
	end, 14, 8, { { p.dark, 1, 0.16 }, { p.deep, 1, 0 }, { p.main, 0.86, 0 }, { p.light, 0.56, 0 }, { p.white, 0.3, 0 } })
end)

---------------------------------------------------------------- pieces: blizzard
-- Snow crystal, flat, radius 10.
Art.draw("mageFlake", function(shape, p)
	for i = 0, 5 do
		local turn = CFrame.Angles(0, i / 6 * TAU, 0)
		inked(shape, p, { turn * v3(0, 0, -1), turn * v3(0, 0, -9.8) }, 0.72)
		for _, twig in ipairs({ { 3.6, 2 }, { 5.6, 3 }, { 7.8, 1.7 } }) do
			local root = v3(0, 0, -twig[1])
			inked(shape, p, { turn * (root + v3(-0.8, 0, -0.75) * twig[2]), turn * root, turn * (root + v3(0.8, 0, -0.75) * twig[2]) }, 0.52)
		end
		local tip = { turn * v3(0, 0.12, -10.6), turn * v3(-0.8, 0.12, -9.4), turn * v3(0, 0.12, -8.4), turn * v3(0.8, 0.12, -9.4) }
		for k, at in ipairs(tip) do
			tip[k] = shape:point(at)
		end
		shape:quad(tip[1], tip[2], tip[3], tip[4], p.rim)
	end
	inked(shape, p, circle(2.4, 6), 0.6, true)
	inked(shape, p, circle(5, 6), 0.34, true)
end, { flat = true })

-- Freezing wind around the Y axis, radius 10 and about 8 high, with ice carried in it.
Art.draw("mageGust", function(shape, p)
	for i = 0, 3 do
		local start, sweep, low = i * 1.7, 2.2 + i % 2 * 0.8, i * 1.9
		strand(shape, function(t)
			local angle, r = start - sweep * t, 9.6 - 1.3 * (i % 3) + 0.8 * t
			return v3(sin(angle) * r, low + 1.7 * t, cos(angle) * r)
		end, function(t)
			return 0.6 * sin(math.pi * clamp(t, 0, 1) ^ 0.6) ^ 0.8 + 0.01
		end, 22, 6, { { p.dark, 1, 0.13 }, { p.main, 1, 0 }, { p.light, 0.74, 0 }, { p.white, 0.5, 0 } })
	end
	local dice = Random.new(8)
	for i = 1, 18 do
		local angle, r = i * 2.4, dice:NextNumber(5.5, 10)
		Art.crystal(shape, v3(sin(angle) * r, dice:NextNumber(0.4, 8.5), cos(angle) * r), dice:NextUnitVector(), dice:NextNumber(0.7, 1.4), 0.24, p)
	end
end, { solid = true })

---------------------------------------------------------------- pieces: meteor
-- Burning rock, radius 1, falling towards -Z.
Art.draw("mageMeteor", function(shape, p)
	local stone, shade = p.dark:Lerp(rgb(120, 84, 80), 0.5), p.dark:Lerp(rgb(90, 60, 60), 0.2)
	Art.shells(shape, { { 1.12, p.dark }, { 1.05, p.main } })
	globe(shape, 1, function(at)
		return math.abs(math.noise(at.X * 1.9 + 2.7, at.Y * 1.9 + 8.1, at.Z * 1.9 + 4.4)) + 0.5 * math.max(0, at.Z)
	end, { { 0.035, p.white }, { 0.075, p.light }, { 0.12, p.main }, { 0.16, p.deep }, { 0.4, stone }, { math.huge, shade } }, false, 18)
	for i = 0, 9 do -- fire peeled off its sides
		local angle = i / 10 * TAU
		local out, side = v3(cos(angle), sin(angle), 0), v3(-sin(angle), cos(angle), 0)
		local long = 2.8 + 3 * (i * 0.618 % 1)
		thorn(shape, { out * 0.9 + v3(0, 0, -0.1), out * 1.5 + v3(0, 0, 0.3) + side * 0.4, out * 1.2 + v3(0, 0, 1.8) - side * 0.5, out * 0.6 + v3(0, 0, long) + side * 0.5 }, 0.4, { p.dark, p.main, p.light, p.white }, 10)
	end
end)

-- Cloud of an explosion, radius about 1: burning, and then smoke. Trails of the stones it
-- throws break its outline.
local function boom(shape, ink, areas, trail)
	puff(shape, UP * 0.05, 0.56, ink, areas, 1)
	for i = 1, 9 do
		local way = around(9, i)
		puff(shape, way * v3(0.6, 0.54, 0.6), 0.27 + 0.12 * (i * 0.618 % 1), ink, areas, i * 3)
	end
	for i = 1, 14 do
		local way = around(14, i)
		puff(shape, way * v3(0.86, 0.78, 0.86), 0.1 + 0.09 * (i * 0.618 % 1), ink, areas, i * 7, 5)
	end
	for i = 0, 8 do
		local angle = i / 9 * TAU
		local out, long = v3(sin(angle), 0, cos(angle)), 0.35 + 0.35 * (i * 0.618 % 1)
		thorn(shape, { out * 0.6 + UP * 0.3, out * (0.9 + long * 0.4) + UP * (0.7 + long * 0.6), out * (1.1 + long) + UP * (0.35 + long) }, 0.12, trail, 6)
	end
end
Art.draw("mageBoom", function(shape, p)
	boom(shape, p.deep, { { -0.45, p.main }, { 0.2, p.light }, { math.huge, p.white } }, { p.deep, p.main, p.light, p.white })
end, { solid = true })
Art.draw("mageSmoke", function(shape, p)
	boom(shape, p.dark, { { -0.75, p.light }, { -0.4, p.main }, { 0, p.deep }, { math.huge, p.deep:Lerp(p.dark, 0.62) } }, { p.dark, p.deep, p.main, p.light })
end, { solid = true })

---------------------------------------------------------------- pieces: storm
-- Thunder drum, radius 1, its skins towards +Z and -Z with three commas on them.
Art.draw("mageDrum", function(shape, p)
	local function disc(center, radius, z, color)
		local middle, ring = shape:point(v3(center.X, center.Y, z)), {}
		for i = 0, 17 do
			local angle = i / 18 * TAU
			ring[i] = shape:point(v3(center.X + sin(angle) * radius, center.Y + cos(angle) * radius, z))
		end
		for i = 0, 17 do
			local a, b = ring[i], ring[(i + 1) % 18]
			shape:tri(middle, z > 0 and b or a, z > 0 and a or b, color)
		end
	end
	shape:at(CFrame.Angles(rad(90), 0, 0), function(body)
		body:loft({ { y = -0.42, w = 1.9, d = 1.9, color = p.rim, r = 1 }, { y = -0.3, w = 2.24, d = 2.24, color = p.rim, r = 1 }, { y = -0.29, w = 2.1, d = 2.1, color = p.deep, r = 1 }, { y = 0.29, w = 2.1, d = 2.1, color = p.deep, r = 1 }, { y = 0.3, w = 2.24, d = 2.24, color = p.rim, r = 1 }, { y = 0.42, w = 1.9, d = 1.9, color = p.rim, r = 1 } }, { segments = 18 })
	end)
	for _, side in ipairs({ 1, -1 }) do
		disc(v2(0, 0), 0.94, side * 0.43, p.dark)
		disc(v2(0, 0), 0.84, side * 0.45, p.white)
		for i = 0, 2 do
			local start, color = i / 3 * TAU, i == 0 and p.rim or i == 1 and p.main or p.deep
			disc(v2(sin(start), cos(start)) * 0.36, 0.23, side * 0.47, color)
			local before
			for k = 0, 10 do -- tail of the comma
				local t = k / 10
				local angle, r, fat = start + side * t * 2, 0.36 + 0.3 * t ^ 0.8, 0.22 * (1 - t)
				local out = v2(sin(angle), cos(angle))
				local row = { v3(out.X * (r - fat), out.Y * (r - fat), side * 0.47), v3(out.X * (r + fat), out.Y * (r + fat), side * 0.47) }
				if before then
					sheet(shape, before[1], before[2], row[2], row[1], color)
				end
				before = row
			end
		end
	end
	for _, z in ipairs({ -0.3, 0.3 }) do -- black hoops around both rims
		strand(shape, function(t)
			return v3(cos(t * TAU) * 1.12, sin(t * TAU) * 1.12, z * 1.35)
		end, function()
			return 0.1
		end, 20, 5, { { p.dark, 1, 0 } })
	end
end)

-- Hoop that carries the drums, radius 10, upright, with tongues of lightning.
Art.draw("mageHalo", function(shape, p)
	strand(shape, function(t)
		return v3(cos(t * TAU) * 10, sin(t * TAU) * 10, 0)
	end, function()
		return 0.3
	end, 64, 6, { { p.dark, 1, 0.2 }, { p.rim, 1, 0 }, { p.white, 0.5, 0 } })
	for i = 0, 7 do
		local turn = CFrame.Angles(0, 0, (i + 0.5) / 8 * TAU)
		thorn(shape, { turn * v3(-1.6, 9.9, 0), turn * v3(0, 13.4, 0), turn * v3(1.6, 11.6, 0), turn * v3(1.9, 14.6, 0) }, 0.62, { p.dark, p.main, p.light, p.white }, 8)
	end
end)

-- Storm cloud, radius 10, lit from below, with a gap in the middle.
Art.draw("mageCloud", function(shape, p)
	local areas = { { -0.98, p.light }, { -0.62, p.main }, { -0.1, p.deep }, { math.huge, p.deep:Lerp(p.dark, 0.55) } }
	for i = 0, 10 do
		local angle, size = i / 11 * TAU, 2.5 + 1.1 * (i * 0.618 % 1)
		puff(shape, v3(sin(angle) * 7.2, 0.5 * (i % 2), cos(angle) * 7.2), size, p.dark, areas, i * 2)
	end
	for i = 0, 5 do
		local angle = (i + 0.4) / 6 * TAU
		puff(shape, v3(sin(angle) * 4, 2, cos(angle) * 4), 2.6, p.dark, areas, i * 5 + 1)
	end
end, { solid = true })

---------------------------------------------------------------- pieces: black hole
-- Torn disk of light around a hole, flat, radius 10, open up to 3.2.
Art.draw("mageDisk", function(shape, p)
	local COUNT, dice, edges = 84, Random.new(19), {}
	local bands = { p.dark, p.white, p.light, p.main, p.rim, p.main, p.deep, p.dark }
	for b, base in ipairs({ 3.1, 3.4, 4.1, 5, 6.1, 6.6, 7.7, 8.8, 9.3 }) do
		local teeth = Art.ragged(dice, COUNT)
		edges[b] = {}
		for i = 0, COUNT - 1 do
			local far = base + (b > 2 and teeth[i] * (0.4 + b * 0.09) or 0)
			local angle = i / COUNT * TAU
			edges[b][i] = v3(sin(angle) * far, 0, -cos(angle) * far)
		end
	end
	for b, color in ipairs(bands) do
		for i = 0, COUNT - 1 do
			local j = (i + 1) % COUNT
			shape:quad(shape:point(edges[b][i]), shape:point(edges[b][j]), shape:point(edges[b + 1][j]), shape:point(edges[b + 1][i]), color)
		end
	end
end, { flat = true })

-- Light bent over and under the hole: facing -Z, for a ball of radius 1.
Art.draw("mageLens", function(shape, p)
	for _, arc in ipairs({ { 0, 2.5, 1.86, 0.5 }, { math.pi, 1.9, 1.78, 0.3 }, { 0.35, 1.4, 2.5, 0.16 }, { math.pi - 0.3, 1.1, 2.3, 0.12 } }) do
		local before
		for k = 0, 40 do
			local t = k / 40
			local angle, fat, row = arc[1] + (t - 0.5) * arc[2] * 2, arc[4] * sin(math.pi * t) ^ 0.6, {}
			for b, at in ipairs({ -0.62, -0.5, -0.1, 0.22, 0.42, 0.6 }) do
				local r = arc[3] + at * fat * 1.3
				row[b] = shape:point(v3(sin(angle) * r, cos(angle) * r, 0))
			end
			for b, color in ipairs(before and { p.dark, p.white, p.light, p.main, p.dark } or {}) do
				shape:quad(before[b], before[b + 1], row[b + 1], row[b], color)
			end
			before = row
		end
	end
end, { flat = true })

-- Slab torn out of the floor, radius about 1.
Art.draw("mageTile", function(shape, p)
	local outline = { v2(1, 0.1), v2(0.5, 0.86), v2(-0.4, 0.95), v2(-1.05, 0.2), v2(-0.66, -0.76), v2(0.3, -0.98) }
	shape:plate(outline, { thick = 0.62, bevel = 0.12, trim = 0.14, face = rgb(74, 62, 92), border = p.main, edge = p.dark })
	shape:plate({ v2(0.5, 0), v2(0, 0.5), v2(-0.46, -0.1), v2(0, -0.44) }, { thick = 0.72, bevel = 0.1, face = p.light, edge = p.deep })
end)

---------------------------------------------------------------- pieces: supernova
-- Rays in every direction, radius 1.
Art.draw("mageNova", function(shape, p)
	for i = 1, 46 do
		local way = around(46, i)
		local long = 0.6 + 0.4 * (i * 0.618 % 1)
		thorn(shape, { way * 0.3, way * (0.3 + long * 0.35), way * long }, 0.05 + 0.035 * long, { p.deep, p.main, p.light, p.white }, 3)
	end
end, { solid = true })

-- Broken shell of a star, radius 1.
Art.draw("mageCrust", function(shape, p)
	local dice = Random.new(33)
	for i = 1, 40 do
		local way, outline = around(40, i), {}
		for k = 1, 5 do
			local angle, r = (k + dice:NextNumber(-0.25, 0.25)) / 5 * TAU, dice:NextNumber(0.1, 0.18)
			outline[k] = v2(cos(angle), sin(angle)) * r
		end
		shape:at(CFrame.lookAt(way * dice:NextNumber(0.9, 1.04), way * 3) * CFrame.Angles(dice:NextNumber(-0.3, 0.3), dice:NextNumber(-0.3, 0.3), 0), function(one)
			one:plate(outline, { thick = 0.05, bevel = 0.018, trim = 0.026, face = i % 3 == 0 and p.white or p.light, border = p.main, edge = p.deep })
		end)
	end
end, { solid = true })

---------------------------------------------------------------- pieces: serpent
-- Skin over cross-sections along Z: { z, y, half width, half height }; ten sides,
-- coloured from the back to the belly.
local function scaled(shape, p, sections)
	local paint = { p.deep, p.main, p.main, p.light, p.rim }
	for _, skin in ipairs({ { 0.13, true }, { 0, false } }) do
		local rows = {}
		for s, one in ipairs(sections) do
			rows[s] = {}
			for i = 0, 9 do
				local angle = i / 10 * TAU
				rows[s][i] = shape:point(v3(sin(angle) * (one[3] + skin[1]), one[2] + cos(angle) * (one[4] + skin[1]), one[1] + (s == #sections and skin[1] or s == 1 and -skin[1] or 0)))
			end
		end
		for s = 1, #rows - 1 do
			for i = 0, 9 do
				local j = (i + 1) % 10
				local color = skin[2] and p.dark or paint[(i < 5 and i or 9 - i) + 1]
				if skin[2] then
					shape:quad(rows[s][i], rows[s][j], rows[s + 1][j], rows[s + 1][i], color)
				else
					shape:quad(rows[s][j], rows[s][i], rows[s + 1][i], rows[s + 1][j], color)
				end
			end
		end
	end
end

-- One ring of the body, 2 long, with a flame on its back.
Art.draw("mageSerpent", function(shape, p)
	scaled(shape, p, { { -1.1, 0, 0.84, 0.84 }, { -0.2, 0, 1, 1 }, { 0.6, 0, 1.1, 1.1 }, { 1.05, 0, 1.2, 1.2 }, { 1.1, 0, 0.8, 0.8 } })
	thorn(shape, { v3(0, 0.8, -0.8), v3(0, 2, -0.2), v3(0, 1.7, 1), v3(0, 2.7, 2.1) }, 0.4, { p.dark, p.main, p.light, p.white }, 8)
	for _, side in ipairs({ 1, -1 }) do
		thorn(shape, { v3(side * 0.9, 0.35, -0.2), v3(side * 1.5, 0.5, 0.5), v3(side * 1.4, 0.5, 1.7) }, 0.22, { p.dark, p.rim, p.white }, 5)
	end
end)
Art.draw("mageTail", function(shape, p)
	scaled(shape, p, { { -1, 0, 0.8, 0.8 }, { 0.6, 0, 0.7, 0.7 }, { 2.4, 0, 0.4, 0.4 }, { 3.6, 0, 0.1, 0.1 } })
	for i = 0, 6 do
		local angle = i / 7 * TAU
		local out = v3(cos(angle) * 0.6, sin(angle), 0)
		thorn(shape, { v3(0, 0, 2) + out * 0.2, v3(0, 0, 3.4) + out * 1.7, v3(0, 0, 5) + out * 0.7, v3(0, 0, 6.4 + i % 2 * 1.6) + out * 1.8 }, 0.5, { p.dark, p.main, p.light, p.white }, 9)
	end
end)
-- Whiskers and crest of the head, drawn to the size of the Kit's dragon.
Art.draw("mageWhiskers", function(shape, p)
	for _, side in ipairs({ 1, -1 }) do
		shape:at(CFrame.identity, function(half)
			strand(half, Art.bezier({ v3(0.4, 0, -2.4), v3(2.4, 0.9, -3.4), v3(3.2, -1.6, 0.4), v3(2, 1.6, 3.4), v3(3.6, 0.4, 6) }), function(t)
				return 0.17 * (1 - clamp(t, 0, 1)) ^ 0.7 + 0.01
			end, 18, 5, { { p.dark, 1, 0.09 }, { p.rim, 1, 0 }, { p.white, 0.5, 0 } })
			thorn(half, { v3(0.42, 0.95, 0.9), v3(0.5, 2.4, 1), v3(1.6, 3, 2.2), v3(1.3, 4.6, 2.6) }, 0.3, { p.dark, p.rim, p.white }, 9) -- antlers
			thorn(half, { v3(0.9, 2.35, 1.6), v3(1.7, 2.7, 1), v3(2.2, 3.7, 1.1) }, 0.18, { p.dark, p.rim, p.white }, 6)
		end, v3(side, 1, 1))
	end
end)

---------------------------------------------------------------- pieces: stars
-- Star chart, flat, radius 10: three circles, twelve houses and a leaning orbit.
local function chart(shape, p)
	inked(shape, p, circle(9.7, 72), 0.44, true)
	inked(shape, p, circle(8.3, 60), 0.28, true)
	for i = 0, 11 do
		local turn = CFrame.Angles(0, i / 12 * TAU, 0)
		inked(shape, p, { turn * v3(0, 0, -8.4), turn * v3(0, 0, -9.6) }, 0.26)
		local center, ring = CFrame.Angles(0, (i + 0.5) / 12 * TAU, 0) * CFrame.new(0, 0.12, -9), {}
		for k = 0, 7 do -- a star in every house
			local r = k % 2 == 0 and (i % 3 == 0 and 0.66 or 0.46) or 0.16
			ring[k] = shape:point(center * v3(sin(k / 8 * TAU) * r, 0, cos(k / 8 * TAU) * r))
		end
		local middle = shape:point(center.Position)
		for k = 0, 7 do
			shape:tri(middle, ring[k], ring[(k + 1) % 8], i % 3 == 0 and p.rim or p.white)
		end
	end
end
Art.draw("mageZodiac", chart, { flat = true }) -- only the twelve houses, for the sky
Art.draw("mageChart", function(shape, p)
	chart(shape, p)
	inked(shape, p, circle(3.2, 36), 0.3, true)
	inked(shape, p, circle(4.2, 40, v3(1.5, 0, -1.5)), 0.2, true)
	inked(shape, p, Art.polygram(8.2, 12, 5), 0.14, true)
end, { flat = true })

---------------------------------------------------------------- moving them
local function floorFrame(cast, at, lift)
	return CFrame.new(Art.floorOf(cast, at) + UP * (lift or 0.12))
end

-- Frame at `at` whose -Z looks at the camera.
local function facing(at, roll)
	return CFrame.lookAt(at, workspace.CurrentCamera.CFrame.Position) * CFrame.Angles(0, 0, roll or 0)
end

-- 0 to 1 when it opens, back to nothing when it ends.
local function pop(age, life, rise, fall)
	return math.max(overshoot(age / rise) * clamp((life - age) / fall, 0, 1), 0.01)
end

-- Raised staff of the caster.
local function staff(cast)
	return (Art.stand(cast) * CFrame.new(0.9, 4.4, -0.7)).Position
end

-- A flat piece of radius 10 lying (or standing) in `frame`.
local function seal(cast, kind, frame, radius, life, spin, fade)
	show(cast, { kind }, life, function(pieces)
		return function(age)
			local wide = radius / 10 * pop(age, life, 0.18, 0.16)
			place(pieces[1], frame * CFrame.Angles(0, age * spin, 0), v3(wide, math.min(wide, 1), wide), fade)
		end
	end)
end

-- Ring of teeth closing from `radius` to nothing.
local function crush(cast, frame, radius, life)
	show(cast, { "mageHoop" }, life, function(pieces)
		return function(age)
			local t = age / life
			local wide = radius / 10 * (1 - t ^ 1.7 * 0.92)
			place(pieces[1], frame * CFrame.Angles(0, -age * 5, 0), v3(wide, 1, wide), clamp(1 - t * 6, 0, 1))
		end
	end)
end

-- Cross of light that faces the camera.
local function flare(cast, at, size, life, roll)
	show(cast, { "mageFlare" }, life, function(pieces)
		return function(age)
			local t = age / life
			local grow = t < 0.2 and overshoot(t / 0.2) or (1 - (t - 0.2) / 0.8) ^ 1.4
			local wide = math.min(size, Kit.viewDistance(at) * 0.75) / 10 * math.max(grow, 0.01) -- thin: it hides nothing
			place(pieces[1], facing(at, (roll or 0) + t * 0.25), v3(wide, wide, 1))
		end
	end)
end

-- Something flies along path(0..1) in `seconds`, its nose ahead and light behind it.
local function fly(cast, kind, seconds, size, tail, path)
	show(cast, tail > 0 and { kind, "wake" } or { kind }, seconds, function(pieces)
		return function(age)
			local t = clamp(age / seconds, 0, 1)
			local at, ahead = path(t), path(t + 0.03)
			if (ahead - at).Magnitude < 0.01 then
				ahead = at - UP
			end
			local frame = CFrame.lookAt(at, ahead)
			place(pieces[1], frame * CFrame.Angles(0, 0, age * 14), size * math.min(1, 0.3 + t * 4))
			if pieces[2] then
				local long = tail * math.min(1, t * 2.5) + 0.02
				place(pieces[2], frame * CFrame.new(0, 0, long * 10), v3(size * 0.55, size * 0.55, long))
			end
		end
	end)
end

local function curve(from, control, to)
	return function(t)
		return from:Lerp(control, t):Lerp(control:Lerp(to, t), t)
	end
end

-- A blow with few pieces, for skills that hit many at once.
local function hit(cast, at, size, streaks)
	Energy.impact(at, cast.palette, { size = Art.fit(at, size * cast.big), streaks = Art.many(cast, streaks or 2), glints = Art.many(cast, 1), ring = false })
end

-- Cloud of an explosion: burns, turns to smoke, rises and is gone. `from` and `to` = its radius.
local function explode(cast, at, from, to, rise, life)
	show(cast, { "mageBoom", "mageSmoke" }, life, function(pieces)
		local turn = random:NextNumber(0, TAU)
		return function(age)
			local t = age / life
			local size = (from + (to - from) * easeOut(t * 2.4)) * (1 - 0.35 * clamp((t - 0.5) / 0.5, 0, 1))
			local gone = clamp((t - 0.62) / 0.38, 0, 1)
			local frame = CFrame.new(at + UP * rise * easeOut(t)) * CFrame.Angles(0, turn + age * 0.9, 0)
			local hot = age < 0.2
			place(pieces[1], frame, size, hot and 0 or 1)
			place(pieces[2], frame, size, hot and 1 or gone)
		end
	end)
end

local function spread(ground, radius, count, turn)
	local points = {}
	for i = 1, count do
		local angle = (turn or 0) + i / count * TAU
		points[i] = ground + v3(sin(angle), 0, cos(angle)) * radius
	end
	return points
end

---------------------------------------------------------------- the skills
-- Explosão Arcana: a sphere gathered overhead, thrown, and a ringed detonation.
Skills.RustySword = {
	energy = { "orb", "impact", "cracks", "slabs", "rocks" },
	pieces = { "rune", "fang" },
	play = function(cast)
		local radius, target = cast.skill.Radius, cast.target
		local ground = Art.floorOf(cast, target)
		Art.rune(cast, floorFrame(cast, target), radius, 1.2, -2)
		local orb = Energy.projectile("orb", cast.palette, { size = 2.4 * cast.big })
		local lift = (cast.big + 1) * 2.6 + 3
		local throw = cast.contact - 0.19
		Kit.animate(throw, function(alpha)
			orb:strength(0.2 + 0.8 * alpha)
			orb:place(Art.stand(cast) * CFrame.new(0, lift, -0.6 - alpha))
		end)
		cast.at(throw, function()
			Art.shoot(orb, Art.stand(cast).Position + UP * lift + cast.look * 1.6, target, 0.19, UP * 5)
		end)
		cast.hits(function()
			Art.thunder(cast, target, 1.4)
			Art.blow(cast, target + UP * 3, 9)
			for i = 0, 1 do -- rings of the broken sphere
				task.delay(i * 0.07, Energy.ring, target, cast.palette, { radius = radius * (1.1 - i * 0.2) * cast.big, time = 0.5, normal = (UP + v3(i, 0, 0)).Unit })
			end
			Energy.cracks(ground, cast.palette, { radius = radius * 0.9 * cast.big, time = 1.1, slabs = Art.many(cast, 4), rocks = Art.many(cast, 2) })
			Art.fangs(cast, ground, radius * 0.7, 5, 6 * cast.big, 0.9)
			Art.dread(cast, ground, radius, 8)
		end)
	end,
}

-- Trio de Centelhas: three darts wake on the corners of a seal and curve to their prey.
Skills.IronSword = {
	energy = { "impact" },
	pieces = { "mageTrine", "mageSpark", "wake" },
	play = function(cast)
		local FLIGHT = 0.3
		local launch, radius = cast.contact - FLIGHT, 3.3 * cast.big
		local preys = Art.preys(cast, cast.skill.Hits)
		local function corner(age, i) -- place of a dart on the turning seal
			return Art.stand(cast) * CFrame.new(0, 5, -2.6) * CFrame.Angles(0, 0, age * 5 + i / 3 * TAU) * CFrame.new(0, radius * 0.8, 0)
		end
		show(cast, { "mageTrine", "mageSpark", "mageSpark", "mageSpark" }, cast.contact + 0.2, function(pieces)
			return function(age)
				local wide = radius / 10 * pop(age, cast.contact + 0.2, 0.18, 0.18)
				place(pieces[1], Art.stand(cast) * CFrame.new(0, 5, -2.6) * CFrame.Angles(0, 0, age * 5) * CFrame.Angles(rad(90), 0, 0), v3(wide, wide, wide))
				for i = 1, 3 do
					local born = overshoot((age - i * 0.03) / 0.1)
					place(pieces[i + 1], corner(age, i) * CFrame.Angles(0, 0, age * 16), math.max(0.7 * cast.big * born, 0.01), age < launch and i <= #preys and 0 or 1)
				end
			end
		end)
		cast.at(launch, function()
			for i, prey in ipairs(preys) do
				local from = corner(launch, i).Position
				local aside = (from - Art.stand(cast).Position).Unit * 8
				fly(cast, "mageSpark", FLIGHT, 1.15 * cast.big, 0.8, curve(from, from:Lerp(prey.at, 0.45) + aside + UP * 2, prey.at))
			end
			Art.shake(cast, cast.start, 0.3)
		end)
		cast.hits(function()
			for _, prey in ipairs(preys) do
				hit(cast, prey.at, 6, 3)
				Energy.ring(prey.at, cast.palette, { radius = 6 * cast.big, time = 0.36 })
				Art.dread(cast, Art.floorOf(cast, prey.at), 4, 2)
			end
			Art.shake(cast, preys[1].at, 0.7)
		end)
	end,
}

-- Lança de Luz: three seals line up like a barrel and a knight's lance goes through them all.
Skills.SoldierSword = {
	energy = { "impact", "ring" },
	pieces = { "rune", "mageLance", "mageRay" },
	play = function(cast)
		local range, wide = cast.skill.Range, cast.skill.Width / 2
		local FLIGHT = 0.12
		-- from above his shoulder down to the end of the line: he does not hide it from himself
		local base = CFrame.lookAt((Art.stand(cast) * CFrame.new(2.7, 5.4, 0)).Position, cast.target + UP * 0.4)
		local fire = cast.contact - 0.05
		for i = 0, 2 do -- the barrel
			cast.at(0.06 + i * 0.09, function()
				Art.rune(cast, base * CFrame.new(0, 0, -5 - i * 4) * CFrame.Angles(rad(90), 0, 0), (3 - i * 0.6) * cast.big, cast.contact + 0.02 - i * 0.05, i % 2 == 0 and 6 or -6)
			end)
		end
		show(cast, { "mageLance" }, cast.contact + 0.62, function(pieces)
			return function(age)
				local size = 0.92 * cast.big
				local run = clamp((age - fire) / FLIGHT, 0, 1)
				local z = 1.5 * sin(clamp(age / fire, 0, 1) * math.pi * 0.5) - run * (range - 9 * size) -- draws back, then thrusts
				local out = clamp((cast.contact + 0.62 - age) / 0.16, 0.01, 1)
				local thick = size * overshoot(age / 0.2) * out
				place(pieces[1], base * CFrame.new(0, 0, z - 1) * CFrame.Angles(0, 0, age * (age < fire and 5 or 26)), v3(math.max(thick, 0.01), math.max(thick, 0.01), size * (0.4 + 0.6 * clamp(age / 0.2, 0, 1))))
			end
		end)
		cast.at(fire, function() -- the light it leaves
			show(cast, { "mageRay" }, 0.5, function(pieces)
				return function(age)
					local fat = 0.75 * cast.big * clamp((0.5 - age) / 0.36, 0.02, 1)
					place(pieces[1], base * CFrame.new(0, 0, -3), v3(fat, fat, (range - 4) / 10 * clamp(age / FLIGHT, 0.05, 1)))
				end
			end)
		end)
		cast.hits(function()
			Art.shake(cast, cast.start, 0.9)
			for i = 1, 3 do
				local at = (base * CFrame.new(0, 0, -range * (i * 0.32 - 0.04))).Position
				task.delay(i * 0.025, function()
					Energy.ring(at, cast.palette, { radius = (wide + 1.6) * cast.big, time = 0.36, normal = cast.look })
				end)
			end
			local tip = (base * CFrame.new(0, 0, -range)).Position
			Art.blow(cast, tip, 7)
			Art.dread(cast, Art.floorOf(cast, cast.start:Lerp(cast.target, 0.6)), 8, 4)
		end)
	end,
}

-- Prisma de Safira: a great sapphire drinks one ray and breaks it from prism to prism.
Skills.KnightBlade = {
	energy = { "impact", "ring" },
	pieces = { "magePrism", "mageRay", "mageHoop", "mageFlare" },
	play = function(cast)
		local LIFE = 0.75
		local preys = Art.preys(cast, cast.skill.Hits)
		local heart = (Art.stand(cast) * CFrame.new(0, 7.2, -5)).Position
		local size = 2 * cast.big
		local points = { heart }
		for i, prey in ipairs(preys) do
			points[i + 1] = v3(prey.at.X, Art.floorOf(cast, prey.at).Y + 8.4 + i % 2 * 1.8, prey.at.Z)
		end
		show(cast, { "magePrism" }, cast.contact + LIFE, function(pieces)
			return function(age)
				local grow = pop(age, cast.contact + LIFE, 0.3, 0.14)
				local kick = 1 + 0.25 * clamp(1 - math.abs(age - cast.contact) / 0.1, 0, 1)
				place(pieces[1], CFrame.new(heart + UP * 0.3 * sin(age * 6)) * CFrame.Angles(0.12, age * 5 + 3 * easeOut(age / 0.4), 0.1), size * grow * kick)
			end
		end)
		crush(cast, CFrame.new(heart), 6 * cast.big, cast.contact - 0.08)
		local function ray(delay, from, to, width) -- straight and hard, unlike lightning
			cast.at(cast.contact + delay, function()
				local life = LIFE - delay - 0.1
				show(cast, { "mageRay" }, life, function(pieces)
					return function(age)
						local fat = width * cast.big * clamp((life - age) / 0.2, 0.02, 1) * (age < 0.06 and 1.8 or 1 + 0.12 * sin(age * 70))
						place(pieces[1], CFrame.lookAt(from, to) * CFrame.Angles(0, 0, age * 7), v3(fat, fat, (to - from).Magnitude / 10 * clamp(age / 0.04, 0.05, 1)))
					end
				end)
			end)
		end
		ray(-0.1, staff(cast), heart, 0.42)
		for i, prey in ipairs(preys) do
			local step = (i - 1) * 0.03
			local at = points[i + 1]
			ray(step, points[i], at, 0.42)
			ray(step + 0.03, at, prey.at, 0.6)
			show(cast, { "magePrism" }, cast.contact + LIFE - 0.06, function(pieces)
				local born = 0.2 + i * 0.04
				return function(age)
					local grow = age < born and 0.01 or pop(age - born, cast.contact + LIFE - 0.06 - born, 0.14, 0.12)
					place(pieces[1], CFrame.new(at) * CFrame.Angles(0, -age * 6 + i, 0.2), 1.25 * cast.big * grow)
				end
			end)
			cast.at(cast.contact + step + 0.02, function()
				hit(cast, prey.at, 5.5, 2)
				Energy.ring(Art.floorOf(cast, prey.at) + UP * 0.4, cast.palette, { radius = 5.5 * cast.big, time = 0.4 })
			end)
			cast.at(cast.contact + LIFE - 0.1, Energy.glint, at, cast.palette, { size = 3.4, time = 0.3 })
		end
		cast.at(cast.contact, function()
			flare(cast, heart, 9 * cast.big, 0.34)
			Art.thunder(cast, preys[1].at, 1)
			Art.dread(cast, Art.floorOf(cast, preys[1].at), 7, 5)
		end)
		cast.at(cast.contact + LIFE - 0.1, Energy.impact, heart, cast.palette, { size = 2.8, streaks = 3, glints = 2, ring = false })
	end,
}

-- Sifão Rubro: arms of blood close on a boiling heart, it bursts and flies back to him.
Skills.RedcliffSword = {
	energy = { "impact", "ring", "cracks", "slabs", "rocks", "wisps" },
	pieces = { "mageHoop", "mageArm", "mageBlood", "mageCrown", "mageClot", "wake" },
	play = function(cast)
		local radius, ground = cast.skill.Radius, Art.floorOf(cast, cast.target)
		local heart = ground + UP * 5.6
		seal(cast, "mageHoop", CFrame.new(ground + UP * 0.12), radius, cast.contact + 0.3, -3)
		local kinds = { "mageBlood" }
		for _ = 1, math.max(3, Art.many(cast, 6)) do
			table.insert(kinds, "mageArm")
		end
		show(cast, kinds, cast.contact + 0.1, function(pieces)
			return function(age)
				local t = clamp(age / cast.contact, 0, 1)
				local throb = 1 + 0.1 * sin(age * 40) * t
				place(pieces[1], CFrame.new(heart) * CFrame.Angles(0, age * 4, 0), (0.4 + 3 * easeOut(t)) * cast.big * throb * (age > cast.contact and 1.4 or 1))
				for i = 2, #pieces do -- they grow out of the floor and lean over the heart
					local up = overshoot((age - i * 0.015) / 0.24) * clamp((cast.contact + 0.1 - age) / 0.1, 0.02, 1)
					local size = 1.05 * cast.big * (i % 2 == 0 and 1 or 0.76)
					local turn = CFrame.Angles(0, i / (#pieces - 1) * TAU + t * 0.7, 0)
					place(pieces[i], CFrame.new(ground) * turn * CFrame.new(0, -10 * size * (1 - up), radius * (0.86 - 0.36 * t ^ 2)) * CFrame.Angles(rad(12 - 20 * t), 0, 0), v3(size, size * math.max(up, 0.1), size))
				end
			end
		end)
		cast.hits(function()
			Art.thunder(cast, cast.target, 1.4)
			Art.blow(cast, heart, 8)
			show(cast, { "mageCrown", "mageCrown" }, 0.62, function(pieces)
				return function(age)
					for i, piece in ipairs(pieces) do -- a tall crown inside a wide one
						local t = clamp(age / 0.62, 0, 1)
						local out = easeOut(t * 2) * (i == 1 and 1 or 0.62)
						local high = radius * (i == 1 and 0.72 or 1.2) * sin(math.pi * clamp(t * 0.94 + 0.12, 0, 1)) ^ 0.8
						local wide = radius * 0.84 * cast.big * math.max(out, 0.05)
						place(piece, CFrame.new(ground - UP * 0.2) * CFrame.Angles(0, i, 0), v3(wide, math.max(high * cast.big, 0.05), wide))
					end
				end
			end)
			Energy.cracks(ground, cast.palette, { radius = radius, time = 1.1, slabs = Art.many(cast, 5), rocks = 0 })
			Energy.ring(ground + UP * 0.6, cast.palette, { radius = radius * 1.1 * cast.big, time = 0.45 })
			Art.dread(cast, ground, radius, 6)
		end)
		for i = 1, math.max(3, Art.many(cast, 7)) do -- the life it stole
			cast.at(cast.contact + 0.12 + i * 0.05, function()
				local from = heart + v3(sin(i * 2.4), 0.3, cos(i * 2.4)) * 4
				local home = Art.stand(cast).Position + UP * 0.6
				local side = Art.stand(cast).RightVector * ((i % 2 == 0 and 1 or -1) * (3 + i))
				fly(cast, "mageClot", 0.42, 0.95 * cast.big, 0.45, function(t) -- slow to leave, then it rushes
					return curve(from, from:Lerp(home, 0.35) + side + UP * (4 + i % 3 * 2), home)(t ^ 1.6)
				end)
			end)
		end
		cast.at(cast.contact + 0.6, function()
			local at = Art.stand(cast).Position
			Energy.ring(Art.floorOf(cast, at) + UP * 0.3, cast.palette, { radius = 5, time = 0.5 })
			Energy.wisps(cast.root or at, cast.palette, { radius = 2, height = 6, count = Art.many(cast, 4), time = 0.5, drop = cast.drop })
		end)
	end,
}

-- Nevasca: a snow crystal opens in the sky, the wind closes the area and lances fall.
Skills.FrostFang = {
	energy = { "impact", "ring", "cracks" },
	pieces = { "mageFlake", "mageGust", "lance", "ice", "wake" },
	play = function(cast)
		local radius, ground = cast.skill.Radius, Art.floorOf(cast, cast.target)
		local life = cast.last + 0.6
		local sky = CFrame.new(ground + UP * 19) * CFrame.lookAt(Vector3.zero, cast.look).Rotation * CFrame.Angles(rad(52), 0, 0)
		seal(cast, "mageFlake", CFrame.new(ground + UP * 0.12), radius, life, 0.7, 0.4)
		show(cast, { "mageFlake", "mageGust", "mageGust" }, life, function(pieces)
			return function(age)
				local wide = radius / 10 * 1.05 * cast.big * pop(age, life, 0.3, 0.2)
				local beat = 1 + 0.06 * clamp(1 - (age - cast.contact) % cast.skill.Interval / 0.1, 0, 1)
				place(pieces[1], sky * CFrame.Angles(0, age * 1.3, 0), v3(wide * beat, 1, wide * beat))
				for i = 2, 3 do -- wind, the inner one lower and faster
					local far = radius / 10 * (i == 2 and 1.02 or 0.6) * pop(age - 0.1, life - 0.1, 0.3, 0.3)
					place(pieces[i], CFrame.new(ground + UP * (i == 2 and 0.6 or 2.2)) * CFrame.Angles(0, age * (i == 2 and 5 or 8.5), 0), v3(far, i == 2 and 1.45 or 1.7, far))
				end
			end
		end)
		cast.hits(function(n)
			local count = math.max(1, Art.many(cast, 3))
			for i = 1, count do
				local angle = n * 2.4 + i / count * TAU
				local at = ground + v3(sin(angle), 0, cos(angle)) * radius * (i == 1 and 0.36 or random:NextNumber(0.55, 0.85))
				local size = (i == 1 and 1.35 or 0.85) * cast.big
				Art.fall(cast, "lance", at, { size = size, seconds = 0.2, stay = 0.4, from = UP * 18 - cast.look * 3, light = i == 1 and 0.9 or 0, done = function()
					Energy.ring(at + UP * 0.4, cast.palette, { radius = 5 * size, time = 0.36 })
					if i == 1 then
						hit(cast, at + UP * 2, 5, 3)
						Art.fangs(cast, at, 1.8, 3, 4 * cast.big, 0.5, "ice")
					end
				end })
			end
		end, 0.2)
		cast.hits(function(n)
			if n == 1 then
				Art.thunder(cast, cast.target, 0.8)
				Art.dread(cast, ground, radius, 6)
			else
				Art.shake(cast, cast.target, 0.4)
			end
		end)
	end,
}

-- Meteoro: a burning mountain comes down across the sky and leaves a cloud of fire.
Skills.FlameEdge = {
	energy = { "impact", "ring", "cracks", "slabs", "rocks", "flames" },
	pieces = { "rune", "mageMeteor", "mageBoom", "mageSmoke", "mageFlare", "wake" },
	play = function(cast)
		local radius, ground = cast.skill.Radius, Art.floorOf(cast, cast.target)
		local FALL = 0.42
		local right = cast.look:Cross(UP)
		local from = ground + UP * 40 + right * 24 + cast.look * 6
		Art.rune(cast, CFrame.new(ground + UP * 0.12), radius, cast.contact + 0.3, 2)
		cast.at(cast.contact - FALL, function()
			local size = 4.6 * cast.big
			show(cast, { "mageMeteor", "wake" }, FALL, function(pieces)
				local way = CFrame.lookAt(from, ground)
				return function(age)
					local t = clamp(age / FALL, 0, 1)
					local at = from:Lerp(ground + UP * size * 0.4, t ^ 1.25)
					local frame = way.Rotation + at
					place(pieces[1], frame * CFrame.Angles(0, 0, age * 5), size * (0.5 + 0.5 * t))
					local long = 0.2 + 2.2 * t
					place(pieces[2], frame * CFrame.new(0, 0, long * 10), v3(size * 0.7, size * 0.7, long))
				end
			end)
		end)
		cast.hits(function()
			Art.thunder(cast, cast.target, 2.2)
			flare(cast, ground + UP * 5, 24 * cast.big, 0.3)
			explode(cast, ground + UP * 4, 4.5, radius * 0.7 * cast.big, 8, 1.05)
			for i, at in ipairs(spread(ground + UP * 1.6, radius * 0.56, math.max(1, Art.many(cast, 3)), 0.5)) do
				task.delay(0.04 + i * 0.03, function()
					if not cast.stopped then
						explode(cast, at, 2, radius * (0.3 + i % 2 * 0.08) * cast.big, 2.5, 0.8)
					end
				end)
			end
			for i = 0, 1 do
				task.delay(i * 0.08, Energy.ring, ground + UP * (0.6 + i), cast.palette, { radius = radius * (1.2 - i * 0.3) * cast.big, time = 0.5 })
			end
			Energy.cracks(ground, cast.palette, { radius = radius * 1.05, time = 1.2, slabs = Art.many(cast, 7), rocks = Art.many(cast, 4) })
			Art.dread(cast, ground, radius, 8)
		end)
		cast.at(cast.contact + 0.2, function()
			Art.blaze(cast, spread(ground, radius * 0.6, 3), { time = 0.8, height = 6, count = 4 })
		end)
	end,
}

-- Julgamento da Tormenta: eight thunder drums sound, one for every bolt that falls.
Skills.StormCleaver = {
	energy = { "impact", "ring", "arcs" },
	pieces = { "mageDrum", "mageHalo", "mageCloud", "bolt1", "bolt2", "mageFlare" },
	play = function(cast)
		local LIFE, STEP = 0.95, 0.03
		local preys = Art.preys(cast, cast.skill.Hits)
		local middle = Vector3.zero
		for _, prey in ipairs(preys) do
			middle += prey.at / #preys
		end
		local sky = Art.floorOf(cast, middle) + UP * 21
		local kinds = { "mageHalo" }
		for i = 1, 8 do
			kinds[i + 1] = "mageDrum"
		end
		show(cast, kinds, cast.contact + LIFE, function(pieces)
			return function(age)
				local radius = 4.6 * cast.big
				local shut = clamp((cast.contact + LIFE - age) / 0.16, 0.01, 1)
				local frame = Art.stand(cast) * CFrame.new(0, 6.6 * cast.big, -2.6) * CFrame.Angles(rad(8), 0, 0)
				local wide = radius / 10 * overshoot(age / 0.24) * shut
				place(pieces[1], frame * CFrame.Angles(0, 0, -age * 0.8), math.max(wide, 0.01))
				for i = 1, 8 do
					local born = overshoot((age - i * 0.035) / 0.12) * shut
					local since = age - cast.contact - (i - 1) * STEP
					local beat = since > 0 and math.max(0, 1 - since / 0.22) or 0
					local out = frame * CFrame.Angles(0, 0, -age * 0.8 - (i - 1) / 8 * TAU) * CFrame.new(0, radius * (1 + beat * 0.12), 0)
					place(pieces[i + 1], out, math.max(1.12 * cast.big * born * (1 + beat * 0.55), 0.01))
				end
			end
		end)
		show(cast, { "mageCloud" }, cast.contact + LIFE, function(pieces)
			return function(age)
				local grow = pop(age - 0.08, cast.contact + LIFE - 0.08, 0.32, 0.22)
				place(pieces[1], CFrame.new(sky) * CFrame.Angles(0, age * 0.8, 0), v3(1.75 * grow, 1.1 * grow, 1.75 * grow) * cast.big)
			end
		end)
		cast.at(cast.contact, function()
			Art.thunder(cast, preys[1].at, 2)
			flare(cast, preys[1].at + UP * 2, 18 * cast.big, 0.3)
			Art.dread(cast, Art.floorOf(cast, middle), 14, 6)
		end)
		for i, prey in ipairs(preys) do
			local ground = Art.floorOf(cast, prey.at)
			cast.at(cast.contact + (i - 1) * STEP, function()
				local top = sky + (ground - sky) * v3(0.55, 0, 0.55)
				Art.bolt(cast, top, ground, { width = 2 * cast.big, time = 0.36 })
				hit(cast, prey.at, 6.5, 1)
				Energy.ring(ground + UP * 0.4, cast.palette, { radius = 7 * cast.big, time = 0.45 })
				if i > 1 then
					Art.bolt(cast, preys[i - 1].at + UP, prey.at + UP, { width = 1 * cast.big, time = 0.26 })
				end
			end)
			if i % 2 == 1 and cast.detail > 0 then -- the storm answers once more
				cast.at(cast.contact + 0.34 + i * STEP, function()
					Art.bolt(cast, sky + v3(random:NextNumber(-8, 8), 0, random:NextNumber(-8, 8)), ground, { width = 1.3 * cast.big, time = 0.26 })
					hit(cast, prey.at, 4, 0)
				end)
			end
		end
	end,
}

-- Horizonte de Eventos: a hole with its burning disk lifts the floor and swallows it.
Skills.VoidReaper = {
	energy = { "impact", "ring", "thorns", "cracks", "slabs" },
	pieces = { "hole", "mageDisk", "mageLens", "mageTile", "mageHoop", "mageFlare", "mageNova", "wake" },
	play = function(cast)
		local radius, ground = cast.skill.Radius, Art.floorOf(cast, cast.target)
		local size = 5.4 * cast.big
		local heart = ground + UP * 12.5
		local open, life = cast.contact - 0.16, cast.last - cast.contact + 0.5
		-- a seed thrown from the staff
		fly(cast, "hole", open, 0.75, 0.6, curve(staff(cast), staff(cast):Lerp(heart, 0.5) + UP * 6, heart))
		crush(cast, CFrame.new(ground + UP * 0.12), radius, open)
		cast.at(open, function()
			local kinds = { "hole", "mageLens", "mageDisk", "mageDisk" }
			for i = 1, math.max(5, Art.many(cast, 18)) do
				kinds[i + 4] = i % 3 == 0 and "wake" or "mageTile"
			end
			show(cast, kinds, life, function(pieces)
				local lean = CFrame.lookAt(Vector3.zero, cast.look) * CFrame.Angles(rad(-13), 0, rad(10))
				return function(age)
					local grown = overshoot(age / 0.26) * clamp((life - age) / 0.2, 0.01, 1) ^ 1.5
					local since = (age - 0.16) % cast.skill.Interval -- it swallows at every tick
					local beat = 1 + 0.12 * clamp(1 - since / 0.12, 0, 1)
					place(pieces[1], CFrame.new(heart), size * grown * beat)
					place(pieces[2], facing(heart), size * grown * (1 + 0.03 * sin(age * 30)))
					local disk = size * 0.35 * grown
					place(pieces[3], CFrame.new(heart) * lean * CFrame.Angles(0, -age * 7, 0), v3(disk, disk, disk))
					local wide = radius / 10 * grown
					place(pieces[4], CFrame.new(ground + UP * 0.14) * CFrame.Angles(0, -age * 3, 0), v3(wide, 1, wide), 0.25)
					for i = 5, #pieces do
						local turn = age * (0.75 + i % 3 * 0.1) + i * 0.618
						local run = turn % 1
						local angle = i * 2.4 + math.floor(turn) * 1.9 - run * 3.6
						local far = radius * (1 - run) ^ 0.8
						local at = ground + v3(sin(angle) * far, (heart.Y - ground.Y) * easeOut(run * 0.9) ^ 1.4, cos(angle) * far)
						local shown = math.min(1, run * 7) * math.min(1, (1 - run) * 4) * grown
						if (i - 4) % 3 == 0 then
							local thick = 0.6 * shown + 0.01
							place(pieces[i], CFrame.lookAt(at, heart), v3(thick, thick, 0.7 * shown + 0.01))
						else
							place(pieces[i], CFrame.new(at) * CFrame.Angles(turn * 6, i, turn * 5), math.max((0.8 + i % 4 * 0.28) * shown, 0.01))
						end
					end
				end
			end)
		end)
		cast.hits(function(n)
			crush(cast, CFrame.new(ground + UP * 0.3), radius, 0.28)
			if n == 1 then
				Art.thunder(cast, heart, 1.5)
				Energy.cracks(ground, cast.palette, { radius = radius, time = life + 0.4, slabs = 0, rocks = 0 })
				Art.dread(cast, ground, radius, 8)
			else
				Art.shake(cast, heart, 0.55)
			end
			for i = 1, math.max(1, Art.many(cast, 2)) do
				local foot = Art.scatter(cast, ground, radius * 0.8)
				Energy.thorns(heart, foot, cast.palette, { width = 1.1, time = 0.26 })
				if i == 1 then
					hit(cast, foot + UP * 2, 5, 3)
				end
			end
		end)
		cast.at(open + life - 0.05, function() -- it falls into itself
			Art.shake(cast, heart, 1.6)
			flare(cast, heart, 30 * cast.big, 0.42, 0.3)
			show(cast, { "mageNova" }, 0.4, function(pieces)
				return function(age)
					local t = age / 0.4
					place(pieces[1], CFrame.new(heart) * CFrame.Angles(0, t, 0), 2 + radius * 0.75 * easeOut(t), t ^ 2)
				end
			end)
			Energy.ring(heart, cast.palette, { radius = radius * 1.1, time = 0.45, normal = UP + cast.look * -0.2 })
			Energy.ring(ground + UP * 0.6, cast.palette, { radius = radius * 1.15, time = 0.5 })
			hit(cast, heart, 9, 6)
		end)
	end,
}

-- Supernova: a star is born, falls back into a point of light, and takes everything with it.
Skills.SolarBrand = {
	energy = { "impact", "ring", "cracks", "slabs", "rocks", "flames" },
	pieces = { "rune", "sun", "corona", "mageHoop", "mageNova", "mageCrust", "mageFlare" },
	play = function(cast)
		local radius, ground = cast.skill.Radius, Art.floorOf(cast, cast.target)
		local heart = ground + UP * 8.5
		local contact = cast.contact
		Art.rune(cast, CFrame.new(ground + UP * 0.12), radius, contact + 0.5, 1.5)
		Art.sun(cast, contact, function(age)
			local born, shrink = overshoot(age / 0.2), clamp((age - 0.24) / (contact - 0.28), 0, 1)
			local size = 7.4 * cast.big * born * (1 - shrink ^ 1.6 * 0.93)
			return heart, math.max(size, 0.05)
		end)
		for i = 0, 2 do -- its light is drawn back in
			cast.at(0.2 + i * 0.05, function()
				crush(cast, CFrame.new(heart) * CFrame.Angles(i * 1.1, 0.4 * i, i * 0.7), 15 - i * 2, contact - 0.2 - i * 0.05)
			end)
		end
		cast.hits(function()
			Art.thunder(cast, cast.target, 2.8)
			flare(cast, heart, 46 * cast.big, 0.5)
			show(cast, { "mageNova", "mageNova", "mageCrust" }, 0.95, function(pieces)
				return function(age)
					local t = age / 0.95
					local out = 2 + radius * 1.25 * cast.big * easeOut(t * 1.9)
					local thin = clamp((0.6 - age) / 0.4, 0, 1)
					place(pieces[1], CFrame.new(heart) * CFrame.Angles(0, age, 0), out * (0.5 + 0.5 * thin), 1 - thin ^ 0.5)
					place(pieces[2], CFrame.new(heart) * CFrame.Angles(1.3, -age, 0.7), out * 0.66 * (0.4 + 0.6 * thin), 1 - thin ^ 0.5)
					place(pieces[3], CFrame.new(heart) * CFrame.Angles(age * 0.5, age * 0.9, 0), out * 0.92, clamp((t - 0.55) / 0.45, 0, 1))
				end
			end)
			Art.sun(cast, 0.9, function(age) -- what is left of it
				return heart, (2 + 3.4 * sin(clamp(age / 0.9, 0, 1) * math.pi) ^ 0.6) * cast.big * clamp((0.9 - age) / 0.25, 0.02, 1)
			end)
			for i = 0, 2 do
				task.delay(i * 0.06, Energy.ring, heart, cast.palette, { radius = radius * (1.3 - i * 0.2) * cast.big, time = 0.65, normal = (UP - cast.look * 0.55 + cast.look:Cross(UP) * ({ 0.35, -0.6, 1.5 })[i + 1]).Unit })
			end
			Art.blow(cast, heart, 17, false)
			Energy.cracks(ground, cast.palette, { radius = radius * 1.05, time = 1.25, slabs = Art.many(cast, 8), rocks = Art.many(cast, 4) })
			Energy.ring(ground + UP * 0.5, cast.palette, { radius = radius * 1.2, time = 0.6 })
			Art.dread(cast, ground, radius, 9)
		end)
		cast.at(contact + 0.3, function()
			Art.blaze(cast, spread(ground, radius * 0.62, 3), { time = 0.7, height = 6, count = 4 })
		end)
	end,
}

-- Serpente Dracônica: a dragon with a body of forty studs leaves a gate, devours the line
-- bite by bite and climbs away into the sky.
Skills.DragonFury = {
	energy = { "impact", "ring", "cracks", "flames" },
	pieces = { "mageHoop", "dragon", "dragonJaw", "mageWhiskers", "mageSerpent", "mageTail" },
	play = function(cast)
		local range, wide = cast.skill.Range, cast.skill.Width / 2
		local base = CFrame.lookAt(Art.floorOf(cast, cast.start), Art.floorOf(cast, cast.start) + cast.look)
		local size = 1.7 * math.sqrt(cast.big)
		local gap, rings = 1.95 * size, math.max(9, Art.many(cast, 17))
		local begin = cast.contact - 0.2
		local FAR, COIL = range + 2, 9.5 -- where it takes off, and the radius of its climb
		-- The way: from the gate, which hangs in the sky beside him, down to the floor,
		-- swaying along the line, then a coil that climbs out of sight.
		local function way(s)
			local down = clamp(s / 16, 0, 1)
			down = down * down * (3 - 2 * down)
			local sway = clamp((s - 6) / 12, 0, 1) * clamp((FAR - s) / 10, 0, 1) * (wide - 2)
			local up = math.max(0, s - FAR) / (COIL * 1.12)
			return base * v3(
				8.5 * (1 - down) + sway * sin(s * 0.25) - COIL * (1 - cos(up)),
				15.5 - 9.5 * down + sway * 0.3 * sin(s * 0.31) + up * COIL * 0.75,
				-1 - math.min(s, FAR) * 0.95 - COIL * sin(up))
		end
		local spots, TURN = { [0] = way(0) }, 0 -- one place for every stud of its length
		do
			local at, s, walked = spots[0], 0, 0
			while #spots < 135 do
				s += 0.2
				local now = way(s)
				walked += (now - at).Magnitude
				at = now
				if walked >= #spots + 1 then
					table.insert(spots, now)
				end
				if s < FAR then
					TURN = walked
				end
			end
		end
		local function path(s) -- s = studs from the gate
			local i = clamp(math.floor(s), 0, #spots - 1)
			return spots[i]:Lerp(spots[i + 1], s - i)
		end
		local speed = (TURN + 2) / (cast.last - begin)
		local function frameAt(s, roll)
			local at = path(s)
			return CFrame.lookAt(at, path(s + 1.2)) * CFrame.Angles(0, 0, roll)
		end
		local gate = frameAt(0, 0)
		cast.at(0.04, function()
			for i = 0, 1 do -- open rings: his body shows through them
				seal(cast, "mageHoop", gate * CFrame.new(0, 0, 0.4 - i * 1.6) * CFrame.Angles(rad(90), 0, 0), (5.6 - i * 1.2) * cast.big, begin + rings * gap / speed + 0.2, i == 0 and 5 or -8)
			end
		end)
		local kinds = { "dragon", "dragonJaw", "mageWhiskers" }
		for _ = 1, rings do
			table.insert(kinds, "mageSerpent")
		end
		table.insert(kinds, "mageTail")
		cast.at(begin, function()
			local GONE = TURN + 48
			show(cast, kinds, 1.98, function(pieces)
				return function(age)
					local head = age * speed + 45 * math.max(0, age + begin - cast.last) ^ 2 -- away it goes faster
					local function seen(s) -- comes out of the gate, melts in the sky
						return clamp(s / 1.5, 0, 1) * clamp((GONE + 8 - s) / 16, 0, 1) * (1 + 0.3 * clamp(s / TURN, 0, 1)) -- larger as it goes away
					end
					local shown = math.max(seen(head) * size * 1.3, 0.01)
					local bite = 0.5 - 0.5 * cos((age + begin - cast.contact) / cast.skill.Interval * TAU) -- shut on every tick
					local frame = frameAt(head, 0.3 * sin(head * 0.27))
					local gone = seen(head) <= 0 and 1 or 0
					place(pieces[1], frame * CFrame.Angles(rad(12) * bite, 0, 0), shown, gone)
					place(pieces[2], frame * CFrame.new(0, -0.22 * shown, 0) * CFrame.Angles(rad(-6 - 38 * bite), 0, 0), shown, gone)
					place(pieces[3], frame * CFrame.Angles(rad(12) * bite, 0, 0.12 * sin(age * 20)), shown, gone)
					for i = 1, rings + 1 do
						local s = head - 1.7 * size - i * gap * 0.98
						local much = seen(s)
						local slim = 0.92 * (1 - 0.42 * (i / rings) ^ 2) * (i == 1 and 0.86 or 1)
						local fat = math.max(size * slim * much, 0.01)
						place(pieces[3 + i], frameAt(s, 0.3 * sin(s * 0.27)), v3(fat, fat, size * 1.08), much <= 0 and 1 or 0)
					end
				end
			end)
		end)
		cast.hits(function(n)
			local s = speed * (cast.contact + (n - 1) * cast.skill.Interval - begin)
			local at = path(clamp(s - 9, 12, TURN)) + cast.look:Cross(UP) * (n % 2 == 0 and 3 or -3) -- beside the neck: the head stays clear
			local ground = Art.floorOf(cast, at)
			if n == 1 then
				Art.thunder(cast, cast.start, 1.6)
				Art.dread(cast, Art.floorOf(cast, cast.start:Lerp(cast.target, 0.5)), range * 0.4, 9)
			else
				Art.shake(cast, at, 1.2, 90)
			end
			hit(cast, at, 7, 3)
			Energy.ring(path(clamp(s - 4, 8, TURN)), cast.palette, { radius = (wide + 1.5) * cast.big, time = 0.42, normal = cast.look })
			Energy.cracks(ground, cast.palette, { radius = wide * 1.3, time = 0.75, slabs = 0, rocks = 0 })
			Art.blaze(cast, { ground }, { time = 0.8, radius = 3, height = 7, count = 3 })
		end)
		cast.at(cast.last + 0.05, function() -- the floor burns where it takes off
			local ground = Art.floorOf(cast, path(TURN))
			for i = 0, 1 do
				Energy.ring(ground + UP * (0.5 + i * 2), cast.palette, { radius = wide * (2 - i * 0.5) * cast.big, time = 0.55 })
			end
		end)
	end,
}

-- Chuva de Constelações: a phoenix of twelve stars is drawn over the field; its stars fall
-- one by one and its heart comes last.
local PHOENIX = { -- in the order they fall: place of each star, wings 22 wide
	v2(11, 1.4), v2(-11, 1.4), v2(3.4, -8.6), v2(-3.4, -8.6), v2(7.6, 5.4), v2(-7.6, 5.4),
	v2(0, 9), v2(4, 2.6), v2(-4, 2.6), v2(0, -4.6), v2(0, 5), v2(0, 0.8),
}
local LINKS = { { 1, 5 }, { 2, 6 }, { 5, 8 }, { 6, 9 }, { 8, 12 }, { 9, 12 }, { 7, 11 }, { 11, 12 }, { 12, 10 }, { 10, 3 }, { 10, 4 }, { 1, 8 }, { 2, 9 } }
Skills.CelestialEdge = {
	energy = { "impact", "ring", "cracks", "slabs", "pillar" },
	pieces = { "mageChart", "mageZodiac", "star", "mageRay", "mageFlare", "wake" },
	play = function(cast)
		local FALL = 0.24
		local radius, ground = cast.skill.Radius, Art.floorOf(cast, cast.target)
		local ticks, interval = cast.skill.Ticks, cast.skill.Interval
		local sky = CFrame.lookAt(Vector3.zero, cast.look).Rotation * CFrame.Angles(rad(24), 0, 0) + ground + UP * 19
		local size = 1.3 * math.sqrt(cast.big)
		local function home(i)
			return (sky * CFrame.new(PHOENIX[i].X * size, PHOENIX[i].Y * size, 0)).Position
		end
		local function leaves(i)
			return cast.contact + (i - 1) * interval - FALL
		end
		local life = cast.last + 0.35
		seal(cast, "mageChart", CFrame.new(ground + UP * 0.12), radius, cast.last + 0.7, 0.5)
		local kinds = { "mageZodiac" }
		for i = 1, ticks do
			kinds[i + 1] = "star"
		end
		for i = 1, #LINKS do
			kinds[i + ticks + 1] = "mageRay"
		end
		show(cast, kinds, life, function(pieces)
			return function(age)
				local wide = 1.75 * size * pop(age, life, 0.3, 0.3)
				place(pieces[1], sky * CFrame.new(0, 0, -2) * CFrame.Angles(rad(90), 0, 0) * CFrame.Angles(0, age * 0.4, 0), v3(wide, 1, wide))
				for i = 1, ticks do
					local born, left = overshoot((age - 0.02 * i) / 0.14), leaves(i) - age
					local swell = 1 + 0.6 * clamp(1 - left / 0.16, 0, 1) -- it flares before it falls
					local twinkle = 1 + 0.12 * sin(age * 12 + i * 2)
					local frame = CFrame.lookAt(home(i), workspace.CurrentCamera.CFrame.Position) * CFrame.Angles(0, 0, sin(age * 3 + i) * 0.3)
					place(pieces[i + 1], frame, math.max((i == ticks and 2.5 or 1.6) * size * born * swell * twinkle, 0.01), left > 0 and 0 or 1)
				end
				for i, link in ipairs(LINKS) do -- a line goes out with the first of its stars
					local from, to = home(link[1]), home(link[2])
					local left = leaves(math.min(link[1], link[2])) - age
					local fat = 0.2 * size * clamp(left / 0.1, 0.02, 1)
					place(pieces[i + ticks + 1], CFrame.lookAt(from, to), v3(fat, fat, (to - from).Magnitude / 10 * clamp((age - 0.16 - i * 0.012) / 0.14, 0.01, 1)), left > 0 and age > 0.16 and 0 or 1)
				end
			end
		end)
		cast.at(cast.contact, function()
			Art.thunder(cast, cast.target, 1)
			Art.dread(cast, ground, radius, 9)
		end)
		for n = 1, ticks do
			local final = n == ticks
			local angle, far = n * 2.4, radius * (final and 0 or 0.28 + 0.56 * (n * 0.618 % 1))
			local at = ground + v3(sin(angle), 0, cos(angle)) * far
			local big = (final and 4 or 2.2) * cast.big
			cast.at(leaves(n), function()
				local from = home(n)
				show(cast, { "star", "wake", "wake" }, FALL, function(pieces)
					local way = CFrame.lookAt(from, at)
					return function(age)
						local t = clamp(age / FALL, 0, 1) ^ 1.5
						local now = from:Lerp(at + UP * big * 0.6, t)
						place(pieces[1], facing(now, age * 16), big * (0.7 + 0.3 * t))
						for i = 2, 3 do -- a wide tail and a long thin one
							local long = (now - from).Magnitude / 10 * (i == 2 and 0.6 or 1) + 0.02
							local fat = big * (i == 2 and 0.62 or 0.3)
							place(pieces[i], (way.Rotation + now) * CFrame.new(0, 0, long * 10), v3(fat, fat, long))
						end
					end
				end)
			end)
			cast.at(cast.contact + (n - 1) * interval, function()
				if final then
					flare(cast, at + UP * 5, 40 * cast.big, 0.5)
					Energy.pillar(at, cast.palette, { radius = 4 * cast.big, height = 80, time = 0.9 })
					Energy.cracks(at, cast.palette, { radius = radius, time = 1.2, slabs = Art.many(cast, 8), rocks = 0 })
					for i = 0, 2 do
						task.delay(i * 0.07, Energy.ring, at + UP * (0.6 + i), cast.palette, { radius = radius * (1.15 - i * 0.25), time = 0.6 })
					end
					Art.blow(cast, at + UP * 4, 12, false)
					Art.shake(cast, at, 2, 90)
				else
					flare(cast, at + UP * 2.4, 20 * cast.big, 0.3, n)
					hit(cast, at + UP * 2.4, 7.5, 4)
					Energy.ring(at + UP * 0.4, cast.palette, { radius = 8 * cast.big, time = 0.42 })
					Art.shake(cast, at, 0.5)
				end
			end)
		end
	end,
}

return Skills
