--!optimize 2
-- The stage of Showcase: a disc of cut stone afloat in a dusk sky, far above the world,
-- with training dummies that take the blows. Local to this client. The stage is made
-- once and taken out of the world between two demonstrations.
--
--   local stage = ShowStage.new()       yields while it bakes
--   stage:enter(glow, second)           puts it in the world, in the two colours of the element
--   stage:leave()
--   stage:dummies({ position, ... }, watched)   stands them on the floor, looking at `watched`
--                                       returns their models, in that order
--   stage:strike(index, from, power, text, color)   a blow: flinch, flash, number
--   stage:step(time, dt, eye)           every frame
--   ShowStage.Center                    middle of the floor

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MeshKit = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("MeshKit"))
local Arena = script.Parent:WaitForChild("Arena")
local Quarry = require(Arena:WaitForChild("Quarry"))
local Sky = require(Arena:WaitForChild("Sky"))
local Mood = require(Arena:WaitForChild("Mood"))
local Vault = require(Arena:WaitForChild("Vault")) -- its stones are already baked for the arena

local ShowStage = { Center = Vector3.new(0, 3000, 0) }
ShowStage.__index = ShowStage

local v3, v2, rgb = Vector3.new, Vector2.new, Color3.fromRGB
local TAU = math.pi * 2
local WHITE = Color3.new(1, 1, 1)
local SMALL = 0.72 -- of the size of the arena
local MOST_DUMMIES, MOST_NUMBERS = 5, 14

---------------------------------------------------------------- the dummy, 6.6 high, looking at +Z
local function ring(points, radius, turn)
	local list = {}
	for i = 0, points - 1 do
		local a = i / points * TAU + (turn or 0)
		list[i + 1] = v2(math.cos(a), math.sin(a)) * radius
	end
	return list
end

