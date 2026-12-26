--!optimize 2
-- Effect, aura and glow of every weapon. The rarer, the louder: a glint on steel, an edge
-- of light, a living element, a silhouette of power, a spirit that circles the weapon.
--
--   local aura = WeaponAura.wear(weaponModel, class, weaponId, { live = true, mine = true })
--       weaponModel = the "ClassWeapon" made by Arsenal.create. Yields the first time a weapon
--       is seen (meshes). Everything goes into the model "WeaponAura" beside it.
--       live = false: only welded meshes that look right in a still picture; pose or clone
--       the hero afterwards as usual. mine = false: fewer pieces (other players).
--   aura:swing(seconds, power)   a swoosh follows the weapon while it moves fast and the aura
--       flares up; power 1 = a blow, 1.7 = a skill
--   aura:stop()                  not needed when the weapon model is destroyed
--
-- The flip-books are welded to the grip. What flies around it is anchored and placed after the
-- physics step from the pose of that same frame, so nothing lags behind the hand.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local ItemData = require(Modules:WaitForChild("ItemData"))
local MeshKit = require(Modules:WaitForChild("MeshKit"))
local WeaponSkills = require(Modules:WaitForChild("WeaponSkills"))
local Heroes = script.Parent:WaitForChild("Heroes")
local Arsenal = require(Heroes:WaitForChild("Arsenal"))
local Body = require(Heroes:WaitForChild("Body"))
local Auras = script.Parent:WaitForChild("Auras")
local Halo = require(Auras:WaitForChild("Halo"))
local Pieces = require(Auras:WaitForChild("Pieces"))

local WeaponAura = {}
local Aura = {}
Aura.__index = Aura

local v3, rgb = Vector3.new, Color3.fromRGB
local sin, cos, rad, clamp, TAU = math.sin, math.cos, math.rad, math.clamp, math.pi * 2
local NEAR, FAR = 60, 120 -- studs: up to NEAR everything, up to FAR no motes, runes, glints, swooshes or light and slower drawings, then nothing
local MAX_MOTES = 90 -- on the whole screen
local PHONE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local TIER = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5 }

---------------------------------------------------------------- colours, the element's own one is the loudest of each set
local function colours(element, own)
	local main = WeaponSkills.Elements[element].Color
	local c = { main = main, white = rgb(255, 255, 255), second = main }
	for role, color in pairs(own) do
		c[role] = color
	end
	return c
end

local PAINT = {
	Steel = colours("Steel", { ink = rgb(40, 30, 40), deep = rgb(120, 96, 90), hot = rgb(255, 226, 170), main = rgb(255, 214, 140) }),
	Royal = colours("Royal", { ink = rgb(10, 18, 74), deep = rgb(24, 60, 190), hot = rgb(120, 190, 255), white = rgb(226, 242, 255) }),
	Blood = colours("Blood", { ink = rgb(44, 0, 12), deep = rgb(140, 8, 32), hot = rgb(255, 104, 104), white = rgb(255, 206, 190) }),
	Ice = colours("Ice", { ink = rgb(16, 58, 116), deep = rgb(40, 130, 220), hot = rgb(170, 238, 255), white = rgb(240, 253, 255) }),
	Fire = colours("Fire", { ink = rgb(76, 8, 12), deep = rgb(214, 36, 16), hot = rgb(255, 178, 44), white = rgb(255, 244, 172) }),
	Storm = colours("Storm", { ink = rgb(24, 12, 74), deep = rgb(78, 44, 210), hot = rgb(196, 180, 255), white = rgb(246, 243, 255), second = rgb(110, 220, 255) }),
	Void = colours("Void", { ink = rgb(12, 4, 22), deep = rgb(50, 14, 84), hot = rgb(236, 140, 255), white = rgb(250, 214, 255), second = rgb(120, 40, 190) }),
	Sun = colours("Sun", { ink = rgb(140, 56, 4), deep = rgb(236, 128, 10), hot = rgb(255, 232, 120), white = rgb(255, 252, 220) }),
	Dragon = colours("Dragon", { ink = rgb(42, 0, 10), deep = rgb(142, 6, 24), hot = rgb(255, 142, 30), white = rgb(255, 236, 140), second = rgb(255, 196, 60) }),
	Star = colours("Star", { ink = rgb(14, 30, 104), deep = rgb(34, 104, 236), hot = rgb(186, 255, 240), second = rgb(255, 214, 96) }),
}

