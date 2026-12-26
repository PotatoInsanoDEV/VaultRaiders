--!optimize 2
-- What the aim looks like: the crosshair on the screen and the marks on the floor. Where
-- they are and whom they catch comes from Aim; nothing here decides anything.
--
-- The marks are flat meshes baked once per skill in the colours of its element, at their
-- real size, so that their lines are equally thick on a small circle and on a large one.
-- They are cut in slices, and each slice lies on the floor where it is (Aim.floor).

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local MeshKit = require(Modules:WaitForChild("MeshKit"))
local Remotes = require(Modules:WaitForChild("Remotes"))
local Aim = require(script.Parent:WaitForChild("Aim"))
local Energy = require(script.Parent:WaitForChild("Energy"))
local Kit = require(script.Parent:WaitForChild("HudKit"))
local Palettes = require(script.Parent:WaitForChild("Heroes"):WaitForChild("Palettes"))
local Art = require(script.Parent:WaitForChild("SkillArt"):WaitForChild("Kit"))

local v2, v3 = Vector2.new, Vector3.new
local sin, cos, clamp, rad = math.sin, math.cos, math.clamp, math.rad
local TAU, UP = math.pi * 2, Vector3.yAxis

local SLICES = 12 -- of a circle
local SLICE = TAU / SLICES
local STRETCH = 5 -- studs, about, of one slice of a lane
local LIFT = 0.14 -- studs over the floor
local PREYS = 9 -- marks under monsters
local GLOWS = 10 -- monsters lit at the same time
local RED = Color3.fromRGB(255, 58, 50)

local player = Players.LocalPlayer

local folder = Instance.new("Folder")
folder.Name = "AimMarks"
folder.Parent = workspace

---------------------------------------------------------------- drawing
local function out(angle, radius, height)
	return v3(sin(angle) * radius, height or 0, -cos(angle) * radius)
end

-- Slice of rings side by side. rows(t) -> radii from outside to inside, one more than colours.
local function bands(shape, from, to, steps, rows, colors)
	local previous
	for s = 0, steps do
		local t = s / steps
		local row = {}
		for i, radius in ipairs(rows(t)) do
			row[i] = shape:point(out(from + (to - from) * t, radius))
		end
		for i = 1, previous and #colors or 0 do
			shape:quad(previous[i], previous[i + 1], row[i + 1], row[i], colors[i])
		end
		previous = row
	end
end

local DRAW = {}

-- One slice of the rim: a clean line exactly at the radius, and inside it a brush stroke
-- that swells over three slices.
function DRAW.rim(shape, p, radius, third)
	bands(shape, 0, SLICE, 8, function(t)
		local swell = sin((third - 1 + t) / 3 * math.pi) ^ 0.8
		local a = radius - 0.2 - 0.16 * swell
		local b = a - 0.1 - 0.26 * swell
		local c = b - 0.04 - 0.3 * swell
		return { radius + 0.13, radius, a, b, c, c - 0.1 }
	end, { p.dark, p.main, p.white, p.light, p.dark })
end

-- Flames that lick inwards from the rim.
function DRAW.flare(shape, p, radius, third)
	local teeth = 5
	for i = 0, teeth - 1 do
		local tall = (0.07 + ((i * 7 + third * 5) % 6) * 0.026) * radius
		local a, b = i / teeth * SLICE, (i + 1) / teeth * SLICE
		local r = radius - 0.3
		local tip = shape:point(out(a + (b - a) * 0.2, r - tall))
		local one, two, middle = shape:point(out(a, r)), shape:point(out(b, r)), shape:point(out((a + b) / 2, r))
		shape:tri(one, tip, middle, p.light)
		shape:tri(middle, tip, two, p.main)
	end
end

function DRAW.pool(shape, p, radius)
	local center = shape:point(Vector3.zero)
	for i = 0, 5 do
		shape:tri(center, shape:point(out((i + 1) / 6 * SLICE, radius - 0.1)), shape:point(out(i / 6 * SLICE, radius - 0.1)), p.main)
	end
end

