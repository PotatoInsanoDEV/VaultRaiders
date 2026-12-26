--!optimize 2
-- Chisels for skin art: trimmed blades, horns, crystals, bolts, broken rings, roses.
-- A sculpture has the shapes `solid`, `glow` (drawn neon) and `cloth` (covered by the
-- painting `paint` = { key, width, height, base colour, function(canvas) }), and colours `c`:
--   main, light, dark   plates;  trim   thin bright lines
--   gold, bronze        lit and shaded metal in the skin's main colour
--   glow, hot, white    energy, from saturated to white;  deep, ink   its dark bands
-- Drawn like the heroes: X = the hero's right, Y up, -Z forward.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MeshKit = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("MeshKit"))
local PaintKit = require(ReplicatedStorage.Modules:WaitForChild("PaintKit"))
local Palettes = require(script.Parent.Parent:WaitForChild("Heroes"):WaitForChild("Palettes"))
local Energy = require(script.Parent.Parent:WaitForChild("Energy"))
local ItemData = require(ReplicatedStorage.Modules:WaitForChild("ItemData"))

local Sculpt = {}
Sculpt.__index = Sculpt

local v3, v2 = Vector3.new, Vector2.new
local sin, cos, rad, clamp = math.sin, math.cos, math.rad, math.clamp
local TAU = math.pi * 2
local BLACK = Color3.new()

-- Skins whose second colour is nearly white get real gold instead.
local METAL = {
	Sunforged = { trim = Color3.fromRGB(255, 180, 52), gold = Color3.fromRGB(242, 148, 36), bronze = Color3.fromRGB(150, 70, 22), main = Color3.fromRGB(78, 38, 20), dark = Color3.fromRGB(44, 20, 14), second = Color3.fromRGB(255, 236, 150) },
	ThunderKing = { trim = Color3.fromRGB(255, 214, 92), second = Color3.fromRGB(255, 226, 118) },
}

local colors = {}
-- Colours of a skin, shared by everything it wears.
function Sculpt.colors(skinId)
	if not colors[skinId] then
		local armour, skin = Palettes.get("Warrior", skinId), ItemData.Skins[skinId]
		local energy = Energy.palette(skin.Primary)
		colors[skinId] = {
			gold = energy.main:Lerp(energy.deep, 0.35), bronze = energy.deep:Lerp(BLACK, 0.12),
			main = armour.main, light = armour.light, dark = armour.dark, trim = armour.trim, second = skin.Secondary,
			glow = energy.main, hot = energy.light, white = energy.white, deep = energy.deep, ink = energy.dark, rim = energy.rim,
		}
		for name, color in pairs(METAL[skinId] or {}) do
			colors[skinId][name] = color
		end
	end
	return colors[skinId]
end

function Sculpt.new(skinId)
	return setmetatable({ solid = MeshKit.shape(), glow = MeshKit.shape(), cloth = MeshKit.shape(), c = Sculpt.colors(skinId) }, Sculpt)
end

-- Runs `draw` in a moved, turned or mirrored space.
function Sculpt:at(cframe, draw, scale)
	self.solid:at(cframe, function()
		self.glow:at(cframe, function()
			self.cloth:at(cframe, draw, scale)
		end, scale)
	end, scale)
end

-- Runs `draw(side)` for the right side and mirrors it to the left.
function Sculpt:both(draw)
	draw(1)
	self:at(CFrame.identity, function()
		draw(-1)
	end, v3(-1, 1, 1))
end

local function bezier(points, t)
	local list = table.clone(points)
	for size = #list - 1, 1, -1 do
		for i = 1, size do
			list[i] = list[i]:Lerp(list[i + 1], t)
		end
	end
	return list[1]
end
Sculpt.bezier = bezier

---------------------------------------------------------------- outlines of a blade: width along its length, 0..1
Sculpt.Outline = {
	leaf = function(t)
		return sin(math.pi * t ^ 0.62) ^ 0.8
	end,
	feather = function(t) -- narrow quill, full body, blunt swept tip
		return math.min(0.34 + t * 1.5, 1) * (1 - t ^ 5) ^ 0.75
	end,
	flame = function(t)
		return 1.9 * (t + 0.05) ^ 0.5 * (1 - t) ^ 1.05
	end,
	spike = function(t)
		return (1 - t) ^ 0.75
	end,
}

