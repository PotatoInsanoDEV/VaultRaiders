-- Ornaments of each skin: head, shoulders, crown and what floats behind the back.
-- They are welded to the anchors of a "HeroLook", so they move and go away with it.
--
--   Regalia.wear(look, class, skinId)   may yield the first time a skin is seen
--
-- Pieces are drawn around their own mount: the middle of the head, the top of the
-- right shoulder (mirrored for the left one), a point above the hair, the upper back.

local Heroes = script.Parent.Parent:WaitForChild("Heroes")
local MeshKit = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("MeshKit"))
local Body = require(Heroes:WaitForChild("Body"))
local Sculpt = require(script.Parent:WaitForChild("Sculpt"))

local Regalia = {}

local v3 = Vector3.new
local sin, cos, rad = math.sin, math.cos, math.rad
local BLACK = Color3.new()

local design = {} -- [skinId] = { head, shoulder, crown, back } = function(sculpture, colours); raise = studs added to back

-- Direction in the XY plane: 0 = up, positive = right.
local function out(degrees, length)
	return v3(sin(rad(degrees)), cos(rad(degrees)), 0) * (length or 1)
end

---------------------------------------------------------------- common: one small touch
function design.CopperSpark()
	return {
		head = function(s) -- copper pin with a spark, on the right side only
			for i = 0, 2 do
				s:blade({ path = { v3(0.62, 0.02 + i * 0.1, -0.1), v3(1.2, 0.05 + i * 0.22, -0.05), v3(1.62 - i * 0.14, 0.2 + i * 0.5, 0.25) }, width = 0.36, normal = v3(0.35, 0, -1), trim = 0.06 })
			end
			s:flame({ v3(0.95, 0.1, -0.18), v3(1.3, 0.3, -0.2), v3(1.12, 0.55, -0.2), v3(1.36, 0.95, -0.1) }, 0.4, v3(0.3, 0, -1))
		end,
	}
end

function design.MossDrifter()
	local function leaf(s, path, width, normal)
		s:blade({ path = path, width = width, normal = normal, core = 0.12, trim = 0.045, face = s.c.main:Lerp(s.c.glow, 0.3), coreColor = s.c.hot })
	end
	return {
		head = function(s)
			leaf(s, { v3(0.5, 0.5, 0), v3(0.9, 0.9, -0.05), v3(1.35, 0.85, 0) }, 0.5, v3(-0.2, 0.7, -0.7))
			leaf(s, { v3(0.5, 0.5, 0.1), v3(0.7, 1.1, 0.1), v3(1, 1.45, 0.2) }, 0.46, v3(0.3, 0.2, -1))
			leaf(s, { v3(0.55, 0.45, 0.1), v3(0.95, 0.5, 0.35), v3(1.3, 0.35, 0.65) }, 0.42, v3(0.3, 0.8, -0.3))
		end,
		shoulder = function(s)
			leaf(s, { v3(0, 0, 0.05), v3(0.4, 0.4, 0.05), v3(0.85, 0.2, 0.1) }, 0.5, v3(-0.3, 1, -0.4))
			leaf(s, { v3(0, 0, 0.1), v3(0.3, 0.4, 0.4), v3(0.6, 0.3, 0.75) }, 0.42, v3(0, 1, -0.1))
		end,
	}
end

function design.SlateMist()
	return {
		head = function(s)
			s:both(function() -- small swept fins
				s:blade({ path = { v3(0.64, -0.02, -0.15), v3(1.35, -0.1, 0), v3(1.85, 0.42, 0.45) }, width = 0.44, normal = v3(0.4, 0, -1), trim = 0.06 })
				s:blade({ path = { v3(0.64, -0.2, -0.05), v3(1.2, -0.35, 0.1), v3(1.58, -0.12, 0.45) }, width = 0.32, normal = v3(0.4, 0, -1), trim = 0.055 })
			end)
		end,
	}
end

