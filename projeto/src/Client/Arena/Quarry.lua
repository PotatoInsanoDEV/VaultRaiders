--!optimize 2
-- Stone yard of the battle places: brushes for cut stone, crystals and painted sky,
-- the bench that bakes each drawing once, and the Set that places the copies.
--
--   Quarry.define("rock", function(s) ... end)   s.stone  lit, warm dark stone
--                                                s.glow   greys, take the glow colour of the copy
--                                                s.shine  white-hot lines, never tinted
--                                                s.paint  flat painted colours (sky, silhouettes)
--                                                s.coat   lit greys, take the `coat` colour of the copy
--   Quarry.join("rocks", { { "rock", cframe, { scale = 2, glow = Color3, coat = Color3, tint = Color3 } }, ... })
--                                                pieces that stand still, baked as one drawing
--   local set = Quarry.set("Vault")
--   set:add("rock", cframe, { scale = 2, glow = Color3, boss = Color3, coat = Color3, bob = 1, spin = 0.2, axis = Vector3, shadow = true })
--       tint / boss also colour s.paint; veil = true shows a painting only under a boss,
--       flash = seconds between two short appearances (distant lightning)
--   set:tint(0..1)   0 = calm colours, 1 = boss colours
--   set:move(time)   floating pieces and lightning
--   set.paused       true makes the set wait before it bakes another drawing
--
-- Flat paintings look towards +Z. Everything yields only while it bakes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MeshKit = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("MeshKit"))

local Quarry = {}

local v3, v2, rgb = Vector3.new, Vector2.new, Color3.fromRGB
local sin, cos = math.sin, math.cos
local TAU = math.pi * 2
local WHITE = Color3.new(1, 1, 1)
local LIGHT = v3(-0.4, 0.75, 0.5).Unit

Quarry.Stone = {
	light = rgb(150, 131, 130),
	top = rgb(108, 94, 98),
	mid = rgb(76, 64, 70),
	dark = rgb(48, 39, 45),
	black = rgb(23, 17, 22),
	gold = rgb(222, 164, 72),
}
local STONE = Quarry.Stone

function Quarry.grey(value)
	return Color3.new(value, value, value)
end
local grey = Quarry.grey

---------------------------------------------------------------- brushes
-- Flat face through `list`, turned away from `core` (or towards it).
function Quarry.face(shape, list, color, core, inward)
	local normal, middle = Vector3.zero, list[1] / #list
	for i = 2, #list do
		middle += list[i] / #list
		if i < #list then
			normal += (list[i] - list[1]):Cross(list[i + 1] - list[1])
		end
	end
	local away = normal:Dot(middle - core) >= 0
	local ids = {}
	for i, p in ipairs(list) do
		ids[i] = shape:point(p)
	end
	for i = 2, #list - 1 do
		if away ~= (inward == true) then
			shape:tri(ids[1], ids[i], ids[i + 1], color)
		else
			shape:tri(ids[1], ids[i + 1], ids[i], color)
		end
	end
end
local face = Quarry.face

-- Colour of a stone face by the way it looks: hard painted shadows. `tones` is another
-- set of the five colours of Quarry.Stone.
function Quarry.shade(a, b, c, core, tones)
	tones = tones or STONE
	local normal = (b - a):Cross(c - a)
	if normal.Magnitude < 1e-6 then
		return tones.dark
	end
	normal = normal.Unit
	if normal:Dot((a + b + c) / 3 - core) < 0 then
		normal = -normal
	end
	local lit = normal:Dot(LIGHT)
	return lit > 0.62 and tones.top or lit > 0.1 and tones.mid or lit > -0.45 and tones.dark or tones.black
end
local shade = Quarry.shade

