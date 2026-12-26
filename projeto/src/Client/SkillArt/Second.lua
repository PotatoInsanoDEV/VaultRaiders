--!optimize 2
-- Drawings of the second skills that attack, one table per class and one entry per id of
-- WeaponSkills ("FrostFang2"). The tools and how to write one are in the header of Kit; the
-- second skills that only strengthen the hero are drawn elsewhere.
--
-- First the pieces that only these skills have ("second..."), then what moves them.
--   to -Z, real studs     Wave (10 wide, curls over) Mammoth (head, origin between the eyes)
--                         Prow (wedge of lightning, 11 wide)
--   flat, 10 long to -Z   Road Rent Claws Rail: about 1 to each side
--   flat, radius 10       Rime Lava Plate Clang
--   around the Y axis, radius 10   Fire (60 degrees) Lick (120) Jaw (half a ring) Buckler
--   upright, 10 high      Petal Geyser
--   the rest              Door (radius 1, in the XY plane) Shade (a hero, origin at his root)
--                         Wing (towards +X) Feather (3 long) Snow (radius 1) Heart (2 wide)

local Client = script.Parent.Parent
local Kit = require(Client:WaitForChild("VfxKit"))
local Energy = require(Client:WaitForChild("Energy"))
local Art = require(script.Parent:WaitForChild("Kit"))
local BuffArt = require(Client:WaitForChild("BuffArt"))

local v2, v3 = Vector2.new, Vector3.new
local sin, cos, rad, clamp = math.sin, math.cos, math.rad, math.clamp
local TAU = math.pi * 2
local UP = Vector3.yAxis
local random = Kit.Random
local show, place, easeOut, overshoot = Art.show, Art.place, Art.easeOut, Art.overshoot
local strand, thorn, bezier = Art.strand, Art.thorn, Art.bezier

local Skills = { Warrior = {}, Mage = {}, Archer = {}, Tank = {} }

---------------------------------------------------------------- drawing tools
-- Neon has no shadows, so a face takes its band from where it looks: ramp = 4 colours, lit
-- to dark.
local function tone(ramp, normal)
	local lit = 0.62 * normal.Y + 0.3 * normal.X + 0.34 * math.abs(normal.Z)
	return ramp[lit > 0.5 and 1 or lit > 0.2 and 2 or lit > -0.12 and 3 or 4]
end

