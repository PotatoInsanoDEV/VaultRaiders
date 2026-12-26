-- for gui.mjs: skill cards of CLASS, large and compact
local Kit = module("HudKit")
local SkillCard = module("SkillCard")
local WeaponSkills = module("WeaponSkills")
local gui = Kit.make("ScreenGui", game:GetService("Players").LocalPlayer.PlayerGui, { IgnoreGuiInset = true })
local x, y = 12, 12
for i, id in ipairs({ "CelestialEdge", "DragonFury", "FrostFang" }) do
	local skill = WeaponSkills.Get(CLASS, id)
	local card = SkillCard.new(gui, skill, { Position = UDim2.fromOffset(x, y), Width = i == 3 and 300 or nil })
	x += card.Size.X.Offset + 16
end
for i, id in ipairs({ "RustySword", "KnightBlade", "FlameEdge", "StormCleaver", "VoidReaper", "SolarBrand" }) do
	SkillCard.new(gui, WeaponSkills.Get(CLASS, id), { Compact = true, Position = UDim2.fromOffset(12 + (i - 1) % 3 * 316, 270 + (i - 1) // 3 * 84) })
end
task.wait(tonumber(MODE or 20))
return {}
