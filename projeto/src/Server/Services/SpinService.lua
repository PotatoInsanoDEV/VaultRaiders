-- Server-authoritative wheel spins and gacha summons (in-game gold only).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ItemData = require(ReplicatedStorage.Modules.ItemData)
local SpinData = require(ReplicatedStorage.Modules.SpinData)
local Remotes = require(ReplicatedStorage.Modules.Remotes)
local PlayerDataService = require(script.Parent.PlayerDataService)
local SpinWheel = require(script.Parent.Parent.World.SpinWheel)

local SpinService = {}

local SUMMON_COOLDOWN = 3
local rng = Random.new()
local wheelBusy = false
local readyAt = {} -- [player] = os.clock() when the next request is accepted

local function roll(list)
	local total = 0
	for _, entry in ipairs(list) do
		total += entry.Weight
	end
	local pick = rng:NextNumber() * total
	for index, entry in ipairs(list) do
		pick -= entry.Weight
		if pick < 0 then
			return index, entry
		end
	end
	return #list, list[#list]
end

local function fail(message)
	return { Ok = false, Message = message }
end

-- Shared checks; returns data, or nil plus a failure result
local function validate(player, station)
	local data = PlayerDataService.Get(player)
	if not data then
		return nil, fail("Dados ainda carregando.")
	end
	if os.clock() < (readyAt[player] or 0) then
		return nil, fail("Aguarde um instante.")
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or (root.Position - SpinWheel.Positions[station]).Magnitude > 24 then
		return nil, fail("Chegue mais perto.")
	end
	return data
end

local function syncLater(player, delaySeconds)
	task.delay(delaySeconds, function()
		local data = PlayerDataService.Get(player)
		if data then
			Remotes.Get("UpdateInventory"):FireClient(player, data)
		end
	end)
end

Remotes.Get("GetSpinState").OnServerInvoke = function(player)
	local data = PlayerDataService.Get(player)
	if not data then
		return nil
	end
	return { Gold = data.Gold, FreeIn = math.max(0, data.FreeSpinAt - os.time()), Owned = data.OwnedSkins }
end

Remotes.Get("RequestSpin").OnServerInvoke = function(player)
	local data, failure = validate(player, "Wheel")
	if not data then
		return failure
	end
	if wheelBusy then
		return fail("A roleta está girando. Aguarde.")
	end

	local free = os.time() >= data.FreeSpinAt
	if free then
		data.FreeSpinAt = os.time() + SpinData.FreeSpinSeconds
	elseif data.Gold >= SpinData.WheelCost then
		data.Gold -= SpinData.WheelCost
	else
		return fail("Ouro insuficiente.")
	end

	wheelBusy = true
	readyAt[player] = os.clock() + SpinData.SpinDuration

	local index, prize = roll(SpinData.Wheel)
	-- grant now so leaving mid-spin cannot lose the prize; client is told later
	if prize.Gold then
		data.Gold += prize.Gold
	else
		data.Materials[prize.Material] = (data.Materials[prize.Material] or 0) + prize.Amount
	end

	-- slice i sits under the top pointer when the wheel angle equals its clockwise angle
	local slice = math.pi * 2 / #SpinData.Wheel
	local from = SpinWheel.GetAngle()
	local target = (index - 1) * slice + rng:NextNumber(-0.35, 0.35) * slice
	local to = from + math.pi * 2 * 6 + (target - from) % (math.pi * 2)
	Remotes.Get("WheelSpin"):FireAllClients(from, to, SpinData.SpinDuration)

	task.delay(SpinData.SpinDuration, function()
		SpinWheel.SetAngle(to % (math.pi * 2))
		wheelBusy = false
	end)
	syncLater(player, SpinData.SpinDuration)

	return { Ok = true, Index = index, Duration = SpinData.SpinDuration }
end

Remotes.Get("RequestSummon").OnServerInvoke = function(player)
	local data, failure = validate(player, "Gacha")
	if not data then
		return failure
	end
	if data.Gold < SpinData.GachaCost then
		return fail("Ouro insuficiente.")
	end
	readyAt[player] = os.clock() + SUMMON_COOLDOWN
	data.Gold -= SpinData.GachaCost

	local _, rarity = roll(SpinData.Rarities)
	local pool = SpinData.GachaPool(rarity.Id)
	local skinId = pool[rng:NextInteger(1, #pool)]

	local refund = 0
	if data.OwnedSkins[skinId] then
		refund = rarity.Refund
		data.Gold += refund
	else
		data.OwnedSkins[skinId] = true
	end
	syncLater(player, SUMMON_COOLDOWN - 0.5)

	if rarity.Id == "Legendary" and refund == 0 then
		task.delay(SUMMON_COOLDOWN, function()
			Remotes.Get("Notify"):FireAllClients(player.Name .. " invocou " .. ItemData.Skins[skinId].DisplayName .. "!", "success")
		end)
	end

	return { Ok = true, SkinId = skinId, Refund = refund }
end

Players.PlayerRemoving:Connect(function(player)
	readyAt[player] = nil
end)

return SpinService
