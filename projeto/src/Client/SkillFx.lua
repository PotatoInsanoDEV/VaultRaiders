--!optimize 2
-- Plays the drawing of a weapon skill, in the fight or in a demonstration.
--
--   SkillFx.play(class, skillId, originCFrame, target, character or nil, aimed, options) -> cast
--       options = { quiet = no shake, flash or camera kick; drop = studs from the origin
--       down to the floor (2.8, or the caster's own) }. cast.stop() ends it early.
--   SkillFx.prepare(class, skillId)   bakes its meshes ahead; yields until they are ready
--
-- The drawings live in SkillArt/<Class>, the second skills that attack in SkillArt/Second, those of the skills that strengthen (Kind Buff and
-- the second ones of Kind Ward) in BuffArt. In a demonstration, quiet, these also show what
-- stays on the hero (BuffLook) for a while; in the fight BuffAura does. One that is missing or fails is replaced by the
-- simple effect of its Kind below, so a skill always shows something.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local WeaponSkills = require(Modules:WaitForChild("WeaponSkills"))
local PassiveTree = require(Modules:WaitForChild("PassiveTree"))
local Energy = require(script.Parent:WaitForChild("Energy"))
local SkillArt = script.Parent:WaitForChild("SkillArt")
local Art = require(SkillArt:WaitForChild("Kit"))
local BuffArt = require(script.Parent:WaitForChild("BuffArt"))
local BuffLook = require(script.Parent:WaitForChild("BuffLook"))

local v3 = Vector3.new
local sin, cos = math.sin, math.cos
local TAU = math.pi * 2
local UP = Vector3.yAxis

local SkillFx = {}

---------------------------------------------------------------- simple effect of each Kind
local HOT = { Fire = true, Sun = true, Dragon = true }
-- what grows out of the floor and what falls from the sky, by element
local function spikeOf(cast)
	return cast.skill.Element == "Ice" and "ice" or "fang"
end
local function dropOf(cast)
	local kind = ({ Ice = "lance", Star = "star" })[cast.skill.Element] or "sword"
	return kind, (kind == "star" and 2 or 1) * cast.big
end

-- Quake of an area, for the last or only hit of a skill.
local function burst(cast, center, radius, spikes)
	local ground = Art.floorOf(cast, center)
	Art.thunder(cast, ground, 1.5)
	Energy.cracks(ground, cast.palette, { radius = radius * 1.05, time = 2, slabs = Art.many(cast, 8), rocks = Art.many(cast, 5) })
	Energy.ring(ground + UP * 0.8, cast.palette, { radius = radius * 1.1, time = 0.5 })
	Art.blow(cast, ground + UP * 3, radius * 0.55)
	if spikes then
		Art.fangs(cast, ground, radius * 0.8, 10, radius * 0.6, 1.3, spikeOf(cast))
	end
	if HOT[cast.skill.Element] then
		local points = {}
		for i = 1, 4 do
			points[i] = ground + v3(sin(i / 4 * TAU), 0, cos(i / 4 * TAU)) * radius * 0.55
		end
		Art.blaze(cast, points, { time = 1.6 })
	end
	Art.dread(cast, ground, radius, 6)
end

local SIMPLE = {}

function SIMPLE.Nova(cast)
	cast.hits(function()
		burst(cast, Art.stand(cast).Position, cast.skill.Radius, true)
	end)
end

function SIMPLE.Blast(cast)
	local ground = Art.floorOf(cast, cast.target)
	Art.rune(cast, CFrame.new(ground + UP * 0.12), cast.skill.Radius, cast.contact + 0.5, 2)
	cast.hits(function()
		local kind, size = dropOf(cast)
		Art.fall(cast, kind, ground, { size = 1.6 * size, stay = 0.3 })
	end, 0.2)
	cast.hits(function()
		burst(cast, cast.target, cast.skill.Radius, true)
	end)
end

function SIMPLE.Line(cast)
	local width = cast.skill.Width / 2
	cast.at(cast.contact - 0.06, function()
		local from = Art.muzzle(cast, 0, 0.6, 2.5)
		Art.beam(cast, from, v3(cast.target.X, from.Y, cast.target.Z), { width = math.max(width * 0.55, 1.4) * cast.big, time = cast.last - cast.contact + 0.5 })
		Art.gate(cast, from, width + 1.5, cast.last - cast.contact + 0.5)
	end)
	cast.hits(function(n)
		if n == 1 then
			Art.thunder(cast, cast.start, 1)
		end
		for i = 1, 3 do
			local at = cast.start:Lerp(cast.target, i / 3 - 0.1)
			Energy.ring(at, cast.palette, { radius = width * 1.5, time = 0.36, normal = cast.look })
			Art.blow(cast, at + cast.look:Cross(UP) * (i - 2) * width * 0.6, 4)
		end
	end)
end

function SIMPLE.Dash(cast)
	cast.at(cast.contact - Art.DASH_LEAD, function()
		local from, to = cast.start + UP * 0.4, cast.target + UP * 0.4
		Art.beam(cast, from, to, { width = 1.5 * cast.big, time = 0.45, grow = Art.DASH_TIME })
		Art.slash(cast, 12, 1, cast.skill.Width, { ahead = 3, time = 0.45, hold = 0.12, velocity = (to - from) / 0.3 })
	end)
	cast.hits(function()
		Art.shake(cast, cast.target, 0.8, 60)
		for i = 1, 4 do
			task.delay(i * 0.04, function()
				local at = cast.start:Lerp(cast.target, i / 4)
				Energy.cracks(Art.floorOf(cast, at), cast.palette, { radius = cast.skill.Width * 0.8, time = 1.4, slabs = Art.many(cast, 3), rocks = 0 })
				Art.blow(cast, at + UP, 4.6)
				if HOT[cast.skill.Element] then
					Art.blaze(cast, { Art.floorOf(cast, at) }, { time = 1.8 })
				end
			end)
		end
	end)
end

function SIMPLE.Spin(cast)
	cast.hits(function(n)
		local side = n % 2 == 0 and -1 or 1
		Art.slash(cast, 8 * side, 1, cast.skill.Radius, { turn = n * 100, time = 0.34 })
		Art.slash(cast, -8 * side, 1, cast.skill.Radius * 0.75, { turn = n * 100 + 180, high = 1.4, time = 0.34 })
		Energy.ring(Art.floorOf(cast, Art.stand(cast).Position) + UP * 0.4, cast.palette, { radius = cast.skill.Radius, time = 0.34 })
	end, 0.06)
end

function SIMPLE.Rain(cast)
	local radius = cast.skill.Radius
	local center = Art.floorOf(cast, cast.target)
	Art.rune(cast, CFrame.new(center + UP * 0.12), radius, cast.last + 0.4, 1)
	cast.hits(function()
		local kind, size = dropOf(cast)
		for _ = 1, math.max(1, Art.many(cast, 2)) do
			Art.fall(cast, kind, Art.scatter(cast, center, radius * 0.85), { size = size, stay = 0.35, done = function(at)
				Energy.ring(at + UP * 0.4, cast.palette, { radius = 5, time = 0.34 })
				Art.blow(cast, at + UP * 1.5, 4)
			end })
		end
	end, 0.2)
end

function SIMPLE.Vortex(cast)
	local life = cast.last - cast.contact + 0.45
	cast.at(cast.contact - 0.12, function()
		Art.vortex(cast, cast.target, life + 0.12, { radius = cast.skill.Radius, size = 2.6 * cast.big, done = function()
			burst(cast, cast.target, cast.skill.Radius * 0.8, false)
		end })
	end)
end

function SIMPLE.Chain(cast)
	cast.at(cast.contact, function()
		local points = { Art.muzzle(cast, 0.6, 1.4, 1.5) }
		for i, prey in ipairs(Art.preys(cast, cast.skill.Hits)) do
			points[i + 1] = prey.at
		end
		Art.thunder(cast, points[1], 0.8)
		Art.chain(cast, points, { width = 1.2 * cast.big, each = function(_, at)
			Art.blow(cast, at, 5, true)
		end })
	end)
end

function SIMPLE.Volley(cast)
	cast.at(cast.contact - 0.15, function()
		local from = Art.muzzle(cast, 0, 2, 2)
		Energy.ring(from, cast.palette, { radius = 4, time = 0.3, normal = cast.look })
		for _, prey in ipairs(Art.preys(cast, cast.skill.Hits)) do
			Art.arrow(cast, from, prey.at, 0.15, 1.6 * cast.big, nil, function()
				Art.blow(cast, prey.at, 5, true)
			end)
		end
	end)
end

function SIMPLE.Ward(cast)
	local skill = cast.skill
	cast.at(cast.contact, function()
		local ground = Art.floorOf(cast, Art.stand(cast).Position)
		Art.dome(cast, skill.Duration - cast.contact)
		Energy.ring(ground + UP * 0.6, cast.palette, { radius = skill.Taunt or skill.Radius, time = 0.6 })
		if not skill.Damage then
			Art.thunder(cast, ground, 1)
		end
	end)
	if skill.Damage then
		cast.hits(function(n)
			local ground = Art.floorOf(cast, Art.stand(cast).Position)
			if n == 1 then
				burst(cast, ground, skill.Radius, true)
			else
				Energy.ring(ground + UP * 0.6, cast.palette, { radius = skill.Radius, time = 0.4 })
			end
		end)
	end
end

function SIMPLE.Buff(cast)
	cast.at(cast.contact, function()
		local ground = Art.floorOf(cast, Art.stand(cast).Position)
		Art.thunder(cast, ground, 0.6)
		Art.rune(cast, CFrame.new(ground + UP * 0.12), 5 * cast.big, 0.9, 2)
		Energy.ring(ground + UP * 0.6, cast.palette, { radius = 9 * cast.big, time = 0.45 })
		Energy.flames(ground, cast.palette, { style = "body", radius = 2, height = 6 * cast.big, count = Art.many(cast, 8), time = 0.9, drop = 0 })
	end)
end

local ENERGY = { "ring", "impact", "cracks", "slabs", "rocks" }
local NEEDS = { -- [Kind] = pieces, group of Energy besides the common ones
	Nova = { { "fang" } }, Blast = { { "rune", "fang", "wake", "sword" } }, Line = { { "rune", "beam", "coil" } }, Dash = { { "beam", "coil" }, "slash" }, Spin = { {}, "slash" },
	Rain = { { "rune", "wake", "sword" } }, Vortex = { { "hole", "whirl", "wake" } }, Chain = { { "bolt1", "bolt2" } }, Volley = { { "wake" }, "arrow" }, Ward = { Art.DOME }, Buff = { { "rune" }, "flames" },
}

---------------------------------------------------------------- playing
local function listOf(name)
	local ok, list = pcall(require, SkillArt:FindFirstChild(name))
	if not ok then
		warn("[SkillFx] " .. name .. ": " .. tostring(list))
	end
	return ok and list or {}
end

local function artOf(class, skillId)
	local skill = WeaponSkills.Get(class, skillId)
	if skill and skill.Second then
		return (listOf("Second")[class] or {})[skillId] or BuffArt.of(class, skillId)
	end
	return listOf(class)[skillId]
end

-- As large as the server counts it (SkillService): the passives of the caster are in his
-- attribute. The range stays, except for the skills that find their own monsters.
local function sized(skill, character)
	local reach = character and character:GetAttribute("SkillReach") or 1
	if reach == 1 then
		return skill
	end
	local large = PassiveTree.Enlarge(skill, reach)
	if skill.Kind ~= "Chain" and skill.Kind ~= "Volley" then
		large.Range = skill.Range
	end
	return large
end

local WORN = 2.6 -- seconds the lasting look is shown in a demonstration
-- What the buff leaves on the hero, or on the empty place where he would stand.
local function wearFor(cast, skill)
	local kinds = {}
	for kind in pairs(skill.Buff or {}) do
		if table.find(BuffLook.Kinds, kind) then
			table.insert(kinds, kind)
		end
	end
	if skill.Reduction then
		table.insert(kinds, "Guard")
	end
	cast.at(cast.contact + 0.5, function()
		local body = cast.root and BuffLook.bodyOf(cast.root.Parent) or { at = Art.stand(cast) }
		body.drop, body.mine = cast.drop, true
		local looks = {}
		for _, kind in ipairs(kinds) do
			table.insert(looks, BuffLook.wear(kind, body, cast.palette, #kinds > 3))
		end
		local ends = os.clock() + math.min(skill.Duration, WORN)
		while os.clock() < ends and not cast.stopped do
			task.wait()
			for _, look in ipairs(looks) do
				look.level = BuffLook.blink(ends - os.clock())
			end
		end
		for _, look in ipairs(looks) do
			look.stop()
		end
	end)
end

function SkillFx.prepare(class, skillId)
	local skill = WeaponSkills.Get(class, skillId)
	if not skill then
		return
	end
	local art, palette = artOf(class, skillId), Art.palette(skill)
	local needs = NEEDS[skill.Kind]
	Energy.prepare(palette, art and art.energy or ENERGY)
	if not art and needs[2] then
		Energy.prepare(palette, { needs[2] })
	end
	for _, kind in ipairs(art and art.pieces or needs[1]) do
		Art.ready(kind, palette)
		task.wait()
	end
end

function SkillFx.play(class, skillId, origin, target, character, aimed, options)
	local skill = WeaponSkills.Get(class, skillId)
	if not skill then
		return nil
	end
	local art = artOf(class, skillId)
	skill = sized(skill, character)
	local cast = Art.castOf(origin, target, Art.palette(skill), character, {
		skill = skill, class = class, aimed = aimed, quiet = options and options.quiet, drop = options and options.drop,
	})
	if cast.quiet and (skill.Kind == "Buff" or skill.Kind == "Ward" and skill.Second) then
		wearFor(cast, skill)
	end
	local function simple() -- also called by the cast when a later step fails
		cast.failed = nil
		task.spawn(SIMPLE[skill.Kind], cast)
	end
	if not art then
		simple()
		return cast
	end
	cast.failed = simple
	task.spawn(function()
		local ok, message = pcall(art.play, cast)
		if not ok then
			warn("[SkillFx] " .. class .. "." .. skillId .. ": " .. tostring(message))
			if cast.failed then
				simple()
			end
		end
	end)
	return cast
end

return SkillFx
