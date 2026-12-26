-- How a weapon grows at the blacksmith. Two things, kept per weapon in the save:
--   level   data.WeaponLevels[id], 1 to 50: costs gold, each level more than the last
--   refine  data.WeaponRefine[id], 0 to 10: costs gold and materials, never fails; it also
--           strengthens the skill of the weapon and raises the highest level
-- Missing entries mean level 1 and refine 0. Both travel with the weapon in a trade.

local ItemData = require(script.Parent.ItemData)

local WeaponPower = {}

WeaponPower.MaxRefine = 10
WeaponPower.FirstCap = 10 -- highest level without refining
WeaponPower.CapPerRefine = 4

local GOLD = { Common = 25, Rare = 50, Epic = 90, Legendary = 160, Mythic = 260 } -- first level
local GROWTH = 1.12
local BULK = { Common = 1, Rare = 1.25, Epic = 1.5, Legendary = 2, Mythic = 2.5 } -- of the materials
local LEVEL_SHARE, LEVEL_FLAT = 0.04, 0.5
local REFINE_SHARE = 0.08
local SKILL_SHARE = 0.01 -- per level; a refine counts REFINE_SHARE

function WeaponPower.Refine(data, id)
	local value = data.WeaponRefine and data.WeaponRefine[id]
	return type(value) == "number" and math.clamp(math.floor(value), 0, WeaponPower.MaxRefine) or 0
end

function WeaponPower.Cap(refine)
	return WeaponPower.FirstCap + refine * WeaponPower.CapPerRefine
end

function WeaponPower.Level(data, id)
	local value = data.WeaponLevels and data.WeaponLevels[id]
	return type(value) == "number" and math.clamp(math.floor(value), 1, WeaponPower.Cap(WeaponPower.MaxRefine)) or 1
end

-- Damage that a weapon adds, at any level and refine.
function WeaponPower.DamageAt(id, level, refine)
	local item = ItemData.Weapons[id]
	if not item then
		return 0
	end
	local grown = item.BaseDamage * (1 + LEVEL_SHARE * (level - 1)) + LEVEL_FLAT * (level - 1)
	return math.floor(grown * (1 + REFINE_SHARE * refine) + 0.5)
end

function WeaponPower.Damage(data, id)
	return WeaponPower.DamageAt(id, WeaponPower.Level(data, id), WeaponPower.Refine(data, id))
end

-- Multiplies the damage of the skill cast with this weapon.
function WeaponPower.SkillScaleAt(level, refine)
	return 1 + SKILL_SHARE * (level - 1) + REFINE_SHARE * refine
end

function WeaponPower.SkillScale(data, id)
	return WeaponPower.SkillScaleAt(WeaponPower.Level(data, id), WeaponPower.Refine(data, id))
end

-- Gold to leave `level`.
function WeaponPower.LevelCost(id, level)
	local gold = GOLD[ItemData.Weapons[id].Rarity] * GROWTH ^ (level - 1)
	return math.floor(gold / 5 + 0.5) * 5
end

-- Gold and materials to reach refine `goal` (1 to 10).
function WeaponPower.RefineCost(id, goal)
	local rarity = ItemData.Weapons[id].Rarity
	local bulk = BULK[rarity]
	local materials = { IronShard = math.ceil((1 + goal) * bulk) }
	if goal >= 3 then
		materials.MysticDust = math.ceil((goal - 1) * bulk)
	end
	if goal >= 6 then
		materials.DragonScale = math.ceil((goal - 5) * bulk)
	end
	if goal >= 9 then
		materials.VoidCrystal = math.ceil((goal - 8) * bulk)
	end
	return GOLD[rarity] * 3 * goal, materials
end

-- "Lâmina do Cavaleiro +3"
function WeaponPower.Title(data, id)
	local refine = WeaponPower.Refine(data, id)
	local name = ItemData.NameFor(id, data.Class)
	return refine > 0 and name .. " +" .. refine or name
end

return WeaponPower