local function drawDummy(shape)
	local straw, strawDark = rgb(236, 190, 104), rgb(176, 112, 58)
	local cloth, clothDark, cream = rgb(196, 44, 58), rgb(118, 22, 48), rgb(255, 240, 212)
	local wood, woodDark, iron, ironDark, gold = rgb(140, 82, 52), rgb(78, 42, 38), rgb(176, 178, 200), rgb(92, 90, 118), rgb(255, 196, 74)
	local function rings(list, o)
		local all = {}
		for i, r in ipairs(list) do
			all[i] = { y = r[1], w = r[2], d = r[3] or r[2], color = r[4], r = 1 }
		end
		shape:loft(all, o or { segments = 16 })
	end
	-- foot of stone and gold
	rings({ { 0, 3.5, 3.5, ironDark }, { 0.35, 3.5, 3.5, ironDark }, { 0.35, 3.3, 3.3, gold }, { 0.52, 3.1, 3.1, gold }, { 0.52, 3, 3, iron }, { 0.72, 2.5, 2.5, iron } }, { segments = 10 })
	rings({ { 0.6, 0.8, 0.8, woodDark }, { 1.7, 0.66, 0.66, wood } }, { segments = 8 })
	-- body of straw in a red coat
	rings({ { 1.2, 1.5, 1.4, strawDark }, { 1.65, 2, 1.8, straw }, { 1.9, 1.9, 1.7, straw }, { 1.9, 2.2, 1.95, clothDark }, { 2.35, 2.55, 2.2, clothDark }, { 2.35, 2.62, 2.26, gold }, { 2.62, 2.7, 2.3, gold },
		{ 2.62, 2.62, 2.24, cloth }, { 3.7, 2.9, 2.3, cloth }, { 4.25, 2.3, 1.9, cloth }, { 4.25, 1.7, 1.5, strawDark }, { 4.5, 1.2, 1.1, straw }, { 4.75, 1.3, 1.2, straw } })
	-- arms: a beam with padded ends
	for _, side in ipairs({ -1, 1 }) do
		shape:at(CFrame.new(side * 1.2, 3.72, 0) * CFrame.Angles(0, 0, -side * 1.42), function()
			rings({ { 0, 0.62, 0.62, woodDark }, { 0.5, 0.56, 0.56, wood }, { 0.5, 1, 1, straw }, { 0.72, 1.08, 1.08, straw }, { 0.72, 0.98, 0.98, cloth }, { 1.3, 1.06, 1.06, cloth }, { 1.3, 1.14, 1.14, gold }, { 1.48, 1.1, 1.1, gold }, { 1.48, 0.8, 0.8, straw }, { 1.75, 0.3, 0.3, strawDark } }, { segments = 10 })
		end)
	end
	-- target on the chest
	shape:at(CFrame.new(0, 3.24, 1.16) * CFrame.Angles(-0.06, 0, 0), function()
		for i, c in ipairs({ { 1.02, rgb(60, 14, 34) }, { 0.92, cream }, { 0.66, cloth }, { 0.4, cream }, { 0.18, cloth } }) do
			shape:at(CFrame.new(0, 0, i * 0.045), function()
				shape:plate(ring(18, c[1]), { thick = 0.16, bevel = 0.03, face = c[2], oneSided = true })
			end)
		end
	end)
	-- helmet with a scowl
	rings({ { 4.5, 1.62, 1.62, ironDark }, { 4.72, 1.72, 1.72, ironDark }, { 4.72, 1.6, 1.62, iron }, { 5.5, 1.66, 1.72, iron }, { 5.95, 1.36, 1.44, iron }, { 6.2, 0.7, 0.8, iron } }, { segments = 14 })
	shape:at(CFrame.new(0, 5.16, 0.86), function()
		shape:plate({ v2(-0.7, 0.3), v2(-0.62, -0.16), v2(-0.12, -0.24), v2(-0.12, -0.5), v2(0.12, -0.5), v2(0.12, -0.24), v2(0.62, -0.16), v2(0.7, 0.3), v2(0, 0.08) }, { thick = 0.14, bevel = 0.02, face = rgb(30, 16, 34), oneSided = true })
		for _, side in ipairs({ -1, 1 }) do
			shape:at(CFrame.new(0, 0, 0.06), function()
				shape:plate({ v2(side * 0.2, 0.05), v2(side * 0.56, 0.16), v2(side * 0.5, -0.06), v2(side * 0.26, -0.1) }, { thick = 0.06, bevel = 0.01, face = rgb(255, 226, 120), oneSided = true })
			end)
		end
	end)
	-- crest
	for i = 0, 4 do
		local a = -0.7 + i * 0.52
		local at = v3(0, 5.5 + math.cos(a) * 0.72, -math.sin(a) * 0.8)
		local out = v3(0, math.cos(a), -math.sin(a))
		shape:lock({ path = { at, at + out * 0.5, at + out * (0.95 - i * 0.05) + v3(0, 0, -0.55) }, width = 0.62, thick = 0.4, normal = v3(1, 0, 0), root = cloth, tip = rgb(255, 96, 60), shade = clothDark, start = 0.8 })
	end
end

---------------------------------------------------------------- the stone disc
local function build(self)
	local base = CFrame.new(ShowStage.Center)
	local set = self.set
	local function ringed(degrees, radius, y)
		local a = math.rad(degrees)
		return base * Quarry.toward(v3(math.cos(a) * radius, y or 0, math.sin(a) * radius), v3(0, y or 0, 0))
	end
	local function glowing(parts, second)
		if parts and parts.glow then
			table.insert(second and self.second or self.first, parts.glow)
		end
		return parts
	end
	set:add("duskDome", base, { scale = Sky.Radius / 48 })
	for i = 0, 3 do
		local turn = base * CFrame.Angles(0, i * math.pi / 2, 0)
		if not glowing(set:add("floor", turn, { scale = SMALL })) then
			return false
		end
		glowing(set:add("rim", turn, { scale = SMALL }), true)
	end
	glowing(set:add("dial", base, { scale = SMALL }))
	-- what stands on the edge steps aside for the camera
	for i = 0, 7 do
		local degrees = 22.5 + i * 45
		local parts = glowing(set:add(i % 3 == 1 and "stump" or "pillar", ringed(degrees, 66 * SMALL), { scale = 0.95 }), i % 2 == 0)
		local crystals = glowing(set:add("cluster", ringed(degrees + 22, 67 * SMALL) * CFrame.Angles(0, i, 0), { scale = 0.8 }), i % 2 == 1)
		for k, group in ipairs({ parts or {}, crystals or {} }) do
			table.insert(self.edge, { way = ringed(degrees + (k - 1) * 22, 1).Position - ShowStage.Center, parts = group, hidden = 0 })
		end
	end
	local dice = Random.new(9)
	for i = 0, 9 do
		local y = i % 2 == 0 and dice:NextNumber(10, 60) or dice:NextNumber(-20, 6)
		glowing(set:add(i % 3 == 0 and "shard" or i % 3 == 1 and "island" or "rockA", ringed(i * 36 + dice:NextNumber(-9, 9), dice:NextNumber(150, 210), y) * CFrame.Angles(0.2, i, 0.15), { scale = dice:NextNumber(3.6, 6), bob = 3 }), i % 2 == 0)
	end
	set:add("moon", Quarry.toward(Sky.spot(ShowStage.Center, 24, 24, 465), ShowStage.Center), { scale = 6.4 })
	Sky.clouds(set, ShowStage.Center, {
		{ "Tower", -38, -5, 17 }, { "Bank", -8, -5, 15 }, { "Tower", 46, -6, 20 }, { "Bank", 80, -5, 14 }, { "Tower", 112, -6, 16 },
		{ "Bank", 146, -5, 17 }, { "Tower", 184, -6, 19 }, { "Bank", 218, -5, 15 }, { "Tower", 254, -6, 17 }, { "Bank", 292, -5, 15 }, { "Tower", 324, -6, 15 },
	})
	return true
