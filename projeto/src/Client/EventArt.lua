--!optimize 2
-- Paintings of the events (Shared/LootData): an emblem and a torn sky for each.
--   EventArt.emblem(id)   name for HudKit.picture; square; also "Vault" and "Catacombs"
--   EventArt.sky(parent, id, props) -> ImageLabel   the wide plate behind their banners
--   EventArt.warm(id)     paints both ahead
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local LootData = require(Modules:WaitForChild("LootData"))
local PaintKit = require(Modules:WaitForChild("PaintKit"))
local Kit = require(script.Parent:WaitForChild("HudKit"))

local EventArt = {}

local rgb, v2 = Color3.fromRGB, Vector2.new
local noise, clamp, abs, sqrt, sin = math.noise, math.clamp, math.abs, math.sqrt, math.sin
local INK, HOT = rgb(13, 8, 14), rgb(255, 252, 238)
local TAU = math.pi * 2

---------------------------------------------------------------- emblems, in a 100 x 100 space
local star = Kit.Ink.star

-- Part of a ring from one angle to another (degrees, 0 = right, down is positive).
local function arc(x, y, radius, from, to, steps)
	local list = {}
	for i = 0, steps do
		local angle = math.rad(from + (to - from) * i / steps)
		list[i + 1] = v2(x + math.cos(angle) * radius, y + math.sin(angle) * radius)
	end
	return list
end

local EMBLEMS = {
	-- a bleeding crescent torn by three claws
	Blood = function(pen)
		pen.shape(star(50, 47, 48, 33, 11, 8), pen.deep, pen.ink)
		local moon = arc(47, 47, 38, 62, 322, 26)
		for _, p in ipairs(arc(59, 41, 29, 330, 72, 20)) do
			table.insert(moon, p)
		end
		pen.shape(moon, pen.glow, pen.deep)
		pen.line(arc(47, 47, 32, 130, 268, 14), 4.5, pen.gold)
		for _, drop in ipairs({ { 24, 74, 17 }, { 37, 82, 15 }, { 50, 81, 10 } }) do
			local x, y, long = drop[1], drop[2], drop[3]
			pen.shape({ v2(x - 4, y - 7), v2(x + 4, y - 7), v2(x + 2.6, y + long * 0.5), v2(x, y + long * 1.25), v2(x - 2.6, y + long * 0.5) }, pen.glow, pen.deep)
		end
		for i = 0, 2 do
			local x, y = 57 + i * 11, 20 + i * 5
			pen.shape({ v2(x + 9, y), v2(x + 4, y + 20), v2(x - 9, y + 41), v2(x - 2, y + 18) }, pen.hot, pen.gold)
		end
	end,
	-- a burning crown
	Gold = function(pen)
		pen.shape(star(50, 50, 49, 32, 14, 6), pen.glow, pen.deep)
		pen.shape(star(50, 50, 37, 27, 14, 19), pen.gold, pen.glow)
		pen.shape({ v2(17, 32), v2(33, 47), v2(50, 19), v2(67, 47), v2(83, 32), v2(76, 74), v2(24, 74) }, pen.hot, pen.glow)
		pen.shape({ v2(24, 66), v2(76, 66), v2(74, 79), v2(26, 79) }, pen.glow, pen.deep)
		for _, ball in ipairs({ { 17, 30, 5.5 }, { 50, 17, 7 }, { 83, 30, 5.5 } }) do
			pen.disc(ball[1], ball[2], ball[3], pen.gold)
			pen.disc(ball[1] - 1.5, ball[2] - 1.5, ball[3] * 0.3, pen.hot)
		end
		pen.shape({ v2(50, 42), v2(58, 53), v2(50, 65), v2(42, 53) }, rgb(255, 60, 60), rgb(140, 10, 40))
		pen.disc(33, 72.5, 2.6, pen.hot)
		pen.disc(67, 72.5, 2.6, pen.hot)
	end,
	-- a star with its ring and its train
	Astral = function(pen)
		pen.shape({ v2(98, 4), v2(66, 60), v2(52, 50), v2(42, 34) }, pen.deep, pen.ink)
		pen.shape({ v2(94, 8), v2(63, 54), v2(48, 38) }, pen.glow, pen.deep)
		pen.ring(44, 55, 43, 15, -24, 12, pen.deep)
		pen.ring(44, 55, 43, 15, -24, 7, pen.gold)
		pen.shape(star(44, 55, 41, 13, 4), pen.glow, pen.deep)
		pen.shape(star(44, 55, 27, 12, 4, 45), pen.gold, pen.glow)
		pen.shape(star(44, 55, 24, 8, 4), pen.hot)
		pen.ring(44, 55, 43, 15, -24, 7, pen.gold, true)
		pen.ring(44, 55, 43, 15, -24, 2.5, pen.hot, true)
		pen.shape(star(83, 77, 13, 4, 4), pen.hot, pen.gold)
		pen.shape(star(17, 17, 11, 3.5, 4), pen.hot, pen.gold)
	end,
}
for id, draw in pairs(EMBLEMS) do
	local event = LootData.Events[id]
	Kit.define("event/" .. id, { glow = event.Color, glowLight = event.Light, deep = event.Deep }, draw)
