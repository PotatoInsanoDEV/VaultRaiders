-- The damage numbers of Vfx.client, copied from their labels onto one picture:
-- AMOUNT=7,24,62,148,1290 (the preview does not draw ScreenGuis).
local PaintKit = module("PaintKit")
client("Vfx")
task.wait(4)
local amounts = string.split(AMOUNT or "7,24,62,148,1290,35690", ",")
for i, amount in ipairs(amounts) do
	fire("PlayDamageEffect", Vector3.new(i * 100, 3, 0), tonumber(amount))
end
task.wait(0.35)
local canvas = PaintKit.canvas(900, 460, Color3.fromRGB(110, 104, 136))
local function blit(label, sheet, scale, cx, cy)
	local source = label.ImageContent.Object
	local size, from = label.ImageRectSize, label.ImageRectOffset
	if label.Name == "Burst" then
		size, from = source.Size, Vector2.zero
	end
	local pixels = source:ReadPixelsBuffer(Vector2.zero, source.Size)
	local outer, inner = math.rad(sheet.Rotation), math.rad(label.Rotation or 0)
	local w, h = label.Size.X.Offset, label.Size.Y.Offset
	for y = math.max(0, math.floor(cy - 110)), math.min(459, math.ceil(cy + 110)) do
		for x = math.max(0, math.floor(cx - 150)), math.min(899, math.ceil(cx + 150)) do
			local dx, dy = (x - cx) / scale, (y - cy) / scale
			local px, py = dx * math.cos(outer) + dy * math.sin(outer) - label.Position.X.Offset, dy * math.cos(outer) - dx * math.sin(outer) - label.Position.Y.Offset
			local u = (px * math.cos(inner) + py * math.sin(inner)) / w + 0.5
			local v = (py * math.cos(inner) - px * math.sin(inner)) / h + 0.5
			if u >= 0 and v >= 0 and u < 1 and v < 1 then
				local at = ((from.Y + math.floor(v * size.Y)) * source.Size.X + from.X + math.floor(u * size.X)) * 4
				canvas:blend(x, y, Color3.fromRGB(buffer.readu8(pixels, at), buffer.readu8(pixels, at + 1), buffer.readu8(pixels, at + 2)), buffer.readu8(pixels, at + 3) / 255)
			end
		end
	end
end
local count = 0
for _, board in ipairs(workspace:GetDescendants()) do
	if board:IsA("BillboardGui") then
		local cx, cy = 150 + count % 3 * 300, 115 + math.floor(count / 3) * 230
		count += 1
		local sheet = board:FindFirstChildOfClass("Frame")
		local scale = sheet:FindFirstChildOfClass("UIScale").Scale
		local labels = {}
		for _, label in ipairs(sheet:GetChildren()) do
			if label:IsA("ImageLabel") and label.Visible then
				table.insert(labels, label)
			end
		end
		table.sort(labels, function(a, b)
			return a.ZIndex < b.ZIndex
		end)
		for _, label in ipairs(labels) do
			blit(label, sheet, scale, cx, cy)
		end
	end
end
return { image = canvas:image() }
