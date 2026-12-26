-- Equipment & materials. Rarity gives a color + stat multiplier.
-- Materials are used by the crafting system (RecipeData.lua).

local Rarity = {
	Common = { Color = Color3.fromRGB(190, 190, 190), Multiplier = 1.0 },
	Rare = { Color = Color3.fromRGB(70, 140, 230), Multiplier = 1.35 },
	Epic = { Color = Color3.fromRGB(160, 70, 220), Multiplier = 1.8 },
	Legendary = { Color = Color3.fromRGB(240, 180, 40), Multiplier = 2.4 },
	Mythic = { Color = Color3.fromRGB(240, 60, 70), Multiplier = 3.2 },
}

local Items = {
	-- Materials dropped by enemies / chests, used for crafting
	Materials = {
		IronShard = { DisplayName = "Fragmento de Ferro", Rarity = "Common" },
		MysticDust = { DisplayName = "Pó Místico", Rarity = "Rare" },
		DragonScale = { DisplayName = "Escama de Dragão", Rarity = "Epic" },
		VoidCrystal = { DisplayName = "Cristal do Vazio", Rarity = "Legendary" },
	},

	-- Weapons: BaseDamage is added on top of class BaseDamage. LevelReq gates equipping.
	-- Look drives the Warrior blade. CraftOnly keeps items out of the shop: for weapons that is
	-- everything above Common, found only in fights (Drop, see LootData).
	Weapons = {
		RustySword = { DisplayName = "Espada Enferrujada", Rarity = "Common", BaseDamage = 4, LevelReq = 1, Price = 0,
			Look = { Length = 1.7, Width = 0.36, Blade = Color3.fromRGB(150, 154, 172), Guard = Color3.fromRGB(164, 92, 40) } },
		IronSword = { DisplayName = "Espada de Ferro", Rarity = "Common", BaseDamage = 7, LevelReq = 2, Price = 40, Drop = true,
			Look = { Length = 2.0, Width = 0.4, Blade = Color3.fromRGB(172, 178, 190), Guard = Color3.fromRGB(88, 90, 100) } },
		SoldierSword = { DisplayName = "Espada do Soldado", Rarity = "Common", BaseDamage = 9, LevelReq = 4, Price = 120, Drop = true,
			Look = { Length = 2.2, Width = 0.44, Blade = Color3.fromRGB(196, 202, 214), Guard = Color3.fromRGB(150, 108, 60) } },
		KnightBlade = { DisplayName = "Lâmina do Cavaleiro", Rarity = "Rare", BaseDamage = 12, LevelReq = 5, Price = 250, CraftOnly = true, Drop = true,
			Look = { Length = 2.4, Width = 0.48, Blade = Color3.fromRGB(214, 220, 232), Guard = Color3.fromRGB(212, 160, 52), Core = Color3.fromRGB(70, 140, 230) } },
		RedcliffSword = { DisplayName = "Espada de Redcliff", Rarity = "Rare", BaseDamage = 17, LevelReq = 8, Price = 300, CraftOnly = true, Drop = true,
			Look = { Length = 2.5, Width = 0.5, Blade = Color3.fromRGB(232, 200, 120), Guard = Color3.fromRGB(212, 160, 52), Core = Color3.fromRGB(190, 40, 40) } },
		FrostFang = { DisplayName = "Presa Glacial", Rarity = "Rare", BaseDamage = 21, LevelReq = 11, Price = 400, CraftOnly = true, Drop = true,
			Look = { Style = "ice", Length = 2.6, Width = 0.46, Blade = Color3.fromRGB(190, 235, 255), Guard = Color3.fromRGB(70, 130, 190), Core = Color3.fromRGB(80, 220, 255) } },
		FlameEdge = { DisplayName = "Fio Flamejante", Rarity = "Epic", BaseDamage = 28, LevelReq = 15, Price = 800, CraftOnly = true, Drop = true,
			Look = { Style = "flame", Length = 2.8, Width = 0.55, Blade = Color3.fromRGB(80, 40, 40), Guard = Color3.fromRGB(212, 120, 40), Core = Color3.fromRGB(255, 110, 30), Wings = true } },
		StormCleaver = { DisplayName = "Cutelo da Tempestade", Rarity = "Epic", BaseDamage = 34, LevelReq = 20, Price = 900, CraftOnly = true, Drop = true,
			Look = { Style = "storm", Length = 2.9, Width = 0.75, Blade = Color3.fromRGB(120, 130, 170), Guard = Color3.fromRGB(70, 60, 130), Core = Color3.fromRGB(150, 120, 255), Wings = true } },
		VoidReaper = { DisplayName = "Ceifador do Vazio", Rarity = "Legendary", BaseDamage = 42, LevelReq = 25, Price = 1700, CraftOnly = true, Drop = true,
			Look = { Style = "void", Length = 3.2, Width = 0.62, Blade = Color3.fromRGB(38, 26, 56), Guard = Color3.fromRGB(120, 60, 180), Core = Color3.fromRGB(200, 70, 255), Wings = true, Aura = true } },
		SolarBrand = { DisplayName = "Marca Solar", Rarity = "Legendary", BaseDamage = 55, LevelReq = 30, Price = 2000, CraftOnly = true, Drop = true,
			Look = { Style = "sun", Length = 3.3, Width = 0.66, Blade = Color3.fromRGB(255, 236, 170), Guard = Color3.fromRGB(240, 180, 40), Core = Color3.fromRGB(255, 220, 80), Wings = true, Aura = true } },
		DragonFury = { DisplayName = "Fúria do Dragão", Rarity = "Mythic", BaseDamage = 70, LevelReq = 38, Price = 3000, CraftOnly = true, Drop = true,
			Look = { Style = "dragon", Length = 3.6, Width = 0.8, Blade = Color3.fromRGB(60, 14, 18), Guard = Color3.fromRGB(180, 30, 30), Core = Color3.fromRGB(255, 50, 40), Wings = true, Aura = true } },
		CelestialEdge = { DisplayName = "Gume Celestial", Rarity = "Mythic", BaseDamage = 90, LevelReq = 45, Price = 4000, CraftOnly = true, Drop = true,
			Look = { Style = "star", Length = 3.8, Width = 0.72, Blade = Color3.fromRGB(240, 248, 255), Guard = Color3.fromRGB(240, 200, 90), Core = Color3.fromRGB(120, 255, 230), Wings = true, Aura = true } },
	},

	-- Armor: HealthBonus adds flat max health
	Armor = {
		ClothArmor = { DisplayName = "Armadura de Pano", Rarity = "Common", HealthBonus = 10, Price = 0 },
		ChainmailArmor = { DisplayName = "Cota de Malha", Rarity = "Rare", HealthBonus = 35, Price = 250 },
		DragonplateArmor = { DisplayName = "Placa Dracônica", Rarity = "Epic", HealthBonus = 70, Price = 900 },
		RunicArmor = { DisplayName = "Couraça Rúnica", Rarity = "Rare", HealthBonus = 50, Price = 0, CraftOnly = true },
		ScaleArmor = { DisplayName = "Manto de Escamas", Rarity = "Epic", HealthBonus = 95, Price = 0, CraftOnly = true },
		VoidplateArmor = { DisplayName = "Placa do Vazio", Rarity = "Legendary", HealthBonus = 120, Price = 0, CraftOnly = true },
		StarArmor = { DisplayName = "Armadura das Constelações", Rarity = "Mythic", HealthBonus = 170, Price = 0, CraftOnly = true },
	},
}

