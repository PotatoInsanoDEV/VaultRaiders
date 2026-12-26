-- Trades between simulated players on the real TradeService (run by ../trade.mjs).
local Services = game:GetService("ServerScriptService").Server.Services
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ItemData = require(ReplicatedStorage.Modules.ItemData)
local WeaponPower = require(ReplicatedStorage.Modules.WeaponPower)
local WeaponSkills = require(ReplicatedStorage.Modules.WeaponSkills)
local PlayerDataService = require(Services.PlayerDataService)
require(Services.ShopService)
require(Services.SkillAltarService)
require(Services.BlacksmithService)
-- a Script returns nothing, which require() reports after having run it
local _, problem = pcall(require, Services.TradeService)
assert(string.find(tostring(problem), "did not return a value"), problem)

local v3 = Vector3.new
local COUNTDOWN = 5
local OWNED = { Weapons = "OwnedWeapons", Armor = "OwnedArmor", Skins = "OwnedSkins" }
local action = ReplicatedStorage.TradeRemotes.TradeAction
local passed, failures = 0, {}
local current
local function check(ok, message)
	if ok then
		passed += 1
	else
		table.insert(failures, message)
		say("  FAIL  " .. current .. ": " .. message)
	end
end

local team = {}
local function trader(name, x, more)
	local player = join(name)
	player.DisplayName = name
	table.insert(team, player)
	local data = PlayerDataService.Get(player)
	data.Class, data.Gold = "Warrior", 1000
	data.OwnedSkins = {} -- a playtest owns them all
	data.Materials = { IronShard = 10, MysticDust = 2 }
	for key, value in pairs(more or {}) do
		data[key] = value
	end
	player:LoadCharacter()
	player.Character.PrimaryPart.CFrame = CFrame.new(x or 0, 3, 0)
	return player, data
end

local function act(player, ...)
	action.OnServerEvent:fire(player, ...)
end
-- the latest message of the trade window: kind, payload
local function last(player, kind)
	local found
	for _, message in ipairs(sent("TradeEvent")) do
		if message.to == player and (not kind or message.args[1] == kind) then
			found = message
		end
	end
	return found and found.args[2], found and found.args[1]
end
local function told(player, text)
	for _, message in ipairs(sent("Notify")) do
		if message.to == player and string.find(message.args[1], text, 1, true) then
			return true
		end
	end
	return false
end
local function state(player)
	local payload, kind = last(player)
	return kind == "state" and payload or nil
end
local function ask(from, target)
	target.Character.PrimaryPart.TradePrompt.Triggered:fire(from)
end
local function start(a, b)
	ask(a, b)
	act(b, "respond", a.UserId, true)
	task.wait(1)
	return state(a) ~= nil and state(b) ~= nil
end
local function lockBoth(a, b)
	act(a, "lock", state(a).Version)
	act(b, "lock", state(b).Version)
end
local function finish(a, b)
	lockBoth(a, b)
	task.wait(COUNTDOWN + 0.1)
	act(a, "confirm", state(a).Version)
	act(b, "confirm", state(b).Version)
end
local function offered(player, id)
	for _, entry in ipairs(state(player).Mine.Items) do
		if entry.Id == id then
			return entry.Amount
		end
	end
	return nil
end
local function blocked(player, id)
	for _, entry in ipairs(state(player).Inventory) do
		if entry.Id == id then
			return entry.Blocked
		end
	end
	return "missing"
end

-- what the window of a player says about an entry: list is "Mine" or "Theirs"
local function shown(player, list, id)
	for _, entry in ipairs(state(player)[list].Items) do
		if entry.Id == id then
			return entry
		end
	end
	return {}
end
local function skillShown(player, list, id)
	return shown(player, list, id).Skill
end

-- everything two savings hold together: a trade may move it, never change it
local function worth(...)
	local total = {}
	for _, data in ipairs({ ... }) do
		total.Gold = (total.Gold or 0) + data.Gold
		for id, amount in pairs(data.Materials) do
			total[id] = (total[id] or 0) + amount
		end
		for _, key in pairs(OWNED) do
			for id, has in pairs(data[key]) do
				total[id] = (total[id] or 0) + (has and 1 or 0)
				if key == "OwnedWeapons" and has then
					for _, second in ipairs({ false, true }) do
						local skill = "skill " .. WeaponSkills.IdOn(data, id, second)
						total[skill] = (total[skill] or 0) + 1
					end
					total.Levels = (total.Levels or 0) + WeaponPower.Level(data, id)
					total.Refines = (total.Refines or 0) + WeaponPower.Refine(data, id)
				end
			end
		end
	end
	local list = {}
	for id, amount in pairs(total) do
		table.insert(list, id .. "=" .. amount)
	end
	table.sort(list)
	return table.concat(list, " ")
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