-- How far the hero reaches: thin dashes.
function DRAW.reach(shape, p, radius)
	for i = 0, 2 do
		local from = (i + 0.2) / 3 * SLICE
		bands(shape, from, from + SLICE * 0.2, 3, function()
			return { radius + 0.09, radius, radius - 0.17, radius - 0.26 }
		end, { p.dark, p.light, p.dark })
	end
end

-- Arrow head that points outwards (-Z), on a circle's edge or along a lane.
function DRAW.chevron(shape, p, wide)
	local deep = math.min(wide * 0.42, 2.4)
	local thick = clamp(wide * 0.16, 0.5, 1.1)
	Art.inked(shape, p, { v3(-wide / 2, 0, deep), Vector3.zero, v3(wide / 2, 0, deep) }, thick)
end

-- The middle of a circle: a star of four points in a small ring.
function DRAW.heart(shape, p)
	Art.inked(shape, p, Art.circle(1.15, 20), 0.2, true)
	for layer, color in ipairs({ p.dark, p.white }) do
		local size, height = layer == 1 and 1.05 or 0.86, layer * 0.05
		local rim, middle = {}, shape:point(UP * height)
		for i, at in ipairs(Art.circle(1, 32)) do
			rim[i] = shape:point(at * size / (math.abs(at.X) ^ 0.55 + math.abs(at.Z) ^ 0.55) ^ 1.8 + UP * height)
		end
		for i = 1, 32 do
			shape:tri(middle, rim[i % 32 + 1], rim[i], color)
		end
	end
end

-- Both borders of a lane, one stud long: stretched to the length of a slice.
function DRAW.edge(shape, p, wide)
	local half = wide / 2
	local lines, colors = { half + 0.13, half, half - 0.24, half - 0.42, half - 0.58, half - 0.68 }, { p.dark, p.main, p.white, p.light, p.dark }
	for _, side in ipairs({ -1, 1 }) do
		for i, color in ipairs(colors) do
			local a, b = lines[i] * side, lines[i + 1] * side
			shape:quad(shape:point(v3(a, 0, 0)), shape:point(v3(b, 0, 0)), shape:point(v3(b, 0, -1)), shape:point(v3(a, 0, -1)), color)
		end
	end
end

function DRAW.strip(shape, p, wide)
	local half = wide / 2 - 0.1
	shape:quad(shape:point(v3(-half, 0, 0)), shape:point(v3(half, 0, 0)), shape:point(v3(half, 0, -1)), shape:point(v3(-half, 0, -1)), p.main)
end

-- End of a lane: a bar with teeth that point onwards, all inside the real length.
function DRAW.cap(shape, p, wide)
	local half = wide / 2
	local rows, colors = { 0.13, 0, -0.26, -0.5, -0.62 }, { p.dark, p.main, p.white, p.dark }
	for i, color in ipairs(colors) do
		local a, b = -rows[i], -rows[i + 1]
		shape:quad(shape:point(v3(-half, 0.02, a)), shape:point(v3(-half, 0.02, b)), shape:point(v3(half, 0.02, b)), shape:point(v3(half, 0.02, a)), color)
	end
	local teeth = math.max(3, math.floor(wide / 1.6))
	for i = 0, teeth - 1 do
		local a, b = -half + wide * i / teeth, -half + wide * (i + 1) / teeth
		local tall = 0.7 + (i * 5 % 4) * 0.35
		shape:tri(shape:point(v3(a, 0.02, 0.62)), shape:point(v3((a + b) / 2, 0.02, 0.62 + tall)), shape:point(v3(b, 0.02, 0.62)), i % 2 == 0 and p.main or p.light)
	end
end

local function polygon(shape, points, height, color)
	local ids = {}
	for i, at in ipairs(points) do
		ids[i] = shape:point(v3(at[1], height, at[2]))
	end
	for i = 2, #ids - 1 do
		shape:tri(ids[1], ids[i], ids[i + 1], color)
	end
end

