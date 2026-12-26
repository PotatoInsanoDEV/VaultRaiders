-- One hero in the game with his weapon's aura: CLASS=Tank WEAPON=DragonFury SKIN=StarEater
-- MODE=idle (default: front, side, back, the game camera) or a move: Attack1, SkillSlam ... (its trail at four moments)
local v3 = Vector3.new
local floor = Instance.new("Part")
floor.Size, floor.CFrame, floor.Anchored, floor.Color = v3(120, 1, 120), CFrame.new(0, -0.5, 0), true, Color3.fromRGB(104, 108, 134)
floor.Material = Enum.Material.Slate
floor.Parent = workspace
local class, move = CLASS or "Warrior", MODE or "idle"
local hero = character(class, CFrame.new(0, 0, 0), { Class = class, Weapon = WEAPON or "DragonFury", Skin = SKIN })
client("HeroDresser")
client("HeroAnimator")
client("WeaponGlow")
local WeaponAura = module("WeaponAura")
local waited = 0
repeat
	waited += task.wait()
	local look = hero:FindFirstChild("HeroLook")
until look and WeaponAura.of(look:FindFirstChild("ClassWeapon")) and look:FindFirstChild("WeaponAura") or waited > 40
task.wait(0.8)
local to = v3(0, 4.2, 0)
if move == "idle" then
	return { shots = {
		{ from = v3(-5, 5.5, -17), to = to, fov = 42 }, { from = v3(17, 5, -4), to = to, fov = 42, time = 0.3 },
		{ from = v3(4, 7, 17), to = to, fov = 42, time = 0.6 }, { from = v3(3, 13, 30), to = to, fov = 50, time = 0.9 },
	} }
end
hero:SetAttribute("Action", move)
hero:SetAttribute("ActionSeq", 1)
local contact = string.find(move, "^Attack") and 0.17 or ({ Warrior = 0.36, Mage = 0.52, Archer = 0.47, Tank = 0.3 })[class]
local shots = {}
for i, late in ipairs({ -0.07, -0.02, 0.03, 0.1 }) do
	shots[i] = { from = FRONT == "back" and v3(6, 9, 20) or v3(-8, 7, -18), to = to, fov = 50, time = contact + late }
end
return { shots = shots }
