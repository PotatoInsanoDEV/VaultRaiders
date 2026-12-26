--!optimize 2
-- Drawings of the Archer's skills, one entry per id of WeaponSkills. The tools and how to
-- write one are in the header of Kit. A skill without an entry gets the simple effect of
-- its Kind from SkillFx.
--
-- Own pieces (all start with "archer"; arrows and beasts look towards -Z):
--   point at the origin   Arrow (8 long) Drill (10) Shard (4) | Bolt (10 high, falls)
--   beasts                Falcon Phoenix Bat Drake: a body and one wing drawn towards +X,
--                         put together and flapped by `beast`; Batlet is a whole small bat
--   eye, radius 1         Eye Pupil Lid (one half) and Eyeling, a flat small eye
--   flat, radius 10       Flake Sunburst Galaxy
--   the rest              Cloud (radius 10), Planet (radius 1), River1..4 (real size)

local Client = script.Parent.Parent
local Kit = require(Client:WaitForChild("VfxKit"))
local Energy = require(Client:WaitForChild("Energy"))
local Art = require(script.Parent:WaitForChild("Kit"))

local v2, v3 = Vector2.new, Vector3.new
local sin, cos, rad, clamp, sqrt = math.sin, math.cos, math.rad, math.clamp, math.sqrt
local TAU = math.pi * 2
local UP = Vector3.yAxis
local random = Kit.Random
local strand, thorn, bezier, place, easeOut, overshoot = Art.strand, Art.thorn, Art.bezier, Art.place, Art.easeOut, Art.overshoot

local LOOSE = 0.15 -- seconds before Contact at which the string is let go

---------------------------------------------------------------- drawing tools
-- Flat curved feather or flame made of nested leaves, the widest first; both faces are drawn.
-- o = { normal = up, steps = 8, lift = studs between the faces }
local function plume(shape, points, width, colors, o)
	o = o or {}
	local path, steps, normal = bezier(points), o.steps or 8, o.normal or UP
	for _, face in ipairs({ 1, -1 }) do
		for depth, color in ipairs(colors) do
			local thin = 1 - (depth - 1) / #colors * 0.95
			local from, to = (depth - 1) * 0.04, 1 - (depth - 1) * 0.07
			local previous
			for i = 0, steps do
				local s = i / steps
				local t = from + (to - from) * s
				local at = path(t) + normal * face * ((o.lift or 0) + depth * 0.03)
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

-- Kite on the floor from the centre outwards, one colour on top of the other.
local function kite(shape, angle, from, to, width, colors, belly)
	local out = v3(sin(angle), 0, -cos(angle))
	local side = v3(cos(angle), 0, sin(angle))
	for depth, color in ipairs(colors) do
		local k = 1 - (depth - 1) / #colors
		local a, b = from + (depth - 1) * 0.18, to - (depth - 1) * (to - from) * 0.09
		local middle = out * (from + (to - from) * (belly or 0.3))
		local y = UP * depth * 0.05
		shape:quad(shape:point(out * a + y), shape:point(middle + side * width * k + y), shape:point(out * b + y), shape:point(middle - side * width * k + y), color)
	end
end

-- Small ball with an outline and an optional pattern (see Art.globe).
local function ball(shape, at, radius, color, dark, field, areas)
	shape:at(CFrame.new(at), function(one)
		Art.shells(one, { { radius + math.max(radius * 0.12, 0.05), dark } })
		Art.globe(one, radius, field, areas or { { math.huge, color } }, false, 8)
	end)
end

-- Runs `draw` once as it is and once mirrored.
local function both(shape, draw)
	shape:at(CFrame.identity, draw)
	shape:at(CFrame.identity, draw, v3(-1, 1, 1))
end

local LAID = CFrame.Angles(rad(90), 0, 0) -- lays a plate on the floor: its Y becomes +Z

-- Wing skin between fingers that leave the wrist, seen from above as (x, z). `tips` go from
-- the front one to the one beside the body.
local function membrane(shape, wrist, tips, hip, p)
	local outline = { v2(0, 0), wrist }
	local panels = {}
	for i, tip in ipairs(tips) do
		table.insert(outline, tip)
		local after = tips[i + 1] or hip
		local pull = ((tip + after) / 2):Lerp(wrist, 0.42)
		local panel = { wrist:Lerp(tip, 0.3), tip:Lerp(wrist, 0.12) }
		for s = 1, 4 do
			local t = s / 5
			local edge = tip:Lerp(pull, t):Lerp(pull:Lerp(after, t), t)
			table.insert(outline, edge)
			table.insert(panel, edge:Lerp(wrist, 0.16))
		end
		table.insert(panel, after:Lerp(wrist, 0.12))
		panels[i] = panel
	end
	table.insert(outline, hip)
	shape:at(LAID, function(flat)
		flat:plate(outline, { thick = 0.16, bevel = 0.12, trim = 0.14, edge = p.dark, border = p.main, face = p.deep })
		for _, panel in ipairs(panels) do -- light shining through every panel
			flat:plate(panel, { thick = 0.3, bevel = 0.16, trim = 0.16, edge = p.deep, border = p.main, face = p.light })
		end
	end)
	local w = v3(wrist.X, 0, wrist.Y)
	for _, tip in ipairs(tips) do
		thorn(shape, { w, w:Lerp(v3(tip.X, 0, tip.Y), 0.5) + UP * 0.1, v3(tip.X, 0, tip.Y) * 1.03 }, 0.16, { p.dark, p.main, p.white }, 5)
	end
	strand(shape, bezier({ Vector3.zero, w * 0.5 + v3(0, 0.15, -0.3), w }), function(t)
		return 0.2 - 0.05 * t
	end, 5, 6, { { p.dark, 1, 0.1 }, { p.main, 1, 0 }, { p.light, 0.6, 0 } })
	thorn(shape, { w, w + v3(0.1, 0.1, -0.5), w + v3(-0.2, 0.1, -1) }, 0.16, { p.dark, p.rim, p.white }, 5) -- claw
end

-- Wing of feathers; `bend` curls their ends backwards like flames.
local function plumage(shape, p, count, near, far, width, colors, bend)
	local arm = bezier({ v3(0, 0, 0.1), v3(2.2, 0, -2), v3(4.4, 0, -0.7) })
	for i = 0, count do
		local t = i / count
		local root = arm(t * 0.95)
		local angle = rad(8 + 62 * t ^ 1.2)
		local way, long = v3(sin(angle), 0, cos(angle)), near + (far - near) * t ^ 0.8
		if bend then
			long *= i % 2 == 0 and 1 or 0.78
		end
		local curl = v3(cos(angle), 0, -sin(angle)) * (bend or 0.12) * long
		plume(shape, { root, root + way * long * 0.4 + curl, root + way * long * 0.75 + curl * 0.4, root + way * long - curl * 0.5 }, width, colors, { lift = i * 0.012 })
	end
	for i = 0, count - 2 do -- short ones over their roots
		local t = i / (count - 2)
		local root, angle = arm(t * 0.92 + 0.02), rad(14 + 56 * t)
		local way = v3(sin(angle), 0, cos(angle))
		plume(shape, { root, root + way * near * 0.3, root + way * near * (0.62 + 0.3 * t) }, width * 0.85, { p.dark, p.light, p.white }, { lift = 0.16 + i * 0.012, steps = 6 })
	end
	strand(shape, arm, function(t)
		return 0.3 * (1 - clamp(t, 0, 1)) ^ 0.5 + 0.08
	end, 8, 6, { { p.dark, 1, 0.12 }, { p.main, 1, 0 }, { p.rim, 0.7, 0 }, { p.white, 0.36, 0 } })
end

---------------------------------------------------------------- arrows
local function vanes(shape, p, from, long, wide)
	for i = 0, 2 do
		shape:at(CFrame.Angles(0, 0, i / 3 * TAU) * LAID, function(vane)
			vane:plate({ v2(0.05, from), v2(wide, from + long * 0.42), v2(wide, from + long * 1.12), v2(0.05, from + long * 0.8) }, { thick = 0.14, bevel = 0.07, trim = 0.1, edge = p.dark, border = p.main, face = p.light })
		end)
	end
end

-- Real arrow: broad barbed head, shaft and three vanes.
Art.draw("archerArrow", function(shape, p)
	strand(shape, function(t)
		return v3(0, 0, 1 + 6.6 * t)
	end, function()
		return 0.13
	end, 2, 6, { { p.dark, 1, 0.09 }, { p.main, 1, 0 }, { p.white, 0.6, 0 } })
	for turn = 0, 1 do
		shape:at(CFrame.Angles(0, 0, turn * math.pi / 2) * LAID, function(head)
			head:plate(Art.mirrored({ v2(0, -0.34), v2(0.92, 2.36), v2(0.3, 2) }), { thick = 0.16, bevel = 0.03, face = p.dark, edge = p.dark })
			head:plate(Art.mirrored({ v2(0, 0), v2(0.68, 2.06), v2(0.22, 1.72) }), { thick = 0.3, bevel = 0.14, trim = 0.05, edge = p.white, border = p.light, face = p.main })
		end)
	end
	vanes(shape, p, 5.4, 2, 0.8)
end)

-- Heavy arrow with a twisted steel point that bores through everything.
Art.draw("archerDrill", function(shape, p)
	local function cone(t)
		t = clamp(t, 0, 1)
		return 0.95 * (t / 0.86) ^ 0.85 * (1 - clamp((t - 0.86) / 0.14, 0, 1) ^ 2) ^ 0.5
	end
	strand(shape, function(t)
		return v3(0, 0, 4.6 * t)
	end, cone, 14, 10, { { p.dark, 1, 0.14 }, { p.light, 1, 0 } })
	for i = 0, 2 do -- threads of the drill
		local function thread(t)
			local a, r = i / 3 * TAU + t * 5.6, cone(t * 0.9) * 1.02
			return v3(cos(a) * r, sin(a) * r, 4.6 * t * 0.9)
		end
		strand(shape, thread, function(t)
			return 0.1 + 0.16 * clamp(t, 0, 1)
		end, 20, 5, { { p.dark, 1, 0.07 }, { p.deep, 1, 0 }, { p.main, 0.8, 0 }, { p.white, 0.4, 0 } })
	end
	strand(shape, function(t)
		return v3(0, 0, 4 + 5.4 * t)
	end, function()
		return 0.22
	end, 2, 6, { { p.dark, 1, 0.1 }, { p.main, 1, 0 }, { p.white, 0.55, 0 } })
	vanes(shape, p, 7.2, 2.4, 1.1)
end)

Art.draw("archerShard", function(shape, p) -- splinter of steel
	shape:at(CFrame.Angles(0, 0, 0.5), function(flat)
		Art.crystal(flat, v3(0, 0, 4), v3(0, 0, -1), 4, 0.62, p, 0.2)
	end, v3(1, 0.5, 1))
end)

-- Arrow made of lightning: a zigzag shaft on a broad point, two plates crossed.
Art.draw("archerBolt", function(shape, p)
	local function zigzag(grow)
		return {
			v2(0, -grow * 2), v2(1.3 + grow, 2.5 + grow * 0.6), v2(0.5 + grow, 2.2 + grow), v2(1.25 + grow, 5.3 + grow * 0.4), v2(0.35 + grow, 4.95 + grow), v2(0.85 + grow, 10 + grow * 3),
			v2(-0.75 - grow, 4.3 + grow * 0.2), v2(0 - grow, 4.6 - grow * 0.4), v2(-0.62 - grow, 1.9 + grow * 0.6), v2(-1.3 - grow, 2.3 + grow * 0.8),
		}
	end
	for turn = 0, 1 do
		shape:at(CFrame.Angles(0, turn * math.pi / 2, 0), function(half)
			half:plate(zigzag(0.2), { thick = 0.14, bevel = 0.03, face = p.dark, edge = p.dark })
			half:plate(zigzag(0), { thick = 0.3, bevel = 0.1, trim = 0.14, edge = p.main, border = p.rim, face = p.white })
		end)
	end
end)

