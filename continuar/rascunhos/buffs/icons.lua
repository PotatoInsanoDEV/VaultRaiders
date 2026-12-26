
local PaintKit = require(game:GetService("ReplicatedStorage").Modules.PaintKit)
local Kit = module("HudKit")
module("BuffIcons")
local Order = module("Arsenal").Order
local sheet = PaintKit.canvas(1000, 875, Color3.fromRGB(38, 28, 34))
local spots = {}
for row, class in ipairs({ "Warrior", "Mage", "Archer", "Tank" }) do
	for column, id in ipairs(Order) do
		table.insert(spots, { "skill/" .. class .. "/" .. id .. "2", (((row - 1) * 12 + column - 1) % 8) * 124 + 3, ((row - 1) * 12 + column - 1) // 8 * 124 + 3 })
	end
end
for i, kind in ipairs(module("BuffLook").Kinds) do
	table.insert(spots, { "buff/" .. kind, (i - 1) * 124 + 3, 6 * 124 + 3 })
end
for _, spot in ipairs(spots) do
	local image = Kit.picture(nil, spot[1])
	while not image.ImageContent do
		task.wait()
	end
	local source = image.ImageContent.Object
	local size = source.Size
	local pixels = source:ReadPixelsBuffer(Vector2.zero, size)
	for y = 0, size.Y - 1 do
		for x = 0, size.X - 1 do
			local at = (y * size.X + x) * 4
			sheet:blend(spot[2] + x, spot[3] + y, Color3.fromRGB(buffer.readu8(pixels, at), buffer.readu8(pixels, at + 1), buffer.readu8(pixels, at + 2)), buffer.readu8(pixels, at + 3) / 255)
		end
	end
end
return { image = sheet:image() }