---------------------------------------------------------------- the flip-book of each weapon, see Auras/Halo
-- rate = drawings per second; bands = { depth from the outside, colour }
local HALO = {
	KnightBlade = { band = 0.2, frames = 1, bands = { { 0, "ink" }, { 0.05, "main" }, { 0.13, "hot" } } },
	RedcliffSword = { kind = "drip", down = true, shy = -0.9, band = 0.17, long = 0.62, wide = 0.12, gap = 0.36, frames = 5, rate = 6, bands = { { 0, "ink" }, { 0.05, "main" }, { 0.18, "hot" } } },
	FrostFang = { kind = "spike", shy = -0.2, band = 0.15, long = 0.62, wide = 0.15, gap = 0.34, frames = 1, bands = { { 0, "ink" }, { 0.045, "main" }, { 0.09, "hot" }, { 0.165, "white" } } },
	FlameEdge = { kind = "flame", band = 0.19, long = 1.05, wide = 0.25, gap = 0.32, travel = 0.9, frames = 6, rate = 10, bands = { { 0, "ink" }, { 0.055, "main" }, { 0.115, "hot" }, { 0.205, "white" } } },
	StormCleaver = { kind = "spike", shy = -0.6, band = 0.17, rough = 0.1, long = 0.75, wide = 0.12, gap = 0.42, frames = 4, rate = 12, bands = { { 0, "ink" }, { 0.05, "main" }, { 0.2, "hot" } } },
	VoidReaper = { kind = "smoke", band = 0.2, long = 1.1, wide = 0.27, gap = 0.44, travel = 0.8, frames = 6, rate = 6.5, bands = { { 0, "ink" }, { 0.03, "main" }, { 0.09, "deep" }, { 0.17, "ink" } } },
	SolarBrand = { kind = "ray", shy = -0.8, band = 0.22, long = 0.95, wide = 0.2, gap = 0.4, frames = 4, rate = 7, bands = { { 0, "ink" }, { 0.05, "main" }, { 0.12, "hot" }, { 0.235, "white" } } },
	DragonFury = { kind = "flame", band = 0.24, long = 1.35, wide = 0.3, gap = 0.34, travel = 1.2, frames = 6, rate = 10, bands = { { 0, "ink" }, { 0.06, "hot" }, { 0.125, "main" }, { 0.24, "deep" } } },
	CelestialEdge = { kind = "ribbon", band = 0.25, long = 1.35, wide = 0.2, gap = 0.4, travel = 0.8, frames = 6, rate = 7, bands = { { 0, "ink" }, { 0.055, "deep" }, { 0.12, "main" }, { 0.265, "white" } } },
}

---------------------------------------------------------------- measuring, once per weapon
local forms = {}
local function formOf(class, id, hand)
	local key = class .. id .. hand
	if not forms[key] then
		forms[key] = Halo.form(Arsenal.drawing(class, id), hand, class)
	end
	return forms[key]
end

-- Stretch of the weapon where things may circle it, clear of the hands, and its heart.
local function stretch(class, form)
	if class == "Archer" then
		return 0.95, form.top - 0.35, v3(0.45, 0, 0)
	elseif class == "Warrior" then
		return 0.95, form.top - 0.5, v3(0, 0.75, 0)
	end
	local best, most = form.top * 0.7, 0 -- the head: where it is widest
	for i = 0, 20 do
		local y = form.top * (0.45 + i * 0.022)
		local wide = form.reach(y)
		if wide > most then
			best, most = y, wide
		end
	end
	local x, z = form.axis(best)
	return class == "Mage" and 0.8 or 1, form.top - 0.4, v3(x, best, z)
end

---------------------------------------------------------------- pieces
-- Welded to the grip, drawn around the weapon's own origin.
function Aura:weld(part, hand, at)
	local grip = self.grips[hand]
	at = at or CFrame.identity
	at = at.Rotation + at.Position * self.scale
	MeshKit.scale(part, self.scale)
	part.Name = "AuraWelded"
	part.Material = Enum.Material.Neon
	part.CastShadow = false
	part:PivotTo(grip.CFrame * at)
	local weld = Instance.new("Weld")
	weld.Name = "AuraWeld"
	weld.Part0, weld.Part1, weld.C0 = grip, part, grip.CFrame:ToObjectSpace(part.CFrame)
	weld.Parent = part
	part.Parent = self.model
	return part
end

-- Free piece that is placed every frame; `size` 1 = as drawn.
function Aura:free(name, extra, key)
	local part = Pieces.part(key or self.element, name .. (type(extra) == "number" and extra or ""), self.paint, extra)
	part.Name = "AuraFree"
	part.Material = Enum.Material.Neon
	part.CastShadow = false
	part.Anchored = true
	part.Transparency = 1
	part.Parent = self.model
	return { part = part, base = part.Size, center = -part.PivotOffset.Position, size = 1, shown = false }
end

local moving, frames = {}, {}

-- `at` in the world; `size` in studs of the drawing's own scale, 0 hides the piece.
local function place(piece, at, size, inView)
	local shown = size > 0.03
	if shown ~= piece.shown then
		piece.shown = shown
		piece.part.Transparency = shown and 0 or 1
	end
	if not shown then
		return
	end
	if math.abs(size - piece.size) > 0.02 * size then
		piece.size = size
		piece.part.Size = (piece.base * size):Max(v3(0.02, 0.02, 0.02))
	end
	local frame = at * CFrame.new(piece.center * piece.size)
	if inView then -- a picture: it has no physics and is not part of the workspace
		piece.part.CFrame = frame
	else
		table.insert(moving, piece.part)
		table.insert(frames, frame)
	end
end

