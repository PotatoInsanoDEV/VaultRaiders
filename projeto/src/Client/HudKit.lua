-- Shared look for the whole UI: near-black brush strokes with a burning gold rim,
-- slanted plates and big outlined lettering.
--
-- The plates are painted at runtime (PaintKit). Every painted object starts as a
-- plain rounded frame and swaps when its texture is ready, or stays plain if the
-- device cannot paint.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local PaintKit = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("PaintKit"))
local Palettes = require(script.Parent:WaitForChild("Heroes"):WaitForChild("Palettes"))

local HudKit = {}

-- True while a panel or the class screen is open; combat input waits.
HudKit.Busy = false
-- True while the trade window is up; Main keeps its panels closed.
HudKit.Trading = false
-- True while Showcase has the screen: no skills, no attacks.
HudKit.Showing = false
-- Closes the open panel of Main.
HudKit.ClosePanel = function() end

HudKit.Colors = {
	Night = Color3.fromRGB(16, 11, 13),
	Panel = Color3.fromRGB(34, 24, 27),
	Card = Color3.fromRGB(46, 33, 36),
	Inset = Color3.fromRGB(12, 8, 9),
	Outline = Color3.fromRGB(10, 5, 6),
	Gold = Color3.fromRGB(255, 190, 64),
	Ember = Color3.fromRGB(255, 118, 24),
	Text = Color3.fromRGB(255, 249, 236),
	Muted = Color3.fromRGB(214, 194, 178),
	Green = Color3.fromRGB(72, 204, 92),
	Red = Color3.fromRGB(236, 56, 58),
	Blue = Color3.fromRGB(52, 148, 246),
	Disabled = Color3.fromRGB(112, 98, 96),
}
local C = HudKit.Colors

HudKit.Display = Enum.Font.Bangers
HudKit.Body = Enum.Font.GothamBold

function HudKit.make(class, parent, props)
	local object = Instance.new(class)
	if object:IsA("GuiObject") then
		object.BorderSizePixel = 0
	end
	for key, value in pairs(props or {}) do
		object[key] = value
	end
	object.Parent = parent
	return object
end
local make = HudKit.make

