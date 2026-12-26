-- The lobby: "Cidade de Aurora", a city afloat above the clouds. The walkable floor top is
-- y = 0. Positions, sizes and solids come from Modules/CityPlan. Portals are added by
-- DungeonService; the wheel and the capsules by SpinWheel.
--
-- City.Plain.<area> holds the solids and a simple tidy look. Clients that can make meshes
-- turn it invisible (it stays solid) under the art of Client/Arena/Town.
-- Station prompt names ("ShopPrompt", "ForgePrompt", "GuildBoardPrompt", "SkillAltarPrompt")
-- are what the HUD listens to.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.WorldKit)
local Plan = require(ReplicatedStorage.Modules.CityPlan)

local CityBuilder = {}

local rgb, v3 = Color3.fromRGB, Vector3.new

local TONES = {
	Lawn = rgb(140, 184, 112), Water = rgb(78, 168, 198), Stone = rgb(214, 200, 194), Wall = rgb(236, 220, 202),
	Wood = rgb(126, 82, 70), Iron = rgb(70, 66, 100), Gold = rgb(228, 176, 84), Plum = rgb(132, 110, 176),
}
local COATS = { Cobalt = rgb(66, 108, 206), Crimson = rgb(206, 62, 78), Teal = rgb(42, 160, 164), Plum = rgb(132, 86, 190), Amber = rgb(232, 142, 62) }
local LEAVES = { Jade = rgb(104, 172, 112), Blossom = rgb(240, 156, 188), Lilac = rgb(176, 140, 226), Gold = rgb(236, 172, 86) }

local city

local function invisible(part)
	part.Transparency = 1
	part.CastShadow = false
	return part
end

---------------------------------------------------------------------------
-- Light
---------------------------------------------------------------------------

local function setupLighting()
	for _, child in ipairs(Lighting:GetChildren()) do
		if child:IsA("PostEffect") or child:IsA("Atmosphere") or child:IsA("Sky") then
			child:Destroy()
		end
	end
	local light = Plan.Light
	Lighting.GeographicLatitude = light.Latitude
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.3
	Lighting.ClockTime = light.ClockTime
	Lighting.Brightness = light.Brightness
	Lighting.ExposureCompensation = light.Exposure
	Lighting.Ambient = light.Ambient
	Lighting.OutdoorAmbient = light.OutdoorAmbient
	Lighting.ColorShift_Top = light.ColorShift_Top
	Lighting.EnvironmentDiffuseScale = light.Diffuse
	Lighting.EnvironmentSpecularScale = light.Specular

	local function effect(className, props, parent)
		local instance = Instance.new(className)
		for key, value in pairs(props) do
			instance[key] = value
		end
		instance.Parent = parent or Lighting
	end
	effect("Atmosphere", { Density = light.PlainDensity, Offset = 0.25, Color = light.Haze, Decay = light.Decay, Glare = 0.2, Haze = 1.2 })
	effect("BloomEffect", { Intensity = light.Bloom, Size = 20, Threshold = light.BloomThreshold })
	effect("ColorCorrectionEffect", { Name = "CityColor", Saturation = light.Saturation, Contrast = light.Contrast, TintColor = light.Tint })
	effect("SunRaysEffect", { Intensity = 0.06, Spread = 0.7 })

	local old = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if old then
		old:Destroy()
	end
	effect("Clouds", { Cover = light.Cover, Density = 0.55, Color = light.Clouds }, workspace.Terrain)
end

---------------------------------------------------------------------------
-- Solids and the plain look
---------------------------------------------------------------------------

local function area(name)
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = city.Plain
	for _, solid in ipairs(Plan[name].Solids) do
		local color = TONES[solid.Tone]
		if solid.Shape == "Tube" then
			Kit.solid(Kit.column(folder, solid.CFrame, solid.Size.Y, solid.Size.X, color))
		else
			Kit.solid(Kit.box(folder, solid.CFrame, solid.Size, color))
		end
	end
	return folder
end

-- two wedges leaning on each other; the ridge runs from front to back
local function roof(folder, cframe, width, height, depth, color)
	for _, side in ipairs({ -1, 1 }) do
		Kit.part(folder, {
			CFrame = cframe * CFrame.new(side * width / 4, height / 2, 0) * CFrame.Angles(0, -side * math.pi / 2, 0),
			Size = v3(depth, height, width / 2),
			Color = color,
		}, "WedgePart")
	end
end

local function buildGround()
	local folder = area("Ground")
	for _, square in ipairs(Plan.Ground.Plazas) do
		Kit.column(folder, CFrame.new(square.At), 0.12, square.Radius * 2, TONES.Stone)
	end
	Kit.box(folder, CFrame.new(0, 0, -45), v3(17, 0.1, 50), TONES.Stone)
	Kit.column(folder, CFrame.new(0, -30, 0), 48, 120, rgb(150, 134, 174))

	local count = 20
	for i = 0, count - 1 do
		local cframe = Plan.frame({ At = Plan.polar(i / count * 360, Plan.Radius) })
		local wall = invisible(Kit.solid(Kit.box(city, cframe * CFrame.new(0, 20, 0), v3(29.4, 40, 1), TONES.Stone)))
		wall.Name = "Boundary"
		wall.CanQuery = false
	end
end

