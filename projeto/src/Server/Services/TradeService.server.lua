-- Player-to-player trading. The server owns every piece of trade state; the client
-- only sends intentions and draws the snapshots it receives.
-- Rule that keeps the swap safe: nothing between the final validation and the last
-- table write may yield.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ItemData = require(ReplicatedStorage.Modules.ItemData)
local WeaponPower = require(ReplicatedStorage.Modules.WeaponPower)
local WeaponSkills = require(ReplicatedStorage.Modules.WeaponSkills)
local Remotes = require(ReplicatedStorage.Modules.Remotes)
local BlacksmithService = require(script.Parent.BlacksmithService)
local PlayerDataService = require(script.Parent.PlayerDataService)

local START_DISTANCE = 16
local MAX_DISTANCE = 40
local REQUEST_SECONDS = 15
local REQUEST_COOLDOWN = 4
local DECLINE_COOLDOWN = 30
local TRADE_COOLDOWN = 8
local IDLE_SECONDS = 180
local COUNTDOWN_SECONDS = 5
local MAX_AMOUNT = 1000000000

local STARTER = { RustySword = true, ClothArmor = true }
local OWNED_KEY = { Weapons = "OwnedWeapons", Armor = "OwnedArmor", Skins = "OwnedSkins" }
local SLOT = { Weapons = "Weapon", Armor = "Armor", Skins = "Skin" }
local CATEGORIES = { "Weapons", "Armor", "Skins", "Materials" }

local folder = ReplicatedStorage:FindFirstChild("TradeRemotes")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "TradeRemotes"
	folder.Parent = ReplicatedStorage
end
local function remote(name)
	local event = folder:FindFirstChild(name) or Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = folder
	return event
end
local action = remote("TradeAction") -- client -> server
local update = remote("TradeEvent") -- server -> client

local sessions = {} -- [player] = session (both players point to the same table)
local requests = {} -- [target] = { From = player, Expires = clock }
local readyAt = {} -- [player] = clock when a new request is allowed
local declined = {} -- [player] = { [targetUserId] = clock }
local buckets = {} -- [player] = { tokens, at }
local leaving = {}
local closing = false

local function notify(player, text, kind)
	Remotes.Get("Notify"):FireClient(player, text, kind or "info")
end

local function allow(player)
	local now = os.clock()
	local bucket = buckets[player]
	if not bucket then
		bucket = { tokens = 20, at = now }
		buckets[player] = bucket
	end
	bucket.tokens = math.min(20, bucket.tokens + (now - bucket.at) * 8)
	bucket.at = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

local function present(player)
	return player.Parent == Players and not leaving[player]
end

-- Goods of a player who will not be saved would come back, or vanish, after he leaves.
local function dataOf(player)
	local data = PlayerDataService.Get(player)
	return data and data.Class and PlayerDataService.WillSave(player) and data
end

local function rootOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart")
end

local function near(a, b, range)
	local ra, rb = rootOf(a), rootOf(b)
	return ra ~= nil and rb ~= nil and (ra.Position - rb.Position).Magnitude <= range
end

---------------------------------------------------------------- item rules

-- Returns nil when `giver` may hand `amount` of this entry to `receiver`, else the reason.
local function blockReason(giver, receiver, category, id, amount)
	if category == "Gold" then
		return (giver.Gold < amount) and "Ouro insuficiente" or nil
	end
	local catalog = ItemData[category]
	if not catalog or not catalog[id] then
		return "Item inválido"
	end
	if category == "Materials" then
		return ((giver.Materials[id] or 0) < amount) and "Quantidade insuficiente" or nil
	end
	local key = OWNED_KEY[category]
	if amount ~= 1 or not giver[key][id] then
		return "Você não possui"
	end
	if STARTER[id] then
		return "Item inicial"
	end
	if giver.Equipment[SLOT[category]] == id then
		return "Equipado"
	end
	if category == "Weapons" and giver.Equipment.WeaponSkin == id then
		return "Em uso como visual"
	end
	if receiver[key][id] then
		return "O outro já possui"
	end
	return nil
