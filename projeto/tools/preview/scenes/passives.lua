-- for gui.mjs: the passive tree. --mode "Tree" (default), "New", "Vip" (is one), "Learn" (add --time 0.15,0.4,0.7),
-- "Reset" or "Hud" (only the button, in a fight); a second word is the node to touch.
local mode, touched = table.unpack(string.split(MODE or "Tree", " "))
local player = game:GetService("Players").LocalPlayer
local body = character(CLASS, CFrame.new(), { AwakenCharge = 63 })
local PassiveTree = module("PassiveTree")
DATA.OwnedWeapons, DATA.OwnedArmor, DATA.OwnedSkins = { RustySword = true, KnightBlade = true }, { ClothArmor = true }, {}
DATA.Equipment = { Weapon = "KnightBlade", Armor = "ClothArmor" }
DATA.Level = 38
DATA.Passives = mode ~= "New" and {
	ReachRoot = 5, ReachStep = 1, ReachWave = 2, ReachArm = 1,
	LuckRoot = 5, LuckPurse = 2, LuckNose = 3, LuckPupil = 1,
	DamageRoot = 5, DamageFist = 2, DamageEye = 4, DamageCut = 2, DamageHunter = 3, DamageForm = 1, DamageBurst = 2,
} or nil
if mode == "New" then
	DATA.Level = 6
elseif mode == "Vip" then
	player:SetAttribute("Vip", true)
	DATA.Level = 60
	for id, rank in pairs({ ReachMind = 2, ReachFlow = 1, ReachVipWind = 1, DamageVipGlow = 1, DamageBurst = 3, DamageHeart = 2, DamageFist = 4, DamageBlood = 1 }) do
		DATA.Passives[id] = rank
	end
end
client("Main")
client("SkillBar")
client("DungeonHud")
client("Passives")
task.wait(1)
fire("UpdateInventory", DATA)
if mode == "Hud" then
	fire("WaveStatus", { Wave = 7, Remaining = 12, Title = "ONDA 7", Subtitle = "Inimigos restantes: 12" })
	for _ = 1, 24 do
		fire("PlayDamageEffect", Vector3.zero, 16, body)
	end
	task.wait(6)
	fire("WaveStatus", { Wave = 8, Remaining = 8, Boss = true, Title = "CHEFE! ONDA 8", Subtitle = "Inimigos restantes: 8" })
	for _ = 1, 24 do
		fire("PlayDamageEffect", Vector3.zero, 16, body)
	end
	task.wait(0.6)
	return {}
end
local gui = player.PlayerGui
local function press(button)
	button.Activated:fire()
end
press(gui.PassivesButton:FindFirstChildOfClass("TextButton"))
task.wait(1)
local function find(text)
	for _, object in ipairs(gui.Passives:GetDescendants()) do
		if object:IsA("TextLabel") and object.Text == text and object.Parent:IsA("TextButton") then
			return object.Parent
		end
	end
end
if touched and PassiveTree.Get(touched) then
	local branch = PassiveTree.Branches[PassiveTree.Get(touched).Branch].Name
	for _, object in ipairs(gui.Passives:GetDescendants()) do -- the tab of its branch, on a phone
		if object:IsA("TextLabel") and object.Parent:IsA("TextButton") and string.find(object.Text, "^" .. module("HudKit").upper(branch) .. " %d") then
			press(object.Parent)
		end
	end
	press(gui.Passives:FindFirstChild(touched, true):FindFirstChildOfClass("TextButton"))
end
task.wait(7)
if mode == "Reset" then
	press(find("REINICIAR"))
	task.wait(1)
elseif mode == "Learn" then
	local id = touched or "DamageHeart"
	DATA.Passives = table.clone(DATA.Passives)
	DATA.Passives[id] = (DATA.Passives[id] or 0) + 1
	fire("UpdateInventory", DATA)
	fire("Notify", PassiveTree.Get(id).Name .. "!", "success")
end
return {}
