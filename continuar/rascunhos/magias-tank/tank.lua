-- many skills in one run: SKILLS=A,B TIMES=...|... VIEW ZOOM OWN PIECES=a:Skill,b:Skill
local v3, rgb = Vector3.new, Color3.fromRGB
local Skills = module("WeaponSkills")
local Lighting = game:GetService("Lighting")
Lighting.PreviewSky, Lighting.PreviewHorizon = rgb(58, 62, 120), rgb(150, 126, 158)
Lighting.PreviewAmbient, Lighting.PreviewSun = rgb(116, 108, 142), rgb(150, 130, 116)
local function solid(size, at, color)
	local part = Instance.new("Part")
	part.Size, part.CFrame, part.Anchored, part.Color, part.Parent = size, at, true, color, workspace
	return part
end
solid(v3(500, 1, 500), CFrame.new(0, -0.5, 0), rgb(92, 88, 112)).Material = Enum.Material.Slate
for i = -8, 8 do
	solid(v3(0.15, 0.04, 200), CFrame.new(i * 10, 0, 0), rgb(76, 72, 96))
	solid(v3(200, 0.04, 0.15), CFrame.new(0, 0, i * 10), rgb(76, 72, 96))
end
local SkillFx = module("SkillFx")
if PIECES then
	local Art = module("Kit")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(v3(40, 30, 40), v3(0, 8, 0))
	local shots = {}
	local n = 0
	for _, entry in ipairs(string.split(PIECES, ",")) do
		local f = string.split(entry, ":") -- name:skill:size:height:zoom
		local skill = Skills.Get("Tank", f[2])
		SkillFx.prepare("Tank", f[2])
		for i, turn in ipairs({ 0.35, 2.6 }) do
			n += 1
			local x = n * 300
			local cast = Art.castOf(CFrame.new(), v3(0, 0, -10), Art.palette(skill), nil, { quiet = true })
			local size, high, far = tonumber(f[3] or "1"), tonumber(f[4] or "0"), tonumber(f[5] or "1")
			Art.show(cast, { f[1] }, 100, function(pieces)
				return function()
					Art.place(pieces[1], CFrame.new(x, 20, 0) * CFrame.Angles(0, turn, 0), size)
				end
			end)
			local at = v3(x, 20 + high, 0)
			shots[n] = { from = at + v3(0, 5, -18) * far, to = at, fov = 45 }
		end
	end
	task.wait(3)
	return { shots = shots }
end
local MeshKit = module("MeshKit")
local function dummy()
	local body = MeshKit.part("dummy", function(shape)
		local a, b, c = rgb(70, 92, 70), rgb(96, 126, 84), rgb(50, 58, 60)
		shape:loft({ { y = -2.6, w = 2.4, d = 2, color = c }, { y = -1, w = 2.8, d = 2.2, color = c }, { y = 0.6, w = 3.8, d = 2.8, color = a }, { y = 1.2, w = 2, d = 1.8, color = a }, { y = 1.4, w = 2.6, d = 2.4, color = b }, { y = 2.8, w = 2.6, d = 2.4, color = b }, { y = 3.2, w = 1.4, d = 1.2, color = b } })
	end)
	body.Anchored = true
	local model = Instance.new("Model")
	model.Name = "Dummy"
	body.Parent = model
	model.PrimaryPart = body
	model:SetAttribute("Archetype", "Dummy")
	model:SetAttribute("BarHeight", 6)
	model.Parent = workspace
	return model
end
client("HeroDresser")
client("HeroAnimator")
client("SkillCasts")
local list = string.split(SKILLS, ",")
local sets = TIMES and string.split(TIMES, "/")
local viewsOf = string.split(VIEW or "game", ",")
local zooms = string.split(ZOOM or "1", ",")
local hero = character("Tank", CFrame.new(), { Weapon = list[1], WeaponSkill = list[1], Awakened = AWAKE and "Tank" or nil })
local dummies = { dummy(), dummy(), dummy() }
for _, id in ipairs(list) do
	SkillFx.prepare("Tank", id)