end

function ShowStage.new()
	local self = setmetatable({ set = Quarry.set("Showcase"), first = {}, second = {}, edge = {}, crowd = {}, numbers = {}, struck = 0 }, ShowStage)
	build(self)
	local folder = self.set.folder
	for i = 1, MOST_DUMMIES do
		local model = Instance.new("Model")
		model.Name = "Dummy" .. i
		local root = Instance.new("Part")
		root.Name, root.Size, root.Transparency = "HumanoidRootPart", v3(2, 2, 1), 1
		root.Anchored, root.CanCollide, root.CanQuery, root.CanTouch = true, false, false, false
		root.Parent = model
		model.PrimaryPart = root
		local body = MeshKit.part("Showcase/dummy", drawDummy, { crease = 34 })
		body.Name, body.Anchored = "Body", true
		body.Parent = model
		local ink = Instance.new("Highlight")
		ink.FillTransparency, ink.FillColor, ink.OutlineColor, ink.DepthMode = 1, WHITE, rgb(20, 10, 26), Enum.HighlightDepthMode.Occluded
		ink.Adornee = model
		ink.Parent = model
		self.crowd[i] = { model = model, root = root, body = body, ink = ink, offset = body.PivotOffset:Inverse(), lean = Vector3.zero, speed = Vector3.zero, flash = 0 }
	end
	for i = 1, MOST_NUMBERS do
		local anchor = Instance.new("Part")
		anchor.Name, anchor.Size, anchor.Transparency = "Number", Vector3.one * 0.2, 1
		anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
		anchor.CFrame = CFrame.new(ShowStage.Center)
		local board = Instance.new("BillboardGui")
		board.Size, board.AlwaysOnTop, board.LightInfluence, board.Enabled = UDim2.fromScale(9, 3.6), true, 0, false
		local text = Instance.new("TextLabel")
		text.Size, text.BackgroundTransparency, text.TextScaled, text.Font = UDim2.fromScale(1, 1), 1, true, Enum.Font.Bangers
		local ink = Instance.new("UIStroke")
		ink.Thickness, ink.Color = 3, rgb(24, 8, 26)
		ink.Parent = text
		text.Parent = board
		board.Parent = anchor
		anchor.Parent = folder
		self.numbers[i] = { anchor = anchor, board = board, text = text, ink = ink }
	end
	return self
end

function ShowStage:enter(glow, second)
	for _, part in ipairs(self.first) do
		part.Color = glow
	end
	for _, part in ipairs(self.second) do
		part.Color = second
	end
	self.set.folder.Parent = workspace
	self.lastMood, self.lastSky = Mood.current()
	Mood.enter(Vault.mood, true)
end

function ShowStage:leave()
	self.set.folder.Parent = nil
	if self.lastMood and Mood.current() == Vault.mood then
		Mood.enter(self.lastMood, self.lastSky)
	end
	self.lastMood = nil