-- Turned to the camera, rolled by `roll`.
local function facing(position, eye, roll)
	local look = eye - position
	if look.Magnitude < 0.05 or math.abs(look.Unit.Y) > 0.99 then
		return CFrame.new(position)
	end
	return CFrame.lookAt(position, eye) * CFrame.Angles(0, 0, roll or 0)
end

---------------------------------------------------------------- motes: embers, drops, crystals... thrown off by the weapon
-- kind of piece, count, life, size, and how it moves: rise (studs/s upwards), out (away from
-- the weapon), gravity, spin, along (with the energy of the weapon), tumble (3D pieces)
local MOTES = {
	KnightBlade = { { "glint", count = 3, life = 0.9, size = 0.2, rise = 0.5, out = 0.3 } },
	RedcliffSword = { { "drop", count = 6, life = 0.75, size = 0.5, gravity = 13, out = 0.5, solid = true } },
	FrostFang = { { "mist", count = 3, life = 2.2, size = 0.85, rise = -0.8, out = 0.35, grow = true }, { "crystal", count = 4, life = 1.9, size = 0.36, rise = 0.22, out = 0.3, tumble = 1.6 } },
	FlameEdge = { { "ember", count = 8, life = 0.95, size = 0.34, rise = 3.2, out = 0.7 } },
	StormCleaver = { { "glint", count = 5, life = 0.35, size = 0.36, rise = 0, out = 2.2 } },
	VoidReaper = { { "puff", count = 6, life = 1.5, size = 0.55, rise = 1.3, out = 0.45 } },
	SolarBrand = { { "glint", count = 7, life = 1.2, size = 0.38, rise = 1.4, out = 0.8 } },
	DragonFury = { { "ember", count = 11, life = 1.15, size = 0.44, rise = 3.8, out = 1.1 } },
	CelestialEdge = { { "star", count = 9, life = 1.5, size = 0.42, rise = 0.7, out = 0.7, spin = 1.6 } },
}
local alive = 0

local function addMotes(aura, spec)
	local list, hand = {}, aura.main
	local share = (aura.mine and 1 or 0.5) * (PHONE and 0.7 or 1)
	for i = 1, math.ceil(spec.count * share) do
		list[i] = { piece = aura:free(spec[1]), wait = i / spec.count * spec.life }
	end
	local form, random = aura.form, Random.new()
	local low, high = aura.low, form.top
	table.insert(aura.moves, function(now, dt, eye, full)
		local grip = aura.grips[hand].CFrame
		for _, mote in ipairs(list) do
			if not mote.age then
				mote.wait -= dt * aura.heat
				if full and mote.wait <= 0 and alive < MAX_MOTES then
					local y = low + (high - low) * random:NextNumber() ^ 0.8
					if aura.class == "Archer" and random:NextNumber() < 0.5 then
						y = -y
					end
					local x, z = form.axis(y)
					local wide, deep = form.reach(y)
					local a = random:NextNumber(0, TAU)
					local out = v3(cos(a), 0, sin(a))
					mote.at = grip * (v3(x + out.X * (math.min(wide, 1.2) + 0.1), y, z + out.Z * (deep + 0.1)) * aura.scale)
					mote.velocity = grip:VectorToWorldSpace(out) * (spec.out * random:NextNumber(0.5, 1.4)) + v3(0, (spec.rise or 0) * random:NextNumber(0.6, 1.3), 0)
					mote.life = spec.life * random:NextNumber(0.7, 1.2)
					mote.big = spec.size * random:NextNumber(0.65, 1.25) * aura.scale
					mote.age, mote.roll = 0, random:NextNumber(0, TAU)
					alive += 1
				end
			end
			if mote.age then
				mote.age += dt
				local t = mote.age / mote.life
				if t >= 1 then
					mote.age, mote.wait = nil, spec.life * random:NextNumber(0, 0.35)
					alive -= 1
					place(mote.piece, CFrame.identity, 0, aura.picture)
				else
					mote.velocity += v3(sin(now * 5 + mote.roll) * 1.4 * dt, -(spec.gravity or 0) * dt, 0)
					mote.at += mote.velocity * dt
					local size = mote.big * (spec.grow and math.sin(t * math.pi) * (0.6 + 0.7 * t) or math.min(1, t * 6) * (1 - t * t))
					local turn = spec.tumble and CFrame.new(mote.at) * CFrame.Angles(mote.roll + now * spec.tumble, now * 1.1, 0.4) or spec.solid and CFrame.new(mote.at)
						or facing(mote.at, eye, spec[1] == "ember" and 0.25 * sin(now * 6 + mote.roll) or (spec.spin or 0) * now + (spec.spin and mote.roll or 0))
					place(mote.piece, turn, size, aura.picture)
				end
			end
		end
	end)
	table.insert(aura.ends, function()
		for _, mote in ipairs(list) do
			alive -= mote.age and 1 or 0
			mote.age = nil
		end
	end)
end

---------------------------------------------------------------- what each weapon has of its own: extra[id](aura)
local extra = {}

