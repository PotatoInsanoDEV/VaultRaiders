-- Buying, selling (for half price) and equipping weapons/armor. Only Common weapons are for
-- sale; the good ones come from bosses and events (Shared/LootData).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ItemData = require(ReplicatedStorage.Modules.ItemData)
local ClassData = require(ReplicatedStorage.Modules.ClassData)
local Remotes = require(ReplicatedStorage.Modules.Remotes)
local WeaponSkills = require(ReplicatedStorage.Modules.WeaponSkills)
local BlacksmithService = require(script.Parent.BlacksmithService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local CombatService = require(script.Parent.CombatService)

local ShopService = {}

local ownedKeyByType = {
	Weapons = "OwnedWeapons",
	Armor = "OwnedArmor",
	Skins = "OwnedSkins",
}
local slotByType = { Weapons = "Weapon", Armor = "Armor", Skins = "Skin" }

local function notify(player, text, kind)
	Remotes.Get("Notify"):FireClient(player, text, kind or "info")
end

local function sync(player, data)
	Remotes.Get("UpdateInventory"):FireClient(player, data)
end

local function refreshHealth(player)
	local character = player.Character
	if character then
		CombatService.SetupCharacter(player, character)
	end
end

Remotes.Get("RequestBuyItem").OnServerEvent:Connect(function(player, itemType, itemId)
	local category = ItemData[itemType]
	local item = category and category[itemId]
	local ownedKey = ownedKeyByType[itemType]
	if not item or not ownedKey or item.CraftOnly or itemType == "Weapons" and item.Rarity ~= "Common" then
		return
	end

	local data = PlayerDataService.Get(player)
	if not data then
		return
	end
	if data[ownedKey][itemId] then
		notify(player, "Você já possui este item.", "warning")
		return
	end
	if data.Gold < item.Price then
		notify(player, "Ouro insuficiente.", "warning")
		return
	end

	data.Gold -= item.Price
	data[ownedKey][itemId] = true
	sync(player, data)
	notify(player, "Comprado: " .. item.DisplayName, "success")
end)

Remotes.Get("RequestSellItem").OnServerEvent:Connect(function(player, itemType, itemId)
	local category = ItemData[itemType]
	local item = category and category[itemId]
	local ownedKey = ownedKeyByType[itemType]
	if not item or not ownedKey then
		return
	end

	local data = PlayerDataService.Get(player)
	if not data or not data[ownedKey][itemId] then
		return
	end
	local equipSlot = slotByType[itemType]
	if data.Equipment[equipSlot] == itemId then
		notify(player, "Desequipe o item antes de vendê-lo.", "warning")
		return
	end

	data[ownedKey][itemId] = nil
	if itemType == "Weapons" then
		-- the skills it carried, its levels and its refine go with it
		data.WeaponSkills[WeaponSkills.Key(itemId)] = nil
		data.WeaponSkills[WeaponSkills.Key(itemId, true)] = nil
		BlacksmithService.Forget(data, itemId)
	end
	data.Gold += math.floor(item.Price * 0.5)
	sync(player, data)
	notify(player, "Vendido: " .. item.DisplayName, "info")
end)

local WeaponService = require(script.Parent.WeaponService)

-- "WeaponSkin": show an owned weapon's look without changing the equipped power.
local function toggleWeaponSkin(player, itemId)
	local data = PlayerDataService.Get(player)
	if not data or not ItemData.Weapons[itemId] or not data.OwnedWeapons[itemId] then
		return
	end
	if data.Equipment.WeaponSkin == itemId then
		data.Equipment.WeaponSkin = nil
	else
		data.Equipment.WeaponSkin = itemId
	end
	sync(player, data)
	if player.Character and data.Class then
		task.spawn(WeaponService.Equip, player.Character, data.Class, ClassData[data.Class].Color)
	end
end

Remotes.Get("RequestEquipItem").OnServerEvent:Connect(function(player, itemType, itemId)
	if itemType == "WeaponSkin" then
		toggleWeaponSkin(player, itemId)
		return
	end
	local category = ItemData[itemType]
	local item = category and category[itemId]
	local ownedKey = ownedKeyByType[itemType]
	if not item or not ownedKey then
		return
	end

	local data = PlayerDataService.Get(player)
	if not data or not data[ownedKey][itemId] then
		notify(player, "Você não possui este item.", "warning")
		return
	end

	if item.LevelReq and data.Level < item.LevelReq then
		notify(player, "Precisa do nível " .. item.LevelReq .. " para equipar.", "warning")
		return
	end
	if item.Class and item.Class ~= data.Class then
		return
	end
	local equipSlot = slotByType[itemType]
	data.Equipment[equipSlot] = itemId
	sync(player, data)
	refreshHealth(player)
	notify(player, "Equipado: " .. item.DisplayName, "success")
end)

return ShopService