test("request, accept, trade everything, both confirm", function()
	local a, dataA = trader("Ana", 0, { OwnedWeapons = { RustySword = true, KnightBlade = true, VoidReaper = true }, OwnedSkins = { EmberSoul = true } })
	local b, dataB = trader("Bia", 5, { OwnedArmor = { ClothArmor = true, ChainmailArmor = true } })
	local before = worth(dataA, dataB)
	ask(a, b)
	check(last(b, "request").From == "Ana" and last(b, "request").UserId == a.UserId, "the request does not say who asks")
	check(state(a) == nil, "started before being accepted")
	act(b, "respond", a.UserId, true)
	check(state(a).Partner == "Bia" and state(b).Partner == "Ana", "partners")
	act(a, "offer", "Weapons", "KnightBlade", 1)
	act(a, "offer", "Skins", "EmberSoul", 1)
	act(a, "offer", "Materials", "IronShard", 4)
	act(b, "offer", "Armor", "ChainmailArmor", 1)
	act(b, "offer", "Gold", "", 250)
	check(offered(a, "IronShard") == 4 and state(b).Theirs.Items[1] ~= nil and state(a).Theirs.Gold == 250, "the offers shown")
	finish(a, b)
	local _, kind = last(a)
	check(kind == "closed" and told(a, "Troca concluída") and told(b, "Troca concluída"), "not closed")
	check(not dataA.OwnedWeapons.KnightBlade and dataB.OwnedWeapons.KnightBlade, "weapon")
	check(not dataA.OwnedSkins.EmberSoul and dataB.OwnedSkins.EmberSoul, "skin")
	check(dataA.OwnedArmor.ChainmailArmor and not dataB.OwnedArmor.ChainmailArmor, "armor")
	check(dataA.Gold == 1250 and dataB.Gold == 750, "gold")
	check(dataA.Materials.IronShard == 6 and dataB.Materials.IronShard == 14, "materials")
	check(worth(dataA, dataB) == before, "something appeared or vanished")
	act(a, "confirm", 9)
	act(b, "confirm", 9)
	check(worth(dataA, dataB) == before and dataA.Gold == 1250, "traded twice")
end)

test("refusing, and asking again too soon", function()
	local a, b = trader("Ana"), trader("Bia", 5)
	ask(a, b)
	act(b, "respond", a.UserId, false)
	check(state(a) == nil and told(a, "recusou"), "refusal")
	act(b, "respond", a.UserId, true)
	check(state(a) == nil, "accepted after refusing")
	task.wait(6)
	ask(a, b)
	act(b, "respond", a.UserId, true)
	check(state(a) == nil, "asked again right after a refusal")
	task.wait(30)
	check(start(a, b), "still refused half a minute later")
end)

test("a request runs out, and answers nobody asked for do nothing", function()
	local a, b, c = trader("Ana"), trader("Bia", 5), trader("Caio", -5)
	act(b, "respond", a.UserId, true)
	check(state(a) == nil, "accepted without a request")
	ask(a, b)
	act(b, "respond", c.UserId, true)
	act(c, "respond", a.UserId, true)
	act(a, "respond", a.UserId, true)
	check(state(a) == nil and state(c) == nil, "accepted by or for somebody else")
	task.wait(17)
	local _, kind = last(b)
	check(kind == "requestClosed", "the popup stays")
	act(b, "respond", a.UserId, true)
	check(state(a) == nil, "accepted too late")
end)

test("two who ask each other start one trade", function()
	local a, b = trader("Ana"), trader("Bia", 5)
	ask(a, b)
	ask(b, a)
	act(b, "respond", a.UserId, true)
	act(a, "respond", b.UserId, true)
	check(state(a) and state(b), "no trade")
	local _, kind = last(a)
	check(kind == "state", "the other request is still open")
	act(a, "cancel")
	check(state(a) == nil and state(b) == nil, "a second trade behind the first")
end)

test("a third player cannot join a running trade", function()
	local a, dataA = trader("Ana")
	local b, c = trader("Bia", 5), trader("Caio", -5)
	start(a, b)
	ask(c, a)
	check(told(c, "já está em uma troca"), "no answer")
	act(a, "respond", c.UserId, true)
	act(c, "offer", "Gold", "", 5)
	act(c, "lock", state(a).Version)
	act(c, "cancel")
	check(state(a) and state(a).Partner == "Bia" and state(c) == nil, "touched by a stranger")
	check(dataA.Gold == 1000, "gold")
end)