-- Metal catches the light: a slanted stripe runs over the weapon, then its point sparkles.
local function steel(aura)
	local hand, form, drawing = aura.main, aura.form, Arsenal.drawing(aura.class, aura.id)
	local first, last = form.bottom, form.top + 0.4
	if aura.class == "Warrior" then
		first = 0.4
	end
	local count = 7
	local strips = {}
	for i = aura.live and 1 or 5, aura.live and count or 5 do
		local y = first + (last - first) * (i - 0.5) / count
		local part = Pieces.part(aura.class .. aura.id, "sheen" .. i, aura.paint, { drawing = drawing, hand = hand, from = y - 0.2, to = y + 0.16 })
		strips[i] = aura:weld(part, hand)
		strips[i].Transparency = aura.live and 1 or 0
	end
	local x, z = form.axis(form.top - 0.15)
	local tip = v3(x, form.top - 0.2, z)
	if aura.class == "Archer" then
		tip = v3(form.axis(1), 1, 0.2)
	end
	if not aura.live then
		aura:weld(aura:still("glint", 0.5), hand, CFrame.new(tip + v3(0, 0, 0.25)))
		return
	end
	local star, shown = aura:free("glint"), nil
	aura.phase = math.random() * 4
	table.insert(aura.moves, function(now, _, eye, full)
		local t = (now + aura.phase) % 3.8
		local page = full and t < 0.42 and math.floor(t / 0.06) + 1 or nil
		if page ~= shown then
			if shown then
				strips[shown].Transparency = 1
			end
			shown = page
			if page then
				strips[page].Transparency = 0
			end
		end
		local s = clamp((t - 0.36) / 0.4, 0, 1)
		local at = aura.grips[hand].CFrame * (tip * aura.scale)
		place(star, facing(at + (eye - at).Unit * 0.5, eye, s * 0.8), full and sin(s * math.pi) * 0.62 or 0, aura.picture)
	end)
end
extra.RustySword, extra.IronSword, extra.SoldierSword = steel, steel, steel

-- Sapphire runes over the weapon, lighting up one after the other.
function extra.KnightBlade(aura)
	local form, hand, runes = aura.form, aura.main, {}
	local low, high = aura.low + 0.35, form.top - 0.55
	local size = aura.class == "Warrior" and 0.5 or 0.46
	for i = 1, 5 do
		local y = low + (high - low) * (i - 1) / 4
		if aura.class == "Archer" then -- both limbs, away from the arrow
			y = ({ -2, -1.2, 0, 1.2, 2 })[i]
		end
		local x, z = form.axis(y)
		local wide, deep = form.reach(y)
		if aura.live then
			runes[i] = { piece = aura:free("rune", i), at = v3(x, y, z), wide = wide, deep = deep }
		else
			local bright = i >= 3
			for _, side in ipairs({ 1, -1 }) do
				local part = aura:weld(aura:still("rune", size, i), hand, CFrame.new(x, y, z + side * (deep + 0.14)) * CFrame.Angles(0, side > 0 and 0 or math.pi, 0))
				part.Color = bright and Color3.new(1, 1, 1) or rgb(120, 130, 170)
			end
		end
	end
	if not aura.live then
		return
	end
	table.insert(aura.moves, function(now, _, eye, full)
		local grip = aura.grips[hand].CFrame
		local from = grip:PointToObjectSpace(eye)
		local step = (now * 5.5) % 9 -- five lights, then all go dark
		for i, rune in ipairs(runes) do
			local way = v3(from.X - rune.at.X * aura.scale, 0, from.Z - rune.at.Z * aura.scale).Unit
			local out = (math.abs(way.X) * rune.wide + math.abs(way.Z) * rune.deep + 0.16) * aura.scale
			local at = rune.at * aura.scale + way * out + v3(0, sin(now * 2 + i) * 0.04, 0)
			local lit = step >= i - 1 and step < 7
			if lit ~= rune.lit then
				rune.lit, rune.since = lit, now
				rune.piece.part.Color = lit and Color3.new(1, 1, 1) or rgb(96, 104, 150)
			end
			local pop = lit and clamp(1 - (now - rune.since) * 5, 0, 1) * 0.5 or 0
			place(rune.piece, grip * CFrame.lookAt(at, at + way), full and size * (1 + pop) * aura.scale or 0, aura.picture)
		end
	end)
end

-- Lightning jumps along the weapon in short bursts.
function extra.StormCleaver(aura)
	local bolts = {}
	if not aura.live and aura.class == "Archer" then -- a bolt that stands still would cross his face
		return
	end
	local low, key = aura.low, aura.class .. aura.id
	if not aura.live and aura.class == "Mage" then -- only around the head of the staff, clear of hers
		low, key = aura.heart.Y - 0.2, key .. "still"
	end
	for i = 1, aura.live and 6 or 1 do
		local part = Pieces.part(key, "arc" .. i, aura.paint, { form = aura.form, seed = i, low = low })
		bolts[i] = aura:weld(part, aura.main)
		bolts[i].Transparency = aura.live and 1 or 0
	end
	if not aura.live then
		return
	end
	local shown, untilTime, burst = nil, 0, 0
	table.insert(aura.moves, function(now)
		if now >= untilTime then
			if shown then
				bolts[shown].Transparency = 1
			end
			burst = burst > 0 and burst - 1 or math.random(3, 6)
			shown = burst > 0 and (shown or 0) % #bolts + 1 or nil
			untilTime = now + (shown and 0.07 or math.random() * 0.4 / aura.heat + 0.08)
			if shown then
				bolts[shown].Transparency = 0
			end
			aura.flash = shown and 2.2 or 0.7
		end
	end)
