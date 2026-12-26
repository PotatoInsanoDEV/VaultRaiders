-- Light of the place the local player is in. Lighting is shared by the whole map, so
-- everything is blended on this client only, from what is there now to the light of the
-- new place: whatever happened before, it always ends right.
-- Only the city's own effects are touched (see CityBuilder); awakenings and spells
-- keep adding theirs on top.
--
--   Mood.enter(mood, sky)       mood = { calm = {...}, boss = {...} }
--   Mood.step(dt, boss)         boss 0..1

local Lighting = game:GetService("Lighting")

local Mood = {}

local BLEND_TIME = 0.8

-- name in a mood = { object, property }
local TARGETS = {
	ClockTime = { "Lighting", "ClockTime" },
	Latitude = { "Lighting", "GeographicLatitude" },
	Brightness = { "Lighting", "Brightness" },
	Exposure = { "Lighting", "ExposureCompensation" },
	Ambient = { "Lighting", "Ambient" },
	OutdoorAmbient = { "Lighting", "OutdoorAmbient" },
	ColorShift_Top = { "Lighting", "ColorShift_Top" },
	Diffuse = { "Lighting", "EnvironmentDiffuseScale" },
	Specular = { "Lighting", "EnvironmentSpecularScale" },
	Haze = { "Atmosphere", "Color" },
	Decay = { "Atmosphere", "Decay" },
	Density = { "Atmosphere", "Density" },
	Bloom = { "Bloom", "Intensity" },
	BloomThreshold = { "Bloom", "Threshold" },
	Saturation = { "Color", "Saturation" },
	Contrast = { "Color", "Contrast" },
	Tint = { "Color", "TintColor" },
	Clouds = { "Clouds", "Color" },
	Cover = { "Clouds", "Cover" },
}

local objects, from = {}, {} -- what is lit, and how it was when the player arrived
local place, painted
local weight, lastWeight, lastBoss = 0, 0, 0

local function mix(a, b, t)
	return type(a) == "number" and a + (b - a) * t or a:Lerp(b, t)
end

-- `sky` tells that the painted sky is up: without it the haze has to hide the horizon.
function Mood.enter(mood, sky)
	if place == mood and painted == sky then
		return
	end
	place, painted = mood, sky
	weight, lastWeight = 0, -1
	objects = {
		Lighting = Lighting,
		Atmosphere = Lighting:FindFirstChildOfClass("Atmosphere"),
		Bloom = Lighting:FindFirstChildOfClass("BloomEffect"),
		Color = Lighting:FindFirstChild("CityColor"),
		Clouds = workspace.Terrain:FindFirstChildOfClass("Clouds"),
	}
	table.clear(from)
	for name, target in pairs(TARGETS) do
		local object = objects[target[1]]
		if object then
			from[name] = object[target[2]]
		end
	end
end

-- The mood and sky of the last enter(): Showcase gives them back.
function Mood.current()
	return place, painted
end

function Mood.step(dt, boss)
	weight = math.min(1, weight + dt / BLEND_TIME)
	if not place or (weight == lastWeight and boss == lastBoss) then
		return
	end
	lastWeight, lastBoss = weight, boss
	local eased = weight * weight * (3 - 2 * weight)
	for name, target in pairs(TARGETS) do
		local calm = place.calm[name]
		if name == "Density" and not painted then
			calm = place.calm.PlainDensity
		end
		if from[name] ~= nil and calm ~= nil then
			local wanted = place.boss[name] ~= nil and mix(calm, place.boss[name], boss) or calm
			objects[target[1]][target[2]] = mix(from[name], wanted, eased)
		end
	end
end

return Mood
