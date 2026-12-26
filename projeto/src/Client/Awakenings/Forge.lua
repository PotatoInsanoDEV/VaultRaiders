--!optimize 2
-- Private toolbox of the awakenings: brushes to draw painterly energy, and a small
-- pool of the baked drawings. Every form (Warrior, Mage...) lists its drawings as
--   drawings = { name = { frames = 1, flat = true, draw = function(shape, colours, k) end } }
-- `k` runs from 0 to 1 over the frames of a flip-book. Flat drawings live in the XY
-- plane, look towards -Z and are seen from both sides.
--
--   Forge.prepare(form)                  bakes everything, a little per frame
--   local piece = Forge.take(form, name) borrowed parts, nil when they cannot be made
--   Forge.show(piece, cframe, scale, page, fade)   fade 0 = solid, 1 = hidden
--   Forge.give(piece)
--   Forge.flush()                        once per frame: moves everything shown

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MeshKit = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("MeshKit"))

local Forge = {}

local v3 = Vector3.new
local sin, cos, clamp = math.sin, math.cos, math.clamp
local TAU = math.pi * 2

---------------------------------------------------------------- curves
function Forge.bezier(points)
	return function(t)
		local list = table.clone(points)
		t = clamp(t, 0, 1)
		for size = #list - 1, 1, -1 do
			for i = 1, size do
				list[i] = list[i]:Lerp(list[i + 1], t)
			end
		end
		return list[1]
	end
end

