-- Plan of the lobby "Cidade de Aurora", a city afloat above a sea of clouds: every
-- position, size, turn and style. Server/World/CityBuilder makes the solid parts and the
-- plain look from it, Client/Arena/Town draws the art over the same measures.
--
-- Floor top y = 0. Degrees go around the centre: 0 = +X, 90 = +Z (south, the stage),
-- 270 = -Z (north, the citadel). The front of everything is the +Z of its frame.
--   At = Vector3 on the floor, Turn = degrees added to "facing the centre",
--   Face = degrees of an absolute heading instead (0 = the front looks to +Z)
--   Coat = colour name in Trowel.Coats, Size = scale of the drawing
-- Every area has its own block with its Solids: what players bump into. They are also
-- the plain look, so their colour is given by Tone (see CityBuilder).

local CityPlan = {
	Id = "City",
	Origin = Vector3.zero,
	Radius = 92, -- the invisible wall
	Spawn = Vector3.new(0, 0, 20), -- looks to -Z
}

local v3, v2, rgb = Vector3.new, Vector2.new, Color3.fromRGB

function CityPlan.polar(degrees, radius, y)
	local a = math.rad(degrees)
	return v3(math.cos(a) * radius, y or 0, math.sin(a) * radius)
end
local polar = CityPlan.polar

-- Frame of an item of the plan: on the floor, +Z to the front.
function CityPlan.frame(item)
	local at = item.At
	if item.Face then
		return CFrame.new(at) * CFrame.Angles(0, math.rad(item.Face), 0)
	end
	local facing = v2(at.X, at.Z).Magnitude > 0.01 and CFrame.lookAt(at, at + v3(at.X, 0, at.Z)) or CFrame.new(at)
	return facing * CFrame.Angles(0, math.rad(item.Turn or 0), 0)
end
local frame = CityPlan.frame

-- Solids. `y` is the bottom; a tube stands upright.
local function box(cframe, width, height, depth, tone, y)
	return { Shape = "Box", CFrame = cframe * CFrame.new(0, (y or 0) + height / 2, 0), Size = v3(width, height, depth), Tone = tone }
end
local function tube(at, diameter, height, tone, y)
	return { Shape = "Tube", CFrame = CFrame.new(at.X, at.Y + (y or 0) + height / 2, at.Z), Size = v3(diameter, height, diameter), Tone = tone }
end

---------------------------------------------------------------- light, clear and golden
-- Names as in Arena/Mood. The shadows are painted, so the sky gives most of the light and
-- the sun little: that also keeps the pale hair and gold trim of the heroes from burning.
-- The latitude brings the sun round to the south-west, onto the fronts one sees on arriving.
CityPlan.Light = {
	ClockTime = 14.6, Latitude = 55, Brightness = 1.4, Exposure = 0,
	Ambient = rgb(150, 140, 160), OutdoorAmbient = rgb(196, 184, 192), ColorShift_Top = rgb(255, 224, 188),
	Diffuse = 0.2, Specular = 0.2,
	Haze = rgb(236, 214, 204), Decay = rgb(150, 150, 206), Density = 0.05, PlainDensity = 0.28,
	Bloom = 0.22, BloomThreshold = 2, Saturation = 0, Contrast = 0.03, Tint = rgb(255, 255, 255),
	Clouds = rgb(255, 232, 224), Cover = 0.5,
}