-- Painted arrow, 11 long towards -Z: where the shots will go.
function DRAW.arrow(shape, p)
	for layer, look in ipairs({ { p.dark, 0.2 }, { p.main, 0 }, { p.white, -0.26 } }) do
		local color, grow, height = look[1], look[2], layer * 0.05
		polygon(shape, { { -0.12 - math.max(grow, 0), 0.4 + grow }, { 0.12 + math.max(grow, 0), 0.4 + grow }, { 0.62 + grow, -8.4 }, { -0.62 - grow, -8.4 } }, height, color)
		for _, side in ipairs({ -1, 1 }) do
			polygon(shape, { { 0, -11 - grow * 2.2 }, { side * (1.75 + grow * 1.4), -6.9 + grow }, { side * 0.5, -7.9 + grow }, { 0, -7.9 + grow } }, height, color)
		end
	end
end

-- Four hooks that close around the feet of a monster; radius 2.
function DRAW.prey(shape, p)
	for i = 0, 3 do
		local middle = i / 4 * TAU
		local points = {}
		for k = 0, 6 do
			points[k + 1] = out(middle + (k / 6 - 0.5) * 0.95, 2)
		end
		Art.inked(shape, p, points, 0.46)
		polygon(shape, { { sin(middle) * 1.2, -cos(middle) * 1.2 }, { sin(middle - 0.2) * 1.95, -cos(middle - 0.2) * 1.95 }, { sin(middle + 0.2) * 1.95, -cos(middle + 0.2) * 1.95 } }, 0.12, p.light)
	end
end

-- From one monster of a Chain to the next, one stud long.
function DRAW.link(shape, p)
	for layer, color in ipairs({ p.dark, p.light }) do
		local half, height = layer == 1 and 0.3 or 0.15, layer * 0.05
		shape:quad(shape:point(v3(-half, height, 0)), shape:point(v3(half, height, 0)), shape:point(v3(half, height, -1)), shape:point(v3(-half, height, -1)), color)
	end
end

---------------------------------------------------------------- pieces on the floor
local moving, frames = {}, {}
local failed = false

-- One part of a mark. Yields the first time for every drawing.
local function piece(kind, p, a, b)
	local key = string.format("Aim/%s/%.2f/%s/%s%s", kind, a or 0, b or "", p.main:ToHex(), p.light:ToHex())
	local part = MeshKit.part(key, function(shape)
		DRAW[kind](shape, p, a, b)
	end, { twoSided = true })
	part.Anchored, part.CastShadow, part.Material, part.Transparency = true, false, Enum.Material.Neon, 1
	part.Parent = folder
	return { part = part, size = part.Size, center = -part.PivotOffset.Position, scale = Vector3.one, fade = 1 }
end

local function put(one, frame, fade, scale)
	fade = clamp(fade, 0, 1)
	if one.fade ~= fade then
		one.fade = fade
		one.part.Transparency = fade
	end
	if fade >= 1 then
		return
	end
	scale = scale or Vector3.one
	if one.scale ~= scale then
		one.scale = scale
		one.part.Size = (one.size * scale):Max(Vector3.one * 0.02)
	end
	table.insert(moving, one.part)
	table.insert(frames, frame * CFrame.new(one.center * scale))
end

local function hide(list)
	for _, one in ipairs(list) do
		if one.fade < 1 then
			one.fade = 1
			one.part.Transparency = 1
		end
	end
end

-- Lies on three points of the floor: turned by `angle` around the first one.
local function lying(center, one, two, angle, lift)
	local turn = CFrame.Angles(0, -angle, 0)
	local a, b = one - center, two - center
	if math.abs(a.Y) + math.abs(b.Y) < 0.03 then
		return CFrame.new(center + UP * lift) * turn
	end
	local normal = a:Cross(b).Unit
	normal = normal.Y < 0 and -normal or normal
	local axis = UP:Cross(normal)
	local tilt = axis.Magnitude > 1e-4 and CFrame.fromAxisAngle(axis.Unit, math.acos(clamp(normal.Y, -1, 1))) or CFrame.new()
	return CFrame.new(center + UP * lift) * tilt * turn
end

local function ground(point)
	return v3(point.X, Aim.floor(point.X, point.Z), point.Z)
end