---------------------------------------------------------------- rare: head and shoulders
function design.EmberSoul()
	return {
		head = function(s, c)
			s:both(function() -- burning wings at the temples
				s:blade({ path = { v3(0.6, -0.1, -0.25), v3(1.05, 0, 0), v3(1.3, 0.55, 0.4) }, width = 0.5, normal = v3(1, 0, -0.5), trim = 0.07 })
				for i = 0, 2 do
					local k = 1 - i * 0.2
					s:flame({ v3(0.7, 0.1 - i * 0.12, 0.05 + i * 0.1), v3(1.35 * k + 0.1, 0.15 - i * 0.1, 0.15 + i * 0.2), v3(1.2 * k, 0.9 - i * 0.3, 0.3 + i * 0.3), v3(1.75 * k, 1.5 - i * 0.45, 0.6 + i * 0.35) }, 0.56 - i * 0.08, v3(0.5, 0, -1))
				end
			end)
		end,
		shoulder = function(s, c)
			s:blade({ path = { v3(-0.2, 0, -0.5), v3(0.35, 0.35, -0.6), v3(0.6, 0.35, 0), v3(0.5, 0.75, 0.75) }, width = 0.5, normal = v3(-0.4, 1, 0), trim = 0.07, outline = Sculpt.Outline.leaf })
			for i = -1, 1 do
				local tall = 1.35 - math.abs(i) * 0.4
				s:flame({ v3(0.15, -0.05, i * 0.36), v3(0.6, tall * 0.35, i * 0.4), v3(0.3, tall * 0.7, i * 0.45), v3(0.75, tall, i * 0.5 + 0.15) }, 0.5, v3(0.5, 0, -1))
			end
		end,
	}
end

function design.TideCaller()
	-- webbed fin: blades fanned from one root, each with a bright rib
	local function fin(s, root, angles, lengths, sweep, width)
		local c = s.c
		for i, angle in ipairs(angles) do
			local tip = root + out(angle, lengths[i]) + v3(0, 0, sweep * lengths[i])
			s:blade({ path = { root, root:Lerp(tip, 0.5) + out(angle - 90, 0.12 * lengths[i]), tip }, width = width, normal = v3(sweep * 0.8, 0, -1), thick = 0.08, trim = 0.045, core = 0.16, coreColor = c.hot, face = c.main:Lerp(c.glow, 0.42), shade = c.main:Lerp(c.deep, 0.5), line = c.trim })
		end
	end
	return {
		head = function(s, c)
			s:both(function()
				fin(s, v3(0.6, -0.05, 0), { 22, 48, 74, 100, 126 }, { 1.7, 2.15, 2.05, 1.6, 1.1 }, 0.3, 0.62)
			end)
		end,
		shoulder = function(s, c)
			for i = 0, 2 do -- breaking waves
				local k = 1 - i * 0.22
				local z = (i - 1) * 0.42
				s:blade({ path = { v3(-0.35, -0.1, z), v3(0.3, 1.15 * k, z - 0.05), v3(1.35 * k, 1.05 * k, z), v3(1.15 * k, 0.1, z), v3(0.75 * k, 0.35, z) }, width = 0.62 * k, normal = v3(0, 0, -1), thick = 0.22, steps = 9, trim = 0.07, line = c.hot, lineGlow = true, face = c.glow:Lerp(c.main, 0.45), shade = c.main, outline = function(t)
					return math.min(1, 0.7 + t) * (1 - t) ^ 0.6
				end })
			end
		end,
	}
end

