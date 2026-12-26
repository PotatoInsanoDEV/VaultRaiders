-- The passive tree on the real PassiveService and VipService (run by ../passives.mjs).
local Services = game:GetService("ServerScriptService").Server.Services
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Market = game:GetService("MarketplaceService")
local Tree = require(ReplicatedStorage.Modules.PassiveTree)
local VipData = require(ReplicatedStorage.Modules.VipData)
local PlayerDataService = require(Services.PlayerDataService)
local VipService = require(Services.VipService)
local PassiveService = require(Services.PassiveService)

local passed, failures = 0, {}
local current
local function check(ok, message)
	if ok then
		passed += 1
	else
		table.insert(failures, message)
		say("  FAIL  " .. current .. ": " .. message)
	end
end
local function near(a, b)
	return math.abs(a - b) < 0.0001
end

local function newcomer(name, level, more)
	local player = join(name)
	local data = PlayerDataService.Get(player)
	data.Class, data.Gold, data.Level = "Warrior", 10000, level or 1
	for key, value in pairs(more or {}) do
		data[key] = value
	end
	player:LoadCharacter()
	task.wait(0.3)
	return player, data
end
local function learn(player, id, times)
	for _ = 1, times or 1 do
		send(player, "RequestLearnPassive", id)
		task.wait(0.12)
	end
end
local function rank(data, id)
	return data.Passives and data.Passives[id] or 0
end
local function told(player, text, from)
	for _, message in ipairs(sent("Notify", from)) do
		if message.to == player and string.find(message.args[1], text, 1, true) then
			return true
		end
	end
	return false
end
-- learns a whole branch, root first; returns the points used
local function fill(player, data, branch)
	local before = Tree.Spent(data)
	for _ = 1, 3 do -- requirements by points need more than one round
		for _, node in ipairs(Tree.Nodes) do
			if node.Branch == branch then
				while Tree.CanLearn(data, node.Id, VipService.IsVip(player)) do
					learn(player, node.Id)
				end
			end
		end
	end
	return Tree.Spent(data) - before
end

local tests = {}

function tests.The_tree_is_sound()
	local seen, count, vips = {}, {}, {}
	for _, node in ipairs(Tree.Nodes) do
		check(not seen[node.Id], node.Id .. " appears twice")
		seen[node.Id] = node
		count[node.Branch] = (count[node.Branch] or 0) + 1
		vips[node.Branch] = (vips[node.Branch] or 0) + (node.Vip and 1 or 0)
		check(node.Max >= 1 and node.Max <= 5, node.Id .. " has " .. node.Max .. " ranks")
		if node.After then
			local before = seen[node.After]
			check(before and before.Branch == node.Branch and before.Max >= node.AfterRank and not before.Vip, node.Id .. " grows from a bad node")
		end
		for key, amount in pairs(node.Effects) do
			check(Tree.Stats(nil)[key] ~= nil, node.Id .. " changes unknown " .. key)
			check(amount == true or amount > 0, node.Id .. " has an empty effect")
		end
	end
	for _, branch in ipairs(Tree.Order) do
		check(count[branch] == 12 and vips[branch] == 2, branch .. " has " .. count[branch] .. " nodes, " .. vips[branch] .. " VIP")
		check(Tree.Branches[branch].Cost >= 25 and Tree.Branches[branch].Cost <= 35, branch .. " costs " .. Tree.Branches[branch].Cost)
	end
end

function tests.Points_follow_the_level()
	for level, points in pairs({ [1] = 0, [2] = 1, [4] = 3, [5] = 5, [6] = 6, [10] = 11, [45] = 53 }) do
		check(Tree.Points({ Level = level }) == points, "level " .. level .. " gives " .. Tree.Points({ Level = level }))
	end
	local total = 0
	for level = 1, 45 do
		total += Tree.PointsAt(level)
	end
	check(total == 53, "level by level they add up to " .. total)
	local player, data = newcomer("Lia", 4)
	local from = os.clock()
	PassiveService.OnLevel(player)
	check(told(player, "+1 ponto de passiva!", from), "no word about the point")
	data.Level = 5
	PassiveService.OnLevel(player)
	check(told(player, "+2 pontos de passiva!", from), "no word about the two points of level 5")
end