---------------------------------------------------------------- beasts
local function eyes(shape, at, size, p)
	both(shape, function(half)
		strand(half, bezier({ at + v3(0, -0.02, -size), at, at + v3(0.04, 0.12, size) }), function(t)
			return size * 0.42 * sin(math.pi * clamp(t, 0, 1)) ^ 0.7
		end, 5, 5, { { p.dark, 1, size * 0.24 }, { p.rim, 1, 0 }, { p.white, 0.6, 0 } })
	end)
end

-- Falcon: 7 long, wings 6 each.
Art.draw("archerFalcon", function(shape, p)
	strand(shape, bezier({ v3(0, 0, 2.6), v3(0, 0.1, 1), v3(0, 0, -1), v3(0, 0.45, -2.9) }), function(t)
		t = clamp(t, 0, 1)
		return 0.8 * sin(math.pi * (0.06 + 0.8 * t)) ^ 0.9
	end, 12, 8, { { p.dark, 1, 0.14 }, { p.deep, 1, 0 }, { p.main, 0.86, 0 }, { p.light, 0.58, 0 }, { p.white, 0.34, 0 } })
	ball(shape, v3(0, 0.55, -2.9), 0.62, p.light, p.dark, function(at) -- hooded head
		return at.Y - at.Z * 0.5 + (at.X * at.X) * 0.6
	end, { { 0.05, p.white }, { 0.5, p.light }, { math.huge, p.main } })
	thorn(shape, { v3(0, 0.62, -3.2), v3(0, 0.78, -4.1), v3(0, 0.05, -4.3) }, 0.32, { p.dark, p.rim, p.white }, 7)
	eyes(shape, v3(0.46, 0.7, -3.2), 0.34, p)
	for i = -2, 2 do
		plume(shape, { v3(i * 0.12, 0, 1.6), v3(i * 0.4, 0.05, 3.2), v3(i * 0.85, 0.1, 5.4 - math.abs(i) * 0.4) }, 0.42, { p.dark, p.main, p.light, p.white }, { lift = 0.02 * (2 - math.abs(i)) })
	end
	both(shape, function(half) -- talons
		for i = -1, 1 do
			thorn(half, { v3(0.42, -0.6, 0.2), v3(0.5 + i * 0.22, -1.3, -0.3), v3(0.5 + i * 0.3, -1.5, -1.1) }, 0.17, { p.dark, p.rim, p.white }, 5)
		end
	end)
end)
Art.draw("archerFalconWing", function(shape, p)
	plumage(shape, p, 9, 2.6, 4.7, 0.52, { p.dark, p.deep, p.main, p.light, p.white })
end)

-- Phoenix: long neck, crest, five streaming tails; 14 long, wings 9 each.
Art.draw("archerPhoenix", function(shape, p)
	local fire = { p.dark, p.deep, p.main, p.light, p.white }
	strand(shape, bezier({ v3(0, 0, 2.6), v3(0, -0.5, 0.6), v3(0, -0.5, -2), v3(0, 1.5, -2.6), v3(0, 1.3, -4.4) }), function(t)
		t = clamp(t, 0, 1)
		return 0.95 * sin(math.pi * (0.05 + 0.9 * t ^ 1.25)) ^ 0.9 * (1 - 0.3 * t) + 0.12
	end, 16, 8, { { p.dark, 1, 0.15 }, { p.deep, 1, 0 }, { p.main, 0.86, 0 }, { p.light, 0.6, 0 }, { p.white, 0.36, 0 } })
	ball(shape, v3(0, 1.2, -4.5), 0.6, p.white, p.dark, function(at)
		return at.Y - at.Z * 0.4
	end, { { 0.1, p.white }, { 0.55, p.light }, { math.huge, p.main } })
	thorn(shape, { v3(0, 1.2, -4.9), v3(0, 1.4, -5.9), v3(0, 0.6, -6.3) }, 0.32, { p.dark, p.rim, p.light }, 7)
	eyes(shape, v3(0.45, 1.35, -4.8), 0.34, p)
	for i = 0, 3 do -- crest
		plume(shape, { v3(0, 1.6, -4.3 + i * 0.3), v3(0, 2.6 + i * 0.1, -4 + i * 0.7), v3(0, 3 - i * 0.2, -2.6 + i * 0.9) }, 0.3, fire, { normal = Vector3.xAxis, steps = 6 })
	end
	for i = -2, 2 do -- tails, each ends in a burning eye
		local far = 10.5 - math.abs(i) * 1.4
		local tip = v3(i * 1.5, 0.2, far)
		plume(shape, { v3(i * 0.2, 0, 1.6), v3(i * 0.4, 0.7, 4), v3(i * 2.1, -0.6, far - 3), tip }, 0.55, fire, { steps = 14, lift = 0.03 * (2 - math.abs(i)) })
		plume(shape, { tip - v3(i * 0.1, 0, 2.2), tip, tip + v3(i * 0.3, 0, 1.6) }, 0.95, { p.dark, p.rim, p.light, p.dark, p.white }, { lift = 0.2 })
	end
end)
Art.draw("archerPhoenixWing", function(shape, p)
	shape:at(CFrame.identity, function(big)
		plumage(big, p, 10, 3, 5.6, 0.66, { p.dark, p.deep, p.main, p.light, p.white }, 0.34)
	end, v3(1.25, 1, 1.15))
end)

local BAT_TIPS = { v2(6.2, 0.2), v2(5.3, 2.7), v2(3.3, 3.5) }
Art.draw("archerBat", function(shape, p) -- 4 long, wings 6 each
	strand(shape, function(t)
		return v3(0, 0, 2.6 - 4.4 * t)
	end, function(t)
		t = clamp(t, 0, 1)
		return 0.85 * sin(math.pi * (0.04 + 0.72 * t)) ^ 0.9
	end, 9, 8, { { p.dark, 1, 0.14 }, { p.deep, 1, 0 }, { p.main, 0.7, 0 } })
	ball(shape, v3(0, 0.25, -1.9), 0.84, p.deep, p.dark, function(at)
		return -at.Z
	end, { { 0.3, p.deep }, { math.huge, p.main } })
	eyes(shape, v3(0.42, 0.42, -2.58), 0.42, p)
	both(shape, function(half)
		thorn(half, { v3(0.42, 0.8, -1.9), v3(0.75, 1.7, -1.7), v3(1, 2.4, -1.1) }, 0.42, { p.dark, p.main, p.light }, 6) -- ear
		thorn(half, { v3(0.24, -0.1, -2.6), v3(0.26, -0.6, -2.8), v3(0.2, -1.15, -2.6) }, 0.17, { p.dark, p.white }, 5) -- fang
	end)
end)
Art.draw("archerBatWing", function(shape, p)
	membrane(shape, v2(2.3, -1.4), BAT_TIPS, v2(0.2, 1.8), p)
end)
Art.draw("archerBatlet", function(shape, p)
	both(shape, function(half)
		half:at(CFrame.Angles(0, 0, rad(22)), function(wing)
			membrane(wing, v2(2.3, -1.4), BAT_TIPS, v2(0.2, 1.8), p)
		end)
		thorn(half, { v3(0.35, 0.5, -1.2), v3(0.6, 1.3, -1), v3(0.8, 1.9, -0.5) }, 0.36, { p.dark, p.main, p.light }, 5)
	end)
	ball(shape, v3(0, 0.1, -0.5), 0.95, p.main, p.dark)
	eyes(shape, v3(0.42, 0.3, -1.3), 0.5, p)
end)

-- Young dragon: 11 long with its tail, wings 7 each.
Art.draw("archerDrake", function(shape, p)
	local spine = bezier({ v3(0.7, 0.2, 7), v3(-2.4, 0.2, 5.2), v3(2, -0.3, 2.4), v3(0, 0.2, 0.4), v3(0, -0.2, -1.6), v3(0, 0.8, -2.8) })
	strand(shape, spine, function(t)
		t = clamp(t, 0, 1)
		return 0.1 + 0.72 * sin(math.pi * t ^ 1.7 * 0.94) ^ 0.9 + 0.22 * t ^ 3
	end, 20, 8, { { p.dark, 1, 0.15 }, { p.deep, 1, 0 }, { p.main, 0.86, 0 }, { p.light, 0.5, 0 }, { p.white, 0.26, 0 } })
	for i = 1, 8 do -- spines on its back
		local t = 0.14 + i * 0.09
		local at = spine(t)
		local tall = 0.5 + sin(t * math.pi) * 0.75
		thorn(shape, { at + UP * 0.2, at + v3(0, tall * 0.8, 0.2), at + v3(0, tall * 1.2, 0.9) }, 0.24, { p.dark, p.rim, p.white }, 5)
	end
	plume(shape, { spine(0.03), spine(0) + v3(0.8, 0.1, 0.6), spine(0) + v3(2.2, 0.1, 1.2) }, 0.7, { p.dark, p.main, p.light, p.white })
	-- skull, open jaws with fire between them
	strand(shape, bezier({ v3(0, 0.9, -2.2), v3(0, 1.3, -3.2), v3(0, 0.95, -4.2), v3(0, 0.95, -5.2) }), function(t)
		t = clamp(t, 0, 1)
		return 0.78 * sin(math.pi * (0.14 + 0.7 * t)) * (1 - 0.35 * t)
	end, 10, 8, { { p.dark, 1, 0.13 }, { p.deep, 1, 0 }, { p.main, 0.9, 0 } })
	strand(shape, bezier({ v3(0, 0.4, -2.6), v3(0, 0, -3.6), v3(0, -0.35, -4.6) }), function(t)
		return 0.34 * (1 - clamp(t, 0, 1)) ^ 0.6 + 0.06
	end, 6, 7, { { p.dark, 1, 0.12 }, { p.main, 1, 0 }, { p.deep, 0.8, 0 } })
	thorn(shape, { v3(0, 0.45, -3), v3(0, 0.35, -4.2), v3(0, 0.3, -5.6) }, 0.34, { p.main, p.light, p.white }, 6)
	eyes(shape, v3(0.5, 1.35, -3.5), 0.42, p)
	both(shape, function(half)
		thorn(half, { v3(0.36, 1.5, -2.9), v3(0.8, 2.5, -2.3), v3(1.1, 2.5, -1), v3(0.9, 3.1, 0.2) }, 0.3, { p.dark, p.rim, p.white }, 8)
		thorn(half, { v3(0.6, 0.9, -2.8), v3(1.3, 1.1, -2.2), v3(1.6, 0.9, -1.2) }, 0.26, { p.dark, p.main, p.light }, 6)
		for i = 0, 2 do
			thorn(half, { v3(0.28, 0.72, -4.95 + i * 0.5), v3(0.32, 0.5, -4.95 + i * 0.5), v3(0.26, 0.15, -4.8 + i * 0.5) }, 0.12, { p.dark, p.white }, 4)
		end
	end)
end)
Art.draw("archerDrakeWing", function(shape, p)
	membrane(shape, v2(2.7, -2), { v2(7, -1.2), v2(6.7, 1.9), v2(4.8, 3.6), v2(2.4, 3.7) }, v2(0.2, 1.8), p)
end)

