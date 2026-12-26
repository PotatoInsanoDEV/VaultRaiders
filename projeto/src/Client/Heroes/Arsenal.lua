-- Builds the weapon a hero holds. Each class has a module in Weapons/ that only
-- draws; every weapon hangs from a Motor6D ("RightGrip" / "LeftGrip") so that
-- HeroAnimator can move the wrist.
--
-- Weapon space, the same for both hands: the hand grips the origin, +Y runs along
-- the weapon (blade, staff, bow limb), +X is its front (cutting edge, arrow, face
-- of a shield) and Z its thickness. A hero is 6.5 studs high in this scale.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local MeshKit = require(Modules:WaitForChild("MeshKit"))
local ItemData = require(Modules:WaitForChild("ItemData"))
local Body = require(script.Parent:WaitForChild("Body"))
local Weapons = script.Parent:WaitForChild("Weapons")

local Arsenal = {}

local v3 = Vector3.new
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)
local INK = Color3.fromRGB(20, 10, 26)
-- weakest to strongest; the position is the `rank` the drawings scale with
Arsenal.Order = { "RustySword", "IronSword", "SoldierSword", "KnightBlade", "RedcliffSword", "FrostFang", "FlameEdge", "StormCleaver", "VoidReaper", "SolarBrand", "DragonFury", "CelestialEdge" }
local TIER = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5 }

---------------------------------------------------------------- drawing tools handed to the weapon modules
-- h.solid.Right, h.glow.Right (and .Left): shapes to draw on; glow is neon
-- h.id item id, h.rank 1..12, h.tier 1..5 (rarity), h.style "ice", "flame"... or nil
-- h.c = { blade, bladeLight, bladeDark, guard, guardDark, core, coreLight, leather }
-- To set: h.rest.Right / .Left = degrees the weapon is raised from pointing forward
local Tools = {}
Tools.__index = Tools

-- Draws into the solid and glowing shapes of a hand inside a transformed space.
function Tools:at(hand, cframe, draw, scale)
	self.solid[hand]:at(cframe, function()
		self.glow[hand]:at(cframe, draw, scale)
	end, scale)
end

-- Bevelled plate in the XY plane, visible from both sides. o = { thick, bevel, trim,
-- face, edge, line, neon = true (the trim line glows), glow = true (all of it glows) }
function Tools:plate(hand, outline, o)
	local c = self.c
	local shape = o.glow and self.glow[hand] or self.solid[hand]
	shape:plate(outline, {
		thick = o.thick or 0.16, bevel = o.bevel or 0.05, trim = o.trim or 0,
		face = o.face or (o.glow and c.core or c.blade), edge = o.edge or (o.glow and c.coreLight or c.bladeLight),
		border = o.line or (o.neon and c.core or c.guard), borderTo = o.neon and self.glow[hand] or nil, map = o.map,
	})
end

-- Outline symmetric about the Y axis from its right half, listed bottom to top.
function Tools.mirrored(half)
	local list = {}
	for _, p in ipairs(half) do
		table.insert(list, p)
	end
	for i = #half, 1, -1 do
		if half[i].X > 0.001 then
			table.insert(list, Vector2.new(-half[i].X, half[i].Y))
		end
	end
	return list
end

-- Leather-wrapped grip between two heights, with a round pommel at the bottom.
function Tools:grip(hand, bottom, top, o)
	o = o or {}
	local c, shape = self.c, self.solid[hand]
	local radius = o.radius or 0.11
	local rings, turns = {}, math.max(3, math.floor((top - bottom) / 0.13))
	for i = 0, turns do
		local y = bottom + (top - bottom) * i / turns
		local fat = (i % 2 == 0 and 2.2 or 1.8) * radius
		table.insert(rings, { y = y, w = fat, d = fat, r = 1, color = i % 2 == 0 and c.leather or c.leather:Lerp(BLACK, 0.35) })
	end
	shape:loft(rings, { segments = 10 })
	if o.pommel ~= false then
		local size = o.pommel or 0.2
		shape:loft({
			{ y = bottom - size * 1.7, w = size * 0.5, d = size * 0.5, r = 1, color = c.guardDark }, { y = bottom - size * 1.2, w = size * 1.7, d = size * 1.7, r = 1, color = c.guard },
			{ y = bottom - size * 0.5, w = size * 1.8, d = size * 1.8, r = 1, color = c.guard }, { y = bottom, w = size * 1.1, d = size * 1.1, r = 1, color = c.guardDark },
		}, { segments = 12 })
	end
end

