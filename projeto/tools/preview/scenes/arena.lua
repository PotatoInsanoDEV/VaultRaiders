-- A battle place with its art, light, a hero, dummies and an effect.
-- PLACE=Vault|Catacombs, VIEW=game|low|side|gate|back|high|hero|out|top|door|floor|room (comma list), CLASS, MOVE=none|1|Ability|Ultimate,
-- BOSS=yes, AT=x,z (where the hero stands), TURN=degrees, WAIT=seconds after the move, ART=no.
local v3 = Vector3.new
local place = PLACE or "Vault"
local def
for _, entry in ipairs(module("DungeonData")) do
	if entry.Id == place then
		def = entry
	end
end
local Lighting = game:GetService("Lighting")
local city = {
	ClockTime = 16.7, Brightness = 2.4, ExposureCompensation = 0, EnvironmentDiffuseScale = 0.6, EnvironmentSpecularScale = 0.5,
	Ambient = Color3.fromRGB(118, 104, 142), OutdoorAmbient = Color3.fromRGB(150, 138, 172), ColorShift_Top = Color3.fromRGB(255, 216, 180),
}
for key, value in pairs(city) do
	Lighting[key] = value
end
local function effect(class, name, props, parent)
	local object = Instance.new(class)
	object.Name = name
	for key, value in pairs(props) do
		object[key] = value
	end
	object.Parent = parent or Lighting
	return object
end
effect("Atmosphere", "Atmosphere", { Density = 0.26, Color = Color3.fromRGB(204, 208, 240), Decay = Color3.fromRGB(170, 120, 170) })
effect("BloomEffect", "Bloom", { Intensity = 0.4, Size = 22, Threshold = 1.5 })
local grade = effect("ColorCorrectionEffect", "CityColor", { Saturation = 0.16, Contrast = 0.08 })
if not workspace:FindFirstChild("Terrain") then
	effect("Folder", "Terrain", {}, workspace)
end

-- the real server builder when the runner offers it, else only a floor
local builder = game:GetService("ServerScriptService"):FindFirstChild(def.Builder, true)
if builder then
	local layout = require(builder).Build(def)
	require(builder.Parent.WorldKit).portal(layout.ExitPosition, Color3.fromRGB(255, 196, 90), "Voltar à Cidade", "", "Sair", "ExitPrompt")
end

local spot = string.split(AT or (place == "Vault" and "0,26" or "0,-78"), ",")
local feet = CFrame.new(def.Origin + v3(tonumber(spot[1]), 0, tonumber(spot[2]))) * CFrame.Angles(0, math.rad(tonumber(TURN or "0")), 0)
workspace.CurrentCamera.CFrame = feet * CFrame.new(0, 9, 17)

local MeshKit = module("MeshKit")
local function dummy(at)
	local body = MeshKit.part("dummy", function(shape)
		local a, b, c = Color3.fromRGB(70, 92, 70), Color3.fromRGB(96, 126, 84), Color3.fromRGB(50, 58, 60)
		shape:loft({ { y = -2.6, w = 2.4, d = 2, color = c }, { y = -1, w = 2.8, d = 2.2, color = c }, { y = 0.6, w = 3.8, d = 2.8, color = a }, { y = 1.2, w = 2, d = 1.8, color = a }, { y = 1.4, w = 2.6, d = 2.4, color = b }, { y = 2.8, w = 2.6, d = 2.4, color = b }, { y = 3.2, w = 1.4, d = 1.2, color = b } })
	end)
	body.Anchored = true
	body:PivotTo(CFrame.new(at.X, 2.6, at.Z))
	body.Parent = workspace
end

local class, move = CLASS or "Warrior", MOVE or "none"
client("HeroDresser")
client("HeroAnimator")
client("Vfx")
client("Ultimate")
local hero = character(class, feet, { Weapon = WEAPON or "KnightBlade", Skin = SKIN })
if ART ~= "no" then
	client("ArenaArt")
end
for i = 1, 5 do
	dummy((feet * CFrame.Angles(0, i / 5 * 6.28 + 0.5, 0) * CFrame.new(0, 0, -11 - i % 2 * 4)).Position)
end
fire("WaveStatus", { Title = "ONDA", Wave = 1, Remaining = 5, Boss = BOSS == "yes" })
task.wait(tonumber(BAKE or "9"))

-- the renderer only knows four colours of light
local tint = grade.TintColor
local function seen(color, amount)
	return Color3.new(color.R * tint.R * amount, color.G * tint.G * amount, color.B * tint.B * amount)
end
Lighting.PreviewAmbient = seen(Lighting.OutdoorAmbient, 0.85)
Lighting.PreviewSun = seen(Lighting.ColorShift_Top, Lighting.Brightness * 0.28)
local haze = Lighting:FindFirstChild("Atmosphere").Color
Lighting.PreviewSky, Lighting.PreviewHorizon = haze:Lerp(Color3.new(), 0.6), haze

local info = module("ClassData")[class]
if move ~= "none" then
	local root = hero:FindFirstChild("HumanoidRootPart")
	local kind, action, reach = "Attack", "Attack" .. move, 6.5
	if move == "Ability" then
		kind, action, reach = class, "Ability", info.Ability and info.Ability.Range or 0
	elseif move == "Ultimate" then
		kind, action, reach = "Ult" .. class, "Ultimate", info.Ultimate.Range or 0
	end
	local target = root.CFrame * v3(0, 0, -reach)
	hero:SetAttribute("Action", action)
	hero:SetAttribute("ActionTarget", target)
	hero:SetAttribute("ActionSeq", 1)
	fire("PlayVFX", kind, root.CFrame, target, info.Color, hero)
end

local views = {
	game = { v3(3, 8, 15), v3(0, 3.4, 0), 70 },
	low = { v3(-4, 3.4, 13), v3(0, 7, -8), 70 },
	side = { v3(14, 7, 8), v3(-6, 5, -8), 70 },
	gate = { v3(-15, 8, 4), v3(4, 5, 0), 70 },
	back = { v3(4, 8, -15), v3(0, 4, 0), 70 },
	high = { v3(6, 30, 40), v3(0, 6, -20), 70 },
	hero = { v3(-4, 4.6, -9), v3(0, 3.6, 0), 50 },
}
local fixed = { -- seen from the place, not from the hero
	room = { v3(0, 60, -50), v3(0, 0, -86), 60 },
	out = { v3(130, 90, 200), v3(0, 0, -20), 60 },
	top = { v3(0, 150, 1), v3(0, 0, 0), 60 },
	door = { v3(6, 9, -22), v3(0, 14, -67), 60 },
	floor = { v3(0, 40, 60), v3(0, 0, 0), 60 },
}
local shots = {}
for _, name in ipairs(string.split(VIEW or "game,low,side,gate", ",")) do
	local view = views[name]
	if view then
		table.insert(shots, { from = feet * view[1], to = feet * view[2], fov = view[3], time = tonumber(WAIT or "0.3") })
	else
		view = fixed[name]
		table.insert(shots, { from = def.Origin + view[1], to = def.Origin + view[2], fov = view[3], time = tonumber(WAIT or "0.3") })
	end
end
return { shots = shots }