---------------------------------------------------------------- the eye of the void
Art.draw("archerEye", function(shape, p)
	Art.globe(shape, 1, function(at) -- angle from the front, with torn rings
		local turn = math.atan2(at.Y, at.X)
		return math.acos(clamp(-at.Z, -1, 1)) + 0.035 * sin(turn * 14) + 0.03 * sin(turn * 9 + 1)
	end, { { 0.27, p.white }, { 0.44, p.light }, { 0.72, p.rim }, { 0.84, p.main }, { 0.95, p.dark }, { 1.08, p.light }, { 1.3, p.main }, { math.huge, p.deep } }, false, 26)
end)
Art.draw("archerPupil", function(shape, p) -- slit on the ball
	for _, layer in ipairs({ { 1, 1.012, p.main }, { 0.8, 1.03, p.dark } }) do
		local previous
		for i = 0, 14 do
			local s = i / 14 * 2 - 1
			local y, wide = s * 0.62 * layer[1], 0.17 * (1 - s * s) ^ 0.9 * layer[1]
			local z = -sqrt(1 - y * y - wide * wide) * layer[2]
			local row = { shape:point(v3(-wide, y, z)), shape:point(v3(wide, y, z)) }
			if previous then
				shape:quad(previous[2], previous[1], row[1], row[2], layer[3])
			end
			previous = row
		end
	end
end)
-- Upper half of the shell around the eye; turned over it is the lower one.
Art.draw("archerLid", function(shape, p)
	local function cap(radius, inside, colorAt)
		local previous
		for row = 0, 8 do
			local high = row / 8 * math.pi / 2
			local ring = {}
			for i = 1, 32 do
				local turn = i / 32 * TAU
				ring[i] = shape:point(v3(sin(turn) * cos(high), sin(high), -cos(turn) * cos(high)) * radius)
			end
			for i = 1, previous and 32 or 0 do
				local j = i % 32 + 1
				if inside then
					shape:quad(previous[i], previous[j], ring[j], ring[i], colorAt(row, i))
				else
					shape:quad(previous[j], previous[i], ring[i], ring[j], colorAt(row, i))
				end
			end
			previous = ring
		end
	end
	cap(1.2, true, function()
		return p.main
	end)
	cap(1.07, false, function(row, i)
		return row == 1 and p.main or (i % 4 == 0 and row < 8) and p.deep or p.dark
	end)
	strand(shape, function(t) -- burning edge
		local turn = (t - 0.5) * TAU * 0.56
		return v3(sin(turn), 0.02, -cos(turn)) * 1.07
	end, function(t)
		return 0.075 * sin(math.pi * clamp(t, 0, 1)) ^ 0.5
	end, 26, 6, { { p.dark, 1, 0.04 }, { p.rim, 1, 0 }, { p.white, 0.55, 0 } })
	for i = -5, 5 do -- lashes like claws
		local turn = i * 0.29
		local out = v3(sin(turn), 0, -cos(turn))
		local long = (i % 2 == 0 and 0.72 or 0.44) * (1 - math.abs(i) * 0.05)
		thorn(shape, { out * 1.02 + UP * 0.08, out * 1.3 + UP * long * 0.35, out * 1.36 + v3(sin(turn) * 0.3, long, 0.1) }, 0.1, { p.dark, p.main, p.light }, 6)
	end
	for i = 0, 6 do -- crown of thorns behind
		local turn = rad(90 + i * 30)
		local out = v3(sin(turn), 0, -cos(turn))
		thorn(shape, { out * 0.8 + UP * 0.5, out * 1.4 + UP * 0.9, out * 1.5 + UP * 1.7 }, 0.15, { p.main, p.dark, p.deep }, 6)
	end
end)
Art.draw("archerEyeling", function(shape, p) -- small open eye, faces -Z, radius 1
	local function almond(wide, tall, z, color)
		local middle, rim = shape:point(v3(0, 0, z)), {}
		for i = 0, 23 do
			local a = i / 24 * TAU
			local x = cos(a)
			rim[i] = shape:point(v3(x * wide, sin(a) * (1 - math.abs(x) ^ 1.6 * 0.55) * tall, z))
		end
		for i = 0, 23 do
			shape:tri(middle, rim[(i + 1) % 24], rim[i], color)
		end
	end
	almond(1.22, 0.74, 0, p.dark)
	almond(1.08, 0.6, -0.04, p.rim)
	almond(0.96, 0.5, -0.08, p.deep)
	for i, ring in ipairs({ { 0.44, p.light }, { 0.32, p.white } }) do
		almond(ring[1], ring[1], -0.08 - i * 0.04, ring[2])
	end
	almond(0.1, 0.42, -0.2, p.dark)
end, { flat = true })

---------------------------------------------------------------- the sky
Art.draw("archerFlake", function(shape, p) -- snow crystal
	Art.inked(shape, p, Art.circle(9.6, 6), 0.5, true)
	Art.inked(shape, p, Art.circle(3, 6), 0.5, true)
	for i = 0, 5 do
		local turn = CFrame.Angles(0, (i + 0.5) / 6 * TAU, 0)
		for _, twig in ipairs({ { 4.4, 2.2 }, { 6.4, 2.6 }, { 8.2, 1.5 } }) do
			local knot = twig[1]
			Art.inked(shape, p, { turn * v3(-twig[2] * 0.72, 0, -knot - twig[2] * 0.72), turn * v3(0, 0, -knot), turn * v3(twig[2] * 0.72, 0, -knot - twig[2] * 0.72) }, 0.42)
		end
		Art.inked(shape, p, { turn * v3(0, 0, -0.6), turn * v3(0, 0, -10) }, 0.62)
		kite(shape, i / 6 * TAU, 3.4, 8.4, 0.9, { p.dark, p.main, p.light, p.white }, 0.4)
	end
	for i = 0, 5 do
		kite(shape, (i + 0.5) / 6 * TAU, 0, 2.6, 0.6, { p.main, p.light, p.white })
	end
end, { flat = true })

Art.draw("archerSunburst", function(shape, p) -- sun as a royal seal, straight and curved rays
	for i = 0, 15 do
		local angle = i / 16 * TAU
		if i % 2 == 0 then
			kite(shape, angle, 4.4, i % 4 == 0 and 10 or 8.8, 1.05, { p.dark, p.deep, p.main, p.light, p.white }, 0.16)
		else
			local turn = CFrame.Angles(0, -angle, 0)
			for depth, color in ipairs({ p.dark, p.deep, p.main, p.light }) do
				local k = 1.15 - depth * 0.22
				local previous
				for s = 0, 8 do
					local t = s / 8
					local center = turn * v3(sin(t * 5.4) * 0.6, 0.02 + depth * 0.05, -4.4 - 4.6 * t * (1.06 - depth * 0.05))
					local side = turn * v3(0.8 * (1 - t) ^ 0.8 * k, 0, 0)
					local row = { shape:point(center - side), shape:point(center + side) }
					if previous then
						shape:quad(previous[1], previous[2], row[2], row[1], color)
					end
					previous = row
				end
			end
		end
	end
	Art.inked(shape, p, Art.circle(4.5, 40), 0.7, true)
	Art.inked(shape, p, Art.circle(3.3, 32), 0.34, true)
	for i = 0, 7 do
		kite(shape, (i + 0.5) / 8 * TAU, 0.2, 3.1, 0.5, { p.dark, p.rim, p.light }, 0.6)
	end
	for i = 0, 7 do
		kite(shape, i / 8 * TAU, 0, 2.4, 0.55, { p.main, p.light, p.white })
	end
end, { flat = true })

Art.draw("archerGalaxy", function(shape, p) -- spiral of stars around a burning heart
	local function arm(start, sweep, near, far, width, height, colors)
		for depth, color in ipairs(colors) do
			local k = 1 - (depth - 1) / #colors
			local previous
			for i = 0, 36 do
				local t = (i / 36) * (1 - depth * 0.012)
				local angle, r = start + sweep * t, near * (far / near) ^ t
				local fat = width * k * sin(math.pi * clamp(t, 0, 1) ^ 0.8) ^ 0.7 * (0.35 + t)
				local out = v3(sin(angle), 0, -cos(angle))
				local y = UP * (height + depth * 0.06)
				local row = { shape:point(out * (r - fat) + y), shape:point(out * (r + fat) + y) }
				if previous then
					shape:quad(previous[1], row[1], row[2], previous[2], color)
				end
				previous = row
			end
		end
	end
	for i = 0, 1 do
		arm(i * math.pi, 5.2, 1.4, 9.6, 1.5, 0, { p.dark, p.deep, p.main, p.light, p.white })
		arm(i * math.pi + 1.5, 4, 1.8, 8.6, 0.8, 0.2, { p.dark, p.rim, p.white })
	end
	local dice = Random.new(9)
	for i = 1, 26 do -- loose stars
		local angle, far = dice:NextNumber(0, TAU), 3 + 7 * sqrt(dice:NextNumber())
		shape:at(CFrame.new(sin(angle) * far, 0.5, -cos(angle) * far), function(star)
			local size = dice:NextNumber(0.25, 0.6)
			for ray = 0, 3 do
				kite(star, ray / 4 * TAU, 0, size, size * 0.24, { i % 3 == 0 and p.rim or p.white })
			end
		end)
	end
	Art.globe(shape, 1.5, function(at)
		return math.abs(at.Y)
	end, { { 0.25, p.light }, { math.huge, p.white } }, false, 8)
end, { flat = true })

Art.draw("archerPlanet", function(shape, p)
	Art.shells(shape, { { 1.16, p.dark }, { 1.08, p.main } })
	Art.globe(shape, 1, function(at)
		return at.Y + 0.09 * sin(at.X * 5 + at.Z * 3)
	end, { { -0.6, p.deep }, { -0.25, p.main }, { 0.02, p.rim }, { 0.2, p.white }, { 0.55, p.light }, { math.huge, p.main } }, false, 14)
	for _, face in ipairs({ 1, -1 }) do
		shape:at(face == 1 and CFrame.identity or CFrame.Angles(math.pi, 0, 0), function(half)
			half:ring({ radius = 2.2, width = 0.86, segments = 40, bands = { { 0, p.dark }, { 0.12, p.rim }, { 0.34, p.white }, { 0.48, p.dark }, { 0.56, p.light }, { 0.88, p.dark } } })
		end)
	end
end)

Art.draw("archerCloud", function(shape, p) -- ring of thunder clouds, dark below and lit on top
	local dice = Random.new(23)
	local puffs = {}
	for i = 1, 9 do
		local angle = i / 9 * TAU
		puffs[i] = { v3(sin(angle) * 6.2, dice:NextNumber(-0.4, 0.4), cos(angle) * 6.2), dice:NextNumber(2.5, 3.2) }
	end
	for i = 1, 9 do
		local angle = (i + 0.5) / 9 * TAU
		puffs[9 + i] = { v3(sin(angle) * 8.6, dice:NextNumber(-0.9, -0.2), cos(angle) * 8.6), dice:NextNumber(1.3, 1.9) }
	end
	for i = 1, 4 do
		local angle = i / 4 * TAU
		puffs[18 + i] = { v3(sin(angle) * 3, 0.9, cos(angle) * 3), 2.4 }
	end
	for _, puff in ipairs(puffs) do
		shape:at(CFrame.new(puff[1]), function(one)
			Art.globe(one, puff[2] + 0.42, nil, { { math.huge, p.dark } }, true, 6)
			Art.globe(one, puff[2] + 0.16, nil, { { math.huge, p.main } }, true, 6)
			Art.globe(one, puff[2], function(at)
				return at.Y + 0.14 * sin(at.X * 4 + at.Z * 3)
			end, { { -0.62, p.main }, { -0.2, p.dark }, { 0.5, p.deep }, { 0.8, p.main }, { math.huge, p.light } }, false, 8)
		end)
	end
end)

