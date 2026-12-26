--!optimize 2
-- Where the hero is aiming. One module for the mouse, the finger and the gamepad: the skill
-- buttons press and release here, AimMarks draws what `Aim.spot` says, Attack asks for the
-- monster of the next blow.
--
--   Aim.press(which) -> true when the skill is ready    shows its full mark
--   Aim.release(which) -> true when it was cast         a quick tap casts at once
--   Aim.cancel(which)
--   Aim.drag(which, offset)   Vector2 in pixels from where the finger went down
--   Aim.button(guiButton, which)   does all four for a button, by finger and by mouse
--   Aim.cooldown(which, seconds)   the skill rests that long from now
--       which = "First" | "Second" | "Ultimate"
--   Aim.point(range) -> Vector3 on the floor, at most `range` from the hero
--   Aim.direction() -> unit vector over the floor
--   Aim.enemy(reach) -> monster that a basic attack should strike, or nil
--   Aim.face(direction, seconds)   turns the hero there, walking or not
--
-- For the drawings:
--   Aim.spot(which) -> { skill, shape, from, point, direction, radius, range, width, preys, beyond }
--       shape: "spot" circle at `point`, "lane" forward, "shots" at the monsters in `preys`,
--       "around" circle at the hero. Lengths are the real ones, passives included.
--   Aim.way(direction, range) -> studs a Dash gets before a wall
--   Aim.floor(x, z) -> height of the floor there
--   Aim.held -> { which, back } or nil    back = letting go now would cancel
--   Aim.fight, Aim.touch, Aim.free(), Aim.screen (Vector2 of the crosshair), Aim.over (monster under it)
--
-- The server has the last word on everything: these are the same rules, seen earlier.

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = require(Modules:WaitForChild("Remotes"))
local ClassData = require(Modules:WaitForChild("ClassData"))
local DungeonData = require(Modules:WaitForChild("DungeonData"))
local EnemyData = require(Modules:WaitForChild("EnemyData"))
local PassiveTree = require(Modules:WaitForChild("PassiveTree"))
local WeaponSkills = require(Modules:WaitForChild("WeaponSkills"))
local Kit = require(script.Parent:WaitForChild("HudKit"))

local v2, v3 = Vector2.new, Vector3.new
local clamp, rad = math.clamp, math.rad
local UP = Vector3.yAxis

local Aim = {
	fight = false, -- in a dungeon, or monsters near
	touch = UserInputService.TouchEnabled, -- fingers or gamepad: more help
	screen = Vector2.zero,
	over = nil,
	held = nil,
	feet = nil, -- floor under the hero; nil without a living hero
	monsters = {}, -- { model, root, at = floor under it, body = half width as the server counts, wide, tall, boss, far }
	stats = PassiveTree.Stats(nil),
	pretend = nil, -- previews: a fixed place for the mouse
}

local FRONT = 0.5 -- cosine of the cone of Chain and Volley, as in SkillService
local MOST_SHOTS = 2
local NEARNESS = 0.35 -- as there: what a stud of distance costs a target, beside the aim
local DUNGEON = 900 -- studs from the origin of a dungeon that belong to it
local NEAR_FIGHT = 90
local FLAT_LOOK = 0.02 -- a ray this level never meets the floor
local TAP = 14 -- pixels of a finger that still rests on the button
local PULL = 82 -- pixels of a drag that reach the full range
local TURN_SPEED = 26

local player = Players.LocalPlayer
local COOLING = { First = 0, Second = 0, Ultimate = 0 } -- [which] = os.clock() when it is ready

---------------------------------------------------------------- pure rules
local function flat(offset)
	return v3(offset.X, 0, offset.Z)
end

-- The point over the floor, at most `range` from the hero.
function Aim.clamp(from, point, range)
	local offset = flat(point - from)
	local far = offset.Magnitude
	if far <= range then
		return v3(point.X, from.Y, point.Z), false
	end
	return from + offset * (range / far), true
end

-- Where a ray meets a level floor; nil when it looks at the sky.
function Aim.meet(origin, way, height)
	local down = height - origin.Y
	if math.abs(way.Y) < FLAT_LOOK or down / way.Y < 0 then
		return nil
	end
	return origin + way * (down / way.Y)
end

