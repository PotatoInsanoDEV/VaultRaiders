--!optimize 2
-- Builds smooth custom meshes at runtime: hair locks, lofted bodies and clothes,
-- bevelled plates with trim, blades, energy crescents. Client only, because
-- runtime meshes do not replicate.
--
--   local shape = MeshKit.shape()
--   shape:loft({...}); shape:lock({...})
--   local part = MeshKit.part("cache-key", function(shape) ... end)
--
-- The pivot of every part is the origin the shape was drawn around, so
-- part:PivotTo(cframe) places it exactly where it was modelled.

local AssetService = game:GetService("AssetService")
local Freeze = require(script.Parent:WaitForChild("Freeze"))

local MeshKit = {}
local Shape = {}
Shape.__index = Shape

local v3, v2 = Vector3.new, Vector2.new
local TAU = math.pi * 2
local WHITE = Color3.new(1, 1, 1)

function MeshKit.shape()
	return setmetatable({ points = {}, faces = {} }, Shape)
end

---------------------------------------------------------------- raw geometry
function Shape:point(position)
	table.insert(self.points, position)
	return #self.points
end

-- `colors` is one Color3 or one per corner; `uvs` is nil or one per corner.
-- Corners go counter-clockwise seen from outside. `alpha` 1 = opaque.
function Shape:tri(a, b, c, colors, uvs, alpha)
	table.insert(self.faces, { a, b, c, colors = colors, uvs = uvs, alpha = alpha })
end

function Shape:quad(a, b, c, d, colors, uvs, alpha)
	local single = typeof(colors) == "Color3" or colors == nil
	self:tri(a, b, c, single and colors or { colors[1], colors[2], colors[3] }, uvs and { uvs[1], uvs[2], uvs[3] }, alpha)
	self:tri(a, c, d, single and colors or { colors[1], colors[3], colors[4] }, uvs and { uvs[1], uvs[3], uvs[4] }, alpha)
end

-- Runs `draw(shape)` in a transformed space: position, rotate or mirror a piece.
-- `scale` is an optional Vector3; a mirrored piece keeps its faces outward.
function Shape:at(cframe, draw, scale)
	local firstPoint, firstFace = #self.points + 1, #self.faces + 1
	draw(self)
	scale = scale or Vector3.one
	for i = firstPoint, #self.points do
		self.points[i] = cframe * (self.points[i] * scale)
	end
	if scale.X * scale.Y * scale.Z < 0 then
		for i = firstFace, #self.faces do
			local face = self.faces[i]
			face[2], face[3] = face[3], face[2]
			if type(face.colors) == "table" then
				face.colors = { face.colors[1], face.colors[3], face.colors[2] }
			end
			if face.uvs then
				face.uvs = { face.uvs[1], face.uvs[3], face.uvs[2] }
			end
		end
	end
end

