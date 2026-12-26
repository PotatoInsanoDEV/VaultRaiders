-- Wave arena composition. Every 4th wave is a boss wave. The list repeats with
-- scaled stats (see WaveService), so keep its length a multiple of 4.

return {
	{ Grunt = 4 },
	{ Grunt = 5, Raider = 1 },
	{ Grunt = 4, Raider = 2, Shaman = 1 },
	{ Boss_Warlord = 1, Grunt = 3 }, -- wave 4: boss
	{ Grunt = 8, Raider = 3 },
	{ Grunt = 6, Raider = 4, Shaman = 2 },
	{ Grunt = 8, Raider = 5, Shaman = 3 },
	{ Boss_Warlord = 2, Grunt = 6 }, -- wave 8: boss
}
