-- Every texture and skill icon of the interface on one sheet.
local Kit = module("HudKit")
local PaintKit = require(game:GetService("ReplicatedStorage").Modules.PaintKit)
local sheet = PaintKit.canvas(1024, 1024, Color3.fromRGB(96, 104, 140))

local spots = {
	{ "panel", 0, 0 }, { "brush", 330, 0 }, { "strip", 330, 100 }, { "button", 530, 100 }, { "trough", 700, 100 }, { "filling", 700, 140 },
	{ "slot", 330, 170 }, { "orb", 500, 170 }, { "window", 860, 10 }, { "glint", 820, 100 }, { "fire", 0, 325 }, { "burst", 700, 175 },
	{ "card", 0, 584 }, { "aura", 260, 400 }, { "footer", 260, 640 }, { "slotMask", 930, 180 }, { "orbMask", 925, 270 },
}
for i, class in ipairs({ "Warrior", "Mage", "Archer", "Tank" }) do
	for j, kind in ipairs({ "Ability", "Ultimate", "Awakening" }) do
		table.insert(spots, { "icon/" .. class .. "/" .. kind, 290 + i * 120, 290 + j * 120 })
	end
end
for i, name in ipairs({ "Hud/Coin", "Crystal/Gem", "Item/Weapons", "Item/Armor", "Item/Skins" }) do
	table.insert(spots, { "icon/" .. name, 290 + i * 120, 780 })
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
			local color = Color3.fromRGB(buffer.readu8(pixels, at), buffer.readu8(pixels, at + 1), buffer.readu8(pixels, at + 2))
			sheet:blend(spot[2] + x, spot[3] + y, color, buffer.readu8(pixels, at + 3) / 255)
		end
	end
end
return { image = sheet:image() }
