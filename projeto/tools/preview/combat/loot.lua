-- Drops, shop, forge and events on the real services (combat.mjs loot).
-- combat.mjs loot sim: hours of play until the first weapon of each rarity instead.
local Services = game:GetService("ServerScriptService").Server.Services
local Modules = game:GetService("ReplicatedStorage").Modules
local EnemyData = require(Modules.EnemyData)
local ItemData = require(Modules.ItemData)
local LootData = require(Modules.LootData)
local PassiveTree = require(Modules.PassiveTree)
local RecipeData = require(Modules.RecipeData)

local function branch(name) -- the totals with every node of a branch, without VIP
	local stats = PassiveTree.Stats(nil)
	for _, node in ipairs(PassiveTree.Nodes) do
		if node.Branch == name and not node.Vip then
			for key, amount in pairs(node.Effects) do
				stats[key] = amount == true or stats[key] + amount * node.Max
			end
		end
	end
	return stats
end

---------------------------------------------------------------- the simulation
if RUNS ~= RUNS then
	local PLAYS = 400
	local HOUR = 3600
	-- { until hour, last boss wave of a run }: from bots with the weapon a player has by then
	local PACE = {
		solo = { block = 110, depth = { { 0.7, 4 }, { 3, 8 }, { 6, 12 }, { 10, 16 }, { math.huge, 24 } } },
		four = { block = 100, depth = { { 0.7, 8 }, { 3, 12 }, { 6, 20 }, { math.huge, 28 } } },
	}
	local BREAK = 60 -- between two runs: falling, the city, the blacksmith
	local MONSTERS = 22 -- common ones in four waves
	local NONE, LUCK = PassiveTree.Stats(nil), branch("Luck")
	local rng = Random.new(7)

	local function play(pace, lucky, hours)
		local owned, first, pity = { RustySword = true, IronSword = true, SoldierSword = true }, {}, 0
		local now, bonusAt = rng:NextNumber(0, 1200), nil -- joined at any moment of the clock
		local start, wins, news, certain = now, 0, 0, 0
		local function got(id)
			local rarity = ItemData.Weapons[id].Rarity
			first[rarity] = first[rarity] or (now - start) / HOUR
			owned[id] = true
			news += 1
		end
		local cache = {}
		local function odds(source, stats, again)
			local key = source .. (again and 1 or 0) .. (stats == LUCK and "L" or "")
			cache[key] = cache[key] or LootData.Odds(source, stats, again)
			return cache[key]
		end
		while now - start < hours * HOUR and not (first.Mythic and first.Legendary and first.Epic and first.Rare) do
			local hour = (now - start) / HOUR
			-- the branch is full at level 25 or so, about an hour in
			local stats = lucky and hour > 1 and LUCK or NONE
			local depth
			for _, step in ipairs(pace.depth) do
				if hour < step[1] then
					depth = step[2]
					break
				end
			end
			for wave = 4, depth, 4 do
				now += pace.block
				local id = LootData.Pick(odds("Monsters", stats), rng:NextNumber() / MONSTERS) -- about 22 rolls in one
				if id and not owned[id] then
					got(id)
				end
				local into = (now - LootData.EventFirst) % LootData.EventEvery
				local event = now > LootData.EventFirst and into < LootData.EventLength
				local source, again = LootData.VaultSource(wave), false
				if event then
					source = LootData.EventAt((now - LootData.EventFirst) // LootData.EventEvery + 1)
					again = not LootData.IsFirst(bonusAt, now)
					bonusAt = again and bonusAt or now
				end
				wins += 1
				local list = odds(source, stats, again)
				id = LootData.Pick(list, rng:NextNumber())
				local missing = LootData.PickNew(list, owned, 0)
				if id and not owned[id] then
					got(id)
					pity = 0
				elseif missing then
					if pity >= LootData.Pity then
						got(LootData.PickNew(list, owned, rng:NextNumber()))
						certain += 1
						pity = 0
					else
						pity += 1
					end
				end
			end
			now += BREAK
		end
		return first, wins / ((now - start) / HOUR), certain
	end

	for _, who in ipairs({ "solo", "four" }) do
		for _, lucky in ipairs({ false, true }) do
			local times, rate, sure = { Rare = {}, Epic = {}, Legendary = {}, Mythic = {} }, 0, 0
			for run = 1, PLAYS do
				local first, wins, certain = play(PACE[who], lucky, 40)
				rate, sure = rate + wins, sure + certain
				for rarity, list in pairs(times) do
					table.insert(list, first[rarity] or 40)
				end
			end
			local text = ""
			for _, rarity in ipairs({ "Rare", "Epic", "Legendary", "Mythic" }) do
				local list, sum = times[rarity], 0
				table.sort(list)
				for _, value in ipairs(list) do
					sum += value
				end
				text ..= string.format("  %s %5.2f (%.2f-%.2f)", rarity, sum / #list, list[math.ceil(#list * 0.1)], list[math.ceil(#list * 0.9)])
			end
			say(string.format("%s %-7s mean (10%%-90%%) hours:%s  %d boss wins/h, %.1f certain", who, lucky and "luck" or "no luck", text, rate / PLAYS, sure / PLAYS))
		end
	end
	return { summary = "done" }
end

---------------------------------------------------------------- the rules
local CombatService = require(Services.CombatService)
local EnemyFactory = require(Services.EnemyFactory)
local EnemySpawner = require(Services.EnemySpawner)
local EventService = require(Services.EventService)
local PlayerDataService = require(Services.PlayerDataService)
local WaveService = require(Services.WaveService)
local RoomService = require(Services.RoomService)
local WeaponPower = require(Modules.WeaponPower)
require(Services.ShopService)
require(Services.CraftingService)

local passed, failures, current = 0, {}, ""
local function check(ok, message)
	if ok then
		passed += 1
	else
		table.insert(failures, message)
		say("  FAIL  " .. current .. ": " .. message)
	end
end
local function near(a, b, slack)
	return math.abs(a - b) <= (slack or 1e-6)
end

-- the real monster without its ornaments, made once
local create, moulds = EnemyFactory.Create, {}
function EnemyFactory.Create(archetype, data, cframe)
	moulds[archetype] = moulds[archetype] or bare(create(archetype, data, CFrame.new(0, 500, 0)))
	moulds[archetype].Parent = nil
	local model = moulds[archetype]:Clone()
	local body = model:FindFirstChildOfClass("Humanoid")
	body.MaxHealth, body.Health, body.WalkSpeed = data.Health, data.Health, data.MoveSpeed
	model:SetAttribute("TestName", data.DisplayName)
	model:PivotTo(cframe)
	model.Parent = workspace
	return model
end

local dice -- what math.random() answers while it is set
local random = math.random
math.random = function(low, high)
	if low then
		return random(low, high)
	end
	return dice or random()
end

local team = {}
local function hero(more)
	local player = join("Hero" .. #team)
	table.insert(team, player)
	local data = PlayerDataService.Get(player)
	data.Class = "Warrior"
	for key, value in pairs(more or {}) do
		data[key] = value
	end
	player:LoadCharacter()
	task.wait(0.1)
	return player, data
end
local function spawn(archetype, options)
	options = options or {}
	options.OnDied = options.OnDied or function() end
	options.CanTarget = function()
		return false
	end
	return EnemySpawner.Spawn(archetype, CFrame.new(5, 0, 5), options)
end
-- { [player] = damage } brings a monster down
local function fall(model, damage)
	local list = {}
	for player, amount in pairs(damage) do
		table.insert(list, { player = player, damage = amount })
	end
	CombatService.EnemyDied:Fire(model, list)
end
local function win(player, source)
	fall(spawn("Boss_Warlord", { Hoard = EnemySpawner.Hoard(1, source or "Vault24") }), { [player] = 100 })
end
local function heard(player, text, from)
	local count = 0
	for _, message in ipairs(sent("Notify", from)) do
		if (message.to == player or not message.to) and string.find(message.args[1], text, 1, true) then
			count += 1
		end
	end
	return count
end
local function countOwned(data)
	local count = 0
	for _ in pairs(data.OwnedWeapons) do
		count += 1
	end
	return count
end
local function everything()
	local owned = {}
	for id in pairs(ItemData.Weapons) do
		owned[id] = true
	end
	return owned
end
-- the middle of the slice of a weapon in the rolls
local function rollFor(source, wanted, stats, again)
	local at = 0
	for _, entry in ipairs(LootData.Odds(source, stats, again)) do
		if entry.Id == wanted then
			return at + entry.Chance / 2
		end
		at += entry.Chance
	end
	error(wanted .. " is not in " .. source)
end

local function test(name, body)
	current = name
	local before = #failures
	body()
	dice = nil
	check(not failed(), "a script raised an error")
	for _, player in ipairs(team) do
		if player.Parent then
			leave(player)
		end
	end
	table.clear(team)
	task.wait(1)
	say((#failures == before and "  ok    " or "  ---   ") .. name)
end

test("the rule: good weapons come from bosses and events only", function()
	for id, item in pairs(ItemData.Weapons) do
		check((item.Rarity == "Common") == not item.CraftOnly, id .. ": in the shop?")
		local places = {}
		for source, entry in pairs(LootData.Sources) do
			if entry.Weapons[id] then
				places[source] = true
			end
		end
		check(next(places) or id == "RustySword", id .. " cannot be found")
		check(id == "RustySword" or item.Drop, id .. " is not marked as a drop")
		local rarity = item.Rarity
		check(not places.Monsters or rarity == "Common" or rarity == "Rare", id .. " from common monsters")
		if rarity == "Mythic" then
			for source in pairs(places) do
				check(source == "Vault24" or LootData.Events[source], id .. " from " .. source)
			end
		end
	end
	for _, recipe in ipairs(RecipeData) do
		check(recipe.ResultType == "Armor" and ItemData.Armor[recipe.Result].CraftOnly, recipe.Result .. " in the forge")
		for material in pairs(recipe.Materials) do
			check(ItemData.Materials[material] ~= nil, material)
		end
	end
	local function good(id) -- chance of an Epic or better
		local sum = 0
		for _, entry in ipairs(LootData.Odds(id)) do
			local rarity = ItemData.Weapons[entry.Id].Rarity
			sum += rarity ~= "Common" and rarity ~= "Rare" and entry.Chance or 0
		end
		return sum
	end
	check(good("Vault4") < good("Vault8") and good("Vault8") < good("Vault16") and good("Vault16") < good("Vault24"), "later waves are not better")
	for id in pairs(LootData.Events) do
		check(good(id) > good("Vault24"), id .. " is worse than a plain boss")
	end
	for _, list in pairs(LootData.Dungeons) do
		for _, source in ipairs(list) do
			check(LootData.Sources[source] ~= nil, source)
		end
	end
end)

test("the odds: luck, second chance, never above 100%", function()
	local lucky = branch("Luck")
	check(near(lucky.DropLuck, 1.9), "the branch gives " .. lucky.DropLuck)
	for id, source in pairs(LootData.Sources) do
		for _, stats in ipairs({ PassiveTree.Stats(nil), lucky, { DropLuck = 500, SecondChance = true } }) do
			local odds, sum = LootData.Odds(id, stats), 0
			for i, entry in ipairs(odds) do
				sum += entry.Chance
				local plain = source.Weapons[entry.Id] * stats.DropLuck
				if stats.DropLuck < 2 then
					local due = i == 1 and stats.SecondChance and 1 - (1 - plain) ^ 2 or plain
					check(near(entry.Chance, due), id .. "/" .. entry.Id)
				end
			end
			check(sum <= 1 + 1e-9, id .. " adds up to " .. sum)
			check(LootData.Pick(odds, 0) == odds[1].Id and (sum > 1 - 1e-9 or LootData.Pick(odds, sum + 1e-9) == nil), id .. ": the ends")
			local steps, hits = 20000, {}
			for step = 0, steps - 1 do
				local found = LootData.Pick(odds, (step + 0.5) / steps)
				hits[found or 0] = (hits[found or 0] or 0) + 1
			end
			for _, entry in ipairs(odds) do
				check(near((hits[entry.Id] or 0) / steps, entry.Chance, 1.01 / steps), id .. "/" .. entry.Id .. ": not what is written")
			end
		end
	end
	local first, again = LootData.Odds("Blood"), LootData.Odds("Blood", nil, true)
	check(near(again[1].Chance, first[1].Chance * LootData.EventRepeat), "second victory of an event")
	check(near(LootData.Odds("Vault4", nil, true)[1].Chance, LootData.Odds("Vault4")[1].Chance), "plain bosses never tire")
	for share, text in pairs({ [0.0005] = "0,05%", [0.0325] = "3,3%", [0.11] = "11%", [1] = "100%", [0.02] = "2%", [0.0099] = "0,99%", [0.1] = "10%", [0.0008] = "0,08%" }) do
		check(LootData.Percent(share) == text, share .. " is written " .. LootData.Percent(share))
	end
	for wave, source in pairs({ [4] = "Vault4", [8] = "Vault8", [12] = "Vault8", [16] = "Vault16", [20] = "Vault16", [24] = "Vault24", [80] = "Vault24" }) do
		check(LootData.VaultSource(wave) == source, "wave " .. wave)
	end
end)

test("the shop: Common weapons only, and a sold one is forgotten", function()
	local player, data = hero({ Gold = 100000, Level = 50 })
	for id in pairs(ItemData.Weapons) do
		send(player, "RequestBuyItem", "Weapons", id)
	end
	check(countOwned(data) == 3 and data.OwnedWeapons.IronSword and data.OwnedWeapons.SoldierSword, countOwned(data) .. " weapons")
	send(player, "RequestBuyItem", "Armor", "StarArmor")
	check(not data.OwnedArmor.StarArmor, "sold a forged armour")
	send(player, "RequestBuyItem", "Armor", "DragonplateArmor")
	check(data.OwnedArmor.DragonplateArmor, "armour")
	data.OwnedWeapons.FlameEdge = true
	data.WeaponSkills = { FlameEdge = "IronSword", FlameEdge2 = "IronSword2", IronSword = "FlameEdge" }
	data.WeaponLevels, data.WeaponRefine = { FlameEdge = 20, IronSword = 4 }, { FlameEdge = 3 }
	local gold = data.Gold
	send(player, "RequestSellItem", "Weapons", "FlameEdge")
	check(not data.OwnedWeapons.FlameEdge and data.Gold == gold + ItemData.Weapons.FlameEdge.Price // 2, "sold")
	check(data.WeaponSkills.FlameEdge == nil and data.WeaponSkills.FlameEdge2 == nil and data.WeaponSkills.IronSword == "FlameEdge", "skills")
	check(data.WeaponLevels.FlameEdge == nil and data.WeaponRefine.FlameEdge == nil and data.WeaponLevels.IronSword == 4, "level and refine")
	for _, id in ipairs({ false, 5, "", "Gold", {} }) do
		send(player, "RequestBuyItem", "Weapons", id)
		send(player, "RequestBuyItem", id, "FlameEdge")
	end
end)

test("the forge: armour for materials, no weapons", function()
	local player, data = hero({ Gold = 100000, Materials = { IronShard = 100, MysticDust = 100, DragonScale = 100, VoidCrystal = 100 } })
	send(player, "RequestCraftItem", "VoidReaper")
	check(not data.OwnedWeapons.VoidReaper, "forged a weapon")
	for _, recipe in ipairs(RecipeData) do
		local gold, iron = data.Gold, data.Materials.IronShard
		send(player, "RequestCraftItem", recipe.Result)
		check(data.OwnedArmor[recipe.Result] and data.Gold == gold - recipe.Gold and data.Materials.IronShard == iron - (recipe.Materials.IronShard or 0), recipe.Result)
		send(player, "RequestCraftItem", recipe.Result)
		check(data.Gold == gold - recipe.Gold, recipe.Result .. " twice")
	end
end)

test("a new weapon: notice, light, put on only when it is stronger", function()
	local player, data = hero({ Level = 50 })
	local from = os.clock()
	dice = rollFor("Vault24", "SolarBrand")
	win(player)
	check(data.OwnedWeapons.SolarBrand and data.Equipment.Weapon == "SolarBrand" and data.LootPity == 0, "got it")
	check(heard(player, "Arma nova: Marca Solar! Equipada.", from) == 1, "notice")
	local drops = sent("WeaponDrop", from)
	check(#drops == 1 and drops[1].to == nil and drops[1].args[1] == player and drops[1].args[2] == "SolarBrand" and typeof(drops[1].args[3]) == "Vector3" and drops[1].args[4] == "equipped", "light")
	check(player.Character:GetAttribute("Weapon") == "SolarBrand", "in the hand")
	-- a grown weapon of less rarity may be the stronger one
	data.WeaponLevels, data.WeaponRefine = { SolarBrand = 40 }, { SolarBrand = 8 }
	from = os.clock()
	dice = rollFor("Vault24", "CelestialEdge")
	win(player)
	check(WeaponPower.Damage(data, "SolarBrand") > WeaponPower.Damage(data, "CelestialEdge"), "the test itself")
	check(data.OwnedWeapons.CelestialEdge and data.Equipment.Weapon == "SolarBrand", "threw away a grown weapon")
	check(heard(player, "Guardada", from) == 1 and sent("WeaponDrop", from)[1].args[4] == "kept", "says nothing about it")
	-- too young
	local young, his = hero({ Level = 3 })
	from = os.clock()
	dice = rollFor("Vault24", "DragonFury")
	win(young)
	check(his.OwnedWeapons.DragonFury and his.Equipment.Weapon == "RustySword", "equipped at level 3")
	check(heard(young, "precisa do nível 38", from) == 1 and sent("WeaponDrop", from)[1].args[4] == "level", "level")
	check(heard(player, "MÍTICA", from) == 1 and heard(young, "MÍTICA", from) == 0, "the server hears of a Mythic")
end)

test("a weapon he has turns into materials", function()
	local player, data = hero({ Level = 50, OwnedWeapons = everything() })
	for id, item in pairs(ItemData.Weapons) do
		local source = item.Rarity == "Mythic" and "Vault24" or item.Rarity == "Common" and "Monsters" or "Vault8"
		if LootData.Sources[source].Weapons[id] then
			local before, from = table.clone(data.Materials), os.clock()
			dice = rollFor(source, id)
			local owned = countOwned(data)
			if source == "Monsters" then
				fall(spawn("Shaman"), { [player] = 10 })
			else
				win(player, source)
			end
			local drop = EnemyData[source == "Monsters" and "Shaman" or "Boss_Warlord"].DropTable
			for material, amount in pairs(LootData.Repeated[item.Rarity]) do
				local extra = drop[material] and dice < drop[material] and 1 or 0
				check((data.Materials[material] or 0) - (before[material] or 0) == amount + extra, id .. ": " .. material)
			end
			check(countOwned(data) == owned and heard(player, "repetida virou", from) == 1 and #sent("WeaponDrop", from) == 0, id .. ": notice")
			task.wait(0.05)
		end
	end
end)

test("certain after sixty victories without a new one, and saved", function()
	local player, data = hero({ Level = 50 })
	dice = 0.9999
	for i = 1, LootData.Pity do
		win(player, "Vault4")
		check(data.LootPity == i and countOwned(data) == 1, "victory " .. i)
	end
	win(player, "Vault4")
	check(countOwned(data) == 2 and data.LootPity == 0, "not certain")
	-- nothing new here: the count waits for a boss that has something
	data.OwnedWeapons = everything()
	data.OwnedWeapons.CelestialEdge = nil
	data.LootPity = LootData.Pity
	win(player, "Vault4")
	check(data.LootPity == LootData.Pity and not data.OwnedWeapons.CelestialEdge, "spent on nothing")
	win(player, "Vault24")
	check(data.OwnedWeapons.CelestialEdge and data.LootPity == 0, "the last one")
	win(player, "Vault24")
	check(data.LootPity == 0, "counts for nobody")
	data.OwnedWeapons.CelestialEdge, data.LootPity = nil, "broken"
	win(player, "Vault24")
	check(data.LootPity == 1, "a broken save")
end)

test("the bosses of a wave guard one weapon; everybody who took part rolls for himself", function()
	local one, dataOne = hero({ Level = 50 })
	local two, dataTwo = hero({ Level = 50 })
	local idler, dataIdler = hero({ Level = 50 })
	dice = rollFor("Vault8", "FlameEdge")
	local hoard = EnemySpawner.Hoard(2, "Vault8")
	local first, last = spawn("Boss_Warlord", { Hoard = hoard }), spawn("Boss_Warlord", { Hoard = hoard })
	fall(first, { [one] = 990, [idler] = 10 })
	check(countOwned(dataOne) == 1 and dataOne.LootPity == nil, "rolled before the last fell")
	fall(last, { [two] = 1000 })
	check(dataOne.OwnedWeapons.FlameEdge and dataTwo.OwnedWeapons.FlameEdge, "both took part")
	check(countOwned(dataIdler) == 1 and dataIdler.LootPity == nil and dataIdler.Gold > 100, "one blow is enough for a weapon")
	check((dataOne.Materials.MysticDust or 0) > 0 and next(dataIdler.Materials) == nil, "materials")
	leave(two)
	fall(spawn("Boss_Warlord"), { [one] = 500, [two] = 500 })
	check(dataOne.LootPity == 1 or countOwned(dataOne) == 3, "somebody left")
end)

test("what really falls is what is written", function()
	local player, data = hero({ Level = 50 })
	local count, found = 3000, {}
	for i = 1, count do
		data.OwnedWeapons, data.LootPity = { RustySword = true }, 0
		data.Equipment.Weapon = "RustySword"
		win(player, "Vault16")
		for id in pairs(data.OwnedWeapons) do
			found[id] = (found[id] or 0) + 1
		end
		if i % 200 == 0 then
			task.wait()
		end
	end
	for _, entry in ipairs(LootData.Odds("Vault16")) do
		local slack = 4 * math.sqrt(entry.Chance / count)
		check(near((found[entry.Id] or 0) / count, entry.Chance, slack), string.format("%s %.4f, written %.4f", entry.Id, (found[entry.Id] or 0) / count, entry.Chance))
	end
end)

test("the luck of the passives", function()
	local ranks = {}
	for _, node in ipairs(PassiveTree.Nodes) do
		if node.Branch == "Luck" and not node.Vip then
			ranks[node.Id] = node.Max
		end
	end
	local player, data = hero({ Level = 40, Passives = ranks })
	local _, plain = hero({ Level = 40 })
	local lucky = require(Services.PassiveService).Stats(player)
	check(near(lucky.DropLuck, 1.9) and lucky.SecondChance, "the test itself")
	dice = LootData.Odds("Vault24")[1].Chance + 1e-6 -- just too high for the rarest without luck
	win(player)
	check(data.OwnedWeapons.CelestialEdge, "drop")
	dice = 0.099 -- below the 10% for each rank of double materials
	data.Materials = {}
	fall(spawn("Grunt"), { [player] = 10 })
	check(data.Materials.IronShard == 2, "double material")
	dice = 0.4 -- above the 35% of the table, below the same with luck
	fall(spawn("Grunt"), { [player] = 10 })
	check(data.Materials.IronShard == 3, "more materials")
	local gold = data.Gold
	EnemySpawner.Reward(player, data, { Gold = 100, Gems = 2, Materials = { MysticDust = 3 } })
	check(data.Gold - gold == math.floor(100 * lucky.Gold + 0.001) and data.Gems == 2 and data.Materials.MysticDust == 3, "reward " .. data.Gold - gold)
	EnemySpawner.Reward(select(1, team[2]), plain, { Gold = 100 })
	check(plain.Gold == 200, "without passives")
	local from = os.clock()
	data.Level, data.XP = 9, 0
	dice = 0.9999
	fall(spawn("Boss_Warlord"), { [player] = 10 })
	check(data.XP == math.floor(200 * lucky.XP + 0.001), "experience")
	fall(spawn("Boss_Warlord"), { [player] = 10 })
	check(data.Level == 10 and heard(player, "nível 10", from) == 1 and heard(player, "+2 pontos de passiva!", from) == 1, "level-up notice")
end)

test("the dungeons hand over the right tables", function()
	local seen, wave = {}, 0
	local session = { layout = { Spawns = { Vector3.zero } }, onEnemyDied = nil }
	function session:broadcast(status)
		wave = status.Wave
	end
	function session:partyScale()
		return 1
	end
	function session:aliveCount()
		return 0
	end
	function session:spawn(archetype, _, options)
		if options.Hoard then
			seen[wave] = seen[wave] or { hoard = options.Hoard, count = 0 }
			seen[wave].count += options.Hoard == seen[wave].hoard and 1 or 100
		elseif archetype == "Boss_Warlord" then
			check(false, "a boss without a weapon")
		end
	end
	function session:reward() end
	function session:healMembers() end
	function session:memberList()
		return team
	end
	function session:openGate() end
	function session:notify() end
	local thread = task.spawn(WaveService.Run, session)
	while wave < 25 do
		task.wait(1)
	end
	task.cancel(thread)
	for number, source in pairs({ [4] = "Vault4", [8] = "Vault8", [12] = "Vault8", [16] = "Vault16", [20] = "Vault16", [24] = "Vault24" }) do
		local entry = seen[number]
		check(entry and entry.hoard.Source == source and entry.hoard.Left == entry.count, "wave " .. number)
	end
	check(not seen[5], "bosses in wave 5")

	hero()
	table.clear(seen)
	local room = { Min = Vector3.one * -1000, Max = Vector3.one * 1000, Spawns = { CFrame.new() } }
	local def
	for _, entry in ipairs(require(Modules.DungeonData)) do
		def = entry.Id == "Catacombs" and entry or def
	end
	session.def, session.layout = def, { Rooms = { room, room, room, room } }
	thread = task.spawn(RoomService.Run, session)
	task.wait(20)
	check(seen[4] and seen[4].hoard.Source == "Catacombs" and seen[4].count == 1, "the Catacombs")
end)

test("events: the clock, the bosses, the first victory", function()
	local player, data = hero({ Level = 50, OwnedWeapons = everything() })
	local before = spawn("Boss_Warlord", { Hoard = EnemySpawner.Hoard(1, "Vault4") })
	local began = workspace:GetServerTimeNow()
	EventService.Start()
	EventService.Start() -- only one clock
	check(workspace:GetAttribute("EventNextId") == "Blood" and near(workspace:GetAttribute("EventNext"), began + 240, 0.1), "the first one")
	task.wait(115)
	check(heard(player, "Lua de Sangue", began) == 0, "told too soon")
	task.wait(10)
	check(heard(player, "Em 2 minutos: Lua de Sangue", began) == 1, "told two minutes before")
	task.wait(110)
	check(EventService.Current() == nil and workspace:GetAttribute("EventId") == nil, "early")
	task.wait(6)
	local blood = LootData.Events.Blood
	check(EventService.Current() == blood and workspace:GetAttribute("EventId") == "Blood" and near(workspace:GetAttribute("EventEnds"), began + 720, 0.2), "it runs")
	check(workspace:GetAttribute("EventNextId") == "Gold" and near(workspace:GetAttribute("EventNext"), began + 1440, 0.2), "the next one")

	local boss, grunt = spawn("Boss_Warlord", { DisplayName = "Guardião Estelar" }), spawn("Grunt")
	check(boss:GetAttribute("EventBoss") == "Blood" and boss:GetAttribute("TestName") == blood.Boss, "the boss of the event")
	check(boss:FindFirstChildOfClass("Humanoid").MaxHealth == math.floor(EnemyData.Boss_Warlord.Health * blood.Health), "its health")
	check(near(grunt:FindFirstChildOfClass("Humanoid").WalkSpeed, EnemyData.Grunt.MoveSpeed * blood.Speed) and not grunt:GetAttribute("EventBoss"), "faster monsters")
	dice = 0.3
	data.Materials = {}
	fall(grunt, { [player] = 10 })
	check(data.Materials.IronShard == 2, "double materials")
	-- a boss from before keeps its table; the event is not touched by it
	dice = 0.9999
	fall(before, { [player] = 10 })
	check(before:GetAttribute("EventBoss") == nil and data.EventBonusAt == nil, "an old boss became one of the event")
	-- the first victory has the full chance, the next ones a share of it
	data.OwnedWeapons.DragonFury = nil
	dice = LootData.Odds("Blood")[1].Chance * 0.9
	fall(boss, { [player] = 10 })
	check(data.OwnedWeapons.DragonFury and data.EventBonusAt, "first victory")
	data.OwnedWeapons.DragonFury = nil
	data.LootPity = 0
	fall(spawn("Boss_Warlord"), { [player] = 10 })
	check(not data.OwnedWeapons.DragonFury and data.LootPity == 1, "a second first victory")

	local late = spawn("Boss_Warlord")
	local pair = EnemySpawner.Hoard(2, "Vault8") -- the second one comes when it is over
	local half = spawn("Boss_Warlord", { Hoard = pair })
	local from = os.clock()
	task.wait(485)
	check(EventService.Current() == nil and workspace:GetAttribute("EventId") == nil and workspace:GetAttribute("EventEnds") == nil, "it ends")
	check(heard(player, "Lua de Sangue acabou", from) == 1 and heard(player, "em 12 minutos", from) == 1, "says so")
	local other = spawn("Boss_Warlord", { Hoard = pair })
	check(other:GetAttribute("EventBoss") == "Blood" and pair.Source == "Blood", "one wave, one table")
	check(not spawn("Boss_Warlord"):GetAttribute("EventBoss"), "a boss after the end")
	dice = LootData.Odds("Blood", nil, true)[1].Chance * 0.9
	fall(late, { [player] = 10 })
	check(data.OwnedWeapons.DragonFury, "a boss of the event keeps its table")

	task.wait(720)
	check(workspace:GetAttribute("EventId") == "Gold", "the second event")
	check(LootData.IsFirst(data.EventBonusAt, workspace:GetServerTimeNow()), "the bonus came back")
	dice = 0.9999
	local gold = data.Gold
	fall(spawn("Grunt"), { [player] = 10 })
	local gain = data.Gold - gold
	check(gain % 2 == 0 and gain >= 6 and gain <= 14, "double gold: " .. gain)
	task.wait(1200)
	check(workspace:GetAttribute("EventId") == "Astral", "the third")
	task.wait(1200)
	check(workspace:GetAttribute("EventId") == "Blood", "and around again")
	for _, model in ipairs({ half, other }) do
		model:Destroy()
	end
end)

return { failed = #failures > 0, summary = passed .. " checks passed, " .. #failures .. " failed" }
