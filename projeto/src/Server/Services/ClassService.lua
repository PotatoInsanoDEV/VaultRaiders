-- Handles the one-time class pick and serving full player data to the client.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ClassData = require(ReplicatedStorage.Modules.ClassData)
local Remotes = require(ReplicatedStorage.Modules.Remotes)
local PlayerDataService = require(script.Parent.PlayerDataService)
local CombatService = require(script.Parent.CombatService)

local ClassService = {}

Remotes.Get("RequestChooseClass").OnServerEvent:Connect(function(player, className)
	if not ClassData[className] then
		return
	end
	local data = PlayerDataService.Get(player)
	if not data or data.Class then
		return -- class already chosen; permanent choice for v1
	end
	data.Class = className
	Remotes.Get("UpdateInventory"):FireClient(player, data)

	if player.Character then
		CombatService.SetupCharacter(player, player.Character)
	else
		player:LoadCharacter()
	end
end)

Remotes.Get("GetPlayerData").OnServerInvoke = function(player)
	-- Data loads on PlayerAdded; wait briefly in case of race on first join.
	local data = PlayerDataService.Get(player)
	local attempts = 0
	while not data and attempts < 50 do
		task.wait(0.1)
		data = PlayerDataService.Get(player)
		attempts += 1
	end
	return data
end

return ClassService
