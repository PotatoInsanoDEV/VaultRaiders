--!optimize 2
-- Paints textures at runtime: anime faces, fabric patterns, brush strokes.
-- Everything is anti-aliased and drawn into a pixel buffer, then handed to an
-- EditableImage. Client only.
--
--   local canvas = PaintKit.canvas(256, 256, Color3.new(1, 1, 1))
--   canvas:ellipse(128, 128, 40, 60, color)
--   part.TextureContent = canvas:content()

local AssetService = game:GetService("AssetService")
local Freeze = require(script.Parent:WaitForChild("Freeze"))

local PaintKit = {}
local Canvas = {}
Canvas.__index = Canvas

local v2 = Vector2.new

-- `color` nil starts fully transparent.
function PaintKit.canvas(width, height, color)
	local pixels = buffer.create(width * height * 4)
	if color then
		local packed = math.round(color.R * 255) + math.round(color.G * 255) * 256 + math.round(color.B * 255) * 65536 + 255 * 16777216
		for i = 0, width * height - 1 do
			buffer.writeu32(pixels, i * 4, packed)
		end
	end
	return setmetatable({ width = width, height = height, pixels = pixels }, Canvas)
end

function Canvas:blend(x, y, color, alpha)
	if x < 0 or y < 0 or x >= self.width or y >= self.height or alpha <= 0 then
		return
	end
	local at = (y * self.width + x) * 4
	local pixels = self.pixels
	local below = buffer.readu8(pixels, at + 3) / 255
	local total = alpha + below * (1 - alpha)
	local function mix(offset, value)
		local old = buffer.readu8(pixels, at + offset) / 255
		buffer.writeu8(pixels, at + offset, math.clamp(math.round((value * alpha + old * below * (1 - alpha)) / total * 255), 0, 255))
	end
	mix(0, color.R)
	mix(1, color.G)
	mix(2, color.B)
	buffer.writeu8(pixels, at + 3, math.round(total * 255))
end

-- Fills where `distance(x, y)` (pixels, negative inside) says so.
-- `paint` is a Color3 or function(x, y) -> Color3, alpha. `soft` blurs the edge.
function Canvas:fill(x0, y0, x1, y1, distance, paint, alpha, soft)
	alpha, soft = alpha or 1, soft or 1
	local plain = typeof(paint) == "Color3" and paint
	for y = math.max(0, math.floor(y0)), math.min(self.height - 1, math.ceil(y1)) do
		for x = math.max(0, math.floor(x0)), math.min(self.width - 1, math.ceil(x1)) do
			local cover = math.clamp(0.5 - distance(x + 0.5, y + 0.5) / soft, 0, 1)
			if cover > 0 then
				if plain then
					self:blend(x, y, plain, cover * alpha)
				else
					local color, own = paint(x, y)
					if color then
						self:blend(x, y, color, cover * alpha * (own or 1))
					end
				end
			end
		end
	end
end

function Canvas:ellipse(cx, cy, rx, ry, paint, alpha, degrees, soft)
	local c, s = math.cos(math.rad(degrees or 0)), math.sin(math.rad(degrees or 0))
	local reach = math.max(rx, ry) + 2 + (soft or 0)
	self:fill(cx - reach, cy - reach, cx + reach, cy + reach, function(x, y)
		local dx, dy = x - cx, y - cy
		local px, py = (dx * c + dy * s) / rx, (dy * c - dx * s) / ry
		return (math.sqrt(px * px + py * py) - 1) * math.min(rx, ry)
	end, paint, alpha, soft)
end