-- Thin line lying on an edge, turned away from `core`.
function Quarry.line(shape, a, b, width, color, core, lift)
	local out = (a + b) / 2 - core
	local along = (b - a).Unit
	out = out - along * out:Dot(along)
	if out.Magnitude < 1e-4 then
		return
	end
	out = out.Unit
	local side, up = along:Cross(out) * width / 2, out * (lift or 0.03)
	face(shape, { a - side + up, b - side + up, b + side + up, a + side + up }, color, core)
end
local line = Quarry.line

-- Block over an outline of Vector2 (x, z), from y0 to y1 with a bright chipped edge.
-- o = { bevel = 0.3, foot = 1 (size of the lower outline), slope = Vector2 (top height per stud),
--       tones = five colours like Quarry.Stone, top / edge / side = one colour, bottom = true }
function Quarry.block(shape, outline, y0, y1, o)
	o = o or {}
	local bevel, foot, slope, tones = o.bevel or 0.3, o.foot or 1, o.slope or Vector2.zero, o.tones or STONE
	local middle = Vector2.zero
	for _, p in ipairs(outline) do
		middle += p / #outline
	end
	local core = v3(middle.X, (y0 + y1) / 2, middle.Y)
	local lid, rim, low = {}, {}, {}
	for i, p in ipairs(outline) do
		local from = p - middle
		local inner = middle + from * math.max(1 - bevel * 1.3 / from.Magnitude, 0.2)
		local under = middle + from * foot
		lid[i] = v3(inner.X, y1 + (inner - middle):Dot(slope), inner.Y)
		rim[i] = v3(p.X, y1 - bevel + from:Dot(slope), p.Y)
		low[i] = v3(under.X, y0, under.Y)
	end
	face(shape, lid, o.top or tones.top, core)
	for i = 1, #outline do
		local j = i % #outline + 1
		face(shape, { rim[i], rim[j], lid[j], lid[i] }, o.edge or tones.light, core)
		face(shape, { low[i], low[j], rim[j], rim[i] }, o.side or shade(low[i], low[j], rim[j], core, tones), core)
	end
	if o.bottom then
		face(shape, low, tones.black, core)
	end
	return lid, rim, low, core
end

function Quarry.rectangle(width, depth, x, z)
	x, z = x or 0, z or 0
	return { v2(x - width / 2, z - depth / 2), v2(x + width / 2, z - depth / 2), v2(x + width / 2, z + depth / 2), v2(x - width / 2, z + depth / 2) }
end

