-- for gui.mjs: HeroArt portraits, --class Mage --mode "<view> <skins> <weapons>"
-- view: full, head or spin (the first skin from 8 sides); skins and weapons: a,b,c or all ("none" = plain)
local SKINS = "CopperSpark,MossDrifter,SlateMist,EmberSoul,TideCaller,RoseThorn,FrostWarden,StormPulse,BloodEclipse,AstralNova,Sunforged,StarEater,ThunderKing"
local WEAPONS = "RustySword,IronSword,SoldierSword,KnightBlade,RedcliffSword,FrostFang,FlameEdge,StormCleaver,VoidReaper,SolarBrand,DragonFury,CelestialEdge"
local Kit, HeroArt = module("HudKit"), module("HeroArt")
local gui = Kit.make("ScreenGui", game:GetService("Players").LocalPlayer.PlayerGui, { IgnoreGuiInset = true })
local view, skins, weapons = table.unpack(string.split(MODE or "full", " "))
skins = string.split((skins or "all") == "all" and SKINS or skins, ",")
weapons = string.split(weapons == "all" and WEAPONS or weapons or "KnightBlade", ",")
local list = {}
for _, skin in ipairs(view == "spin" and table.create(8, skins[1]) or skins) do
	for _, weapon in ipairs(weapons) do
		table.insert(list, { skin, weapon })
	end
end
local columns = #list > 8 and math.ceil(#list / 2) or #list
local rows = math.ceil(#list / columns)
local pending = #list
for i, entry in ipairs(list) do
	local cell = Kit.make("Frame", gui, {
		Position = UDim2.fromScale((i - 1) % columns / columns, (i - 1) // columns / rows), Size = UDim2.fromScale(1 / columns, 1 / rows),
		BackgroundColor3 = i % 2 == 0 and Color3.fromRGB(38, 28, 32) or Color3.fromRGB(92, 84, 96), ClipsDescendants = true,
	})
	local orbit = HeroArt.portrait(cell, CLASS, view == "head", entry[1] ~= "none" and entry[1] or nil, entry[2] ~= "none" and entry[2] or nil, function()
		pending -= 1
	end)
	if view == "spin" then
		orbit(i * 45 - 45)
	end
	Kit.label(cell, { Position = UDim2.fromOffset(4, 2), Size = UDim2.new(1, -8, 0, 16), TextSize = 13, Text = #weapons > 1 and entry[2] or entry[1] })
end
while pending > 0 do
	task.wait(0.1)
end
return {}
