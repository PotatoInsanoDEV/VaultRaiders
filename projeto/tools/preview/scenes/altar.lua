-- run.mjs: the altar of runes in the city (Arena/Town/Altar).
--   VIEW=spawn,near,front,side,back,forge,aerial,plan (comma list), CLASS, ONLY=yes builds ground, sky and altar alone,
--   ART=no the plain look, BAKE=simulated seconds to wait
-- gui.mjs: the window (SkillAltar.client). --mode "Choose" (default), "Poor" (one weapon), "Locked",
--   "Empty" (nothing chosen), "Swap" (the exchange, use --time 0.2,0.8,1.6)
if DATA then
	local mode = MODE or "Choose"
	character(CLASS, CFrame.new(), {})
	DATA.Level, DATA.Gold = 26, 18450
	DATA.OwnedWeapons = { RustySword = true, SoldierSword = true, KnightBlade = true, FrostFang = true, FlameEdge = true, VoidReaper = true, CelestialEdge = true }
	DATA.OwnedArmor, DATA.OwnedSkins, DATA.WeaponSkills = { ClothArmor = true }, {}, { KnightBlade = "RustySword", RustySword = "KnightBlade" }
	DATA.Equipment = { Weapon = "FlameEdge", Armor = "ClothArmor" }
	if mode == "Poor" then
		DATA.OwnedWeapons, DATA.WeaponSkills, DATA.Equipment = { RustySword = true }, {}, { Weapon = "RustySword" }
	end
	client("Main")
	client("SkillAltar")
	task.wait(1)
	fire("UpdateInventory", DATA)
	local pad = Instance.new("Part")
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name, prompt.Parent, pad.Parent = "SkillAltarPrompt", pad, workspace
	game:GetService("ProximityPromptService").PromptTriggered:fire(prompt)
	task.wait(0.4)
	local window = game:GetService("Players").LocalPlayer.PlayerGui:WaitForChild("SkillAltar")
	local function press(name)
		window:FindFirstChild(name, true).Activated:fire()
	end
	if mode == "Locked" then
		press("CelestialEdge")
	elseif mode ~= "Poor" and mode ~= "Empty" then
		press("VoidReaper")
	end
	task.wait(9)
	if mode == "Swap" then -- hold the button, then answer like the server
		local finger = { UserInputType = Enum.UserInputType.MouseButton1 }
		window:FindFirstChild("Exchange", true).InputBegan:fire(finger)
		task.wait(1)
		DATA.WeaponSkills = { KnightBlade = "RustySword", RustySword = "KnightBlade", FlameEdge = "VoidReaper", VoidReaper = "FlameEdge" }
		DATA.Gold -= 1500
		fire("UpdateInventory", DATA)
	end
	return {}
end

local v3 = Vector3.new
local Plan = module("CityPlan")
local Lighting = game:GetService("Lighting")
local World = game:GetService("ServerScriptService"):FindFirstChild("World", true)
workspace.Terrain.Clear = function() end
require(World.CityBuilder).Build()
require(World.SpinWheel).Build()
local Kit = require(World.WorldKit)
for _, def in ipairs(module("DungeonData")) do
	Kit.portal(def.PortalPosition, def.Color, def.Name, def.Subtitle, "Entrar", "PortalPrompt")
end

local home = Plan.frame(Plan.Altar)
local views = {
	near = { home * v3(0.8, 7.6, 17.5), home * v3(0, 5.2, 0), 55 },
	front = { home * v3(0, 6, 15), home * v3(0, 6, 0), 60 },
	side = { home * v3(13, 7, 9), home * v3(0, 5, 0), 60 },
	back = { home * v3(-6, 8, -17), home * v3(0, 5, 0), 60 },
	floor = { home * v3(0, 13, 8), home * v3(0, 0, 1), 60 },
	forge = { v3(20, 9, -4), v3(37, 4, -28), 65 },
	aerial = { v3(14, 34, 22), v3(42, 0, -26), 55 },
	plan = { v3(42, 80, -24), v3(42, 0, -25), 60 },
	spawn = { v3(0, 7.8, 32.1), v3(0, 4.5, 20), 70 },
}
client("HeroDresser")
client("HeroAnimator")
character(CLASS or "Warrior", CFrame.new(Plan.Spawn), { Weapon = "KnightBlade" })
workspace.CurrentCamera.CFrame = CFrame.lookAt(v3(0, 8, 32), v3(0, 4, 20))
if ONLY then
	module("City").Areas = { "Heaven", "Ground", "Altar" }
end
if ART ~= "no" then
	client("ArenaArt")
	task.wait(tonumber(BAKE or "14"))
	local parts = 0
	local art = workspace:FindFirstChild("CityArt")
	for _, object in ipairs(art and art:GetDescendants() or {}) do
		parts += object:IsA("BasePart") and 1 or 0
	end
	print("client parts", parts)
end

local tint = Lighting.CityColor.TintColor
local function seen(color, amount)
	return Color3.new(color.R * tint.R * amount, color.G * tint.G * amount, color.B * tint.B * amount)
end
Lighting.PreviewAmbient = seen(Lighting.OutdoorAmbient, 0.85)
Lighting.PreviewSun = seen(Lighting.ColorShift_Top, Lighting.Brightness * 0.28)
local haze = Lighting:FindFirstChildOfClass("Atmosphere").Color
local hour, lean = Lighting.ClockTime / 12 * math.pi, math.rad(Lighting.GeographicLatitude - 23.5)
Lighting.SunDirection = v3(math.sin(hour) * math.cos(lean), -math.cos(hour) * math.cos(lean), math.sin(lean))
Lighting.PreviewSky, Lighting.PreviewHorizon = haze:Lerp(Color3.new(), 0.2), haze
local shots = {}
for i, name in ipairs(string.split(VIEW or "near,forge", ",")) do
	local view = views[name] or error("no view " .. name)
	table.insert(shots, { from = view[1], to = view[2], fov = view[3], time = (i - 1) * 0.4 })
end
return { shots = shots }