end

---------------------------------------------------------------- dummies
function ShowStage:dummies(places, watched)
	local models = {}
	for i, dummy in ipairs(self.crowd) do
		local at = places[i]
		if at then
			local flat = v3(watched.X, at.Y, watched.Z)
			dummy.floor = (flat - at).Magnitude > 0.1 and Quarry.toward(at, flat) or CFrame.new(at)
			dummy.lean, dummy.speed, dummy.flash = Vector3.zero, Vector3.zero, 0
			dummy.root.CFrame = dummy.floor * CFrame.new(0, 3, 0)
			dummy.body:PivotTo(dummy.floor)
			dummy.model.Parent = self.set.folder
			models[i] = dummy.model
		else
			dummy.floor = nil
			dummy.model.Parent = nil
		end
	end
	return models
end

-- A number that jumps out of a point.
function ShowStage:number(at, text, color, size)
	self.struck = self.struck % MOST_NUMBERS + 1
	local number = self.numbers[self.struck]
	number.born, number.at, number.size = os.clock(), at + v3(math.random() * 4.4 - 2.2, math.random() * 2.4 - 0.6, math.random() * 4.4 - 2.2), size or 1
	number.text.Text, number.text.TextColor3 = text, color
	number.board.Enabled = true
end

function ShowStage:strike(index, from, power, text, color)
	local dummy = self.crowd[index]
	if not dummy or not dummy.floor then
		return
	end
	local away = dummy.floor.Position - from
	away = v3(away.X, 0, away.Z)
	away = away.Magnitude > 0.1 and away.Unit or -dummy.floor.LookVector
	dummy.speed += away * 7 * power
	dummy.flash = 1
	if text then
		self:number(dummy.floor.Position + v3(0, 7.4, 0), text, color, 0.62 + power * 0.34)
	end
end

function ShowStage:step(time, dt, eye)
	self.set:move(time)
	local parts, frames = {}, {}
	for _, dummy in ipairs(self.crowd) do
		if dummy.floor then
			dummy.speed += (-dummy.lean * 130 - dummy.speed * 7) * dt
			dummy.lean += dummy.speed * dt
			local far = dummy.lean.Magnitude
			if far > 0.9 then
				dummy.lean *= 0.9 / far
			end
			local frame = dummy.floor
			if far > 0.002 then
				frame = CFrame.new(frame.Position) * CFrame.fromAxisAngle(Vector3.yAxis:Cross(dummy.lean).Unit, math.min(far, 0.9)) * frame.Rotation
			end
			table.insert(parts, dummy.body)
			table.insert(frames, frame * dummy.offset)
			dummy.flash = math.max(0, dummy.flash - dt * 6)
			dummy.ink.FillTransparency = 1 - dummy.flash * 0.75
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	for _, number in ipairs(self.numbers) do
		if number.born then
			local age = os.clock() - number.born
			if age > 0.95 then
				number.born, number.board.Enabled = nil, false
			else
				local pop = age < 0.12 and 0.4 + age / 0.12 * 0.95 or 1 + math.max(0, 0.35 - (age - 0.12) * 3)
				number.anchor.CFrame = CFrame.new(number.at + v3(0, 3.4 * (1 - (1 - age / 0.95) ^ 3), 0))
				number.board.Size = UDim2.fromScale(9 * number.size * pop, 3.6 * number.size * pop)
				local fade = math.clamp((age - 0.6) / 0.35, 0, 1)
				number.text.TextTransparency, number.ink.Transparency = fade, fade
			end
		end
	end
	local toEye = (eye - ShowStage.Center) * v3(1, 0, 1)
	local near = toEye.Magnitude > 1 and toEye.Unit or Vector3.zAxis
	for _, piece in ipairs(self.edge) do
		local wanted = piece.way:Dot(near) > 0.12 and 1 or 0
		if piece.hidden ~= wanted then
			piece.hidden = wanted > piece.hidden and math.min(wanted, piece.hidden + dt * 4) or math.max(wanted, piece.hidden - dt * 4)
			for _, part in pairs(piece.parts) do
				part.Transparency = piece.hidden
			end
		end
	end
end

return ShowStage
