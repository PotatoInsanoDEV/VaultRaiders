--!optimize 2
-- The oversized effects of the ultimate skills; the other moves are in Vfx.client and
-- the button is in SkillBar.client. Every wave lands exactly when the server deals its
-- damage: Delay + (n - 1) * Interval of ClassData.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = require(Modules:WaitForChild("Remotes"))
local ClassData = require(Modules:WaitForChild("ClassData"))
local ItemData = require(Modules:WaitForChild("ItemData"))
local MeshKit = require(Modules:WaitForChild("MeshKit"))
local Kit = require(script.Parent:WaitForChild("VfxKit"))
local Energy = require(script.Parent:WaitForChild("Energy"))

local v2, v3, rgb = Vector2.new, Vector3.new, Color3.fromRGB
local sin, cos, rad, clamp = math.sin, math.cos, math.rad, math.clamp
local TAU = math.pi * 2
local UP = Vector3.yAxis
local random = Kit.Random

---------------------------------------------------------------- drawings
local DRAW = {}

local function mirrored(half) -- closed outline from its right half, bottom to top
	local list = table.clone(half)
	for i = #half, 1, -1 do
		if half[i].X > 0.001 then
			table.insert(list, v2(-half[i].X, half[i].Y))
		end
	end
	return list
end

-- Flat line through `points` in the XZ plane, `width` wide; `closed` joins its ends.
local function line(shape, points, width, height, color, closed)
	local n, rows = #points, {}
	for i, at in ipairs(points) do
		local before = points[i - 1] or closed and points[n] or at
		local after = points[i + 1] or closed and points[1] or at
		local a, b = at - before, after - at
		a, b = a.Magnitude > 0 and a.Unit or b.Unit, b.Magnitude > 0 and b.Unit or a.Unit
		local along = (a + b).Unit
		local side = v3(-along.Z, 0, along.X) * (width / 2 / math.max(along:Dot(a), 0.45))
		rows[i] = { shape:point(at - side + UP * height), shape:point(at + side + UP * height) }
	end
	for i = 1, closed and n or n - 1 do
		local a, b = rows[i], rows[i % n + 1]
		shape:quad(a[1], b[1], b[2], a[2], color)
	end
end

local function circle(radius, count, center)
	local points = {}
	for i = 1, count do
		local angle = i / count * TAU
		points[i] = (center or Vector3.zero) + v3(sin(angle), 0, -cos(angle)) * radius
	end
	return points
end

-- Tapering strand of nested skins, widest first. All but the last are inside out, so
-- only their far side shows and every angle has clean bands: { colour, size, extra }.
local function strand(shape, path, radius, steps, sides, layers)
	for index, layer in ipairs(layers) do
		local previous
		for i = 0, steps do
			local t = i / steps
			local along = (path(t + 0.01) - path(t - 0.01)).Unit
			local side = along:Cross(math.abs(along.Y) > 0.9 and Vector3.xAxis or UP).Unit
			local out, r = side:Cross(along), radius(t) * layer[2] + layer[3]
			local row = {}
			for k = 1, sides do
				local angle = k / sides * TAU
				row[k] = shape:point(path(t) + side * cos(angle) * r + out * sin(angle) * r)
			end
			for k = 1, previous and sides or 0 do
				local j = k % sides + 1
				if index < #layers then
					shape:quad(previous[k], previous[j], row[j], row[k], layer[1])
				else
					shape:quad(previous[j], previous[k], row[k], row[j], layer[1])
				end
			end
			previous = row
		end
	end
end


-- Closed star polygon with `points` corners, joining every `skip`th one.
local function polygram(radius, points, skip, turn)
	local list = {}
	for i = 0, points - 1 do
		local angle = (i * skip / points + (turn or 0)) * TAU
		list[i + 1] = v3(sin(angle), 0, -cos(angle)) * radius
	end
	return list
end

-- Great seal, radius 10, with the star of its class in the middle.
local function seal(shape, p, stars)
	local function inked(points, width)
		line(shape, points, width + 0.34, 0, p.dark, true)
		line(shape, points, width, 0.02, p.main, true)
		line(shape, points, width * 0.36, 0.04, p.white, true)
	end
	inked(polygram(9.6, 72, 1), 0.62)
	inked(polygram(8.3, 60, 1), 0.24)
	inked(polygram(3, 30, 1), 0.36)
	for _, star in ipairs(stars) do
		inked(polygram(8.2, star[1], star[2], star[3]), 0.38)
	end
	for i = 0, 23 do -- marks between the outer circles
		local tall = i % 2 == 0 and 0.42 or 0.24
		local corners = {}
		for k, corner in ipairs({ v3(0, 0.02, -8.95 + tall), v3(0.2, 0.02, -8.95), v3(0, 0.02, -8.95 - tall), v3(-0.2, 0.02, -8.95) }) do
			corners[k] = shape:point(CFrame.Angles(0, i / 24 * TAU, 0) * corner)
		end
		shape:quad(corners[1], corners[2], corners[3], corners[4], i % 2 == 0 and p.rim or p.light)
	end
end
function DRAW.sealWarrior(shape, p)
	seal(shape, p, { { 8, 3 } })
end
function DRAW.sealMage(shape, p)
	seal(shape, p, { { 3, 1 }, { 3, 1, 1 / 6 }, { 12, 5 } })
end
function DRAW.sealArcher(shape, p)
	seal(shape, p, { { 5, 2 }, { 5, 2, 0.1 } })
end

