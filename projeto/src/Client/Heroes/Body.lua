-- Assembles hero bodies out of smooth meshes on a jointed rig that
-- Client/HeroAnimator moves (see Heroes/Motion). Arms and legs are drawn whole and
-- cut at the elbow and knee here. Each class module only draws; coordinates are the
-- whole hero's: feet at y = 0, about 6.5 high, facing -Z, right hand on +X.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local MeshKit = require(Modules:WaitForChild("MeshKit"))
local PaintKit = require(Modules:WaitForChild("PaintKit"))
local Palettes = require(script.Parent:WaitForChild("Palettes"))

local Body = {}

local v3, v2 = Vector3.new, Vector2.new
local INK = Color3.fromRGB(20, 10, 26)

Body.Height = { Warrior = 6.7, Mage = 6.5, Archer = 6.5, Tank = 7.3 }
Body.Width = { Warrior = 1, Mage = 0.92, Archer = 0.94, Tank = 1.24 } -- Heroes/Folk adds the townsfolk
local WIDTH = Body.Width
-- joints and holding points, in the same space the classes draw in
Body.Points = { hip = v3(0.43, 3, 0), shoulder = v3(0.98, 4.6, 0), neck = v3(0, 4.95, 0), head = v3(0, 5.72, 0), hand = v3(1.14, 2.5, 0), elbow = v3(1.1, 3.7, 0), knee = v3(0.43, 1.6, 0.03), cape = v3(0, 4.8, 0.46) }
local P = Body.Points

local LIMBS = { "Chest", "Skull", "RArm", "LArm", "RForearm", "LForearm", "RLeg", "LLeg", "RShin", "LShin" }
local GROUP = { Skull = "Head", RArm = "RightArm", LArm = "LeftArm", RForearm = "RightArm", LForearm = "LeftArm", Chest = "Torso", RLeg = "Legs", LLeg = "Legs", RShin = "Legs", LShin = "Legs" }
local LOWER = { RArm = "RForearm", LArm = "LForearm", RLeg = "RShin", LLeg = "LShin" } -- what each limb is cut into

---------------------------------------------------------------- drawing tools handed to the classes
-- h.solid[limb] / h.glow[limb]  shapes (MeshKit) to draw on; glow is neon
-- h.c palette, h.w body width factor, h.oneSided = true leaves out the backs of plates
local Tools = {}
Tools.__index = Tools

-- Runs draw(side, arm, leg) for the right (1) and the left (-1).
function Tools:sides(draw)
	draw(1, "RArm", "RLeg")
	draw(-1, "LArm", "LLeg")
end

