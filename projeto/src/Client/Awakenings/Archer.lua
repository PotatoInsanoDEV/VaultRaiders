-- "Espírito da Tempestade Verde": wings of wind, antlers of light, a gale that
-- turns around the hero with arrows and leaves riding on it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AwakeningForms = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("AwakeningForms"))
local Forge = require(script.Parent:WaitForChild("Forge"))
local Brush = require(script.Parent:WaitForChild("Brush"))

local v3 = Vector3.new
local sin, cos, rad = math.sin, math.cos, math.rad
local TAU = math.pi * 2

local form = {
	name = "Archer",
	scale = 1,
	colours = AwakeningForms.Get("Archer").Palette,
	aura = { height = 12.5, spread = 4.2, tongues = 8, width = 1.45, sway = 1.5, lean = 0.05, twist = 0.3, feet = 9, rays = 4, seed = 23 },
	ribbons = 1, -- the gale already turns around him
	drawings = {},
}

local function mirrored(draw)
	return { frames = 2, flat = true, draw = function(shape, c, k)
		shape:at(CFrame.new(), function()
			draw(shape, c)
		end, v3(k == 0 and 1 or -1, 1, 1))
	end }
end

---------------------------------------------------------------- wings: right one, rooted between the shoulders
local function arm(t) -- 0 = shoulder, 1 = wrist, 2 = tip of the hand
	if t <= 1 then
		return v3(0.3 + 2.4 * t, 2.7 * t + sin(t * math.pi) * 0.35, 0)
	end
	return v3(2.7 + 1.5 * (t - 1), 2.7 + 0.9 * (t - 1), 0)
end

-- Curved feather leaving `from` at `degrees` (0 = outwards, 90 = up).
local function feather(shape, c, from, degrees, length, width, depth, tone)
	local a = rad(degrees)
	local out, across = v3(cos(a), sin(a), 0), v3(sin(a), -cos(a), 0)
	local path = Forge.bezier({ from, from + out * length * 0.4 - across * length * 0.07, from + out * length * 0.75 + across * length * 0.02, from + out * length + across * length * 0.2 })
	shape:at(CFrame.new(0, 0, depth), function()
		Forge.twoFaced(shape, path, width, function(s)
			return math.min(1, 0.35 + s * 2.2) * (1 - s ^ 3.2)
		end, { { c.dark, add = 0.09 }, { tone == 1 and c.deep or c.main }, { tone == 1 and c.main or c.light, size = 0.66, long = 0.95 }, { tone == 3 and c.white or tone == 1 and c.light or c.white, size = tone == 3 and 0.42 or 0.16, long = 0.86 } }, 6, 0.011)
	end)
end

form.drawings.quills = mirrored(function(shape, c) -- the long ones, spread like fingers
	for i = 0, 8 do
		local t = i / 8
		feather(shape, c, arm(1 + t), -62 + 122 * t, 3.4 + sin(t * 2.6) * 1.7, 0.42, 0.3 - i * 0.07, 2)
	end
end)
form.drawings.vanes = mirrored(function(shape, c) -- between body and wrist
	for i = 0, 7 do
		local t = i / 7
		feather(shape, c, arm(0.1 + 0.95 * t), -88 + 24 * t, 2 + 1.5 * t, 0.4, 0.34 - i * 0.075, 1)
	end
end)
form.drawings.crest = mirrored(function(shape, c) -- short, white, along the leading edge
	for i = 0, 10 do
		local t = i / 10 * 1.95
		feather(shape, c, arm(t) + v3(0, 0.12, 0), t < 1 and -74 + 30 * t or -44 + (t - 1) * 88, 1.25 + 0.5 * sin(t * 1.5), 0.3, -0.36 - i * 0.012, 3)
	end
	for _, way in ipairs({ -0.55, 0.42 }) do -- bone of light
		Forge.stroke(shape, function(s)
			return arm(s * 1.95) + v3(0, 0.16, 0)
		end, function(s)
			return 0.2 * (1 - s * 0.7)
		end, 14, way, c.white)
	end
end)

form.drawings.antler = { frames = 2, draw = function(shape, c, k)
	shape:at(CFrame.new(), function()
		local beam = Forge.bezier({ v3(0, 0, 0), v3(0.75, 0.35, 0.2), v3(1.5, 0.9, 0.35), v3(1.35, 2, 0.1), v3(1.05, 2.9, -0.2) })
		local layers = { { c.dark, add = 0.07 }, { c.main, add = 0.015 }, { c.light, size = 0.72, from = 0.08, to = 0.95 }, { c.white, size = 0.5, from = 0.16, to = 0.9 } }
		local function limb(path, width, steps)
			Forge.strand(shape, { path = path, width = width, steps = steps, sides = 6, layers = layers, radius = function(s)
				return (1 - s ^ 1.8) * math.min(1, 0.7 + s)
			end })
		end
		limb(beam, 0.17, 10)
		for _, tine in ipairs({ { 0.3, 0.7, 1 }, { 0.5, 1.1, 1.05 }, { 0.72, 1.35, 0.7 } }) do
			local root = beam(tine[1])
			limb(Forge.bezier({ root, root + v3(0.45, 0.05, 0.05) * tine[3], root + v3(tine[3] * 0.75, tine[2] * 0.95, 0) }), 0.11, 6)
		end
		local root = beam(0.38)
		limb(Forge.bezier({ root, root + v3(-0.1, 0.4, -0.2), root + v3(0.05, 0.95, -0.5) }), 0.09, 6)
	end, v3(k == 0 and 1 or -1, 1, 1))
end }

