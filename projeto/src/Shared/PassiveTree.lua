-- The passive tree: three branches (Reach, Luck, Damage) of nodes with ranks, and the pure
-- functions that read them. The save keeps only data.Passives = { [nodeId] = rank }.
--
-- Points: one per level after the first and one more on every fifth level. A rank costs one.
-- A node opens when the node in After has AfterRank ranks and Spent points lie in its
-- branch. Vip nodes cost points like the others but work only for VIPs, never count
-- towards Spent and stay out of the way of the capstone.
-- X (-1 to 1, across) and Tier (1 to 6, from the root up) place a node in the drawing.
--
-- The wheel and the capsules do not read any of this: their odds are shown to the players.

local PassiveTree = {}

local rgb = Color3.fromRGB

PassiveTree.Order = { "Reach", "Luck", "Damage" }
PassiveTree.Branches = {
	Reach = { Name = "Alcance", Color = rgb(18, 196, 186), Light = rgb(156, 255, 240) },
	Luck = { Name = "Sorte", Color = rgb(255, 158, 24), Light = rgb(255, 230, 126) },
	Damage = { Name = "Dano", Color = rgb(238, 34, 56), Light = rgb(255, 156, 122) },
}

-- Every total. Kind: "times" starts at 1 and grows, "less" starts at 1 and shrinks,
-- "add" is a share added to Base.
PassiveTree.Totals = {
	{ Key = "SkillReach", Branch = "Reach", Name = "Área dos poderes", Kind = "times" },
	{ Key = "AttackReach", Branch = "Reach", Name = "Alcance do ataque", Kind = "times" },
	{ Key = "Cooldown", Branch = "Reach", Name = "Recarga", Kind = "less" },
	{ Key = "Speed", Branch = "Reach", Name = "Velocidade", Kind = "times" },
	{ Key = "DropLuck", Branch = "Luck", Name = "Chance de armas", Kind = "times" },
	{ Key = "MaterialLuck", Branch = "Luck", Name = "Chance de materiais", Kind = "times" },
	{ Key = "DoubleMaterial", Branch = "Luck", Name = "Material em dobro", Kind = "add", Base = 0 },
	{ Key = "Gold", Branch = "Luck", Name = "Ouro", Kind = "times" },
	{ Key = "XP", Branch = "Luck", Name = "Experiência", Kind = "times" },
	{ Key = "SkillDamage", Branch = "Damage", Name = "Dano dos poderes", Kind = "times" },
	{ Key = "AttackDamage", Branch = "Damage", Name = "Dano do ataque", Kind = "times" },
	{ Key = "CritChance", Branch = "Damage", Name = "Chance crítica", Kind = "add", Base = 0 },
	{ Key = "CritDamage", Branch = "Damage", Name = "Dano crítico", Kind = "add", Base = 1.5 },
	{ Key = "BossDamage", Branch = "Damage", Name = "Dano em chefes", Kind = "times" },
	{ Key = "AwakenedDamage", Branch = "Damage", Name = "Dano desperto", Kind = "times" },
}
local totalOf = {}
for _, total in ipairs(PassiveTree.Totals) do
	totalOf[total.Key] = total
end

-- Capstones and VIP looks: true or false in the totals.
PassiveTree.Flags = { "ThirdEcho", "SecondChance", "FirstBlood", "GoldenTrail", "GoldenGlow" }
PassiveTree.ECHO_REACH = 1.4 -- the third skill in a row, on top of SkillReach
PassiveTree.RESET_PER_POINT = 25 -- gold

local function node(branch, id, name, x, tier, max, after, afterRank, effects, text, more)
	local entry = {
		Id = id, Branch = branch, Name = name, X = x, Tier = tier, Max = max,
		After = after, AfterRank = afterRank, Spent = 0, Effects = effects, Text = text, Icon = id,
	}
	for key, value in pairs(more or {}) do
		entry[key] = value
	end
	return entry
end