-- Closed outline through Vector2 points.
function Canvas:polygon(points, paint, alpha, soft)
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	for _, p in ipairs(points) do
		x0, y0, x1, y1 = math.min(x0, p.X), math.min(y0, p.Y), math.max(x1, p.X), math.max(y1, p.Y)
	end
	local n = #points
	local pad = 1 + (soft or 1)
	self:fill(x0 - pad, y0 - pad, x1 + pad, y1 + pad, function(x, y)
		local best, sign = math.huge, 1
		local j = n
		for i = 1, n do
			local a, b = points[i], points[j]
			local ex, ey, wx, wy = b.X - a.X, b.Y - a.Y, x - a.X, y - a.Y
			local h = math.clamp((wx * ex + wy * ey) / math.max(ex * ex + ey * ey, 1e-9), 0, 1)
			local dx, dy = wx - ex * h, wy - ey * h
			best = math.min(best, dx * dx + dy * dy)
			local up, down, left = y >= a.Y, y < b.Y, ex * wy > ey * wx
			if (up and down and left) or (not up and not down and not left) then
				sign = -sign
			end
			j = i
		end
		return sign * math.sqrt(best)
	end, paint, alpha, soft)
end

-- Tapered stroke through Vector2 points. `width` is a number or function(t) -> pixels.
function Canvas:stroke(points, width, paint, alpha, soft)
	local wide = type(width) == "number" and function()
		return width
	end or width
	local x0, y0, x1, y1, most = math.huge, math.huge, -math.huge, -math.huge, 0
	for i, p in ipairs(points) do
		x0, y0, x1, y1 = math.min(x0, p.X), math.min(y0, p.Y), math.max(x1, p.X), math.max(y1, p.Y)
		most = math.max(most, wide((i - 1) / (#points - 1)))
	end
	local pad = most + 1 + (soft or 1)
	self:fill(x0 - pad, y0 - pad, x1 + pad, y1 + pad, function(x, y)
		local best = math.huge
		for i = 1, #points - 1 do
			local a, b = points[i], points[i + 1]
			local ex, ey, wx, wy = b.X - a.X, b.Y - a.Y, x - a.X, y - a.Y
			local h = math.clamp((wx * ex + wy * ey) / math.max(ex * ex + ey * ey, 1e-9), 0, 1)
			local dx, dy = wx - ex * h, wy - ey * h
			best = math.min(best, math.sqrt(dx * dx + dy * dy) - wide((i - 1 + h) / (#points - 1)) / 2)
		end
		return best
	end, paint, alpha, soft)
end

-- Open or closed smooth curve through a few points.
function PaintKit.curve(points, steps)
	local list, n = {}, #points
	steps = steps or 8
	for i = 1, n - 1 do
		local p1, p2 = points[i], points[i + 1]
		local p0, p3 = points[i - 1] or p1, points[i + 2] or p2
		for s = 0, steps - 1 do
			local t = s / steps
			table.insert(list, (p1 * 2 + (p2 - p0) * t + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t * t + (p1 * 3 - p0 - p2 * 3 + p3) * t * t * t) / 2)
		end
	end
	table.insert(list, points[n])
	return list
end

function Canvas:image()
	if not self.output then
		local image = AssetService:CreateEditableImage({ Size = v2(self.width, self.height) })
		if not image then
			error("sem memória para imagens")
		end
		image:WritePixelsBuffer(Vector2.zero, image.Size, self.pixels)
		self.output = image
	end
	return self.output
end

-- Finished picture for TextureContent / ImageContent. Yields.
function Canvas:content()
	return Freeze.content(function()
		return self:image()
	end)
end

local cache = {}

-- Texture painted once per `key` and shared afterwards. Yields the first time.
function PaintKit.texture(key, width, height, color, draw)
	while cache[key] == "painting" do
		task.wait()
	end
	if not cache[key] then
		cache[key] = "painting"
		local canvas = PaintKit.canvas(width, height, color)
		local ok, result = pcall(function()
			draw(canvas)
			return canvas:content()
		end)
		if not ok then
			cache[key] = nil
			error("[PaintKit] " .. key .. ": " .. tostring(result), 2)
		end
		cache[key] = result
	end
	return cache[key]
end

return PaintKit
