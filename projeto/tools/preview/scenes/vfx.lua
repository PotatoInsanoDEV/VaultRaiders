-- One move against dummies: CLASS=Mage MOVE=1|2|3|Ultimate TIMES=0.1,0.2 (skills: skill.lua)
-- AWAKE=yes, SKIN=..., VIEW=game|side|front|top|wide, ZOOM, DAY=yes.
local v3 = Vector3.new
-- (check.mjs calls the command-line names below unknown globals: harmless)
local class, move = CLASS or "Warrior", MOVE or "1"
local ClassData = module("ClassData")
local Lighting = game:GetService("Lighting")
if not DAY then
	Lighting.PreviewSky, Lighting.PreviewHorizon = Color3.fromRGB(58, 62, 120), Color3.fromRGB(150, 126, 158)
	Lighting.PreviewAmbient, Lighting.PreviewSun = Color3.fromRGB(116, 108, 142), Color3.fromRGB(150, 130, 116)
end
local function solid(size, at, color)
	local part = Instance.new("Part")
	part.Size, part.CFrame, part.Anchored, part.Color, part.Parent = size, at, true, color, workspace
	return part
end
solid(v3(500, 1, 500), CFrame.new(0, -0.5, 0), Color3.fromRGB(92, 88, 112)).Material = Enum.Material.Slate
for i = -6, 6 do -- tiles give the floor a scale
	solid(v3(0.15, 0.04, 160), CFrame.new(i * 10, 0, 0), Color3.fromRGB(76, 72, 96))
	solid(v3(160, 0.04, 0.15), CFrame.new(0, 0, i * 10), Color3.fromRGB(76, 72, 96))
end

local MeshKit = module("MeshKit")
local function dummy(at)
	local body = MeshKit.part("dummy", function(shape)
		local a, b, c = Color3.fromRGB(70, 92, 70), Color3.fromRGB(96, 126, 84), Color3.fromRGB(50, 58, 60)
		shape:loft({ { y = -2.6, w = 2.4, d = 2, color = c }, { y = -1, w = 2.8, d = 2.2, color = c }, { y = 0.6, w = 3.8, d = 2.8, color = a }, { y = 1.2, w = 2, d = 1.8, color = a }, { y = 1.4, w = 2.6, d = 2.4, color = b }, { y = 2.8, w = 2.6, d = 2.4, color = b }, { y = 3.2, w = 1.4, d = 1.2, color = b } })
	end)
	body.Anchored = true
	body:PivotTo(CFrame.new(at.X, 2.6, at.Z))
	body.Parent = workspace
	return body
end

client("HeroDresser")
client("HeroAnimator")
client("Vfx")
client("Ultimate")
workspace.CurrentCamera.CFrame = CFrame.lookAt(v3(0, 9, 17), v3(0, 3, 0))
local hero = character(class, CFrame.new(), { Skin = SKIN, Weapon = WEAPON or "KnightBlade", Awakened = AWAKE and class or nil })
local info = ClassData[class]
local distance = (class == "Warrior" or class == "Tank") and 6.5 or 24
local spots = { v3(0, 2.6, -distance) }
if move == "Ultimate" then
	local center = class == "Mage" and -28 or class == "Archer" and -22 or 0
	spots = {}
	for i = 1, 6 do
		local angle = i / 6 * math.pi * 2 + 0.4
		spots[i] = v3(math.sin(angle) * 8.5, 2.6, center + math.cos(angle) * 8.5)
	end
end
local dummies = {}
for i, at in ipairs(spots) do
	dummies[i] = dummy(at)
end
task.wait(move == "Ultimate" and 9 or 6)

local root = hero:FindFirstChild("HumanoidRootPart")
local amounts = string.split(AMOUNT or "26", ",")
local function hurt()
	for i, at in ipairs(spots) do
		fire("PlayDamageEffect", at, tonumber(amounts[(i - 1) % #amounts + 1]), hero)
	end
end
local kind, target, action = "Attack", spots[1], "Attack" .. move
if move == "Ultimate" then
	kind, action, target = "Ult" .. class, "Ultimate", root.Position + v3(0, 0, -(info.Ultimate.Range or 0))
end
hero:SetAttribute("Action", action)
hero:SetAttribute("ActionTarget", target)
hero:SetAttribute("ActionSeq", 1)
fire("PlayVFX", kind, root.CFrame, target, info.Color, hero, dummies)
if move == "Ultimate" then
	for tick = 1, info.Ultimate.Ticks do
		task.delay(info.Ultimate.Delay + (tick - 1) * info.Ultimate.Interval, hurt)
	end
else
	task.delay(info.Contact[tonumber(move)], hurt)
end

local far = (target - root.Position) * 0.5
local views = {
	game = { v3(3, 8, 15), far + v3(0, 3, 0), 70 },
	side = { far + v3(24, 8, 6), far + v3(0, 3, 0), 50 },
	front = { far + v3(-10, 8, -20), far + v3(0, 3, 0), 55 },
	top = { far + v3(0, 34, 12), far, 55 },
	wide = { v3(14, 24, 44), far + v3(0, 8, 0), 60 },
}
local view = views[VIEW or "game"]
local from, to = view[1], view[2]
from = to + (from - to) * tonumber(ZOOM or "1")
local shots = {}
for _, time in ipairs(string.split(TIMES or "0.1,0.16,0.22,0.3,0.4,0.55", ",")) do
	table.insert(shots, { from = from, to = to, fov = view[3], time = tonumber(time) })
end
return { shots = shots }
