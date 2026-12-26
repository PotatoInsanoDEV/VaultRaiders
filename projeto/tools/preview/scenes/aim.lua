-- The aim. MODE="test" checks the rules of Client/Aim and prints them; any other MODE is a
-- picture: "class skill which state x z", for example MODE="Mage FlameEdge First held 4 -22"
--   which = First|Second|Ultimate   state = held|idle|back|cast
--   x z   = where the crosshair points, studs from the hero (-z is ahead)
--   more words: bumpy (uneven floor), top|low|side|first (camera), plain (no arena), hud (all buttons), far=studs
-- Several pictures of one arena: join them with "/"; the n-th is taken at --time (n - 1) * 6.
-- node tools/preview/run.mjs tools/preview/scenes/aim.lua out.png --jobs 1 --size 64x64 MODE=test
-- node tools/preview/gui.mjs tools/preview/scenes/aim.lua out.png --world [--touch] --mode "..."
local v2, v3, rgb = Vector2.new, Vector3.new, Color3.fromRGB
local pictures = string.split(MODE or "Mage FlameEdge First held 3 -22", "/")
local words = string.split(pictures[1], " ")
local has = {}
for _, word in ipairs(words) do
	has[word] = true
end

---------------------------------------------------------------- rules
if words[1] == "test" then
	local hero = character("Mage", CFrame.new(2000, 0, 0), { WeaponSkill = "FlameEdge", WeaponSkill2 = "FlameEdge2" })
	hero.PrimaryPart.Anchored = false -- else nobody may turn him
	workspace.CurrentCamera.CFrame = CFrame.lookAt(v3(2000, 14, 16), v3(2000, 2, -8))
	local Aim = module("Aim")
	local failed, passed = 0, 0
	local function check(name, good)
		if good then
			passed += 1
		else
			failed += 1
			print("FAILED: " .. name)
		end
	end
	local function near(a, b, gap)
		return (a - b).Magnitude < (gap or 0.01)
	end
	local function monster(x, z, more)
		local one = { root = { Position = v3(x, 2.5, z) }, body = 1.33, wide = 2, tall = 5, model = {} }
		for key, value in pairs(more or {}) do
			one[key] = value
		end
		return one
	end
	local zero, front = Vector3.zero, v3(0, 0, -1)

	local point, beyond = Aim.clamp(zero, v3(0, 7, -50), 20)
	check("clamp shortens and keeps the floor", near(point, v3(0, 0, -20)) and beyond)
	point, beyond = Aim.clamp(zero, v3(3, 0, -4), 20)
	check("clamp leaves a near point alone", near(point, v3(3, 0, -4)) and not beyond)
	check("clamp on the hero himself", near(Aim.clamp(zero, zero, 0), zero))
	check("a level ray has no floor", Aim.meet(v3(0, 5, 0), front, 0) == nil)
	check("a rising ray has no floor", Aim.meet(v3(0, 5, 0), v3(0, 0.5, -1).Unit, 0) == nil)
	check("a falling ray", near(Aim.meet(v3(0, 5, 0), v3(0, -1, -1).Unit, 0), v3(0, 0, -5)))

	local camera = workspace.CurrentCamera
	for name, frame in pairs({
		behind = CFrame.lookAt(v3(3, 8, 15), v3(0, 3, 0)), top = CFrame.lookAt(v3(0, 60, 0.1), zero), first = CFrame.lookAt(v3(0, 4.5, 0), v3(0, 3, -10)), low = CFrame.lookAt(v3(0, 1.5, 12), v3(0, 3, 0)),
	}) do
		local view = { CFrame = frame, ViewportSize = v2(844, 390), FieldOfView = 70 }
		local eye, way = Aim.ray(view, v2(300, 330))
		local floor = Aim.meet(eye, way, 0)
		local back = floor and Aim.project(view, floor)
		check("ray and projection agree, camera " .. name, back and (back - v2(300, 330)).Magnitude < 0.5)
	end

	local group = { monster(0, -10), monster(3, -12), monster(-2, -13), monster(14, 4) }
	check("circle", #Aim.inCircle(group, v3(0, 0, -12), 5) == 3)
	check("lane", #Aim.inLane(group, zero, front, 11, 4) == 2) -- the third is too far, the fourth beside
	check("lane counts the body", #Aim.inLane({ monster(3.2, -5) }, zero, front, 11, 4) == 1 and #Aim.inLane({ monster(3.5, -5) }, zero, front, 11, 4) == 0)
	local best = Aim.bestPoint(group, zero, 20, 6)
	check("a tap takes the group", best and #Aim.inCircle(group, best, 6) == 3)
	check("a tap prefers the boss", near(Aim.bestPoint({ monster(0, -10), monster(0, 12, { boss = true }) }, zero, 20, 4), v3(0, 0, 12), 4))
	check("nobody there", Aim.bestPoint({}, zero, 20, 6) == nil and Aim.bestPoint({ monster(0, -90) }, zero, 20, 6) == nil)
	best = Aim.bestPoint({ monster(0, -25) }, zero, 20, 6)
	check("a group at the edge of the range", best and near(best, v3(0, 0, -20)))
	local way = Aim.bestDirection(group, zero, 20, nil, function(look)
		return Aim.inLane(group, zero, look, 20, 6)
	end)
	check("the best lane", way and #Aim.inLane(group, zero, way, 20, 6) == 3)

	local volley = Aim.shots(group, zero, front, { Kind = "Volley", Range = 40, Hits = 5 })
	check("volley: each one before anybody twice", #volley == 5 and volley[1] == group[1] and volley[4] == group[1] and volley[2] == group[3] and volley[3] == group[2]) -- the third stands closer to the line
	local chain = Aim.shots(group, zero, front, { Kind = "Chain", Range = 40, Hits = 6, Hop = 14 })
	check("chain hops within its reach", #chain == 3 and chain[1] == group[1])
	check("chain takes who stands behind when nobody is ahead", Aim.shots({ group[4] }, zero, front, { Kind = "Chain", Range = 40, Hits = 6, Hop = 14 })[1] == group[4])

	check("blow: who is pointed at", Aim.choose(group, v3(0, 2.5, 0), v3(1, 0, 0), 44, group[4], false) == group[4])
	check("blow: the one ahead", Aim.choose(group, v3(0, 2.5, 0), front, 44, nil, false) == group[1])
	check("blow: not behind the back with a mouse", Aim.choose({ monster(0, 25) }, v3(0, 2.5, 0), front, 44, nil, false) == nil)
	check("blow: anybody for a finger", Aim.choose({ monster(0, 25) }, v3(0, 2.5, 0), front, 44, nil, true) ~= nil)
	check("blow: out of reach", Aim.choose(group, v3(0, 2.5, 0), front, 8, nil, false) == nil)

	-- the whole way, with a pretended mouse
	local function grunt(x, z)
		local model, body = Instance.new("Model"), Instance.new("Part")
		body.Anchored, body.Size, body.CFrame, body.Parent = true, v3(2, 2, 2), CFrame.new(2000 + x, 2.5, z), model
		model.PrimaryPart = body
		model:SetAttribute("Archetype", "Grunt")
		Instance.new("Humanoid").Parent = model
		model.Parent = workspace
		return model
	end
	local target = grunt(5, -18)
	local close = grunt(-3, -6)
	local function aimAt(offset)
		Aim.pretend = Aim.project(camera, v3(2000, 0, 0) + offset)
		task.wait(0.4)
	end
	aimAt(v3(-14, 0, -20))
	check("in a fight", Aim.fight and Aim.free())
	local spot = Aim.spot("First")
	check("the circle lands where it is aimed", near(spot.point, v3(1986, 0, -20), 0.2))
	local bare = module("WeaponSkills").Get("Mage", "FlameEdge")
	check("its real size", spot.radius == bare.Radius and spot.range == bare.Range)
	Aim.stats = table.clone(Aim.stats)
	Aim.stats.SkillReach = 1.2
	spot = Aim.spot("First")
	check("passives enlarge the circle, not the range", math.abs(spot.radius - bare.Radius * 1.2) < 0.01 and spot.range == bare.Range)
	aimAt(v3(5, 2.5, -18))
	check("a monster under the crosshair", Aim.over ~= nil and Aim.over.model == target)
	check("and the circle on its feet", near(Aim.spot("First").point, v3(2005, 0, -18), 0.1))
	check("blow at it", Aim.enemy(34) == target and Aim.enemy(12) == close)
	check("press, drag back, release: nothing", Aim.press("First") and Aim.held ~= nil)
	Aim.drag("First", v2(60, 0))
	spot = Aim.spot("First")
	check("a finger to the right aims to the right of the camera", spot.point.X > 2010 and math.abs(spot.point.Z) < 6)
	Aim.drag("First", v2(3, 2))
	check("cancelled", Aim.held.back == true and Aim.release("First") == false and Aim.held == nil)
	check("press again and cast", Aim.press("First") and Aim.release("First"))
	check("then it rests", not Aim.press("First"))
	task.wait(0.5)
	local look = hero.PrimaryPart.CFrame.LookVector
	check("the hero has turned to the aim", look:Dot(v3(5, 0, -18).Unit) > 0.98)
	check("and may turn by himself again", hero:FindFirstChildOfClass("Humanoid").AutoRotate == true)
	fire("Notify", "Meteoro!", "ability", 7)
	check("the cooldown began", not Aim.ready("First") and Aim.ready("Second"))
	Aim.touch, Aim.pretend = true, nil
	local size = Aim.skill("Second").Radius or 0
	Aim.stats.ThirdEcho = true
	fire("Notify", "Muralha!", "ability", 7)
	check("the third skill is larger", (Aim.skill("Second").Radius or 0) > size * 1.2)
	fire("Notify", "Muralha!", "ability", 7)
	check("the fourth is not", (Aim.skill("Second").Radius or 0) == size)
	task.wait(0.3)
	check("a tap on a phone finds them alone", Aim.press("Second") and #Aim.spot("Second").preys == 2 and Aim.release("Second"))
	module("HudKit").Busy = true
	check("no aim behind a window", not Aim.press("Ultimate"))
	-- shift lock: over his head, from behind his shoulder
	local input, view, soul = game:GetService("UserInputService"), workspace.CurrentCamera.ViewportSize, hero:FindFirstChildOfClass("Humanoid")
	local function wait90()
		for _ = 1, 90 do
			Aim.step(1 / 60)
		end
	end
	workspace.CurrentCamera.Focus = CFrame.new(2000, 4.5, 0)
	Aim.pretend, Aim.touch, input.MouseBehavior = nil, false, Enum.MouseBehavior.LockCenter
	wait90()
	check("locked: crosshair at a third", math.abs(Aim.screen.X - view.X / 2) < 1 and math.abs(Aim.screen.Y - view.Y * 0.33) < 1)
	check("locked: camera over the shoulder", soul.CameraOffset.X > 1.5 and soul.CameraOffset.Y > 1.2)
	workspace.CurrentCamera.Focus = workspace.CurrentCamera.CFrame
	wait90()
	check("first person: crosshair in the middle", math.abs(Aim.screen.Y - view.Y * 0.5) < 1 and soul.CameraOffset.Magnitude < 0.01)
	workspace.CurrentCamera.Focus = CFrame.new(2000, 4.5, 0)
	wait90()
	input.MouseBehavior = Enum.MouseBehavior.Default
	wait90()
	check("unlocked: camera back", soul.CameraOffset.Magnitude < 0.01)
	print(string.format("aim: %d passed, %d failed", passed, failed))
	return { shots = { { from = v3(0, 5, 5), to = zero } } }
end

---------------------------------------------------------------- the picture
local class, id, which, state = words[1], words[2], words[3], words[4]
local def = module("DungeonData")[1]
local Lighting = game:GetService("Lighting")
if not workspace:FindFirstChild("Terrain") then
	Instance.new("Folder", workspace).Name = "Terrain"
end
local origin = def.Origin + v3(0, 0, 22)
local server = game:GetService("ServerScriptService")
local builder = server:FindFirstChild(def.Builder, true)
if has.plain or has.bumpy then
	local function solid(size, at, color)
		local part = Instance.new("Part")
		part.Size, part.CFrame, part.Anchored, part.Color, part.Material, part.Parent = size, at + origin, true, color, Enum.Material.Slate, workspace
	end
	solid(v3(300, 1, 300), CFrame.new(0, -0.5, 0), rgb(92, 88, 112))
	if has.bumpy then
		for i = 0, 5 do
			solid(v3(13, 1, 5), CFrame.new(4, i * 0.45 - 0.5, -10 - i * 5), rgb(112 + i * 6, 104 + i * 5, 128))
		end
	end
elseif builder then
	require(builder).Build(def)
end

-- what the server would write on the hero
local function arm(hero, own, skill)
	local weapon = string.gsub(skill, "2$", "")
	hero:SetAttribute("Weapon", weapon)
	hero:SetAttribute("WeaponSkill", weapon)
	hero:SetAttribute("WeaponSkill2", weapon .. "2")
	hero:SetAttribute("Class", own)
end
local hero = character(class, CFrame.new(origin), { Weapon = string.gsub(id, "2$", "") })
arm(hero, class, id)
local camera = workspace.CurrentCamera
local views = {
	game = { v3(6, 12, 15), v3(1, 2, -9) }, top = { v3(0, 52, 8), v3(0, 0, -14) }, low = { v3(3, 3.4, 13), v3(0, 3.4, 0) },
	side = { v3(26, 15, 4), v3(0, 2, -14) }, first = { v3(0, 5, -0.5), v3(0, 2.4, -10) },
}
local view = views.game
for name, other in pairs(views) do
	view = has[name] and other or view
end
camera.FieldOfView = 70
camera.CFrame = CFrame.lookAt(origin + view[1], origin + view[2])

client("HeroDresser")
client("HeroAnimator")
if not (has.plain or has.bumpy) then
	client("ArenaArt")
end
local factory = server:FindFirstChild("EnemyFactory", true)
local enemies = module("EnemyData")
local spots = { { "Raider", 1, -21 }, { "Grunt", -6, -15 }, { "Grunt", 7, -17 }, { "Shaman", -3, -27 }, { "Grunt", 15, -28 }, { "Raider", -15, -24 } }
for _, one in ipairs(spots) do
	local at = CFrame.lookAt(origin + v3(one[2], 0, one[3]), origin)
	if factory then
		pcall(require(factory).Create, one[1], enemies[one[1]], at) -- its last step belongs to the real server
	else
		local body, model = Instance.new("Part"), Instance.new("Model")
		body.Anchored, body.Size, body.Color, body.CFrame, body.Parent = true, v3(2.6, 5, 2.4), rgb(84, 104, 84), at + v3(0, 2.5, 0), model
		model.PrimaryPart = body
		model:SetAttribute("Archetype", one[1])
		model.Parent = workspace
	end
end
if has.hud then
	client("Main")
	client("SkillBar")
	client("DungeonHud")
end
client("AimMarks")
client("Attack")
local Aim = module("Aim")
fire("WaveStatus", { Title = "ONDA 3", Wave = 3, Remaining = 6 })
task.wait(has.plain and 5 or 9)
camera.CFrame = CFrame.lookAt(origin + view[1], origin + view[2]) -- the arena has turned it

local function pose(list)
	local x, z = tonumber(list[5] or "0"), tonumber(list[6] or "-20")
	if not TOUCH then
		Aim.touch = false
		Aim.pretend = Aim.project(camera, origin + v3(x, tonumber(list[7] or "0") or 0, z))
	end
	Aim.cancel()
	task.wait(0.4)
	local button = list[3]
	if list[4] == "idle" then
		return
	end
	Aim.cooldown(button, 0)
	Aim.press(button)
	if TOUCH then
		Aim.drag(button, v2(x, z) * 4)
	end
	if list[4] == "back" then
		Aim.drag(button, v2(60, -60))
		task.wait(0.2)
		Aim.drag(button, v2(2, 2))
	end
	task.wait(1.2)
	if list[4] == "cast" then
		Aim.release(button)
		fire("PlayDamageEffect", origin, 40, hero)
		task.wait(0.07)
	end
end
Lighting.PreviewSky, Lighting.PreviewHorizon = rgb(58, 62, 120), rgb(150, 126, 158)
Lighting.PreviewAmbient, Lighting.PreviewSun = rgb(150, 138, 172), rgb(170, 146, 126)
pose(words)
if #pictures > 1 then
	local began = os.clock()
	task.spawn(function()
		for i = 2, #pictures do
			task.wait(began + (i - 2) * 6 + 0.05 - os.clock())
			local list = string.split(pictures[i], " ")
			arm(hero, list[1], list[2])
			task.wait(list[4] == "cast" and began + (i - 1) * 6 - 1.72 - os.clock() or 3.5) -- the skill is baked
			pose(list)
		end
	end)
end
return { shots = { { from = origin + view[1], to = origin + view[2], fov = 70 } } }