end

-- What makes a weapon worth more than its name, and goes with it: its skills, level and refine.
local function traitsOf(giver, id)
	return {
		Skill = WeaponSkills.IdOn(giver, id),
		Skill2 = WeaponSkills.IdOn(giver, id, true),
		Level = WeaponPower.Level(giver, id),
		Refine = WeaponPower.Refine(giver, id),
	}
end

local function markOf(traits)
	return traits.Skill .. " " .. traits.Skill2 .. " " .. traits.Level .. " " .. traits.Refine
end

local function offerValid(giver, receiver, offer)
	if offer.Gold > 0 and blockReason(giver, receiver, "Gold", nil, offer.Gold) then
		return false
	end
	for _, category in ipairs(CATEGORIES) do
		for id, amount in pairs(offer[category]) do
			if blockReason(giver, receiver, category, id, amount) then
				return false
			end
			-- sold and bought again in between, it is no longer the weapon that was agreed on
			if category == "Weapons" and markOf(traitsOf(giver, id)) ~= offer.Carried[id] then
				return false
			end
		end
	end
	return true
end

-- Carried: traits of each offered weapon when it was put on the table
local function newOffer()
	return { Gold = 0, Weapons = {}, Armor = {}, Skins = {}, Materials = {}, Carried = {} }
end

local function isEmpty(offer)
	if offer.Gold > 0 then
		return false
	end
	for _, category in ipairs(CATEGORIES) do
		if next(offer[category]) then
			return false
		end
	end
	return true
end

---------------------------------------------------------------- snapshots

-- Both windows must show what travels with a weapon.
local function entryOf(giver, category, id)
	local entry = category == "Weapons" and traitsOf(giver, id) or {}
	entry.Category, entry.Id = category, id
	return entry
end

local function listOffer(giver, offer)
	local list = {}
	for _, category in ipairs(CATEGORIES) do
		for id, amount in pairs(offer[category]) do
			local entry = entryOf(giver, category, id)
			entry.Amount = amount
			table.insert(list, entry)
		end
	end
	table.sort(list, function(a, b)
		return a.Category .. a.Id < b.Category .. b.Id
	end)
	return list
end

local function listInventory(giver, receiver)
	local list = {}
	for _, category in ipairs(CATEGORIES) do
		for id in pairs(ItemData[category]) do
			local owned
			if category == "Materials" then
				owned = giver.Materials[id] or 0
			else
				owned = giver[OWNED_KEY[category]][id] and 1 or 0
			end
			if owned > 0 then
				local entry = entryOf(giver, category, id)
				entry.Owned = owned
				entry.Blocked = blockReason(giver, receiver, category, id, 1)
				table.insert(list, entry)
			end
		end
	end
	table.sort(list, function(a, b)
		return a.Category .. a.Id < b.Category .. b.Id
	end)
	return list
end

local function other(session, player)
	return session.A == player and session.B or session.A
end

-- Changes when anything the windows show of these two savings does.
local function lookOf(session)
	local a, b = dataOf(session.A), dataOf(session.B)
	if not a or not b then
		return nil
	end
	local parts = { a.Gold, b.Gold }
	for _, list in ipairs({ listInventory(a, b), listInventory(b, a) }) do
		for _, entry in ipairs(list) do
			table.insert(parts, entry.Id .. entry.Owned .. (entry.Skill and markOf(entry) or "") .. (entry.Blocked or ""))
		end
		table.insert(parts, "/")
	end
	return table.concat(parts, " ")
end

local function push(session)
	session.Look = lookOf(session)
	for _, player in ipairs({ session.A, session.B }) do
		local partner = other(session, player)
		local mine, theirs = dataOf(player), dataOf(partner)
		if mine and theirs then
			update:FireClient(player, "state", {
				Partner = partner.DisplayName,
				Version = session.Version,
				Level = mine.Level,
				Gold = mine.Gold,
				Inventory = listInventory(mine, theirs),
				Mine = { Gold = session.Offers[player].Gold, Items = listOffer(mine, session.Offers[player]) },
				Theirs = { Gold = session.Offers[partner].Gold, Items = listOffer(theirs, session.Offers[partner]) },
				MyLock = session.Locked[player] == true,
				TheirLock = session.Locked[partner] == true,
				MyConfirm = session.Confirmed[player] == true,
				TheirConfirm = session.Confirmed[partner] == true,
				Countdown = session.ReadyAt and math.max(0, session.ReadyAt - os.clock()),
			})
		end
	end