function design.RoseThorn()
	local function thorn(s, at, way, size)
		s:tube({ path = { at, at + way * size * 0.6, at + way * size + v3(0, size * 0.35, 0) }, steps = 4, sides = 6, radius = function(t)
			return size * 0.24 * (1 - t)
		end, color = function(t)
			return t > 0.6 and s.c.hot or s.c.trim
		end })
	end
	local function rose(s, at, size)
		s:at(at, function()
			s:rose(size, s.c.glow:Lerp(BLACK, 0.12), s.c.deep, s.c.second)
			for i = 0, 2 do -- leaves under the flower
				local way = out(i * 120 + 40)
				local flat = v3(way.X, 0.05, way.Y)
				s:blade({ path = { flat * size * 0.7, flat * size * 1.6 + v3(0, size * 0.1, 0), flat * size * 2.3 - v3(0, size * 0.3, 0) }, width = size * 1.1, normal = Vector3.yAxis, trim = 0.035, line = Color3.fromRGB(150, 226, 120), face = Color3.fromRGB(38, 96, 52) })
			end
		end)
	end
	return {
		head = function(s, c)
			rose(s, CFrame.new(-0.92, 0.42, -0.42) * CFrame.Angles(rad(-55), 0, rad(48)), 0.36)
			for i = 0, 11 do -- thorny vine wrapped around the brow
				local function at(k)
					local a = k / 12 * math.pi * 2
					return v3(sin(a) * 0.98, 0.3 + 0.12 * sin(a * 3) + cos(a) * 0.12, cos(a) * 0.94)
				end
				s:tube({ path = { at(i), at(i + 0.5) * v3(1.06, 1.1, 1.06), at(i + 1) }, steps = 3, sides = 6, radius = function()
					return 0.06
				end, color = function()
					return c.main:Lerp(c.trim, 0.25)
				end })
				local spot = at(i + 0.5)
				thorn(s, spot, (spot * v3(1, 0, 1)).Unit, 0.36)
			end
		end,
		shoulder = function(s, c)
			rose(s, CFrame.new(0.12, 0.05, -0.1) * CFrame.Angles(rad(-28), 0, rad(-24)), 0.44)
			for i = 0, 2 do
				s:blade({ path = { v3(0.2, 0, 0.1 + i * 0.12), v3(0.75, 0.15 + i * 0.25, 0.1 + i * 0.22), v3(1.15 - i * 0.2, 0.55 + i * 0.4, 0.2 + i * 0.3) }, width = 0.36, normal = v3(-0.3, 0.6, -0.8), trim = 0.06, outline = Sculpt.Outline.spike, burn = 0.62 })
			end
		end,
	}
end

---------------------------------------------------------------- epic: great shapes and something behind the back
function design.FrostWarden()
	return {
		head = function(s)
			s:both(function() -- crystal antlers
				s:crystal({ from = v3(0.5, 0.1, 0), to = v3(1.7, 1.9, 0.25), radius = 0.24, flat = 0.7 })
				s:crystal({ from = v3(0.55, 0, 0.05), to = v3(2, 0.75, 0.35), radius = 0.19, flat = 0.7 })
				s:crystal({ from = v3(0.55, -0.1, 0), to = v3(1.55, -0.1, 0.35), radius = 0.13, flat = 0.7 })
				s:crystal({ from = v3(0.45, 0.25, -0.1), to = v3(0.98, 1.75, -0.05), radius = 0.16, flat = 0.7 })
			end)
		end,
		shoulder = function(s, c)
			local icy = { c.white, c.hot, c.glow }
			s:crystal({ from = v3(0, -0.15, 0), to = v3(0.75, 1.75, 0.1), radius = 0.36 })
			s:crystal({ from = v3(0.1, -0.15, -0.1), to = v3(1.45, 1, -0.15), radius = 0.28, tones = icy })
			s:crystal({ from = v3(0.1, -0.2, 0.2), to = v3(1.25, 0.95, 0.85), radius = 0.24 })
			s:crystal({ from = v3(0, -0.1, -0.2), to = v3(0.35, 1.05, -0.65), radius = 0.2, tones = icy })
			s:crystal({ from = v3(0.2, -0.25, 0), to = v3(1.55, 0.2, 0.25), radius = 0.18 })
		end,
		back = function(s, c) -- broken snowflake
			for i = 0, 5 do
				local angle = i * 60
				local long = i == 3 and 1.9 or 2.5
				s:crystal({ from = out(angle, 0.75), to = out(angle, long), radius = 0.2, flat = 0.6, neck = 0.6 })
				for _, way in ipairs({ -1, 1 }) do
					s:crystal({ from = out(angle, 1.25), to = out(angle, 1.35) + out(angle + way * 55, 0.85), radius = 0.12, flat = 0.6 })
					s:crystal({ from = out(angle + way * 30, 0.9), to = out(angle + way * 30, 1.5), radius = 0.1, flat = 0.6 })
				end
			end
			s:arc({ radius = 0.92, profile = s:hoop(0.2, 0.16), segments = 30 })
		end,
	}
end

