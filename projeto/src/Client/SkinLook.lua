-- What an equipped skin puts around a hero: ornaments and wings (Skins/), floor circle,
-- relics in orbit, energy aura and the flourish on a skill. SkinAura.client dresses the
-- players with it, Showcase its model.
--
--   local look = SkinLook.wear(body, class, skinId, { share = 1, parent = folder, stillThere = function })
--       body = a "HeroLook". Yields for the meshes; nil for an unknown skin, or when
--       stillThere() says false afterwards. share: pieces of the aura, 1 = all of them
--   SkinLook.settle(look, near, awake)      aura, circle and relics on or off
--   SkinLook.surround(look, now, parts, frames)   SkinLook.flourish(look)   SkinLook.remove(look)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ItemData = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("ItemData"))
local Energy = require(script.Parent:WaitForChild("Energy"))
local Palettes = require(script.Parent:WaitForChild("Heroes"):WaitForChild("Palettes"))
local Skins = script.Parent:WaitForChild("Skins")
local Regalia = require(Skins:WaitForChild("Regalia"))
local Relics = require(Skins:WaitForChild("Relics"))
local Wings = require(Skins:WaitForChild("Wings"))

local SkinLook = {}

local v3 = Vector3.new
local TAU = math.pi * 2

---------------------------------------------------------------- auras
-- { effect of Energy, options }; `count` shrinks for the other players.
local AURA = {
	CopperSpark = { { "flames", { style = "foot", radius = 1, height = 1.5, count = 4 } } },
	MossDrifter = { { "wisps", { radius = 1.5, height = 2.6, count = 2 } } },
	SlateMist = { { "wisps", { radius = 1.7, height = 2.2, count = 4 } } },
	EmberSoul = { { "flames", { style = "foot", radius = 1.7, height = 2.8, count = 9 } } },
	TideCaller = { { "wisps", { radius = 2.1, height = 4.6, count = 6 } } },
	RoseThorn = { { "wisps", { radius = 2, height = 4, count = 4 } } },
	FrostWarden = { { "flames", { radius = 2.4, height = 3.6, count = 8 } }, { "wisps", { radius = 2.3, height = 5, count = 3 } } },
	StormPulse = { { "flames", { radius = 2.4, height = 3.2, count = 7 } }, { "arcs", { radius = 2.4, height = 5.6, count = 3 } } },
	BloodEclipse = { { "flames", { radius = 2.4, height = 4, count = 9 } }, { "arcs", { radius = 2.4, height = 5, count = 1, black = true } } },
	AstralNova = { { "flames", { radius = 2.7, height = 4.2, count = 9 } }, { "wisps", { radius = 2.6, height = 6, count = 4 } } },
	Sunforged = { { "flames", { radius = 2.8, height = 4.6, count = 11 } } },
	StarEater = { { "flames", { radius = 3, height = 4.8, count = 12 } }, { "rocks", { radius = 4.6, height = 4, count = 4, size = 0.7 } } },
	ThunderKing = { { "flames", { radius = 3, height = 4.6, count = 10 } }, { "arcs", { radius = 3, height = 7, count = 4 } } },
}

-- Pieces of Energy the flourish of each theme needs; the common ones come first.
local FLOURISH = { "ring", "cracks", "rocks", fire = { "flames", "glint" }, ice = { "slabs", "glint" }, storm = { "arcs", "impact" }, void = { "thorns" }, cosmic = { "comet", "impact" } }

