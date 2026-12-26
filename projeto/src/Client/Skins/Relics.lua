-- What surrounds a skinned hero: the circle on the floor and the relics in orbit.
--
--   Relics.circle(skinId)   list of { part, spin }: flat drawings around the feet, may yield
--   Relics.orbit(skinId)    list of { part }: small treasures to be moved around the hero
--
-- Circles are drawn on the floor (XZ), Y up, in layers of ink, colour and light.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local ItemData = require(Modules:WaitForChild("ItemData"))
local Palettes = require(script.Parent.Parent:WaitForChild("Heroes"):WaitForChild("Palettes"))
local Sculpt = require(script.Parent:WaitForChild("Sculpt"))

local Relics = {}

local v3 = Vector3.new
local sin, cos, rad = math.sin, math.cos, math.rad
local BLACK = Color3.new()

---------------------------------------------------------------- floor drawings
-- Point on the floor: angle in degrees (0 = forward), distance from the hero.
local function spot(angle, far, height)
	return v3(sin(rad(angle)) * far, height or 0, -cos(rad(angle)) * far)
end

-- Convex or star-shaped patch from corners given as { angle, distance }.
local function patch(s, corners, height, color, grow)
	local points, center = {}, Vector3.zero
	for i, corner in ipairs(corners) do
		points[i] = spot(corner[1], corner[2], height)
		center += points[i] / #corners
	end
	local shape = s.glow
	local ids, middle = {}, shape:point(center)
	for i, point in ipairs(points) do
		local away = point - center
		ids[i] = shape:point(center + away * (1 + (grow or 0) / math.max(away.Magnitude, 0.05)))
	end
	for i = 1, #ids do
		local a, b = ids[i], ids[i % #ids + 1]
		local up = (shape.points[a] - center):Cross(shape.points[b] - center).Y > 0
		shape:tri(middle, up and a or b, up and b or a, color)
	end
end

-- The same patch in ink, colour and light.
local function mark(s, corners, color, light)
	local c = s.c
	patch(s, corners, 0.01, c.ink, 0.07)
	patch(s, corners, 0.04, color or c.glow)
	if light ~= false then
		patch(s, corners, 0.07, light or c.hot, -0.09)
	end
end

local function hoop(s, radius, width, color, light)
	local c = s.c
	s.glow:ring({ radius = radius + 0.05, width = width + 0.1, segments = 36, bands = { { 0, c.ink } } })
	s.glow:at(CFrame.new(0, 0.03, 0), function(shape)
		shape:ring({ radius = radius, width = width, segments = 36, bands = { { 0, color or c.glow }, { 0.5, light or c.hot } } })
	end)
end

local function around(count, draw, offset)
	for i = 0, count - 1 do
		draw((i + (offset or 0)) / count * 360, i)
	end
end

local rings = {}

function rings.fire(s, r)
	hoop(s, r, 0.16)
	around(16, function(a, i) -- licking flames
		local tall = i % 2 == 0 and 0.75 or 0.45
		mark(s, { { a - 8, r + 0.02 }, { a + 9, r + 0.02 }, { a + 13, r + tall * 0.5 }, { a + 22, r + tall }, { a + 3, r + tall * 0.55 } })
	end)
end

function rings.ice(s, r)
	hoop(s, r, 0.12)
	around(6, function(a)
		mark(s, { { a - 1.6, r * 0.35 }, { a - 2.4, r * 1.02 }, { a, r * 1.24 }, { a + 2.4, r * 1.02 }, { a + 1.6, r * 0.35 } })
		for _, side in ipairs({ -1, 1 }) do
			mark(s, { { a, r * 0.6 }, { a + side * 13, r * 0.86 }, { a + side * 9, r * 0.9 }, { a, r * 0.7 } }, nil, false)
			mark(s, { { a + side * 22, r + 0.08 }, { a + side * 26, r + 0.3 }, { a + side * 30, r + 0.08 }, { a + side * 26, r - 0.14 } })
		end
	end)
end

function rings.storm(s, r)
	local c = s.c
	hoop(s, r, 0.1)
	around(9, function(a) -- bolts chasing each other
		mark(s, { { a, r + 0.12 }, { a + 17, r + 0.5 }, { a + 16, r + 0.26 }, { a + 36, r + 0.44 }, { a + 18, r + 0.06 }, { a + 19, r + 0.28 } }, c.glow, false)
		mark(s, { { a, r - 0.2 }, { a + 14, r - 0.34 }, { a + 26, r - 0.2 }, { a + 14, r - 0.46 } }, c.second, false)
	end)
end

function rings.nature(s, r)
	hoop(s, r, 0.09, s.c.main, s.c.trim)
	around(10, function(a, i) -- leaves and buds on a vine
		local out = i % 2 == 0 and 1 or -1
		mark(s, { { a, r }, { a + 5, r + out * 0.3 }, { a + 15, r + out * 0.52 }, { a + 13, r + out * 0.16 } })
	end)
	around(5, function(a)
		around(5, function(turn)
			local petal = v3(sin(rad(turn)), 0, cos(rad(turn))) * 0.2
			local at = spot(a, r) + petal
			local angle, far = math.deg(math.atan2(at.X, -at.Z)), v3(at.X, 0, at.Z).Magnitude
			mark(s, { { angle - 3.4, far }, { angle, far + 0.17 }, { angle + 3.4, far }, { angle, far - 0.17 } }, s.c.second, false)
		end)
	end, 0.4)
end

function rings.void(s, r)
	local c = s.c
	hoop(s, r, 0.2, c.glow, c.deep)
	around(10, function(a, i) -- sickles turning inwards
		local far = i % 2 == 0 and 0.95 or 0.6
		mark(s, { { a, r + 0.02 }, { a + 8, r + far * 0.6 }, { a + 24, r + far }, { a + 18, r + far * 0.45 }, { a + 17, r + 0.02 } }, i % 2 == 0 and c.glow or c.deep, i % 2 == 0 and c.ink)
	end)
end

function rings.cosmic(s, r)
	local c = s.c
	hoop(s, r, 0.1)
	hoop(s, r * 0.84, 0.05, c.second, c.second)
	around(8, function(a, i)
		local size = i % 2 == 0 and 0.62 or 0.34
		local tone = i % 2 == 0 and c.glow or c.second
		local corners = {}
		for k = 0, 7 do -- four-point star
			local turn, reach = k * 45, k % 2 == 0 and size or size * 0.26
			local at = spot(a, r) + CFrame.Angles(0, rad(-a - turn), 0) * v3(0, 0, -reach)
			corners[k + 1] = { math.deg(math.atan2(at.X, -at.Z)), v3(at.X, 0, at.Z).Magnitude }
		end
		mark(s, corners, tone, c.white)
	end)
end

rings.mist = rings.cosmic

-- Second, inner drawing of the richest skins; it turns the other way.
local function heart(s, r, points)
	local c = s.c
	hoop(s, r, 0.07, c.second, c.second)
	for turn = 0, 1 do -- two crossed polygons
		around(points, function(a)
			local step = 360 / points
			local a1, a2 = a + turn * step / 2, a + step + turn * step / 2
			local wide = 0.045
			for layer, look in ipairs({ { c.ink, wide + 0.05 }, { turn == 0 and c.glow or c.hot, wide } }) do
				local p, q = spot(a1, r, layer * 0.03 + turn * 0.01), spot(a2, r, layer * 0.03 + turn * 0.01)
				local side = (q - p).Unit:Cross(Vector3.yAxis) * look[2]
				local g = s.glow
				g:quad(g:point(p + side), g:point(q + side), g:point(q - side), g:point(p - side), look[1])
			end
		end)
	end
	around(points, function(a)
		mark(s, { { a - 7, r }, { a, r + 0.3 }, { a + 7, r }, { a, r - 0.3 } }, c.second, c.white)
	end)
end

local RADIUS = { 2, 2.35, 2.8, 3.2, 3.7 }

function Relics.circle(skinId)
	local tier, theme = Palettes.tier(skinId), ItemData.Skins[skinId].Theme
	if tier < 2 then
		return {}
	end
	local radius, list = RADIUS[tier], {}
	local function add(name, spin, draw)
		for _, part in ipairs(Sculpt.parts(skinId .. "/" .. name, skinId, draw)) do
			table.insert(list, { part = part, spin = spin })
		end
	end
	add("circle", 0.5, function(s)
		rings[theme](s, radius)
	end)
	if tier >= 4 then
		add("heart", -0.8, function(s)
			heart(s, radius * 0.72, tier == 5 and 4 or 3)
		end)
	end
	if tier >= 5 then
		add("rim", -0.35, function(s, c)
			hoop(s, radius + 1.15, 0.12, c.second, c.white)
			around(12, function(a, i)
				local far = i % 3 == 0 and 0.75 or 0.32
				mark(s, { { a - 3.5, radius + 1.12 }, { a, radius + 1.12 + far }, { a + 3.5, radius + 1.12 }, { a, radius + 0.85 } }, i % 3 == 0 and c.second or c.glow, c.white)
			end)
		end)
	end
	return list
end

---------------------------------------------------------------- relics
local relics = {} -- [skinId] = { count, drawings... }

local function planet(s, size, light, main, dark, ring)
	local list = {}
	for i = 0, 8 do -- hard cloud belts
		local a = rad(i * 22.5 - 90)
		list[i + 1] = { y = sin(a) * size, w = math.max(cos(a), 0.02) * size * 2, d = math.max(cos(a), 0.02) * size * 2, r = 1, color = i < 3 and dark or i == 5 and light or main }
	end
	s:at(CFrame.Angles(0, 0, rad(24)), function()
		s.solid:loft(list, { segments = 12 })
		s:at(CFrame.Angles(rad(90), 0, 0), function()
			s:arc({ radius = size * 1.65, segments = 20, profile = { { -size * 0.3, 0, s.c.white, true }, { 0, size * 0.09, ring, true }, { size * 0.3, 0, ring, true }, { 0, -size * 0.09, ring, true } } })
		end)
	end)
end

function relics.MossDrifter()
	return 2, function(s, c)
		s:blade({ path = { v3(0, -0.35, 0), v3(0.12, 0, 0.05), v3(0, 0.45, 0) }, width = 0.4, core = 0.14, trim = 0.05, face = c.main:Lerp(c.glow, 0.4) })
	end
end

function relics.RoseThorn()
	return 4, function(s, c)
		s:blade({ path = { v3(0, -0.28, 0), v3(0, 0, 0.16), v3(0, 0.3, 0) }, width = 0.46, trim = 0.05, line = c.second, face = c.glow:Lerp(BLACK, 0.1), shade = c.deep })
	end
end

function relics.FrostWarden()
	return 3, function(s)
		s:crystal({ from = v3(0, -0.3, 0), to = v3(0, 0.65, 0), radius = 0.22, foot = 1, neck = 0.3, tail = 0.45 })
	end
end

function relics.StormPulse()
	return 3, function(s, c)
		s:arc({ radius = 0.42, segments = 22, profile = s:hoop(0.14, 0.2) })
		s:bolt({ v3(0.16, 0.4, 0), v3(-0.18, -0.02, 0), v3(0.14, 0.06, 0), v3(-0.14, -0.44, 0) }, 0.32, v3(0, 0, -1), { outline = function(t)
			return 0.35 + sin(math.pi * t) * 0.65
		end, coreColor = c.second })
	end
end

function relics.BloodEclipse()
	return 3, function(s, c)
		s:arc({ radius = 0.42, from = 25, to = 335, sharp = true, segments = 24, profile = { { -0.2, 0, c.hot, true }, { -0.06, 0.12, c.ink }, { 0.12, 0.08, c.glow, true }, { 0.18, 0, c.glow, true }, { 0.12, -0.08, c.glow, true }, { -0.06, -0.12, c.ink } } })
	end
end

function relics.AstralNova()
	return 4, function(s, c)
		planet(s, 0.3, c.hot, c.glow:Lerp(BLACK, 0.15), c.deep, c.second)
	end, function(s, c)
		s:star(0.5, { edge = c.second })
	end
end

function relics.Sunforged()
	return 4, function(s, c)
		s.solid:plate(Sculpt.glint(0.46, 1.4, 8), { thick = 0.14, trim = 0.045, face = c.main, edge = c.trim, border = c.trim })
		s.glow:plate(Sculpt.polygon(0.2, 4), { thick = 0.3, bevel = 0.07, face = c.white, edge = c.hot })
	end
end

function relics.StarEater()
	return 6, function(s, c)
		planet(s, 0.36, c.second, c.glow:Lerp(BLACK, 0.2), c.ink, c.second)
	end, function(s, c)
		s:star(0.55, { edge = c.second })
	end, function(s, c)
		planet(s, 0.24, c.white, c.second:Lerp(BLACK, 0.15), Color3.fromRGB(150, 60, 30), c.glow)
	end
end

function relics.ThunderKing()
	return 6, function(s, c)
		s:bolt({ v3(0.22, 0.62, 0), v3(-0.24, 0, 0), v3(0.2, 0.08, 0), v3(-0.2, -0.7, 0) }, 0.42, v3(0, 0, -1), { line = c.trim, outline = function(t)
			return 0.3 + sin(math.pi * t) * 0.7
		end })
	end, function(s, c)
		s:arc({ radius = 0.34, segments = 20, profile = s:hoop(0.16, 0.22, { line = c.second }) })
		s.glow:plate(Sculpt.polygon(0.2, 4), { thick = 0.2, bevel = 0.05, face = c.white, edge = c.glow })
	end
end

function Relics.orbit(skinId)
	if not relics[skinId] then
		return {}
	end
	local drawings = { relics[skinId]() }
	local count, list = table.remove(drawings, 1), {}
	for i = 1, count do
		local kind = (i - 1) % #drawings + 1
		local relic = {}
		for k, part in ipairs(Sculpt.parts(skinId .. "/relic" .. kind, skinId, drawings[kind])) do
			relic[k] = part
		end
		list[i] = relic
	end
	return list
end

return Relics