end

-- Rings of pieces around the weapon: count, radius beyond it, height, speed
local function circle(aura, name, o)
	local form, hand = aura.form, aura.main
	local span = o.high - o.low
	local pieces = {}
	local count = aura.live and (aura.mine and o.count or math.ceil(o.count * 0.7)) or o.count
	local function spot(i, angle)
		local y = o.low + span * ((i - 0.5) / count) + (o.sway or 0) * sin(angle * 0.7 + i * 2)
		local x, z = form.axis(y)
		local wide, deep = form.reach(y)
		wide, deep = math.min(wide, o.most or 1.6) + o.out, math.min(deep + 0.25, o.most or 1.6) + o.out
		return v3(x + cos(angle) * wide, y, z + sin(angle) * deep)
	end
	for i = 1, count do
		local size = o.size * (0.75 + 0.5 * ((i * 0.618) % 1))
		if aura.live then
			pieces[i] = { piece = aura:free(name), size = size }
		else
			aura:weld(aura:still(name, size), hand, CFrame.new(spot(i, i * 2.4 + 0.4)) * CFrame.Angles(0.35, i, 0.3))
		end
	end
	if aura.live then
		table.insert(aura.moves, function(now)
			local grip = aura.grips[hand].CFrame
			for i, item in ipairs(pieces) do
				local angle = i * 2.4 + now * o.speed * (i % 2 == 0 and 1 or 0.7)
				local at = grip * (spot(i, angle) * aura.scale)
				local turn = (grip.Rotation + at) * CFrame.Angles(0.35 * sin(now + i), angle, 0.3)
				place(item.piece, turn, item.size * aura.scale, aura.picture)
			end
		end)
	end
end

function extra.VoidReaper(aura)
	circle(aura, "shard", { count = 6, out = aura.class == "Archer" and 0.2 or 0.5, low = aura.low + 0.3, high = aura.form.top - 0.2, size = 0.85, speed = 1.3, sway = 0.2, most = 1.7 })
end

-- The crown of the sun turns behind the heart of the weapon, always facing the eye.
function extra.SolarBrand(aura)
	local hand, heart = aura.main, aura.heart
	local size = ({ Warrior = 1.35, Mage = 1.3, Archer = 1.45, Tank = 1.95 })[aura.class]
	if not aura.live then
		aura:weld(aura:still("crown", size), hand, CFrame.new(heart))
		aura:weld(aura:still("rim", size), hand, CFrame.new(heart))
		return
	end
	local crown, rim = aura:free("crown"), aura:free("rim")
	table.insert(aura.moves, function(now, _, eye)
		local at = aura.grips[hand].CFrame * (heart * aura.scale)
		local back = at + (at - eye).Unit * 0.5 * aura.scale -- behind the weapon
		local beat = 1 + 0.06 * sin(now * 5) + 0.12 * (aura.heat - 1)
		place(crown, facing(back, eye, now * 0.55), size * beat * aura.scale, aura.picture)
		place(rim, facing(back, eye, -now * 0.9), size * (2 - beat) * aura.scale, aura.picture)
	end)
end

