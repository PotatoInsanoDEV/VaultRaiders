-- Which transformation a hero gets: the class gives the silhouette, the element of the
-- weapon in his hands gives the rest. Common weapons (Steel) keep the first four forms.
--
--   AwakeningForms.Get(class, weaponId) -> { Id, Class, Name, Element, Color, Palette, Tier }
--       weaponId may be nil or unknown (= Steel); Tier 1 Common .. 5 Mythic
--   Palette = { white, light, main, deep, dark, rim }, also usable as an Energy palette
-- The art is in Client/Awakenings (one module per class and one per element).

local ItemData = require(script.Parent.ItemData)
local WeaponSkills = require(script.Parent.WeaponSkills)

local rgb = Color3.fromRGB
local AwakeningForms = {}

AwakeningForms.Tiers = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5 }

-- colours of the four Steel forms, one per class
local FIRST = {
	Warrior = { white = rgb(255, 248, 236), light = rgb(255, 170, 92), main = rgb(255, 34, 26), deep = rgb(142, 4, 24), dark = rgb(16, 5, 9), rim = rgb(255, 78, 48) },
	Mage = { white = rgb(250, 250, 255), light = rgb(122, 232, 255), main = rgb(140, 62, 255), deep = rgb(62, 14, 168), dark = rgb(11, 5, 26), rim = rgb(255, 92, 236) },
	Archer = { white = rgb(250, 255, 240), light = rgb(160, 255, 120), main = rgb(24, 214, 104), deep = rgb(4, 104, 84), dark = rgb(6, 20, 18), rim = rgb(150, 255, 214) },
	Tank = { white = rgb(255, 255, 244), light = rgb(255, 232, 120), main = rgb(255, 166, 14), deep = rgb(190, 74, 8), dark = rgb(34, 15, 8), rim = rgb(255, 246, 196) },
}

local PALETTES = {
	Royal = { white = rgb(246, 251, 255), light = rgb(138, 206, 255), main = rgb(28, 98, 255), deep = rgb(14, 34, 158), dark = rgb(6, 8, 34), rim = rgb(255, 204, 84) }, -- sapphire set in gold
	Blood = { white = rgb(255, 236, 232), light = rgb(255, 104, 122), main = rgb(214, 8, 44), deep = rgb(96, 0, 30), dark = rgb(18, 2, 10), rim = rgb(255, 40, 92) },
	Ice = { white = rgb(250, 255, 255), light = rgb(176, 242, 255), main = rgb(62, 190, 255), deep = rgb(18, 92, 190), dark = rgb(6, 26, 58), rim = rgb(214, 226, 255) },
	Fire = { white = rgb(255, 252, 220), light = rgb(255, 214, 64), main = rgb(255, 104, 12), deep = rgb(196, 30, 6), dark = rgb(38, 8, 6), rim = rgb(255, 62, 22) },
	Storm = { white = rgb(252, 252, 255), light = rgb(178, 200, 255), main = rgb(104, 84, 255), deep = rgb(44, 26, 148), dark = rgb(10, 8, 36), rim = rgb(255, 232, 72) }, -- violet cloud, yellow bolt
	Void = { white = rgb(255, 240, 255), light = rgb(232, 124, 255), main = rgb(162, 28, 246), deep = rgb(58, 6, 104), dark = rgb(8, 2, 18), rim = rgb(255, 48, 178) },
	Sun = { white = rgb(255, 255, 240), light = rgb(255, 226, 84), main = rgb(255, 164, 8), deep = rgb(214, 84, 4), dark = rgb(62, 20, 4), rim = rgb(255, 248, 190) },
	Dragon = { white = rgb(255, 246, 214), light = rgb(255, 192, 52), main = rgb(240, 26, 20), deep = rgb(126, 6, 16), dark = rgb(22, 4, 8), rim = rgb(255, 118, 24) }, -- red scales, gold horns
	Star = { white = rgb(250, 255, 255), light = rgb(150, 255, 238), main = rgb(38, 214, 208), deep = rgb(38, 56, 170), dark = rgb(10, 10, 44), rim = rgb(255, 142, 236) }, -- night sky and aurora
}

local NAMES = {
	Warrior = {
		Steel = "Eclipse Carmesim", Royal = "Soberano do Eclipse Azul", Blood = "Demônio da Lua Rubra", Ice = "Eclipse do Inverno Eterno",
		Fire = "Fênix do Eclipse Ardente", Storm = "Rugido do Eclipse Trovejante", Void = "Devorador do Sol Negro", Sun = "Imperador da Coroa Solar",
		Dragon = "Rei Dragão do Apocalipse", Star = "Leão das Mil Estrelas",
	},
	Mage = {
		Steel = "Singularidade Arcana", Royal = "Singularidade de Safira", Blood = "Arcano da Lua Escarlate", Ice = "Zero Absoluto",
		Fire = "Oráculo da Fênix", Storm = "Olho da Tormenta Violeta", Void = "Horizonte do Nada", Sun = "Aurora da Estrela-Mãe",
		Dragon = "Arquimago da Serpente Rubra", Star = "Coruja do Cosmo Infinito",
	},
	Archer = {
		Steel = "Espírito da Tempestade Verde", Royal = "Asas de Safira Real", Blood = "Revoada da Noite Rubra", Ice = "Espírito da Aurora Gelada",
		Fire = "Asas da Fênix Imortal", Storm = "Falcão do Trovão Celeste", Void = "Asas do Céu Partido", Sun = "Serafim do Zênite",
		Dragon = "Caçador Dracônico Primordial", Star = "Cervo da Constelação Perdida",
	},
	Tank = {
		Steel = "Colosso Solar", Royal = "Colosso do Trono Azul", Blood = "Colosso do Sangue Antigo", Ice = "Gigante da Geleira Eterna",
		Fire = "Golem do Coração em Chamas", Storm = "Titã dos Tambores do Trovão", Void = "Guardião do Fim dos Mundos", Sun = "Colosso do Sol Invicto",
		Dragon = "Fortaleza do Dragão Ancião", Star = "Urso das Galáxias Eternas",
	},
}

local forms = {} -- [class .. "/" .. element]

-- Every element but Steel belongs to one weapon, so its rarity is the tier of the form.
function AwakeningForms.Get(class, weaponId)
	local names = NAMES[class]
	if not names then
		return nil
	end
	local weapon = weaponId and ItemData.Weapons[weaponId]
	local element = weapon and WeaponSkills.ElementOf[weaponId]
	element = element and names[element] and element or "Steel"
	local key = class .. "/" .. element
	if not forms[key] then
		local palette = PALETTES[element] or FIRST[class]
		forms[key] = {
			Id = key, Class = class, Name = names[element], Element = element,
			Palette = palette, Color = palette.main, Tier = element ~= "Steel" and AwakeningForms.Tiers[weapon.Rarity] or 1,
		}
	end
	return forms[key]
end

return AwakeningForms