-- Cosmetic only: body glow colors and aura particles
Items.Skins = {
	EmberSoul = { DisplayName = "Alma de Brasa", Rarity = "Rare", Price = 300,
		Primary = Color3.fromRGB(255, 120, 30), Secondary = Color3.fromRGB(255, 220, 80) },
	FrostWarden = { DisplayName = "Sentinela Gélida", Rarity = "Epic", Price = 800,
		Primary = Color3.fromRGB(80, 200, 255), Secondary = Color3.fromRGB(230, 250, 255) },
	AstralNova = { DisplayName = "Nova Astral", Rarity = "Legendary", Price = 2000,
		Primary = Color3.fromRGB(190, 70, 255), Secondary = Color3.fromRGB(70, 255, 220) },
}

-- Gacha-only skins (CraftOnly keeps them out of the shop until owned; Price 0 = no resale)
Items.Skins.CopperSpark = { DisplayName = "Faísca de Cobre", Rarity = "Common", Price = 0, CraftOnly = true, Gacha = true,
	Primary = Color3.fromRGB(200, 120, 70), Secondary = Color3.fromRGB(255, 200, 150) }
Items.Skins.MossDrifter = { DisplayName = "Musgo Errante", Rarity = "Common", Price = 0, CraftOnly = true, Gacha = true,
	Primary = Color3.fromRGB(90, 170, 80), Secondary = Color3.fromRGB(200, 240, 160) }
Items.Skins.SlateMist = { DisplayName = "Névoa de Ardósia", Rarity = "Common", Price = 0, CraftOnly = true, Gacha = true,
	Primary = Color3.fromRGB(130, 145, 170), Secondary = Color3.fromRGB(220, 230, 245) }
