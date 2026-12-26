--!optimize 2
-- The three stations, the market stalls and the trade square.
-- Shop: a shell of striped cloth under two colossal crossed blades. Forge: a smithy whose
-- furnace is a stone dragon. Guild: a small keep with winged crest and notice board.
-- Every station leaves its merchant (Market.Keepers in the plan) in sight behind the counter:
-- in front of him (|x| < 1.6) nothing hangs below y = 7.4. The lettering floats at z = 0, height `Sign`.

local Quarry = require(script.Parent.Parent:WaitForChild("Quarry"))
local Trowel = require(script.Parent:WaitForChild("Trowel"))
local Plan = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("CityPlan"))

local Market = {}

local v3, v2, rgb = Vector3.new, Vector2.new, Color3.fromRGB
local sin, cos, rad = math.sin, math.cos, math.rad
local face, line, block, grey = Quarry.face, Quarry.line, Quarry.block, Quarry.grey
local facet, beam, plate, tower, arcslab = Trowel.facet, Trowel.beam, Trowel.plate, Trowel.tower, Trowel.arcslab
local STONE, SLATE, PLASTER, WOOD, GOLD, IRON, COAT = Trowel.Stone, Trowel.Slate, Trowel.Plaster, Trowel.Wood, Trowel.Gold, Trowel.Iron, Trowel.Coat
local WHITE = Color3.new(1, 1, 1)
local BELOW = v3(0, -1000, 0)
local PI = math.pi

local STEEL = Trowel.tones(rgb(248, 250, 255), rgb(212, 220, 240), rgb(170, 180, 214), rgb(116, 120, 168), rgb(74, 74, 120))
local LEATHER = Trowel.tones(rgb(232, 142, 110), rgb(190, 86, 78), rgb(154, 62, 70), rgb(104, 42, 64), rgb(62, 28, 50))
local PAPER = Trowel.tones(rgb(255, 250, 232), rgb(250, 234, 204), rgb(238, 216, 184), rgb(192, 164, 160), rgb(130, 108, 130))
local GLASS = {
	Trowel.tones(rgb(206, 255, 250), rgb(108, 232, 230), rgb(50, 184, 200), rgb(34, 118, 164), rgb(26, 72, 120)),
	Trowel.tones(rgb(255, 214, 236), rgb(248, 122, 172), rgb(220, 66, 130), rgb(150, 38, 110), rgb(92, 26, 80)),
	Trowel.tones(rgb(236, 214, 255), rgb(182, 130, 250), rgb(136, 82, 222), rgb(88, 50, 162), rgb(56, 32, 110)),
	Trowel.tones(rgb(246, 255, 190), rgb(186, 230, 96), rgb(120, 188, 78), rgb(64, 128, 86), rgb(40, 82, 74)),
}

---------------------------------------------------------------- props
-- Sword along +Y with its guard at the origin; the blade is a flat rhomb, half lit half dark.
local function sword(s, frame, long, wide, o)
	o = o or {}
	local shape, thick, neck = s.stone, wide * 0.2, long * (o.neck or 0.8)
	local function at(x, y, z)
		return frame * v3(x, y, z)
	end
	for _, z in ipairs({ thick, -thick }) do
		for _, x in ipairs({ -wide / 2, wide / 2 }) do
			local belly = x * (o.belly or 1.12)
			local core = at(0, long / 2, -z * 9)
			local tone = (x < 0) == (z > 0) and STEEL.top or STEEL.dark
			face(shape, { at(0, 0, z), at(x * 0.84, 0, 0), at(belly, neck, 0), at(0, neck, z) }, tone, core)
			face(shape, { at(0, neck, z), at(belly, neck, 0), at(0, long, 0) }, x < 0 and STEEL.light or STEEL.mid, core)
			-- white cutting edge
			face(shape, { at(x * 0.84, 0, z * 0.06), at(belly, neck, z * 0.06), at(belly * 0.8, neck, z * 0.3), at(x * 0.66, 0, z * 0.3) }, x < 0 and WHITE or STEEL.light, core)
		end
		if o.lit then
			line(s.glow, at(0, long * 0.07, z), at(0, neck * 0.94, z), wide * 0.2, grey(0.75), at(0, long / 2, -z * 9), 0.03)
			line(s.shine, at(0, long * 0.1, z), at(0, neck * 0.86, z), wide * 0.05, WHITE, at(0, long / 2, -z * 9), 0.05)
		end
	end
	local g = wide * (o.guard or 1)
	if wide < 1 then -- a plain cross guard is enough for the small ones
		beam(shape, at(-g * 1.1, 0, 0), at(g * 1.1, 0, 0), g * 0.5, g * 0.5, GOLD, { flat = true })
	else
		shape:at(frame, function()
			plate(shape, { v2(-g * 1.5, g * 0.5), v2(-g * 0.95, 0.1 * g), v2(0, g * 0.42), v2(g * 0.95, 0.1 * g), v2(g * 1.5, g * 0.5), v2(g * 1.15, -g * 0.36), v2(g * 0.4, -g * 0.24), v2(0, -g * 0.5), v2(-g * 0.4, -g * 0.24), v2(-g * 1.15, -g * 0.36) }, -g * 0.3, g * 0.3, GOLD)
		end)
	end
	local grip = long * (o.grip or 0.2)
	beam(shape, at(0, -g * 0.3, 0), at(0, -grip, 0), g * 0.36, g * 0.32, LEATHER, { sides = 6, open = true })
	beam(shape, at(0, -grip, 0), at(0, -grip - g * 0.3, 0), g * 0.36, g * 0.62, GOLD, { sides = 6 })
	beam(shape, at(0, -grip - g * 0.3, 0), at(0, -grip - g * 0.75, 0), g * 0.62, g * 0.1, GOLD, { sides = 6 })
end

