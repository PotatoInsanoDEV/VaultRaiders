-- The first skill of every weapon cast once on the real server: against one boss and against
-- eight monsters that run at the hero. Shown: damage in all, and per second of cooldown.
--   base     on the starting weapon, as after moving the skill to it
--   own      on the weapon it was born in
-- Then what the second skill is worth: damage per second on one boss of a hero who strikes
-- and casts for half a minute with that weapon, without and with it.
local Services = game:GetService("ServerScriptService").Server.Services
local Modules = game:GetService("ReplicatedStorage").Modules
local ItemData = require(Modules.ItemData)
local WeaponSkills = require(Modules.WeaponSkills)
local PlayerDataService = require(Services.PlayerDataService)
require(Services.CombatService)
local EnemySpawner = require(Services.EnemySpawner)

local v3 = Vector3.new
local IDS = {}
for id in pairs(ItemData.Weapons) do
	table.insert(IDS, id)
end
table.sort(IDS, function(a, b)
	return ItemData.Weapons[a].BaseDamage < ItemData.Weapons[b].BaseDamage
end)

local function measure(class, id, weapon, crowd)
	local player = join(class)
	local data = PlayerDataService.Get(player)
	data.Class, data.Equipment.Weapon = class, weapon
	data.OwnedWeapons[weapon] = true
	data.WeaponSkills[weapon] = id ~= weapon and id or nil
	player:LoadCharacter()
	local root = player.Character.PrimaryPart
	root.CFrame = CFrame.new(0, 3, 0)
	local skill = WeaponSkills.Get(class, id)
	-- around the point the skill goes to, as a player who aims well would have them
	local center = v3(0, 0, -math.max(5, skill.Kind == "Line" and 16 or skill.Kind == "Dash" and 9 or (skill.Kind == "Chain" or skill.Kind == "Volley") and 14 or skill.Range or 0))
	local list = {}
	for i = 1, crowd and 8 or 1 do
		local turn = i * math.pi / 4
		local at = crowd and center + v3(math.cos(turn), 0, math.sin(turn)) * (i % 2 == 0 and 5 or 8) or center
		list[i] = bare(EnemySpawner.Spawn(crowd and "Raider" or "Boss_Warlord", CFrame.new(at), { HealthScale = 10000, DamageScale = 0, OnDied = function() end }))
	end
	send(player, "RequestAbility", center)
	task.wait(9)
	local total = 0
	for _, model in ipairs(list) do
		local body = model:FindFirstChildOfClass("Humanoid")
		total += body.MaxHealth - body.Health
		model:Destroy()
	end
	leave(player)
	return total, total / skill.Cooldown
end

local SECONDS = 30
local function fight(class, weapon, both)
	local player = join(class)
	local data = PlayerDataService.Get(player)
	data.Class, data.Equipment.Weapon = class, weapon
	data.OwnedWeapons[weapon] = true
	player:LoadCharacter()
	player.Character.PrimaryPart.CFrame = CFrame.new(0, 3, 0)
	local at = v3(0, 0, -5)
	local boss = bare(EnemySpawner.Spawn("Boss_Warlord", CFrame.new(at), { HealthScale = 10000, DamageScale = 0, OnDied = function() end }))
	local body = boss:FindFirstChildOfClass("Humanoid")
	local began = os.clock()
	while os.clock() - began < SECONDS do
		if both then
			send(player, "RequestAbility", at, true)
		end
		send(player, "RequestAbility", at)
		send(player, "RequestAttack", boss, at)
		task.wait(0.05)
	end
	local total = body.MaxHealth - body.Health
	boss:Destroy()
	leave(player)
	return total / SECONDS
end

for _, class in ipairs({ ONLY }) do
	say(string.format("%-8s %-14s %-9s %-7s %4s   %-13s %-13s %-13s %s", class, "", "", "", "cd", "boss base", "crowd base", "boss own", "crowd own"))
	for _, id in ipairs(IDS) do
		local skill = WeaponSkills.Get(class, id)
		local line = string.format("         %-14s %-9s %-7s %3ds", id, skill.Rarity, skill.Kind, skill.Cooldown)
		for _, weapon in ipairs({ "RustySword", id }) do
			for _, crowd in ipairs({ false, true }) do
				local total, rate = measure(class, id, weapon, crowd)
				line ..= string.format("  %5d (%3d/s)", total, rate)
			end
		end
		say(line)
	end
	for _, id in ipairs(IDS) do
		local skill = WeaponSkills.Get(class, id .. "2")
		local without, with = fight(class, id, false), fight(class, id, true)
		say(string.format("         %-14s %-9s %-7s %3ds  %4d/s -> %4d/s  %+4d%%  %s: %s", id, skill.Rarity, skill.Kind, skill.Cooldown,
			without, with, math.floor((with / without - 1) * 100 + 0.5), skill.Name, table.concat(WeaponSkills.Facts(skill), ", ")))
	end
end
return { summary = "done" }