Items.Skins.TideCaller = { DisplayName = "Chamado da Maré", Rarity = "Rare", Price = 0, CraftOnly = true, Gacha = true,
	Primary = Color3.fromRGB(30, 140, 220), Secondary = Color3.fromRGB(100, 255, 230) }
Items.Skins.RoseThorn = { DisplayName = "Espinho Rosado", Rarity = "Rare", Price = 0, CraftOnly = true, Gacha = true,
	Primary = Color3.fromRGB(240, 70, 130), Secondary = Color3.fromRGB(255, 190, 210) }
Items.Skins.StormPulse = { DisplayName = "Pulso da Tempestade", Rarity = "Epic", Price = 0, CraftOnly = true, Gacha = true,
	Primary = Color3.fromRGB(110, 90, 255), Secondary = Color3.fromRGB(255, 250, 120) }
Items.Skins.BloodEclipse = { DisplayName = "Eclipse Escarlate", Rarity = "Epic", Price = 0, CraftOnly = true, Gacha = true,
	Primary = Color3.fromRGB(200, 20, 40), Secondary = Color3.fromRGB(40, 0, 20) }
Items.Skins.Sunforged = { DisplayName = "Forjado no Sol", Rarity = "Legendary", Price = 0, CraftOnly = true, Gacha = true,
	Primary = Color3.fromRGB(255, 210, 60), Secondary = Color3.fromRGB(255, 255, 230) }

-- Mythic showcase skins, bought in the shop.
Items.Skins.StarEater = { DisplayName = "Devorador de Estrelas", Rarity = "Mythic", Price = 5000,
	Primary = Color3.fromRGB(150, 60, 255), Secondary = Color3.fromRGB(255, 200, 80) }
Items.Skins.ThunderKing = { DisplayName = "Rei do Trovão", Rarity = "Mythic", Price = 5000,
	Primary = Color3.fromRGB(60, 210, 255), Secondary = Color3.fromRGB(255, 255, 200) }

-- Which kind of effects each skin shows (Client/SkinAura).
for id, theme in pairs({
	EmberSoul = "fire", FrostWarden = "ice", AstralNova = "cosmic", CopperSpark = "fire",
	MossDrifter = "nature", SlateMist = "mist", TideCaller = "ice", RoseThorn = "nature",
	StormPulse = "storm", BloodEclipse = "void", Sunforged = "fire", StarEater = "cosmic", ThunderKing = "storm",
}) do
	Items.Skins[id].Theme = theme
end

local CLASS_NAMES = {
	RustySword = { Mage = "Cajado Rachado", Archer = "Arco Gasto", Tank = "Maça Enferrujada" },
	IronSword = { Mage = "Cajado de Aprendiz", Archer = "Arco de Freixo", Tank = "Maça de Ferro" },
	SoldierSword = { Mage = "Cajado do Acólito", Archer = "Arco do Batedor", Tank = "Maça da Guarda" },
	KnightBlade = { Mage = "Cetro de Safira", Archer = "Arco do Patrulheiro", Tank = "Mangual do Cavaleiro" },
	RedcliffSword = { Mage = "Cetro de Redcliff", Archer = "Arco de Redcliff", Tank = "Martelo de Redcliff" },
	FrostFang = { Mage = "Cajado Glacial", Archer = "Arco Glacial", Tank = "Maça Glacial" },
	FlameEdge = { Mage = "Cajado Ígneo", Archer = "Arco Flamejante", Tank = "Martelo Flamejante" },
	StormCleaver = { Mage = "Cajado da Tormenta", Archer = "Arco da Tormenta", Tank = "Martelo do Trovão" },
	VoidReaper = { Mage = "Cajado do Vazio", Archer = "Arco do Vazio", Tank = "Quebra-Mundos do Vazio" },
	SolarBrand = { Mage = "Cetro Solar", Archer = "Arco Solar", Tank = "Martelo Solar" },
	DragonFury = { Mage = "Cajado do Dragão", Archer = "Arco do Dragão", Tank = "Maça do Dragão" },
	CelestialEdge = { Mage = "Cajado Celestial", Archer = "Arco Celestial", Tank = "Égide Celestial" },
}

-- The same power tier is a sword, staff, bow or mace depending on who holds it.
local function nameFor(id, class)
	local names = CLASS_NAMES[id]
	local item = Items.Weapons[id] or Items.Armor[id] or Items.Skins[id]
	return names and names[class] or item and item.DisplayName or id
end

return {
	NameFor = nameFor,
	Skins = Items.Skins,
	Rarity = Rarity,
	Materials = Items.Materials,
	Weapons = Items.Weapons,
	Armor = Items.Armor,
}