-- Straight pieces between the points.
function Forge.polyline(points)
	return function(t)
		local at = clamp(t, 0, 1) * (#points - 1)
		local i = math.min(math.floor(at), #points - 2)
		return points[i + 1]:Lerp(points[i + 2], at - i)
	end
end

-- Width of a stroke along itself, 0 to 1: flames, and spindles pointed at both ends.
function Forge.teardrop(s)
	return 1.42 * 2 * s ^ 0.5 * (1 - s) ^ 1.25
end

function Forge.spindle(s)
	return sin(math.pi * clamp(s, 0, 1)) ^ 0.75
end

---------------------------------------------------------------- flat brushes (XY plane, front towards -Z)
-- One stroke along `path(s)` with half width `wide(s)`, both for s = 0..1.
function Forge.stroke(shape, path, wide, steps, z, color)
	local left, right
	for i = 0, steps do
		local s = i / steps
		local at, ahead = path(s), path(s + 0.012) - path(s - 0.012)
		local side = v3(-ahead.Y, ahead.X, 0)
		side = side.Magnitude > 1e-5 and side.Unit * wide(s) or Vector3.zero
		local a, b = shape:point(v3(at.X + side.X, at.Y + side.Y, at.Z + z)), shape:point(v3(at.X - side.X, at.Y - side.Y, at.Z + z))
		if left then
			shape:quad(left, right, b, a, color)
		end
		left, right = a, b
	end
end

-- The same stroke in several colours, widest at the back.
-- layers = { { color, size = 1, add = 0, long = 1 }, ... }, `gap` studs apart.
function Forge.painted(shape, path, width, profile, layers, steps, z, gap)
	for index, layer in ipairs(layers) do
		local long, size, add = layer.long or 1, layer.size or 1, layer.add or 0
		local reach = 1 + add / 6 -- the outline also runs past the tip
		Forge.stroke(shape, function(s)
			return path(s * long * reach)
		end, function(s)
			return width * size * profile(s) + add * math.min(1, s * 14, (1 - s) * 5)
		end, steps, z - (index - 1) * gap, layer[1])
	end
end

-- The same on both faces, for pieces that turn: feathers, leaves.
function Forge.twoFaced(shape, path, width, profile, layers, steps, gap)
	Forge.painted(shape, path, width, profile, layers, steps, 0, gap)
	Forge.painted(shape, path, width, profile, layers, steps, 0, -gap)
end

-- Kite from the centre outwards: ink needles and rays.
function Forge.kite(shape, angle, from, to, width, z, color, belly)
	local out, side = v3(sin(angle), cos(angle), 0), v3(cos(angle), -sin(angle), 0)
	local middle, depth = out * (from + (to - from) * (belly or 0.3)), v3(0, 0, z)
	shape:quad(shape:point(out * from + depth), shape:point(middle + side * width + depth), shape:point(out * to + depth), shape:point(middle - side * width + depth), color)
end

-- Ring, or disc when `inner` is 0.
function Forge.disc(shape, inner, outer, z, color, segments)
	local before
	segments = segments or 40
	for i = 0, segments do
		local a = i / segments * TAU
		local dir = v3(sin(a), cos(a), 0)
		local row = { shape:point(dir * inner + v3(0, 0, z)), shape:point(dir * outer + v3(0, 0, z)) }
		if before then
			shape:quad(before[1], before[2], row[2], row[1], color)
		end
		before = row
	end
end

-- Four-point star.
function Forge.glint(shape, at, size, colors)
	for depth, color in ipairs(colors) do
		local center = shape:point(at - v3(0, 0, depth * 0.05))
		local rim = {}
		for i = 1, 24 do
			local a = i / 24 * TAU
			local x, y = sin(a), cos(a)
			local r = (depth == 1 and size or size * 0.74) / (math.abs(x) ^ 0.45 + math.abs(y) ^ 0.45) ^ (1 / 0.45)
			rim[i] = shape:point(at + v3(x * r * 0.72, y * r, -depth * 0.05))
		end
		for i = 1, 24 do
			shape:tri(center, rim[i], rim[i % 24 + 1], color)
		end
	end
end

---------------------------------------------------------------- paint around the Y axis
-- Crescent that stands like the wall of a bowl, striped along its length; the head
-- (towards `to`) is the heavy end. Degrees, 0 = -Z, positive = right.
-- o = { from, to, width, radius, high = 0, climb = 0, steps = 44, seed,
--   stripes = { { colour name, until (0..1 from bottom to top), torn = 0 }, ... } }
function Forge.band(shape, c, o)
	local dice, steps, high, climb = Random.new(o.seed or 1), o.steps or 44, o.high or 0, o.climb or 0
	local before
	local teeth = {}
	for s = 0, steps do
		local t = s / steps
		local a, fat = math.rad(o.from + (o.to - o.from) * t), o.width * sin(math.pi * t ^ 1.5) ^ 0.85
		local row, last = {}, 0
		for b = 0, #o.stripes do
			local stripe = o.stripes[b]
			if stripe and stripe[3] then -- the inner borders are torn like a dry brush
				teeth[b] = s % 3 == 0 and dice:NextNumber() or (teeth[b] or 0) * 0.6
			end
			last = math.max(last, stripe and stripe[2] - (stripe[3] or 0) * (teeth[b] or 0) or 0)
			local far = o.radius + last * fat * 0.55
			row[b] = shape:point(v3(sin(a) * far, high + (t - 0.5) * climb + (last - 0.5) * fat * 0.8, -cos(a) * far))
		end
		if before then
			for b, stripe in ipairs(o.stripes) do
				shape:quad(before[b - 1], before[b], row[b], row[b - 1], c[stripe[1]])
			end
		end
		before = row
	end
end

---------------------------------------------------------------- solid brush
-- Tapering 3D strand of nested skins, outermost first; all but the last are turned
-- inside out, so its colour bands hold from every side.
-- { path, width, normal, flat = 1, radius = profile, steps, sides,
--   layers = { { color, size = 1, add = 0, from = 0, to = 1 }, ... } }
function Forge.strand(shape, o)
	local steps, sides, radius, flat = o.steps or 8, o.sides or 6, o.radius or Forge.teardrop, o.flat or 1
	for index, layer in ipairs(o.layers) do
		local from, to, add, size, color = layer.from or 0, layer.to or 1, layer.add or 0, layer.size or 1, layer[1]
		local function face(a, b, c)
			if index < #o.layers then
				b, c = c, b
			end
			shape:tri(a, b, c, color)
		end
		local function frame(s)
			local t = from + (to - from) * s
			local tangent = (o.path(t + 0.02) - o.path(t - 0.02)).Unit
			local normal = type(o.normal) == "function" and o.normal(t) or o.normal or v3(0, 0, -1)
			local side = tangent:Cross(normal).Unit
			return o.path(t), tangent, side, side:Cross(tangent)
		end
		local at, tangent = frame(0)
		local first, before = shape:point(at - tangent * add), nil
		for step = 1, steps - 1 do
			local s = step / steps
			local center, _, side, out = frame(s)
			local fat = o.width * radius(s) * size
			local row = {}
			for i = 1, sides do
				local a = i / sides * TAU
				row[i] = shape:point(center + side * cos(a) * (fat + add) + out * sin(a) * (fat * flat + add))
			end
			for i = 1, sides do
				local j = i % sides + 1
				if before then
					face(before[j], before[i], row[i])
					face(before[j], row[i], row[j])
				else
					face(first, row[i], row[j])
				end
			end
			before = row
		end
		at, tangent = frame(1)
		local last = shape:point(at + tangent * add * 1.6)
		for i = 1, sides do
			face(before[i % sides + 1], before[i], last)
		end
	end
end

---------------------------------------------------------------- the great aura, one drawing of a looping flip-book
-- Two rows of flame tongues: a tall one behind and a hotter one in front of it, each
-- with its own ink line, plus low tongues before the hero's feet, licks that tear off
-- and white-hot rays. The hero stands in the middle, the viewer is towards -Z.
-- o = { height, spread (half width of the base), tongues, width, sway, twist (tips lean
--   round to one side), lean (tips open outwards; negative = close), feet, rays, seed }
local function flame(shape, c, k, o, root, height, width, phase, row, side, licks)
	local life = (k + phase) % 1
	local tall = height * (0.9 + 0.14 * sin(life * TAU))
	local function path(s)
		local bend = o.sway * height * 0.075 * s ^ 1.2 * sin(TAU * (1.05 * s - k + phase))
		local open = side * (o.lean or -0.1) * tall * s ^ 1.6 + (o.twist or 0) * tall * s ^ 2
		return root + v3(bend + open + side * sin(math.pi * math.min(s * 1.2, 1)) * width * 0.5, s * tall, 0)
	end
	local layers = row == 1 and { { c.dark, add = 0.2 }, { c.deep, add = 0.09 }, { c.main, size = 0.74, long = 0.9 }, { c.light, size = 0.3, long = 0.66 } }
		or { { c.dark, add = 0.15 }, { c.deep, add = 0.07 }, { c.main, size = 0.86, long = 0.93 }, { c.light, size = 0.58, long = 0.74 }, { c.white, size = 0.32, long = 0.52 } }
	Forge.painted(shape, path, width, Forge.teardrop, layers, licks and 9 or 7, 0, 0.05)
	if not licks then
		return
	end
	-- a lick climbs the edge and lets go
	local climb = (k + phase * 1.7) % 1
	local from = path(0.25 + climb * 0.6)
	local way = side == 0 and 1 or math.sign(side)
	local big = sin(math.pi * climb) ^ 0.8 * width
	if big > 0.12 then
		local out = way * (0.5 + 0.35 * climb) * width
		local lick = Forge.bezier({ from, from + v3(out * 1.1, big * 0.6, -0.2), from + v3(out * 1.5, big * 2, -0.2), from + v3(out * 0.8, big * 3.6, -0.2) })
		Forge.painted(shape, lick, big * 0.42, Forge.teardrop, { { c.dark, add = 0.12 }, { c.deep, add = 0.05 }, { c.main, size = 0.85 }, { c.light, size = 0.45, long = 0.7 } }, 5, 0, 0.05)
	end
end

function Forge.aura(shape, c, k, o)
	local dice = Random.new(o.seed or 5)
	local count, spread = o.tongues, o.spread
	for row = 1, 2 do
		for i = 1, count do
			local u = (i - 0.5) / count * 2 - 1
			if row == 2 then
				u = u * 0.86 + 0.5 / count
			end
			local share = (1 - 0.42 * math.abs(u) ^ 1.6) * dice:NextNumber(0.8, 1.12) * (row == 1 and 1 or 0.62)
			local width = o.width * dice:NextNumber(0.8, 1.2) * (row == 1 and 1 or 0.72)
			flame(shape, c, k, o, v3(u * spread, -0.3, 4.3 - row * 0.7 - (i % 3) * 0.02), o.height * share, width, dice:NextNumber(), row, u, true)
		end
	end
	for i = 1, o.rays or 5 do -- white-hot needles from the floor
		local u = (i - 0.5) / (o.rays or 5) * 2 - 1
		local tall = o.height * (0.42 + 0.3 * math.abs(sin((k + i * 0.37) * TAU))) * (1 - 0.35 * u * u)
		local x = u * spread * 0.72
		Forge.stroke(shape, function(s)
			return v3(x * (1 + 0.12 * s), s * tall, 2.55)
		end, function(s)
			return 0.13 * (1 - s) + 0.02
		end, 2, 0, c.white)
	end
	for i = 1, o.feet or 9 do -- low flames in front, higher at the sides
		local u = ((i - 0.5) / (o.feet or 9) * 2 - 1) * 1.15
		local a = u * 1.35
		local tall = (1.1 + 3.4 * u * u) * dice:NextNumber(0.8, 1.2) * o.height / 16
		flame(shape, c, k, o, v3(sin(a) * spread * 1.02, -0.25, -cos(a) * spread * 0.62), tall, 0.3 + tall * 0.16, dice:NextNumber(), 2, u)
	end
	for i = 1, 7 do -- sparks torn off the tips
		local climb = (k + i * 0.618) % 1
		local x = dice:NextNumber(-1, 1) * spread * (1.15 - 0.3 * climb)
		local at = v3(x + sin(climb * 5 + i) * 0.4 + (o.twist or 0) * o.height * climb * 0.6, o.height * (0.35 + 0.75 * climb), 2.5)
		local size = sin(math.pi * climb) ^ 0.7 * dice:NextNumber(0.3, 0.6)
		if size > 0.06 then
			Forge.painted(shape, Forge.bezier({ at, at + v3(size * 0.7, size, 0), at + v3(-size * 0.6, size * 2.2, 0), at + v3(size * 0.2, size * 3.8, 0) }), size * 0.5, Forge.teardrop, { { c.dark, add = 0.09 }, { c.main }, { c.white, size = 0.5, long = 0.7 } }, 5, 0, 0.05)
		end
	end
end

---------------------------------------------------------------- baked parts
local MAX_SPARE = 140
local shelves = {} -- [key] = { center, spare = { parts } }
local spares = 0
local folder
local warned = false

local function keyOf(form, name, frame)
	return "Awaken/" .. form.name .. "/" .. name .. frame
end

local function bake(form, name, frame)
	local drawing = form.drawings[name]
	local key = keyOf(form, name, frame)
	local ok, part = pcall(MeshKit.part, key, function(shape)
		drawing.draw(shape, form.colours, (frame - 1) / (drawing.frames or 1))
	end, { twoSided = drawing.flat == true })
	if not ok then
		if not warned then
			warned = true
			warn("[Awakening] " .. tostring(part))
		end
		return nil
	end
	shelves[key] = shelves[key] or { center = -part.PivotOffset.Position, size = part.Size, spare = {} }
	return part
end

function Forge.prepare(form)
	if form.prepared then
		return
	end
	form.prepared = true
	for name, drawing in pairs(form.drawings) do
		for frame = 1, drawing.frames or 1 do
			local part = bake(form, name, frame)
			if part then
				part:Destroy()
			end
			task.wait()
		end
	end
end

local function borrow(form, name, frame)
	local shelf = shelves[keyOf(form, name, frame)]
	local part = shelf and table.remove(shelf.spare)
	if part then
		spares -= 1
		if part.Parent then
			return part
		end
	end
	part = bake(form, name, frame)
	if not part then
		return nil
	end
	if not folder or not folder.Parent then
		folder = Instance.new("Folder")
		folder.Name = "AwakeningLocal"
		folder.Parent = workspace
	end
	part.Anchored = true
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Transparency = 1
	part.Parent = folder
	return part
end

-- May yield when the form is not prepared yet. `only` = the one page that will be shown.
function Forge.take(form, name, only)
	local pages = {}
	for frame = only or 1, only or form.drawings[name].frames or 1 do
		local part = borrow(form, name, frame)
		if not part then
			Forge.give({ pages = pages })
			return nil
		end
		local shelf = shelves[keyOf(form, name, frame)]
		pages[only and 1 or frame] = { part = part, shelf = shelf, size = part.Size, fade = 1 }
	end
	return { pages = pages }
end

local function setFade(page, fade)
	if math.abs(page.fade - fade) > 0.004 then
		page.fade = fade
		page.part.Transparency = fade
	end
end

function Forge.give(piece)
	for _, page in ipairs(piece and piece.pages or {}) do
		if spares < MAX_SPARE then
			setFade(page, 1)
			table.insert(page.shelf.spare, page.part)
			spares += 1
		else
			page.part:Destroy()
		end
	end
	if piece then
		piece.pages, piece.shown = {}, nil
	end
end

function Forge.hide(piece)
	if piece and piece.shown then
		setFade(piece.shown, 1)
		piece.shown = nil
	end
end

local moving, frames = {}, {}

-- Puts the origin of the drawing at `frame`. `page` counts from 1 and wraps around.
function Forge.show(piece, frame, scale, page, fade)
	if not piece or #piece.pages == 0 then
		return
	end
	scale = type(scale) == "number" and v3(scale, scale, scale) or scale
	if math.min(scale.X, scale.Y, scale.Z) < 0.01 or (fade or 0) > 0.98 then
		Forge.hide(piece)
		return
	end
	local shown = piece.pages[((page or 1) - 1) % #piece.pages + 1]
	if piece.shown ~= shown then
		Forge.hide(piece)
		piece.shown = shown
	end
	setFade(shown, fade or 0)
	local size = (shown.shelf.size * scale):Max(v3(0.02, 0.02, 0.02))
	if (size - shown.size).Magnitude > 0.004 then
		shown.size = size
		shown.part.Size = size
	end
	table.insert(moving, shown.part)
	table.insert(frames, frame * CFrame.new(shown.shelf.center * scale))
end

function Forge.flush()
	if #moving > 0 then
		workspace:BulkMoveTo(moving, frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moving)
		table.clear(frames)
	end
end

return Forge