local function buildCitadel()
	local folder, citadel = area("Citadel"), Plan.Citadel
	roof(folder, Plan.frame(citadel.Gate) * CFrame.new(0, 20, 0), 26, 7, 10, COATS.Cobalt)
	local towers = table.clone(citadel.Towers)
	table.insert(towers, citadel.Keep)
	for _, tower in ipairs(towers) do
		local top = tower == citadel.Keep and 40 or tower.Height * 0.66
		roof(folder, Plan.frame(tower) * CFrame.new(0, top, 0), tower.Radius * 2.2, tower.Height - top, tower.Radius * 2.2, COATS[tower.Coat])
	end
end

local function buildHouses()
	local folder = area("Houses")
	for _, house in ipairs(Plan.Houses.List) do
		local foot = Plan.Houses.Footprint[house.Style] * house.Size
		roof(folder, Plan.frame(house) * CFrame.new(0, foot.Y, 0), foot.X + 2, foot.Y * 0.55, foot.Z + 2, COATS[house.Coat])
		if house.At.Y > 0 then -- the terrace under it
			Kit.box(folder, Plan.frame(house) * CFrame.new(0, -house.At.Y / 2 - 2, 0), v3(foot.X + 8, house.At.Y + 4, foot.Z + 8), TONES.Stone)
		end
	end
end

local function station(part, name, title, action)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.ObjectText = title
	prompt.ActionText = action
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
end

-- counter with prompt and lettering
local function buildMarket()
	local folder, market = area("Market"), Plan.Market
	for _, item in ipairs(market.Stations) do
		local size = market.Counter
		local base = Plan.frame(item)
		local counter = Kit.solid(Kit.box(folder, base * CFrame.new(0, size.Y / 2, 0), size, TONES.Wood))
		counter.Name = item.Name
		Kit.solid(Kit.box(folder, base * CFrame.new(0, 4, -3.4), v3(9, 8, 1), TONES.Wall))
		roof(folder, base * CFrame.new(0, 8, -2), 11, 3.4, 6, COATS[item.Coat])
		station(counter, item.Name .. "Prompt", item.Title, item.Action)
		Kit.sign(counter, item.Title, nil, item.Color, item.Sign - size.Y / 2)
	end
	for _, stall in ipairs(market.Stalls) do
		roof(folder, Plan.frame(stall) * CFrame.new(0, 7.2, 0), 7, 2, 4.6, COATS[stall.Coat])
	end
end

local function buildPlaza()
	local folder, plaza = area("Plaza"), Plan.Plaza
	local gem = Kit.ball(folder, plaza.Fountain.At + v3(0, 11, 0), 3, rgb(64, 232, 236), Enum.Material.Neon)
	Kit.light(gem, gem.Color, 30, 1)
	for _, lamp in ipairs(plaza.Lamps) do
		Kit.ball(folder, lamp.At + v3(0, plaza.LampHeight, 0), 1.6, rgb(255, 206, 130), Enum.Material.Neon)
	end
	local stage = plaza.Stage
	local anchor = invisible(Kit.box(city, Plan.frame(stage) * CFrame.new(0, 1, -11), v3(1, 1, 1), TONES.Stone))
	Kit.sign(anchor, stage.Title, stage.Subtitle, stage.Color, stage.Sign - 1)
end

-- two crystals over the pedestals; the stone between them holds the prompt
local function buildAltar()
	local folder, altar = area("Altar"), Plan.Altar
	local base = Plan.frame(altar)
	for i, at in ipairs(altar.Weapons) do
		local crystal = Kit.box(folder, base * CFrame.new(at) * CFrame.Angles(0, math.rad(45), 0), v3(1, 4, 1), i == 1 and rgb(176, 104, 255) or rgb(80, 226, 255), Enum.Material.Neon)
		Kit.light(crystal, crystal.Color, 14, 0.8)
	end
	local heart = invisible(Kit.box(folder, base * CFrame.new(altar.Heart + v3(0, 3, 0)), v3(1, 1, 1), TONES.Stone))
	heart.Name = "SkillAltar"
	station(heart, "SkillAltarPrompt", altar.Title, altar.Action)
	Kit.sign(heart, altar.Title, nil, altar.Color, altar.Sign - 3)
end

local function buildNature()
	local folder = area("Nature")
	for _, tree in ipairs(Plan.Nature.Trees) do
		Kit.ball(folder, tree.At + v3(0, 11 * tree.Size, 0), 9 * tree.Size, LEAVES[tree.Style])
	end
end

local function buildSpawn()
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "PlayerSpawn"
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.Transparency = 1
	spawn.Size = v3(10, 1, 8)
	spawn.CFrame = CFrame.new(Plan.Spawn) -- faces -Z: portals ahead
	spawn.Duration = 0
	spawn.Parent = city
end

function CityBuilder.Build()
	if city then
		return
	end
	-- the Baseplate template's floor and spawn would overlap the city
	for _, name in ipairs({ "Baseplate", "SpawnLocation" }) do
		local leftover = workspace:FindFirstChild(name)
		if leftover then
			leftover:Destroy()
		end
	end
	workspace.Terrain:Clear()

	city = Instance.new("Folder")
	city.Name = Plan.Id
	local plain = Instance.new("Folder")
	plain.Name = "Plain"
	plain.Parent = city

	setupLighting()
	buildGround()
	buildSpawn()
	buildPlaza()
	buildMarket()
	buildAltar()
	buildCitadel()
	buildHouses()
	buildNature()
	city.Parent = workspace
end

return CityBuilder
