--!optimize 2
-- What floats around the weapons: embers, drops, crystals, runes, shards, lightning, stars,
-- the crown of the sun and the spirit dragon. Pieces.draw[name](shape, colours, extra).
-- colours = { ink, deep, main, hot, white, second }. Flat pieces look along +Z and -Z.

local MeshKit = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("MeshKit"))

local Pieces = {}
local draw = {}
Pieces.draw = draw

local v2, v3 = Vector2.new, Vector3.new
local sin, cos, pi, TAU = math.sin, math.cos, math.pi, math.pi * 2

---------------------------------------------------------------- tools
-- Cartoon contour that shows from every side: the shape again, a little larger and
-- turned inside out, so only its far walls are seen around the shape.
local function hull(shape, thick, color)
	local away, keys = {}, {}
	local points, faces = #shape.points, #shape.faces
	for i = 1, points do
		local p = shape.points[i]
		keys[i] = math.round(p.X * 500) * 1e8 + math.round(p.Y * 500) * 1e4 + math.round(p.Z * 500)
	end
	for i = 1, faces do
		local face = shape.faces[i]
		local a, b, c = shape.points[face[1]], shape.points[face[2]], shape.points[face[3]]
		local normal = (b - a):Cross(c - a)
		if normal.Magnitude > 1e-9 then
			for corner = 1, 3 do
				local key = keys[face[corner]]
				away[key] = (away[key] or Vector3.zero) + normal.Unit
			end
		end
	end
	for i = 1, points do
		local out = away[keys[i]]
		shape:point(shape.points[i] + (out and out.Magnitude > 1e-6 and out.Unit * thick or Vector3.zero))
	end
	for i = 1, faces do
		local face = shape.faces[i]
		shape:tri(face[1] + points, face[3] + points, face[2] + points, color)
	end
end
Pieces.hull = hull

-- Flat outlines one inside the other: list = { { outline, colour }, ... } from the ink inwards.
local function layers(shape, list)
	for i, layer in ipairs(list) do
		for _, z in ipairs({ 1, -1 }) do
			local center = Vector2.zero
			for _, p in ipairs(layer[1]) do
				center += p / #layer[1]
			end
			local height = z * i * 0.006
			local middle = shape:point(v3(center.X, center.Y, height))
			local ids = {}
			for n, p in ipairs(layer[1]) do
				ids[n] = shape:point(v3(p.X, p.Y, height))
			end
			for n = 1, #ids do
				local m = n % #ids + 1
				if z > 0 then
					shape:tri(middle, ids[n], ids[m], layer[2])
				else
					shape:tri(middle, ids[m], ids[n], layer[2])
				end
			end
		end
	end
end

local function flip(outline) -- counter-clockwise, as the layers want it
	local list = {}
	for i = #outline, 1, -1 do
		table.insert(list, outline[i])
	end
	return list
end

-- Star of four thin points; `waist` = how fat it is in the middle.
local function sparkle(size, waist, tall)
	local list = {}
	for i = 0, 7 do
		local angle = i / 8 * TAU
		local radius = i % 2 == 1 and size * waist or i % 4 == 0 and size * (tall or 1) or size * 0.72
		list[i + 1] = v2(-sin(angle) * radius, cos(angle) * radius)
	end
	return list
end