-- Curved blade with a raised spine, the same on both faces, in hard bands of colour.
-- { path = 2..5 points of a curve, or points = corners kept sharp, width, normal, steps = 6,
--   outline = function(t), thick = 0.12, trim = 0.05 (line width), line = colour of the trim,
--   lineGlow = true, face, shade = colour of the half past the spine,
--   core = 0 (share of the half width that glows along the spine), coreColor,
--   burn = 1 (from there on the blade glows), burnFace, burnLine }
function Sculpt:blade(o)
	local c = self.c
	local sharp = o.points
	local steps = sharp and #sharp - 1 or o.steps or 6
	local outline = o.outline or Sculpt.Outline.leaf
	local normal, thick, trim = (o.normal or v3(0, 0, -1)).Unit, (o.thick or 0.12) / 2, o.trim or 0.05
	local face = o.face or c.main
	local shade = o.shade or face:Lerp(BLACK, 0.35)
	local rows = {}
	for i = 0, steps do
		local t = i / steps
		local at, tangent, stretch = nil, nil, 1
		if sharp then
			at = sharp[i + 1]
			local before = i > 0 and (at - sharp[i]).Unit or nil
			local after = i < steps and (sharp[i + 2] - at).Unit or nil
			tangent = ((before or after) + (after or before)).Unit
			stretch = 1 / math.max((before or after):Dot(tangent), 0.45) -- full width around the corner
		else
			at = bezier(o.path, t)
			tangent = (bezier(o.path, math.min(t + 0.03, 1)) - bezier(o.path, math.max(t - 0.03, 0))).Unit
		end
		local side = tangent:Cross(normal).Unit
		local half = o.width / 2 * outline(t) * stretch
		local rise = side:Cross(tangent) * thick * math.min(half / (o.width / 2) * 1.6, 1)
		local line = math.min(trim, half * 0.85)
		rows[i] = { at = at, side = side, rise = rise, t = t, ids = {}, offsets = { half, half - line, (half - line) * (o.core or 0), 0 }, lifts = { 0, 0.62, 0.95, 1 } }
	end
	local function point(shape, row, k, way, up)
		local key = (shape == self.glow and 100 or 0) + k * 10 + (k < 4 and way > 0 and 2 or 0) + (k > 1 and up > 0 and 1 or 0)
		if not row.ids[key] then
			row.ids[key] = shape:point(row.at + row.side * row.offsets[k] * way + row.rise * row.lifts[k] * up)
		end
		return row.ids[key]
	end
	for i = 1, steps do
		local a, b = rows[i - 1], rows[i]
		local burning = (a.t + b.t) / 2 > (o.burn or 2)
		local bands = {
			{ burning and (o.burnLine or c.hot) or o.line or c.trim, burning or o.lineGlow },
			{ burning and (o.burnFace or c.glow) or face, burning or o.faceGlow },
			(o.core or 0) > 0 and { o.coreColor or c.hot, true } or nil,
		}
		for k, band in pairs(bands) do
			local shape = band[2] and self.glow or self.solid
			local last = k == 2 and not bands[3] and 4 or k + 1
			for way = -1, 1, 2 do
				local color = k == 2 and way > 0 and not burning and shade or band[1]
				for up = -1, 1, 2 do
					local p, q, r, s = point(shape, a, k, way, up), point(shape, a, last, way, up), point(shape, b, last, way, up), point(shape, b, k, way, up)
					if way * up < 0 then
						shape:quad(p, q, r, s, color)
					else
						shape:quad(s, r, q, p, color)
					end
				end
			end
		end
	end
end

