-- The skill altar: two weapons of the same hero exchange their skills for gold, first with
-- first or second with second. Nothing between the checks and the last write may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ItemData = require(ReplicatedStorage.Modules.ItemData)
local WeaponSkills = require(ReplicatedStorage.Modules.WeaponSkills)
local Remotes = require(ReplicatedStorage.Modules.Remotes)
local PlayerDataService = require(script.Parent.PlayerDataService)
local WeaponService = require(script.Parent.WeaponService)

local SkillAltarService = {}

local function notify(player, text, kind)
	Remotes.Get("Notify"):FireClient(player, text, kind or "info")
end

-- The save keeps only the skills that are not at home.
local function carry(data, weaponId, skillId, second)
	local own = WeaponSkills.Key(weaponId, second)
	data.WeaponSkills[own] = skillId ~= own and skillId or nil
end

-- Reason why the two cannot be exchanged, or nil.
local function refusal(player, data, one, other, second)
	if not data.OwnedWeapons[one] or not data.OwnedWeapons[other] then
		return "Você não possui esta arma."
	end
	if PlayerDataService.IsTrading(player) then
		return "Termine a troca antes de usar o altar."
	end
	for _, id in ipairs({ one, other }) do
		if data.Level < ItemData.Weapons[id].LevelReq then
			return "Precisa do nível " .. ItemData.Weapons[id].LevelReq .. " para usar " .. ItemData.NameFor(id, data.Class) .. " no altar."
		end
	end
	if WeaponSkills.IdOn(data, one, second) == WeaponSkills.IdOn(data, other, second) then
		return "As duas armas têm a mesma habilidade."
	end
	if data.Gold < WeaponSkills.Cost(data, one, other, second) then
		return "Ouro insuficiente."
	end
	return nil
end

Remotes.Get("RequestSwapSkill").OnServerEvent:Connect(function(player, one, other, second)
	if type(one) ~= "string" or type(other) ~= "string" or one == other or second and second ~= true then
		return
	end
	local data = PlayerDataService.Get(player)
	if not data or not data.Class or not ItemData.Weapons[one] or not ItemData.Weapons[other] then
		return
	end
	local reason = refusal(player, data, one, other, second)
	if reason then
		notify(player, reason, "warning")
		return
	end

	local here, there = WeaponSkills.IdOn(data, one, second), WeaponSkills.IdOn(data, other, second)
	data.Gold -= WeaponSkills.Cost(data, one, other, second)
	carry(data, one, there, second)
	carry(data, other, here, second)

	Remotes.Get("UpdateInventory"):FireClient(player, data)
	if player.Character then
		WeaponService.Equip(player.Character)
	end
	-- names the stronger of the two: that is the one the player came for
	local mine, theirs = WeaponSkills.Get(data.Class, here), WeaponSkills.Get(data.Class, there)
	local moved = ItemData.Weapons[mine.Weapon].BaseDamage > ItemData.Weapons[theirs.Weapon].BaseDamage
	local best, holder = moved and mine or theirs, moved and other or one
	notify(player, best.Name .. " agora está em " .. ItemData.NameFor(holder, data.Class) .. "!", "success")
end)

return SkillAltarService