---------------------------------------------------------------- Ground
do
	local Ground = {
		-- round squares; Glow lights the ring of the station
		Plazas = {
			{ At = v3(0, 0, 0), Radius = 26, Kind = "Heart" },
			{ At = v3(-26, 0, -30), Radius = 10.5, Glow = rgb(255, 178, 74) },
			{ At = v3(26, 0, -30), Radius = 10.5, Glow = rgb(255, 112, 60) },
			{ At = v3(30, 0, 30), Radius = 10.5, Glow = rgb(84, 156, 255) },
			{ At = v3(-46, 0, -2), Radius = 12.5, Glow = rgb(255, 178, 74) },
			{ At = v3(-42, 0, 22), Radius = 9, Glow = rgb(196, 112, 255) },
			{ At = v3(-20, 0, -64), Radius = 13, Glow = rgb(64, 226, 220) },
			{ At = v3(20, 0, -64), Radius = 13, Glow = rgb(166, 104, 255) },
			{ At = v3(0, 0, 54), Radius = 15.5, Glow = rgb(255, 116, 176) },
			{ At = v3(40, 0, 0), Radius = 14, Glow = rgb(255, 178, 74), Kind = "Trade" },
			{ At = v3(45, 0, -26), Radius = 8.5, Glow = rgb(176, 104, 255) },
		},
		-- curves through Vector2 (x, z); Ring = a full circle of that radius, Inlay = pointers
		-- in blue and gold along the middle
		Streets = {
			{ Width = 8, Ring = 66 },
			{ Width = 17, Points = { v2(0, -22), v2(0, -40), v2(0, -60) }, Inlay = 3 },
			{ Width = 11, Points = { v2(0, -58), v2(0, -70), v2(0, -92) }, Inlay = 4 },
			{ Width = 9, Points = { v2(-22, 2), v2(-30, 3), v2(-38, -1) } },
			{ Width = 7, Points = { v2(-15, -18), v2(-17, -24), v2(-24, -27) } },
			{ Width = 7, Points = { v2(15, -18), v2(18, -25), v2(24, -27) } },
			{ Width = 6, Points = { v2(-30, -36), v2(-35, -44), v2(-46, -47) } },
			{ Width = 6, Points = { v2(32, -34), v2(42, -36), v2(50, -43) } },
			{ Width = 5, Points = { v2(22, -13.2), v2(31.6, -18.1), v2(39, -22) } }, -- to the altar of runes
			{ Width = 6.5, Points = { v2(-22, 11), v2(-28, 20), v2(-37, 21) } },
			{ Width = 6, Points = { v2(-47, 27), v2(-52, 34), v2(-52, 41) } },
			{ Width = 6, Points = { v2(-56, -4), v2(-60, -5), v2(-66, -3) } },
			{ Width = 7, Points = { v2(17, 17), v2(20, 24), v2(27, 27) } },
			{ Width = 6, Points = { v2(35, 37), v2(43, 41), v2(47, 48) } },
			{ Width = 8, Points = { v2(22, 3), v2(26, 1), v2(30, 0) } },
			{ Width = 7, Points = { v2(54, 0), v2(60, -2), v2(66, 0) } },
			{ Width = 10, Points = { v2(0, 24), v2(3, 32), v2(0, 42) }, Inlay = 2 },
			{ Width = 6, Points = { v2(-38, 29), v2(-30, 43), v2(-12, 51) } },
			{ Width = 6, Points = { v2(29, 39), v2(24, 48), v2(12, 52) } },
			{ Width = 6, Points = { v2(52.2, 58), v2(57.6, 64) } },
			{ Width = 6, Points = { v2(-52.2, 58), v2(-57.6, 64) } },
			{ Width = 9, Points = { v2(0, 77), v2(0, 88) } },
		},
		-- a curved canal; both ends run into a culvert and leave as a waterfall below the rim
		Canal = { Radius = 74, Width = 6, From = 15, To = 165, Depth = 1.6 },
		Bridges = { 48, 90, 132 }, -- degrees
		BridgeWidth = 7.5,
		-- raised ground behind the houses, out of reach
		Terraces = { { From = 164, To = 222, Near = 95, Height = 6.5 }, { From = -42, To = 17, Near = 95, Height = 6.5 } },
	}
	-- outline of the island
	function Ground.rim(degrees)
		local function bulge(middle, flat, fade)
			local away = math.abs((degrees - middle + 180) % 360 - 180)
			local t = math.clamp((flat + fade - away) / fade, 0, 1)
			return t * t * (3 - 2 * t)
		end
		return 99 + 17 * bulge(193, 24, 14) + 17 * bulge(-12, 24, 14) + 56 * bulge(270, 24, 18)
			+ 1.4 * math.sin(math.rad(degrees * 9)) + 1.1 * math.sin(math.rad(degrees * 23))
	end

	local canal, solids = Ground.Canal, {}
	local near, far = canal.Radius - canal.Width / 2, canal.Radius + canal.Width / 2
	table.insert(solids, tube(Vector3.zero, near * 2, 8, "Lawn", -8))
	table.insert(solids, tube(Vector3.zero, 196, 6, "Water", -6 - canal.Depth))
	-- the far bank, and the ring where there is no canal
	for i = 0, 23 do
		local middle = i * 15 + 7.5
		local wet = middle > canal.From and middle < canal.To
		local inner = wet and far or near - 1
		local wide = 98 * 2 * math.tan(math.rad(7.5))
		table.insert(solids, box(frame({ At = polar(middle, (inner + 98) / 2) }), wide, 8, 98 - inner, "Lawn", -8))
	end
	for _, degrees in ipairs(Ground.Bridges) do
		local at = frame({ At = polar(degrees, canal.Radius) })
		table.insert(solids, box(at, Ground.BridgeWidth, 1, canal.Width + 1.4, "Stone", -1))
		for _, side in ipairs({ -1, 1 }) do
			table.insert(solids, box(at * CFrame.new(side * (Ground.BridgeWidth / 2 + 0.5), 0, 0), 1, 3, canal.Width + 3, "Stone", -1))
		end
	end
	Ground.Solids = solids
	CityPlan.Ground = Ground