-- Tongue of fire in four bands, all glowing.
function Sculpt:flame(path, width, normal)
	local c = self.c
	self:blade({ path = path, width = width, normal = normal, outline = Sculpt.Outline.flame, thick = width * 0.4, trim = width * 0.11, line = c.deep, lineGlow = true, face = c.glow, shade = c.glow, faceGlow = true, core = 0.5, coreColor = c.hot, steps = 6 })
end

-- Lightning in three bands through sharp corners.
function Sculpt:bolt(points, width, normal, o)
	o = o or {}
	local c = self.c
	self:blade({ points = points, width = width, normal = normal, outline = o.outline or Sculpt.Outline.spike, thick = o.thick or width * 0.3, trim = o.trim or width * 0.16, line = o.line or c.ink, face = o.face or c.glow, shade = o.shade or o.face or c.glow, faceGlow = o.faceGlow ~= false, core = o.core or 0.5, coreColor = o.coreColor or c.white, lineGlow = o.lineGlow })
end

-- Round tapering tube along a curve: horns, thorns, vines, bones.
-- { path, radius = function(t), color = function(t) -> Color3, glows = from this t on it is neon, sides = 8, steps = 10, flat = 1 }
function Sculpt:tube(o)
	local steps, sides = o.steps or 10, o.sides or 8
	local before, beforeColor
	for i = 0, steps do
		local t = i / steps
		local at = bezier(o.path, t)
		local tangent = (bezier(o.path, math.min(t + 0.03, 1)) - bezier(o.path, math.max(t - 0.03, 0))).Unit
		local side = tangent:Cross(o.normal or v3(0, 0, -1)).Unit
		local out = side:Cross(tangent)
		local radius = math.max(o.radius(t), 0.004)
		local ring = {}
		for k = 0, sides - 1 do
			local a = k / sides * TAU
			ring[k + 1] = at + side * cos(a) * radius + out * sin(a) * radius * (o.flat or 1)
		end
		if before then
			local neon = (i - 0.5) / steps > (o.glows or 2)
			local shape, color = neon and self.glow or self.solid, o.color((i - 0.5) / steps)
			local shared = neon == (beforeColor == true) and before.ids
			local low, high = shared or {}, {}
			for k = 1, sides do
				low[k] = shared and shared[k] or shape:point(before[k])
				high[k] = shape:point(ring[k])
			end
			for k = 1, sides do
				local n = k % sides + 1
				shape:quad(low[n], low[k], high[k], high[n], color)
			end
			ring.ids, beforeColor = high, neon
		else
			local ids = {}
			for k = 1, sides do
				ids[k] = self.solid:point(ring[k])
			end
			for k = 2, sides - 1 do
				self.solid:tri(ids[1], ids[k], ids[k + 1], o.color(0))
			end
		end
		before = ring
	end
end

-- Cut crystal with flat facets in three tones and bright ridges.
-- { from, to, radius, sides = 6, flat = 1 (depth / width), normal, tones = { light, middle, dark }, ridge = colour, ridges = 0.03 (width), neck = 0.72, foot = 0.5 }
function Sculpt:crystal(o)
	local c = self.c
	local sides = o.sides or 6
	local tones = o.tones or { c.hot, c.glow, c.deep }
	local along = o.to - o.from
	local axis = along.Unit
	local normal = o.normal or (math.abs(axis.Z) > 0.9 and Vector3.yAxis or v3(0, 0, -1))
	local side = axis:Cross(normal).Unit
	local out = side:Cross(axis)
	local function ring(t, k)
		local list = {}
		for i = 0, sides - 1 do
			local a = (i + 0.5) / sides * TAU
			list[i + 1] = o.from + along * t + (side * cos(a) + out * sin(a) * (o.flat or 1)) * o.radius * k
		end
		return list
	end
	local neck = o.neck or 0.72
	local low, high = ring(0, o.foot or 0.5), ring(neck, 1)
	for i = 1, sides do
		local n = i % sides + 1
		local a = i / sides * TAU
		local lit = cos(a) * 0.55 + math.abs(sin(a)) * 0.2 + (i % 2 == 0 and 0.35 or -0.2)
		local tone = lit > 0.4 and tones[1] or lit > -0.25 and tones[2] or tones[3]
		local shape = o.neon and self.glow or self.solid
		local function put(p)
			return shape:point(p)
		end
		shape:quad(put(low[n]), put(low[i]), put(high[i]), put(high[n]), tone)
		shape:tri(put(high[n]), put(high[i]), put(o.to), (i % 2 == 0 and c.white or tones[1]))
		shape:tri(put(low[i]), put(low[n]), put(o.from - along * (o.tail or 0)), tones[3])
		local width = o.ridges or 0.03
		if width > 0 then
			local center = o.from + along * neck
			local radial = (high[i] - center).Unit
			local across = axis:Cross(radial).Unit * width / 2
			local lift = radial * 0.008
			local g = self.glow
			local p, q = low[i] + lift, high[i] + lift
			g:quad(g:point(p - across), g:point(p + across), g:point(q + across), g:point(q - across), o.ridge or c.white)
			g:tri(g:point(q - across), g:point(q + across), g:point(o.to + lift), o.ridge or c.white)
		end
	end