-- Unit ray of the camera through a point of the screen, and the way back.
function Aim.ray(camera, screen)
	local view, frame = camera.ViewportSize, camera.CFrame
	local half = math.tan(rad(camera.FieldOfView) / 2)
	local x, y = (screen.X / view.X * 2 - 1) * half * view.X / view.Y, (1 - screen.Y / view.Y * 2) * half
	return frame.Position, (frame.LookVector + frame.RightVector * x + frame.UpVector * y).Unit
end

-- Returns the place on the screen and pixels per stud there; nil behind the camera.
function Aim.project(camera, point)
	local at, view = camera.CFrame:PointToObjectSpace(point), camera.ViewportSize
	if at.Z > -0.5 then
		return nil
	end
	local scale = view.Y / 2 / math.tan(rad(camera.FieldOfView) / 2) / -at.Z
	return v2(view.X / 2 + at.X * scale, view.Y / 2 - at.Y * scale), scale
end

-- Studs over the floor from a point to the body of a monster.
function Aim.gap(point, monster)
	return flat(monster.root.Position - point).Magnitude - monster.body
end

function Aim.inCircle(list, center, radius)
	local found = {}
	for _, monster in ipairs(list) do
		if Aim.gap(center, monster) <= radius then
			table.insert(found, monster)
		end
	end
	return found
end

function Aim.inLane(list, from, direction, range, width)
	local found, side = {}, direction:Cross(UP)
	for _, monster in ipairs(list) do
		local offset = flat(monster.root.Position - from)
		local far = offset:Dot(direction)
		if far >= -monster.body and far <= range + monster.body and math.abs(offset:Dot(side)) <= width / 2 + monster.body then
			table.insert(found, monster)
		end
	end
	return found
end

-- Those within reach, the best first: SkillService.Targets of the server. With a direction
-- only the cone ahead, and there the one closest to the line of the aim.
local function targets(list, from, range, direction)
	local found = {}
	for _, monster in ipairs(list) do
		local offset = flat(monster.root.Position - from)
		local far, body = offset.Magnitude, monster.body
		local along = direction and offset:Dot(direction) or 0
		if far <= range + body and (not direction or far <= body + 2 and along >= 0 or along > FRONT * far) then
			local beside = direction and math.max(0, (offset - direction * along).Magnitude - body)
			table.insert(found, { monster = monster, rank = beside and beside + far * NEARNESS or far })
		end
	end
	table.sort(found, function(a, b)
		return a.rank < b.rank
	end)
	for i, entry in ipairs(found) do
		found[i] = entry.monster
	end
	return found
end

-- The monsters of a Volley or a Chain in the order they are struck.
function Aim.shots(list, from, direction, skill)
	local struck = {}
	if skill.Kind == "Volley" then
		local front = targets(list, from, skill.Range, direction)
		for _ = 1, MOST_SHOTS do
			for _, monster in ipairs(front) do
				if #struck < skill.Hits then
					table.insert(struck, monster)
				end
			end
		end
		return struck
	end
	local current = targets(list, from, skill.Range, direction)[1] or targets(list, from, skill.Range)[1]
	local done = {}
	while current and #struck < skill.Hits do
		table.insert(struck, current)
		done[current] = true
		local following
		for _, monster in ipairs(targets(list, current.root.Position, skill.Hop)) do
			if not done[monster] then
				following = monster
				break
			end
		end
		current = following
	end
	return struck
end

local function worth(list)
	local sum = 0
	for _, monster in ipairs(list) do
		sum += monster.boss and 2.5 or 1
	end
	return sum
end

