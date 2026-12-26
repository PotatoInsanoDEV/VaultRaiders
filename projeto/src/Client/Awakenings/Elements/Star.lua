-- Estrela: a beast drawn by the stars, one for each class, in front of a turning
-- galaxy; planets circle the hero and comets fall behind him.
local Forge = require(script.Parent.Parent:WaitForChild("Forge"))
local Brush = require(script.Parent.Parent:WaitForChild("Brush"))

local v3 = Vector3.new
local rgb = Color3.fromRGB
local sin, cos, rad = math.sin, math.cos, math.rad
local TAU = math.pi * 2
local NIGHT = rgb(34, 32, 120) -- skin of the beast

local Star = {
	aura = { height = 16, spread = 4.8, tongues = 8, width = 1.05, fan = 14, feet = 9, seed = 91 },
	stripes = { { "rim", 0.07 }, { "white", 0.13 }, { "dark", 0.6 }, { "deep", 0.72, 0.1 }, { "main", 0.86, 0.1 }, { "light", 0.94 }, { "rim", 1 } },
	stars = 18,
	motes = { mode = "twinkle", count = 7, size = 1.05 },
	rise = true,
	drawings = {},
}

local function node(shape, c, x, y, size, z, warm)
	Brush.spot(shape, x, y, size * 0.34, z + 0.02, c.dark, 10)
	Forge.glint(shape, v3(x, y, z), size, { warm and c.rim or c.light, c.white })
end

-- Needle of the night with a star on its tip.
function Star.ray(shape, c, long, wide, _, i)
	Forge.kite(shape, 0, 0, long + 0.3, wide + 0.14, 0, c.dark, 0.25)
	Forge.kite(shape, 0, 0, long, wide, -0.05, i % 2 == 0 and c.main or c.rim, 0.25)
	Forge.kite(shape, 0, 0.02 * long, long * 0.93, wide * 0.72, -0.1, c.deep, 0.25)
	Forge.kite(shape, 0, 0.05 * long, long * 0.8, wide * 0.24, -0.15, c.white, 0.25)
	node(shape, c, 0, long, math.min(wide * 1.9, 0.9), -0.2, i % 3 == 0)
end

-- Curtain of aurora, for the aura.
local function aurora(shape, c, long, wide, k, i)
	Forge.painted(shape, function(s)
		return v3(long * 0.07 * sin(TAU * (0.9 * s - k + i * 0.4)) * s, long * s, 0)
	end, wide, function(s)
		return 1.15 * math.min(1, s * 5) * (1 - s) ^ 0.7
	end, { { c.dark, add = 0.16 }, { c.deep, add = 0.04 }, { i % 2 == 0 and c.main or c.rim, size = 0.74, long = 0.92 }, { c.light, size = 0.42, long = 0.72 }, { c.white, size = 0.18, long = 0.55 } }, 9, 0, 0.05)
end
Star.aura.tongue, Star.aura.front = aurora, aurora

function Star.solid(shape, c, path, width)
	Forge.strand(shape, { path = path, width = width * 0.9, steps = 9, sides = 6, radius = function(s)
		return 1 - 0.75 * s
	end, layers = { { c.dark, add = 0.09 }, { c.main, add = 0.03 }, { c.deep, size = 0.9 }, { c.light, size = 0.55 }, { c.white, size = 0.34 } } })
	for _, s in ipairs({ 0.52, 1 }) do
		shape:at(CFrame.new(path(s)), function()
			for _, turn in ipairs({ 0, math.pi / 2 }) do
				shape:at(CFrame.Angles(0, turn, 0), function()
					Forge.glint(shape, Vector3.zero, width * (s == 1 and 2.4 or 1.7), { s == 1 and c.rim or c.light, c.white })
				end)
			end
		end)
	end
end