-- A dragon of spirit swims around the weapon. Its links follow one another along a coil
-- that hugs the weapon; `now` moves the head on.
local DRAGON = { -- links, size, stretch of the weapon
	Warrior = { 21, 0.8, 1.1, 5.9 }, Mage = { 16, 0.62, 0.85, 3.6 }, Archer = { 14, 0.56, 0.95, 3.5 }, Tank = { 16, 0.7, 1, 3.4 },
}
function extra.DragonFury(aura)
	local form, hand = aura.form, aura.main
	local spec = DRAGON[aura.class]
	local count, size, low, high = spec[1], spec[2], spec[3], spec[4]
	local links = {}
	for i = 1, count do
		local name = i == 1 and "head" or i == count and "tail" or "link"
		local big = size * (i == 1 and 1.4 or i == count and 0.72 or 1 - 0.42 * (i / count) ^ 2)
		links[i] = { piece = aura.live and aura:free(name) or nil, name = name, size = big }
	end
	-- widths of the coil, measured once and smoothed
	local coil = {}
	for i = 0, 24 do
		local y = low + (high - low) * i / 24
		local x, z = form.axis(y)
		local wide, deep = 0, 0
		for k = -3, 3 do
			local a, b = form.reach(clamp(y + k * 0.15, low, high))
			wide, deep = wide + math.min(a, 1.25) / 7, deep + math.min(b, 1.1) / 7
		end
		coil[i] = { v3(x, y, z), wide + size * 0.52, deep + size * 0.62 }
	end
	local function around(y, angle)
		local i = clamp((y - low) / (high - low) * 24, 0, 23.99)
		local k = math.floor(i)
		local a, b = coil[k], coil[k + 1]
		local mid, wide, deep = a[1]:Lerp(b[1], i - k), a[2] + (b[2] - a[2]) * (i - k), a[3] + (b[3] - a[3]) * (i - k)
		return mid + v3(cos(angle) * wide, 0, sin(angle) * deep), mid
	end
	local rise = (high - low) / (count - 1) -- height between two links
	local function pose(now, use)
		local angle = now * 2.1 + 0.9
		local previous, ahead
		for i, link in ipairs(links) do
			local y = high - (i - 1) * rise
			local at, mid = around(y, angle)
			local wave = v3(0, sin(now * 3 - i * 0.7) * 0.07, 0)
			at += wave
			local nextAt = around(y - rise, angle - 0.4)
			local away = (at - mid) * v3(1, 0, 1)
			local forward = previous and (previous - at) or (at - nextAt) + away * 0.25 + v3(0, 0.12, 0)
			if i > 1 and ahead then
				forward = forward.Unit + ahead * 0.35
			end
			forward = forward.Unit
			ahead = forward
			local side = forward:Cross(away.Unit).Unit
			use(link, CFrame.fromMatrix(at, side, forward, side:Cross(forward)), i)
			previous = at
			-- walk back along the coil by the length of a link
			local step = link.size * 0.86
			local flat = math.sqrt(math.max(step * step - rise * rise, 0.01))
			local slope = around(y - rise, angle - 0.1) - around(y - rise, angle)
			angle -= 0.1 * flat / math.max((slope * v3(1, 0, 1)).Magnitude, 0.01)
		end
	end
	if not aura.live then
		pose(0.5, function(link, at) -- the head has just come round to the front
			aura:weld(aura:still(link.name, link.size), hand, at)
		end)
		return
	end
	table.insert(aura.moves, function(now)
		local grip = aura.grips[hand].CFrame
		pose(now, function(link, at)
			place(link.piece, grip * (at.Rotation + at.Position * aura.scale), link.size * aura.scale, aura.picture)
		end)
	end)
end

-- A constellation written along the weapon and an orbit of stars around it.
function extra.CelestialEdge(aura)
	local form, hand = aura.form, aura.main
	local low, high = aura.low + 0.2, form.top - 0.1
	local spots = {}
	for i = 1, 7 do
		local t = (i - 1) / 6
		local y = low + (high - low) * t
		local x, z = form.axis(y)
		local wide, deep = form.reach(y)
		local side = i % 2 == 0 and 1 or -1
		spots[i] = v3(x + side * (math.min(wide, 1.3) + 0.36), y, z + (deep + 0.2) * (i % 3 - 1))
	end
	local key = aura.class .. aura.id
	aura:weld(Pieces.part(key, "threads", aura.paint, spots), hand)
	local stars = {}
	for i, at in ipairs(spots) do
		local size = (0.2 + 0.1 * ((i * 0.618) % 1)) * (i == 4 and 1.5 or 1)
		if aura.live then
			stars[i] = { piece = aura:free("nova"), at = at, size = size }
		else
			aura:weld(aura:still("nova", size), hand, CFrame.new(at))
		end
	end
	local heart = aura.class == "Warrior" and v3(0, form.top * 0.45, 0) or aura.heart
	local wide = aura.class == "Archer" and 1.5 or math.min(math.max(form.reach(heart.Y)), 1.5) + 0.55
	local rings = {}
	for i = 1, 2 do
		local tilt = i == 1 and CFrame.Angles(0.42, 0, 0.2) or CFrame.Angles(-0.5, 0.6, -0.34)
		local radius = wide * (i == 1 and 1 or 1.16)
		rings[i] = { tilt = tilt, radius = radius, speed = i == 1 and 2 or -1.5, size = i == 1 and 0.34 or 0.27 }
		if aura.live then
			rings[i].ring, rings[i].star, rings[i].twin = aura:free("orbit"), aura:free("nova"), aura:free("nova")
		else
			local flip = i == 1 and CFrame.identity or CFrame.Angles(math.pi, 0, 0)
			aura:weld(aura:still("orbit", radius), hand, CFrame.new(heart) * tilt * flip)
			local a = TAU * 0.86
			aura:weld(aura:still("nova", rings[i].size), hand, CFrame.new(heart) * tilt * flip * CFrame.new(cos(a) * radius, 0, sin(a) * radius))
		end
	end
	if not aura.live then
		return
	end
	table.insert(aura.moves, function(now)
		local grip, scale = aura.grips[hand].CFrame, aura.scale
		for i, star in ipairs(stars) do
			local twinkle = 0.8 + 0.45 * math.max(0, sin(now * 3.4 - i * 0.9)) ^ 4
			place(star.piece, (grip.Rotation + grip * (star.at * scale)) * CFrame.Angles(0, now * 0.8 + i, 0), star.size * twinkle * scale, aura.picture)
		end
		for i, ring in ipairs(rings) do
			local turn = i == 1 and CFrame.identity or CFrame.Angles(math.pi, 0, 0)
			local at = grip * CFrame.new(heart * scale) * ring.tilt * turn * CFrame.Angles(0, -now * math.abs(ring.speed), 0)
			place(ring.ring, at, ring.radius * scale, aura.picture)
			for k, piece in ipairs({ ring.star, ring.twin }) do -- the comet's head and one opposite
				local a = TAU * 0.86 - (k - 1) * math.pi
				place(piece, at * CFrame.new(cos(a) * ring.radius * scale, 0, sin(a) * ring.radius * scale) * CFrame.Angles(0, now * 2, 0), ring.size * (k == 1 and 1.15 or 0.7) * scale, aura.picture)
			end
		end
	end)