test("a change voids locks and confirmations", function()
	local a, dataA = trader("Ana", 0, { OwnedWeapons = { RustySword = true, KnightBlade = true } })
	local b, dataB = trader("Bia", 5)
	start(a, b)
	act(a, "offer", "Weapons", "KnightBlade", 1)
	act(b, "offer", "Gold", "", 500)
	lockBoth(a, b)
	task.wait(COUNTDOWN + 0.1)
	local old = state(b).Version
	act(b, "confirm", old)
	check(state(a).TheirConfirm, "confirmation not shown")
	act(a, "offer", "Weapons", "KnightBlade", 0) -- the switch every swindler tries
	check(not state(b).MyConfirm and not state(b).MyLock and not state(a).MyLock, "still locked")
	act(a, "confirm", old)
	act(b, "confirm", old)
	act(a, "lock", old)
	check(not state(a).MyLock, "locked an offer he has not seen")
	lockBoth(a, b)
	act(a, "confirm", state(a).Version)
	act(b, "confirm", state(b).Version)
	check(dataA.Gold == 1000 and dataB.Gold == 1000, "no time to look at the new offer")
	act(b, "unlock")
	check(not state(a).MyLock and state(a).Countdown == nil, "unlocking one side must open both")
	act(a, "cancel")
end)

test("both confirm in the same instant, twice each", function()
	local a, dataA = trader("Ana", 0, { OwnedWeapons = { RustySword = true, KnightBlade = true } })
	local b, dataB = trader("Bia", 5)
	local before = worth(dataA, dataB)
	start(a, b)
	act(a, "offer", "Weapons", "KnightBlade", 1)
	act(a, "offer", "Materials", "IronShard", 10)
	act(b, "offer", "Gold", "", 1000)
	lockBoth(a, b)
	task.wait(COUNTDOWN + 0.1)
	local version = state(a).Version
	for _ = 1, 2 do
		act(a, "confirm", version)
		act(a, "confirm", version)
		act(b, "confirm", version)
	end
	check(dataA.Gold == 2000 and dataB.Gold == 0 and dataB.Materials.IronShard == 20, "one trade")
	check(worth(dataA, dataB) == before, "duplicated")
	-- one player alone never completes it
	local c, dataC = trader("Caio", -5)
	local d = trader("Davi", -8)
	start(c, d)
	act(c, "offer", "Gold", "", 10)
	lockBoth(c, d)
	task.wait(COUNTDOWN + 0.1)
	act(c, "confirm", state(c).Version)
	act(c, "confirm", state(c).Version)
	check(state(c) and dataC.Gold == 1000, "done with one confirmation")
end)