local function spiral(shape, c, r, z, arms, stars)
	Forge.disc(shape, 0, r * 0.94, z + 0.05, c.dark, 44)
	for i = 1, arms do
		for depth, layer in ipairs({ { c.deep, 1.5 }, { i % 2 == 0 and c.main or c.rim, 0.86 }, { c.light, 0.42 }, { c.white, 0.16 } }) do
			Forge.stroke(shape, function(s)
				local a, far = i / arms * TAU + 3.4 * s, r * (0.1 + 0.88 * s)
				return v3(sin(a) * far, cos(a) * far, 0)
			end, function(s)
				return r * 0.15 * layer[2] * math.min(1, 0.5 + s * 1.6) * (1 - s) ^ 0.6
			end, 22, z - depth * 0.04, layer[1])
		end
	end
	Brush.rings(shape, z - 0.2, { { 0, r * 0.24, c.rim }, { 0, r * 0.18, c.white } }, 24)
	local dice = Random.new(2)
	for i = 1, stars do
		local a, far = dice:NextNumber(0, TAU), r * dice:NextNumber(0.3, 0.92)
		Forge.glint(shape, v3(sin(a) * far, cos(a) * far, z - 0.26), r * dice:NextNumber(0.05, 0.1), { i % 3 == 0 and c.rim or c.white })
	end
end

function Star.core(shape, c, k)
	Brush.rings(shape, 0, { { 0, 1.13, c.dark }, { 0, 1.04, c.light }, { 0, 0.96, c.dark } }, 36)
	shape:at(CFrame.Angles(0, 0, -k * TAU / 2), function()
		spiral(shape, c, 0.94, -0.18, 2, 6)
	end)
end

Star.drawings.mote = { flat = true, draw = function(shape, c)
	Forge.glint(shape, Vector3.zero, 1.05, { c.dark, c.main, c.white })
end }

Star.drawings.comet = { flat = true, draw = function(shape, c) -- falls towards -Y
	for depth, layer in ipairs({ { 0.62, 7.4, c.dark }, { 0.46, 7, c.deep }, { 0.36, 5.6, c.main }, { 0.22, 4.2, c.light }, { 0.12, 3, c.white } }) do
		Brush.fill(shape, { 0, -0.5 - layer[1] * 0.4, layer[1], 0.2, 0, layer[2], -layer[1], 0.2 }, -depth * 0.03, layer[3])
	end
	Forge.glint(shape, v3(0, 0, -0.2), 1.7, { c.rim, c.white })
end }

Star.drawings.planet = { frames = 3, flat = true, draw = function(shape, c, k)
	local kind = math.floor(k * 3 + 0.5) + 1
	local skin = ({ { c.main, c.light, c.deep }, { c.rim, c.white, c.deep }, { rgb(255, 196, 92), rgb(255, 240, 170), rgb(214, 88, 90) } })[kind]
	local function ring(front)
		for depth, layer in ipairs({ { 1.25, 2.05, c.dark }, { 1.36, 1.94, c.light }, { 1.56, 1.7, c.deep } }) do
			local before
			for i = 0, 20 do
				local a = (front and math.pi / 2 or -math.pi / 2) + i / 20 * math.pi
				local function at(r)
					return shape:point(v3(sin(a) * r, cos(a) * r * 0.26 + sin(a) * r * 0.3, (front and -0.5 or 0.2) - depth * 0.03))
				end
				local row = { at(layer[1]), at(layer[2]) }
				if before then
					shape:quad(before[1], before[2], row[2], row[1], layer[3])
				end
				before = row
			end
		end
	end
	if kind ~= 2 then
		ring(false)
	end
	Brush.rings(shape, 0, { { 0, 1.12, c.dark }, { 0, 1, skin[1] } }, 28)
	for i, y in ipairs({ -0.55, 0.02, 0.5 }) do -- bands
		local w = math.sqrt(1 - y * y) * 0.97
		Forge.stroke(shape, function(s)
			return v3((s - 0.5) * 2 * w, y + 0.09 * sin(s * 9 + i), 0)
		end, function(s)
			return 0.13 * Forge.spindle(s)
		end, 12, -0.14, i == 2 and skin[2] or skin[3])
	end
	Brush.arc(shape, 0.72, 0.97, rad(95), rad(265), -0.2, skin[3], 20)
	Brush.spot(shape, -0.4, 0.42, 0.17, -0.22, skin[2], 12)
	if kind ~= 2 then
		ring(true)
	end
end }

