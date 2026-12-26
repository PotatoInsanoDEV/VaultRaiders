-- The two skills of the equipped weapon: one handler per Kind of Shared/WeaponSkills, driven
-- only by that table. Shields and buffs are kept by BuffService. CombatService checks who
-- may cast and passes its own tools:
--   combat.Damage(model, amount, player, chargeShare)
--   combat.IsAlive(model)                     a living monster of the arena
--   combat.WhenSeen(player, delay, land)      land(root), unless the hero fell meanwhile
--
-- A blow is generous: it counts the body of a monster, not its middle, and whoever stood in
-- its shape at the cast is still struck when he took only a few steps before it landed.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EnemyData = require(ReplicatedStorage.Modules.EnemyData)
local BuffService = require(script.Parent.BuffService)
local EnemyAI = require(script.Parent.EnemyAI)

local SkillService = {}

local FRONT = 0.5 -- cosine of the cone that counts as "in front"
local HIGH = 20 -- studs above or below him that still count as the same floor
local STEPS = 7 -- studs a monster may walk between the cast and the blow without escaping
local NEARNESS = 0.35 -- of a stud beside the aim: what a stud of distance costs a target
local MOST_SHOTS = 2 -- of a Volley at the same monster
local PULL = 0.35 -- share of the way to the center, per tick of a Vortex
local WALL_GAP = 2.5 -- studs kept from a wall by a monster that is pushed or pulled
local TAUNT_SECONDS = 4 -- of skills that taunt without a Duration
local BURN_STEP = 0.5
local BURN_CHARGE = 0.1 -- of the awakening charge of a hit
local LEFT_BEHIND = 120 -- studs from the cast: a hero who teleported does not strike there

local function flat(offset)
	return Vector3.new(offset.X, 0, offset.Z)
end

-- Direction over the floor in which a hero looks.
local function facing(cframe)
	local look = flat(cframe.LookVector)
	return look.Magnitude > 0.01 and look.Unit or Vector3.new(0, 0, -1)
end

-- Where a hero aims: his place turned to the point, and the point itself at his height, no
-- farther than range; whole = true keeps the full range. Without a point: straight ahead.
function SkillService.Aim(root, aim, range, whole)
	local way = aim and flat(aim - root.Position)
	local far = way and way.Magnitude or range
	local ahead = way and far > 0.1 and way.Unit or facing(root.CFrame)
	return CFrame.lookAt(root.Position, root.Position + ahead), root.Position + ahead * (whole and range or math.min(far, range))
end

local PLACED = { Blast = true, Rain = true, Vortex = true } -- they land on the point itself

---------------------------------------------------------------- monsters and places

local function isBoss(model)
	return model:GetAttribute("IsBoss") == true
end

-- Living monsters for which test(offset on the floor from the point, model) holds.
local function monstersWhere(point, test)
	local list = {}
	for _, model in ipairs(workspace:GetChildren()) do
		if model:GetAttribute("Archetype") and model.PrimaryPart then
			local offset = model.PrimaryPart.Position - point
			if math.abs(offset.Y) < HIGH and test(flat(offset), model) then
				table.insert(list, model)
			end
		end
	end
	return list
end

-- From the middle of a monster to the edge of its body.
local function bodyOf(model)
	local data = EnemyData[model:GetAttribute("Archetype")]
	return data and data.Size.X / 3 or 1
end

-- Studs over the floor from a point to the body of a monster.
function SkillService.Gap(point, model)
	return flat(model.PrimaryPart.Position - point).Magnitude - bodyOf(model)
end

-- Monsters whose body touches a circle on the floor.
function SkillService.Around(point, radius)
	return monstersWhere(point, function(_, model)
		return SkillService.Gap(point, model) <= radius
	end)
end

-- find(point) lists the monsters in a shape. Returns the same function, which the first
-- time also lists those found now that are still about as far from the point.
function SkillService.Generous(find, point)
	local before = {}
	for _, model in ipairs(find(point)) do
		table.insert(before, { model = model, offset = model.PrimaryPart.Position - point })
	end
	return function(at)
		local list = find(at)
		for _, entry in ipairs(before) do
			local root = entry.model.Parent and entry.model.PrimaryPart
			if root and not table.find(list, entry.model) and flat(root.Position - at - entry.offset).Magnitude <= STEPS then
				table.insert(list, entry.model)
			end
		end
		before = {}
		return list
	end
end

-- Monsters whose body touches the lane that starts at `from`.
local function inLane(from, skill)
	local ahead = facing(from)
	local side = ahead:Cross(Vector3.yAxis)
	return monstersWhere(from.Position, function(offset, model)
		local body = bodyOf(model)
		local far = offset:Dot(ahead)
		return far >= -body and far <= skill.Range + body and math.abs(offset:Dot(side)) <= skill.Width / 2 + body
	end)
end