end

---------------------------------------------------------------- session lifecycle

local function close(session, message, kind)
	if session.Closed then
		return
	end
	session.Closed = true
	for _, player in ipairs({ session.A, session.B }) do
		sessions[player] = nil
		PlayerDataService.SetTrading(player, false)
		if present(player) then
			update:FireClient(player, "closed")
			notify(player, message, kind or "warning")
		end
	end
end

-- Any change to what is on the table voids every lock and confirmation.
local function invalidate(session)
	session.Version += 1
	session.Locked = {}
	session.Confirmed = {}
	session.ReadyAt = nil
	session.Touched = os.clock()
end

-- Goods spent, sold or equipped meanwhile leave the table at once. Returns true when
-- the player's offer still stands.
local function reviewOffer(session, player)
	local mine, theirs = dataOf(player), dataOf(other(session, player))
	if mine and theirs and offerValid(mine, theirs, session.Offers[player]) then
		return true
	end
	session.Offers[player] = newOffer()
	invalidate(session)
	notify(player, "Sua oferta não é mais válida e foi limpa.", "warning")
	return false
end

local function clearRequest(target)
	if requests[target] then
		requests[target] = nil
		if present(target) then
			update:FireClient(target, "requestClosed")
		end
	end
end

local function canTrade(a, b, range)
	return not closing and a ~= b and present(a) and present(b) and dataOf(a) and dataOf(b)
		and near(a, b, range) and true or false
end

local function sendRequest(from, target)
	if not allow(from) then
		return
	end
	if not canTrade(from, target, START_DISTANCE) then
		if not PlayerDataService.WillSave(from) then
			notify(from, "Seu progresso não carregou. Entre de novo para trocar.", "warning")
		elseif present(from) and dataOf(from) then
			notify(from, target.DisplayName .. " ainda não pode trocar.", "warning")
		end
		return
	end
	if sessions[from] or sessions[target] then
		notify(from, "Alguém já está em uma troca.", "warning")
		return
	end
	local now = os.clock()
	local blocked = declined[from] and declined[from][target.UserId]
	if now < (readyAt[from] or 0) or (blocked and now < blocked) then
		notify(from, "Aguarde um pouco antes de pedir outra troca.", "warning")
		return
	end
	if requests[target] and now < requests[target].Expires then
		notify(from, target.DisplayName .. " já tem um pedido pendente.", "warning")
		return
	end
	for otherTarget, request in pairs(requests) do
		if request.From == from then
			clearRequest(otherTarget)
		end
	end
	readyAt[from] = now + REQUEST_COOLDOWN
	requests[target] = { From = from, Expires = now + REQUEST_SECONDS }
	update:FireClient(target, "request", { From = from.DisplayName, UserId = from.UserId, Seconds = REQUEST_SECONDS })
	notify(from, "Pedido de troca enviado para " .. target.DisplayName .. ".", "info")
end

local function respond(target, userId, accept)
	local request = requests[target]
	if not request or request.From.UserId ~= userId then
		return
	end
	local from = request.From
	clearRequest(target)
	if os.clock() > request.Expires or not present(from) then
		return
	end
	if accept ~= true then
		declined[from] = declined[from] or {}
		declined[from][target.UserId] = os.clock() + DECLINE_COOLDOWN
		notify(from, target.DisplayName .. " recusou a troca.", "warning")
		return
	end
	if sessions[from] or sessions[target] or not canTrade(from, target, START_DISTANCE + 6) then
		notify(target, "Não foi possível iniciar a troca.", "warning")
		return
	end
	-- neither side keeps other pending requests while trading
	clearRequest(from)
	for otherTarget, pending in pairs(requests) do
		if pending.From == from or pending.From == target then
			clearRequest(otherTarget)
		end
	end
	local session = {
		A = from,
		B = target,
		Offers = { [from] = newOffer(), [target] = newOffer() },
		Locked = {},
		Confirmed = {},
		Version = 1,
		Touched = os.clock(),
	}
	sessions[from] = session
	sessions[target] = session
	PlayerDataService.SetTrading(from, true) -- closes the altar and the forge
	PlayerDataService.SetTrading(target, true)
	push(session)