Star.drawings.floor = { flat = true, draw = function(shape, c)
	Brush.rings(shape, 0, { { 0, 6, c.dark }, { 5.7, 5.86, c.light }, { 5.46, 5.52, c.rim }, { 3.6, 3.68, c.main } })
	spiral(shape, c, 3.5, -0.2, 3, 10)
	for i = 1, 24 do
		Brush.out(shape, i / 24 * TAU, 5.7, function()
			Forge.kite(shape, 0, 0, i % 6 == 0 and 1.6 or 0.45, i % 6 == 0 and 0.3 or 0.1, -0.2, i % 2 == 0 and c.light or c.rim, 0.3)
		end)
	end
	local dice, last = Random.new(12), nil -- twelve signs joined by lines
	for i = 1, 13 do
		local a, r = i / 12 * TAU, i == 13 and 4.1 or dice:NextNumber(4, 5.2)
		local here = v3(sin(a) * r, cos(a) * r, 0)
		if last and i % 4 ~= 0 then
			Brush.line(shape, last, here, 0.07, -0.22, c.light)
		end
		node(shape, c, here.X, here.Y, 0.55, -0.26, i % 3 == 0)
		last = here
	end
end }

Star.drawings.galaxy = { flat = true, draw = function(shape, c)
	spiral(shape, c, 9, 0, 4, 34)
	for i = 1, 40 do -- ragged edge of dust
		local dice = Random.new(i)
		Brush.out(shape, i / 40 * TAU, 8.2, function()
			Forge.kite(shape, dice:NextNumber(0.6, 1.1), -0.4, dice:NextNumber(1.4, 3.4), 0.36, 0.1, i % 3 == 0 and c.deep or c.dark, 0.3)
		end)
	end
end }

---------------------------------------------------------------- the beasts: right half as x, y pairs, mirrored
local function beast(shape, c, face, z)
	for depth, layer in ipairs({ { c.dark, 0.5 }, { c.light, 0.26 }, { NIGHT, 0 } }) do
		Brush.mirror(shape, function()
			Brush.fill(shape, face, z - depth * 0.05, layer[1], layer[2])
		end)
	end
end

-- Lines between stars. `list` = { x, y, x, y, ... }, joined one after the other.
local function sign(shape, c, z, list, size, width)
	local last
	for i = 1, #list, 2 do
		local here = v3(list[i], list[i + 1], 0)
		if last then
			Brush.line(shape, last, here, (width or 0.13) + 0.12, z, c.dark)
			Brush.line(shape, last, here, width or 0.13, z - 0.03, c.light)
		end
		node(shape, c, here.X, here.Y, size or 0.75, z - 0.08, i % 3 == 0)
		last = here
	end
end

local function eye(shape, c, list, z)
	Brush.fill(shape, list, z, c.dark, 0.16)
	Brush.fill(shape, list, z - 0.04, c.main, 0.06)
	Brush.fill(shape, list, z - 0.08, c.white)
end