end

---------------------------------------------------------------- far islands of the sky
-- Around = degrees from -Z to the right, seen from the centre; At is worked out from it.
CityPlan.Islands = {
	{ Around = -31, Distance = 215, Y = 6, Size = 1.25, Turn = 10 },
	{ Around = 28, Distance = 260, Y = 24, Size = 1.1, Turn = 60 },
	{ Around = 47, Distance = 190, Y = -2, Size = 1, Turn = 200 },
	{ Around = -62, Distance = 240, Y = 34, Size = 0.9, Turn = 120 },
	{ Around = 98, Distance = 230, Y = 20, Size = 1.3, Turn = 0 },
	{ Around = 152, Distance = 210, Y = -8, Size = 1.1, Turn = 90 },
	{ Around = 196, Distance = 250, Y = 22, Size = 1.3, Turn = 40 },
	{ Around = -108, Distance = 220, Y = 12, Size = 1.15, Turn = 300 },
}

---------------------------------------------------------------- Citadel
-- Behind the portals. From the spawn the camera sees up to 20 degrees above the horizon:
-- the point of the keep may reach y = 64, not more.
do
	local Citadel = {
		Gate = { At = v3(0, 0, -91), Face = 0, Width = 24, Height = 25, Coat = "Crimson" },
		Keep = { At = v3(0, 0, -128), Face = 0, Radius = 14, Height = 62, Coat = "Cobalt" },
		Towers = {
			{ At = v3(-46, 0, -86), Face = 24, Radius = 6.5, Height = 32, Coat = "Cobalt", Style = "Stout" },
			{ At = v3(46, 0, -86), Face = -24, Radius = 6.8, Height = 35, Coat = "Cobalt", Style = "Stout" },
			{ At = v3(-26, 0, -110), Face = 10, Radius = 7, Height = 50, Coat = "Crimson", Style = "Slim" },
			{ At = v3(25, 0, -113), Face = -10, Radius = 7.5, Height = 42, Coat = "Teal", Style = "Stout" },
			{ At = v3(-47, 0, -122), Face = 16, Radius = 7, Height = 38, Coat = "Teal", Style = "Stout" },
			{ At = v3(48, 0, -124), Face = -16, Radius = 7, Height = 48, Coat = "Crimson", Style = "Slim" },
		},
		-- between two points; the curtain curves around the terrace of the portals; water
		-- falls out of those with a Spring
		Walls = {
			{ From = v3(-12, 0, -92), To = v3(-30, 0, -93), Height = 15 },
			{ From = v3(-30, 0, -93), To = v3(-42, 0, -87), Height = 13, Spring = true },
			{ From = v3(12, 0, -92), To = v3(30, 0, -93), Height = 15 },
			{ From = v3(30, 0, -93), To = v3(42, 0, -87), Height = 13, Spring = true },
		},
		Banners = { { At = v3(-8, 0, -80), Face = 0, Coat = "Teal" }, { At = v3(8, 0, -80), Face = 0, Coat = "Plum" } },
	}
	local solids = {
		box(frame(Citadel.Gate), Citadel.Gate.Width, 20, 8, "Stone"),
		tube(Citadel.Keep.At, Citadel.Keep.Radius * 2, 40, "Stone"),
	}
	for _, tower in ipairs(Citadel.Towers) do
		table.insert(solids, tube(tower.At, tower.Radius * 2, tower.Height * 0.66, "Stone"))
	end
	for _, wall in ipairs(Citadel.Walls) do
		local middle, length = wall.From:Lerp(wall.To, 0.5), (wall.To - wall.From).Magnitude
		table.insert(solids, box(CFrame.lookAt(middle, wall.To) * CFrame.Angles(0, math.pi / 2, 0), length, wall.Height, 4, "Stone"))
	end
	for _, banner in ipairs(Citadel.Banners) do
		table.insert(solids, tube(banner.At, 1.4, 12, "Gold"))
	end
	Citadel.Solids = solids
	CityPlan.Citadel = Citadel