end
task.wait(4)
local root = hero:FindFirstChild("HumanoidRootPart")
local shots = {}
local clock = 0.2
local count = 0
local Lent = workspace:FindFirstChild('SkillShapes')
for n, id in ipairs(list) do
	local skill = Skills.Get("Tank", id)
	local range = skill.Range or 0
	local reach = (skill.Radius or skill.Taunt or 10) * 0.6
	local spots
	if skill.Kind == "Dash" then
		spots = { v3(skill.Width * 0.25, 0, -range * 0.3), v3(-skill.Width * 0.25, 0, -range * 0.6), v3(0, 0, -range * 0.9) }
	else
		spots = { v3(reach, 0, -range + 1), v3(-reach * 0.8, 0, -range - reach * 0.5), v3(0.5, 0, -range - reach) }
	end
	local far = v3(0, 0, -range * 0.5)
	local views = {
		game = { v3(2, 8, 13), far + v3(0, 3, 0), 70 },
		side = { far + v3(18 + range * 0.4, 9, 8), far + v3(0, 3.5, 0), 55 },
		front = { far + v3(-10, 8, -20 - range * 0.4), far + v3(0, 3, 0), 55 },
		top = { v3(0, 38, -range + 14), v3(0, 0, -range), 55 },
		best = { v3(8, 9, 19), far + v3(0, 4.5, -3), 62 },
		wide = { v3(16, 24, 44), far + v3(0, 7, 0), 60 },
	}
	local view = views[viewsOf[n] or viewsOf[1]]
	local to = view[2]
	local from = to + (view[1] - to) * tonumber(zooms[n] or zooms[1])
	local first = skill.Contact
	local last = first + ((skill.Ticks or 1) - 1) * (skill.Interval or 0)
	local moments = { first - 0.14, first + 0.04, first + 0.14, (first + 0.14 + last + 0.26) / 2, last + 0.26, last + 0.6 }
	if sets then
		moments = {}
		for i, time in ipairs(string.split(sets[n] or sets[1], ",")) do
			moments[i] = tonumber(time)
		end
	end
	local final = 0
	for _, time in ipairs(moments) do
		count += 1
		shots[count] = { from = from, to = to, fov = view[3], time = clock + time }
		final = math.max(final, time)
	end
	task.delay(clock - 0.18, function()
		hero:SetAttribute("Weapon", id)
		hero:SetAttribute("WeaponSkill", id)
		root.CFrame = CFrame.new(0, 3, 0)
		workspace.CurrentCamera.CFrame = CFrame.lookAt(from, to)
		for i, at in ipairs(spots) do
			dummies[i].PrimaryPart:PivotTo(CFrame.new(at.X, 2.6, at.Z))
		end
	end)
	task.delay(clock, function()
		local target = root.Position + v3(0, 0, -range)
		hero:SetAttribute("Action", "Skill" .. skill.Move)
		hero:SetAttribute("ActionTarget", target)
		hero:SetAttribute("ActionSeq", n)
		if OTHER then game:GetService("Players").LocalPlayer.Character = nil end
		fire("PlayVFX", "Skill", root.CFrame, target, Color3.new(1, 1, 1), hero, {}, id, "Tank")
		task.wait()
		game:GetService("Players").LocalPlayer.Character = hero
	end)
	clock += math.max(final, skill.Duration or 0) + 1.4
end
for i, shot in ipairs(shots) do
	task.delay(shot.time, function()
		local seen, tris = 0, 0
		for _, part in ipairs(workspace:GetDescendants()) do
			if part:IsA("BasePart") and part.Parent.Name ~= "Dummy" and part:FindFirstAncestorOfClass("Folder") and part.Transparency < 0.99 then
				seen += 1
			end
		end
		warn("shot", i, "parts", seen)
	end)
end
return { shots = shots }
