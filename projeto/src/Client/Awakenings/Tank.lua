-- "Colosso Solar": the ghost of a giant in sun-forged armour rises behind the hero
-- and holds its hands around him; a sun wheel burns at its back.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AwakeningForms = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("AwakeningForms"))
local Forge = require(script.Parent:WaitForChild("Forge"))
local Brush = require(script.Parent:WaitForChild("Brush"))

local v3 = Vector3.new
local rgb = Color3.fromRGB
local sin, cos = math.sin, math.cos
local TAU = math.pi * 2
local MIRROR = v3(-1, 1, 1)
local AMBER, AMBER_LIGHT = rgb(92, 38, 14), rgb(158, 68, 14) -- armour of the first form

local form = {
	name = "Tank",
	scale = 7.3 / 6.5,
	colours = AwakeningForms.Get("Tank").Palette,
	aura = { height = 10, spread = 5, tongues = 10, width = 1.45, sway = 0.75, lean = 0.02, feet = 10, rays = 7, seed = 41 },
	drawings = {},
}

-- Armour plate that looks towards -Z; outline as a list of x, y pairs, `round` turns
-- its corners into curves. c.plate and c.plateLight are the see-through armour.
local function plate(shape, c, list, z, o)
	o = o or {}
	o.face = o.face or c.plate
	Brush.plate(shape, c, list, z, o)
end

local function armour(c, face, light)
	c = table.clone(c)
	c.plate, c.plateLight = face, light
	return c
end

local function both(shape, draw)
	draw()
	shape:at(CFrame.new(), draw, MIRROR)
end