-- Closed body through rows of corners (all rows with the same number, either way round) with
-- a black outline of `ink` studs. paint(row, side, normal) -> colour; row 0 = first end.
local function solid(shape, loops, ink, dark, paint)
	local rows, count = #loops, #loops[1]
	local points, faces = {}, {}
	for _, loop in ipairs(loops) do
		for _, at in ipairs(loop) do
			table.insert(points, at)
		end
	end
	for r = 1, rows - 1 do
		for i = 1, count do
			local j, low = i % count + 1, (r - 1) * count
			table.insert(faces, { low + i, low + j, low + count + j, r, i })
			table.insert(faces, { low + i, low + count + j, low + count + i, r, i })
		end
	end
	for last = 0, 1 do -- both ends
		local low, middle = last * (rows - 1) * count, Vector3.zero
		for i = 1, count do
			middle += points[low + i] / count
		end
		table.insert(points, middle)
		for i = 1, count do
			local j = i % count + 1
			table.insert(faces, { #points, low + (last == 1 and i or j), low + (last == 1 and j or i), last * rows, i })
		end
	end
	local volume = 0
	for _, face in ipairs(faces) do
		volume += points[face[1]]:Dot(points[face[2]]:Cross(points[face[3]]))
	end
	local normals = table.create(#points, Vector3.zero)
	for _, face in ipairs(faces) do
		if volume < 0 then
			face[2], face[3] = face[3], face[2]
		end
		local normal = (points[face[2]] - points[face[1]]):Cross(points[face[3]] - points[face[1]])
		face.normal = normal.Magnitude > 1e-6 and normal.Unit or UP
		for k = 1, 3 do
			normals[face[k]] += face.normal
		end
	end
	local inner, outer = {}, {}
	for i, at in ipairs(points) do
		inner[i] = shape:point(at)
		outer[i] = shape:point(at + (normals[i].Magnitude > 0.01 and normals[i].Unit or UP) * ink)
	end
	for _, face in ipairs(faces) do
		shape:tri(outer[face[1]], outer[face[3]], outer[face[2]], dark)
		shape:tri(inner[face[1]], inner[face[2]], inner[face[3]], paint(face[4], face[5], face.normal))
	end
end

-- Tongue of fire: wide foot, needle tip, bands from the outline to the core.
local function tongue(shape, points, width, colors, steps)
	local layers = {}
	for i, color in ipairs(colors) do
		layers[i] = { color, ({ 1.3, 1, 0.7, 0.4 })[i], i == 1 and 0.05 or 0 }
	end
	strand(shape, bezier(points), function(t)
		t = clamp(t, 0, 1)
		return width * (1 - t) ^ 1.05 * (0.72 + 0.6 * sin(math.pi * math.min(t * 1.7, 1)))
	end, steps or 8, 6, layers)
end

-- Flat curved feather made of nested leaves, the widest first; both faces are drawn.
local function plume(shape, points, width, colors, normal, lift, steps)
	local path = bezier(points)
	steps = steps or 8
	for _, face in ipairs({ 1, -1 }) do
		for depth, color in ipairs(colors) do
			local thin = 1 - (depth - 1) / #colors * 0.95
			local from, to = (depth - 1) * 0.04, 1 - (depth - 1) * 0.07
			local previous
			for i = 0, steps do
				local s = i / steps
				local t = from + (to - from) * s
				local at = path(t) + normal * face * ((lift or 0) + depth * 0.03)
				local side = (path(t + 0.02) - path(t - 0.02)).Unit:Cross(normal).Unit * width * thin * (sin(math.pi * clamp(s, 0, 1) ^ 0.62) ^ 0.8 + (i == 0 and 0.12 or 0))
				local row = { shape:point(at - side), shape:point(at + side) }
				if previous and face == 1 then
					shape:quad(previous[1], previous[2], row[2], row[1], color)
				elseif previous then
					shape:quad(previous[2], previous[1], row[1], row[2], color)
				end
				previous = row
			end
		end
	end
end

-- Flat strip of nested layers, 10 long to -Z: { colour, how wide }. The edges are torn by
-- `rough` and shut at both ends; `middle(t)` moves it aside.
local function strip(shape, layers, seed, steps, rough, middle, height)
	local dice = Random.new(seed)
	local left, right = {}, {}
	for i = 0, steps do
		left[i], right[i] = dice:NextNumber(1 - rough, 1), dice:NextNumber(1 - rough, 1)
	end
	for index, layer in ipairs(layers) do
		local previous
		for i = 0, steps do
			local t = i / steps
			local wide = layer[2] * math.min(1, t * 7 + 0.15, (1 - t) * 7)
			local x, y = middle and middle(t) or 0, (height or 0) + index * 0.04
			local row = { shape:point(v3(x - left[i] * wide, y, -10 * t)), shape:point(v3(x + right[i] * wide, y, -10 * t)) }
			if previous then
				shape:quad(previous[1], previous[2], row[2], row[1], layer[1])
			end
			previous = row
		end
	end
end

-- Flat drawing seen from above: nested outlines { grow, colour } of a polar curve.
local function polar(shape, reach, count, layers, height)
	for depth, layer in ipairs(layers) do
		local lift = UP * ((height or 0) + depth * 0.04)
		local middle, rim = shape:point(lift), {}
		for i = 1, count do
			local angle = i / count * TAU
			rim[i] = shape:point(v3(sin(angle), 0, -cos(angle)) * math.max(reach(angle) * (layer[3] or 1) + layer[1], 0.02) + lift)
		end
		for i = 1, count do
			shape:tri(middle, rim[i % count + 1], rim[i], layer[2])
		end
	end
end

-- Puff of snow or smoke with its outline; `areas` from its underside to its top.
local function puff(shape, at, radius, ink, areas, seed, rows)
	shape:at(CFrame.new(at), function(one)
		Art.globe(one, radius + 0.07, nil, { { math.huge, ink } }, true, 5)
		Art.globe(one, radius, function(way)
			return way.Y + math.noise(way.X * 2 + seed, way.Y * 2, way.Z * 2 + seed) * 0.8
		end, areas, false, rows)
	end)
end

local function ray(angle) -- on the floor, 0 = ahead, positive = right
	return v3(sin(angle), 0, -cos(angle))
end

---------------------------------------------------------------- pieces: ice
-- Breaking wave of ice, 10 wide and 7 high, that curls over towards -Z.
Art.draw("secondWave", function(shape, p)
	local dice = Random.new(14)
	local profile = { { 4.8, -0.6 }, { 3.2, 0.9 }, { 1.9, 2.5 }, { 0.9, 4.1 }, { -0.4, 5.4 }, { -2, 6 }, { -3.7, 5.5 }, { -4.7, 4.2 }, { -3.5, 4.7 }, { -2.3, 4.2 }, { -1.7, 2.9 }, { -2, 1.5 }, { -3.2, 0.5 }, { -4, -0.6 } }
	local back = { p.deep, p.main, p.main, p.main, p.light, p.white, p.light, p.deep, p.deep, p.main, p.main, p.light, p.white, p.dark }
	local loops = {}
	for s = 0, 16 do
		local x = (s / 16 * 2 - 1) * 5
		local edge = 1 - (math.abs(x) / 5.35) ^ 3
		local tall, loop = edge * (0.86 + 0.14 * sin(s * 2.4)), {}
		for i, at in ipairs(profile) do
			loop[i] = v3(x, at[2] * tall, at[1] * (0.5 + 0.5 * edge) + x * x * 0.09)
		end
		table.insert(loops, loop)
	end
	solid(shape, loops, 0.17, p.dark, function(row, side)
		if side >= 2 and side <= 5 and row % 4 == 0 then -- streaks of light run up its back
			return side > 3 and p.white or p.light
		end
		return side <= 3 and row % 4 == 2 and p.deep or back[side]
	end)
	for i = -5, 5 do -- claws of foam on its lip
		local x, long = i * 0.86, (i % 2 == 0 and 1 or 0.66) * dice:NextNumber(0.85, 1.1)
		local foot = v3(x, 5.7 - math.abs(i) * 0.34, -1.4 + x * x * 0.09)
		thorn(shape, { foot, foot + v3(i * 0.08, 2.5 * long, -0.5), foot + v3(i * 0.14, 2.9 * long, -3.4 * long), foot + v3(i * 0.16, 0.2, -4.6 * long) }, 0.6, { p.dark, p.main, p.light, p.white }, 8)
	end
	for i = -3, 3 do -- crystals thrown up by its foot
		local x = i * 1.5
		Art.crystal(shape, v3(x, -0.4, 2.6 + x * x * 0.09), v3(i * 0.14, 0.9, 0.55), 2.4 + i % 2 * 1.3, 0.46, p)
	end
end, { solid = true })

-- Frozen floor with torn white borders and cracks.
Art.draw("secondRoad", function(shape, p)
	strip(shape, { { p.dark, 1.12 }, { p.white, 1.04 }, { p.light, 0.9 }, { p.main, 0.76 }, { p.deep, 0.5 } }, 9, 30, 0.24)
	for i = 0, 4 do -- light caught in the ice
		local z, x = -1 - i * 1.8, i % 2 == 0 and 0.12 or -0.14
		strip(shape, { { p.light, 0.05 }, { p.white, 0.022 } }, i + 3, 6, 0.3, function(t)
			return x + 0.34 * (t - 0.5) * (i % 2 == 0 and 1 or -1) * 2
		end, 0.24 + z * 0)
	end
end, { flat = true })

-- Petal of ice, 10 high, its inner side towards +Z; it bends back to -Z.
Art.draw("secondPetal", function(shape, p)
	local loops = {}
	for i = 0, 9 do
		local t = i / 9
		local wide = 2.15 * math.max(sin(math.pi * (0.1 + 0.9 * t) ^ 0.9), 0.02) ^ 0.75 * (1 - 0.25 * t)
		local y, z = 10 * t - 0.4, -1.9 * t * t
		local fat = 0.34 * (1 - t) + 0.05
		loops[i + 1] = { v3(-wide, y, z + wide * 0.32), v3(-wide * 0.42, y, z + fat), v3(0, y, z + fat * 0.3), v3(wide * 0.42, y, z + fat), v3(wide, y, z + wide * 0.32), v3(wide * 0.45, y, z - fat), v3(0, y, z - fat * 1.8), v3(-wide * 0.45, y, z - fat) }
	end
	local bands = { p.main, p.white, p.light, p.main, p.deep, p.deep, p.main, p.main }
	solid(shape, loops, 0.13, p.dark, function(row, side)
		return row <= 1 and p.white or row >= 8 and side < 5 and p.white or bands[side]
	end)
	for _, side in ipairs({ 1, -1 }) do
		Art.crystal(shape, v3(side * 1.1, -0.4, 0.1), v3(side * 0.55, 1, 0.1), 3.6, 0.42, p)
	end
end)

-- Feathers of frost over the floor.
Art.draw("secondRime", function(shape, p)
	local jag = Art.ragged(Random.new(31), 96)
	polar(shape, function(angle)
		local arm = math.abs((angle / TAU * 8) % 1 - 0.5) * 2
		return 7 + 2.6 * arm ^ 2 + 0.5 * jag[math.floor(angle / TAU * 96 + 0.5) % 96]
	end, 96, { { 0.3, p.dark }, { 0, p.white }, { -0.35, p.main }, { -1.3, p.deep } })
	for i = 0, 7 do
		local turn = CFrame.Angles(0, (i + 0.5) / 8 * TAU, 0)
		Art.inked(shape, p, { turn * v3(0, 0.2, -1), turn * v3(0, 0.2, -9.2) }, 0.42)
		for _, twig in ipairs({ { 3, 1.1 }, { 4.8, 1.6 }, { 6.6, 1.3 } }) do
			Art.inked(shape, p, { turn * v3(-twig[2] * 0.8, 0.2, -twig[1] - twig[2]), turn * v3(0, 0.2, -twig[1]), turn * v3(twig[2] * 0.8, 0.2, -twig[1] - twig[2]) }, 0.34)
		end
	end
end, { flat = true })

-- Trap of ice. Jaw: half a ring from +X to -X round the front, teeth up; it shuts around X.
Art.draw("secondJaw", function(shape, p)
	local loops = {}
	for i = 0, 18 do
		local angle = rad(-90 + i * 10)
		local out, loop = ray(angle), {}
		local fat = i % 3 == 0 and 1.16 or 1 -- links
		for k, corner in ipairs({ { 0.62, 0 }, { 0.42, 0.5 }, { -0.5, 0.6 }, { -0.66, 0 }, { -0.4, -0.45 }, { 0.42, -0.45 } }) do
			loop[k] = out * (9.4 + corner[1] * fat) + UP * corner[2] * fat
		end
		loops[i + 1] = loop
	end
	solid(shape, loops, 0.18, p.dark, function(row, side)
		if row % 3 == 0 then -- the links
			return side < 4 and p.white or p.light
		end
		return ({ p.light, p.white, p.main, p.deep, p.main, p.light })[side]
	end)
	for i = 0, 8 do
		local angle = rad(-90 + (i + 0.72) * 20)
		local out = ray(angle)
		Art.crystal(shape, out * 9.2 + UP * 0.2, UP - out * 0.62, i % 2 == 0 and 5.2 or 3.6, 0.92, p, 0.95)
	end
	for i = 0, 6 do -- thorns on its back
		local out = ray(rad(-78 + i * 26))
		Art.crystal(shape, out * 9.7 - UP * 0.2, out - UP * 0.5, i % 2 == 0 and 2.4 or 1.5, 0.56, p, 0.95)
	end
	Art.crystal(shape, v3(8.6, 0, 0), v3(1, 0.1, 0), 3, 1.1, p, 0.9)
end)
Art.draw("secondPlate", function(shape, p)
	local function edges(count, turn)
		return function(angle)
			local part = (angle / TAU * count + turn) % 1 - 0.5
			return cos(math.pi / count) / cos(part * TAU / count)
		end
	end
	polar(shape, function(angle)
		return 9.6 * edges(8, 0)(angle)
	end, 64, { { 0.35, p.dark }, { 0, p.light }, { -0.4, p.main }, { -0.9, p.deep }, { -2.9, p.main }, { -3.1, p.dark } })
	for i = 0, 7 do -- white teeth between the two octagons
		local at, side = ray((i + 0.5) / 8 * TAU), ray((i + 0.5) / 8 * TAU + math.pi / 2)
		shape:tri(shape:point(at * 6.6 + side * 1.4 + UP * 0.3), shape:point(at * 6.6 - side * 1.4 + UP * 0.3), shape:point(at * 8.5 + UP * 0.3), p.white)
	end
	polar(shape, function(angle)
		return 4.6 * edges(8, 0.5)(angle)
	end, 32, { { 0.2, p.white }, { -0.2, p.light }, { -0.5, p.deep } }, 0.25)
	for i = 0, 5 do
		local turn = CFrame.Angles(0, i / 6 * TAU, 0)
		Art.inked(shape, p, { turn * v3(0, 0.45, 0), turn * v3(0, 0.45, -3.7) }, 0.42)
		Art.inked(shape, p, { turn * v3(-0.8, 0.45, -3), turn * v3(0, 0.45, -2), turn * v3(0.8, 0.45, -3) }, 0.32)
	end
end, { flat = true })

-- Lumps of rolling snow, radius about 1.
Art.draw("secondSnow", function(shape, p)
	local areas = { { -0.4, p.main }, { 0.16, p.light }, { math.huge, p.white } }
	puff(shape, v3(0, 0, 0), 0.62, p.dark, areas, 1, 8)
	for i, at in ipairs({ v3(0.62, 0.1, 0.1), v3(-0.6, 0.16, -0.06), v3(0.1, 0.56, 0.12), v3(0.12, -0.1, -0.64), v3(-0.14, 0.12, 0.62), v3(-0.3, -0.5, 0.1), v3(0.4, -0.42, -0.16) }) do
		puff(shape, at, 0.3 + 0.11 * (i % 3), p.dark, areas, i * 3, 6)
	end
	for i, way in ipairs({ v3(0.8, 0.7, -0.3), v3(-0.7, 0.7, 0.5), v3(-0.2, 0.3, -1) }) do -- blocks of ice in it
		Art.crystal(shape, way * 0.5, way, 0.75 + i * 0.08, 0.17, p, 0.9)
	end
end)

-- Head of a mammoth of ice, about 6 wide, tusks 7 long.
Art.draw("secondMammoth", function(shape, p)
	local ramp, loops = { p.white, p.light, p.main, p.deep }, {}
	for r, row in ipairs({ { 3.4, 0.9, 1.9, 1.8, 2 }, { 2, 1.3, 2.6, 2.7, 2.4 }, { 0.6, 1.5, 2.6, 3.5, 2.5 }, { -0.7, 1.4, 2.35, 2.7, 2.3 }, { -1.8, 0.8, 1.7, 1.9, 1.9 }, { -2.6, 0.1, 1.15, 1.2, 1.3 }, { -3, -0.3, 0.6, 0.6, 0.7 } }) do
		loops[r] = {}
		for i = 1, 12 do
			local angle = i / 12 * TAU
			loops[r][i] = v3(sin(angle) * row[3], row[2] + cos(angle) * (cos(angle) > 0 and row[4] or row[5]), row[1])
		end
	end
	solid(shape, loops, 0.17, p.dark, function(row, side, normal)
		return row == 4 and (side <= 2 or side >= 11) and p.white or tone(ramp, normal)
	end)
	strand(shape, bezier({ v3(0, -0.1, -2.2), v3(0.2, -2.6, -4), v3(0.4, -2.8, -7.6), v3(0.2, 2.4, -7.6), v3(-0.6, 2.6, -10.6), v3(-1.4, -0.4, -10) }), function(t) -- trunk, raised
		t = clamp(t, 0, 1)
		return (1 - 0.86 * t ^ 0.8) * (1 + 0.1 * sin(t * 80))
	end, 40, 8, { { p.dark, 1, 0.16 }, { p.deep, 1, 0 }, { p.main, 0.92, 0 }, { p.light, 0.66, 0 } })
	for _, side in ipairs({ 1, -1 }) do
		shape:at(CFrame.identity, function(half)
			thorn(half, { v3(1.2, -0.9, -2), v3(3, -3.6, -4), v3(4.4, -2.6, -7.6), v3(3.4, 1.6, -8.4) }, 0.62, { p.dark, p.light, p.white }, 14)
			strand(half, bezier({ v3(1.5, 1.5, -2), v3(1.95, 1.75, -1.5), v3(2.25, 1.85, -0.8) }), function(t) -- eye
				return 0.24 * sin(math.pi * clamp(t, 0, 1)) ^ 0.7
			end, 6, 5, { { p.dark, 1, 0.12 }, { p.rim, 1, 0.02 }, { p.white, 0.66, 0 } })
			thorn(half, { v3(1.1, 2.4, -2.2), v3(2, 2.7, -1.6), v3(2.8, 2.5, -0.3) }, 0.32, { p.dark, p.deep, p.main }) -- brow
			for i = 0, 3 do -- ear, in locks of ice
				thorn(half, { v3(2.3, 2 - i * 0.5, 0.4), v3(4.2, 2.8 - i * 0.9, 0.6), v3(4.7, 1 - i * 0.9, 1.5), v3(4.4 - i * 0.3, -0.6 - i * 0.7, 2.4) }, 0.62, { p.dark, p.deep, p.main, p.light }, 7)
			end
			for i = 0, 3 do -- fur
				thorn(half, { v3(0.3 + i * 0.6, 3.8 - i * 0.5, 0.4), v3(0.7 + i * 0.8, 5.4 - i * 0.7, 0.8), v3(0.9 + i, 4.9 - i * 0.7, 2.8), v3(0.8 + i * 1.1, 5.2 - i * 0.9, 4.8 - i * 0.3) }, 0.6, { p.dark, p.main, p.light, p.white }, 7)
			end
		end, v3(side, 1, 1))
	end
	for i = 0, 8 do -- mane down his neck
		local angle = rad(-112 + i * 28)
		local out = v3(sin(angle), cos(angle), 0)
		thorn(shape, { out * 1.9 + v3(0, 1.2, 1.8), out * 3.6 + v3(0, 1.4, 3), out * 2.4 + v3(0, 1, 5), out * 3.4 + v3(0, 0.6, 6.4 + i % 2) }, 1, { p.dark, p.deep, i % 2 == 0 and p.main or p.light, p.white }, 7)
	end
	for i = 0, 2 do -- forelock
		thorn(shape, { v3((i - 1) * 0.5, 4, -0.2), v3((i - 1) * 0.8, 5.6, -1.2), v3((i - 1) * 1.1, 4.3, -2.6), v3((i - 1) * 0.9, 2.6 - i % 2 * 0.6, -2.5) }, 0.5, { p.dark, p.main, p.light, p.white }, 7)
	end
end)

---------------------------------------------------------------- pieces: void
-- Cut in the floor behind him.
Art.draw("secondRent", function(shape, p)
	strip(shape, { { p.dark, 1.3 }, { p.rim, 0.92 }, { p.white, 0.72 }, { p.main, 0.6 }, { p.dark, 0.42 } }, 23, 26, 0.55)
end, { flat = true })

-- Way out of the world: black disc in torn fire, the same from both sides.
Art.draw("secondDoor", function(shape, p)
	local jag = Art.ragged(Random.new(5), 60)
	for _, face in ipairs({ 1, -1 }) do
		for depth, layer in ipairs({ { 1.12, 0.36, p.dark }, { 1.06, 0.3, p.deep }, { 1, 0.24, p.main }, { 0.95, 0.15, p.rim }, { 0.9, 0.06, p.white }, { 0.8, 0, p.deep }, { 0.74, 0, p.dark } }) do
			local middle, rim = shape:point(v3(0, 0, face * depth * 0.012)), {}
			for i = 0, 59 do
				local angle = i / 60 * TAU
				rim[i] = shape:point(v3(sin(angle), cos(angle), 0) * (layer[1] + layer[2] * jag[i]) + v3(0, 0, face * depth * 0.012))
			end
			for i = 0, 59 do
				local a, b = rim[i], rim[(i + 1) % 60]
				shape:tri(middle, face == 1 and b or a, face == 1 and a or b, layer[3])
			end
		end
		for arm = 0, 2 do -- light that falls into it
			local previous
			for i = 0, 14 do
				local t = i / 14
				local angle, r = arm / 3 * TAU + t * 3.4 * face, 0.72 - 0.6 * t
				local wide = 0.055 * sin(math.pi * t ^ 0.6)
				local out, z = v3(sin(angle), cos(angle), 0), v3(0, 0, face * 0.1)
				local row = { shape:point(out * (r + wide) + z), shape:point(out * (r - wide) + z) }
				if previous then
					shape:quad(previous[1], previous[2], row[2], row[1], arm == 0 and p.light or p.main)
					shape:quad(row[1], row[2], previous[2], previous[1], arm == 0 and p.light or p.main)
				end
				previous = row
			end
		end
	end
end)

-- What he leaves behind: a black runner with a burning outline, 6 high.
Art.draw("secondShade", function(shape, p)
	local body = { { p.dark, 1, 0.26 }, { p.rim, 1, 0.13 }, { p.dark, 1, 0 } }
	local function limb(points, thick, thin)
		strand(shape, bezier(points), function(t)
			t = clamp(t, 0, 1)
			return (thick + (thin - thick) * t) * math.min(1, 0.5 + t * 6, 0.5 + (1 - t) * 6)
		end, 7, 7, body)
	end
	limb({ v3(0, -0.6, 0.5), v3(0, 0.4, 0.3), v3(0, 1.5, -0.5) }, 0.62, 0.95) -- trunk
	strand(shape, bezier({ v3(0, 1.7, -0.6), v3(0, 2.2, -0.9), v3(0, 3, -1.1) }), function(t)
		return 0.66 * sin(math.pi * (0.12 + 0.82 * clamp(t, 0, 1))) ^ 0.6
	end, 7, 9, body)
	limb({ v3(0.35, -0.5, 0.4), v3(0.4, -1.3, -1.8), v3(0.4, -2.7, -1.5) }, 0.46, 0.26)
	limb({ v3(-0.35, -0.5, 0.4), v3(-0.4, -1.9, 0.9), v3(-0.4, -2.3, 3) }, 0.46, 0.24)
	limb({ v3(-0.9, 1.4, -0.4), v3(-1.5, 0.5, 0.4), v3(-1, 0.4, 1.4) }, 0.36, 0.24)
	limb({ v3(0.9, 1.4, -0.5), v3(1.6, 0.8, -1), v3(1.2, 0.7, -2.2) }, 0.36, 0.26)
	thorn(shape, { v3(1.2, 0.5, -1.4), v3(1.2, 1, -4), v3(1.1, 2.2, -6.8) }, 0.34, { p.dark, p.rim, p.white, p.white }, 8) -- blade
	for i = -2, 2 do -- it comes apart like smoke
		thorn(shape, { v3(i * 0.35, 1.5 - math.abs(i) * 0.2, 0.2), v3(i * 0.8, 2, 2), v3(i * 0.7, 0.4 + i % 2, 3.6), v3(i * 1.3, 1.2 + i % 2 * 0.8, 5.6) }, 0.5, { p.dark, p.deep, p.main, p.dark }, 8)
	end
	for _, side in ipairs({ 1, -1 }) do
		thorn(shape, { v3(side * 0.12, 2.42, -1.62), v3(side * 0.3, 2.5, -1.6), v3(side * 0.56, 2.72, -1.4) }, 0.13, { p.rim, p.white, p.white }, 4)
	end
end)

---------------------------------------------------------------- pieces: fire
-- Floor that broke over the embers: black plates on light, whitest in the middle.
Art.draw("secondLava", function(shape, p)
	local dice = Random.new(44)
	local edge = Art.ragged(dice, 72)
	polar(shape, function(angle)
		return 9.3 + 0.8 * edge[math.floor(angle / TAU * 72 + 0.5) % 72]
	end, 72, { { 0.3, p.dark }, { 0, p.deep }, { -0.5, p.main }, { -0.9, p.main, 0.86 }, { 0, p.light, 0.66 }, { 0, p.white, 0.36 } })
	-- plates between uneven rings; the cracks are wide near the middle
	local bounds = {}
	for ring, radius in ipairs({ 1.1, 3.3, 5.6, 7.6, 9.2 }) do
		bounds[ring] = function(angle)
			return radius + 0.42 * math.noise(sin(angle) * 2.2 + ring * 3.7, cos(angle) * 2.2) * 2 * (ring < 5 and 1 or 0.4)
		end
	end
	for ring, count in ipairs({ 5, 8, 11, 15 }) do
		local cuts = {}
		for i = 0, count - 1 do
			cuts[i] = (i + ring * 0.37 + dice:NextNumber(-0.26, 0.26)) / count * TAU
		end
		for i = 0, count - 1 do
			local from, to = cuts[i], cuts[(i + 1) % count] + (i == count - 1 and TAU or 0)
			local crack = 0.34 - ring * 0.05
			local low, high, corners = {}, {}, {}
			local lean = dice:NextNumber(-0.09, 0.09)
			for k = 0, 3 do
				local angle = from + (to - from) * k / 3
				local near, far = bounds[ring](angle) + crack, bounds[ring + 1](angle) - crack
				local pinch = (k == 0 and 1 or k == 3 and -1 or 0) * crack
				low[k] = ray(angle + pinch / near) * near
				high[k] = ray(angle + lean + pinch / far) * far
			end
			for k = 0, 3 do
				table.insert(corners, low[k])
			end
			for k = 3, 0, -1 do
				table.insert(corners, high[k])
			end
			local middle = Vector3.zero
			for _, at in ipairs(corners) do
				middle += at / #corners
			end
			local stone = ({ 0.16, 0.42, 0.28 })[(i + ring) % 3 + 1]
			for depth, look in ipairs({ { 1, p.dark }, { 0.82, p.dark:Lerp(p.deep, stone) }, { 0.5, p.dark:Lerp(p.deep, stone + 0.16) } }) do
				local lift = UP * (0.3 + depth * 0.04)
				local heart, ids = shape:point(middle + lift), {}
				for k, at in ipairs(corners) do
					ids[k] = shape:point(middle:Lerp(at, look[1]) + lift)
				end
				for k = 1, #ids do
					shape:tri(heart, ids[k], ids[k % #ids + 1], look[2])
				end
			end
		end
	end
end, { flat = true })

-- A sixth of a wall of fire on a circle, its middle towards -Z, up to 9 high.
Art.draw("secondFire", function(shape, p)
	local dice = Random.new(12)
	for i = 0, 8 do
		local angle = rad(-30 + (i + 0.5) * 60 / 9)
		local out, side = ray(angle), ray(angle + math.pi / 2)
		local tall = (i % 2 == 0 and 8.6 or 4.8) * dice:NextNumber(0.82, 1.08)
		local lean = dice:NextNumber(0.5, 1.4)
		tongue(shape, { out * 9.8 - UP * 1.2, out * 10.4 + UP * tall * 0.35 - side * 1.2, out * 9.6 + UP * tall * 0.7 + side * 1.9 * lean, out * 9.9 + UP * tall * 1.1 + side * 0.9 }, i % 2 == 0 and 1.25 or 0.95, { p.dark, p.deep, p.main, p.light }, 9)
	end
end)

-- Fountain of embers, 10 high, that opens and falls.
Art.draw("secondGeyser", function(shape, p)
	local fire = { p.dark, p.main, p.light, p.white }
	tongue(shape, { v3(0, -1, 0), v3(0.7, 3, 0), v3(-0.5, 7, 0.3), v3(0.2, 10, 0) }, 1.5, fire, 10)
	for i = 0, 6 do
		local out, side = ray(i / 7 * TAU), ray(i / 7 * TAU + math.pi / 2)
		local tall = i % 2 == 0 and 7.6 or 5.4
		thorn(shape, { out * 0.5, out * 0.9 + UP * tall * 0.9, out * 2.4 + UP * tall * 1.3 + side * 0.6, out * (3.6 + i % 3 * 0.5) + UP * tall * 0.62 + side * 1.2 }, 0.62, fire, 9)
		if i % 2 == 0 then -- an ember flies off
			Art.crystal(shape, out * 3.1 + UP * (tall + 1.6), out + UP * 0.7, 0.9, 0.3, { white = p.white, light = p.light, main = p.light, deep = p.main, dark = p.dark })
		end
	end
	for i = 0, 6 do
		local out = ray((i + 0.5) / 7 * TAU)
		thorn(shape, { out * 0.6 - UP * 0.3, out * 1.7 + UP * 0.4, out * 2.5 + UP * (1.6 + i % 2) }, 0.5, { p.dark, p.deep, p.main, p.light }, 5)
	end
end)

-- Fire that runs around him: a third of a ring, low, its tips ahead of it (to the left).
Art.draw("secondLick", function(shape, p)
	for i = 0, 5 do
		local start = rad(i * 20)
		local function at(turn, radius, height)
			return ray(start - rad(turn)) * radius + UP * height
		end
		local long = i % 2 == 0 and 1 or 0.7
		tongue(shape, { at(-8, 9.7, 0), at(8, 9.9, 0.5), at(20 * long, 9.2, 0.5 + 2.6 * long), at(31 * long, 9.6, 1.2 + 2.2 * long) }, i % 2 == 0 and 0.62 or 0.46, { p.dark, p.deep, p.main, p.light }, 10)
	end
	for depth, row in ipairs({ { 0.6, p.dark }, { 0.36, p.main }, { 0.16, p.white } }) do -- its glowing track
		for i = 0, 15 do
			local a, b, lift = ray(rad(i * 7.5)), ray(rad(i * 7.5 + 7.5)), UP * (0.04 + depth * 0.05)
			local near, far = 9.8 - row[1] / 2, 9.8 + row[1] / 2
			shape:quad(shape:point(a * near + lift), shape:point(b * near + lift), shape:point(b * far + lift), shape:point(a * far + lift), row[2])
		end
	end
end)

-- Burning heart, about 2 wide, the same from +Z and -Z.
Art.draw("secondHeart", function(shape, p)
	local function heart(size, low)
		local list = {}
		for i = 0, 27 do
			local t = i / 28 * TAU
			list[i + 1] = v2(-16 * sin(t) ^ 3, 13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t) + low) * size / 16
		end
		return list
	end
	for i = -2, 2 do -- flames out of its top
		local tall = 1.9 - math.abs(i) * 0.45
		tongue(shape, { v3(i * 0.34, 0.3, 0), v3(i * 0.5, 0.9 + tall * 0.3, 0), v3(i * 0.3, 0.6 + tall * 0.6, 0.1), v3(i * 0.6, 0.6 + tall, 0) }, 0.32, { p.dark, p.deep, p.main, p.light }, 7)
	end
	for i, layer in ipairs({ { 1.18, 0.4, p.dark }, { 1, 0.62, p.main }, { 0.86, 0.72, p.light }, { 0.7, 0.8, p.rim }, { 0.4, 0.88, p.main } }) do
		shape:plate(heart(layer[1], i == 1 and 0.4 or 0), { thick = layer[2], bevel = 0.02, face = layer[3], edge = i == 1 and p.dark or p.deep })
	end
	shape:plate({ v2(-0.62, 0.34), v2(-0.34, 0.22), v2(-0.22, 0.42), v2(-0.42, 0.58) }, { thick = 0.96, bevel = 0.05, edge = p.white, face = p.white })
end)

---------------------------------------------------------------- pieces: falcon
-- Three furrows of claws in the floor, their edges golden.
Art.draw("secondClaws", function(shape, p)
	for i = -1, 1 do
		strip(shape, { { p.dark, 0.25 }, { p.rim, 0.19 }, { p.main, 0.145 }, { p.white, 0.075 } }, 8 + i, 22, 0.35, function(t)
			return i * 0.72 + 0.05 * sin(t * 9 + i)
		end, i == 0 and 0.02 or 0)
	end
end, { flat = true })

-- Wing of a great falcon, 9 long towards +X, its feathers to +Z and golden at the ends.
Art.draw("secondWing", function(shape, p)
	local arm = bezier({ v3(0, 0, 0.2), v3(2.6, 0, -2.6), v3(5.2, 0, -1.4) })
	for i = 0, 11 do
		local t = i / 11
		local root, angle = arm(t * 0.97), rad(4 + 68 * t ^ 1.25)
		local way, long = v3(sin(angle), 0, cos(angle)), 3.4 + 3 * t ^ 0.8
		local curl = v3(cos(angle), 0, -sin(angle)) * long * 0.13
		plume(shape, { root, root + way * long * 0.4 + curl, root + way * long * 0.78 + curl * 0.5, root + way * long - curl * 0.6 }, 0.6, { p.dark, p.main, p.light, p.white }, UP, i * 0.012)
		plume(shape, { root + way * long * 0.72 + curl * 0.42, root + way * long * 0.9, root + way * long * 1.04 - curl * 0.62 }, 0.44, { p.dark, p.rim, p.white }, UP, 0.1 + i * 0.012, 6)
	end
	for i = 0, 8 do -- short ones over their roots
		local t = i / 8
		local root, angle = arm(t * 0.94 + 0.02), rad(12 + 58 * t)
		local way = v3(sin(angle), 0, cos(angle))
		plume(shape, { root, root + way * 1.1, root + way * (2 + 0.9 * t) }, 0.52, { p.dark, p.deep, p.main, p.light }, UP, 0.26 + i * 0.012, 6)
	end
	strand(shape, arm, function(t)
		return 0.34 * (1 - clamp(t, 0, 1)) ^ 0.5 + 0.1
	end, 9, 6, { { p.dark, 1, 0.13 }, { p.rim, 1, 0 }, { p.white, 0.5, 0 } })
end)
Art.draw("secondFeather", function(shape, p)
	plume(shape, { v3(0, 0, -1.5), v3(0.25, 0, -0.4), v3(0.1, 0.1, 0.6), v3(-0.35, 0.2, 1.5) }, 0.42, { p.dark, p.main, p.light, p.white }, UP)
	plume(shape, { v3(0.06, 0.05, 0.4), v3(0, 0.12, 0.9), v3(-0.35, 0.2, 1.55) }, 0.3, { p.dark, p.rim, p.white }, UP, 0.08, 5)
end)

---------------------------------------------------------------- pieces: steel and thunder
-- Round shield that lies on the floor, face up.
Art.draw("secondBuckler", function(shape, p)
	local steel = { p.white, p.light, Color3.fromRGB(150, 168, 202), Color3.fromRGB(84, 98, 134) }
	local loops, count = {}, 40
	local rows = { { 9.4, -0.3 }, { 10, 0.1 }, { 10, 0.55 }, { 9.5, 0.95 }, { 8.7, 0.95 }, { 8.4, 0.55 }, { 6, 0.72 }, { 5.7, 1.05 }, { 5, 1.05 }, { 4.7, 0.72 }, { 3.1, 0.8 }, { 2.9, 1.15 }, { 2.4, 1.3 }, { 0.3, 1.45 } }
	for r, row in ipairs(rows) do
		loops[r] = {}
		for i = 1, count do
			loops[r][i] = ray(i / count * TAU) * row[1] + UP * row[2]
		end
	end
	solid(shape, loops, 0.24, p.dark, function(row, side)
		local spoke = (side - 1) % 10 < 2
		if row == 6 or row == 10 then
			return spoke and p.light or (side % 10 < 6) == (row == 6) and p.main or p.deep
		elseif row == 3 or row == 8 or row == 12 then
			return steel[1]
		elseif row == 4 or row == 9 then
			return side % 2 == 0 and steel[2] or steel[3]
		end
		return row >= 13 and p.main or (row == 5 or row == 7 or row == 11) and steel[4] or steel[3]
	end)
	for i = 0, 15 do -- rivets
		Art.crystal(shape, ray((i + 0.5) / 16 * TAU) * 9.1 + UP * 0.8, UP, 0.75, 0.42, { white = p.white, light = p.light, main = p.main, deep = p.main, dark = p.dark }, 0.95)
	end
end)
-- The clang of it: a comic burst with a hole, radius 10.
Art.draw("secondClang", function(shape, p)
	local dice, reach = Random.new(3), {}
	for i = 0, 47 do
		reach[i] = i % 2 == 0 and dice:NextNumber(8.8, 10) or dice:NextNumber(6.7, 7.5)
	end
	for depth, layer in ipairs({ { 0.45, 0, p.dark }, { 0, 0.3, p.main }, { -0.7, 0.55, p.light }, { -1.3, 0.8, p.white } }) do
		local lift = UP * depth * 0.05
		local inner, outer = {}, {}
		for i = 0, 47 do
			local out = ray(i / 48 * TAU)
			inner[i] = shape:point(out * (4.9 + layer[2] + i % 2 * 0.5) + lift)
			outer[i] = shape:point(out * (reach[i] + layer[1]) + lift)
		end
		for i = 0, 47 do
			local j = (i + 1) % 48
			shape:quad(inner[i], inner[j], outer[j], outer[i], layer[3])
		end
	end
end, { flat = true })

-- Zigzag of thunder in the floor.
Art.draw("secondRail", function(shape, p)
	for depth, layer in ipairs({ { p.dark, 1.5 }, { p.main, 1 }, { p.rim, 0.66 }, { p.white, 0.3 } }) do
		local previous
		for i = 0, 7 do
			local t = i / 7
			local x = i == 0 and 0 or i == 7 and 0 or i % 2 == 0 and -0.55 or 0.55
			local wide = 0.42 * layer[2] * (i == 0 and 0.4 or i == 7 and 0.15 or 1)
			local row = { shape:point(v3(x - wide, depth * 0.04, -10 * t)), shape:point(v3(x + wide, depth * 0.04, -10 * t)) }
			if previous then
				shape:quad(previous[1], previous[2], row[2], row[1], layer[1])
			end
			previous = row
		end
	end
end, { flat = true })

-- Wedge of lightning that splits everything before it: point at -Z 5, arms back to +Z 7.
local BOLT = { v2(-1, 0), v2(1.2, 0), v2(0.7, 3.4), v2(1.9, 3.1), v2(0.75, 6.7), v2(1.6, 6.4), v2(0.1, 11.6), v2(-0.2, 7.9), v2(-1.1, 8.2), v2(-0.6, 4.7), v2(-1.7, 5) }
Art.draw("secondProw", function(shape, p)
	for i, angle in ipairs({ 0, 58, 98, -58, -98 }) do -- signs of thunder bent back around him
		local out = v3(sin(rad(angle)), cos(rad(angle)), 0)
		local nose, tail = out * 0.9 + v3(0, 0.3, -4.2), out * (i == 1 and 3.4 or 5.3) + v3(0, 0.3, i == 1 and 4 or 6)
		local way = (tail - nose).Unit
		local size = (tail - nose).Magnitude / 11
		local flip = angle < 0 and -1 or 1
		local frame = CFrame.fromMatrix(nose, way:Cross((out + UP * 0.9).Unit).Unit, way) -- its face looks up and out
		shape:at(frame, function(one)
			one:plate(BOLT, { thick = 0.2, bevel = 0.02, face = p.dark, edge = p.dark })
			one:plate(BOLT, { thick = 0.34, bevel = 0.2, trim = 0.26, edge = p.main, border = p.rim, face = p.white })
		end, v3(size * flip * 1.15, size, 1))
	end
	Art.crystal(shape, v3(0, 0.3, -1.6), v3(0, 0, -1), 5.4, 1.5, { white = p.white, light = p.light, main = p.rim, deep = p.main, dark = p.dark }, 0.4)
end, { solid = true })

---------------------------------------------------------------- tools of the skills
local function frameOf(cast, point) -- on a floor point, looking ahead
	return CFrame.lookAt(point, point + cast.look)
end
local function sideOf(cast) -- to his right
	return cast.look:Cross(UP)
end
local function feet(cast)
	return Art.floorOf(cast, Art.stand(cast).Position)
end

-- Lower in front of the camera: share of the height left at this place.
local function lowered(position)
	return clamp((Kit.viewDistance(position) - 5) / 15, 0.18, 1)
end

-- Where the hero is in a Dash: place(age since the start) -> root position, studs run. It
-- stays at the end of the run even when he walks on; without a hero it follows the plan.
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

-- Flat piece 10 long that grows along the floor from his feet: far(age) = studs from the
-- start, width = studs to each side.
local function track(cast, kind, life, width, far, lift)
	show(cast, { kind }, life, function(pieces)
		local frame = frameOf(cast, Art.floorOf(cast, cast.start) + UP * (lift or 0.1))
		return function(age)
			local thin = clamp((life - age) / 0.35, 0.02, 1)
			place(pieces[1], frame, v3(width * thin, 1, math.max(far(age), 0.2) / 10))
		end
	end)
end

-- Splinters thrown out of a point. o = { kind = "lance", count = 10, reach = 7, size = 0.3,
-- time = 0.5, high = 5 (how far up they fly), wide = 0 (radius they start on) }
local function scatter(cast, center, options)
	local o = options or {}
	local count, life, size = math.max(3, Art.many(cast, o.count or 10)), o.time or 0.5, o.size or 0.3
	show(cast, table.create(count, o.kind or "lance"), life, function(pieces)
		local list = {}
		for i = 1, count do
			local out = ray((i + random:NextNumber(-0.3, 0.3)) / count * TAU)
			list[i] = { from = center + out * (o.wide or 0), go = out * (o.reach or 7) * random:NextNumber(0.6, 1.1) + UP * (o.high or 5) * random:NextNumber(0.5, 1.2), turn = random:NextNumber(0, TAU), size = size * random:NextNumber(0.7, 1.3) }
		end
		return function(age)
			local t = age / life
			for i, one in ipairs(list) do
				local at = one.from + one.go * easeOut(t) - UP * 8 * t * t
				place(pieces[i], CFrame.new(at) * CFrame.Angles(one.turn + age * 13, one.turn, age * 9), one.size * (1 - t ^ 2.5) + 0.01)
			end
		end
	end)
end

---------------------------------------------------------------- Warrior
-- Corte do Inverno: the blade throws a breaking wave; it freezes where it ends.
Skills.Warrior.FrostFang2 = {
	energy = { "ring", "slash", "impact", "glint" },
	pieces = { "secondWave", "secondRoad", "ice", "lance" },
	play = function(cast)
		local width, range = cast.skill.Width * cast.big, cast.skill.Range
		local FLY, LEAD, STAND = 0.3, 0.17, 0.55
		local begin = cast.contact - LEAD
		local ground = Art.floorOf(cast, cast.start)
		cast.at(0.05, function()
			Energy.ring(ground + UP * 0.4, cast.palette, { radius = 5, time = 0.28 })
		end)
		local function far(age) -- of the crest
			return 3 + (range - 6) * clamp(age / FLY, 0, 1) ^ 0.85
		end
		cast.at(begin, function()
			Art.slash(cast, 72, -1, 9, { turn = 24, right = 3, high = 2.8, time = 0.36 })
			track(cast, "secondRoad", 1.9, width * 0.5, function(age)
				return math.min(far(age) + 1.5, range)
			end)
			local life = FLY + STAND
			show(cast, { "secondWave", "secondWave" }, life, function(pieces)
				local floor = frameOf(cast, ground)
				return function(age)
					local rise = overshoot(age / 0.16)
					for i, piece in ipairs(pieces) do -- the second one is lower and comes behind
						local at = far(age - (i - 1) * 0.07) - (i - 1) * 3.6
						local run = clamp(age / FLY, 0, 1)
						local tall = (i == 1 and 0.85 + 0.6 * run or 0.7) * cast.big * rise
						tall *= lowered((floor * CFrame.new(0, 3, -at)).Position)
						local gone = i == 1 and 0 or clamp((age - FLY) / 0.16, 0, 1)
						local wide = width / 10 * (i == 1 and 1 or 0.8)
						place(piece, floor * CFrame.new(0, -7 * gone, -at) * CFrame.Angles(rad(-5 * sin(run * math.pi)), 0, 0), v3(wide, math.max(tall, 0.02), 0.9 * cast.big))
					end
				end
			end)
			-- crystals close the road on both sides as it passes
			local rows = math.max(3, Art.many(cast, 7))
			show(cast, table.create(rows * 2, "ice"), 1.75, function(pieces)
				local list = {}
				for i = 1, rows * 2 do
					local step, side = math.ceil(i / 2), i % 2 == 0 and 1 or -1
					local share = (step - 0.4) / rows
					local base = frameOf(cast, ground + cast.look * range * share + sideOf(cast) * side * width * 0.5)
					local tall = (2.4 + 3.4 * share) * random:NextNumber(0.8, 1.25) * cast.big * lowered(base.Position)
					list[i] = { base = base * CFrame.Angles(rad(-30), 0, rad(-side * random:NextNumber(10, 26))) * CFrame.Angles(0, random:NextNumber(0, TAU), 0), tall = tall, when = share * FLY }
				end
				return function(age)
					for i, one in ipairs(list) do
						local up = overshoot((age - one.when) / 0.13) * (1 - clamp((age - 1.45) / 0.3, 0, 1) ^ 2)
						place(pieces[i], one.base * CFrame.new(0, -one.tall * (1.05 - up), 0), v3(one.tall * 0.12, math.max(one.tall / 10, 0.02), one.tall * 0.12))
					end
				end
			end)
		end)
		cast.hits(function()
			Art.thunder(cast, cast.start + cast.look * 8, 1.1)
			for i = 1, 4 do
				task.delay((i - 1) * 0.055, function()
					if not cast.stopped then
						local at = cast.start + cast.look * range * (i / 4 - 0.08) + sideOf(cast) * (i % 2 - 0.5) * width * 0.5
						Art.blow(cast, at + UP * 0.8, 4.4)
						Energy.ring(Art.floorOf(cast, at) + UP * 0.5, cast.palette, { radius = width * 0.62, time = 0.36 })
					end
				end)
			end
			Art.dread(cast, Art.floorOf(cast, cast.target), 7, 6)
		end)
		cast.at(begin + FLY + STAND - 0.02, function() -- the statue of the wave breaks
			local at = ground + cast.look * (range - 3) + UP * 4
			Art.shake(cast, at, 0.5, 60)
			scatter(cast, at, { count = 12, reach = 8, size = 0.36, wide = 2.4 })
			for i = -1, 1 do
				Energy.glint(at + sideOf(cast) * i * 3.4 + UP * random:NextNumber(-1, 2), cast.palette, { size = 3.6 })
			end
		end)
	end,
}

-- Coração em Chamas: BuffArt draws the cast, this is what burns afterwards. A track of fire
-- at the real radius, and with every beat of the heart a wave of flames runs out to it.
local ignite = BuffArt.of("Warrior", "FlameEdge2") or { energy = {}, pieces = {}, play = function() end }
local function with(list, more)
	list = table.clone(list)
	table.move(more, 1, #more, #list + 1, list)
	return list
end
Skills.Warrior.FlameEdge2 = {
	energy = with(ignite.energy, { "ring", "impact" }),
	pieces = with(ignite.pieces, { "secondLick", "secondFire", "secondHeart" }),
	play = function(cast)
		ignite.play(cast)
		local skill, big = cast.skill, cast.big
		local radius = skill.Radius
		local life = skill.Duration - cast.contact
		local function alive()
			return not cast.root or cast.root.Parent ~= nil
		end
		cast.at(cast.contact, function()
			show(cast, { "secondLick", "secondLick", "secondLick" }, life, function(pieces)
				return function(age)
					if not alive() then
						return false
					end
					local floor = feet(cast)
					local open = overshoot(age / 0.24) * clamp((life - age) / 0.3, 0.02, 1)
					local beat = math.max(0, 1 - (age % skill.Interval) / 0.35)
					for i, piece in ipairs(pieces) do
						local frame = CFrame.new(floor + UP * 0.06) * CFrame.Angles(0, i / 3 * TAU + age * 2.6, 0)
						local wide = radius / 10 * math.max(open, 0.02)
						place(piece, frame, v3(wide, math.max((0.75 + 0.5 * beat + 0.12 * sin(age * 17 + i * 2)) * open * big, 0.02), wide))
					end
				end
			end)
		end)
		cast.hits(function(n)
			if not alive() then
				return
			end
			local ground = feet(cast)
			Energy.ring(ground + UP * 0.6, cast.palette, { radius = radius * 1.05, time = 0.4 })
			Art.shake(cast, ground, 0.35, 40)
			show(cast, table.create(cast.detail > 0 and 6 or 3, "secondFire"), 0.46, function(pieces)
				return function(age)
					local floor, t = feet(cast), age / 0.46
					local wide = radius / 10 * (0.24 + 0.76 * easeOut(t * 1.35))
					local tall = 0.5 * big * sin(math.pi * clamp(t * 0.86 + 0.14, 0, 1)) ^ 0.7
					for i, piece in ipairs(pieces) do
						local frame = CFrame.new(floor) * CFrame.Angles(0, i / #pieces * TAU + n * 0.5 - age * 1.6, 0)
						local near = lowered((frame * CFrame.new(0, 2, -10 * wide)).Position)
						place(piece, frame, v3(wide, math.max(tall * near, 0.02), wide))
					end
				end
			end)
			if n > 1 then -- the heart beats over his head, twice; the first one is part of the cast
				show(cast, { "secondHeart" }, 0.55, function(pieces)
					return function(age)
						local at = Art.stand(cast).Position + UP * 5.4
						local eye = workspace.CurrentCamera.CFrame.Position
						local pump = overshoot(age / 0.1) * (1 + 0.24 * math.max(0, sin(age * 22))) * clamp((0.55 - age) / 0.14, 0.01, 1)
						place(pieces[1], CFrame.lookAt(at, v3(eye.X, at.Y + (eye.Y - at.Y) * 0.4, eye.Z)), Art.fit(at, 1.5 * big) * math.max(pump, 0.01))
					end
				end)
			end
			for i = 1, 3 do
				local out = ray(n * 1.3 + i / 3 * TAU)
				task.delay(0.1 + i * 0.02, function()
					if not cast.stopped then
						Art.blow(cast, feet(cast) + out * radius * 0.72 + UP * 1.6, 2.8)
					end
				end)
			end
		end)
	end,
}

-- Passo do Nada: he leaves the world through one door and comes back through another; the
-- shadows left on the way are cut one after the other.
Skills.Warrior.VoidReaper2 = {
	energy = { "ring", "slash", "impact", "glint", "wisps" },
	pieces = { "secondDoor", "secondShade", "secondRent", "wake" },
	play = function(cast)
		local width, range = cast.skill.Width, cast.skill.Range
		local go = cast.contact - Art.DASH_LEAD
		local OPEN = 0.16 -- the first door is ready before he runs
		local function door(at, life, size)
			show(cast, { "secondDoor", "secondDoor" }, life, function(pieces)
				return function(age)
					local open = overshoot(age / 0.14) * clamp((life - age) / 0.12, 0, 1)
					for i, piece in ipairs(pieces) do -- a thin echo runs ahead of it
						local wide = size * open * (i == 1 and 1 or 1.1 + 0.5 * age / life) + 0.01
						local frame = frameOf(cast, at) * CFrame.new(0, 0, i == 1 and 0 or -0.3 - age * 3)
						place(piece, frame * CFrame.Angles(0, 0, age * (i == 1 and 5 or -8)), v3(wide * 0.98, wide * 0.98, 1), i == 1 and 0 or 0.35 + 0.65 * age / life)
					end
				end
			end)
		end
		local waist = UP * 0.5
		cast.at(math.max(go - OPEN, 0), function()
			local at = cast.start + cast.look * 3 + waist
			door(at, OPEN + 0.34, 3.7 * cast.big)
			Energy.ring(at, cast.palette, { radius = 6 * cast.big, time = 0.34, normal = cast.look })
		end)
		cast.at(go, function()
			local where = runner(cast)
			track(cast, "secondRent", 1.25, 1.5 * cast.big, function(age)
				return select(2, where(age))
			end)
			cast.at(go + Art.DASH_TIME * 0.6, function()
				local at = where(Art.DASH_TIME * 0.6) + cast.look * 1.2 + waist
				door(at, 0.5, 4 * cast.big)
			end)
			-- his shadows: each stands where he was, then two cuts open it
			local count = cast.detail > 0 and 5 or 3
			show(cast, table.create(count, "secondShade"), 0.95, function(pieces)
				local passed = {}
				local list = runner(cast)
				return function(age)
					local _, far = list(age)
					for i, piece in ipairs(pieces) do
						local spot = range * (i - 0.45) / count
						if not passed[i] and far >= spot then
							passed[i] = age
						end
						local since = passed[i] and age - passed[i] or 0
						local cut = clamp((age - (0.17 + i * 0.05)) / 0.24, 0, 1) -- blown away by its cut
						local size = passed[i] and overshoot(since / 0.08) * 1.04 or 0
						local side = i % 2 == 0 and 1 or -1
						local at = cast.start + cast.look * spot + sideOf(cast) * side * width * 0.16
						place(piece, frameOf(cast, at) * CFrame.new(side * cut * 1.6, cut * 1.2, 0) * CFrame.Angles(0, 0, rad(-side * 24 * cut)), v3(size * (1 - cut) + 0.01, size * (1 + cut * 0.5) + 0.01, size * (1 + cut * 0.7) + 0.01), passed[i] and cut ^ 2 or 1)
					end
				end
			end)
			show(cast, table.create(math.max(3, Art.many(cast, 6)), "wake"), 0.5, function(pieces) -- what the way drags along
				return function(age)
					local at = where(age)
					local thin = clamp((0.5 - age) / 0.2, 0.01, 1)
					for i, piece in ipairs(pieces) do
						local out = v3(sin(i * 2.4), cos(i * 2.4) * 0.7, 0) * (1.6 + i % 3)
						local long = clamp((at - cast.start).Magnitude / 12, 0.05, 1.5)
						place(piece, frameOf(cast, at) * CFrame.new(out + v3(0, 0.6, 1 + long * 10 + i % 3 * 2)), v3(0.4 * thin, 0.4 * thin, long))
					end
				end
			end)
		end)
		cast.hits(function()
			Art.shake(cast, cast.target, 0.9, 60)
			for i = 1, 5 do
				task.delay((i - 1) * 0.045, function()
					if cast.stopped then
						return
					end
					local at = cast.start + cast.look * range * (i - 0.45) / 5 + UP * 0.4
					local side = i % 2 == 0 and 1 or -1
					Energy.slash(frameOf(cast, at) * CFrame.new(0, 0, 1.6) * CFrame.Angles(rad(10), 0, side * rad(i % 2 == 0 and 34 or 52)), cast.palette, { radius = width * 0.62 * cast.big, side = side, time = 0.34 })
					Art.blow(cast, at + UP * 0.6, 3.8 + i * 0.3, i == 5)
				end)
			end
			Art.dread(cast, Art.floorOf(cast, cast.target), 8, 8)
			if cast.root and cast.root.Parent then -- out of reach for a moment more
				Energy.wisps(cast.root, cast.palette, { radius = 2.2, height = 6, count = Art.many(cast, 5), time = cast.skill.Duration - cast.contact, drop = cast.drop })
			end
		end)
	end,
}

---------------------------------------------------------------- Mage
-- Nova Congelante: a lotus of ice opens around the mage, its last petals reach the real radius.
Skills.Mage.FrostFang2 = {
	energy = { "ring", "impact", "glint" },
	pieces = { "secondPetal", "secondRime", "lance" },
	play = function(cast)
		local skill, big = cast.skill, cast.big
		local radius, stay = skill.Radius, skill.Stun
		local BUD = 0.3 -- the bud shuts around him, and opens on the hit
		cast.at(cast.contact - BUD, function()
			local life = BUD + stay + 0.14
			local ground = feet(cast)
			Energy.ring(ground + UP * 0.4, cast.palette, { radius = 6, time = 0.26 })
			-- { petals, where their foot is, length, degrees open, delay }
			local rings = { { 5, 1.7, 4.4, 34, 0 }, { 8, 2.8, 7, 57, 0.03 }, { 11, 4.6, 9.7, 75, 0.06 } }
			local kinds, list = { "secondRime" }, {}
			for index, ring in ipairs(rings) do
				local count = cast.detail > 0 and ring[1] or math.ceil(ring[1] * 0.6)
				for i = 1, count do
					table.insert(kinds, "secondPetal")
					table.insert(list, { ring = ring, turn = (i + index * 0.5) / count * TAU, tall = 1 + 0.07 * (i % 3 - 1), wide = index == 1 and 0.55 or index == 2 and 0.62 or 0.72 })
				end
			end
			show(cast, kinds, life, function(pieces)
				return function(age)
					if cast.root and not cast.root.Parent then
						return false
					end
					local after = age - BUD
					if after < 0 then
						ground = feet(cast)
					end
					local gone = clamp((age - life + 0.12) / 0.12, 0, 1)
					local rime = radius * 1.03 / 10 * (after < 0 and 0.3 * easeOut(age / BUD) or 0.3 + 0.7 * easeOut(after / 0.16)) * (1 - gone) + 0.01
					place(pieces[1], frameOf(cast, ground + UP * 0.1), v3(rime, 1, rime))
					local shiver = after > stay - 0.3 and 1.2 * sin(age * 100) or 0
					for i, one in ipairs(list) do
						local ring = one.ring
						local bloom = after < 0 and 0 or overshoot((after - ring[5]) / 0.17)
						local grow = 0.42 * easeOut(age / BUD) + 0.58 * clamp((after - ring[5]) / 0.1, 0, 1)
						local tilt = -14 * (1 - bloom) + ring[4] * bloom + shiver
						local foot = 1.5 + (ring[2] - 1.5) * math.max(bloom, 0)
						local base = CFrame.new(ground) * frameOf(cast, Vector3.zero).Rotation * CFrame.Angles(0, one.turn, 0) * CFrame.new(0, 0, -foot)
						local long = ring[3] / 10 * one.tall * grow * math.min(big, 1.12) * (1 + 0.12 * gone)
						local seen = lowered((base * CFrame.new(0, 2, -4)).Position)
						tilt += (84 - tilt) * (1 - seen) * math.max(bloom, 0) * 0.8 -- flat in front of the camera
						place(pieces[i + 1], base * CFrame.Angles(rad(-tilt), 0, 0), v3(one.wide * (0.4 + 0.6 * grow), math.max(long, 0.02), 0.6), gone)
					end
				end
			end)
		end)
		cast.hits(function()
			local ground = feet(cast)
			Art.thunder(cast, ground, 1.3)
			for i = 0, 1 do
				task.delay(i * 0.08, Energy.ring, ground + UP * (0.8 + i * 1.2), cast.palette, { radius = radius * (1.12 - i * 0.3), time = 0.5 })
			end
			for i = 1, 4 do
				Art.blow(cast, ground + ray(i / 4 * TAU + 0.4) * radius * 0.6 + UP * 2, 4)
			end
			Art.dread(cast, ground, radius, 7)
		end)
		cast.at(cast.contact + stay, function() -- it falls to pieces when they are free again
			local ground = feet(cast)
			Art.shake(cast, ground, 0.5, 60)
			scatter(cast, ground + UP * 2, { count = 16, wide = radius * 0.6, reach = 5, size = 0.28, high = 5 })
			for i = 1, Art.many(cast, 5) do
				Energy.glint(ground + ray(i / 5 * TAU) * radius * 0.7 + UP * 3, cast.palette, { size = 3.4 })
			end
		end)
	end,
}

-- Muralha de Brasas: an ember is thrown, the floor breaks open over fire and a wall of
-- flames shuts around it; every tick the embers spout.
Skills.Mage.FlameEdge2 = {
	energy = { "ring", "impact", "cracks", "comet", "flames" },
	pieces = { "secondLava", "secondFire", "secondGeyser", "wake" },
	play = function(cast)
		local skill, big = cast.skill, cast.big
		local radius, ground = skill.Radius, Art.floorOf(cast, cast.target)
		local THROW = 0.24
		local life = cast.last + 0.55 - cast.contact
		cast.at(cast.contact - THROW, function()
			local hand = Art.muzzle(cast, 0.8, 2.6, 1.6)
			Energy.ring(hand, cast.palette, { radius = 3, time = 0.24, normal = cast.look })
			Art.shoot(Energy.projectile("comet", cast.palette, { size = 1.2 * big }), hand, ground + UP * 0.6, THROW, UP * 8)
		end)
		cast.at(cast.contact - 0.03, function()
			local kinds = { "secondLava" }
			for i = 2, 7 do
				kinds[i] = "secondFire"
			end
			show(cast, kinds, life + 0.03, function(pieces)
				local toward = frameOf(cast, ground)
				return function(age)
					local open = easeOut(age / 0.2) * clamp((life - age) / 0.3, 0.01, 1)
					local since = (age - 0.03) % skill.Interval
					local beat = age < cast.last - cast.contact + 0.4 and math.max(0, 1 - since / 0.24) or 0
					local wide = radius / 10 * open
					place(pieces[1], toward * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, age * 0.12, 0), v3(wide, 1, wide))
					local drawn = math.floor(age / 0.11) -- two drawings in one: it turns round
					for i = 1, 6 do
						-- lit from the side of the mage to the far one
						local slot = i <= 3 and i - 0.5 or 6.5 - i
						local up = overshoot((age - slot * 0.03) / 0.16) * clamp((life - age) / 0.34, 0, 1) ^ 0.7
						local frame = toward * CFrame.Angles(0, math.pi + (i - 0.5) / 6 * TAU + drawn % 2 * rad(7) + age * 0.35, 0)
						local spot = (frame * CFrame.new(0, 2, -radius)).Position
						local tall = (0.86 + 0.3 * beat + 0.07 * sin(age * 23 + i * 2)) * big * up * lowered(spot)
						local eye, out = workspace.CurrentCamera.CFrame.Position - ground, spot - ground
						tall *= 1 - 0.5 * clamp(v3(eye.X, 0, eye.Z + 0.01).Unit:Dot(v3(out.X, 0, out.Z).Unit) * 1.5, 0, 1) -- the near side lets me see in
						if cast.root and cast.root.Parent and (cast.root.Position - spot).Magnitude < 5 then
							tall *= 0.5 -- never hides my own hero
						end
						place(pieces[i + 1], frame, v3(radius / 9.9, math.max(tall, 0.02), radius / 9.9))
					end
				end
			end)
		end)
		cast.hits(function(n)
			if n == 1 then
				Art.thunder(cast, ground, 1.2)
				Energy.ring(ground + UP * 0.8, cast.palette, { radius = radius * 1.15, time = 0.45 })
				Art.dread(cast, ground, radius, 6)
			else
				Art.shake(cast, ground, 0.35, 60)
			end
			local count = math.max(1, Art.many(cast, 3))
			show(cast, table.create(count, "secondGeyser"), 0.44, function(pieces)
				local spots = {}
				for i = 1, count do
					local far = n == 1 and i == 1 and 0 or radius * (i == 1 and 0.3 or 0.62)
					local at = ground + ray(n * 2.1 + i / count * TAU) * far
					spots[i] = { at = at, tall = (i == 1 and 1.15 or 0.8) * big * lowered(at + UP * 3), turn = random:NextNumber(0, TAU), delay = (i - 1) * 0.03 }
				end
				return function(age)
					for i, spot in ipairs(spots) do
						local t = clamp((age - spot.delay) / 0.38, 0, 1)
						local up = t < 0.3 and overshoot(t / 0.3) or 1 - ((t - 0.3) / 0.7) ^ 2
						local wide = spot.tall * (0.55 + 0.5 * easeOut(t)) * clamp((1 - t) / 0.3, 0.01, 1)
						place(pieces[i], CFrame.new(spot.at - UP * 0.2) * CFrame.Angles(0, spot.turn + age * 2, 0), v3(wide, math.max(spot.tall * up, 0.02), wide))
					end
				end
			end)
			for i = 1, count do
				local at = ground + ray(n * 2.1 + i / count * TAU) * radius * (i == 1 and 0.3 or 0.62)
				Energy.impact(at + UP * 1.6, cast.palette, { size = Art.fit(at, (i == 1 and 4.2 or 3) * big), streaks = Art.many(cast, 3), glints = 0, ring = false })
			end
		end)
	end,
}

---------------------------------------------------------------- Archer
-- Salto do Falcão: he shuts two great wings, dives, and opens them at the end; the claws
-- leave three furrows and the feathers fall behind him.
Skills.Archer.KnightBlade2 = {
	energy = { "ring", "slash", "impact", "glint" },
	pieces = { "secondWing", "secondClaws", "secondFeather", "coil", "wake" },
	play = function(cast)
		local width, range = cast.skill.Width * cast.big, cast.skill.Range
		local go = cast.contact - Art.DASH_LEAD
		local OPEN, FLARE = 0.27, 0.5
		cast.at(go - OPEN, function()
			Energy.ring(Art.floorOf(cast, cast.start) + UP * 0.5, cast.palette, { radius = 5, time = 0.3 })
			local life = OPEN + Art.DASH_TIME + FLARE
			local path = runner(cast)
			show(cast, { "secondWing", "secondWing" }, life, function(pieces)
				local size = 1.15 * cast.big
				return function(age)
					local run = age - OPEN
					local at = run < 0 and Art.stand(cast).Position or path(run)
					if run > Art.DASH_TIME and cast.root and cast.root.Parent then
						at = cast.root.Position
					end
					-- raised at first, shut in the dive, wide open at the end
					local fold = clamp(run / 0.07 + 1, 0, 1) * (1 - easeOut((run - Art.DASH_TIME * 0.72) / 0.14))
					local after = clamp((run - Art.DASH_TIME) / FLARE, 0, 1)
					local raise = 44 + (6 - 44) * fold - 26 * easeOut(after * 1.6)
					local sweep = 12 + 50 * fold
					local wide = size * overshoot(age / 0.16) * (1 + 0.24 * after)
					local gone = clamp((after - 0.62) / 0.38, 0, 1)
					local back = frameOf(cast, at + UP * 1) * CFrame.new(0, 0, 0.5) * CFrame.Angles(rad(12 - 20 * fold), 0, 0)
					for i, piece in ipairs(pieces) do
						local side = i == 1 and 1 or -1
						local joint = back * CFrame.new(side * 0.35 * cast.big, 0, 0) * CFrame.Angles(0, 0, side * rad(raise)) * CFrame.Angles(0, -side * rad(sweep), 0)
						place(piece, i == 1 and joint or joint * CFrame.Angles(0, 0, math.pi), math.max(wide * (1 - gone * 0.3), 0.01), gone)
					end
				end
			end)
		end)
		cast.at(go, function()
			local where = runner(cast)
			track(cast, "secondClaws", 1.15, width * 0.5, function(age)
				return select(2, where(age))
			end)
			show(cast, { "coil", "wake" }, 0.5, function(pieces) -- the air closes behind him
				return function(age)
					local at = where(age)
					local long = clamp((at - cast.start).Magnitude / 10, 0.05, 3)
					local thin = clamp((0.5 - age) / 0.24, 0.01, 1)
					local frame = CFrame.lookAt(cast.start + UP * 0.5, cast.start + UP * 0.5 + cast.look)
					place(pieces[1], frame * CFrame.Angles(0, 0, age * 18), v3(1.1 * thin, 1.1 * thin, long))
					place(pieces[2], frame, v3(0.8 * thin, 0.8 * thin, long))
				end
			end)
			-- feathers float down along the way
			show(cast, table.create(math.max(4, Art.many(cast, 14)), "secondFeather"), 1.3, function(pieces)
				local list = {}
				for i in ipairs(pieces) do
					local share = (i - 0.5) / #pieces
					list[i] = { share = share, off = sideOf(cast) * random:NextNumber(-0.5, 0.5) * width + UP * random:NextNumber(0.4, 3.6), turn = random:NextNumber(0, TAU), size = random:NextNumber(0.45, 0.85) }
				end
				return function(age)
					for i, one in ipairs(list) do
						local since = age - one.share * Art.DASH_TIME
						local sway = sin(since * 5 + one.turn)
						local at = cast.start + cast.look * (range * one.share - 1.5 * easeOut(since * 2)) + one.off + UP * (0.8 * easeOut(since * 3) - 2.4 * math.max(since, 0) ^ 1.3) + sideOf(cast) * sway * 0.5
						at = v3(at.X, math.max(at.Y, cast.start.Y - cast.drop + 0.15), at.Z)
						local size = since > 0 and one.size * overshoot(since / 0.1) * clamp((1.3 - age) / 0.25, 0.01, 1) or 0.01
						place(pieces[i], CFrame.new(at) * CFrame.Angles(0.5 * sway, one.turn + since * 1.6, 0.6 * sway), size)
					end
				end
			end)
		end)
		cast.hits(function()
			Art.shake(cast, cast.target, 0.7, 50)
			for i = 1, 3 do
				task.delay((i - 1) * 0.045, function()
					if not cast.stopped then
						local at = cast.start + cast.look * range * (i / 3 - 0.08) + UP * 0.4
						local side = i % 2 == 0 and 1 or -1
						Energy.slash(frameOf(cast, at) * CFrame.Angles(rad(12), 0, side * rad(28)), cast.palette, { radius = width * 0.72, side = side, time = 0.32 })
						Art.blow(cast, at + UP * 0.4, 3.6 + i * 0.4, i == 3)
					end
				end)
			end
			Energy.ring(cast.target + UP * 0.4, cast.palette, { radius = width * 0.9, time = 0.36, normal = cast.look })
			Art.dread(cast, Art.floorOf(cast, cast.target), 6, 4)
		end)
	end,
}

-- Armadilha de Gelo: a trap is thrown, opens on the floor and shuts its teeth on the hit.
Skills.Archer.FrostFang2 = {
	energy = { "ring", "impact", "glint", "slabs" },
	pieces = { "secondJaw", "secondPlate", "ice", "lance", "wake" },
	play = function(cast)
		local skill, big = cast.skill, cast.big
		local radius, stay, ground = skill.Radius, skill.Stun, Art.floorOf(cast, cast.target)
		local FLIGHT, LAND = 0.2, cast.contact - 0.15 -- on the floor at LAND, shut at Contact
		local begin = LAND - FLIGHT
		local life = LAND - begin + 0.15 + stay + 0.12
		cast.at(begin, function()
			local hand = Art.muzzle(cast, 0.6, 1.4, 1.6)
			Energy.ring(hand, cast.palette, { radius = 2.4, time = 0.22, normal = cast.look })
			local bend = hand:Lerp(ground, 0.5) + UP * 9
			show(cast, { "secondPlate", "secondJaw", "secondJaw" }, life, function(pieces)
				local laid = frameOf(cast, ground + UP * 0.12) * CFrame.Angles(0, rad(48), 0)
				return function(age)
					local after = age - FLIGHT
					local size, frame = radius / 10, laid
					local shut = 0
					if after < 0 then -- small and spinning in the air
						local t = age / FLIGHT
						local at = hand:Lerp(bend, t):Lerp(bend:Lerp(ground, t), t)
						frame = CFrame.new(at) * laid.Rotation * CFrame.Angles(rad(30) * (1 - t), age * 26, 0)
						size *= 0.13 + 0.1 * t
						shut = 62
					else
						size *= 0.23 + 0.77 * overshoot(after / 0.1)
						shut = 62 * (1 - easeOut(after / 0.07))
						local snap = clamp((after - 0.1) / 0.05, 0, 1) ^ 1.6
						local rest = after - 0.15
						local bite = rest > 0 and -9 * math.exp(-rest * 14) * cos(rest * 60) or 0
						shut += (66 + bite) * snap
						if rest > stay - 0.32 then -- it cannot hold them any longer
							shut += 1.6 * sin(age * 110)
						end
					end
					local gone = clamp((age - life + 0.12) / 0.12, 0, 1)
					place(pieces[1], frame, v3(size * 0.98, math.min(size * 4, 1), size * 0.98), gone)
					for i = 2, 3 do
						local half = frame * CFrame.Angles(0, i == 2 and 0 or math.pi, 0) * CFrame.new(0, 0.3 * size, 0)
						local tall = size * (after > 0 and 0.94 + 0.06 * big or 1)
						place(pieces[i], half * CFrame.Angles(rad(shut), 0, 0), v3(size, tall, size) * (1 + 0.12 * gone), gone)
					end
				end
			end)
		end)
		cast.at(LAND, function()
			Energy.ring(ground + UP * 0.4, cast.palette, { radius = radius * 0.8, time = 0.24 })
			Energy.slabs(ground, cast.palette, { radius = radius * 0.96, count = Art.many(cast, 7), time = 1.3, size = 0.8 })
		end)
		cast.hits(function()
			Art.thunder(cast, ground, 1.3)
			Energy.ring(ground + UP * 0.8, cast.palette, { radius = radius * 1.15, time = 0.45 })
			Art.blow(cast, ground + UP * 4, 7)
			for _, side in ipairs({ 1, -1 }) do -- sparks where the jaws meet
				Energy.glint(ground + sideOf(cast) * side * 4 + UP * 8, cast.palette, { size = 4.6, time = 0.36 })
			end
			Art.fangs(cast, ground, radius * 0.34, 6, 4.4 * big, stay, "ice")
			Art.dread(cast, ground, radius, 6)
		end)
		cast.at(cast.contact + stay, function() -- it bursts
			Art.shake(cast, ground, 0.5, 60)
			Energy.ring(ground + UP * 3, cast.palette, { radius = radius * 0.9, time = 0.36 })
			scatter(cast, ground + UP * 4, { count = 14, wide = radius * 0.5, reach = 7, size = 0.34 })
		end)
	end,
}

---------------------------------------------------------------- Tank
-- Batida de Escudo: a great shield under his feet stamps the floor and rings like a bell.
Skills.Tank.RustySword2 = {
	energy = { "ring", "slabs", "impact", "glint" },
	pieces = { "secondBuckler", "secondClang" },
	play = function(cast)
		local radius, big = cast.skill.Radius, cast.big
		local FALL, REST = 0.15, 0.55
		cast.at(cast.contact - FALL, function()
			show(cast, { "secondBuckler" }, FALL + REST + 0.22, function(pieces)
				local size = radius * 0.86 / 10
				return function(age)
					local ground = feet(cast)
					local down, after = clamp(age / FALL, 0, 1), age - FALL
					local high = 3 * (1 - down ^ 2) -- his feet are up there
					local ring = after > 0 and math.exp(-after * 7) or 0 -- trembles like a fallen coin
					local sink = clamp((after - REST) / 0.22, 0, 1)
					local wide = size * (0.35 + 0.65 * easeOut(down * 1.3)) * (1 + 0.03 * ring * sin(after * 90))
					local frame = frameOf(cast, ground + UP * (high + 0.15 + 0.5 * ring * math.abs(sin(after * 26)) - 1.3 * sink))
					local lean = after > 0 and 0.13 * ring or 0.3 * (1 - down)
					place(pieces[1], frame * CFrame.Angles(lean * cos(after * 24), age * 0.8, lean * sin(after * 24)), v3(wide, 0.8, wide), sink ^ 2)
				end
			end)
		end)
		cast.hits(function()
			local ground = feet(cast)
			Art.thunder(cast, ground, 1.1)
			Energy.slabs(ground, cast.palette, { radius = radius * 0.98, count = Art.many(cast, 10), time = 1, size = 0.95 * big })
			-- the clang: two bursts, the second one wider and thinner
			show(cast, { "secondClang", "secondClang" }, 0.44, function(pieces)
				return function(age)
					for i, piece in ipairs(pieces) do
						local t = clamp((age - (i - 1) * 0.09) / 0.34, 0, 1)
						local wide = radius / 10 * (0.8 + (i == 1 and 0.3 or 0.42) * easeOut(t))
						place(piece, CFrame.new(ground + UP * (0.12 + i * 0.5 + 1.6 * (i - 1) * t)) * CFrame.Angles(0, i * 0.4 + age * 0.6, 0), v3(wide, 1, wide), t <= 0 and 1 or clamp((t - 0.55) / 0.45, 0, 1))
					end
				end
			end)
			for i = 0, 1 do
				task.delay(i * 0.11, Energy.ring, ground + UP * (1 + i * 1.6), cast.palette, { radius = radius * (1.1 - i * 0.2), time = 0.4 })
			end
			for i = 1, 5 do
				local at = ground + ray(i / 5 * TAU + 0.3) * radius * 0.86
				Energy.impact(at + UP * 1.4, cast.palette, { size = Art.fit(at, 3.2 * big), streaks = Art.many(cast, 3), glints = 0, ring = false })
			end
			Art.dread(cast, ground, radius, 5)
		end)
	end,
}

-- Avalanche: a mammoth of ice breaks out of the snow and takes everything with it.
Skills.Tank.FrostFang2 = {
	energy = { "ring", "impact", "slabs", "glint" },
	pieces = { "secondMammoth", "secondSnow", "secondRoad", "lance" },
	play = function(cast)
		local width, range = cast.skill.Width * cast.big, cast.skill.Range
		local FLY, LEAD, BURST = 0.34, 0.17, 0.3
		local begin = cast.contact - LEAD
		local ground = Art.floorOf(cast, cast.start)
		local floor = frameOf(cast, ground)
		local function far(age) -- of its brow
			return 2 + (range - 5) * clamp(age / FLY, 0, 1) ^ 0.9
		end
		cast.at(begin, function()
			Energy.slabs(ground + cast.look * 2, cast.palette, { radius = 4, count = Art.many(cast, 5), time = 0.8, size = 0.8 })
			track(cast, "secondRoad", 1.9, width * 0.46, function(age)
				return math.min(far(age), range)
			end)
			local life = FLY + BURST
			show(cast, { "secondMammoth" }, life, function(pieces)
				return function(age)
					local t = clamp(age / FLY, 0, 1)
					local gone = clamp((age - FLY - 0.08) / (BURST - 0.08), 0, 1)
					local size = 0.95 * cast.big * overshoot(age / 0.14) * (1 + 0.1 * gone)
					local toss = sin(t * math.pi * 2.5) -- throws its head up and down
					local at = floor * CFrame.new(0, 3.2 * size + 0.7 * math.abs(toss), -far(age) - 1.5 * gone)
					size *= math.max(lowered(at.Position), 0.45)
					place(pieces[1], at * CFrame.Angles(rad(8 * toss + 14 * gone), 0, rad(4 * toss)), math.max(size, 0.02), gone ^ 1.5)
				end
			end)
			-- the snow boils around it over the whole width, and lumps stay on both sides
			local count = math.max(5, Art.many(cast, 11))
			show(cast, table.create(count, "secondSnow"), life, function(pieces)
				return function(age)
					local gone = clamp((age - FLY) / BURST, 0, 1)
					for i, piece in ipairs(pieces) do
						local across = ((i - 0.5) / count * 2 - 1)
						local row = i % 3
						local at = far(age - row * 0.02) - 1.4 - row * 2.3 - 1.6 * math.abs(across)
						local size = (1.7 + (i * 0.618 % 1) * 0.9 + row * 0.35) * cast.big * overshoot((age + 0.02) / 0.16) * (1 - gone ^ 2)
						local high = size * 0.5 + (row == 2 and 1.6 or 0) * cast.big + 0.8 * math.abs(sin(age * 17 + i * 2)) + 3 * gone
						local frame = floor * CFrame.new(across * (width * 0.5 - 0.9) * (1 + 0.3 * gone), high, -math.max(at, 0.6))
						size *= math.max(lowered(frame.Position), 0.35)
						place(piece, frame * CFrame.Angles(-age * 11 - i, i * 1.7, 0), math.max(size, 0.02))
					end
				end
			end)
			local heaps = math.max(4, Art.many(cast, 10))
			show(cast, table.create(heaps, "secondSnow"), 1.8, function(pieces)
				local list = {}
				for i = 1, heaps do
					local step, side = math.ceil(i / 2), i % 2 == 0 and 1 or -1
					local share = (step - 0.3) / (heaps / 2)
					local spot = floor * CFrame.new(side * (width * 0.5 + random:NextNumber(-0.7, 0.3)), 0, -range * math.min(share, 0.97))
					list[i] = { base = spot * CFrame.Angles(0, random:NextNumber(0, TAU), 0), size = random:NextNumber(1.1, 1.9) * cast.big * math.max(lowered(spot.Position), 0.4), when = share * FLY }
				end
				return function(age)
					for i, one in ipairs(list) do
						local up = overshoot((age - one.when) / 0.14) * (1 - clamp((age - 1.45) / 0.35, 0, 1) ^ 2)
						place(pieces[i], one.base * CFrame.new(0, one.size * (0.4 - (1 - up) * 1.4), 0), v3(one.size, one.size * 0.85, one.size))
					end
				end
			end)
		end)
		cast.hits(function()
			Art.thunder(cast, cast.start + cast.look * 8, 1.4)
			for i = 1, 4 do
				task.delay((i - 1) * 0.06, function()
					if not cast.stopped then
						local at = cast.start + cast.look * range * (i / 4 - 0.1) + sideOf(cast) * (i % 2 - 0.5) * width * 0.55
						Art.blow(cast, at + UP, 4.6)
						Art.shake(cast, at, 0.5, 50)
					end
				end)
			end
			Art.dread(cast, Art.floorOf(cast, cast.target), 8, 6)
		end)
		cast.at(begin + FLY + 0.06, function() -- it breaks against the end of the way
			local at = ground + cast.look * (range - 2)
			Energy.ring(at + UP * 0.6, cast.palette, { radius = width * 0.8, time = 0.42 })
			scatter(cast, at + UP * 3, { kind = "secondSnow", count = 9, reach = 7, high = 7, size = 0.7, time = 0.55, wide = 2 })
			scatter(cast, at + UP * 3, { count = 8, reach = 8, high = 6, size = 0.3, wide = 2 })
		end)
	end,
}

-- Carga Trovejante: he charges behind a wedge of lightning, the sky strikes his way behind
-- him, and the thunder claps where he stops.
Skills.Tank.StormCleaver2 = {
	energy = { "ring", "impact", "cracks", "arcs", "glint" },
	pieces = { "secondProw", "secondRail", "bolt1", "bolt2", "wake" },
	play = function(cast)
		local width, range = cast.skill.Width, cast.skill.Range
		local go = cast.contact - Art.DASH_LEAD
		local GROW = 0.13
		local ground = Art.floorOf(cast, cast.start)
		cast.at(go - GROW, function()
			local path, after = runner(cast), 0.3
			local life = GROW + Art.DASH_TIME + after
			show(cast, { "secondProw", "secondProw" }, life, function(pieces)
				return function(age)
					local run = age - GROW
					local at = run < 0 and cast.start or path(run)
					local out = clamp((run - Art.DASH_TIME) / after, 0, 1)
					local beat = math.floor(age / 0.045)
					local size = width / 10 * cast.big * overshoot(age / 0.13) * (1 + 0.3 * out)
					local frame = frameOf(cast, at + UP * 0.2 + cast.look * (1.6 + 5 * easeOut(out)))
					for i, piece in ipairs(pieces) do -- it flickers between two sizes and leans
						local shown = beat % 2 + 1 == i
						local wide = size * (i == 1 and 1 or 1.12)
						place(piece, frame * CFrame.Angles(0, 0, rad(i == 1 and -5 or 5)), v3(math.max(wide, 0.02), math.max(wide * 0.84, 0.02), math.max(size * (i == 1 and 1 or 0.9), 0.02)), shown and out ^ 2 or 1)
					end
				end
			end)
			Energy.ring(ground + UP * 0.5, cast.palette, { radius = 6, time = 0.26 })
			if cast.root then
				Energy.arcs(cast.root, cast.palette, { radius = 2.4, height = 6, count = Art.many(cast, 3), time = 0.8, drop = cast.drop })
			end
		end)
		cast.at(go, function()
			local where = runner(cast)
			local function far(age)
				return select(2, where(age))
			end
			show(cast, { "secondRail", "secondRail", "secondRail" }, 1.05, function(pieces) -- the floor remembers
				local floor = frameOf(cast, ground + UP * 0.12)
				return function(age)
					local long = math.max(far(age), 0.2) / 10
					local thin = clamp((1.05 - age) / 0.4, 0.02, 1)
					for i, piece in ipairs(pieces) do
						local side = i - 2
						local fat = (side == 0 and 2 or 1.5) * thin
						place(piece, floor * CFrame.new(side * width * 0.34, side == 0 and 0.03 or 0, 0), v3(fat, 1, long))
					end
				end
			end)
		end)
		cast.hits(function() -- the bolts run after him over the whole width
			local count = cast.detail > 0 and 5 or 3
			for i = 1, count do
				task.delay((i - 1) * 0.045, function()
					if cast.stopped then
						return
					end
					local at = ground + cast.look * range * (i - 0.4) / count + sideOf(cast) * (i % 2 == 0 and 1 or -1) * width * 0.26
					Art.bolt(cast, at + UP * 42 + sideOf(cast) * random:NextNumber(-9, 9), at, { width = 1.1 * cast.big, time = 0.34 })
					Energy.cracks(at, cast.palette, { radius = width * 0.5, time = 1, slabs = 0, rocks = 0 })
					Art.blow(cast, at + UP * 1.4, 3.9)
				end)
			end
			Art.shake(cast, cast.target, 1, 60)
		end)
		cast.at(cast.contact + 0.16, function() -- the clap
			local at = cast.target
			if cast.own and cast.root and cast.root.Parent then -- a wall may have stopped him
				at = cast.start + cast.look * math.min((cast.root.Position - cast.start):Dot(cast.look), range)
			end
			local floor = Art.floorOf(cast, at)
			Art.thunder(cast, floor, 1.5)
			for i = 0, 1 do
				Energy.ring(at + cast.look * (2 + i * 2) + UP * 0.6, cast.palette, { radius = width * (0.9 - i * 0.24) * cast.big, time = 0.36 + i * 0.08, normal = cast.look })
			end
			Energy.ring(floor + UP * 0.6, cast.palette, { radius = width * 0.8, time = 0.4 })
			for i = 1, Art.many(cast, 5) do
				Art.bolt(cast, at + UP * 0.6, floor + ray(i / 5 * TAU + 0.3) * width * 0.7 + UP * 0.6, { width = 0.8 * cast.big, time = 0.26 })
			end
			Art.dread(cast, floor, 8, 8)
		end)
	end,
}

return Skills
