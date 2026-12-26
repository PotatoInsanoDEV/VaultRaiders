-- One transformation from the first crack to the last splinter: the beats every
-- class shares. The pieces that tell the classes apart come from the form modules
-- (Warrior, Mage, Archer, Tank), each a table:
--   name, colours = { white, light, main, deep, dark, rim } (also an Energy palette),
--   aura = options for Forge.aura, drawings = { ... }, scale = height of the hero / 6.5,
--   optional for the ribbon: stripes, stars = how many, ribbons = 2,
--   dress = function(take) -> function(at) that shows its pieces every frame
--   (`at`: see Stage:update), variant = function(element) -> drawings that replace them,
--   flourish = the same as dress for what only the variants have
-- The weapon in the hero's hands picks the element (AwakeningForms); Stage.form puts
-- the class and the Element together and LADDER makes rarer weapons greater.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local AwakeningForms = require(Modules:WaitForChild("AwakeningForms"))
local ItemData = require(Modules:WaitForChild("ItemData"))
local Client = script.Parent.Parent
local Energy = require(Client:WaitForChild("Energy"))
local Kit = require(Client:WaitForChild("VfxKit"))
local Forge = require(script.Parent:WaitForChild("Forge"))
local Banner = require(script.Parent:WaitForChild("Banner"))
local Brush = require(script.Parent:WaitForChild("Brush"))
local Element = require(script.Parent:WaitForChild("Element"))

local Stage = {}
Stage.__index = Stage

local v3 = Vector3.new
local sin, cos, clamp, rad = math.sin, math.cos, math.clamp, math.rad
local TAU = math.pi * 2
local UP = Vector3.yAxis
local random = Kit.Random

Stage.Strike = 1.24 -- seconds after the start when the pillar lands
local FALL = 0.45 -- seconds the form takes to collapse
local FAR = 170 -- studs from the camera beyond which nothing is drawn
-- By tier of the weapon, Common to Mythic. calm = size once the first burst is over,
-- burst = size of the explosion, hold = seconds until it calms down, reach = size of
-- the floor, pillar = width of the pillar of light.
local LADDER = {
	{ calm = 0.66, burst = 1, hold = 3.4, reach = 1, pillar = 4.4 },
	{ calm = 0.7, burst = 1.06, hold = 3.4, reach = 0.9, pillar = 4.8 },
	{ calm = 0.75, burst = 1.12, hold = 3.5, reach = 1, pillar = 5.2 },
	{ calm = 0.8, burst = 1.2, hold = 3.7, reach = 1.1, pillar = 5.8 },
	{ calm = 0.86, burst = 1.3, hold = 4.3, reach = 1.2, pillar = 6.6, again = 0.62 }, -- again = second shockwave, seconds after the first
}
local STONE = { Color3.fromRGB(78, 65, 71), Color3.fromRGB(50, 42, 48), Color3.fromRGB(25, 19, 25) }

---------------------------------------------------------------- drawings all forms share
-- Cracks that crawl away from the feet, in five steps. Drawn on the floor (XZ).
local STEPS = 5
local function crackLines()
	local dice, lines = Random.new(77), {}
	for arm = 1, 8 do
		local heading = (arm + dice:NextNumber(-0.3, 0.3)) / 8 * TAU
		local at, length = Vector3.zero, dice:NextNumber(0.75, 1.1)
		for step = 1, STEPS do
			local points = { at }
			for _ = 1, 2 do
				local a = heading + dice:NextNumber(-0.6, 0.6)
				at += v3(sin(a), 0, cos(a)) * length
				table.insert(points, at)
			end
			table.insert(lines, { points, 0.62 * (1 - (step - 1) / STEPS) + 0.05, 0.62 * (1 - step / STEPS) + 0.05, step })
			local a = heading + (step % 2 == 0 and 0.9 or -0.9)
			local twig = { at, at + v3(sin(a), 0, cos(a)) * 0.8, at + v3(sin(a - 0.5), 0, cos(a - 0.5)) * 1.6 }
			table.insert(lines, { twig, 0.3 - step * 0.03, 0.03, math.min(step + 1, STEPS) })
		end
	end
	return lines
end

