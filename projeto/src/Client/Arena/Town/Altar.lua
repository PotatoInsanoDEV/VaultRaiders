--!optimize 2
-- Altar of runes: two of the strongest weapons of the player's class float over a carved
-- disc and runes run from one to the other and back; ten monoliths, one for each element of
-- WeaponSkills, hang behind them. The window is SkillAltar.client.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local Quarry = require(script.Parent.Parent:WaitForChild("Quarry"))
local Trowel = require(script.Parent:WaitForChild("Trowel"))
local Chisel = require(script.Parent:WaitForChild("Chisel"))
local WeaponSkills = require(Modules:WaitForChild("WeaponSkills"))
local Plan = require(Modules:WaitForChild("CityPlan"))

local Altar = {}

local v3, v2, rgb = Vector3.new, Vector2.new, Color3.fromRGB
local sin, cos, rad = math.sin, math.cos, math.rad
local face, block, grey = Quarry.face, Quarry.block, Quarry.grey
local arcslab, turned, hoop, polar = Trowel.arcslab, Chisel.turned, Chisel.hoop, Plan.polar
local STONE, GOLD = Trowel.Stone, Chisel.Gold
local WHITE = Color3.new(1, 1, 1)
local BELOW = v3(0, -1000, 0)
local PLAN = Plan.Altar
local DISC, TOP = PLAN.Disc.Radius, PLAN.Disc.Height

local NIGHT = Trowel.tones(rgb(150, 128, 226), rgb(92, 76, 168), rgb(72, 58, 142), rgb(50, 40, 108), rgb(32, 26, 76))
local VIOLET = Trowel.tones(rgb(206, 182, 244), rgb(154, 124, 208), rgb(136, 106, 192), rgb(98, 74, 156), rgb(66, 48, 118))
-- the two currents of the stream
local GIVE, TAKE = rgb(196, 84, 255), rgb(40, 214, 255)

---------------------------------------------------------------- runes
-- One for each element, strokes in -1..1; the first point is repeated to close a line.
local ORDER = { "Steel", "Royal", "Blood", "Ice", "Fire", "Storm", "Void", "Sun", "Dragon", "Star" }
local RUNES = {
	Steel = { { v2(0, 1), v2(0, -1) }, { v2(-0.6, -0.4), v2(0.6, -0.4) }, { v2(-0.5, 0.5), v2(0, 1), v2(0.5, 0.5) } },
	Royal = { { v2(0, 1), v2(0.7, 0.25), v2(0, -1), v2(-0.7, 0.25), v2(0, 1) }, { v2(-0.7, 0.25), v2(0.7, 0.25) }, { v2(-0.25, 0.25), v2(0, -1), v2(0.25, 0.25) } },
	Blood = { { v2(0, 1), v2(0.62, -0.25), v2(0.36, -0.9), v2(-0.36, -0.9), v2(-0.62, -0.25), v2(0, 1) }, { v2(-0.3, -0.2), v2(0, -0.6), v2(0.3, -0.2) } },
	Ice = { { v2(0, 1), v2(0, -1) }, { v2(-0.84, 0.5), v2(0.84, -0.5) }, { v2(-0.84, -0.5), v2(0.84, 0.5) }, { v2(-0.3, 0.92), v2(0, 0.56), v2(0.3, 0.92) }, { v2(-0.3, -0.92), v2(0, -0.56), v2(0.3, -0.92) } },
	Fire = { { v2(-0.35, -1), v2(-0.72, -0.3), v2(-0.42, 0.3), v2(-0.22, -0.05), v2(0.06, 1), v2(0.42, 0.1), v2(0.72, 0.36), v2(0.66, -0.4), v2(0.35, -1) }, { v2(-0.16, -0.9), v2(0.04, -0.3), v2(0.2, -0.9) } },
	Storm = { { v2(0.42, 1), v2(-0.42, -0.02), v2(0.36, 0.1), v2(-0.42, -1) }, { v2(-0.7, 0.8), v2(-0.36, 0.8) }, { v2(0.7, -0.8), v2(0.32, -0.8) } },
	Void = { { v2(0.75, 0.55), v2(0, 0.95), v2(-0.78, 0.45), v2(-0.78, -0.45), v2(0, -0.9), v2(0.62, -0.5), v2(0.62, 0.05), v2(0.05, 0.38), v2(-0.3, 0.05), v2(0, -0.28) } },
	Sun = { { v2(0, 0.52), v2(0.45, 0.26), v2(0.45, -0.26), v2(0, -0.52), v2(-0.45, -0.26), v2(-0.45, 0.26), v2(0, 0.52) }, { v2(0, 1), v2(0, 0.7) }, { v2(0, -1), v2(0, -0.7) }, { v2(-0.9, 0.5), v2(-0.62, 0.35) }, { v2(0.9, 0.5), v2(0.62, 0.35) }, { v2(-0.9, -0.5), v2(-0.62, -0.35) }, { v2(0.9, -0.5), v2(0.62, -0.35) } },
	Dragon = { { v2(-0.8, 1), v2(-0.6, 0.12), v2(-0.3, -0.5), v2(0, -1), v2(0.3, -0.5), v2(0.6, 0.12), v2(0.8, 1), v2(0.28, 0.42), v2(0, 0.62), v2(-0.28, 0.42), v2(-0.8, 1) }, { v2(-0.36, 0.06), v2(-0.1, -0.14) }, { v2(0.36, 0.06), v2(0.1, -0.14) } },
	Star = { { v2(0, 1), v2(0.6, -0.84), v2(-0.96, 0.32), v2(0.96, 0.32), v2(-0.6, -0.84), v2(0, 1) } },
}

