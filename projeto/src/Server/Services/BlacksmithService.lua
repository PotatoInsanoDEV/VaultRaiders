-- The blacksmith: levels a weapon for gold and refines it for gold and materials, by the
-- rules of Shared/WeaponPower. Nothing between the checks and the last write may yield.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ItemData = require(ReplicatedStorage.Modules.ItemData)
local Remotes = require(ReplicatedStorage.Modules.Remotes)
local WeaponPower = require(ReplicatedStorage.Modules.WeaponPower)
local PlayerDataService = require(script.Parent.PlayerDataService)

local BlacksmithService = {}

local BURST, PER_SECOND = 10, 8 -- requests

local buckets = {} -- [player] = { tokens, at }

-- The last word tells the window that this one answers its order.
local function notify(player, text, kind)
	Remotes.Get("Notify"):FireClient(player, text, kind, "Blacksmith")
end

-- How many levels an order is for: "max" or a whole number. Nil for anything else.
local function mostOf(times)
	if times == "max" then
		return math.huge
	end
	return type(times) == "number" and times >= 1 and times <= WeaponPower.Cap(WeaponPower.MaxRefine) and times % 1 == 0 and times or nil
end

local function allow(player)
	local now = os.clock()
	local bucket = buckets[player] or { tokens = BURST, at = now }
	buckets[player] = bucket
	bucket.tokens = math.min(BURST, bucket.tokens + (now - bucket.at) * PER_SECOND)
	bucket.at = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

-- The save of a player who may work on this weapon now, or nil after telling him why not.
local function customer(player, id)
	if type(id) ~= "string" or not ItemData.Weapons[id] or not allow(player) then
		return nil
	end
	local data = PlayerDataService.Get(player)
	if not data or not data.Class then
		return nil
	end
	if not data.OwnedWeapons[id] then
		notify(player, "Você não possui esta arma.", "warning")
		return nil
	end
	if PlayerDataService.IsTrading(player) then -- weapon and gold may be on the table
		notify(player, "Termine a troca antes de usar o ferreiro.", "warning")
		return nil
	end
	return data
end

-- Old saves do not have these tables.
local function write(data, key, id, value)
	data[key] = data[key] or {}
	data[key][id] = value
end

-- After the change: the look in the hand first, then the save the window animates. No words:
-- on a phone they would cover the window that shows it all.
local function deliver(player, data)
	local character = player.Character
	if character then
		character:SetAttribute("WeaponRefine", WeaponPower.Refine(data, character:GetAttribute("Weapon")))
	end
	Remotes.Get("UpdateInventory"):FireClient(player, data)
end

-- times: a whole number, or "max". Never more than that, fewer when gold or refine end sooner.
Remotes.Get("RequestLevelWeapon").OnServerEvent:Connect(function(player, id, times)
	local most = mostOf(times)
	local data = most and customer(player, id)
	if not data then
		return
	end
	local refine, level = WeaponPower.Refine(data, id), WeaponPower.Level(data, id)
	local cap = WeaponPower.Cap(refine)
	if level >= cap then
		notify(player, refine < WeaponPower.MaxRefine and "Nível máximo deste refino. Refine a arma para continuar."
			or "Esta arma já está no nível máximo.", "warning")
		return
	end

	local goal, price = level, 0
	while goal < cap and goal - level < most do
		local cost = WeaponPower.LevelCost(id, goal)
		if not (data.Gold >= price + cost) then
			break
		end
		price += cost
		goal += 1
	end
	if goal == level then
		notify(player, "Ouro insuficiente. O próximo nível custa " .. WeaponPower.LevelCost(id, level) .. ".", "warning")
		return
	end

	data.Gold -= price
	write(data, "WeaponLevels", id, goal)
	deliver(player, data)
end)

Remotes.Get("RequestRefineWeapon").OnServerEvent:Connect(function(player, id)
	local data = customer(player, id)
	if not data then
		return
	end
	local goal = WeaponPower.Refine(data, id) + 1
	if goal > WeaponPower.MaxRefine then
		notify(player, "Esta arma já está no refino máximo.", "warning")
		return
	end
	local gold, materials = WeaponPower.RefineCost(id, goal)
	local missing = {}
	for name, amount in pairs(materials) do
		local has = data.Materials[name] or 0
		if not (has >= amount) then
			table.insert(missing, amount - has .. "x " .. ItemData.Materials[name].DisplayName)
		end
	end
	if #missing > 0 then
		table.sort(missing)
		notify(player, "Faltam materiais: " .. table.concat(missing, ", ") .. ".", "warning")
		return
	end
	if not (data.Gold >= gold) then
		notify(player, "Ouro insuficiente. Este refino custa " .. gold .. ".", "warning")
		return
	end

	data.Gold -= gold
	for name, amount in pairs(materials) do
		data.Materials[name] -= amount
	end
	write(data, "WeaponRefine", id, goal)
	deliver(player, data)
end)

-- A weapon that was sold: found again, it starts from the beginning.
function BlacksmithService.Forget(data, id)
	write(data, "WeaponLevels", id, nil)
	write(data, "WeaponRefine", id, nil)
end

-- A weapon that changes hands takes its level and refine along. `to` must not own it yet.
function BlacksmithService.Move(from, to, id)
	local level, refine = from.WeaponLevels and from.WeaponLevels[id], from.WeaponRefine and from.WeaponRefine[id]
	BlacksmithService.Forget(from, id)
	write(to, "WeaponLevels", id, level)
	write(to, "WeaponRefine", id, refine)
end

Players.PlayerRemoving:Connect(function(player)
	buckets[player] = nil
end)

return BlacksmithService