function HudKit.tween(object, time, goal, style)
	local tween = TweenService:Create(object, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
	tween:Play()
	return tween
end

function HudKit.corner(parent, radius)
	return make("UICorner", parent, { CornerRadius = radius == "round" and UDim.new(1, 0) or UDim.new(0, radius or 12) })
end

-- string.upper leaves accented letters small.
function HudKit.upper(text)
	return (string.upper(text):gsub("\195([\160-\190])", function(letter)
		return "\195" .. string.char(string.byte(letter) - 32)
	end))
end

function HudKit.stroke(parent, color, thickness, transparency)
	return make("UIStroke", parent, {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = color or C.Outline,
		Thickness = thickness or 3,
		Transparency = transparency or 0,
	})
end

function HudKit.gradient(parent, top, bottom, rotation)
	return make("UIGradient", parent, { Rotation = rotation or 90, Color = ColorSequence.new(top, bottom) })
end

-- Multiplies the object's own color, giving a glossy top and darker bottom
function HudKit.shade(parent)
	return HudKit.gradient(parent, Color3.new(1, 1, 1), Color3.fromRGB(168, 150, 150))
end

function HudKit.frame(parent, props, radius)
	local object = make("Frame", parent, { BackgroundColor3 = C.Panel })
	for key, value in pairs(props) do
		object[key] = value
	end
	HudKit.corner(object, radius)
	return object
end

-- props.Display = true switches to the big outlined display lettering
function HudKit.label(parent, props)
	local display = props.Display
	local all = {
		BackgroundTransparency = 1,
		Font = display and HudKit.Display or HudKit.Body,
		TextColor3 = C.Text,
		TextSize = display and 22 or 14,
		TextWrapped = true,
	}
	for key, value in pairs(props) do
		if key ~= "Display" then
			all[key] = value
		end
	end
	local object = make("TextLabel", parent, all)
	make("UIStroke", object, { Color = C.Outline, Thickness = display and 2 or 1, Transparency = display and 0 or 0.35 })
	return object
end

---------------------------------------------------------------- painting
local noise, clamp, abs, sqrt = math.noise, math.clamp, math.abs, math.sqrt
local TAU = math.pi * 2

local filling = false

-- Calls shade(x, y) -> r, g, b, alpha (0 to 1) for every pixel, a few milliseconds
-- per frame.
local function shadeAll(canvas, shade)
	local pixels, width = canvas.pixels, canvas.width
	local started = os.clock()
	for y = 0, canvas.height - 1 do
		for x = 0, width - 1 do
			local r, g, b, a = shade(x + 0.5, y + 0.5)
			local at = (y * width + x) * 4
			buffer.writeu8(pixels, at, clamp(r * 255, 0, 255) // 1)
			buffer.writeu8(pixels, at + 1, clamp(g * 255, 0, 255) // 1)
			buffer.writeu8(pixels, at + 2, clamp(b * 255, 0, 255) // 1)
			buffer.writeu8(pixels, at + 3, clamp(a * 255, 0, 255) // 1)
		end
		if os.clock() - started > 0.006 then
			task.wait()
			started = os.clock()
		end
	end
end

-- One texture at a time.
local function fill(canvas, shade)
	while filling do
		task.wait()
	end
	filling = true
	local ok, problem = pcall(shadeAll, canvas, shade)
	filling = false
	if not ok then
		error(problem, 0)
	end
end

-- Hard colour bands. Each band is { start, color, alpha }, from outside to inside.
local function ramp(bands)
	local list = {}
	for i, band in ipairs(bands) do
		list[i] = { band[1], band[2].R, band[2].G, band[2].B, band[3] or 1 }
	end
	local first, last = list[1], list[#list]
	return function(d)
		if d > last[1] + 0.5 then
			return last[2], last[3], last[4], last[5]
		end
		local r, g, b, a = first[2], first[3], first[4], 0
		for _, band in ipairs(list) do
			local k = clamp(d - band[1] + 0.5, 0, 1)
			if k <= 0 then
				break
			end
			r, g, b, a = r + (band[2] - r) * k, g + (band[3] - g) * k, b + (band[4] - b) * k, a + (band[5] - a) * k
		end
		return r, g, b, a
	end
end

-- Distance to the edge (positive inside) of a slanted box painted by a dry brush:
-- wavy along `top`, and `side` pixels of pointed bristle ends left and right.
local function torn(width, height, pad, slant, side, top, seed)
	local function wave(t, s)
		return noise(t * 0.017, s, 0.5) * 1.3 + noise(t * 0.06, s, 4.5) * 0.7 + noise(t * 0.21, s, 8.5) * 0.18
	end
	local function bristle(y, s)
		local at = y / 17 + noise(y * 0.05, s, 2.5) * 1.4
		local tip = (1 - abs(at % 1 * 2 - 1)) ^ 0.7
		return tip * (0.35 + 0.65 * (math.sin(at // 1 * 78.2 + s) * 43758.5 % 1))
	end
	-- the second number keeps lines equally thick on steep stretches
	local function measure(size, edge)
		local list = {}
		for i = 0, size do
			local slope = (edge(i + 1) - edge(i - 1)) / 2
			list[i] = { edge(i), 1 / sqrt(1 + slope * slope) }
		end
		return list
	end
	local left = measure(height, function(y)
		return pad + slant * (1 - y / height) + side * (1 - bristle(y, seed))
	end)
	local right = measure(height, function(y)
		return width - pad - slant * (y / height) - side * (1 - bristle(y, seed + 20))
	end)
	local up = measure(width, function(x)
		return pad + top * (0.5 + wave(x, seed + 40))
	end)
	local down = measure(width, function(x)
		return height - pad - top * (0.5 + wave(x, seed + 60))
	end)
	return function(x, y)
		local ix, iy = x // 1, y // 1
		local l, r, u, d = left[iy], right[iy], up[ix], down[ix]
		return math.min((x - l[1]) * l[2], (r[1] - x) * r[2], (y - u[1]) * u[2], (d[1] - y) * d[2])
	end
end

local rgb = Color3.fromRGB
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)
local HOT, YELLOW, ORANGE, BLOOD = rgb(255, 246, 206), rgb(255, 200, 70), rgb(255, 122, 20), rgb(170, 34, 10)
local INK, SMOKE = rgb(15, 10, 12), rgb(38, 26, 29)

-- Burning rim of the black plates, by distance to the edge
local RIM = {
	{ -9, BLOOD, 0.16 }, { -5, BLOOD, 0.42 }, { -1.5, ORANGE, 0.95 }, { 1, HOT }, { 3, YELLOW }, { 4.2, ORANGE }, { 5.6, BLOOD }, { 7, INK },
}
-- Same light in white, coloured later through ImageColor3
local PALE_RIM = { { -4, rgb(150, 150, 150), 0.3 }, { 0, WHITE }, { 2.6, rgb(110, 110, 110) }, { 4, INK } }

-- Black paint with a few lighter bristle marks along the stroke
local function bristles(x, y)
	local mark = noise(x * 0.012, y * 0.22, 3.5) + noise(x * 0.03, y * 0.6, 9.5) * 0.5
	return mark > 0.3 and 1 or mark > 0.16 and 0.45 or 0
end

-- `edge` is the texture's width: the glow fades before it
local function plate(bands, distance, edge, ink)
	local color = ramp(bands)
	return function(x, y)
		local d = distance(x, y)
		local r, g, b, a = color(d)
		if d < 0 then
			a *= clamp(math.min(x, edge - x) / 12, 0, 1)
		end
		if d > 9 then
			local k = bristles(x, y) * (ink or 1) * clamp((d - 9) / 3, 0, 1)
			r, g, b = r + (SMOKE.R - r) * k, g + (SMOKE.G - g) * k, b + (SMOKE.B - b) * k
		end
		return r, g, b, a
	end
end

-- Straight slanted box, for bars and slots
local function slanted(width, height, pad, slant)
	local lean = height / sqrt(height * height + slant * slant)
	return function(x, y)
		local from = pad + slant * (1 - (y - pad) / (height - pad * 2))
		return math.min((x - from) * lean, (from + width - pad * 2 - slant - x) * lean, y - pad, height - pad - y)
	end
end

local function disc(size, radius)
	return function(x, y)
		return radius - sqrt((x - size / 2) ^ 2 + (y - size / 2) ^ 2)
	end
end

-- name = { width, height, shade maker, SliceCenter }. Painted once, on first use.
local TEXTURES = {
	-- large window
	panel = { 320, 320, function()
		return plate(RIM, torn(320, 320, 12, 16, 10, 9, 3), 320)
	end, Rect.new(110, 110, 210, 210) },
	-- long title stroke with dry, ragged ends
	brush = { 512, 96, function()
		return plate(RIM, torn(512, 96, 11, 26, 44, 11, 11), 512)
	end }, -- stretched whole: slicing leaves a seam in its wavy edge
	-- list row, coloured by rarity
	strip = { 192, 64, function()
		return plate(PALE_RIM, torn(192, 64, 5, 12, 8, 4, 31), 192)
	end, Rect.new(48, 30, 144, 34) },
	-- upright card, coloured like the strip
	plaque = { 160, 160, function()
		return plate(PALE_RIM, torn(160, 160, 5, 9, 6, 5, 71), 160)
	end, Rect.new(56, 56, 104, 104) },
	-- glossy button, any colour
	button = { 160, 64, function()
		local distance = torn(160, 64, 4, 14, 8, 5, 51)
		local color = ramp({ { 0, INK }, { 4, WHITE }, { 6.5, rgb(214, 214, 214) } })
		return function(x, y)
			local d = distance(x, y)
			local r, g, b, a = color(d)
			if d > 6 then
				local k = y > 42 and 0.62 or y < 20 and 1.12 or 1
				r, g, b = r * k, g * k, b * k
			end
			return r, g, b, a
		end
	end, Rect.new(50, 31, 110, 33) },
	-- empty bar and its white filling
	trough = { 96, 32, function()
		return plate({ { 0, rgb(226, 146, 44) }, { 1.6, rgb(92, 34, 14) }, { 2.8, rgb(10, 6, 8) } }, slanted(96, 32, 1, 14), 96, 0)
	end, Rect.new(26, 15, 70, 17) },
	filling = { 96, 32, function()
		local distance = slanted(96, 32, 4, 11)
		return function(x, y)
			local k = y < 7.5 and 1 or y < 13 and 0.94 or y < 22 and 0.8 or 0.55
			return k, k, k, clamp(distance(x, y) + 0.5, 0, 1)
		end
	end, Rect.new(26, 15, 70, 17) },
	-- skill slot, its silhouette, and the round one
	slot = { 160, 160, function()
		return plate(RIM, slanted(160, 160, 12, 26), 160, 0.8)
	end },
	slotMask = { 80, 80, function()
		local distance = slanted(80, 80, 8, 13)
		return function(x, y)
			return 1, 1, 1, clamp(distance(x, y) + 0.5, 0, 1)
		end
	end },
	orb = { 192, 192, function()
		return plate({
			{ -8, BLOOD, 0.2 }, { -4, BLOOD, 0.5 }, { 0, ORANGE }, { 2, HOT }, { 5, YELLOW }, { 7, ORANGE }, { 9, INK }, { 13, BLOOD }, { 15, INK },
		}, disc(192, 84), 192, 0.8)
	end },
	orbMask = { 96, 96, function()
		local distance = disc(96, 38)
		return function(x, y)
			return 1, 1, 1, clamp(distance(x, y) + 0.5, 0, 1)
		end
	end },
	-- ring of flame tongues, hot inside and black outside
	fire = { 256, 256, function()
		local color = ramp({ { 0, BLACK, 0.85 }, { 3, BLOOD }, { 7, ORANGE }, { 14, YELLOW }, { 22, HOT } })
		local tongues = 17
		local tall = {}
		for i = 0, tongues do
			tall[i] = 26 + (i * 37 % 11) * 2.1
		end
		tall[tongues] = tall[0]
		return function(x, y)
			local dx, dy = x - 128, y - 128
			local radius = sqrt(dx * dx + dy * dy)
			local out = radius - 80
			if out < -8 or out > 47 then
				return 0, 0, 0, 0
			end
			local turn = (math.atan2(dy, dx) / TAU + 0.5) * tongues + out * 0.03 + noise(dx * 0.03, dy * 0.03, 2.5) * 0.5
			local i, part = turn // 1 % tongues, turn % 1
			local tip = (1 - abs(part * 2 - 1)) ^ 0.75
			local r, g, b, a = color((tall[i] * tip + 6 - out) * 0.75)
			return r, g, b, a * clamp(out + 7, 0, 1)
		end
	end },
	-- comic burst, any colour
	burst = { 224, 224, function()
		local color = ramp({ { 0, INK }, { 4, rgb(120, 120, 120) }, { 9, rgb(205, 205, 205) }, { 17, WHITE } })
		local spikes = 15
		return function(x, y)
			local dx, dy = x - 112, y - 112
			local turn = (math.atan2(dy, dx) / TAU + 0.5) * spikes
			local i, part = turn // 1, turn % 1
			local reach = 78 + (i * 7 % 5) * 7
			return color((62 + (reach - 62) * (1 - abs(part * 2 - 1)) - sqrt(dx * dx + dy * dy)) * 0.72)
		end
	end },
	-- wheel of light beams in two hard tones, any colour; turn it slowly
	rays = { 384, 384, function()
		local beams = 13
		return function(x, y)
			local dx, dy = x - 192, y - 192
			local radius = sqrt(dx * dx + dy * dy)
			local turn = (math.atan2(dy, dx) / TAU + 0.5) * beams
			local i, part = turn // 1, abs(turn % 1 * 2 - 1)
			local pixels = radius * math.pi / beams -- how many a whole `part` measures here
			local wide = 0.34 + (i * 5 % 4) * 0.1
			local outer, inner = clamp((wide - part) * pixels + 0.5, 0, 1), clamp((wide * 0.45 - part) * pixels + 0.5, 0, 1)
			local far = radius > 188 and 0 or radius > 160 - (i * 7 % 3) * 22 and 0.4 or 1
			return 1, 1, 1, (outer * 0.4 + inner * 0.6) * far
		end
	end },
	-- four-point glint
	glint = { 64, 64, function()
		local color = ramp({ { 0, rgb(200, 200, 200), 0.6 }, { 2, WHITE } })
		return function(x, y)
			local dx, dy = abs(x - 32) / 31, abs(y - 32) / 31
			return color((1 - sqrt(dx) - sqrt(dy)) * 22)
		end
	end },
	-- tall hero card, and the light burning inside it (white, any colour)
	card = { 248, 440, function()
		return plate(RIM, slanted(248, 440, 11, 46), 248, 0.6)
	end },
	aura = { 124, 220, function()
		local distance = slanted(124, 220, 9, 23)
		return function(x, y)
			local dx, dy = x - 62, y - 104
			local wedge = noise(math.atan2(dy, dx) * 3.4, 1.5, 7.5)
			local far = sqrt(dx * dx * 1.7 + dy * dy)
			local a = wedge > 0.12 and 0.75 or wedge > -0.08 and 0.4 or 0.14
			local fade = far < 34 and 0 or far < 62 and 0.45 or 1
			local floor = y > 176 and 0.25 or 1
			return 1, 1, 1, a * fade * floor * clamp(distance(x, y), 0, 1)
		end
	end },
	-- dark foot of the hero card, behind its name and numbers
	footer = { 124, 220, function()
		local distance = slanted(124, 220, 9, 23)
		return function(x, y)
			local top = 172 + noise(x * 0.06, 2.5, 6.5) * 9
			return INK.R, INK.G, INK.B, 0.93 * clamp(distance(x, y), 0, 1) * clamp(y - top, 0, 1)
		end
	end },
	-- hides everything outside the slanted window of a portrait
	window = { 128, 128, function()
		local color = ramp({ { -64, INK }, { -2, ORANGE }, { 0, HOT }, { 2, YELLOW }, { 3.5, INK }, { 6, INK, 0 } })
		local distance = slanted(128, 128, 9, 18)
		return function(x, y)
			local r, g, b, a = color(distance(x, y))
			return r, g, b, a * clamp(math.min(x, y, 128 - x, 128 - y) / 2, 0, 1)
		end
	end },
}

---------------------------------------------------------------- skill icons
-- Drawn in a 100 x 100 space: bold shapes, black ink around, two hard tones inside.
local v2 = Vector2.new
local ICON = 112

local function place(points, x, y, degrees)
	local c, s = math.cos(math.rad(degrees or 0)), math.sin(math.rad(degrees or 0))
	local list = {}
	for i, p in ipairs(points) do
		list[i] = v2(x + p.X * c - p.Y * s, y + p.X * s + p.Y * c)
	end
	return list
end

local function star(x, y, outer, inner, tips, degrees)
	local list = {}
	for i = 0, tips * 2 - 1 do
		local angle = math.rad((degrees or 0) - 90) + i * math.pi / tips
		local reach = i % 2 == 0 and outer or inner
		list[i + 1] = v2(x + math.cos(angle) * reach, y + math.sin(angle) * reach)
	end
	return list
end

local function mirrored(points)
	local list = table.clone(points)
	for i = #points, 1, -1 do
		table.insert(list, v2(100 - points[i].X, points[i].Y))
	end
	return list
end

local BLADE = { v2(-7, -30), v2(-9, 8), v2(-5, 14), v2(0, 34), v2(5, 14), v2(9, 8), v2(7, -30) }
local GUARD = { v2(-20, -40), v2(-9, -34), v2(9, -34), v2(20, -40), v2(15, -27), v2(-15, -27) }
local GRIP = { v2(-3.5, -50), v2(3.5, -50), v2(3.5, -34), v2(-3.5, -34) }
local ARROW = { v2(0, 24), v2(-11, 5), v2(-3.5, 8), v2(-3.5, -18), v2(-9, -27), v2(0, -22), v2(9, -27), v2(3.5, -18), v2(3.5, 8), v2(11, 5) }
local SHIELD = mirrored({ v2(50, 10), v2(20, 20), v2(18, 50), v2(28, 74), v2(50, 92) })

local ICONS = {
	Hud = {
		Coin = function(pen)
			pen.disc(50, 50, 42, pen.gold)
			pen.disc(50, 50, 32, pen.glow)
			pen.shape(star(50, 50, 26, 11, 4), pen.hot, pen.gold)
		end,
	},
	Crystal = {
		Gem = function(pen)
			pen.shape({ v2(50, 6), v2(82, 36), v2(50, 94), v2(18, 36) }, pen.glow, pen.deep)
			pen.shape({ v2(50, 16), v2(66, 37), v2(50, 72), v2(34, 37) }, pen.gold)
			pen.shape({ v2(50, 16), v2(50, 40), v2(34, 37) }, pen.hot)
		end,
	},
	-- materials of the prize wheel
	IronShard = {
		Prize = function(pen)
			pen.shape({ v2(62, 30), v2(84, 48), v2(74, 88), v2(56, 80) }, pen.glow, pen.deep)
			pen.shape({ v2(38, 6), v2(60, 32), v2(50, 92), v2(26, 80), v2(18, 38) }, pen.gold, pen.glow)
			pen.shape({ v2(38, 6), v2(43, 40), v2(26, 80), v2(18, 38) }, pen.hot)
		end,
	},
	MysticDust = {
		Prize = function(pen)
			pen.ring(50, 54, 44, 15, -14, 9, pen.glow)
			pen.shape(star(50, 48, 42, 11, 4), pen.gold, pen.glow)
			pen.shape(star(50, 48, 24, 7, 4), pen.hot)
			pen.ring(50, 54, 44, 15, -14, 6, pen.gold, true)
			pen.shape(star(82, 20, 13, 4, 4), pen.hot)
			pen.shape(star(20, 82, 11, 3, 4), pen.hot)
		end,
	},
	DragonScale = {
		Prize = function(pen)
			pen.shape(mirrored({ v2(50, 6), v2(24, 12), v2(10, 36), v2(18, 64), v2(50, 96) }), pen.glow, pen.deep)
			pen.shape(mirrored({ v2(50, 20), v2(33, 24), v2(24, 40), v2(30, 60), v2(50, 80) }), pen.gold, pen.glow)
			pen.shape(mirrored({ v2(50, 32), v2(41, 38), v2(40, 52), v2(50, 66) }), pen.hot)
		end,
	},
	VoidCrystal = {
		Prize = function(pen)
			pen.shape({ v2(16, 44), v2(32, 60), v2(42, 92), v2(28, 86) }, pen.glow, pen.deep)
			pen.shape({ v2(84, 38), v2(70, 58), v2(58, 92), v2(74, 84) }, pen.glow, pen.deep)
			pen.shape({ v2(50, 4), v2(68, 36), v2(60, 94), v2(40, 94), v2(32, 36) }, pen.deep, pen.ink)
			pen.shape({ v2(50, 4), v2(54, 38), v2(50, 86), v2(40, 90), v2(32, 36) }, pen.glow, pen.deep)
			pen.line({ v2(50, 10), v2(54, 38), v2(50, 86) }, 4, pen.hot)
		end,
	},
	-- item kinds, white: colour them through ImageColor3
	Item = {
		Weapons = function(pen)
			pen.shape(place(BLADE, 48, 42, 208), pen.hot, pen.glow)
			pen.shape(place(GUARD, 48, 42, 208), pen.glow)
			pen.shape(place(GRIP, 48, 42, 208), pen.deep)
		end,
		Armor = function(pen)
			pen.shape(SHIELD, pen.glow, pen.deep)
			pen.shape({ v2(50, 24), v2(64, 46), v2(50, 78), v2(36, 46) }, pen.hot)
		end,
		Skins = function(pen)
			pen.shape(star(50, 50, 47, 17, 4), pen.glow, pen.deep)
			pen.shape(star(50, 50, 28, 11, 4, 45), pen.hot)
		end,
	},
	Warrior = {
		Ability = function(pen)
			pen.shape({ v2(4, 78), v2(20, 74), v2(14, 52), v2(32, 68), v2(36, 40), v2(50, 64), v2(66, 38), v2(68, 68), v2(88, 54), v2(80, 74), v2(97, 78), v2(80, 90), v2(20, 90) }, pen.glow, pen.deep)
			pen.shape({ v2(24, 82), v2(38, 72), v2(50, 78), v2(63, 71), v2(76, 82), v2(62, 87), v2(38, 87) }, pen.hot)
			pen.shape(place(BLADE, 48, 48, 14), pen.pale, pen.steel)
			pen.shape(place(GUARD, 48, 48, 14), pen.gold, pen.glow)
			pen.shape(place(GRIP, 48, 48, 14), pen.deep)
		end,
		Ultimate = function(pen)
			pen.shape(star(50, 54, 47, 24, 10, 18), pen.glow, pen.deep)
			pen.shape(star(50, 54, 33, 19, 10), pen.hot)
			pen.shape(place({ v2(-13, -26), v2(-15, 6), v2(-9, 14), v2(0, 42), v2(9, 14), v2(15, 6), v2(13, -26) }, 50, 52), pen.ink, pen.night)
			pen.line({ v2(41, 30), v2(40, 58), v2(50, 84), v2(60, 58), v2(59, 30) }, 3, pen.gold)
			pen.line({ v2(50, 32), v2(50, 66) }, 4, pen.hot)
			pen.shape(place(GUARD, 50, 55, 0), pen.gold, pen.glow)
			pen.shape(place(GRIP, 50, 54), pen.deep)
		end,
		Awakening = function(pen)
			pen.shape(star(50, 50, 48, 31, 13), pen.glow, pen.deep)
			pen.disc(50, 50, 34, pen.gold)
			pen.disc(50, 50, 30, pen.ink)
			pen.shape({ v2(27, 40), v2(46, 51), v2(43, 58), v2(32, 54) }, pen.hot, pen.glow)
			pen.shape({ v2(73, 40), v2(54, 51), v2(57, 58), v2(68, 54) }, pen.hot, pen.glow)
		end,
	},
	Mage = {
		Ability = function(pen)
			pen.shape(star(50, 50, 48, 27, 9, 10), pen.glow, pen.deep)
			pen.disc(50, 50, 27, pen.deep)
			pen.disc(48, 47, 22, pen.glow)
			pen.disc(45, 43, 14, pen.gold)
			pen.disc(42, 39, 7, pen.hot)
			pen.shape(star(77, 22, 16, 4, 4), pen.hot)
			pen.shape(star(22, 78, 12, 3, 4), pen.hot)
		end,
		Ultimate = function(pen)
			pen.ring(50, 52, 45, 17, -22, 13, pen.deep)
			pen.ring(50, 52, 45, 17, -22, 8, pen.glow)
			pen.disc(50, 52, 27, pen.gold)
			pen.disc(50, 52, 23, pen.ink)
			pen.ring(50, 52, 45, 17, -22, 8, pen.glow, true)
			pen.ring(50, 52, 45, 17, -22, 3, pen.hot, true)
			pen.disc(23, 23, 12, pen.deep)
			pen.disc(21, 21, 7, pen.glow)
			pen.shape(star(80, 82, 11, 3, 4), pen.hot)
		end,
		Awakening = function(pen)
			pen.shape(star(50, 50, 48, 13, 4), pen.glow, pen.deep)
			pen.shape(star(50, 50, 32, 13, 4, 45), pen.gold, pen.glow)
			pen.disc(50, 50, 19, pen.ink)
			pen.shape({ v2(33, 50), v2(42, 42), v2(50, 39), v2(58, 42), v2(67, 50), v2(58, 58), v2(50, 61), v2(42, 58) }, pen.hot)
			pen.disc(50, 50, 7, pen.deep)
		end,
	},
	Archer = {
		Ability = function(pen)
			for _, spot in ipairs({ v2(27, 42), v2(74, 36), v2(50, 60) }) do
				pen.line({ spot + v2(9, -32), spot + v2(4, -12) }, 5, pen.deep)
				pen.shape(place(ARROW, spot.X, spot.Y, 14), pen.gold, pen.glow)
			end
			pen.shape(star(45, 86, 12, 4, 4), pen.hot)
			pen.shape(star(21, 69, 9, 3, 4), pen.hot)
		end,
		Ultimate = function(pen)
			pen.shape({ v2(97, 3), v2(74, 60), v2(62, 52), v2(56, 40), v2(40, 32) }, pen.deep)
			pen.shape({ v2(92, 8), v2(68, 56), v2(48, 36) }, pen.glow)
			pen.shape(star(41, 60, 37, 16, 5, -14), pen.gold, pen.glow)
			pen.shape(star(41, 60, 17, 8, 5, -14), pen.hot)
			pen.shape(star(82, 78, 13, 4, 4), pen.hot)
			pen.shape(star(24, 17, 11, 3, 4), pen.hot)
		end,
		Awakening = function(pen)
			for _, side in ipairs({ -1, 1 }) do
				for i, feather in ipairs({ v2(46, 8), v2(47, 30), v2(40, 50), v2(28, 66) }) do
					local tip = v2(50 + side * feather.X, 4 + feather.Y)
					local root = v2(50 + side * 9, 34 + i * 9)
					local belly = root:Lerp(tip, 0.55) + v2(side * 2, 11)
					pen.shape({ root, root:Lerp(tip, 0.5) + v2(0, -4), tip, belly, root + v2(0, 8) }, i % 2 == 0 and pen.glow or pen.gold, pen.deep)
				end
			end
			pen.shape({ v2(56, 14), v2(36, 54), v2(49, 54), v2(42, 92), v2(66, 44), v2(53, 44), v2(63, 14) }, pen.hot)
		end,
	},
	Tank = {
		Ability = function(pen)
			pen.shape(SHIELD, pen.gold, pen.glow)
			pen.shape(mirrored({ v2(50, 20), v2(29, 27), v2(27, 49), v2(35, 69), v2(50, 81) }), pen.night, pen.ink)
			pen.shape({ v2(50, 24), v2(62, 46), v2(50, 74), v2(38, 46) }, pen.hot, pen.gold)
			pen.line({ v2(27, 32), v2(39, 38) }, 4, pen.glow)
			pen.line({ v2(73, 32), v2(61, 38) }, 4, pen.glow)
		end,
		Ultimate = function(pen)
			pen.shape(mirrored({ v2(50, 34), v2(30, 34), v2(18, 26), v2(12, 4), v2(3, 26), v2(10, 46), v2(26, 54) }), pen.gold, pen.glow)
			pen.shape(mirrored({ v2(50, 16), v2(30, 24), v2(24, 48), v2(28, 74), v2(42, 92), v2(50, 84) }), pen.steel, pen.night)
			pen.shape({ v2(50, 10), v2(57, 24), v2(54, 50), v2(46, 50), v2(43, 24) }, pen.gold)
			pen.shape(mirrored({ v2(47, 60), v2(32, 48), v2(33, 58), v2(47, 68) }), pen.hot)
			pen.line({ v2(50, 70), v2(50, 84) }, 4, pen.glow)
		end,
		Awakening = function(pen)
			pen.shape(star(50, 50, 49, 30, 12), pen.glow, pen.deep)
			pen.shape(star(50, 50, 37, 28, 12, 15), pen.gold)
			pen.disc(50, 50, 24, pen.ink)
			pen.shape(mirrored({ v2(50, 34), v2(37, 39), v2(37, 54), v2(50, 67) }), pen.hot, pen.gold)
		end,
	},
}

local THEMES = {
	Hud = { glow = rgb(255, 158, 30), glowLight = YELLOW },
	Crystal = { glow = rgb(40, 176, 255), glowLight = rgb(150, 236, 255) },
	Item = { glow = rgb(205, 205, 205), glowLight = WHITE },
	IronShard = { glow = rgb(140, 132, 140), glowLight = rgb(206, 200, 206) },
	MysticDust = { glow = rgb(30, 130, 240), glowLight = rgb(110, 214, 255) },
	DragonScale = { glow = rgb(166, 52, 214), glowLight = rgb(232, 120, 255) },
	VoidCrystal = { glow = rgb(112, 50, 236), glowLight = rgb(255, 214, 92) },
}

-- `look` = { glow, glowLight, deep = shadow }, the colours of the energy
local function iconPen(canvas, look)
	local k = ICON / 100
	local started = os.clock()
	local function breathe() -- never more than a few milliseconds of a frame
		if os.clock() - started > 0.006 then
			task.wait()
			started = os.clock()
		end
	end
	local pen = {
		hot = rgb(255, 253, 240), gold = look.glowLight, glow = look.glow, deep = look.deep or look.glow:Lerp(BLACK, 0.58),
		pale = rgb(236, 238, 246), steel = rgb(140, 138, 158), ink = INK, night = rgb(44, 32, 38),
	}
	local function scaled(points)
		local list = {}
		for i, p in ipairs(points) do
			list[i] = p * k
		end
		return list
	end
	-- lit on the upper left, `dark` on the lower right
	function pen.shape(points, color, dark)
		local outline = scaled(points)
		local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
		for _, p in ipairs(outline) do
			x0, y0, x1, y1 = math.min(x0, p.X), math.min(y0, p.Y), math.max(x1, p.X), math.max(y1, p.Y)
		end
		local split = (x0 + x1) * 0.28 + (y0 + y1) * 0.55
		canvas:stroke({ outline[#outline], table.unpack(outline) }, 7 * k, INK)
		canvas:polygon(outline, function(x, y)
			return dark and x * 0.5 + y > split and dark or color
		end)
		breathe()
	end
	function pen.disc(x, y, radius, color)
		canvas:ellipse(x * k, y * k, (radius + 3) * k, (radius + 3) * k, INK)
		canvas:ellipse(x * k, y * k, radius * k, radius * k, color)
		breathe()
	end
	function pen.line(points, width, color)
		canvas:stroke(scaled(points), width * k, color)
		breathe()
	end
	-- tilted ellipse outline; `front` draws only its near half
	function pen.ring(x, y, rx, ry, degrees, width, color, front)
		local points = {}
		for i = 0, front and 14 or 28 do
			local angle = i / 28 * TAU
			table.insert(points, v2(math.cos(angle) * rx, math.sin(angle) * ry))
		end
		pen.line(place(points, x, y, degrees), width, color)
	end
	return pen
end

-- Tools for icons drawn elsewhere (SkillIcons).
HudKit.Ink = { place = place, star = star, mirrored = mirrored, icons = ICONS, blade = BLADE, guard = GUARD, grip = GRIP, arrow = ARROW, shield = SHIELD }

local drawings = {}
-- Adds the painted icon `name`: draw(pen) in a 100 x 100 space, look = { glow, glowLight }.
function HudKit.define(name, look, draw)
	drawings[name] = { look, draw }
end

---------------------------------------------------------------- painted objects
-- One icon at a time, like the plates.
local function drawIcon(canvas, look, draw)
	while filling do
		task.wait()
	end
	filling = true
	local ok, problem = pcall(draw, iconPen(canvas, look))
	filling = false
	if not ok then
		error(problem, 0)
	end
end

local function painted(name)
	local drawing = drawings[name]
	if drawing then
		return PaintKit.texture("hud/" .. name, ICON, ICON, nil, function(canvas)
			drawIcon(canvas, drawing[1], drawing[2])
		end)
	end
	local texture = TEXTURES[name]
	if texture then
		return PaintKit.texture("hud/" .. name, texture[1], texture[2], nil, function(canvas)
			fill(canvas, texture[3]())
		end)
	end
	local _, class, kind = table.unpack(string.split(name, "/"))
	return PaintKit.texture("hud/" .. name, ICON, ICON, nil, function(canvas)
		drawIcon(canvas, THEMES[class] or Palettes.Class[class], ICONS[class][kind])
	end)
end

-- ImageLabel with a painted texture; calls ready() when it can be seen.
function HudKit.picture(parent, name, props, ready)
	local image = make("ImageLabel", parent, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	local slice = TEXTURES[name] and TEXTURES[name][4]
	if slice then
		image.ScaleType, image.SliceCenter = Enum.ScaleType.Slice, slice
	end
	for key, value in pairs(props or {}) do
		image[key] = value
	end
	task.spawn(function()
		local ok, content = pcall(painted, name)
		if not ok then
			warn("[HudKit] " .. tostring(content))
			return
		end
		image.ImageContent = content
		if ready then
			ready()
		end
	end)
	return image
end

-- class and "Ability" / "Ultimate" / "Awakening", or "Hud" "Coin", "Crystal" "Gem",
-- "Item" "Weapons" / "Armor" / "Skins", a material id and "Prize"
function HudKit.icon(parent, class, kind, props, ready)
	return HudKit.picture(parent, "icon/" .. class .. "/" .. kind, props, ready)
end

-- Puts a painted plate behind an object made with frame() / button(). `grow` is how
-- far the glow passes the object's edges; `tinted` copies its BackgroundColor3.
function HudKit.skin(object, name, grow, tinted, scale)
	local image = HudKit.picture(object, name, {
		Position = UDim2.fromOffset(-grow, -grow),
		Size = UDim2.new(1, grow * 2, 1, grow * 2),
		SliceScale = scale or 1,
		ZIndex = 0,
	}, function()
		object.BackgroundTransparency = 1
		for _, child in ipairs(object:GetChildren()) do
			if child:IsA("UIStroke") then
				child.Enabled = false
			end
		end
	end)
	if tinted then
		image.ImageColor3 = object.BackgroundColor3
		object:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
			image.ImageColor3 = object.BackgroundColor3
		end)
	end
	return image
end

-- Slanted progress bar with one filling per colour, back to front. Returns the bar
-- and its fillings; animate their Size.
function HudKit.bar(parent, props, ...)
	local scale = props.Size.Y.Offset / 32
	local bar = HudKit.frame(parent, props, 4)
	bar.BackgroundColor3 = C.Inset
	HudKit.skin(bar, "trough", 0, false, scale)
	local fillings = {}
	for i, color in ipairs({ ... }) do
		fillings[i] = HudKit.frame(bar, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, ZIndex = i }, 4)
		HudKit.skin(fillings[i], "filling", 0, true, scale)
	end
	return bar, table.unpack(fillings)
end

-- Returns the button and its text label. Recolour it through BackgroundColor3.
function HudKit.button(parent, props, onClick)
	local object = make("TextButton", parent, {
		BackgroundColor3 = props.BackgroundColor3 or C.Blue,
		AutoButtonColor = true,
		Text = "",
		Position = props.Position,
		AnchorPoint = props.AnchorPoint,
		Size = props.Size,
		ZIndex = props.ZIndex,
		LayoutOrder = props.LayoutOrder,
		Visible = props.Visible ~= false,
	})
	HudKit.corner(object, 6)
	HudKit.stroke(object, C.Outline, 3)
	HudKit.skin(object, "button", 4, true, 0.8)
	local text = HudKit.label(object, {
		Display = true,
		Size = UDim2.fromScale(1, 1),
		TextSize = props.TextSize or 20,
		Text = props.Text or "",
		ZIndex = props.ZIndex,
	})
	local scale = make("UIScale", object)
	local function grow(size)
		return function()
			HudKit.tween(scale, 0.12, { Scale = size })
		end
	end
	object.MouseEnter:Connect(grow(1.05))
	object.MouseLeave:Connect(grow(1))
	object.MouseButton1Down:Connect(grow(0.94))
	object.MouseButton1Up:Connect(grow(1))
	if onClick then
		object.Activated:Connect(onClick)
	end
	return object, text
end

return HudKit
