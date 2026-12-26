-- What the events and drops look like in the world: the aura of a boss that belongs to an
-- event (model attribute "EventBoss", set by EnemySpawner), and the light over a weapon that
-- a boss left (remote WeaponDrop).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = require(Modules:WaitForChild("Remotes"))
local ItemData = require(Modules:WaitForChild("ItemData"))
local LootData = require(Modules:WaitForChild("LootData"))
local Energy = require(script.Parent:WaitForChild("Energy"))
local VfxKit = require(script.Parent:WaitForChild("VfxKit"))
local HeroArt = require(script.Parent:WaitForChild("HeroArt"))

local v3 = Vector3.new
local WHITE = Color3.new(1, 1, 1)
local GROUPS = { "flames", "ribbon", "wisps", "arcs", "thorns", "rocks", "pillar", "impact" }

local palettes = {}
for id, event in pairs(LootData.Events) do
	local base = table.clone(Energy.palette(event.Color))
	base.light, base.deep, base.rim = event.Light, event.Deep, event.Light
	palettes[id] = base
end

local function floorUnder(position)
	return v3(position.X, 0.1, position.Z) -- every dungeon stands on y = 0
end

---------------------------------------------------------------- bosses of an event
local bosses = {} -- [model] = the handles around it

local OWN = {
	Blood = function(root, palette, drop)
		return Energy.arcs(root, palette, { radius = 6.5, height = 13, count = 3, black = true, drop = drop })
	end,
	Gold = function(root, palette, drop)
		return Energy.rocks(root, palette, { radius = 9, height = 10, count = 7, size = 1.1, drop = drop })
	end,
	Astral = function(root, palette, drop)
		return Energy.wisps(root, palette, { radius = 7, height = 17, count = 6, drop = drop })
	end,
}

local function dress(model)
	local event = LootData.Events[model:GetAttribute("EventBoss")]
	if not event or bosses[model] then
		return
	end
	local handles = {}
	bosses[model] = handles
	local root = model:WaitForChild("HumanoidRootPart", 5)
	if not root or not bosses[model] then
		return
	end
	local crowd = 0
	for _ in pairs(bosses) do
		crowd += 1
	end
	local palette, drop = palettes[event.Id], root.Position.Y
	Energy.pillar(floorUnder(root.Position), palette, { radius = 6, height = 80, time = 1.4 })
	Energy.ring(floorUnder(root.Position), palette, { radius = 22, time = 0.8 })
	table.insert(handles, Energy.flames(root, palette, { style = "evolution", radius = 5.4, height = 17, count = crowd > 2 and 9 or 16, drop = drop }))
	table.insert(handles, Energy.ribbon(root, palette, { radius = 8, count = 2, speed = 0.6, tilt = 14, drop = drop - 3 }))
	table.insert(handles, OWN[event.Id](root, palette, drop))
	local line = Instance.new("Highlight")
	line.Name = "EventLine"
	line.Adornee = model
	line.FillColor, line.FillTransparency = event.Color, 0.78
	line.OutlineColor, line.OutlineTransparency = event.Light, 0
	line.DepthMode = Enum.HighlightDepthMode.Occluded
	line.Parent = model
end

local function watch(model)
	if not model:IsA("Model") then
		return
	end
	if model:GetAttribute("EventBoss") then
		task.spawn(dress, model)
	elseif model:GetAttribute("IsBoss") or not model:GetAttribute("Archetype") then -- it may arrive a moment later
		local link
		link = model:GetAttributeChangedSignal("EventBoss"):Connect(function()
			link:Disconnect()
			dress(model)
		end)
	end
end
workspace.ChildAdded:Connect(watch)
for _, model in ipairs(workspace:GetChildren()) do
	watch(model)
end
workspace.ChildRemoved:Connect(function(model)
	for _, handle in ipairs(bosses[model] or {}) do
		handle:stop()
	end
	bosses[model] = nil
end)

-- baked before the first boss of the event appears
local function bakeNext()
	local id, starts = workspace:GetAttribute("EventNextId"), workspace:GetAttribute("EventNext")
	if workspace:GetAttribute("EventId") then
		Energy.prepare(palettes[workspace:GetAttribute("EventId")], GROUPS)
	elseif palettes[id] and starts then
		task.delay(math.max(3, starts - workspace:GetServerTimeNow() - 60), function()
			Energy.prepare(palettes[id], GROUPS)
		end)
	end