-- Living monsters within reach, the best target first. from: a CFrame; front: cosine of the
-- cone ahead of it, in which the best is the one closest to the line of the aim, among
-- equals the nearest. Without front only the distance counts.
function SkillService.Targets(combat, from, range, front)
	local ahead, list = facing(from), {}
	for _, model in ipairs(workspace:GetChildren()) do
		if combat.IsAlive(model) then
			local offset = model.PrimaryPart.Position - from.Position
			local way, body = flat(offset), bodyOf(model)
			local distance, along = way.Magnitude, way:Dot(ahead)
			local close = distance <= body + 2 and along >= 0
			if math.abs(offset.Y) < HIGH and distance <= range + body and (not front or close or along > front * distance) then
				local beside = math.max(0, (way - ahead * along).Magnitude - body)
				table.insert(list, { model = model, rank = front and beside + distance * NEARNESS or distance })
			end
		end
	end
	table.sort(list, function(a, b)
		return a.rank < b.rank
	end)
	for i, entry in ipairs(list) do
		list[i] = entry.model
	end
	return list
end

-- Moves a monster over the floor, but never into or through a wall. Bosses stay.
function SkillService.Shift(model, offset)
	local root = model.PrimaryPart
	offset = flat(offset)
	local length = offset.Magnitude
	if isBoss(model) or not root or length < 0.05 then
		return
	end
	local others = {}
	for _, child in ipairs(workspace:GetChildren()) do
		if child:FindFirstChildOfClass("Humanoid") then
			table.insert(others, child)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = others
	params.RespectCanCollide = true -- the invisible barriers cannot be queried
	local wall = workspace:Raycast(root.Position, offset.Unit * (length + WALL_GAP), params)
	if wall then
		length = math.min(length, wall.Distance - WALL_GAP)
	end
	if length > 0 then
		model:PivotTo(model:GetPivot() + offset.Unit * length)
	end
end

---------------------------------------------------------------- what a hit does

local burns = {} -- [model] = { [player] = { rate = damage per second, left = steps } }

local function burn(combat, model, player, rate, seconds)
	local list = burns[model]
	if not list then
		list = {}
		burns[model] = list
		model:SetAttribute("Burning", true)
	end
	local steps = math.floor(seconds / BURN_STEP + 0.5)
	local mine = list[player]
	if mine then -- burning already: it lasts again as long, it does not add up
		mine.rate, mine.left = math.max(mine.rate, rate), math.max(mine.left, steps)
		return
	end
	mine = { rate = rate, left = steps }
	list[player] = mine
	local character = player.Character
	task.spawn(function()
		local owed = 0
		while mine.left > 0 do
			task.wait(BURN_STEP)
			local body = character and character:FindFirstChildOfClass("Humanoid")
			if not combat.IsAlive(model) or not player.Parent or player.Character ~= character or not body or body.Health <= 0 then
				break
			end
			mine.left -= 1
			owed += mine.rate * BURN_STEP
			local whole = math.floor(owed)
			owed -= whole
			combat.Damage(model, whole, player, BURN_CHARGE)
		end
		list[player] = nil
		if not next(list) then
			burns[model] = nil
			model:SetAttribute("Burning", nil)
		end
	end)
end

-- Share of the weapon's damage (and of a hit's awakening charge) in each hit. A skill of
-- many ticks gets more in all, but some monsters leave before the last one.
local function weight(skill)
	return 1.6 / ((skill.Ticks or 1) + 0.6)
end

SkillService.Weight = weight

-- scale: what the blacksmith made of the weapon (WeaponPower.SkillScale)
function SkillService.HitDamage(skill, weaponDamage, scale)
	return math.floor(skill.Damage * (scale or 1) + weaponDamage * weight(skill) + 0.5)
end

local function hit(cast, model, from)
	local combat, skill, player = cast.combat, cast.skill, cast.player
	if not combat.IsAlive(model) then
		return
	end
	combat.Damage(model, cast.damage, player, weight(skill))
	if not combat.IsAlive(model) then
		return
	end
	if skill.Stun then
		EnemyAI.Stun(model, skill.Stun)
	end
	if skill.Slow then
		EnemyAI.Slow(model, skill.Slow[1], skill.Slow[2])
	end
	if skill.Burn then
		burn(combat, model, player, skill.Burn[1] * cast.scale, skill.Burn[2])
	end
	if skill.Push then
		local away = flat(model.PrimaryPart.Position - from)
		SkillService.Shift(model, (away.Magnitude > 0.1 and away.Unit or facing(cast.from)) * skill.Push)
	end
end

---------------------------------------------------------------- kinds

-- Runs land(root) at every tick, while the hero lives and is still somewhere near.
local function ticks(cast, land)
	local skill = cast.skill
	for tick = 1, skill.Ticks or 1 do
		cast.combat.WhenSeen(cast.player, skill.Contact + (tick - 1) * (skill.Interval or 0), function(root)
			if (root.Position - cast.from.Position).Magnitude <= LEFT_BEHIND then
				land(root)
			end
		end)
	end
end

local function strike(cast, list, from)
	for _, model in ipairs(list) do
		hit(cast, model, from)
	end
end