end

local function setOffer(session, player, category, id, amount)
	-- the comparisons also reject NaN and infinities
	if type(amount) ~= "number" or not (amount >= 0 and amount <= MAX_AMOUNT) or amount % 1 ~= 0 then
		return
	end
	local offer = session.Offers[player]
	local mine, theirs = dataOf(player), dataOf(other(session, player))
	if not mine or not theirs then
		return
	end
	if category == "Gold" then
		amount = math.min(amount, math.max(0, mine.Gold))
		if offer.Gold == amount then
			push(session) -- restores the text box after a clamped entry
			return
		end
		offer.Gold = amount
	else
		if not table.find(CATEGORIES, category) or type(id) ~= "string" or not ItemData[category][id] then
			return
		end
		if amount > 0 then
			local reason = blockReason(mine, theirs, category, id, amount)
			if reason then
				notify(player, "Não é possível ofertar: " .. reason .. ".", "warning")
				return
			end
		end
		local value = amount > 0 and amount or nil
		if offer[category][id] == value then
			return
		end
		offer[category][id] = value
		if category == "Weapons" then
			offer.Carried[id] = value and markOf(traitsOf(mine, id))
		end
	end
	invalidate(session)
	push(session)
end

local function lock(session, player, version)
	if version ~= session.Version or session.Locked[player] then
		return
	end
	if isEmpty(session.Offers[session.A]) and isEmpty(session.Offers[session.B]) then
		notify(player, "A troca está vazia.", "warning")
		return
	end
	if not reviewOffer(session, player) then
		push(session)
		return
	end
	session.Locked[player] = true
	session.Touched = os.clock()
	if session.Locked[session.A] and session.Locked[session.B] then
		session.ReadyAt = os.clock() + COUNTDOWN_SECONDS
	end
	push(session)
end

local function transfer(giver, receiver, offer)
	giver.Gold -= offer.Gold
	receiver.Gold += offer.Gold
	for id, amount in pairs(offer.Materials) do
		giver.Materials[id] -= amount
		receiver.Materials[id] = (receiver.Materials[id] or 0) + amount
	end
	for category, key in pairs(OWNED_KEY) do
		for id in pairs(offer[category]) do
			giver[key][id] = nil
			receiver[key][id] = true
			if category == "Weapons" then
				for _, second in ipairs({ false, true }) do
					local place = WeaponSkills.Key(id, second)
					receiver.WeaponSkills[place], giver.WeaponSkills[place] = giver.WeaponSkills[place], nil
				end
				BlacksmithService.Move(giver, receiver, id)
			end
		end
	end
end

local function execute(session)
	local a, b = session.A, session.B
	local dataA, dataB = dataOf(a), dataOf(b)
	if not canTrade(a, b, MAX_DISTANCE) then
		close(session, "Troca cancelada.")
		return
	end
	-- final check against the live data; no yields from here to the last write
	if not offerValid(dataA, dataB, session.Offers[a]) or not offerValid(dataB, dataA, session.Offers[b]) then
		session.Offers[a] = newOffer()
		session.Offers[b] = newOffer()
		invalidate(session)
		push(session)
		notify(a, "Os inventários mudaram. Refaçam as ofertas.", "warning")
		notify(b, "Os inventários mudaram. Refaçam as ofertas.", "warning")
		return
	end
	transfer(dataA, dataB, session.Offers[a])
	transfer(dataB, dataA, session.Offers[b])
	close(session, "Troca concluída!", "success")
	for _, player in ipairs({ a, b }) do
		readyAt[player] = os.clock() + TRADE_COOLDOWN
		Remotes.Get("UpdateInventory"):FireClient(player, PlayerDataService.Get(player))
		-- persist both sides right away; Save yields, so it runs after the swap
		task.spawn(PlayerDataService.Save, player)
	end