end

---------------------------------------------------------------- Houses
-- Style = name of the drawing. Footprint is the solid in studs at Size 1 (width, wall
-- height, depth); Tubes are round. The houses of the back row stand on the terraces.
-- Walls = tint of the plaster, Smoke = the chimney is lit.
-- Ropes = pennants from one house to the next: { from, to, height, height, coat }
do
	local Houses = {
		Footprint = { Gable = v3(12, 13, 11), Tall = v3(11, 18, 10), Wide = v3(16, 13, 11), Round = v3(12, 13, 12), Baker = v3(13.5, 8, 11), Crooked = v3(14.5, 14, 10.5), Mill = v3(12, 19, 12) },
		Tubes = { Round = true, Mill = true },
		List = {},
		Ropes = {
			{ 1, 2, 12, 9, "Amber" }, { 2, 3, 9, 11, "Crimson" }, { 4, 5, 10, 11, "Teal" }, { 7, 8, 11, 10, "Plum" }, { 10, 11, 10, 12, "Amber" },
			{ 12, 13, 11, 11, "Cobalt" }, { 13, 14, 11, 10, "Teal" }, { 15, 16, 11, 12, "Crimson" },
		},
	}
	for _, h in ipairs({
		-- degrees, radius, style, coat, size, turn, walls, smoke, y
		{ 315, 82, "Tall", "Crimson", 1, 6, "Cream", true },
		{ 331, 80, "Baker", "Teal", 1.05, -6, "Cream", true },
		{ 347, 82, "Crooked", "Cobalt", 1, 5, "Sky", false },
		{ 5, 81, "Round", "Plum", 1, 0, "Cream", true },
		{ 22, 86, "Gable", "Crimson", 1.06, -5, "Cream", false },
		{ 37, 86, "Tall", "Teal", 0.95, 5, "Honey", false },
		{ 60, 86, "Wide", "Cobalt", 0.94, 3, "Rose", true },
		{ 74, 87, "Round", "Amber", 0.9, -6, "Mint", false },
		{ 106, 87, "Baker", "Crimson", 0.96, 6, "Honey", true },
		{ 120, 86, "Crooked", "Teal", 0.95, 0, "Cream", false },
		{ 143, 86, "Tall", "Cobalt", 0.95, -5, "Cream", true },
		{ 158, 86, "Gable", "Amber", 1.04, 5, "Mint", false },
		{ 175, 81, "Wide", "Crimson", 1, -4, "Cream", true },
		{ 193, 80, "Round", "Cobalt", 1, 0, "Rose", false },
		{ 209, 81, "Gable", "Teal", 1.05, 8, "Honey", true },
		{ 225, 82, "Tall", "Plum", 1, -6, "Sky", false },
		{ 322, 104, "Gable", "Cobalt", 1.25, 0, "Rose", true, 6.5 },
		{ 356, 105, "Gable", "Amber", 1.3, 6, "Mint", false, 6.5 },
		{ 169, 105, "Baker", "Teal", 1.3, 0, "Rose", false, 6.5 },
		{ 185, 105, "Crooked", "Plum", 1.3, -6, "Honey", true, 6.5 },
		{ 216, 104, "Mill", "Crimson", 1.3, 0, "Cream", false, 6.5 },
	}) do
		table.insert(Houses.List, { At = polar(h[1], h[2], h[9] or 0), Style = h[3], Coat = h[4], Size = h[5], Turn = h[6], Walls = h[7], Smoke = h[8] })
	end
	Houses.Solids = {}
	for _, house in ipairs(Houses.List) do
		local foot = Houses.Footprint[house.Style] * house.Size
		table.insert(Houses.Solids, Houses.Tubes[house.Style] and tube(house.At, foot.X, foot.Y, "Wall") or box(frame(house), foot.X, foot.Y, foot.Z, "Wall"))
	end
	CityPlan.Houses = Houses
end