-- A node always stands after the one it grows from.
PassiveTree.Nodes = {
	node("Reach", "ReachRoot", "Alcance Desperto", 0, 1, 5, nil, 0, { SkillReach = 0.03 }, "Seus poderes ocupam uma área maior."),
	node("Reach", "ReachStep", "Passo Leve", -1, 1.9, 4, "ReachRoot", 1, { Speed = 0.02 }, "Você corre mais rápido."),
	node("Reach", "ReachWave", "Onda Crescente", 0, 2.15, 4, "ReachRoot", 3, { SkillReach = 0.04 }, "A força dos poderes se espalha ainda mais."),
	node("Reach", "ReachArm", "Braço Longo", 1, 3, 3, "ReachWave", 2, { AttackReach = 0.05 }, "O ataque básico acerta de mais longe."),
	node("Reach", "ReachMind", "Mente Serena", -1, 3, 4, "ReachWave", 2, { Cooldown = 0.02 }, "Os poderes voltam mais cedo."),
	node("Reach", "ReachWind", "Vento Cortante", 1, 4.15, 3, "ReachArm", 2, { AttackReach = 0.05 }, "O vento leva seu golpe até o alvo."),
	node("Reach", "ReachSky", "Horizonte Aberto", 0, 3.95, 3, "ReachWave", 4, { SkillReach = 0.04 }, "Nada fica fora do seu alcance.", { Spent = 12 }),
	node("Reach", "ReachFlow", "Correnteza", -1, 4.15, 2, "ReachMind", 2, { Speed = 0.03 }, "Você desliza pelo campo de batalha."),
	node("Reach", "ReachSea", "Mar sem Fim", 0, 5, 2, "ReachSky", 2, { SkillReach = 0.035, Cooldown = 0.02 }, "Poderes maiores e mais frequentes."),
	node("Reach", "ReachEcho", "Terceiro Eco", 0, 6, 1, "ReachSea", 1, { ThirdEcho = true }, "A cada 3 poderes usados, o terceiro sai 40% maior.", { Spent = 22, Capstone = true }),
	node("Reach", "ReachVipWind", "Vento Real", -1, 5.25, 2, "ReachFlow", 1, { Speed = 0.03 }, "Um vento só seu sopra a favor.", { Vip = true }),
	node("Reach", "ReachVipTrail", "Rastro Dourado", 1, 5.25, 1, "ReachWind", 1, { SkillReach = 0.02, GoldenTrail = true }, "Um rastro de luz dourada segue seus passos.", { Vip = true }),

	node("Luck", "LuckRoot", "Trevo Dourado", 0, 1, 5, nil, 0, { DropLuck = 0.06 }, "Inimigos deixam armas com mais frequência."),
	node("Luck", "LuckPurse", "Bolsa Funda", -1, 1.9, 4, "LuckRoot", 1, { Gold = 0.05 }, "Cada vitória rende mais ouro."),
	node("Luck", "LuckNose", "Faro de Garimpo", 0, 2.15, 4, "LuckRoot", 3, { MaterialLuck = 0.06 }, "Você encontra mais materiais para a forja."),
	node("Luck", "LuckMidas", "Toque de Midas", -1, 3, 3, "LuckNose", 2, { Gold = 0.06 }, "O que você toca vira ouro."),
	node("Luck", "LuckPupil", "Aprendiz Veloz", 1, 3, 4, "LuckNose", 2, { XP = 0.05 }, "Cada luta ensina mais."),
	node("Luck", "LuckChest", "Baú Premiado", -1, 4.15, 3, "LuckMidas", 2, { DropLuck = 0.1 }, "As melhores armas aparecem para você."),
	node("Luck", "LuckStar", "Estrela Guia", 0, 3.95, 3, "LuckNose", 4, { DropLuck = 0.1 }, "Uma estrela aponta o caminho das armas raras.", { Spent = 12 }),
	node("Luck", "LuckMemory", "Memória Viva", 1, 4.15, 2, "LuckPupil", 2, { XP = 0.05 }, "Nenhuma lição se perde."),
	node("Luck", "LuckTwin", "Achado em Dobro", 0, 5, 2, "LuckStar", 2, { DoubleMaterial = 0.1 }, "Chance de cada material vir em dobro."),
	node("Luck", "LuckSecond", "Segunda Chance", 0, 6, 1, "LuckTwin", 1, { SecondChance = true }, "A arma mais rara de cada inimigo é sorteada duas vezes.", { Spent = 22, Capstone = true }),
	node("Luck", "LuckVipTithe", "Dízimo Real", -1, 5.25, 3, "LuckChest", 1, { Gold = 0.05 }, "O tesouro do reino paga sua parte.", { Vip = true }),
	node("Luck", "LuckVipCrown", "Sabedoria Real", 1, 5.25, 3, "LuckMemory", 1, { XP = 0.05 }, "Os mestres da corte treinam você.", { Vip = true }),

	node("Damage", "DamageRoot", "Fúria Interior", 0, 1, 5, nil, 0, { SkillDamage = 0.02, AttackDamage = 0.02 }, "Todo golpe seu machuca mais."),
	node("Damage", "DamageFist", "Golpe Pesado", 1, 1.9, 4, "DamageRoot", 1, { AttackDamage = 0.03 }, "O ataque básico bate mais forte."),
	node("Damage", "DamageEye", "Olho Crítico", 0, 2.15, 4, "DamageRoot", 3, { CritChance = 0.03 }, "Você enxerga o ponto fraco: chance de golpe crítico."),
	node("Damage", "DamageCut", "Corte Cruel", -1, 3, 4, "DamageEye", 2, { CritDamage = 0.05 }, "Os golpes críticos doem ainda mais."),
	node("Damage", "DamageHunter", "Caça-Chefes", 1, 3, 3, "DamageEye", 2, { BossDamage = 0.06 }, "Mais dano contra chefes."),
	node("Damage", "DamageTwin", "Lâminas Gêmeas", -1, 4.15, 3, "DamageCut", 2, { CritChance = 0.02 }, "Duas lâminas, o dobro de pontos fracos."),
	node("Damage", "DamageBurst", "Poder Bruto", 0, 3.95, 3, "DamageEye", 4, { SkillDamage = 0.04 }, "Seus poderes explodem com mais força.", { Spent = 12 }),
	node("Damage", "DamageForm", "Forma Suprema", 1, 4.15, 3, "DamageHunter", 2, { AwakenedDamage = 0.06 }, "Mais dano enquanto você está desperto."),
	node("Damage", "DamageHeart", "Coração de Guerra", 0, 5, 2, "DamageBurst", 2, { SkillDamage = 0.02, AttackDamage = 0.02 }, "A batalha pulsa dentro de você."),
	node("Damage", "DamageBlood", "Primeiro Sangue", 0, 6, 1, "DamageHeart", 1, { FirstBlood = true }, "Seu primeiro golpe em cada inimigo é sempre crítico.", { Spent = 22, Capstone = true }),
	node("Damage", "DamageVipHunt", "Troféu Real", -1, 5.25, 2, "DamageTwin", 1, { BossDamage = 0.03 }, "A coroa premia quem derruba chefes.", { Vip = true }),
	node("Damage", "DamageVipGlow", "Aura de Campeão", 1, 5.25, 1, "DamageForm", 1, { AwakenedDamage = 0.03, GoldenGlow = true }, "Uma luz dourada envolve seu herói.", { Vip = true }),
}