-- The river: 60 long towards -Z, 16 wide, climbing at its end. Four drawings, each one a
-- quarter of a wave further, make it flow like a flip-book.
local RIVER, WAVE = 60, 12
local function riverbed(u, far)
	local wide = 8 * clamp(0.24 + far / 9, 0, 1) ^ 0.8 * (1 - 0.45 * clamp((far - 48) / 12, 0, 1) ^ 2)
	local rise = 15 * clamp((far - 49) / 11, 0, 1) ^ 2
	return v3(u * wide, 0.3 + 1.7 * math.abs(u) ^ 4 * clamp(far / 12, 0.2, 1) + rise, -far)
end
for drawing = 1, 4 do
	Art.draw("archerRiver" .. drawing, function(shape, p)
		local flow = (drawing - 1) / 4
		-- ribbon of the river: middle(t), half(t) across, t = waves from the source
		local function ribbon(from, to, steps, height, color, middle, half)
			local previous
			for i = 0, steps do
				local far = from + (to - from) * i / steps
				local t = (far / WAVE - flow) * TAU
				local u, w = middle(t), math.max(half(t, far), 0)
				local a, b = riverbed(clamp(u - w, -1, 1), far), riverbed(clamp(u + w, -1, 1), far)
				local row = { shape:point(a + UP * height), shape:point(b + UP * height) }
				if previous then
					shape:quad(previous[1], previous[2], row[2], row[1], color)
				end
				previous = row
			end
		end
		for _, side in ipairs({ 1, -1 }) do -- the bed, in strips from the middle to the banks
			for _, strip in ipairs({ { 0.86, 1, p.dark, 0 }, { 0.8, 0.95, p.rim, 0.04 }, { 0.62, 0.88, p.deep, 0.06 }, { 0, 0.66, p.dark, 0.03 } }) do
				ribbon(0, RIVER, 48, strip[4], strip[3], function(t)
					return side * ((strip[1] + strip[2]) / 2 + (strip[1] > 0 and 0.03 * sin(t + side) or 0))
				end, function()
					return (strip[2] - strip[1]) / 2 + 0.02
				end)
			end
		end
		for i, stream in ipairs({ { -0.66, 0.15, p.main }, { -0.24, 0.19, p.deep }, { 0.2, 0.18, p.deep }, { 0.62, 0.15, p.main }, { -0.44, 0.07, p.rim }, { 0.42, 0.07, p.rim }, { -0.66, 0.08, p.light }, { -0.22, 0.11, p.main }, { 0.2, 0.1, p.main }, { 0.62, 0.08, p.light }, { -0.65, 0.05, p.white }, { -0.22, 0.06, p.white }, { 0.2, 0.05, p.white }, { 0.62, 0.05, p.white } }) do
			local lane = (stream[1] * 7) // 1
			ribbon(1, RIVER, 96, 0.1 + i * 0.02, stream[3], function(t)
				return stream[1] + 0.07 * sin(t + lane * 1.7)
			end, function(t) -- long drops that run with the water
				return stream[2] * (0.35 + 0.65 * sin(t + lane * 2.3)) * (i > 10 and 1.1 or 1)
			end)
		end
		local dice = Random.new(4)
		for _ = 1, 9 do
			local u, offset, size = dice:NextNumber(-0.8, 0.8), dice:NextNumber(), dice:NextNumber(0.5, 1.1)
			for wave = 0, RIVER // WAVE - 1 do
				local far = (wave + (offset + flow) % 1) * WAVE
				shape:at(CFrame.new(riverbed(u, far) + UP * 0.5), function(star)
					for ray = 0, 3 do
						kite(star, ray / 4 * TAU, 0, size * (ray % 2 == 0 and 1.5 or 0.8), size * 0.2, { p.main, p.white })
					end
				end)
			end
		end
	end)
end
---------------------------------------------------------------- motion shared by the skills
local TURNED = CFrame.Angles(0, 0, math.pi)
local REARED = CFrame.Angles(rad(27), 0, 0) -- breast up: the caster behind sees the open wings

-- Where something on a curve is and where it looks. path(0..1) -> position.
local function along(path, t, roll)
	local at, ahead = path(t), path(t + 0.02)
	if (ahead - at).Magnitude < 0.001 then
		at, ahead = path(t - 0.02), path(t)
	end
	return CFrame.lookAt(at, ahead) * CFrame.Angles(0, 0, roll or 0)
end

-- Flat drawing in the sky: turns its painted side to the camera and fades when it is close
-- overhead. Returns frame, transparency.
local function toViewer(frame, reach)
	local eye = workspace.CurrentCamera.CFrame.Position
	local near = clamp(1 - ((eye - frame.Position).Magnitude - reach) / 14, 0, 1)
	return frame:PointToObjectSpace(eye).Y < 0 and frame * CFrame.Angles(math.pi, 0, 0) or frame, near
end

local BEASTS = { -- [body] = wing and where it is joined
	archerFalcon = { "archerFalconWing", v3(0.35, 0.25, -0.9) },
	archerPhoenix = { "archerPhoenixWing", v3(0.4, 0.1, -0.7) },
	archerBat = { "archerBatWing", v3(0.4, 0.2, -0.5) },
	archerDrake = { "archerDrakeWing", v3(0.4, 0.3, -0.3) },
}
-- Beast with two wings. at(age) -> frame, size, degrees the wings are raised
local function beast(cast, body, life, at)
	local wing, joint = BEASTS[body][1], BEASTS[body][2]
	Art.show(cast, { body, wing, wing }, life, function(pieces)
		return function(age)
			local frame, size, raised = at(age)
			size = math.max(size, 0.01)
			place(pieces[1], frame, size)
			place(pieces[2], frame * CFrame.new(joint * size) * CFrame.Angles(0, 0, rad(raised)), size)
			place(pieces[3], frame * CFrame.new(joint * v3(-1, 1, 1) * size) * CFrame.Angles(0, 0, -rad(raised)) * TURNED, size)
		end
	end)
end