-- Blade of the titan, 19 high, point at the origin, flat towards +Z and -Z.
function DRAW.blade(shape, p)
	local edge = mirrored({ v2(0, 0), v2(1.15, 2.6), v2(0.95, 3.4), v2(1.6, 4.8), v2(1.25, 9.6), v2(1.9, 12), v2(1.15, 14) })
	shape:plate(edge, { thick = 0.5, bevel = 0.24, trim = 0.17, edge = p.white, border = p.main, face = p.dark })
	shape:plate(mirrored({ v2(0, 1.7), v2(0.3, 3.4), v2(0.2, 11), v2(0, 13) }), { thick = 0.7, bevel = 0.1, edge = p.light, face = p.white })
	for i = 0, 4 do -- burning runes beside the core
		for _, side in ipairs({ -1, 1 }) do
			shape:at(CFrame.new(side * 0.74, 5.2 + i * 1.5, 0), function(rune)
				rune:plate({ v2(-0.16, -0.42), v2(0.18, -0.14), v2(0.13, 0.46), v2(-0.18, 0.16) }, { thick = 0.56, bevel = 0.03, edge = p.deep, face = p.rim })
			end)
		end
	end
	shape:at(CFrame.new(0, 4.6, 0), function(hilt)
		local horn = { v2(0.2, 9), v2(1.5, 8.8), v2(2.9, 7.9), v2(4, 5.9), v2(4.3, 8.1), v2(3.3, 9.9), v2(1.7, 10.6), v2(0.2, 10.4) }
		for _, side in ipairs({ 1, -1 }) do
			hilt:at(CFrame.identity, function(half)
				half:plate(horn, { thick = 0.9, bevel = 0.12, trim = 0.13, edge = p.light, border = p.main, face = p.dark })
				half:plate({ v2(0.5, 10.1), v2(1.4, 10.2), v2(2.6, 12.2), v2(1, 11.1) }, { thick = 0.5, bevel = 0.08, trim = 0.06, edge = p.light, border = p.main, face = p.dark })
			end, v3(side, 1, 1))
		end
		hilt:plate({ v2(0, 8.4), v2(0.7, 9.7), v2(0, 11), v2(-0.7, 9.7) }, { thick = 1.2, bevel = 0.14, trim = 0.1, edge = p.main, border = p.white, face = p.rim })
		local rings = {}
		for i = 0, 6 do
			local fat = i % 2 == 0 and 0.62 or 0.46
			table.insert(rings, { y = 10.4 + i * 0.42, w = fat, d = fat, r = 1, color = i % 2 == 0 and p.main or p.dark })
		end
		hilt:loft(rings, { segments = 8 })
		hilt:plate({ v2(0, 12.6), v2(0.62, 13.3), v2(0, 14.4), v2(-0.62, 13.3) }, { thick = 0.8, bevel = 0.12, trim = 0.08, edge = p.light, border = p.main, face = p.dark })
	end)
end

-- Light torn off by something that falls: 10 long towards +Y, wide at the origin.
function DRAW.tail(shape, p)
	local layers = { { p.dark, 1, 0.14 }, { p.deep, 1, 0.05 }, { p.main, 0.92, 0 }, { p.light, 0.66, 0 }, { p.white, 0.42, 0 } }
	strand(shape, function(t)
		return UP * (10 * t - 0.6)
	end, function(t)
		t = clamp(t, 0, 1)
		return (1 - t) ^ 1.1 * math.min(1, t * 8 + 0.3)
	end, 14, 9, layers)
	for i = 0, 3 do -- loose tongues around it
		local angle = i / 4 * TAU
		strand(shape, function(t)
			local a = angle + t * 1.5
			return v3(sin(a), 0, cos(a)) * (0.7 + 0.75 * sin(t * 2.6)) + UP * (t * (5 + i) + 0.3)
		end, function(t)
			return 0.34 * sin(math.pi * clamp(t, 0, 1) ^ 0.7)
		end, 9, 6, { { i % 2 == 0 and p.deep or p.rim, 1, 0.08 }, { p.main, 1, 0 }, { p.light, 0.6, 0 } })
	end
end

-- Ball made of coloured cells: paint(latitude, longitude, direction) -> Color3.
local function globe(shape, radius, rows, columns, paint, inside)
	local function direction(row, column)
		local a, b = column / columns * TAU, row / rows * math.pi
		return v3(sin(b) * cos(a), cos(b), sin(b) * sin(a))
	end
	for row = 0, rows - 1 do
		for column = 0, columns - 1 do
			local color = paint(row / rows, column / columns, direction(row + 0.5, column + 0.5))
			local a, b = shape:point(direction(row, column) * radius), shape:point(direction(row, column + 1) * radius)
			local c, d = shape:point(direction(row + 1, column + 1) * radius), shape:point(direction(row + 1, column) * radius)
			if inside then
				shape:quad(d, c, b, a, color)
			else
				shape:quad(a, b, c, d, color)
			end
		end
	end
end
local function plain(color)
	return function()
		return color
	end
end

-- Black hole, radius 1: only the far side of its inside-out shells shows, as thin rims.
function DRAW.hole(shape, p)
	for _, skin in ipairs({ { 1.42, p.dark }, { 1.33, p.deep }, { 1.24, p.main }, { 1.15, p.light }, { 1.08, p.white } }) do
		globe(shape, skin[1], 14, 28, plain(skin[2]), true)
	end
	globe(shape, 1, 14, 28, plain(Color3.new()))
end