end

---------------------------------------------------------------- building
-- Piece for a still picture, already in its size.
function Aura:still(name, size, number)
	local part = Pieces.part(self.element, name .. (number or ""), self.paint, number)
	return MeshKit.scale(part, size)
end

local function addHalo(aura, hand)
	local style = HALO[aura.id]
	if not style then
		return
	end
	local form, bands = formOf(aura.class, aura.id, hand), {}
	for i, band in ipairs(style.bands) do
		bands[i] = { band[1], aura.paint[band[2]] }
	end
	local pages = {}
	for frame = 1, aura.live and style.frames or 1 do
		local part = MeshKit.part(table.concat({ "aura/", aura.class, aura.id, hand, frame }), function(shape)
			Halo.draw(shape, form, style, frame, bands)
		end, { twoSided = true })
		pages[frame] = aura:weld(part, hand)
		pages[frame].Transparency = frame == 1 and 0 or 1
	end
	if not aura.live or #pages == 1 then
		return
	end
	local shown, clock = 1, math.random() * 6
	table.insert(aura.moves, function(_, dt, _, full)
		clock += dt * style.rate * (full and aura.heat or 0.5)
		local page = math.floor(clock) % #pages + 1
		if page ~= shown then
			pages[shown].Transparency, pages[page].Transparency = 1, 0
			shown = page
		end
	end)
end

-- The swoosh behind the weapon while it swings: a slice of a ring that starts at the weapon
-- and is as long as the way it made in the last moments. A Trail would show one corner per
-- frame; this is always round.
local SLICES = { 28, 52, 80, 112, 150 } -- degrees
local MEMORY = 0.16 -- seconds the swoosh lasts

local function addSwoosh(aura)
	local form, grip = aura.form, aura.grips[aura.main]
	local pages = {}
	for i, degrees in ipairs(SLICES) do
		pages[i] = aura:free("swoosh", { degrees, aura.tier }, aura.element .. aura.tier .. "-" .. i)
	end
	local length = (form.top - 0.15) * aura.scale
	local before, normal, swept, shown = nil, nil, 0, nil
	table.insert(aura.moves, function(now, dt, _, full)
		local frame = grip.CFrame
		local along = frame.UpVector
		local page = nil
		if before and dt > 0 then
			local cross = before.UpVector:Cross(along)
			local angle = math.asin(clamp(cross.Magnitude, 0, 1))
			if along:Dot(before.UpVector) < 0 then
				angle = math.pi - angle
			end
			swept *= math.exp(-dt / MEMORY * 1.4)
			if cross.Magnitude > 1e-3 and angle / dt > 5 and full and now < (aura.swingEnd or 0) then
				local axis = cross.Unit
				if normal and normal:Dot(axis) < 0.2 then -- it turned back: a new swoosh
					swept = 0
				end
				normal = normal and swept > 0 and normal:Lerp(axis, 0.6).Unit or axis
				swept = math.min(swept + math.deg(angle), 150)
				-- the hand moves too, so the middle of the circle lies behind it
				local step = (frame.Position - before.Position):Dot(axis:Cross(along).Unit)
				aura.arm = clamp(step / math.max(angle, 0.02), 0, 2.6 * aura.scale)
			end
			for i, degrees in ipairs(SLICES) do
				page = swept > degrees * 0.8 and i or page
			end
		end
		if shown and shown ~= page then
			place(pages[shown], CFrame.identity, 0, aura.picture)
		end
		shown = page
		if page and normal then
			local up = normal - along * along:Dot(normal) -- the front always lies on the weapon
			local arm = aura.arm or 0
			if up.Magnitude > 0.1 then
				up = up.Unit
				-- -Z along the weapon; turning around `up` moves it on, so +X lies behind
				place(pages[page], CFrame.fromMatrix(frame.Position - along * arm, along:Cross(up), up, -along), arm + length, aura.picture)
			end
		end
		before = frame
	end)
end

---------------------------------------------------------------- the clock all auras share
local running, clock = {}, nil