local BEASTS = {
	Warrior = function(shape, c) -- lion
		for ring, one in ipairs({ { 17, 5.6, 0.95, c.deep }, { 15, 4.4, 0.85, NIGHT } }) do
			for i = 1, one[1] do
				local a = i / one[1] * TAU
				Brush.out(shape, a, 1.4, function()
					local long = (one[2] - 1.4) * (1 + 0.16 * cos(i * 2.6)) * (0.86 + 0.14 * cos(a))
					Forge.kite(shape, 0, 0, long + 0.7, one[3] + 0.32, 0.6 - ring * 0.2, c.dark, 0.45)
					Forge.kite(shape, 0, 0, long + 0.25, one[3] + 0.14, 0.56 - ring * 0.2, ring == 1 and c.rim or c.light, 0.45)
					Forge.kite(shape, 0, 0, long, one[3], 0.52 - ring * 0.2, one[4], 0.45)
				end)
			end
		end
		Brush.mirror(shape, function()
			Brush.spot(shape, 2, 2.2, 0.95, 0.06, c.light, 20)
			Brush.spot(shape, 2, 2.2, 0.72, 0.02, c.deep, 20)
		end)
		beast(shape, c, { 0, -2.5, 0.9, -2.3, 1.35, -1.3, 2.1, -0.4, 2.3, 0.9, 1.7, 2, 0.7, 2.4, 0, 2.3 }, 0)
		Brush.mirror(shape, function()
			Brush.fill(shape, { 0, 2.1, 0.75, 1.9, 0.42, 0.3, 0.75, -0.6, 0, -0.6 }, -0.18, c.deep) -- bridge of the nose
			Brush.fill(shape, { 0, -0.7, 0.8, -0.7, 1.35, -1.25, 0.8, -1.75, 0, -1.4 }, -0.18, c.main) -- muzzle
			Brush.fill(shape, { 0.3, 0.75, 1.1, 1.55, 2.1, 1.75, 1.7, 1.15, 0.7, 0.55 }, -0.22, c.main) -- brow
			eye(shape, c, { 0.45, 0.3, 1.75, 1.05, 1.6, 0.4, 0.85, 0.02 }, -0.26)
			for i = 0, 2 do -- whiskers
				Brush.line(shape, v3(0.95, -0.95 - i * 0.2, 0), v3(2.7, -0.55 - i * 0.5, 0), 0.08, -0.3, c.white)
			end
			sign(shape, c, -0.1, { 0, 5.4, 2.4, 4.6, 4.3, 2.9, 5, 0.4, 4.3, -2.2, 2.3, -4 }, 1, 0.1)
		end)
		Brush.fill(shape, { -0.6, -0.55, 0.6, -0.55, 0.2, -1.1, -0.2, -1.1 }, -0.4, c.dark, 0.1)
		Brush.fill(shape, { -0.6, -0.55, 0.6, -0.55, 0.2, -1.1, -0.2, -1.1 }, -0.44, c.rim)
		Brush.mirror(shape, function() -- open mouth with fangs
			Brush.fill(shape, { 0, -1.35, 0.85, -1.35, 0.55, -2, 0, -2.1 }, -0.36, c.dark)
			Brush.fill(shape, { 0.42, -1.35, 0.78, -1.35, 0.6, -1.95 }, -0.4, c.white)
		end)
	end,
	Mage = function(shape, c) -- owl
		beast(shape, c, { 0, -3, 1.3, -2.6, 2.4, -1, 2.6, 0.8, 3.1, 3.7, 1.7, 2.6, 0, 2 }, 0)
		Brush.mirror(shape, function()
			for i = 0, 2 do -- brow feathers
				Brush.fill(shape, { 0.1, 0.6 + i * 0.5, 2.5 + i * 0.15, 2 + i * 0.62, 2.2, 1.2 + i * 0.6, 0.2, 0.2 + i * 0.5 }, -0.18 + i * 0.01, i % 2 == 0 and c.main or c.deep)
			end
			shape:at(CFrame.new(1.15, 0.05, -0.2), function()
				Brush.rings(shape, 0, { { 0, 1.2, c.dark }, { 0, 1.05, c.light }, { 0, 0.88, c.deep }, { 0, 0.66, c.rim }, { 0, 0.5, c.white }, { 0, 0.2, c.dark } }, 28)
				for i = 1, 10 do
					Forge.kite(shape, i / 10 * TAU, 0.66, 1.02, 0.07, -0.3, c.white, 0.5)
				end
			end)
			sign(shape, c, -0.4, { 0, -2.8, 1.5, -2, 2.4, -0.4, 2.55, 1.5, 3, 3.5, 1.5, 2.4, 0, 1.8 }, 0.75, 0.1)
			for row = 0, 2 do -- breast
				for i = 0, 2 - row do
					Brush.fill(shape, { i * 0.62, -1.5 - row * 0.5, i * 0.62 + 0.24, -1.75 - row * 0.5, i * 0.62, -2.05 - row * 0.5, i * 0.62 - 0.24, -1.75 - row * 0.5 }, -0.18, c.main)
				end
			end
		end)
		Brush.fill(shape, { 0, 0.1, 0.45, -0.6, 0, -1.6, -0.45, -0.6 }, -0.6, c.dark, 0.12)
		Brush.fill(shape, { 0, 0.1, 0.45, -0.6, 0, -1.6, -0.45, -0.6 }, -0.64, c.light)
	end,
	Archer = function(shape, c) -- stag
		Brush.mirror(shape, function()
			Brush.fill(shape, { 0.9, 1.2, 2.2, 2.2, 3.3, 1.9, 2.2, 1, 1.1, 0.4 }, 0.2, c.dark, 0.3)
			Brush.fill(shape, { 0.9, 1.2, 2.2, 2.2, 3.3, 1.9, 2.2, 1, 1.1, 0.4 }, 0.16, c.light, 0.1)
			Brush.fill(shape, { 0.9, 1.2, 2.2, 2.2, 3.3, 1.9, 2.2, 1, 1.1, 0.4 }, 0.12, c.deep, -0.08)
			-- antlers
			sign(shape, c, 0.1, { 0.6, 2, 1.4, 3.2, 3.1, 4, 4.4, 5.4, 4.3, 7.4 }, 1, 0.3)
			sign(shape, c, 0.05, { 1.4, 3.2, 1.3, 5 }, 0.9, 0.24)
			sign(shape, c, 0.05, { 3.1, 4, 2.8, 6 }, 0.9, 0.24)
			sign(shape, c, 0.05, { 4.4, 5.4, 6, 5.9 }, 0.9, 0.24)
			sign(shape, c, 0.05, { 3.1, 4, 5, 3.7 }, 0.9, 0.24)
		end)
		beast(shape, c, { 0, -3.4, 0.7, -3.2, 0.85, -2, 1.25, 0.2, 1.4, 1.2, 0.8, 2.1, 0, 2.3 }, 0)
		Brush.mirror(shape, function()
			Brush.fill(shape, { 0, 2, 0.55, 1.6, 0.42, 0, 0.5, -2.1, 0, -2.4 }, -0.16, c.deep)
			Brush.fill(shape, { 0.55, 1.5, 1.2, 1.1, 1.2, 0.8, 0.6, 0.9 }, -0.18, c.main)
			Brush.fill(shape, { 0.5, -0.4, 1, 0, 0.75, -1.9, 0.55, -2.2 }, -0.16, c.main)
			eye(shape, c, { 0.45, 0.4, 1.2, 0.85, 1.12, 0.2, 0.7, 0 }, -0.24)
			for i = 0, 3 do -- mane of the neck
				shape:at(CFrame.new(0.5 + i * 0.35, -2.6 + i * 0.5, 0.3 + i * 0.05) * CFrame.Angles(0, 0, -2.75 + i * 0.2), function()
					Forge.kite(shape, 0, 0, 3.4 - i * 0.3, 0.62, 0.1, c.dark, 0.35)
					Forge.kite(shape, 0, 0, 3 - i * 0.3, 0.46, 0.05, c.light, 0.35)
					Forge.kite(shape, 0, 0, 2.7 - i * 0.3, 0.34, 0, NIGHT, 0.35)
				end)
			end
			Brush.fill(shape, { 0, -2.6, 0.5, -2.6, 0.3, -3.1, 0, -3.15 }, -0.2, c.rim)
		end)
		Forge.kite(shape, 0, 0.6, 2, 0.32, -0.4, c.white, 0.5)
	end,
	Tank = function(shape, c) -- bear
		Brush.mirror(shape, function()
			shape:at(CFrame.new(2.3, 2.3, 0.2), function()
				Brush.rings(shape, 0, { { 0, 1.4, c.dark }, { 0, 1.18, c.light }, { 0, 0.98, NIGHT }, { 0, 0.6, c.rim } }, 24)
			end)
			Brush.fill(shape, { 1.6, -2.2, 3.4, -1.2, 5.4, -1.9, 6.4, -4, 5.8, -5.5, 1.5, -5 }, 0.5, c.dark, 0.35) -- shoulders
			Brush.fill(shape, { 1.6, -2.2, 3.4, -1.2, 5.4, -1.9, 6.4, -4, 5.8, -5.5, 1.5, -5 }, 0.45, c.light, 0.14)
			Brush.fill(shape, { 1.6, -2.2, 3.4, -1.2, 5.4, -1.9, 6.4, -4, 5.8, -5.5, 1.5, -5 }, 0.4, NIGHT)
			sign(shape, c, 0.3, { 2.4, -2.2, 4, -1.8, 5.6, -3.2, 4.4, -4.6 }, 0.9, 0.12)
		end)
		beast(shape, c, { 0, -2.7, 1.2, -2.5, 2.5, -1.3, 3.1, 0.4, 2.6, 1.9, 1.3, 2.7, 0, 2.7 }, 0)
		shape:at(CFrame.new(0, -1.05, -0.2), function()
			Brush.rings(shape, 0, { { 0, 1.4, c.dark }, { 0, 1.27, c.main }, { 0, 1.1, c.deep } }, 28)
		end)
		Brush.fill(shape, { -0.65, -0.35, 0.65, -0.35, 0.3, -0.95, -0.3, -0.95 }, -0.42, c.dark, 0.1)
		Brush.fill(shape, { -0.65, -0.35, 0.65, -0.35, 0.3, -0.95, -0.3, -0.95 }, -0.46, c.rim)
		Brush.mirror(shape, function()
			Brush.fill(shape, { 0, 2.5, 0.9, 2.3, 0.5, 0.4, 0, 0.2 }, -0.16, c.deep)
			Brush.fill(shape, { 0.5, 0.95, 1.3, 1.75, 2.5, 1.7, 2.1, 1.2, 0.9, 0.7 }, -0.18, c.main)
			eye(shape, c, { 0.7, 0.35, 2.1, 1.1, 1.9, 0.4, 1.1, 0.05 }, -0.24)
			for i = 0, 2 do -- fur on the cheek
				Brush.fill(shape, { 2.7 - i * 0.45, -0.7 - i * 0.55, 3.5 - i * 0.4, -1.3 - i * 0.6, 2.2 - i * 0.45, -1.3 - i * 0.45 }, 0.05, c.light, 0.05)
			end
			Brush.fill(shape, { 0, -1.3, 0.8, -1.35, 0.5, -1.95, 0, -2 }, -0.42, c.dark)
			Brush.fill(shape, { 0.36, -1.32, 0.72, -1.34, 0.55, -1.8 }, -0.46, c.white)
			sign(shape, c, -0.24, { 0, 2.6, 1.3, 2.65, 2.6, 1.9, 3.1, 0.4, 2.5, -1.3 }, 0.7, 0.1)
		end)
	end,
}

