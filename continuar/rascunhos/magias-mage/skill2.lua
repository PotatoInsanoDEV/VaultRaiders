-- One weapon skill against three dummies, through the real SkillCasts, SkillFx and hero.
--   CLASS=Mage WEAPON=FrostFang (the skill id, also the weapon in his hand)
--   TIMES=0.3,0.5,... seconds after the button; left out: six moments around the hits
--   VIEW=game|side|front|top|wide|close  ZOOM=1.2  DAY=yes  AWAKE=yes  STATUS=no
--   PIECE=star draws one piece of SkillArt/Kit alone, in the colours of the skill
-- node tools/preview/run.mjs tools/preview/scenes/skill.lua out.png --size 420x300 --columns 3 CLASS=Mage WEAPON=FrostFang
-- (check.mjs calls the command-line names below unknown globals: harmless)
local v3, rgb = Vector3.new, Color3.fromRGB
local class, id = CLASS or "Warrior", WEAPON or "RustySword"
local skill = module("WeaponSkills").Get(class, id)
local Lighting = game:GetService("Lighting")
if not DAY then
	Lighting.PreviewSky, Lighting.PreviewHorizon = rgb(58, 62, 120), rgb(150, 126, 158)
	Lighting.PreviewAmbient, Lighting.PreviewSun = rgb(116, 108, 142), rgb(150, 130, 116)
end
local function solid(size, at, color)
	local part = Instance.new("Part")
	part.Size, part.CFrame, part.Anchored, part.Color, part.Parent = size, at, true, color, workspace
	return part
end
solid(v3(500, 1, 500), CFrame.new(0, -0.5, 0), rgb(92, 88, 112)).Material = Enum.Material.Slate
for i = -8, 8 do -- tiles of 10 studs give the floor a scale
	solid(v3(0.15, 0.04, 200), CFrame.new(i * 10, 0, 0), rgb(76, 72, 96))
	solid(v3(200, 0.04, 0.15), CFrame.new(0, 0, i * 10), rgb(76, 72, 96))
end

if PIECE then -- three sides of one piece
	local Art = module("SkillFx") and module("Kit")
	local cast = Art.castOf(CFrame.new(), v3(0, 0, -10), Art.palette(skill), nil, { quiet = true })
	workspace.CurrentCamera.CFrame = CFrame.lookAt(v3(40, 30, 40), v3(0, 8, 0))
	local size = tonumber(SCALE or "1")
	for i, turn in ipairs({ 0, 1.2, 2.6 }) do
		Art.show(cast, { PIECE }, 100, function(pieces)
			return function()
				Art.place(pieces[1], CFrame.new((i - 2) * 200, 20, 0) * CFrame.Angles(0, turn, 0), size)
			end
		end)
	end
	task.wait(3)
	local shots = {}
	local far = tonumber(ZOOM or "1")
	for i = 1, 3 do
		local at = v3((i - 2) * 200, 20 + tonumber(HIGH or "0"), 0)
		shots[i] = { from = at + v3(0, 6, -22) * far, to = at, fov = 45 }
	end
	return { shots = shots }
end

local MeshKit = module("MeshKit")
local function dummy(at)
	local body = MeshKit.part("dummy", function(shape)
		local a, b, c = rgb(70, 92, 70), rgb(96, 126, 84), rgb(50, 58, 60)
		shape:loft({ { y = -2.6, w = 2.4, d = 2, color = c }, { y = -1, w = 2.8, d = 2.2, color = c }, { y = 0.6, w = 3.8, d = 2.8, color = a }, { y = 1.2, w = 2, d = 1.8, color = a }, { y = 1.4, w = 2.6, d = 2.4, color = b }, { y = 2.8, w = 2.6, d = 2.4, color = b }, { y = 3.2, w = 1.4, d = 1.2, color = b } })
	end)
	body.Anchored = true
	body:PivotTo(CFrame.new(at.X, 2.6, at.Z))
	local model = Instance.new("Model")
	model.Name = "Dummy"
	body.Parent = model
	model.PrimaryPart = body
	model:SetAttribute("Archetype", "Dummy")
	model:SetAttribute("BarHeight", 6)
	model.Parent = workspace
	return model
