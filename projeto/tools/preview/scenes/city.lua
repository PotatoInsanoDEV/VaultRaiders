-- The lobby with the real server builders, its art, light and a hero.
-- VIEW=spawn|avenue|shop|forge|guild|wheel|capsules|stage|portals|citadel|trade|street|south|aerial|out|canal|cliff|top|lane|sample|corner (comma list, or all),
-- CLASS, SKIN, AT=x,z and TURN=degrees (hero of the view "at"), ONLY=<module of Town> builds it with Ground and Heaven alone,
-- ART=no shows the plain look, BAKE=seconds of the simulated clock to wait, LABELS=no, INFO=yes counts parts and triangles.
local v3 = Vector3.new
local Plan = module("CityPlan")
local Lighting = game:GetService("Lighting")

---------------------------------------------------------------- the server side
local World = game:GetService("ServerScriptService"):FindFirstChild("World", true)
workspace.Terrain.Clear = function() end
require(World.CityBuilder).Build()
require(World.SpinWheel).Build()
local Kit = require(World.WorldKit)
for _, def in ipairs(module("DungeonData")) do
	Kit.portal(def.PortalPosition, def.Color, def.Name, def.Subtitle, "Entrar", "PortalPrompt")
end
local function parts(root)
	local count = 0
	for _, object in ipairs(root:GetDescendants()) do
		if object:IsA("BasePart") then
			count += 1
		end
	end
	return count
end
local before = parts(workspace)

---------------------------------------------------------------- the player
-- where the hero stands and looks, as in the game: { x, z, looks at x, z } or a camera of its own
local stations = Plan.Market.Stations
local function before_(item, distance)
	local frame = Plan.frame(item)
	local spot, target = frame * v3(0, 0, distance), item.At
	return { spot.X, spot.Z, target.X, target.Z }
end
local walks = {
	spawn = { 0, 20, 0, 0 },
	avenue = { -5, -38, 0, 0 },
	shop = before_(stations[1], 8),
	forge = before_(stations[2], 8),
	guild = before_(stations[3], 8),
	wheel = before_(Plan.Plaza.Wheel, 10),
	capsules = before_(Plan.Plaza.Capsules, 9),
	stage = { 0, 34, 0, 54 },
	portals = { 0, -50, 0, -80 },
	trade = { 30, 4, 46, -4 },
	street = { -62, -22, -50, -60 },
	south = { 0, 82, 0, 100 },
}
local fixed = {
	citadel = { v3(0, 12, -30), v3(0, 22, -110), 70 },
	aerial = { v3(-70, 95, 130), v3(0, 0, -6), 60 },
	out = { v3(170, 60, 260), v3(0, -8, -20), 60 },
	top = { v3(0, 230, 1), v3(0, 0, 0), 60 },
	lane = { v3(3, 26, -30), v3(0, 0, -44), 60 },
	canal = { v3(-46, 7, 52), v3(-58, 0, 50), 70 },
	cliff = { v3(60, -20, 170), v3(10, -20, 0), 60 },
	sample = { v3(59, 9, 20), v3(79.7, 11, 32), 62 },
	corner = { v3(57, 13, 44), v3(78, 12, 31), 58 },
}
local ORDER = { "spawn", "avenue", "shop", "forge", "guild", "wheel", "capsules", "stage", "portals", "citadel", "trade", "street", "south", "aerial", "out" }
local names = VIEW == "all" and ORDER or string.split(VIEW or "spawn,portals,street,aerial", ",")
if AT then
	local spot, turn = string.split(AT, ","), math.rad(tonumber(TURN or "0"))
	local x, z = tonumber(spot[1]), tonumber(spot[2])
	walks.at = { x, z, x - math.sin(turn), z - math.cos(turn) }
end

client("HeroDresser")
client("HeroAnimator")
local shots, first = {}, nil
for _, name in ipairs(names) do
	local walk = walks[name]
	if walk then
		local feet = CFrame.lookAt(v3(walk[1], 0, walk[2]), v3(walk[3], 0, walk[4]))
		if not first then -- there is one player: he stands in the first of the walking views
			character(CLASS or "Warrior", feet, { Weapon = WEAPON or "KnightBlade", Skin = SKIN })
			first = feet
		end
		-- the camera of the game: 12.5 studs behind the head, 15 degrees down
		local head = feet * v3(0, 4.5, 0)
		local eye = head + feet.LookVector * -12.1 + v3(0, 3.3, 0)
		eye = head:Lerp(eye, module("Sight").reach(head, eye))
		table.insert(shots, { from = eye, to = head, fov = 70 })
	else
		local view = fixed[name] or error("no view " .. name)
		table.insert(shots, { from = view[1], to = view[2], fov = view[3] })
	end
end
if not first then
	character(CLASS or "Warrior", CFrame.new(Plan.Spawn), { Weapon = "KnightBlade" })
end
workspace.CurrentCamera.CFrame = CFrame.lookAt(v3(0, 8, 32), v3(0, 4, 20))

---------------------------------------------------------------- the client side
if ONLY then
	module("City").Areas = { "Heaven", "Ground", ONLY }
end
if ART ~= "no" then
	client("ArenaArt")
	local art
	local limit = tonumber(BAKE or "14")
	repeat
		task.wait(0.1)
		limit -= 0.1
		art = workspace:FindFirstChild("CityArt")
	until limit <= 0
	if art and INFO then
		print(string.format("server parts %d, client parts %d", before, parts(art)))
	end
else
	task.wait(3)
end
if INFO and ART == "no" then
	print("server parts", before)
end
if LABELS == "no" then
	for _, object in ipairs(workspace:GetDescendants()) do
		if object:IsA("BillboardGui") then
			object.Enabled = false
		end
	end
end

-- the renderer only knows four colours of light
local tint = Lighting.CityColor.TintColor
local function seen(color, amount)
	return Color3.new(color.R * tint.R * amount, color.G * tint.G * amount, color.B * tint.B * amount)
end
Lighting.PreviewAmbient = seen(Lighting.OutdoorAmbient, 0.85)
Lighting.PreviewSun = seen(Lighting.ColorShift_Top, Lighting.Brightness * 0.28)
local haze = Lighting:FindFirstChildOfClass("Atmosphere").Color
-- noon is over +Z by the latitude less the tilt of the earth, the afternoon goes to -X
local hour, lean = Lighting.ClockTime / 12 * math.pi, math.rad(Lighting.GeographicLatitude - 23.5)
local high = -math.cos(hour) * math.cos(lean)
Lighting.SunDirection = v3(math.sin(hour) * math.cos(lean), high, math.sin(lean))
Lighting.PreviewSky, Lighting.PreviewHorizon = haze:Lerp(Color3.new(), 0.2), haze
return { shots = shots }