local function strip(shape, points, from, to, height, color)
	local before
	for i, at in ipairs(points) do
		local ahead = ((points[i + 1] or at) - (points[i - 1] or at)).Unit
		local side = v3(-ahead.Z, 0, ahead.X) * (from + (to - from) * (i - 1) / (#points - 1)) / 2
		local row = { shape:point(at - side + UP * height), shape:point(at + side + UP * height) }
		if before then
			shape:quad(before[1], row[1], row[2], before[2], color)
		end
		before = row
	end
end

local function crawl(shape, c, k)
	local step = math.floor(k * STEPS + 0.5) + 1
	for _, line in ipairs(crackLines()) do
		if line[4] <= step then
			local hot = line[4] == step and c.white or c.light
			strip(shape, line[1], line[2] + 0.3, line[3] + 0.16, 0.05, c.dark)
			strip(shape, line[1], line[2] + 0.06, line[3] + 0.03, 0.1, c.main)
			strip(shape, line[1], line[2] * 0.5, line[3] * 0.5, 0.15, hot)
		end
	end
end

-- Ink needles with bright rims bursting out behind the hero.
local function needles(shape, c, k)
	local dice = Random.new(31)
	for i = 1, 26 do
		local angle = (i + dice:NextNumber(-0.35, 0.35)) / 26 * TAU
		local long = i % 3 == 0 and dice:NextNumber(13, 17) or dice:NextNumber(7, 12)
		local from, width = 2.2 + k * 7, (0.32 + long * 0.035) * (1 - k * 0.7)
		local rim = i % 4 == 0 and c.white or i % 2 == 0 and c.rim or c.main
		Forge.kite(shape, angle, from - 0.4, long + 1.1, width + 0.22, 0.05, rim, 0.25)
		Forge.kite(shape, angle, from, long, width, 0, i % 5 == 0 and c.deep or c.dark, 0.25)
	end
	for i = 1, 14 do
		local angle, from = dice:NextNumber(0, TAU), dice:NextNumber(5, 9) + k * 4
		Forge.kite(shape, angle, from, from + dice:NextNumber(3, 6), 0.09, -0.05, c.white, 0.5)
	end
end

local function slab(shape, c, seed)
	local dice, n = Random.new(seed), 7
	local rows = { {}, {}, {}, {} }
	for i = 1, n do
		local a, r = (i + dice:NextNumber(-0.2, 0.2)) / n * TAU, dice:NextNumber(0.85, 1.25)
		local out = v3(sin(a) * r * 1.25, 0, cos(a) * r * 0.85)
		rows[1][i], rows[2][i] = out * 0.88 + UP * 0.36, out + UP * 0.2
		rows[3][i], rows[4][i] = out * 0.95 - UP * 0.16, out * 0.72 - UP * dice:NextNumber(0.4, 0.75)
	end
	local function face(color, ...)
		local ids = {}
		for i, at in ipairs({ ... }) do
			ids[i] = shape:point(at)
		end
		shape:tri(ids[1], ids[2], ids[3], color)
	end
	for i = 1, n do
		local j = i % n + 1
		face(STONE[1], UP * 0.36, rows[1][i], rows[1][j])
		for r, color in ipairs({ c.main, STONE[2], STONE[3] }) do
			face(color, rows[r][i], rows[r + 1][i], rows[r + 1][j])
			face(color, rows[r][i], rows[r + 1][j], rows[r][j])
		end
		face(c.main, rows[4][j], rows[4][i], UP * -0.95)
	end
	strip(shape, { rows[1][1] * 0.95 + UP * 0.03, v3(0.15, 0.39, 0.1), v3(-0.3, 0.39, -0.1), rows[1][5] * 0.95 + UP * 0.03 }, 0.14, 0.03, 0.01, c.main)
end

local function shard(shape, c)
	for i, layer in ipairs({ { c.dark, 1.2 }, { c.main, 1 }, { c.white, 0.55 } }) do
		local k, z = layer[2], -i * 0.05
		shape:tri(shape:point(v3(-0.5 * k, -0.3 * k, z)), shape:point(v3(0.1 * k, 1.1 * k, z)), shape:point(v3(0.42 * k, -0.6 * k, z)), layer[1])
	end
end

-- The great ribbon, radius 5. `stripes` and `stars` of the form make it its own.
local function ribbon(shape, c, form)
	local dice = Random.new(9)
	local stripes = form.stripes or { { "dark", 0.05 }, { "white", 0.18 }, { "light", 0.38, 0.1 }, { "main", 0.66, 0.16 }, { "rim", 0.88, 0.12 }, { "dark", 1 } }
	local wide = 2.3
	Forge.band(shape, c, { from = -130, to = 120, width = wide, climb = 1.1, radius = 5, stripes = stripes, seed = 9 })
	Forge.band(shape, c, { from = -175, to = -20, width = 0.36, high = 1.2, climb = 1.1, radius = 4.9, stripes = { { "dark", 0.25 }, { "light", 0.8 }, { "dark", 1 } } })
	Forge.band(shape, c, { from = -70, to = 135, width = 0.28, high = -1.35, climb = 1.1, radius = 5.3, stripes = { { "main", 0.3 }, { "white", 0.75 }, { "main", 1 } } })
	for i = 1, form.stars or 0 do
		local t = 0.2 + 0.72 * (i - 0.5) / form.stars
		local a, fat = rad(-130 + 250 * t), wide * sin(math.pi * t ^ 1.5) ^ 0.85
		local f = dice:NextNumber(0.28, 0.66)
		local at = v3(sin(a), 0, -cos(a)) * (5 + f * fat * 0.55) + UP * ((t - 0.5) * 1.1 + (f - 0.5) * fat * 0.8)
		local size, turn = dice:NextNumber(0.3, 0.75), dice:NextNumber(-0.4, 0.4)
		for _, side in ipairs({ 0, math.pi }) do -- the same star on both faces
			shape:at(CFrame.new(at) * CFrame.Angles(0, -a, 0) * CFrame.Angles(-0.6, side, turn) * CFrame.new(0, 0, -0.03), function()
				Forge.glint(shape, Vector3.zero, size, { i % 3 == 0 and c.light or c.white })
			end)
		end
	end
end

local SHARED = {
	crawl = { frames = STEPS, flat = true, draw = crawl },
	needles = { frames = 3, flat = true, draw = needles },
	slab = { frames = 2, draw = function(shape, c, k)
		slab(shape, c, k < 0.4 and 3 or 8)
	end },
	shard = { flat = true, draw = shard },
}

-- The silhouette of the class drawn with the spikes and colours of the element.
local function compose(base, info)
	local e = Element.get(info.Element, info.Palette)
	local form = {
		name = info.Id, class = info.Class, colours = info.Palette, scale = base.scale, ribbons = base.ribbons,
		stripes = e.stripes, stars = e.stars, element = e, rise = e.rise, drawings = table.clone(base.drawings),
	}
	for name, drawing in pairs(base.variant(e)) do
		form.drawings[name] = drawing
	end
	if e.extend then
		e.extend(form)
	end
	form.drawings.needles, form.drawings.shard = nil, nil -- the element has its own
	form.aura = table.clone(e.aura)
	form.aura.height *= 0.5 + base.aura.height / 30
	form.aura.spread *= 0.5 + base.aura.spread / 8.8
	form.dress = function(take, rich)
		local body, more = base.dress(take), Element.dress(e, take, form, rich)
		local extra = base.flourish and base.flourish(take, info.Tier)
		return function(at)
			body(at)
			more(at)
			if extra then
				extra(at)
			end
		end
	end
	return form
end

local forms = {}
function Stage.form(class, weapon)
	local info = AwakeningForms.Get(class, weapon)
	if not forms[info.Id] then
		local base = require(script.Parent:WaitForChild(class))
		local form = info.Element == "Steel" and base or compose(base, info)
		local e = form.element
		form.class, form.title, form.tier, form.ladder = class, info.Name, info.Tier, LADDER[info.Tier]
		form.reach = form.ladder.reach
		for name, drawing in pairs(SHARED) do
			if not (e and e.kit.drawings[name]) then
				form.drawings[name] = drawing
			end
		end
		form.drawings.aura = { frames = 8, flat = true, draw = function(shape, c, k)
			if e then
				Brush.aura(shape, c, k, form.aura, e)
			else
				Forge.aura(shape, c, k, form.aura)
			end
		end }
		forms[info.Id] = form
	end
	return forms[info.Id]
end

-- Bakes a form ahead of time, in the background.
function Stage.prepare(class, weapon)
	local form = Stage.form(class, weapon)
	if not form.prepared then
		task.spawn(function()
			Forge.prepare(form)
			if form.element then
				Forge.prepare(form.element.kit)
			end
		end)
		Banner.prepare(form.name, form.colours)
		Energy.prepare(form.colours, { "pillar", "impact", "cracks", "slabs", "rocks", "flames", "thorns", "arcs", "wisps" })
	end
end

---------------------------------------------------------------- one hero's transformation
-- Three-coloured ribbon; the middle colour is the skin's own when the hero wears one.
local ribbons = {}
local function ribbonOf(form, skinId)
	local skin = skinId and ItemData.Skins[skinId]
	local key = form.name .. "/" .. (skin and skinId or "")
	if not ribbons[key] then
		local colours = table.clone(form.colours)
		colours.main = skin and skin.Primary or colours.main
		ribbons[key] = { name = key, colours = colours, drawings = { ribbon = { flat = true, draw = function(shape, c)
			ribbon(shape, c, form)
		end } } }
	end
	return ribbons[key]
end

-- `weapon` is the one he awakens with: the form stays when he changes it later.
function Stage.new(character, class, weapon, begun)
	local own = character == Players.LocalPlayer.Character
	local self = setmetatable({
		character = character, form = Stage.form(class, weapon), own = own, begun = begun, pieces = {}, handles = {}, slabs = {}, shards = {},
		done = {}, level = 0, lean = Vector3.zero, calm = 0, walk = 0, still = 0, settle = 0, shown = false, view = CFrame.new(),
		drop0 = 3, -- studs from the root down to the floor, measured once the hero is dressed
	}, Stage)
	task.spawn(function()
		local e = self.form.element
		local kit = e and e.kit or self.form
		local dress = self.form.dress(function(name, from, only)
			return self:take(name, from, only)
		end, own and not UserInputService.TouchEnabled)
		self.aura, self.crawl, self.needles = self:take("aura"), self:take("crawl"), self:take("needles", kit)
		self.sky = kit.drawings.sky and self:take("sky", kit)
		for i = 1, UserInputService.TouchEnabled and 4 or 7 do
			self.slabs[i] = { piece = self:take("slab"), page = i, angle = i / 7 * TAU + random:NextNumber(-0.36, 0.36), far = random:NextNumber(4.2, 6.6), high = random:NextNumber(0.4, 2.2), size = random:NextNumber(0.4, 1.1), tilt = random:NextNumber(-0.5, 0.5) }
		end
		local skin = ribbonOf(self.form, character:GetAttribute("Skin"))
		self.ribbons = {}
		for i = 1, self.form.ribbons or 2 do
			self.ribbons[i] = self:take("ribbon", skin)
		end
		self.dress = dress
	end)
	return self
end

function Stage:take(name, form, only)
	local piece = Forge.take(form or self.form, name, only)
	if self.gone then -- everything was given back while this one was being made
		Forge.give(piece)
		return nil
	end
	table.insert(self.pieces, piece)
	return piece
end

-- Runs `action` once, when the form is `at` seconds old. Skipped if it is long past.
function Stage:once(at, age, action, name)
	if age >= at and not self.done[name] then
		self.done[name] = true
		if age < at + 0.8 or name == "aura" then
			action()
		end
	end
end

function Stage:keep(name, handle)
	self.handles[name] = handle
end

function Stage:drop(name)
	if self.handles[name] then
		self.handles[name]:stop()
		self.handles[name] = nil
	end
end

local function floorBelow(character, position)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	local hit = workspace:Raycast(position, UP * -14, params)
	return hit and hit.Position
end

function Stage:refresh(root)
	local look = self.character:FindFirstChild("HeroLook")
	if look ~= self.look then -- the hero was rebuilt: find the anchors again
		self.look, self.anchors = look, {}
		self.drop0 = look and look:FindFirstChild("Base") and root.Position.Y - look.Base.Position.Y or 3
	end
end

function Stage:anchor(name)
	local part = self.anchors and self.anchors[name] or self.look and self.look:FindFirstChild(name)
	if part and self.anchors then
		self.anchors[name] = part
	end
	return part and part.Parent and part.CFrame
end

local function rockOptions(drop)
	return { radius = 6.8, height = 5.5, count = UserInputService.TouchEnabled and 4 or 8, size = 0.55, drop = drop }
end

---------------------------------------------------------------- beat 1: the ground gives way
function Stage:gather(root, age)
	local c, form = self.form.colours, self.form
	self:once(0.2, age, function()
		self:keep("rocks", Energy.rocks(root, c, rockOptions(self.drop0)))
		for _, side in ipairs({ "RArm", "LArm" }) do
			self:keep(side, Energy.flames(root.Position, c, { style = "foot", radius = 0.42, height = 3, count = 6, drop = 0 }))
		end
	end, "gather")
	self:once(0.55, age, function()
		self:keep("wisps", Energy.wisps(root, c, { radius = 3.3, height = 6.5, count = UserInputService.TouchEnabled and 3 or 5, drop = self.drop0 }))
	end, "sparks")
	for _, side in ipairs({ "RArm", "LArm" }) do
		local arm = self.handles[side] and self:anchor(side)
		if arm then
			self.handles[side]:follow((arm * CFrame.new((side == "RArm" and 0.1 or -0.1) * form.scale, 0.95 * form.scale, 0.1)).Position)
		end
	end
	if self.crawl and age < Stage.Strike + 0.05 then
		self.crack = self.crack or CFrame.new(floorBelow(self.character, root.Position) or root.Position - UP * self.drop0)
		if age > 0.08 then
			Forge.show(self.crawl, self.crack * CFrame.new(0, 0.04, 0), 1, math.min(STEPS, 1 + math.floor((age - 0.08) / 0.2)))
		end
	else
		Forge.hide(self.crawl)
	end
end

---------------------------------------------------------------- beat 2: the sky answers
function Stage:strike(root, age, far)
	local c = self.form.colours
	self:once(Stage.Strike - 0.06, age, function()
		local ground = floorBelow(self.character, root.Position) or root.Position - UP * self.drop0
		local back = -far.LookVector
		self.struck = CFrame.new(ground) * far.Rotation
		self:drop("RArm")
		self:drop("LArm")
		-- behind the hero as seen from here, so his shadow stands against the light
		local ladder = self.form.ladder
		Energy.pillar(ground + back * 5.6, c, { radius = ladder.pillar, height = 95, time = 1.05 + (ladder.again or 0) })
		task.delay(0.06, function()
			if self.gone then
				return
			end
			Energy.impact(ground + back * 5 + UP * 3.2, c, { size = 11, streaks = 13, glints = 6, ring = false })
			Energy.cracks(ground, c, { radius = 14, time = 3, slabs = 0, rocks = 0 })
			Energy.slabs(ground, c, { radius = 8.4, count = 10, time = 2.2, size = 0.72 })
			for i, radius in ipairs({ 5, 8, 11 }) do
				task.delay(i * 0.09 - 0.09, Energy.ring, ground + UP * (0.2 + i * 0.12), c, { radius = radius, time = 0.4 + i * 0.06 })
			end
			for i, spot in ipairs({ v3(-8.5, 0, 2), v3(8, 0, 4), v3(-5, 0, 8), v3(6, 0, 7) }) do -- black lightning at both sides
				local foot = far * spot
				task.delay(i * 0.09, Energy.thorns, foot + v3(random:NextNumber(-2, 2), random:NextNumber(15, 21), random:NextNumber(-2, 2)), foot, c, { width = 0.7, time = 0.36 })
			end
			Kit.shake(ground, 1.8, 80)
			Kit.fovPunch(ground, 12)
			Kit.flash(ground, c.light, 0.5)
		end)
	end, "strike")
	local again = self.form.ladder.again
	if again then
		self:once(Stage.Strike + again, age, function()
			local ground = self.struck and self.struck.Position or root.Position - UP * self.drop0
			Energy.impact(ground - far.LookVector * 5 + UP * 5, c, { size = 13, streaks = 14, glints = 4, ring = false })
			Energy.slabs(ground, c, { radius = 13, count = 12, time = 2, size = 0.95 })
			for i, radius in ipairs({ 9, 14, 20 }) do
				task.delay(i * 0.08 - 0.08, Energy.ring, ground + UP * (0.3 + i * 0.14), c, { radius = radius, time = 0.5 + i * 0.08 })
			end
			Kit.shake(ground, 2.4, 95)
			Kit.fovPunch(ground, 9)
		end, "again")
	end
	self:heaven(age, far)
	local t = (age - Stage.Strike) / 0.62
	local second = again ~= nil and age >= Stage.Strike + again
	if second then
		t = (age - Stage.Strike - again) / 0.75
	end
	if self.struck and t > 0 and t < 1 then
		local grow = (0.25 + 0.85 * (1 - (1 - math.min(t * 2.4, 1)) ^ 3) + t * 0.15) * self.form.ladder.burst * (second and 1.3 or 1)
		Forge.show(self.needles, self.struck * CFrame.new(0, 3.4, 1.3) * CFrame.Angles(0, 0, t * 0.12), grow, t < 0.55 and 1 or t < 0.8 and 2 or 3)
	else
		Forge.hide(self.needles)
	end
end

-- Mythic only: the sky opens behind him while the explosion lasts.
function Stage:heaven(age, far)
	local t = (age - Stage.Strike + 0.12) / 3.1
	if not self.sky or t <= 0 or t >= 1 then
		Forge.hide(self.sky)
		return
	end
	local grow = math.min(1, t * 6) * clamp((1 - t) * 4, 0, 1)
	grow = grow * grow * (3 - 2 * grow)
	Forge.show(self.sky, far * CFrame.new(0, 24, 17) * CFrame.Angles(-0.35, 0, 0) * CFrame.Angles(0, 0, -age * 0.5), grow * 1.15)
end

---------------------------------------------------------------- beat 3: the form itself
-- Black thorny lightning jumps through the aura, behind and beside the hero only.
function Stage:thorns(root, age)
	if self.level < 0.4 or age < (self.nextThorn or Stage.Strike + 0.5) then
		return
	end
	self.nextThorn = age + random:NextNumber(0.22, 0.5) * (self.level > 0.8 and 0.7 or 1.3)
	local big = 1.6 + 2.8 * self.level
	local a = rad(random:NextNumber(70, 290)) -- 0 = towards the viewer
	local b = a + rad(random:NextNumber(-55, 55))
	local floor = CFrame.new(root.Position - UP * self.drop0) * self.view
	local from = floor * v3(sin(a) * big, random:NextNumber(0.3, 3), -cos(a) * big)
	Energy.thorns(from, floor * v3(sin(b) * big * 1.15, random:NextNumber(5, 11) * self.level, -cos(b) * big), self.form.colours, { width = 0.75, time = 0.26 })
end

function Stage:burn(root, age)
	local c, touch = self.form.colours, UserInputService.TouchEnabled
	self:thorns(root, age)
	self:once(Stage.Strike + 0.2, age, function()
		if not self.handles.rocks then
			self:keep("rocks", Energy.rocks(root, c, rockOptions(self.drop0)))
		end
		self:keep("arcs", Energy.arcs(root, c, { radius = 2.4, height = 7, count = touch and 1 or 2, drop = self.drop0 }))
		if not self.handles.wisps then
			self:keep("wisps", Energy.wisps(root, c, { radius = 3.3, height = 6.5, count = touch and 3 or 5, drop = self.drop0 }))
		end
	end, "aura")
end

function Stage:slabsAround(floor, dt, awake)
	if self.walk > 0.25 then
		self.still = 0
	else
		self.still += dt
	end
	local goal = awake and self.still > 0.35 and 1 or 0
	self.settle += clamp(goal - self.settle, -dt * 4.5, dt * 2.2)
	if self.settle <= 0 then
		self.quarry = nil
		for _, one in ipairs(self.slabs) do
			Forge.hide(one.piece)
		end
		return
	end
	self.quarry = self.quarry or floorBelow(self.character, floor + UP * 2) or floor -- they rise where he stopped
	for i, one in ipairs(self.slabs) do
		local up = clamp(self.settle * 1.5 - i * 0.07, 0, 1)
		up = up * up * (3 - 2 * up)
		local float = sin(self.clock * 1.6 + i * 1.9) * 0.16 * up
		local front = clamp(self.view.LookVector:Dot(CFrame.Angles(0, one.angle, 0).LookVector), 0, 1)
		local height = -1.1 + (1.2 + one.high * (1 - 0.8 * front)) * up + float -- low between him and the viewer
		Forge.show(one.piece, CFrame.new(self.quarry) * CFrame.Angles(0, one.angle, 0) * CFrame.new(0, height, -one.far) * CFrame.Angles(0.35 * up + one.tilt * 0.4, one.tilt, one.tilt * 0.5), one.size, one.page)
	end
end

-- Two ribbons cross around him. They dip in front of the hero, as seen by the viewer,
-- and pass high behind his back, so they never cover his chest.
function Stage:swirl(at)
	for i, piece in ipairs(self.ribbons or {}) do
		local grow = clamp(at.level * 1.3 - i * 0.12, 0, 1.15)
		local tilt = i == 1 and CFrame.Angles(-0.46, 0, 0.12) or CFrame.Angles(-0.62, 0, -0.34)
		Forge.show(piece, CFrame.new(at.floor + UP * (2.9 + i * 0.5)) * at.view * tilt * CFrame.Angles(0, i * 2.4 - at.clock * (i == 1 and 4.4 or 5.3), 0), v3(1, 1, 1) * grow * (i == 1 and 0.95 or 0.78))
	end
end

-- Where the great object of the element hangs: at.back(height, distance) behind the hero
-- as the viewer sees him. His own player sees it higher and see-through (at.ghost) once
-- the explosion is over, so it never hides what he is fighting.
local LIFT = { Archer = 1.2, Tank = 2.4 } -- above the wings, above the shoulders of the colossus
function Stage:behind(at)
	local moving = math.min(at.walk, 1) -- on the move he must see himself, even while the burst still burns
	local quiet = self.own and at.rise * math.max(1 - at.burst, moving) or 0
	self.clear = (self.clear or 0) + clamp(quiet - (self.clear or 0), -at.dt * 2, at.dt * (0.8 + 1.7 * moving))
	local lift = self.clear + (LIFT[self.form.class] or 0)
	at.ghost = 0.45 * self.clear
	at.veil = 0.35 * self.clear * at.grand -- the same for the pieces of the class
	at.back = function(height, distance)
		return at.far * CFrame.new(0, (height + lift) * (0.55 + 0.45 * at.rise), distance)
	end
end

---------------------------------------------------------------- the end: it breaks like glass
function Stage:shatter(position)
	local c = self.form.colours
	for name in pairs(self.handles) do
		self:drop(name)
	end
	if not self.shown or not position then
		return
	end
	Energy.impact(position, c, { size = 5, streaks = 6, glints = 3 })
	for i = 1, 12 do
		local a = i / 12 * TAU
		self.shards[i] = { at = position + v3(sin(a) * 1.8, random:NextNumber(-2, 4), cos(a) * 1.8), speed = v3(sin(a), random:NextNumber(0.1, 1.1), cos(a)) * random:NextNumber(9, 17), turn = random:NextNumber(0, TAU), spin = random:NextNumber(-9, 9), size = random:NextNumber(0.5, 1.15) }
	end
	task.spawn(function()
		for _, one in ipairs(self.shards) do
			one.piece = self:take("shard", self.form.element and self.form.element.kit)
		end
	end)
end

function Stage:splinters(dt, view)
	local t = self.ended / 0.8
	for _, one in ipairs(self.shards) do
		one.speed += UP * (self.form.rise and 9 or -26) * dt -- embers and bats fly away, stone falls
		one.at += one.speed * dt
		Forge.show(one.piece, CFrame.new(one.at) * view * CFrame.Angles(one.spin * self.ended * 0.4, one.spin * self.ended * 0.6, one.turn + one.spin * self.ended), one.size * (1 - t * t))
	end
end

---------------------------------------------------------------- every frame
local function ease(from, to, dt, speed)
	return from + (to - from) * (1 - math.exp(-dt * speed))
end

-- 0 before the strike, a big burst right after it, then the calmer size.
local function strength(age, ladder)
	local t = (age - Stage.Strike - 0.08) / 0.34
	if t <= 0 then -- the first small fire around his feet
		return 0.5 * clamp((age - 0.15) / 0.8, 0, 1)
	end
	t = math.min(t, 1) - 1
	local burst = 1 + 2.7 * t ^ 3 + 1.7 * t ^ 2
	return burst * (1 + (ladder.calm - 1) * clamp((age - ladder.hold) / 1.4, 0, 1))
end

-- False when it is over. `over` = the form has ended on the server.
function Stage:update(now, dt, over)
	local root = self.character:FindFirstChild("HumanoidRootPart")
	if self.gone or not self.character:IsDescendantOf(workspace) then
		return false
	elseif not root then -- a character that is still loading may wait
		return not self.age
	end
	local age = now - self.begun
	self.clock = (self.clock or 0) + dt
	self.age = age
	self:refresh(root)
	local eye = workspace.CurrentCamera.CFrame.Position
	local floor = root.Position - UP * self.drop0
	local flat = v3(eye.X - floor.X, 0, eye.Z - floor.Z)
	if flat.Magnitude > 1 then -- seen from right above he keeps the last side
		self.view = CFrame.lookAt(Vector3.zero, flat)
	end
	local view = self.view
	local far = view + floor -- at the feet, looking at the viewer

	local velocity = root.AssemblyLinearVelocity
	self.walk = ease(self.walk, clamp(v3(velocity.X, 0, velocity.Z).Magnitude / 14, 0, 1.3), dt, 8)
	self.lean = self.lean:Lerp(view:VectorToObjectSpace(velocity) * 0.018, 1 - math.exp(-dt * 7))
	local bend = CFrame.Angles(clamp(-self.lean.Z, -0.35, 0.35), 0, clamp(self.lean.X, -0.45, 0.45))

	if over and not self.ended then
		self.ended = 0
		self:shatter(root.Position)
	end
	local ladder = self.form.ladder
	local level = strength(age, ladder)
	if self.ended then
		self.ended += dt
		level *= clamp(1 - self.ended / FALL, 0, 1) ^ 0.7
		self:splinters(dt, view)
	else
		self:gather(root, age)
		self:strike(root, age, far)
		self:burn(root, age)
	end
	if (eye - floor).Magnitude > FAR then
		level = 0
	end
	self.level = level
	self.shown = level > 0.02
	if not self.light then
		self.light = Instance.new("PointLight")
		self.light.Name = "AwakeningLight"
		self.light.Color = self.form.colours.main
		self.light.Parent = root
	end
	self.light.Brightness = 2.2 * math.min(level, 1.2)
	self.light.Range = 9 + 9 * level
	local awake = age > Stage.Strike and level or 0 -- the pieces of the form wait for the strike
	for _, name in ipairs({ "arcs", "wisps", "rocks" }) do
		if self.handles[name] then
			self.handles[name]:strength(level > 0 and math.min(1, 0.3 + level * 0.7) or 0)
		end
	end

	local beat = math.floor(self.clock * 12)
	local pulse = 1 + 0.04 * sin(self.clock * 9)
	if self.shown then
		Forge.show(self.aura, far * bend, v3(level * pulse, level * (1 + 0.05 * sin(self.clock * 6.3)), 0.6 + 0.4 * level), beat)
	else
		Forge.hide(self.aura)
	end
	self:slabsAround(floor, dt, awake > 0.05)
	if self.dress then
		local at = {
			age = age, clock = self.clock, dt = dt, beat = beat, level = awake, walk = self.walk,
			floor = floor, root = root.CFrame, view = view, far = far * bend, -- far: at the feet, -Z towards the viewer, bent by the run
			burst = clamp((level - ladder.calm) / (1 - ladder.calm), 0, 1), scale = self.form.scale,
			rise = math.min(awake / ladder.calm, 1), strike = Stage.Strike, grand = self.form.element and 1 or 0, -- rise: 0 to 1 while the form grows, 1 as long as it lasts
			anchor = function(name)
				return self:anchor(name)
			end,
		}
		self:behind(at)
		self:swirl(at)
		self.dress(at)
	end
	return not self.ended or self.ended < 0.8
end

function Stage:destroy()
	self.gone = true
	if self.light then
		self.light:Destroy()
	end
	for name in pairs(self.handles) do
		self:drop(name)
	end
	for _, piece in ipairs(self.pieces) do
		Forge.give(piece)
	end
	self.pieces = {}
end

return Stage