end
workspace:GetAttributeChangedSignal("EventNext"):Connect(bakeNext)
task.spawn(bakeNext)

---------------------------------------------------------------- a weapon on the floor
local GRAND = { Common = 0.55, Rare = 0.75, Epic = 1, Legendary = 1.25, Mythic = 1.5 }
local STAY = { Common = 2.4, Rare = 3.2, Epic = 4.6, Legendary = 5.6, Mythic = 7 }

-- Two upright shafts, one inside the other: a beam seen across the whole arena.
local function beam(ground, color, grand, time)
	for i, shaft in ipairs({ { 0.5, 0.15, WHITE:Lerp(color, 0.25) }, { 1.5, 0.62, color }, { 2.7, 0.84, color } }) do
		local tall = 90 * grand
		local part = VfxKit.part({
			Name = "DropBeam", Shape = Enum.PartType.Cylinder, Color = shaft[3], Transparency = shaft[2],
			Size = v3(1, 0.1, 0.1), CFrame = CFrame.new(ground) * CFrame.Angles(0, 0, math.pi / 2),
		}, time + 0.6)
		local wide = shaft[1] * grand
		VfxKit.tween(part, 0.22 + i * 0.05, { Size = v3(tall, wide, wide), CFrame = CFrame.new(ground + v3(0, tall / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2) }, Enum.EasingStyle.Quart)
		task.delay(time, function()
			VfxKit.tween(part, 0.5, { Size = v3(tall, 0.05, 0.05), Transparency = 1 })
		end)
	end
end

-- The weapon itself turns in the light and at last flies to who found it.
local function show(finder, id, ground, palette, grand, time)
	local character = finder.Character
	local class = character and character:GetAttribute("Class")
	local source = class and HeroArt.arm(class, id)
	if not source then
		return
	end
	local model, parts = source:Clone(), {}
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") then
			part.Size *= 1 + grand * 0.4
			table.insert(parts, { part, part.CFrame.Rotation + part.CFrame.Position * (1 + grand * 0.4) })
			part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
		end
	end
	model.Name = "DropWeapon"
	model.Parent = workspace.CurrentCamera
	local home = ground + v3(0, 5.4, 0)
	VfxKit.animate(time + 0.45, function(_, age)
		local rise = 1 - (1 - math.clamp(age / 0.5, 0, 1)) ^ 3
		local at = ground:Lerp(home, rise) + v3(0, math.sin(age * 2.2) * 0.35, 0)
		local root = finder.Character and finder.Character:FindFirstChild("HumanoidRootPart")
		if age > time and root then
			at = at:Lerp(root.Position, ((age - time) / 0.45) ^ 2)
		end
		local turn = CFrame.new(at) * CFrame.Angles(0, age * 2.4 + math.max(0, age - time) * 20, 0)
		for _, entry in ipairs(parts) do
			entry[1].CFrame = turn * entry[2]
		end
	end, function()
		if #parts > 0 then
			Energy.glint(parts[1][1].Position, palette, { size = 4 })
		end
		model:Destroy()
	end)
end

Remotes.Get("WeaponDrop").OnClientEvent:Connect(function(finder, id, position)
	local item = ItemData.Weapons[id]
	if not item or typeof(position) ~= "Vector3" or VfxKit.viewDistance(position) > 400 then
		return -- somebody in another dungeon
	end
	local ground, color = floorUnder(position), ItemData.Rarity[item.Rarity].Color
	local palette, grand, time = Energy.palette(color), GRAND[item.Rarity], STAY[item.Rarity]
	Energy.impact(ground + v3(0, 1, 0), palette, { size = 7 * grand })
	Energy.ring(ground, palette, { radius = 15 * grand, time = 0.6 })
	if grand >= 1 then
		Energy.pillar(ground, palette, { radius = 3.4 * grand, height = 70, time = 0.9 })
		VfxKit.shake(position, 0.35 * grand, 90)
	end
	beam(ground, color, grand, time)
	Energy.ribbon(ground, palette, { radius = 3.4 * grand, count = 2, drop = 0, time = time })
	Energy.wisps(ground, palette, { radius = 2.2 * grand, height = 11, count = 4, drop = 0, time = time })
	show(finder, id, ground, palette, grand, time)
end)
