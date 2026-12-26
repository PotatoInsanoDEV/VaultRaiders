-- "Singularidade Arcana": a black hole with a burning disc hangs over a great rune
-- wheel, two rings of runes orbit the hero and a third eye opens on his brow.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AwakeningForms = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("AwakeningForms"))
local Forge = require(script.Parent:WaitForChild("Forge"))
local Brush = require(script.Parent:WaitForChild("Brush"))

local v3 = Vector3.new
local sin, cos = math.sin, math.cos
local TAU = math.pi * 2

local form = {
	name = "Mage",
	scale = 1,
	colours = AwakeningForms.Get("Mage").Palette,
	aura = { height = 16, spread = 4, tongues = 8, width = 1.75, sway = 1.7, lean = -0.16, feet = 8, rays = 5, seed = 14 },
	stripes = { { "light", 0.07 }, { "white", 0.13 }, { "dark", 0.66 }, { "deep", 0.76, 0.1 }, { "main", 0.93, 0.1 }, { "light", 1 } }, -- a strip of night sky
	stars = 16,
	drawings = {},
}

-- Great wheel behind the hero.
form.drawings.wheel = { flat = true, draw = function(shape, c)
	for _, ring in ipairs({ { 4.08, 5.16, 0, c.dark }, { 4.94, 5.04, -0.05, c.main }, { 5.04, 5.1, -0.05, c.light }, { 4.14, 4.24, -0.05, c.light }, { 2.86, 3.14, 0, c.dark }, { 2.95, 3.06, -0.05, c.main } }) do
		Forge.disc(shape, ring[1], ring[2], ring[3], ring[4], 56)
	end
	for i = 1, 16 do
		local a = i / 16 * TAU
		Brush.rune(shape, i * 5, v3(sin(a), cos(a), 0) * 4.58, -a, 0.56, -0.08, i % 4 == 0 and c.white or c.light)
	end
	for i = 1, 12 do -- rays, long ones pierce the wheel
		local a = i / 12 * TAU
		local far = i % 3 == 0 and 7 or 4.1
		Forge.kite(shape, a, 3.1, far + 0.5, i % 3 == 0 and 0.42 or 0.24, 0.05, c.dark, 0.35)
		Forge.kite(shape, a, 3.15, far + 0.2, i % 3 == 0 and 0.28 or 0.12, -0.02, i % 3 == 0 and c.main or c.light, 0.35)
		if i % 3 == 0 then
			Forge.kite(shape, a, 3.3, far - 0.5, 0.12, -0.06, c.white, 0.35)
		end
	end
	for i = 1, 6 do -- two triangles in the middle
		local a, b = i / 6 * TAU, (i + 2) / 6 * TAU
		local from, to = v3(sin(a), cos(a), 0) * 2.92, v3(sin(b), cos(b), 0) * 2.92
		local side = (to - from).Unit
		side = v3(-side.Y, side.X, 0)
		for depth, line in ipairs({ { 0.13, c.dark }, { 0.05, c.main } }) do
			local w, d = side * line[1], v3(0, 0, -depth * 0.03)
			shape:quad(shape:point(from - w + d), shape:point(to - w + d), shape:point(to + w + d), shape:point(from + w + d), line[2])
		end
	end
end }

-- Black hole: ball of night, ring of light and a tilted disc of torn colour.
form.drawings.hole = { frames = 4, flat = true, draw = function(shape, c, k)
	for i = 1, 14 do -- light sucked in
		local angle = (i + k) / 14 * TAU
		local long = 0.7 + 0.5 * sin(i * 2.4 + k * TAU)
		Forge.painted(shape, function(s)
			local a, r = angle + 0.9 * s, 1.15 + long * s
			return v3(sin(a) * r, cos(a) * r, 0)
		end, 0.22, Forge.teardrop, { { c.dark, add = 0.09 }, { c.main }, { c.light, size = 0.5, long = 0.7 } }, 7, 0.1, 0.04)
	end
	Forge.disc(shape, 0, 1.36, -0.1, c.main, 40)
	Forge.disc(shape, 0, 1.24, -0.14, c.white, 40)
	Forge.disc(shape, 0, 1.08, -0.18, c.dark, 40)
	local function disc(front) -- the half that passes behind, then the one in front
		for band, layer in ipairs({ { 1.35, 3.2, c.dark }, { 1.45, 3.05, c.main }, { 1.5, 2.5, c.light }, { 1.55, 2.1, c.white } }) do
			local before
			for i = 0, 26 do
				local t = i / 26
				local a = (front and -math.pi / 2 or math.pi / 2) + t * math.pi
				local fat = sin(math.pi * t) ^ 0.25
				local wave = band > 1 and 0.22 * sin(a * 5 + k * TAU + band * 2) or 0
				local outer = layer[2] + wave
				local z = (front and -0.24 or 0.06) - band * 0.02
				local function spot(r)
					return shape:point(v3(sin(a) * r, -cos(a) * r * 0.24 + sin(a) * r * 0.3, z))
				end
				local row = { spot(layer[1]), spot(layer[1] + (outer - layer[1]) * (front and 1 or 0.7) * fat) }
				if before then
					shape:quad(before[1], before[2], row[2], row[1], layer[3])
				end
				before = row
			end
		end
	end
	disc(false)
	disc(true)
end }

