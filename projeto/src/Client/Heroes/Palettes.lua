-- Colours of every hero look. A palette always has the same keys:
--   main, light, dark   armour plates and their lit / shaded tones
--   under               the suit below the armour
--   cloth, clothDark    scarf, cape, skirts
--   trim                thin metal lines along every plate
--   glow, glowLight     energy: runes, cracks, blade edges (drawn neon)
--   hair, hairTip, hairShade, skin, eye, eyeLight, leather

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ItemData = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("ItemData"))

local rgb = Color3.fromRGB
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)

local Palettes = {}

Palettes.Class = {
	Warrior = { main = rgb(56, 44, 52), light = rgb(104, 88, 98), dark = rgb(28, 21, 27), under = rgb(30, 23, 28), cloth = rgb(196, 30, 44), clothDark = rgb(122, 14, 34),
		trim = rgb(236, 158, 52), glow = rgb(255, 120, 24), glowLight = rgb(255, 214, 96), hair = rgb(236, 230, 240), hairTip = rgb(255, 252, 250), hairShade = rgb(132, 118, 160),
		skin = rgb(246, 200, 172), eye = rgb(196, 52, 20), eyeLight = rgb(255, 190, 70), leather = rgb(96, 56, 40) },
	Mage = { main = rgb(46, 48, 110), light = rgb(84, 92, 176), dark = rgb(26, 24, 66), under = rgb(30, 26, 58), cloth = rgb(92, 60, 196), clothDark = rgb(50, 30, 122),
		trim = rgb(214, 190, 126), glow = rgb(60, 190, 255), glowLight = rgb(190, 246, 255), hair = rgb(112, 96, 214), hairTip = rgb(150, 220, 255), hairShade = rgb(58, 42, 138),
		skin = rgb(250, 210, 188), eye = rgb(40, 80, 220), eyeLight = rgb(120, 236, 255), leather = rgb(72, 52, 96) },
	Archer = { main = rgb(34, 78, 62), light = rgb(66, 128, 92), dark = rgb(18, 44, 40), under = rgb(34, 32, 40), cloth = rgb(38, 132, 84), clothDark = rgb(18, 80, 62),
		trim = rgb(230, 190, 98), glow = rgb(120, 255, 96), glowLight = rgb(226, 255, 170), hair = rgb(244, 198, 96), hairTip = rgb(255, 234, 164), hairShade = rgb(182, 112, 52),
		skin = rgb(244, 198, 164), eye = rgb(24, 128, 76), eyeLight = rgb(170, 255, 130), leather = rgb(122, 76, 48) },
	Tank = { main = rgb(82, 70, 68), light = rgb(144, 126, 118), dark = rgb(44, 35, 37), under = rgb(36, 29, 33), cloth = rgb(78, 52, 128), clothDark = rgb(44, 28, 82),
		trim = rgb(240, 176, 60), glow = rgb(255, 196, 50), glowLight = rgb(255, 244, 176), hair = rgb(112, 60, 40), hairTip = rgb(176, 98, 56), hairShade = rgb(60, 30, 28),
		skin = rgb(206, 146, 108), eye = rgb(150, 92, 16), eyeLight = rgb(255, 216, 110), leather = rgb(100, 62, 42) },
}

-- Skins whose own colours turn muddy when darkened (yellow becomes olive, red becomes
-- pink). armour = the plates, lit = their light side and the shaded hair, cloth, trim, hair.
local TONE = {
	CopperSpark = { armour = rgb(68, 36, 26), lit = rgb(214, 116, 62), cloth = rgb(190, 82, 42), trim = rgb(255, 184, 118) },
	MossDrifter = { armour = rgb(38, 46, 26), cloth = rgb(76, 172, 62), trim = rgb(224, 232, 134) },
	SlateMist = { armour = rgb(50, 43, 47), lit = rgb(158, 154, 168), cloth = rgb(122, 128, 154) },
	EmberSoul = { armour = rgb(72, 28, 18), lit = rgb(248, 92, 28), cloth = rgb(238, 84, 24), trim = rgb(255, 178, 58) },
	RoseThorn = { armour = rgb(66, 20, 36), trim = rgb(255, 146, 168) },
	StormPulse = { trim = rgb(255, 226, 98) },
	BloodEclipse = { armour = rgb(42, 9, 14), cloth = rgb(196, 18, 34), trim = rgb(255, 74, 58), hair = rgb(196, 26, 42) },
	Sunforged = { armour = rgb(88, 40, 20), lit = rgb(236, 118, 34), cloth = rgb(226, 88, 22), trim = rgb(255, 184, 58) },
	ThunderKing = { armour = rgb(16, 34, 56), trim = rgb(255, 214, 92) },
}

local TIER = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5 }
function Palettes.tier(skinId)
	local skin = skinId and ItemData.Skins[skinId]
	return skin and TIER[skin.Rarity] or 0
end

-- Palette of a class wearing a skin (nil = the class's own colours).
function Palettes.get(class, skinId)
	local base = Palettes.Class[class]
	local skin = skinId and ItemData.Skins[skinId]
	if not skin then
		return base
	end
	local p, s = skin.Primary, skin.Secondary
	local tier, tone = Palettes.tier(skinId), TONE[skinId] or {}
	local lit, cloth = tone.lit or p, tone.cloth or p
	-- a dark accent colour cannot glow: fall back to a hot version of the main one
	local bright = math.max(s.R, s.G, s.B) > 0.5 and s or p:Lerp(WHITE, 0.35)
	local result = table.clone(base)
	local armour = tone.armour or p:Lerp(BLACK, 0.7)
	result.main = base.main:Lerp(armour, 0.85)
	result.light = result.main:Lerp(lit, 0.4)
	result.dark = result.main:Lerp(BLACK, 0.5)
	result.under = base.under:Lerp(armour, 0.4)
	result.cloth, result.clothDark = cloth:Lerp(BLACK, 0.18), cloth:Lerp(BLACK, 0.52)
	result.trim = tone.trim or bright:Lerp(p, 0.15)
	result.glow, result.glowLight = p, bright:Lerp(WHITE, 0.25)
	if tier >= 2 then
		result.eye, result.eyeLight = lit:Lerp(BLACK, 0.4), bright
	end
	if tier >= 3 then -- from Epic up the hair transforms too
		result.hair, result.hairTip, result.hairShade = tone.hair or p:Lerp(WHITE, 0.25), bright:Lerp(WHITE, 0.3), lit:Lerp(BLACK, 0.45)
	end
	return result
end

return Palettes