function design.StormPulse()
	return {
		head = function(s, c)
			s:both(function() -- horns of lightning
				s:bolt({ v3(0.5, 0.1, 0), v3(1.35, 0.45, 0.1), v3(1.15, 0.95, 0.12), v3(1.95, 1.35, 0.2), v3(1.7, 1.75, 0.2), v3(2.25, 2.55, 0.3) }, 0.56, v3(0, 0, -1), { line = c.ink, coreColor = c.second })
				s:bolt({ v3(0.55, -0.1, 0.1), v3(1.3, 0, 0.25), v3(1.2, 0.35, 0.3), v3(1.95, 0.5, 0.45) }, 0.38, v3(0, 0, -1), { coreColor = c.second })
			end)
		end,
		shoulder = function(s, c)
			for i = -1, 1 do
				local k = 1 - math.abs(i) * 0.25
				s:bolt({ v3(0, -0.1, i * 0.35), v3(0.75 * k, 0.45 * k, i * 0.42), v3(0.55 * k, 0.8 * k, i * 0.46), v3(1.3 * k, 1.75 * k, i * 0.65) }, 0.5, v3(0.2, 0, -1), { coreColor = c.second })
			end
			s:blade({ path = { v3(-0.3, -0.05, -0.65), v3(0.45, 0.4, -0.6), v3(0.45, 0.4, 0.6), v3(-0.3, -0.05, 0.75) }, width = 0.42, normal = v3(0.3, 1, 0), trim = 0.07 })
		end,
		back = function(s, c) -- broken ring of thunder drums
			s:arc({ radius = 2.35, from = -132, to = 132, sharp = true, segments = 32, profile = s:hoop(0.3, 0.2, { inner = c.second }) })
			for i = -2, 2 do
				local angle = i * 46
				s:at(CFrame.new(out(angle, 2.35)) * CFrame.Angles(0, 0, rad(-angle)), function()
					s:arc({ radius = 0.4, segments = 14, profile = s:hoop(0.2, 0.5, { line = c.glow, lineGlow = true, inner = c.trim }) })
					s.solid:plate(Sculpt.polygon(0.4, 12), { thick = 0.34, face = c.dark, edge = c.dark })
					s:at(CFrame.identity, function()
						s:bolt({ v3(0.12, 0.3, 0), v3(-0.12, -0.02, 0), v3(0.1, 0.04, 0), v3(-0.1, -0.32, 0) }, 0.2, v3(0, 0, -1), { thick = 0.46, outline = function(t)
							return 0.35 + sin(math.pi * t) * 0.65
						end, line = c.second, face = c.second, core = 0.3, lineGlow = true })
					end)
				end)
			end
		end,
	}
end

-- Ringed demon horn: dark, with bright grooves and a burning tip.
local function horn(s, path, radius, o)
	o = o or {}
	local c = s.c
	s:tube({ path = path, steps = 20, sides = 6, glows = o.glows or 0.72, radius = function(t)
		local groove = t < (o.glows or 0.72) and (math.floor(t * 20 + 0.01) % 4 == 0 and 1.16 or 0.96) or 1
		return radius * (1 - t) ^ 0.7 * groove
	end, color = function(t)
		if t > (o.glows or 0.72) then
			return t > 0.88 and c.white or t > 0.8 and c.hot or c.glow
		end
		return math.floor(t * 20) % 4 == 0 and (o.ring or c.trim) or c.dark:Lerp(c.main, 0.5)
	end })
end