end

-- the two dungeons, for the panel of the weapons
Kit.define("event/Vault", { glow = rgb(32, 176, 196), glowLight = rgb(176, 255, 244), deep = rgb(6, 58, 84) }, function(pen)
	pen.shape(star(50, 52, 47, 34, 9), pen.deep, pen.ink)
	pen.shape({ v2(17, 82), v2(9, 47), v2(22, 32), v2(37, 54), v2(39, 86) }, pen.glow, pen.deep)
	pen.shape({ v2(83, 82), v2(91, 41), v2(78, 28), v2(63, 52), v2(61, 86) }, pen.glow, pen.deep)
	pen.shape({ v2(33, 90), v2(28, 32), v2(50, 5), v2(72, 32), v2(67, 90) }, pen.gold, pen.glow)
	pen.shape({ v2(50, 13), v2(60, 36), v2(50, 80), v2(40, 36) }, pen.hot, pen.gold)
end)
Kit.define("event/Catacombs", { glow = rgb(146, 92, 240), glowLight = rgb(222, 196, 255), deep = rgb(42, 20, 96) }, function(pen)
	local gate = arc(50, 42, 38, 180, 360, 18)
	table.insert(gate, v2(88, 94))
	table.insert(gate, v2(12, 94))
	pen.shape(gate, pen.steel, pen.night)
	local door = arc(50, 45, 26, 180, 360, 16)
	table.insert(door, v2(76, 94))
	table.insert(door, v2(24, 94))
	pen.shape(door, pen.glow, pen.deep)
	pen.shape(star(50, 52, 30, 10, 4), pen.gold, pen.glow)
	pen.shape(star(50, 52, 17, 6, 4), pen.hot)
	for i = 0, 2 do
		pen.shape({ v2(28 - i * 5, 80 + i * 7), v2(72 + i * 5, 80 + i * 7), v2(74 + i * 6, 86 + i * 7), v2(26 - i * 6, 86 + i * 7) }, pen.pale, pen.steel)
	end
end)

function EventArt.emblem(id)
	return "event/" .. id
end

---------------------------------------------------------------- torn skies
local WIDTH, HEIGHT = 560, 168
EventArt.SkyRatio = WIDTH / HEIGHT