local byId = {}
for _, entry in ipairs(PassiveTree.Nodes) do
	byId[entry.Id] = entry
	local branch = PassiveTree.Branches[entry.Branch]
	if not entry.Vip then
		branch.Cost = (branch.Cost or 0) + entry.Max
	end
end

function PassiveTree.Get(id)
	return type(id) == "string" and byId[id] or nil
end

---------------------------------------------------------------- reading a save
-- { [nodeId] = rank } of what counts in this save. Unknown nodes, broken numbers, ranks
-- above the maximum and nodes without their root are left out.
function PassiveTree.Ranks(data)
	local saved = data and type(data.Passives) == "table" and data.Passives or {}
	local ranks, inBranch = {}, { Reach = 0, Luck = 0, Damage = 0 }
	for id, entry in pairs(byId) do
		local rank = saved[id]
		if type(rank) == "number" and rank >= 1 then -- false for NaN
			ranks[id] = math.min(math.floor(rank), entry.Max)
			if not entry.Vip then
				inBranch[entry.Branch] += ranks[id]
			end
		end
	end
	local changed = true
	while changed do
		changed = false
		for id, entry in pairs(byId) do
			local rank = ranks[id]
			if rank then
				local own = entry.Vip and 0 or rank
				if entry.After and (ranks[entry.After] or 0) < entry.AfterRank or inBranch[entry.Branch] - own < entry.Spent then
					ranks[id] = nil
					inBranch[entry.Branch] -= own
					changed = true
				end
			end
		end
	end
	return ranks, inBranch
end

-- All points earned so far.
function PassiveTree.Points(data)
	local level = data and tonumber(data.Level) or 1
	return math.max(0, level - 1) + level // 5
end

-- Points earned by reaching this level.
function PassiveTree.PointsAt(level)
	return level <= 1 and 0 or level % 5 == 0 and 2 or 1
end