-- Strokes of a rune lying on the XY plane of the frame, seen from its +Z.
local function rune(shape, frame, name, size, wide, color)
	local behind = frame * v3(0, 0, -50)
	for _, stroke in ipairs(RUNES[name]) do
		for i = 1, #stroke - 1 do
			local a, b = stroke[i] * size, stroke[i + 1] * size
			local along = (b - a).Unit
			local side = v2(-along.Y, along.X) * wide / 2
			local from, to = a - along * wide * 0.3, b + along * wide * 0.3
			local function at(p)
				return frame * v3(p.X, p.Y, 0)
			end
			face(shape, { at(from - side), at(from + side), at(to + side), at(to - side) }, color, behind)
		end
	end
end

local function colorOf(name)
	return WeaponSkills.Elements[name].Color
end

---------------------------------------------------------------- floor, pedestals and the stone of the prompt
local LYING = CFrame.Angles(-math.pi / 2, 0, 0) -- XY plane on the floor, up = away from the front

Quarry.define("altarFloor", function(s)
	local shape = s.stone
	local function band(target, r0, r1, y, color, steps)
		steps = steps or 40
		for i = 0, steps - 1 do
			local a, b = i / steps * 360, (i + 1) / steps * 360
			face(target, { polar(a, r0, y), polar(b, r0, y), polar(b, r1, y), polar(a, r1, y) }, color, BELOW)
		end
	end
	turned(shape, { { -0.1, DISC + 0.1 }, { TOP - 0.16, DISC }, { TOP - 0.14, DISC + 0.02, tones = GOLD }, { TOP, DISC - 0.1 } }, { sides = 40, tones = STONE })
	band(shape, DISC - 0.42, DISC - 0.09, TOP, GOLD.top)
	band(shape, 0, DISC - 0.4, TOP - 0.08, NIGHT.black)
	for i = 0, 9 do -- ten dark flags, each with its rune
		local a = i * 36 + 18
		arcslab(shape, 4.3, DISC - 0.5, a - 18, a + 18, TOP, i % 2 == 0 and NIGHT or VIOLET, { step = 12, bevel = 0.12 })
		local out = polar(a, 5.22, TOP + 0.025)
		local lie = CFrame.lookAt(out, out - v3(out.X, 0, out.Z)) * LYING
		rune(shape, lie * CFrame.new(0, 0, -0.012), ORDER[i + 1], 0.66, 0.36, NIGHT.black)
		s.glow:at(CFrame.identity, function()
			local first = #s.glow.faces + 1
			rune(s.glow, lie, ORDER[i + 1], 0.66, 0.19, WHITE)
			for k = first, #s.glow.faces do
				s.glow.faces[k].colors = colorOf(ORDER[i + 1])
			end
		end)
	end
	band(shape, 4, 4.26, TOP + 0.01, GOLD.top)
	band(s.glow, 4.08, 4.18, TOP + 0.03, GIVE)
	for i = 0, 9 do
		arcslab(shape, 2.3, 3.96, i * 36, i * 36 + 36, TOP, i % 2 == 0 and STONE or VIOLET, { step = 18, bevel = 0.1 })
	end
	-- ten-pointed star drawn in one line of light
	for i = 0, 9 do
		local p, q = polar(i * 36 + 18, 3.98, TOP), polar(i * 36 + 18 + 108, 3.98, TOP)
		local side = (q - p):Cross(Vector3.yAxis).Unit
		for k, row in ipairs({ { shape, 0.17, NIGHT.black }, { s.glow, 0.07, i % 2 == 0 and GIVE or TAKE } }) do
			local up = v3(0, 0.02 + k * 0.012, 0)
			face(row[1], { p - side * row[2] + up, q - side * row[2] + up, q + side * row[2] + up, p + side * row[2] + up }, row[3], BELOW)
		end
	end

	-- pedestals: a flower of dark petals and gold holds a bowl of light
	for i, at in ipairs(PLAN.Weapons) do
		local current = i == 1 and GIVE or TAKE
		local high, wide = PLAN.Pedestal.Height, PLAN.Pedestal.Radius
		Chisel.within(s, CFrame.new(at.X, 0, at.Z), function()
			turned(shape, {
				{ TOP - 0.1, wide * 1.24 }, { TOP + 0.3, wide * 1.16, tones = GOLD }, { TOP + 0.46, wide * 0.96 }, { TOP + 0.9, wide * 0.68, flute = 0.08 },
				{ high - 0.9, wide * 0.6, flute = 0.08 }, { high - 0.4, wide * 0.94, tones = GOLD }, { high - 0.2, wide * 1.04, tones = GOLD }, { high, wide * 0.94, core = -50 }, { high - 0.12, wide * 0.66 },
			}, { sides = 12, tones = STONE })
			for k = 0, 5 do
				local out = polar(k * 60 + 30, 1)
				Chisel.leaf(shape, out * wide * 0.62 + v3(0, 1.5, 0), out * wide * 1.02 + v3(0, 2.2, 0), out * wide * 1.36 + v3(0, high + 0.55, 0), 0.9, out, k % 2 == 0 and GOLD or VIOLET)
			end
			for k, row in ipairs({ { wide * 0.8, 0.5 }, { wide * 0.6, 0.8 }, { wide * 0.36, 1 } }) do -- hard rings of light
				local list = {}
				for n, p in ipairs(Chisel.circle(row[1], 12)) do
					list[n] = v3(p.X, high - 0.1 + k * 0.02, p.Y)
				end
				face(s.glow, list, current:Lerp(WHITE, k == 3 and 0.8 or 0):Lerp(Color3.new(), 1 - row[2]), BELOW)
			end
			Chisel.gem(s.glow, CFrame.new(0, 1.35, wide * 0.7), 0.3, 0.2, { WHITE, current, current:Lerp(Color3.new(), 0.5), current:Lerp(WHITE, 0.5) })
		end)
	end

	-- the low stone in the middle, a bowl of gold claws
	Chisel.within(s, CFrame.new(PLAN.Heart), function()
		block(shape, Chisel.circle(1.5, 8, 0.5), TOP - 0.1, TOP + 0.36, { tones = STONE, bevel = 0.14 })
		turned(shape, { { TOP + 0.3, 1.02 }, { 1, 0.72, flute = 0.06 }, { 1.5, 0.66, tones = GOLD }, { 1.68, 0.92, tones = GOLD }, { 1.86, 0.98, tones = GOLD, core = -50 }, { 1.86, 0.5, core = -50 } }, { sides = 10, tones = VIOLET })
		face(s.glow, { polar(45, 0.66, 1.9), polar(135, 0.66, 1.9), polar(225, 0.66, 1.9), polar(315, 0.66, 1.9) }, GIVE, BELOW)
		for k = 0, 3 do
			local a = k * 90 + 45
			Chisel.horn(shape, { polar(a, 0.8, 1.7), polar(a, 1.3, 2.2), polar(a, 1.36, 2.9), polar(a, 0.98, 3.6) }, { 0.22, 0.2, 0.14, 0.02 }, GOLD, { sides = 4 })
		end
	end)
	-- stumps of crystal around the back, where the monoliths hang
	for i, stone in ipairs(PLAN.Monoliths) do
		local color = colorOf(ORDER[i])
		local at = v3(stone.At.X, 0, stone.At.Z)
		block(shape, Quarry.rectangle(1.5, 1.1, at.X, at.Z), -0.1, 0.5, { tones = i % 2 == 0 and STONE or VIOLET, bevel = 0.16, foot = 1.1 })
		local first = #s.glow.faces + 1
		Quarry.crystal({ glow = s.glow, shine = s.glow }, CFrame.new(at + v3(0, 0.42, 0)), 0.9 + (i % 2) * 0.35, 0.62, { sides = 4, turn = i })
		for k = first, #s.glow.faces do
			local f = s.glow.faces[k]
			local tone = type(f.colors) == "table" and f.colors[3] or f.colors
			f.colors = tone.R > 0.9 and color:Lerp(WHITE, 0.75) or Color3.new(color.R * tone.R, color.G * tone.G, color.B * tone.B):Lerp(color, 0.35)
		end
	end
end)

