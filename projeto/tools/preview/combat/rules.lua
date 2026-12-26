-- Rules and timing of CombatService, checked on the real script (see ../combat.mjs).
local Services = game:GetService("ServerScriptService").Server.Services
local Modules = game:GetService("ReplicatedStorage").Modules
local ClassData = require(Modules.ClassData)
local EnemyData = require(Modules.EnemyData)
local ItemData = require(Modules.ItemData)
local WeaponPower = require(Modules.WeaponPower)
local WeaponSkills = require(Modules.WeaponSkills)

-- the drawings are switched off: only the moments when they are asked for matter
local seen = {} -- { what, at }
local MeshKit, PaintKit, Energy = require(Modules.MeshKit), require(Modules.PaintKit), module("Energy")
MeshKit.part = function()
	error("no drawings here")
end
PaintKit.texture = function()
	return Content.none
end
for name, value in pairs(Energy) do
	if type(value) == "function" and name ~= "palette" then
		Energy[name] = function(at)
			table.insert(seen, { what = name, at = os.clock(), position = typeof(at) == "Vector3" and at or nil })
			local body = { place = function() end, stop = function() end, strength = function() end }
			body.fly = body.stop
			return body
		end
	end
end
local drawn, SkillFx = pcall(module, "SkillFx")
if drawn and type(SkillFx) == "table" then
	SkillFx.play, SkillFx.prepare = function() end, function() end
end
client("Vfx")
client("Ultimate")

local BuffService = require(Services.BuffService)
local PassiveService = require(Services.PassiveService)
local PlayerDataService = require(Services.PlayerDataService)
local CombatService = require(Services.CombatService)
local EnemySpawner = require(Services.EnemySpawner)
local EnemyAI = require(Services.EnemyAI)
local SkillService = require(Services.SkillService)
require(Services.ShopService)
require(Services.ClassService)
require(Services.SkillAltarService)

local v3 = Vector3.new
local FRAME = 1 / 60
local passed, failures = 0, {}
local current
local function check(ok, message)
	if ok then
		passed += 1
	else
		table.insert(failures, current .. ": " .. message)
		say("  FAIL  " .. current .. ": " .. message)
	end
end
local function near(a, b, slack)
	return math.abs(a - b) <= (slack or 0.01)
end

local crowd, team = {}, {}
local function hero(class, at, name)
	local player = join(name or class)
	table.insert(team, player)
	PlayerDataService.Get(player).Class = class
	player:LoadCharacter()
	local root = player.Character.PrimaryPart
	root.CFrame = CFrame.lookAt(at + v3(0, 3, 0), at + v3(0, 3, -10))
	return player, player.Character:FindFirstChildOfClass("Humanoid"), root
end
local function monster(archetype, at, options)
	options = options or {}
	options.OnDied = options.OnDied or function() end
	if not options.Fights then
		options.CanTarget = function()
			return false
		end
	end
	local model = bare(EnemySpawner.Spawn(archetype, CFrame.new(at), options))
	table.insert(crowd, model)
	return model, model:FindFirstChildOfClass("Humanoid")
end
-- Gives a skill to the starting sword, as the altar would.
local function arm(player, skillId, second)
	local data = PlayerDataService.Get(player)
	local own = WeaponSkills.Key("RustySword", second)
	data.WeaponSkills[own] = skillId ~= own and skillId or nil
	CombatService.SetupCharacter(player, player.Character)
	return WeaponSkills.On(data, "RustySword", second)
end
local function said(player, text, from)
	for _, message in ipairs(sent("Notify", from)) do
		if message.to == player and string.find(message.args[1], text, 1, true) then
			return true
		end
	end
	return false
end
local function lost(body)
	return body.MaxHealth - body.Health
end

