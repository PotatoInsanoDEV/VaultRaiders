--!optimize 2
-- The cast of every second skill that strengthens or protects (Kind Buff and Ward).
-- SkillFx plays them; what stays on the hero afterwards is BuffLook.
--
-- A cast is a list of steps { effect, at = seconds after the contact (0), ... }. The effects
-- are the functions of FX below; each one follows the hero and lets go of its own pieces.
-- Large signs stand on the far side of the hero, seen from this camera, so that they never
-- cover him. The rarer the weapon, the more steps and the larger: about 0.6 seconds for a
-- common one, 1.6 for a mythic one.
--
--   BuffArt.of(class, skillId) -> { play = function(cast), pieces = {...}, energy = {...} } or nil

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Client = script.Parent
local Art = require(Client:WaitForChild("SkillArt"):WaitForChild("Kit"))
local Energy = require(Client:WaitForChild("Energy"))
local Kit = require(Client:WaitForChild("VfxKit"))
require(Client:WaitForChild("BuffPieces"))

local v3 = Vector3.new
local sin, cos, rad, clamp = math.sin, math.cos, math.rad, math.clamp
local TAU = math.pi * 2
local UP = Vector3.yAxis
local random = Kit.Random
local place, easeOut, overshoot = Art.place, Art.easeOut, Art.overshoot

local BuffArt = {}

---------------------------------------------------------------- tools
-- Lends `kinds` for `life` seconds: draw(pieces, age, me = CFrame of the hero, ground).
local function show(cast, kinds, life, draw)
	Art.show(cast, kinds, life, function(pieces)
		return function(age)
			local me = Art.stand(cast)
			draw(pieces, age, me, Art.floorOf(cast, me.Position))
		end
	end)
end

-- 0..1: grows with a small overshoot, stays, shrinks.
local function swell(age, life, rise, fall)
	return math.max(overshoot(age / rise), 0.01) * clamp((life - age) / fall, 0.01, 1)
end

local function around(ground, angle, far, high)
	return ground + v3(sin(angle) * far, high or 0, cos(angle) * far)
end

-- Standing on the far side of the hero and facing the camera, `far` studs behind him.
local function beyond(at, far, high)
	local eye = workspace.CurrentCamera.CFrame.Position
	local way = v3(at.X - eye.X, 0, at.Z - eye.Z)
	way = way.Magnitude > 0.1 and way.Unit or -Vector3.zAxis
	local spot = at + way * far + UP * (high or 0)
	return CFrame.lookAt(spot, spot - way)
end

local function facing(at, roll)
	return CFrame.lookAt(at, workspace.CurrentCamera.CFrame.Position) * CFrame.Angles(0, 0, roll or 0)
end

local function copies(cast, kind, count, least)
	return table.create(math.max(least or 1, Art.many(cast, count)), kind)
end

---------------------------------------------------------------- the effects
local FX, NEEDS = {}, {} -- NEEDS[effect] = { pieces, groups of Energy }
local function effect(name, pieces, energy, run)
	NEEDS[name], FX[name] = { pieces, energy }, run
end

-- the release: ring over the floor, broken ground, flash and shake
effect("burst", {}, { "ring", "impact", "glint", "cracks", "slabs", "rocks" }, function(cast, o, big)
	local ground = Art.floorOf(cast, Art.stand(cast).Position)
	local radius = o.radius * big
	Energy.ring(ground + UP * 0.5, cast.palette, { radius = radius, time = o.time or 0.4 })
	if o.crack then
		Energy.cracks(ground, cast.palette, { radius = o.crack * big, time = 1.5, slabs = Art.many(cast, o.slabs or 0), rocks = Art.many(cast, o.rocks or 0) })
	end
	if o.flash then
		Art.thunder(cast, ground, o.flash)
	else
		Art.shake(cast, ground, 0.35, 40)
	end
	Art.dread(cast, ground, radius * 0.7, 4)
end)

effect("ring", {}, { "ring" }, function(cast, o, big)
	local me = Art.stand(cast)
	Energy.ring(me.Position + UP * (o.high or 0), cast.palette, { radius = o.radius * big, time = o.time or 0.4, normal = o.up and me.LookVector or nil })
end)

-- light drawn into the chest while the hero gathers his breath
effect("gather", { "wake" }, {}, function(cast, o)
	local life = o.life or cast.contact
	show(cast, copies(cast, "wake", o.count or 8, 3), life, function(pieces, age, me, ground)
		local heart = me.Position + UP * 0.8
		for i, piece in ipairs(pieces) do
			local run = clamp((age / life - (i % 3) * 0.14) / 0.72, 0, 1)
			local at = around(ground, i * 2.4 + run * 1.2, o.radius * (1 - run * run), 0.4 + i * 1.7 % 5):Lerp(heart, run * run)
			local thick = 0.34 * sin(math.pi * run) + 0.005
			place(piece, CFrame.lookAt(at, heart), v3(thick, thick, 0.02 + 0.3 * sin(math.pi * run)))
		end
	end)
end)

-- torn wind turning around the feet, several storeys high when layers > 1
effect("gale", { "buff.gale" }, {}, function(cast, o, big)
	local life, layers = o.life or 0.7, o.layers or 1
	show(cast, table.create(layers, "buff.gale"), life, function(pieces, age, _, ground)
		for i, piece in ipairs(pieces) do
			local late = (i - 1) * 0.05
			local open = swell(age - late, life - late, 0.18, 0.2)
			local wide = big * o.size * (1 + (o.flare or 0.2) * (i - 1)) * open * (0.8 + 0.3 * age / life)
			place(piece, CFrame.new(ground + UP * (o.tall or 6) * (i - 1) / math.max(layers, 2) * easeOut(age / 0.4)) * CFrame.Angles(0, i * 2.2 - age * (17 - i * 2), rad(i % 2 * 6 - 3)), v3(wide, big * o.size * 0.95 * open, wide))
		end
	end)
end)

-- lines of light that shoot up around the hero
effect("rise", { "wake" }, {}, function(cast, o, big)
	local life, tall = o.life or 0.7, (o.tall or 8) * big
	show(cast, copies(cast, "wake", o.count or 8, 3), life, function(pieces, age, _, ground)
		for i, piece in ipairs(pieces) do
			local run = clamp((age - i % 4 * 0.07) / (life - 0.21), 0, 1)
			local at = around(ground, i * 2.4, o.radius * big * (0.75 + i % 3 * 0.18), run * tall * (0.6 + i % 5 * 0.12))
			local thick = (o.thick or 0.3) * sin(math.pi * run) + 0.005
			place(piece, CFrame.new(at) * CFrame.Angles(rad(90), 0, 0), v3(thick, thick, (0.02 + 0.36 * sin(math.pi * run)) * tall / 8))
		end
	end)
end)

