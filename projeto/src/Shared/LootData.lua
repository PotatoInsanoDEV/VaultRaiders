-- Where weapons come from. The server rolls from these tables (Services/EnemySpawner) and
-- the clients show them (Client/EventHud), so the chances written on the screen are the
-- real ones. The shop sells only Common weapons; the good ones are here.
--
-- Weapons = { [weapon id] = share }: the chance of exactly that weapon, at most one weapon
-- for each victory. A victory is one common monster, or all the bosses of one wave
-- together. The luck of the passive tree (DropLuck, SecondChance) is applied by Odds.
-- A weapon already owned turns into the materials of Repeated.

local ItemData = require(script.Parent.ItemData)

local LootData = {}

local rgb = Color3.fromRGB

LootData.Sources = {
	Monsters = { Name = "Monstros comuns", Short = "MONSTROS", Weapons = {
		IronSword = 0.004, SoldierSword = 0.003, KnightBlade = 0.0008, RedcliffSword = 0.0005, FrostFang = 0.0003,
	} },
	-- bosses of the Vault, from this wave on
	Vault4 = { Name = "Chefe da onda 4", Short = "ONDA 4", Boss = true, Wave = 4, Weapons = {
		KnightBlade = 0.08, RedcliffSword = 0.05, FrostFang = 0.03, FlameEdge = 0.007, StormCleaver = 0.003,
	} },
	Vault8 = { Name = "Chefes das ondas 8 e 12", Short = "ONDAS 8 E 12", Boss = true, Wave = 8, Weapons = {
		KnightBlade = 0.06, RedcliffSword = 0.06, FrostFang = 0.05, FlameEdge = 0.012, StormCleaver = 0.008, VoidReaper = 0.0005, SolarBrand = 0.0003,
	} },
	Vault16 = { Name = "Chefes das ondas 16 e 20", Short = "ONDAS 16 E 20", Boss = true, Wave = 16, Weapons = {
		RedcliffSword = 0.06, FrostFang = 0.06, FlameEdge = 0.018, StormCleaver = 0.014, VoidReaper = 0.002, SolarBrand = 0.0015,
	} },
	Vault24 = { Name = "Chefes da onda 24 em diante", Short = "ONDA 24+", Boss = true, Wave = 24, Weapons = {
		FrostFang = 0.06, FlameEdge = 0.025, StormCleaver = 0.022, VoidReaper = 0.004, SolarBrand = 0.003, DragonFury = 0.0004, CelestialEdge = 0.0003,
	} },
	Catacombs = { Name = "Guardião Estelar", Short = "CHEFE", Boss = true, Weapons = {
		KnightBlade = 0.05, RedcliffSword = 0.06, FrostFang = 0.06, FlameEdge = 0.014, StormCleaver = 0.01, VoidReaper = 0.001, SolarBrand = 0.0008,
	} },
}

-- What each dungeon holds, for the panels. The event bosses take the place of all of them.
LootData.Dungeons = {
	Vault = { "Vault4", "Vault8", "Vault16", "Vault24", "Monsters" },
	Catacombs = { "Catacombs", "Monsters" },
}

---------------------------------------------------------------- events
-- One event at a time, in this order, on the clock of the server.
LootData.EventOrder = { "Blood", "Gold", "Astral" }
LootData.EventFirst = 4 * 60 -- seconds after the server starts
LootData.EventEvery = 20 * 60 -- from one start to the next
LootData.EventLength = 8 * 60
LootData.EventWarning = 2 * 60 -- told this long before
-- The chances of an event are those of a player's first victory in it; afterwards, until
-- the next event, this share of them. So that everybody comes, and nobody has to hurry.
LootData.EventRepeat = 0.2

