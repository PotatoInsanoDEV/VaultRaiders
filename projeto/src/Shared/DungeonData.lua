-- Every dungeon portal in the city. To add one: append an entry here and pick a
-- Type ("Wave" or "Rooms") plus a Builder module name from Server/World.
-- Origin is where the dungeon is built (keep them ~2000 studs apart, floor y = 0).

return {
	{
		Id = "Vault",
		Type = "Wave",
		Builder = "ArenaBuilder",
		Name = "Cofre de Cristal",
		Subtitle = "Ondas sem fim, chefe a cada 4",
		Color = Color3.fromRGB(70, 222, 214),
		Origin = Vector3.new(2000, 0, 0),
		PortalPosition = Vector3.new(-20, 0, -68),
	},
	{
		Id = "Catacombs",
		Type = "Rooms",
		Builder = "CatacombBuilder",
		Name = "Catacumbas Estelares",
		Subtitle = "Avance pelas salas até o chefe",
		Color = Color3.fromRGB(170, 120, 255),
		Origin = Vector3.new(-2000, 0, 0),
		PortalPosition = Vector3.new(20, 0, -68),
		Sections = {
			{ Grunt = 4 },
			{ Grunt = 4, Raider = 2 },
			{ Grunt = 3, Raider = 3, Shaman = 2 },
			{ Boss_Warlord = 1, Shaman = 1 }, -- last section is the boss room
		},
		BossName = "Guardião Estelar",
		BossHealthScale = 1,
		Loot = "Catacombs", -- table of LootData
		Reward = { Gold = 350, Gems = 5, Materials = { MysticDust = 3, DragonScale = 1 } },
	},
}
