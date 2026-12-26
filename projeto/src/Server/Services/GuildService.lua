-- Guilds: create/join/leave, persisted in their own DataStore, with a shared
-- gold bank. A whole social/co-op layer Treasure Quest doesn't have.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Modules.Remotes)
local PlayerDataService = require(script.Parent.PlayerDataService)

local ready, guildStore = pcall(function()
	return DataStoreService:GetDataStore("VaultRaiders_Guilds_v1")
end)
if not ready then
	-- unpublished place: keep guilds in memory for this server only
	local memory = {}
	guildStore = {
		GetAsync = function(_, key) return memory[key] end,
		SetAsync = function(_, key, value) memory[key] = value end,
	}
end

local GuildService = {}

local function notify(player, text, kind)
	Remotes.Get("Notify"):FireClient(player, text, kind or "info")
end

local function normalizeId(name)
	return name:lower():gsub("%s+", "_"):gsub("[^%w_]", "")
end

local function loadGuild(id)
	local ok, result = pcall(function()
		return guildStore:GetAsync(id)
	end)
	if ok then
		return result
	end
	warn("[GuildService] Falha ao carregar guilda", id, result)
	return nil
end

local function saveGuild(id, guildData)
	local ok, err = pcall(function()
		guildStore:SetAsync(id, guildData)
	end)
	if not ok then
		warn("[GuildService] Falha ao salvar guilda", id, err)
	end
end

local function pushUpdateToMembers(guildId, guildData)
	for _, p in ipairs(Players:GetPlayers()) do
		local pData = PlayerDataService.Get(p)
		if pData and pData.GuildId == guildId then
			Remotes.Get("GuildUpdate"):FireClient(p, guildData)
		end
	end
end

Remotes.Get("RequestCreateGuild").OnServerEvent:Connect(function(player, rawName)
	if typeof(rawName) ~= "string" or #rawName < 3 or #rawName > 20 then
		notify(player, "Nome de guilda inválido (3-20 caracteres).", "warning")
		return
	end
	local data = PlayerDataService.Get(player)
	if not data or data.GuildId then
		notify(player, "Você já está em uma guilda.", "warning")
		return
	end

	local id = normalizeId(rawName)
	if #id < 3 then
		notify(player, "Nome de guilda inválido.", "warning")
		return
	end
	if loadGuild(id) then
		notify(player, "Já existe uma guilda com esse nome.", "warning")
		return
	end

	local guildData = {
		Name = rawName,
		OwnerId = player.UserId,
		Members = { player.UserId },
		Bank = 0,
		CreatedAt = os.time(),
	}
	saveGuild(id, guildData)
	data.GuildId = id
	Remotes.Get("UpdateInventory"):FireClient(player, data)
	Remotes.Get("GuildUpdate"):FireClient(player, guildData)
	notify(player, "Guilda '" .. rawName .. "' fundada!", "success")
end)

Remotes.Get("RequestJoinGuild").OnServerEvent:Connect(function(player, rawName)
	local data = PlayerDataService.Get(player)
	if not data or data.GuildId then
		notify(player, "Você já está em uma guilda.", "warning")
		return
	end

	local id = normalizeId(tostring(rawName))
	local guildData = loadGuild(id)
	if not guildData then
		notify(player, "Guilda não encontrada.", "warning")
		return
	end

	if not table.find(guildData.Members, player.UserId) then
		table.insert(guildData.Members, player.UserId)
		saveGuild(id, guildData)
	end

	data.GuildId = id
	Remotes.Get("UpdateInventory"):FireClient(player, data)
	pushUpdateToMembers(id, guildData)
	notify(player, "Você entrou na guilda '" .. guildData.Name .. "'!", "success")
end)

Remotes.Get("RequestLeaveGuild").OnServerEvent:Connect(function(player)
	local data = PlayerDataService.Get(player)
	if not data or not data.GuildId then
		return
	end
	local id = data.GuildId
	local guildData = loadGuild(id)
	if guildData then
		local index = table.find(guildData.Members, player.UserId)
		if index then
			table.remove(guildData.Members, index)
		end
		if guildData.OwnerId == player.UserId and #guildData.Members > 0 then
			guildData.OwnerId = guildData.Members[1]
		end
		saveGuild(id, guildData)
		pushUpdateToMembers(id, guildData)
	end

	data.GuildId = nil
	Remotes.Get("UpdateInventory"):FireClient(player, data)
	Remotes.Get("GuildUpdate"):FireClient(player, nil)
	notify(player, "Você saiu da guilda.", "info")
end)

Remotes.Get("GetGuildData").OnServerInvoke = function(player)
	local data = PlayerDataService.Get(player)
	if not data or not data.GuildId then
		return nil
	end
	return loadGuild(data.GuildId)
end

return GuildService
