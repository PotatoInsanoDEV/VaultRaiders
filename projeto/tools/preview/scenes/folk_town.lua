-- The townsfolk at their places in the plain city (no art): VIEW=Shop,Forge,Guild,Capsules,Teo,Flora,Rui
-- (comma list), ART=yes bakes the city as well (slow), WAIT = more seconds before the picture.
local v3 = Vector3.new
local Plan = module("CityPlan")
local World = game:GetService("ServerScriptService"):FindFirstChild("World", true)
workspace.Terrain.Clear = function() end
require(World.CityBuilder).Build()
require(World.SpinWheel).Build()

local names = string.split(VIEW or "Shop,Forge,Guild,Capsules", ",")
local keepers = { Shop = Plan.Market.Keepers.Shop, Forge = Plan.Market.Keepers.Forge, Guild = Plan.Market.Keepers.Guild, Capsules = Plan.Plaza.Keepers.Capsules }
local first = keepers[names[1]]
local feet = first and first * CFrame.new(5, 0, 8) or CFrame.new(Plan.Spawn)
character("Warrior", CFrame.new(feet.Position), { Weapon = "KnightBlade" })
workspace.CurrentCamera.CFrame = CFrame.new(0, 12, -8) -- everybody within sight
client("HeroDresser")
if ART then
	module("City").Areas = { "Heaven", "Ground", "Market", "Plaza" }
	client("ArenaArt")
else
	local art = Instance.new("Folder")
	art.Name, art.Parent = "CityArt", workspace
	art:SetAttribute("Done", true)
	Instance.new("Folder", art)
end
client("Townsfolk")
local limit = 60
repeat
	task.wait(0.25)
	limit -= 0.25
	local home = workspace:FindFirstChild("Townsfolk")
until limit <= 0 or home and home:FindFirstChild("Rui")
task.wait(tonumber(WAIT or "2"))

local shots = {}
for _, name in ipairs(names) do
	local keeper = keepers[name]
	local someone = not keeper and workspace.Townsfolk[name]:FindFirstChildWhichIsA("BasePart", true)
	local at = keeper and keeper.Position or someone.Position * v3(1, 0, 1)
	local eye = keeper and keeper * v3(-1.5, 7, 11.5) or at + v3(-6, 7, -13)
	table.insert(shots, { from = eye, to = at + v3(0, 4.2, 0), fov = 56 })
end
local Light, Lighting = Plan.Light, game:GetService("Lighting")
local top = Light.ColorShift_Top
Lighting.PreviewAmbient = Light.OutdoorAmbient:Lerp(Color3.new(), 0.15)
Lighting.PreviewSun = Color3.new(top.R * Light.Brightness * 0.28, top.G * Light.Brightness * 0.28, top.B * Light.Brightness * 0.28)
Lighting.PreviewSky, Lighting.PreviewHorizon = Light.Haze:Lerp(Color3.new(), 0.2), Light.Haze
return { shots = shots }
