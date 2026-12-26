-- Entry point. Rojo/Studio runs every Script automatically; this one wires
-- up the whole server side in a fixed order so dependencies exist in time.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
require(ReplicatedStorage.Modules.Remotes) -- creates the Remotes folder first

require(script.Parent.World.CityBuilder).Build()
require(script.Parent.World.SpinWheel).Build()
local prizeCorner = workspace:FindFirstChild("PrizeCorner")
if prizeCorner then
	-- the client animates the wheel, so it must never stream out
	prizeCorner.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
end

require(script.Parent.Services.PlayerDataService)
require(script.Parent.Services.CombatService)
require(script.Parent.Services.ClassService)
require(script.Parent.Services.ShopService)
require(script.Parent.Services.CraftingService)
require(script.Parent.Services.SkillAltarService)
require(script.Parent.Services.BlacksmithService)
require(script.Parent.Services.PassiveService)
require(script.Parent.Services.GuildService)
require(script.Parent.Services.SpinService)
require(script.Parent.Services.DungeonService).Start()

print("[VaultRaiders] Servidor inicializado.")