end

-- Ring (or part of one) in the XY plane. Angles in degrees, 0 = up, positive = to the hero's right.
-- { radius, from = 0, to = 360, segments = 32, sharp = true (ends run into points),
--   profile = { { offset from the radius, offset in Z, Color3, neon }, ... } }  closed, clockwise in (radius, Z)
function Sculpt:arc(o)
	local from, to = o.from or 0, o.to or 360
	local whole = to - from >= 360
	local segments = o.segments or 32
	local n = #o.profile
	local before
	for i = 0, segments do
		local t = i / segments
		local a = rad(from + (to - from) * t)
		local out = v3(sin(a), cos(a), 0)
		local k = (o.sharp and not whole) and math.max(sin(math.pi * t), 0) ^ 0.6 or 1
		local row = {}
		for j, p in ipairs(o.profile) do
			row[j] = out * (o.radius + p[1] * k) + v3(0, 0, p[2] * k)
		end
		if before then
			for j, p in ipairs(o.profile) do
				local m = j % n + 1
				local shape = p[4] and self.glow or self.solid
				shape:quad(shape:point(before[j]), shape:point(before[m]), shape:point(row[m]), shape:point(row[j]), p[3])
			end
		end
		before = row
	end
end

-- Usual ring section: dark metal with a bright line on both faces and a glowing inner edge.
function Sculpt:hoop(width, thick, o)
	o = o or {}
	local c = self.c
	local w, t = width / 2, thick / 2
	local body, line, inner = o.body or c.main, o.line or c.trim, o.inner or c.glow
	return {
		{ -w, -t * 0.4, inner, true }, { -w, t * 0.4, inner, true }, { -w * 0.55, t, body }, { w * 0.45, t, line, o.lineGlow }, { w, t * 0.4, line, o.lineGlow },
		{ w, -t * 0.4, line, o.lineGlow }, { w * 0.45, -t, body }, { -w * 0.55, -t, inner, true },
	}
end

-- Four-point (or more) glint: concave star plate in the XY plane.
function Sculpt.glint(size, thin, points)
	local list = {}
	local count = (points or 4) * 4
	for i = 0, count - 1 do
		local a = i / count * TAU
		local k = math.abs(cos(a * (points or 4) / 2)) ^ (thin or 4)
		list[i + 1] = v2(sin(a), cos(a)) * size * (0.16 + 0.84 * k)
	end
	return list
end

-- Regular polygon with a corner at the top.
function Sculpt.polygon(size, corners)
	local list = {}
	for i = 0, corners - 1 do
		local a = i / corners * TAU
		list[i + 1] = v2(sin(a), cos(a)) * size
	end
	return list
end