local corners = {}
-- Lays whole circles of slices. Each of `rings` = { slices, fade, lift }, all turned alike.
local function lay(rings, center, radius, spin, scale)
	center = ground(center)
	for i = 0, SLICES do
		corners[i] = ground(center + out(spin + i * SLICE, radius))
	end
	local size = scale and v3(scale, 1, scale) or Vector3.one
	for i = 1, SLICES do
		for _, ring in ipairs(rings) do
			if ring[2] < 1 or ring[1][i].fade < 1 then
				put(ring[1][i], lying(center, corners[i - 1], corners[i], spin + (i - 1) * SLICE, ring[3]), ring[2], size)
			end
		end
	end
end

-- Frame on the floor `far` studs along a direction, looking on.
local function along(from, direction, far, lift, step)
	local a, b = ground(from + direction * far), ground(from + direction * (far + (step or 1)))
	return CFrame.lookAt(a + UP * lift, b + UP * lift), (b - a).Magnitude
end

---------------------------------------------------------------- the ghost at the end of a Dash
-- The hero as he stands now, in one flat colour.
local function newGhost(p)
	local character = player.Character
	local look = character and character:FindFirstChild("HeroLook")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not look or not root then
		return nil
	end
	local ghost = { model = Instance.new("Model"), parts = {}, offsets = {}, frames = {} }
	ghost.model.Name = "AimGhost"
	for _, object in ipairs(look:GetDescendants()) do
		if object:IsA("BasePart") and object.Transparency < 0.9 and #ghost.parts < 70 then
			local copy = object:Clone()
			copy:ClearAllChildren()
			copy.Anchored, copy.CanCollide, copy.CanQuery, copy.CanTouch, copy.CastShadow = true, false, false, false, false
			copy.Color, copy.Material, copy.Transparency = p.main, Enum.Material.Neon, 0.72
			copy.Parent = ghost.model
			table.insert(ghost.parts, copy)
			table.insert(ghost.offsets, root.CFrame:ToObjectSpace(object.CFrame))
		end
	end
	local glow = Instance.new("Highlight")
	glow.FillColor, glow.FillTransparency, glow.OutlineColor, glow.OutlineTransparency = p.main, 0.45, p.white, 0
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Parent = ghost.model
	ghost.high = root.Position.Y - (Aim.feet and Aim.feet.Y or root.Position.Y - 3)
	ghost.model.Parent = folder
	return ghost
end

local function moveGhost(ghost, at, direction)
	local frame = CFrame.lookAt(at + UP * ghost.high, at + UP * ghost.high + direction)
	for i, offset in ipairs(ghost.offsets) do
		ghost.frames[i] = frame * offset
	end
	workspace:BulkMoveTo(ghost.parts, ghost.frames, Enum.BulkMoveMode.FireCFrameChanged)
end

---------------------------------------------------------------- one set of marks per button
local sets = {} -- [which] = { skill, palette, shape, pieces, show, full, spot, burst }

local function paletteOf(skill)
	return skill.Ultimate and Energy.palette(Palettes.Class[skill.Class].glow) or Art.palette(skill)
end

local function circle(set, kind, radius, thirds)
	local list = {}
	for i = 1, SLICES do
		list[i] = piece(kind, set.palette, radius, thirds and (i - 1) % 3 + 1)
		table.insert(set.pieces, list[i])
	end
	return list
end

local function several(set, count, kind, a)
	local list = {}
	for i = 1, count do
		list[i] = piece(kind, set.palette, a)
		table.insert(set.pieces, list[i])
	end
	return list
end

local SMALLEST = 4.4 -- circle of a skill that touches only the hero