-- Points placed in the tree; with a branch, only what counts towards its requirements.
function PassiveTree.Spent(data, branch)
	local ranks, inBranch = PassiveTree.Ranks(data)
	if branch then
		return inBranch[branch]
	end
	local spent = 0
	for _, rank in pairs(ranks) do
		spent += rank
	end
	return spent
end

function PassiveTree.Free(data)
	return math.max(0, PassiveTree.Points(data) - PassiveTree.Spent(data))
end

-- Gold for taking every point back.
function PassiveTree.ResetCost(data)
	return PassiveTree.Spent(data) * PassiveTree.RESET_PER_POINT
end

-- True, or false and why: "unknown", "vip", "max", "node", "branch" or "points".
function PassiveTree.CanLearn(data, id, vip)
	local entry = PassiveTree.Get(id)
	if not entry then
		return false, "unknown"
	elseif entry.Vip and not vip then
		return false, "vip"
	end
	local ranks, inBranch = PassiveTree.Ranks(data)
	if (ranks[id] or 0) >= entry.Max then
		return false, "max"
	elseif entry.After and (ranks[entry.After] or 0) < entry.AfterRank then
		return false, "node"
	elseif inBranch[entry.Branch] < entry.Spent then
		return false, "branch"
	elseif PassiveTree.Free(data) < 1 then
		return false, "points"
	end
	return true
end

-- Flat table with every total; nil data gives the neutral values.
function PassiveTree.Stats(data, vip)
	local stats = {}
	for _, total in ipairs(PassiveTree.Totals) do
		stats[total.Key] = total.Base or 1
	end
	for _, flag in ipairs(PassiveTree.Flags) do
		stats[flag] = false
	end
	for id, rank in pairs(PassiveTree.Ranks(data)) do
		local entry = byId[id]
		if vip or not entry.Vip then
			for key, amount in pairs(entry.Effects) do
				if amount == true then
					stats[key] = true
				else
					stats[key] += (totalOf[key].Kind == "less" and -amount or amount) * rank
				end
			end
		end
	end
	for _, total in ipairs(PassiveTree.Totals) do
		stats[total.Key] = math.round(stats[total.Key] * 10000) / 10000 -- 0.03 added five times is not 0.15
	end
	return stats
end

---------------------------------------------------------------- using the totals
-- Damage of one hit. hit = { Skill, Boss, Awakened, First (first hit of this player on this
-- monster), Roll (0 to 1) }. Returns the damage and whether it was critical.
function PassiveTree.Damage(stats, amount, hit)
	amount *= hit.Skill and stats.SkillDamage or stats.AttackDamage
	if hit.Boss then
		amount *= stats.BossDamage
	end
	if hit.Awakened then
		amount *= stats.AwakenedDamage
	end
	local critical = stats.FirstBlood and hit.First == true or hit.Roll < stats.CritChance
	if critical then
		amount *= stats.CritDamage
	end
	return math.floor(amount + 0.5), critical
end

-- Size of the skill number `count` since the hero appeared.
function PassiveTree.ReachOf(stats, count)
	return stats.SkillReach * (stats.ThirdEcho and count % 3 == 0 and PassiveTree.ECHO_REACH or 1)
end

-- A copy of a weapon skill with its area and distances `reach` times as large.
function PassiveTree.Enlarge(skill, reach)
	local large = table.clone(skill)
	for _, key in ipairs({ "Radius", "Range", "Width", "Hop", "Taunt" }) do
		large[key] = skill[key] and skill[key] * reach
	end
	return large
end

---------------------------------------------------------------- words
-- 0.035 -> "3,5%"
local function percent(share)
	local tenths = math.round(share * 1000)
	return (tenths % 10 == 0 and tostring(tenths // 10) or tenths // 10 .. "," .. tenths % 10) .. "%"
end

-- The gain of one total, as "+15%" or "-8%".
function PassiveTree.Gain(stats, key)
	local total = totalOf[key]
	local change = stats[key] - (total.Base or 1)
	return (change < 0 and "-" or "+") .. percent(math.abs(change))
end

-- { { Name, Value }, ... } of a node at a rank, in the order of Totals.
function PassiveTree.Describe(id, rank)
	local list = {}
	for _, total in ipairs(PassiveTree.Totals) do
		local amount = byId[id].Effects[total.Key]
		if amount then
			table.insert(list, { Name = total.Name, Value = (total.Kind == "less" and "-" or "+") .. percent(amount * rank) })
		end
	end
	return list
end

return PassiveTree
