-- Crafting recipes: spend Gold + materials to build CraftOnly armour. Weapons are not
-- forged, they fall from bosses and events (LootData).

local function armour(result, gold, materials)
	return { Result = result, ResultType = "Armor", Gold = gold, Materials = materials }
end

return {
	armour("RunicArmor", 400, { IronShard = 14, MysticDust = 5 }),
	armour("ScaleArmor", 1000, { IronShard = 16, MysticDust = 8, DragonScale = 4 }),
	armour("VoidplateArmor", 1500, { IronShard = 10, DragonScale = 5, VoidCrystal = 2 }),
	armour("StarArmor", 5000, { MysticDust = 25, DragonScale = 14, VoidCrystal = 9 }),
}