end

-- three dummies where the skill lands
local range = skill.Range or 0
local reach = (skill.Radius or skill.Taunt or 10) * 0.6
local spots
if skill.Kind == "Line" or skill.Kind == "Dash" then
	spots = { v3(skill.Width * 0.25, 0, -range * 0.3), v3(-skill.Width * 0.25, 0, -range * 0.6), v3(0, 0, -range * 0.9) }
elseif skill.Kind == "Chain" or skill.Kind == "Volley" then
	local far = math.min(range * 0.45, 13)
	spots = { v3(0, 0, -far), v3(9, 0, -far - 7), v3(-7, 0, -far - 12) }
else
	spots = { v3(reach, 0, -range + 1), v3(-reach * 0.8, 0, -range - reach * 0.5), v3(0.5, 0, -range - reach) }
end
client("HeroDresser")
client("HeroAnimator")
client("SkillCasts")
local far = v3(0, 0, -range * 0.5)
local views = {
	game = { v3(3, 8, 15), far + v3(0, 3, 0), 70 },
	side = { far + v3(18 + range * 0.4, 9, 8), far + v3(0, 3.5, 0), 55 },
	front = { far + v3(-10, 8, -20 - range * 0.4), far + v3(0, 3, 0), 55 },
	hero = { v3(20, 13, 15), v3(-1, 6.5, -range * 0.62), 60 },
	top = { v3(0, 38, -range + 14), v3(0, 0, -range), 55 },
	wide = { v3(16, 24, 44), far + v3(0, 7, 0), 60 },
	close = { v3(0, 0, -range) + v3(7, 7, 21), v3(0, 3, -range), 60 },
}
local view = views[VIEW or "game"]
local to = view[2]
local from = to + (view[1] - to) * tonumber(ZOOM or "1")
workspace.CurrentCamera.CFrame = CFrame.lookAt(from, to)
local hero = character(class, CFrame.new(), { Skin = SKIN, Weapon = id, WeaponSkill = id, Awakened = AWAKE and class or nil })
local dummies = {}
for i, at in ipairs(spots) do
	dummies[i] = dummy(at)
end
task.wait(9) -- the meshes are baked meanwhile

local root = hero:FindFirstChild("HumanoidRootPart")
local target = root.Position + v3(0, 0, -range)
local aimed = {}
if skill.Kind == "Chain" or skill.Kind == "Volley" then
	for i = 1, math.min(skill.Hits, skill.Kind == "Volley" and 6 or 3) do
		aimed[i] = dummies[(i - 1) % 3 + 1]
	end
end
hero:SetAttribute("Action", "Skill" .. skill.Move)
hero:SetAttribute("ActionTarget", target)
hero:SetAttribute("ActionSeq", 1)
fire("PlayVFX", "Skill", root.CFrame, target, Color3.new(1, 1, 1), hero, aimed, id, class)
if STATUS ~= "no" then
	task.delay(skill.Contact, function()
		for _, model in ipairs(dummies) do
			model:SetAttribute("Stunned", skill.Stun and true or nil)
			model:SetAttribute("Burning", skill.Burn and true or nil)
			model:SetAttribute("Slowed", skill.Slow and true or nil)
		end
		task.wait(skill.Stun or 0)
		for _, model in ipairs(dummies) do
			model:SetAttribute("Stunned", nil)
		end
	end)
end

local first = skill.Contact
local last = first + ((skill.Ticks or 1) - 1) * (skill.Interval or 0)
local moments = { first - 0.14, first + 0.04, first + 0.14, (first + 0.14 + last + 0.26) / 2, last + 0.26, last + 0.6 }
if TIMES then
	moments = {}
	for i, time in ipairs(string.split(TIMES, ",")) do
		moments[i] = tonumber(time)
	end
end
local shots = {}
for i, time in ipairs(moments) do
	shots[i] = { from = from, to = to, fov = view[3], time = time }
end
return { shots = shots }