end

local function confirm(session, player, version)
	if version ~= session.Version or not session.ReadyAt or os.clock() < session.ReadyAt then
		return
	end
	if not (session.Locked[session.A] and session.Locked[session.B]) then
		return
	end
	session.Confirmed[player] = true
	session.Touched = os.clock()
	if session.Confirmed[session.A] and session.Confirmed[session.B] then
		execute(session)
	else
		push(session)
	end
end

---------------------------------------------------------------- input

action.OnServerEvent:Connect(function(player, kind, a, b, c)
	if closing or not present(player) or not allow(player) then
		return
	end
	if kind == "respond" then
		respond(player, a, b)
		return
	end
	local session = sessions[player]
	if not session then
		return
	end
	if kind == "offer" then
		setOffer(session, player, a, b, c)
	elseif kind == "lock" then
		lock(session, player, a)
	elseif kind == "unlock" then
		if session.Locked[player] then
			invalidate(session)
			push(session)
		end
	elseif kind == "confirm" then
		confirm(session, player, a)
	elseif kind == "cancel" then
		close(session, player.DisplayName .. " cancelou a troca.")
	end
end)

---------------------------------------------------------------- prompts and cleanup

local function addPrompt(owner, character)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root or root:FindFirstChild("TradePrompt") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TradePrompt"
	prompt.ActionText = "Trocar"
	prompt.ObjectText = owner.DisplayName
	prompt.KeyboardKeyCode = Enum.KeyCode.T
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Enabled = #Players:GetPlayers() > 1 -- nobody to trade with when alone
	prompt.Parent = root
	prompt.Triggered:Connect(function(player)
		if player ~= owner then
			sendRequest(player, owner)
		end
	end)
end

local function watch(player)
	player.CharacterAdded:Connect(function(character)
		addPrompt(player, character)
	end)
	if player.Character then
		task.spawn(addPrompt, player, player.Character)
	end
end

Players.PlayerAdded:Connect(watch)
for _, player in ipairs(Players:GetPlayers()) do
	watch(player)
end

Players.PlayerRemoving:Connect(function(player)
	-- flagged before anything else: PlayerDataService is saving this data right now
	leaving[player] = true
	local session = sessions[player]
	if session then
		close(session, "O outro jogador saiu. Troca cancelada.")
	end
	clearRequest(player)
	for target, request in pairs(requests) do
		if request.From == player then
			clearRequest(target)
		end
	end
	readyAt[player] = nil
	declined[player] = nil
	buckets[player] = nil
	task.delay(30, function()
		leaving[player] = nil
	end)
end)

game:BindToClose(function()
	closing = true
end)

task.spawn(function()
	while true do
		task.wait(1)
		local now = os.clock()
		for target, request in pairs(requests) do
			if now > request.Expires then
				clearRequest(target)
			end
		end
		for player, session in pairs(sessions) do
			if player == session.A then
				if not near(session.A, session.B, MAX_DISTANCE) then
					close(session, "Troca cancelada: vocês se afastaram.")
				elseif now - session.Touched > IDLE_SECONDS then
					close(session, "Troca cancelada por inatividade.")
				elseif lookOf(session) ~= session.Look then
					reviewOffer(session, session.A)
					reviewOffer(session, session.B)
					push(session)
				end
			end
		end
	end
end)

local function refreshPrompts()
	local enabled = #Players:GetPlayers() > 1
	for _, other in ipairs(Players:GetPlayers()) do
		local prompt = other.Character and other.Character:FindFirstChild("TradePrompt", true)
		if prompt then
			prompt.Enabled = enabled
		end
	end
end
Players.PlayerAdded:Connect(refreshPrompts)
Players.PlayerRemoving:Connect(function()
	task.defer(refreshPrompts)
end)
