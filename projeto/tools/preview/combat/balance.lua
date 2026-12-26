-- A new hero of each class (Espada Enferrujada, Armadura de Pano, no drops) alone against
-- the real waves 1 to 4, played by three simple bots:
--   parado    never steps back, clicks slowly
--   comum     keeps his distance (Mage, Archer) or steps out between some boss swings
--   sem R/F   like comum, but never uses the ultimate or the awakening
-- All of them point their skills at a monster, a little beside it, and use both.
local Services = game:GetService("ServerScriptService").Server.Services
local Modules = game:GetService("ReplicatedStorage").Modules
local ClassData = require(Modules.ClassData)
local ItemData = require(Modules.ItemData)
local WeaponSkills = require(Modules.WeaponSkills)
local PlayerDataService = require(Services.PlayerDataService)
local CombatService = require(Services.CombatService)
local EnemyFactory = require(Services.EnemyFactory)
local EnemySpawner = require(Services.EnemySpawner)
local WaveService = require(Services.WaveService)

local v3 = Vector3.new
local WAVES = 4
local EDGE = 56 -- of the arena
local REGEN = 0.01 -- share of the health per second, as in the engine's Health script
local rng = Random.new(41)

local create, moulds = EnemyFactory.Create, {}
function EnemyFactory.Create(archetype, data, cframe) -- the real monster without its ornaments
	moulds[archetype] = moulds[archetype] or bare(create(archetype, data, CFrame.new(0, 500, 0)))
	moulds[archetype].Parent = nil
	local model = moulds[archetype]:Clone()
	local body = model:FindFirstChildOfClass("Humanoid")
	body.MaxHealth = data.Health
	body.Health = data.Health
	model:PivotTo(CFrame.new(cframe.X, model:GetPivot().Y, cframe.Z))
	model.Parent = workspace
	return model
end

local SPAWNS = {}
for i = 1, 8 do
	SPAWNS[i] = CFrame.Angles(0, i / 8 * math.pi * 2, 0) * v3(0, 0, -45)
end

local function flat(offset)
	return v3(offset.X, 0, offset.Z)
end

-- Would a player press the button now? aim: the way to what he looks at; around(radius) counts.
local function worthwhile(skill, aim, around, need)
	local kind = skill.Kind
	if kind == "Buff" or kind == "Ward" and not skill.Radius then
		return around(20) >= need
	elseif kind == "Chain" or kind == "Volley" then
		return around(skill.Range) >= need
	elseif kind == "Line" or kind == "Dash" then
		return aim.Magnitude <= skill.Range
	elseif skill.Range and skill.Range > 0 then
		return aim.Magnitude < skill.Range + skill.Radius - 2
	end
	return around(math.min(skill.Taunt or skill.Radius, 11)) >= need
end