-- Whirl of torn light, radius 10, flat; it turns towards smaller angles.
function DRAW.whirl(shape, p)
	local function arm(start, sweep, far, near, width, height, bands)
		local previous
		for i = 0, 44 do
			local t = i / 44
			local angle = start + sweep * t
			local r, fat = far + (near - far) * t ^ 0.8, width * sin(math.pi * t ^ 0.75) ^ 0.8 * (1 - 0.35 * t)
			local row = {}
			for b = 0, #bands do
				local reach = r + fat * (0.5 - b / #bands)
				row[b] = shape:point(v3(sin(angle) * reach, height, -cos(angle) * reach))
			end
			for b = 1, previous and #bands or 0 do
				shape:quad(previous[b - 1], row[b - 1], row[b], previous[b], bands[b])
			end
			previous = row
		end
	end
	for i = 0, 2 do
		local start = i / 3 * TAU
		arm(start, 4.4, 9.4, 2.6, 2.7, i * 0.06, { p.dark, p.deep, p.main, p.main, p.light, p.white, p.white })
		arm(start + 1, 2.6, 10, 5.4, 0.8, 0.2 + i * 0.05, { p.dark, p.rim, p.dark })
		arm(start + 0.4, 3, 7.4, 3, 0.7, 0.36 + i * 0.05, { p.main, p.white, p.white })
	end
end

---- planets: their own colours, the same for every palette
local SPACE = rgb(14, 8, 24)

-- Ball with smooth coloured areas: field(direction) -> number, `areas` are
-- { up to this value, colour } from low to high.
local function world(shape, field, areas)
	local ROWS, COLUMNS = 16, 28
	local function corner(row, column)
		local a, b = column / COLUMNS * TAU, row / ROWS * math.pi
		local at = v3(sin(b) * cos(a), cos(b), sin(b) * sin(a))
		return { at = at, value = field(at) }
	end
	local function clip(polygon, level, side) -- keeps the part on one side of a level
		local kept = {}
		for i, one in ipairs(polygon) do
			local two = polygon[i % #polygon + 1]
			local d1, d2 = (one.value - level) * side, (two.value - level) * side
			if d1 >= 0 then
				table.insert(kept, one)
			end
			if (d1 >= 0) ~= (d2 >= 0) then
				table.insert(kept, { at = one.at:Lerp(two.at, d1 / (d1 - d2)), value = level })
			end
		end
		return kept
	end
	local function triangle(a, b, c)
		local low = -math.huge
		for _, area in ipairs(areas) do
			local polygon = clip(clip({ a, b, c }, low, 1), area[1], -1)
			for i = 3, #polygon do
				shape:tri(shape:point(polygon[1].at), shape:point(polygon[i - 1].at), shape:point(polygon[i].at), area[2])
			end
			low = area[1]
		end
	end
	for row = 0, ROWS - 1 do
		for column = 0, COLUMNS - 1 do
			local a, b, c, d = corner(row, column), corner(row, column + 1), corner(row + 1, column + 1), corner(row + 1, column)
			if row > 0 then
				triangle(a, b, c)
			end
			if row < ROWS - 1 then
				triangle(a, c, d)
			end
		end
	end
	globe(shape, 1.08, 10, 20, plain(SPACE), true)
end

function DRAW.planet1(shape) -- giant with a ring
	world(shape, function(at)
		return at.Y + sin(math.atan2(at.Z, at.X) * 3) * 0.05
	end, {
		{ -0.72, rgb(150, 52, 78) }, { -0.42, rgb(255, 170, 92) }, { -0.3, rgb(255, 236, 190) }, { -0.02, rgb(232, 104, 66) },
		{ 0.2, rgb(255, 196, 120) }, { 0.3, rgb(150, 52, 78) }, { 0.6, rgb(255, 224, 164) }, { 2, rgb(232, 104, 66) },
	})
	local ring = { { 1.36, 1.44, SPACE }, { 1.44, 1.72, rgb(255, 232, 180) }, { 1.72, 1.8, SPACE }, { 1.8, 2.12, rgb(236, 128, 92) }, { 2.12, 2.21, SPACE } }
	local tilt = CFrame.Angles(0.4, 0, 0.35)
	for i = 0, 35 do
		local a, b = tilt * CFrame.Angles(0, i / 36 * TAU, 0), tilt * CFrame.Angles(0, (i + 1) / 36 * TAU, 0)
		for _, band in ipairs(ring) do
			local near, far = v3(0, 0, -band[1]), v3(0, 0, -band[2])
			local q, r, t, u = shape:point(a * near), shape:point(b * near), shape:point(b * far), shape:point(a * far)
			shape:quad(q, r, t, u, band[3])
			shape:quad(q, u, t, r, band[3])
		end
	end
end
function DRAW.planet2(shape) -- black crust over lava
	world(shape, function(at)
		return math.abs(math.noise(at.X * 1.9 + 5, at.Y * 1.9, at.Z * 1.9))
	end, { { 0.045, rgb(255, 244, 170) }, { 0.1, rgb(255, 128, 30) }, { 0.15, rgb(190, 40, 34) }, { 0.32, rgb(70, 32, 42) }, { 2, rgb(42, 22, 34) } })
end
function DRAW.planet3(shape) -- seas, land and ice
	world(shape, function(at)
		local land = math.noise(at.X * 1.5, at.Y * 1.5 + 9, at.Z * 1.5)
		return math.abs(at.Y) > 0.72 + land * 0.2 and 1 + math.abs(at.Y) or land
	end, { { -0.14, rgb(34, 92, 206) }, { 0.06, rgb(52, 160, 242) }, { 0.11, rgb(255, 236, 170) }, { 0.6, rgb(82, 206, 118) }, { 3, rgb(242, 251, 255) } })
end

-- Fat five-point star, radius 1, facing -Z and +Z, with cut faces.
function DRAW.star(shape, p)
	local function corner(i, k, z)
		local angle, r = i / 10 * TAU, i % 2 == 0 and 1 or 0.5
		return shape:point(v3(sin(angle) * r * k, cos(angle) * r * k, z))
	end
	for _, face in ipairs({ 1, -1 }) do
		for i = 0, 9 do
			local function tri(a, b, c, color)
				if face == 1 then
					shape:tri(a, c, b, color)
				else
					shape:tri(a, b, c, color)
				end
			end
			local steps = { { 1.24, 1.05, p.dark, 0, 0.12 }, { 1.05, 0.86, p.main, 0.12, 0.2 } }
			for _, ring in ipairs(steps) do
				local a, b = corner(i, ring[1], face * ring[4]), corner(i + 1, ring[1], face * ring[4])
				local c, d = corner(i + 1, ring[2], face * ring[5]), corner(i, ring[2], face * ring[5])
				tri(a, b, c, ring[3])
				tri(a, c, d, ring[3])
			end
			tri(shape:point(v3(0, 0, face * 0.52)), corner(i, 0.86, face * 0.2), corner(i + 1, 0.86, face * 0.2), i % 2 == 0 and p.white or p.light)
		end
	end
end

-- Sun of the colossus, radius 10, flat: two rings and burning rays.
function DRAW.sun(shape, p)
	for i = 0, 15 do
		local long = i % 2 == 0
		local turn = CFrame.Angles(0, i / 16 * TAU, 0)
		local reach = long and 10 or 8.2
		for depth, layer in ipairs({ { 1, p.dark }, { 0.8, long and p.main or p.deep }, { 0.52, p.light }, { 0.26, p.white } }) do
			local wide, tip = 0.95 * layer[1], 5.4 + (reach - 5.4) * (1 - (depth - 1) * 0.1)
			local left, right = {}, {}
			for k = 0, 6 do -- a ray that bends like a flame
				local t = k / 6
				local along = 5 + (tip - 5) * t
				local bend = sin(t * 4.4) * 0.5 * t
				local fat = wide * (1 - t) ^ 0.8
				left[k] = shape:point(turn * v3(bend - fat, depth * 0.02, -along))
				right[k] = shape:point(turn * v3(bend + fat, depth * 0.02, -along))
			end
			for k = 1, 6 do
				shape:quad(left[k - 1], right[k - 1], right[k], left[k], layer[2])
			end
		end
	end
	for _, ring in ipairs({ { 5.1, 1.15, p.dark, 0.1 }, { 5.1, 0.8, p.main, 0.12 }, { 5.1, 0.42, p.white, 0.14 }, { 3.9, 0.5, p.dark, 0.1 }, { 3.9, 0.22, p.light, 0.12 } }) do
		line(shape, polygram(ring[1], 48, 1), ring[2], ring[4], ring[3], true)
	end
end

-- Hammer of the colossus: handle along -Z from the origin, head 12 studs away.
function DRAW.maul(shape, p)
	local function rod(from, to, radius, color)
		strand(shape, function(t)
			return v3(0, 0, from + (to - from) * t)
		end, plain(radius), 1, 8, { { color, 1, 0 } })
	end
	rod(0, -10, 0.42, p.dark)
	for i = 0, 5 do
		rod(-0.6 - i * 1.5, -0.95 - i * 1.5, 0.56, p.main)
	end
	shape:at(CFrame.new(0, 0, -12), function(head)
		local rings = {}
		local function ring(y, size, color)
			table.insert(rings, { y = y, w = size, d = size * 0.92, r = 0.25, color = color })
		end
		ring(-3.7, 3.4, p.white) ring(-3.5, 4.1, p.white) ring(-3.4, 4.2, p.light) ring(-3.1, 4.3, p.light)
		ring(-3.09, 4.4, p.main) ring(-2.5, 4.4, p.main) ring(-2.49, 4.2, p.dark) ring(-1.3, 3.7, p.dark)
		ring(-1.29, 3.9, p.main) ring(-0.95, 3.9, p.main) ring(-0.94, 3.5, p.dark) ring(0.94, 3.5, p.dark)
		ring(0.95, 3.9, p.main) ring(1.29, 3.9, p.main) ring(1.3, 3.7, p.dark) ring(2.49, 4.2, p.dark)
		ring(2.5, 4.4, p.main) ring(3.09, 4.4, p.main) ring(3.1, 4.3, p.light) ring(3.4, 4.2, p.light)
		ring(3.5, 4.1, p.white) ring(3.7, 3.4, p.white)
		head:loft(rings, { segments = 16 })
		for _, side in ipairs({ 1, -1 }) do -- a sun on both cheeks
			head:at(CFrame.new(side * 1.85, 0, 0) * CFrame.Angles(0, rad(90), 0), function(cheek)
				cheek:plate(MeshKit.starOutline(8, 1.35, 0.75), { thick = 0.5, bevel = 0.08, trim = 0.12, edge = p.dark, border = p.light, face = p.rim })
			end)
		end
	end)
end

local SOLID = { planet1 = true, planet2 = true, planet3 = true } -- lit by the world, not neon
local FLAT = { sealWarrior = true, sealMage = true, sealArcher = true, whirl = true, sun = true }

---------------------------------------------------------------- parts on loan
local MAX_SCENES = 40
local shelves = {} -- [kind .. colours] = { size, center, spare parts... }

local function shelfOf(kind, palette)
	return kind .. "/" .. palette.main:ToHex() .. palette.light:ToHex()
end

local function newPart(kind, palette)
	return MeshKit.part("Ultimate/" .. shelfOf(kind, palette), function(shape)
		DRAW[kind](shape, palette)
	end, { twoSided = FLAT[kind] })
end

-- Bakes a drawing the first time (yields). False when meshes cannot be made here.
local function ready(kind, palette)
	local key = shelfOf(kind, palette)
	if not shelves[key] then
		local ok, part = pcall(newPart, kind, palette)
		if not ok then
			return false
		end
		shelves[key] = shelves[key] or { size = part.Size, center = -part.PivotOffset.Position }
		part:Destroy()
	end
	return true
end

local folder = Instance.new("Folder")
folder.Name = "UltimateShapes"
folder.Parent = workspace

local function take(kind, palette)
	local shelf = shelves[shelfOf(kind, palette)]
	local part = table.remove(shelf)
	if not part then
		part = newPart(kind, palette)
		part.Anchored, part.CastShadow = true, false
		part.Material = SOLID[kind] and Enum.Material.SmoothPlastic or Enum.Material.Neon
	end
	part.Transparency = 1
	part.Parent = folder
	return { part = part, shelf = shelf }
end

local scenes, clock = {}, nil
local moving, frames = {}, {}

-- `scale` is a number or a Vector3; `fade` is the transparency (0 when left out).
local function place(piece, frame, scale, fade)
	scale = type(scale) == "number" and Vector3.one * scale or scale
	piece.part.Size = (piece.shelf.size * scale):Max(Vector3.one * 0.02)
	piece.part.Transparency = fade or 0
	table.insert(moving, piece.part)
	table.insert(frames, frame * CFrame.new(piece.shelf.center * scale))
end

local function step()
	local now = os.clock()
	for i = #scenes, 1, -1 do
		local scene = scenes[i]
		local age = now - scene.began
		local ok, alive = true, false
		if age < scene.life then
			ok, alive = pcall(scene.draw, age)
			if not ok then
				warn("[Ultimate] " .. tostring(alive))
			end
		end
		if not ok or alive == false then
			for _, piece in ipairs(scene.pieces) do
				piece.part.Parent = nil
				table.insert(piece.shelf, piece.part)
			end
			table.remove(scenes, i)
		end
	end
	if #moving > 0 then
		workspace:BulkMoveTo(moving, frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moving)
		table.clear(frames)
	end
	if #scenes == 0 then
		clock:Disconnect()
		clock = nil
	end
end

-- Lends the pieces to `body(pieces)`, which returns draw(age); false ends it early.
-- A late bake does not shift the moment: `age` counts from this call.
local function show(palette, kinds, life, body)
	local began = os.clock()
	task.spawn(function()
		for _, kind in ipairs(kinds) do
			if not ready(kind, palette) then
				return
			end
		end
		if #scenes >= MAX_SCENES or os.clock() - began > life then
			return
		end
		local pieces = {}
		for i, kind in ipairs(kinds) do
			pieces[i] = take(kind, palette)
		end
		table.insert(scenes, { began = began, life = life, pieces = pieces, draw = body(pieces) })
		clock = clock or RunService.RenderStepped:Connect(step)
	end)
end

local function easeOut(t)
	return 1 - (1 - clamp(t, 0, 1)) ^ 3
end

local function overshoot(t)
	t = clamp(t, 0, 1) - 1
	return 1 + 2.7 * t ^ 3 + 1.7 * t ^ 2
end

---------------------------------------------------------------- who is casting
-- Skill colours of a class without a skin, the same as in Vfx.client.
local COLORS = {
	Warrior = { white = rgb(255, 252, 236), light = rgb(255, 216, 92), main = rgb(255, 142, 18), deep = rgb(158, 24, 14), dark = rgb(15, 8, 9), rim = rgb(255, 50, 44) },
	Mage = { white = rgb(246, 252, 255), light = rgb(140, 232, 255), main = rgb(62, 118, 255), deep = rgb(66, 30, 178), dark = rgb(10, 7, 24), rim = rgb(200, 84, 255) },
	Archer = { white = rgb(250, 255, 236), light = rgb(204, 255, 126), main = rgb(58, 224, 84), deep = rgb(8, 104, 76), dark = rgb(6, 18, 15), rim = rgb(255, 210, 78) },
	Tank = { white = rgb(255, 254, 240), light = rgb(255, 236, 138), main = rgb(255, 182, 34), deep = rgb(196, 82, 12), dark = rgb(20, 12, 20), rim = rgb(154, 98, 255) },
}

local function paletteOf(character, color)
	local skin = character and ItemData.Skins[character:GetAttribute("Skin")]
	return skin and Energy.palette(skin.Primary) or character and COLORS[character:GetAttribute("Class")] or Energy.palette(color)
end

local busyUntil = {} -- end of each ultimate that is running
-- `character` is nil when the caster has not reached this client.
local function castOf(class, origin, target, color, character)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local ahead = v3(origin.LookVector.X, 0, origin.LookVector.Z)
	local drop = humanoid and root and humanoid.HipHeight + root.Size.Y / 2 or 2.8
	local awake = character ~= nil and character:GetAttribute("Awakened") ~= nil

	-- fewer small pieces for the ultimates of others when several run or they are far
	local now, running = os.clock(), 0
	for i = #busyUntil, 1, -1 do
		if busyUntil[i] < now then
			table.remove(busyUntil, i)
		else
			running += 1
		end
	end
	table.insert(busyUntil, now + 4)
	local own = root ~= nil and character == Players.LocalPlayer.Character
	return {
		data = ClassData[class].Ultimate,
		root = root,
		start = origin.Position,
		look = ahead.Magnitude > 0.01 and ahead.Unit or -Vector3.zAxis,
		ground = v3(target.X, origin.Position.Y - drop, target.Z),
		drop = drop,
		palette = paletteOf(character, color),
		awake = awake,
		big = awake and 1.25 or 1,
		detail = own and 1 or (running > 1 or Kit.viewDistance(origin.Position) > 130) and 0.4 or 0.8,
	}
end

local function many(cast, count)
	return math.floor(count * cast.detail + 0.5)
end

local function around(angle, distance)
	return v3(sin(angle), 0, -cos(angle)) * distance
end

---------------------------------------------------------------- shared pieces
local function announce(cast, position)
	Kit.flash(position, cast.palette.main, 0.28)
	Kit.fovPunch(position, 14)
end

-- Runs wave(n) at the instants when the server deals the damage.
local function waves(cast, wave)
	for tick = 1, cast.data.Ticks do
		task.delay(cast.data.Delay + (tick - 1) * cast.data.Interval, wave, tick)
	end
end

local function blow(cast, position, size)
	size = math.min(size * cast.big, Kit.viewDistance(position) * 0.4)
	Energy.impact(position, cast.palette, { size = size, streaks = many(cast, 7), glints = many(cast, 3), ring = false })
	Kit.light(Kit.anchor(position, 0.5), cast.palette.main, 20 + size * 3, 4, 0.5)
end

local function quake(cast, ground, radius, time)
	Energy.cracks(ground, cast.palette, { radius = radius, time = time, slabs = many(cast, 10), rocks = many(cast, 7) })
end

-- Black lightning of an awakened hero.
local function dread(cast, ground, radius, count)
	for _ = 1, cast.awake and math.max(2, many(cast, count)) or 0 do
		local foot = ground + around(random:NextNumber(0, TAU), radius * random:NextNumber(0.35, 1))
		if Kit.viewDistance(foot) > 14 then
			Energy.thorns(foot + v3(random:NextNumber(-5, 5), random:NextNumber(18, 28), random:NextNumber(-5, 5)), foot, cast.palette, { width = 0.8, time = 0.4 })
		end
	end
end

-- Great seal: opens, turns, closes. `frame` has its face up.
local function seal(cast, kind, frame, radius, life, spin)
	show(cast.palette, { kind }, life, function(pieces)
		return function(age)
			local wide = radius / 10 * overshoot(age / 0.3) * clamp((life - age) / 0.25, 0.01, 1)
			place(pieces[1], frame * CFrame.Angles(0, age * spin, 0), v3(wide, 3, wide))
		end
	end)
end

local effects = {}

---------------------------------------------------------------- Julgamento do Titã
-- A titanic blade leaves a seal in the sky, falls at the first wave, shakes the floor at
-- the second and breaks into light at the third.
function effects.UltWarrior(cast)
	local data, palette = cast.data, cast.palette
	local foot = cast.ground + cast.look * 21 * cast.big -- far enough ahead for the camera to see it whole
	local first, last = data.Delay, data.Delay + (data.Ticks - 1) * data.Interval
	announce(cast, cast.start)
	seal(cast, "sealWarrior", CFrame.new(cast.ground + UP * 0.12), data.Radius, first + 0.25, 0.5)
	seal(cast, "sealWarrior", CFrame.new(foot + UP * 34), 16, first + 0.2, -1.4)
	if cast.root then
		Energy.flames(cast.root, palette, { drop = cast.drop, count = many(cast, 14), time = first })
	end

	local size = 1.8 * cast.big
	local aim = CFrame.lookAt(foot, foot + cast.look)
	show(palette, { "blade", "tail" }, last + 0.35, function(pieces)
		return function(age)
			local fall = clamp((age - first + 0.24) / 0.24, 0, 1) ^ 2
			local emerge = easeOut((age - 0.25) / 0.6)
			local height = (36 - 22 * emerge) * (1 - fall) - 4.5 * size * fall
			local shiver = age > first and sin(age * 90) * 0.35 * math.max(0, 1 - (age - first) * 3) or 0
			local out = clamp((age - last) / 0.35, 0, 1)
			local frame = aim * CFrame.new(shiver, height, 0)
			place(pieces[1], frame, v3(size * (1 - out), size * (1 + out * 0.25), size * (1 - out)))
			local glow = fall > 0 and age < first + 0.12 and 1 or 0.01
			place(pieces[2], frame * CFrame.new(0, 3, 0), v3(4.4, 4, 4.4) * glow * cast.big)
		end
	end)

	waves(cast, function(tick)
		Kit.shake(foot, tick == 1 and 3 or 2)
		Energy.ring(foot + UP, palette, { radius = data.Radius * (0.5 + tick * 0.1), time = 0.5 })
		dread(cast, cast.ground, data.Radius, 5)
		if tick == 1 then
			quake(cast, foot, data.Radius * 0.62, 2.4)
			Energy.cracks(cast.ground, palette, { radius = data.Radius * 0.55, time = 2.4, slabs = 0, rocks = many(cast, 5) })
			blow(cast, foot + UP * 5, 12)
		elseif tick < data.Ticks then
			for i = 1, math.max(3, many(cast, 5)) do
				local spot = cast.ground + around(i / 5 * TAU + 0.3, 20)
				if Kit.viewDistance(spot) > 20 then
					Energy.pillar(spot, palette, { radius = 2.6, height = 16, time = 0.6 })
				end
			end
		else
			Energy.pillar(foot, palette, { radius = 5 * cast.big, height = 110, time = 0.9 })
			blow(cast, foot + UP * 9, 15)
			for _, side in ipairs({ -1, 1 }) do -- the last cut crosses the whole circle
				Energy.slash(aim * CFrame.new(0, 10, 4) * CFrame.Angles(rad(30), 0, side * rad(36)), palette, { radius = 20, side = side, time = 0.55 })
			end
		end
	end)
end

---------------------------------------------------------------- Devorador de Planetas
-- A black hole with six planets around it; each wave swallows one. Then it bursts.
function effects.UltMage(cast)
	local data, palette = cast.data, cast.palette
	local center = cast.ground + UP * 11
	local last = data.Delay + (data.Ticks - 1) * data.Interval
	local burst = last + 0.3
	announce(cast, cast.start)
	seal(cast, "sealMage", CFrame.new(cast.ground + UP * 0.12), data.Radius, burst, -0.9)
	Kit.light(Kit.anchor(center, burst), palette.main, 60, 3)

	local tilt = CFrame.lookAt(center, center + cast.look) * CFrame.Angles(rad(24), 0, rad(-13))
	local pulse = 0
	show(palette, { "hole", "whirl", "whirl" }, burst, function(pieces)
		return function(age)
			local open = overshoot((age - 0.12) / 0.45) * (1 - clamp((age - last - 0.08) / 0.2, 0, 1) ^ 2)
			pulse *= 0.86
			local size = math.max(open, 0.01) * cast.big
			place(pieces[1], CFrame.new(center), (5 + pulse) * size)
			place(pieces[2], tilt * CFrame.Angles(0, age * 7, 0), v3(1.55, 1.4, 1.55) * size * (1 + pulse * 0.1))
			place(pieces[3], CFrame.new(cast.ground + UP * 0.3) * CFrame.Angles(0, age * 3.4, 0), v3(2.6, 0.4, 2.6) * size)
		end
	end)

	for i = 1, data.Ticks do -- planets orbit, then fall in one after the other
		local kind = "planet" .. (i - 1) % 3 + 1
		local eaten = data.Delay + (i - 1) * data.Interval
		local size = (i == data.Ticks and 5 or 2.4 + i % 3 * 0.6) * cast.big
		local start, height = i / data.Ticks * TAU, (i % 2 == 0 and 5 or -2)
		show(palette, { kind }, eaten, function(pieces)
			return function(age)
				local fall = clamp((age - eaten + 0.75) / 0.75, 0, 1)
				local far = (17 + i % 3 * 2.5) * (1 - fall ^ 2.4)
				local spot = tilt * (around(start + age * 1.3 + fall ^ 2 * 3.4, far) + UP * height * (1 - fall))
				local grow = overshoot((age - i * 0.06) / 0.3) * size
				-- pulled long towards the hole
				local stretch = 1 + fall ^ 3 * 1.6
				local thin = math.max(grow * (1 - fall ^ 4 * 0.75), 0.02)
				local frame = (center - spot).Magnitude > 0.1 and CFrame.lookAt(spot, center) or CFrame.new(spot)
				place(pieces[1], frame * CFrame.Angles(0, 0, age * 0.8), v3(thin, thin, thin * stretch))
			end
		end)
	end

	waves(cast, function(tick)
		pulse = 1.4
		Kit.shake(center, 1.1)
		Energy.ring(center, palette, { radius = 15 + tick * 1.6, time = 0.4, normal = tilt.UpVector })
		for _ = 1, many(cast, 2) do
			Energy.glint(center + random:NextUnitVector() * 6, palette, { size = 5 })
		end
		dread(cast, cast.ground, data.Radius * 0.8, 4)
	end)
	task.delay(burst, function()
		Kit.shake(center, 2.6)
		blow(cast, center, 17)
		for i = 0, 2 do
			Energy.ring(center, palette, { radius = data.Radius * (1 - i * 0.14), time = 0.7, normal = (UP + around(i * 2.1, i * 0.7)).Unit })
		end
		Energy.pillar(cast.ground, palette, { radius = 4.5 * cast.big, height = 100, time = 0.9 })
		quake(cast, cast.ground, data.Radius * 0.8, 2.2)
	end)
end

---------------------------------------------------------------- Chuva de Estrelas
-- Stars fall out of a seal in the sky; each wave has one big star, the last is enormous.
local FALL = 0.55
local function skyOf(cast) -- ahead and to the left, where the camera sees it
	return cast.look * 44 + cast.look:Cross(UP) * -17 + UP * 37
end

local function meteor(cast, landing, size, lands)
	local from = cast.ground + skyOf(cast) + around(random:NextNumber(0, TAU), 10)
	local away = (from - landing).Unit
	local side = away:Cross(UP).Unit
	local spin = random:NextNumber(-9, 9)
	task.delay(math.max(0, lands - FALL), show, cast.palette, { "star", "tail" }, FALL, function(pieces)
		return function(age)
			local spot = from:Lerp(landing, (age / FALL) ^ 1.3)
			local eye = workspace.CurrentCamera.CFrame.Position
			if (eye - spot).Magnitude > 1 then
				place(pieces[1], CFrame.lookAt(spot, eye) * CFrame.Angles(0, 0, age * spin), size)
				place(pieces[2], CFrame.fromMatrix(spot, side, away) * CFrame.Angles(0, age * 12, 0), v3(size * 0.72, size * 0.62, size * 0.72))
			end
		end
	end)
end

function effects.UltArcher(cast)
	local data, palette = cast.data, cast.palette
	local last = data.Delay + (data.Ticks - 1) * data.Interval
	local sky = cast.ground + skyOf(cast)
	seal(cast, "sealArcher", CFrame.new(cast.ground + UP * 0.12), data.Radius, last + 0.3, 0.6)
	-- the arrow that opens the sky leaves the bow at 0.4 s
	announce(cast, cast.start)
	task.delay(0.35, function()
		local from = cast.start + UP * 3
		Energy.projectile("arrow", palette, { size = 3.4 * cast.big }):fly(from, sky, 0.3)
		Energy.ring(from, palette, { radius = 4, time = 0.3, normal = sky - from })
	end)
	task.delay(0.6, function()
		seal(cast, "sealArcher", CFrame.lookAt(sky, cast.ground) * CFrame.Angles(rad(-90), 0, 0), 20 * cast.big, last - 0.3, -1.2)
		Energy.impact(sky, palette, { size = 11, streaks = many(cast, 7), glints = many(cast, 3), ring = false })
	end)

	for tick = 1, data.Ticks do
		local lands = data.Delay + (tick - 1) * data.Interval
		local final = tick == data.Ticks
		local angle = tick * 2.4
		local spot = final and cast.ground or cast.ground + around(angle, data.Radius * (0.25 + tick % 3 * 0.2))
		meteor(cast, spot, (final and 9 or 3.6) * cast.big, lands)
		for i = 1, many(cast, 4) do -- small ones all over the circle
			local where = cast.ground + around(angle + i / 4 * TAU + random:NextNumber(-0.5, 0.5), data.Radius * math.sqrt(random:NextNumber(0.05, 0.95)))
			local late = random:NextNumber(0, data.Interval * 0.7)
			meteor(cast, where, random:NextNumber(1.5, 2.3) * cast.big, lands + late)
			task.delay(lands + late, function()
				Energy.glint(where + UP * 2, palette, { size = 5 })
				Energy.ring(where + UP * 0.4, palette, { radius = 5, time = 0.34 })
			end)
		end
		task.delay(lands, function()
			dread(cast, spot, 9, 2)
			if final then
				Kit.shake(spot, 3)
				blow(cast, spot + UP * 7, 17)
				quake(cast, spot, data.Radius * 0.9, 2.4)
				Energy.ring(spot + UP, palette, { radius = data.Radius, time = 0.7 })
				Energy.pillar(spot, palette, { radius = 5 * cast.big, height = 100, time = 0.9 })
			else
				Kit.shake(spot, 0.9)
				blow(cast, spot + UP * 4, 7)
				Energy.cracks(spot, palette, { radius = 8, time = 1.2, slabs = many(cast, 4), rocks = 0 })
				Energy.ring(spot + UP * 0.5, palette, { radius = 11, time = 0.4 })
			end
		end)
	end
end

---------------------------------------------------------------- Fúria do Colosso
-- A sun burns behind him for the whole skill; at each wave a giant hammer comes down
-- and the sun is printed on the floor.
function effects.UltTank(cast)
	local data, palette, root = cast.data, cast.palette, cast.root
	if not root then
		return
	end
	local life = data.Invulnerable
	announce(cast, cast.start)
	Energy.flames(root, palette, { drop = cast.drop, count = many(cast, 10), time = life })
	show(palette, { "sun" }, life, function(pieces)
		return function(age)
			if not root.Parent then
				return false
			end
			local beat = (age - data.Delay) % data.Interval / data.Interval
			local wide = 0.52 * cast.big * overshoot((age - 0.1) / 0.35) * clamp((life - age) / 0.3, 0.01, 1)
			wide *= 1 + 0.16 * math.max(0, 1 - beat * 4)
			place(pieces[1], root.CFrame * CFrame.new(0, 2.7, 1.9) * CFrame.Angles(rad(90), 0, 0) * CFrame.Angles(0, age * 0.7, 0), v3(math.max(wide, 0.01), 1, math.max(wide, 0.01)))
		end
	end)

	for tick = 1, data.Ticks do
		local lands = data.Delay + (tick - 1) * data.Interval
		local turn = (tick - 1.5) * rad(-72)
		local SWING, REST = 0.4, 0.6
		task.delay(lands - SWING, show, palette, { "maul" }, SWING + REST, function(pieces)
			return function(age)
				if not root.Parent then
					return false
				end
				local swing = clamp(age / SWING, 0, 1) ^ 2.6
				local out = clamp((age - SWING - 0.35) / 0.25, 0, 1) ^ 2
				local grip = CFrame.new(root.Position + UP * (4.6 - cast.drop)) * CFrame.Angles(0, turn, 0) * CFrame.lookAt(Vector3.zero, cast.look)
				local thick = cast.big * clamp(age / 0.12, 0.05, 1) * (1 - out)
				-- raised behind the shoulder, then over the head to the floor
				place(pieces[1], grip * CFrame.Angles(rad(118 - 124 * swing), 0, 0), v3(math.max(thick, 0.01), math.max(thick, 0.01), cast.big))
			end
		end)
	end

	waves(cast, function(tick)
		if not root.Parent then
			return
		end
		local ground = v3(root.Position.X, root.Position.Y - cast.drop, root.Position.Z)
		local spot = ground + (CFrame.Angles(0, (tick - 1.5) * rad(-72), 0) * cast.look) * 12 * cast.big
		Kit.shake(ground, 1.9)
		quake(cast, spot, 12 * cast.big, 1.15)
		Energy.ring(ground + UP * 0.8, palette, { radius = data.Radius, time = 0.55 })
		blow(cast, spot + UP * 4, 8)
		dread(cast, ground, data.Radius * 0.8, 5)
		show(palette, { "sun" }, 0.75, function(pieces)
			return function(age)
				local wide = data.Radius / 10 * (0.3 + 0.7 * easeOut(age / 0.4))
				place(pieces[1], CFrame.new(ground + UP * 0.25) * CFrame.Angles(0, age * 1.5, 0), v3(wide, 5, wide), clamp((age - 0.35) / 0.4, 0, 1))
			end
		end)
	end)
end

---------------------------------------------------------------- wiring
Remotes.Get("PlayVFX").OnClientEvent:Connect(function(kind, origin, target, color, caster)
	if effects[kind] then
		effects[kind](castOf(string.sub(kind, 4), origin, target, color or Kit.WHITE, caster))
	end
end)

-- Bakes the drawings of a class while it is still fighting with its small moves.
local NEEDS = {
	Warrior = { { "sealWarrior", "blade", "tail" }, { "pillar", "flames" } },
	Mage = { { "sealMage", "hole", "whirl", "planet1", "planet2", "planet3" }, { "pillar" } },
	Archer = { { "sealArcher", "star", "tail" }, { "pillar" } },
	Tank = { { "sun", "maul" }, { "flames" } },
}

local function prepare(character)
	local needs = NEEDS[character:GetAttribute("Class")]
	if not needs then
		return
	end
	task.wait(4) -- the basic blows first
	local palette = paletteOf(character)
	Energy.prepare(palette, needs[2])
	for _, kind in ipairs(needs[1]) do
		ready(kind, palette)
		task.wait()
	end
end

local function watch(character)
	for _, name in ipairs({ "Class", "Skin" }) do
		character:GetAttributeChangedSignal(name):Connect(function()
			prepare(character)
		end)
	end
	prepare(character)
end

local function watchPlayer(player)
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end
end

Players.PlayerAdded:Connect(watchPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	watchPlayer(player)
end