---------------------------------------------------------------- the gale
form.drawings.gale = { flat = true, draw = function(shape, c)
	local thick = { { "dark", 0.08 }, { "white", 0.32 }, { "light", 0.56, 0.12 }, { "main", 0.84, 0.16 }, { "dark", 1 } }
	local thin = { { "dark", 0.2 }, { "white", 0.75 }, { "dark", 1 } }
	for i, one in ipairs({ { 0.35, 3.3, 0.55, thick }, { 1.7, 3.9, 0.95, thick }, { 3.2, 4.5, 0.7, thick }, { 0.9, 4.4, 0.2, thin }, { 2.5, 3.5, 0.18, thin }, { 4.1, 4.9, 0.24, thin } }) do
		local from = i * 137
		Forge.band(shape, c, { from = from, to = from + 170 + i % 3 * 24, width = one[3], radius = one[2], high = one[1], climb = 0.9, stripes = one[4], seed = i, steps = 34 })
	end
end }

form.drawings.arrow = { draw = function(shape, c) -- flies towards -Z
	local layers = { { c.dark, add = 0.07 }, { c.main, add = 0.015 }, { c.light, size = 0.74, from = 0.05, to = 0.97 }, { c.white, size = 0.46, from = 0.12, to = 0.94 } }
	Forge.strand(shape, { path = Forge.polyline({ v3(0, 0, 1.7), v3(0, 0, 0), v3(0, 0, -1.7) }), normal = Vector3.yAxis, width = 0.34, steps = 15, sides = 4, layers = layers, radius = function(s)
		return s < 0.7 and 0.24 or 1.05 * ((1 - s) / 0.3) ^ 0.9
	end })
	for i = 0, 2 do
		local out = CFrame.Angles(0, 0, i / 3 * TAU) * Vector3.yAxis
		Forge.strand(shape, { path = Forge.bezier({ v3(0, 0, 0.8), out * 0.4 + v3(0, 0, 1.1), out * 0.5 + v3(0, 0, 1.7), out * 0.25 + v3(0, 0, 2.5) }), normal = out, width = 0.13, steps = 6, sides = 5, layers = { { c.dark, add = 0.05 }, { c.main }, { c.white, size = 0.5 } } })
	end
end }

form.drawings.leaf = { flat = true, draw = function(shape, c)
	Forge.twoFaced(shape, Forge.bezier({ v3(0, -0.5, 0), v3(0.24, -0.1, 0), v3(-0.16, 0.3, 0), v3(0.1, 0.6, 0) }), 0.2, Forge.spindle, { { c.dark, add = 0.05 }, { c.main }, { c.light, size = 0.45 } }, 7, 0.02)
end }

function form.dress(take)
	local wings, antlers, gale, arrows, leaves = {}, {}, take("gale"), {}, {}
	for page = 1, 2 do
		wings[page] = { take("vanes"), take("quills"), take("crest") }
		antlers[page] = take("antler")
	end
	for i = 1, 4 do
		arrows[i] = take("arrow")
	end
	for i = 1, 8 do
		leaves[i] = take("leaf")
	end
	return function(at)
		local level = at.level
		local chest, skull = at.anchor("Chest"), at.anchor("Skull")
		local open = math.min(level * 1.5, 1)
		for page, side in ipairs({ 1, -1 }) do
			for i, group in ipairs(wings[page]) do
				local beat = sin(at.clock * (3 + at.walk * 3) - (i == 2 and 0.6 or 0.25)) -- the long feathers trail behind
				if chest then
					local hinge = chest * CFrame.new(side * 0.3, 0.4, 0.75) * CFrame.Angles(0.12, -side * (0.34 + beat * 0.2 + (1 - open) * 1.1), side * (0.02 + beat * (i == 2 and 0.12 or 0.07)))
					Forge.show(group, hinge, (0.6 + 0.62 * level) * open * (1 + at.grand * 0.22 - at.veil * 0.86), page, at.veil)
				end
			end
			if skull then
				Forge.show(antlers[page], skull * CFrame.new(side * 0.42, 0.55, -0.05), open * 0.92, page)
			end
		end
		local base = CFrame.new(at.floor) * at.view
		Forge.show(gale, base * CFrame.Angles(-0.16, 0, 0) * CFrame.Angles(0, -at.clock * 6.5, 0), v3(level, level * 0.9, level))
		for i, arrow in ipairs(arrows) do
			local a = i / 4 * TAU - at.clock * 2.6
			local spin = base * CFrame.new(0, 3.8, 0) * CFrame.Angles(-0.42, 0, 0.2) * CFrame.Angles(0, a, 0)
			Forge.show(arrow, spin * CFrame.new(0, 0.2 * sin(at.clock * 3 + i), -(2.6 + 2.6 * level)) * CFrame.Angles(0, -math.pi / 2, 0) * CFrame.Angles(0, 0, at.clock * 5), open * 0.95)
		end
		for i, leaf in ipairs(leaves) do
			local life = (at.clock * 0.42 + i * 0.618) % 1
			local a = i * 2.4 - at.clock * 4.4
			local r = (2.4 + 2.6 * life + i % 3 * 0.4) * level
			Forge.show(leaf, CFrame.new(at.floor + v3(sin(a) * r, 0.4 + 8.5 * life * level, cos(a) * r)) * CFrame.Angles(a * 1.3, a, i), sin(math.pi * life) ^ 0.5 * open * 1.2)
		end
	end