-- crown of flames breaking out of the floor
effect("blaze", { "buff.lick" }, {}, function(cast, o, big)
	local life, count = o.life or 0.9, o.count or 8
	show(cast, copies(cast, "buff.lick", count, 4), life, function(pieces, age, _, ground)
		for i, piece in ipairs(pieces) do
			local late = i % 3 * 0.04
			local open = swell(age - late, life - late, 0.16, 0.3)
			local tall = big * o.tall * (i % 2 == 0 and 1 or 0.64) * (0.9 + 0.12 * sin(age * 21 + i * 2.1)) * open
			local wide = big * (1.2 + o.tall * 0.62) * math.min(open, 1)
			place(piece, CFrame.new(ground) * CFrame.Angles(0, i / #pieces * TAU + age * (o.turn or 1.4), 0) * CFrame.new(0, -0.15, -o.radius * big * (0.7 + 0.3 * easeOut(age / 0.3))) * CFrame.Angles(rad(-10 - 9 * sin(age * 9 + i)), 0, 0), v3(wide, math.max(tall, 0.02), wide))
		end
	end)
end)

-- gem that shuts around the hero
effect("shell", { "buff.shellEdge", "buff.shellGlass" }, { "glint" }, function(cast, o, big)
	local life, size = o.life or 0.9, (o.size or 2.9) * big
	show(cast, { "buff.shellEdge", "buff.shellGlass" }, life, function(pieces, age, _, ground)
		local tall = size * 1.42 -- he floats while he casts
		local close = 1 + 0.9 * (1 - easeOut(age / 0.24))
		local wide = size * close * (age < 0.24 and 1 or 1 + 0.06 * math.max(0, 1 - (age - 0.24) / 0.12))
		local frame = CFrame.new(ground - UP * 0.1) * CFrame.Angles(0, (1 - easeOut(age / 0.3)) * 2.4 + age * 0.25, 0)
		local fade = clamp((age - life + 0.22) / 0.22, 0, 1)
		place(pieces[1], frame, v3(wide, tall, wide), math.max(1 - age / 0.1, fade))
		place(pieces[2], frame, v3(wide, tall, wide) * 0.985, math.max(0.5 + 0.34 * easeOut((age - 0.24) / 0.3), fade))
	end)
	cast.at(cast.contact + (o.at or 0) + 0.22, function()
		local at = Art.stand(cast).Position
		for i = 1, Art.many(cast, 3) do
			Energy.glint(at + v3((i - 2) * size * 0.8, 1 + i % 2 * 2.6, 0), cast.palette, { size = 2.6 })
		end
	end)
end)

-- rings of lightning climbing the body
effect("hoops", { "buff.hoop" }, {}, function(cast, o, big)
	local life, count = o.life or 0.8, o.count or 3
	show(cast, table.create(count, "buff.hoop"), life, function(pieces, age, _, ground)
		for i, piece in ipairs(pieces) do
			local run = (age / life * (o.laps or 1.6) + i / count) % 1
			local open = clamp(age / 0.12, 0.02, 1) * clamp((life - age) / 0.15, 0.02, 1) * math.max(sin(math.pi * run) ^ 0.5, 0.05)
			local wide = o.size * big * open * (1 + 0.1 * sin(run * 9))
			local beat = math.floor(age / 0.05)
			place(piece, CFrame.new(ground + UP * (0.4 + run * (o.tall or 7) * big)) * CFrame.Angles(rad(12) * sin(beat * 1.9 + i), beat * 1.7 + i * 2, rad(12) * cos(beat * 2.3 + i)), v3(wide, o.size * big * 1.1, wide))
		end
	end)
end)

-- drops that spiral in from all around and end in the chest
effect("tears", { "buff.tear" }, {}, function(cast, o, big)
	local life = o.life or 0.8
	show(cast, copies(cast, "buff.tear", o.count or 8, 3), life, function(pieces, age, me, ground)
		local heart = me.Position + UP * 0.8
		local function path(i, run)
			return around(ground, i * 2.4 + run * 2.6, o.radius * big * (1 - run) + 0.4, 0.5 + i % 4 * 1.5 + 2.4 * sin(run * math.pi)):Lerp(heart, run ^ 3)
		end
		for i, piece in ipairs(pieces) do
			local run = clamp((age - i % 4 * 0.07) / (life - 0.28), 0, 1)
			local size = 2.3 * sin(math.pi * clamp(run * 1.1, 0, 1)) ^ 0.7 + 0.01
			place(piece, CFrame.lookAt(path(i, run), path(i, run + 0.03)), v3(size, size, size * 1.3))
		end
	end)
end)

-- crosses of healing light floating up
effect("cures", { "buff.cure" }, {}, function(cast, o, big)
	local life = o.life or 1.1
	show(cast, copies(cast, "buff.cure", o.count or 6, 3), life, function(pieces, age, _, ground)
		for i, piece in ipairs(pieces) do
			local run = clamp((age - i % 4 * 0.09) / (life - 0.36), 0, 1)
			local at = around(ground, i * 2.4 + run * 0.9, o.radius * big * (0.8 + i % 3 * 0.2), 0.6 + easeOut(run) * (4.4 + i % 3 * 1.3) * big)
			place(piece, facing(at, 0.24 * sin(age * 5 + i)), (0.42 + i % 3 * 0.14) * big * math.max(sin(math.pi * run) ^ 0.6, 0.02))
		end
	end)
end)

-- smoke that rolls out of the hero
effect("smoke", { "buff.puff" }, {}, function(cast, o, big)
	local life = o.life or 0.9
	show(cast, copies(cast, "buff.puff", o.count or 7, 3), life, function(pieces, age, _, ground)
		for i, piece in ipairs(pieces) do
			local run = clamp((age - i % 3 * 0.05) / (life - 0.1), 0, 1)
			local far = o.radius * big * easeOut(run) * (0.7 + i % 3 * 0.2)
			local size = (o.size or 1.5) * big * overshoot(run / 0.25) * (1 - run ^ 2.2) * (0.75 + i % 4 * 0.14)
			place(piece, CFrame.new(around(ground, i * 2.4 + run * (o.turn or 1), far, 0.7 + i % 4 * (o.tall or 1.1) * (0.4 + run))) * CFrame.Angles(run, i + run * 2, 0), math.max(size, 0.02))
		end
	end)
end)

-- shields of light that fly out, turn and lock around the hero
effect("guards", { "shield" }, { "glint" }, function(cast, o, big)
	local life, count = o.life or 0.8, o.count or 3
	show(cast, table.create(count, "shield"), life, function(pieces, age, me)
		for i, piece in ipairs(pieces) do
			local far = o.radius * big * (1.7 - 0.7 * overshoot(age / 0.24))
			local size = (o.size or 1.6) * big * swell(age, life, 0.2, 0.2)
			place(piece, CFrame.new(me.Position + UP * 0.3) * CFrame.Angles(0, i / count * TAU + math.pi / count + (1 - easeOut(age / 0.34)) * 3, 0) * CFrame.new(0, 0, -far), size)
		end
	end)
end)

-- plates that fly up from the floor and close into a skin
effect("scales", { "buff.scale" }, { "glint" }, function(cast, o, big)
	local life = o.life or 1
	show(cast, copies(cast, "buff.scale", o.count or 16, 8), life, function(pieces, age, _, ground)
		for i, piece in ipairs(pieces) do
			local row, high = i % 3, 1.3 + i % 3 * 1.9
			local run = easeOut((age - i / #pieces * 0.3) / 0.26)
			local angle = i / #pieces * TAU + (1 - run) * 2.4
			local out = clamp((age - life + 0.24) / 0.24, 0, 1) -- bursts off at the end
			local far = o.radius * big * (1 - (row - 1) ^ 2 * 0.1) + (1 - run) * 6 + out * 4
			local size = (o.size or 1.9) * big * clamp(run * 3, 0.02, 1) * (1 - out * 0.98)
			place(piece, CFrame.new(around(ground, angle, far, high * big * run)) * CFrame.Angles(0, angle, 0) * CFrame.Angles(rad(14 - row * 14) + (1 - run) * 5, 0, 0), size)
		end
	end)
end)

-- stars climbing around the hero in a spiral
effect("stars", { "star" }, {}, function(cast, o, big)
	local life = o.life or 1.1
	show(cast, copies(cast, "star", o.count or 8, 3), life, function(pieces, age, _, ground)
		for i, piece in ipairs(pieces) do
			local run = clamp(age / life * 1.25 - i / #pieces * 0.25, 0, 1)
			local at = around(ground, i / #pieces * TAU + age * 5, o.radius * big * (1.15 - run * 0.4), 0.6 + run * (o.tall or 8) * big)
			place(piece, facing(at, age * 7 + i), (o.size or 0.7) * big * math.max(sin(math.pi * run) ^ 0.5, 0.02))
		end
	end)
end)

-- wheel of rays behind the hero
effect("nimbus", { "buff.nimbus" }, {}, function(cast, o, big)
	local life, size = o.life or 1.1, o.size * big
	show(cast, { "buff.nimbus", o.twin and "buff.nimbus" or nil }, life, function(pieces, age, me)
		local wide = size * swell(age, life, 0.26, 0.2)
		place(pieces[1], beyond(me.Position, 2, o.high or 1.6) * CFrame.Angles(0, 0, age * 0.9), v3(wide, wide, 2))
		if pieces[2] then
			local small = size * 0.64 * swell(age - 0.08, life - 0.08, 0.26, 0.2)
			place(pieces[2], beyond(me.Position, 1.7, o.high or 1.6) * CFrame.Angles(0, 0, 0.13 - age * 1.5), v3(small, small, 2))
		end
	end)
end)

-- wings of light that unfold on the back; ankles = small ones at the feet
effect("wings", { "buff.wingR", "buff.wingL" }, { "glint" }, function(cast, o, big)
	local life, size = o.life or 1.2, o.size * big
	show(cast, { "buff.wingR", "buff.wingL" }, life, function(pieces, age, me, ground)
		local open = overshoot(age / 0.26)
		local beat = 0.24 * math.max(0, 1 - age / life) * sin(age * (o.ankles and 24 or 13))
		local gone = clamp((life - age) / 0.18, 0.02, 1)
		for i, side in ipairs({ 1, -1 }) do
			local root = o.ankles and CFrame.new(ground) * me.Rotation * CFrame.new(side * 0.72 * big, 0.8 * big, 0.2) or me * CFrame.new(side * 0.35, 1.1, 0.75)
			local turn = (1.45 - 1.15 * open + beat) * side
			place(pieces[i], root * CFrame.Angles(0, -turn, side * (o.lift or 0.1)), v3(size * math.max(open, 0.05), size, size) * gone)
		end
	end)
end)

-- bolts between the sky and the hero (from above) or out of him over the floor
effect("bolts", { "bolt1", "bolt2" }, { "impact" }, function(cast, o, big)
	for i = 1, math.max(1, Art.many(cast, o.count)) do
		cast.at(cast.contact + (o.at or 0) + (i - 1) * (o.step or 0.06), function()
			local ground = Art.floorOf(cast, Art.stand(cast).Position)
			local foot = around(ground, i * 2.4, (o.radius or 0) * big)
			if o.out then
				Art.bolt(cast, ground + UP * (3 + i % 3), foot, { width = 0.6 * big, time = 0.26 })
			else
				Art.bolt(cast, foot + v3(random:NextNumber(-4, 4), 30, random:NextNumber(-4, 4)), foot, { width = (o.width or 1) * big, time = 0.3 })
			end
			if o.radius or i == 1 then
				Energy.impact(foot + UP, cast.palette, { size = 2.4 * big, streaks = Art.many(cast, 3), glints = 0, ring = false })
			end
		end)
	end
end)

-- column of light on the hero, wide and transparent enough to see him in it
effect("pillar", {}, { "pillar" }, function(cast, o, big)
	local ground = Art.floorOf(cast, Art.stand(cast).Position)
	local behind = beyond(ground, o.radius * big * 1.5).Position
	Energy.pillar(behind, cast.palette, { radius = o.radius * big, height = o.tall or 46, time = o.life or 0.9 })
end)

effect("rune", { "rune" }, {}, function(cast, o, big)
	local life, radius = o.life or 1.1, o.radius * big / 10
	show(cast, { "rune" }, life, function(pieces, age, _, ground)
		local wide = radius * swell(age, life, 0.2, 0.16)
		place(pieces[1], CFrame.new(ground + UP * 0.12) * CFrame.Angles(0, age * (o.spin or 1.4), 0), v3(wide, 1, wide))
	end)
end)

-- spikes of the element out of the floor
effect("fangs", { "fang", "ice" }, {}, function(cast, o, big)
	Art.fangs(cast, Art.floorOf(cast, Art.stand(cast).Position), o.radius * big, o.count or 8, (o.tall or 5) * big, o.life or 0.8, o.kind)
end)

-- three cuts of claws around the hero
effect("claws", {}, { "slash" }, function(cast, o, big)
	for i = 1, o.count or 3 do
		cast.at(cast.contact + (o.at or 0) + (i - 1) * 0.07, function()
			Art.slash(cast, ({ 38, -34, 8 })[(i - 1) % 3 + 1], i % 2 == 0 and -1 or 1, o.radius * big / cast.big, { turn = i * 120, high = 0.8, time = 0.34 })
		end)
	end
end)

-- one sign behind the hero that lands with weight: eye, hunter, sword
effect("sign", { "buff.eye", "buff.hunter", "sword" }, { "glint" }, function(cast, o, big)
	local life, size = o.life or 1, o.size * big
	show(cast, { o.kind }, life, function(pieces, age, me)
		local far = o.from and (1 - easeOut(age / 0.22)) * o.from or 0
		local wide = size * swell(age, life, o.from and 0.06 or 0.24, 0.16)
		place(pieces[1], beyond(me.Position, o.far or 2.4, (o.high or 2) + far) * CFrame.Angles(0, o.sway and 0.25 * sin(age * 3) or 0, 0), v3(wide, o.kind == "sword" and size or wide, wide))
	end)
	if o.glint then
		cast.at(cast.contact + (o.at or 0) + 0.2, function()
			Energy.glint(beyond(Art.stand(cast).Position, (o.far or 2.4) - 0.5, o.high or 2).Position, cast.palette, { size = o.glint * big, time = 0.45 })
		end)
	end
end)

-- burning heart over the hero that beats twice and bursts into light
effect("heart", { "buff.heart" }, { "ring", "impact" }, function(cast, o, big)
	local life, size, high = o.life or 0.9, o.size * big, o.high or 6.4
	show(cast, { "buff.heart" }, life, function(pieces, age, me)
		local beat = math.max(sin(clamp(age / life * 2 % 1 * 2.2, 0, 1) * math.pi), 0) ^ 2 * 0.34
		local wide = size * (overshoot(age / 0.2) + beat) * clamp((life - age) / 0.1, 0.02, 1)
		place(pieces[1], beyond(me.Position, 1, high) * CFrame.Angles(0, 0.35 * sin(age * 4), 0), math.max(wide, 0.02))
	end)
	for i = 0, 1 do
		cast.at(cast.contact + (o.at or 0) + life * (i * 0.5 + 0.2), function()
			local at = beyond(Art.stand(cast).Position, 1.4, high)
			Energy.ring(at.Position, cast.palette, { radius = size * (2.6 + i), time = 0.34, normal = at.LookVector })
		end)
	end
	cast.at(cast.contact + (o.at or 0) + life - 0.06, function()
		Energy.impact(beyond(Art.stand(cast).Position, 1, high).Position, cast.palette, { size = size * 2.6, streaks = Art.many(cast, 6), glints = Art.many(cast, 3), ring = false })
	end)
end)

-- dragon that winds up around the hero and roars over his head
effect("serpent", { "buff.serpent", "dragon", "dragonJaw" }, {}, function(cast, o, big)
	local life, radius, tall = o.life or 1.5, o.radius * big, o.tall * big
	show(cast, { "buff.serpent", "dragon", "dragonJaw" }, life, function(pieces, age, _, ground)
		local up = easeOut(age / 0.5)
		local gone = clamp((life - age) / 0.2, 0.02, 1)
		local turn = CFrame.new(ground + UP * (0.2 - (1 - up) * 1.5)) * CFrame.Angles(0, -(1 - up) * 5 + age * 1.3, 0)
		local wide = v3(radius, tall * math.max(up, 0.03), radius) * v3(gone, 1, gone)
		place(pieces[1], turn, wide)
		-- the head goes on where the spiral of buff.serpent ends
		local angle = TAU * 1.9
		local tip = turn * CFrame.new(sin(angle) * radius * 0.64 * gone, wide.Y, cos(angle) * radius * 0.64 * gone) * CFrame.Angles(0, angle - math.pi / 2, 0)
		local roar = 0.5 + 0.5 * sin(age * 16)
		local size = radius * 0.235 * gone
		place(pieces[2], tip * CFrame.Angles(rad(14) + rad(9) * roar, 0, 0) * CFrame.new(0, 0, -size), size)
		place(pieces[3], tip * CFrame.Angles(rad(14), 0, 0) * CFrame.new(0, -0.22 * size, -size) * CFrame.Angles(rad(-8 - 30 * roar), 0, 0), size)
	end)
end)

-- head of a great dragon that rises behind the hero, turned half to the camera, and roars
effect("dragon", { "dragon", "dragonJaw" }, { "ring" }, function(cast, o, big)
	local life, size = o.life or 1.3, o.size * big
	local function neck(up)
		return beyond(Art.stand(cast).Position, 3.4 * size - 1, (o.high or 5.4) * big * up) * CFrame.Angles(0, rad(50), 0)
	end
	Art.dragon(cast, life, function(age)
		local up = easeOut(age / 0.36)
		local shake = age > 0.4 and 0.12 * sin(age * 60) or 0
		return neck(up) * CFrame.new(shake, 0, 0) * CFrame.Angles(rad(46 - 44 * up), 0, rad(-6)), size, age < 0.34 and 0.1 or 0.8 + 0.2 * sin(age * 30)
	end)
	cast.at(cast.contact + (o.at or 0) + 0.38, function()
		local mouth = neck(1) * CFrame.new(0, 0, -3 * size)
		for i = 0, 2 do
			task.delay(i * 0.12, Energy.ring, mouth.Position, cast.palette, { radius = size * (2.6 + i * 0.9), time = 0.36, normal = mouth.LookVector })
		end
	end)
end)

-- clock on the floor and another behind the hero; the hands run backwards, then it jumps
effect("clock", { "buff.dial", "buff.hand" }, { "impact" }, function(cast, o, big)
	local life, radius = o.life or 1.6, o.radius * big / 10
	show(cast, { "buff.dial", "buff.dial", "buff.hand", "buff.hand", "buff.hand", "buff.hand" }, life, function(pieces, age, me, ground)
		local open = swell(age, life, 0.24, 0.12)
		local flat = CFrame.new(ground + UP * 0.12) * CFrame.Angles(0, age * 0.5, 0)
		local tall = beyond(me.Position, 2.6, 2.4) * CFrame.Angles(rad(-90), 0, 0)
		local run = -(age * 4 + math.max(0, age - 0.5) ^ 2 * 22)
		local wide = v3(radius * open, 1, radius * open)
		place(pieces[1], flat, wide)
		place(pieces[2], tall, wide * 0.62)
		for i, dial in ipairs({ flat, tall }) do
			local k = i == 1 and 1 or 0.62
			place(pieces[i * 2 + 1], dial * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, -run, 0), v3(wide.X * 0.9, 1, wide.Z * 0.82) * v3(k, 1, k))
			place(pieces[i * 2 + 2], dial * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, -run / 5 + 1, 0), v3(wide.X * 1.3, 1, wide.Z * 0.54) * v3(k, 1, k))
		end
	end)
end)

-- circle of light columns, like a temple
effect("temple", { "buff.shaft" }, {}, function(cast, o, big)
	local life, count = o.life or 1.4, o.count or 6
	show(cast, table.create(count, "buff.shaft"), life, function(pieces, age, _, ground)
		for i, piece in ipairs(pieces) do
			local late = (i - 1) * 0.04
			local up = overshoot((age - late) / 0.22) * clamp((life - age) / 0.2, 0.01, 1)
			local at = around(ground, (i + 0.5) / count * TAU, o.radius * big)
			local size = (o.tall or 9) * big / 10 * (Kit.isNear(at) and 0.4 or 1) -- low in front of the camera
			place(piece, CFrame.new(at), v3(size, size * math.max(up, 0.01), size))
		end
	end)
end)

-- standard that falls beside the hero and stays planted
effect("banner", { "buff.pennant" }, { "ring", "cracks" }, function(cast, o, big)
	local life, size = o.life or 1.6, o.size * big
	local spot
	show(cast, { "buff.pennant" }, life, function(pieces, age, me, ground)
		spot = spot or beyond(ground, 2.4) * CFrame.new(-2.2, 0, 0)
		local drop = (1 - clamp(age / 0.16, 0, 1)) * 16
		local gone = clamp((life - age) / 0.2, 0.02, 1)
		place(pieces[1], spot * CFrame.new(0, drop, 0) * CFrame.Angles(0, 0.2 * sin(age * 5), rad(4)), v3(size * gone, size, size * gone))
	end)
	cast.at(cast.contact + (o.at or 0) + 0.16, function()
		if spot then
			Energy.ring(spot.Position + UP * 0.4, cast.palette, { radius = 7 * big, time = 0.36 })
			Energy.cracks(spot.Position, cast.palette, { radius = 5 * big, time = 1.3, slabs = Art.many(cast, 4), rocks = 0 })
			Art.shake(cast, spot.Position, 0.7, 50)
		end
	end)
end)

-- crystals that circle the hero and meet over his head
effect("gems", { "lance" }, { "glint", "impact" }, function(cast, o, big)
	local life, count = o.life or 0.8, o.count or 6
	show(cast, table.create(count, "lance"), life, function(pieces, age, _, ground)
		local run = easeOut((age - 0.2) / (life - 0.3))
		for i, piece in ipairs(pieces) do
			local at = around(ground, i / count * TAU + age * 8, o.radius * big * (1 - run * 0.9), 1 + run * 6.4 * big)
			local size = (o.size or 0.3) * big * swell(age, life, 0.14, 0.08)
			place(piece, CFrame.new(at) * CFrame.Angles(0, i, 0), size)
		end
	end)
	cast.at(cast.contact + (o.at or 0) + life - 0.06, function()
		local at = Art.stand(cast).Position + UP * 5
		Energy.impact(at, cast.palette, { size = 4 * big, streaks = Art.many(cast, 6), glints = 2, ring = false })
		Energy.glint(at, cast.palette, { size = 9 * big, time = 0.4 })
	end)
end)

-- arrows let loose one after the other in a fan over the hero
effect("quiver", { "wake", "coil" }, { "arrow" }, function(cast, o, big)
	for i = 1, o.count do
		cast.at(cast.contact + (o.at or 0) + (i - 1) * (o.step or 0.06), function()
			local me = Art.stand(cast)
			local way = rad(-62 + 124 * (i * 3 % o.count) / math.max(o.count - 1, 1))
			local from = me.Position + UP * 1.4
			Art.arrow(cast, from, from + (me.RightVector * sin(way) + UP * cos(way) + me.LookVector * 0.25).Unit * 15 * big, 0.3, (o.size or 0.8) * big)
		end)
	end
end)

-- spirit birds that spiral up from the hero
effect("birds", { "hawk" }, {}, function(cast, o, big)
	local life, count = o.life or 0.9, o.count or 3
	show(cast, table.create(count, "hawk"), life, function(pieces, age, _, ground)
		for i, piece in ipairs(pieces) do
			local function path(t)
				return around(ground, i / count * TAU - t * 5, o.radius * big * (0.5 + t * 0.7), 1 + t * (o.tall or 9) * big)
			end
			local run = age / life
			local size = o.size * big * clamp(age / 0.14, 0.05, 1) * clamp((life - age) / 0.16, 0.02, 1)
			place(piece, CFrame.lookAt(path(run), path(run + 0.03)) * CFrame.Angles(0, 0, rad(34)), v3(size * (0.8 + 0.25 * sin(age * 22 + i)), size, size))
		end
	end)
end)

effect("void", { "hole", "whirl", "wake" }, {}, function(cast, o, big)
	local me = Art.stand(cast)
	Art.vortex(cast, beyond(me.Position, o.far or 2.6).Position, o.life or 0.7, { radius = o.radius * big, size = (o.size or 1.8) * big, height = o.high or 4.6 })
end)

effect("sun", { "sun", "corona" }, {}, function(cast, o, big)
	local life = o.life or 1
	Art.sun(cast, life, function(age)
		local at = Art.stand(cast).Position + UP * ((o.high or 7.6) * big + (1 - easeOut(age / 0.3)) * 8)
		return at, o.size * big * swell(age, life, 0.3, 0.16)
	end)
end)

-- silhouettes of the hero in the colours of the element: they drift apart (spread) or one
-- great figure stands behind him (scale)
local function silhouette(cast, scale)
	local look = cast.root and cast.root.Parent and cast.root.Parent:FindFirstChild("HeroLook")
	if not look then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "BuffGhost"
	local feet = cast.root.CFrame * CFrame.new(0, -cast.drop, 0)
	local list = {}
	for _, group in ipairs(look:GetChildren()) do
		if group.Name ~= "WeaponAura" then
			local parts = group:GetDescendants()
			table.insert(parts, group)
			for _, part in ipairs(parts) do
				if part:IsA("BasePart") and part.Transparency < 0.6 and part.Size.Magnitude > 0.7 and #list < 48 then
					local copy = part:Clone()
					copy:ClearAllChildren()
					copy.Anchored, copy.CanCollide, copy.CanQuery, copy.CanTouch, copy.CastShadow = true, false, false, false, false
					copy.Material = Enum.Material.Neon
					copy.Size = part.Size * scale
					copy.LocalTransparencyModifier = 0
					local at = feet:ToObjectSpace(part.CFrame)
					table.insert(list, { part = copy, at = at.Rotation + at.Position * scale })
					copy.Parent = model
				end
			end
		end
	end
	local ink = Instance.new("Highlight")
	ink.FillColor, ink.OutlineColor = cast.palette.main, cast.palette.white
	ink.DepthMode = Enum.HighlightDepthMode.Occluded
	ink.Adornee = model
	ink.Parent = model
	model.Parent = Art.folder
	local ghost = { model = model }
	function ghost.show(frame, fade)
		for _, piece in ipairs(list) do
			piece.part.CFrame = frame * piece.at
			piece.part.Transparency = 0.25 + 0.7 * fade
		end
		ink.FillTransparency, ink.OutlineTransparency = 0.12 + 0.88 * fade, fade
	end
	return ghost
end

effect("ghosts", {}, {}, function(cast, o, big)
	local count = o.count or 2
	if cast.detail < 0.5 or (cast.detail < 1 and count > 1) then
		return
	end
	local life = o.life or 0.7
	local figures = {}
	for i = 1, count do
		figures[i] = silhouette(cast, o.scale or 1)
	end
	if #figures == 0 then
		return
	end
	local began, link = os.clock(), nil
	local function step()
		local age = os.clock() - began
		if age >= life or cast.stopped then
			link:Disconnect()
			for _, ghost in ipairs(figures) do
				ghost.model:Destroy()
			end
			return
		end
		local me = Art.stand(cast)
		local ground = Art.floorOf(cast, me.Position)
		for i, ghost in ipairs(figures) do
			if o.scale then -- the titan
				local up = easeOut(age / 0.4)
				local spot = beyond(ground, o.scale * 1.5).Position - UP * (1 - up) * 6 * o.scale
				ghost.show(CFrame.new(spot) * me.Rotation, math.max(1 - age / 0.3, clamp((age - life + 0.35) / 0.35, 0, 1), 0.12))
			else
				local side = i % 2 == 0 and -1 or 1
				local run = easeOut(age / life)
				local shift = me.RightVector * side * o.spread * big * run * math.ceil(i / 2) - me.LookVector * run * (o.back or 0)
				ghost.show(CFrame.new(ground + shift) * me.Rotation, clamp(0.15 + age / life * 0.95, 0, 1))
			end
		end
	end
	link = RunService.RenderStepped:Connect(step)
	step()
end)

-- the gift for the whole group: a wave as wide as the skill reaches and a light on each ally
effect("party", { "wake", "buff.gale" }, { "ring", "glint" }, function(cast)
	local reach = cast.skill.Buff and cast.skill.Buff.Party or 20
	local center = Art.stand(cast).Position
	Energy.ring(Art.floorOf(cast, center) + UP * 0.7, cast.palette, { radius = reach, time = 0.7 })
	for _, player in ipairs(Players:GetPlayers()) do
		local friend = player.Character
		local root = friend and friend:FindFirstChild("HumanoidRootPart")
		if root and root ~= cast.root and (root.Position - center).Magnitude <= reach then
			cast.at(cast.contact + 0.15 + (root.Position - center).Magnitude / reach * 0.35, function()
				if not root.Parent then
					return
				end
				Art.show(cast, { "buff.gale", "wake", "wake", "wake", "wake", "wake" }, 0.8, function(pieces)
					return function(age)
						local ground = root.Position - UP * cast.drop
						local open = swell(age, 0.8, 0.16, 0.24)
						place(pieces[1], CFrame.new(ground) * CFrame.Angles(0, -age * 14, 0), v3(2.4, 2.4, 2.4) * open)
						for i = 2, 6 do
							local run = clamp((age - i % 3 * 0.08) / 0.62, 0, 1)
							local thick = 0.34 * sin(math.pi * run) + 0.005
							place(pieces[i], CFrame.new(around(ground, i * 1.26, 1.7, run * 7)) * CFrame.Angles(rad(90), 0, 0), v3(thick, thick, 0.02 + 0.4 * sin(math.pi * run)))
						end
					end
				end)
				Energy.glint(root.Position + UP * 4.6, cast.palette, { size = 4.4, time = 0.5 })
			end)
		end
	end
end)

-- each later hit of a skill that burns around the hero
effect("pulse", { "buff.lick" }, { "ring" }, function(cast)
	local radius = cast.skill.Radius
	cast.hits(function(n)
		if n > 1 then
			local ground = Art.floorOf(cast, Art.stand(cast).Position)
			Energy.ring(ground + UP * 0.4, cast.palette, { radius = radius, time = 0.36 })
			FX.blaze(cast, { count = 6, radius = radius * 0.62, tall = 2.6, life = 0.5 }, 1)
		end
	end)
end)

---------------------------------------------------------------- the 39 casts
local CASTS = {
	Warrior = {
		RustySword2 = { -- breath drawn in, let go as wind
			{ "gather", at = -0.3, radius = 6, count = 8, life = 0.34 }, { "burst", radius = 6 }, { "gale", size = 2.4, layers = 2, tall = 3.4, life = 0.75 }, { "rise", radius = 1.9, count = 5, tall = 6 },
		},
		IronSword2 = { -- the blood boils
			{ "gather", at = -0.3, radius = 4, count = 6, life = 0.34 }, { "burst", radius = 6, crack = 5 }, { "blaze", radius = 1.9, tall = 4.2, count = 9, life = 0.8 }, { "claws", radius = 3, count = 1, at = 0.06 },
		},
		SoldierSword2 = { { "guards", at = -0.1, radius = 2.7, count = 3, size = 1.5, life = 0.95 }, { "burst", radius = 6, crack = 4.5, slabs = 4, at = 0.1 }, { "ring", radius = 3.4, up = true, at = 0.12 } },
		KnightBlade2 = { -- the sword of the oath comes down behind him
			{ "sign", at = -0.12, kind = "sword", size = 1.15, high = -1.4, far = 2.6, from = 22, life = 1.35, glint = 7 }, { "burst", radius = 9, crack = 8, slabs = 5, at = 0.08, flash = 0.8 }, { "fangs", radius = 3.6, count = 8, tall = 3.4, kind = "ice", at = 0.08, life = 0.9 }, { "guards", radius = 2.9, count = 2, size = 1.5, at = 0.24, life = 0.9 }, { "blaze", radius = 2, tall = 3.6, count = 7, at = 0.2, life = 0.8 },
		},
		RedcliffSword2 = {
			{ "claws", radius = 4.6, count = 3 }, { "burst", radius = 8, crack = 6, at = 0.1, flash = 0.6 }, { "hoops", size = 2.4, count = 3, at = 0.1, life = 0.8 }, { "tears", radius = 5.5, count = 9, at = 0.1, life = 0.95 }, { "blaze", radius = 1.9, tall = 3, count = 6, at = 0.1 },
		},
		FlameEdge2 = {
			{ "gather", at = -0.32, radius = 7, count = 9, life = 0.36 }, { "heart", at = -0.1, size = 1.4, life = 0.85 }, { "burst", radius = 10, crack = 9, slabs = 6, rocks = 5, flash = 1 }, { "blaze", radius = 2.4, tall = 6, count = 12, life = 1.2 }, { "blaze", radius = 5.6, tall = 3.6, count = 10, life = 0.9, at = 0.1, turn = -2 }, { "pulse" },
		},
		StormCleaver2 = {
			{ "bolts", at = -0.05, count = 1, width = 1.7 }, { "burst", radius = 11, crack = 8, flash = 1 }, { "bolts", at = 0.08, count = 6, radius = 6, out = true, step = 0.05 }, { "hoops", size = 2.6, count = 4, life = 1.1, laps = 2.4 }, { "gale", size = 3.2, layers = 2, tall = 3, life = 0.95 }, { "ghosts", count = 4, spread = 3.4, life = 0.6, at = 0.12 },
		},
		SolarBrand2 = {
			{ "sun", at = -0.3, size = 1.7, life = 1.5, high = 8.4 }, { "burst", radius = 14, crack = 9, flash = 1.1 }, { "pillar", radius = 3, life = 1 }, { "nimbus", size = 5.4, high = 1.4, life = 1.3, twin = true }, { "shell", size = 2.9, life = 1.2, at = 0.1 }, { "cures", radius = 3.4, count = 9, life = 1.3, at = 0.16 },
		},
		DragonFury2 = { -- the dragon in his blood
			{ "gather", at = -0.34, radius = 9, count = 12, life = 0.38 }, { "burst", radius = 18, crack = 12, slabs = 6, rocks = 8, flash = 1.6 }, { "pillar", radius = 3.4, life = 1.2 }, { "dragon", size = 1.7, high = 6.4, life = 1.5, at = 0.04 }, { "blaze", radius = 2.5, tall = 7.6, count = 13, life = 1.5 }, { "blaze", radius = 7, tall = 5, count = 12, life = 1, at = 0.12, turn = -2.4 }, { "claws", radius = 6, count = 3, at = 0.3 }, { "gale", size = 4.4, layers = 2, tall = 3, life = 1.2, at = 0.2 },
		},
		CelestialEdge2 = { -- he becomes a star
			{ "gather", at = -0.34, radius = 11, count = 14, life = 0.38 }, { "burst", radius = 19, crack = 10, flash = 1.6 }, { "rune", radius = 10, life = 1.6 }, { "pillar", radius = 3.6, life = 1.3 }, { "nimbus", size = 7, high = 1.8, life = 1.6, twin = true, at = 0.08 }, { "wings", size = 1.5, life = 1.5, at = 0.2 }, { "stars", radius = 4.4, count = 12, life = 1.6, tall = 9, size = 0.85 }, { "shell", size = 3, life = 1.2, at = 0.36 }, { "burst", radius = 11, at = 0.6 },
		},
	},
	Mage = {
		RustySword2 = { { "rune", radius = 4.6, life = 0.95, at = -0.2 }, { "burst", radius = 5.5 }, { "hoops", size = 2, count = 3, life = 0.8 }, { "rise", radius = 1.8, count = 6, tall = 7 } },
		IronSword2 = { { "ghosts", count = 2, spread = 3, back = 1, life = 0.75 }, { "burst", radius = 5.5 }, { "wings", ankles = true, size = 0.42, life = 0.95 }, { "gale", size = 2.2, layers = 2, tall = 3, life = 0.75 } },
		SoldierSword2 = { { "rune", radius = 4.4, life = 1, at = -0.2 }, { "guards", at = -0.06, radius = 3, count = 5, size = 1.5, life = 1 }, { "burst", radius = 6, at = 0.12 } },
		KnightBlade2 = { { "gems", at = -0.3, radius = 4.4, count = 6, size = 0.34, life = 0.85 }, { "rune", radius = 6, life = 1.3, at = -0.3 }, { "burst", radius = 9, crack = 6, at = 0.5, flash = 0.7 }, { "blaze", radius = 2, tall = 4.4, count = 8, at = 0.5, life = 0.8 } },
		RedcliffSword2 = { { "rune", radius = 7, life = 1.35, at = -0.3, spin = -1.6 }, { "fangs", radius = 4.4, count = 9, tall = 5, life = 0.9 }, { "burst", radius = 8, flash = 0.6 }, { "tears", radius = 6.4, count = 11, life = 1.05, at = 0.06 }, { "blaze", radius = 1.9, tall = 3.4, count = 6, at = 0.3 } },
		StormCleaver2 = { { "bolts", at = -0.1, count = 3, radius = 1.2, width = 1.2, step = 0.07 }, { "burst", radius = 11, crack = 9, flash = 1 }, { "bolts", at = 0.1, count = 9, radius = 7.5, out = true, step = 0.045 }, { "hoops", size = 2.9, count = 5, life = 1.2, laps = 2.6 }, { "blaze", radius = 2.2, tall = 4.8, count = 8, life = 1 } },
		VoidReaper2 = { -- a tear in the world swallows him
			{ "void", at = -0.3, radius = 9, size = 2.6, life = 1, high = 5, far = 3 }, { "ghosts", count = 4, spread = 3.6, back = 1.4, life = 0.95 }, { "smoke", radius = 5.6, count = 11, size = 1.5, life = 1.1 }, { "burst", radius = 14, flash = 1 }, { "shell", size = 2.9, life = 0.9, at = 0.3 }, { "gale", size = 3.4, layers = 2, tall = 3, at = 0.2, life = 0.9 },
		},
		SolarBrand2 = { -- the dawn, for everybody
			{ "rune", radius = 13, life = 1.7, at = -0.34 }, { "burst", radius = 12, flash = 1.1 }, { "party" }, { "sun", at = -0.2, size = 1.5, life = 1.4, high = 8 }, { "nimbus", size = 5.6, high = 1.6, life = 1.4, twin = true }, { "rise", radius = 6.6, count = 12, tall = 11, thick = 0.5, life = 1.2 }, { "cures", radius = 4.4, count = 10, life = 1.4 }, { "blaze", radius = 2.2, tall = 4.4, count = 8, at = 0.2 },
		},
		DragonFury2 = { -- scales of magic close around him and burst into a roar
			{ "rune", radius = 10, life = 1.8, at = -0.36, spin = 2.4 }, { "scales", at = -0.3, radius = 2.6, count = 21, size = 2.1, life = 1.15 }, { "burst", radius = 10, crack = 8, flash = 0.8 }, { "burst", radius = 18, crack = 13, slabs = 8, rocks = 6, at = 0.72, flash = 1.5 }, { "dragon", size = 1.6, high = 6.2, life = 1.15, at = 0.62 }, { "blaze", radius = 2.4, tall = 7, count = 12, at = 0.7, life = 1 }, { "guards", radius = 3.4, count = 4, size = 1.7, at = 0.8, life = 0.8 },
		},
		CelestialEdge2 = { -- time runs back
			{ "clock", at = -0.3, radius = 11, life = 1.7 }, { "burst", radius = 14, flash = 1 }, { "stars", radius = 5, count = 12, life = 1.5, tall = 9, size = 0.8 }, { "hoops", size = 3, count = 4, life = 1.4, laps = 2.8 }, { "shell", size = 3, life = 0.9, at = 0.5 }, { "burst", radius = 19, crack = 9, at = 1.1, flash = 1.5 }, { "nimbus", size = 6.4, high = 1.8, life = 0.8, at = 1.05 }, { "blaze", radius = 2.4, tall = 6, count = 10, at = 1.1, life = 0.9 },
		},
	},
	Archer = {
		RustySword2 = { { "wings", at = -0.1, ankles = true, size = 0.46, life = 1 }, { "burst", radius = 5 }, { "gale", size = 2.2, layers = 1, life = 0.7 }, { "rise", radius = 1.8, count = 4, tall = 5 } },
		IronSword2 = { { "sign", at = -0.2, kind = "buff.eye", size = 2.3, high = 4.7, far = 1, life = 1.05, glint = 6 }, { "ring", radius = 5, high = 4.7, up = true, at = 0.02 }, { "burst", radius = 5.5 }, { "blaze", radius = 1.8, tall = 3.4, count = 7, life = 0.7, at = 0.06 } },
		SoldierSword2 = { { "quiver", at = -0.08, count = 6, size = 0.75, step = 0.055 }, { "burst", radius = 5.5 }, { "hoops", size = 2, count = 3, life = 0.8, laps = 2.2 } },
		RedcliffSword2 = { { "sign", at = -0.16, kind = "buff.eye", size = 2.5, high = 4.8, far = 1.2, life = 1, glint = 6 }, { "claws", radius = 4.4, count = 3, at = 0.06 }, { "burst", radius = 8, crack = 6, flash = 0.6 }, { "tears", radius = 5.6, count = 9, life = 0.95, at = 0.1 }, { "gale", size = 2.7, layers = 2, tall = 3, life = 0.85, at = 0.06 } },
		FlameEdge2 = { { "gather", at = -0.4, radius = 7, count = 9, life = 0.44 }, { "burst", radius = 10, crack = 8, slabs = 5, flash = 1 }, { "quiver", count = 7, size = 1.1, step = 0.05 }, { "birds", radius = 4, count = 3, size = 0.62, life = 1.05, at = 0.06 }, { "blaze", radius = 2.4, tall = 6, count = 11, life = 1.15 } },
		StormCleaver2 = { -- he stands in the eye of the storm
			{ "gale", at = -0.2, size = 2.6, layers = 5, tall = 11, flare = 0.34, life = 1.45 }, { "burst", radius = 11, crack = 7, flash = 1 }, { "bolts", at = 0.04, count = 5, radius = 6.5, width = 0.9, step = 0.09 }, { "hoops", size = 2.6, count = 3, life = 1.1, laps = 2.4 }, { "ghosts", count = 2, spread = 3.4, life = 0.6, at = 0.1 },
		},
		VoidReaper2 = { { "smoke", at = -0.16, radius = 5.8, count = 13, size = 1.45, life = 1.35, turn = 2.6, tall = 1.7 }, { "ghosts", count = 4, spread = 3.2, back = 1.6, life = 1, at = 0.06 }, { "burst", radius = 13, flash = 0.8 }, { "birds", radius = 4.6, count = 5, size = 0.5, life = 1.15, at = 0.1 }, { "gale", size = 3.2, layers = 2, tall = 3, life = 1, at = 0.2 }, { "blaze", radius = 2, tall = 4.6, count = 8, at = 0.3 } },
		SolarBrand2 = { { "gather", at = -0.42, radius = 9, count = 12, life = 0.46 }, { "wings", size = 2.15, life = 1.6, at = -0.02 }, { "pillar", radius = 3, life = 1 }, { "burst", radius = 14, crack = 8, flash = 1.1 }, { "nimbus", size = 5, high = 3, life = 1.3, at = 0.06 }, { "shell", size = 2.9, life = 1, at = 0.4 }, { "wings", ankles = true, size = 0.5, life = 1.3, at = 0.1 }, { "gale", size = 3.4, layers = 2, tall = 3, life = 1.1, at = 0.1 } },
		DragonFury2 = { -- the dragon winds around him and roars
			{ "serpent", at = -0.4, radius = 3.7, tall = 8.4, life = 2 }, { "burst", radius = 11, crack = 8, flash = 0.8 }, { "burst", radius = 18, crack = 13, slabs = 8, rocks = 7, at = 0.4, flash = 1.5 }, { "blaze", radius = 2.6, tall = 6.4, count = 12, life = 1.3, at = 0.1 }, { "blaze", radius = 7, tall = 4.6, count = 11, life = 0.9, at = 0.42, turn = -2 }, { "hoops", size = 2.9, count = 4, life = 1.2, laps = 2.4, at = 0.3 }, { "quiver", count = 9, size = 1.2, step = 0.045, at = 0.5 },
		},
		CelestialEdge2 = { -- the hunter of the sky rises behind him
			{ "rune", radius = 10, life = 1.9, at = -0.4 }, { "sign", at = -0.3, kind = "buff.hunter", size = 7, high = 8, far = 5, life = 1.95, glint = 9 }, { "burst", radius = 15, flash = 1.2 }, { "stars", radius = 4.6, count = 12, life = 1.5, tall = 9, size = 0.8 }, { "quiver", count = 9, size = 1.2, step = 0.05, at = 0.3 }, { "gale", size = 3.8, layers = 2, tall = 3, life = 1.3, at = 0.1 }, { "shell", size = 2.9, life = 0.9, at = 0.7 }, { "burst", radius = 19, crack = 9, at = 0.72, flash = 1.5 }, { "hoops", size = 2.8, count = 3, life = 1, at = 0.4 },
		},
	},
	Tank = {
		IronSword2 = { { "scales", at = -0.2, radius = 2.4, count = 15, size = 1.7, life = 0.95 }, { "burst", radius = 6, crack = 5, slabs = 5, at = 0.1 }, { "guards", radius = 3, count = 2, size = 1.4, at = 0.3, life = 0.6 } },
		SoldierSword2 = { { "burst", radius = 7, crack = 5, slabs = 4 }, { "party" }, { "gale", size = 2.9, layers = 2, tall = 3, life = 0.85 }, { "wings", ankles = true, size = 0.52, life = 1 }, { "rise", radius = 2.2, count = 6, tall = 7 } },
		KnightBlade2 = { { "banner", at = -0.16, size = 1.05, life = 1.9 }, { "burst", radius = 8, crack = 5, flash = 0.8 }, { "party", at = 0.06 }, { "fangs", radius = 4, count = 8, tall = 3.6, kind = "ice", at = 0.06, life = 0.9 }, { "blaze", radius = 2.4, tall = 4.2, count = 8, at = 0.16 } },
		RedcliffSword2 = { { "heart", size = 1.3, life = 0.9, high = 6.6 }, { "burst", radius = 8, flash = 0.6 }, { "tears", radius = 5.6, count = 9, life = 0.95 }, { "cures", radius = 3.2, count = 9, life = 1.25, at = 0.16 } },
		FlameEdge2 = { -- three blows of the forge, each one hotter
			{ "burst", at = -0.2, radius = 5, crack = 4 }, { "burst", at = 0, radius = 8, crack = 7, slabs = 5 }, { "blaze", at = -0.16, radius = 2, tall = 3, count = 7, life = 0.6 }, { "burst", at = 0.2, radius = 12, crack = 10, slabs = 7, rocks = 7, flash = 1.1 }, { "blaze", at = 0.2, radius = 2.7, tall = 6.4, count = 12, life = 1.1 }, { "fangs", at = 0.2, radius = 5.6, count = 10, tall = 5.4, life = 0.9 }, { "rise", at = 0.2, radius = 3.4, count = 10, tall = 11, thick = 0.4 },
		},
		VoidReaper2 = { { "void", at = -0.28, radius = 11, size = 2.8, life = 0.9, high = 5.4, far = 3 }, { "burst", radius = 14, crack = 9, flash = 1.1, at = 0.06 }, { "shell", size = 3.2, life = 1.2, at = 0.06 }, { "smoke", radius = 5.4, count = 9, size = 1.8, life = 1 }, { "fangs", radius = 6, count = 10, tall = 6, life = 1, at = 0.1 }, { "rune", radius = 8, life = 1.3, spin = -2.4 } },
		SolarBrand2 = { -- a golden temple around the group
			{ "rune", radius = 13, life = 1.9, at = -0.26 }, { "temple", at = -0.08, radius = 9, count = 6, tall = 11, life = 1.7 }, { "burst", radius = 13, crack = 8, flash = 1.1 }, { "party", at = 0.06 }, { "nimbus", size = 5.6, high = 2, life = 1.5, twin = true, at = 0.08 }, { "cures", radius = 4.4, count = 11, life = 1.5, at = 0.1 }, { "guards", radius = 3.3, count = 4, size = 1.6, life = 1.2, at = 0.2 },
		},
		DragonFury2 = { -- the heart of a dragon starts to beat in him
			{ "heart", at = -0.2, size = 2, life = 0.95, high = 7 }, { "burst", radius = 9, crack = 8, at = 0, flash = 0.8 }, { "burst", radius = 19, crack = 15, slabs = 9, rocks = 8, at = 0.66, flash = 1.6 }, { "dragon", size = 1.8, high = 6.8, life = 1.2, at = 0.62 }, { "blaze", radius = 2.8, tall = 7.4, count = 13, life = 1.2, at = 0.6 }, { "fangs", radius = 7.4, count = 12, tall = 7, life = 1, at = 0.66 }, { "scales", at = 0.2, radius = 2.9, count = 15, size = 1.9, life = 1.1 },
		},
		CelestialEdge2 = { -- the titan stands up behind him
			{ "rune", radius = 13, life = 2, at = -0.26 }, { "ghosts", count = 1, scale = 2.7, life = 1.9, at = -0.1 }, { "burst", radius = 15, crack = 10, flash = 1.2 }, { "stars", radius = 6, count = 13, life = 1.6, tall = 13, size = 1 }, { "nimbus", size = 7, high = 8.5, life = 1.5, at = 0.2, twin = true }, { "shell", size = 3.3, life = 1.1, at = 0.4 }, { "burst", radius = 20, crack = 14, slabs = 8, rocks = 6, at = 0.62, flash = 1.6 }, { "cures", radius = 3.8, count = 9, life = 1.2, at = 0.5 },
		},
	},
}

---------------------------------------------------------------- for SkillFx
local arts = {}
for class, list in pairs(CASTS) do
	arts[class] = {}
	for id, steps in pairs(list) do
		local pieces, energy, seen = {}, {}, {}
		for _, step in ipairs(steps) do
			for kind, names in ipairs(NEEDS[step[1]]) do
				for _, name in ipairs(names) do
					local unused = step[1] == "sign" and name ~= step.kind or step[1] == "fangs" and name ~= (step.kind or "fang")
					if not seen[name] and not unused then
						seen[name] = true
						table.insert(kind == 1 and pieces or energy, name)
					end
				end
			end
		end
		arts[class][id] = {
			pieces = pieces, energy = energy,
			play = function(cast)
				for _, step in ipairs(steps) do
					cast.at(cast.contact + (step.at or 0), FX[step[1]], cast, step, cast.big)
				end
			end,
		}
	end
end

function BuffArt.of(class, skillId)
	return arts[class] and arts[class][skillId] or nil
end

return BuffArt