-- Bakes what the shape needs. Yields.
local function build(set)
	local skill = set.skill
	local shape, radius = Aim.shape(skill)
	set.shape, set.radius = shape, math.max(radius, SMALLEST)
	if shape == "spot" or shape == "around" then
		set.rim, set.flare, set.pool = circle(set, "rim", set.radius, true), circle(set, "flare", set.radius, true), circle(set, "pool", set.radius)
		set.notches = several(set, 4, "chevron", clamp(set.radius * 0.16, 1.2, 2.6))
		if shape == "spot" then
			set.heart = several(set, 1, "heart")[1]
			set.reach = circle(set, "reach", skill.Range)
		end
	elseif shape == "lane" then
		local count = math.max(2, math.floor(skill.Range / STRETCH + 0.5))
		set.edge, set.strip = several(set, count, "edge", skill.Width), several(set, count, "strip", skill.Width)
		set.cap = several(set, 1, "cap", skill.Width)[1]
		set.gap = clamp(skill.Width * 0.7, 4.5, 8)
		set.chevrons = several(set, math.floor(skill.Range / set.gap), "chevron", clamp(skill.Width * 0.5, 1.6, 5.5))
	else
		set.arrow = several(set, 1, "arrow")[1]
		set.reach = circle(set, "reach", skill.Range)
		set.preys = several(set, math.min(skill.Hits, PREYS), "prey")
		set.links = skill.Kind == "Chain" and several(set, math.min(skill.Hits, PREYS), "link") or {}
	end
	set.ready = true
end

local function drop(set)
	set.gone = true
	for _, one in ipairs(set.pieces) do
		one.part:Destroy()
	end
	if set.ghost then
		set.ghost.model:Destroy()
	end
end

-- The set of a button for its skill of now; nil while it is being baked.
local function setOf(which)
	local skill = Aim.skill(which)
	local set = sets[which]
	if set and set.skill ~= skill then
		if not set.ready and not set.failed then
			return nil -- the old one first
		end
		drop(set)
		set, sets[which] = nil, nil
	end
	if not skill or failed then
		return nil
	end
	if not set then
		set = { which = which, skill = skill, palette = paletteOf(skill), pieces = {}, show = 0, full = 0, burst = -10 }
		sets[which] = set
		task.spawn(function()
			local ok, problem = pcall(build, set)
			if not ok then
				warn("[Aim] " .. tostring(problem))
				set.failed, failed = true, true -- no meshes here: the crosshair alone
			end
		end)
	end
	return set.ready and set or nil
end

---------------------------------------------------------------- drawing a set
local PLACE = {}

-- full: 0 = the discreet mark, 1 = the whole; burst: 0..1 while it was just cast, else nil
local function drawCircle(set, spot, now, show, full, burst)
	local center = spot.shape == "spot" and spot.point or Aim.feet or spot.from
	local grow = burst and 1 + 0.07 * burst or 1 + 0.12 * (1 - full) * (1 - full) * (full > 0.02 and 1 or 0)
	local breath = 0.05 * sin(now * 5)
	local gone = burst or 0
	local thin = clamp(14 / set.radius, 0.45, 1) -- a wide circle must not dye the whole screen
	lay({
		{ set.rim, 1 - show * (0.4 + 0.6 * full) * (1 - gone), LIFT },
		{ set.flare, 1 - show * full * (0.55 + breath) * (1 - gone), LIFT - 0.03 },
		{ set.pool, 1 - show * full * (burst and 0.6 or 0.2 + breath * 0.5) * thin * (1 - gone), LIFT - 0.07 },
	}, center, set.radius, now * 0.5 % TAU, grow)
	for i, notch in ipairs(set.notches) do -- they point at the middle and close in
		local angle = i / 4 * TAU - now * 0.7
		local at = ground(center + out(angle, set.radius * (0.8 + 0.05 * sin(now * 6)) * grow))
		put(notch, CFrame.new(at + UP * (LIFT + 0.02)) * CFrame.Angles(0, -angle + math.pi, 0), 1 - show * full * (1 - gone))
	end
	if set.heart then
		local size = 0.9 + 0.12 * sin(now * 6)
		put(set.heart, CFrame.new(ground(center) + UP * (LIFT + 0.02)) * CFrame.Angles(0, now * 1.4, 0), 1 - show * (0.35 + 0.65 * full) * (1 - gone), v3(size, 1, size))
	end
	if set.reach then
		local at = Aim.feet or spot.from
		lay({ { set.reach, 1 - show * full * (spot.beyond and 0.95 or 0.6) * (1 - gone), LIFT - 0.02 } }, at, spot.range, now * 0.05 % TAU)
	end
end
PLACE.spot, PLACE.around = drawCircle, drawCircle