function Star.extend(form) -- only the beast of this class is baked
	form.drawings.beast = { flat = true, draw = BEASTS[form.class] }
end

-- Wing that is only stars and the lines between them, on a breath of night.
Star.drawings.wing = Brush.pair(function(shape, c)
	for i, one in ipairs({ { 62, 9.6 }, { 42, 11.4 }, { 22, 11 }, { 3, 9 }, { -17, 6.8 } }) do
		local a = rad(one[1])
		local tip = v3(cos(a), sin(a), 0) * one[2]
		local from = v3(cos(a), sin(a), 0) * 2 + v3(0, i * -0.12, 0)
		Forge.painted(shape, Forge.bezier({ from, from:Lerp(tip, 0.5) + v3(sin(a), -cos(a), 0) * -0.7, tip }), 0.95, function(s)
			return math.min(1, 0.3 + s * 2) * (1 - s ^ 3)
		end, { { c.dark, add = 0.2 }, { i % 2 == 0 and c.main or c.rim, add = 0.05 }, { NIGHT, size = 0.86 }, { c.deep, size = 0.5, long = 0.9 } }, 10, i * 0.12, 0.05)
		sign(shape, c, i * 0.12 - 0.24, { from.X, from.Y, from.X + (tip.X - from.X) * 0.45 + 0.25 * sin(a), from.Y + (tip.Y - from.Y) * 0.45 - 0.25 * cos(a), tip.X, tip.Y }, 0.8, 0.1)
	end
end, true)

