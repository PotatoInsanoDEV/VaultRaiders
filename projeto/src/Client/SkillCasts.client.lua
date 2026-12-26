--!optimize 2
-- Weapon skills as this client sees them: draws every cast (SkillFx), bakes ahead what the
-- heroes around carry, moves my own hero through a Dash, and shows on the monsters what
-- the skills left on them (attributes Stunned, Burning, Slowed, set by the server).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = require(Modules:WaitForChild("Remotes"))
local WeaponSkills = require(Modules:WaitForChild("WeaponSkills"))
local EnemyData = require(Modules:WaitForChild("EnemyData"))
local Energy = require(script.Parent:WaitForChild("Energy"))
local SkillFx = require(script.Parent:WaitForChild("SkillFx"))
local Art = require(script.Parent:WaitForChild("SkillArt"):WaitForChild("Kit"))
local Kit = require(script.Parent:WaitForChild("VfxKit"))

local v3 = Vector3.new
local sin, cos, clamp = math.sin, math.cos, math.clamp
local TAU = math.pi * 2
local UP = Vector3.yAxis
local localPlayer = Players.LocalPlayer

---------------------------------------------------------------- running through a Dash
local WALL_GAP = 2 -- studs kept from a wall
local DEEPEST = 14 -- studs from the root to the floor: beyond it there is no floor to run on
local walls, wallsAt = {}, -math.huge

-- The arena's invisible walls cannot be found by a ray (clicks go through them), so they
-- are measured by hand.
local function hiddenWalls()
	if os.clock() - wallsAt > 20 then
		wallsAt = os.clock()
		walls = {}
		for _, object in ipairs(workspace:GetDescendants()) do
			if object.Name == "WallSegment" and object:IsA("BasePart") then
				table.insert(walls, object)
			end
		end
	end
	return walls
end

-- Studs from `from` along the unit vector `look` to a box, or nil when it is missed.
local function boxAhead(part, from, look)
	local at, way = part.CFrame:PointToObjectSpace(from), part.CFrame:VectorToObjectSpace(look)
	local half = part.Size / 2
	local enter, leave = -math.huge, math.huge
	for _, axis in ipairs({ "X", "Y", "Z" }) do
		if math.abs(way[axis]) < 1e-5 then
			if math.abs(at[axis]) > half[axis] then
				return nil
			end
		else
			local a, b = (-half[axis] - at[axis]) / way[axis], (half[axis] - at[axis]) / way[axis]
			enter, leave = math.max(enter, math.min(a, b)), math.min(leave, math.max(a, b))
		end
	end
	return leave >= math.max(enter, 0) and math.max(enter, 0) or nil
end

-- How far he can run: walls end it, heroes and monsters do not.
local function freeWay(root, look, range)
	local others = {}
	for _, child in ipairs(workspace:GetChildren()) do
		if child:FindFirstChildOfClass("Humanoid") then
			table.insert(others, child)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = others
	params.RespectCanCollide = true
	local free = range
	for _, height in ipairs({ -1, 1 }) do
		local from = root.Position + UP * height
		local hit = workspace:Raycast(from, look * (range + WALL_GAP), params)
		if hit then
			free = math.min(free, hit.Distance - WALL_GAP)
		end
	end
	for _, wall in ipairs(hiddenWalls()) do
		if wall.Parent and (wall.Position - root.Position).Magnitude < range + 40 then
			local distance = boxAhead(wall, root.Position, look)
			if distance then
				free = math.min(free, distance - WALL_GAP)
			end
		end
	end
	if workspace:Raycast(root.Position, -UP * DEEPEST, params) then
		for studs = 3, math.floor(math.max(free, 0)), 3 do -- never off an edge
			if not workspace:Raycast(root.Position + look * studs, -UP * DEEPEST, params) then
				free = studs - 3
				break
			end
		end
	end
	return math.max(free, 0)
end