-- `e` puts the spikes and the emblem of an element on the armour.
local function giant(shape, c, e)
	local light, hot = { face = c.plateLight }, { face = c.main, trim = 0.09 }
	plate(shape, c, { -1.5, 4.4, 0, 3.4, 1.5, 4.4, 2.2, 6.6, 3.4, 9.4, 1.6, 10.6, -1.6, 10.6, -3.4, 9.4, -2.2, 6.6 }, 0.4)
	both(shape, function()
		plate(shape, c, { 0.1, 6.95, 1.9, 7.3, 2.75, 8.6, 3, 9.5, 1.5, 10.2, 0.1, 9.9 }, 0.1, light)
		plate(shape, c, { 0.1, 4.2, 0.9, 4.7, 1.7, 6.6, 0.1, 6.7 }, 0.15)
		-- arm: sleeve, elbow blade, flared gauntlet
		plate(shape, c, { 3.7, 8.4, 5.6, 8.2, 5.9, 6.6, 5.2, 5.4, 4, 5.8 }, 0.3, { round = true })
		plate(shape, c, { 5, 6.2, 6.2, 6.9, 8, 7.6, 7, 5.6, 5.7, 4.7 }, 0.1, hot)
		plate(shape, c, { 4, 5.7, 5.4, 5.2, 6.8, 5.9, 6.4, 3.8, 5.4, 2.4, 4.3, 3.6 }, -0.05, light)
		-- shoulder: horns, two lames and the great dome
		if e then
			for i, one in ipairs({ { 3.6, 11.3, 0.02, 3.6 }, { 4.9, 11.6, 0.3, 4.8 }, { 6.2, 11.2, 0.62, 4 }, { 7, 10, 1.05, 2.8 }, { 7.3, 7.4, 1.5, 2.2 } }) do
				shape:at(CFrame.new(one[1], one[2], 0.35 + i * 0.02) * CFrame.Angles(0, 0, -one[3]), function()
					e.ray(shape, c, one[4], 0.6, 0, i)
				end)
			end
		else
			plate(shape, c, { 3.5, 11.2, 4.5, 11.7, 4.6, 13.4, 4, 15.2, 3.7, 13.3 }, 0.25, hot)
			plate(shape, c, { 5.2, 11.6, 6.3, 10.9, 7.1, 12.4, 7.4, 14.3, 6.2, 12.9 }, 0.3, hot)
		end
		plate(shape, c, { 3.4, 8, 5.2, 7.2, 7, 7.7, 7.9, 6.9, 7.4, 8.9, 5.4, 9.2, 3.4, 9 }, 0.05)
		plate(shape, c, { 2.9, 9.1, 5.1, 8.3, 7.2, 8.8, 8.3, 8.1, 7.7, 10.2, 5.4, 10.4, 3.1, 10 }, -0.15)
		plate(shape, c, { 2.3, 10, 4.9, 9.4, 7.5, 9.9, 7.3, 11.1, 6, 12.1, 4.3, 12.2, 2.9, 11.3 }, -0.35, { face = c.plateLight, round = true, trim = 0.2 })
		plate(shape, c, { 3.9, 10.5, 5, 10.1, 6.1, 10.6, 5, 11.6 }, -0.55, { face = c.main, line = c.white, trim = 0.12 })
		-- helmet: cheek with a long jaw, brow that sweeps up into a wing
		plate(shape, c, { 0.12, 9.3, 0.8, 9.9, 1.65, 11.2, 1.75, 12.2, 0.9, 11.5, 0.12, 11.3 }, -0.3, light)
		if e then
			plate(shape, c, { 0, 12.15, 0.9, 12.45, 1.9, 13, 1.7, 14, 0.9, 14, 0, 13.6 }, -0.35, hot)
			shape:at(CFrame.new(1.35, 13.3, -0.2) * CFrame.Angles(0, 0, -0.62), function()
				e.ray(shape, c, 3.6, 0.46, 0, 1)
			end)
		else
			plate(shape, c, { 0, 12.15, 0.9, 12.45, 2, 13.2, 3.7, 15.4, 2.1, 14.6, 1, 13.7, 0, 13.4 }, -0.35, hot)
		end
		shape:at(CFrame.new(0, 0, -0.5), function() -- burning eyes
			shape:quad(shape:point(v3(0.2, 11.66, 0)), shape:point(v3(0.95, 11.82, 0)), shape:point(v3(1.7, 12.5, 0)), shape:point(v3(0.5, 12.2, 0)), c.white)
		end)
	end)
	plate(shape, c, { -0.9, 9.9, 0, 9.4, 0.9, 9.9, 1.7, 11.5, 1.6, 12.9, 0.9, 13.9, -0.9, 13.9, -1.6, 12.9, -1.7, 11.5 }, 0, { face = c.dark, round = true })
	if e then
		shape:at(CFrame.new(0, 13.1, -0.5), function()
			e.ray(shape, c, 3.8, 0.55, 0, 2)
		end)
		shape:at(CFrame.new(0, 8.1, -0.3), function() -- emblem on the chest
			e.core(shape, c, 0)
		end, v3(1.35, 1.35, 1))
		return
	end
	plate(shape, c, { -0.3, 12.3, 0.3, 12.3, 0.42, 14.4, 0, 16.4, -0.42, 14.4 }, -0.55, { face = c.light, line = c.white, trim = 0.09 })
	shape:at(CFrame.new(0, 8.1, -0.25), function() -- sun on the chest
		for i = 1, 12 do
			Forge.kite(shape, i / 12 * TAU, 0.5, i % 2 == 0 and 1.7 or 1.15, 0.16, 0, i % 2 == 0 and c.light or c.white)
		end
		Forge.disc(shape, 0, 0.62, -0.03, c.light, 20)
		Forge.disc(shape, 0, 0.46, -0.06, c.white, 20)
	end)
end
form.drawings.giant = { flat = true, draw = function(shape, c)
	giant(shape, armour(c, AMBER, AMBER_LIGHT))
end }