local function step(dt)
	local now = os.clock()
	local camera = workspace.CurrentCamera
	for i = #running, 1, -1 do
		local aura = running[i]
		if not aura.model.Parent or not aura.weapon.Parent then
			aura:stop()
		elseif aura.weapon:IsDescendantOf(game) then
			local grip = aura.grips[aura.main]
			local view = aura.picture and aura.picture.CurrentCamera or camera
			local eye = view.CFrame.Position
			local distance = aura.picture and 0 or (eye - grip.Position).Magnitude
			local level = distance > FAR and 0 or distance > NEAR and 1 or 2
			aura:show(level)
			if level > 0 then
				aura.heat = 1 + clamp(((aura.swingEnd or 0) - now) * 3, 0, 1) * (aura.power or 0)
				for _, move in ipairs(aura.moves) do
					move(now, dt, eye, level == 2)
				end
				if aura.light then
					local pulse = 1 + 0.18 * sin(now * 9) + 0.1 * sin(now * 23)
					aura.light.Brightness = level == 2 and aura.bright * (aura.flash or pulse) * (1 + 0.5 * (aura.heat - 1)) or 0
				end
			end
		end
	end
	if #moving > 0 then
		workspace:BulkMoveTo(moving, frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moving)
		table.clear(frames)
	end
	if #running == 0 and clock then
		clock:Disconnect()
		clock = nil
	end
end

-- Out of sight everything rests; LocalTransparencyModifier keeps what each piece shows.
function Aura:show(level)
	local gone = level == 0
	if self.gone ~= gone then
		self.gone = gone
		for _, part in ipairs(self.model:GetChildren()) do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = gone and 1 or 0
			end
		end
	end
end

function Aura:swing(seconds, power)
	self.swingEnd = os.clock() + (seconds or 0.6)
	self.power = (power or 1) * 0.9
end

function Aura:stop()
	if self.stopped then
		return
	end
	self.stopped = true
	local at = table.find(running, self)
	if at then
		table.remove(running, at)
	end
	for _, finish in ipairs(self.ends) do
		finish()
	end
	self.model:Destroy()
end

local worn = setmetatable({}, { __mode = "k" }) -- [weapon model] = its aura

function WeaponAura.wear(weapon, class, id, options)
	local grips = { Right = weapon:FindFirstChild("RightWeapon"), Left = weapon:FindFirstChild("LeftWeapon") }
	local item = ItemData.Weapons[id]
	if not item or not (grips.Right or grips.Left) then
		return nil
	end
	if worn[weapon] then
		worn[weapon]:stop()
	end
	local live = not options or options.live ~= false
	local element = WeaponSkills.ElementOf[id]
	local model = Instance.new("Model")
	model.Name = "WeaponAura"
	local aura = setmetatable({
		weapon = weapon, model = model, class = class, id = id, element = element, paint = PAINT[element], tier = TIER[item.Rarity], grips = grips,
		main = class == "Archer" and "Left" or "Right", scale = Body.Height[class] / 6.5, live = live, mine = not options or options.mine ~= false,
		moves = {}, ends = {}, heat = 1,
	}, Aura)
	worn[weapon] = aura
	aura.form = formOf(class, id, aura.main)
	aura.low, aura.high, aura.heart = stretch(class, aura.form)
	local ok, problem = pcall(function()
		addHalo(aura, aura.main)
		if class == "Tank" and grips.Left then
			addHalo(aura, "Left")
		end
		if extra[id] then
			extra[id](aura)
		end
		if live then
			for _, spec in ipairs(MOTES[id] or {}) do
				addMotes(aura, spec)
			end
			addSwoosh(aura)
		else
			aura:sprinkle()
		end
	end)
	if not ok then -- no memory for meshes: the bare weapon is fine
		warn("[WeaponAura] " .. id .. ": " .. tostring(problem))
	end
	-- the weapon may have been changed while the meshes were made
	if not ok or aura.stopped or not weapon.Parent then
		aura:stop()
		return nil
	end
	for _, part in ipairs(model:GetChildren()) do -- back where the hand is by now
		local weld = part:FindFirstChild("AuraWeld")
		if weld then
			part.CFrame = weld.Part0.CFrame * weld.C0
		end
	end
	model.Parent = weapon.Parent
	if live then
		aura.picture = weapon:FindFirstAncestorOfClass("ViewportFrame")
		aura.light = weapon:FindFirstChild("WeaponLight", true)
		aura.bright = aura.light and 0.9 + 0.25 * (aura.tier - 3)
		table.insert(running, aura)
		clock = clock or RunService.Heartbeat:Connect(step)
	end
	return aura
end

-- A few motes caught in the air, for the still pictures.
function Aura:sprinkle()
	local form = self.form
	for _, spec in ipairs(MOTES[self.id] or {}) do
		local random = Random.new(form.seed + #spec[1])
		for i = 1, math.min(spec.count, 5) do
			local y = self.low + (form.top - self.low) * ((i - 0.5) / math.min(spec.count, 5))
			local x, z = form.axis(y)
			local wide, deep = form.reach(y)
			local side = i % 2 == 0 and 1 or -1
			local at = v3(x + side * (math.min(wide, 1.3) + random:NextNumber(0.3, 0.65)), y + (spec[1] == "ember" and 0.5 or 0), z + random:NextNumber(-deep, deep))
			self:weld(self:still(spec[1], spec.size * random:NextNumber(0.7, 1.2)), self.main, CFrame.new(at) * CFrame.Angles(0, 0, spec.tumble and i or 0))
		end
	end
end

-- The aura a weapon model is wearing now, or nil.
function WeaponAura.of(weapon)
	return weapon and worn[weapon]
end

return WeaponAura