-- Cut gem glowing on both faces.
function Tools:gem(hand, x, y, size, thick)
	local c, v2 = self.c, Vector2.new
	local function diamond(k)
		return { v2(x, y - size * k), v2(x + size * 0.7 * k, y), v2(x, y + size * k), v2(x - size * 0.7 * k, y) }
	end
	self:plate(hand, diamond(1), { thick = thick, face = c.guard, edge = c.guard, bevel = size * 0.2 })
	self:plate(hand, diamond(0.62), { thick = thick + 0.1, glow = true, bevel = size * 0.25 })
end

local function palette(look)
	local core = look.Core or look.Guard
	return {
		blade = look.Blade, bladeLight = look.Blade:Lerp(WHITE, 0.45), bladeDark = look.Blade:Lerp(BLACK, 0.45),
		guard = look.Guard, guardDark = look.Guard:Lerp(BLACK, 0.45), core = core, coreLight = core:Lerp(WHITE, 0.6),
		leather = Color3.fromRGB(84, 48, 38),
	}
end

local drawn = {}
local function draw(class, id)
	local key = class .. "/" .. id
	if not drawn[key] then
		local item = ItemData.Weapons[id]
		local tools = setmetatable({
			id = id, item = item, rank = table.find(Arsenal.Order, id) or 1, tier = TIER[item.Rarity], style = item.Look.Style, c = palette(item.Look),
			solid = { Right = MeshKit.shape(), Left = MeshKit.shape() }, glow = { Right = MeshKit.shape(), Left = MeshKit.shape() }, rest = {},
		}, Tools)
		require(Weapons:WaitForChild(class))(tools)
		drawn[key] = tools
	end
	return drawn[key], key
end

-- The finished drawing of a weapon (solid, glow, tier, rank, c): WeaponAura shapes its glow after it.
function Arsenal.drawing(class, id)
	return draw(class, ItemData.Weapons[id] and id or "RustySword")
end

-- weapon axes seen from the hand, pointing forward: +Y -> -Z, +X -> -Y
local HELD = CFrame.fromMatrix(Vector3.zero, v3(0, -1, 0), v3(0, 0, -1), v3(1, 0, 0))

-- Puts `weaponId` into the hands of a "HeroLook" model, as its child "ClassWeapon".
-- May yield the first time a weapon is made.
function Arsenal.create(look, class, weaponId)
	local tools, key = draw(class, ItemData.Weapons[weaponId] and weaponId or "RustySword")
	local scale = Body.Height[class] / 6.5
	local model = Instance.new("Model")
	model.Name = "ClassWeapon"
	for _, hand in ipairs({ "Right", "Left" }) do
		if #tools.solid[hand].faces + #tools.glow[hand].faces > 0 then
			local holder = look[hand .. "Palm"]
			local held = HELD * CFrame.Angles(0, 0, math.rad(tools.rest[hand] or 0))
			local grip = holder:Clone()
			grip:ClearAllChildren()
			grip.Name = hand .. "Weapon"
			grip.CFrame = holder.CFrame * held
			grip.Parent = model
			local motor = Instance.new("Motor6D")
			motor.Name = hand .. "Grip"
			motor.Part0, motor.Part1, motor.C0 = holder, grip, held
			motor.Parent = grip
			for _, kind in ipairs({ "solid", "glow" }) do
				local shape = tools[kind][hand]
				if #shape.faces > 0 then
					local part = MeshKit.part("weapon/" .. key .. hand .. kind, function(target)
						target.points, target.faces = shape.points, shape.faces
					end, { crease = 38 })
					part.Name = kind == "glow" and "Glow" or "Skin"
					if kind == "glow" then
						part.Material = Enum.Material.Neon
						part.CastShadow = false
					end
					MeshKit.scale(part, scale)
					part:PivotTo(grip.CFrame)
					part.Parent = grip
					local weld = Instance.new("Weld")
					weld.Part0, weld.Part1, weld.C0 = grip, part, grip.CFrame:ToObjectSpace(part.CFrame)
					weld.Parent = part
				end
			end
		end
	end
	if tools.tier >= 3 then
		local light = Instance.new("PointLight")
		light.Name = "WeaponLight" -- flickers with the aura
		light.Color, light.Range, light.Brightness = tools.c.core, 5 + tools.tier, 0.9
		light.Parent = model:FindFirstChildWhichIsA("BasePart")
	end
	local ink = Instance.new("Highlight")
	ink.Name = "ToonOutline"
	ink.Adornee = model
	ink.FillTransparency = 1
	ink.OutlineColor = INK
	ink.DepthMode = Enum.HighlightDepthMode.Occluded
	ink.Parent = model
	model.Parent = look
	return model
end

return Arsenal