function design.BloodEclipse()
	return {
		raise = 1.5, -- a full disc: keep it above the head seen from behind
		head = function(s, c)
			s:both(function()
				horn(s, { v3(0.5, 0.05, -0.1), v3(1.75, 0, 0), v3(2.05, 1.1, -0.1), v3(1.35, 2.15, -0.35) }, 0.32)
				horn(s, { v3(0.55, -0.15, 0.05), v3(1.2, -0.35, 0.15), v3(1.6, -0.05, 0.1), v3(1.55, 0.35, 0) }, 0.16)
			end)
		end,
		shoulder = function(s, c)
			for i = 0, 2 do -- scythes
				local k = 1 - i * 0.2
				s:blade({ path = { v3(-0.1, -0.05, -0.35 + i * 0.36), v3(1.1 * k, 0.1, -0.4 + i * 0.4), v3(1.55 * k, 0.9 * k, -0.3 + i * 0.45), v3(1.05 * k, 1.9 * k, -0.1 + i * 0.5) }, width = 0.6 * k, normal = v3(0, 0, -1), thick = 0.2, trim = 0.08, line = c.glow, lineGlow = true, steps = 7, outline = Sculpt.Outline.spike, burn = 0.8 })
			end
		end,
		back = function(s, c) -- black sun
			s.glow:plate(Sculpt.polygon(1.34, 24), { thick = 0.16, face = c.ink, edge = c.ink })
			s:arc({ radius = 1.4, segments = 32, profile = { { -0.1, -0.13, c.white, true }, { -0.1, 0.13, c.white, true }, { 0.02, 0.14, c.hot, true }, { 0.14, 0, c.glow, true }, { 0.02, -0.14, c.hot, true } } })
			for i = 0, 15 do -- corona blown to one side
				local angle = i * 22.5
				local long = (i % 2 == 0 and 1.15 or 0.65) * (i == 8 and 0.4 or 1)
				s:blade({ path = { out(angle, 1.36), out(angle + 8, 1.4 + long * 0.55), out(angle + 24, 1.4 + long) }, width = i % 2 == 0 and 0.5 or 0.34, outline = Sculpt.Outline.spike, trim = 0.07, line = c.glow, lineGlow = true, face = c.ink, shade = c.dark, steps = 6 })
			end
		end,
	}
end

---------------------------------------------------------------- legendary
function design.AstralNova()
	return {
		head = function(s, c)
			local teal = { c.white, c.second, c.second:Lerp(BLACK, 0.45) }
			s:both(function() -- crystal ears and a star on the brow side
				s:crystal({ from = v3(0.5, 0.05, 0.05), to = v3(1.75, 1.7, 0.45), radius = 0.23, flat = 0.55 })
				s:crystal({ from = v3(0.55, -0.05, 0.1), to = v3(1.85, 0.65, 0.6), radius = 0.17, flat = 0.55, tones = teal })
				s:crystal({ from = v3(0.45, 0.2, 0), to = v3(1.05, 1.75, 0.2), radius = 0.15, flat = 0.55, tones = teal })
				s:at(CFrame.new(0.86, 0.12, -0.36) * CFrame.Angles(0, rad(-50), 0), function()
					s:star(0.44, { edge = c.second })
				end)
			end)
		end,
		shoulder = function(s, c) -- a small sun held in crossed orbits
			s:at(CFrame.new(0.3, 0.62, 0) * CFrame.Angles(0, rad(-20), rad(-18)), function()
				s:star(0.62, { edge = c.second })
				for i, turn in ipairs({ CFrame.Angles(0, 0, rad(32)) * CFrame.Angles(rad(72), 0, 0), CFrame.Angles(0, 0, rad(-38)) * CFrame.Angles(rad(72), 0, 0) }) do
					s:at(turn, function()
						s:arc({ radius = 0.78, segments = 20, profile = s:hoop(0.13, 0.1, { inner = i == 1 and c.glow or c.second }) })
					end)
				end
			end)
			s:crystal({ from = v3(0.1, -0.15, 0.15), to = v3(1.5, 0.45, 0.35), radius = 0.22 })
			s:crystal({ from = v3(0.1, -0.15, -0.15), to = v3(1.35, 0.15, -0.35), radius = 0.17 })
		end,
		back = function(s, c) -- star map halo
			s:arc({ radius = 2.1, segments = 40, profile = s:hoop(0.2, 0.14, { inner = c.second }) })
			s:arc({ radius = 1.72, from = -150, to = 40, segments = 22, sharp = true, profile = s:hoop(0.16, 0.1, { line = c.second, lineGlow = true }) })
			for i = 0, 7 do
				s:at(CFrame.new(out(i * 45, 2.1)) * CFrame.Angles(0, 0, rad(-i * 45)), function()
					s:star(i % 2 == 0 and 0.72 or 0.4, { edge = i % 2 == 0 and c.glow or c.second })
				end)
			end
		end,
	}