---------------------------------------------------------------- lofts: bodies, clothes, boots, pauldrons
-- Skin stretched over horizontal rings, bottom to top.
-- ring = { y, w, d, x = 0, z = 0, r = 0.5, color } ; r: 0 = boxy, 1 = elliptical.
-- UV: u wraps around (0.5 = front, -Z), v runs from top (0) to bottom (1).
-- options = { segments = 20, bottom = true, top = true, wave = function(angle, v) -> outward studs }
function Shape:loft(rings, options)
	options = options or {}
	local count = options.segments or 20
	if rings[#rings].y < rings[1].y then
		local flipped = {}
		for i = #rings, 1, -1 do
			table.insert(flipped, rings[i])
		end
		rings = flipped
	end
	local low, high = rings[1].y, rings[#rings].y
	local rows = {}
	for index, ring in ipairs(rings) do
		local power = 0.28 + 0.72 * (ring.r or 0.5)
		local v = (high - ring.y) / math.max(high - low, 1e-4)
		local row = { v = v, color = ring.color or WHITE }
		for i = 0, count - 1 do
			local angle = i / count * TAU
			local s, c = math.sin(angle), math.cos(angle)
			local px = math.sign(s) * math.abs(s) ^ power
			local pz = math.sign(c) * math.abs(c) ^ power
			local grow = options.wave and options.wave(angle, v) or 0
			row[i + 1] = self:point(v3((ring.x or 0) + px * (ring.w / 2 + grow), ring.y, (ring.z or 0) + pz * (ring.d / 2 + grow)))
		end
		rows[index] = row
	end
	for index = 1, #rows - 1 do
		local a, b = rows[index], rows[index + 1]
		for i = 1, count do
			local j = i % count + 1
			local u0, u1 = (i - 1) / count, i / count
			self:quad(a[i], a[j], b[j], b[i], { a.color, a.color, b.color, b.color },
				{ v2(u0, a.v), v2(u1, a.v), v2(u1, b.v), v2(u0, b.v) })
		end
	end
	local function cap(row, ring, up)
		local center = self:point(v3(ring.x or 0, ring.y, ring.z or 0))
		local uv = v2(0.5, row.v)
		for i = 1, count do
			local j = i % count + 1
			self:tri(center, up and row[i] or row[j], up and row[j] or row[i], row.color, { uv, uv, uv })
		end
	end
	if options.bottom ~= false then
		cap(rows[1], rings[1], false)
	end
	if options.top ~= false then
		cap(rows[#rows], rings[#rings], true)
	end
end

---------------------------------------------------------------- sweeps: hair, horns, cables, flames
local function bezier(points, t)
	local list = table.clone(points)
	for size = #list - 1, 1, -1 do
		for i = 1, size do
			list[i] = list[i]:Lerp(list[i + 1], t)
		end
	end
	return list[1]
end

-- One tapered, curved strand along a bezier `path` (2 to 5 Vector3).
-- { path, width, thick, normal = outward side, root = Color3, tip = Color3,
--   shade = Color3 for the inner side, steps = 7, taper = 1 (higher = stays wide longer),
--   start = 0.6 (relative width at the root), round = false }
function Shape:lock(o)
	local steps, root = o.steps or 7, o.root
	local tip = o.tip or root
	local taper = o.taper or 1
	local start = o.start or 0.6
	local sides = o.round and 8 or 6
	local previous
	local outward = (o.normal or v3(0, 0, -1)).Unit
	for step = 0, steps - 1 do
		local t = step / steps
		local at = bezier(o.path, t)
		local tangent = (bezier(o.path, math.min(t + 0.02, 1)) - bezier(o.path, math.max(t - 0.02, 0))).Unit
		local side = tangent:Cross(outward)
		side = side.Magnitude > 1e-3 and side.Unit or tangent:Cross(Vector3.xAxis).Unit
		local normal = side:Cross(tangent).Unit
		local fat = math.min(1, start + t * (1 - start) * 3.2) * (1 - t ^ (1.6 * taper))
		local color = root:Lerp(tip, t)
		local dark = o.shade and o.shade:Lerp(tip, t * 0.6) or color:Lerp(Color3.new(), 0.35)
		local row = {}
		for i = 0, sides - 1 do
			local angle = i / sides * TAU
			local across, out = math.cos(angle), math.sin(angle)
			if not o.round and out > 0.1 then
				out *= 1.15 -- soft ridge along the visible side
			end
			row[i + 1] = self:point(at + side * across * o.width / 2 * fat + normal * out * (o.thick or o.width * 0.45) / 2 * fat)
		end
		row.light, row.dark = color, dark
		if previous then
			for i = 1, sides do
				local j = i % sides + 1
				local function tint(r, index)
					local up = math.sin((index - 1) / sides * TAU)
					return up >= -0.05 and r.light or r.dark
				end
				self:quad(previous[j], previous[i], row[i], row[j], { tint(previous, j), tint(previous, i), tint(row, i), tint(row, j) })
			end
		else
			local center = self:point(at)
			for i = 1, sides do
				self:tri(center, row[i], row[i % sides + 1], dark)
			end
		end
		previous = row
	end
	local point = self:point(bezier(o.path, 1))
	for i = 1, sides do
		self:tri(previous[i % sides + 1], previous[i], point, { previous.light, previous.light, tip })
	end
end

---------------------------------------------------------------- plates: armour, blades, emblems, cloth panels
local function area(polygon)
	local sum = 0
	for i, a in ipairs(polygon) do
		local b = polygon[i % #polygon + 1]
		sum += a.X * b.Y - b.X * a.Y
	end
	return sum / 2
end

local function inset(polygon, distance)
	local result = {}
	for i, at in ipairs(polygon) do
		local before = polygon[(i - 2) % #polygon + 1]
		local after = polygon[i % #polygon + 1]
		local e1, e2 = (at - before).Unit, (after - at).Unit
		local n1, n2 = v2(-e1.Y, e1.X), v2(-e2.Y, e2.X)
		local offset = (n1 + n2) / math.max(1 + n1:Dot(n2), 0.3)
		result[i] = at + offset * distance
	end
	return result
end

local function ears(polygon)
	local index, triangles = {}, {}
	for i = 1, #polygon do
		index[i] = i
	end
	local function cross(a, b, c)
		return (b.X - a.X) * (c.Y - a.Y) - (b.Y - a.Y) * (c.X - a.X)
	end
	local guard = 0
	while #index > 3 and guard < 4000 do
		guard += 1
		local clipped = false
		for i = 1, #index do
			local ia, ib, ic = index[(i - 2) % #index + 1], index[i], index[i % #index + 1]
			local a, b, c = polygon[ia], polygon[ib], polygon[ic]
			if cross(a, b, c) > 1e-9 then
				local free = true
				for _, other in ipairs(index) do
					if other ~= ia and other ~= ib and other ~= ic then
						local p = polygon[other]
						if cross(a, b, p) >= 0 and cross(b, c, p) >= 0 and cross(c, a, p) >= 0 then
							free = false
							break
						end
					end
				end
				if free then
					table.insert(triangles, { ia, ib, ic })
					table.remove(index, i)
					clipped = true
					break
				end
			end
		end
		if not clipped then -- nearly degenerate outline: drop a corner and go on
			table.remove(index, 1)
		end
	end
	if #index == 3 then
		table.insert(triangles, { index[1], index[2], index[3] })
	end
	return triangles
end

-- Flat outline (Vector2 list, XY plane) turned into a bevelled plate whose two
-- faces look along +Z and -Z.
-- { thick, bevel = 0.05, trim = 0 (width of the border), face, edge, border = Color3,
--   borderTo = another shape that receives the border band (a glowing one),
--   map = function(Vector3) -> Vector3 to bend it, oneSided = true to skip the -Z face }
function Shape:plate(outline, o)
	if area(outline) < 0 then
		local flipped = {}
		for i = #outline, 1, -1 do
			table.insert(flipped, outline[i])
		end
		outline = flipped
	end
	local half = o.thick / 2
	local bevel, trim = o.bevel or 0.05, o.trim or 0
	local face = o.face or WHITE
	local edge = o.edge or face
	local border = o.border or edge
	local map = o.map or function(p)
		return p
	end
	local rimHalf = half * 0.35
	for _, side in ipairs(o.oneSided and { 1 } or { 1, -1 }) do
		local function row(polygon, z)
			local ids = {}
			for i, p in ipairs(polygon) do
				ids[i] = self:point(map(v3(p.X, p.Y, z * side)))
			end
			return ids
		end
		local function band(outer, inner, color)
			for i = 1, #outer do
				local j = i % #outer + 1
				if side == 1 then
					self:quad(outer[i], outer[j], inner[j], inner[i], color)
				else
					self:quad(outer[j], outer[i], inner[i], inner[j], color)
				end
			end
		end
		local rim = row(outline, rimHalf)
		local top = inset(outline, bevel)
		local topRow = row(top, half)
		band(rim, topRow, edge)
		local last, lastRow = top, topRow
		if trim > 0 then
			last = inset(outline, bevel + trim)
			lastRow = row(last, half)
			if o.borderTo then
				local outer, inner = {}, {}
				for i = 1, #topRow do
					outer[i], inner[i] = o.borderTo:point(self.points[topRow[i]]), o.borderTo:point(self.points[lastRow[i]])
				end
				local own = self
				self = o.borderTo
				band(outer, inner, border)
				self = own
			else
				band(topRow, lastRow, border)
			end
			local sunk = inset(outline, bevel + trim + 0.02)
			local sunkRow = row(sunk, half * 0.72)
			band(lastRow, sunkRow, border:Lerp(Color3.new(), 0.4))
			last, lastRow = sunk, sunkRow
		end
		for _, t in ipairs(ears(last)) do
			if side == 1 then
				self:tri(lastRow[t[1]], lastRow[t[2]], lastRow[t[3]], face)
			else
				self:tri(lastRow[t[1]], lastRow[t[3]], lastRow[t[2]], face)
			end
		end
	end
	-- outer wall between the two rims
	local n = #outline
	local front, back = {}, {}
	for i, p in ipairs(outline) do
		front[i] = self:point(map(v3(p.X, p.Y, rimHalf)))
		back[i] = self:point(map(v3(p.X, p.Y, -rimHalf)))
	end
	for i = 1, n do
		local j = i % n + 1
		self:quad(back[i], back[j], front[j], front[i], edge)
	end
end

---------------------------------------------------------------- energy shapes (flat, drawn in XZ, Y up)
-- Crescent swept around the origin. Angles in degrees, 0 = forward (-Z), positive = right.
-- { radius, width, from, to, bands = { { 0, Color3, alpha }, { 0.3, Color3, alpha }, ... },
--   lift = 0 (cone height of the inner side), segments = 28, power = 0.6 }
-- Every band runs from its own fraction to the next one (0 = outer edge, 1 = inner edge).
function Shape:crescent(o)
	local segments = o.segments or 28
	local bands = o.bands
	local lines = {}
	for s = 0, segments do
		local t = s / segments
		local angle = math.rad(o.from + (o.to - o.from) * t)
		local width = o.width * math.max(math.sin(t * math.pi), 0) ^ (o.power or 0.6)
		local out = v3(math.sin(angle), 0, -math.cos(angle))
		local line = {}
		for b = 1, #bands + 1 do
			local f = bands[b] and bands[b][1] or 1
			line[b] = self:point(out * (o.radius - width * f) + v3(0, (o.lift or 0) * f * width / o.width, 0))
		end
		lines[s] = line
	end
	for s = 0, segments - 1 do
		for b, band in ipairs(bands) do
			self:quad(lines[s][b], lines[s][b + 1], lines[s + 1][b + 1], lines[s + 1][b], band[2], nil, band[3])
		end
	end
end

-- Full ring, same bands as a crescent.
function Shape:ring(o)
	local segments = o.segments or 48
	local bands = o.bands
	local lines = {}
	for s = 0, segments - 1 do
		local angle = s / segments * TAU
		local out = v3(math.sin(angle), 0, -math.cos(angle))
		local line = {}
		for b = 1, #bands + 1 do
			local f = bands[b] and bands[b][1] or 1
			line[b] = self:point(out * (o.radius - o.width * f) + v3(0, (o.lift or 0) * f, 0))
		end
		lines[s] = line
	end
	for s = 0, segments - 1 do
		local n = (s + 1) % segments
		for b, band in ipairs(bands) do
			self:quad(lines[s][b], lines[s][b + 1], lines[n][b + 1], lines[n][b], band[2], nil, band[3])
		end
	end
end

-- Jagged flat strip on the ground through `points` (Vector3), narrowing to its end.
function Shape:crack(points, width, color, alpha)
	local previous
	for i, at in ipairs(points) do
		local ahead = points[i + 1] or at + (at - points[i - 1])
		local direction = ahead - at
		local side = v3(-direction.Z, 0, direction.X)
		side = side.Magnitude > 1e-4 and side.Unit or Vector3.xAxis
		local w = width * (1 - (i - 1) / (#points - 1)) / 2 + 0.01
		local row = { self:point(at - side * w), self:point(at + side * w) }
		if previous then
			self:quad(previous[1], row[1], row[2], previous[2], color, nil, alpha)
		end
		previous = row
	end
end

---------------------------------------------------------------- outlines, as Vector2 lists
-- Pointed star or comic burst: `count` spikes between two radii.
function MeshKit.starOutline(count, outer, inner, jitter, random)
	local list = {}
	for i = 0, count * 2 - 1 do
		local angle = i / (count * 2) * TAU
		local radius = i % 2 == 0 and outer or inner
		if jitter and random then
			radius *= 1 + random:NextNumber(-jitter, jitter)
		end
		table.insert(list, v2(math.sin(angle), math.cos(angle)) * radius)
	end
	return list
end

-- Smooth closed curve through the given points.
function MeshKit.smooth(points, steps)
	local list, n = {}, #points
	steps = steps or 5
	for i = 1, n do
		local p0, p1 = points[(i - 2) % n + 1], points[i]
		local p2, p3 = points[i % n + 1], points[(i + 1) % n + 1]
		for s = 0, steps - 1 do
			local t = s / steps
			table.insert(list, (p1 * 2 + (p2 - p0) * t + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t * t + (p1 * 3 - p0 - p2 * 3 + p3) * t * t * t) / 2)
		end
	end
	return list
end

---------------------------------------------------------------- baking
local function build(shape, crease, center)
	local mesh = AssetService:CreateEditableMesh()
	if not mesh then
		return nil
	end
	local ids, touching = {}, {}
	for i, p in ipairs(shape.points) do
		ids[i] = mesh:AddVertex(p - center)
		touching[i] = {}
	end
	local normals = {}
	for i, face in ipairs(shape.faces) do
		local a, b, c = shape.points[face[1]], shape.points[face[2]], shape.points[face[3]]
		local normal = (b - a):Cross(c - a)
		if normal.Magnitude > 1e-9 then
			normals[i] = normal
			for corner = 1, 3 do
				table.insert(touching[face[corner]], i)
			end
		end
	end
	local limit = math.cos(math.rad(crease))
	local colorIds = {}
	local function colorId(color, alpha)
		local key = color:ToHex() .. math.floor(alpha * 100)
		if not colorIds[key] then
			colorIds[key] = mesh:AddColor(color, alpha)
		end
		return colorIds[key]
	end
	-- a mesh holds 60000 normals at most: directions that look the same are shared
	local normalIdOf = {}
	local function normalId(n)
		local key = (math.round(n.X * 500) + 500) * 1002001 + (math.round(n.Y * 500) + 500) * 1001 + math.round(n.Z * 500) + 500
		if not normalIdOf[key] then
			normalIdOf[key] = mesh:AddNormal(n)
		end
		return normalIdOf[key]
	end
	for i, face in ipairs(shape.faces) do
		local own = normals[i]
		if own then
			local id = mesh:AddTriangle(ids[face[1]], ids[face[2]], ids[face[3]])
			local unit = own.Unit
			local normalIds, uvIds, tints = {}, {}, {}
			for corner = 1, 3 do
				local sum = Vector3.zero
				for _, other in ipairs(touching[face[corner]]) do
					if normals[other].Unit:Dot(unit) >= limit then
						sum += normals[other]
					end
				end
				normalIds[corner] = normalId(sum.Magnitude > 1e-9 and sum.Unit or unit)
				if face.uvs then
					uvIds[corner] = mesh:AddUV(face.uvs[corner])
				end
				local color = face.colors or WHITE
				tints[corner] = colorId(typeof(color) == "Color3" and color or color[corner], face.alpha or 1)
			end
			mesh:SetFaceNormals(id, normalIds)
			mesh:SetFaceColors(id, tints)
			if face.uvs then
				mesh:SetFaceUVs(id, uvIds)
			end
		end
	end
	return mesh
end

local function bake(shape, crease)
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, p in ipairs(shape.points) do
		low, high = low:Min(p), high:Max(p)
	end
	local center = (low + high) / 2
	local content = Freeze.content(function()
		return build(shape, crease, center)
	end)
	local part = AssetService:CreateMeshPartAsync(content, {
		CollisionFidelity = Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Precise,
	})
	part.PivotOffset = CFrame.new(-center)
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.Material = Enum.Material.SmoothPlastic
	part.Color = WHITE
	return part
end

local cache = {} -- [key] = template part, or "baking"

-- A new part showing the mesh drawn by `draw(shape)`; the mesh itself is built
-- once per `key` and shared. May yield the first time.
-- options = { crease = 40 (degrees that still look smooth), twoSided = false }
function MeshKit.part(key, draw, options)
	while cache[key] == "baking" do
		task.wait()
	end
	if not cache[key] then
		cache[key] = "baking"
		local shape = MeshKit.shape()
		local ok, result = pcall(function()
			draw(shape)
			return bake(shape, options and options.crease or 40)
		end)
		if not ok then
			cache[key] = nil
			error("[MeshKit] " .. key .. ": " .. tostring(result), 2)
		end
		result.Name = key
		result.DoubleSided = options ~= nil and options.twoSided == true
		cache[key] = result
	end
	return cache[key]:Clone()
end

-- Resizes a part around its own pivot.
function MeshKit.scale(part, factor)
	part.Size *= factor
	part.PivotOffset = part.PivotOffset.Rotation + part.PivotOffset.Position * factor
	return part
end

return MeshKit