function PLACE.lane(set, spot, now, show, full, burst)
	local from, direction = burst and spot.from or Aim.feet or spot.from, spot.direction
	local gone = burst or 0
	local count = #set.edge
	local long = spot.range / count
	for i = 1, count do
		local frame, length = along(from, direction, (i - 1) * long, LIFT, long)
		local near = clamp((i - 0.4) / 2, 0.25, 1) -- it fades in from the hero
		put(set.edge[i], frame, 1 - show * (0.3 + 0.7 * full) * near * (1 - gone), v3(1, 1, length))
		put(set.strip[i], frame * CFrame.new(0, -0.07, 0), 1 - show * full * (burst and 0.65 or 0.2) * near * (1 - gone), v3(1, 1, length))
	end
	put(set.cap, (along(from, direction, spot.range, LIFT + 0.01)), 1 - show * (0.3 + 0.7 * full) * (1 - gone))
	local run = (now * 11 + (burst or 0) * 12) % set.gap
	for i, chevron in ipairs(set.chevrons) do
		local far = (i - 1) * set.gap + run
		local edge = math.min((far - 1.5) / 4, (spot.range - 1 - far) / 3, 1)
		put(chevron, (along(from, direction, far, LIFT + 0.01)), edge <= 0 and 1 or 1 - show * edge * (0.25 + 0.7 * full) * (1 - gone))
	end
	if set.skill.Kind == "Dash" then
		local wanted = show * full > 0.3 and not burst
		if wanted and not set.ghost then
			set.ghost = newGhost(set.palette)
		elseif not wanted and set.ghost then
			set.ghost.model:Destroy()
			set.ghost = nil
		end
		if set.ghost then
			moveGhost(set.ghost, ground(from + direction * Aim.way(direction, spot.range)), direction)
		end
	end
end

function PLACE.shots(set, spot, now, show, full, burst)
	local gone = burst or 0
	local from = burst and spot.from or Aim.feet or spot.from
	local long = math.min(1, spot.range / 16) * (1 + 0.05 * sin(now * 7)) + gone * 0.4
	local frame = along(from, spot.direction, 3, LIFT, 11 * long)
	put(set.arrow, frame, 1 - show * (0.4 + 0.6 * full) * (1 - gone), v3(1, 1, long))
	lay({ { set.reach, 1 - show * full * 0.6 * (1 - gone), LIFT - 0.02 } }, from, spot.range, now * 0.05 % TAU)
	local marked, before = {}, nil
	local used, joined = 0, 0
	for _, monster in ipairs(spot.preys) do
		if not marked[monster] and used < #set.preys and monster.root.Parent then
			marked[monster] = true
			used += 1
			local at = ground(monster.root.Position)
			local size = (monster.wide + 1.1) / 2 * (1 + 0.5 * (1 - full) + 0.06 * sin(now * 8 + used))
			put(set.preys[used], CFrame.new(at + UP * LIFT) * CFrame.Angles(0, now * 1.6 + used, 0), 1 - show * (0.3 + 0.7 * full) * (1 - gone), v3(size, 1, size))
			if before and set.links[used] then
				joined = used
				local way = at - before
				put(set.links[used], CFrame.lookAt(before + UP * (LIFT - 0.02), at + UP * (LIFT - 0.02)), 1 - show * full * 0.85 * (1 - gone), v3(1, 1, math.max(way.Magnitude, 0.1)))
			end
			before = at
		end
	end
	for i = used + 1, #set.preys do
		put(set.preys[i], CFrame.new(), 1)
	end
	for i, link in ipairs(set.links) do
		if i > joined or i < 2 then
			put(link, CFrame.new(), 1)
		end
	end
end

---------------------------------------------------------------- light on the monsters
local glows = {}
for i = 1, GLOWS do
	local glow = Instance.new("Highlight")
	glow.Enabled = false
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Parent = folder
	glows[i] = glow
end

local function light(preys, palette, strength, now)
	local used = 0
	local done = {}
	for _, monster in ipairs(preys) do
		if used >= GLOWS then
			break
		elseif not done[monster] and monster.model.Parent then
			done[monster] = true
			used += 1
			local glow = glows[used]
			if glow.Adornee ~= monster.model then
				glow.Adornee = monster.model
			end
			glow.FillColor, glow.OutlineColor = palette.main, palette.light
			glow.FillTransparency = 1 - strength * (0.42 + 0.12 * sin(now * 9))
			glow.OutlineTransparency = 1 - strength
			glow.Enabled = true
		end
	end
	for i = used + 1, GLOWS do
		if glows[i].Enabled then
			glows[i].Enabled, glows[i].Adornee = false, nil
		end
	end
