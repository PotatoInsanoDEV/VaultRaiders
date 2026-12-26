-- Core combat: basic attacks, weapon skills, damage contribution tracking
-- (rewards are split by how much damage each player actually dealt — Treasure
-- Quest just rewards whoever lands the kill), and player death/respawn.
--
-- Every request may bring an aim: a point of the world, usually on the floor. Without one
-- the hero acts straight ahead. The strength of a blow is the hero's and his weapon's
-- (WeaponPower), then the awakening, the buffs (BuffService) and the passives.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClassData = require(ReplicatedStorage.Modules.ClassData)
local ItemData = require(ReplicatedStorage.Modules.ItemData)
local WeaponPower = require(ReplicatedStorage.Modules.WeaponPower)
local WeaponSkills = require(ReplicatedStorage.Modules.WeaponSkills)
local Remotes = require(ReplicatedStorage.Modules.Remotes)

local BuffService = require(script.Parent.BuffService)
local PassiveService = require(script.Parent.PassiveService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local SkillService = require(script.Parent.SkillService)
local WeaponService = require(script.Parent.WeaponService)

local CombatService = {}

CombatService.EnemyDied = Instance.new("BindableEvent")

local lastAttack = {} -- [player] = os.clock() from which his next basic attack is counted
local skillReadyAt = {} -- [player] = { First =, Second = }: os.clock() when each works again, whatever the weapon
local invulnerable = {} -- [player] = os.clock() when the ultimate stops protecting him
local damageLog = {} -- [enemyModel] = { [player] = totalDamage }
local awakening = {} -- [player] = active ClassData Awakening while transformed
local combo = {} -- [player] = { step = 1..3, at = os.clock() }

local COMBO_LENGTH = 3
local COMBO_GRACE = 0.7 -- seconds after the cooldown in which the next blow continues the combo
local ESCAPE_SPEED = 40 -- studs per second: nobody runs apart faster while a blow is on its way
local CHARGE_PER_HIT = 2.5 -- of 100; hitting several enemies counts for each
local CHARGE_PER_KILL = 5
local CHARGE_WHEN_HURT = 3
local JITTER = 0.06 -- seconds a basic attack may arrive early; the next one waits that much longer
local FARTHEST_AIM = 2000 -- studs: no honest client points farther
local EXTRA_REACH = 4 -- studs of a basic attack beyond its range, for monsters on the move
local FRONT = 0.4 -- cosine of the cone in which a basic attack finds its own target
local CLEAVE_FRONT = 0.2
local CLEAVE = { Warrior = 0.5, Tank = 0.5 } -- share of a basic blow for the others in front

-- Awakening bar: character attribute "AwakenCharge", 0 to 100.
local function charge(player, amount)
	local character = player.Character
	if character and not awakening[player] then
		character:SetAttribute("AwakenCharge", math.min(100, (character:GetAttribute("AwakenCharge") or 0) + amount))
	end
end

-- Tells every client to animate a validated action. ActionSeq is set last: clients
-- react to it and then read the other attributes. ActionSkill: id of the weapon skill, if
-- it is one.
local function broadcastAction(character, action, target, skillId)
	character:SetAttribute("Action", action)
	character:SetAttribute("ActionSkill", skillId)
	character:SetAttribute("ActionTarget", target)
	character:SetAttribute("ActionSeq", (character:GetAttribute("ActionSeq") or 0) + 1)
end

local function nextComboStep(player, now, cooldown)
	local last = combo[player]
	local step = 1
	if last and now - last.at <= cooldown + COMBO_GRACE then
		step = last.step % COMBO_LENGTH + 1
	end
	combo[player] = { step = step, at = now }
	return step
end

local function classOf(player)
	local data = PlayerDataService.Get(player)
	return data and data.Class and ClassData[data.Class]
end

local function weaponDamageOf(player)
	local data = PlayerDataService.Get(player)
	if not data then
		return 0
	end
	return WeaponPower.Damage(data, data.Equipment.Weapon)
end

local function vfxColor(player)
	local data = PlayerDataService.Get(player)
	local skin = data.Equipment.Skin and ItemData.Skins[data.Equipment.Skin]
	return skin and skin.Primary or ClassData[data.Class].Color
end

-- seconds: how long the skill just used takes to come back, for its button
local function notify(player, text, kind, seconds)
	Remotes.Get("Notify"):FireClient(player, text, kind or "info", seconds)
end

local function attackWait(player, classInfo)
	return classInfo.AttackCooldown * (1 - BuffService.Get(player, "Haste"))
end

-- The speed is always worked out again from everything that changes it, so nothing can
-- leave the hero fast or slow for good. "AttackWait": seconds between two basic attacks.
local function refreshPace(player)
	local classInfo = classOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not classInfo or not humanoid then
		return
	end
	local form = awakening[player]
	local speed = classInfo.MoveSpeed * PassiveService.Stats(player).Speed * (form and form.Speed or 1) * (1 + BuffService.Get(player, "Speed"))
	if humanoid.WalkSpeed ~= speed then
		humanoid.WalkSpeed = speed
	end
	character:SetAttribute("AttackWait", attackWait(player, classInfo))
end
BuffService.Changed.Event:Connect(refreshPace)
PassiveService.Changed.Event:Connect(refreshPace)

-- Skins are drawn by each client (Client/SkinAura) from this attribute.
local function applyCosmetics(player, character)
	local data = PlayerDataService.Get(player)
	local skin = data.Equipment.Skin
	character:SetAttribute("Skin", skin and ItemData.Skins[skin] and skin or nil)
end

function CombatService.SetupCharacter(player, character)
	local classInfo = classOf(player)
	if not classInfo then
		return
	end
	local data = PlayerDataService.Get(player)
	local armor = ItemData.Armor[data.Equipment.Armor]
	local humanoid = character:WaitForChild("Humanoid")

	local maxHealth = classInfo.BaseHealth + (armor and armor.HealthBonus or 0)
	-- changing equipment keeps the share of health: it must not heal
	local share = humanoid:GetAttribute("Hooked") and humanoid.Health / humanoid.MaxHealth or 1
	humanoid.MaxHealth = maxHealth
	humanoid.Health = maxHealth * share
	humanoid.BreakJointsOnDeath = false -- the hero falls in one piece
	refreshPace(player)

	character:SetAttribute("Class", data.Class)
	applyCosmetics(player, character)
	-- Separate thread: waiting for hand parts must not delay the HUD or death hooks.
	task.spawn(WeaponService.Equip, character, data.Class, vfxColor(player))
	Remotes.Get("UpdateHUD"):FireClient(player, { Health = humanoid.Health, MaxHealth = maxHealth })

	if humanoid:GetAttribute("Hooked") then
		return
	end
	humanoid:SetAttribute("Hooked", true)
	BuffService.Clear(player) -- a new body starts clean
	invulnerable[player], combo[player] = nil, nil

	humanoid.Died:Connect(function()
		if player.Character == character then
			BuffService.Clear(player)
		end
		data.Stats.Deaths += 1
		Remotes.Get("Notify"):FireClient(player, "Você caiu em combate! Reaparecendo em 5s...", "warning")
		task.wait(5)
		if player.Parent then
			player:LoadCharacter()
		end
	end)

	humanoid.HealthChanged:Connect(function(health)
		Remotes.Get("UpdateHUD"):FireClient(player, { Health = health, MaxHealth = humanoid.MaxHealth })
	end)
end

local function applyDamageReduction(player, damage)
	if os.clock() < (invulnerable[player] or 0) or BuffService.Has(player, "Immune") then
		return 0
	end
	if awakening[player] then
		damage *= 1 - awakening[player].Reduction
	end
	return damage * (1 - BuffService.Get(player, "Guard"))
end

-- chargeShare: part of a normal hit's awakening charge (burns and many-tick skills)
local function damageEnemy(enemyModel, amount, attacker, chargeShare, isSkill)
	local humanoid = enemyModel:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end

	local form = awakening[attacker]
	amount *= (form and form.Damage or 1) * (1 + BuffService.Get(attacker, "Power"))
	local critical
	amount, critical = PassiveService.Damage(attacker, amount, enemyModel, {
		Skill = isSkill, Boss = enemyModel:GetAttribute("IsBoss") == true, Awakened = form ~= nil,
	})
	charge(attacker, CHARGE_PER_HIT * (chargeShare or 1))

	local log = damageLog[enemyModel]
	if not log then
		log = {}
		damageLog[enemyModel] = log
		enemyModel.Destroying:Once(function()
			damageLog[enemyModel] = nil
		end)
	end
	local dealt = math.min(amount, humanoid.Health) -- overkill earns nothing
	log[attacker] = (log[attacker] or 0) + dealt

	humanoid:TakeDamage(amount)
	Remotes.Get("PlayDamageEffect"):FireAllClients(enemyModel:GetPivot().Position, amount, attacker.Character, critical)

	local steal = BuffService.Get(attacker, "Steal")
	local body = steal > 0 and attacker.Character and attacker.Character:FindFirstChildOfClass("Humanoid")
	if body and body.Health > 0 then
		body.Health = math.min(body.MaxHealth, body.Health + dealt * steal)
	end

	if humanoid.Health <= 0 then
		charge(attacker, CHARGE_PER_KILL)
		-- a list, because a BindableEvent turns Player keys into strings
		local contributions = {}
		for player, damage in pairs(log) do
			table.insert(contributions, { player = player, damage = damage })
		end
		CombatService.EnemyDied:Fire(enemyModel, contributions)
	end
end

-- Enemies damaging a player
function CombatService.EnemyAttack(targetCharacter, enemyData)
	local humanoid = targetCharacter:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	local player = Players:GetPlayerFromCharacter(targetCharacter)
	local dmg = enemyData.Damage
	if player then
		dmg = applyDamageReduction(player, dmg)
		charge(player, CHARGE_WHEN_HURT)
	end
	humanoid:TakeDamage(dmg)
end

-- The root part of a player's living character, or nil.
local function livingRoot(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid and humanoid.Health > 0 and character:FindFirstChild("HumanoidRootPart") or nil
end

-- The client names the target: only living monsters of the arena count.
local function isValidTarget(enemyModel)
	if typeof(enemyModel) ~= "Instance" or not enemyModel:IsA("Model") or not enemyModel:IsDescendantOf(workspace) then
		return false
	end
	local humanoid = enemyModel:FindFirstChildOfClass("Humanoid")
	return enemyModel:GetAttribute("Archetype") ~= nil and enemyModel.PrimaryPart ~= nil and humanoid ~= nil and humanoid.Health > 0
end

-- Runs land(root) when the blow is seen, unless the attacker fell, left or respawned.
local function whenSeen(player, delay, land)
	local character = player.Character
	task.delay(delay, function()
		local root = livingRoot(player)
		if root and player.Parent and player.Character == character then
			land(root)
		end
	end)
end

-- The point a client aims at, or nil when it sent none or nonsense (NaN fails every test).
local function aimOf(root, aim)
	return typeof(aim) == "Vector3" and (aim - root.Position).Magnitude < FARTHEST_AIM and aim or nil
end

-- What Services/SkillService needs from here to deal a skill.
local skillTools = {
	Damage = function(enemyModel, amount, attacker, chargeShare)
		damageEnemy(enemyModel, amount, attacker, chargeShare, true)
	end,
	IsAlive = isValidTarget,
	WhenSeen = whenSeen,
}

-- Same flight as the projectiles of Client/Vfx, which leave 3 studs ahead of the hero.
local function contactOf(classInfo, step, distance)
	local flies = classInfo.Flight and classInfo.Flight[step]
	return classInfo.Contact[step] + (flies and math.clamp((distance - 3) / 230, 0.05, 0.15) or 0)
end

-- Studs over the floor from a hero to the body of a monster.
local function gapTo(root, enemyModel)
	return SkillService.Gap(root.Position, enemyModel)
end

-- enemyModel: the monster the client thinks he strikes. When it does not count, the best one
-- in front is struck; with nobody there the hero still swings.
Remotes.Get("RequestAttack").OnServerEvent:Connect(function(player, enemyModel, aim)
	local classInfo = classOf(player)
	local charRoot = classInfo and livingRoot(player)
	if not charRoot then
		return
	end
	local now = os.clock()
	local wait = attackWait(player, classInfo)
	local due = (lastAttack[player] or -math.huge) + wait
	if now < due - JITTER then
		return
	end
	lastAttack[player] = math.max(now, due)

	local character = player.Character
	local share = CLEAVE[PlayerDataService.Get(player).Class]
	local range = classInfo.AttackRange * PassiveService.Stats(player).AttackReach
	local reach = range + EXTRA_REACH
	local from, point = SkillService.Aim(charRoot, aimOf(charRoot, aim), range)
	local target = isValidTarget(enemyModel) and gapTo(charRoot, enemyModel) <= reach and enemyModel
		or SkillService.Targets(skillTools, from, reach, FRONT)[1]
	if target then
		point = target:GetPivot().Position
		from = SkillService.Aim(charRoot, point, range)
		BuffService.Remove(player, "Hidden") -- he gives himself away
	end

	local damage = classInfo.BaseDamage + weaponDamageOf(player)
	local step = nextComboStep(player, now, wait)
	local contact = contactOf(classInfo, step, (point - charRoot.Position).Magnitude)
	broadcastAction(character, "Attack" .. step, point)
	Remotes.Get("PlayVFX"):FireAllClients("Attack", from, point, vfxColor(player), character)
	if not target then
		return
	end
	whenSeen(player, contact, function(root)
		-- only somebody who was moved away can be further than this
		if isValidTarget(target) and gapTo(root, target) <= reach + ESCAPE_SPEED * contact then
			damageEnemy(target, damage, player)
		end
		if share and (root.Position - from.Position).Magnitude <= ESCAPE_SPEED * contact then
			for _, model in ipairs(SkillService.Targets(skillTools, from.Rotation + root.Position, reach, CLEAVE_FRONT)) do
				if model ~= target then
					damageEnemy(model, damage * share, player, share)
				end
			end
		end
	end)
end)

-- The two skills of the equipped weapon. Their cooldowns belong to the player, so another
-- weapon does not shorten what is left of the last cast.
Remotes.Get("RequestAbility").OnServerEvent:Connect(function(player, aim, second)
	second = second == true
	local root = classOf(player) and livingRoot(player)
	if not root then
		return
	end
	local data = PlayerDataService.Get(player)
	local skill = WeaponSkills.On(data, data.Equipment.Weapon, second)
	if not skill then
		return
	end
	local now = os.clock()
	local ready = skillReadyAt[player] or {}
	skillReadyAt[player] = ready
	local slot = second and "Second" or "First"
	local remaining = (ready[slot] or 0) - now
	if remaining > 0 then -- SkillBar knows the first skill by the first word
		notify(player, (second and "Segunda habilidade" or "Habilidade") .. " em recarga (" .. math.ceil(remaining - 0.01) .. "s)", "warning")
		return
	end
	local cooldown = skill.Cooldown * PassiveService.Stats(player).Cooldown
	ready[slot] = now + cooldown
	if skill.Buff and skill.Buff.Ready then
		ready.First = nil
	end
	if skill.Damage then
		BuffService.Remove(player, "Hidden")
	end

	local character = player.Character
	local from, target, aimed = SkillService.Cast(skillTools, player, skill, root, aimOf(root, aim), {
		Weapon = weaponDamageOf(player),
		Scale = WeaponPower.SkillScale(data, data.Equipment.Weapon),
		Reach = PassiveService.NextCast(player),
	})
	Remotes.Get("PlayVFX"):FireAllClients("Skill", from, target, vfxColor(player), character, aimed, skill.Id, data.Class)
	combo[player] = nil
	broadcastAction(character, "Skill" .. skill.Move, target, skill.Id)
	notify(player, skill.Name .. "!", second and "ability2" or "ability", cooldown)
end)

-- Ultimate skills: very strong, long cooldown, damage lands in several hits.
local ultimateReadyAt = {} -- [player] = os.clock()

Remotes.Get("RequestUltimate").OnServerEvent:Connect(function(player, aim)
	local classInfo = classOf(player)
	local root = livingRoot(player)
	if not classInfo or not root then
		return
	end
	local character = player.Character
	local ultimate = classInfo.Ultimate
	local now = os.clock()
	if now < (ultimateReadyAt[player] or 0) then
		return
	end
	local cooldown = ultimate.Cooldown * PassiveService.Stats(player).Cooldown
	ultimateReadyAt[player] = now + cooldown
	BuffService.Remove(player, "Hidden")

	local data = PlayerDataService.Get(player)
	local from, target = SkillService.Aim(root, aimOf(root, aim), ultimate.Range or 0)
	Remotes.Get("PlayVFX"):FireAllClients("Ult" .. data.Class, from, target, vfxColor(player), character)
	broadcastAction(character, "Ultimate", target)
	notify(player, ultimate.Name .. "!", "ultimate", cooldown)
	if ultimate.Invulnerable then
		invulnerable[player] = now + ultimate.Invulnerable
	end

	local damage = ultimate.Damage + weaponDamageOf(player) * SkillService.Weight(ultimate)
	-- The Guardian's waves follow him; the others stay where they were cast.
	local function center()
		return ultimate.Invulnerable and root.Position or target
	end
	local find = SkillService.Generous(function(point)
		return SkillService.Around(point, ultimate.Radius)
	end, center())
	for tick = 1, ultimate.Ticks do
		whenSeen(player, ultimate.Delay + (tick - 1) * ultimate.Interval, function()
			local at = center()
			for _, model in ipairs(find(at)) do
				if ultimate.Pull then
					SkillService.Shift(model, (at - model:GetPivot().Position) * 0.35)
				end
				damageEnemy(model, damage, player, nil, true)
			end
		end)
	end
end)

-- Awakening: clients draw the transformation from the "Awakened" attribute (the
-- name of the awakened class, nil when it ends) and "AwakenEnds" (server time).
Remotes.Get("RequestAwaken").OnServerEvent:Connect(function(player)
	local classInfo = classOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not classInfo or not humanoid or humanoid.Health <= 0 or awakening[player] then
		return
	end
	if (character:GetAttribute("AwakenCharge") or 0) < 100 then
		return
	end
	local form = classInfo.Awakening
	awakening[player] = form
	character:SetAttribute("AwakenCharge", 0)
	character:SetAttribute("AwakenEnds", workspace:GetServerTimeNow() + form.Duration)
	character:SetAttribute("Awakened", PlayerDataService.Get(player).Class)
	broadcastAction(character, "Awaken")
	notify(player, form.Name .. "!", "awaken")
	refreshPace(player)
	humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * form.Heal)

	local ended = false
	local function finish()
		if ended then
			return
		end
		ended = true
		awakening[player] = nil
		if character.Parent then
			character:SetAttribute("Awakened", nil)
			refreshPace(player)
		end
	end
	humanoid.Died:Once(finish)
	character.Destroying:Once(finish)
	task.delay(form.Duration, finish)
end)

local function hookPlayer(player)
	local function setup(character)
		while player.Parent and not PlayerDataService.Get(player) do
			task.wait(0.1) -- the save may arrive after the first body
		end
		if player.Character == character then
			CombatService.SetupCharacter(player, character)
		end
	end
	player.CharacterAdded:Connect(setup)
	if player.Character then
		task.spawn(setup, player.Character)
	end
end
Players.PlayerAdded:Connect(hookPlayer)
Players.PlayerRemoving:Connect(function(player)
	lastAttack[player], skillReadyAt[player] = nil, nil
	ultimateReadyAt[player], awakening[player] = nil, nil
	invulnerable[player], combo[player] = nil, nil
end)
for _, player in ipairs(Players:GetPlayers()) do
	hookPlayer(player)
end

return CombatService
