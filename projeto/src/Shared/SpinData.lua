-- Prize wheel and gacha tables. Server rolls with these; client shows the same
-- numbers as odds. In-game gold only.

local ItemData = require(script.Parent.ItemData)

local SpinData = {}

SpinData.WheelCost = 100
SpinData.FreeSpinSeconds = 30 * 60
SpinData.SpinDuration = 5

-- Order = clockwise slice order on the wheel. Chance = weight / sum of weights.
SpinData.Wheel = {
	{ Label = "40 Ouro", Gold = 40, Weight = 28, Color = Color3.fromRGB(90, 100, 125) },
	{ Label = "2 Pó Místico", Material = "MysticDust", Amount = 2, Weight = 14, Color = Color3.fromRGB(60, 120, 210) },
	{ Label = "80 Ouro", Gold = 80, Weight = 18, Color = Color3.fromRGB(60, 150, 100) },
	{ Label = "1 Escama", Material = "DragonScale", Amount = 1, Weight = 5, Color = Color3.fromRGB(150, 65, 200) },
	{ Label = "3 Ferro", Material = "IronShard", Amount = 3, Weight = 22, Color = Color3.fromRGB(125, 120, 115) },
	{ Label = "200 Ouro", Gold = 200, Weight = 9, Color = Color3.fromRGB(215, 100, 50) },
	{ Label = "1 Cristal", Material = "VoidCrystal", Amount = 1, Weight = 3, Color = Color3.fromRGB(70, 30, 120) },
	{ Label = "600 Ouro", Gold = 600, Weight = 1, Color = Color3.fromRGB(230, 170, 30) },
}

SpinData.GachaCost = 300
SpinData.Rarities = {
	{ Id = "Common", Name = "Comum", Weight = 55, Refund = 90 },
	{ Id = "Rare", Name = "Raro", Weight = 30, Refund = 120 },
	{ Id = "Epic", Name = "Épico", Weight = 12, Refund = 180 },
	{ Id = "Legendary", Name = "Lendário", Weight = 3, Refund = 270 },
}

function SpinData.WheelChance(index)
	local total = 0
	for _, prize in ipairs(SpinData.Wheel) do
		total += prize.Weight
	end
	return SpinData.Wheel[index].Weight / total * 100
end

-- Skin ids of one rarity, sorted so server and client agree
function SpinData.GachaPool(rarity)
	local pool = {}
	for id, skin in pairs(ItemData.Skins) do
		if skin.Gacha and skin.Rarity == rarity then
			table.insert(pool, id)
		end
	end
	table.sort(pool)
	return pool
end

return SpinData