-- Round bottle, its liquid in hard bands. `kind` picks shape and colour.
local function potion(s, at, size, kind)
	local tone = GLASS[(kind - 1) % #GLASS + 1]
	local fat = kind % 3 == 0 and { { 0, 0.2 }, { 0.1, 0.5 }, { 0.75, 0.16 } } or kind % 3 == 1 and { { 0, 0.28 }, { 0.22, 0.46 }, { 0.5, 0.42 }, { 0.72, 0.15 } } or { { 0, 0.26 }, { 0.1, 0.32 }, { 0.68, 0.28 }, { 0.8, 0.14 } }
	local rings = {}
	for i, r in ipairs(fat) do
		rings[i] = { r[1] * size, r[2] * size }
	end
	local top = rings[#rings][1]
	s.stone:at(CFrame.new(at) * CFrame.Angles(0, kind * 0.7, 0), function(shape)
		tower(shape, rings, { sides = 5, tones = tone })
		tower(shape, { { top, 0.14 * size }, { top + 0.2 * size, 0.13 * size }, { top + 0.22 * size, 0.2 * size }, { top + 0.3 * size, 0.18 * size } }, { sides = 5, tones = PAPER })
		tower(shape, { { top + 0.28 * size, 0.12 * size }, { top + 0.46 * size, 0.15 * size } }, { sides = 5, tones = WOOD, top = true })
	end)
	local far = at + v3(-0.16, 0.24, 0.42) * size
	line(s.shine, far, far + v3(-0.02, 0.24, -0.03) * size, 0.09 * size, WHITE, at + v3(0, 0.3 * size, 0), 0.04)
end

local function barrel(shape, frame, r, h)
	shape:at(frame, function()
		tower(shape, { { 0, r * 0.8 }, { h * 0.3, r }, { h * 0.7, r }, { h, r * 0.82 } }, { sides = 8, tones = WOOD })
		for _, y in ipairs({ 0.14, 0.76 }) do
			Trowel.band(shape, h * y, h * (y + 0.12), r * 0.98, r * 1.02, { sides = 8, tones = IRON, lip = 0.08 })
		end
		Trowel.band(shape, h * 0.94, h * 1.03, r * 0.88, r * 0.88, { sides = 8, tones = WOOD, lip = 0.06 })
	end)
end

local function crate(shape, frame, w, h)
	shape:at(frame, function()
		block(shape, Quarry.rectangle(w * 0.92, w * 0.92), 0, h - 0.12, { tones = WOOD, bevel = 0.1, top = WOOD.black })
		for _, y in ipairs({ 0.02, h - 0.34 }) do
			for i = 0, 3 do
				shape:at(CFrame.Angles(0, i * PI / 2, 0), function()
					beam(shape, v3(-w / 2 - 0.1, y + 0.17, w / 2), v3(w / 2 + 0.1, y + 0.17, w / 2), 0.3, 0.3, WOOD, { flat = true })
				end)
			end
		end
	end)
end

-- Crested shield on XY, `size` wide, in the coat colour of the copy or in the tones `plain`;
-- `star` lights a crystal star on it.
local SHIELD = { v2(0, -0.72), v2(0.3, -0.42), v2(0.5, 0.02), v2(0.52, 0.46), v2(0.24, 0.4), v2(0, 0.56), v2(-0.24, 0.4), v2(-0.52, 0.46), v2(-0.5, 0.02), v2(-0.3, -0.42) }
local function shield(s, frame, size, o)
	o = o or {}
	local function scaled(k)
		local list = {}
		for i, p in ipairs(SHIELD) do
			list[i] = p * size * k
		end
		return list
	end
	s.stone:at(frame, function()
		plate(s.stone, scaled(1), -0.08 * size, 0.06 * size, GOLD)
	end)
	-- two halves, one in the light
	local inner, core = scaled(0.8), frame * v3(0, 0, -size)
	local function on(p, z)
		return frame * v3(p.X, p.Y, z)
	end
	local ridge = 0.16 * size
	for i = 1, #inner do
		local a, b = inner[i], inner[i % #inner + 1]
		local left = a.X + b.X < 0
		face(o.plain and s.stone or s.coat, { frame * v3(0, 0, ridge), on(a, 0.08 * size), on(b, 0.08 * size) }, left and ((o.plain or COAT).top) or ((o.plain or COAT).mid), core)
	end
	if o.star then
		for k = 0, 3 do
			local a = k * PI / 2
			local out, side = v3(sin(a), cos(a), 0), v3(cos(a), -sin(a), 0)
			local reach = (k == 2 and 0.46 or k == 0 and 0.36 or 0.3) * size
			for way = -1, 1, 2 do
				face(s.glow, { frame * v3(0, 0, ridge * 1.5), frame * ((out + side * way) * 0.075 * size + v3(0, 0, ridge * 1.25)), frame * (out * reach + v3(0, 0, ridge * 1.1)) }, grey(way < 0 and 0.95 or 0.5), core)
			end
		end
	end
end

-- Cup with two handles.
local function trophy(s, at, size)
	s.stone:at(CFrame.new(at), function(shape)
		block(shape, Quarry.rectangle(0.9 * size, 0.9 * size), 0, 0.34 * size, { tones = SLATE, bevel = 0.08 * size })
		tower(shape, { { 0.3 * size, 0.36 * size }, { 0.46 * size, 0.12 * size }, { 0.72 * size, 0.1 * size }, { 0.92 * size, 0.34 * size }, { 1.5 * size, 0.52 * size }, { 1.58 * size, 0.6 * size }, { 1.66 * size, 0.56 * size } }, { sides = 8, tones = GOLD })
		face(shape, Trowel.ring(8, 0.5 * size, 1.52 * size), GOLD.black, BELOW)
		for _, side in ipairs({ -1, 1 }) do
			local before
			for i = 0, 4 do
				local a = rad(-70 + i * 38)
				local p = v3(side * (0.46 + cos(a) * 0.34), 1.16 + sin(a) * 0.32, 0) * size
				if before then
					beam(shape, before, p, 0.11 * size, 0.11 * size, GOLD, { flat = true, open = true })
				end
				before = p
			end
		end
	end)
end

-- Long two-tailed flag blowing to one side of the point at the top of its pole.
local function pennant(s, at, way)
	local before
	for i = 0, 4 do
		local x, wave = way * i * 1.05, sin(i * 1.5) * 0.36
		local tall = 1.75 - i * 0.12
		local now = { at + v3(x, wave * 0.6, wave), at + v3(x, wave * 0.6 - tall, wave) }
		if i == 4 then
			now[3] = at + v3(x - way * 1, wave * 0.6 - tall / 2, wave)
		end
		if before then
			local color = i % 2 == 0 and COAT.top or COAT.mid
			local list = now[3] and { before[1], now[1], now[3], now[2], before[2] } or { before[1], now[1], now[2], before[2] }
			for _, z in ipairs({ 9, -9 }) do
				face(s.coat, list, z > 0 and color or COAT.dark, before[1] - v3(0, 0, z))
				face(s.stone, { before[1] + v3(0, 0, z / 300), now[1] + v3(0, 0, z / 300), now[1] + v3(0, -0.28, z / 300), before[1] + v3(0, -0.28, z / 300) }, GOLD.top, before[1] - v3(0, 0, z))
			end
		end
		before = now
	end
end

---------------------------------------------------------------- striped cloth
-- Shell of cloth: o = { y (top), rim (height of its edge), rx, rz, z, from, to = degrees around the
-- top (0 = right, 90 = front), stripes, bend = how round (below 1 swoops like a tent), drop = scallops }
local function shell(s, o)
	local n, rows = o.stripes, o.rows or 4
	local z0, core = o.z or 0, v3(0, o.rim - 3, o.z or 0)
	local function at(i, t)
		local a = rad(o.from + (o.to - o.from) * i / n)
		local reach = sin(t * PI / 2) ^ (o.bend or 1)
		-- each stripe is blown up a little between its seams
		return v3(cos(a) * o.rx * reach, o.y - (o.y - o.rim) * (1 - cos(t * PI / 2)) ^ (o.fall or 1), z0 + sin(a) * o.rz * reach)
	end
	local first = o.open or 0
	for i = 1, n do
		local colored = i % 2 == 1
		local target, tone = colored and s.coat or s.stone, colored and COAT or PLASTER
		for r = 1, rows do
			local t0, t1 = first + (1 - first) * (r - 1) / rows, first + (1 - first) * r / rows
			local a, b, c, d = at(i - 1, t0), at(i, t0), at(i, t1), at(i - 1, t1)
			local belly = (c + d) / 2
			local out = v3(belly.X, 0, belly.Z - z0)
			belly += (out.Magnitude > 0.01 and out.Unit or Vector3.zero) * 0.16 + v3(0, 0.12, 0)
			if (a - b).Magnitude < 0.02 then
				facet(target, { a, belly, c }, core, tone)
				facet(target, { a, d, belly }, core, tone)
			else
				local top = (a + b) / 2 + (r > 1 and (belly - (c + d) / 2) or Vector3.zero)
				facet(target, { a, d, belly, top }, core, tone)
				facet(target, { top, belly, c, b }, core, tone)
			end
			face(s.stone, { a, b, c, d }, r < 3 and rgb(84, 62, 104) or rgb(118, 90, 124), core, true)
		end
		-- scallops hang from the edge, a gold cord runs above them
		local a, b = at(i - 1, 1), at(i, 1)
		local along = (b - a)
		local out = v3((a.X + b.X) / 2, 0, (a.Z + b.Z) / 2 - z0).Unit * 0.12
		local drop, list = o.drop or 0.9, { a + out }
		for k = 1, 4 do
			list[k + 1] = a + along * ((k - 0.5) / 4) + out - v3(0, drop * (0.55 + 0.45 * sin((k - 0.5) / 4 * PI)), 0)
		end
		table.insert(list, b + out)
		local inside = v3(0, a.Y, z0)
		local hem = {}
		for k, p in ipairs(list) do
			hem[k] = p - v3(0, 0.16, 0) + out * 0.4
		end
		face(target, list, colored and COAT.mid or PLASTER.mid, inside)
		face(target, list, colored and COAT.black or PLASTER.dark, inside, true)
		beam(s.stone, a + out, b + out, 0.24, 0.24, GOLD, { sides = 5, open = true })
	end
	return at
end

---------------------------------------------------------------- counter
-- Bowed counter over the solid of the plan (11 x 3 x 2.4), its ends swing back.
local function counter(shape, half, foot, lid, height)
	local function outline(reach, front, back)
		local list = {}
		for i = 0, 8 do
			local x = (i / 4 - 1) * reach
			list[i + 1] = v2(x, front - 1.3 * math.abs(x / 6) ^ 2)
		end
		for i = 0, 4 do
			local x = (1 - i / 2) * reach
			table.insert(list, v2(x, back - 0.9 * math.abs(x / 6) ^ 2))
		end
		return list
	end
	block(shape, outline(half + 0.1, 1.42, -1), -0.2, 0.5, { tones = STONE, bevel = 0.16 })
	block(shape, outline(half, 1.2, -0.8), 0.4, height - 0.3, { tones = foot, bevel = 0.05, foot = 0.95 })
	block(shape, outline(half + 0.35, 1.6, -1), height - 0.42, height, { tones = lid, bevel = 0.14, bottom = true })
	-- depth of the front at x
	return function(x, y)
		return v3(x, y, 1.24 - 1.3 * math.abs(x / 6) ^ 2)
	end
end

-- Row of lozenges framed in gold along the front of a counter.
local function lozenges(shape, target, front, step, count, color)
	for i = -count, count do
		if color(i) then
			local at = front(i * step, 1.5)
			local core = at - v3(0, 0, 9)
			local function ring(w, h, z)
				return { at + v3(0, -h, z), at + v3(w, 0, z), at + v3(0, h, z), at + v3(-w, 0, z) }
			end
			face(shape, ring(0.66, 0.98, 0.14), GOLD.top, core)
			face(shape, { at + v3(-0.66, 0, 0.15), at + v3(0, 0.98, 0.15), at + v3(0, 0.78, 0.15) }, GOLD.light, core)
			face(target, ring(0.5, 0.78, 0.17), color(i), core)
			line(target, at + v3(-0.42, 0, 0.17), at + v3(0, 0.66, 0.17), 0.12, WHITE, core, 0.02)
		end
	end
end

---------------------------------------------------------------- shop
Quarry.define("townShop", function(s)
	local shape = s.stone
	-- house behind: leaning walls, tiled roof
	local wall = Trowel.wall(s, { y0 = 0, y1 = 10.3, w0 = 10.8, d0 = 4, w1 = 12.4, d1 = 4.8, z = -6.1, post = 0.95, shadow = 0.7 })
	for _, side in ipairs({ -1, 1 }) do
		for i, c in ipairs({ { 1.9, 0, 2.2 }, { 1.6, 2, 3.8 }, { 1.4, 3.6, 5.2 } }) do
			block(shape, Quarry.rectangle(c[1], c[1] * 1.1, side * (5.5 + i * 0.05), -4.1), c[2], c[3], { tones = STONE, bevel = 0.2, slope = v2(side * 0.05, 0.06) })
		end
	end
	Trowel.roof(s, { y = 10.2, height = 6.4, w = 12.2, d = 4.9, z = -6.1, along = "x", ridge = 6.4, over = 1.5, lift = 1.7, curve = 1.5, rows = 4, tile = 1.9, seed = 2 })
	for _, side in ipairs({ -1, 1 }) do
		Trowel.finial(shape, CFrame.new(side * 3.4, 16.7, -6.1) * CFrame.Angles(0, 0, -side * 0.3), 2.6)
	end
	local panes = { stone = shape, glow = s.paint }
	for _, side in ipairs({ "left", "right" }) do
		Trowel.window(panes, wall(side, 0, 5.6), 2, 3)
		Trowel.bricks(shape, wall(side, 0.4, 0.8), 5, 7)
	end
	Trowel.door(s, wall("back", 1.6, 0.1), 2.8, 5)
	Trowel.window(panes, wall("back", -2.6, 3), 2.3, 3)
	Trowel.bricks(shape, wall("back", -3.2, 0.7), 4, 3)
	Trowel.bricks(shape, wall("back", 4.4, 5.6), 5, 13)
	for _, way in ipairs({ -1, 1 }) do
		beam(shape, wall("back", way * 5.2, 6) * v3(0, 0, 0.1), wall("back", way * 2.4, 10) * v3(0, 0, 0.1), 0.5, 0.5, WOOD, { flat = true, open = true })
	end

	-- shell of cloth over the counter on two carved posts
	local cloth = shell(s, { y = 11.2, rim = 8, rx = 7.6, rz = 6.6, z = -3.9, from = 0, to = 180, stripes = 11, bend = 0.86, drop = 0.75 })
	for _, side in ipairs({ -1, 1 }) do
		local top = cloth(side < 0 and 8.4 or 2.6, 1)
		local foot = v3(side * 6, 0, 0.4)
		shape:at(CFrame.new(foot), function()
			block(shape, Quarry.rectangle(1.5, 1.5), -0.2, 1.5, { tones = STONE, bevel = 0.2, foot = 1.12 })
		end)
		beam(shape, foot + v3(0, 1.4, 0), foot + v3(side * -0.1, 4.6, 0.3), 0.95, 0.66, WOOD)
		beam(shape, foot + v3(side * -0.1, 4.6, 0.3), top + v3(0, 0.1, -0.2), 0.66, 0.9, WOOD)
		beam(shape, foot + v3(side * -0.1, 4.35, 0.3), foot + v3(side * -0.1, 4.95, 0.33), 1.05, 1.05, GOLD, { sides = 6 })
		Trowel.lamp(s, CFrame.new(top + v3(side * 0.3, -2.9, 0.35)), 0.9, { hang = 0.7 })
	end

	-- the great sign: crossed blades behind a carved board
	for _, side in ipairs({ -1, 1 }) do
		sword(s, CFrame.new(side * 4.6, 12.4, side < 0 and -3.1 or -2.45) * CFrame.Angles(0, 0, side * rad(39)), 14.6, 2.9, { lit = true, grip = 0.16, belly = 1.3, neck = 0.78, guard = 0.95 })
	end
	shape:at(CFrame.new(0, 11.6, -1.95), function()
		plate(shape, { v2(-4.4, 0.5), v2(-4.9, 1.7), v2(-3.4, 1.25), v2(-1.4, 1.5), v2(0, 1.9), v2(1.4, 1.5), v2(3.4, 1.25), v2(4.9, 1.7), v2(4.4, 0.5), v2(4.9, -1), v2(3, -0.95), v2(1, -1.2), v2(0, -1.5), v2(-1, -1.2), v2(-3, -0.95), v2(-4.9, -1) }, -0.3, 0.16, GOLD)
		plate(shape, { v2(-4, 0.4), v2(-4.3, 1.2), v2(-3.3, 0.9), v2(-1.4, 1.12), v2(0, 1.42), v2(1.4, 1.12), v2(3.3, 0.9), v2(4.3, 1.2), v2(4, 0.4), v2(4.3, -0.6), v2(3, -0.6), v2(1, -0.84), v2(0, -1.08), v2(-1, -0.84), v2(-3, -0.6), v2(-4.3, -0.6) }, 0, 0.3, WOOD)
	end)

	-- a curtain behind the merchant, the arsenal beside it
	beam(shape, v3(-2, 7.8, -3.75), v3(2, 7.8, -3.75), 0.3, 0.3, GOLD, { sides = 6 })
	Trowel.cloth(s.coat, CFrame.new(0, 7.7, -3.7), 3.7, 7.5, { folds = 4, trim = shape, tail = "flat", depth = 0.16 })
	for _, x in ipairs({ -3.6, 3.6 }) do
		local left = x < 0
		block(shape, Quarry.rectangle(3.2, 0.5, x, -3.9), 1, 7.4, { tones = WOOD, bevel = 0.05, side = WOOD.dark })
		if left then
			for k, y in ipairs({ 3.1, 5.1 }) do
				beam(shape, v3(x - 1.75, y, -3.3), v3(x + 1.75, y, -3.3), 0.34, 0.34, WOOD)
				for i = 0, 2 do
					potion(s, v3(x - 1.05 + i * 1.05, y + 0.16, -3.2), 1.45 + (i + k) % 2 * 0.25, i * 2 + k)
				end
			end
		else
			beam(shape, v3(x - 1.75, 6.9, -3.35), v3(x + 1.75, 6.9, -3.35), 0.4, 0.4, GOLD)
			for i = -1, 1 do
				sword(s, CFrame.new(x + i * 1.05, 6.3, -3.35) * CFrame.Angles(0, 0, PI), 3.6 + (i % 2) * 0.4, 0.58, { guard = 1.05, grip = 0.24 })
			end
		end
	end
	shield(s, CFrame.new(-3.6, 8.3, -3.35), 1.9)
	shield(s, CFrame.new(3.6, 8.5, -3.35), 1.9)

	-- counter
	local front = counter(shape, 4.9, WOOD, STONE, 3)
	lozenges(shape, shape, front, 1.35, 3, function(i)
		return i ~= 0 and (i % 2 == 0 and GLASS[1].mid or GLASS[2].mid)
	end)
	Trowel.cloth(s.coat, CFrame.new(0, 3.06, 1.72), 2, 2.4, { folds = 2, trim = shape, depth = 0.08 })
	shield(s, CFrame.new(0, 2, 1.95), 1, { plain = GOLD, star = true })
	potion(s, v3(-3.9, 3, 0), 1.5, 2)
	potion(s, v3(-3.1, 3, 0.5), 1.15, 1)
	potion(s, v3(-4.5, 3, 0.4), 1, 3)
	shape:at(CFrame.new(3.4, 3.05, 0.2) * CFrame.Angles(0, -0.35, 0), function()
		-- open chest of coins
		block(shape, Quarry.rectangle(1.9, 1.2), 0, 0.8, { tones = WOOD, bevel = 0.08, foot = 0.92, top = WOOD.black })
		Quarry.boulder({ stone = shape, glow = s.glow }, 3, 7, { { 1.3, 0.3 }, { 1.05, 0.66 }, { 0.6, 0.78 } }, v3(1.15, 1, 0.7), 0, Trowel.tones(GOLD.light, GOLD.light, rgb(246, 204, 108), GOLD.top, GOLD.mid))
		shape:at(CFrame.new(0, 0.8, -0.62) * CFrame.Angles(-0.5, 0, 0), function()
			block(shape, Quarry.rectangle(1.95, 0.4), 0, 1, { tones = WOOD, bevel = 0.18 })
		end)
		for _, x in ipairs({ -0.7, 0.7 }) do
			beam(shape, v3(x, 0.02, 0.62), v3(x, 0.8, 0.66), 0.2, 0.2, GOLD, { flat = true, open = true })
		end
	end)
	-- spears and shields for sale at both ends
	barrel(shape, CFrame.new(-7, 0, -1.8), 1, 2.4)
	for i, lean in ipairs({ -0.16, 0.05, 0.2 }) do
		local frame = CFrame.new(-7 + (i - 2) * 0.4, 1.4, -1.8 + (i % 2) * 0.3) * CFrame.Angles(0.06 * i, 0, -lean)
		beam(shape, frame * v3(0, 0, 0), frame * v3(0, 5.4, 0), 0.2, 0.18, WOOD, { flat = true, open = true })
		sword(s, frame * CFrame.new(0, 5.5, 0), 1.7, 0.6, { guard = 0.5, grip = 0.02, neck = 0.4, belly = 1.5 })
	end
	shield(s, CFrame.new(7.1, 1.7, -1.3) * CFrame.Angles(-0.22, 0.35, 0.08), 2.7, { star = true })
	crate(shape, CFrame.new(7.2, 0, -3.1) * CFrame.Angles(0, 0.3, 0), 1.9, 1.7)
end)

---------------------------------------------------------------- forge
local BONE = Trowel.tones(rgb(255, 248, 228), rgb(246, 226, 194), rgb(220, 194, 176), rgb(156, 132, 156), rgb(98, 80, 120))

-- Tongue of fire, flat, foot at (x, y).
local function flame(shape, x, y, z, w, h, sway, color)
	local list = { v3(x, y, z) }
	for _, p in ipairs({ { 0.5, 0 }, { 0.56, 0.24 }, { 0.36, 0.44 }, { 0.34, 0.66 }, { 0.12, 0.6 }, { sway, 1 }, { -0.14, 0.56 }, { -0.32, 0.7 }, { -0.38, 0.4 }, { -0.56, 0.22 }, { -0.5, 0 } }) do
		table.insert(list, v3(x + p[1] * w, y + p[2] * h, z))
	end
	face(shape, list, color, v3(x, y, z - 9))
end

Quarry.define("townForge", function(s)
	local shape = s.stone
	local glowing = Trowel.tones(WHITE, grey(0.9), grey(0.72), grey(0.5), grey(0.3))
	-- smithy behind the head
	local wall = Trowel.wall(s, { y0 = 0, y1 = 7.6, w0 = 15, d0 = 4, w1 = 16.4, d1 = 4.6, z = -6.3, tones = STONE, post = 1, shadow = 0.7 })
	Trowel.roof(s, { y = 7.5, height = 5.6, w = 16.2, d = 4.7, z = -6.3, along = "x", ridge = 9.5, over = 1.4, lift = 1.7, curve = 1.5, rows = 4, tile = 2, seed = 9 })
	for _, side in ipairs({ -1, 1 }) do
		Trowel.finial(shape, CFrame.new(side * 4.9, 13, -6.3) * CFrame.Angles(0, 0, -side * 0.35), 2.4)
		Trowel.window(s, wall("front", side * 6.5, 2.7), 1.5, 2.9, { frame = SLATE })
		Trowel.window(s, wall(side < 0 and "left" or "right", 0, 2.6), 1.7, 3, { frame = SLATE })
	end
	Trowel.bricks(shape, wall("back", 5.4, 0.8), 5, 4)
	Trowel.bricks(shape, wall("back", -4.6, 0.8), 5, 5)
	Trowel.door(s, wall("back", 0, 0.1), 3, 5, { frame = SLATE })
	for _, way in ipairs({ -1, 1 }) do
		Trowel.window(s, wall("back", way * 4.8, 3.2), 1.9, 2.6, { frame = SLATE })
		beam(shape, wall("back", way * 7.2, 4) * v3(0, 0, 0.1), wall("back", way * 3.4, 7.4) * v3(0, 0, 0.1), 0.55, 0.55, WOOD, { flat = true, open = true })
	end

	-- the head: sections from the nose back to the neck; { z, ridge y, brow x, y, cheek x, y, lip x, y }
	local rows = {}
	for i, c in ipairs({
		{ 2.9, 9.3, 0.9, 9.3, 1.5, 8.7, 1.5, 8.3 },
		{ 2.2, 10.3, 1.5, 10.5, 2.5, 9.4, 2.4, 8 },
		{ 0.9, 10.2, 1.6, 10.1, 2.8, 9.1, 2.8, 8.2 },
		{ -1, 10.7, 1.6, 10.6, 2.9, 9.3, 3.1, 8.2 },
		{ -2.5, 11.5, 2, 11.4, 4.3, 9.7, 4.4, 7.8 },
		{ -3.5, 12.6, 3.6, 13.2, 5.4, 10.5, 5.2, 7.2 },
		{ -5.4, 13.6, 3.6, 13.5, 6.1, 10.4, 5.9, 5.6 },
		{ -7.8, 13, 2.8, 12.6, 5.2, 9.6, 5.6, 5 },
	}) do
		rows[i] = {
			v3(-c[7], c[8], c[1]), v3(-c[5], c[6], c[1]), v3(-c[3], c[4], c[1]), v3(0, c[2], c[1]),
			v3(c[3], c[4], c[1]), v3(c[5], c[6], c[1]), v3(c[7], c[8], c[1]),
		}
	end
	for r = 1, #rows - 1 do
		local a, b = rows[r], rows[r + 1]
		local core = (a[4] + b[4]) / 2 - v3(0, 2.2, 0)
		for k = 1, 6 do
			facet(shape, { a[k], a[k + 1], b[k + 1], b[k] }, core, SLATE)
		end
		face(shape, { a[1], a[7], b[7], b[1] }, r < 5 and LEATHER.dark or rgb(120, 40, 50), core + v3(0, 5, 0))
		for _, k in ipairs({ 1, 3, 5, 7 }) do -- chipped bright edges
			line(shape, a[k], b[k], (k == 3 or k == 5) and 0.3 or 0.22, SLATE.light, core, 0.05)
		end
	end
	facet(shape, rows[1], v3(0, 9, 0), SLATE)
	face(shape, rows[#rows], SLATE.dark, v3(0, 9, 0))
	for _, side in ipairs({ -1, 1 }) do
		local function at(x, y, z)
			return v3(side * x, y, z)
		end
		-- nostril and scales of the snout
		face(s.glow, { at(0.7, 9.75, 2.62), at(1.35, 9.9, 2.44), at(1.3, 9.3, 2.72) }, grey(0.8), v3(0, 9, 0))
		beam(shape, at(0.45, 10.2, 2.3), at(1.6, 10.75, 2), 0.42, 0.5, SLATE)
		-- eye in the shadow of a heavy brow
		local socket = v3(0, 10, -4)
		face(shape, { at(2.2, 10.9, -2.25), at(4.35, 11.15, -2.72), at(4.6, 10.2, -2.55), at(3.1, 9.9, -2) }, IRON.black, socket)
		face(s.glow, { at(2.55, 10.75, -1.95), at(4.2, 11.05, -2.45), at(4.05, 10.4, -2.3), at(3.2, 10.15, -1.95) }, grey(1), socket)
		face(s.paint, { at(3.1, 10.75, -1.95), at(3.75, 10.9, -2.2), at(3.65, 10.45, -2.12), at(3.3, 10.35, -1.95) }, rgb(255, 232, 140), socket)
		beam(shape, at(1.7, 11.1, -1.6), at(4.6, 12.3, -2.7), 0.75, 1.25, SLATE)
		beam(shape, at(4.6, 12.3, -2.7), at(6.2, 13.7, -3.6), 1.25, 0.05, SLATE)
		beam(shape, at(1.8, 11.55, -1.35), at(4.6, 12.95, -2.5), 0.24, 0.3, GOLD, { flat = true })
		-- the horn sweeps back, out and up
		local before
		for i, p in ipairs({ { 3, 12.6, -4.4, 2.3 }, { 4.7, 14.2, -5.4, 1.9 }, { 6.4, 15.9, -5.7, 1.45 }, { 7, 17.9, -5.2, 0.95 }, { 6.5, 19.9, -4.2, 0.05 } }) do
			local now = at(p[1], p[2], p[3])
			if before then
				beam(shape, before[1], now, before[2], p[4], i == 2 and GOLD or BONE, { sides = 6, open = i > 2 })
			end
			before = { now, p[4] }
		end
		-- fins of the cheek
		for i, c in ipairs({ { 5.3, 11, -4.2, 8.6, 12.4, -5.6, 1.5 }, { 5.6, 9.2, -4.2, 9, 9.9, -5.4, 1.4 }, { 5.3, 7.6, -4, 7.8, 7.4, -4.6, 1.1 } }) do
			beam(shape, at(c[1], c[2], c[3]), at(c[4], c[5], c[6]), c[7], 0.05, i == 2 and GOLD or SLATE)
		end
		-- fangs of the upper jaw
		for i, c in ipairs({ { 1.9, 8.1, 2.1, 2, 0.75 }, { 2.7, 8.25, 1, 1.05, 0.55 }, { 2.85, 8.25, -0.1, 0.95, 0.5 }, { 3.1, 8.2, -1.2, 1.1, 0.55 }, { 4, 8, -2.3, 1.5, 0.7 } }) do
			beam(shape, at(c[1], c[2], c[3]), at(c[1] - (i == 1 and 0.1 or 0.18), c[2] - c[4], c[3] + 0.12), c[5], 0.03, BONE, { sides = 5 })
		end
		-- jaw: hinge pillar and the lower arm that ends beside the counter
		block(shape, Quarry.rectangle(2.6, 2.6, side * 5.3, -4.3), -0.2, 7.6, { tones = SLATE, bevel = 0.3, foot = 1.14, side = side > 0 and SLATE.dark or nil })
		-- forearm that ends in a paw beside the counter
		beam(shape, at(5.5, 3.2, -4), at(6.1, 1.9, -1.1), 2.5, 1.7, SLATE)
		beam(shape, at(6.1, 1.9, -1.1), at(5.7, 0.9, 1), 1.6, 1.5, SLATE)
		beam(shape, at(6.05, 2.02, -1.35), at(6.08, 1.7, -0.72), 2, 1.95, GOLD, { sides = 6 })
		beam(shape, at(6.2, 2.9, -2.4), at(6.9, 4.2, -3.2), 0.8, 0.04, GOLD, { sides = 4 })
		for i = -1, 1 do
			local knuckle, tip = at(5.7 + i * 0.62, 1.05, 1.5), at(5.75 + i * 0.86, 0.42, 2.3 - math.abs(i) * 0.25)
			beam(shape, at(5.7 + i * 0.4, 0.9, 0.5), knuckle, 0.75, 0.82, SLATE)
			beam(shape, knuckle, tip, 0.8, 0.5, SLATE)
			beam(shape, tip, tip + v3(side * i * 0.12, -0.36, 0.62), 0.42, 0.03, BONE, { sides = 5 })
		end
		-- fangs of the lower jaw and veins of fire in the hinge
		for _, c in ipairs({ { 4.3, 3.2, -3.2, 1.5, 0.7 }, { 4.15, 3, -2.5, 1.1, 0.55 } }) do
			beam(shape, at(c[1], c[2] - 0.8, c[3]), at(c[1] - 0.1, c[2] + c[4], c[3] + 0.1), c[5], 0.03, BONE, { sides = 5 })
		end
		for _, vein in ipairs({
			{ v3(5.2, 7.2, -2.95), v3(5.7, 6.3, -2.92), v3(5.3, 5.4, -2.88), v3(5.8, 4.3, -2.84) },
			{ v3(5.6, 6.35, -2.9), v3(6.2, 5.9, -2.9), v3(6.3, 5.2, -2.86) },
		}) do
			local list = {}
			for i, p in ipairs(vein) do
				list[i] = at(p.X, p.Y, p.Z)
			end
			Quarry.crack(s.glow, list, 0.34, grey(0.75), Vector3.zAxis)
		end
		-- chain with a lamp under the cheek
		Trowel.lamp(s, CFrame.new(side * 7.9, 4.4, -2.7), 0.9, { hang = 1.2, tones = IRON })
	end
	-- crest of spikes along the head
	for i, c in ipairs({ { 10.6, 0.2, 1 }, { 11.3, -2, 1.3 }, { 13, -3.8, 1.9 }, { 13.4, -5.8, 2.2 } }) do
		beam(shape, v3(0, c[1] - 0.3, c[2]), v3(0, c[1] + c[3], c[2] - c[3] * 0.7), 0.75 + i * 0.12, 0.04, GOLD, { sides = 4 })
	end

	-- fire in the throat
	face(shape, { v3(-4.3, 0, -4), v3(4.3, 0, -4), v3(4.3, 8, -4), v3(-4.3, 8, -4) }, rgb(96, 28, 46), v3(0, 4, -9))
	for _, c in ipairs({ { -2.9, 2.6, 5.8, -0.2 }, { -1, 3, 7.4, 0.1 }, { 1.4, 3.2, 6.9, -0.1 }, { 3.1, 2.4, 5.5, 0.24 } }) do
		flame(s.glow, c[1], 0, -3.9, c[2] * 1.25, c[3], c[4], grey(0.55))
		flame(s.glow, c[1] + 0.1, 0, -3.82, c[2] * 0.86, c[3] * 0.76, -c[4], grey(0.95))
		flame(s.paint, c[1] + 0.05, 0, -3.74, c[2] * 0.5, c[3] * 0.5, c[4], rgb(250, 190, 84))
		flame(s.shine, c[1], 0, -3.68, c[2] * 0.22, c[3] * 0.24, -c[4], WHITE)
	end

	-- chimneys, crooked, with hot mouths
	for _, c in ipairs({ { -2.2, 18.6, 1.5, -0.09 }, { 2.4, 16.8, 1.25, 0.12 } }) do
		shape:at(CFrame.new(c[1], 12, -7.2) * CFrame.Angles(0, 0, c[4]), function()
			local h = c[2] - 12
			tower(shape, { { 0, c[3] }, { h - 1.2, c[3] * 0.8 } }, { sides = 7, tones = STONE, courses = true, seed = 4 })
			Trowel.band(shape, h - 1.4, h - 0.6, c[3] * 0.82, c[3] * 1.12, { sides = 7, tones = STONE })
			Trowel.band(shape, h - 0.7, h, c[3] * 0.9, c[3] * 0.9, { sides = 7, tones = GOLD, lip = 0.2 })
		end)
		s.glow:at(CFrame.new(c[1], 12, -7.2) * CFrame.Angles(0, 0, c[4]), function()
			face(s.glow, Trowel.ring(7, c[3] * 0.66, c[2] - 11.96), grey(0.9), BELOW)
		end)
	end

	-- counter of dark stone with an anvil on it
	local front = counter(shape, 4.2, SLATE, STONE, 3)
	lozenges(shape, s.glow, front, 1.5, 2, function(i)
		return grey(i % 2 == 0 and 0.85 or 0.55)
	end)
	shape:at(CFrame.new(-2.9, 3, 0.1) * CFrame.Angles(0, 0.25, 0), function()
		block(shape, Quarry.rectangle(1.5, 1.1), 0, 0.4, { tones = IRON, bevel = 0.1, foot = 1.2 })
		block(shape, Quarry.rectangle(0.8, 0.7), 0.3, 0.9, { tones = IRON, bevel = 0.05 })
		block(shape, Quarry.rectangle(1.9, 1), 0.8, 1.5, { tones = IRON, bevel = 0.1, foot = 0.72, edge = STEEL.top })
		beam(shape, v3(-0.9, 1.28, 0), v3(-2.1, 1.42, 0), 0.62, 0.06, IRON, { sides = 6 })
	end)
	-- white-hot blade on the anvil, hammer beside it
	s.glow:at(CFrame.new(-2.6, 4.62, 0.15) * CFrame.Angles(0, 0.4, 0), function()
		beam(s.glow, v3(-1.1, 0, 0), v3(1.1, 0, 0), 0.2, 0.36, glowing, { flat = true })
	end)
	shape:at(CFrame.new(2.7, 3.05, 0.35) * CFrame.Angles(0, 0.7, 0), function()
		beam(shape, v3(-1.1, 0.4, 0), v3(1, 0.4, 0), 0.24, 0.28, WOOD, { flat = true })
		block(shape, Quarry.rectangle(0.8, 1.5, 1.2, 0), 0, 0.85, { tones = STEEL, bevel = 0.12, bottom = true })
	end)
	for i = 0, 3 do -- ingots
		block(shape, Quarry.rectangle(0.95, 0.46, 3.3 + (i % 2) * 0.3, -0.65 + (i // 2) * 0.02), 3 + (i // 2) * 0.34, 3.34 + (i // 2) * 0.34, { tones = GOLD, bevel = 0.07 })
	end

	-- bellows on the left, blades cooling in a tub on the right
	shape:at(CFrame.new(-8, 0, -1.6) * CFrame.Angles(0, 0.5, 0), function()
		block(shape, Quarry.rectangle(2, 1.6), -0.2, 0.9, { tones = WOOD, bevel = 0.14 })
		for i = 0, 3 do
			local y = 0.9 + i * 0.52
			local wide = 1.05 + (i % 2) * 0.12
			tower(shape, { { y, wide * 0.86 }, { y + 0.26, wide * 1.12 }, { y + 0.52, wide * 0.86 } }, { sides = 8, tones = LEATHER })
		end
		block(shape, Quarry.rectangle(2.3, 2.3), 2.95, 3.4, { tones = WOOD, bevel = 0.12, bottom = true })
		beam(shape, v3(0, 3.5, -0.4), v3(0, 4.3, 1.7), 0.3, 0.26, WOOD)
		beam(shape, v3(0.8, 0.6, -0.5), v3(2.5, 1.4, -1.6), 0.6, 0.3, GOLD, { sides = 6 })
	end)
	barrel(shape, CFrame.new(7.9, 0, -1.5), 1.05, 2.1)
	face(shape, Trowel.ring(8, 0.86, 1.98), rgb(70, 150, 190), BELOW)
	for i = 0, 2 do
		sword(s, CFrame.new(7.6 + i * 0.35, 3.5 + (i % 2) * 0.3, -1.6 + (i % 2) * 0.4) * CFrame.Angles(0.1 * i, 0.4 * i, PI + 0.14 * (i - 1)), 2.4, 0.5, { guard = 1.05, grip = 0.34 })
	end
end)

---------------------------------------------------------------- guild
Quarry.define("townGuild", function(s)
	local shape = s.stone
	local panes = { stone = shape, glow = s.paint }
	-- two towers of different height
	for _, side in ipairs({ -1, 1 }) do
		local x, z, high = side * 6.6, -4.4, side < 0 and 13.6 or 11.4
		local at = tower(shape, { { -0.2, 2.75 }, { 1.2, 2.4 }, { high - 3, 2.05 }, { high - 1.8, 2.5 }, { high, 2.5 } }, { sides = 10, courses = true, x = x, z = z, seed = 5 + side })
		Trowel.band(shape, 0.9, 1.5, 2.62, 2.66, { sides = 10, x = x, z = z, lip = 0.2 })
		Trowel.band(shape, high - 2.1, high - 1.5, 2.55, 2.75, { sides = 10, x = x, z = z, tones = GOLD, lip = 0.2 })
		Trowel.roof(s, { y = high - 0.1, height = 6.4, r = 2.6, sides = 8, x = x, z = z, over = 1, lift = 0.9, curve = 1.7, rows = 4, tile = 1.7, seed = 3 + side, hip = 0.4 })
		beam(shape, v3(x, high + 5.8, z), v3(x, high + 10.4, z), 0.24, 0.14, GOLD, { flat = true })
		pennant(s, v3(x, high + 10.2, z), side)
		for _, turn in ipairs({ 0, 90 * side, 180 }) do
			Trowel.window(panes, at(turn, high - 5.2), 1.1, 2.1, { bars = false, wide = 0.3, sill = false })
		end
		-- long banner with the crest
		local pole = v3(x, high - 5.7, -1.95)
		beam(shape, pole + v3(-1.5, 0, 0), pole + v3(1.5, 0, 0), 0.26, 0.26, GOLD, { sides = 6 })
		Trowel.cloth(s.coat, CFrame.new(pole - v3(0, 0.1, 0)), 2.5, high - 7.7, { folds = 3, trim = shape, depth = 0.14 })
		shield(s, CFrame.new(x, high - 8, -1.6), 1.35, { plain = PLASTER, star = true })
	end
	-- hall between them with its arch
	local wall = Trowel.wall(s, { y0 = 0, y1 = 10.6, w0 = 9.8, d0 = 3, w1 = 9.8, d1 = 3.4, z = -5.6, tones = STONE, timber = false, shadow = 0.88 })
	Trowel.arch(shape, CFrame.new(0, 0, -3.8), 7.6, 8.4, { thick = 1.1, depth = 1.3, key = GOLD })
	Trowel.bricks(shape, wall("back", -2.6, 1.2), 6, 8)
	Trowel.bricks(shape, wall("back", 2.8, 5), 6, 11)
	Trowel.door(s, wall("back", 0, 0.1), 3, 5.2)
	for i = -2, 2 do -- battlement
		if i ~= 0 then
			block(shape, Quarry.rectangle(1.5, 1.6, i * 1.75, -4), 10.4, 12, { tones = STONE, bevel = 0.22, bottom = true })
		end
	end
	Trowel.roof(s, { y = 11, height = 4.6, w = 8.4, d = 3, z = -6, along = "x", ridge = 4.6, over = 0.9, lift = 1, rows = 4, tile = 1.6, seed = 6 })

	-- notice board with orders and letters
	block(shape, Quarry.rectangle(7.4, 0.5, 0, -3.95), 0.8, 8, { tones = WOOD, bevel = 0.05, side = WOOD.mid })
	for i = 0, 3 do
		line(shape, v3(-3.6, 2.2 + i * 1.5, -3.7), v3(3.6, 2.2 + i * 1.5, -3.7), 0.1, WOOD.black, v3(0, 4, -9), 0.02)
	end
	for i, c in ipairs({ { -2.85, 6.1, 1.4, 1.7, 0.1 }, { -1.35, 6.5, 1.2, 1.5, -0.08 }, { 0.1, 7, 1.5, 1.2, 0.04 }, { 1.5, 6.4, 1.2, 1.7, 0.1 }, { 2.9, 6.2, 1.3, 1.5, -0.12 }, { -2.8, 4.1, 1.5, 1.4, -0.07 }, { 2.75, 4.2, 1.6, 1.6, 0.06 }, { -2.7, 2.4, 1.3, 1.3, 0.12 }, { 2.7, 2.4, 1.3, 1.2, -0.05 } }) do
		local frame = CFrame.new(c[1], c[2], -3.66 + (i % 3) * 0.03) * CFrame.Angles(0, 0, c[5])
		local w, h, back = c[3] / 2, c[4] / 2, frame * v3(0, 0, -5)
		face(shape, { frame * v3(-w, -h, 0), frame * v3(w, -h * 0.9, 0), frame * v3(w, h, 0), frame * v3(-w, h, 0) }, i % 3 == 1 and PAPER.top or PAPER.light, back)
		face(shape, { frame * v3(w, -h * 0.9, 0.02), frame * v3(w * 0.5, -h * 0.94, 0.02), frame * v3(w, -h * 0.4, 0.02) }, PAPER.dark, back)
		for k = 0, 2 do
			line(shape, frame * v3(-w * 0.7, h * (0.35 - k * 0.35), 0), frame * v3(w * (k == 2 and 0.2 or 0.7), h * (0.35 - k * 0.35), 0), 0.09, PAPER.black, back, 0.02)
		end
		beam(shape, frame * v3(0, h * 0.82, 0), frame * v3(0, h * 0.82, 0.2), 0.24, 0.3, i % 2 == 0 and GOLD or LEATHER, { sides = 5 })
	end

	-- winged crest over the hall
	shield(s, CFrame.new(0, 16.2, -2.6), 5, { star = true })
	for _, side in ipairs({ -1, 1 }) do
		for i = 0, 4 do
			local a = rad(18 + i * 19)
			local out = v3(side * sin(a), cos(a), 0)
			local foot = v3(side * 1.9, 14.6 + i * 0.35 - i * 0.2, -2.95 - i * 0.1)
			local long, wide = 5.6 - i * 0.62, 0.62
			local across = v3(out.Y, -out.X, 0)
			local tip = foot + out * long + v3(0, 0.5, 0)
			local tone = i % 2 == 0 and PLASTER or GOLD
			for _, way in ipairs({ -1, 1 }) do
				local mid = foot + out * long * 0.62 + across * way * wide
				face(shape, { foot + v3(0, 0, 0.2), mid, tip, foot + out * long * 0.62 + v3(0, 0, 0.24) }, way * side < 0 and tone.light or tone.mid, foot - v3(0, 0, 9))
				face(shape, { foot - v3(0, 0, 0.2), mid, tip, foot + out * long * 0.62 - v3(0, 0, 0.24) }, tone.dark, foot + v3(0, 0, 9))
			end
		end
	end

	-- carved frieze that carries the lettering
	shape:at(CFrame.new(0, 10.5, -3), function()
		plate(shape, { v2(-4.6, 0.9), v2(-3, 1.15), v2(0, 1.7), v2(3, 1.15), v2(4.6, 0.9), v2(4.9, 0), v2(4.4, -1.2), v2(0, -1.5), v2(-4.4, -1.2), v2(-4.9, 0) }, -0.4, 0.1, GOLD)
		plate(shape, { v2(-4.2, 0.6), v2(-3, 0.8), v2(0, 1.3), v2(3, 0.8), v2(4.2, 0.6), v2(4.45, 0), v2(4.1, -0.9), v2(0, -1.15), v2(-4.1, -0.9), v2(-4.45, 0) }, 0, 0.24, SLATE)
	end)

	-- counter with ledger, cup and seals
	local front = counter(shape, 4.9, STONE, WOOD, 3)
	for i = -3, 3 do
		if i ~= 0 then
			beam(shape, front(i * 1.5, 0.5), front(i * 1.5, 2.6), 0.4, 0.4, SLATE, { flat = true, open = true })
		end
	end
	Trowel.cloth(s.coat, CFrame.new(0, 3.06, 1.72), 2.4, 2.4, { folds = 2, trim = shape, depth = 0.08 })
	shield(s, CFrame.new(0, 1.9, 1.95), 1.05, { plain = GOLD, star = true })
	trophy(s, v3(-3.7, 3, 0), 1.35)
	trophy(s, v3(-4.8, 3, -0.7), 0.85)
	shape:at(CFrame.new(3.2, 3, 0.2) * CFrame.Angles(0, -0.3, 0), function() -- open book
		for _, side in ipairs({ -1, 1 }) do
			local a, b, c, d = v3(0, 0.22, -0.7), v3(side * 1, 0.34, -0.7), v3(side * 1, 0.34, 0.7), v3(0, 0.22, 0.7)
			face(shape, { a, b, c, d }, side < 0 and PAPER.light or PAPER.top, BELOW)
			face(shape, { d, c, v3(side * 1, 0, 0.7), v3(0, 0, 0.7) }, PAPER.mid, v3(0, 0, -5))
			face(shape, { b, c, v3(side * 1, 0, 0.7), v3(side * 1, 0, -0.7) }, PAPER.dark, v3(0, 0, 0))
			for k = 0, 2 do
				line(shape, v3(side * 0.2, 0.25, -0.4 + k * 0.36), v3(side * 0.8, 0.32, -0.4 + k * 0.36), 0.08, PAPER.black, BELOW, 0.02)
			end
		end
	end)
	for i, x in ipairs({ 4.4, 4.75 }) do -- rolled letters
		beam(shape, v3(x, 3.2, -0.9 + i * 0.1), v3(x + 0.3, 3.2, 0.3), 0.36, 0.36, PAPER, { sides = 6 })
	end
end)

---------------------------------------------------------------- stalls
-- Cloth on four leaning posts over a sloping table; solid box 5 x 3 x 2.6.
local function stall(s)
	local shape = s.stone
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			beam(shape, v3(sx * 2.9, 0, sz * 1.5), v3(sx * 2.4, 7.4, sz * 1.25), 0.5, 0.34, WOOD, { open = true })
			block(shape, Quarry.rectangle(0.9, 0.9, sx * 2.9, sz * 1.5), -0.2, 0.5, { tones = STONE, bevel = 0.12 })
		end
		beam(shape, v3(sx * 2.6, 6, -1.3), v3(sx * 2.6, 6, 1.4), 0.3, 0.3, WOOD, { flat = true })
	end
	block(shape, Quarry.rectangle(5, 2.4), 0.2, 2.2, { tones = WOOD, bevel = 0.08, foot = 0.9 })
	block(shape, Quarry.rectangle(5.8, 2.9), 2.1, 2.5, { tones = WOOD, bevel = 0.12, bottom = true, slope = v2(0, -0.06) })
	shell(s, { y = 10.2, rim = 7, rx = 4.3, rz = 3.2, from = 0, to = 360, stripes = 12, bend = 1.15, fall = 0.62, rows = 3, drop = 0.7 })
	Trowel.finial(shape, CFrame.new(0, 10, 0), 1.9)
	Trowel.cloth(s.coat, CFrame.new(0, 2.5, 1.62), 3.4, 1.7, { folds = 3, trim = shape, tail = "fork", depth = 0.08 })
end

-- Shallow box of round goods, tilted to the buyer.
local function tray(shape, x, z, w, tones, seed)
	shape:at(CFrame.new(x, 2.55, z) * CFrame.Angles(0.2, 0, 0), function()
		block(shape, Quarry.rectangle(w, w), 0, 0.62, { tones = WOOD, bevel = 0.16, foot = 0.86, top = WOOD.dark })
		for i = 0, 5 do
			local at = CFrame.new((i % 3 - 1) * w * 0.29, 0.78 + (i % 2) * 0.12, (i // 3 - 0.5) * w * 0.42)
			shape:at(at * CFrame.Angles(0, i, 0.2), function()
				tower(shape, { { -0.24, 0.16 }, { 0, 0.36 }, { 0.28, 0.12 } }, { sides = 6, top = true, tones = tones, seed = seed })
			end)
		end
	end)
end

Quarry.define("townFruit", function(s)
	stall(s)
	tray(s.stone, -1.8, 0.15, 1.6, GLASS[2], 1)
	tray(s.stone, 0, 0.15, 1.6, Trowel.Leaf.Gold, 2)
	tray(s.stone, 1.8, 0.15, 1.6, GLASS[4], 3)
end)

Quarry.define("townWares", function(s)
	stall(s)
	Trowel.lamp(s, CFrame.new(2.9, 4.2, 1.9), 0.75, { hang = 0.9 })
	local shape = s.stone
	for i, c in ipairs({ { -2.2, 0.5, 1.2 }, { -1.5, -0.3, 1.7 }, { -0.8, 0.6, 1.3 }, { 0, -0.2, 1.8 }, { 0.7, 0.55, 1.15 } }) do
		potion(s, v3(c[1], 2.5, c[2]), c[3], i)
	end
	for i = 0, 2 do -- rolls of cloth
		local tones = ({ GLASS[3], Trowel.Leaf.Blossom, Trowel.Leaf.Gold })[i + 1]
		beam(shape, v3(1.6 + (i % 2) * 0.35 + (i == 1 and 0.4 or 0), 2.85 + (i == 2 and 0.55 or 0), -1), v3(1.6 + (i % 2) * 0.35 + (i == 1 and 0.4 or 0), 2.85 + (i == 2 and 0.55 or 0), 1.1), 0.66, 0.66, tones, { sides = 7 })
	end
end)

-- Barrel, crates and a sack.
Quarry.define("townCrates", function(s)
	local shape = s.stone
	crate(shape, CFrame.new(-0.7, 0, 0) * CFrame.Angles(0, 0.2, 0), 2.1, 1.9)
	crate(shape, CFrame.new(-0.5, 1.9, -0.1) * CFrame.Angles(0, -0.35, 0), 1.4, 1.3)
	barrel(shape, CFrame.new(1.5, 0, -0.3), 0.95, 2.3)
	Quarry.boulder(s, 5, 7, { { 1.5, 0.3 }, { 1.1, 0.36 }, { 0.8, 0.8 }, { 0.05, 0.85 } }, v3(1, 1, 0.9), 0, PAPER)
end)

---------------------------------------------------------------- trade square
-- Flush floor over the square of the ground (radius 14): a belt of blue stone up to 16 and
-- two arrows that chase each other. The rim stands outside the circle, open to both streets.
Quarry.define("townTrade", function(s)
	local shape = s.stone
	local function polar(degrees, radius, y)
		return v3(cos(rad(degrees)) * radius, y, sin(rad(degrees)) * radius)
	end
	local BLUE = Trowel.tones(rgb(178, 178, 214), rgb(132, 134, 178), rgb(118, 118, 168), rgb(88, 86, 136), rgb(66, 60, 110))
	local Y = 0.12
	local function strip(r0, r1, a0, a1, y, color)
		local steps = math.ceil((a1 - a0) / 6)
		for i = 1, steps do
			local a, b = a0 + (a1 - a0) * (i - 1) / steps, a0 + (a1 - a0) * i / steps
			face(shape, { polar(a, r0, y), polar(b, r0, y), polar(b, r1, y), polar(a, r1, y) }, color, BELOW)
		end
	end
	strip(13.9, 16, 0, 360, 0.02, rgb(120, 104, 140))
	for i = 0, 23 do
		arcslab(shape, 14, 15.6, i * 15, i * 15 + 15, Y - 0.02, i % 2 == 0 and BLUE or Trowel.tones(BLUE.light, rgb(146, 148, 190), BLUE.mid, BLUE.dark, BLUE.black))
		local a = i * 15 + 7.5
		local tone = i % 6 == 0 and GOLD.light or GOLD.top
		face(shape, { polar(a - 1.5, 14.8, Y), polar(a, 14.3, Y), polar(a + 1.5, 14.8, Y), polar(a, 15.3, Y) }, tone, BELOW)
	end
	strip(15.6, 16, 0, 360, Y - 0.02, GOLD.top)
	-- arrows: gold outline, light and dark half
	for i, c in ipairs({ { rgb(116, 152, 222), rgb(74, 104, 186) }, { rgb(232, 122, 124), rgb(186, 72, 94) } }) do
		local from = i * 180 - 160
		strip(5.5, 7.9, from - 2, from + 118, Y, GOLD.top)
		strip(5.8, 6.7, from, from + 118, Y + 0.015, c[2])
		strip(6.7, 7.6, from, from + 118, Y + 0.015, c[1])
		face(shape, { polar(from + 116, 4, Y), polar(from + 116, 9.4, Y), polar(from + 150, 6.7, Y) }, GOLD.top, BELOW)
		face(shape, { polar(from + 118, 4.7, Y + 0.02), polar(from + 118, 6.7, Y + 0.02), polar(from + 145, 6.7, Y + 0.02) }, c[2], BELOW)
		face(shape, { polar(from + 118, 8.7, Y + 0.02), polar(from + 118, 6.7, Y + 0.02), polar(from + 145, 6.7, Y + 0.02) }, c[1], BELOW)
	end
	-- rim of low scrolls with a crystal at each end
	for _, way in ipairs({ -1, 1 }) do
		local a0, a1 = way * 90 - 56, way * 90 + 56
		local steps = 16
		for i = 0, steps - 1 do
			local a, b = a0 + (a1 - a0) * i / steps, a0 + (a1 - a0) * (i + 1) / steps
			local list = {}
			for _, c in ipairs({ { a + 0.2, 16.3 }, { b - 0.2, 16.3 }, { b - 0.2, 17.3 }, { a + 0.2, 17.3 } }) do
				local p = polar(c[1], c[2], 0)
				table.insert(list, v2(p.X, p.Z))
			end
			block(shape, list, -0.2, i % 4 == 1 and 0.72 or 0.5, { tones = i % 4 == 1 and GOLD or STONE, bevel = 0.14 })
		end
		for _, a in ipairs({ a0 - 3.2, a1 + 3.2 }) do
			local frame = CFrame.new(polar(a, 16.8, 0)) * CFrame.Angles(0, rad(-a), 0)
			shape:at(frame, function()
				block(shape, Quarry.rectangle(1.7, 1.7), -0.2, 0.8, { tones = STONE, bevel = 0.2, foot = 1.1 })
				block(shape, Quarry.rectangle(1.3, 1.3), 0.7, 1.15, { tones = GOLD, bevel = 0.14, bottom = true })
			end)
			Quarry.crystal(s, frame * CFrame.new(0, 1.05, 0), 1.7, 0.8, { sides = 5 })
		end
	end
end)

---------------------------------------------------------------- placing
local LOOK = {
	Shop = { drawing = "townShop", glow = Trowel.Cyan, tint = Trowel.Window },
	Forge = { drawing = "townForge", glow = rgb(255, 116, 48) },
	GuildBoard = { drawing = "townGuild", glow = Trowel.Cyan, tint = Trowel.Window },
}

-- the stations with the trade square, and the small things of the streets: one bake each
local stations, stalls = { { "townTrade", CFrame.new(Plan.Plaza.Trade.At), { glow = Trowel.Cyan } } }, {}
for _, station in ipairs(Plan.Market.Stations) do
	local look = LOOK[station.Name]
	table.insert(stations, { look.drawing, Plan.frame(station), { coat = Trowel.Coats[station.Coat], glow = look.glow, tint = look.tint } })
end
for i, item in ipairs(Plan.Market.Stalls) do
	table.insert(stalls, { i % 2 == 1 and "townFruit" or "townWares", Plan.frame(item), { coat = Trowel.Coats[item.Coat], glow = Trowel.Window } })
end
for i, at in ipairs(Plan.Market.Crates) do
	table.insert(stalls, { "townCrates", CFrame.new(at) * CFrame.Angles(0, i * 1.9, 0) })
end
Quarry.join("townStations", stations)
Quarry.join("townStalls", stalls)

function Market.build(set, base, plan)
	if not set:add("townStations", base, { shadow = true }) then
		return false
	end
	set:add("townStalls", base, { shadow = true })
	for _, station in ipairs(plan.Market.Stations) do
		local frame = base * plan.frame(station)
		if station.Name == "Forge" then
			set:light(frame * v3(0, 4.5, -1.6), rgb(255, 138, 70), nil, 15, 1.1)
			set:sparks(frame * CFrame.new(0, 3, -3.4), v3(6, 0.4, 0.4), rgb(255, 170, 80), nil, 7)
			set:sparks(frame * CFrame.new(-2.7, 18.8, -7.2), v3(1.4, 0.2, 1.4), rgb(255, 140, 70), nil, 5)
		else -- the merchant stands in the shade
			set:light(frame * v3(0, 6.2, -0.4), rgb(255, 222, 176), nil, 9, 0.7)
		end
	end
	return true
end

return Market