test("what cannot be offered", function()
	local a, dataA = trader("Ana", 0, {
		OwnedWeapons = { RustySword = true, KnightBlade = true, FrostFang = true, FlameEdge = true },
		OwnedArmor = { ClothArmor = true, ChainmailArmor = true },
		OwnedSkins = { EmberSoul = true, FrostWarden = true },
		Equipment = { Weapon = "KnightBlade", Armor = "ChainmailArmor", Skin = "EmberSoul", WeaponSkin = "FlameEdge" },
	})
	local b = trader("Bia", 5, { OwnedWeapons = { RustySword = true, FrostFang = true } })
	start(a, b)
	for what, entry in pairs({
		["an equipped weapon"] = { "Weapons", "KnightBlade" },
		["equipped armor"] = { "Armor", "ChainmailArmor" },
		["the skin worn"] = { "Skins", "EmberSoul" },
		["the weapon whose look is worn"] = { "Weapons", "FlameEdge" },
		["a starter weapon"] = { "Weapons", "RustySword" },
		["starter armor"] = { "Armor", "ClothArmor" },
		["what the other has"] = { "Weapons", "FrostFang" },
		["what he does not own"] = { "Weapons", "CelestialEdge" },
	}) do
		act(a, "offer", entry[1], entry[2], 1)
		check(not offered(a, entry[2]), "offered " .. what)
		check(blocked(a, entry[2]), "the window does not say why not: " .. what)
		task.wait(0.2)
	end
	act(a, "offer", "Materials", "IronShard", 11)
	act(a, "offer", "Materials", "DragonScale", 1)
	act(a, "offer", "Skins", "FrostWarden", 2)
	check(#state(a).Mine.Items == 0, "more than he has")
	act(a, "offer", "Gold", "", 99999)
	check(state(a).Mine.Gold == dataA.Gold, "gold is cut to what he has")
	act(a, "offer", "Skins", "FrostWarden", 1)
	check(offered(a, "FrostWarden") == 1, "a free skin")
end)

test("an item above the receiver's level: his, but not worn", function()
	local a = trader("Ana", 0, { OwnedWeapons = { RustySword = true, CelestialEdge = true } })
	local b, dataB = trader("Bia", 5)
	start(a, b)
	check(state(b).Level == 1, "the window cannot tell his level")
	act(a, "offer", "Weapons", "CelestialEdge", 1)
	finish(a, b)
	check(dataB.OwnedWeapons.CelestialEdge and dataB.Equipment.Weapon == "RustySword", "received")
	send(b, "RequestEquipItem", "Weapons", "CelestialEdge")
	check(dataB.Equipment.Weapon == "RustySword", "equipped at level 1")
end)

test("goods spent, sold or equipped during the trade", function()
	local a, dataA = trader("Ana", 0, { Level = 50, OwnedWeapons = { RustySword = true, KnightBlade = true } })
	local b, dataB = trader("Bia", 5)
	local function again(change)
		act(a, "offer", "Weapons", "KnightBlade", 1)
		act(a, "offer", "Gold", "", 900)
		lockBoth(a, b)
		task.wait(COUNTDOWN + 0.1)
		change()
		local before = worth(dataA, dataB)
		act(a, "confirm", state(a).Version)
		act(b, "confirm", state(b).Version)
		check(worth(dataA, dataB) == before and not dataB.OwnedWeapons.KnightBlade, "traded what was gone")
		check(state(a) and #state(a).Mine.Items == 0 and not state(b).MyLock, "the table was not cleared")
		task.wait(3)
	end
	start(a, b)
	again(function()
		send(a, "RequestEquipItem", "Weapons", "KnightBlade")
	end)
	send(a, "RequestEquipItem", "Weapons", "RustySword")
	again(function()
		dataA.Gold = 100
	end)
	dataA.Gold = 1000
	again(function()
		send(a, "RequestSellItem", "Weapons", "KnightBlade")
	end)
	dataA.OwnedWeapons.KnightBlade = true
	act(a, "offer", "Weapons", "KnightBlade", 1)
	dataB.OwnedWeapons.KnightBlade = true -- found one himself
	act(a, "lock", state(a).Version)
	check(not state(a).MyLock and not offered(a, "KnightBlade"), "locked what the other got meanwhile")
	act(a, "offer", "Gold", "", 900)
	dataA.Gold = 10
	act(a, "lock", state(a).Version)
	check(not state(a).MyLock and state(a).Mine.Gold == 0, "locked what he no longer has")
end)

test("the window hears of a purse that changes during the trade", function()
	local a, dataA = trader("Ana")
	local b = trader("Bia", 5)
	start(a, b)
	act(a, "offer", "Gold", "", 900)
	lockBoth(a, b)
	dataA.Gold = 200
	task.wait(1.5)
	check(state(a).Gold == 200, "still shows " .. state(a).Gold)
	check(state(b).Theirs.Gold <= 200 and not state(b).MyLock, "the other still sees gold that is gone")
	check(told(a, "não é mais válida"), "he is not told why")
	local shown = #sent("TradeEvent")
	task.wait(3)
	check(#sent("TradeEvent") == shown, "the same table is sent again and again")
end)

test("cancelling and walking away", function()
	local a, dataA = trader("Ana")
	local b, dataB = trader("Bia", 5)
	start(a, b)
	act(a, "offer", "Gold", "", 300)
	act(b, "cancel")
	check(state(a) == nil and state(b) == nil and told(a, "cancelou"), "cancel")
	task.wait(5)
	check(start(a, b), "no new trade after a cancelled one")
	check(state(a).Mine.Gold == 0, "the old offer came back")
	act(a, "offer", "Gold", "", 300)
	lockBoth(a, b)
	task.wait(COUNTDOWN + 0.1)
	act(b, "confirm", state(b).Version)
	a.Character.PrimaryPart.CFrame = CFrame.new(100, 3, 0)
	act(a, "confirm", state(a).Version)
	check(state(a) == nil and dataA.Gold == 1000 and dataB.Gold == 1000, "traded from far away")
	task.wait(5)
	a.Character.PrimaryPart.CFrame = CFrame.new(0, 3, 0)
	start(a, b)
	b.Character.PrimaryPart.CFrame = CFrame.new(100, 3, 0)
	task.wait(1.5)
	check(state(a) == nil and told(b, "se afastaram"), "walked away")
	a.Character.PrimaryPart.CFrame = CFrame.new(0, 3, 0)
	ask(a, b)
	check(last(b, "request") == nil or select(2, last(b)) ~= "request", "asked from far away")
end)

test("death, a new body and idling", function()
	local a, b = trader("Ana"), trader("Bia", 5)
	start(a, b)
	a.Character:FindFirstChildOfClass("Humanoid").Health = 0
	task.wait(1.5)
	check(state(b) == nil, "trading with the dead")
	a:LoadCharacter()
	task.wait(5)
	check(a.Character.PrimaryPart:FindFirstChild("TradePrompt"), "no prompt on the new body")
	check(start(a, b), "no trade after respawning")
	task.wait(182)
	check(state(a) == nil and told(a, "inatividade"), "open for ever")
end)

test("leaving in the middle", function()
	local a, dataA = trader("Ana")
	local b, dataB = trader("Bia", 5)
	start(a, b)
	act(a, "offer", "Gold", "", 300)
	lockBoth(a, b)
	task.wait(COUNTDOWN + 0.1)
	act(a, "confirm", state(a).Version)
	leave(a)
	check(state(b) == nil and told(b, "saiu"), "the window stays")
	act(b, "confirm", 2)
	act(a, "confirm", 2)
	act(a, "cancel")
	check(dataA.Gold == 1000 and dataB.Gold == 1000, "traded with somebody who left")
	local c = trader("Caio", 3)
	check(start(c, b), "the one who stayed cannot trade")
	-- while a request is open
	local d = trader("Davi", -3)
	task.wait(5)
	act(c, "cancel")
	task.wait(5)
	ask(d, b)
	leave(d)
	local _, kind = last(b)
	check(kind == "requestClosed", "the popup of somebody who left")
	act(b, "respond", d.UserId, true)
	check(state(b) == nil, "trade with nobody")
end)

test("a save that could not be read", function()
	local a, b = trader("Ana"), trader("Bia", 5)
	local real = PlayerDataService.WillSave
	check(real(a) and real(b), "good saves are refused")
	PlayerDataService.WillSave = function(player)
		return player ~= b
	end
	ask(a, b)
	check(last(b) == nil, "asked somebody who will not be saved")
	ask(b, a)
	check(last(a) == nil, "somebody who will not be saved asked")
	check(told(b, "Seu progresso não carregou"), "he is not told why")
	PlayerDataService.WillSave = real
	task.wait(5)
	check(start(a, b), "no trade with good saves")
end)

test("a save that is not there yet, and no class yet", function()
	local a, b = trader("Ana"), trader("Bia", 5)
	local dataB = PlayerDataService.Get(b)
	PlayerDataService.Release(b) -- as if the store had not answered yet
	ask(a, b)
	check(last(b) == nil, "asked somebody without a save")
	ask(b, a)
	check(last(a) == nil, "somebody without a save asked")
	PlayerDataService.Load(b)
	task.wait(5)
	ask(a, b)
	check(last(b) == nil, "traded before choosing a class")
	PlayerDataService.Get(b).Class = dataB.Class
	task.wait(5)
	check(start(a, b), "no trade once both are ready")
	PlayerDataService.Release(b)
	act(b, "offer", "Gold", "", 5)
	act(a, "offer", "Gold", "", 5)
	act(a, "lock", 1)
	act(b, "lock", 1)
	act(b, "confirm", 1)
	task.wait(2)
	check(PlayerDataService.Get(a).Gold == 1000, "gold sent to nobody")
end)

test("nonsense from a hostile client", function()
	local a, dataA = trader("Ana", 0, { OwnedWeapons = { RustySword = true, KnightBlade = true } })
	local b, dataB = trader("Bia", 5)
	local before = worth(dataA, dataB)
	start(a, b)
	local junk = { 0 / 0, math.huge, -math.huge, -5, 1.5, 1e300, "5", true, {}, a, v3() }
	for _, value in ipairs(junk) do
		act(a, "offer", "Gold", "", value)
		act(a, "offer", "Materials", "IronShard", value)
		act(a, "offer", "Weapons", "KnightBlade", value)
		act(a, "offer", value, "KnightBlade", 1)
		act(a, "offer", "Weapons", value, 1)
		task.wait(1)
		act(a, "lock", value)
		act(a, "confirm", value)
		act(a, "respond", value, value)
		act(a, value, value, value, value)
		task.wait(1)
		check(state(a).Mine.Gold == 0 and #state(a).Mine.Items == 0 and not state(a).MyLock, "accepted " .. tostring(value))
	end
	for _, name in ipairs({ "Rarity", "NameFor", "Equipment", "OwnedWeapons", "Gold " }) do
		act(a, "offer", name, "Common", 1)
		act(a, "offer", "Weapons", name, 1)
	end
	act(a)
	act(a, "offer")
	act(a, "lock")
	act(a, "confirm")
	act(a, "respond")
	check(state(a) and #state(a).Mine.Items == 0, "nonsense offered")
	task.wait(3)
	act(a, "lock", state(a).Version)
	check(not state(a).MyLock and told(a, "vazia"), "locked an empty table")
	for _ = 1, 400 do -- flooding
		act(a, "offer", "Gold", "", 1)
		act(a, "offer", "Gold", "", 2)
	end
	local pushed = #sent("TradeEvent", os.clock() - 0.01)
	check(pushed <= 44, pushed .. " answers to a flood")
	check(worth(dataA, dataB) == before, "goods changed")
	task.wait(3)
	act(a, "cancel")
	check(state(b) == nil, "could not cancel after it")
end)

test("both sides are saved after the swap", function()
	local saved = {}
	local save = PlayerDataService.Save
	PlayerDataService.Save = function(player)
		saved[player] = PlayerDataService.Get(player).Gold
	end
	local a, b = trader("Ana"), trader("Bia", 5)
	start(a, b)
	act(a, "offer", "Gold", "", 300)
	finish(a, b)
	check(saved[a] == 700 and saved[b] == 1300, "saved " .. tostring(saved[a]) .. " and " .. tostring(saved[b]))
	PlayerDataService.Save = save
end)

test("a moved skill travels with its weapon, in both directions", function()
	local a, dataA = trader("Ana", 0, { Level = 50, Gold = 9000, OwnedWeapons = { RustySword = true, KnightBlade = true, DragonFury = true } })
	local b, dataB = trader("Bia", 5, { Class = "Mage", Level = 50, Gold = 9000, OwnedWeapons = { RustySword = true, FlameEdge = true, FrostFang = true, IronSword = true } })
	send(a, "RequestSwapSkill", "KnightBlade", "DragonFury")
	send(b, "RequestSwapSkill", "FlameEdge", "FrostFang")
	local before = worth(dataA, dataB)
	start(a, b)
	act(a, "offer", "Weapons", "KnightBlade", 1)
	act(b, "offer", "Weapons", "FlameEdge", 1)
	act(b, "offer", "Weapons", "IronSword", 1)
	check(skillShown(a, "Mine", "KnightBlade") == "DragonFury" and skillShown(b, "Theirs", "KnightBlade") == "DragonFury", "the skill offered is not shown")
	check(skillShown(b, "Mine", "FlameEdge") == "FrostFang" and skillShown(a, "Theirs", "FlameEdge") == "FrostFang", "the other one")
	check(skillShown(a, "Theirs", "IronSword") == "IronSword", "a weapon with its own skill")
	for _, entry in ipairs(state(a).Inventory) do
		check(entry.Skill == (entry.Category == "Weapons" and WeaponSkills.IdOn(dataA, entry.Id) or nil), "inventory: " .. entry.Id)
	end
	finish(a, b)
	check(dataB.OwnedWeapons.KnightBlade and dataB.WeaponSkills.KnightBlade == "DragonFury" and dataA.WeaponSkills.KnightBlade == nil, "to Bia")
	check(dataA.OwnedWeapons.FlameEdge and dataA.WeaponSkills.FlameEdge == "FrostFang" and dataB.WeaponSkills.FlameEdge == nil, "to Ana")
	check(dataA.WeaponSkills.IronSword == nil and dataB.WeaponSkills.IronSword == nil, "an entry out of nothing")
	check(dataA.WeaponSkills.DragonFury == "KnightBlade" and dataB.WeaponSkills.FrostFang == "FlameEdge", "what stayed")
	check(worth(dataA, dataB) == before, "a skill was lost or copied")
	check(WeaponSkills.On(dataB, "KnightBlade").Name == WeaponSkills.Get("Mage", "DragonFury").Name, "it must be the Mage's now")
	-- found again by its first owner: it is born with its own skill
	dataA.OwnedWeapons.KnightBlade = true
	check(WeaponSkills.IdOn(dataA, "KnightBlade") == "KnightBlade", "an old entry came back")
	send(b, "RequestEquipItem", "Weapons", "KnightBlade")
	check(b.Character:GetAttribute("WeaponSkill") == "DragonFury", "equipped by the new owner")
end)

test("the altar is closed during a trade, for both, and opens after every ending", function()
	local mine = { RustySword = true, KnightBlade = true, DragonFury = true }
	local a, dataA = trader("Ana", 0, { Level = 50, Gold = 90000, OwnedWeapons = mine })
	local b, dataB = trader("Bia", 5, { Level = 50, Gold = 90000, OwnedWeapons = table.clone(mine) })
	dataB.OwnedWeapons.KnightBlade = nil
	local function works(player, data)
		local gold = data.Gold
		send(player, "RequestSwapSkill", "RustySword", "DragonFury")
		return data.Gold < gold
	end
	start(a, b)
	act(a, "offer", "Weapons", "KnightBlade", 1)
	lockBoth(a, b)
	send(a, "RequestSwapSkill", "KnightBlade", "RustySword") -- the switch under the table
	check(next(dataA.WeaponSkills) == nil and not works(a, dataA) and not works(b, dataB), "open during the trade")
	check(state(a).MyLock and told(a, "Termine a troca"), "the trade was disturbed")
	act(b, "cancel")
	check(works(a, dataA) and works(b, dataB), "closed after cancelling")
	task.wait(5)
	start(a, b)
	act(a, "offer", "Gold", "", 5)
	finish(a, b)
	check(works(a, dataA) and works(b, dataB), "closed after a trade")
	task.wait(10)
	start(a, b)
	leave(b)
	check(works(a, dataA), "closed after the other left")
	check(not PlayerDataService.IsTrading(b), "remembered")
end)

test("sold and found again on the table, a weapon is not the same", function()
	local a, dataA = trader("Ana", 0, { Level = 50, Gold = 9000, OwnedWeapons = { RustySword = true, KnightBlade = true, DragonFury = true } })
	local b, dataB = trader("Bia", 5)
	send(a, "RequestSwapSkill", "KnightBlade", "DragonFury")
	start(a, b)
	act(a, "offer", "Weapons", "KnightBlade", 1) -- with the dragon's skill
	act(b, "offer", "Gold", "", 1000)
	lockBoth(a, b)
	task.wait(COUNTDOWN + 0.1)
	send(a, "RequestSellItem", "Weapons", "KnightBlade")
	dataA.OwnedWeapons.KnightBlade = true -- found again in a fight
	check(dataA.OwnedWeapons.KnightBlade and dataA.WeaponSkills.KnightBlade == nil, "found again")
	act(a, "confirm", state(a).Version)
	act(b, "confirm", state(b).Version)
	check(dataB.Gold == 1000 and not dataB.OwnedWeapons.KnightBlade, "Bia was cheated")
	check(not state(b).MyLock and #state(b).Theirs.Items == 0, "the table was not cleared")
	-- and without anybody pressing anything
	act(a, "offer", "Weapons", "KnightBlade", 1)
	dataA.WeaponSkills.KnightBlade = "RustySword"
	task.wait(1.5)
	check(#state(b).Theirs.Items == 0 and told(a, "não é mais válida"), "nobody noticed")
end)

test("second skill, level and refine travel too, and both windows show them", function()
	local a, dataA = trader("Ana", 0, { Level = 50, Gold = 9000, OwnedWeapons = { RustySword = true, KnightBlade = true, DragonFury = true },
		WeaponLevels = { KnightBlade = 14, DragonFury = 5 }, WeaponRefine = { KnightBlade = 3 } })
	local b, dataB = trader("Bia", 5, { Class = "Mage", Level = 50, OwnedWeapons = { RustySword = true, FlameEdge = true },
		WeaponLevels = { FlameEdge = 7, KnightBlade = 40 }, WeaponRefine = { FlameEdge = 1, KnightBlade = 9 }, WeaponSkills = { KnightBlade2 = "SolarBrand2" } }) -- left over from a blade she had once
	send(a, "RequestSwapSkill", "KnightBlade", "DragonFury", true)
	local before = worth(dataA, dataB)
	start(a, b)
	act(a, "offer", "Weapons", "KnightBlade", 1)
	act(b, "offer", "Weapons", "FlameEdge", 1)
	for _, entry in ipairs({ shown(a, "Mine", "KnightBlade"), shown(b, "Theirs", "KnightBlade") }) do
		check(entry.Skill == "KnightBlade" and entry.Skill2 == "DragonFury2" and entry.Level == 14 and entry.Refine == 3, "the window shows " .. tostring(entry.Skill2) .. " " .. tostring(entry.Level) .. " " .. tostring(entry.Refine))
	end
	for _, entry in ipairs(state(b).Inventory) do
		local weapon = entry.Category == "Weapons"
		check((entry.Skill2 ~= nil) == weapon and entry.Level == (weapon and WeaponPower.Level(dataB, entry.Id) or nil) and entry.Refine == (weapon and WeaponPower.Refine(dataB, entry.Id) or nil), "inventory: " .. entry.Id)
	end
	finish(a, b)
	check(WeaponSkills.IdOn(dataB, "KnightBlade", true) == "DragonFury2" and WeaponPower.Level(dataB, "KnightBlade") == 14 and WeaponPower.Refine(dataB, "KnightBlade") == 3, "to Bia")
	check(WeaponPower.Level(dataA, "FlameEdge") == 7 and WeaponPower.Refine(dataA, "FlameEdge") == 1, "to Ana")
	check(dataA.WeaponSkills.KnightBlade2 == nil and dataA.WeaponLevels.KnightBlade == nil and dataA.WeaponRefine.KnightBlade == nil and dataB.WeaponLevels.FlameEdge == nil, "Ana's save remembers")
	check(dataA.WeaponSkills.DragonFury2 == "KnightBlade2" and dataA.WeaponLevels.DragonFury == 5, "what stayed")
	check(worth(dataA, dataB) == before, "something was lost or copied")
	send(b, "RequestEquipItem", "Weapons", "KnightBlade")
	check(b.Character:GetAttribute("WeaponSkill2") == "DragonFury2" and b.Character:GetAttribute("WeaponRefine") == 3, "equipped by the new owner")
end)

test("a weapon that lost its level, refine or second skill is not the one agreed on", function()
	local a, dataA = trader("Ana", 0, { Level = 50, Gold = 90000, Materials = { IronShard = 99 }, OwnedWeapons = { RustySword = true, KnightBlade = true },
		WeaponLevels = { KnightBlade = 14 }, WeaponRefine = { KnightBlade = 3 }, WeaponSkills = { KnightBlade2 = "DragonFury2" } })
	local b = trader("Bia", 5)
	start(a, b)
	for key, change in pairs({ WeaponLevels = { "KnightBlade", 1 }, WeaponRefine = { "KnightBlade", 0 }, WeaponSkills = { "KnightBlade2", nil } }) do
		act(a, "offer", "Weapons", "KnightBlade", 1)
		check(offered(a, "KnightBlade") == 1, "not offered")
		local old = dataA[key][change[1]]
		dataA[key][change[1]] = change[2]
		task.wait(1.5)
		check(#state(b).Theirs.Items == 0, key .. " changed under the table")
		dataA[key][change[1]] = old
	end
	-- the forge is closed meanwhile
	act(a, "offer", "Weapons", "KnightBlade", 1)
	local gold = dataA.Gold
	send(a, "RequestLevelWeapon", "KnightBlade", 1)
	task.wait(0.3)
	send(a, "RequestRefineWeapon", "RustySword")
	send(a, "RequestSwapSkill", "KnightBlade", "RustySword", true)
	check(dataA.Gold == gold and offered(a, "KnightBlade") == 1, "worked on it during the trade")
end)

test("a sold weapon takes everything with it", function()
	local a, dataA = trader("Ana", 0, { Level = 50, Gold = 9000, OwnedWeapons = { RustySword = true, KnightBlade = true },
		WeaponLevels = { KnightBlade = 14 }, WeaponRefine = { KnightBlade = 3 }, WeaponSkills = { KnightBlade = "DragonFury", KnightBlade2 = "DragonFury2" } })
	send(a, "RequestSellItem", "Weapons", "KnightBlade")
	dataA.OwnedWeapons.KnightBlade = true -- found again
	check(WeaponSkills.IdOn(dataA, "KnightBlade") == "KnightBlade" and WeaponSkills.IdOn(dataA, "KnightBlade", true) == "KnightBlade2", "skills")
	check(WeaponPower.Level(dataA, "KnightBlade") == 1 and WeaponPower.Refine(dataA, "KnightBlade") == 0, "level and refine")
end)

return { failed = #failures > 0, summary = passed .. " checks passed, " .. #failures .. " failed" }