-- Boss: name of every boss while it lasts. Health and Damage multiply the boss; Speed,
-- Gold, XP and Materials every monster. The colours paint aura, banner and panel.
LootData.Events = {
	Blood = {
		Name = "Lua de Sangue", Boss = "Tirano Escarlate", Rule = "Monstros mais rápidos, materiais em dobro",
		Color = rgb(255, 38, 58), Light = rgb(255, 176, 120), Deep = rgb(92, 6, 30),
		Health = 1.35, Damage = 1.15, Speed = 1.2, Materials = 2,
		Weapons = { FlameEdge = 0.11, StormCleaver = 0.07, VoidReaper = 0.03, SolarBrand = 0.01, DragonFury = 0.007 },
	},
	Gold = {
		Name = "Febre do Ouro", Boss = "Colosso Dourado", Rule = "Tudo rende o dobro de ouro",
		Color = rgb(255, 176, 26), Light = rgb(255, 244, 170), Deep = rgb(116, 48, 6),
		Health = 1.35, Damage = 1.15, Gold = 2,
		Weapons = { FlameEdge = 0.09, StormCleaver = 0.09, SolarBrand = 0.035, DragonFury = 0.004, CelestialEdge = 0.002 },
	},
	Astral = {
		Name = "Noite Astral", Boss = "Arauto das Estrelas", Rule = "Experiência 50% maior",
		Color = rgb(126, 84, 255), Light = rgb(128, 255, 236), Deep = rgb(28, 14, 92),
		Health = 1.35, Damage = 1.15, XP = 1.5,
		Weapons = { FlameEdge = 0.07, StormCleaver = 0.11, VoidReaper = 0.015, SolarBrand = 0.02, CelestialEdge = 0.006 },
	},
}
for id, event in pairs(LootData.Events) do
	event.Id = id
	LootData.Sources[id] = { Name = event.Boss, Short = event.Name, Boss = true, Event = id, Weapons = event.Weapons }
end

-- Id of the event number 1, 2, 3, ... since the server started.
function LootData.EventAt(number)
	return LootData.EventOrder[(number - 1) % #LootData.EventOrder + 1]
end

-- True while the full chances of an event still wait for this player: bonusAt = server time
-- of his last first victory. The same event cannot give them twice, the next one always can.
function LootData.IsFirst(bonusAt, now)
	return type(bonusAt) ~= "number" or now - bonusAt > LootData.EventLength + 60 or bonusAt > now + 60
end

---------------------------------------------------------------- certain weapon
-- After this many victories over bosses in a row without a new weapon, the next boss that
-- has one leaves it for sure (data.LootPity counts them).
LootData.Pity = 60

-- Materials instead of a weapon already owned.
LootData.Repeated = {
	Common = { IronShard = 4 },
	Rare = { IronShard = 6, MysticDust = 4 },
	Epic = { MysticDust = 8, DragonScale = 3 },
	Legendary = { DragonScale = 6, VoidCrystal = 3 },
	Mythic = { DragonScale = 10, VoidCrystal = 8 },
}

---------------------------------------------------------------- reading
function LootData.VaultSource(wave)
	local best, from = "Vault4", 0
	for id, source in pairs(LootData.Sources) do
		if source.Wave and source.Wave <= wave and source.Wave > from then
			best, from = id, source.Wave
		end
	end
	return best
end

-- { { Id, Chance }, ... } from the rarest down, with the luck of PassiveTree.Stats (nil =
-- none). `again` = the event was already won once. All together never pass 1: then the
-- most common weapons give way.
function LootData.Odds(sourceId, stats, again)
	local source = LootData.Sources[sourceId]
	local luck = (stats and stats.DropLuck or 1) * (again and source.Event and LootData.EventRepeat or 1)
	local list = {}
	for id, share in pairs(source.Weapons) do
		table.insert(list, { Id = id, Chance = math.min(1, share * luck) })
	end
	table.sort(list, function(a, b)
		return ItemData.Weapons[a.Id].BaseDamage > ItemData.Weapons[b.Id].BaseDamage
	end)
	if stats and stats.SecondChance then
		list[1].Chance = 1 - (1 - list[1].Chance) ^ 2
	end
	local left = 1
	for _, entry in ipairs(list) do
		entry.Chance = math.min(entry.Chance, left)
		left -= entry.Chance
	end
	return list
end

-- The weapon for a roll from 0 to 1, or nil.
function LootData.Pick(odds, roll)
	for _, entry in ipairs(odds) do
		if roll < entry.Chance then
			return entry.Id
		end
		roll -= entry.Chance
	end
	return nil
end

-- The certain one: a weapon that is not owned, by the same proportions; nil if he has all.
function LootData.PickNew(odds, owned, roll)
	local missing, total = {}, 0
	for _, entry in ipairs(odds) do
		if not owned[entry.Id] then
			table.insert(missing, entry)
			total += entry.Chance
		end
	end
	roll *= total
	for i, entry in ipairs(missing) do
		if roll < entry.Chance or i == #missing then
			return entry.Id
		end
		roll -= entry.Chance
	end
	return nil
end

-- 0.0325 -> "3,3%", 0.0005 -> "0,05%"
function LootData.Percent(share)
	local value = share * 100
	local text = string.format(value >= 9.95 and "%.0f" or value >= 0.995 and "%.1f" or "%.2f", value)
	if string.find(text, ".", 1, true) then
		text = string.gsub(string.gsub(text, "0+$", ""), "%.$", "")
	end
	return (string.gsub(text, "%.", ",")) .. "%"
end

return LootData