---------------------------------------------------------------- Market: shop, forge, guild, stalls
do
	-- Name = the part that holds the prompt; Sign = height of the lettering, in front of the
	-- board drawn for it; Counter = solid box (width, height, depth) in front, Back = the
	-- building, its middle BackAt studs behind the counter
	local Market = {
		Stations = {
			{ Name = "Shop", At = v3(-26, 0, -30), Title = "Loja", Action = "Abrir Loja", Color = rgb(255, 196, 96), Coat = "Crimson", Sign = 12, Back = v3(12, 10, 4.6), BackAt = -6.1 },
			{ Name = "Forge", At = v3(26, 0, -30), Title = "Forja", Action = "Abrir Forja", Color = rgb(255, 122, 70), Coat = "Amber", Sign = 15, Back = v3(16, 8, 4.6), BackAt = -6.3 },
			{ Name = "GuildBoard", At = v3(30, 0, 30), Title = "Guildas", Action = "Abrir Guildas", Color = rgb(110, 176, 255), Coat = "Cobalt", Sign = 10.8, Back = v3(17.6, 11, 3.9), BackAt = -5.2 },
		},
		Counter = v3(11, 3, 2.4),
		Stalls = {
			{ At = v3(-38, 0, 46), Turn = 0, Coat = "Crimson" },
			{ At = v3(-26, 0, 52), Turn = -8, Coat = "Teal" },
			{ At = v3(34, 0, 49), Turn = 6, Coat = "Amber" },
			{ At = v3(56.5, 0, -10.5), Turn = 0, Coat = "Cobalt" },
			{ At = v3(-46, 0, -34), Turn = 8, Coat = "Amber" },
		},
		Crates = { v3(-32.5, 0, 50.5), v3(28.5, 0, 53.5), v3(-36, 0, -34), v3(35, 0, -35), v3(36, 0, -40.5), v3(-42, 0, -38) },
	}
	-- where the merchants stand, 2.6 studs behind the middle of the counter, looking over it (+Z)
	Market.Keepers = {}
	for i, name in ipairs({ "Shop", "Forge", "Guild" }) do
		Market.Keepers[name] = frame(Market.Stations[i]) * CFrame.new(0, 0, -2.6)
	end
	Market.Solids = {}
	for _, station in ipairs(Market.Stations) do
		table.insert(Market.Solids, box(frame(station) * CFrame.new(0, 0, station.BackAt), station.Back.X, station.Back.Y, station.Back.Z, "Wall"))
	end
	for _, stall in ipairs(Market.Stalls) do -- up to the cloth, so that the camera stops there
		table.insert(Market.Solids, box(frame(stall), 5, 7.2, 2.6, "Wood"))
	end
	CityPlan.Market = Market
end