-- Bevelled armour plate with a trim line. `outline` is a Vector2 list seen from
-- the front of the plate (x to the plate's right... y up); `at` puts it in place,
-- its -Z looking outwards. Options: thick, trim (line width), curve (radius it
-- wraps around, 0 = flat), face / edge / line colours, neon = true to make the
-- line glow.
function Tools:plate(limb, outline, at, o)
	o = o or {}
	local c = self.c
	local radius = o.curve
	self.solid[limb]:at(at, function(shape)
		local first = #self.glow[limb].points + 1
		shape:plate(outline, {
			thick = o.thick or 0.14, bevel = o.bevel or 0.03, trim = o.trim or 0.05,
			face = o.face or c.main, edge = o.edge or c.light, border = o.neon and (o.line or c.glow) or o.line or c.trim,
			borderTo = o.neon and self.glow[limb] or nil, oneSided = self.oneSided and not o.both,
			map = function(p)
				-- drawn facing +Z: turn it around, then wrap it
				local x, y, z = -p.X, p.Y, -p.Z
				if radius and radius > 0 then
					local a = x / radius
					return v3(math.sin(a) * (radius - z), y, radius - math.cos(a) * (radius - z))
				end
				return v3(x, y, z)
			end,
		})
		local glow = self.glow[limb]
		for i = first, #glow.points do
			glow.points[i] = at * glow.points[i]
		end
	end)
end

-- Rounded stack of rings, see MeshKit loft. Rings: { y, w, d, x, z, r, color }.
function Tools:loft(limb, rings, options)
	(options and options.neon and self.glow or self.solid)[limb]:loft(rings, options)
end

function Tools:lock(limb, options)
	(options.neon and self.glow or self.solid)[limb]:lock(options)
end

-- Glowing cut gem set in trim metal.
function Tools:gem(limb, at, size)
	local c = self.c
	local outline = { v2(0, 1), v2(0.7, 0), v2(0, -1), v2(-0.7, 0) }
	local big, small = {}, {}
	for i, p in ipairs(outline) do
		big[i], small[i] = p * size, p * size * 0.62
	end
	self:plate(limb, big, at, { thick = size * 0.5, trim = 0, face = c.trim, edge = c.trim })
	self.glow[limb]:at(at, function(shape)
		shape:plate(small, { thick = size * 0.75, bevel = size * 0.2, face = c.glow, edge = c.glowLight })
	end)
end

---------------------------------------------------------------- shared anatomy
-- Slim, slightly blocky body: suit only. Classes put clothes and armour on it.
function Tools:suit()
	local c, w = self.c, self.w
	self:sides(function(side, arm, leg)
		local x, ax = P.hip.X * side * w, 1.08 * side * w
		self:loft(leg, {
			{ y = 0.5, w = 0.56 * w, d = 0.6 * w, x = x, color = c.under }, { y = 1.3, w = 0.66 * w, d = 0.72 * w, x = x, z = 0.03, color = c.under },
			{ y = 1.75, w = 0.6 * w, d = 0.64 * w, x = x, z = -0.02, color = c.under }, { y = 2.5, w = 0.74 * w, d = 0.78 * w, x = x, color = c.under },
			{ y = 3.15, w = 0.72 * w, d = 0.8 * w, x = x * 0.92, color = c.under },
		})
		self:loft(arm, {
			{ y = 2.75, w = 0.4 * w, d = 0.44 * w, x = ax * 1.04, color = c.under }, { y = 3.3, w = 0.52 * w, d = 0.56 * w, x = ax * 1.03, color = c.under },
			{ y = 3.75, w = 0.48 * w, d = 0.52 * w, x = ax, color = c.under }, { y = 4.35, w = 0.6 * w, d = 0.64 * w, x = ax * 0.97, color = c.under },
			{ y = 4.75, w = 0.56 * w, d = 0.6 * w, x = ax * 0.93, color = c.under }, { y = 4.92, w = 0.3 * w, d = 0.36 * w, x = ax * 0.88, color = c.under },
		})
		self:fist(side, arm, ax * 1.05, c.dark)
	end)
	self:loft("Chest", {
		{ y = 2.86, w = 0.9 * w, d = 0.6 * w, color = c.under }, { y = 3.1, w = 1.24 * w, d = 0.8 * w, color = c.under }, { y = 3.55, w = 1.04 * w, d = 0.7 * w, color = c.under },
		{ y = 4.15, w = 1.42 * w, d = 0.84 * w, z = -0.02, color = c.under }, { y = 4.6, w = 1.6 * w, d = 0.86 * w, color = c.under }, { y = 4.88, w = 1.2 * w, d = 0.66 * w, color = c.under },
		{ y = 4.98, w = 0.5, d = 0.5, color = c.skin }, { y = 5.3, w = 0.46, d = 0.46, r = 1, color = c.skin },
	}, { segments = 24 })
end

function Tools:fist(side, arm, x, color)
	local shade = color:Lerp(Color3.new(1, 1, 1), 0.12)
	self:loft(arm, {
		{ y = 2.3, w = 0.36, d = 0.42, x = x, r = 0.3, color = color }, { y = 2.38, w = 0.44, d = 0.52, x = x, r = 0.3, color = color },
		{ y = 2.66, w = 0.44, d = 0.52, x = x, r = 0.35, color = shade }, { y = 2.8, w = 0.34, d = 0.38, x = x, r = 0.6, color = color },
	}, { segments = 14 })
	for finger = 0, 3 do
		local z = (finger - 1.5) * 0.125
		self:loft(arm, {
			{ y = 2.3, w = 0.2, d = 0.1, x = x - side * 0.14, z = z, color = color }, { y = 2.4, w = 0.24, d = 0.115, x = x - side * 0.17, z = z, color = shade },
			{ y = 2.52, w = 0.2, d = 0.1, x = x - side * 0.15, z = z, color = color },
		}, { segments = 8 })
	end
	self:lock(arm, { path = { v3(x - side * 0.08, 2.7, -0.2), v3(x - side * 0.2, 2.62, -0.36), v3(x - side * 0.28, 2.46, -0.24) }, width = 0.17, thick = 0.17, round = true, root = shade, tip = color, taper = 3, normal = v3(0, 0, -1) })
end

-- Boot with a foot. top = height of its cuff.
function Tools:boot(leg, x, top, o)
	o = o or {}
	local c, w = self.c, self.w
	local main, sole = o.color or c.main, o.sole or c.dark
	self:loft(leg, {
		{ y = 0, w = 0.7 * w, d = 1.3, x = x, z = -0.24, r = 0.45, color = sole }, { y = 0.13, w = 0.78 * w, d = 1.4, x = x, z = -0.25, r = 0.45, color = sole },
		{ y = 0.15, w = 0.72 * w, d = 1.32, x = x, z = -0.23, r = 0.5, color = main }, { y = 0.42, w = 0.72 * w, d = 1.14, x = x, z = -0.15, r = 0.55, color = main },
		{ y = 0.62, w = 0.62 * w, d = 0.82, x = x, z = -0.02, color = main }, { y = 0.84, w = 0.6 * w, d = 0.66 * w, x = x, z = 0.03, color = main }, { y = 0.6 * top + 0.32, w = 0.72 * w, d = 0.78 * w, x = x, z = 0.05, color = main },
		{ y = top - 0.12, w = 0.78 * w, d = 0.84 * w, x = x, color = o.cuff or main }, { y = top, w = 0.84 * w, d = 0.9 * w, x = x, color = o.line or c.trim },
		{ y = top + 0.07, w = 0.8 * w, d = 0.86 * w, x = x, color = o.line or c.trim }, { y = top + 0.03, w = 0.7 * w, d = 0.76 * w, x = x, color = c.dark },
	}, { segments = 22, top = false })
end

---------------------------------------------------------------- head
-- o = { brow = degrees (+ = fierce), mouth = "smile" | "firm" | "open", lash = 1 }
local function paintFace(c, o)
	local dark = INK
	return function(canvas)
		local soft = c.skin:Lerp(Color3.fromRGB(226, 110, 110), 0.5)
		if not o.bald then -- painted hairline, so no skin shows between the locks
			canvas:fill(0, 0, 511, 80, function(x, y)
				return y - 52 - 26 * math.clamp((math.abs(x - 256) - 70) / 60, 0, 1)
			end, c.hairShade)
		end
		canvas:ellipse(256, 92, 74, 26, c.skin:Lerp(Color3.fromRGB(150, 70, 90), 0.6), 0.45, 0, 26) -- shadow under the fringe
		for _, side in ipairs({ -1, 1 }) do
			local x, y = 256 + side * 37, 146
			canvas:ellipse(256 + side * 56, 184, 16, 7, soft, 0.5, 0, 9) -- blush
			-- white of the eye, iris with a gradient, pupil and lights
			local white = PaintKit.curve({ v2(x - side * 21, y - 6), v2(x - side * 12, y - 25), v2(x + side * 6, y - 29), v2(x + side * 22, y - 17), v2(x + side * 20, y + 8), v2(x + side * 6, y + 25), v2(x - side * 12, y + 23), v2(x - side * 21, y - 6) }, 6)
			canvas:polygon(white, Color3.fromRGB(250, 248, 255))
			local ix = x - side * 1
			canvas:ellipse(ix, y - 1, 16.5, 25, dark)
			canvas:ellipse(ix, y, 14.5, 23, function(_, py)
				return c.eye:Lerp(c.eyeLight, math.clamp((py - (y - 14)) / 36, 0, 1))
			end)
			canvas:ellipse(ix, y - 3, 6, 11, c.eye:Lerp(dark, 0.75))
			canvas:ellipse(ix, y + 14, 8, 5, c.eyeLight:Lerp(Color3.new(1, 1, 1), 0.5), 0.8, 0, 3)
			canvas:ellipse(ix - 6, y - 13, 5.5, 7.5, Color3.new(1, 1, 1))
			canvas:ellipse(ix + 7, y + 8, 2.6, 3.4, Color3.new(1, 1, 1), 0.9)
			canvas:ellipse(x, y - 28, 24, 9, dark, 0.35, side * 6, 8) -- shadow of the lid
			-- upper lid, flick and lower lid
			canvas:stroke(PaintKit.curve({ v2(x - side * 23, y - 6), v2(x - side * 13, y - 25), v2(x + side * 6, y - 30), v2(x + side * 23, y - 19), v2(x + side * 31, y - 14) }), function(t)
				return 3 + 7 * math.sin(math.min(t * 1.25, 1) * 2.2)
			end, dark)
			canvas:stroke({ v2(x + side * 20, y - 14), v2(x + side * 29, y - 3) }, function(t)
				return 6 * (1 - t)
			end, dark)
			canvas:stroke(PaintKit.curve({ v2(x - side * 9, y + 25), v2(x + side * 6, y + 27), v2(x + side * 18, y + 15) }), 2.2, c.skin:Lerp(dark, 0.65))
			-- brow
			local tilt = math.tan(math.rad(o.brow or 10))
			canvas:stroke(PaintKit.curve({ v2(x - side * 22, y - 40 + 22 * tilt), v2(x, y - 47), v2(x + side * 26, y - 42 - 22 * tilt) }), function(t)
				return 8.5 - 6 * t
			end, c.hairShade:Lerp(dark, 0.35))
		end
		canvas:stroke({ v2(255, 176), v2(259, 181) }, 2.5, c.skin:Lerp(Color3.fromRGB(150, 60, 50), 0.5)) -- nose
		local lip = Color3.fromRGB(120, 44, 48)
		if o.mouth == "open" then
			canvas:polygon(PaintKit.curve({ v2(240, 196), v2(256, 199), v2(273, 195), v2(265, 210), v2(250, 210), v2(240, 196) }), lip)
			canvas:polygon({ v2(243, 197), v2(256, 200), v2(270, 196), v2(268, 200), v2(256, 203), v2(245, 201) }, Color3.new(1, 1, 1))
		elseif o.mouth == "firm" then
			canvas:stroke(PaintKit.curve({ v2(243, 202), v2(256, 199), v2(270, 201) }), 3, lip)
		else
			canvas:stroke(PaintKit.curve({ v2(242, 198), v2(255, 203), v2(272, 195) }), function(t)
				return 2.5 + 1.5 * t
			end, lip)
		end
	end
end

-- Head with a painted anime face.
function Tools:face(o)
	local c = self.c
	self.head = function(key)
		local head = MeshKit.part("Head", function(shape)
			local y = P.head.Y
			local function ring(dy, width, depth, z, r)
				return { y = y + dy, w = width, d = depth, z = z, r = r }
			end
			shape:loft({
				ring(-0.7, 0.34, 0.3, -0.24, 1), ring(-0.66, 0.6, 0.62, -0.18, 0.9), ring(-0.52, 0.98, 1, -0.06, 0.7), ring(-0.3, 1.26, 1.2, 0, 0.6), ring(0, 1.36, 1.28, 0, 0.55),
				ring(0.3, 1.34, 1.28, 0.02, 0.6), ring(0.56, 1.12, 1.1, 0.03, 0.75), ring(0.7, 0.7, 0.7, 0.03, 1), ring(0.74, 0.1, 0.1, 0.03, 1),
			}, { segments = 32 })
		end, { crease = 80 })
		head.TextureContent = PaintKit.texture("face" .. key, 512, 256, c.skin, paintFace(c, o))
		return head
	end
	self:sides(function(side) -- ears
		if not o.noEars then
			self:lock("Skull", { path = { v3(side * 0.62, 5.62, 0.06), v3(side * 0.8, 5.72, 0.1), v3(side * (o.elf and 1.5 or 0.84), o.elf and 6.12 or 5.94, 0.2) }, width = 0.3, thick = 0.12, root = c.skin, tip = c.skin, shade = c.skin:Lerp(Color3.fromRGB(170, 70, 70), 0.35), normal = v3(side * 0.3, 0, -1) })
		end
	end)
end

-- Point on the scalp. yaw: 0 = front, 90 = the hero's right; rise: 0 = brow level, 90 = crown.
function Body.scalp(yaw, rise, out)
	local a, b = math.rad(yaw), math.rad(rise)
	local dir = v3(math.sin(a) * math.cos(b), math.sin(b), -math.cos(a) * math.cos(b))
	return v3(0, 5.9, 0.04) + dir * v3(0.72, 0.66, 0.7) * (out or 1), dir
end

-- Smooth cap under the locks so no skin shows between them.
function Tools:scalp()
	local c = self.c
	self:loft("Skull", {
		{ y = 5.3, w = 1.1, d = 0.5, z = 0.42, r = 0.8, color = c.hairShade }, { y = 5.6, w = 1.42, d = 0.86, z = 0.28, r = 0.8, color = c.hairShade },
		{ y = 6.0, w = 1.48, d = 1.06, z = 0.2, r = 0.8, color = c.hairShade }, { y = 6.2, w = 1.42, d = 1.16, z = 0.12, r = 0.85, color = c.hairShade },
		{ y = 6.4, w = 1.2, d = 1.1, z = 0.08, r = 0.9, color = c.hairShade }, { y = 6.52, w = 0.7, d = 0.7, z = 0.08, r = 1, color = c.hairShade }, { y = 6.55, w = 0.2, d = 0.2, z = 0.08, r = 1, color = c.hairShade },
	}, { segments = 24 })
end

-- One lock rooted on the scalp. o = { yaw, rise, dir = Vector3 (where it flows),
-- length, width, droop = 0.3 (how far the end bends down; negative = up), curl = sideways bend }
function Tools:hair(o)
	local c = self.c
	local from, outward = Body.scalp(o.yaw, o.rise, 0.82)
	local dir = o.dir.Unit
	local side = dir:Cross(Vector3.yAxis)
	side = side.Magnitude > 0.01 and side.Unit or Vector3.xAxis
	local length = o.length
	local bend = v3(0, -(o.droop or 0.3) * length, 0) + side * (o.curl or 0) * length
	self:lock("Skull", {
		path = { from, from + (outward * 0.45 + dir * 0.55) * length * 0.36, from + dir * length * 0.72 + bend * 0.3, from + dir * length + bend },
		width = o.width, thick = o.thick or o.width * 0.42, normal = outward, steps = o.steps or 7, taper = o.taper or 1.15, start = 0.75,
		root = o.root or c.hair:Lerp(c.hairShade, 0.45), tip = o.tip or c.hairTip, shade = c.hairShade,
	})
end

---------------------------------------------------------------- assembly
local function plain(part)
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.Massless = false, false, false, false, true
	return part
end

local function ghost(model, name, cf)
	local part = plain(Instance.new("Part"))
	part.Name = name
	part.Size = Vector3.one * 0.2
	part.Transparency = 1
	part.CastShadow = false
	part.CFrame = cf
	part.Parent = model
	return part
end

local function weld(a, b)
	local joint = Instance.new("Weld")
	joint.Part0, joint.Part1 = a, b
	joint.C0 = a.CFrame:ToObjectSpace(b.CFrame)
	joint.Parent = b
end

-- Cuts a limb at height y. Long pieces (the suit, tall boots) are cut face by face;
-- small ones (plates, gems, spikes) go whole to the side where they are rooted.
local function cut(shape, y)
	local owner = {}
	local function find(i)
		while owner[i] do
			i = owner[i]
		end
		return i
	end
	for _, face in ipairs(shape.faces) do
		local a = find(face[1])
		for corner = 2, 3 do
			local b = find(face[corner])
			if a ~= b then
				owner[math.max(a, b)] = math.min(a, b) -- the root is the first point drawn
				a = math.min(a, b)
			end
		end
	end
	local pieces = {}
	for i, p in ipairs(shape.points) do
		local root = find(i)
		local piece = pieces[root] or { low = math.huge, high = -math.huge, sum = 0, count = 0, first = p.Y }
		pieces[root] = piece
		piece.low, piece.high = math.min(piece.low, p.Y), math.max(piece.high, p.Y)
		piece.sum += p.Y
		piece.count += 1
	end
	local halves = { MeshKit.shape(), MeshKit.shape() }
	local moved = { {}, {} }
	for _, face in ipairs(shape.faces) do
		local piece = pieces[find(face[1])]
		local height
		if piece.high - piece.low > 1.35 then
			height = (shape.points[face[1]].Y + shape.points[face[2]].Y + shape.points[face[3]].Y) / 3
		else
			height = (piece.first + piece.sum / piece.count) / 2
		end
		local half = height >= y and 1 or 2
		local copy = table.clone(face)
		for corner = 1, 3 do
			local old = face[corner]
			moved[half][old] = moved[half][old] or halves[half]:point(shape.points[old])
			copy[corner] = moved[half][old]
		end
		table.insert(halves[half].faces, copy)
	end
	return halves[1], halves[2]
end

local drawn = {} -- [key] = { solid, glow, head, cape } so each look is drawn once

local function draw(class, skinId)
	local key = class .. "/" .. (skinId or "")
	if not drawn[key] then
		local tools = setmetatable({ c = Palettes.get(class, skinId), w = WIDTH[class], skin = skinId, solid = {}, glow = {} }, Tools)
		for _, limb in ipairs({ "Chest", "Skull", "RArm", "LArm", "RLeg", "LLeg", "Cape" }) do
			tools.solid[limb], tools.glow[limb] = MeshKit.shape(), MeshKit.shape()
		end
		require(script.Parent:WaitForChild(class))(tools, Body)
		for upper, lower in pairs(LOWER) do
			local right = string.sub(upper, 1, 1) == "R" and 1 or -1
			local joint = string.find(upper, "Arm") and P.elbow or P.knee
			local x, size = joint.X * right * tools.w, (joint == P.elbow and 0.27 or 0.33) * tools.w
			for _, kind in ipairs({ "solid", "glow" }) do
				tools[kind][upper], tools[kind][lower] = cut(tools[kind][upper], joint.Y)
			end
			local ball = {} -- fills the bend
			for i = 0, 6 do
				local a = math.rad(i * 30 - 90)
				ball[i + 1] = { y = joint.Y + math.sin(a) * size, w = math.max(math.cos(a), 0.05) * size * 2, d = math.max(math.cos(a), 0.05) * size * 2, x = x, z = joint.Z, r = 1, color = tools.c.under }
			end
			tools.solid[upper]:loft(ball, { segments = 12 })
		end
		drawn[key] = tools
	end
	return drawn[key], key
end

-- Returns a "HeroLook" model standing on `floor` (facing -Z), rooted at its
-- "Base" part and jointed with Motor6Ds. May yield the first time a look is made.
function Body.create(class, floor, skinId)
	local tools, key = draw(class, skinId)
	local scale, w = Body.Height[class] / 6.5, WIDTH[class]
	local model = Instance.new("Model")
	model.Name = "HeroLook"
	local base = ghost(model, "Base", floor)
	local anchors = {}
	local function joint(name, part0, limb, pivot, at)
		local cf = floor * CFrame.new(pivot * scale)
		local part1 = ghost(model, limb, floor * CFrame.new(at * scale))
		anchors[limb] = part1
		local motor = Instance.new("Motor6D")
		motor.Name = name
		motor.Part0, motor.Part1 = part0, part1
		motor.C0, motor.C1 = part0.CFrame:ToObjectSpace(cf), part1.CFrame:ToObjectSpace(cf)
		motor.Parent = part1
	end
	local right, left = v3(w, 1, 1), v3(-w, 1, 1)
	joint("Root", base, "Chest", v3(0, P.hip.Y, 0), v3(0, 4.1, 0))
	joint("Neck", anchors.Chest, "Skull", P.neck, P.head)
	joint("RShoulder", anchors.Chest, "RArm", P.shoulder * right, v3(1.08, 3.8, 0) * right)
	joint("LShoulder", anchors.Chest, "LArm", P.shoulder * left, v3(1.08, 3.8, 0) * left)
	joint("RHip", base, "RLeg", P.hip * right, v3(0.43, 1.5, 0) * right)
	joint("LHip", base, "LLeg", P.hip * left, v3(0.43, 1.5, 0) * left)
	joint("RElbow", anchors.RArm, "RForearm", P.elbow * right, v3(1.12, 3, 0) * right)
	joint("LElbow", anchors.LArm, "LForearm", P.elbow * left, v3(1.12, 3, 0) * left)
	joint("RKnee", anchors.RLeg, "RShin", P.knee * right, v3(0.43, 0.8, 0) * right)
	joint("LKnee", anchors.LLeg, "LShin", P.knee * left, v3(0.43, 0.8, 0) * left)
	joint("Cape", anchors.Chest, "CapeBase", P.cape, P.cape - v3(0, 0.5, 0))

	local function attach(part, anchor, parent)
		plain(part)
		MeshKit.scale(part, scale)
		part:PivotTo(floor)
		part.Parent = parent
		weld(anchor, part)
	end
	local function both(limb, anchor, parent)
		for _, kind in ipairs({ "solid", "glow" }) do
			local shape = tools[kind][limb]
			if #shape.faces > 0 then
				local part = MeshKit.part(key .. "/" .. limb .. kind, function(target)
					target.points, target.faces = shape.points, shape.faces
				end, { crease = 42, twoSided = limb == "Cape" })
				part.Name = kind == "glow" and "Glow" or "Skin"
				if kind == "glow" then
					part.Material = Enum.Material.Neon
					part.CastShadow = false
				end
				attach(part, anchor, parent)
			end
		end
	end
	for _, limb in ipairs(LIMBS) do
		local group = model:FindFirstChild(GROUP[limb]) or Instance.new("Model")
		group.Name = GROUP[limb]
		group.Parent = model
		both(limb, anchors[limb], group)
	end
	if tools.head then
		attach(tools.head(key), anchors.Skull, model.Head)
	end
	local cloth = Instance.new("Model")
	cloth.Name = "CapeCloth"
	cloth.Parent = model
	both("Cape", anchors.CapeBase, cloth)

	for name, side in pairs({ RightPalm = 1, LeftPalm = -1 }) do
		weld(anchors[side > 0 and "RForearm" or "LForearm"], ghost(model, name, floor * CFrame.new(P.hand * v3(side * w, 1, 1) * scale)))
	end
	return model
end

-- Dark cartoon contour. Groups are outlined apart, so arms read against the body.
function Body.outline(model, color)
	for _, name in ipairs({ "Head", "RightArm", "LeftArm", "Torso", "Legs", "CapeCloth" }) do
		local group = model:FindFirstChild(name)
		if group and #group:GetChildren() > 0 then
			local ink = Instance.new("Highlight")
			ink.Name = "ToonOutline"
			ink.Adornee = group
			ink.FillTransparency = 1
			ink.OutlineColor = color or INK
			ink.DepthMode = Enum.HighlightDepthMode.Occluded
			ink.Parent = group
		end
	end
end

return Body