Star.drawings.sky = { flat = true, draw = function(shape, c) -- window to the cosmos, for the strike
	for i = 1, 20 do
		Brush.out(shape, i / 20 * TAU, 7, function()
			Star.ray(shape, c, i % 2 == 0 and 7 or 4.2, 0.8, 0, i)
		end)
	end
	Brush.rings(shape, -0.3, { { 6.6, 8.2, c.dark }, { 6.8, 8, c.light }, { 7, 7.6, c.rim }, { 0, 6.9, c.dark } }, 56)
	spiral(shape, c, 6.6, -0.6, 3, 20)
end }

function Star.dress(take, form, rich)
	local galaxy, spirit = take("galaxy"), take("beast", form)
	local wings, planets, comets = { take("wing", nil, 1), take("wing", nil, 2) }, {}, {}
	for i = 1, rich and 3 or 1 do
		planets[i], comets[i] = take("planet", nil, i), take("comet")
	end
	return function(at)
		local grow = at.rise * (1 + 0.2 * at.burst)
		local flap = sin(at.clock * 1.6)
		local back = at.back(13 + 0.3 * flap, 7.4)
		Forge.show(galaxy, back * CFrame.new(0, 0.4, 1.4) * CFrame.Angles(0, 0, at.clock * 0.25), grow * 0.95, 1, at.ghost)
		Forge.show(spirit, back * CFrame.new(0, 3 * grow, -0.4), grow * 1.2, 1, at.ghost * 0.7)
		for page, side in ipairs({ 1, -1 }) do
			local open = side * (0.04 + flap * 0.08 + at.burst * 0.2 - (1 - at.rise) * 1.3)
			Forge.show(wings[page], back * CFrame.new(side * 2 * grow, -0.6 * grow, 0.7) * CFrame.Angles(0, side * (0.16 - flap * 0.1), open), grow, 1, at.ghost)
		end
		for i, planet in ipairs(planets) do
			local a = i / 3 * TAU + at.clock * 0.8
			local spot = CFrame.new(at.floor + v3(0, 4.6, 0)) * at.view * CFrame.Angles(-0.42, 0, 0.3) * v3(sin(a) * 6.4 * at.rise, 0, -cos(a) * 6.4 * at.rise)
			Forge.show(planet, CFrame.new(spot) * at.view * CFrame.Angles(0, 0, 0.3), at.rise * (0.62 + i * 0.12))
		end
		for i, comet in ipairs(comets) do -- fall across the sky behind him
			local life = (at.clock * 0.6 + i * 0.37) % 1
			local round = math.floor(at.clock * 0.6 + i * 0.37) * 3 + i
			local x = -13 + (round * 7.3) % 17
			Forge.show(comet, at.far * CFrame.new(x + life * 11, 25 - life * 25, 8.4 + i * 0.2) * CFrame.Angles(0, 0, 0.415), (life < 0.94 and 1 or 0) * at.rise * (0.8 + 0.2 * i), 1)
		end
	end
end

return Star