local function dash(character, skill, origin, target)
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local look = v3(target.X - origin.Position.X, 0, target.Z - origin.Position.Z)
	if not root or not humanoid or look.Magnitude < 0.1 then
		return
	end
	look = look.Unit
	task.wait(math.max(skill.Contact - Art.DASH_LEAD, 0))
	if humanoid.Health <= 0 or not root.Parent then
		return
	end
	local way = freeWay(root, look, skill.Range)
	local gone, began = 0, os.clock()
	while gone < way and root.Parent and humanoid.Health > 0 do
		RunService.Heartbeat:Wait()
		local goal = way * Art.easeOut(math.min((os.clock() - began) / Art.DASH_TIME, 1))
		root.CFrame = CFrame.lookAt(root.Position, root.Position + look) + look * (goal - gone)
		gone = goal
		local fall = root.AssemblyLinearVelocity.Y
		root.AssemblyLinearVelocity = v3(0, math.min(fall, 0), 0)
	end
end

---------------------------------------------------------------- casts
local froze = {} -- the latest casts of ice that stun: { center, reach, till }

local function rememberIce(skill, origin, target)
	if skill.Element == "Ice" and skill.Stun then
		for i = #froze, 1, -1 do
			if froze[i].till < os.clock() then
				table.remove(froze, i)
			end
		end
		local center = (skill.Range or 0) > 0 and target or origin.Position
		table.insert(froze, { center = center, reach = (skill.Radius or 12) + 8, till = os.clock() + skill.Contact + 0.8 })
	end
end

Remotes.Get("PlayVFX").OnClientEvent:Connect(function(kind, origin, target, _, character, aimed, skillId, class)
	local skill = kind == "Skill" and WeaponSkills.Get(class, skillId)
	if not skill then
		return
	end
	rememberIce(skill, origin, target)
	SkillFx.play(class, skillId, origin, target, character, aimed)
	if skill.Kind == "Dash" and character and character == localPlayer.Character then
		task.spawn(dash, character, skill, origin, target)
	end
end)

---------------------------------------------------------------- baking ahead
local function prepare(character)
	local class = character:GetAttribute("Class")
	for _, name in ipairs({ "WeaponSkill", "WeaponSkill2" }) do
		local skillId = character:GetAttribute(name)
		local skill = class and skillId and WeaponSkills.Get(class, skillId)
		if skill then
			SkillFx.prepare(class, skillId)
			if character:GetAttribute("Awakened") then
				Energy.prepare(Art.palette(skill), { "thorns" })
			end
		end
	end
end

local function watch(character)
	local queued = false
	local function refresh() -- class and skill change together
		if not queued then
			queued = true
			task.delay(character == localPlayer.Character and 0.1 or 1.5, function()
				queued = false
				if character.Parent then
					prepare(character)
				end
			end)
		end
	end
	for _, name in ipairs({ "Class", "WeaponSkill", "WeaponSkill2", "Awakened" }) do
		character:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()
end