end

function design.Sunforged()
	return {
		head = function(s, c)
			s:both(function() -- laurel of golden flames
				for i = 0, 3 do
					local k = 1 - i * 0.13
					s:blade({ path = { v3(0.62, 0.28 - i * 0.17, -0.42 + i * 0.2), v3(1.15 * k + 0.1, 0.5 - i * 0.2, -0.25 + i * 0.28), v3(1.5 * k + 0.1, 1.25 - i * 0.36, 0.25 + i * 0.3) }, width = 0.46, normal = v3(1, 0, -0.7), trim = 0.055, face = c.gold, shade = c.bronze, burn = 0.66 })
				end
			end)
		end,
		shoulder = function(s, c)
			for i = 0, 4 do -- golden feathers opening over the arm
				local spread = (i - 2) * 0.32
				s:blade({ path = { v3(-0.15, 0.02, spread * 0.5), v3(0.6, 0.62 - math.abs(spread) * 0.3, spread), v3(1.45 - math.abs(spread) * 0.5, 0.72 - math.abs(spread) * 0.5, spread * 1.7) }, width = 0.5, normal = v3(-0.4, 1, spread * 0.4), outline = Sculpt.Outline.feather, trim = 0.06, thick = 0.16, face = c.gold, shade = c.bronze, burn = 0.74, core = 0.12 })
			end
			s:at(CFrame.new(0.14, 0.2, -0.5) * CFrame.Angles(rad(28), rad(-24), 0), function()
				s.solid:plate(MeshKit.starOutline(10, 0.52, 0.34), { thick = 0.12, trim = 0.04, face = c.main, edge = c.trim, border = c.trim })
				s.glow:plate(Sculpt.polygon(0.24, 4), { thick = 0.22, bevel = 0.05, face = c.white, edge = c.hot })
			end)
		end,
		back = function(s, c) -- sun wheel
			s:arc({ radius = 1.75, segments = 38, profile = s:hoop(0.34, 0.2, { body = c.gold, inner = c.hot }) })
			for i = 0, 19 do
				local angle, long = i * 18, i % 2 == 0 and 1.25 or 0.72
				if i ~= 10 then
					if i % 2 == 0 then
						s:blade({ path = { out(angle, 1.98), out(angle, 1.98 + long / 2), out(angle, 1.98 + long) }, width = 0.42, trim = 0.06, face = c.gold, shade = c.bronze, steps = 4 })
					else
						s:flame({ out(angle, 1.95), out(angle - 5, 2.2), out(angle + 6, 2.45), out(angle, 1.95 + long * 1.3) }, 0.32)
					end
				end
			end
		end,
	}
end

---------------------------------------------------------------- mythic
function design.StarEater()
	return {
		raise = 1.7,
		head = function(s, c)
			s:both(function()
				horn(s, { v3(0.45, 0.15, -0.15), v3(1.7, 0.15, 0.1), v3(2.35, 1.3, 0.2), v3(1.75, 2.75, -0.35) }, 0.34, { ring = c.second })
				horn(s, { v3(0.5, -0.05, 0.05), v3(1.4, -0.25, 0.3), v3(2.05, 0.2, 0.45), v3(2.15, 0.95, 0.35) }, 0.2, { ring = c.second })
			end)
		end,
		shoulder = function(s, c)
			for i = 0, 3 do -- claws closing over a captive star
				local a = i / 4 * math.pi * 2 + 0.6
				local way = v3(sin(a), 0, cos(a))
				s:blade({ path = { v3(0.2, -0.1, 0) + way * 0.3, v3(0.45, 0.2, 0) + way * 0.85, v3(0.6, 0.9, 0) + way * 0.75, v3(0.7, 1.3, 0) + way * 0.16 }, width = 0.38, normal = way, thick = 0.18, trim = 0.065, line = c.second, outline = Sculpt.Outline.spike, steps = 6 })
			end
			s:at(CFrame.new(0.55, 0.66, 0) * CFrame.Angles(0, rad(-20), 0), function()
				s:star(0.5, { edge = c.second })
				s:at(CFrame.Angles(0, rad(90), 0), function()
					s:star(0.5, { edge = c.second })
				end)
			end)
		end,
		back = function(s, c) -- black hole with its burning disc
			s.glow:plate(Sculpt.polygon(1.22, 24), { thick = 0.2, bevel = 0.05, face = c.ink, edge = c.ink })
			s:arc({ radius = 1.3, segments = 32, profile = { { -0.12, -0.17, c.white, true }, { -0.12, 0.17, c.white, true }, { 0.04, 0.16, c.second, true }, { 0.2, 0, c.glow, true }, { 0.04, -0.16, c.second, true } } })
			s:at(CFrame.Angles(rad(20), rad(-14), 0), function()
				s:arc({ radius = 2.1, segments = 40, profile = { { -0.62, 0, c.white, true }, { -0.4, 0.05, c.second, true }, { 0.05, 0.06, c.glow, true }, { 0.4, 0, c.deep, true }, { 0.05, -0.06, c.glow, true }, { -0.4, -0.05, c.second, true } } })
			end)
			for i = 0, 5 do
				local angle = i * 60 + 30
				s:blade({ path = { out(angle, 1.62), out(angle + 6, 2.1), out(angle + 20, 2.7) }, width = 0.42, outline = Sculpt.Outline.spike, trim = 0.07, line = c.second, face = c.ink, steps = 6 })
			end
		end,
	}