-- For a tap: the best center for a circle, or nil when nobody can be reached. `last` is
-- the choice before, which stays unless another is clearly better.
function Aim.bestPoint(list, from, range, radius, last)
	local near = targets(list, from, range + radius * 0.92)
	local best, most = nil, 0
	local function try(point)
		point = Aim.clamp(from, point, range)
		local score = worth(Aim.inCircle(near, point, radius * 0.92))
		if score > 0 then
			score += (last and flat(point - last).Magnitude < 3 and 0.45 or 0) - flat(point - from).Magnitude * 0.004
			if score > most then
				best, most = point, score
			end
		end
	end
	for i = 1, math.min(#near, 14) do
		try(near[i].root.Position)
		for j = i + 1, math.min(#near, 14) do
			try((near[i].root.Position + near[j].root.Position) / 2)
		end
	end
	return best
end

-- The same for a lane or a cone: the best direction. count(direction) -> monsters struck.
function Aim.bestDirection(list, from, range, last, count)
	local near = targets(list, from, range)
	local best, most = nil, 0
	local function try(offset)
		offset = flat(offset)
		if offset.Magnitude > 0.1 then
			local way = offset.Unit
			local score = worth(count(way)) + (last and way:Dot(last) > 0.985 and 0.45 or 0) - offset.Magnitude * 0.004
			if score > most then
				best, most = way, score
			end
		end
	end
	for i = 1, math.min(#near, 12) do
		local one = near[i].root.Position - from
		try(one)
		for j = i + 1, math.min(#near, 12) do
			try((one + near[j].root.Position - from) / 2)
		end
	end
	return best
end

-- Who a basic attack strikes. With a mouse only somebody about where it points, or very
-- close; loose = true for fingers: anybody in reach, the nearest and those ahead first.
function Aim.choose(list, from, direction, reach, over, loose, last)
	local best, least
	for _, monster in ipairs(list) do
		local far = math.max(Aim.gap(from, monster), 0)
		if far <= reach then
			if monster == over then
				return monster
			end
			local offset = flat(monster.root.Position - from)
			local angle = offset.Magnitude > 0.5 and math.acos(clamp(offset.Unit:Dot(direction), -1, 1)) or 0
			local widest = rad(95) * (1 - 0.65 * math.min(far / 40, 1))
			if loose or angle <= widest then
				local score = far / reach * (loose and 1.6 or 0.6) + angle * (loose and 0.22 or 0.9) - (last == monster.model and 0.2 or 0)
				if not least or score < least then
					best, least = monster, score
				end
			end
		end
	end
	return best
end

-- Shape and real measures of a skill; `skill` is already enlarged by the passives.
function Aim.shape(skill)
	local kind = skill.Kind
	if (kind == "Blast" or kind == "Rain" or kind == "Vortex") and (skill.Range or 0) > 0 then
		return "spot", skill.Radius
	elseif kind == "Line" or kind == "Dash" then
		return "lane", skill.Width / 2
	elseif kind == "Volley" or kind == "Chain" then
		return "shots", 0
	end
	return "around", skill.Radius or skill.Taunt or skill.Buff and skill.Buff.Party or 0
end

---------------------------------------------------------------- the floor
local CELL = 2 -- studs between two known heights
local RAYS = 10 -- most rays per frame
local ABOVE, BELOW = 9, 24
local STEP = 4 -- a floor higher or lower than this is not where the hero can walk

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true -- effects and veils do not count

local heights, known, asked = {}, 0, 0

local function heightAt(i, k)
	local key = i * 100003 + k
	local height = heights[key]
	if height == nil and asked < RAYS then
		asked += 1
		local hit = workspace:Raycast(v3(i * CELL, Aim.feet.Y + ABOVE, k * CELL), -UP * (ABOVE + BELOW), params)
		height = hit and hit.Position.Y or false
		heights[key] = height
		known += 1
	end
	if not height or math.abs(height - Aim.feet.Y) > STEP then
		return Aim.feet.Y
	end
	return height
end

-- Height of the floor at a place near the hero. A few rays per frame fill the map; until
-- then a place is as high as his own feet.
function Aim.floor(x, z)
	if not Aim.feet then
		return 0
	end
	local i, k = math.floor(x / CELL), math.floor(z / CELL)
	local a, b, c, d = heightAt(i, k), heightAt(i + 1, k), heightAt(i, k + 1), heightAt(i + 1, k + 1)
	if a == b and c == d and a == c then
		return a
	end
	local u, w = x / CELL - i, z / CELL - k
	return (a + (b - a) * u) * (1 - w) + (c + (d - c) * u) * w
end

local function onFloor(point)
	return v3(point.X, Aim.floor(point.X, point.Z), point.Z)
end

local WALL_GAP = 2 -- as in SkillCasts, which moves the hero through a Dash
local walls, wallsAt = {}, -math.huge

-- Studs from `from` along a unit vector to a box, or nil when it is missed.
local function boxAhead(part, from, way)
	local at, look = part.CFrame:PointToObjectSpace(from), part.CFrame:VectorToObjectSpace(way)
	local half, enter, leave = part.Size / 2, 0, math.huge
	for _, axis in ipairs({ "X", "Y", "Z" }) do
		if math.abs(look[axis]) < 1e-5 then
			if math.abs(at[axis]) > half[axis] then
				return nil
			end
		else
			local a, b = (-half[axis] - at[axis]) / look[axis], (half[axis] - at[axis]) / look[axis]
			enter, leave = math.max(enter, math.min(a, b)), math.min(leave, math.max(a, b))
		end
	end
	return leave >= enter and enter or nil
end

-- How far the hero can run that way: walls end it, also the unseen ones of the arena.
function Aim.way(direction, range)
	if not Aim.feet then
		return range
	end
	if os.clock() - wallsAt > 20 then
		wallsAt, walls = os.clock(), {}
		for _, object in ipairs(workspace:GetDescendants()) do
			if object.Name == "WallSegment" and object:IsA("BasePart") then
				table.insert(walls, object)
			end
		end
	end
	local free = range
	for _, height in ipairs({ 2, 4 }) do
		local hit = workspace:Raycast(Aim.feet + UP * height, direction * (range + WALL_GAP), params)
		free = hit and math.min(free, hit.Distance - WALL_GAP) or free
	end
	for _, wall in ipairs(walls) do
		if (wall.Position - Aim.feet).Magnitude < range + 40 then
			local distance = boxAhead(wall, Aim.feet + UP * 3, direction)
			free = distance and math.min(free, distance - WALL_GAP) or free
		end
	end
	return math.max(free, 0)
end

---------------------------------------------------------------- the hero and the monsters
local hero, root, humanoid, class
local bodies = {} -- monsters, whatever their health

local function rescan()
	table.clear(bodies)
	local others = {}
	for _, child in ipairs(workspace:GetChildren()) do
		if child:IsA("Model") then
			local life = child:FindFirstChildOfClass("Humanoid")
			local archetype = child:GetAttribute("Archetype")
			if life or archetype then
				table.insert(others, child)
			end
			if archetype and child.PrimaryPart then
				local data = EnemyData[archetype]
				local size = data and data.Size or v3(4, 5, 4)
				table.insert(bodies, {
					model = child, root = child.PrimaryPart, life = life, body = data and size.X / 3 or 1, wide = size.X * 0.5,
					tall = child:GetAttribute("BarHeight") or size.Y, boss = child:GetAttribute("IsBoss") == true,
				})
			end
		end
	end
	params.FilterDescendantsInstances = others
end

local function lookAtHero()
	hero = player.Character
	root = hero and hero:FindFirstChild("HumanoidRootPart")
	humanoid = hero and hero:FindFirstChildOfClass("Humanoid")
	local name = hero and hero:GetAttribute("Class")
	class = ClassData[name] and name
	if not root or not humanoid or humanoid.Health <= 0 or not class then
		Aim.feet = nil
		return
	end
	local before = Aim.feet
	local hit = workspace:Raycast(root.Position, -UP * 40, params)
	Aim.feet = hit and hit.Position or root.Position - UP * (humanoid.HipHeight + root.Size.Y / 2)
	if known > 6000 or before and (before - Aim.feet).Magnitude > 200 then
		heights, known = {}, 0
	end
end

---------------------------------------------------------------- the skills
local function classSkill(name)
	local ultimate = ClassData[name].Ultimate
	return {
		Name = ultimate.Name, Kind = ultimate.Range and "Blast" or "Nova", Radius = ultimate.Radius, Range = ultimate.Range,
		Cooldown = ultimate.Cooldown, Class = name, Ultimate = true,
	}
end

local large = {} -- [which] = { id, reach, skill }
local casts = 0 -- weapon skills since the hero appeared: with a passive every third is larger

-- As SkillService: the area grows, the range only when the skill finds its own monsters.
local function enlarged(skill, reach)
	local own = PassiveTree.Enlarge(skill, reach)
	if skill.Kind ~= "Chain" and skill.Kind ~= "Volley" then
		own.Range = skill.Range
	end
	if skill.Buff and skill.Buff.Party then
		own.Buff = table.clone(skill.Buff)
		own.Buff.Party *= reach
	end
	return own
end

-- The skill behind a button with its real measures, or nil.
function Aim.skill(which)
	if not class then
		return nil
	end
	local id = class
	if which ~= "Ultimate" then
		id = hero:GetAttribute(which == "Second" and "WeaponSkill2" or "WeaponSkill") or which == "First" and "RustySword"
	end
	local reach = which == "Ultimate" and 1 or PassiveTree.ReachOf(Aim.stats, casts + 1)
	local kept = large[which]
	if not kept or kept.id ~= id or kept.reach ~= reach or kept.class ~= class then
		local skill = which == "Ultimate" and classSkill(class) or id and WeaponSkills.Get(class, id)
		kept = { id = id, reach = reach, class = class, skill = skill and enlarged(skill, reach) or nil }
		large[which] = kept
	end
	return kept.skill
end

function Aim.cooldown(which, seconds)
	COOLING[which] = os.clock() + seconds
end

function Aim.ready(which)
	return Aim.skill(which) ~= nil and os.clock() >= COOLING[which] - 0.1
end

-- True when the hero may fight: no window, no class screen, no menu.
function Aim.free()
	return Aim.feet ~= nil and not (Kit.Busy or Kit.Trading or Kit.Showing) and not GuiService.MenuIsOpen
end

---------------------------------------------------------------- where the aim is
local pointed -- floor under the crosshair
local lastBest = {} -- [which] = point or direction that a tap would take
local bestAt = {} -- [which] = os.clock()

local function facing()
	local look = flat(root.CFrame.LookVector)
	return look.Magnitude > 0.01 and look.Unit or v3(0, 0, -1)
end

local function ahead() -- of the camera, also when it looks straight down
	local frame = workspace.CurrentCamera.CFrame
	local look = flat(frame.LookVector)
	look = look.Magnitude > 0.2 and look or flat(frame.UpVector)
	return look.Magnitude > 0.01 and look.Unit or v3(0, 0, -1)
end

-- Nudges a point towards the nearest monster, less the farther it is.
local function drawn(point, limit, strength)
	local near, least
	for _, monster in ipairs(Aim.monsters) do
		local offset = flat(monster.root.Position - point)
		if offset.Magnitude < limit and (not least or offset.Magnitude < least) then
			near, least = offset, offset.Magnitude
		end
	end
	return near and point + near * (strength * (1 - least / limit)) or point
end

-- The same for a direction, by angle.
local function steered(direction, range, limit, strength)
	local side, least = direction:Cross(UP), limit
	local turn = 0
	for _, monster in ipairs(Aim.monsters) do
		local offset = flat(monster.root.Position - Aim.feet)
		if offset.Magnitude > 1 and offset.Magnitude <= range + monster.body then
			local angle = math.atan2(offset:Dot(side), offset:Dot(direction))
			if math.abs(angle) < least then
				turn, least = angle, math.abs(angle)
			end
		end
	end
	turn *= strength * (1 - least / limit)
	return (direction * math.cos(turn) + side * math.sin(turn)).Unit
end

local function towards(point)
	local offset = flat(point - Aim.feet)
	return offset.Magnitude > 0.6 and offset.Unit or facing()
end

function Aim.point(range)
	if not Aim.feet then
		return Vector3.zero
	end
	return onFloor((Aim.clamp(Aim.feet, pointed or Aim.feet + facing() * range, range)))
end

function Aim.direction()
	return Aim.feet and towards(pointed or Aim.feet) or v3(0, 0, -1)
end

local function strikes(skill, shape, direction)
	if shape == "lane" then
		return Aim.inLane(Aim.monsters, Aim.feet, direction, skill.Range, skill.Width)
	end
	return Aim.shots(Aim.monsters, Aim.feet, direction, skill)
end

-- What a tap would choose, looked for ten times a second.
local function best(which, skill, shape, radius)
	if os.clock() - (bestAt[which] or 0) > 0.1 then
		bestAt[which] = os.clock()
		if shape == "spot" then
			local last = typeof(lastBest[which]) == "Vector3" and lastBest[which] or nil
			lastBest[which] = Aim.bestPoint(Aim.monsters, Aim.feet, skill.Range, radius, last)
		else
			lastBest[which] = Aim.bestDirection(Aim.monsters, Aim.feet, skill.Range, lastBest[which], function(way)
				return strikes(skill, shape, way)
			end)
		end
	end
	return lastBest[which]
end

function Aim.spot(which)
	local skill = Aim.feet and Aim.skill(which)
	if not skill then
		return nil
	end
	local feet, held = Aim.feet, Aim.held
	held = held and held.which == which and held or nil
	local shape, radius = Aim.shape(skill)
	local range = skill.Range or 0
	local spot = { which = which, skill = skill, shape = shape, radius = radius, range = range, width = skill.Width, from = feet, beyond = false }
	local reach = shape == "around" and 0 or range

	local byFinger = held and held.offset
	local byTap = not byFinger and (held and held.auto or not held and Aim.touch)
	local raw, direction
	if shape == "around" then
		raw, direction = feet, facing()
	elseif byFinger then
		local offset = held.offset
		local look = ahead()
		direction = look:Cross(UP) * offset.X - look * offset.Y
		direction = direction.Magnitude > 0.01 and direction.Unit or facing()
		raw = feet + direction * reach * clamp(offset.Magnitude / PULL, 0, 1)
	elseif byTap then
		local choice = best(which, skill, shape, radius)
		if shape == "spot" then
			raw = choice or feet + facing() * reach
			direction = towards(raw)
		else
			direction = choice or facing()
			raw = feet + direction * reach
		end
	else
		raw = pointed or feet + facing() * reach
		direction = towards(raw)
	end

	if shape == "spot" then
		if not byTap and not (Aim.over and not byFinger) then
			local help = byFinger or Aim.locked()
			raw = drawn(raw, help and 9 or 4.5, help and 0.6 or 0.4)
		end
		local point, beyond = Aim.clamp(feet, raw, reach)
		spot.point, spot.beyond = onFloor(point), beyond
		spot.direction = towards(point)
		spot.preys = Aim.inCircle(Aim.monsters, point, radius)
	elseif shape == "around" then
		spot.point, spot.direction = feet, direction
		spot.preys = skill.Kind == "Buff" and not skill.Damage and {} or Aim.inCircle(Aim.monsters, feet, radius)
	else
		if not byTap then
			direction = steered(direction, reach, rad(byFinger and 14 or Aim.locked() and 9 or 5), byFinger and 0.8 or 0.6)
		end
		spot.direction = direction
		spot.point = onFloor(feet + direction * reach)
		spot.preys = strikes(skill, shape, direction)
	end
	return spot
end

local lastPrey -- so that fingers do not jump between two monsters
function Aim.enemy(reach)
	if not Aim.feet then
		return nil
	end
	local direction = Aim.touch and (facing() + ahead() * 0.6).Unit or Aim.direction()
	local chosen = Aim.choose(Aim.monsters, root.Position, direction, reach, Aim.over, Aim.touch, lastPrey)
	lastPrey = chosen and chosen.model
	return lastPrey
end

-- Monster under a place of the screen, grown by `pad` pixels.
function Aim.at(screen, pad)
	local camera = workspace.CurrentCamera
	local found, least
	for _, monster in ipairs(Aim.monsters) do
		local at, scale = Aim.project(camera, monster.root.Position)
		if at then
			local x = (screen.X - at.X) / (monster.wide * scale + pad)
			local y = (screen.Y - at.Y) / (monster.tall * 0.55 * scale + pad)
			local gap = math.sqrt(x * x + y * y)
			if gap < 1 then
				gap += monster.far * 0.01 -- of two behind each other the nearer one
				if not least or gap < least then
					found, least = monster, gap
				end
			end
		end
	end
	return found
end

---------------------------------------------------------------- turning the hero
local turning -- { humanoid, direction, till }

local function stopTurning()
	if turning then
		turning.humanoid.AutoRotate = true
		turning = nil
	end
end

function Aim.face(direction, seconds)
	-- with the camera locked behind him it already turns him
	if not root or not humanoid or root.Anchored or UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter or direction.Magnitude < 0.01 then
		return
	end
	if turning and turning.humanoid ~= humanoid then
		stopTurning()
	end
	turning = { humanoid = humanoid, direction = direction, till = os.clock() + (seconds or 0.35) }
	humanoid.AutoRotate = false -- else walking turns him back
end

RunService.Stepped:Connect(function(_, dt)
	if not turning then
		return
	end
	if os.clock() > turning.till or not Aim.feet or humanoid ~= turning.humanoid or root.Anchored then
		stopTurning()
		return
	end
	local look, goal = facing(), turning.direction
	local angle = math.atan2(look:Cross(goal).Y, look:Dot(goal))
	if math.abs(angle) > 0.02 then
		root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, angle * (1 - math.exp(-dt * TURN_SPEED)), 0) * root.CFrame.Rotation
	end
end)

---------------------------------------------------------------- the buttons
local asking -- the skill whose answer is on its way
Aim.denied = -10 -- os.clock() of the last press that came too early
Aim.cast = nil -- { spot, at = os.clock() } of the last cast, for the drawings

function Aim.press(which)
	if not Aim.free() then
		return false
	end
	if not Aim.ready(which) then
		Aim.denied = os.clock()
		return false
	end
	-- a click on the button itself says nothing about the aim
	Aim.held = { which = which, auto = Aim.touch or Aim.clicked == true, at = os.clock() }
	return true
end

function Aim.drag(which, offset)
	local held = Aim.held
	if not held or held.which ~= which then
		return
	end
	local far = offset.Magnitude > TAP
	if far then
		held.offset, held.auto, held.back = offset, false, false
	elseif held.offset then
		held.back = true -- the finger came home
	end
end

function Aim.cancel(which)
	if Aim.held and (not which or Aim.held.which == which) then
		Aim.held = nil
	end
end

function Aim.release(which)
	local held = Aim.held
	if not held or held.which ~= which then
		return false
	end
	if held.back or not Aim.free() or not Aim.ready(which) then
		Aim.held = nil
		return false
	end
	local spot = Aim.spot(which)
	Aim.held = nil
	if not spot then
		return false
	end
	asking = which
	COOLING[which] = os.clock() + 0.4 -- until the server answers
	Aim.cast = { spot = spot, at = os.clock() }
	local target = spot.shape ~= "around" and spot.point or nil
	if target then
		Aim.face(spot.direction, 0.45)
	end
	if which == "Ultimate" then
		Remotes.Get("RequestUltimate"):FireServer(target)
	else
		Remotes.Get("RequestAbility"):FireServer(target, which == "Second")
	end
	return true
end

-- Joins a GuiButton to a skill: press, drag out to aim, back in to cancel, let go to cast.
function Aim.button(button, which)
	local finger, from
	button.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if finger or kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1 or input.UserInputState ~= Enum.UserInputState.Begin then
			return
		end
		Aim.clicked = true
		if Aim.press(which) then
			finger, from = input, v2(input.Position.X, input.Position.Y)
		end
		Aim.clicked = false
	end)
	UserInputService.InputChanged:Connect(function(input)
		if finger and (input == finger or finger.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
			Aim.drag(which, v2(input.Position.X, input.Position.Y) - from)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if finger and (input == finger or input.UserInputType == Enum.UserInputType.MouseButton1 and finger.UserInputType == input.UserInputType) then
			finger = nil
			Aim.release(which)
		end
	end)
end

local PADS = { [Enum.UserInputType.Touch] = true, [Enum.UserInputType.Gamepad1] = true }
local HANDS = { [Enum.UserInputType.MouseButton1] = true, [Enum.UserInputType.MouseButton2] = true, [Enum.UserInputType.MouseMovement] = true }
local function tell(input)
	if PADS[input.UserInputType] then
		Aim.touch = true
	elseif HANDS[input.UserInputType] then
		Aim.touch = false
	end
end
UserInputService.InputBegan:Connect(function(input)
	tell(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		Aim.cancel()
	end
end)
UserInputService.InputChanged:Connect(tell)

---------------------------------------------------------------- the server's answers
local KINDS = { ability = "First", ability2 = "Second", ultimate = "Ultimate" }
Remotes.Get("Notify").OnClientEvent:Connect(function(text, kind, seconds)
	local left = type(text) == "string" and string.match(text, "em recarga %((%d+)s%)")
	if left and asking then
		Aim.cooldown(asking, tonumber(left))
	end
	local which = KINDS[kind]
	local skill = which and Aim.skill(which)
	if skill then
		Aim.cooldown(which, tonumber(seconds) or skill.Cooldown * Aim.stats.Cooldown)
		casts += which == "Ultimate" and 0 or 1
		if skill.Buff and skill.Buff.Ready then
			COOLING.First = 0
		end
	end
end)

player.CharacterAdded:Connect(function()
	casts = 0
end)

Remotes.Get("UpdateInventory").OnClientEvent:Connect(function(data)
	if data and data.Class then
		Aim.stats = PassiveTree.Stats(data, player:GetAttribute("Vip") == true)
	end
end)

---------------------------------------------------------------- every frame
local nextScan = 0
local HIGH = 0.33 -- of the screen: over the hero's head when the crosshair cannot be moved
local SHOULDER = v3(1.6, 1.3, 0) -- the camera beside him then, so that he hides nobody

-- Shift lock: the mouse stays in the middle of the screen and turns the camera.
function Aim.locked()
	return not Aim.pretend and UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
end

local function firstPerson()
	local camera = workspace.CurrentCamera
	return (camera.CFrame.Position - camera.Focus.Position).Magnitude < 1.5
end

local offset, shouldered = Vector3.zero, nil -- what was added to the camera of this humanoid
local function shoulder(dt)
	local goal = humanoid and Aim.fight and Aim.locked() and not firstPerson() and SHOULDER or Vector3.zero
	if shouldered ~= humanoid then
		offset, shouldered = Vector3.zero, humanoid
	end
	if humanoid and (goal - offset).Magnitude > 0.001 then
		offset = (goal - offset).Magnitude < 0.02 and goal or offset:Lerp(goal, 1 - math.exp(-dt * 10))
		humanoid.CameraOffset = offset
	end
end

local function where() -- the crosshair wants to be here
	if Aim.pretend then
		return Aim.pretend
	end
	local view = workspace.CurrentCamera.ViewportSize
	if not Aim.touch and not Aim.locked() then
		return UserInputService:GetMouseLocation()
	end
	return v2(view.X * 0.5, view.Y * (firstPerson() and 0.5 or HIGH))
end

function Aim.step(dt)
	asked = 0
	local now = os.clock()
	if now >= nextScan then
		nextScan = now + 0.25
		rescan()
	end
	lookAtHero()
	table.clear(Aim.monsters)
	if not Aim.feet then
		Aim.fight, Aim.over, Aim.held, pointed = false, nil, nil, nil
		return
	end

	local nearest = math.huge
	for _, monster in ipairs(bodies) do
		if monster.root.Parent and monster.model.Parent and (not monster.life or monster.life.Health > 0) then
			local at = monster.root.Position
			monster.far = flat(at - Aim.feet).Magnitude
			if monster.far < 160 and math.abs(at.Y - Aim.feet.Y) < 20 then
				monster.at = onFloor(at)
				nearest = math.min(nearest, monster.far)
				table.insert(Aim.monsters, monster)
			end
		end
	end
	local fight = nearest < NEAR_FIGHT
	for _, def in ipairs(DungeonData) do
		fight = fight or (Aim.feet - def.Origin).Magnitude < DUNGEON
	end
	Aim.fight = fight
	if Aim.held and (not Aim.free() or not Aim.skill(Aim.held.which)) then
		Aim.held = nil
	end

	local camera = workspace.CurrentCamera
	local screen = where()
	shoulder(dt)
	Aim.over = Aim.at(screen, Aim.touch and 54 or Aim.locked() and 24 or 8)
	local eye, way = Aim.ray(camera, screen)
	local spot = Aim.meet(eye, way, Aim.feet.Y)
	if not spot or (spot - Aim.feet).Magnitude > 400 then
		local level = flat(way)
		spot = Aim.feet + (level.Magnitude > 0.01 and level.Unit or ahead()) * 400
	else -- a second look when the floor is not level there
		local height = Aim.floor(spot.X, spot.Z)
		spot = math.abs(height - Aim.feet.Y) > 0.2 and Aim.meet(eye, way, height) or spot
	end
	-- a monster stands taller than its floor: the ray meets the floor far behind it
	pointed = Aim.over and Aim.over.at or spot

	-- the crosshair of fingers glides to its monster, or to the place that is dragged
	if Aim.touch and not Aim.pretend then
		local goal = screen
		local held = Aim.held and Aim.held.offset and Aim.spot(Aim.held.which)
		if held then
			local far = held.shape == "spot" and held.point or Aim.feet + held.direction * math.min(held.range, 14)
			goal = Aim.project(camera, far) or goal
		elseif Aim.over then
			goal = Aim.project(camera, Aim.over.root.Position) or goal
		end
		screen = Aim.screen:Lerp(goal, 1 - math.exp(-dt * 16))
	end
	Aim.screen = screen
end

-- after the camera, its shake and the city's sight
RunService:BindToRenderStep("VaultAim", Enum.RenderPriority.Camera.Value + 4, Aim.step)

return Aim
