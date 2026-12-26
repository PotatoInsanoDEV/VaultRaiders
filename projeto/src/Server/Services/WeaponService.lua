-- Publishes which weapon each hero shows and how refined that one is (Client/Heroes/Arsenal
-- draws it), and which two skills the equipped one gives him.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ItemData = require(ReplicatedStorage.Modules.ItemData)
local WeaponPower = require(ReplicatedStorage.Modules.WeaponPower)
local WeaponSkills = require(ReplicatedStorage.Modules.WeaponSkills)
local PlayerDataService = require(script.Parent.PlayerDataService)

local WeaponService = {}

-- The visual slot shows one owned weapon while another one supplies the power.
function WeaponService.Equip(character)
	local player = Players:GetPlayerFromCharacter(character)
	local data = player and PlayerDataService.Get(player)
	local skin = data and data.Equipment.WeaponSkin
	local shown = data and (skin and data.OwnedWeapons[skin] and skin or data.Equipment.Weapon)
	for name, second in pairs({ WeaponSkill = false, WeaponSkill2 = true }) do
		local skill = data and data.Class and WeaponSkills.On(data, data.Equipment.Weapon, second)
		character:SetAttribute(name, skill and skill.Id or nil)
	end
	shown = ItemData.Weapons[shown] and shown or "RustySword"
	character:SetAttribute("WeaponRefine", data and WeaponPower.Refine(data, shown) or 0)
	character:SetAttribute("Weapon", shown)
end

return WeaponService