local function play(class, bot)
	local careful, powers = bot ~= "parado", bot ~= "sem R/F"
	local info = ClassData[class]
	local player = join(class)
	local data = PlayerDataService.Get(player)
	data.Class = class
	for id in pairs(ItemData.Weapons) do
		data.OwnedWeapons[id] = true -- nothing better drops
	end
	player:LoadCharacter()
	local character = player.Character
	local first, second = WeaponSkills.On(data, data.Equipment.Weapon), WeaponSkills.On(data, data.Equipment.Weapon, true)
	local body, root = character:FindFirstChildOfClass("Humanoid"), character.PrimaryPart
	local result = { wave = 0, left = {}, times = {}, cleared = 0, ults = 0, awakenings = 0 }

	local enemies = {}
	local session = { layout = { Spawns = SPAWNS } }
	local began = os.clock()
	function session:broadcast(status)
		if status.Countdown == nil and status.Wave ~= result.wave then
			result.wave, began = status.Wave, os.clock()
		end
	end
	function session:partyScale()
		return 1
	end
	function session:aliveCount()
		local count = 0
		for model in pairs(enemies) do
			count += model.Parent and 1 or 0
		end
		return count
	end
	function session:spawn(archetype, at, options)
		options.OnDied = function(model)
			enemies[model] = nil
		end
		enemies[EnemySpawner.Spawn(archetype, CFrame.new(at), options)] = true
	end
	function session:reward()
		result.cleared = result.wave
		result.left[result.wave] = body.Health / body.MaxHealth
		result.times[result.wave] = os.clock() - began
	end
	function session:healMembers()
		body.Health = body.MaxHealth
	end
	local thread = task.spawn(WaveService.Run, session)

	local nextClick, nextThought, away, bossSeq = 0, 0, 0, 0
	local far = info.AttackRange > 20
	while body.Health > 0 and result.cleared < WAVES and os.clock() - began < 400 do
		local now, dt = os.clock(), task.wait()
		if body.Health <= 0 then
			break
		end
		body.Health += body.MaxHealth * REGEN * dt
		local list, boss = {}, nil
		for model in pairs(enemies) do
			if model.Parent then
				table.insert(list, { model = model, offset = flat(model.PrimaryPart.Position - root.Position) })
				boss = model:GetAttribute("Archetype") == "Boss_Warlord" and model or boss
			end
		end
		table.sort(list, function(a, b)
			return a.offset.Magnitude < b.offset.Magnitude
		end)
		local closest = list[1]
		if not closest then
			body:MoveTo(v3())
			continue
		end
		local function around(radius)
			local count = 0
			for _, entry in ipairs(list) do
				count += entry.offset.Magnitude <= radius and 1 or 0
			end
			return count
		end

		if now >= nextThought then -- where to go, five times a second
			nextThought = now + 0.2
			local distance = closest.offset.Magnitude
			local goal = root.Position
			local toward = distance > 0.1 and closest.offset.Unit or v3(0, 0, -1)
			if far then
				if distance > info.AttackRange - 6 then
					goal += toward * 6
				elseif careful and distance < 16 then -- backwards, sliding along the edge
					local out = -toward
					if flat(root.Position).Magnitude > EDGE - 8 then
						local side = toward:Cross(Vector3.yAxis)
						out = (side * (side:Dot(root.Position) > 0 and -1 or 1) - flat(root.Position).Unit * 0.6).Unit
					end
					goal += out * 8
				end
			else
				local seq = boss and boss:GetAttribute("AttackSeq") or 0
				if careful and seq > bossSeq and rng:NextNumber() < 0.35 then
					away = now + 1.5
				end
				bossSeq = seq
				if away - now > 0 and away - now < 0.9 then
					goal -= toward * 8
				elseif distance > info.AttackRange - 1 then
					goal += toward * 6
				end
			end
			if flat(goal).Magnitude > EDGE then
				goal = flat(goal).Unit * EDGE
			end
			body:MoveTo(goal)
		end

		if now < nextClick then
			continue
		end
		nextClick = now + character:GetAttribute("AttackWait") + rng:NextNumber(0.02, careful and 0.12 or 0.25)
		if powers and (character:GetAttribute("AwakenCharge") or 0) >= 100 and (boss or #list >= 4) then
			send(player, "RequestAwaken")
			result.awakenings += 1
		end
		local aim = boss and flat(boss.PrimaryPart.Position - root.Position) or list[math.ceil(#list / 2)].offset
		root.CFrame = CFrame.lookAt(root.Position, root.Position + (aim.Magnitude > 0.1 and aim or v3(0, 0, -1)))
		local ultimate = info.Ultimate
		local point = root.Position + aim + v3(rng:NextNumber(-2, 2), -3, rng:NextNumber(-2, 2))
		if worthwhile(second, aim, around, boss and 1 or 2) then
			send(player, "RequestAbility", point, true)
		end
		if worthwhile(first, aim, around, boss and 1 or 2) then
			send(player, "RequestAbility", point)
		end
		if powers and aim.Magnitude < (ultimate.Range or 0) + ultimate.Radius - 6 and (boss or #list >= 5) then
			local before = character:GetAttribute("ActionSeq")
			send(player, "RequestUltimate", point)
			result.ults += character:GetAttribute("ActionSeq") ~= before and character:GetAttribute("Action") == "Ultimate" and 1 or 0
		end
		if rng:NextNumber() < (careful and 0.92 or 0.8) then -- a click may miss
			send(player, "RequestAttack", closest.model, point)
		end
	end
	result.bossLeft = 0
	for model in pairs(enemies) do
		if model.Parent and model:GetAttribute("Archetype") == "Boss_Warlord" then
			local boss = model:FindFirstChildOfClass("Humanoid")
			result.bossLeft = boss.Health / boss.MaxHealth
		end
	end
	task.cancel(thread)
	for model in pairs(enemies) do
		if model.Parent then
			model:Destroy()
		end
	end
	leave(player)
	task.wait(8)
	return result
end

local function average(list, key)
	local sum, count = 0, 0
	for _, one in ipairs(list) do
		if one[key[1]][key[2]] then
			sum += one[key[1]][key[2]]
			count += 1
		end
	end
	return count > 0 and sum / count or nil
end

say("class    bot      reached the boss, won   health left after waves 1 2 3 4      seconds 1 2 3 4        boss health left when lost")
for _, class in ipairs({ ONLY }) do
	for _, bot in ipairs({ "parado", "comum", "sem R/F" }) do
		local results, wins, met, lost, lostCount = {}, 0, 0, 0, 0
		for i = 1, RUNS do
			local result = play(class, bot)
			results[i] = result
			met += result.cleared >= WAVES - 1 and 1 or 0
			if result.cleared == WAVES then
				wins += 1
			elseif result.wave == WAVES then
				lost += result.bossLeft
				lostCount += 1
			end
		end
		local left, times = "", ""
		for wave = 1, WAVES do
			local a, b = average(results, { "left", wave }), average(results, { "times", wave })
			left ..= a and string.format("%4d%%", math.floor(a * 100 + 0.5)) or "   - "
			times ..= b and string.format("%5d", math.floor(b + 0.5)) or "    -"
		end
		say(string.format("%-8s %-7s %10d%% %9d%%   %s   %s   %s", class, bot, math.floor(met / RUNS * 100 + 0.5), math.floor(wins / RUNS * 100 + 0.5), left, times, lostCount > 0 and math.floor(lost / lostCount * 100 + 0.5) .. "%" or "-"))
	end
end
return { summary = "done" }