local part, parts = string.match(ONLY, "^(%d+)/(%d+)$")
local turn, share, of = 0, tonumber(part or 0), tonumber(parts or 1)
local function test(name, body)
	turn += 1
	if part and turn % of ~= share % of or not part and not string.find(name, ONLY, 1, true) then
		return
	end
	current = name
	local before = #failures
	body()
	check(not failed(), "a script raised an error")
	for _, model in ipairs(crowd) do
		if model.Parent then
			model:Destroy()
		end
	end
	for _, player in ipairs(team) do
		if player.Parent then
			leave(player)
		end
	end
	table.clear(crowd)
	table.clear(team)
	task.wait(9) -- everything still pending runs out
	say((#failures == before and "  ok    " or "  ---   ") .. name)
end
local CLASSES = { "Warrior", "Mage", "Archer", "Tank" }

test("the first ability works right after the server starts", function()
	local player = hero("Warrior", v3())
	local _, body = monster("Grunt", v3(0, 0, -5))
	send(player, "RequestAbility")
	task.wait(1)
	check(body.Health < body.MaxHealth, "refused by the clock")
end)

for _, class in ipairs(CLASSES) do
	test(class .. ": blows land when they are seen", function()
		local info = ClassData[class]
		for _, awake in ipairs({ false, true }) do
			for _, distance in ipairs({ 5, info.AttackRange }) do
				local player, _, root = hero(class, v3())
				local model, body = monster("Boss_Warlord", v3(0, 0, -distance), { HealthScale = 1000 })
				player.Character:SetAttribute("Awakened", awake and class or nil)
				for step = 1, 4 do
					table.clear(seen)
					local pressed, before = os.clock(), body.Health
					send(player, "RequestAttack", model)
					check(player.Character:GetAttribute("Action") == "Attack" .. (step - 1) % 3 + 1, "combo step " .. step)
					check(body.Health == before, "hurt at the button press")
					while body.Health == before and os.clock() - pressed < 1 do
						task.wait()
					end
					local hurt, impact = os.clock() - pressed, nil
					task.wait(0.4)
					for _, entry in ipairs(seen) do
						impact = impact or entry.what == "impact" and entry.at - pressed or nil
					end
					check(impact and math.abs(impact - hurt) <= 2 * FRAME + 1e-6, string.format("step %d at %d studs: hurt at %.3f, seen at %.3f", step, distance, hurt, impact or -1))
					check(before - body.Health == info.BaseDamage + 4, "one hit of the right size")
					while os.clock() - pressed < info.AttackCooldown + 0.3 do -- an unhurried player
						task.wait()
					end
				end
				leave(player)
				model:Destroy()
			end
		end
	end)
end

-- Where a boss (it cannot be moved) is hit and where it is not, for each kind.
local BODY = EnemyData.Boss_Warlord.Size.X / 3
local PLACES = {
	circle = function(skill, reach)
		local edge = skill.Radius + BODY -- the body counts, not only its middle
		return { v3(0, 0, 0.5 - reach - edge), v3(edge - 0.5, 0, -reach) }, { v3(edge + 0.5, 0, -reach) }
	end,
	lane = function(skill)
		local side = skill.Width / 2 + BODY
		return { v3(side - 0.5, 0, -3), v3(0.5 - side, 0, 1 - skill.Range) }, { v3(side + 0.5, 0, -6), v3(0, 0, -skill.Range - BODY - 1), v3(0, 0, BODY + 1) }
	end,
	chain = function(skill)
		local hop = skill.Hop + BODY
		return { v3(0, 0, -6), v3(hop - 0.5, 0, -6) }, { v3(-hop - 0.5, 0, -6) }
	end,
	volley = function(skill)
		return { v3(0, 0, -8), v3(0, 0, 1 - skill.Range) }, { v3(0, 0, 8), v3(0, 0, -skill.Range - BODY - 0.5) }
	end,
}
local SHAPE = { Nova = "circle", Spin = "circle", Ward = "circle", Buff = "circle", Blast = "circle", Rain = "circle", Vortex = "circle", Line = "lane", Dash = "lane", Chain = "chain", Volley = "volley" }

for _, class in ipairs(CLASSES) do
	for _, second in ipairs({ false, true }) do
	test(class .. ": the twelve " .. (second and "second" or "first") .. " skills hit when, where and as hard as the table says", function()
		for weapon in pairs(ItemData.Weapons) do
			local id = WeaponSkills.Key(weapon, second)
			local player, mine = hero(class, v3())
			local skill = arm(player, id, second)
			local buff = skill.Buff or {}
			local name = id .. " (" .. skill.Name .. ")"
			check(player.Character:GetAttribute(second and "WeaponSkill2" or "WeaponSkill") == id, name .. ": attribute")
			mine.Health = mine.MaxHealth * 0.5
			local inside, outside = {}, {}
			if skill.Damage then
				inside, outside = PLACES[SHAPE[skill.Kind]](skill, skill.Range or 0)
			end
			local bodies, clean = {}, {}
			for i, at in ipairs(inside) do
				local model, body = monster("Boss_Warlord", at, { HealthScale = 1000 })
				bodies[i] = { model = model, body = body, last = body.Health, blows = {} }
			end
			for i, at in ipairs(outside) do
				clean[i] = select(2, monster("Boss_Warlord", at))
			end
			local pressed = os.clock()
			send(player, "RequestAbility", nil, second)
			local vfx = sent("PlayVFX", pressed)
			local args = vfx[1] and vfx[1].args
			check(#vfx == 1 and args[1] == "Skill" and args[7] == id and args[8] == class, name .. ": PlayVFX")
			local ahead = args[3] - args[2].Position
			check(near(ahead.Z, -(skill.Range or 0)) and near(ahead.X, 0) and near(ahead.Y, 0), name .. ": target")
			check(player.Character:GetAttribute("Action") == "Skill" .. skill.Move and player.Character:GetAttribute("ActionSkill") == id, name .. ": motion")
			check(said(player, skill.Name .. "!", pressed), name .. ": notice")

			local hits = skill.Kind == "Volley" and 0 or skill.Ticks or 1
			local shots = { hits, hits }
			if skill.Kind == "Volley" then
				shots = { math.ceil(math.min(4, skill.Hits) / 2), math.floor(math.min(4, skill.Hits) / 2) }
				check(#args[6] == math.min(4, skill.Hits), name .. ": aimed")
			elseif skill.Kind == "Chain" then
				check(args[6][1] == bodies[1].model and args[6][2] == bodies[2].model and #args[6] == 2, name .. ": aimed")
			else
				check(args[6] == nil, name .. ": aimed at nobody in particular")
			end
			local damage = skill.Damage and math.floor(SkillService.HitDamage(skill, 4) * (1 + (buff.Power or 0)) + 0.5)
			local interval = skill.Interval or 0
			while os.clock() - pressed < skill.Contact + (math.max(hits, 8) - 1) * interval + (skill.Burn and skill.Burn[2] or 0) + 1.2 or skill.Buff and os.clock() - pressed < skill.Duration + 0.1 do
				task.wait()
				for _, entry in ipairs(bodies) do
					local drop = entry.last - entry.body.Health
					if drop > 0 then
						entry.last = entry.body.Health
						table.insert(entry.blows, { at = os.clock() - pressed, drop = drop })
					end
				end
			end
			for i, entry in ipairs(bodies) do
				local total, landed = 0, {}
				for _, blow in ipairs(entry.blows) do
					total += blow.drop
					if blow.drop >= damage then
						table.insert(landed, blow.at)
					end
				end
				local first = skill.Contact + (skill.Kind == "Chain" and (i - 1) * interval or 0)
				check(landed[1] and near(landed[1], first, 1.5 * FRAME), string.format("%s: first hit at %.3f, not %.3f", name, landed[1] or -1, first))
				if not skill.Burn then
					check(total == shots[i] * damage, string.format("%s: %d damage, not %d x %d", name, total, shots[i], damage))
					check(skill.Kind == "Volley" or #landed == shots[i] and near(landed[#landed], first + (hits - 1) * interval, 1.5 * FRAME), name .. ": " .. #landed .. " ticks")
				else
					local fire = total - shots[i] * damage
					local want = skill.Burn[1] * (skill.Burn[2] + (hits > 1 and (hits - 1) * interval or 0))
					check(math.abs(fire - want) <= skill.Burn[1] * 0.5 + 1, string.format("%s: %d of fire, not %d", name, fire, want))
				end
				for _, mark in ipairs({ "Burning", "Stunned", "Slowed" }) do
					check(entry.model:GetAttribute(mark) == nil or mark == "Slowed", name .. ": still " .. mark)
				end
			end
			for _, body in ipairs(clean) do
				check(lost(body) == 0, name .. ": somebody outside was hurt")
			end
			check(near(mine.Health / mine.MaxHealth, math.min(1, 0.5 + (skill.Heal or 0) + (buff.Regen or 0) * (skill.Duration or 0)), 0.001), name .. ": heal")
			leave(player)
			for _, model in ipairs(crowd) do
				if model.Parent then
					model:Destroy()
				end
			end
			table.clear(crowd)
		end
	end)
	end
end

test("the weapon counts: strong skills and strong weapons add up", function()
	for _, class in ipairs(CLASSES) do
		for id in pairs(ItemData.Weapons) do
			local skill = WeaponSkills.Get(class, id)
			if skill.Damage then
				local weak, strong = SkillService.HitDamage(skill, 4), SkillService.HitDamage(skill, 90)
				local ticks = skill.Ticks or 1
				check(strong > weak and (strong - weak) * ticks <= 90 * 1.7, class .. " " .. id .. ": " .. weak .. " to " .. strong)
			end
		end
	end
end)

test("the chain takes the nearest next, each once; the volley at most two on one", function()
	local player = hero("Warrior", v3())
	arm(player, "StormCleaver")
	local spots = {}
	for i = 1, 8 do
		spots[i] = monster("Boss_Warlord", v3((i - 1) * 9, 0, -10))
	end
	send(player, "RequestAbility")
	task.wait(1.5)
	local shown = sent("PlayVFX")
	local aimed = shown[#shown].args[6]
	check(#aimed == 6, #aimed .. " aimed")
	for i, model in ipairs(aimed) do
		check(model == spots[i], "link " .. i)
		check(lost(model:FindFirstChildOfClass("Humanoid")) > 0, "link " .. i .. " unhurt")
	end
	leave(player)
	local archer = hero("Archer", v3(0, 0, 60), "Archer")
	local _, body = monster("Boss_Warlord", v3(0, 0, 45))
	local _, back = monster("Boss_Warlord", v3(0, 0, 75))
	send(archer, "RequestAbility")
	task.wait(1)
	check(lost(body) == 2 * SkillService.HitDamage(WeaponSkills.Get("Archer", "RustySword"), 4), "alone in front: " .. lost(body))
	check(lost(back) == 0, "shot backwards")
	local target = monster("Grunt", v3(0, 0, 50))
	arm(archer, "DragonFury")
	task.wait(9)
	send(archer, "RequestAbility")
	target:Destroy() -- dies while the arrows fly
	task.wait(1)
end)

test("stun: stands, does not strike, goes on afterwards; a boss a quarter of it", function()
	local player, body = hero("Warrior", v3())
	local model, monsterBody = monster("Grunt", v3(0, 0, -3), { Fights = true, HealthScale = 1000 })
	local boss, bossBody = monster("Boss_Warlord", v3(0, 0, -60), { Fights = true })
	local speed, bossSpeed = monsterBody.WalkSpeed, bossBody.WalkSpeed
	while not model:GetAttribute("AttackSeq") do
		task.wait()
	end
	local before = body.Health
	EnemyAI.Stun(model, 2) -- in the middle of a swing
	EnemyAI.Stun(model, 0.5) -- a shorter one does not cut the first
	EnemyAI.Stun(boss, 2)
	check(model:GetAttribute("Stunned") == true and monsterBody.WalkSpeed == 0 and bossBody.WalkSpeed == 0, "not stunned")
	local swings = model:GetAttribute("AttackSeq")
	player.Character.PrimaryPart.CFrame += v3(0, 0, 3.5)
	local at = model.PrimaryPart.Position
	task.wait(0.48)
	check(boss:GetAttribute("Stunned") == true, "the boss woke too early")
	task.wait(0.05)
	check(boss:GetAttribute("Stunned") == nil and bossBody.WalkSpeed == bossSpeed, "the boss stays stunned")
	boss:Destroy()
	task.wait(1.45)
	check(body.Health == before and model:GetAttribute("AttackSeq") == swings, "struck while stunned")
	check((model.PrimaryPart.Position - at).Magnitude < 0.01, "walked while stunned")
	task.wait(0.05)
	check(model:GetAttribute("Stunned") == nil and monsterBody.WalkSpeed == speed, "does not get its speed back")
	task.wait(2)
	check(body.Health < before, "never strikes again")
end)

test("slow: the stronger counts, stun on top, the speed comes back", function()
	local model, body = monster("Raider", v3(0, 0, -30))
	local speed = body.WalkSpeed
	EnemyAI.Slow(model, 0.5, 2)
	EnemyAI.Slow(model, 0.2, 1)
	check(near(body.WalkSpeed, speed * 0.5) and model:GetAttribute("Slowed") == true, "speed " .. body.WalkSpeed)
	EnemyAI.Stun(model, 1)
	check(body.WalkSpeed == 0, "walks while stunned")
	task.wait(1.05)
	check(near(body.WalkSpeed, speed * 0.5) and model:GetAttribute("Stunned") == nil, "after the stun: " .. body.WalkSpeed)
	task.wait(1)
	check(body.WalkSpeed == speed and model:GetAttribute("Slowed") == nil, "after the slow: " .. body.WalkSpeed)
	for _ = 1, 50 do -- both again and again
		EnemyAI.Slow(model, 0.5, 0.3)
		EnemyAI.Stun(model, 0.1)
		task.wait(0.07)
	end
	task.wait(0.4)
	check(body.WalkSpeed == speed, "worn down to " .. body.WalkSpeed)
	EnemyAI.Stun(model, 1)
	EnemyAI.Slow(model, 0.5, 1)
	model:Destroy()
	EnemyAI.Stun(model, 1)
	task.wait(1.2)
end)

test("burn: steps of half a second for the caster, little charge, reward, no stacking", function()
	local player = hero("Mage", v3())
	local data = PlayerDataService.Get(player)
	arm(player, "FlameEdge")
	local skill = WeaponSkills.Get("Mage", "FlameEdge")
	local model, body = monster("Boss_Warlord", v3(0, 0, -skill.Range), { HealthScale = 1000 })
	send(player, "RequestAbility")
	task.wait(skill.Contact + 0.1)
	check(model:GetAttribute("Burning") == true, "no attribute")
	local afterHit, charge = lost(body), player.Character:GetAttribute("AwakenCharge")
	task.wait(skill.Burn[2] - 0.2)
	check(model:GetAttribute("Burning") == true, "went out early")
	task.wait(0.3)
	check(lost(body) - afterHit == skill.Burn[1] * skill.Burn[2], "burnt for " .. lost(body) - afterHit)
	check(model:GetAttribute("Burning") == nil, "burns for ever")
	check(player.Character:GetAttribute("AwakenCharge") - charge <= 2.5, "charged " .. player.Character:GetAttribute("AwakenCharge") - charge)
	model:Destroy()
	-- dies of the fire alone
	local grunt, small = monster("Grunt", v3(0, 0, -skill.Range), { HealthScale = 10 })
	small.Health = SkillService.HitDamage(skill, 4) + 10
	task.wait(skill.Cooldown)
	local kills, gold = data.Stats.Kills, data.Gold
	send(player, "RequestAbility")
	task.wait(3)
	check(not grunt.Parent and data.Stats.Kills == kills + 1 and data.Gold > gold, "no reward for the fire")
	-- the caster falls: the fire goes out
	local last, lastBody = monster("Boss_Warlord", v3(0, 0, -skill.Range), { HealthScale = 1000 })
	task.wait(skill.Cooldown)
	send(player, "RequestAbility")
	task.wait(1.2)
	player.Character:FindFirstChildOfClass("Humanoid").Health = 0
	local left = lastBody.Health
	task.wait(2)
	check(lastBody.Health == left and last:GetAttribute("Burning") == nil, "the fire of the dead")
end)

test("pull and push move monsters, never bosses, never through a wall", function()
	local wall = Instance.new("Part") -- like the barriers of the arena
	wall.Anchored, wall.Transparency, wall.CanQuery = true, 1, false
	wall.Size, wall.CFrame = v3(200, 36, 1), CFrame.new(0, 18, -34)
	wall.Parent = workspace
	local player = hero("Mage", v3(0, 0, -10))
	arm(player, "VoidReaper") -- its center is 40 studs away, behind the wall
	local model = monster("Grunt", v3(0, 0, -29), { HealthScale = 1000 })
	local side = monster("Grunt", v3(10, 0, -31), { HealthScale = 1000 })
	local boss = monster("Boss_Warlord", v3(-9, 0, -28), { HealthScale = 1000 })
	local bossAt = boss:GetPivot().Position
	send(player, "RequestAbility")
	task.wait(3.5)
	check(model.PrimaryPart.Position.Z > -33.5 and side.PrimaryPart.Position.Z > -33.5, "pulled through the wall")
	check(math.abs(side.PrimaryPart.Position.X) < 10, "not pulled")
	check((boss:GetPivot().Position - bossAt).Magnitude < 0.01, "a boss was pulled")
	boss:Destroy()
	model:Destroy()
	side:Destroy()
	local tank = hero("Tank", v3(0, 0, -24), "Tank")
	local skill = arm(tank, "RedcliffSword")
	local open = monster("Grunt", v3(5, 0, -24), { HealthScale = 1000 })
	local edge = monster("Grunt", v3(0, 0, -30), { HealthScale = 1000 })
	local lord = monster("Boss_Warlord", v3(-9, 0, -24), { HealthScale = 1000 })
	bossAt = lord:GetPivot().Position
	send(tank, "RequestAbility")
	task.wait(skill.Contact + 0.02)
	check(near(open.PrimaryPart.Position.X, 5 + skill.Push, 0.5), "pushed to " .. open.PrimaryPart.Position.X)
	task.wait(1)
	check(edge.PrimaryPart.Position.Z > -33.5, "pushed through the wall")
	check((lord:GetPivot().Position - bossAt).Magnitude < 0.01, "a boss was pushed")
	wall:Destroy()
end)

test("the ultimate that pulls respects walls too", function()
	local wall = Instance.new("Part")
	wall.Anchored, wall.CanQuery = true, false
	wall.Size, wall.CFrame = v3(200, 36, 1), CFrame.new(0, 18, -20)
	wall.Parent = workspace
	local player = hero("Mage", v3())
	local model = monster("Grunt", v3(0, 0, -15), { HealthScale = 1000 })
	send(player, "RequestUltimate")
	task.wait(4)
	check(model.PrimaryPart.Position.Z > -19.5, "pulled through the wall")
	wall:Destroy()
end)

test("a dash strikes the line from where it began, once", function()
	local player, _, root = hero("Warrior", v3())
	local skill = arm(player, "FlameEdge")
	local _, body = monster("Boss_Warlord", v3(0, 0, -6), { HealthScale = 1000 })
	send(player, "RequestAbility")
	task.wait(skill.Contact - 0.1)
	root.CFrame += v3(0, 0, -skill.Range) -- his own client moves him
	task.wait(0.2)
	check(lost(body) == SkillService.HitDamage(skill, 4), "lost " .. lost(body))
end)

test("spinning follows the hero, rain stays, and nobody strikes from another place", function()
	local player, _, root = hero("Warrior", v3())
	local skill = arm(player, "SoldierSword")
	local _, body = monster("Boss_Warlord", v3(30, 0, 0), { HealthScale = 1000 })
	send(player, "RequestAbility")
	task.wait(skill.Contact + 0.1)
	root.CFrame += v3(28, 0, 0)
	task.wait(2)
	check(lost(body) == (skill.Ticks - 1) * SkillService.HitDamage(skill, 4), "spin")
	leave(player)
	local mage, _, mageRoot = hero("Mage", v3(), "Mage")
	skill = arm(mage, "CelestialEdge")
	local _, under = monster("Boss_Warlord", v3(0, 0, -skill.Range), { HealthScale = 1000 })
	send(mage, "RequestAbility")
	task.wait(skill.Contact + skill.Interval * 1.5)
	mageRoot.CFrame += v3(10, 0, 0)
	task.wait(skill.Interval * 2)
	check(lost(under) == 4 * SkillService.HitDamage(skill, 4), "rain")
	mageRoot.CFrame += v3(900, 0, 0) -- through a portal
	task.wait(3)
	check(lost(under) == 4 * SkillService.HitDamage(skill, 4), "from the city")
end)

test("many ticks do not fill the awakening bar in one cast", function()
	local player = hero("Mage", v3())
	arm(player, "CelestialEdge")
	for i = 1, 5 do
		monster("Boss_Warlord", v3(i * 6 - 18, 0, -32), { HealthScale = 1000 })
	end
	send(player, "RequestAbility")
	task.wait(4)
	local charge = player.Character:GetAttribute("AwakenCharge")
	check(charge > 5 and charge < 25, "charge " .. charge)
end)

test("the awakening makes skills stronger", function()
	local player = hero("Warrior", v3())
	local _, body = monster("Boss_Warlord", v3(0, 0, -5), { HealthScale = 1000 })
	player.Character:SetAttribute("AwakenCharge", 100)
	send(player, "RequestAwaken")
	send(player, "RequestAbility")
	task.wait(1)
	check(lost(body) == math.floor(SkillService.HitDamage(WeaponSkills.Get("Warrior", "RustySword"), 4) * ClassData.Warrior.Awakening.Damage + 0.5), "lost " .. lost(body))
end)

test("shields: reduction for as long as it says, damage while it lasts, once healed", function()
	for _, id in ipairs({ "FlameEdge", "SolarBrand", "VoidReaper", "CelestialEdge" }) do
		local player, body = hero("Tank", v3())
		local skill = arm(player, id)
		body.Health = body.MaxHealth * 0.5
		send(player, "RequestAbility")
		task.wait(skill.Duration - 0.05)
		local before = body.Health
		check(near(before, body.MaxHealth * (0.5 + (skill.Heal or 0)), 0.01), id .. " heal")
		CombatService.EnemyAttack(player.Character, { Damage = 50 })
		check(near(before - body.Health, 50 * (1 - skill.Reduction)), id .. " reduction")
		task.wait(0.1)
		before = body.Health
		CombatService.EnemyAttack(player.Character, { Damage = 50 })
		check(near(before - body.Health, 50), id .. " protects for ever")
		leave(player)
	end
end)

test("the cooldown is the player's: no other weapon, altar or body shortens it", function()
	local player = hero("Warrior", v3())
	local data = PlayerDataService.Get(player)
	data.Level, data.Gold = 50, 100000
	data.OwnedWeapons.CelestialEdge, data.OwnedWeapons.IronSword = true, true
	send(player, "RequestEquipItem", "Weapons", "CelestialEdge")
	local function casts()
		return #sent("PlayVFX")
	end
	local from, pressed = casts(), os.clock()
	send(player, "RequestAbility")
	check(casts() == from + 1, "first cast")
	local long = WeaponSkills.Get("Warrior", "CelestialEdge").Cooldown
	local turn = 0
	while os.clock() - pressed < long - 0.2 do
		turn += 1
		send(player, "RequestEquipItem", "Weapons", turn % 2 == 0 and "RustySword" or "IronSword")
		send(player, "RequestAbility")
		if turn % 5 == 0 then
			send(player, "RequestSwapSkill", "RustySword", "IronSword")
			send(player, "RequestAbility")
		end
		if turn == 10 then
			player:LoadCharacter()
		end
		task.wait(0.25)
	end
	check(casts() == from + 1, "cast " .. casts() - from .. " times")
	check(said(player, "Habilidade em recarga", pressed), "not told why")
	task.wait(0.3)
	send(player, "RequestAbility")
	check(casts() == from + 2, "refused after the cooldown")
	-- a short skill, then a long one: only what is left of the short one counts
	send(player, "RequestEquipItem", "Weapons", "CelestialEdge")
	task.wait(8.1)
	send(player, "RequestAbility")
	check(casts() == from + 3, "waited for the cooldown of a skill that was not used")
end)

test("the skill shown follows the equipped weapon, not the look", function()
	local player = join("Newcomer")
	table.insert(team, player)
	player:LoadCharacter()
	check(player.Character:GetAttribute("WeaponSkill") == nil, "a skill without a class")
	send(player, "RequestChooseClass", "Archer")
	task.wait(0.1)
	local character = player.Character
	check(character:GetAttribute("WeaponSkill") == "RustySword", "class chosen")
	local data = PlayerDataService.Get(player)
	data.Level = 50
	for _, id in ipairs({ "KnightBlade", "SolarBrand" }) do
		data.OwnedWeapons[id] = true
	end
	send(player, "RequestEquipItem", "WeaponSkin", "SolarBrand")
	check(character:GetAttribute("Weapon") == "SolarBrand" and character:GetAttribute("WeaponSkill") == "RustySword", "the look changed the skill")
	send(player, "RequestEquipItem", "Weapons", "KnightBlade")
	check(character:GetAttribute("WeaponSkill") == "KnightBlade", "equipped")
	-- a better weapon drops
	data.OwnedWeapons = { RustySword = true }
	send(player, "RequestEquipItem", "Weapons", "RustySword")
	local random = math.random
	math.random = function(low, high)
		return high and low or 0
	end
	local model, body = monster("Grunt", v3(0, 0, -6))
	character.PrimaryPart.CFrame = CFrame.new(0, 3, 0)
	body.Health = 1
	send(player, "RequestAttack", model)
	task.wait(0.5)
	math.random = random
	local found = data.Equipment.Weapon
	check(found ~= "RustySword" and character:GetAttribute("WeaponSkill") == found and character:GetAttribute("WeaponSkill2") == found .. "2", "dropped and equipped")
end)

---------------------------------------------------------------- the altar

local function owner(level, gold, ...)
	local player = hero("Warrior", v3())
	local data = PlayerDataService.Get(player)
	data.Level, data.Gold = level, gold
	for _, id in ipairs({ ... }) do
		data.OwnedWeapons[id] = true
	end
	return player, data
end
local function count(list)
	local total = 0
	for _ in pairs(list) do
		total += 1
	end
	return total
end
-- the skills of all his weapons, in alphabetical order
local function skillsOf(data)
	local list = {}
	for id in pairs(data.OwnedWeapons) do
		table.insert(list, WeaponSkills.IdOn(data, id))
	end
	table.sort(list)
	return table.concat(list, " ")
end

test("altar: two weapons exchange their skills for gold, and back", function()
	local player, data = owner(50, 10000, "KnightBlade", "DragonFury")
	local before = skillsOf(data)
	send(player, "RequestSwapSkill", "RustySword", "DragonFury")
	check(data.WeaponSkills.RustySword == "DragonFury" and data.WeaponSkills.DragonFury == "RustySword", "exchanged")
	check(data.Gold == 7000, "gold " .. data.Gold)
	check(player.Character:GetAttribute("WeaponSkill") == "DragonFury", "attribute")
	check(said(player, "Rugido do Dragão agora está em Espada Enferrujada!"), "notice")
	local updates = sent("UpdateInventory")
	check(updates[#updates].to == player and updates[#updates].args[1] == data, "inventory not sent")
	send(player, "RequestSwapSkill", "DragonFury", "KnightBlade")
	check(data.Gold == 6750 and data.WeaponSkills.DragonFury == "KnightBlade" and data.WeaponSkills.KnightBlade == "RustySword", "a second one")
	check(skillsOf(data) == before, "a skill was lost or copied")
	send(player, "RequestSwapSkill", "DragonFury", "RustySword") -- home again
	check(data.WeaponSkills.DragonFury == nil and data.WeaponSkills.RustySword == "KnightBlade", "entry kept")
	send(player, "RequestSwapSkill", "RustySword", "KnightBlade")
	check(count(data.WeaponSkills) == 0 and skillsOf(data) == before, "not all entries cleared")
	check(player.Character:GetAttribute("WeaponSkill") == "RustySword", "attribute at the end")
end)

test("altar: what it refuses", function()
	local player, data = owner(30, 10000, "KnightBlade", "SolarBrand", "DragonFury")
	local function refused(why, text, ...)
		local gold, before, at = data.Gold, skillsOf(data), os.clock()
		send(player, "RequestSwapSkill", ...)
		check(data.Gold == gold and skillsOf(data) == before and count(data.WeaponSkills) == 0, "accepted: " .. why)
		check(not text or said(player, text, at), "no reason given: " .. why)
		task.wait(0.05)
	end
	refused("the same weapon", nil, "KnightBlade", "KnightBlade")
	refused("not owned", "não possui", "KnightBlade", "FrostFang")
	refused("not owned", "não possui", "FrostFang", "KnightBlade")
	refused("level", "nível 38", "KnightBlade", "DragonFury")
	refused("level", "nível 38", "DragonFury", "KnightBlade")
	for _, junk in ipairs({ 5, true, {}, 0 / 0, v3(), player, "", "Rarity", "NameFor", "ClothArmor", "Class" }) do
		refused("junk", nil, junk, "KnightBlade")
		refused("junk", nil, "KnightBlade", junk)
		refused("junk", nil, junk, junk)
	end
	refused("nothing", nil)
	refused("one", nil, "KnightBlade")
	data.Gold = 249
	refused("too poor", "Ouro insuficiente", "KnightBlade", "RustySword")
	data.Gold = 250
	PlayerDataService.SetTrading(player, true)
	refused("during a trade", "Termine a troca", "KnightBlade", "RustySword")
	PlayerDataService.SetTrading(player, false)
	send(player, "RequestSwapSkill", "KnightBlade", "RustySword")
	check(data.Gold == 0 and data.WeaponSkills.KnightBlade == "RustySword", "the last coin")
	for _ = 1, 20 do
		send(player, "RequestSwapSkill", "KnightBlade", "RustySword")
	end
	check(data.Gold == 0 and data.WeaponSkills.KnightBlade == "RustySword", "for nothing")
	-- no class, no save
	local nobody = join("Nobody")
	PlayerDataService.Get(nobody).OwnedWeapons.KnightBlade = true
	PlayerDataService.Get(nobody).Gold = 9000
	send(nobody, "RequestSwapSkill", "KnightBlade", "RustySword")
	check(PlayerDataService.Get(nobody).Gold == 9000, "without a class")
	leave(nobody)
	send(nobody, "RequestSwapSkill", "KnightBlade", "RustySword")
end)

test("altar: selling and finding again; two weapons with the same skill", function()
	local player, data = owner(50, 10000, "KnightBlade", "FlameEdge")
	send(player, "RequestSwapSkill", "KnightBlade", "FlameEdge")
	send(player, "RequestEquipItem", "Weapons", "KnightBlade")
	send(player, "RequestSellItem", "Weapons", "KnightBlade")
	check(data.OwnedWeapons.KnightBlade and data.WeaponSkills.KnightBlade == "FlameEdge", "sold the equipped weapon")
	send(player, "RequestSellItem", "Weapons", "FlameEdge")
	check(not data.OwnedWeapons.FlameEdge and data.WeaponSkills.FlameEdge == nil, "the entry of a sold weapon")
	check(data.WeaponSkills.KnightBlade == "FlameEdge" and player.Character:GetAttribute("WeaponSkill") == "FlameEdge", "the other lost its skill")
	send(player, "RequestBuyItem", "Weapons", "FlameEdge")
	check(not data.OwnedWeapons.FlameEdge, "the shop sells an Epic weapon")
	data.OwnedWeapons.FlameEdge = true -- found again on a boss
	check(WeaponSkills.IdOn(data, "FlameEdge") == "FlameEdge", "a new weapon has its own skill")
	local gold = data.Gold
	send(player, "RequestSwapSkill", "KnightBlade", "FlameEdge")
	check(data.Gold == gold and said(player, "mesma habilidade"), "exchanged equal skills")
end)

test("a save from before the altar", function()
	local player, data = owner(50, 10000, "KnightBlade")
	data.WeaponSkills = nil
	local store = game:GetService("DataStoreService")
	check(WeaponSkills.IdOn(data, "KnightBlade") == "KnightBlade", "reading")
	PlayerDataService.Release(player)
	check(type(PlayerDataService.Load(player).WeaponSkills) == "table", "loading")
	check(store ~= nil, "")
end)

test("the Warrior's quake is where he stands when it lands", function()
	local player, _, root = hero("Warrior", v3())
	local _, left = monster("Grunt", v3(-11, 0, 0))
	local _, met = monster("Grunt", v3(18, 0, 0))
	send(player, "RequestAbility")
	task.wait(0.1)
	root.CFrame += v3(8, 0, 0)
	task.wait(0.5)
	check(left.Health == left.MaxHealth, "hit where he was")
	check(met.Health < met.MaxHealth, "missed where he is")
end)

for _, class in ipairs(CLASSES) do
	test(class .. ": the ultimate ticks as often as it says", function()
		local info = ClassData[class].Ultimate
		local player, hurtMe = hero(class, v3())
		local _, body = monster("Boss_Warlord", v3(0, 0, -(info.Range or 8)), { HealthScale = 100 })
		local friend, friendBody = hero("Mage", v3(3, 0, -(info.Range or 8)), "Friend")
		table.clear(seen)
		local pressed = os.clock()
		send(player, "RequestUltimate")
		send(player, "RequestUltimate")
		local ticks, last = {}, body.Health
		while os.clock() - pressed < 9 do
			task.wait()
			if body.Health < last then
				table.insert(ticks, os.clock() - pressed)
				check(last - body.Health == math.floor(info.Damage + 4 * 1.6 / (info.Ticks + 0.6) + 0.5), "damage of a tick")
				last = body.Health
			end
		end
		check(#ticks == info.Ticks, #ticks .. " ticks")
		for i, at in ipairs(ticks) do
			local want = info.Delay + (i - 1) * info.Interval
			check(near(at, want, 1.5 * FRAME), string.format("tick %d at %.3f, not %.3f", i, at, want))
			local drawn = false
			for _, entry in ipairs(seen) do
				drawn = drawn or near(entry.at - pressed, at, 1.5 * FRAME)
			end
			check(drawn, "nothing is seen at tick " .. i)
		end
		check(hurtMe.Health == hurtMe.MaxHealth and friendBody.Health == friendBody.MaxHealth, "a player was hurt")
		send(player, "RequestUltimate")
		task.wait(3)
		check(body.Health == last, "cooldown ignored")
	end)
end

test("hits hurt monsters and never players", function()
	for _, class in ipairs(CLASSES) do
		local player, mine = hero(class, v3())
		local friend, other = hero("Warrior", v3(0, 0, -4), "Friend")
		local model, body = monster("Boss_Warlord", v3(1, 0, -5))
		send(player, "RequestAttack", friend.Character)
		task.wait(1)
		check(body.Health < body.MaxHealth and other.Health == other.MaxHealth, "attacked a player, not the monster in front")
		send(player, "RequestAttack", model)
		send(player, "RequestAbility")
		task.wait(1)
		check(body.Health < body.MaxHealth, class .. " did nothing")
		check(mine.Health == mine.MaxHealth and other.Health == other.MaxHealth, class .. " hurt a player")
		leave(player)
		leave(friend)
		model:Destroy()
	end
end)

test("nonsense from a hostile client is ignored", function()
	local player, _, root = hero("Archer", v3())
	local far, farBody = monster("Grunt", v3(0, 0, -60))
	local dead, deadBody = monster("Grunt", v3(0, 0, -6))
	local gone = monster("Grunt", v3(0, 0, -6))
	local stored = monster("Grunt", v3(0, 0, -6))
	deadBody.Health = 0
	gone:Destroy()
	stored.Parent = game:GetService("ServerScriptService")
	local fake = Instance.new("Model")
	fake.Parent = workspace
	for _, junk in ipairs({ 5, "Grunt", {}, true, v3(), workspace, root, fake, far, dead, gone, stored }) do
		send(player, "RequestAttack", junk)
	end
	send(player, "RequestAttack")
	send(player, "RequestAbility", "x", 1e9)
	send(player, "RequestAwaken", 100)
	task.wait(1)
	check(farBody.Health == farBody.MaxHealth, "hit out of range")
	check(player.Character:GetAttribute("ActionSeq") == 2, "more than one swing and one skill")
	check(player.Character:GetAttribute("Awakened") == nil, "awakened without charge")
	fake:Destroy()
	local nobody = join("Nobody") -- has not chosen a class
	nobody:LoadCharacter()
	local close, body = monster("Grunt", v3(0, 0, -4))
	for _, name in ipairs({ "RequestAttack", "RequestAbility", "RequestUltimate", "RequestAwaken" }) do
		send(nobody, name, close)
	end
	task.wait(1)
	check(body.Health == body.MaxHealth, "somebody without a class fought")
	leave(nobody)
end)

test("cooldowns hold", function()
	for _, class in ipairs(CLASSES) do
		local info = ClassData[class]
		local player, _, root = hero(class, v3())
		local model, body = monster("Boss_Warlord", v3(0, 0, -5), { HealthScale = 1000 })
		local began = os.clock()
		while os.clock() - began < 5 do -- a client that clicks every frame
			send(player, "RequestAttack", model)
			task.wait()
		end
		task.wait(0.5)
		local hits = (body.MaxHealth - body.Health) / (info.BaseDamage + 4)
		check(hits <= math.floor(5 / info.AttackCooldown) + 1 and hits >= math.floor(4.6 / info.AttackCooldown), class .. " landed " .. hits .. " blows in 5 s")
		local from, first = #sent("PlayVFX"), os.clock()
		while os.clock() - first < WeaponSkills.Get(class, "RustySword").Cooldown - 0.1 do
			send(player, "RequestAbility")
			task.wait(0.1)
		end
		check(#sent("PlayVFX") - from == 1, class .. " cast during the cooldown")
		task.wait(0.2)
		send(player, "RequestAbility")
		check(#sent("PlayVFX") - from == 2, class .. " could not cast after the cooldown")
		leave(player)
		model:Destroy()
	end
end)

test("a blow does not land when its target died or was moved away", function()
	local player, _, root = hero("Warrior", v3())
	local model, body = monster("Grunt", v3(0, 0, -5))
	send(player, "RequestAttack", model)
	model:Destroy()
	task.wait(0.7)
	local other, otherBody = monster("Grunt", v3(0, 0, -5))
	send(player, "RequestAttack", other)
	root.CFrame += v3(500, 0, 0)
	task.wait(0.7)
	check(otherBody.Health == otherBody.MaxHealth, "hit from another place")
	root.CFrame -= v3(500, 0, 0)
	send(player, "RequestAttack", other)
	root.CFrame += v3(0, 0, 3) -- a step back is not enough to miss
	task.wait(0.5)
	check(otherBody.Health < otherBody.MaxHealth, "missed after one step")
end)

test("the dead and the departed do not act", function()
	for _, class in ipairs(CLASSES) do
		for _, ending in ipairs({ "dies", "leaves", "leaves, body stays" }) do
			for _, name in ipairs({ "RequestAttack", "RequestAbility", "RequestUltimate" }) do
				local player, mine = hero(class, v3())
				local at = class == "Mage" and name ~= "RequestAttack" and 33 or 5
				local model, body = monster("Boss_Warlord", v3(0, 0, -at), { HealthScale = 1000 })
				if name == "RequestAbility" and class ~= "Mage" then
					arm(player, "DragonFury") -- many ticks and fire
				end
				send(player, name, model)
				if ending == "dies" then
					mine.Health = 0
				else
					leave(player, ending ~= "leaves")
				end
				for _, again in ipairs({ "RequestAttack", "RequestAbility", "RequestUltimate", "RequestAwaken" }) do
					send(player, again, model)
				end
				task.wait(class == "Tank" and 8 or 5.2)
				check(body.Health == body.MaxHealth, class .. " " .. ending .. ", " .. name .. " still landed")
				if player.Parent then
					check(player.Character:FindFirstChildOfClass("Humanoid").Health > 0, "no new body")
					leave(player)
				end
				model:Destroy()
			end
		end
	end
end)

test("Tank: invulnerable means invulnerable, with or without his shield", function()
	local info = ClassData.Tank
	local player, body = hero("Tank", v3())
	local hit = { Damage = 50 }
	CombatService.EnemyAttack(player.Character, hit)
	check(body.MaxHealth - body.Health == 50, "plain hit")
	body.Health = body.MaxHealth
	send(player, "RequestAbility")
	CombatService.EnemyAttack(player.Character, hit)
	check(near(body.MaxHealth - body.Health, 50 * (1 - WeaponSkills.Get("Tank", "RustySword").Reduction)), "shield")
	body.Health = body.MaxHealth
	send(player, "RequestUltimate")
	local began = os.clock()
	while os.clock() - began < info.Ultimate.Invulnerable - 0.05 do
		CombatService.EnemyAttack(player.Character, hit)
		task.wait(0.1)
	end
	check(body.Health == body.MaxHealth, "hurt during the ultimate")
	task.wait(0.1)
	CombatService.EnemyAttack(player.Character, hit)
	check(body.MaxHealth - body.Health == 50, "protected for too long")
	-- the other way round, on a new body
	leave(player)
	player, body = hero("Tank", v3())
	send(player, "RequestUltimate")
	send(player, "RequestAbility")
	began = os.clock()
	while os.clock() - began < info.Ultimate.Invulnerable - 0.05 do
		CombatService.EnemyAttack(player.Character, hit)
		task.wait(0.1)
	end
	check(body.Health == body.MaxHealth, "the shield weakened the ultimate")
end)

test("Tank: a new body is not protected by the old one", function()
	local player, body = hero("Tank", v3())
	send(player, "RequestUltimate")
	body.Health = 0
	task.wait(5.2)
	body = player.Character:FindFirstChildOfClass("Humanoid")
	CombatService.EnemyAttack(player.Character, { Damage = 50 })
	check(body.MaxHealth - body.Health == 50, "still invulnerable")
end)

test("Tank: the taunt turns the monsters to him while it lasts", function()
	local tank, tankBody, root = hero("Tank", v3())
	local _, friendBody = hero("Mage", v3(0, 0, -6), "Friend") -- closer to the boss than the Tank wherever he stops
	monster("Boss_Warlord", v3(0, 0, -10), { Fights = true })
	send(tank, "RequestAbility")
	task.wait(0.35)
	local before = friendBody.Health
	task.wait(4.2)
	check(friendBody.Health == before, "the friend was attacked")
	check(tankBody.Health < tankBody.MaxHealth, "nobody attacked the Tank")
	task.wait(6)
	check(friendBody.Health < before or tankBody.Health <= 0, "the taunt never ended")
end)

test("changing equipment does not heal", function()
	local player, body = hero("Warrior", v3())
	local data = PlayerDataService.Get(player)
	body.Health = body.MaxHealth * 0.4
	for _ = 1, 5 do
		for _, armor in ipairs({ "VoidplateArmor", "ClothArmor" }) do
			data.Equipment.Armor = armor
			CombatService.SetupCharacter(player, player.Character)
			check(body.MaxHealth == ClassData.Warrior.BaseHealth + ItemData.Armor[armor].HealthBonus, "maximum")
			check(near(body.Health / body.MaxHealth, 0.4, 1e-6), "healed to " .. body.Health)
		end
	end
	body.Health = 0
	CombatService.SetupCharacter(player, player.Character)
	check(body.Health == 0, "raised the dead")
end)

local function charged(class)
	local player, body, root = hero(class, v3())
	player.Character:SetAttribute("AwakenCharge", 100)
	return player, body, root
end

test("the awakening charges and starts only when full", function()
	local player, body = hero("Warrior", v3())
	local character = player.Character
	local model, boss = monster("Boss_Warlord", v3(0, 0, -5), { HealthScale = 1000 })
	local last = 0
	for hit = 1, 40 do
		send(player, "RequestAwaken")
		check(character:GetAttribute("Awakened") == nil, "started at " .. last)
		send(player, "RequestAttack", model)
		task.wait(0.62)
		local now = character:GetAttribute("AwakenCharge") or 0
		check(near(now, math.min(100, hit * 2.5)), "charge after " .. hit .. " hits is " .. now)
		last = now
	end
	CombatService.EnemyAttack(character, { Damage = 1 })
	check(character:GetAttribute("AwakenCharge") == 100, "went over 100")
	send(player, "RequestAwaken")
	check(character:GetAttribute("Awakened") == "Warrior", "did not start")
	check(character:GetAttribute("AwakenCharge") == 0, "charge was not spent")
	send(player, "RequestAttack", model)
	task.wait(0.3)
	check(character:GetAttribute("AwakenCharge") == 0, "charges while awake")
end)

for _, class in ipairs(CLASSES) do
	test(class .. ": the awakening buffs, heals and ends on time", function()
		local info = ClassData[class]
		local form = info.Awakening
		local player, body = charged(class)
		local character = player.Character
		local model, boss = monster("Boss_Warlord", v3(0, 0, -5), { HealthScale = 1000 })
		body.Health = body.MaxHealth * 0.5
		send(player, "RequestAwaken")
		local began = os.clock()
		check(near(body.Health, body.MaxHealth * (0.5 + form.Heal), 0.01), "heal")
		check(near(body.WalkSpeed, info.MoveSpeed * form.Speed), "speed")
		CombatService.SetupCharacter(player, character)
		check(near(body.WalkSpeed, info.MoveSpeed * form.Speed), "speed lost when changing equipment")
		local before = body.Health
		CombatService.EnemyAttack(character, { Damage = 20 })
		check(near(before - body.Health, 20 * (1 - form.Reduction)), "reduction")
		send(player, "RequestAttack", model)
		task.wait(0.5)
		check(boss.MaxHealth - boss.Health == math.floor((info.BaseDamage + 4) * form.Damage + 0.5), "damage")
		character:SetAttribute("AwakenCharge", 100)
		send(player, "RequestAwaken")
		check(character:GetAttribute("AwakenCharge") == 100, "started twice")
		while character:GetAttribute("Awakened") and os.clock() - began < 30 do
			task.wait()
		end
		check(near(os.clock() - began, form.Duration, 1.5 * FRAME), "lasted " .. os.clock() - began)
		check(body.WalkSpeed == info.MoveSpeed, "speed stayed")
		before = body.Health
		CombatService.EnemyAttack(character, { Damage = 20 })
		check(before - body.Health == 20, "reduction stayed")
	end)
end

test("the awakening ends on death and on leaving", function()
	local player, body = charged("Mage")
	local old = player.Character
	send(player, "RequestAwaken")
	task.wait(1)
	body.Health = 0
	check(old:GetAttribute("Awakened") == nil, "still awake after death")
	task.wait(5.2)
	local character = player.Character
	check(character ~= old and character:GetAttribute("Awakened") == nil, "new body is awake")
	character:SetAttribute("AwakenCharge", 100)
	send(player, "RequestAwaken")
	check(character:GetAttribute("Awakened") == "Mage", "cannot awaken again")
	task.wait(10) -- the end of the first one passes: it must not stop the second
	check(character:GetAttribute("Awakened") == "Mage", "the old awakening ended the new one")
	leave(player)
	task.wait(16)
	local again = join("Again")
	PlayerDataService.Get(again).Class = "Mage"
	again:LoadCharacter()
	check(again.Character:GetAttribute("Awakened") == nil, "")
	leave(again)
end)

test("rewards follow the damage really dealt", function()
	local first, second = hero("Warrior", v3(0, 0, -1)), hero("Archer", v3(0, 0, 1), "Second")
	local one, two = PlayerDataService.Get(first), PlayerDataService.Get(second)
	local split
	local link = CombatService.EnemyDied.Event:Connect(function(_, contributions)
		split = {}
		for _, entry in ipairs(contributions) do
			split[entry.player] = entry.damage
		end
	end)
	local gold1, gold2, level = one.Gold, two.Gold, one.Level
	local deaths = 0
	local model, body = monster("Boss_Warlord", v3(0, 0, -6), { HealthScale = 0.2, OnDied = function()
		deaths += 1
	end })
	body.Health = 30 -- 110 of its 140 were taken by nobody
	send(second, "RequestAttack", model) -- 20
	task.wait(0.5)
	send(first, "RequestUltimate") -- 134, but only 10 are left
	task.wait(3)
	link:Disconnect()
	check(deaths == 1, deaths .. " deaths")
	check(split and split[second] == 20 and split[first] == 10, split and "split " .. tostring(split[first]) .. " / " .. tostring(split[second]) or "no death")
	local a, b = one.Gold - gold1, two.Gold - gold2
	check(a + b >= 148 and a + b <= 220 and near(b / a, 2, 0.05), "gold " .. a .. " / " .. b)
	check(one.Stats.Kills == 1 and two.Stats.Kills == 1, "kills")
end)

test("somebody who left does not break the reward of the others", function()
	local first, second = hero("Warrior", v3(0, 0, -1)), hero("Archer", v3(0, 0, 1), "Second")
	local model, body = monster("Grunt", v3(0, 0, -6))
	send(second, "RequestAttack", model)
	task.wait(0.4)
	leave(second)
	local gold = PlayerDataService.Get(first).Gold
	for _ = 1, 3 do
		send(first, "RequestAttack", model)
		task.wait(0.7)
	end
	check(not model.Parent, "still alive")
	check(PlayerDataService.Get(first).Gold > gold, "no reward")
end)

test("a monster hurts its victim once per swing, when the swing is seen", function()
	local player, body = hero("Warrior", v3())
	local model = monster("Grunt", v3(0, 0, -3), { Fights = true })
	local swung, blows, last = os.clock(), 0, body.Health
	model:GetAttributeChangedSignal("AttackSeq"):Connect(function()
		swung = os.clock()
	end)
	local began = os.clock()
	while os.clock() - began < 6 do
		task.wait()
		if body.Health < last then
			blows += 1
			check(near(os.clock() - swung, 0.3, 2 * FRAME), "landed after " .. os.clock() - swung)
			check(last - body.Health == EnemyData.Grunt.Damage, "size of the blow")
			last = body.Health
		end
	end
	local swings = model:GetAttribute("AttackSeq") -- the last one may still be on its way
	check((blows == swings or blows == swings - 1 and os.clock() - swung < 0.35) and blows >= 4, blows .. " blows in " .. swings .. " swings")
end)

test("a hero who appeared before his save loaded is set up when it does", function()
	local late = Instance.new("Player")
	late.Name, late.UserId = "Late", 999
	local load = PlayerDataService.Load
	late.Parent = game:GetService("Players")
	table.insert(team, late)
	game:GetService("Players").PlayerAdded:fire(late)
	local data = PlayerDataService.Get(late)
	PlayerDataService.Release(late) -- as if the store had not answered yet
	late:LoadCharacter()
	task.wait(1)
	check(late.Character:GetAttribute("Class") == nil, "set up without data")
	PlayerDataService.Load(late).Class = "Tank"
	task.wait(0.3)
	check(late.Character:GetAttribute("Class") == "Tank", "never set up")
	check(late.Character:FindFirstChildOfClass("Humanoid").MaxHealth == ClassData.Tank.BaseHealth + 10, "health")
end)

---------------------------------------------------------------- aiming

local function flat(offset)
	return v3(offset.X, 0, offset.Z)
end
local function lastCast(from)
	local shown = sent("PlayVFX", from)
	return shown[#shown].args
end
local CIRCLES = { Blast = true, Rain = true, Vortex = true }

for _, class in ipairs(CLASSES) do
	test(class .. ": aim: every skill goes where he points, not where he looks", function()
		for _, second in ipairs({ false, true }) do
			for weapon in pairs(ItemData.Weapons) do
				local player = hero(class, v3()) -- looks along -Z
				local skill = arm(player, WeaponSkills.Key(weapon, second), second)
				local range = skill.Range or 0
				local way = CFrame.Angles(0, math.rad(130), 0).LookVector -- behind him
				local studs = range > 0 and math.max(range * 0.6, 8) or 5
				local aim = way * studs + v3(0, 0.2, 0)
				local _, there = monster("Boss_Warlord", way * studs, { HealthScale = 1000 })
				local decoy = v3(0, 0, -math.max(range * 0.6, 8))
				local _, ahead = monster("Boss_Warlord", decoy, { HealthScale = 1000 })
				local pressed = os.clock()
				send(player, "RequestAbility", aim, second)
				local args = lastCast(pressed)
				check(args[7] == skill.Id and flat(args[2].LookVector - way).Magnitude < 0.001, skill.Name .. ": the hero sent is not turned")
				local goal = range == 0 and v3() or way * (CIRCLES[skill.Kind] and math.min(studs, range) or range)
				check((flat(args[3]) - goal).Magnitude < 0.01 and near(args[3].Y, 3), skill.Name .. ": target " .. tostring(args[3]))
				task.wait(skill.Contact + 0.7)
				if skill.Damage then
					check(lost(there) > 0, skill.Name .. ": missed what he aimed at")
					check(lost(ahead) == 0 or skill.Kind == "Chain" or skill.Radius and (goal - decoy).Magnitude <= skill.Radius + BODY, skill.Name .. ": hit where he looked")
				end
				leave(player)
				for _, model in ipairs(crowd) do
					model:Destroy()
				end
				table.clear(crowd)
			end
		end
	end)
end

test("aim: the point is clamped to the range; nonsense means straight ahead", function()
	local player, _, root = hero("Mage", v3())
	local skill = WeaponSkills.Get("Mage", "RustySword") -- Blast, 40 studs
	local data = PlayerDataService.Get(player)
	local function targetOf(aim)
		task.wait(0.05)
		while true do -- the cooldown of each class of junk
			local pressed = os.clock()
			send(player, "RequestAbility", aim)
			local shown = sent("PlayVFX", pressed)
			if #shown > 0 then
				return shown[1].args[3], shown[1].args[2]
			end
			task.wait(0.5)
		end
	end
	local target = targetOf(v3(300, 80, 0))
	check((target - v3(skill.Range, 3, 0)).Magnitude < 0.01, "far away: " .. tostring(target))
	target = targetOf(v3(0, -500, 7))
	check((target - v3(0, 3, 7)).Magnitude < 0.01, "deep below: " .. tostring(target))
	local under, turned = targetOf(v3(0, 0, 0))
	check((under - v3(0, 3, 0)).Magnitude < 0.11 and turned.LookVector.Z < -0.99, "under his own feet: " .. tostring(under))
	local none = 0 / 0
	for _, junk in ipairs({ v3(none, 0, 0), v3(0, none, 0), v3(5, 0, none), v3(math.huge, 0, 0), v3(0, -math.huge, 0), v3(1e30, 0, 1e30), v3(9000, 0, 0), "aim", 7, true, {}, root, CFrame.new(5, 0, 0) }) do
		target = targetOf(junk)
		check((target - v3(0, 3, -skill.Range)).Magnitude < 0.01, "junk aimed at " .. tostring(target))
	end
	check((targetOf(nil) - v3(0, 3, -skill.Range)).Magnitude < 0.01, "without an aim")
	check(data.Class == "Mage", "")
	-- anything but true is the first skill
	for _, junk in ipairs({ 1, "true", {}, false }) do
		task.wait(skill.Cooldown + 0.1)
		local pressed = os.clock()
		send(player, "RequestAbility", nil, junk)
		check(lastCast(pressed)[7] == "RustySword", "second = " .. tostring(junk))
	end
end)

test("aim: a few steps do not save a monster, running far does", function()
	local player = hero("Mage", v3())
	local skill = WeaponSkills.Get("Mage", "RustySword")
	local aim = v3(0, 0, -25)
	local edge = skill.Radius + EnemyData.Grunt.Size.X / 3
	local near1, nearBody = monster("Grunt", aim + v3(edge - 1, 0, 0), { HealthScale = 100 })
	local far1, farBody = monster("Grunt", aim - v3(edge - 1, 0, 0), { HealthScale = 100 })
	local _, never = monster("Grunt", aim - v3(0, 0, edge + 1), { HealthScale = 100 })
	send(player, "RequestAbility", aim)
	task.wait(0.1)
	near1:PivotTo(near1:GetPivot() + v3(6, 0, 0))
	far1:PivotTo(far1:GetPivot() - v3(12, 0, 0))
	task.wait(1)
	check(lost(nearBody) > 0, "he stood in the circle, took two steps and was missed")
	check(lost(farBody) == 0, "hit although he got away")
	check(lost(never) == 0, "hit without ever being in it")
	-- only the first of many ticks is that generous
	leave(player)
	local again = hero("Mage", v3(), "Again")
	local rain = arm(again, "CelestialEdge")
	local walker, walkerBody = monster("Boss_Warlord", aim + v3(rain.Radius + 1, 0, 0), { HealthScale = 100 })
	send(again, "RequestAbility", aim)
	walker:PivotTo(walker:GetPivot() + v3(5, 0, 0))
	task.wait(4)
	check(lost(walkerBody) == SkillService.HitDamage(rain, 4), "rained on outside: " .. lost(walkerBody))
end)

for _, class in ipairs(CLASSES) do
	test(class .. ": aim: the ultimate falls on the point", function()
		local info = ClassData[class].Ultimate
		local player = hero(class, v3())
		local range = info.Range or 0
		local aim = v3(range > 0 and range - 6 or 10, 0, 0)
		local _, under = monster("Boss_Warlord", aim, { HealthScale = 1000 })
		local _, away = monster("Boss_Warlord", aim - v3(info.Radius + 8 + (range == 0 and 10 or 0), 0, 0), { HealthScale = 1000 })
		local pressed = os.clock()
		send(player, "RequestUltimate", aim)
		local args = lastCast(pressed)
		check(args[1] == "Ult" .. class and near(args[2].LookVector.X, 1), "not turned")
		check((flat(args[3]) - v3(range > 0 and aim.X or 0, 0, 0)).Magnitude < 0.01, "target " .. tostring(args[3]))
		task.wait(8)
		check(lost(under) > 0 and lost(away) == 0, "hit elsewhere")
	end)
end

test("basic attack: the hint, else the best in front, else a swing at nobody", function()
	local player, _, root = hero("Archer", v3())
	local info = ClassData.Archer
	local ahead, aheadBody = monster("Grunt", v3(0, 0, -20), { HealthScale = 100 })
	local side, sideBody = monster("Grunt", v3(20, 0, -20), { HealthScale = 100 })
	local back, backBody = monster("Grunt", v3(0, 0, 12), { HealthScale = 100 })
	local last = {}
	local function struck(hint, aim)
		task.wait(info.AttackCooldown + 0.05)
		send(player, "RequestAttack", hint, aim)
		task.wait(0.5)
		local hit = {}
		for name, body in pairs({ ahead = aheadBody, side = sideBody, back = backBody }) do
			if body.Health < (last[name] or body.MaxHealth) then
				table.insert(hit, name)
			end
			last[name] = body.Health
		end
		return table.concat(hit, " ")
	end
	check(struck(back) == "back", "the hint, even behind him")
	check(struck(back, v3(0, 0, -20)) == "back", "the hint counts more than the aim")
	check(struck(nil) == "ahead", "straight ahead")
	check(struck(nil, v3(19, 0, -19)) == "side", "toward the aim")
	check(struck(nil, v3(4, 0, -20)) == "ahead", "a little beside it")
	check(struck(nil, v3(0, 0, 30)) == "back", "aiming backwards")
	check(struck(root, v3(0 / 0, 0, 0)) == "ahead", "nonsense")
	task.wait(1)
	local pressed, seq = os.clock(), player.Character:GetAttribute("ActionSeq")
	send(player, "RequestAttack", nil, v3(-30, 0, 0))
	local args = lastCast(pressed)
	check(args[1] == "Attack" and args[2].LookVector.X < -0.99 and (args[3] - v3(-30, 3, 0)).Magnitude < 0.01, "the swing at nobody: " .. tostring(args[3]))
	check(player.Character:GetAttribute("ActionSeq") == seq + 1, "no swing")
	send(player, "RequestAttack", ahead)
	check(player.Character:GetAttribute("ActionSeq") == seq + 1, "swinging at nobody is free")
	task.wait(1)
	check(struck(nil, v3(-30, 0, 0)) == "", "somebody was hurt")
	local far, farBody = monster("Grunt", v3(0, 0, -70))
	for _, one in ipairs({ ahead, side, back }) do
		one:Destroy()
	end
	send(player, "RequestAttack", far, v3(0, 0, -70))
	task.wait(1)
	check(lost(farBody) == 0, "out of reach")
end)

test("Warriors and Guardians also strike the others in front, for half", function()
	for _, class in ipairs(CLASSES) do
		local player = hero(class, v3())
		local full = ClassData[class].BaseDamage + 4
		local main, mainBody = monster("Grunt", v3(0, 0, -5), { HealthScale = 100 })
		local _, side = monster("Grunt", v3(6, 0, -4), { HealthScale = 100 })
		local _, behind = monster("Grunt", v3(0, 0, 7), { HealthScale = 100 })
		local _, beyond = monster("Grunt", v3(0, 0, -45), { HealthScale = 100 })
		send(player, "RequestAttack", main)
		task.wait(0.5)
		check(lost(mainBody) == full, class .. " main")
		check(lost(side) == ((class == "Warrior" or class == "Tank") and full / 2 or 0), class .. " side: " .. lost(side))
		check(lost(behind) == 0 and lost(beyond) == 0, class .. " somebody behind or far")
		leave(player)
		for _, model in ipairs(crowd) do
			model:Destroy()
		end
		table.clear(crowd)
	end
end)

---------------------------------------------------------------- second skills and buffs

test("each skill has its own cooldown; Ready gives the first one back", function()
	local player = hero("Mage", v3())
	local data = PlayerDataService.Get(player)
	arm(player, "KnightBlade")
	local second = arm(player, "CelestialEdge2", true)
	local function casts(from, id)
		local count = 0
		for _, message in ipairs(sent("PlayVFX", from)) do
			count += message.args[7] == id and 1 or 0
		end
		return count
	end
	local from = os.clock()
	send(player, "RequestAbility")
	send(player, "RequestAbility", nil, true)
	check(casts(from, "KnightBlade") == 1 and casts(from, "CelestialEdge2") == 1, "one holds the other back")
	send(player, "RequestAbility") -- ready again at once
	check(casts(from, "KnightBlade") == 2, "Ready did nothing")
	send(player, "RequestAbility")
	send(player, "RequestAbility", nil, true)
	check(casts(from, "KnightBlade") == 2 and casts(from, "CelestialEdge2") == 1, "without cooldown")
	check(said(player, "Segunda habilidade em recarga (30s)", from) and said(player, "Habilidade em recarga (9s)", from), "not told")
	local kinds = {}
	for _, message in ipairs(sent("Notify", from)) do
		if message.to == player and message.args[3] then
			table.insert(kinds, message.args[2] .. message.args[3])
		end
	end
	check(table.concat(kinds, " ") == "ability9 ability230 ability9", "told: " .. table.concat(kinds, " "))
	-- another weapon, the altar and a new body do not shorten it
	data.Level, data.Gold = 50, 100000
	data.OwnedWeapons.IronSword = true
	while os.clock() - from < second.Cooldown - 0.6 do
		send(player, "RequestEquipItem", "Weapons", os.clock() % 2 < 1 and "IronSword" or "RustySword")
		send(player, "RequestSwapSkill", "IronSword", "RustySword", true)
		if near(os.clock() - from, 15, 0.3) then
			player:LoadCharacter()
		end
		send(player, "RequestAbility", nil, true)
		task.wait(0.5)
	end
	check(casts(from, "CelestialEdge2") + casts(from, "IronSword2") == 1, "cast during the cooldown")
	task.wait(1)
	send(player, "RequestAbility", nil, true)
	check(casts(from, "CelestialEdge2") + casts(from, "IronSword2") == 2, "not after it")
end)

local function endOf(player, name)
	local till = player.Character:GetAttribute("Buff" .. name)
	return till and till - workspace:GetServerTimeNow()
end

test("buffs: the attributes say when each ends, and it does", function()
	for _, class in ipairs(CLASSES) do
		for weapon in pairs(ItemData.Weapons) do
			local player = hero(class, v3())
			local skill = arm(player, weapon .. "2", true)
			local character = player.Character
			local want = {}
			for name, amount in pairs(skill.Buff or {}) do
				if name ~= "Party" and name ~= "Ready" then
					want[name] = (name == "Immune" or name == "Hidden") and amount or skill.Duration
				end
			end
			want.Guard = skill.Reduction and skill.Duration
			send(player, "RequestAbility", nil, true)
			local label = class .. " " .. skill.Name
			check(character:GetAttribute("BuffElement") == (next(want) and skill.Element or nil), label .. ": element")
			local began = os.clock()
			for _, name in ipairs({ "Power", "Speed", "Haste", "Steal", "Regen", "Immune", "Hidden", "Guard" }) do
				check((endOf(player, name) == nil) == (want[name] == nil) and (not want[name] or near(endOf(player, name), want[name])), label .. ": " .. name)
			end
			while next(want) and os.clock() - began < 12 do
				task.wait()
				for name, seconds in pairs(want) do
					if not character:GetAttribute("Buff" .. name) then
						check(near(os.clock() - began, seconds, 5 * FRAME), label .. ": " .. name .. " ended after " .. os.clock() - began)
						want[name] = nil
						break
					end
				end
			end
			check(next(want) == nil and character:GetAttribute("BuffElement") == nil, label .. ": never ends")
			leave(player)
		end
	end
end)

test("buffs: power, haste, steal, regeneration, guard and immunity do what they say", function()
	local player, body, root = hero("Warrior", v3())
	local model, target = monster("Boss_Warlord", v3(0, 0, -5), { HealthScale = 1000 })
	local function strike()
		local before = target.Health
		send(player, "RequestAttack", model)
		task.wait(0.25)
		return before - target.Health
	end
	local function hurt()
		local before = body.Health
		CombatService.EnemyAttack(player.Character, { Damage = 40 })
		return before - body.Health
	end
	check(strike() == 20 and hurt() == 40, "plain")
	task.wait(1)
	BuffService.Add(player, "Power", 0.5, 2, "Fire")
	check(strike() == 30, "power")
	task.wait(2)
	check(strike() == 20, "power stays")
	BuffService.Add(player, "Guard", 0.25, 1, "Fire")
	check(hurt() == 30, "guard")
	BuffService.Add(player, "Immune", 1, 0.5, "Fire")
	check(hurt() == 0, "immune")
	task.wait(0.52)
	check(hurt() == 30, "immune for too long")
	task.wait(1)
	BuffService.Add(player, "Steal", 0.1, 1, "Blood")
	body.Health = 50
	strike()
	check(near(body.Health, 52), "stole " .. body.Health - 50)
	task.wait(1)
	body.Health = 50
	BuffService.Add(player, "Regen", 0.05, 4, "Sun")
	task.wait(1)
	BuffService.Add(player, "Regen", 0.05, 4, "Sun") -- again: it goes on, it does not double
	task.wait(6)
	check(near(body.Health, 50 + body.MaxHealth * 0.05 * 5, 0.5), "healed " .. body.Health - 50)
	-- haste
	local function swings(seconds)
		local from, count = os.clock(), target.Health
		while os.clock() - from < seconds do
			send(player, "RequestAttack", model)
			task.wait()
		end
		task.wait(0.3)
		return (count - target.Health) / 20
	end
	check(near(player.Character:GetAttribute("AttackWait"), 0.6), "AttackWait")
	local plain = swings(6)
	BuffService.Add(player, "Haste", 0.4, 6, "Storm")
	check(near(player.Character:GetAttribute("AttackWait"), 0.36), "AttackWait with haste")
	local fast = swings(6)
	check(near(fast / plain, 1 / 0.6, 0.12), "haste: " .. plain .. " and " .. fast)
	check(near(player.Character:GetAttribute("AttackWait"), 0.6), "AttackWait afterwards")
	check(root.Parent ~= nil, "")
end)

test("buffs: twice does not add up; the stronger counts, the longer goes on", function()
	local player = hero("Warrior", v3())
	local function power()
		return (BuffService.Get(player, "Power"))
	end
	BuffService.Add(player, "Power", 0.2, 6, "Steel")
	BuffService.Add(player, "Power", 0.5, 2, "Fire")
	BuffService.Add(player, "Power", 0.3, 1, "Ice")
	check(power() == 0.5 and near(endOf(player, "Power"), 6), "the stronger")
	task.wait(1.5)
	check(power() == 0.5, "a weaker one cut it short")
	task.wait(1)
	check(power() == 0.2, "the strong one stays: " .. power())
	BuffService.Add(player, "Power", 0.2, 6, "Steel")
	check(near(endOf(player, "Power"), 6), "not refreshed")
	task.wait(5.9)
	check(power() == 0.2, "over too early")
	task.wait(0.2)
	check(power() == 0 and endOf(player, "Power") == nil, "never over")
	for _, junk in ipairs({ 0, -1 }) do
		BuffService.Add(player, "Power", junk, 3, "Steel")
		BuffService.Add(player, "Power", 0.4, junk, "Steel")
	end
	check(power() == 0, "nothing for nothing")
	-- the same shield again
	arm(player, "SoldierSword2", true)
	send(player, "RequestAbility", nil, true)
	BuffService.Add(player, "Guard", 0.1, 60, "Steel")
	check(BuffService.Get(player, "Guard") == 0.35, "a weak long shield under a strong one")
	task.wait(5.1)
	check(BuffService.Get(player, "Guard") == 0.1, "the strong shield lasted too long")
end)

test("speed: whatever begins and ends in between, it comes back", function()
	local player, body = hero("Warrior", v3())
	local data = PlayerDataService.Get(player)
	local base = ClassData.Warrior.MoveSpeed
	local form = ClassData.Warrior.Awakening
	data.OwnedArmor.ChainmailArmor = true
	BuffService.Add(player, "Speed", 0.5, 3, "Storm")
	check(near(body.WalkSpeed, base * 1.5), "buff")
	player.Character:SetAttribute("AwakenCharge", 100)
	send(player, "RequestAwaken")
	check(near(body.WalkSpeed, base * 1.5 * form.Speed), "with the awakening")
	send(player, "RequestEquipItem", "Armor", "ChainmailArmor")
	check(near(body.WalkSpeed, base * 1.5 * form.Speed), "with other armour")
	task.wait(3.1)
	check(near(body.WalkSpeed, base * form.Speed), "the buff ended first")
	data.Level, data.Passives = 40, { ReachRoot = 5, ReachStep = 3 }
	data.Gold = 0
	send(player, "RequestLearnPassive", "ReachStep")
	local quick = PassiveService.Stats(player).Speed
	check(quick > 1.07 and near(body.WalkSpeed, base * form.Speed * quick), "with a new passive")
	task.wait(form.Duration - 3.5)
	BuffService.Add(player, "Speed", 0.2, 3, "Storm")
	task.wait(1)
	check(near(body.WalkSpeed, base * 1.2 * quick), "the awakening ended first")
	task.wait(2.5)
	check(near(body.WalkSpeed, base * quick, 1e-6), "at the end")
	for _ = 1, 40 do
		BuffService.Add(player, "Speed", 0.3, 0.1, "Storm")
		send(player, "RequestEquipItem", "Armor", "ClothArmor")
		task.wait(0.07)
	end
	task.wait(0.3)
	check(near(body.WalkSpeed, base * quick, 1e-6), "worn to " .. body.WalkSpeed)
end)

test("buffs end on death, and the new body has none", function()
	local player, body = hero("Warrior", v3())
	arm(player, "CelestialEdge2", true)
	send(player, "RequestAbility", nil, true)
	BuffService.Add(player, "Regen", 0.1, 60, "Sun")
	local old = player.Character
	check(old:GetAttribute("BuffPower") and old:GetAttribute("BuffImmune"), "no buff")
	task.wait(0.5)
	body.Health = 0
	for _, name in ipairs({ "Power", "Speed", "Immune", "Regen", "Element" }) do
		check(old:GetAttribute("Buff" .. name) == nil, name .. " outlives him")
	end
	task.wait(2)
	check(body.Health == 0, "healed in his grave")
	task.wait(3.3)
	local newBody = player.Character:FindFirstChildOfClass("Humanoid")
	check(newBody.WalkSpeed == ClassData.Warrior.MoveSpeed and player.Character:GetAttribute("BuffPower") == nil, "the new body is buffed")
	CombatService.EnemyAttack(player.Character, { Damage = 50 })
	check(lost(newBody) == 50, "the new body is immune")
	-- a new body without dying
	BuffService.Add(player, "Speed", 0.5, 3, "Sun")
	player:LoadCharacter()
	task.wait(0.1)
	newBody = player.Character:FindFirstChildOfClass("Humanoid")
	check(newBody.WalkSpeed == ClassData.Warrior.MoveSpeed and not BuffService.Has(player, "Speed"), "carried over")
	BuffService.Add(player, "Speed", 0.2, 6, "Sun")
	task.wait(3.2) -- the end of the old one passes
	check(near(newBody.WalkSpeed, ClassData.Warrior.MoveSpeed * 1.2), "the old end stopped the new buff")
end)

test("party: the friends around get the strength, but neither immunity nor the dark", function()
	local mage, mageBody = hero("Mage", v3())
	local _, friendBody = hero("Archer", v3(20, 0, 0), "Friend")
	local friend, far = team[2], hero("Tank", v3(40, 0, 0), "Far")
	local skill = arm(mage, "SolarBrand2", true)
	mageBody.Health, friendBody.Health = 20, 20
	send(mage, "RequestAbility", nil, true)
	check(BuffService.Get(friend, "Power") == skill.Buff.Power and friend.Character:GetAttribute("BuffElement") == "Sun", "the friend got nothing")
	check(not BuffService.Has(far, "Power"), "too far away")
	task.wait(skill.Duration + 0.5)
	for _, body in ipairs({ mageBody, friendBody }) do
		check(near(body.Health, 20 + body.MaxHealth * skill.Buff.Regen * skill.Duration, 0.5), "healed to " .. body.Health)
	end
	BuffService.Cast(mage, { Duration = 3, Element = "Void", Reduction = 0.5, Buff = { Immune = 2, Hidden = 2, Haste = 0.2, Party = 30 } }, v3(0, 3, 0), 30)
	check(BuffService.Has(friend, "Haste") and not BuffService.Has(friend, "Immune") and not BuffService.Has(friend, "Hidden") and not BuffService.Has(friend, "Guard"), "gave away what is his own")
	check(BuffService.Has(mage, "Immune") and BuffService.Has(mage, "Hidden") and BuffService.Has(mage, "Guard"), "his own")
end)

test("hidden: the monsters lose him until he strikes or it ends", function()
	local player, body, root = hero("Mage", v3())
	local skill = arm(player, "VoidReaper2", true)
	local model, foe = monster("Boss_Warlord", v3(0, 0, -7), { Fights = true, HealthScale = 1000 })
	EnemyAI.SetTaunt(model, player, 60)
	while not model:GetAttribute("AttackSeq") do
		task.wait()
	end
	send(player, "RequestAbility", nil, true) -- in the middle of the swing
	local before, swings = body.Health, model:GetAttribute("AttackSeq")
	task.wait(skill.Buff.Immune + 0.5)
	check(body.Health == before and model:GetAttribute("AttackSeq") == swings, "struck while hidden")
	send(player, "RequestAttack", nil, v3(0, 0, 40)) -- at nobody
	check(BuffService.Has(player, "Hidden"), "a swing at the air gave him away")
	task.wait(skill.Buff.Hidden - skill.Buff.Immune - 0.6)
	check(model:GetAttribute("AttackSeq") == swings, "seen too early")
	task.wait(1.5)
	check(model:GetAttribute("AttackSeq") > swings, "never seen again")
	for _, blow in ipairs({ { "RequestAttack", model }, { "RequestAbility" }, { "RequestUltimate" } }) do
		task.wait(1)
		body.Health = body.MaxHealth
		BuffService.Add(player, "Hidden", 1, 30, "Void")
		send(player, blow[1], blow[2])
		check(not BuffService.Has(player, "Hidden") and player.Character:GetAttribute("BuffHidden") == nil, blow[1] .. " did not give him away")
	end
	-- a friend is chased meanwhile
	local friend, friendBody = hero("Tank", v3(6, 0, -7), "Friend")
	BuffService.Add(player, "Hidden", 1, 30, "Void")
	body.Health = body.MaxHealth
	task.wait(3)
	check(friendBody.Health < friendBody.MaxHealth and body.Health == body.MaxHealth, "the friend is not chased")
	check(lost(foe) > 0 and root.Parent and friend.Parent, "")
end)

test("nobody is immune for long: every weapon, Ready, passives, spamming", function()
	local fastest = 0.88 -- the whole Reach branch
	for _, class in ipairs(CLASSES) do
		local most = 0
		for weapon in pairs(ItemData.Weapons) do
			for _, second in ipairs({ false, true }) do
				local skill = WeaponSkills.Get(class, WeaponSkills.Key(weapon, second))
				local buff = skill.Buff or {}
				check(second or not buff.Immune and not buff.Ready, class .. " " .. skill.Name .. ": Ready could repeat it")
				check(not (skill.Reduction and skill.Reduction >= 0.9), skill.Name .. ": a shield like immunity")
				most = math.max(most, (buff.Immune or 0) / (skill.Cooldown * fastest))
			end
		end
		local ultimate = ClassData[class].Ultimate
		most += (ultimate.Invulnerable or 0) / (ultimate.Cooldown * fastest)
		check(most < 0.35, class .. string.format(" can be immune %d%% of the time", most * 100))
		-- and played: he presses everything all the time and always holds the best weapon
		local player, body = hero(class, v3())
		local data = PlayerDataService.Get(player)
		data.Level, data.Gold = 90, 1e7
		data.Passives = { ReachRoot = 5, ReachWave = 4, ReachMind = 4, ReachSky = 3, ReachSea = 2, ReachStep = 4, ReachEcho = 1 }
		for weapon in pairs(ItemData.Weapons) do
			data.OwnedWeapons[weapon] = true
		end
		PassiveService.Changed:Fire(player)
		local safe, taken, turn, began = 0, 0, 0, os.clock()
		local weapons = { "CelestialEdge", "SolarBrand", "VoidReaper", "KnightBlade" }
		while os.clock() - began < 120 do
			turn += 1
			send(player, "RequestEquipItem", "Weapons", weapons[turn % #weapons + 1])
			send(player, "RequestAbility", nil, true)
			send(player, "RequestAbility")
			send(player, "RequestUltimate")
			body.Health = body.MaxHealth
			local before = body.Health
			CombatService.EnemyAttack(player.Character, { Damage = 100 })
			safe += body.Health == before and 1 or 0
			taken += before - body.Health
			player.Character:SetAttribute("AwakenCharge", 100)
			send(player, "RequestAwaken")
			task.wait(0.25)
		end
		check(safe / turn < 0.4 and taken / turn > 20, string.format("%s: immune %d%% of two minutes, %d%% of the damage taken", class, safe / turn * 100, taken / turn))
		leave(player)
	end
end)

---------------------------------------------------------------- blacksmith and passives

test("levels and refines count in blows, skills, fire and the ultimate", function()
	local player = hero("Mage", v3())
	local data = PlayerDataService.Get(player)
	data.WeaponLevels, data.WeaponRefine = { RustySword = 21 }, { RustySword = 5 }
	local skill = arm(player, "FlameEdge")
	local weapon, scale = WeaponPower.Damage(data, "RustySword"), WeaponPower.SkillScale(data, "RustySword")
	check(player.Character:GetAttribute("WeaponRefine") == 5 and weapon > 20 and scale > 1.5, "attribute")
	local model, body = monster("Boss_Warlord", v3(0, 0, -skill.Range), { HealthScale = 1000 })
	send(player, "RequestAbility")
	task.wait(skill.Contact + 0.1)
	local hit = lost(body)
	check(hit == math.floor(skill.Damage * scale + weapon + 0.5), "skill: " .. hit)
	task.wait(5)
	check(math.abs(lost(body) - hit - skill.Burn[1] * scale * skill.Burn[2]) <= 1, "fire: " .. lost(body) - hit)
	model:Destroy()
	local close, closeBody = monster("Boss_Warlord", v3(0, 0, -20), { HealthScale = 1000 })
	send(player, "RequestAttack", close)
	task.wait(0.6)
	check(lost(closeBody) == ClassData.Mage.BaseDamage + weapon, "blow: " .. lost(closeBody))
	local before = closeBody.Health
	local info = ClassData.Mage.Ultimate
	send(player, "RequestUltimate")
	task.wait(4)
	check(before - closeBody.Health == info.Ticks * math.floor(info.Damage + weapon * 1.6 / (info.Ticks + 0.6) + 0.5), "ultimate: " .. before - closeBody.Health)
	-- the look of another weapon: its own refine is shown, the power stays
	data.OwnedWeapons.KnightBlade, data.WeaponRefine.KnightBlade = true, 2
	send(player, "RequestEquipItem", "WeaponSkin", "KnightBlade")
	check(player.Character:GetAttribute("WeaponRefine") == 2, "refine of the look")
end)

test("passives: size, reach, cooldown and speed", function()
	local player, body = hero("Mage", v3())
	local data = PlayerDataService.Get(player)
	data.Level = 60
	data.Passives = { ReachRoot = 5, ReachStep = 4, ReachWave = 4, ReachArm = 3, ReachWind = 2, ReachMind = 4, ReachSky = 3 }
	send(player, "RequestLearnPassive", "ReachWind")
	local stats = PassiveService.Stats(player)
	check(stats.SkillReach > 1.4 and stats.AttackReach > 1.29 and stats.Cooldown < 0.93, "the totals")
	check(near(body.WalkSpeed, ClassData.Mage.MoveSpeed * stats.Speed), "speed " .. body.WalkSpeed)
	local skill = WeaponSkills.Get("Mage", "RustySword")
	local wide = skill.Radius * stats.SkillReach + BODY
	local _, inside = monster("Boss_Warlord", v3(wide - 0.5, 0, -30), { HealthScale = 1000 })
	local _, outside = monster("Boss_Warlord", v3(-wide - 0.5, 0, -30), { HealthScale = 1000 })
	local pressed = os.clock()
	send(player, "RequestAbility", v3(0, 0, -30))
	check(near(player.Character:GetAttribute("SkillReach"), stats.SkillReach), "SkillReach")
	check(near(flat(lastCast(pressed)[3]).Magnitude, 30), "target")
	task.wait(1)
	check(lost(inside) > 0 and lost(outside) == 0, "size of the circle")
	while os.clock() - pressed < skill.Cooldown * stats.Cooldown - 0.05 do
		task.wait()
	end
	send(player, "RequestAbility")
	check(#sent("PlayVFX", pressed + 1) == 0, "too early")
	task.wait(0.1)
	send(player, "RequestAbility")
	check(#sent("PlayVFX", pressed + 1) == 1, "no shorter cooldown")
	local reach = ClassData.Mage.AttackRange * stats.AttackReach + 4 + BODY
	local at, atBody = monster("Boss_Warlord", v3(0, 0, reach - 0.5), { HealthScale = 1000 })
	send(player, "RequestAttack", at)
	task.wait(1)
	check(lost(atBody) > 0, "arm too short")
	at:PivotTo(at:GetPivot() + v3(0, 0, 1))
	local before = atBody.Health
	send(player, "RequestAttack", at)
	task.wait(1)
	check(atBody.Health == before, "arm too long")
	-- every third skill is larger
	data.Passives.ReachSea = 2
	send(player, "RequestLearnPassive", "ReachEcho")
	stats = PassiveService.Stats(player)
	check(stats.ThirdEcho, "no echo")
	local sizes = {}
	for i = 1, 3 do
		task.wait(10)
		send(player, "RequestAbility")
		sizes[i] = player.Character:GetAttribute("SkillReach") / stats.SkillReach
	end
	check(math.abs(math.max(table.unpack(sizes)) - 1.4) < 0.001 and math.abs(sizes[1] + sizes[2] + sizes[3] - 3.4) < 0.001, "echo")
	local ultimate = ClassData.Mage.Ultimate.Cooldown * stats.Cooldown
	pressed = os.clock()
	send(player, "RequestUltimate")
	task.wait(ultimate - 0.1)
	send(player, "RequestUltimate")
	check(#sent("PlayVFX", pressed + 1) == 0, "ultimate too early")
	task.wait(0.2)
	send(player, "RequestUltimate")
	check(#sent("PlayVFX", pressed + 1) == 1, "ultimate: no shorter cooldown")
end)

test("passives: damage of blows and skills, bosses, awakened, critical", function()
	local player = hero("Warrior", v3())
	local data = PlayerDataService.Get(player)
	data.Level = 90
	data.Passives = { DamageRoot = 5, DamageFist = 4, DamageEye = 3, DamageHunter = 3, DamageForm = 2 }
	local random = math.random
	math.random = function(low, high)
		return high and low or 0.99 -- never critical
	end
	send(player, "RequestLearnPassive", "DamageForm")
	local stats = PassiveService.Stats(player)
	check(stats.AttackDamage > stats.SkillDamage and stats.SkillDamage > 1 and stats.BossDamage > 1.1 and stats.AwakenedDamage > 1.1 and stats.CritChance > 0, "the totals")
	local boss, bossBody = monster("Boss_Warlord", v3(0, 0, -5), { HealthScale = 1000 })
	local function strike(name)
		local before = bossBody.Health
		send(player, name, name == "RequestAttack" and boss or nil)
		task.wait(1)
		return before - bossBody.Health
	end
	local skill = SkillService.HitDamage(WeaponSkills.Get("Warrior", "RustySword"), 4)
	check(strike("RequestAttack") == math.floor(20 * stats.AttackDamage * stats.BossDamage + 0.5), "blow on a boss")
	check(strike("RequestAbility") == math.floor(skill * stats.SkillDamage * stats.BossDamage + 0.5), "skill on a boss")
	math.random = function(low, high)
		return high and low or 0
	end
	local from = os.clock()
	check(strike("RequestAttack") == math.floor(20 * stats.AttackDamage * stats.BossDamage * stats.CritDamage + 0.5), "critical")
	local shown = sent("PlayDamageEffect", from)
	check(#shown == 1 and shown[1].args[4] == true, "the number does not know that it is critical")
	math.random = random
	boss:Destroy()
	math.random = function(low, high)
		return high and low or 0.99
	end
	local grunt, small = monster("Grunt", v3(0, 0, -5), { HealthScale = 1000 })
	player.Character:SetAttribute("AwakenCharge", 100)
	send(player, "RequestAwaken")
	send(player, "RequestAttack", grunt)
	task.wait(1)
	check(lost(small) == math.floor(20 * ClassData.Warrior.Awakening.Damage * stats.AttackDamage * stats.AwakenedDamage + 0.5), "awakened: " .. lost(small))
	math.random = random
end)

---------------------------------------------------------------- the altar and the second skills

test("altar: second with second, apart from the first ones", function()
	local player, data = owner(50, 10000, "KnightBlade", "DragonFury")
	send(player, "RequestSwapSkill", "RustySword", "DragonFury", true)
	check(data.WeaponSkills.RustySword2 == "DragonFury2" and data.WeaponSkills.DragonFury2 == "RustySword2" and count(data.WeaponSkills) == 2, "exchanged")
	check(data.Gold == 7000 and said(player, "Fúria do Dragão agora está em Espada Enferrujada!"), "price or notice")
	local character = player.Character
	check(character:GetAttribute("WeaponSkill2") == "DragonFury2" and character:GetAttribute("WeaponSkill") == "RustySword", "attributes")
	send(player, "RequestAbility", nil, true)
	check(BuffService.Get(player, "Power") == 0.55, "the new skill is not the one he uses")
	send(player, "RequestSwapSkill", "RustySword", "KnightBlade")
	check(data.WeaponSkills.RustySword == "KnightBlade" and data.WeaponSkills.RustySword2 == "DragonFury2" and data.Gold == 6750, "the first ones, after it")
	send(player, "RequestSwapSkill", "DragonFury", "RustySword", true)
	check(data.WeaponSkills.RustySword2 == nil and data.WeaponSkills.DragonFury2 == nil, "home again")
	local gold = data.Gold
	for _, junk in ipairs({ 1, "true", {}, v3() }) do
		send(player, "RequestSwapSkill", "RustySword", "DragonFury", junk)
	end
	send(player, "RequestSwapSkill", "RustySword2", "DragonFury2", true)
	check(data.Gold == gold and count(data.WeaponSkills) == 2, "nonsense was accepted")
	-- a second skill never lands in the place of a first
	data.WeaponSkills.RustySword2 = "KnightBlade"
	check(WeaponSkills.IdOn(data, "RustySword", true) == "RustySword2", "a broken save")
end)

return { failed = #failures > 0, summary = passed .. " checks passed, " .. #failures .. " failed" }
