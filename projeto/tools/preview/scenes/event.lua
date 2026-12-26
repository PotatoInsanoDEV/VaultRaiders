-- for gui.mjs: events and drops. --mode "Banner Blood" (or Gold, Astral), "Chip", "Drop <weapon> <status>",
-- "Panel <Event|Vault|Catacombs> [source]". The clock stands inside the event, or 95 s before it for "Chip".
-- A "+" before the mode adds the other interfaces, to see that nothing collides (slow).
local words = MODE or "Chip"
local crowd = string.sub(words, 1, 1) == "+"
local mode, one, two = table.unpack(string.split(crowd and string.sub(words, 2) or words, " "))
local LootData = require(game:GetService("ReplicatedStorage").Modules.LootData)
local player = game:GetService("Players").LocalPlayer
character(CLASS, CFrame.new(), { AwakenCharge = 63 })
DATA.OwnedWeapons = { RustySword = true, KnightBlade = true, FlameEdge = true, SolarBrand = mode ~= "Drop" }
DATA.OwnedArmor, DATA.OwnedSkins = { ClothArmor = true }, {}
DATA.Equipment = { Weapon = "FlameEdge", Armor = "ClothArmor" }
DATA.WeaponSkills, DATA.LootPity = {}, 23
DATA.Passives = { LuckRoot = 1 }
local now = workspace:GetServerTimeNow()
workspace:SetAttribute("EventNextId", mode == "Banner" and one or "Blood")
workspace:SetAttribute("EventNext", now + 95 + 16)
for _, name in ipairs(crowd and { "Main", "SkillBar", "DungeonHud", "Passives", "EventHud" } or { "EventHud" }) do
	client(name)
end
task.wait(1)
fire("UpdateInventory", DATA)
if mode ~= "Banner" and mode ~= "Panel" then
	fire("WaveStatus", { Title = "ONDA 8", Subtitle = "Chefes!", Wave = 8, Remaining = 3, Boss = true })
end
task.wait(16) -- until everything is painted
if mode == "Banner" or mode == "Panel" and one == "Event" then
	local id = mode == "Banner" and one or two or "Blood"
	workspace:SetAttribute("EventEnds", workspace:GetServerTimeNow() + 312)
	workspace:SetAttribute("EventNext", workspace:GetServerTimeNow() + 1032)
	workspace:SetAttribute("EventNextId", LootData.EventAt(table.find(LootData.EventOrder, id) + 1))
	workspace:SetAttribute("EventId", id)
end
if mode == "Panel" then
	task.wait(6) -- the banner goes first
	player:SetAttribute("ShowLoot", one)
	task.wait(0.4)
	if two and one ~= "Event" then
		player.PlayerGui.EventLoot:FindFirstChild("Source" .. one .. two, true).Activated:fire()
	end
	task.wait(4)
elseif mode == "Drop" then
	fire("WeaponDrop", player, one or "SolarBrand", Vector3.zero, two or "equipped")
	task.wait(1.6)
end
return {}