-- Hoop of rune plates around the Y axis. `emblem` replaces every fourth rune.
local function hoop(shape, c, emblem)
	local function wall(r, low, high, color)
		local before
		for i = 0, 56 do
			local a = i / 56 * TAU
			local out = v3(sin(a), 0, cos(a)) * r
			local row = { shape:point(out + v3(0, low, 0)), shape:point(out + v3(0, high, 0)) }
			if before then
				shape:quad(before[1], row[1], row[2], before[2], color)
			end
			before = row
		end
	end
	wall(4, -0.07, 0.07, c.dark)
	for _, r in ipairs({ 3.98, 4.02 }) do
		wall(r, -0.035, 0.035, c.light)
	end
	for i = 1, 8 do
		local a = i / 8 * TAU
		shape:at(CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -4.05), function()
			for depth, plate in ipairs({ { 0.62, c.light }, { 0.55, c.dark } }) do
				local h, w, z = plate[1], plate[1] * 0.72, -depth * 0.03
				for _, way in ipairs({ z, -z }) do
					shape:quad(shape:point(v3(0, -h, way)), shape:point(v3(w, 0, way)), shape:point(v3(0, h, way)), shape:point(v3(-w, 0, way)), plate[2])
				end
			end
			if emblem and i % 4 == 0 then
				Brush.twoFaced(shape, function()
					shape:at(CFrame.new(0, 0, -0.1), function()
						emblem(shape, c, 0)
					end, v3(0.5, 0.5, 0.12))
				end)
				return
			end
			for _, z in ipairs({ -0.1, 0.1 }) do
				Brush.rune(shape, i, Vector3.zero, 0, 0.52, z, i % 2 == 0 and c.white or c.light)
			end
		end)
	end
end
form.drawings.orbit = { flat = true, draw = function(shape, c)
	hoop(shape, c)
end }

-- Third eye with its lashes of light.
form.drawings.eye = { flat = true, draw = function(shape, c)
	for i = -3, 3 do
		Forge.kite(shape, i * 0.42, 0.24, 0.95 - math.abs(i) * 0.14, 0.07, 0.03, c.light, 0.3)
		Forge.kite(shape, math.pi + i * 0.42, 0.24, 0.7 - math.abs(i) * 0.12, 0.05, 0.03, c.main, 0.3)
	end
	local function lens(high, wide, z, color)
		Forge.stroke(shape, function(s)
			return v3(0, (s - 0.5) * high, 0)
		end, function(s)
			return wide * sin(math.pi * math.clamp(s, 0, 1)) ^ 0.9
		end, 12, z, color)
	end
	lens(1.02, 0.3, 0, c.dark)
	lens(0.9, 0.23, -0.02, c.white)
	Forge.disc(shape, 0, 0.17, -0.04, c.main, 18)
	lens(0.3, 0.05, -0.06, c.dark)
end }

form.drawings.star = { flat = true, draw = function(shape, c)
	Forge.glint(shape, Vector3.zero, 1, { c.main, c.white })
end }