function tests.An_old_save_is_neutral()
	local player, data = newcomer("Velho", 8)
	check(data.Passives == nil, "the default save has passives")
	local stats = PassiveService.Stats(player)
	for _, total in ipairs(Tree.Totals) do
		check(stats[total.Key] == (total.Base or 1), total.Key .. " starts at " .. tostring(stats[total.Key]))
	end
	check(stats.ThirdEcho == false and stats.FirstBlood == false, "capstones start on")
	check(player.Character:GetAttribute("SkillReach") == 1, "no SkillReach on the body")
	local amount, critical = PassiveService.Damage(player, 40, player.Character, {})
	check(amount == 40 and not critical, "damage changed to " .. amount)
	check(PassiveService.NextCast(player) == 1, "a skill changed its size")
end

function tests.Learning_and_its_limits()
	local player, data = newcomer("Ana", 4) -- 3 points
	local from, changes = os.clock(), 0
	PassiveService.Changed.Event:Connect(function(who)
		changes += who == player and 1 or 0
	end)
	learn(player, "ReachWave")
	check(rank(data, "ReachWave") == 0 and told(player, "Precisa de Alcance Desperto no nível 3", from), "learnt without its root")
	learn(player, "ReachRoot", 3)
	check(rank(data, "ReachRoot") == 3, "root at " .. rank(data, "ReachRoot"))
	check(near(PassiveService.Stats(player).SkillReach, 1.09), "SkillReach is " .. PassiveService.Stats(player).SkillReach)
	check(near(player.Character:GetAttribute("SkillReach"), 1.09), "the attribute did not follow")
	check(changes == 3, changes .. " changes told")
	check(#sent("UpdateInventory", from) == 3, "the client was not told")
	check(told(player, "Alcance Desperto nível 3!", from), "no success text")
	learn(player, "ReachRoot")
	check(rank(data, "ReachRoot") == 3 and told(player, "Sem pontos", from), "learnt without points")
	data.Level = 40
	learn(player, "ReachRoot", 4)
	check(rank(data, "ReachRoot") == 5 and told(player, "já está no máximo", from), "went past the maximum: " .. rank(data, "ReachRoot"))
	learn(player, "ReachWave", 4)
	learn(player, "ReachSky")
	check(rank(data, "ReachSky") == 0 and told(player, "Faltam 3 pontos em Alcance.", from), "learnt without points in the branch")
	learn(player, "LuckRoot", 3)
	learn(player, "ReachSky")
	check(rank(data, "ReachSky") == 0, "points of another branch counted")
	learn(player, "ReachStep", 3)
	learn(player, "ReachSky")
	check(rank(data, "ReachSky") == 1, "still closed with 12 points in the branch")
end

function tests.Abuse()
	local player, data = newcomer("Mal", 30)
	for _, junk in ipairs({ 1, true, "", "Nada", "__index", {}, Vector3.new(), 0 / 0 }) do
		learn(player, junk)
	end
	send(player, "RequestLearnPassive")
	check(data.Passives == nil, "junk was saved")
	for _ = 1, 50 do -- in one frame
		send(player, "RequestLearnPassive", "LuckRoot")
	end
	check(rank(data, "LuckRoot") == 1, "a burst taught " .. rank(data, "LuckRoot") .. " ranks")
	send(player, "RequestLearnPassive", "LuckRoot", 5, "Vip")
	local stranger = join("SemClasse")
	PlayerDataService.Get(stranger).Level = 10
	learn(stranger, "ReachRoot")
	check(PlayerDataService.Get(stranger).Passives == nil, "learnt before choosing a class")
	leave(stranger)
end

function tests.A_broken_save()
	local player, data = newcomer("Quebrado", 30, { Passives = {
		ReachRoot = 99, ReachStep = 2.7, ReachWave = "4", ReachArm = 3, LuckRoot = 0 / 0, LuckPurse = 4, DamageRoot = -3, Hack = 50, DamageBlood = 1,
	} })
	local ranks = Tree.Ranks(data)
	check(ranks.ReachRoot == 5 and ranks.ReachStep == 2, "excess ranks count")
	check(not ranks.ReachWave and not ranks.ReachArm and not ranks.LuckRoot and not ranks.LuckPurse and not ranks.DamageRoot and not ranks.Hack and not ranks.DamageBlood, "broken entries count")
	check(Tree.Spent(data) == 7, "spent " .. Tree.Spent(data))
	check(near(PassiveService.Stats(player).SkillReach, 1.15) and not PassiveService.Stats(player).FirstBlood, "broken entries work")
	learn(player, "ReachWave")
	check(data.Passives.ReachWave == 1 and data.Passives.Hack == nil and data.Passives.ReachRoot == 5, "the save was not cleaned")
	data.Passives = 7
	check(Tree.Spent(data) == 0, "a number passes for a table")
	data.Passives, data.Level = { ReachRoot = 5 }, 3
	check(Tree.Free(data) == 0, "negative points")
	learn(player, "ReachRoot")
	check(Tree.Spent(data) == 5, "learnt on credit")
end

function tests.Whole_branches()
	local player, data = newcomer("Rei", 90)
	check(fill(player, data, "Reach") == Tree.Branches.Reach.Cost, "Reach took " .. Tree.Spent(data))
	local stats = PassiveService.Stats(player)
	check(near(stats.SkillReach, 1.5), "SkillReach " .. stats.SkillReach)
	check(near(stats.AttackReach, 1.3) and near(stats.Cooldown, 0.88) and near(stats.Speed, 1.14), "reach totals")
	local sizes = {}
	for i = 1, 6 do
		sizes[i] = PassiveService.NextCast(player)
	end
	check(near(sizes[1], 1.5) and near(sizes[2], 1.5) and near(sizes[3], 2.1) and near(sizes[5], 1.5) and near(sizes[6], 2.1), "the third skill is not larger")
	check(fill(player, data, "Luck") == Tree.Branches.Luck.Cost, "Luck is not whole")
	stats = PassiveService.Stats(player)
	check(near(stats.DropLuck, 1.9) and near(stats.MaterialLuck, 1.24) and near(stats.Gold, 1.38) and near(stats.XP, 1.3) and near(stats.DoubleMaterial, 0.2) and stats.SecondChance, "luck totals")
	check(fill(player, data, "Damage") == Tree.Branches.Damage.Cost, "Damage is not whole")
	stats = PassiveService.Stats(player)
	-- one hit in five is the first on its monster, a tenth go to bosses, a quarter come from a transformed hero
	local rng, base, more = Random.new(3), 0, 0
	for i = 1, 20000 do
		more += Tree.Damage(stats, 100, { Skill = i % 2 == 0, First = i % 5 == 0, Boss = i % 10 == 1, Awakened = i % 4 == 0, Roll = rng:NextNumber() })
		base += 100
	end
	say(string.format("  the whole Damage branch: +%.0f%% on average", (more / base - 1) * 100))
	check(more / base > 1.5 and more / base < 1.75, "average damage x" .. more / base)
end

function tests.First_blood()
	local player, data = newcomer("Gume", 60)
	fill(player, data, "Damage")
	local stats = PassiveService.Stats(player)
	local monster, other = Instance.new("Model"), Instance.new("Model")
	monster.Parent, other.Parent = workspace, workspace
	local amount, critical = PassiveService.Damage(player, 100, monster, { Skill = true })
	check(critical and amount == math.floor(100 * stats.SkillDamage * stats.CritDamage + 0.5), "first hit: " .. amount)
	local crits = 0
	for _ = 1, 400 do
		local _, again = PassiveService.Damage(player, 100, monster, {})
		crits += again and 1 or 0
	end
	check(crits > 40 and crits < 110, crits .. " of 400 were critical")
	local _, fresh = PassiveService.Damage(player, 100, other, {})
	check(fresh, "the next monster got no first blood")
	monster:Destroy()
	other:Destroy()
end

function tests.Reset()
	local player, data = newcomer("Volta", 20)
	local from = os.clock()
	send(player, "RequestResetPassives")
	check(told(player, "Nenhum ponto", from) and data.Gold == 10000, "an empty reset cost gold")
	task.wait(1.1)
	learn(player, "DamageRoot", 5)
	learn(player, "DamageFist", 2)
	data.Gold = 100
	check(Tree.ResetCost(data) == 175, "cost " .. Tree.ResetCost(data))
	send(player, "RequestResetPassives")
	check(Tree.Spent(data) == 7 and data.Gold == 100 and told(player, "Ouro insuficiente", from), "reset without gold")
	task.wait(1.1)
	data.Gold = 200
	send(player, "RequestResetPassives")
	send(player, "RequestResetPassives")
	check(Tree.Spent(data) == 0 and data.Gold == 25 and Tree.Free(data) == Tree.Points(data), "reset left " .. Tree.Spent(data) .. " points, " .. data.Gold .. " gold")
	check(PassiveService.Stats(player).AttackDamage == 1, "the totals stayed")
end

function tests.Without_a_pass_nobody_is_VIP()
	VipData.GamePassId = 0
	local asked = Market:GetAttribute("Asked")
	local player, data = newcomer("Pobre", 60)
	Market:SetAttribute("Owner" .. player.UserId, true)
	VipService.Refresh(player)
	Market.PromptGamePassPurchaseFinished:fire(player, 0, true)
	task.wait(1)
	check(not VipService.IsVip(player) and player:GetAttribute("Vip") == false, "VIP without a pass")
	check(Market:GetAttribute("Asked") == asked, "Roblox was asked about pass 0")
	fill(player, data, "Luck")
	local from = os.clock()
	learn(player, "LuckVipTithe")
	check(rank(data, "LuckVipTithe") == 0 and told(player, "Exclusivo para VIP.", from), "learnt a VIP node")
end

function tests.VIP()
	VipData.GamePassId = 777
	local player, data = newcomer("Nobre", 60)
	task.wait(0.5)
	check(not VipService.IsVip(player), "VIP without owning the pass")
	fill(player, data, "Luck")
	local plain = PassiveService.Stats(player).Gold
	-- a non-VIP lies: the attribute, the event, a VIP rank in the save
	player:SetAttribute("Vip", true)
	learn(player, "LuckVipTithe")
	check(rank(data, "LuckVipTithe") == 0, "the attribute opened a VIP node")
	Market.PromptGamePassPurchaseFinished:fire(player, 777, true)
	task.wait(3)
	learn(player, "LuckVipTithe")
	check(not VipService.IsVip(player) and rank(data, "LuckVipTithe") == 0, "a faked purchase worked")
	-- he buys it; the answer lags behind
	Market.PromptGamePassPurchaseFinished:fire(player, 777, true)
	task.wait(1)
	Market:SetAttribute("Owner" .. player.UserId, true)
	task.wait(4)
	check(VipService.IsVip(player) and player:GetAttribute("Vip") == true, "the purchase was not seen")
	local before = Tree.Free(data)
	learn(player, "LuckVipTithe", 3)
	check(rank(data, "LuckVipTithe") == 3 and Tree.Free(data) == before - 3, "VIP nodes do not cost points")
	check(near(PassiveService.Stats(player).Gold, plain + 0.15), "the VIP node does nothing")
	check(Tree.Spent(data, "Luck") == Tree.Branches.Luck.Cost, "VIP points count for the capstone")
	-- he loses it
	Market:SetAttribute("Owner" .. player.UserId, false)
	VipService.Refresh(player)
	task.wait(0.5)
	check(not VipService.IsVip(player) and near(PassiveService.Stats(player).Gold, plain), "a lost VIP keeps the gold")
	check(PassiveService.Stats(player).SecondChance and rank(data, "LuckVipTithe") == 3, "losing VIP broke the branch")
end

function tests.VIP_answers_late_and_looks()
	VipData.GamePassId = 777
	local player = join("Tarde")
	Market:SetAttribute("Owner" .. player.UserId, "error")
	VipService.Refresh(player)
	local data = PlayerDataService.Get(player)
	data.Class, data.Level, data.Passives = "Archer", 60, { ReachRoot = 3, ReachWave = 2, ReachArm = 2, ReachWind = 1, ReachVipTrail = 1 }
	player:LoadCharacter()
	task.wait(1)
	check(not VipService.IsVip(player) and near(PassiveService.Stats(player).SkillReach, 1.17), "an error counts as VIP")
	Market:SetAttribute("Owner" .. player.UserId, true)
	task.wait(8)
	check(VipService.IsVip(player), "never asked again after an error")
	local root = player.Character.HumanoidRootPart
	check(near(player.Character:GetAttribute("SkillReach"), 1.19) and root:FindFirstChild("VipTrail") ~= nil, "the body did not change with VIP")
	player:LoadCharacter()
	task.wait(1)
	check(#player.Character.HumanoidRootPart:GetChildren() == 3, "the new body has no single trail")
	leave(player, true)
	check(not VipService.IsVip(player), "a player who left is still VIP")
end

function tests.a_skill_grows_without_touching_the_original()
	local skill = table.freeze({ Radius = 10, Range = 20, Damage = 7, Ticks = 3 })
	local large = Tree.Enlarge(skill, 1.5)
	check(large.Radius == 15 and large.Range == 30 and large.Width == nil, "the area did not grow")
	check(large.Damage == 7 and large.Ticks == 3 and skill.Radius == 10, "more than the area changed")
end

local names = {}
for name in pairs(tests) do
	table.insert(names, name)
end
table.sort(names)
for _, name in ipairs(names) do
	current = string.gsub(name, "_", " ")
	tests[name]()
end
return { failed = #failures > 0, summary = passed .. " passed, " .. #failures .. " failed" }