---------------------------------------------------------------- monoliths
-- Broken slab with a burning rune on both faces, 5.6 high; the origin is its middle.
local SLAB = { v2(-0.55, -2.1), v2(-0.05, -2.9), v2(0.6, -1.9), v2(0.92, -0.7), v2(0.86, 1.5), v2(0.5, 2.1), v2(0.1, 2.75), v2(-0.62, 2.2), v2(-0.92, 1.1), v2(-0.88, -0.9) }

local function monolith(s, name)
	local color = colorOf(name)
	local deep, pale = color:Lerp(Color3.new(), 0.45), color:Lerp(WHITE, 0.72)
	Trowel.plate(s.stone, SLAB, -0.36, 0.36, NIGHT)
	for _, turn in ipairs({ 0, math.pi }) do
		local side = CFrame.Angles(0, turn, 0)
		local behind = side * v3(0, 0, -50)
		local function edge(i, grow, z)
			local p = SLAB[(i - 1) % #SLAB + 1] * grow
			return side * v3(turn == 0 and p.X or -p.X, p.Y, z)
		end
		for i = 1, #SLAB do -- the edge burns from inside
			face(s.glow, { edge(i, 0.86, 0.38), edge(i + 1, 0.86, 0.38), edge(i + 1, 0.78, 0.38), edge(i, 0.78, 0.38) }, i % 3 == 0 and pale or color, behind)
		end
		local seal = side * CFrame.new(0, 0.15, 0.385)
		rune(s.stone, seal, name, 0.62, 0.44, NIGHT.black)
		rune(s.glow, seal * CFrame.new(0, 0, 0.012), name, 0.62, 0.28, color)
		rune(s.shine, seal * CFrame.new(0, 0, 0.024), name, 0.62, 0.1, WHITE)
		for k = -1, 1 do -- short marks under it
			face(s.glow, { seal * v3(k * 0.3 - 0.09, -1.3, 0.01), seal * v3(k * 0.3 + 0.09, -1.3, 0.01), seal * v3(k * 0.3, -1.3 - 0.44 + math.abs(k) * 0.14, 0.01) }, k == 0 and pale or color, behind)
		end
	end
	-- gold clasps at the head and the foot
	for _, way in ipairs({ -1, 1 }) do
		local y = way * 1.62 + 0.02
		local function p(x, up)
			return v2(x, y + way * up)
		end
		Trowel.plate(s.stone, { p(-1.06, -0.1), p(-0.5, -0.02), p(0, -0.34), p(0.5, -0.02), p(1.06, -0.1), p(1.32, 0.62), p(0.94, 0.26), p(0.42, 0.34), p(0, 0.72), p(-0.42, 0.34), p(-0.94, 0.26), p(-1.32, 0.62) }, -0.46, 0.46, GOLD)
		for _, z in ipairs({ -0.46, 0.46 }) do
			Chisel.gem(s.glow, CFrame.new(0, y + way * 0.18, z) * CFrame.Angles(0, z < 0 and math.pi or 0, 0), 0.25, 0.16, { WHITE, color, deep, pale })
		end
	end
	-- a splinter that broke off
	Quarry.boulder({ stone = s.stone, glow = s.glow }, 3, 4, { { 0.5, 0.1 }, { 0.1, 0.24 }, { -0.5, 0.06 } }, Vector3.one, 0, NIGHT)
end

-- three groups that rise and sink by turns, each baked as one drawing around the altar
local GROUPS = 3
for group = 1, GROUPS do
	Quarry.define("altarStones" .. group, function(s)
		for i = group, #PLAN.Monoliths, GROUPS do
			local stone = PLAN.Monoliths[i]
			Chisel.within(s, CFrame.new(stone.At) * CFrame.Angles(0, rad(stone.Turn), 0) * CFrame.Angles(rad(-4), 0, rad((i % 2 == 0 and 1 or -1) * 3)), function()
				local first = {}
				for layer, shape in pairs(s) do
					first[layer] = #shape.points + 1
				end
				monolith(s, ORDER[i])
				for layer, shape in pairs(s) do
					for k = first[layer], #shape.points do
						shape.points[k] *= stone.Size
					end
				end
			end)
		end
	end)
end

---------------------------------------------------------------- the stream
-- A lying eight around both weapons: t = 0..1 goes round once.
local REACH, RISE = PLAN.Weapons[2].X + 1.5, 1.9
local MIDDLE = v3(0, PLAN.Weapons[1].Y - 0.2, PLAN.Weapons[1].Z)
local function flow(t)
	local a = t * math.pi * 2
	return MIDDLE + v3(sin(a) * REACH, sin(a * 2) * RISE, cos(a) * 1.5)
end

Quarry.define("altarStream", function(s)
	local steps = 72
	local function row(t, half)
		local at, along = flow(t), flow(t + 0.004) - flow(t - 0.004)
		local side = along:Cross(Vector3.zAxis).Unit
		return at - side * half, at + side * half
	end
	for i = 0, steps - 1 do
		local t0, t1 = i / steps, (i + 1) / steps
		-- each half swells out of nothing and ends in an arrow
		local function swell(t)
			local u = (t * 2) % 1
			return u < 0.86 and 0.1 + 0.34 * (u / 0.86) or 0.86 * (1 - (u - 0.86) / 0.14)
		end
		local w0, w1 = swell(t0 + 1e-4), swell(t1 - 1e-4)
		local color = t0 < 0.5 and GIVE or TAKE
		for _, layer in ipairs({ { s.glow, 1, color, 0 }, { s.shine, 0.34, WHITE, 0.03 } }) do
			local a, b = row(t0, w0 * layer[2])
			local c, d = row(t1, w1 * layer[2])
			for _, z in ipairs({ -1, 1 }) do
				local lift = v3(0, 0, z * layer[4])
				face(layer[1], { a + lift, b + lift, d + lift, c + lift }, layer[3], a - v3(0, 0, z * 50))
			end
		end
	end
end)

-- A tile of light with a rune, one drawing for three elements; `glow` of the copy colours it.
for i, name in ipairs({ "Star", "Fire", "Storm" }) do
	Quarry.define("altarRune" .. i, function(s)
		for _, turn in ipairs({ 0, math.pi }) do
			local side = CFrame.Angles(0, turn, 0)
			Chisel.gem(s.glow, side, 0.56, 0.13, { grey(0.95), grey(0.6), grey(0.3), grey(0.42) })
			rune(s.shine, side * CFrame.new(0, 0, 0.145), name, 0.23, 0.09, WHITE)
		end
	end)
end

-- The stone in the middle: two crossed crystals in a gold orbit.
Quarry.define("altarHeart", function(s)
	Quarry.crystal(s, CFrame.new(0, -0.1, 0), 1.7, 1.25, { sides = 6, waist = 0.1, neck = 0.4, point = 0.8, turn = 1.4 })
	for i = 0, 1 do
		local tilt = CFrame.Angles(i == 0 and 1.2 or -1.2, 0, 0.35)
		hoop(s.stone, tilt, { { 1.5, -0.09 }, { 1.5, 0.09 }, { 1.72, 0 } }, { count = 24 })
	end
end)

---------------------------------------------------------------- the two weapons
local SHOWN = { "DragonFury", "CelestialEdge" }
local TALL = 6.2 -- both are shown at this height
local weapons, worn = {}, nil -- { { part, offset }, ... } for each pedestal; class they belong to

-- Copies of the parts of a weapon with their places around its middle.
local function display(set, class, weaponId)
	local HeroArt = require(script.Parent.Parent.Parent:WaitForChild("HeroArt"))
	local list = {}
	for _, source in ipairs(HeroArt.arm(class, weaponId):GetChildren()) do
		local part = source:Clone()
		part.Size *= TALL / 4
		part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
		part.Parent = set.folder
		table.insert(list, { part, source.CFrame.Rotation + source.Position * TALL / 4 })
	end
	return list
end

local function wear(set, class)
	worn = class
	task.spawn(function()
		for i, id in ipairs(SHOWN) do
			local ok, list = pcall(display, set, class, id)
			if not ok then
				warn("[City] Altar: " .. tostring(list))
				return
			end
			for _, item in ipairs(weapons[i] or {}) do
				item[1]:Destroy()
			end
			weapons[i] = list
			if worn ~= class then
				return
			end
		end
	end)
end

---------------------------------------------------------------- placing and motion
local COUNT = 10 -- tiles in the stream
local home, tiles = nil, {}
local nextLook = 0

function Altar.build(set, base, plan)
	home = base * plan.frame(plan.Altar)
	if not set:add("altarFloor", home, { shadow = true }) then
		return false
	end
	for group = 1, GROUPS do
		set:add("altarStones" .. group, home, { bob = 0.32, shadow = true })
	end
	set:add("altarStream", home)
	set:add("altarHeart", home * CFrame.new(PLAN.Heart + v3(0, 3.4, 0)), { glow = rgb(236, 150, 255), bob = 0.14, spin = 0.9, axis = Vector3.yAxis })
	for i = 0, COUNT - 1 do
		local color = colorOf(ORDER[i + 1])
		local parts = set:add("altarRune" .. i % 3 + 1, home * CFrame.new(flow(i / COUNT)), { glow = color })
		for _, part in pairs(parts or {}) do
			table.insert(tiles, { part, part.PivotOffset:Inverse(), i / COUNT })
		end
	end
	set:light(home * v3(PLAN.Weapons[1].X, 6, 2.4), GIVE, nil, 15, 1)
	set:light(home * v3(PLAN.Weapons[2].X, 6, 2.4), TAKE, nil, 15, 1)
	set:sparks(home * CFrame.new(0, TOP, 0), v3(11, 0.2, 11), rgb(206, 160, 255), nil, 9)
	return true
end

local parts, frames = {}, {}
function Altar.step(set, time)
	if time >= nextLook then
		nextLook = time + 1
		local character = Players.LocalPlayer.Character
		local class = character and character:GetAttribute("Class")
		if class and class ~= worn then
			wear(set, class)
		end
	end
	table.clear(parts)
	table.clear(frames)
	for _, tile in ipairs(tiles) do
		local t = (tile[3] + time * 0.075) % 1
		local at = home * CFrame.new(flow(t)) * CFrame.Angles(0, sin(time * 1.3 + tile[3] * 40) * 0.5, sin(time + tile[3] * 30) * 0.25)
		table.insert(parts, tile[1])
		table.insert(frames, at * tile[2])
	end
	for i, list in pairs(weapons) do
		local way = i == 1 and 1 or -1
		local at = home * CFrame.new(PLAN.Weapons[i] + v3(0, sin(time * 1.1 + i * 1.7) * 0.22, 0)) * CFrame.Angles(0, way * (0.25 + 0.75 * sin(time * 0.8 + i)), 0) * CFrame.Angles(0, 0, rad(-7 * way))
		for _, item in ipairs(list) do
			table.insert(parts, item[1])
			table.insert(frames, at * item[2])
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return Altar
