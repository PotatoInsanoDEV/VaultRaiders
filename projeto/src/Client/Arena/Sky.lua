--!optimize 2
-- Painted skies: a dome in hard, wavy bands of colour, cut-out clouds, stars and
-- moons. All of it is flat paint around the place, far behind the fight.

local Quarry = require(script.Parent:WaitForChild("Quarry"))

local Sky = {}

local v3, v2, rgb = Vector3.new, Vector2.new, Color3.fromRGB
local sin, cos, rad = math.sin, math.cos, math.rad
local TAU = math.pi * 2

Sky.Radius = 480
local DOME = 48 -- radius it is drawn with

-- Glowing paint comes out brighter and more vivid in the engine: mute it beforehand.
function Sky.mute(color)
	local grey = color.R * 0.3 + color.G * 0.59 + color.B * 0.11
	return color:Lerp(Color3.new(grey, grey, grey), 0.32):Lerp(Color3.new(), 0.22)
end
local mute = Sky.mute

-- Point of the dome; degrees around (0 = -Z, positive = right) and above the horizon.
local function spot(around, above, radius)
	local a, e = rad(around), rad(above)
	return v3(sin(a) * cos(e), sin(e), -cos(a) * cos(e)) * (radius or DOME)
end

-- o = { bands = { { degrees, Color3, wave = 0 }, ... } from below to above; the same
--         degrees twice make a hard edge,
--       streaks = { { around, above, length, width, Color3 }, ... }, stars, seed, star = Color3 }
function Sky.dome(name, o)
	Quarry.define(name, function(s)
		local segments, rows = 36, {}
		for r, band in ipairs(o.bands) do
			rows[r] = {}
			for i = 0, segments do
				local a = i / segments * TAU
				local wave = (band[3] or 0) * (0.55 * sin(a * 3 + band[1]) + 0.3 * sin(a * 7 + band[1] * 2) + 0.25 * sin(a * 13))
				rows[r][i] = spot(i / segments * 360, math.clamp(band[1] + wave, -90, 90))
			end
		end
		for r = 1, #rows - 1 do
			local low, high = mute(o.bands[r][2]), mute(o.bands[r + 1][2])
			for i = 1, segments do
				local a, b, c, d = rows[r][i - 1], rows[r][i], rows[r + 1][i], rows[r + 1][i - 1]
				if (a - d).Magnitude + (b - c).Magnitude > 0.02 then
					local ids = { s.paint:point(a), s.paint:point(b), s.paint:point(c), s.paint:point(d) }
					s.paint:quad(ids[1], ids[2], ids[3], ids[4], { low, low, high, high })
				end
			end
		end
		for _, streak in ipairs(o.streaks or {}) do
			local before
			for i = 0, 12 do
				local t = i / 12
				local wide = streak[4] * sin(math.pi * t ^ 0.7) ^ 0.8
				local around, above = streak[1] + streak[3] * (t - 0.5), streak[2] + sin(t * 3) * streak[4] * 0.5
				local row = { s.paint:point(spot(around, above - wide / 2, DOME * 0.985)), s.paint:point(spot(around, above + wide / 2, DOME * 0.985)) }
				if before then
					s.paint:quad(before[1], row[1], row[2], before[2], mute(streak[5]))
				end
				before = row
			end
		end
		local dice = Random.new(o.seed or 1)
		for _ = 1, o.stars or 0 do
			local at = spot(dice:NextNumber(0, 360), 22 + 60 * dice:NextNumber() ^ 1.4, DOME * 0.97)
			local size = dice:NextNumber(0.1, 0.22) * (dice:NextNumber() < 0.2 and 2.6 or 1)
			s.paint:at(CFrame.lookAt(at, Vector3.zero) * CFrame.Angles(0, math.pi, 0), function(shape)
				for turn = 0, 1 do
					local long, thin = v2(sin(turn * math.pi / 2), cos(turn * math.pi / 2)) * size * (turn == 0 and 1.5 or 1), size * 0.17
					local side = v2(long.Y, -long.X).Unit * thin
					local p = {}
					for i, corner in ipairs({ long, -side, -long, side }) do
						p[i] = shape:point(v3(corner.X, corner.Y, 0))
					end
					shape:quad(p[1], p[2], p[3], p[4], o.star or Color3.new(1, 1, 1))
				end
			end)
		end
	end)