local function prepare(look)
	local groups = table.clone(FLOURISH[look.skin.Theme] or {})
	table.move(FLOURISH, 1, 3, #groups + 1, groups)
	if look.tier == 5 then
		table.insert(groups, "ribbon")
	end
	Energy.prepare(look.palette, groups)
end

local function startAura(look)
	for i, entry in ipairs(AURA[look.id] or {}) do
		local options = table.clone(entry[2])
		options.count = math.ceil(options.count * look.share)
		options.drop = 0 -- the Base part is already on the floor
		look.aura[i] = Energy[entry[1]](look.base, look.palette, options)
	end
end

local function stopAura(look)
	for _, handle in ipairs(look.aura) do
		handle:stop()
	end
	table.clear(look.aura)
end

---------------------------------------------------------------- building
function SkinLook.remove(look)
	stopAura(look)
	for _, part in ipairs(look.loose) do
		part:Destroy()
	end
end

function SkinLook.wear(body, class, id, options)
	local skin = id and ItemData.Skins[id]
	if not skin then
		return nil
	end
	local tier = Palettes.tier(id)
	Regalia.wear(body, class, id)
	local wings = Wings.wear(body, class, id)
	local circle, relics = Relics.circle(id), Relics.orbit(id)

	local look = {
		id = id, skin = skin, tier = tier, palette = Energy.palette(skin.Primary), share = options.share or 1,
		wings = wings, circle = circle, relics = relics, loose = {}, aura = {}, seed = math.random() * TAU,
	}
	for _, layer in ipairs(circle) do
		table.insert(look.loose, layer.part)
	end
	for _, relic in ipairs(relics) do
		for _, part in ipairs(relic) do
			table.insert(look.loose, part)
		end
	end
	-- the meshes may have taken a while: the hero may have changed or left meanwhile
	if options.stillThere and not options.stillThere() then
		for _, part in ipairs(look.loose) do
			part:Destroy()
		end
		return nil
	end
	for _, part in ipairs(look.loose) do
		part.Anchored = true
		part.CFrame = body.Base.CFrame
		part.Parent = options.parent
	end
	look.base = body.Base
	if tier >= 3 then
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = skin.Primary, 5 + tier * 1.5, 0.8
		light.Parent = body.Chest
		prepare(look)
	end
	return look
end

---------------------------------------------------------------- moving
-- The aura and the circle rest when far away and while the awakening draws its own.
function SkinLook.settle(look, near, awake)
	local calm = not near or awake
	if calm ~= look.calm then
		look.calm = calm
		if calm then
			stopAura(look)
		else
			startAura(look)
		end
		for _, layer in ipairs(look.circle) do
			layer.part.Transparency = calm and 1 or 0
		end
	end
	if near ~= look.near then
		look.near = near
		for _, relic in ipairs(look.relics) do
			for _, part in ipairs(relic) do
				part.Transparency = near and 0 or 1
			end
		end
	end
end

-- Adds the circle and the relics of this moment to `parts` and `frames`, for BulkMoveTo.
function SkinLook.surround(look, now, parts, frames)
	local floor = look.base.Position
	for i, layer in ipairs(look.circle) do
		table.insert(parts, layer.part)
		table.insert(frames, CFrame.new(floor + v3(0, 0.04 + i * 0.05, 0)) * CFrame.Angles(0, look.seed + now * layer.spin, 0) * layer.part.PivotOffset:Inverse())
	end
	local count = #look.relics
	for i, relic in ipairs(look.relics) do
		local inner = look.tier < 5 or i % 2 == 0 -- the mythic ones keep two orbits
		local angle = look.seed + i / count * TAU + now * (inner and 0.9 or -0.65)
		local far = inner and 2.5 + look.tier * 0.12 or 4
		local high = (inner and 3.2 or 4.4) + math.sin(now * 1.6 + i * 2.1) * 0.45
		local at = CFrame.new(floor + v3(math.sin(angle) * far, high, math.cos(angle) * far)) * CFrame.Angles(0.25 * math.sin(now + i), angle + now * 1.3, 0.25)
		for _, part in ipairs(relic) do
			table.insert(parts, part)
			table.insert(frames, at * part.PivotOffset:Inverse())
		end
	end
end

---------------------------------------------------------------- flourish on skills, Epic and rarer
local flourish = {} -- [theme] = function(ground, palette, tier)

local function around(ground, count, radius, each)
	for i = 1, count do
		local angle = i / count * TAU
		task.delay(0.12 + i * 0.05, each, ground + v3(math.sin(angle), 0, math.cos(angle)) * radius, i)
	end
end

function flourish.fire(ground, palette, tier)
	around(ground, tier + 1, 9, function(point)
		Energy.flames(point, palette, { style = "foot", radius = 0.9, height = 7, count = 5, time = 0.7 })
		Energy.glint(point + v3(0, 5, 0), palette, { size = 2.6 })
	end)
end

function flourish.ice(ground, palette, tier)
	Energy.slabs(ground, palette, { radius = 8, count = tier * 2 + 2, time = 1.1 })
	around(ground, tier + 1, 8, function(point)
		Energy.glint(point + v3(0, 2.5, 0), palette, { size = 3 })
	end)
end

function flourish.storm(ground, palette, tier)
	around(ground, tier + 1, 9, function(point)
		Energy.arc(point + v3(math.random(-6, 6), 32, math.random(-6, 6)), point, palette, { width = 1.3, time = 0.35 })
		Energy.impact(point + v3(0, 1, 0), palette, { size = 2.4, streaks = 2, glints = 1, ring = false })
	end)
end

function flourish.void(ground, palette, tier)
	around(ground, tier + 1, 8, function(point)
		Energy.thorns(ground + v3(0, 0.5, 0), point + v3(0, math.random(2, 7), 0), palette, { width = 1.6, time = 0.5 })
	end)
end

function flourish.cosmic(ground, palette, tier)
	around(ground, tier + 1, 9, function(point, i)
		local star = Energy.projectile("comet", palette, { size = 0.8 })
		star:fly(point + v3(-9, 26, i % 2 * 8 - 4), point, 0.35, function()
			Energy.impact(point + v3(0, 1, 0), palette, { size = 2.6, streaks = 2, glints = 2, ring = false })
		end)
	end)
end

function SkinLook.flourish(look)
	if look.tier < 3 then
		return
	end
	local ground, palette, tier = look.base.Position, look.palette, look.tier
	Energy.ring(ground + v3(0, 0.4, 0), palette, { radius = 6 + tier * 1.5 })
	if tier >= 4 then
		Energy.cracks(ground, palette, { radius = 5 + tier, time = 1.6, slabs = 0, rocks = tier })
	end
	if tier >= 5 then
		Energy.ribbon(look.base, palette, { radius = 6.5, count = 1, speed = 1.6, drop = 0, time = 0.6 })
	end
	local extra = flourish[look.skin.Theme]
	if extra then
		extra(ground, palette, tier)
	end
end

return SkinLook