end

function design.ThunderKing()
	return {
		head = function(s, c)
			s:both(function()
				s:bolt({ v3(0.5, 0, 0), v3(1.45, 0.25, 0.1), v3(1.25, 0.8, 0.12), v3(2.15, 1.1, 0.2), v3(1.9, 1.6, 0.2), v3(2.7, 2.5, 0.3) }, 0.62, v3(0, 0, -1), { line = c.trim, face = c.glow })
				s:bolt({ v3(0.55, -0.2, 0.1), v3(1.4, -0.25, 0.25), v3(1.3, 0.1, 0.3), v3(2.15, 0.2, 0.45) }, 0.4, v3(0, 0, -1), { line = c.trim })
			end)
		end,
		crown = function(s, c) -- floating crown of bolts
			s:at(CFrame.Angles(rad(90), 0, 0), function()
				s:arc({ radius = 0.86, segments = 28, profile = { { -0.1, -0.2, c.dark }, { -0.1, 0.2, c.dark }, { 0.06, 0.24, c.trim }, { 0.12, 0.16, c.main }, { 0.12, -0.04, c.glow, true }, { 0.12, -0.16, c.trim }, { 0.06, -0.24, c.trim } } })
			end)
			for i = 0, 7 do
				local a = i / 8 * math.pi * 2
				local way, side = v3(sin(a), 0, -cos(a)), v3(cos(a), 0, sin(a))
				local tall = i == 0 and 1.7 or i % 2 == 0 and 1.25 or 0.8
				local foot = way * 0.86 + v3(0, 0.12, 0)
				s:bolt({ foot, foot + side * 0.16 + v3(0, tall * 0.42, 0) + way * 0.08, foot - side * 0.1 + v3(0, tall * 0.5, 0) + way * 0.12, foot + way * 0.28 + v3(0, tall, 0) }, 0.5, way, { trim = 0.09, core = 0.45 })
			end
		end,
		shoulder = function(s, c)
			for i = 0, 1 do -- stacked plates
				local k = 1 - i * 0.24
				s:blade({ path = { v3(-0.4, -0.05 + i * 0.22, -0.8 * k), v3(0.7 * k, 0.55 + i * 0.35, -0.85 * k), v3(0.7 * k, 0.55 + i * 0.35, 0.85 * k), v3(-0.4, -0.05 + i * 0.22, 0.9 * k) }, width = 0.62, normal = v3(0.4, 1, 0), trim = 0.08, thick = 0.18, line = c.second, core = 0.2, coreColor = c.glow })
			end
			for i = -1, 1 do
				local k = 1 - math.abs(i) * 0.22
				s:bolt({ v3(0.1, 0.1, i * 0.3), v3(1.05 * k, 0.55 * k, i * 0.42), v3(0.8 * k, 1.05 * k, i * 0.48), v3(1.9 * k, 2.15 * k, i * 0.8) }, 0.6, v3(0.2, 0, -1), { line = c.trim })
			end
		end,
	}