end

---------------------------------------------------------------- clouds
-- Heaps of puffs in four hard tones, lit from above. Groups go from back to front.
-- A tone = { colour, size, shift right, shift up }.
local DUSK = {
	{ rgb(244, 158, 140), 1, 0, 0 },
	{ rgb(176, 84, 130), 0.95, 0.03, -0.1 },
	{ rgb(108, 52, 114), 0.87, 0.1, -0.3 },
	{ rgb(62, 33, 86), 0.8, 0.16, -0.62 },
}
local DUSK_FOOT = { rgb(48, 26, 72), rgb(92, 44, 104) }
local function cloud(s, groups, floor, tones, foot)
	local z = 0
	for _, group in ipairs(groups) do
		for _, tone in ipairs(tones) do
			z += 0.03
			for _, puff in ipairs(group) do
				local r = puff[3]
				Quarry.disc(s.paint, puff[1] + r * tone[3], puff[2] + r * tone[4], z, r * tone[2], r * tone[2], mute(tone[1]), r > 1.2 and 18 or 12)
			end
		end
	end
	-- the foot dissolves in long flat strokes
	for i, stroke in ipairs(floor) do
		local tone = i % 3 == 0 and foot[2] or foot[1]
		Quarry.disc(s.paint, stroke[1], stroke[2], z + 0.03 * i, stroke[3], stroke[4], mute(tone), 18)
	end
end

-- Defines <family>Tower, <family>Bank and <family>Wisp in the given colours.
function Sky.cloudFamily(family, tones, foot)
	Quarry.define(family .. "Tower", function(s)
		cloud(s, {
			{ { -1.4, 5.6, 1.5 }, { 0.4, 7, 1.7 }, { 1.8, 5.8, 1.4 } },
			{ { -2.9, 3.6, 1.6 }, { -0.7, 4.4, 1.9 }, { 2.7, 3.9, 1.7 }, { 1.2, 4.2, 1.4 } },
			{ { -4.6, 1.5, 1.4 }, { -2.2, 1.9, 1.8 }, { 0.6, 1.7, 2 }, { 3.2, 1.6, 1.7 }, { 5, 1, 1.1 } },
		}, { { 0, -0.5, 7.6, 1 }, { -3, -1.1, 5, 0.6 }, { 2.4, -0.1, 4.4, 0.35 } }, tones, foot)
	end)
	Quarry.define(family .. "Bank", function(s)
		cloud(s, {
			{ { -4.6, 2.2, 1.3 }, { -2.8, 3, 1.5 }, { 2.4, 2.5, 1.4 }, { 4, 2, 1.1 } },
			{ { -7, 0.9, 1.1 }, { -5.2, 1.1, 1.4 }, { -1, 1.5, 1.8 }, { 1.2, 1.2, 1.5 }, { 5.4, 0.9, 1.3 }, { 7.2, 0.5, 0.9 } },
		}, { { 0, -0.5, 10, 0.85 }, { -4, -1, 6, 0.5 }, { 4, -0.15, 5.4, 0.3 } }, tones, foot)
	end)
	Quarry.define(family .. "Wisp", function(s)
		cloud(s, {
			{ { -2.2, 0.7, 0.8 }, { -0.9, 1.1, 1 }, { 0.8, 0.8, 0.9 }, { 2.2, 0.4, 0.6 } },
		}, { { 0, -0.1, 5.4, 0.42 }, { 2.6, 0.2, 4, 0.2 }, { -2.6, 0.15, 4.4, 0.16 } }, tones, foot)
	end)
end
Sky.cloudFamily("cloud", DUSK, DUSK_FOOT)

-- list = { { kind, around, above, scale, distance = 440 }, ... }
function Sky.clouds(set, center, list, tint, boss, family)
	for _, c in ipairs(list) do
		local at = center + spot(c[2], c[3], c[5] or 440)
		set:add((family or "cloud") .. c[1], Quarry.toward(at, center + v3(0, at.Y - center.Y, 0)), { scale = c[4], tint = tint, boss = boss })
	end
end