function form.dress(take)
	local wheel, hole, eye = take("wheel"), take("hole"), take("eye")
	local orbits, stars = { take("orbit"), take("orbit") }, {}
	for i = 1, 6 do
		stars[i] = take("star")
	end
	return function(at)
		local level = at.level
		local high = 4.8 + 3.6 * level + at.grand * at.rise
		local wide = 1 + 0.2 * at.grand
		Forge.show(wheel, at.far * CFrame.new(0, high, 2.4) * CFrame.Angles(0, 0, at.clock * 0.5), level * 0.88 * wide, 1, at.veil)
		Forge.show(hole, at.far * CFrame.new(0, high + 2.9 * level * wide, 2.1), level * 0.95 * wide, at.beat, at.veil)
		for i, orbit in ipairs(orbits) do
			local tilt = i == 1 and CFrame.Angles(-0.5, 0, 0.35) or CFrame.Angles(-0.42, 0, -0.5)
			local grow = math.min(level * 1.35, 1.1) * (i == 1 and 0.92 or 1.12)
			Forge.show(orbit, CFrame.new(at.floor + v3(0, 3.7, 0)) * at.view * tilt * CFrame.Angles(0, at.clock * (i == 1 and 1.5 or -1.1), 0), grow)
		end
		local skull = at.anchor("Skull")
		if skull then
			Forge.show(eye, skull * CFrame.new(0, 0.5, -0.86), math.min(level * 1.5, 1) * (0.62 + 0.05 * sin(at.clock * 7)))
		end
		for i, star in ipairs(stars) do -- they flare up somewhere, spin and go out
			local life = (at.clock * 0.55 + i * 0.618) % 1
			local round = math.floor(at.clock * 0.55 + i * 0.618) + i * 7
			local a, r = (round * 2.4) % TAU, 2.8 + (round * 1.37) % 2.6
			Forge.show(star, at.far * CFrame.new(sin(a) * r * level * 1.2, 1.5 + (round * 0.77) % 1 * 11 * level, cos(a) > 0 and 1.8 or -1.5) * CFrame.Angles(0, 0, life * 0.8), sin(math.pi * life) ^ 2 * level * 1.1)
		end
	end
end

---------------------------------------------------------------- the same wheel around another heart
function form.variant(e)
	return {
		wheel = { flat = true, draw = function(shape, c)
			for i = 1, 16 do
				Brush.out(shape, i / 16 * TAU, 5, function()
					e.ray(shape, c, i % 4 == 0 and 3 or i % 2 == 0 and 1.7 or 1.1, i % 4 == 0 and 0.5 or 0.32, 0, i)
				end)
			end
			Brush.rings(shape, -0.3, { { 4.02, 5.2, c.dark }, { 4.96, 5.08, c.rim }, { 4.12, 4.24, c.light }, { 2.8, 3.16, c.dark }, { 2.9, 3.06, c.main } })
			for i = 1, 16 do
				local a = i / 16 * TAU
				Brush.rune(shape, i * 5, v3(sin(a), cos(a), 0) * 4.6, -a, 0.56, -0.55, i % 4 == 0 and c.white or c.light)
			end
			for i = 1, 8 do
				Brush.out(shape, i / 8 * TAU, 0.6, function()
					e.ray(shape, c, 2.5, 0.34, 0, i)
				end)
			end
		end },
		hole = { frames = 4, flat = true, draw = function(shape, c, k)
			for i = 1, 10 do
				Brush.out(shape, i / 10 * TAU, 1.1, function()
					e.ray(shape, c, i % 2 == 0 and 1.6 or 1, 0.3, k, i)
				end)
			end
			shape:at(CFrame.new(0, 0, -0.35), function()
				e.core(shape, c, k)
			end, v3(1.45, 1.45, 1))
		end },
		orbit = { flat = true, draw = function(shape, c)
			hoop(shape, c, e.core)
		end },
		star = e.drawings.mote,
		sigil = { flat = true, draw = function(shape, c) -- small wheel with the emblem in it
			for i = 1, 10 do
				Brush.out(shape, i / 10 * TAU, 2.1, function()
					e.ray(shape, c, i % 2 == 0 and 1.7 or 0.95, 0.3, 0, i)
				end)
			end
			Brush.rings(shape, -0.3, { { 1.5, 2.3, c.dark }, { 2.12, 2.22, c.rim }, { 1.56, 1.66, c.light } }, 40)
			for i = 1, 8 do
				local a = i / 8 * TAU
				Brush.rune(shape, i, v3(sin(a), cos(a), 0) * 1.89, -a, 0.36, -0.5, c.white)
			end
			shape:at(CFrame.new(0, 0, -0.35), function()
				e.core(shape, c, 0)
			end, v3(1.15, 1.15, 1))
		end },
	}
end

-- Floating sigils at both sides of the great wheel, more of them for the better weapons.
function form.flourish(take, tier)
	local sigils = {}
	for i = 1, tier > 2 and 4 or 2 do
		sigils[i] = take("sigil")
	end
	return function(at)
		for i, sigil in ipairs(sigils) do
			local side = i % 2 == 0 and 1 or -1
			local x, y = i > 2 and 5.6 or 6.6, i > 2 and 12.2 or 6
			Forge.show(sigil, at.far * CFrame.new(side * x * (0.3 + 0.7 * at.rise + 0.2 * at.burst), y + 0.3 * sin(at.clock * 1.8 + i), 3.4) * CFrame.Angles(0, 0, side * at.clock * 0.9), at.rise * (i > 2 and 0.72 or 0.95), 1, at.veil)
		end
	end
end

return form