end

---------------------------------------------------------------- every frame on the floor
local BURST = 0.28 -- seconds a mark stays after its cast
local lastCast

local function approach(value, goal, dt, speed)
	value += (goal - value) * (1 - math.exp(-dt * speed))
	return math.abs(goal - value) < 0.01 and goal or value
end

local function drawFloor(dt)
	local now = os.clock()
	if Aim.cast ~= lastCast then
		lastCast = Aim.cast
		local set = sets[lastCast.spot.which]
		if set then
			set.burst, set.spot = lastCast.at, lastCast.spot
			set.show, set.full = 1, 1
		end
	end
	local free = Aim.free()
	local held = free and Aim.held or nil
	local lit, colors, strength = nil, nil, 0
	for _, which in ipairs({ "First", "Second", "Ultimate" }) do
		local mine = held and held.which == which
		local idle = which == "First" and free and Aim.fight and not held and Aim.ready("First")
		local set = (mine or Aim.fight or sets[which]) and setOf(which)
		if set then
			local burst = (now - set.burst) / BURST
			if burst < 1 and not mine then
				PLACE[set.shape](set, set.spot, now, 1, 1, clamp(burst, 0, 1))
				if burst < 0.6 then
					lit, colors, strength = set.spot.preys, set.palette, 1
				end
				set.show, set.full = 0, 0
			else
				set.show = approach(set.show, (mine or idle) and 1 or 0, dt, 16)
				set.full = approach(set.full, mine and (held.back and 0.12 or 1) or 0, dt, 18)
				if mine or idle then
					set.spot = Aim.spot(which) or set.spot
				end
				if set.show > 0.02 and set.spot and (Aim.feet or not idle) then
					PLACE[set.shape](set, set.spot, now, set.show, set.full, nil)
					if mine and not held.back then
						lit, colors, strength = set.spot.preys, set.palette, set.full
					end
				else
					hide(set.pieces)
					if set.ghost then
						set.ghost.model:Destroy()
						set.ghost = nil
					end
				end
			end
		end
	end
	light(lit or {}, colors, strength, now)
	if #moving > 0 then
		workspace:BulkMoveTo(moving, frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moving)
		table.clear(frames)
	end
end

---------------------------------------------------------------- the crosshair
local WHITE = Color3.new(1, 1, 1)
local PALE = { glow = Color3.fromRGB(196, 196, 196), glowLight = WHITE, deep = Color3.fromRGB(120, 120, 120) }

