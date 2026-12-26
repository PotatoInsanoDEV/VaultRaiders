-- Loads/saves per-player progress with DataStoreService.
-- Remember to enable "Studio Access to API Services" in
-- Game Settings > Security, otherwise DataStore calls error out in Studio
-- (this module falls back to in-memory defaults so testing still works).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local STORE_NAME = "VaultRaiders_PlayerData_v1"
-- GetDataStore errors in an unpublished place; keep running with in-memory data
local ready, store = pcall(function()
	return DataStoreService:GetDataStore(STORE_NAME)
end)
if not ready then
	warn("[PlayerDataService] Lugar ainda não publicado: o progresso não será salvo.")
	-- Same calls as a DataStore, but keeps nothing.
	store = {
		GetAsync = function() return nil end,
		SetAsync = function() end,
	}
end

local PlayerDataService = {}
local cache = {} -- [player] = dataTable
local unsaved = {} -- [player] = true when his save could not be read: never write over it
local trading = {} -- [player] = true while his goods are on a trade table
local LOAD_TRIES = 3

local function defaultData()
	return {
		Class = nil,
		Gold = 100,
		Gems = 0,
		Level = 1,
		XP = 0,
		Equipment = { Weapon = "RustySword", Armor = "ClothArmor" },
		OwnedWeapons = { RustySword = true },
		WeaponSkills = {}, -- [WeaponSkills.Key(weaponId, second)] = skillId, only where the altar changed it
		WeaponLevels = {}, -- [weaponId] = 1 to 50 and
		WeaponRefine = {}, -- [weaponId] = 0 to 10, only of weapons the blacksmith worked on
		OwnedArmor = { ClothArmor = true },
		OwnedSkins = {},
		FreeSpinAt = 0, -- os.time() when the next free wheel spin unlocks
		Materials = {},
		GuildId = nil,
		Stats = { Kills = 0, WavesCleared = 0, Deaths = 0, BestWave = 0 },
	}
end

function PlayerDataService.Get(player)
	return cache[player]
end

-- False for a player whose save could not be read: what he gains or gives away is lost when
-- he leaves. Playtests without access to the store go on as usual.
function PlayerDataService.WillSave(player)
	return not unsaved[player] or RunService:IsStudio()
end

-- Set by TradeService: what is on the table must not change under it.
function PlayerDataService.SetTrading(player, state)
	trading[player] = state or nil
end

function PlayerDataService.IsTrading(player)
	return trading[player] == true
end

function PlayerDataService.Load(player)
	local data
	local ok, result
	for try = 1, LOAD_TRIES do
		ok, result = pcall(function()
			return store:GetAsync("Player_" .. player.UserId)
		end)
		if ok or try == LOAD_TRIES or not player.Parent then
			break
		end
		task.wait(try)
	end
	unsaved[player] = not ok or nil
	if ok and result then
		data = result
	else
		if not ok then
			warn("[PlayerDataService] Falha ao carregar dados, usando padrão:", result)
		end
		data = defaultData()
	end
	-- Fill in any new fields added after a player's first save
	local defaults = defaultData()
	for key, value in pairs(defaults) do
		if data[key] == nil then
			data[key] = value
		end
	end
	-- Playtests inside Studio get every skin, to try the effects. Never in the live game.
	if RunService:IsStudio() then
		for id in pairs(require(game:GetService("ReplicatedStorage").Modules.ItemData).Skins) do
			data.OwnedSkins[id] = true
		end
	end
	cache[player] = data
	return data
end

function PlayerDataService.Save(player)
	local data = cache[player]
	if not data or unsaved[player] then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync("Player_" .. player.UserId, data)
	end)
	if not ok then
		warn("[PlayerDataService] Falha ao salvar dados de", player.Name, err)
	end
end

function PlayerDataService.Release(player)
	PlayerDataService.Save(player)
	cache[player], unsaved[player] = nil, nil
end

Players.PlayerAdded:Connect(function(player)
	PlayerDataService.Load(player)
end)

for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(PlayerDataService.Load, player)
end

Players.PlayerRemoving:Connect(function(player)
	PlayerDataService.Release(player)
end)

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		PlayerDataService.Save(player)
	end
end)

return PlayerDataService