end

---------------------------------------------------------------- where each class wears them
-- hero space of Body: { mount CFrame, size }; `width` is the class's body width
local FIT = {
	Warrior = { width = 1, head = { CFrame.new(0, 5.95, 0.04), 1 }, shoulder = { v3(1.2, 5.02, 0.02), 1 }, crown = { CFrame.new(0, 8.35, 0.15), 1 }, back = { CFrame.new(0, 6.1, 1.5), 1 } },
	Mage = { width = 0.92, head = { CFrame.new(0, 6.3, 0.1) * CFrame.Angles(rad(11), 0, rad(-7)) * CFrame.new(0, 0.42, 0), 1.02 }, shoulder = { v3(1.12, 5, 0.02), 0.88 }, crown = { CFrame.new(0.3, 9.45, 0.5) * CFrame.Angles(rad(11), 0, rad(-7)), 1.05 }, back = { CFrame.new(0, 5.6, 1.6), 1 } },
	Archer = { width = 0.94, head = { CFrame.new(0, 5.98, 0), 0.96 }, shoulder = { v3(1.12, 5.12, 0), 0.9 }, crown = { CFrame.new(0, 7.75, -0.1), 0.92 }, back = { CFrame.new(0, 6, 1.7), 1 } },
	Tank = { width = 1.24, head = { CFrame.new(0, 5.95, 0.04), 1.05 }, shoulder = { v3(1.72, 5.26, 0), 1.16 }, crown = { CFrame.new(0, 7.75, 0.1), 1.02 }, back = { CFrame.new(0, 6, 1.5), 1.08 } },
}

-- Where each anchor of the rig sits at rest, in the space Body draws in.
function Regalia.rest(limb, class)
	if limb == "Skull" then
		return Body.Points.head
	elseif limb == "Chest" then
		return v3(0, 4.1, 0)
	end
	return v3((limb == "RArm" and 1.08 or -1.08) * FIT[class].width, 3.8, 0)
end

-- Fixes a sculpted part to `anchor`, its drawing origin at `offset`, resized by `size`.
function Regalia.weld(anchor, part, offset, size)
	MeshKit.scale(part, size)
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.Massless = false, false, false, false, true
	part:PivotTo(anchor.CFrame * offset)
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1, weld.C0 = anchor, part, anchor.CFrame:ToObjectSpace(part.CFrame)
	weld.Parent = part
end

local designs = {}
function Regalia.wear(look, class, skinId)
	if not design[skinId] then
		return
	end
	designs[skinId] = designs[skinId] or design[skinId]()
	local pieces, fit = designs[skinId], FIT[class]
	local scale = Body.Height[class] / 6.5
	local function put(name, key, limb, group, mount, size, draw)
		for _, part in ipairs(Sculpt.parts(skinId .. "/" .. key, skinId, draw or pieces[name])) do
			if not look:FindFirstChild(limb) then -- the hero left while the meshes were made
				return
			end
			Regalia.weld(look[limb], part, mount.Rotation + (mount.Position - Regalia.rest(limb, class)) * scale, scale * size)
			part.Parent = look:FindFirstChild(group) or look
		end
	end
	if pieces.head then
		put("head", "head", "Skull", "Head", fit.head[1], fit.head[2])
	end
	if pieces.crown then
		put("crown", "crown", "Skull", "Head", fit.crown[1], fit.crown[2])
	end
	if pieces.back then
		put("back", "back", "Chest", "CapeCloth", fit.back[1] + v3(0, pieces.raise or 0, 0), fit.back[2] * (pieces.raise and 0.85 or 1))
	end
	if pieces.shoulder then
		local at, size = fit.shoulder[1], fit.shoulder[2]
		put("shoulder", "shoulderR", "RArm", "RightArm", CFrame.new(at), size)
		put("shoulder", "shoulderL", "LArm", "LeftArm", CFrame.new(at * v3(-1, 1, 1)), size, function(s, c)
			s:at(CFrame.identity, function()
				pieces.shoulder(s, c)
			end, v3(-1, 1, 1))
		end)
	end
end

return Regalia
