-- for gui.mjs: the blacksmith. --mode "Level" (default), "Refine", "Cap", "Peak", "Poor", or with the
-- answer of a made-up server: "Strike", "Most", "Ignite", "Awaken", "Quick", "Refused"; a second word is the weapon
-- on the anvil, a third one its refine. Draw the blows with --time 0.05,0.2,0.4,0.7
local mode, weapon, refined = table.unpack(string.split(MODE or "Level", " "))
weapon = weapon or "StormCleaver"
local WeaponPower = require(game:GetService("ReplicatedStorage").Modules.WeaponPower)
local remotes = require(game:GetService("ReplicatedStorage").Modules.Remotes)
local refine = tonumber(refined) or mode == "Peak" and 10 or mode == "Awaken" and 6 or 3
character(CLASS, CFrame.new(), { AwakenCharge = 63 })
client("Main")
client("SkillBar")
client("Blacksmith")
DATA.OwnedWeapons = { RustySword = true, SoldierSword = true, KnightBlade = true, FrostFang = true, StormCleaver = true, SolarBrand = true }
DATA.OwnedWeapons[weapon] = true
DATA.OwnedArmor, DATA.OwnedSkins = { ClothArmor = true }, {}
DATA.Equipment = { Weapon = weapon, Armor = "ClothArmor" }
DATA.WeaponLevels = { KnightBlade = 14, FrostFang = 6, SolarBrand = 31 }
DATA.WeaponRefine = { KnightBlade = 2, SolarBrand = 7 }
DATA.WeaponRefine[weapon] = refine
DATA.WeaponLevels[weapon] = (mode == "Cap" or mode == "Peak") and WeaponPower.Cap(refine) or 12
DATA.Materials = { IronShard = 34, MysticDust = 9, DragonScale = 3, VoidCrystal = 1 }
if mode == "Poor" then
	DATA.Gold, DATA.Materials = 60, { IronShard = 2 }
elseif mode == "Ignite" or mode == "Awaken" then
	DATA.Materials = { IronShard = 99, MysticDust = 99, DragonScale = 99, VoidCrystal = 99 }
end
task.wait(1)
fire("UpdateInventory", DATA)
game:GetService("ProximityPromptService").PromptTriggered:fire({ Name = "ForgePrompt" })
task.wait(0.5)
local gui = game:GetService("Players").LocalPlayer.PlayerGui.Blacksmith
local function press(name)
	gui:FindFirstChild(name, true).Activated:fire()
end
local refining = mode == "Refine" or mode == "Ignite" or mode == "Awaken"
if refining then
	press("TabRefine")
end
task.wait(14) -- until everything is painted

-- the rules of the server; answers after 0.06 s, or not at all when the player cannot pay
local sent = {}
local real = remotes.Get
local function fake(answer)
	return { FireServer = function(_, id, times)
		table.insert(sent, tostring(times or "refine"))
		task.delay(0.06, function()
			if mode == "Refused" then
				fire("Notify", "Ouro insuficiente.", "warning", "Blacksmith")
			else
				answer(id, times)
				fire("UpdateInventory", DATA)
			end
		end)
	end }
end
local function level(id, times)
	for _ = 1, times == "max" and 50 or times do
		local now = WeaponPower.Level(DATA, id)
		local cost = WeaponPower.LevelCost(id, now)
		if now >= WeaponPower.Cap(WeaponPower.Refine(DATA, id)) or cost > DATA.Gold then
			break
		end
		DATA.Gold -= cost
		DATA.WeaponLevels[id] = now + 1
	end
end
local function improve(id)
	local gold, materials = WeaponPower.RefineCost(id, WeaponPower.Refine(DATA, id) + 1)
	DATA.Gold -= gold
	for name, amount in pairs(materials) do
		DATA.Materials[name] -= amount
	end
	DATA.WeaponRefine[id] = WeaponPower.Refine(DATA, id) + 1
end
function remotes.Get(name)
	return name == "RequestLevelWeapon" and fake(level) or name == "RequestRefineWeapon" and fake(improve) or real(name)
end

if mode == "Strike" or mode == "Poor" or mode == "Refused" then
	press("One")
elseif mode == "Ignite" or mode == "Awaken" then
	press("RefineNow")
elseif mode == "Most" then
	press("Most")
elseif mode == "Quick" then -- four clicks at once: they all count, one after the other
	for _ = 1, 4 do
		press("One")
	end
	task.wait(1.6)
end
if mode == "Quick" or mode == "Poor" or mode == "Refused" then
	task.wait(0.4)
	print("enviado: " .. table.concat(sent, " ") .. " | nível " .. DATA.WeaponLevels[weapon])
end
return {}