-- Round tube through points; radius is a function of the way (0..1).
local function tube(shape, points, radius, color, sides, jag)
	local previous
	for i, at in ipairs(points) do
		local tangent = ((points[i + 1] or at) - (points[i - 1] or at)).Unit
		local side = tangent:Cross(math.abs(tangent.Y) < 0.9 and Vector3.yAxis or Vector3.xAxis).Unit
		local up = side:Cross(tangent)
		local fat = radius((i - 1) / (#points - 1))
		local row = {}
		for k = 0, sides - 1 do
			local angle = k / sides * TAU + (jag or 0)
			row[k + 1] = shape:point(at + (side * cos(angle) + up * sin(angle)) * fat)
		end
		for k = 1, previous and sides or 0 do
			local n = k % sides + 1
			shape:quad(previous[n], previous[k], row[k], row[n], color)
		end
		previous = row
	end
end

-- Cut crystal along Y, three tones so that its facets read even when it glows.
local function crystal(shape, low, high, radius, tones, sides)
	local ring, foot, top = {}, shape:point(v3(0, low, 0)), shape:point(v3(0, high, 0))
	local belt = low + (high - low) * 0.42
	for i = 0, sides - 1 do
		local angle = i / sides * TAU
		ring[i + 1] = shape:point(v3(cos(angle) * radius, belt, sin(angle) * radius))
	end
	for i = 1, sides do
		local j = i % sides + 1
		shape:tri(ring[j], ring[i], top, tones[i % #tones + 1])
		shape:tri(ring[i], ring[j], foot, tones[(i + 1) % #tones + 1])
	end
end

---------------------------------------------------------------- small ones, about one stud high
function draw.glint(shape, c)
	layers(shape, { { sparkle(1, 0.2, 1.5), c.main }, { sparkle(0.84, 0.13, 1.5), c.white } })
end

function draw.star(shape, c)
	layers(shape, { { sparkle(0.62, 0.42, 1.2), c.ink }, { sparkle(0.5, 0.38, 1.2), c.second }, { sparkle(0.34, 0.34, 1.2), c.white } })
end

function draw.ember(shape, c)
	local function drop(k, y)
		local list = {}
		for i = 0, 11 do
			local a = i / 12 * TAU
			list[i + 1] = v2(-sin(a) * 0.3 * k * (1 - 0.45 * cos(a)), y + cos(a) * (cos(a) > 0 and 0.62 or 0.34) * k)
		end
		return list
	end
	layers(shape, { { drop(1, 0), c.ink }, { drop(0.76, -0.02), c.main }, { drop(0.42, -0.08), c.white } })
end

function draw.drop(shape, c)
	local rings = { { y = -0.34, w = 0.2, d = 0.2, r = 1, color = c.deep }, { y = -0.22, w = 0.42, d = 0.42, r = 1, color = c.main }, { y = -0.05, w = 0.44, d = 0.44, r = 1, color = c.main }, { y = 0.2, w = 0.2, d = 0.2, r = 1, color = c.hot }, { y = 0.55, w = 0.02, d = 0.02, r = 1, color = c.hot } }
	shape:loft(rings, { segments = 8 })
	hull(shape, 0.06, c.ink)
end

function draw.crystal(shape, c)
	crystal(shape, -0.42, 0.62, 0.24, { c.white, c.hot, c.main }, 6)
	hull(shape, 0.06, c.ink)
end

function draw.shard(shape, c)
	crystal(shape, -0.5, 0.75, 0.24, { c.deep, c.ink, c.second }, 4)
	hull(shape, 0.075, c.main)
end

function draw.mist(shape, c)
	local list = {}
	for i = 0, 23 do
		local a = i / 24 * TAU
		local r = 0.42 + 0.09 * math.abs(sin(a * 2.5 + 0.6))
		list[i + 1] = v2(-sin(a) * r * 1.35, cos(a) * r * 0.8)
	end
	local inner = {}
	for i, p in ipairs(list) do
		inner[i] = p * 0.66 + v2(-0.05, 0.05)
	end
	layers(shape, { { list, c.hot }, { inner, c.white } })
end

function draw.puff(shape, c)
	local list, inner = {}, {}
	for i = 0, 23 do
		local a = i / 24 * TAU
		local r = 0.4 + 0.1 * math.abs(sin(a * 2 + 0.4))
		list[i + 1] = v2(-sin(a) * r, cos(a) * r)
		inner[i + 1] = list[i + 1] * 0.74
	end
	layers(shape, { { list, c.main }, { inner, c.deep } })
end

---------------------------------------------------------------- runes: strokes on a dark tablet
local RUNES = {
	{ { -0.16, -0.34, -0.16, 0.34 }, { -0.16, 0.34, 0.18, 0.08 }, { 0.18, 0.08, -0.16, -0.06 } },
	{ { 0, -0.36, 0, 0.36 }, { 0, 0.1, -0.22, 0.32 }, { 0, 0.1, 0.22, 0.32 } },
	{ { 0.18, 0.36, -0.16, 0.06 }, { -0.16, 0.06, 0.16, -0.06 }, { 0.16, -0.06, -0.16, -0.36 } },
	{ { -0.18, -0.34, -0.18, 0.34 }, { 0.18, -0.34, 0.18, 0.34 }, { -0.18, 0.14, 0.18, -0.14 } },
	{ { 0, 0.36, 0.22, 0 }, { 0.22, 0, 0, -0.36 }, { 0, -0.36, -0.22, 0 }, { -0.22, 0, 0, 0.36 } },
}
function draw.rune(shape, c, which)
	local tablet = { v2(0, 0.62), v2(0.38, 0.34), v2(0.38, -0.34), v2(0, -0.62), v2(-0.38, -0.34), v2(-0.38, 0.34) }
	local function grow(k)
		local list = {}
		for i, p in ipairs(tablet) do
			list[i] = p * k
		end
		return flip(list)
	end
	layers(shape, { { grow(1.12), c.ink }, { grow(1), c.main }, { grow(0.84), c.ink } })
	for _, line in ipairs(RUNES[which]) do
		local a, b = v2(line[1], line[2]), v2(line[3], line[4])
		local along = (b - a).Unit * 0.045
		local side = v2(-along.Y, along.X)
		for _, z in ipairs({ 1, -1 }) do
			local ids = {}
			for i, p in ipairs({ a - along - side, b + along - side, b + along + side, a - along + side }) do
				ids[i] = shape:point(v3(p.X, p.Y, z * 0.03))
			end
			if z > 0 then
				shape:quad(ids[1], ids[2], ids[3], ids[4], c.white)
			else
				shape:quad(ids[4], ids[3], ids[2], ids[1], c.white)
			end
		end
	end
end

---------------------------------------------------------------- lightning along the weapon; extra = { form, seed }
function draw.arc(shape, c, extra)
	local form = extra.form
	local random = Random.new(extra.seed * 7 + form.seed)
	local span = form.top - extra.low
	for bolt = 1, 2 do
		local y0 = extra.low + span * random:NextNumber(0, 0.45)
		local y1 = math.min(form.top + 0.3, y0 + span * random:NextNumber(0.3, 0.6))
		local turn, twist = random:NextNumber(0, TAU), random:NextNumber(1.5, 3.6) * (random:NextNumber() < 0.5 and -1 or 1)
		local points = {}
		local steps = 9
		for i = 0, steps do
			local t = i / steps
			local y = y0 + (y1 - y0) * t
			local x, z = form.axis(y)
			local wide, deep = form.reach(y)
			local out = 0.12 + 0.42 * sin(t * pi) + (i % 2) * random:NextNumber(0.08, 0.32)
			local a = turn + twist * t
			points[i + 1] = v3(x + cos(a) * (math.min(wide, 1.5) + out), y + random:NextNumber(-0.12, 0.12), z + sin(a) * (math.min(deep, 1.1) + out))
		end
		local function fat(k, w)
			return function(t)
				return (bolt == 1 and 1 or 0.7) * k * (0.35 + 0.65 * sin(math.max(t, 0.02) * pi) ^ 0.5) + w
			end
		end
		tube(shape, points, fat(0.05, 0), c.white, 4)
		for _, coat in ipairs({ { 0.07, 0.035, c.main }, { 0.08, 0.075, c.ink } }) do
			local from = #shape.faces + 1
			tube(shape, points, fat(coat[1], coat[2]), coat[3], 5)
			for i = from, #shape.faces do -- inside out
				local face = shape.faces[i]
				face[2], face[3] = face[3], face[2]
			end
		end
		-- a fork leaving the bolt
		local root = points[random:NextInteger(3, 7)]
		local x, z = form.axis(root.Y)
		local out = (root - v3(x, root.Y, z)).Unit
		local fork = { root, root + out * 0.24 + v3(0, 0.2, 0), root + out * 0.3 + v3(0, 0.46, 0), root + out * 0.62 + v3(0, 0.66, 0) }
		tube(shape, fork, function(t)
			return 0.045 * (1 - t) + 0.004
		end, c.white, 4)
		local from = #shape.faces + 1
		tube(shape, fork, function(t)
			return 0.1 * (1 - t) + 0.02
		end, c.main, 5)
		for i = from, #shape.faces do
			local face = shape.faces[i]
			face[2], face[3] = face[3], face[2]
		end
	end
end

---------------------------------------------------------------- crown of the sun, one stud of radius
local function crown(shape, count, inner, outer, base, width, colours)
	for i = 0, count - 1 do
		local a = i / count * TAU
		local long = i % 2 == 0 and outer or base + (outer - base) * 0.5
		for k, layer in ipairs(colours) do
			local grow = layer[1]
			local w, top, low = width * (1 - grow), long - grow * (long - inner) * 0.7, inner + grow * 0.06
			local dir, side = v2(-sin(a), cos(a)), v2(cos(a), sin(a))
			local bend = side * (long - inner) * 0.16
			for _, z in ipairs({ 1, -1 }) do
				local ids = {}
				for n, p in ipairs({ dir * low - side * w, dir * low + side * w, dir * (low + (top - low) * 0.5) + side * w * 0.62 + bend * 0.3, dir * top + bend, dir * (low + (top - low) * 0.5) - side * w * 0.62 + bend * 0.3 }) do
					ids[n] = shape:point(v3(p.X, p.Y, z * k * 0.008))
				end
				for n = 3, 5 do
					if z > 0 then
						shape:tri(ids[1], ids[n - 1], ids[n], layer[2])
					else
						shape:tri(ids[1], ids[n], ids[n - 1], layer[2])
					end
				end
			end
		end
	end
end

local function hoop(shape, radii, z0)
	for k = 1, #radii do
		local from, to, color = radii[k][1], radii[k][2], radii[k][3]
		for _, z in ipairs({ 1, -1 }) do
			local rows = {}
			for i = 0, 39 do
				local a = i / 40 * TAU
				rows[i] = { shape:point(v3(cos(a) * from, sin(a) * from, z * z0)), shape:point(v3(cos(a) * to, sin(a) * to, z * z0)) }
			end
			for i = 0, 39 do
				local a, b = rows[i], rows[(i + 1) % 40]
				if z > 0 then
					shape:quad(a[1], a[2], b[2], b[1], color)
				else
					shape:quad(b[1], b[2], a[2], a[1], color)
				end
			end
		end
	end
end

function draw.crown(shape, c)
	crown(shape, 14, 0.72, 1.42, 0.8, 0.13, { { 0, c.ink }, { 0.26, c.main }, { 0.6, c.white } })
end

function draw.rim(shape, c)
	hoop(shape, { { 0.6, 0.64, c.ink }, { 0.64, 0.7, c.hot }, { 0.7, 0.77, c.main }, { 0.77, 0.8, c.ink } }, 0.03)
end

---------------------------------------------------------------- orbit of stars, one stud of radius, lying in XZ
function draw.orbit(shape, c)
	local points = {}
	for i = 0, 44 do
		local a = i / 45 * TAU * 0.86
		points[i + 1] = v3(cos(a), 0, sin(a))
	end
	tube(shape, points, function(t)
		return 0.006 + 0.03 * t
	end, c.hot, 4)
	local from = #shape.faces + 1
	tube(shape, points, function(t)
		return 0.02 + 0.055 * t
	end, c.ink, 4)
	for i = from, #shape.faces do
		local face = shape.faces[i]
		face[2], face[3] = face[3], face[2]
	end
end

-- Star with volume, for the orbit and the constellation.
function draw.nova(shape, c)
	local function spike(dir, side, up, long, w, color, other)
		local tip = shape:point(dir * long)
		local ids = {}
		for i, p in ipairs({ side, up, -side, -up }) do
			ids[i] = shape:point(p * w + dir * w * 0.4)
		end
		for i = 1, 4 do
			shape:tri(ids[i], ids[i % 4 + 1], tip, i % 2 == 0 and color or other)
		end
	end
	local x, y, z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
	spike(y, z, x, 1.25, 0.2, c.white, c.second)
	spike(-y, x, z, 1.1, 0.2, c.white, c.second)
	spike(x, y, z, 0.72, 0.2, c.white, c.second)
	spike(-x, z, y, 0.72, 0.2, c.white, c.second)
	spike(z, x, y, 0.72, 0.2, c.white, c.second)
	spike(-z, y, x, 0.72, 0.2, c.white, c.second)
	hull(shape, 0.09, c.ink)
end

-- Threads between the stars of a constellation; extra = list of points.
function draw.threads(shape, c, extra)
	for i = 1, #extra - 1 do
		local a, b = extra[i], extra[i + 1]
		local gap = (b - a).Unit * 0.16
		local line = { a + gap, a:Lerp(b, 0.5), b - gap }
		tube(shape, line, function()
			return 0.03
		end, c.white, 4)
		local from = #shape.faces + 1
		tube(shape, line, function()
			return 0.075
		end, c.main, 4)
		for n = from, #shape.faces do
			local face = shape.faces[n]
			face[2], face[3] = face[3], face[2]
		end
	end
end

---------------------------------------------------------------- spirit dragon; every link swims towards +Y, +Z is its back
function draw.link(shape, c)
	local function ring(y, k, color)
		return { y = y, w = 0.46 * k, d = 0.5 * k, r = 1, color = color }
	end
	-- one scale collar: gold, a bright lip, then the dark gap before the next one
	shape:loft({ ring(-0.62, 0.7, c.main), ring(-0.42, 0.86, c.main), ring(-0.4, 0.88, c.second), ring(0.24, 1.08, c.second), ring(0.26, 1.16, c.white), ring(0.46, 1.16, c.white), ring(0.5, 0.86, c.ink), ring(0.62, 0.66, c.ink) }, { segments = 10 })
	-- sail along the back
	shape:lock({ path = { v3(0, 0.4, 0.16), v3(0, 0.16, 0.62), v3(0, -0.5, 0.78) }, width = 0.14, thick = 0.4, root = c.hot, tip = c.white, shade = c.hot, normal = v3(1, 0, 0), start = 1, taper = 1.3, steps = 5 })
	hull(shape, 0.075, c.ink)
end

function draw.tail(shape, c)
	shape:lock({ path = { v3(0, 0.6, 0), v3(0, 0, 0), v3(0, -0.9, 0.1) }, width = 0.4, thick = 0.4, root = c.second, tip = c.hot, shade = c.hot, normal = v3(0, 0, 1), start = 1, taper = 1, steps = 6, round = true })
	for i, side in ipairs({ 0, 0.6, -0.6 }) do -- plume
		shape:lock({ path = { v3(0, -0.4, 0), v3(side * 0.8, -0.9, 0.06), v3(side * 0.7, -1.9 + math.abs(side) * 0.7, 0.05) }, width = 0.4, thick = 0.2, root = c.hot, tip = i == 1 and c.white or c.hot, shade = c.hot, normal = v3(0, 0, 1), start = 0.7, taper = 1.2, steps = 6 })
	end
	hull(shape, 0.075, c.ink)
end

function draw.head(shape, c)
	-- broad skull, pinched muzzle, flared nostrils: it is mostly seen from above
	shape:loft({
		{ y = -0.6, w = 0.46, d = 0.46, r = 0.9, color = c.second }, { y = -0.2, w = 0.96, d = 0.6, z = 0.06, r = 0.8, color = c.second }, { y = 0.12, w = 0.98, d = 0.56, z = 0.08, r = 0.8, color = c.second },
		{ y = 0.46, w = 0.56, d = 0.36, z = 0.08, r = 0.7, color = c.second }, { y = 0.8, w = 0.48, d = 0.3, z = 0.08, r = 0.7, color = c.second }, { y = 0.84, w = 0.62, d = 0.36, z = 0.1, r = 0.7, color = c.white }, { y = 1.12, w = 0.6, d = 0.3, z = 0.09, r = 0.8, color = c.white }, { y = 1.3, w = 0.3, d = 0.14, z = 0.06, r = 1, color = c.white },
	}, { segments = 14 })
	-- open jaw
	shape:at(CFrame.new(0, 0.05, -0.16) * CFrame.Angles(math.rad(30), 0, 0), function()
		shape:loft({ { y = -0.1, w = 0.5, d = 0.14, r = 0.6, color = c.hot }, { y = 0.5, w = 0.38, d = 0.14, r = 0.6, color = c.hot }, { y = 0.86, w = 0.28, d = 0.12, r = 0.6, color = c.second }, { y = 0.96, w = 0.12, d = 0.08, r = 1, color = c.second } }, { segments = 10 })
	end)
	for _, side in ipairs({ -1, 1 }) do
		-- horns swept back, cheek flames, teeth, whiskers
		shape:lock({ path = { v3(side * 0.26, -0.2, 0.3), v3(side * 0.6, -0.5, 0.7), v3(side * 0.5, -1.2, 0.7), v3(side * 0.8, -1.8, 1) }, width = 0.28, thick = 0.28, root = c.main, tip = c.white, shade = c.main, normal = v3(0, 0, 1), start = 1, taper = 1.5, steps = 7, round = true })
		shape:lock({ path = { v3(side * 0.36, -0.05, -0.02), v3(side * 1.2, -0.1, 0), v3(side * 1.25, -1.1, 0.1) }, width = 0.36, thick = 0.2, root = c.hot, tip = c.white, shade = c.main, normal = v3(0, 0, 1), start = 1, taper = 1.2, steps = 6 })
		shape:lock({ path = { v3(side * 0.2, 1.05, 0.08), v3(side * 0.85, 1.3, 0.1), v3(side * 1, 0.4, 0.4), v3(side * 1.45, 0.05, 0.12) }, width = 0.09, thick = 0.09, root = c.white, tip = c.white, normal = v3(0, 0, 1), start = 1, taper = 1.6, steps = 8, round = true })
		for i = 0, 1 do
			local y = 0.62 + i * 0.36
			shape:lock({ path = { v3(side * 0.15, y, 0), v3(side * 0.16, y + 0.03, -0.12), v3(side * 0.16, y + 0.04, -0.24) }, width = 0.12, thick = 0.1, root = c.white, tip = c.white, shade = c.white, normal = v3(0, 0, 1), start = 1, taper = 1, steps = 2, round = true })
		end
	end
	hull(shape, 0.075, c.ink)
	-- burning eyes, nostrils and a stripe over the ink
	local function mark(at, outline, color)
		shape:at(at, function()
			local list = {}
			for i, p in ipairs(outline) do
				list[i] = v2(p[1], p[2])
			end
			shape:plate(list, { thick = 0.12, bevel = 0.005, face = color, edge = color })
		end)
	end
	for _, side in ipairs({ -1, 1 }) do
		local socket = CFrame.new(side * 0.34, 0.1, 0.3) * CFrame.Angles(0, side * 0.75, side * 0.35)
		mark(socket, { { 0, 0.36 }, { 0.17, 0.02 }, { 0.12, -0.26 }, { 0, -0.36 }, { -0.12, -0.26 }, { -0.17, 0.02 } }, c.ink)
		mark(socket * CFrame.new(0, 0, 0.03), { { 0, 0.27 }, { 0.09, 0 }, { 0, -0.24 }, { -0.09, 0 } }, c.main)
		mark(CFrame.new(side * 0.15, 1, 0.25) * CFrame.Angles(0, side * 0.5, side * 0.5), { { 0, 0.09 }, { 0.05, 0 }, { 0, -0.09 }, { -0.05, 0 } }, c.ink)
	end
	mark(CFrame.new(0, 0.2, 0.33), { { 0, 0.5 }, { 0.07, 0 }, { 0.12, -0.5 }, { -0.12, -0.5 }, { -0.07, 0 } }, c.main)
end

---------------------------------------------------------------- swoosh behind a moving weapon
-- Slice of a ring in the XZ plane, one stud of radius: the weapon is at -Z, what it has left
-- behind bends towards +X. extra = { degrees, tier }. Each colour ends at its own length.
function draw.swoosh(shape, c, extra)
	local degrees, tier = extra[1], extra[2]
	local width = (0.17 + 0.075 * tier) * (0.35 + 0.65 * math.min(degrees / 112, 1)) -- a short one is thin too
	local edge = 0.012 + 0.002 * tier
	local coats = {
		{ 0, 1, 1.02, c.ink }, { edge, 1 - edge * 1.6, 0.97, c.deep }, { edge, 0.76, 0.93, c.main }, { edge, tier >= 3 and 0.5 or 0.34, 0.88, tier >= 2 and c.hot or c.white }, { edge, 0.2, 0.8, c.white },
	}
	local steps = math.max(6, math.ceil(degrees / 7))
	for k, layer in ipairs(coats) do
		for _, side in ipairs({ 1, -1 }) do
			local previous
			for i = 0, steps do
				local s = i / steps * layer[3]
				local angle = math.rad(degrees) * math.min(s, 1.02)
				local out = v3(sin(angle), 0, -cos(angle))
				local left = math.max(1 - s / layer[3], 0)
				local outer = 1 - layer[1] - (k == 1 and 0 or 0.01 * s)
				local inner = outer - math.max(width * layer[2] * left ^ 0.75, 0.0015)
				local lift = v3(0, side * k * 0.0016, 0)
				local row = { shape:point(out * outer + lift), shape:point(out * inner + lift) }
				if previous then
					if side < 0 then
						shape:quad(previous[2], previous[1], row[1], row[2], layer[4])
					else
						shape:quad(row[2], row[1], previous[1], previous[2], layer[4])
					end
				end
				previous = row
			end
		end
	end
	-- torn streaks inside, for the rare ones
	for n = 1, math.max(tier - 2, 0) do
		local radius = 1 - width * (0.62 + 0.2 * n)
		for _, side in ipairs({ 1, -1 }) do
			local previous
			for i = 0, steps do
				local s = 0.12 + i / steps * (0.8 - n * 0.14)
				local angle = math.rad(degrees) * s
				local out = v3(sin(angle), 0, -cos(angle))
				local fat = 0.016 * sin(math.max(i / steps, 0.04) * pi)
				local row = { shape:point(out * (radius + fat) + v3(0, side * 0.012, 0)), shape:point(out * (radius - fat) + v3(0, side * 0.012, 0)) }
				if previous then
					if side < 0 then
						shape:quad(previous[2], previous[1], row[1], row[2], n % 2 == 0 and c.hot or c.main)
					else
						shape:quad(row[2], row[1], previous[1], previous[2], n % 2 == 0 and c.hot or c.main)
					end
				end
				previous = row
			end
		end
	end
end

---------------------------------------------------------------- glint: the weapon's own surface between two slanted lines
-- extra = { drawing, hand, from, to } in studs along Y + X / 2
function draw.sheen(shape, c, extra)
	for _, source in ipairs({ extra.drawing.solid[extra.hand], extra.drawing.glow[extra.hand] }) do
		for _, face in ipairs(source.faces) do
			local a, b, d = source.points[face[1]], source.points[face[2]], source.points[face[3]]
			local normal = (b - a):Cross(d - a)
			if normal.Magnitude > 1e-6 then
				local lift = normal.Unit * 0.022
				for _, stripe in ipairs({ { extra.from, extra.to }, { extra.to + 0.1, extra.to + 0.17 } }) do
					local polygon = { a, b, d }
					for _, side in ipairs({ { stripe[1], 1 }, { stripe[2], -1 } }) do
						local list = {}
						for i, p in ipairs(polygon) do
							local q = polygon[i % #polygon + 1]
							local at, bt = (p.Y + p.X * 0.5 + p.Z * 0.5 - side[1]) * side[2], (q.Y + q.X * 0.5 + q.Z * 0.5 - side[1]) * side[2]
							if at >= 0 then
								table.insert(list, p)
							end
							if (at >= 0) ~= (bt >= 0) then
								table.insert(list, p:Lerp(q, at / (at - bt)))
							end
						end
						polygon = list
					end
					local ids = {}
					for i, p in ipairs(polygon) do
						ids[i] = shape:point(p + lift)
					end
					for i = 3, #ids do
						shape:tri(ids[1], ids[i - 1], ids[i], c.white)
					end
				end
			end
		end
	end
	if #shape.faces == 0 then -- between two pieces: something tiny out of sight
		shape:tri(shape:point(v3(0, 0, 0)), shape:point(v3(0.01, 0, 0)), shape:point(v3(0, 0.01, 0)), c.white)
	end
end

function Pieces.part(key, name, colours, extra)
	return MeshKit.part("aura/" .. key .. "/" .. name, function(shape)
		draw[name:match("%a+")](shape, colours, extra) -- the number only tells copies apart
	end)
end

return Pieces