-- Light gathering on the bow while the string is drawn: short streaks that run into it.
local function gather(cast, count, width, reach)
	local life = cast.contact - LOOSE
	local list = table.create(math.max(3, Art.many(cast, count)), "wake")
	Art.show(cast, list, life, function(pieces)
		return function(age)
			local bow = Art.stand(cast) * CFrame.new(0, 0.9, -2.2)
			for i, piece in ipairs(pieces) do
				local run = clamp(age / life * 1.5 - i / #pieces * 0.5, 0, 1)
				local angle = i * 2.4
				local out = v3(sin(angle), cos(angle), -0.35)
				local at = bow * (out * reach * (1 - run) ^ 1.4)
				local thick = width * sin(math.pi * run) + 0.01
				place(piece, CFrame.lookAt(at, bow.Position + cast.look * 0.05), v3(thick, thick, reach * 0.07 * sin(math.pi * run) + 0.01))
			end
		end
	end)
end

-- Arrow that flies and stays planted. o = { seconds = LOOSE, size = 1, bend = push aside,
-- stay = 0, light = width of its trail, kind = "archerArrow", spin, sink = share buried, done }
local function loose(cast, from, to, o)
	local seconds, size, stay = o.seconds or LOOSE, o.size or 1, o.stay or 0
	local path = bezier({ from, from:Lerp(to, 0.5) + (o.bend or Vector3.zero), to })
	if (o.light or 0.5) > 0 and not o.bend then
		Art.trace(cast, "wake", from, to, seconds, o.light or 0.5)
	end
	local fade = stay > 0 and 0.14 or 0.02
	Art.show(cast, { o.kind or "archerArrow" }, seconds + stay + fade, function(pieces)
		return function(age)
			local t = clamp(age / seconds, 0, 1)
			local out = 1 - clamp((age - seconds - stay) / fade, 0, 0.98)
			local quiver = age > seconds and 0.09 * math.exp(-(age - seconds) * 9) * sin((age - seconds) * 70) or 0
			place(pieces[1], along(path, t, (o.spin or 0) * age) * CFrame.Angles(quiver, 0, 0) * CFrame.new(0, 0, -size * (o.sink or 0.8) * t), v3(size * out, size * out, size))
		end
	end)
	if o.done then
		task.delay(seconds, function()
			if not cast.stopped then
				o.done(to)
			end
		end)
	end
end

-- Lighter Art.blow, for skills that strike many places at once.
local function tap(cast, at, size, streaks, ring)
	size = Art.fit(at, size * cast.big * clamp(Kit.viewDistance(at) / 24, 1, 1.6))
	at = v3(at.X, math.max(at.Y, cast.start.Y - cast.drop + size * 0.55), at.Z)
	Energy.impact(at, cast.palette, { size = size, streaks = Art.many(cast, streaks), glints = Art.many(cast, 1), ring = ring == true })
end

-- Points along the line of a Line skill, at the height of the monsters.
local function onLine(cast, share, side)
	return cast.start:Lerp(cast.target, share) + cast.look:Cross(UP) * (side or 0)
end

local Skills = {}

---------------------------------------------------------------- common
-- Chuva de Flechas: five steel arrows fan out over him and come down, one for each monster
-- that the server aimed at.
Skills.RustySword = {
	energy = { "ring", "impact" },
	pieces = { "archerArrow", "wake" },
	play = function(cast)
		local count = cast.skill.Hits
		local size = 0.84 * cast.big
		local release = cast.contact - LOOSE
		local fan = {}
		for i = 1, count do
			local spread = (i - (count + 1) / 2) / ((count - 1) / 2) -- -1 to 1
			fan[i] = CFrame.new(sin(spread * 1.2) * 5.6, cos(spread * 1.2) * 3.2 + 2.2, -1) * CFrame.Angles(rad(48), -spread * 0.6, 0)
		end
		Art.show(cast, table.create(count, "archerArrow"), release, function(pieces)
			return function(age)
				for i, piece in ipairs(pieces) do
					local out = overshoot((age - 0.02 - i * 0.025) / 0.12)
					local pull = clamp((age - release + 0.08) / 0.08, 0, 1)
					place(piece, Art.stand(cast) * fan[i] * CFrame.new(0, 0, 2 - 3.4 * out + pull * 0.9), size * math.max(out, 0.01))
				end
			end
		end)
		cast.at(release, function()
			Art.shake(cast, cast.start, 0.5, 60)
			Energy.ring(Art.muzzle(cast, 0, 1.6, 2), cast.palette, { radius = 3.4 * cast.big, time = 0.26, normal = cast.look })
			local preys = Art.preys(cast, count)
			for i, slot in ipairs(fan) do
				local prey = preys[(i - 1) % #preys + 1]
				local again = i > #preys and random:NextUnitVector() * 1.4 or Vector3.zero
				local to = prey.at + v3(again.X, prey.hit and 0.4 or -2, again.Z)
				local from = (Art.stand(cast) * slot).Position
				loose(cast, from, to, { size = size, bend = UP * 13, stay = 0.55, sink = 0.4, done = function()
					if i <= #preys then
						tap(cast, to, 4.2, 2)
					end
					Energy.ring(Art.floorOf(cast, to) + UP * 0.3, cast.palette, { radius = 3, time = 0.3 })
				end })
				Art.trace(cast, "wake", from:Lerp(to, 0.4) + UP * 5.6, to, LOOSE, 0.42)
			end
		end)
	end,
}

-- Flecha Perfurante: one heavy arrow turns like a drill, tears rings out of the air and
-- leaves a furrow of splinters under its flight.
Skills.IronSword = {
	energy = { "ring", "impact", "slabs" },
	pieces = { "archerDrill", "coil", "wake", "beam" },
	play = function(cast)
		local release = cast.contact - 0.08
		local size = 0.72 * cast.big
		gather(cast, 5, 0.32, 5)
		Art.show(cast, { "archerDrill" }, release, function(pieces) -- spins up on the string
			return function(age)
				local out = overshoot((age - 0.08) / 0.16)
				place(pieces[1], Art.stand(cast) * CFrame.new(1.6, 3.8, -2.6 + 1.2 * age / release) * CFrame.Angles(0, 0, -age * age * 90), size * math.max(out, 0.01) * 1.1)
			end
		end)
		cast.at(release, function()
			local from = Art.muzzle(cast, 1.6, 3.8, 3)
			local to = v3(cast.target.X, cast.start.Y + 1.4, cast.target.Z)
			local flight = 0.16
			Art.shake(cast, from, 0.8, 60)
			Art.show(cast, { "archerDrill" }, flight + 0.14, function(pieces)
				return function(age)
					local out = 1 - clamp((age - flight) / 0.14, 0, 0.98)
					place(pieces[1], CFrame.lookAt(from:Lerp(to, clamp(age / flight, 0, 1)), to + cast.look) * CFrame.Angles(0, 0, -age * 60), v3(size * out, size * out, size) * 1.7)
				end
			end)
			Art.beam(cast, from, to, { width = 0.8 * cast.big, time = 0.44, grow = flight })
			for i = 1, 4 do -- rings punched through the air, wider and wider
				cast.at(release + flight * i / 4.4, Energy.ring, from:Lerp(to, i / 4.4), cast.palette, { radius = (2.6 + i) * cast.big, time = 0.36, normal = cast.look })
			end
			for i = 1, 3 do
				cast.at(cast.contact + (i - 1) * 0.03, function()
					local at = onLine(cast, i * 0.3)
					tap(cast, at + UP * 0.6, 3.8, 3)
					Energy.slabs(Art.floorOf(cast, at), cast.palette, { radius = 1.7, count = Art.many(cast, 2), time = 0.9, size = 0.6 })
				end)
			end
		end)
	end,
}

-- Flecha de Estilhaços: the arrow plants itself red-hot and bursts into a crown of
-- splinters, which stick in the floor all around.
Skills.SoldierSword = {
	energy = { "ring", "impact", "cracks", "slabs" },
	pieces = { "archerArrow", "archerShard", "wake" },
	play = function(cast)
		local radius, ground = cast.skill.Radius, Art.floorOf(cast, cast.target)
		gather(cast, 5, 0.32, 5)
		cast.at(cast.contact - 0.2, function()
			loose(cast, Art.muzzle(cast, 0, 0.9, 2.5), ground, { seconds = 0.14, size = 0.95 * cast.big, bend = UP * 3, stay = 0.06, sink = 0.3, light = 0 })
			Art.trace(cast, "wake", Art.muzzle(cast, 0, 2, 5), ground, 0.14, 0.5)
		end)
		cast.at(cast.contact - 0.06, Energy.glint, ground + UP * 3, cast.palette, { size = 7, time = 0.14 })
		cast.hits(function()
			Art.shake(cast, ground, 1, 80)
			Art.blow(cast, ground + UP * 2.6, 6.6, true)
			Energy.cracks(ground, cast.palette, { radius = radius * 0.7, time = 1.15, slabs = Art.many(cast, 4), rocks = 0 })
			Energy.ring(ground + UP * 0.5, cast.palette, { radius = radius, time = 0.4 })
			local count = math.max(6, Art.many(cast, 13))
			Art.show(cast, table.create(count, "archerShard"), 1.05, function(pieces)
				local list = {}
				for i = 1, count do
					local angle = (i + random:NextNumber(-0.3, 0.3)) / count * TAU
					local far = radius * (i % 2 == 0 and random:NextNumber(0.84, 1) or random:NextNumber(0.5, 0.7))
					local to = ground + v3(sin(angle) * far, 0, cos(angle) * far)
					local from = ground + UP * 2
					list[i] = { path = bezier({ from, from:Lerp(to, 0.5) + UP * random:NextNumber(4, 9), to }), size = random:NextNumber(1.3, 2.1) * cast.big, time = random:NextNumber(0.2, 0.3) }
				end
				return function(age)
					for i, shard in ipairs(list) do
						local t = clamp(age / shard.time, 0, 1)
						local out = clamp((1.05 - age) / 0.2, 0.02, 1)
						local roll = age < shard.time and age * 20 or shard.time * 20
						place(pieces[i], along(shard.path, t, roll) * CFrame.new(0, 0, -t * shard.size), v3(shard.size, shard.size, shard.size * (t < 1 and 1.5 or 1)) * out)
					end
				end
			end)
		end)
	end,
}

---------------------------------------------------------------- rare
-- Falcão de Safira: the falcon opens its wings on his bow, strikes one monster after the
-- other and rises over the last one.
Skills.KnightBlade = {
	energy = { "ring", "impact", "glint" },
	pieces = { "archerFalcon", "archerFalconWing", "wake" },
	play = function(cast)
		local HOP, RISE = 0.055, 0.6
		local release = cast.contact - 0.13
		local size = 1.15 * cast.big
		gather(cast, 6, 0.4, 6)
		beast(cast, "archerFalcon", release, function(age) -- perched above his hand
			local out = overshoot((age - 0.06) / 0.2)
			return Art.stand(cast) * CFrame.new(0, 4.2 + 0.8 * out, -3) * CFrame.Angles(rad(16 - 34 * clamp((age - release + 0.08) / 0.08, 0, 1)), 0, 0), size * 0.62 * out, 62 - 56 * out
		end)
		cast.at(release, function()
			local points = { (Art.stand(cast) * CFrame.new(0, 5, -3.6)).Position }
			local preys = Art.preys(cast, cast.skill.Hits)
			for i, prey in ipairs(preys) do
				points[i + 1] = prey.at + UP * 0.8
			end
			local last = points[#points]
			local legs, first = {}, cast.contact - release
			for i = 2, #points do
				local from, to = points[i - 1], points[i]
				local side = (to - from):Cross(UP)
				side = side.Magnitude > 0.1 and side.Unit or Vector3.xAxis
				local swing = i == 2 and UP * 2 or side * (i % 2 == 0 and 5 or -5) + UP * 5
				local begin = i == 2 and 0 or first + (i - 3) * HOP
				legs[i - 1] = { path = bezier({ from, from:Lerp(to, 0.5) + swing, to }), begin = begin, time = i == 2 and first or HOP }
				if (to - from).Magnitude > 1 then
					cast.at(release + begin, Art.trace, cast, "wake", from, to, legs[i - 1].time, 1.1 * cast.big)
				end
				cast.at(release + begin + legs[i - 1].time, function()
					Art.shake(cast, to, i == 2 and 0.9 or 0.4, 70)
					tap(cast, to, 5.4, 4, true)
				end)
			end
			local flown = first + (#points - 2) * HOP
			local climb = bezier({ last, last + cast.look * 6 + UP * 1, last + cast.look * 5 + UP * 12 })
			Art.show(cast, { "wake" }, flown + RISE, function(pieces)
				return function(age)
					local t = clamp((age - flown) / RISE, 0, 1)
					local frame = along(climb, easeOut(t) * 0.9)
					local thick = sin(math.pi * t) * 0.9 + 0.01
					place(pieces[1], frame * CFrame.new(0, 0, 8 * thick), v3(thick, thick, thick * 0.8))
				end
			end)
			beast(cast, "archerFalcon", flown + RISE, function(age)
				for _, leg in ipairs(legs) do
					if age < leg.begin + leg.time then
						local t = (age - leg.begin) / leg.time
						return along(leg.path, t, sin(t * math.pi) * 0.9), size * (0.7 + 0.5 * clamp(age / 0.1, 0, 1)), 40 - 30 * t
					end
				end
				local t = (age - flown) / RISE -- wings wide open, then it dissolves
				return along(climb, easeOut(t) * 0.9), size * 1.45 * clamp((1 - t) / 0.18, 0, 1), 18 + 34 * sin(age * 17)
			end)
			cast.at(release + flown + RISE - 0.1, function()
				for _ = 1, Art.many(cast, 5) do
					Energy.glint(climb(0.85) + random:NextUnitVector() * 3.4, cast.palette, { size = random:NextNumber(1.6, 3.4), time = 0.4 })
				end
			end)
		end)
	end,
}

-- Flecha Vampira: a huge bat drinks the whole line; small ones carry the blood home.
Skills.RedcliffSword = {
	energy = { "ring", "impact", "wisps" },
	pieces = { "archerBat", "archerBatWing", "archerBatlet", "wake", "beam" },
	play = function(cast)
		local release, flight = cast.contact - 0.13, 0.26
		local size = 1.2 * cast.big
		gather(cast, 6, 0.42, 6)
		beast(cast, "archerBat", release, function(age)
			local out = overshoot((age - 0.08) / 0.18)
			return Art.stand(cast) * CFrame.new(0, 4.8, -3.4) * REARED, size * 0.55 * out, 50 - 40 * out
		end)
		cast.at(release, function()
			local from = Art.muzzle(cast, 0, 4.4, 3.4)
			local to = v3(cast.target.X, cast.start.Y + 3.4, cast.target.Z)
			Art.shake(cast, from, 0.9, 60)
			Art.beam(cast, from - UP * 3, to - UP * 3, { width = 1.3 * cast.big, time = 0.5, grow = flight, coil = false })
			beast(cast, "archerBat", flight + 0.2, function(age)
				local t = clamp(age / flight, 0, 1)
				local burst = clamp((age - flight) / 0.2, 0, 1)
				return CFrame.lookAt(from:Lerp(to, t), to + cast.look) * REARED, size * (0.75 + 1.05 * t) * (1 - burst ^ 2), 8 + 30 * cos(age * 30)
			end)
		end)
		cast.hits(function()
			for i = 1, 3 do
				cast.at(cast.contact + (i - 1) * 0.04, tap, cast, onLine(cast, i * 0.3, (i % 2 - 0.5) * 2), 3.8, 4, true)
			end
			-- the blood flies home
			local count = math.max(3, Art.many(cast, 6))
			local kinds = {}
			for i = 1, count do
				kinds[i], kinds[count + i] = "archerBatlet", "wake"
			end
			local BACK = 0.62
			Art.show(cast, kinds, BACK, function(pieces)
				local paths = {}
				for i = 1, count do
					local side = i % 2 == 0 and 1 or -1
					local at = onLine(cast, 0.25 + 0.65 * i / count, side)
					paths[i] = { at, at + UP * (7 + i % 3 * 2.4) + cast.look:Cross(UP) * side * (6 + i % 3), side = side, late = (i - 1) * 0.02 }
				end
				return function(age)
					local home = Art.stand(cast).Position + UP * 0.6
					for i, one in ipairs(paths) do
						local t = clamp((age - 0.08 - one.late) / (BACK - 0.24), 0, 1) ^ 1.25
						local path = bezier({ one[1], one[2], home + v3(0, 7, 0) + cast.look * 6 + cast.look:Cross(UP) * one.side * 5, home })
						local shown = clamp((age - one.late) / 0.08, 0.01, 1) * clamp((1 - t) / 0.14, 0.01, 1)
						local frame = along(path, t * 0.97, one.side * 0.5 * sin(t * math.pi))
						local grown = 0.62 * cast.big * shown
						place(pieces[i], frame, v3(grown * (0.75 + 0.35 * cos(age * 34 + i)), grown * (1 - 0.5 * cos(age * 34 + i)), grown))
						place(pieces[count + i], frame * CFrame.new(0, 0, 5.4 * shown), v3(0.5, 0.5, 0.6) * shown)
					end
				end
			end)
			cast.at(cast.contact + BACK - 0.12, function()
				local foot = Art.floorOf(cast, Art.stand(cast).Position)
				Energy.ring(foot + UP * 0.4, cast.palette, { radius = 5.5 * cast.big, time = 0.45 })
				Energy.wisps(foot, cast.palette, { radius = 2.6, height = 6, count = Art.many(cast, 5), drop = 0, time = 0.5 })
			end)
		end)
	end,
}

-- Seta da Era Glacial: a snow crystal opens on the floor, the arrow strikes its heart and
-- everything is shut inside one block of ice with the arrow frozen in it.
Skills.FrostFang = {
	energy = { "ring", "impact", "glint" },
	pieces = { "archerArrow", "archerFlake", "iceEdge", "iceGlass", "ice", "lance", "wake" },
	play = function(cast)
		local LASTS = 1.15
		local radius, ground = cast.skill.Radius, Art.floorOf(cast, cast.target)
		gather(cast, 7, 0.42, 6)
		Art.show(cast, { "archerFlake" }, cast.contact + LASTS + 0.1, function(pieces)
			local total = cast.contact + LASTS + 0.1
			return function(age)
				local open = 0.45 * overshoot((age - 0.1) / 0.2) + 0.55 * overshoot((age - cast.contact) / 0.14)
				local wide = radius * 1.12 / 10 * math.max(open, 0.01) * clamp((total - age) / 0.12, 0.01, 1)
				place(pieces[1], CFrame.new(ground + UP * 0.14) * CFrame.Angles(0, 0.3 + math.max(0, cast.contact - age) * 5, 0), v3(wide, 1, wide))
			end
		end)
		cast.at(cast.contact - LOOSE, function()
			local from = Art.muzzle(cast, 0, 1, 2.5)
			local heart = ground + UP * 1
			loose(cast, from, heart, { size = 1.6 * cast.big, bend = UP * 7, light = 0, sink = 0 })
			Art.trace(cast, "wake", from:Lerp(heart, 0.35) + UP * 3.6, heart, LOOSE, 0.8)
			Energy.ring(from, cast.palette, { radius = 3, time = 0.26, normal = cast.look })
		end)
		cast.hits(function()
			local wide, tall = radius * 0.7, 4.7 * cast.big
			Art.thunder(cast, ground, 1.1)
			Art.blow(cast, ground + UP * 3, 7.5)
			Energy.ring(ground + UP * 0.6, cast.palette, { radius = radius * 1.15, time = 0.45 })
			Art.show(cast, { "iceEdge", "iceGlass", "archerArrow" }, LASTS, function(pieces)
				local frame = CFrame.new(ground - UP * 0.3) * CFrame.Angles(0, 0.7, 0)
				local stuck = CFrame.lookAt(ground + UP * 2.4, ground + UP * 1.4 + cast.look * 0.5)
				return function(age)
					local grow = overshoot(age / 0.16)
					local split = clamp((age - LASTS + 0.1) / 0.1, 0, 1)
					local shiver = age > LASTS - 0.35 and 0.02 * sin(age * 110) or 0
					local scale = v3(wide, tall, wide) * math.max(grow, 0.02) * (1 + 0.14 * split)
					place(pieces[1], frame * CFrame.Angles(0, shiver, 0), scale, split)
					place(pieces[2], frame * CFrame.Angles(0, shiver, 0), scale * 0.985, 0.5 + 0.5 * split)
					place(pieces[3], stuck, 1.75 * cast.big, split)
				end
			end)
			Art.fangs(cast, ground, radius * 0.86, 9, 6.4 * cast.big, LASTS + 0.05, "ice")
		end)
		cast.at(cast.contact + LASTS - 0.04, function() -- it breaks
			Art.shake(cast, ground, 0.6, 70)
			Energy.ring(ground + UP * 3, cast.palette, { radius = radius, time = 0.4 })
			local count = math.max(4, Art.many(cast, 10))
			Art.show(cast, table.create(count, "lance"), 0.5, function(pieces)
				local list = {}
				for i = 1, count do
					local angle = i / count * TAU
					local out = v3(sin(angle), 0, cos(angle))
					local at = ground + out * radius * 0.45 + UP * random:NextNumber(2, 7)
					list[i] = { path = bezier({ at, at + out * 6 + UP * 5, at + out * 10 - UP * 5 }), size = random:NextNumber(0.24, 0.42), spin = random:NextNumber(-12, 12) }
				end
				return function(age)
					local t = age / 0.5
					for i, one in ipairs(list) do
						place(pieces[i], CFrame.new(one.path(t)) * CFrame.Angles(one.spin * age, i, age * 9), one.size * v3(2, 1, 2) * (1 - t ^ 3) + Vector3.one * 0.01)
					end
				end
			end)
		end)
	end,
}

---------------------------------------------------------------- epic
-- Voo da Fênix: the arrow catches fire and becomes a phoenix that sets the whole line
-- alight and climbs away.
Skills.FlameEdge = {
	energy = { "ring", "impact", "flames", "cracks", "slabs" },
	pieces = { "archerPhoenix", "archerPhoenixWing", "wake", "beam" },
	play = function(cast)
		local release, flight, climb = cast.contact - LOOSE, 0.34, 0.42
		local size = 1.2 * cast.big
		gather(cast, 9, 0.55, 7)
		beast(cast, "archerPhoenix", release, function(age) -- born over the bow
			local out = overshoot((age - 0.06) / 0.2)
			return Art.stand(cast) * CFrame.new(0, 5.4, -4.4) * REARED, size * 0.42 * out, 70 - 55 * out
		end)
		cast.at(release, function()
			local from = Art.muzzle(cast, 0, 5, 4.4)
			local to = v3(cast.target.X, cast.start.Y + 5.4, cast.target.Z)
			local up = to + cast.look * 5 + UP * 22
			local rise = bezier({ to, to + cast.look * 10, up })
			Art.thunder(cast, from, 1.1)
			Energy.ring(from, cast.palette, { radius = 5.5 * cast.big, time = 0.34, normal = cast.look })
			Art.beam(cast, from - UP * 4, to - UP * 5, { width = 1.15 * cast.big, time = flight + 0.24, grow = flight * 0.8, coil = false })
			Art.show(cast, { "wake", "wake" }, flight + climb, function(pieces) -- fire falling off the wing tips
				return function(age)
					local t = age / flight
					local frame = t < 1 and CFrame.lookAt(from:Lerp(to, t), to + cast.look) or along(rise, clamp((age - flight) / climb, 0, 0.97))
					local wide = 0.6 + 0.6 * clamp(t, 0, 1)
					local out = clamp((flight + climb - age) / 0.2, 0.01, 1)
					for i, piece in ipairs(pieces) do
						place(piece, frame * CFrame.new((i * 2 - 3) * 6 * wide * size, 0, 9 * wide), v3(0.75, 0.75, 1.1) * wide * out)
					end
				end
			end)
			beast(cast, "archerPhoenix", flight + climb, function(age)
				local beat = 12 + 30 * cos(age * 19)
				if age < flight then
					local t = age / flight
					return CFrame.lookAt(from:Lerp(to, t), to + cast.look) * REARED, size * (0.55 + 1.05 * t), beat
				end
				local t = (age - flight) / climb
				return along(rise, clamp(t, 0, 0.97)) * REARED:Lerp(CFrame.identity, clamp(t * 3, 0, 1)), size * 1.6 * clamp((1 - t) / 0.3, 0, 1) ^ 0.6, beat
			end)
		end)
		cast.hits(function()
			Art.shake(cast, cast.target, 1, 90)
			for i = 1, 5 do -- the floor lights up under it
				local late = (i - 1) * 0.045
				cast.at(cast.contact + late, function()
					local at = onLine(cast, 0.14 + i * 0.165, (i % 2 - 0.5) * 3)
					local ground = Art.floorOf(cast, at)
					if i % 2 == 1 then
						tap(cast, at, 4.2, 4, true)
						Energy.cracks(ground, cast.palette, { radius = 6, time = 1.15 - late, slabs = i == 3 and Art.many(cast, 4) or 0, rocks = 0 })
					end
					Art.blaze(cast, { ground - cast.look:Cross(UP) * (i % 2 - 0.5) * 5 }, { radius = 2.2 * cast.big, height = 6.5, time = 0.95 - late, count = 3 })
				end)
			end
			Art.dread(cast, Art.floorOf(cast, cast.target), 6, 5)
		end)
	end,
}

-- Tempestade de Setas: his arrow calls a ring of thunder clouds, and arrows of lightning
-- collapse from it, two at every strike and a giant one at the end.
Skills.StormCleaver = {
	energy = { "ring", "impact", "cracks", "slabs" },
	pieces = { "archerArrow", "archerCloud", "archerBolt", "bolt1", "bolt2", "wake" },
	play = function(cast)
		local radius, ground = cast.skill.Radius, Art.floorOf(cast, cast.target)
		local HIGH = 21
		local sky = ground + UP * HIGH
		gather(cast, 6, 0.4, 6)
		cast.at(0.16, function() -- up into the sky
			local from = Art.muzzle(cast, 0, 2.6, 2)
			loose(cast, from, sky, { seconds = 0.14, size = 1.1 * cast.big, light = 0.8, sink = 0 })
			Energy.ring(from, cast.palette, { radius = 3.4, time = 0.28, normal = sky - from })
		end)
		cast.at(0.26, function()
			local life = cast.last - 0.26 + 0.42
			Art.show(cast, { "archerCloud", "archerCloud" }, life, function(pieces)
				local face = CFrame.lookAt(sky, sky + cast.look) * CFrame.Angles(rad(14), 0, 0) -- its belly turned to the caster
				return function(age)
					local open = overshoot(age / 0.2) * clamp((life - age) / 0.2, 0.01, 1)
					local lit = (age - (cast.contact - 0.26)) % cast.skill.Interval < 0.06 and 1.05 or 1
					local wide = radius / 10 * 0.96 * math.max(open, 0.02)
					place(pieces[1], face * CFrame.Angles(0, age * 1.6, 0), v3(wide, wide * 0.8 * lit, wide))
					place(pieces[2], face * CFrame.new(0, 2.6 * open, 0) * CFrame.Angles(0, 1 - age * 2.6, 0), v3(wide * 0.6, wide * 0.66 * lit, wide * 0.6))
				end
			end)
			Energy.ring(ground + UP * 0.4, cast.palette, { radius = radius, time = 0.5 })
		end)
		cast.hits(function(n)
			local final = n == cast.skill.Ticks
			for i = 1, final and 1 or math.max(1, Art.many(cast, 2)) do
				local spot = final and ground or Art.scatter(cast, ground, radius * 0.85)
				if n > 1 and i == 1 and not final then -- never all on one side
					local angle = n * 2.4
					spot = ground + v3(sin(angle), 0, cos(angle)) * radius * (0.35 + n % 3 * 0.24)
				end
				local size = (final and 1.8 or 0.9) * cast.big
				Art.fall(cast, "archerBolt", spot, { seconds = 0.12, size = size, from = UP * (HIGH - 2) + (ground - spot) * 0.3 - cast.look * 0.5, stay = final and 0.34 or 0.24, light = 0.6, done = function(at)
					local top = at + UP * (HIGH - 1) + (ground - spot) * 0.3
					if final then
						Art.thunder(cast, at, 1.6)
						Energy.cracks(at, cast.palette, { radius = radius * 0.8, time = 1.1, slabs = Art.many(cast, 7), rocks = 0 })
						Energy.ring(at + UP * 0.6, cast.palette, { radius = radius * 1.1, time = 0.45 })
						for turn = 1, 3 do -- the discharge runs outwards
							local way = v3(sin(turn * 2.1), 0, cos(turn * 2.1)) * radius * 0.9
							Art.bolt(cast, at + UP * 2, at + way + UP * 0.6, { width = 0.9, time = 0.4 })
						end
						Art.bolt(cast, top, at, { width = 2.1, time = 0.45 })
						Art.blow(cast, at + UP * 3, 8.5)
						Art.dread(cast, ground, radius, 6)
					else
						Art.shake(cast, at, 0.35, 60)
						Art.bolt(cast, top, at, { width = i == 1 and 1.15 or 0.8, time = 0.2 })
						Energy.ring(at + UP * 0.4, cast.palette, { radius = 4.6, time = 0.3 })
						if i == 1 then
							tap(cast, at + UP * 1.6, 4.6, 4)
						end
					end
				end })
			end
		end, 0.12)
	end,
}

---------------------------------------------------------------- legendary
-- Olho do Vazio: the arrow tears the sky, an eye as tall as a house opens and stares at
-- whoever looks; every blink crushes what it sees.
Skills.VoidReaper = {
	energy = { "ring", "impact", "thorns", "cracks", "slabs", "rocks" },
	pieces = { "archerArrow", "archerEye", "archerPupil", "archerLid", "archerEyeling", "whirl", "wake" },
	play = function(cast)
		local radius, ground = cast.skill.Radius, Art.floorOf(cast, cast.target)
		local size = 6 * cast.big
		local heart = ground + UP * (size + 3.4)
		local born = cast.contact - 0.16
		local life = cast.last - born + 0.5
		local shut = cast.last - born + 0.16 -- the lids close for good
		gather(cast, 9, 0.5, 7)
		cast.at(born - 0.14, function()
			local from = Art.muzzle(cast, 0, 1.2, 2.5)
			loose(cast, from, heart, { seconds = 0.14, size = 1.2 * cast.big, light = 0.9, sink = 0 })
			Energy.ring(from, cast.palette, { radius = 3.6, time = 0.28, normal = heart - from })
		end)
		cast.at(born, function()
			local small, streaks = math.max(3, Art.many(cast, 7)), math.max(4, Art.many(cast, 11))
			local kinds = { "archerEye", "archerPupil", "archerLid", "archerLid", "whirl", "whirl" }
			for i = 1, small + streaks do
				table.insert(kinds, i <= small and "archerEyeling" or "wake")
			end
			Art.show(cast, kinds, life, function(pieces)
				return function(age)
					local eye = workspace.CurrentCamera.CFrame.Position
					local gone = clamp((age - shut - 0.1) / (life - shut - 0.1), 0, 1)
					local beat = clamp(age - (cast.contact - born), 0, 100) % cast.skill.Interval -- since the last strike
					local struck = age > cast.contact - born and age < shut and math.exp(-beat * 11) or 0
					local grown = size * overshoot(age / 0.14) * (1 - gone ^ 2) + 0.01
					local gaze = CFrame.lookAt(heart, v3(eye.X, heart.Y + (eye.Y - heart.Y) * 0.7, eye.Z))
					local look = gaze * CFrame.Angles(rad(5) * sin(age * 7), rad(9) * sin(age * 4.3), 0)
					local open = overshoot((age - 0.1) / 0.16) * 46 * (1 - clamp((age - shut) / 0.1, 0, 1)) - struck * 13
					local pulse = grown * (1 + struck * 0.07)
					place(pieces[1], look, pulse)
					place(pieces[2], look, v3(pulse * (0.75 + struck * 1.7), pulse * (1 + struck * 0.12), pulse))
					place(pieces[3], gaze * CFrame.Angles(rad(math.max(open, 0)), 0, 0), pulse)
					place(pieces[4], gaze * CFrame.Angles(-rad(math.max(open, 0)) * 0.8, 0, 0) * TURNED, pulse)
					local wide = radius / 10 * overshoot(age / 0.25) * (1 - gone) + 0.01
					place(pieces[5], CFrame.new(ground + UP * 0.14) * CFrame.Angles(0, age * 5, 0), v3(wide, 1, wide))
					place(pieces[6], CFrame.new(ground + UP * 0.7) * CFrame.Angles(0, age * 8 + 1, 0), v3(wide * 0.6, 1, wide * 0.6))
					for i = 1, small do -- little eyes watch from the dark around it
						local angle = i / small * TAU + age * 0.5
						local far = size * 1.95 + sin(i * 5) * 1.1
						local at = heart + gaze.RightVector * sin(angle) * far * 1.25 + gaze.UpVector * (cos(angle) * far * 0.8 + 0.6)
						local lid = clamp((age - 0.16 - i * 0.05) / 0.1, 0, 1) * (1 - clamp((age - shut + 0.1) / 0.1, 0, 1))
						if (age * 1.3 + i * 0.37) % 1 < 0.08 then
							lid *= 0.15
						end
						local s = (1 + sin(i * 3) * 0.3) * cast.big
						place(pieces[6 + i], CFrame.lookAt(at, eye) * CFrame.Angles(0, 0, sin(i * 7) * 0.5), v3(s, s * lid + 0.01, s))
					end
					for i = 1, streaks do -- the light runs into the pupil
						local run = (age * 1.8 + i * 0.618) % 1
						local angle = i * 2.4 + math.floor(age * 1.8 + i * 0.618) * 1.9 + run * 1.3
						local far = radius * 1.1 * (1 - run) ^ 1.2 + size * 0.7
						local at = ground:Lerp(heart, run ^ 1.5) + v3(sin(angle) * far, 0.8, cos(angle) * far)
						local thick = 0.55 * sin(math.pi * run) * (1 - gone) + 0.01
						place(pieces[6 + small + i], CFrame.lookAt(at, heart), v3(thick, thick, 0.2 + 0.5 * sin(math.pi * run)))
					end
				end
			end)
		end)
		cast.hits(function(n)
			Art.shake(cast, ground, n == 1 and 1.2 or 0.45, 80)
			if n == 1 then
				Art.thunder(cast, heart, 1.2)
			end
			for i = 1, math.max(1, Art.many(cast, 3)) do
				local angle = n * 1.1 + i / 3 * TAU
				local foot = ground + v3(sin(angle), 0, cos(angle)) * radius * (0.45 + 0.2 * (n % 3))
				Energy.thorns(heart - UP * size * 0.6, foot, cast.palette, { width = 1.3 * cast.big, time = 0.26 })
				if i == 1 then
					tap(cast, foot + UP * 2, 4.6, 4)
				end
			end
			Energy.ring(ground + UP * 0.6, cast.palette, { radius = radius * (n % 2 == 0 and 0.7 or 1), time = 0.34 })
		end)
		cast.at(born + life - 0.06, function()
			Art.thunder(cast, heart, 1.5)
			Art.blow(cast, heart, 9, false)
			for i = 0, 1 do
				Energy.ring(heart, cast.palette, { radius = radius * (1 - i * 0.3), time = 0.5, normal = v3(i * 0.7, 1, i * 0.4) })
			end
			Energy.cracks(ground, cast.palette, { radius = radius * 0.8, time = 0.8, slabs = Art.many(cast, 6), rocks = Art.many(cast, 3) })
			Art.dread(cast, ground, radius, 6)
		end)
	end,
}

-- Flecha do Zênite: the arrow flies into the sky, a sun opens there as a seal, and it comes
-- back as a pillar of light with the giant arrow inside.
Skills.SolarBrand = {
	energy = { "ring", "impact", "pillar", "cracks", "slabs", "rocks", "flames" },
	pieces = { "archerArrow", "archerSunburst", "beam", "coil", "wake", "sun", "corona" },
	play = function(cast)
		local radius, ground = cast.skill.Radius, Art.floorOf(cast, cast.target)
		local HIGH = 23
		local sky = ground + UP * HIGH
		local LASTS = 0.5
		gather(cast, 9, 0.5, 7)
		cast.at(0.14, function()
			local from = Art.muzzle(cast, 0, 2.6, 2)
			loose(cast, from, sky, { seconds = 0.15, size = 1.5 * cast.big, light = 1.2, sink = 0 })
			Energy.ring(from, cast.palette, { radius = 4, time = 0.3, normal = sky - from })
		end)
		cast.at(0.24, function()
			local life = cast.contact - 0.24 + LASTS + 0.55
			local lands = cast.contact - 0.24
			Art.show(cast, { "archerSunburst", "archerSunburst", "archerSunburst", "archerArrow" }, life, function(pieces)
				local tilt = CFrame.lookAt(sky, sky + cast.look) * CFrame.Angles(rad(56), 0, 0) -- its face turned to the caster
				local giant = 2.8 * cast.big
				return function(age)
					local out = clamp((life - age) / 0.2, 0.01, 1)
					local big = 1.15 * overshoot(age / 0.2) * out + 0.01
					local shown, fade = toViewer(tilt, big * 8)
					place(pieces[1], shown * CFrame.Angles(0, age * 1.4, 0), v3(big, 1, big), fade)
					place(pieces[2], shown * CFrame.new(0, 1, 0) * CFrame.Angles(0, -age * 3, 0), v3(big * 0.55, 1, big * 0.55), fade)
					local struck = overshoot((age - lands) / 0.16)
					local wide = radius / 10 * (0.4 * overshoot(age / 0.18) + 0.65 * struck) * out + 0.01
					place(pieces[3], CFrame.new(ground + UP * 0.16) * CFrame.Angles(0, age * 0.9, 0), v3(wide, 1, wide))
					local fallen = clamp((age - lands + 0.1) / 0.1, 0, 1)
					local at = sky:Lerp(ground + UP * 0.6, fallen)
					local thin = giant * (fallen > 0 and out or 0.01)
					place(pieces[4], CFrame.lookAt(at, at - UP, cast.look), v3(thin, thin, giant))
				end
			end)
		end)
		cast.hits(function()
			Art.beam(cast, sky, ground, { width = 3.4 * cast.big, time = LASTS, grow = 0.09 })
		end, 0.09)
		cast.hits(function()
			Art.thunder(cast, ground, 2)
			Energy.pillar(ground, cast.palette, { radius = 3.6 * cast.big, height = 46, time = LASTS + 0.1 })
			Art.blow(cast, ground + UP * 4, 10)
			for i = 0, 2 do
				cast.at(cast.contact + i * 0.1, Energy.ring, ground + UP * (0.6 + i * 3), cast.palette, { radius = radius * (1.15 - i * 0.28), time = 0.5 })
			end
			Energy.cracks(ground, cast.palette, { radius = radius * 0.95, time = 1.2, slabs = Art.many(cast, 6), rocks = Art.many(cast, 3) })
			local points = {}
			for i = 1, 5 do
				local angle = i / 5 * TAU + 0.4
				points[i] = ground + v3(sin(angle), 0, cos(angle)) * radius * 0.62
			end
			Art.blaze(cast, points, { radius = 2.1, height = 6, time = 0.95, count = 3 })
			Art.dread(cast, ground, radius, 8)
		end)
	end,
}

---------------------------------------------------------------- mythic
-- Revoada de Dragões: nine dragons are born in a wheel around the bow, hunt down whoever is
-- ahead, bite, and climb together into one burning spiral.
Skills.DragonFury = {
	energy = { "ring", "impact", "flames", "cracks", "slabs" },
	pieces = { "archerDrake", "archerDrakeWing", "wake", "rune" },
	play = function(cast)
		local COUNT, CLIMB = cast.skill.Hits, 0.75
		local release = cast.contact - 0.19
		local bow = Art.stand(cast) * CFrame.new(0, 2.6, -4)
		gather(cast, 9, 0.6, 8)
		Art.gate(cast, bow.Position, 4.6 * cast.big, cast.contact + 0.12)
		local preys = Art.preys(cast, COUNT)
		local middle = Vector3.zero
		for _, prey in ipairs(preys) do
			middle += prey.at / #preys
		end
		local floor = Art.floorOf(cast, middle)
		local seen, struck = {}, 0
		for i = 1, COUNT do
			local prey = preys[(i - 1) % #preys + 1]
			local spoke = i / COUNT * TAU
			local lead = i == COUNT
			local ring = lead and v3(0, 0.6, -1) or v3(sin(spoke) * 7.4, cos(spoke) * 4.2 + 1.8, 0)
			local size = (lead and 1.15 or 0.7 + i % 3 * 0.08) * cast.big
			local late = lead and 0.03 or i % 4 * 0.012
			local to = prey.at + (prey.hit and UP * 0.6 or UP * 2)
			local again = seen[prey.model or i]
			seen[prey.model or i] = true
			local from = bow * ring
			local hunt = bezier({ from, from + (from - bow.Position) * 0.9 + cast.look * 9, to + (from - bow.Position) * 0.5 + UP * 2.5 - cast.look * 3, to })
			-- the spiral they climb in after the bite
			local turn = math.atan2(to.X - middle.X, to.Z - middle.Z) + i * 0.7
			local function spiral(t)
				local far = (4 + 5 * sin(math.pi * clamp(t, 0, 1) * 0.9)) * clamp(t * 3, 0, 1)
				local angle = turn + t * 4.2
				local on = floor + v3(sin(angle) * far, 4 + t * 15 + i % 3, cos(angle) * far)
				return to:Lerp(on, clamp(t * 3.4, 0, 1))
			end
			local hit = cast.contact - release + late
			local total = release + hit + CLIMB
			beast(cast, "archerDrake", total, function(age)
				if age < release then
					local out = overshoot((age - 0.05 - i * 0.012) / 0.16)
					return bow * CFrame.new(ring * (0.35 + 0.65 * out)) * CFrame.Angles(rad(14), 0, -spoke * 0.12 * (lead and 0 or 1)), size * 0.72 * out, 60 - 50 * out + 12 * sin(age * 30 + i)
				end
				local t = (age - release) / hit
				if t < 1 then
					return along(hunt, t ^ 1.2, sin(spoke) * 0.7), size * (0.72 + 0.4 * t), 20 + 32 * sin(age * 34 + i * 2)
				end
				t = (age - release - hit) / CLIMB
				return along(spiral, t * 0.97, -0.6), size * 1.12 * clamp((1 - t) / 0.24, 0, 1) ^ 0.7, 12 + 30 * sin(age * 22 + i * 2)
			end)
			if lead or cast.detail > 0 and i % 3 == 0 then -- light behind some of them
				Art.show(cast, { "wake" }, total, function(pieces)
					return function(age)
						local t = (age - release) / hit
						local climbing = (age - release - hit) / CLIMB
						local frame = t < 1 and along(hunt, math.max(t, 0) ^ 1.2) or along(spiral, climbing * 0.97)
						local wide = t < 0 and 0.01 or t < 1 and 1.5 * size * t + 0.01 or 1.5 * size * clamp((1 - climbing) / 0.4, 0.01, 1)
						place(pieces[1], frame * CFrame.new(0, 0, 12 * size * clamp(t, 0, 1)), v3(wide, wide, wide * 0.75))
					end
				end)
			end
			cast.at(cast.contact + late, function()
				if again then
					Energy.ring(to, cast.palette, { radius = 5, time = 0.32, normal = random:NextUnitVector() })
					return
				end
				struck += 1
				local rich = struck <= 3 -- the first ones in full, the others light
				tap(cast, to, rich and 6.4 or 5, rich and 5 or 0, true)
				if rich then
					Art.blaze(cast, { Art.floorOf(cast, to) }, { radius = 2.4, height = 7, time = 0.95, count = 3 })
				end
			end)
		end
		cast.at(release, function()
			Art.thunder(cast, bow.Position, 1.4)
			Energy.ring(bow.Position, cast.palette, { radius = 6.6 * cast.big, time = 0.34, normal = cast.look })
		end)
		cast.hits(function()
			Art.shake(cast, middle, 1.8, 90)
			Energy.ring(floor + UP * 0.6, cast.palette, { radius = 15 * cast.big, time = 0.55 })
			Energy.cracks(floor, cast.palette, { radius = 12 * cast.big, time = 1.15, slabs = Art.many(cast, 6), rocks = 0 })
			Art.dread(cast, floor, 10, 8)
		end)
	end,
}

-- Via Láctea: the sky opens in a galaxy at the end of the arena and a river of stars runs
-- to it, carrying planets, eight waves long.
Skills.CelestialEdge = {
	energy = { "ring", "impact", "glint", "comet" },
	pieces = { "archerArrow", "archerGalaxy", "archerPlanet", "archerRiver1", "archerRiver2", "archerRiver3", "archerRiver4", "star", "wake" },
	play = function(cast)
		local width, range = cast.skill.Width, cast.skill.Range
		local release = cast.contact - 0.12
		local foot = Art.floorOf(cast, cast.start)
		local bed = CFrame.lookAt(foot, foot + cast.look) * CFrame.new(0, 0, -2.6)
		local heart = foot + cast.look * (range + 9) + UP * 25
		local face = CFrame.lookAt(heart, heart + cast.look) * CFrame.Angles(rad(62), 0, rad(14)) -- turned to the caster
		gather(cast, 10, 0.55, 8)
		-- the galaxy
		local after = cast.last + 0.75
		Art.show(cast, { "archerGalaxy", "archerGalaxy" }, after - 0.12, function(pieces)
			return function(age)
				local open = overshoot((age - 0.02) / 0.3) * clamp((after - 0.12 - age) / 0.25, 0.01, 1)
				local wide = 2.7 * cast.big * math.max(open, 0.01)
				local shown, fade = toViewer(face, wide * 9)
				place(pieces[1], shown * CFrame.Angles(0, -age * 1.5, 0), wide, fade)
				place(pieces[2], shown * CFrame.new(0, 0.7, 0) * CFrame.Angles(0, 1.4 - age * 2.6, 0), wide * 0.58, fade)
			end
		end)
		cast.at(release, function()
			local from = Art.muzzle(cast, 0, 1.2, 2.5)
			Art.thunder(cast, from, 1.5)
			loose(cast, from, heart, { seconds = 0.2, size = 1.9 * cast.big, light = 1.5, sink = 0 })
			for i = 0, 1 do
				Energy.ring(from + cast.look * i * 2, cast.palette, { radius = (3.4 + i * 1.8) * cast.big, time = 0.34, normal = cast.look })
			end
			local life = cast.last - release + 0.62
			Art.show(cast, { "archerRiver1", "archerRiver2", "archerRiver3", "archerRiver4" }, life, function(pieces)
				return function(age)
					local reach = clamp(age / 0.14, 0.03, 1)
					local dry = clamp((life - age) / 0.34, 0, 1)
					local swell = 1 + 0.35 * math.exp(-((age - 0.12) % cast.skill.Interval) * 16)
					local shown = math.floor(age / 0.045) % 4 + 1
					local frame = bed * CFrame.new(0, 0, -(1 - dry) * 10)
					for i, piece in ipairs(pieces) do
						place(piece, frame, v3(width / 16 * cast.big * overshoot(dry) + 0.01, swell * dry + 0.02, reach * range / RIVER), i == shown and 0 or 1)
					end
				end
			end)
			-- what the river carries: { lane, start, seconds for the whole way, size }
			local planets = { { -0.6, 0.05, 0.85, 2.4 }, { 0.65, 0.4, 0.85, 3.1 }, { -0.4, 0.75, 0.75, 2 } }
			local stars, comets = math.max(4, Art.many(cast, 11)), Art.many(cast, 10)
			local kinds = { "archerPlanet", "archerPlanet", "archerPlanet" }
			for i = 1, stars + comets do
				table.insert(kinds, i <= stars and "star" or "wake")
			end
			Art.show(cast, kinds, life, function(pieces)
				return function(age)
					local eye = workspace.CurrentCamera.CFrame.Position
					for i, one in ipairs(planets) do
						local t = clamp((age - one[2]) / one[3], 0, 1)
						local at = bed * (riverbed(one[1], 6 + t * (range - 6)) + UP * (4.6 + sin(t * 9) * 0.6 + t * 4))
						at = at:Lerp(heart, clamp((t - 0.8) / 0.2, 0, 1) ^ 2)
						local size = one[4] * cast.big * clamp(t * 3, 0, 1) * clamp((1 - t) * 6, 0, 1) + 0.01
						place(pieces[i], CFrame.new(at) * CFrame.Angles(0.45, age * 2, i % 2 == 0 and 0.4 or -0.5), size)
					end
					for i = 1, stars do
						local run = (age * 1.5 + i * 0.618) % 1
						local lane = ((i * 0.37 + math.floor(age * 1.5 + i * 0.618) * 0.29) % 1 - 0.5) * 1.8
						local at = bed * (riverbed(lane, 3 + run * (range - 3)) + UP * (1.2 + (i % 4) * 1.5 * sin(math.pi * run)))
						local size = (0.55 + i % 3 * 0.25) * clamp(run * 7, 0, 1) * clamp((1 - run) * 5, 0, 1) * clamp((life - age) / 0.2, 0, 1) * clamp(age / 0.2, 0, 1) + 0.01
						place(pieces[3 + i], CFrame.lookAt(at, eye) * CFrame.Angles(0, 0, age * 5 + i), size)
					end
					for i = 1, comets do -- light winding around the river until the galaxy takes it in
						local run = (age * 1.25 + i * 0.618) % 1
						local function winding(t)
							local angle, wide = i / comets * TAU + t * 5, width * 0.62 * (1 - 0.75 * t ^ 3)
							return bed * v3(sin(angle) * wide, 3 + cos(angle) * wide * 0.8 + 22 * t ^ 3, -4 - (range + 1) * t)
						end
						local shown = clamp(run * 6, 0, 1) * clamp((1 - run) * 6, 0, 1) * clamp((life - age) / 0.2, 0, 1) + 0.01
						place(pieces[3 + stars + i], along(winding, run), v3(0.55 * shown, 0.55 * shown, 0.95 * shown))
					end
				end
			end)
		end)
		cast.hits(function(n)
			Art.shake(cast, cast.target, n == 1 and 1.4 or 0.4, 100)
			for i = 0, cast.detail == 1 and 1 or 0 do -- the wave breaks on two places at a time
				local share = 0.2 + ((n * 2 + i * 3) % 6) * 0.14
				local at = onLine(cast, share, ((n + i) % 3 - 1) * width * 0.26)
				if i == 0 then
					tap(cast, at + UP * 0.8, 4.8, 4)
				else
					Energy.glint(at + UP * 2, cast.palette, { size = 7, time = 0.34 })
				end
			end
			if n % 2 == 1 then
				local comet = Energy.projectile("comet", cast.palette, { size = 1.1 * cast.big })
				local side = (n % 4 - 2) * width * 0.35
				Art.shoot(comet, onLine(cast, 0.08, side) + UP * 3, onLine(cast, 1, -side) + UP * 4, 0.26, UP * 6)
			end
			if n == cast.skill.Ticks then
				Art.thunder(cast, cast.target, 1.6)
				Energy.ring(heart, cast.palette, { radius = 20 * cast.big, time = 0.6, normal = face.UpVector })
				Art.dread(cast, Art.floorOf(cast, cast.target), 9, 6)
			end
		end)
		cast.at(after - 0.24, function() -- the last light of the sky
			Energy.impact(heart, cast.palette, { size = 11, streaks = Art.many(cast, 8), glints = Art.many(cast, 5), ring = false })
		end)
	end,
}

return Skills