-- Distant lightning, 10 high, hanging from the origin.
Quarry.define("skyBolt", function(s)
	local limbs = {
		{ v2(0, 0), v2(-0.7, -1.7), v2(0.35, -2.5), v2(-0.5, -4.6), v2(0.6, -5.5), v2(-0.2, -7.6), v2(0.5, -10) },
		{ v2(-0.5, -4.6), v2(-1.9, -5.6), v2(-1.5, -6.6), v2(-3, -8) },
		{ v2(0.35, -2.5), v2(1.6, -3.3), v2(1.5, -4.2), v2(2.8, -5.4) },
	}
	for depth, layer in ipairs({ { 1, rgb(150, 70, 210) }, { 0.36, rgb(255, 240, 250) } }) do
		for i, limb in ipairs(limbs) do
			local points = {}
			for k, p in ipairs(limb) do
				points[k] = v3(p.X, p.Y, depth * 0.05)
			end
			Quarry.crack(s.paint, points, layer[1] * (i == 1 and 1 or 0.7), layer[2], Vector3.zAxis)
		end
	end
end)

---------------------------------------------------------------- moons
-- A broken moon: a disc with a quarter burst away, in flat bands of light around it.
Quarry.define("moon", function(s)
	local cream, shadow, rose = rgb(250, 222, 196), rgb(226, 154, 146), rgb(178, 84, 126)
	Quarry.disc(s.paint, 0, 0, 0, 13.6, 13.6, rgb(104, 44, 108), 40)
	Quarry.disc(s.paint, 0, 0, 0.1, 11.7, 11.7, rgb(150, 62, 122), 40)
	local function sector(from, to, offset)
		local before
		for i = 0, 24 do
			local a = rad(from + (to - from) * i / 24)
			local rim = offset + v2(sin(a), cos(a)) * 10
			local point = s.paint:point(v3(rim.X, rim.Y, 0.2))
			if before then
				s.paint:tri(s.paint:point(v3(offset.X, offset.Y, 0.2)), point, before, cream)
			end
			before = point
		end
	end
	sector(76, 384, Vector2.zero)
	sector(30, 68, v2(2.2, 1.7))
	for _, p in ipairs({ { -4, 2.6, 2.1 }, { -1.4, -4.6, 2.7 }, { 3.6, -3.2, 1.2 }, { -6.6, -2.2, 1 }, { 1.2, 5.6, 1.3 } }) do
		Quarry.disc(s.paint, p[1], p[2], 0.3, p[3], p[3], shadow, 18)
		Quarry.disc(s.paint, p[1] + p[3] * 0.16, p[2] - p[3] * 0.16, 0.35, p[3] * 0.8, p[3] * 0.8, rose, 18)
	end
	local cracks = {
		{ v2(0.3, 0.2), v2(-2.2, -0.8), v2(-3, -2.6), v2(-6, -3.4), v2(-7.4, -6) },
		{ v2(0.2, 0.1), v2(1.6, -2.6), v2(0.9, -5), v2(2.4, -7.4), v2(1.8, -9.6) },
		{ v2(0, 0.3), v2(-1.8, 2.6), v2(-1.2, 5), v2(-3, 7.6) },
	}
	for _, points in ipairs(cracks) do
		local flat = {}
		for i, p in ipairs(points) do
			flat[i] = v3(p.X, p.Y, 0.45)
		end
		Quarry.crack(s.paint, flat, 0.7, rgb(110, 48, 110), Vector3.zAxis)
	end
	for _, bit in ipairs({ { 7.6, 6.8, 0.8 }, { 9.6, 8.4, 0.55 }, { 11, 6.4, 0.5 }, { 8.4, 10.2, 0.42 }, { 12.4, 9.4, 0.36 }, { 5.6, 9.4, 0.4 } }) do
		Quarry.sheet(s.paint, { v2(bit[1] - bit[3], bit[2]), v2(bit[1], bit[2] - bit[3] * 1.2), v2(bit[1] + bit[3] * 1.3, bit[2] - bit[3] * 0.2), v2(bit[1] + bit[3] * 0.2, bit[2] + bit[3]) }, 0.4, cream)
	end
end)

function Sky.spot(center, around, above, distance)
	return center + spot(around, above, distance)
end

return Sky
