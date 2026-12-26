-- "Eclipse Carmesim": a black sun with a burning corona behind the hero, horns of
-- flame and a mane of red fire.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AwakeningForms = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("AwakeningForms"))
local Forge = require(script.Parent:WaitForChild("Forge"))
local Brush = require(script.Parent:WaitForChild("Brush"))

local v3 = Vector3.new
local sin, cos = math.sin, math.cos
local TAU = math.pi * 2

local form = {
	name = "Warrior",
	scale = 6.7 / 6.5,
	colours = AwakeningForms.Get("Warrior").Palette,
	aura = { height = 15, spread = 4.4, tongues = 9, width = 1.5, sway = 1, lean = -0.12, feet = 9, rays = 6, seed = 5 },
	drawings = {},
}

local SUN = 3
form.drawings.eclipse = { frames = 6, flat = true, draw = function(shape, c, k)
	local dice = Random.new(12)
	for i = 1, 24 do
		local angle, phase = (i + dice:NextNumber(-0.3, 0.3)) / 24 * TAU, dice:NextNumber()
		local long = (i % 3 == 0 and 3 or 1.7) * (0.8 + 0.3 * sin((k + phase) * TAU))
		local function path(s)
			local a = angle + 0.3 * s * s + 0.09 * s * sin((s * 1.2 - k + phase) * TAU)
			local r = SUN * 0.9 + long * s
			return v3(sin(a) * r, cos(a) * r, 0)
		end
		Forge.painted(shape, path, 0.62, Forge.teardrop, { { c.dark, add = 0.16 }, { c.deep, add = 0.06 }, { c.main, size = 0.85, long = 0.9 }, { c.light, size = 0.5, long = 0.66 }, { c.white, size = 0.26, long = 0.45 } }, 6, 0, 0.05)
	end
	Forge.disc(shape, 0, SUN + 0.22, -0.3, c.light, 48)
	Forge.disc(shape, 0, SUN + 0.1, -0.35, c.white, 48)
	Forge.disc(shape, 0, SUN - 0.08, -0.4, c.main, 48)
	Forge.disc(shape, 0, SUN - 0.2, -0.45, c.dark, 48)
	for i, inside in ipairs({ { c.deep, SUN - 0.32, 0.5 }, { c.dark, SUN - 0.5, 0.3 } }) do -- faint crescent of light on its edge
		shape:at(CFrame.new(i == 2 and 0.2 or 0, i == 2 and 0.22 or 0, 0), function()
			Forge.disc(shape, 0, inside[2], -0.45 - i * 0.05, inside[1], 40)
		end)
	end
end }

-- Page 1 is the right horn, page 2 its mirror image.
local HORN = { v3(0, 0, 0), v3(1, 0.05, 0.1), v3(1.75, 0.8, 0.05), v3(1.5, 2, -0.25), v3(0.95, 2.9, -0.5) }
local function horn(shape, c)
	local path = Forge.bezier(HORN)
	Forge.strand(shape, { path = path, width = 0.36, steps = 9, sides = 6, radius = function(s)
		return math.min(1, 0.62 + s * 1.6) * (1 - s ^ 1.7)
	end, layers = { { c.dark, add = 0.1 }, { c.deep, add = 0.03 }, { c.main, size = 0.86 }, { c.light, size = 0.6, from = 0.15, to = 0.9 }, { c.white, size = 0.4, from = 0.3, to = 0.86 } } })
	for i = 1, 3 do -- licks of fire along its back
		local root = path(0.18 + i * 0.17)
		Forge.strand(shape, { path = Forge.bezier({ root, root + v3(0.5, 0.05, 0.1), root + v3(0.75, 0.5, 0.15), root + v3(0.6, 1.15 - i * 0.12, 0.1) }), width = 0.19, steps = 6, sides = 5, layers = { { c.dark, add = 0.07 }, { c.main }, { c.light, size = 0.5, to = 0.7 } } })
	end
end
form.drawings.horn = { frames = 2, draw = function(shape, c, k)
	shape:at(CFrame.new(), function()
		horn(shape, c)
	end, v3(k == 0 and 1 or -1, 1, 1))
end }

-- Fire that keeps burning on the shoulders; root at the origin, swept back.
form.drawings.mantle = { frames = 4, draw = function(shape, c, k)
	for i = -1, 1 do
		local wave = sin((k + i * 0.3) * TAU) * 0.35
		local tall = 2.1 - math.abs(i) * 0.6
		Forge.strand(shape, { path = Forge.bezier({ v3(i * 0.3, 0, i * 0.3), v3(0.5 + i * 0.35, 0.5, i * 0.4), v3(0.2 + wave, tall * 0.7, i * 0.6 + 0.2), v3(0.9 - wave, tall, i * 0.8 + 0.3) }), width = 0.4 - math.abs(i) * 0.08, steps = 6, sides = 5,
			layers = { { c.dark, add = 0.08 }, { c.main }, { c.light, size = 0.6, to = 0.72 }, { c.white, size = 0.34, to = 0.5 } } })
	end
end }