-- What is seen in the tear, from 0 (dark) to 1 (light), for a point of the plate.
local EYE = v2(96, 82) -- behind the emblem
local SKIES = {
	Blood = function(x, y, far)
		local moon = 74 - far
		if moon > 0 then
			local spot = noise(x * 0.035, y * 0.035, 2.5)
			return moon < 5 and 1 or spot > 0.18 and 0.5 or 0.72
		end
		local cloud = noise(x * 0.008, y * 0.045, 6.5) + noise(x * 0.02, y * 0.1, 1.5) * 0.4
		return cloud > 0.24 and 0.44 or cloud > 0.02 and 0.24 or far < 104 and 0.34 or 0.1
	end,
	Gold = function(x, y, far)
		local beam = (math.atan2(y - EYE.Y, x - EYE.X) / TAU + 0.5) * 34
		local wide = 0.2 + (beam // 1 * 7 % 5) * 0.09
		local lit = abs(beam % 1 * 2 - 1) < wide
		return far < 52 and 1 or lit and (far < 210 and 0.72 or 0.5) or far < 74 and 0.6 or 0.2
	end,
	Astral = function(x, y, far)
		local river = abs(y - 128 + x * 0.17 + sin(x * 0.018) * 15) + noise(x * 0.03, y * 0.05, 4.5) * 26
		local cell = v2(x // 14, y // 14)
		local seed = sin(cell.X * 127.1 + cell.Y * 311.7) * 43758.5 % 1
		if seed > 0.84 then
			local dx, dy = abs(x - (cell.X + 0.5) * 14), abs(y - (cell.Y + 0.5) * 14)
			local reach = 1.4 + (seed - 0.84) * 26
			if sqrt(dx) + sqrt(dy) < sqrt(reach) then
				return 1
			end
		end
		return river < 9 and 0.8 or river < 22 and 0.52 or river < 40 and 0.3 or far < 80 and 0.36 or 0.1
	end,
}

local function paintSky(canvas, id)
	local event, sky = LootData.Events[id], SKIES[id]
	local deep, main, light = event.Deep, event.Color, event.Light
	local seed = id == "Blood" and 3 or id == "Gold" and 17 or 31
	-- ragged ends of a dry brush, longer on the right
	local function bristle(y, s)
		local at = y / 15 + noise(y * 0.05, s, 2.5) * 1.4
		local tip = (1 - abs(at % 1 * 2 - 1)) ^ 0.7
		return tip * (0.3 + 0.7 * (sin(at // 1 * 78.2 + s) * 43758.5 % 1))
	end
	local started = os.clock()
	for iy = 0, HEIGHT - 1 do
		local y = iy + 0.5
		local slant = 34 * (1 - y / HEIGHT)
		local left, right = 14 + slant + 26 * (1 - bristle(y, seed)), WIDTH - 14 - 34 * (y / HEIGHT) - 92 * (1 - bristle(y, seed + 9))
		for ix = 0, WIDTH - 1 do
			local x = ix + 0.5
			local wave = noise(x * 0.016, seed, 0.5) * 7 + noise(x * 0.07, seed, 4.5) * 3
			local d = math.min((x - left) * 0.94, (right - x) * 0.94, y - 17 - wave, HEIGHT - 17 + wave * 0.7 - y)
			if d > -11 then
				local color, alpha
				if d < 0 then
					color, alpha = d < -5 and deep or main, d < -5 and 0.28 or 0.55
				elseif d < 2.2 then
					color, alpha = HOT, 1
				elseif d < 4.6 then
					color, alpha = light, 1
				elseif d < 7.4 then
					color, alpha = main, 1
				elseif d < 9.6 then
					color, alpha = INK, 1
				else
					local far = sqrt((x - EYE.X) ^ 2 + (y - EYE.Y) ^ 2)
					local value = sky(x, y, far)
					-- the right side stays dark, the words stand there
					value *= 1 - clamp((x - 165) / 170, 0, 1) * 0.62
					color = value < 0.35 and INK:Lerp(deep, value / 0.35) or value < 0.75 and deep:Lerp(main, (value - 0.35) / 0.4) or main:Lerp(light, (value - 0.75) / 0.25)
					alpha = 1
				end
				alpha *= clamp(math.min(x, WIDTH - x, y, HEIGHT - y) / 5, 0, 1)
				canvas:blend(ix, iy, color, alpha)
			end
		end
		if os.clock() - started > 0.004 then
			task.wait()
			started = os.clock()
		end
	end
end

local function skyTexture(id)
	return PaintKit.texture("event/sky/" .. id, WIDTH, HEIGHT, nil, function(canvas)
		paintSky(canvas, id)
	end)
end

function EventArt.sky(parent, id, props)
	local image = Kit.make("ImageLabel", parent, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	for key, value in pairs(props or {}) do
		image[key] = value
	end
	task.spawn(function()
		local ok, content = pcall(skyTexture, id)
		if ok then
			image.ImageContent = content
		else
			warn("[EventArt] " .. tostring(content))
		end
	end)
	return image
end

function EventArt.warm(id)
	task.spawn(function()
		pcall(skyTexture, id)
	end)
end

return EventArt