-- Glowing star, raised in the middle of both faces: a coloured rim around a white heart.
function Sculpt:star(size, o)
	o = o or {}
	local c, g = self.c, self.glow
	local outline = Sculpt.glint(size, o.thin, o.points)
	local high = o.high or size * 0.16
	for up = -1, 1, 2 do
		for _, layer in ipairs({ { 1, 0, 0, o.edge or c.glow }, { 0.68, 0.32 * high + 0.02, 0.03, c.white } }) do
			local middle, rim = g:point(v3(0, 0, (high + layer[3]) * up)), {}
			for i, at in ipairs(outline) do
				rim[i] = g:point(v3(at.X * layer[1], at.Y * layer[1], layer[2] * up))
			end
			for i = 1, #rim do
				local a, b = rim[i], rim[i % #rim + 1]
				g:tri(middle, up > 0 and b or a, up > 0 and a or b, layer[4])
			end
		end
	end
end

-- Rose looking towards +Y: petals curling around a spiral.
function Sculpt:rose(size, face, shade, line)
	local solid = self.solid
	for layer = 0, 3 do
		local count = 3 + layer
		local reach, height = size * (0.22 + layer * 0.26), size * (0.62 - layer * 0.13)
		for i = 0, count - 1 do
			local a = (i / count + layer * 0.29) * TAU
			local spread = TAU / count * 0.66
			local columns, before = 4, nil
			for k = 0, columns do
				local u = k / columns * 2 - 1
				local turn = a + u * spread
				local out = v3(sin(turn), 0, cos(turn))
				local top = height + size * 0.12 * (1 - u * u) - size * 0.1 * math.abs(u) ^ 3
				local flare = reach * (1 + 0.24 * (1 - u * u))
				local spots = { out * reach * 0.35, out * reach * 0.95 + v3(0, top * 0.55, 0), out * flare + v3(0, top, 0), out * (flare + size * 0.09) + v3(0, top - size * 0.05, 0) }
				if before then
					for r = 1, 3 do
						local color = r == 3 and line or r == 2 and face or shade
						local function put(p)
							return solid:point(p)
						end
						solid:quad(put(before[r]), put(spots[r]), put(spots[r + 1]), put(before[r + 1]), color)
						if r > 1 or layer == 3 then -- the feet of the inner petals are never seen from outside
							solid:quad(put(before[r + 1]), put(spots[r + 1]), put(spots[r]), put(before[r]), r == 3 and line or shade)
						end
					end
				end
				before = spots
			end
		end
	end
end

-- Corners of a lightning bolt between two points, swaying across `side`.
function Sculpt.zigzag(from, to, corners, sway, side)
	local list = { from }
	for i = 1, corners do
		local t = i / (corners + 1)
		list[i + 1] = from:Lerp(to, t + (i % 2 == 0 and -0.05 or 0.05)) + side * sway * (i % 2 == 0 and -1 or 1) * (1 - t * 0.5)
	end
	list[corners + 2] = to
	return list
end

---------------------------------------------------------------- finished parts
local baked = {} -- [key] = { kinds = which meshes a sculpture has, paint }

-- New parts of a sculpture, drawn once per key: "Skin", "Glow", "Cloth". May yield the first time.
function Sculpt.parts(key, skinId, draw)
	key = "skin/" .. key
	if not baked[key] then
		local sculpture, kinds = Sculpt.new(skinId), {}
		draw(sculpture, sculpture.c)
		for _, kind in ipairs({ "solid", "glow", "cloth" }) do
			local shape = sculpture[kind]
			if #shape.faces > 0 then
				table.insert(kinds, kind)
				MeshKit.part(key .. kind, function(target)
					target.points, target.faces = shape.points, shape.faces
				end, { crease = 32 }):Destroy()
			end
		end
		baked[key] = { kinds = kinds, paint = sculpture.paint }
	end
	local parts = {}
	for i, kind in ipairs(baked[key].kinds) do
		local part = MeshKit.part(key .. kind)
		part.Name = kind == "glow" and "Glow" or kind == "cloth" and "Cloth" or "Skin"
		part.Material = kind == "glow" and Enum.Material.Neon or Enum.Material.SmoothPlastic
		part.CastShadow = false
		if kind == "cloth" then
			part.TextureContent = PaintKit.texture(table.unpack(baked[key].paint))
		end
		parts[i] = part
	end
	return parts
end

return Sculpt