function form.dress(take)
	local sun, horns, mantles = take("eclipse"), { take("horn"), take("horn") }, { take("mantle"), take("mantle") }
	return function(at)
		local level = at.level
		Forge.show(sun, at.far * CFrame.new(0, 4.6 + 4.2 * level + 1.5 * at.grand * at.rise, 2.1 + at.grand) * CFrame.Angles(0, 0, -at.clock * 0.25), (0.25 + 0.75 * level) * (level > 0.02 and 1 + 0.18 * at.grand or 0), at.beat, at.veil)
		local skull = at.anchor("Skull")
		for i, side in ipairs({ 1, -1 }) do
			local grow = math.min(level * 1.7, 1)
			if skull then
				local flick = 1 + 0.06 * sin(at.clock * 17 + i)
				Forge.show(horns[i], skull * CFrame.new(side * 0.62, 0.42, -0.1), v3(grow, grow * flick, grow), i)
			end
			local arm = at.anchor(side == 1 and "RArm" or "LArm")
			if arm then
				Forge.show(mantles[i], arm * CFrame.new(side * 0.12, 0.95 * at.scale, 0.1) * CFrame.Angles(0, side == 1 and 0 or math.pi, 0), grow * 0.95, at.beat + i * 2)
			end
		end
	end
end

---------------------------------------------------------------- the same demon in another element
function form.variant(e)
	return {
		eclipse = { frames = 4, flat = true, draw = function(shape, c, k)
			for i = 1, 18 do
				Brush.out(shape, i / 18 * TAU, SUN * 0.9, function()
					e.ray(shape, c, i % 3 == 0 and 3.4 or i % 3 == 1 and 2 or 2.4, i % 3 == 0 and 0.6 or 0.46, k, i)
				end)
			end
			Brush.rings(shape, -0.3, { { 0, SUN + 0.24, c.dark }, { 0, SUN + 0.12, c.light }, { 0, SUN, c.white }, { 0, SUN - 0.12, c.main }, { 0, SUN - 0.24, c.dark } }, 48)
			shape:at(CFrame.new(0, 0, -0.55), function()
				e.core(shape, c, k)
			end, v3(1.75, 1.75, 1))
		end },
		horn = Brush.pair(function(shape, c)
			e.solid(shape, c, Forge.bezier(HORN), 0.4)
		end),
		tusks = { flat = true, draw = function(shape, c) -- great horns that grow out of the black sun
			Brush.mirror(shape, function()
				local path = Forge.bezier({ v3(1.2, 0.4, 0), v3(4.6, 0.6, 0), v3(7.2, 3.4, 0), v3(6.4, 7, 0), v3(3.6, 9, 0) })
				for i = 1, 5 do
					local at, ahead = path(0.2 + i * 0.12), (path(0.24 + i * 0.12) - path(0.2 + i * 0.12)).Unit
					shape:at(CFrame.new(at + v3(0, 0, 0.2)) * CFrame.Angles(0, 0, math.atan2(ahead.Y, ahead.X) - 2.2), function()
						e.ray(shape, c, 2.7 - i * 0.22, 0.42, 0, i)
					end)
				end
				Forge.painted(shape, path, 1.05, function(s)
					return math.min(1, 0.7 + s) * (1 - s ^ 1.6)
				end, { { c.dark, add = 0.24 }, { c.light, add = 0.05 }, { c.main, size = 0.92 }, { c.deep, size = 0.56, long = 0.94 }, { c.rim, size = 0.12, long = 0.86 } }, 18, 0, 0.05)
			end)
		end },
		mantle = { draw = function(shape, c) -- spikes on the shoulder instead of fire
			for i = -1, 1 do
				local tall = 1.9 - math.abs(i) * 0.6
				e.solid(shape, c, Forge.bezier({ v3(i * 0.32, 0, i * 0.3), v3(0.55 + i * 0.35, 0.4, i * 0.4), v3(0.95 + i * 0.5, tall * 0.7, i * 0.6 + 0.2), v3(0.8 + i * 0.7, tall + 0.3, i * 0.8 + 0.3) }), 0.32 - math.abs(i) * 0.06)
			end
		end },
	}
end

function form.flourish(take)
	local tusks = take("tusks")
	return function(at)
		local breath = 1 + 0.03 * sin(at.clock * 2.2) + 0.12 * at.burst
		Forge.show(tusks, at.far * CFrame.new(0, 4.6 + 4.2 * at.level + 1.5 * at.rise, 3.7), v3(breath, breath, 1) * at.level * 0.98, 1, at.veil)
	end
end

return form