Kit.define("aim/fang", PALE, function(pen) -- brush stroke that points down, at the middle
	pen.shape({ v2(50, 94), v2(36, 44), v2(33, 10), v2(44, 18), v2(52, 6), v2(57, 18), v2(68, 12), v2(63, 46) }, pen.hot, pen.glow)
end)
Kit.define("aim/hook", PALE, function(pen) -- a quarter of a ring, thin at its ends
	local points, inner = {}, {}
	for i = 0, 10 do
		local angle = rad(-45 - 34 + 68 * i / 10)
		local thick = 7 * sin(i / 10 * math.pi) ^ 0.7
		points[i + 1] = v2(50 + cos(angle) * 44, 50 + sin(angle) * 44)
		table.insert(inner, 1, v2(50 + cos(angle) * (43 - thick), 50 + sin(angle) * (43 - thick)))
	end
	pen.shape(table.move(inner, 1, #inner, #points + 1, points), pen.hot)
end)
Kit.define("aim/dot", PALE, function(pen)
	pen.shape({ v2(50, 8), v2(92, 50), v2(50, 92), v2(8, 50) }, pen.hot, pen.glow)
end)
Kit.define("aim/hit", PALE, function(pen) -- a cut that flies out when a blow lands
	pen.shape({ v2(50, 98), v2(40, 58), v2(50, 2), v2(60, 58) }, pen.hot, pen.glow)
end)

local gui = Kit.make("ScreenGui", nil, {
	Name = "VaultCrosshair",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 30,
	Enabled = false,
})
gui.Parent = player:WaitForChild("PlayerGui")
local MIDDLE = v2(0.5, 0.5)
local cross = Kit.make("Frame", gui, { AnchorPoint = MIDDLE, Size = UDim2.fromOffset(120, 120), BackgroundTransparency = 1 })
local crossScale = Kit.make("UIScale", cross)

local function painted(name, size, zIndex)
	return Kit.picture(cross, "aim/" .. name, { AnchorPoint = MIDDLE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size), ZIndex = zIndex })
end
local dot = painted("dot", 13, 3)
local fangs, hooks, cuts = {}, {}, {}
for i = 1, 4 do
	fangs[i], hooks[i], cuts[i] = painted("fang", 25, 2), painted("hook", 74, 1), painted("hit", 30, 4)
end

local tint, spread, lock, twist, hit = Kit.Colors.Text, 29, 0, 0, 0
local iconHidden = false

Remotes.Get("PlayDamageEffect").OnClientEvent:Connect(function(_, _, attacker)
	if attacker and attacker == player.Character then
		hit = 1
	end
end)

local function drawCross(dt)
	local shown = Aim.free() and (Aim.fight or Aim.held ~= nil)
	if shown and not Aim.touch then -- the bar of Roblox's own buttons needs the arrow
		shown = Aim.screen.Y >= GuiService:GetGuiInset().Y
	end
	gui.Enabled = shown
	local hideIcon = shown and not Aim.touch
	if hideIcon ~= iconHidden then
		iconHidden = hideIcon
		UserInputService.MouseIconEnabled = not hideIcon
	end
	if not shown then
		return
	end
	local now = os.clock()
	local held, over = Aim.held, Aim.over ~= nil
	local set = held and sets[held.which]
	local refused = now - Aim.denied < 0.25
	local goal = (refused or held and held.back) and Color3.fromRGB(150, 142, 142) or over and RED or set and set.palette.light or Kit.Colors.Text
	tint = tint:Lerp(goal, 1 - math.exp(-dt * 20))
	hit = math.max(0, hit - dt * 4.5)
	spread = approach(spread, over and 21 or held and 25 or 29, dt, 18)
	lock = approach(lock, over and 1 or 0, dt, 14)
	twist = approach(twist, held and held.back and 45 or 0, dt, 18) -- an X: letting go does nothing

	local view = workspace.CurrentCamera.ViewportSize
	crossScale.Scale = clamp(view.Y / 760, 0.68, 1.5)
	cross.Position = UDim2.fromOffset(Aim.screen.X + (refused and sin(now * 70) * 5 or 0), Aim.screen.Y)
	cross.Rotation = twist
	dot.ImageColor3 = tint
	local gap = spread + hit * 8
	for i = 1, 4 do
		local angle = (i - 1) * 90
		local way = v2(sin(rad(angle)), -cos(rad(angle)))
		fangs[i].Position = UDim2.new(0.5, way.X * gap, 0.5, way.Y * gap)
		fangs[i].Rotation = angle
		fangs[i].ImageColor3 = tint
		hooks[i].Rotation = angle + now * 60 * lock + 45 * (1 - lock)
		hooks[i].ImageColor3 = tint
		hooks[i].ImageTransparency = 1 - 0.95 * lock
		local side = v2(sin(rad(angle + 45)), -cos(rad(angle + 45)))
		local far = 26 + (1 - hit) * 16
		cuts[i].Visible = hit > 0
		cuts[i].Position = UDim2.new(0.5, side.X * far, 0.5, side.Y * far)
		cuts[i].Rotation = angle + 45
		cuts[i].ImageColor3 = WHITE:Lerp(Kit.Colors.Gold, 1 - hit)
		cuts[i].ImageTransparency = 1 - hit
	end
end

RunService:BindToRenderStep("VaultAimMarks", Enum.RenderPriority.Camera.Value + 5, function(dt)
	drawFloor(dt)
	drawCross(dt)
end)
