-- Levels and refines on the real BlacksmithService (run by ../blacksmith.mjs).
local Services = game:GetService("ServerScriptService").Server.Services
local Modules = game:GetService("ReplicatedStorage").Modules
local ClassData = require(Modules.ClassData)
local ItemData = require(Modules.ItemData)
local WeaponPower = require(Modules.WeaponPower)
local PlayerDataService = require(Services.PlayerDataService)
local EnemySpawner = require(Services.EnemySpawner)
local BlacksmithService = require(Services.BlacksmithService)
require(Services.ShopService)

local passed, failures, loose = 0, {}, {}
local current
local function check(ok, message)
	if ok then
		passed += 1
	else
		table.insert(failures, message)
		say("  FAIL  " .. current .. ": " .. message)
	end
end
-- For what other services must do with the exports: told, but no failure of this one.
local function wired(ok, message)
	if not ok then
		table.insert(loose, message)
	end
end

local PLENTY = 1e9
local team = {}
local function client(more)
	local player = join("Ana" .. #team)
	table.insert(team, player)
	local data = PlayerDataService.Get(player)
	data.Class, data.Gold = "Warrior", 1000
	data.OwnedWeapons = { RustySword = true, KnightBlade = true, CelestialEdge = true }
	data.WeaponLevels, data.WeaponRefine = nil, nil -- as in a save from before the blacksmith
	for key, value in pairs(more or {}) do
		data[key] = value
	end
	player:LoadCharacter()
	task.wait(0.2)
	return player, data
end
local function rich(amount)
	return { IronShard = amount, MysticDust = amount, DragonScale = amount, VoidCrystal = amount }
end
local function level(player, id, times)
	task.wait(0.2)
	send(player, "RequestLevelWeapon", id, times)
end
local function refine(player, id)
	task.wait(0.2)
	send(player, "RequestRefineWeapon", id)
end
local function last(player)
	local found
	for _, message in ipairs(sent("Notify")) do
		found = message.to == player and message or found
	end
	return found and found.args[1] or "", found and found.args[2]
end
local function told(player, text, kind)
	local words, how = last(player)
	return string.find(words, text, 1, true) ~= nil and how == (kind or "warning")
end
local function count(name, player)
	local total = 0
	for _, message in ipairs(sent(name)) do
		total += message.to == player and 1 or 0
	end
	return total
end
-- everything the blacksmith may touch, as one text
local function savings(data)
	local parts = { "Gold=" .. data.Gold }
	for _, key in ipairs({ "Materials", "WeaponLevels", "WeaponRefine" }) do
		for id, amount in pairs(data[key] or {}) do
			table.insert(parts, key .. "." .. tostring(id) .. "=" .. tostring(amount))
		end
	end
	table.sort(parts)
	return table.concat(parts, " ")
end
local function whole(data)
	for _, amount in pairs(data.Materials) do
		if amount < 0 or amount % 1 ~= 0 then
			return false
		end
	end
	return data.Gold >= 0 and data.Gold % 1 == 0
end
local function priceOf(id, from, goal)
	local sum = 0
	for step = from, goal - 1 do
		sum += WeaponPower.LevelCost(id, step)
	end
	return sum
end

local function test(name, body)
	current = name
	local before = #failures
	body()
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

test("one level, in a save that never saw a blacksmith", function()
	local player, data = client()
	local before, words = count("UpdateInventory", player), count("Notify", player)
	level(player, "KnightBlade", 1)
	check(data.WeaponLevels.KnightBlade == 2 and data.Gold == 1000 - WeaponPower.LevelCost("KnightBlade", 1), "level or price")
	check(data.WeaponLevels.RustySword == nil, "another weapon grew")
	check(count("UpdateInventory", player) == before + 1, "the window hears nothing")
	check(count("Notify", player) == words, "words over the window")
	level(player, "KnightBlade", 1)
	check(data.Gold == 1000 - priceOf("KnightBlade", 1, 3), "the second level costs more")
end)

test("ten and max: the exact sum, as far as gold and refine allow", function()
	local player, data = client()
	data.Gold = PLENTY
	level(player, "KnightBlade", 10)
	check(data.WeaponLevels.KnightBlade == 10 and data.Gold == PLENTY - priceOf("KnightBlade", 1, 10), "stops at the cap of +0")
	data.WeaponRefine = { KnightBlade = 5 }
	level(player, "KnightBlade", 10)
	check(data.WeaponLevels.KnightBlade == 20 and data.Gold == PLENTY - priceOf("KnightBlade", 1, 20), "exactly ten")
	level(player, "KnightBlade", 4)
	check(data.WeaponLevels.KnightBlade == 24 and data.Gold == PLENTY - priceOf("KnightBlade", 1, 24), "exactly four, whatever the purse holds")
	level(player, "KnightBlade", "max")
	check(data.WeaponLevels.KnightBlade == WeaponPower.Cap(5) and data.Gold == PLENTY - priceOf("KnightBlade", 1, WeaponPower.Cap(5)), "max stops at the cap")
	-- short purses
	for _, times in ipairs({ 10, "max" }) do
		for _, spare in ipairs({ 0, 1 }) do
			data.WeaponLevels.CelestialEdge = nil
			data.Gold = priceOf("CelestialEdge", 1, 5) + spare
			level(player, "CelestialEdge", times)
			check(data.WeaponLevels.CelestialEdge == 5 and data.Gold == spare, "as many as he can pay, " .. times)
			data.WeaponLevels.CelestialEdge = nil
			data.Gold = priceOf("CelestialEdge", 1, 5) - 1
			level(player, "CelestialEdge", times)
			check(data.WeaponLevels.CelestialEdge == 4 and data.Gold == WeaponPower.LevelCost("CelestialEdge", 4) - 1, "one coin short, " .. times)
		end
	end
	data.Gold = WeaponPower.LevelCost("CelestialEdge", 4) - 1
	for _, times in ipairs({ 1, 10, "max" }) do
		local before = savings(data)
		level(player, "CelestialEdge", times)
		check(savings(data) == before and told(player, "Ouro insuficiente"), "not even one, " .. times)
	end
end)

test("levels stop at the cap of the refine, and at 50", function()
	local player, data = client({ Gold = PLENTY, WeaponRefine = {}, WeaponLevels = {} })
	for step = 0, WeaponPower.MaxRefine do
		data.WeaponRefine.RustySword = step
		level(player, "RustySword", "max")
		check(data.WeaponLevels.RustySword == WeaponPower.Cap(step), "cap of +" .. step)
		local before = savings(data)
		level(player, "RustySword", 1)
		check(savings(data) == before and told(player, step < 10 and "Refine a arma" or "nível máximo"), "beyond the cap of +" .. step)
	end
	check(data.WeaponLevels.RustySword == 50 and data.Gold == PLENTY - priceOf("RustySword", 1, 50), "the whole way")
end)

test("refining: gold and materials, up to +10", function()
	local player, data = client({ Gold = PLENTY, Materials = rich(1000) })
	local gold, spent = 0, {}
	for goal = 1, WeaponPower.MaxRefine do
		local price, materials = WeaponPower.RefineCost("CelestialEdge", goal)
		gold += price
		for id, amount in pairs(materials) do
			spent[id] = (spent[id] or 0) + amount
		end
		refine(player, "CelestialEdge")
		check(data.WeaponRefine.CelestialEdge == goal, "+" .. goal)
	end
	check(data.Gold == PLENTY - gold, "gold")
	for id, amount in pairs(spent) do
		check(data.Materials[id] == 1000 - amount, id)
	end
	check(WeaponPower.Level(data, "CelestialEdge") == 1, "the level is another matter")
	local before = savings(data)
	refine(player, "CelestialEdge")
	check(savings(data) == before and told(player, "refino máximo"), "+11")
	local answers = sent("Notify")
	check(answers[#answers].args[3] == "Blacksmith", "the window cannot tell this refusal from the others")
end)

test("refining without enough", function()
	local player, data = client({ WeaponRefine = { KnightBlade = 8 } })
	local gold, materials = WeaponPower.RefineCost("KnightBlade", 9)
	for short in pairs(materials) do
		data.Gold, data.Materials = gold, table.clone(materials)
		data.Materials[short] -= 1
		local before = savings(data)
		refine(player, "KnightBlade")
		check(savings(data) == before and told(player, "1x " .. ItemData.Materials[short].DisplayName), "one " .. short .. " short")
		data.Materials[short] = nil
		before = savings(data)
		refine(player, "KnightBlade")
		check(savings(data) == before, "no " .. short .. " at all")
	end
	data.Gold, data.Materials = gold - 1, table.clone(materials)
	local before = savings(data)
	refine(player, "KnightBlade")
	check(savings(data) == before and told(player, "Ouro insuficiente"), "one coin short")
	data.Gold = gold
	refine(player, "KnightBlade")
	check(data.WeaponRefine.KnightBlade == 9 and data.Gold == 0 and data.Materials.VoidCrystal == 0, "exactly enough")
end)

test("the refine is seen on the weapon in the hand", function()
	local player, data = client({ Gold = PLENTY, Materials = rich(99) })
	local character = player.Character
	refine(player, "KnightBlade")
	check(character:GetAttribute("WeaponRefine") == 0, "refined another weapon than the one in the hand")
	refine(player, "RustySword")
	check(character:GetAttribute("WeaponRefine") == 1, "in the hand")
	data.Equipment.WeaponSkin = "KnightBlade" -- the look of one, the power of the other
	send(player, "RequestEquipItem", "Weapons", "RustySword")
	task.wait(0.2)
	refine(player, "KnightBlade")
	check(character:GetAttribute("Weapon") == "KnightBlade" and character:GetAttribute("WeaponRefine") == 2, "the weapon shown decides")
	player.Character = nil
	refine(player, "KnightBlade")
	check(data.WeaponRefine.KnightBlade == 3, "without a body")
end)

test("not his, no class, no save, on a trade table", function()
	local player, data = client({ Gold = PLENTY, Materials = rich(99) })
	local function refused(why, id)
		local before = savings(data)
		level(player, id or "KnightBlade", "max")
		refine(player, id or "KnightBlade")
		check(savings(data) == before, why)
	end
	refused("a weapon he does not own", "FlameEdge")
	check(told(player, "não possui"), "he is not told: not his")
	PlayerDataService.SetTrading(player, true)
	refused("during a trade")
	check(told(player, "Termine a troca"), "he is not told: trade")
	PlayerDataService.SetTrading(player, false)
	data.Class = nil
	refused("before choosing a class")
	data.Class = "Warrior"
	level(player, "KnightBlade", 1)
	check(data.WeaponLevels.KnightBlade == 2, "nothing works afterwards")
	PlayerDataService.Release(player)
	refused("before the save arrived")
end)

test("nonsense from a hostile client", function()
	local player, data = client({ Gold = PLENTY, Materials = rich(999) })
	local before = savings(data)
	local junk = { 0 / 0, math.huge, -math.huge, 0, -1, 1.5, 9.99, 51, 1e300, "1", "10", "MAX", "", true, {}, player, Vector3.new() }
	for _, value in ipairs(junk) do
		level(player, "KnightBlade", value)
		level(player, value, 1)
		level(player, value, value)
		refine(player, value)
	end
	level(player, "KnightBlade")
	level(player)
	refine(player)
	for _, name in ipairs({ "ClothArmor", "IronShard", "Rarity", "WeaponLevels" }) do
		level(player, name, 1)
		refine(player, name)
	end
	check(savings(data) == before, "something was accepted")
	check(not failed(), "an error in the server")
	-- broken numbers in the save
	data.Gold = 0 / 0
	level(player, "KnightBlade", "max")
	refine(player, "KnightBlade")
	check(WeaponPower.Level(data, "KnightBlade") == 1 and WeaponPower.Refine(data, "KnightBlade") == 0, "bought with gold that is no number")
	data.Gold = PLENTY
	data.WeaponLevels, data.WeaponRefine = { KnightBlade = 7.9 }, { KnightBlade = 99 }
	level(player, "KnightBlade", 1)
	refine(player, "KnightBlade")
	check(data.WeaponLevels.KnightBlade == 8 and data.WeaponRefine.KnightBlade == 99, "repaired by the next level, never above +10")
	check(whole(data), "a purse with a fraction")
end)

test("flooding", function()
	local player, data = client({ Gold = PLENTY, Materials = rich(9999), WeaponRefine = { KnightBlade = 10 } })
	local answers = count("UpdateInventory", player) + count("Notify", player)
	for _ = 1, 500 do
		send(player, "RequestLevelWeapon", "KnightBlade", 1)
		send(player, "RequestRefineWeapon", "RustySword")
	end
	check(count("UpdateInventory", player) + count("Notify", player) - answers <= 20, "every one was answered")
	local reached, refined = data.WeaponLevels.KnightBlade, data.WeaponRefine.RustySword
	local gold = 0
	for goal = 1, refined do
		gold += (WeaponPower.RefineCost("RustySword", goal))
	end
	check(data.Gold == PLENTY - gold - priceOf("KnightBlade", 1, reached), "paid for what he got")
	task.wait(2)
	level(player, "KnightBlade", 1)
	check(data.WeaponLevels.KnightBlade == reached + 1, "shut out for good")
	local other, theirs = client({ Gold = PLENTY })
	level(other, "KnightBlade", 1)
	check(theirs.WeaponLevels.KnightBlade == 2, "somebody else pays for it")
end)

test("random orders never break the purse", function()
	local rng = Random.new(7)
	for _ = 1, 60 do
		local player, data = client({ Gold = rng:NextInteger(0, 60000), Materials = rich(rng:NextInteger(0, 40)) })
		local wealth, start = 0, data.Gold
		for _ = 1, 12 do
			local id = rng:NextNumber() < 0.5 and "KnightBlade" or "CelestialEdge"
			local was, had, gold = WeaponPower.Level(data, id), WeaponPower.Refine(data, id), data.Gold
			if rng:NextNumber() < 0.5 then
				level(player, id, ({ 1, 10, "max" })[rng:NextInteger(1, 3)])
				wealth += priceOf(id, was, WeaponPower.Level(data, id))
			else
				refine(player, id)
				wealth += WeaponPower.Refine(data, id) > had and (WeaponPower.RefineCost(id, had + 1)) or 0
			end
			if data.Gold > gold or not whole(data) or WeaponPower.Level(data, id) > WeaponPower.Cap(WeaponPower.Refine(data, id)) then
				check(false, "a broken save: " .. savings(data))
			end
		end
		check(data.Gold == start - wealth, "gold does not add up")
		leave(player)
	end
end)

test("sold and traded weapons", function()
	local _, a = client({ WeaponLevels = { KnightBlade = 14, RustySword = 3 }, WeaponRefine = { KnightBlade = 2 } })
	local _, b = client()
	BlacksmithService.Move(a, b, "KnightBlade")
	check(b.WeaponLevels.KnightBlade == 14 and b.WeaponRefine.KnightBlade == 2, "did not arrive")
	check(a.WeaponLevels.KnightBlade == nil and a.WeaponRefine.KnightBlade == nil and a.WeaponLevels.RustySword == 3, "copied, or took too much")
	b.WeaponLevels.CelestialEdge, b.WeaponRefine.CelestialEdge = 40, 9 -- left over from one he had once
	BlacksmithService.Move(a, b, "CelestialEdge")
	check(WeaponPower.Level(b, "CelestialEdge") == 1 and WeaponPower.Refine(b, "CelestialEdge") == 0, "a plain weapon became strong on the way")
	BlacksmithService.Forget(b, "KnightBlade")
	check(b.WeaponLevels.KnightBlade == nil and b.WeaponRefine.KnightBlade == nil, "sold but remembered")
	local _, old = client()
	local _, older = client()
	BlacksmithService.Move(old, older, "KnightBlade")
	BlacksmithService.Forget(old, "RustySword")
	check(WeaponPower.Level(older, "KnightBlade") == 1, "two old saves")
end)

test("the other services use it", function()
	local player, data = client({ WeaponLevels = { RustySword = 50, KnightBlade = 9 }, WeaponRefine = { RustySword = 10, KnightBlade = 4 }, Level = 50 })
	send(player, "RequestEquipItem", "Weapons", "RustySword")
	task.wait(0.2)
	wired(player.Character:GetAttribute("WeaponRefine") == 10, "WeaponService.Equip does not set WeaponRefine")
	send(player, "RequestSellItem", "Weapons", "KnightBlade")
	wired(not data.OwnedWeapons.KnightBlade and WeaponPower.Refine(data, "KnightBlade") == 0, "ShopService does not call Forget")
	local model = bare(EnemySpawner.Spawn("Boss_Warlord", CFrame.new(0, 0, -5), { HealthScale = 1000, OnDied = function() end, CanTarget = function()
		return false
	end }))
	player.Character.PrimaryPart.CFrame = CFrame.new(0, 3, 0)
	local body = model:FindFirstChildOfClass("Humanoid")
	send(player, "RequestAttack", model)
	task.wait(0.5)
	local dealt = body.MaxHealth - body.Health
	check(dealt > 0, "no blow landed")
	wired(dealt >= ClassData.Warrior.BaseDamage + WeaponPower.Damage(data, "RustySword") - 1, "CombatService does not use WeaponPower.Damage")
	model:Destroy()
end)

for _, message in ipairs(loose) do
	say("  not wired yet: " .. message)
end
return { failed = #failures > 0, summary = passed .. " checks passed, " .. #failures .. " failed, " .. #loose .. " not wired" }