-- Open right hand of the giant: overlapping pointed lames, claws that curl inwards.
local function hand(shape, c, k, e)
	local function finger(at, turn, curl, size)
		local frame = at * CFrame.Angles(0, 0, turn)
		for joint = 1, 3 do
			local w, long = (0.36 - joint * 0.05) * size, (1.02 - joint * 0.12) * size
			shape:at(frame * CFrame.new(0, 0, joint * 0.07), function()
				local claw = joint == 3
				plate(shape, c, claw and { -w, 0, w, 0, w * 0.9, long * 0.6, 0.12, long * 1.75, -w * 0.7, long * 0.7 } or { -w * 0.85, 0, w * 0.85, 0, w * 1.15, long * 0.62, 0, long * 1.3, -w * 1.15, long * 0.62 }, 0, { face = claw and c.light or joint == 1 and c.plateLight or c.plate, line = claw and c.white or c.light, trim = 0.07 })
			end)
			frame *= CFrame.new(0, long * 0.92, 0) * CFrame.Angles(0, 0, curl)
		end
	end
	shape:at(CFrame.new(), function()
		plate(shape, c, { -0.7, -2.4, 0, -2, 0.7, -2.4, 1.5, -0.6, 0.9, 0.2, -0.9, 0.2, -1.5, -0.6 }, 0.25, { face = c.main, trim = 0.12 })
		plate(shape, c, { -0.95, -0.4, 0, -0.85, 0.95, -0.4, 1.35, 1, 0.8, 1.9, -0.7, 1.9, -1.2, 1.1 }, 0.1, { face = c.plateLight, round = true, trim = 0.13 })
		for i = 0, 3 do
			finger(CFrame.new(-0.84 + i * 0.58, 1.5 + sin(i * 1.05) * 0.25, 0), 0.22 - i * 0.17, 0.16 - i * 0.02, 0.92 + sin((i + 0.5) * 0.95) * 0.16)
		end
		finger(CFrame.new(-1.05, 0.35, -0.1), 0.95, -0.24, 0.95)
		shape:at(CFrame.new(0.05, 0.72, -0.12), function() -- small sun in the palm
			if e then
				e.core(shape, c, 0)
				return
			end
			for i = 1, 8 do
				Forge.kite(shape, i / 8 * TAU, 0.3, i % 2 == 0 and 0.95 or 0.62, 0.12, 0, c.light)
			end
			Forge.disc(shape, 0, 0.42, -0.03, c.main, 18)
			Forge.disc(shape, 0, 0.28, -0.06, c.white, 18)
		end, e and v3(0.62, 0.62, 0.5) or nil)
	end, k == 0 and Vector3.one or MIRROR)
end
form.drawings.hand = { frames = 2, flat = true, draw = function(shape, c, k)
	hand(shape, armour(c, AMBER, AMBER_LIGHT), k)
end }

form.drawings.sun = { frames = 4, flat = true, draw = function(shape, c, k)
	for i = 1, 16 do
		local a, long = i / 16 * TAU, i % 2 == 0
		local far = (long and 7 or 5.4) + 0.35 * sin((k + i * 0.37) * TAU)
		if long then
			Forge.kite(shape, a, 3.4, far + 0.45, 0.62, 0, c.dark, 0.25)
			Forge.kite(shape, a, 3.4, far, 0.46, -0.04, c.main, 0.25)
			Forge.kite(shape, a, 3.4, far - 0.9, 0.24, -0.08, c.white, 0.25)
		else -- wavy ray
			Forge.painted(shape, function(s)
				local b, r = a + 0.09 * sin(s * 6 + k * TAU), 3.3 + (far - 3.3) * s
				return v3(sin(b) * r, cos(b) * r, 0)
			end, 0.42, Forge.teardrop, { { c.dark, add = 0.13 }, { c.deep }, { c.main, size = 0.7 }, { c.light, size = 0.36, long = 0.8 } }, 8, 0, 0.03)
		end
	end
	for _, ring in ipairs({ { 2.86, 4.02, -0.1, c.dark }, { 2.96, 3.9, -0.13, c.main }, { 3.12, 3.72, -0.16, c.light }, { 3.28, 3.52, -0.19, c.white } }) do
		Forge.disc(shape, ring[1], ring[2], ring[3], ring[4], 48)
	end
end }

