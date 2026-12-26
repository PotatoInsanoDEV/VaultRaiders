-- for gui.mjs: the HUD while playing. --mode "fight" (banner, skill name, loot and combo at once),
-- "slim" (the same after the banner), "skill" (another skill has just arrived), "boss", "awake", "city", "full" (long names, big numbers)
local mode = MODE or "fight"
local city, full = mode == "city", mode == "full"
local body = character(CLASS, CFrame.new(), { AwakenCharge = 63, Weapon = "KnightBlade", WeaponSkill = "KnightBlade" })
client("Main")
client("SkillBar")
client("DungeonHud")
DATA.OwnedWeapons = { RustySword = true, KnightBlade = true }
DATA.OwnedArmor = { ClothArmor = true }
DATA.OwnedSkins = {}
DATA.Equipment = { Weapon = "KnightBlade", Armor = "ClothArmor" }
if full then
	DATA.Gold, DATA.Gems, DATA.Level = 1284950, 12840, 45
end
task.wait(1)
fire("UpdateInventory", DATA)
fire("UpdateHUD", { Health = 96, MaxHealth = 175 })
if city then
	fire("WaveStatus", { Title = "CIDADE DE AURORA", Subtitle = "Escolha um portal ao norte", InCity = true })
elseif mode == "boss" then
	fire("WaveStatus", { Wave = 4, Remaining = 4, Boss = true, Title = "CHEFE! ONDA 4", Subtitle = "Inimigos restantes: 4" })
else
	fire("WaveStatus", { Wave = 7, Remaining = 12, Title = "ONDA 7", Subtitle = "Inimigos restantes: 12" })
end
task.wait(9) -- until everything is painted
if mode == "skill" then
	body:SetAttribute("WeaponSkill", "DragonFury")
	fire("Notify", "Arma nova: " .. module("ItemData").NameFor("DragonFury", CLASS) .. "! (precisa do nível 30)", "loot")
	task.wait(1.4)
	return {}
end
if city then
	fire("Notify", "Equipado: Lâmina do Cavaleiro", "success")
	return {}
end
if mode == "slim" then
	fire("WaveStatus", { Wave = 7, Remaining = 5, Title = "ONDA 7", Subtitle = "Inimigos restantes: 5" })
else
	fire("WaveStatus", { Wave = 8, Remaining = 8, Boss = true, Title = "CHEFE! ONDA 8", Subtitle = "Inimigos restantes: 8" })
end
if mode == "awake" then
	body:SetAttribute("AwakenEnds", workspace:GetServerTimeNow() + 14)
	body:SetAttribute("Awakened", CLASS)
end
for _ = 1, 24 do
	fire("PlayDamageEffect", Vector3.zero, 16, body)
end
for _, text in ipairs({ "Você encontrou: IronShard!", "Você encontrou: MysticDust!", "Você encontrou: IronShard!", "Arma nova: Mangual do Cavaleiro! (precisa do nível 5)", "Você encontrou: DragonScale!" }) do
	fire("Notify", text, "loot")
end
fire("Notify", "Você subiu para o nível 13!", "success")
fire("Notify", module("WeaponSkills").Get(CLASS, "KnightBlade").Name .. "!", "ability")
return {}