end

---------------------------------------------------------------- the same spirit with other wings
-- Feathers are the spikes of the element, or `e.feather`; `e.skin` = wings of skin.
local function quill(shape, c, e, from, degrees, length, width, depth, i)
	shape:at(CFrame.new(from) * CFrame.new(0, 0, depth) * CFrame.Angles(0, 0, rad(degrees - 90)), function()
		Brush.twoFaced(shape, function()
			shape:at(CFrame.new(0, 0, -0.02), function()
				(e.feather or e.ray)(shape, c, length, width, 0, i)
			end)
		end)
	end, v3(1, 1, 0.2))
end

function form.variant(e)
	local quills = mirrored(function(shape, c)
		for i = 0, 8 do
			local t = i / 8
			quill(shape, c, e, arm(1 + t), -62 + 122 * t, 3.7 + sin(t * 2.6) * 1.9, 0.44, 0.34 - i * 0.075, i)
		end
	end)
	local vanes = mirrored(function(shape, c)
		for i = 0, 6 do
			local t = i / 6
			quill(shape, c, e, arm(0.1 + 0.95 * t), -88 + 24 * t, 2.1 + 1.6 * t, 0.42, 0.36 - i * 0.075, i + 1)
		end
	end)
	local crest = mirrored(function(shape, c)
		for i = 0, 7 do
			local t = i / 7 * 1.95
			quill(shape, c, e, arm(t) + v3(0, 0.12, 0), t < 1 and -74 + 30 * t or -44 + (t - 1) * 88, 1.5 + 0.5 * sin(t * 1.5), 0.3, -0.42 - i * 0.02, i)
		end
		for _, layer in ipairs({ { 0.3, c.dark, 0 }, { 0.2, c.rim, 0.04 }, { 0.09, c.white, 0.08 } }) do
			for _, way in ipairs({ -0.62, 0.5 }) do
				Forge.stroke(shape, function(s)
					return arm(s * 1.95) + v3(0, 0.16, 0)
				end, function(s)
					return layer[1] * (1 - s * 0.7)
				end, 14, way + math.sign(way) * layer[3], layer[2])
			end
		end
	end)
	if e.skin then
		quills = mirrored(function(shape, c) -- great wing
			Brush.membrane(shape, c, { shoulder = v3(0.2, 0, 0), wrist = v3(2.9, 2.9, 0), root = v3(0.3, -1.5, 0), bone = 0.2, tips = { v3(5, 5.6, 0), v3(7.2, 3.6, 0), v3(6.6, 0.6, 0), v3(4.1, -1.3, 0) } })
		end)
		vanes = mirrored(function(shape, c) -- a smaller one under it
			shape:at(CFrame.new(0, -0.7, 0.3) * CFrame.Angles(0, 0, -0.75), function()
				Brush.membrane(shape, c, { shoulder = v3(0.1, 0, 0), wrist = v3(1.7, 1.6, 0), root = v3(0.2, -1, 0), bone = 0.13, tips = { v3(3.4, 2.9, 0), v3(4.3, 1, 0), v3(2.9, -0.8, 0) }, fill = c.dark })
			end)
		end)
		crest = mirrored(function(shape, c) -- spikes on the bone
			for i = 1, 4 do
				local at = v3(0.2, 0, 0):Lerp(v3(2.9, 2.9, 0), i / 4.4)
				e.solid(shape, c, Forge.bezier({ at, at + v3(-0.25, 0.5, 0), at + v3(-0.1, 1.1 + i * 0.14, 0) }), 0.18)
			end
		end)
	end
	return {
		quills = quills, vanes = vanes, crest = crest, leaf = e.drawings.mote,
		antler = Brush.pair(function(shape, c)
			local beam = Forge.bezier({ v3(0, 0, 0), v3(0.75, 0.35, 0.2), v3(1.5, 0.9, 0.35), v3(1.35, 2, 0.1), v3(1.05, 2.9, -0.2) })
			e.solid(shape, c, beam, 0.2)
			for _, tine in ipairs({ { 0.34, 0.8, 1 }, { 0.62, 1.2, 0.85 } }) do
				local root = beam(tine[1])
				e.solid(shape, c, Forge.bezier({ root, root + v3(0.45, 0.05, 0.05) * tine[3], root + v3(tine[3] * 0.8, tine[2], 0) }), 0.13)
			end
		end),
	}
end

return form