-- Crown of light around the hero's head: band and spikes that open outwards.
form.drawings.crown = { flat = true, draw = function(shape, c)
	local count = 10
	for i = 1, count do
		local tall = i % 2 == 0 and 1.35 or 0.8
		shape:at(CFrame.Angles(0, i / count * TAU, 0) * CFrame.new(0, 0, -1.02) * CFrame.Angles(-0.32, 0, 0), function()
			for _, way in ipairs({ 1, -1 }) do
				for depth, layer in ipairs({ { 0.4, tall + 0.14, c.dark, -0.1 }, { 0.33, tall, c.main, -0.02 }, { 0.2, tall * 0.86, c.light, 0 }, { 0.1, tall * 0.68, c.white, 0.04 } }) do
					local z = -depth * 0.02 * way
					shape:quad(shape:point(v3(0, layer[4], z)), shape:point(v3(layer[1], 0.18, z)), shape:point(v3(0, layer[2], z)), shape:point(v3(-layer[1], 0.18, z)), layer[3])
				end
			end
		end)
	end
end }

function form.dress(take)
	local giant, sun, crown = take("giant"), take("sun"), take("crown")
	local hands = { take("hand"), take("hand") }
	return function(at)
		local level = at.level
		local rise = math.min(level * 1.4, 1)
		local breath = sin(at.clock * 1.7)
		local big = level * (1.6 - 0.62 * math.min(level, 1)) -- shrinks less than the fire, so its head stays above him
		local ghost = 0.18 + 0.2 * (1 - at.burst) + 0.6 * (1 - rise)
		local back = at.far * CFrame.new(0, -3.4 * (1 - rise) + breath * 0.12, 0)
		Forge.show(giant, back * CFrame.new(0, 0.6 * big, 4.6), big, 1, ghost)
		Forge.show(sun, back * CFrame.new(0, 12.6 * big, 5) * CFrame.Angles(0, 0, at.clock * 0.35), big * 0.95, at.beat)
		for page, side in ipairs({ -1, 1 }) do
			local reach = side * (3.4 + 2.2 * level + breath * 0.14)
			Forge.show(hands[page], at.far * CFrame.new(reach, 1.4 + 1.6 * level + 0.15 * sin(at.clock * 1.7 + page), 1.7) * CFrame.Angles(0, side * 0.35, side * 0.14), level * 1.15, page, ghost * 0.5)
		end
		local skull = at.anchor("Skull")
		if skull then
			Forge.show(crown, skull * CFrame.new(0, 1.1 * at.scale + 0.06 * sin(at.clock * 3), 0.1) * CFrame.Angles(0, at.clock * 0.8, 0), rise * 1.12)
		end
	end
end

---------------------------------------------------------------- the same colossus in other armour
function form.variant(e)
	local function skin(c)
		return armour(c, c.deep:Lerp(c.dark, 0.6), c.deep:Lerp(c.dark, 0.15))
	end
	return {
		giant = { flat = true, draw = function(shape, c)
			giant(shape, skin(c), e)
		end },
		hand = { frames = 2, flat = true, draw = function(shape, c, k)
			hand(shape, skin(c), k, e)
		end },
		sun = { frames = 4, flat = true, draw = function(shape, c, k)
			for i = 1, 16 do
				Brush.out(shape, i / 16 * TAU, 3.5, function()
					e.ray(shape, c, i % 4 == 0 and 4 or i % 2 == 0 and 2.8 or 1.9, i % 4 == 0 and 0.62 or 0.46, k, i)
				end)
			end
			Brush.rings(shape, -0.3, { { 2.86, 4.02, c.dark }, { 2.96, 3.9, c.main }, { 3.14, 3.7, c.rim }, { 3.3, 3.52, c.white } }, 48)
		end },
		crown = { draw = function(shape, c)
			for i = 1, 8 do
				local tall = i % 2 == 0 and 1.7 or 1
				shape:at(CFrame.Angles(0, i / 8 * TAU, 0) * CFrame.new(0, 0, -1.02), function()
					e.solid(shape, c, Forge.bezier({ v3(0, -0.1, 0), v3(0, tall * 0.5, -0.32), v3(0, tall, -0.3) }), 0.24)
				end)
			end
		end },
	}
end

return form