local function watchPlayer(player)
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end
end
Players.PlayerAdded:Connect(watchPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	watchPlayer(player)
end

---------------------------------------------------------------- what the skills leave on a monster
local MOST = 14 -- statuses drawn at the same time; the farther monsters go without
local FAR = 120
local FOREVER = 60 -- seconds; the server ends every status long before
local shown = 0

-- Floor under a monster, its half width and its height.
local function bodyOf(model)
	local root = model.PrimaryPart
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local data = EnemyData[model:GetAttribute("Archetype")]
	local size = data and data.Size or root.Size
	local drop = humanoid and humanoid.HipHeight + root.Size.Y / 2 or size.Y / 2
	return { root = root, drop = drop, wide = math.max(size.X, size.Z, 2.4) * 0.5, tall = model:GetAttribute("BarHeight") or math.max(size.Y, drop * 1.7) }
end

-- Pieces that stay on the monster: draw(pieces, floor, age, level 0..1). Returns stop().
local function wear(body, palette, kinds, draw)
	local order = { palette = palette }
	local ended
	Art.show(order, kinds, FOREVER, function(pieces)
		return function(age)
			if not body.root.Parent then
				return false
			end
			ended = ended or order.ending and age
			local level = clamp(age / 0.16, 0.02, 1) * (ended and 1 - (age - ended) / 0.2 or 1)
			if level <= 0 then
				return false
			end
			draw(pieces, body.root.Position - UP * body.drop, age, level)
			return true
		end
	end)
	return function()
		order.ending = true
	end
end

local STATUS = {}

-- Cartoon stars around the head; a block of ice when a skill of ice did it.
function STATUS.Stunned(body)
	for _, ice in ipairs(froze) do
		local away = body.root.Position - ice.center
		if ice.till > os.clock() and v3(away.X, 0, away.Z).Magnitude < ice.reach then
			local turn, size = Kit.Random:NextNumber(0, TAU), v3(body.wide * 1.5, body.tall / 2.3, body.wide * 1.5)
			local melt = wear(body, Art.PALETTES.Ice, { "iceEdge", "iceGlass" }, function(pieces, floor, age, level)
				local frame = CFrame.new(floor - UP * 0.2) * CFrame.Angles(0, turn, 0)
				local grow = size * Art.overshoot(age / 0.16) * (1.25 - 0.25 * level)
				Art.place(pieces[1], frame, grow, 1 - math.min(level * 2, 1))
				Art.place(pieces[2], frame, grow * 0.99, 1 - 0.5 * level)
			end)
			return function()
				melt()
				if body.root.Parent then
					for _ = 1, 3 do
						Energy.glint(body.root.Position + Kit.Random:NextUnitVector() * body.wide * 1.4, Art.PALETTES.Ice, { size = body.wide * 1.6 })
					end
				end
			end
		end
	end
	return wear(body, Art.PALETTES.Sun, { "star", "star", "star" }, function(pieces, floor, age, level)
		for i, piece in ipairs(pieces) do
			local angle = i / 3 * TAU + age * 4.2
			local at = floor + UP * (body.tall + 0.4 + 0.2 * sin(angle * 2)) + v3(sin(angle), 0, cos(angle)) * (body.wide * 0.8 + 0.4)
			Art.place(piece, CFrame.lookAt(at, workspace.CurrentCamera.CFrame.Position) * CFrame.Angles(0, 0, sin(age * 6 + i) * 0.5), (0.42 + body.wide * 0.12) * level)
		end
	end)
end

function STATUS.Burning(body)
	local fire = Energy.flames(body.root, Art.PALETTES.Fire, { style = "body", radius = body.wide * 0.85, height = body.tall * 0.62, count = 7, drop = body.drop, time = FOREVER })
	return function()
		fire:stop()
	end
end

-- Crystals of frost that hold the feet.
function STATUS.Slowed(body)
	return wear(body, Art.PALETTES.Ice, { "ice", "ice", "ice", "ice", "ice" }, function(pieces, floor, age, level)
		for i, piece in ipairs(pieces) do
			local tall = (0.9 + i % 3 * 0.45) * (0.7 + body.wide * 0.25) * level * Art.overshoot((age - i * 0.03) / 0.16)
			tall = math.max(tall, 0.02)
			local frame = CFrame.new(floor) * CFrame.Angles(0, i / 5 * TAU + 0.4, 0) * CFrame.new(0, -0.1, -body.wide * 1.05) * CFrame.Angles(-0.35, i * 2, 0)
			Art.place(piece, frame, v3(tall * 0.16, tall / 10, tall * 0.16))
		end
	end)
end

local function watchMonster(model)
	if not model:IsA("Model") or Players:GetPlayerFromCharacter(model) or not (model:GetAttribute("Archetype") or model:FindFirstChildOfClass("Humanoid")) then
		return
	end
	local active = {} -- [status] = stop()
	local function refresh(name)
		local on = model:GetAttribute(name) and model.Parent and true or false
		if on and not active[name] and model.PrimaryPart and shown < MOST and Kit.viewDistance(model.PrimaryPart.Position) < FAR then
			shown += 1
			active[name] = STATUS[name](bodyOf(model))
		elseif not on and active[name] then
			shown -= 1
			active[name]()
			active[name] = nil
		end
	end
	for name in pairs(STATUS) do
		model:GetAttributeChangedSignal(name):Connect(function()
			refresh(name)
		end)
		refresh(name)
	end
	model.AncestryChanged:Connect(function()
		for name in pairs(STATUS) do
			refresh(name)
		end
	end)
end

workspace.ChildAdded:Connect(watchMonster)
for _, child in ipairs(workspace:GetChildren()) do
	task.spawn(watchMonster, child)
end