---------------------------------------------------------------- Plaza: fountain, stage, wheel, capsules, portals, lamps
do
	local Plaza = {
		Fountain = { At = v3(0, 0, 0), Radius = 8, Height = 12.5 },
		Stage = { At = v3(0, 0, 54), Radius = 13, Height = 1, Title = "Palco dos Heróis", Subtitle = "Exiba sua skin e suas armas", Color = rgb(255, 140, 190), Sign = 21.5 },
		-- Radius of the disc that turns, Hub = height of its middle
		Wheel = { At = v3(-46, 0, -2), Radius = 6.8, Hub = 8.8, Title = "Roleta da Sorte", Action = "Girar", Color = rgb(255, 196, 96), Sign = 21 },
		Capsules = { At = v3(-42, 0, 22), Title = "Cápsulas Astrais", Action = "Invocar", Color = rgb(206, 140, 255), Sign = 14.5 },
		Trade = { At = v3(40, 0, 0), Radius = 16 }, -- stays empty
		-- the portals stand where DungeonData says; +Z is their front
		Lamps = {
			{ At = v3(-15.5, 0, -42), Turn = 0 }, { At = v3(15.5, 0, -42), Turn = 0 }, { At = v3(-15.5, 0, -53), Turn = 0 }, { At = v3(15.5, 0, -53), Turn = 0 },
			{ At = polar(30, 28.5) }, { At = polar(127, 27.5) }, { At = polar(205, 27.5) }, { At = polar(322, 28.5) },
			{ At = polar(38, 61) }, { At = polar(68, 61) }, { At = polar(112, 61) }, { At = polar(142, 61) }, { At = polar(200, 61) }, { At = polar(340, 61) },
		},
		LampHeight = 9,
		-- posts of the lantern garlands, joined in this order
		Posts = {
			{ v3(-17.7, 0, 44), v3(-36.9, 0, 40.3), v3(-47, 0, 33) },
			{ v3(18, 0, 47), v3(32.2, 0, 43), v3(44, 0, 33) },
			{ v3(-57, 0, 14), v3(-60, 0, -12), v3(-55, 0, -27) },
		},
		PostHeight = 13,
	}
	-- where those who mind a station stand: feet on the floor, the front is +Z
	Plaza.Keepers = { Capsules = frame(Plaza.Capsules) * CFrame.new(-5.4, 0, 2.6) * CFrame.Angles(0, math.rad(14), 0) }
	local solids = {
		tube(Plaza.Fountain.At, Plaza.Fountain.Radius * 2, 1.6, "Stone"),
		tube(Plaza.Fountain.At, 3.4, 9, "Gold"),
		tube(Plaza.Stage.At, Plaza.Stage.Radius * 2, 0.5, "Plum"),
		tube(Plaza.Stage.At, 20, 1, "Stone"),
	}
	-- the moon gate at the back of the stage and its two pillars
	table.insert(solids, box(frame(Plaza.Stage) * CFrame.new(0, 0, -9), 11, 3.4, 2.2, "Stone"))
	for _, x in ipairs({ -10.4, 10.4 }) do
		table.insert(solids, tube(frame(Plaza.Stage) * v3(x, 0, -8.6), 2.2, 11, "Stone"))
	end
	for _, lamp in ipairs(Plaza.Lamps) do
		table.insert(solids, tube(lamp.At, 0.9, Plaza.LampHeight, "Iron"))
	end
	for _, row in ipairs(Plaza.Posts) do
		for _, post in ipairs(row) do
			table.insert(solids, tube(post, 0.9, Plaza.PostHeight, "Wood"))
		end
	end
	Plaza.Solids = solids
	CityPlan.Plaza = Plaza
end

---------------------------------------------------------------- Altar of runes: skills change weapons here
do
	-- Disc = the carved floor, Weapons = where the two weapons float, seen from the altar;
	-- the monoliths, one for each element, hang in a half circle behind them
	local Altar = {
		At = v3(45, 0, -26), Turn = 12, Radius = 8.5,
		Title = "Altar das Runas", Action = "Transferir habilidade", Color = rgb(196, 132, 255), Sign = 15.6,
		Disc = { Radius = 6.6, Height = 0.4 },
		Weapons = { v3(-3.3, 6, 0.2), v3(3.3, 6, 0.2) },
		Pedestal = { Radius = 1.35, Height = 2.7 },
		Heart = v3(0, 0, 0.2), -- the stone between them, it holds the prompt
		Monoliths = {},
	}
	for i = 0, 9 do
		local a = math.rad(-94 + i * 188 / 9) -- 0 = straight behind
		local middle = 1 - math.abs(i - 4.5) / 4.5
		Altar.Monoliths[i + 1] = { At = v3(math.sin(a) * 7, 4.4 + middle * 3.6 + (i % 2) * 0.8, -math.cos(a) * 7 + 0.4), Turn = -math.deg(a), Size = 0.92 + middle * 0.44 }
	end
	local base = frame(Altar)
	local solids = {
		tube(Altar.At, Altar.Disc.Radius * 2, Altar.Disc.Height, "Plum"),
		tube(base * Altar.Heart, 2.4, 2.2, "Stone"),
	}
	for _, at in ipairs(Altar.Weapons) do
		table.insert(solids, tube(base * v3(at.X, 0, at.Z), Altar.Pedestal.Radius * 2, Altar.Pedestal.Height, "Stone"))
	end
	for _, stone in ipairs(Altar.Monoliths) do -- down to the knees, so that nobody walks under them
		local high = stone.At.Y + 2.4 * stone.Size
		table.insert(solids, box(base * CFrame.new(stone.At.X, 0, stone.At.Z) * CFrame.Angles(0, math.rad(stone.Turn), 0), 1.5 * stone.Size, high - 0.8, 0.9, "Plum", 0.8))
	end
	Altar.Solids = solids
	CityPlan.Altar = Altar
end