-- in a shape around the point at(root) at that moment
local function strikes(cast, find, at)
	find = SkillService.Generous(find, at(cast.root))
	ticks(cast, function(root)
		local point = at(root)
		strike(cast, find(point), point)
	end)
end

local function circle(cast)
	return function(point)
		return SkillService.Around(point, cast.skill.Radius)
	end
end

-- around the hero, wherever he is
local function aroundHero(cast)
	strikes(cast, circle(cast), function(root)
		return root.Position
	end)
end

-- at the point that was aimed at
local function atTarget(cast)
	strikes(cast, circle(cast), function()
		return cast.target
	end)
end

-- from where the hero stood; in a Dash his own client moves him
local function lane(cast)
	strikes(cast, function()
		return inLane(cast.from, cast.skill)
	end, function()
		return cast.from.Position
	end)
end

-- One hit for each entry of the list, in its order.
local function shots(cast, aimed)
	for i, model in ipairs(aimed) do
		cast.combat.WhenSeen(cast.player, cast.skill.Contact + (i - 1) * (cast.skill.Interval or 0), function()
			hit(cast, model, cast.from.Position)
		end)
	end
	return aimed
end

-- Each takes the cast; Chain and Volley return the monsters they aim at, in hit order.
local kinds = {
	Nova = aroundHero,
	Spin = aroundHero,
	Blast = atTarget,
	Rain = atTarget,
	Line = lane,
	Dash = lane,
}

function kinds.Vortex(cast)
	local find = SkillService.Generous(circle(cast), cast.target)
	ticks(cast, function()
		local caught = find(cast.target)
		for _, model in ipairs(caught) do
			SkillService.Shift(model, (cast.target - model.PrimaryPart.Position) * PULL)
		end
		strike(cast, caught, cast.target)
	end)
end

function kinds.Chain(cast)
	local skill, combat = cast.skill, cast.combat
	local current = SkillService.Targets(combat, cast.from, skill.Range, FRONT)[1] or SkillService.Targets(combat, cast.from, skill.Range)[1]
	local aimed, struck = {}, {}
	while current and #aimed < skill.Hits do
		table.insert(aimed, current)
		struck[current] = true
		local following
		for _, model in ipairs(SkillService.Targets(combat, current.PrimaryPart.CFrame, skill.Hop)) do
			if not struck[model] then
				following = model
				break
			end
		end
		current = following
	end
	return shots(cast, aimed)
end

function kinds.Volley(cast)
	local found = SkillService.Targets(cast.combat, cast.from, cast.skill.Range, FRONT)
	local aimed = {}
	for _ = 1, MOST_SHOTS do -- everybody gets one before anybody gets two
		for _, model in ipairs(found) do
			if #aimed < cast.skill.Hits then
				table.insert(aimed, model)
			end
		end
	end
	return shots(cast, aimed)
end

function kinds.Ward(cast)
	if cast.skill.Damage then
		aroundHero(cast)
	end
end
kinds.Buff = kinds.Ward

-- The skill with every size multiplied. The range stays: it is where the player aims. Only
-- skills that choose their monsters see farther.
local function enlarged(skill, reach)
	if reach == 1 then
		return skill
	end
	skill = table.clone(skill)
	for _, key in ipairs({ "Radius", "Width", "Hop", "Taunt", (skill.Kind == "Chain" or skill.Kind == "Volley") and "Range" or nil }) do
		skill[key] = skill[key] and skill[key] * reach
	end
	return skill
end

-- Deals the skill. aim: a point of the world, or nil for straight ahead. power = { Weapon =
-- damage of the weapon, Scale = of the skill, Reach = size of the skill }.
-- Returns the hero's CFrame turned to the aim, the point the skill goes to and, for Chain
-- and Volley, the monsters.
function SkillService.Cast(combat, player, skill, root, aim, power)
	local range = skill.Range or 0
	skill = enlarged(skill, power.Reach)
	local from, target = SkillService.Aim(root, aim, range, not PLACED[skill.Kind])
	local cast = {
		combat = combat,
		player = player,
		skill = skill,
		root = root,
		from = from,
		target = target,
		scale = power.Scale,
		damage = skill.Damage and SkillService.HitDamage(skill, power.Weapon, power.Scale),
	}
	-- protects and strengthens at once; the rest goes out when it is seen
	BuffService.Cast(player, skill, root.Position, skill.Buff and skill.Buff.Party and skill.Buff.Party * power.Reach)
	if skill.Heal or skill.Taunt then
		combat.WhenSeen(player, skill.Contact, function(at)
			if skill.Heal then
				local humanoid = at.Parent:FindFirstChildOfClass("Humanoid")
				humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * skill.Heal)
			end
			for _, model in ipairs(skill.Taunt and SkillService.Around(at.Position, skill.Taunt) or {}) do
				EnemyAI.SetTaunt(model, player, skill.Duration and skill.Duration - skill.Contact or TAUNT_SECONDS)
			end
		end)
	end
	return from, target, kinds[skill.Kind](cast)
end

return SkillService