-- Boulder with lit cracks along its edges. rings = { { height, radius }, ... } from top to bottom.
function Quarry.boulder(s, seed, sides, rings, stretch, lit, tones)
	local dice, rows = Random.new(seed), {}
	stretch = stretch or Vector3.one
	for r, ring in ipairs(rings) do
		rows[r] = {}
		for i = 1, sides do
			local angle = (i + dice:NextNumber(-0.28, 0.28) + r * 0.35) / sides * TAU
			local reach = ring[2] * dice:NextNumber(0.8, 1.16)
			rows[r][i] = v3(sin(angle) * reach, ring[1] + dice:NextNumber(-0.09, 0.09), cos(angle) * reach) * stretch
		end
	end
	local core, crown = v3(0, (rings[1][1] + rings[#rings][1]) / 2, 0) * stretch, v3(0, rings[1][1], 0) * stretch
	local function facet(a, b, c)
		face(s.stone, { a, b, c }, shade(a, b, c, core, tones), core)
	end
	for i = 1, sides do
		local j = i % sides + 1
		facet(crown, rows[1][i], rows[1][j])
		for r = 1, #rows - 1 do
			local a, b, c, d = rows[r][i], rows[r + 1][i], rows[r + 1][j], rows[r][j]
			facet(a, b, c)
			facet(a, c, d)
			if dice:NextNumber() < (lit or 0.4) then
				line(s.glow, a, r % 2 == 0 and c or b, 0.075, grey(0.62), core, 0.015)
				line(s.glow, a, r % 2 == 0 and c or b, 0.03, WHITE, core, 0.024)
			end
		end
	end
end

-- Long cut crystal standing on `frame`, in hard bands of the glow colour with white edges.
local BANDS = { 0.86, 0.3, 0.13, 0.42, 0.62, 0.2, 0.5 }
function Quarry.crystal(s, frame, height, width, o)
	o = o or {}
	local sides, turn = o.sides or 6, o.turn or 0
	local waist, neck = height * (o.waist or 0.3), height * (o.neck or 0.74)
	local tip = frame * v3(width * 0.16, height, width * 0.1)
	local core = frame * v3(0, height * 0.45, 0)
	local low, belly, high = {}, {}, {}
	for i = 1, sides do
		local angle = (i + (i % 2) * 0.25) / sides * TAU + turn
		local x, z = sin(angle) * width / 2, cos(angle) * width / 2
		low[i], belly[i] = frame * v3(x * 0.62, 0, z * 0.62), frame * v3(x, waist, z)
		high[i] = frame * v3(x * 0.8, neck + (i % 3 - 1) * height * 0.05, z * 0.8)
	end
	for i = 1, sides do
		local j = i % sides + 1
		local band = BANDS[(i - 1) % #BANDS + 1]
		face(s.glow, { low[i], low[j], belly[j], belly[i] }, { grey(band * 0.22), grey(band * 0.22), grey(band * 0.8) }, core)
		face(s.glow, { belly[i], belly[j], high[j], high[i] }, grey(band), core)
		face(s.glow, { high[i], high[j], tip }, grey(math.min(1, band * 1.5 + 0.12)), core)
		if o.point then
			face(s.glow, { low[i], low[j], frame * v3(0, -height * o.point, 0) }, grey(band * 0.2), core)
		end
		if i % 2 == 1 then
			local wide = width * 0.045
			line(s.shine, belly[i], high[i], wide, WHITE, core, wide * 0.4)
			line(s.shine, high[i], tip, wide * 0.8, WHITE, core, wide * 0.4)
		end
	end
end

-- Jagged flat strip through Vector3 points, seen from `side` and pointed at its end.
function Quarry.crack(shape, points, width, color, side)
	local before
	for i, at in ipairs(points) do
		local along = ((points[i + 1] or at) - (points[i - 1] or at)).Unit
		local wide = along:Cross(side) * (width * (1 - (i - 1) / (#points - 1)) / 2 + 0.005)
		if before then
			face(shape, { before[1], at - wide, at + wide, before[2] }, color, before[1] - side * 100)
		end
		before = { at - wide, at + wide }
	end
end

-- Flat ellipse in XY.
function Quarry.disc(shape, x, y, z, rx, ry, color, segments)
	segments = segments or 16
	local center, rim = shape:point(v3(x, y, z)), {}
	for i = 0, segments - 1 do
		local angle = i / segments * TAU
		rim[i] = shape:point(v3(x + cos(angle) * rx, y + sin(angle) * ry, z))
	end
	for i = 0, segments - 1 do
		shape:tri(center, rim[i], rim[(i + 1) % segments], color)
	end
end

-- Flat cut-out through Vector2 points; `color` may be function(x, y) -> Color3.
function Quarry.sheet(shape, outline, z, color)
	local first = #shape.faces + 1
	shape:at(CFrame.new(0, 0, z), function()
		shape:plate(outline, { thick = 0.02, bevel = 0.001, oneSided = true, face = type(color) ~= "function" and color or WHITE })
	end)
	for i = first, #shape.faces do
		if type(color) == "function" then
			local f, list = shape.faces[i], {}
			for corner = 1, 3 do
				local p = shape.points[f[corner]]
				list[corner] = color(p.X, p.Y)
			end
			f.colors = list
		end
	end
end

-- The outline and its mirror image across x = 0, given from top to bottom.
function Quarry.mirror(half)
	local list = table.clone(half)
	for i = #half, 1, -1 do
		if half[i].X ~= 0 then
			table.insert(list, v2(-half[i].X, half[i].Y))
		end
	end
	return list
end

-- Frame at `position` whose +Z looks at `target`.
function Quarry.toward(position, target)
	return CFrame.lookAt(position, position * 2 - target)
end

---------------------------------------------------------------- the bench
local LAYERS = { "stone", "glow", "shine", "paint", "coat" }
local drawings, benches = {}, {}

function Quarry.define(name, draw)
	drawings[name] = draw
end

local function dyed(colors, dye)
	if type(colors) == "table" then
		return { dyed(colors[1], dye), dyed(colors[2], dye), dyed(colors[3], dye) }
	end
	return colors and Color3.new(colors.R * dye.R, colors.G * dye.G, colors.B * dye.B) or dye
end

-- One drawing out of several, each at its own frame and in its own colours: fewer meshes to
-- bake and fewer parts to show. A layer still has to stay under some 18000 triangles.
function Quarry.join(name, pieces)
	Quarry.define(name, function(s)
		for _, piece in ipairs(pieces) do
			local cframe, o = piece[2], piece[3] or {}
			local scale, dyes, marks = o.scale or 1, { glow = o.glow, coat = o.coat, paint = o.tint }, {}
			for layer, shape in pairs(s) do
				marks[layer] = { #shape.points, #shape.faces }
			end
			drawings[piece[1]](s)
			for layer, shape in pairs(s) do
				local points, faces, dye = shape.points, shape.faces, dyes[layer]
				for i = marks[layer][1] + 1, #points do
					points[i] = cframe * (points[i] * scale)
				end
				for i = marks[layer][2] + 1, dye and #faces or 0 do
					faces[i].colors = dyed(faces[i].colors, dye)
				end
			end
		end
	end)
end

-- Bakes the layers of a drawing. Returns { layer = template }, or nil when meshes
-- cannot be made here. A drawing with a mistake or that is too big for a mesh is told by its name.
local function bench(name)
	while benches[name] == "busy" do
		task.wait()
	end
	if benches[name] == nil then
		benches[name] = "busy"
		local shapes = {}
		for _, layer in ipairs(LAYERS) do
			shapes[layer] = MeshKit.shape()
		end
		local drawn, problem = pcall(drawings[name], shapes)
		if not drawn then
			warn("[Arena] " .. name .. ": " .. tostring(problem))
			benches[name] = false
			return nil
		end
		local ok, result = pcall(function()
			local made = {}
			for _, layer in ipairs(LAYERS) do
				if #shapes[layer].faces > 0 then
					task.wait()
					local part = MeshKit.part("Arena/" .. name .. "/" .. layer, function(shape)
						shape.points, shape.faces = shapes[layer].points, shapes[layer].faces
					end, { crease = 24 })
					part.Anchored = true
					part.CastShadow = false
					part.Material = (layer == "stone" or layer == "coat") and Enum.Material.SmoothPlastic or Enum.Material.Neon
					made[layer] = part
				end
			end
			return made
		end)
		if not ok then
			warn("[Arena] " .. tostring(result))
		end
		benches[name] = ok and result or false
	end
	return benches[name] or nil
end

---------------------------------------------------------------- a set of placed copies
local Set = {}
Set.__index = Set

-- `stone` tints all the stone of the place.
function Quarry.set(name, stone)
	local folder = Instance.new("Folder")
	folder.Name = name .. "Art"
	return setmetatable({ folder = folder, stone = stone or WHITE, tints = {}, movers = {}, flashes = {}, parts = {}, frames = {}, mood = 0 }, Set)
end

local function paint(item, mood)
	if item[2] == "veil" then
		item[1].Transparency = 1 - mood
		return
	end
	local color = item[2]:Lerp(item[3], mood)
	item[1].Color = item[1]:IsA("ParticleEmitter") and ColorSequence.new(color) or color
end

function Set:dye(object, calm, boss)
	local item = { object, calm, boss or calm }
	table.insert(self.tints, item)
	paint(item, self.mood)
end

-- Returns the parts by layer, nil when they cannot be made.
function Set:add(name, cframe, o)
	o = o or {}
	while self.paused and not benches[name] do
		task.wait(0.1)
	end
	local layers = bench(name)
	if not layers then
		return nil
	end
	local parts = {}
	local mover = (o.bob or o.spin) and { frame = cframe, bob = o.bob or 0, spin = o.spin or 0, axis = o.axis or Vector3.zAxis, phase = #self.movers * 1.7, parts = {} }
	for layer, template in pairs(layers) do
		local part = template:Clone()
		if o.scale then
			MeshKit.scale(part, o.scale)
		end
		part.CastShadow = o.shadow == true and (layer == "stone" or layer == "coat")
		part:PivotTo(cframe)
		if layer == "stone" then
			part.Color = self.stone
		elseif layer == "coat" then
			part.Color = o.coat or WHITE
		elseif layer == "glow" then
			self:dye(part, o.glow or WHITE, o.boss)
		elseif layer == "paint" and (o.tint or o.boss) then
			self:dye(part, o.tint or WHITE, o.boss)
		elseif o.veil then
			self:dye(part, "veil")
		end
		if mover then
			table.insert(mover.parts, { part, part.PivotOffset:Inverse() })
		end
		part.Parent = self.folder
		parts[layer] = part
	end
	if mover then
		table.insert(self.movers, mover)
	end
	if o.flash then
		for _, part in pairs(parts) do
			part.Transparency = 1
			table.insert(self.flashes, { part = part, period = o.flash, phase = #self.flashes * 2.3, lit = false })
		end
	end
	return parts
end

local function holder(set, cframe, size)
	local part = Instance.new("Part")
	part.Size, part.CFrame, part.Transparency = size, cframe, 1
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.CastShadow = false
	part.Parent = set.folder
	return part
end

function Set:light(position, color, boss, range, brightness)
	local light = Instance.new("PointLight")
	light.Range, light.Brightness = range, brightness
	light.Parent = holder(self, CFrame.new(position), Vector3.one * 0.2)
	self:dye(light, color, boss)
end

-- Slow sparks rising from a flat box.
function Set:sparks(cframe, size, color, boss, rate)
	local emitter = Instance.new("ParticleEmitter")
	emitter.LightEmission = 1
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.4), NumberSequenceKeypoint.new(1, 0) })
	emitter.Transparency = NumberSequence.new(0, 0.6)
	emitter.Lifetime = NumberRange.new(4, 7)
	emitter.Speed = NumberRange.new(1.5, 4)
	emitter.SpreadAngle = Vector2.new(20, 20)
	emitter.Rate = rate
	emitter.Parent = holder(self, cframe, size)
	self:dye(emitter, color, boss)
end

function Set:tint(mood)
	if mood == self.mood then
		return
	end
	self.mood = mood
	for _, item in ipairs(self.tints) do
		paint(item, mood)
	end
end

function Set:move(time)
	local parts, frames = self.parts, self.frames
	table.clear(parts)
	table.clear(frames)
	for _, mover in ipairs(self.movers) do
		local rise = sin(time * 0.5 + mover.phase) * mover.bob
		local frame = mover.frame * CFrame.fromAxisAngle(mover.axis, time * mover.spin) + v3(0, rise, 0)
		for _, item in ipairs(mover.parts) do
			table.insert(parts, item[1])
			table.insert(frames, frame * item[2])
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	for _, flash in ipairs(self.flashes) do
		local lit = (time + flash.phase) % flash.period < 0.22
		if lit ~= flash.lit then
			flash.lit = lit
			flash.part.Transparency = lit and 0 or 1
		end
	end
end

return Quarry