---------------------------------------------------------------- Nature
do
	-- Style = Blossom (cherry), Lilac (wisteria, its strands hang to y = 7) or Jade (cloud
	-- pine); the crowns start above y = 8.5 and stay out of the camera near spawn, stations
	-- and portals
	local Nature = {
		Trees = {
			{ At = v3(-21, 0, 37), Style = "Lilac", Size = 1, Turn = 0 },
			{ At = v3(51, 0, 26), Style = "Lilac", Size = 1.1, Turn = 80 },
			{ At = v3(-50.5, 0, -19.5), Style = "Blossom", Size = 1.15, Turn = 150 },
			{ At = v3(53, 0, -16.5), Style = "Lilac", Size = 1.1, Turn = 210 },
			{ At = v3(-51, 0, 11.5), Style = "Jade", Size = 1, Turn = 40 },
			{ At = v3(-43.5, 0, 41.5), Style = "Blossom", Size = 1.05, Turn = 120 },
			{ At = v3(-31, 0, -47.5), Style = "Jade", Size = 1.05, Turn = 200 },
			{ At = v3(38, 0, -46), Style = "Blossom", Size = 1.15, Turn = 300 },
			{ At = polar(81, 86), Style = "Blossom", Size = 0.9, Turn = 20 },
			-- on the terraces, out of reach: no solids
			{ At = polar(203, 105, 6.5), Style = "Blossom", Size = 1.6, Turn = 90 },
			{ At = polar(338, 106, 6.5), Style = "Blossom", Size = 1.6, Turn = 200 },
			{ At = polar(10, 105, 6.5), Style = "Jade", Size = 1.5, Turn = 130 },
		},
		Beds = { -- flowers and shrubs
			{ At = v3(-19, 0, -38), Size = 1 }, { At = v3(20, 0, -37), Size = 1 }, { At = v3(-36, 0, 10), Size = 1.1 }, { At = v3(-30, 0, 28), Size = 0.9 },
			{ At = v3(14, 0, 34), Size = 0.9 }, { At = v3(-13, 0, 40), Size = 0.8 }, { At = v3(41, 0, 21), Size = 1 }, { At = v3(30.5, 0, -43), Size = 1 },
			{ At = v3(-34, 0, -16), Size = 1.1 }, { At = v3(-60, 0, 24), Size = 0.9 }, { At = v3(58, 0, 12), Size = 0.9 },
			{ At = v3(-30, 0, -56), Size = 1 }, { At = v3(33, 0, -55), Size = 1 },
		},
		-- low hedges in front of the houses: radius, from and to in degrees
		Hedges = {
			{ 73, 309, 313 }, { 73, 318, 323 }, { 73, 334, 340 }, { 73, 351, 357 }, { 73, 1, 5 },
			{ 73, 170, 174 }, { 73, 179, 184 }, { 73, 196, 202 }, { 73, 213, 218 }, { 73, 228, 232 },
		},
		Benches = { { At = polar(112, 29) }, { At = polar(66, 29) }, { At = polar(195, 30) }, { At = v3(51, 0, 15.5) } },
		-- on the canal, in degrees
		Boats = { { Degrees = 33, Turn = 4, Coat = "Crimson" }, { Degrees = 68, Turn = 184, Coat = "Cobalt" }, { Degrees = 111, Turn = -5, Coat = "Teal" } },
		-- small islands high above the roofs; Around = degrees from -Z to the right
		Islets = {
			{ Around = -36, Distance = 146, Y = 53, Size = 1.25, Turn = 20, Coat = "Crimson" },
			{ Around = 52, Distance = 144, Y = 54, Size = 1.35, Turn = -30, Coat = "Teal" },
			{ Around = 151, Distance = 142, Y = 45, Size = 1.4, Turn = 10, Coat = "Cobalt" },
			{ Around = 206, Distance = 146, Y = 47, Size = 1.4, Turn = 30, Coat = "Amber" },
		},
	}
	Nature.Solids = {}
	for _, tree in ipairs(Nature.Trees) do
		if tree.At.Y == 0 then
			table.insert(Nature.Solids, tube(tree.At, 2.2 * tree.Size, 9 * tree.Size, "Wood"))
		end
	end
	for _, bench in ipairs(Nature.Benches) do
		table.insert(Nature.Solids, box(frame(bench), 6, 1.7, 1.8, "Stone"))
	end
	CityPlan.Nature = Nature
end

return CityPlan
