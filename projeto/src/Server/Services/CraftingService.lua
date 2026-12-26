-- Spend Gold + materials collected from enemies to craft armour that cannot be
-- bought in the shop. Weapons are not forged: they fall from bosses. This whole layer doesn't exist in
-- Treasure Quest.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RecipeData = require(ReplicatedStorage.Modules.RecipeData)
local ItemData = require(ReplicatedStorage.Modules.ItemData)
local Remotes = require(ReplicatedStorage.Modules.Remotes)
local PlayerDataService = require(script.Parent.PlayerDataService)

local CraftingService = {}

local ownedKeyByType = {
	Weapons = "OwnedWeapons",
	Armor = "OwnedArmor",
}

local function notify(player, text, kind)
	Remotes.Get("Notify"):FireClient(player, text, kind or "info")
end

local function findRecipe(resultId)
	for _, recipe in ipairs(RecipeData) do
		if recipe.Result == resultId then
			return recipe
		end
	end
	return nil
end

Remotes.Get("RequestCraftItem").OnServerEvent:Connect(function(player, resultId)
	local recipe = findRecipe(resultId)
	if not recipe then
		return
	end

	local data = PlayerDataService.Get(player)
	if not data then
		return
	end

	local ownedKey = ownedKeyByType[recipe.ResultType]
	if data[ownedKey][resultId] then
		notify(player, "Você já possui este item.", "warning")
		return
	end

	if data.Gold < recipe.Gold then
		notify(player, "Ouro insuficiente para esta receita.", "warning")
		return
	end
	for materialId, amount in pairs(recipe.Materials) do
		if (data.Materials[materialId] or 0) < amount then
			notify(player, "Materiais insuficientes para esta receita.", "warning")
			return
		end
	end

	data.Gold -= recipe.Gold
	for materialId, amount in pairs(recipe.Materials) do
		data.Materials[materialId] -= amount
	end
	data[ownedKey][resultId] = true

	Remotes.Get("UpdateInventory"):FireClient(player, data)
	notify(player, "Item forjado com sucesso: " .. ItemData.NameFor(resultId, data.Class) .. "!", "success")
end)

return CraftingService
