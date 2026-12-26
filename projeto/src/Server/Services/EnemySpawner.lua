-- Spawns one enemy for a dungeon session and shares out what it leaves: gold and
-- experience by damage dealt, materials and weapons (Shared/LootData) by a roll of his own
-- for every player who really took part. The luck of the passives counts everywhere.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EnemyData = require(ReplicatedStorage.Modules.EnemyData)
local ItemData = require(ReplicatedStorage.Modules.ItemData)
local LootData = require(ReplicatedStorage.Modules.LootData)
local WeaponPower = require(ReplicatedStorage.Modules.WeaponPower)
local Remotes = require(ReplicatedStorage.Modules.Remotes)

local EnemyFactory = require(script.Parent.EnemyFactory)
local EnemyAI = require(script.Parent.EnemyAI)
local EventService = require(script.Parent.EventService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local PassiveService = require(script.Parent.PassiveService)
local CombatService = require(script.Parent.CombatService)
local WeaponService = require(script.Parent.WeaponService)

local EnemySpawner = {}

local FAIR_SHARE = 0.4 -- of an equal part of the damage: less than this earns no roll

local function notify(player, text, kind)
	Remotes.Get("Notify"):FireClient(player, text, kind)
end

local function gainLevels(player, pData)
	local need = 40 + (pData.Level - 1) * 25
	while pData.XP >= need do
		pData.XP -= need
		pData.Level += 1
		need = 40 + (pData.Level - 1) * 25
		notify(player, "Você subiu para o nível " .. pData.Level .. "!", "success")
		PassiveService.OnLevel(player)
	end
end

local function rewardGold(player, pData, amount, event)
	pData.Gold += math.max(1, math.floor(amount * PassiveService.Stats(player).Gold * (event and event.Gold or 1) + 0.001))
end

-- What a player keeps of `amount` pieces: some come twice, and an event may double them all.
local function addMaterial(player, pData, id, amount, event)
	local twice, total = PassiveService.Stats(player).DoubleMaterial, 0
	for _ = 1, amount * (event and event.Materials or 1) do
		total += math.random() < twice and 2 or 1
	end
	pData.Materials[id] = (pData.Materials[id] or 0) + total
	return total
end

-- The reward of a wave or dungeon for one player.
function EnemySpawner.Reward(player, pData, reward)
	local event = EventService.Current()
	if (reward.Gold or 0) > 0 then
		rewardGold(player, pData, reward.Gold, event)
	end
	pData.Gems = (pData.Gems or 0) + (reward.Gems or 0)
	for id, amount in pairs(reward.Materials or {}) do
		addMaterial(player, pData, id, amount, event)
	end
end

---------------------------------------------------------------- weapons
-- "3x Escama de Dragão e 8x Pó Místico"
local function listOf(materials)
	local names = {}
	for id, amount in pairs(materials) do
		table.insert(names, amount .. "x " .. ItemData.Materials[id].DisplayName)
	end
	table.sort(names)
	return table.concat(names, " e ")
end

local function giveWeapon(player, pData, id, position)
	local item = ItemData.Weapons[id]
	local name = ItemData.NameFor(id, pData.Class)
	if pData.OwnedWeapons[id] then
		local materials = LootData.Repeated[item.Rarity]
		for material, amount in pairs(materials) do
			pData.Materials[material] = (pData.Materials[material] or 0) + amount
		end
		notify(player, name .. " repetida virou " .. listOf(materials) .. ".", "loot")
		return
	end

	pData.OwnedWeapons[id] = true
	local message, status = "Arma nova: " .. name .. "!", "kept"
	if pData.Level < item.LevelReq then
		status = "level"
		message ..= " (precisa do nível " .. item.LevelReq .. ")"
	elseif WeaponPower.Damage(pData, id) > WeaponPower.Damage(pData, pData.Equipment.Weapon) then
		status = "equipped"
		pData.Equipment.Weapon = id
		message ..= " Equipada."
		if player.Character then
			task.spawn(WeaponService.Equip, player.Character)
		end
	else
		message ..= " Guardada: a sua, já melhorada, bate mais forte."
	end
	notify(player, message, "loot")
	-- everybody sees the light, the finder also gets the big card
	Remotes.Get("WeaponDrop"):FireAllClients(player, id, position, status)
	if item.Rarity == "Mythic" then
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player then
				notify(other, player.DisplayName .. " encontrou uma arma MÍTICA: " .. name .. "!", "loot")
			end
		end
	end
end

local function rollMonster(player, pData, position)
	local id = LootData.Pick(LootData.Odds("Monsters", PassiveService.Stats(player)), math.random())
	if id then
		giveWeapon(player, pData, id, position)
	end
end

-- One victory over a boss, or over all the bosses of a wave. EventBonusAt: server time of
-- the last first victory in an event. LootPity: victories in a row without a new weapon.
local function rollBoss(player, pData, sourceId, position)
	local again = false
	if LootData.Sources[sourceId].Event then
		local now = workspace:GetServerTimeNow()
		again = not LootData.IsFirst(pData.EventBonusAt, now)
		if not again then
			pData.EventBonusAt = now
		end
	end
	local odds = LootData.Odds(sourceId, PassiveService.Stats(player), again)
	local id = LootData.Pick(odds, math.random())
	local missing = LootData.PickNew(odds, pData.OwnedWeapons, math.random())
	if id and not pData.OwnedWeapons[id] then
		pData.LootPity = 0
	elseif missing then -- there is still something new for him here
		local without = type(pData.LootPity) == "number" and pData.LootPity or 0
		if without >= LootData.Pity then
			id, without = missing, -1
		end
		pData.LootPity = without + 1
	end
	if id then
		giveWeapon(player, pData, id, position)
	end
end

---------------------------------------------------------------- after the fight
-- { [player] = share of the damage } of those who took part, and those who really did.
local function sharesOf(damage)
	local total, count = 0, 0
	for _, amount in pairs(damage) do
		total += amount
		count += 1
	end
	local shares, earned = {}, {}
	for player, amount in pairs(total > 0 and damage or {}) do
		shares[player] = amount / total
		earned[player] = amount / total >= FAIR_SHARE / count
	end
	return shares, earned
end

-- `hoard` is nil for common monsters.
local function payout(data, contributions, event, hoard, position)
	local damage = {}
	for _, entry in ipairs(contributions) do
		damage[entry.player] = entry.damage
	end
	local shares, earned = sharesOf(damage)
	local totalGold = math.random(data.GoldReward[1], data.GoldReward[2])
	local touched = {}
	for player, share in pairs(shares) do
		local pData = PlayerDataService.Get(player)
		if pData then
			touched[player] = pData
			local stats = PassiveService.Stats(player)
			rewardGold(player, pData, totalGold * share, event)
			pData.XP += math.max(1, math.floor(data.XPReward * share * stats.XP * (event and event.XP or 1) + 0.001))
			pData.Stats.Kills += 1
			gainLevels(player, pData)
			for id, chance in pairs(earned[player] and data.DropTable or {}) do
				if math.random() < math.min(1, chance * stats.MaterialLuck) then
					for _ = 1, addMaterial(player, pData, id, 1, event) do -- the HUD stacks equal messages
						notify(player, "Você encontrou: " .. ItemData.Materials[id].DisplayName .. "!", "loot")
					end
				end
			end
			if earned[player] and not hoard then
				rollMonster(player, pData, position)
			end
		end
	end

	if hoard then
		for player, amount in pairs(damage) do
			hoard.Damage[player] = (hoard.Damage[player] or 0) + amount
		end
		hoard.Left -= 1
		if hoard.Left == 0 then
			local _, winners = sharesOf(hoard.Damage)
			for player, won in pairs(winners) do
				local pData = won and PlayerDataService.Get(player)
				if pData then
					touched[player] = pData
					rollBoss(player, pData, hoard.Source, position)
				end
			end
		end
	end
	for player, pData in pairs(touched) do
		Remotes.Get("UpdateInventory"):FireClient(player, pData)
	end
end

-- Bosses that guard one weapon together: it falls with the last of `count`. `source` is
-- the table of LootData they roll from, unless an event runs when the first one appears.
function EnemySpawner.Hoard(count, source)
	return { Left = count, Source = source, Damage = {} }
end

-- options: HealthScale, DamageScale, DisplayName, Leash, CanTarget, OnDied, Hoard (bosses)
function EnemySpawner.Spawn(archetypeName, cframe, options)
	local baseData = EnemyData[archetypeName]
	if not baseData then
		warn("[EnemySpawner] Arquétipo de inimigo desconhecido:", archetypeName)
		return nil
	end

	-- the event of the moment stays with the monster for good
	local event = EventService.Current()
	local hoard = baseData.IsBoss and (options.Hoard or EnemySpawner.Hoard(1, "Vault4")) or nil
	if hoard then
		if hoard.Event == nil then
			hoard.Event = event or false
			hoard.Source = event and event.Id or hoard.Source
		end
		event = hoard.Event or nil
	end
	local special = hoard and event

	local data = table.clone(baseData)
	data.Health = math.floor(baseData.Health * (options.HealthScale or 1) * (special and event.Health or 1))
	data.Damage = math.floor(baseData.Damage * (options.DamageScale or 1) * (special and event.Damage or 1))
	data.MoveSpeed = baseData.MoveSpeed * (event and event.Speed or 1)
	data.DisplayName = special and event.Boss or options.DisplayName or baseData.DisplayName
	data.Leash = options.Leash
	data.CanTarget = options.CanTarget

	local model = EnemyFactory.Create(archetypeName, data, cframe)
	if special then
		model:SetAttribute("EventBoss", event.Id) -- Client/EventHud draws the aura
	end

	local died
	died = CombatService.EnemyDied.Event:Connect(function(diedModel, contributions)
		if diedModel == model then
			died:Disconnect()
			local position = model:GetPivot().Position
			options.OnDied(model)
			payout(data, contributions, event, hoard, position)
			model:Destroy()
		end
	end)
	model.AncestryChanged:Connect(function(_, parent)
		if not parent then
			died:Disconnect()
		end
	end)

	EnemyAI.Start(model, data, function(target, enemyData)
		CombatService.EnemyAttack(target, enemyData)
	end)
	return model
end

return EnemySpawner
