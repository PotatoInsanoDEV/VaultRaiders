-- The passive tree: the button on the HUD (key K) and the full-screen window where three
-- branches grow out of the core that holds the points. Draws the save and asks the server;
-- decides nothing. The paintings come from PassiveArt.
--
-- The window has three arrangements: "full" shows the whole tree beside the details,
-- "side" (a phone on its side) one branch growing to the right, "tall" (an upright phone)
-- one branch growing up with the details below.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")
local MarketplaceService = game:GetService("MarketplaceService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = require(Modules:WaitForChild("Remotes"))
local PassiveTree = require(Modules:WaitForChild("PassiveTree"))
local VipData = require(Modules:WaitForChild("VipData"))
local Kit = require(script.Parent:WaitForChild("HudKit"))
local Art = require(script.Parent:WaitForChild("PassiveArt"))

local C = Kit.Colors
local make, frame, label, tween = Kit.make, Kit.frame, Kit.label, Kit.tween
local px, scaled, v2, rgb = UDim2.fromOffset, UDim2.fromScale, Vector2.new, Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local MIDDLE = v2(0.5, 0.5)
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local BACK, LINEAR, SINE = Enum.EasingStyle.Back, Enum.EasingStyle.Linear, Enum.EasingStyle.Sine
local SLEEPING, SLEEPING_ICON = rgb(112, 102, 128), rgb(142, 132, 158) -- plates and icons still closed
local ROYAL = rgb(255, 205, 84)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local touch = UserInputService.TouchEnabled
local data -- the save, as the server sent it
local ranks, stats = {}, PassiveTree.Stats(nil)
local free = 0
local vip = false
local isOpen = false

local function newGui(name, order, whole)
	local gui = make("ScreenGui", nil, { Name = name, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = order, IgnoreGuiInset = whole == true, Enabled = false })
	gui.Parent = playerGui
	return gui
end

local function centred(size, zIndex, more)
	local props = { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = scaled(size, size), ZIndex = zIndex }
	for key, value in pairs(more or {}) do
		props[key] = value
	end
	return props
end

local function plural(amount, one, many)
	return amount .. " " .. (amount == 1 and one or many)
end

---------------------------------------------------------------- button on the HUD
-- At the top, between the zone banner and the combo counter; on an upright phone in the
-- corner beside the status card.
local hud = newGui("PassivesButton", 4)
local hudButton = make("TextButton", hud, { AnchorPoint = v2(1, 0), Size = px(148, 44), BackgroundTransparency = 1, Text = "", AutoButtonColor = false })
local hudScale = make("UIScale", hudButton)
local hudPlate = Kit.picture(hudButton, "brush", { AnchorPoint = MIDDLE, Position = UDim2.new(0.5, 6, 0.5, 0), Size = UDim2.new(1, 22, 1, 12) })
local hudTree = make("Frame", hudButton, { AnchorPoint = MIDDLE, Position = UDim2.new(0, 20, 0.5, -2), Size = px(48, 48), BackgroundTransparency = 1, ZIndex = 2 })
Kit.picture(hudTree, "orb", centred(1.16, 1))
Art.picture(hudTree, "icon/Tree", centred(0.72, 2))
local hudText = label(hudButton, { Display = true, Position = px(50, 0), Size = UDim2.new(1, -54, 1, 0), TextSize = 23, TextWrapped = false, TextXAlignment = LEFT, ZIndex = 2, Text = "PASSIVAS" })
if not touch then
	local key = frame(hudButton, { AnchorPoint = MIDDLE, Position = UDim2.new(0.62, 0, 1, 0), Size = px(26, 21), BackgroundColor3 = C.Gold, ZIndex = 3 }, 4)
	Kit.skin(key, "button", 2, true, 0.4)
	label(key, { Display = true, Size = scaled(1, 1), TextSize = 16, ZIndex = 2, Text = "K" })
end
local hudBadge = make("Frame", hudButton, { AnchorPoint = MIDDLE, Position = UDim2.new(0, 42, 0, 4), Size = px(34, 34), BackgroundTransparency = 1, ZIndex = 4, Visible = false })
Kit.picture(hudBadge, "burst", centred(1.35, 1, { ImageColor3 = C.Red }))
local hudCount = label(hudBadge, { Display = true, Size = scaled(1, 1), TextSize = 19, TextWrapped = false, ZIndex = 2, Text = "" })
TweenService:Create(make("UIScale", hudBadge, { Scale = 0.92 }), TweenInfo.new(0.5, SINE, Enum.EasingDirection.InOut, -1, true), { Scale = 1.2 }):Play()
for event, size in pairs({ MouseEnter = 1.06, MouseLeave = 1, MouseButton1Down = 0.93, MouseButton1Up = 1 }) do
	hudButton[event]:Connect(function()
		tween(hudTree:FindFirstChildOfClass("UIScale") or make("UIScale", hudTree), 0.12, { Scale = size == 1 and 1 or size * size })
		tween(hudPlate, 0.12, { ImageColor3 = size > 1 and WHITE or rgb(236, 226, 226) })
	end)
end

local function placeHud()
	local screen = hud.AbsoluteSize
	if screen.X < 1 then
		return
	end
	-- the same numbers as in DungeonHud and Main
	local layout = math.clamp(math.min(screen.X / 960, screen.Y / 540), 0.7, 1.15)
	local size = touch and 1 or math.clamp(layout, 0.9, 1.1)
	local wide = 148
	if screen.Y > screen.X then
		hudButton.Position = UDim2.new(1, -10, 0, 14)
		wide = math.min(148, screen.X - 14 - 318 * layout)
	else
		local banner = screen.X < 800 and 300 or 400
		local bannerEnd = math.max(screen.X / 2, 14 + (326 + banner / 2) * layout) + (banner / 2 + 8) * layout
		local comboStart = screen.X - 22 - 196 * layout
		hudButton.Position = UDim2.new(1, comboStart - screen.X, 0, 6)
		wide = math.min(148, (comboStart - bannerEnd) / size)
	end
	-- no room for the word: the tree alone
	hudText.Visible, hudPlate.Visible = wide >= 124, wide >= 124
	hudBadge.Position = wide >= 124 and UDim2.new(1, -6, 0, 5) or px(44, 4)
	hudButton.Size = px(wide >= 124 and wide or 48, 44)
	hudText.TextSize = wide >= 140 and 22 or 19
	hudScale.Scale = size
end
hud:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeHud)
placeHud()

---------------------------------------------------------------- the window
local back = newGui("PassivesSky", 6, true)
back.ScreenInsets = Enum.ScreenInsets.None -- behind the notch too
local gui = newGui("Passives", 7, true)
local root, rootScale -- everything, in units that suit the arrangement
local mode, area = "full", v2(0, 0) -- area: size of the tree's field in those units
local shownBranch, selected = "Luck", "LuckRoot"
local tree, field, core, card, more, title, tabs, strip, resetButton, vipButton, confirm
local nodes, links, groves, stars = {}, {}, {}, {}
local showDetails, refresh, arrange -- defined below

local function toneOf(node)
	return Art.Tones[node.Vip and "Vip" or node.Branch]
end

-- Centre of a node in the field. The side branches of the full tree lean out of the core.
local function spotOf(node)
	if mode == "side" then
		local step = math.max(70, (area.X - 178) / 5)
		return v2(130 + (node.Tier - 1) * step, area.Y / 2 - 4 + node.X * math.min(98, area.Y / 2 - 52))
	elseif mode == "tall" then
		local step = math.max(68, (area.Y - 194) / 5)
		return v2(area.X / 2 + node.X * math.min(118, area.X / 2 - 48), field.Size.Y.Offset - 146 - (node.Tier - 1) * step)
	end
	local stretch = math.clamp(area.X / 930, 1, 1.25)
	local middle, foot = area.X / 2, area.Y - 54
	if node.Branch == "Luck" then
		local up = (node.Tier - 1) / 5
		up -= 0.07 * math.sin(up * math.pi) -- more air around the capstone
		return v2(middle + node.X * 92, foot - 104 - up * (foot - 104 - 92))
	end
	-- a curve from the core outwards and up, with the lanes on either side of it
	local side = node.Branch == "Reach" and -1 or 1
	local reach = 325 * stretch
	local s = (node.Tier / 6) ^ 0.8
	local x = 2 * s * (1 - s) * reach * 1.08 + s * s * reach
	local y = 2 * s * (1 - s) * 14 + s * s * (foot - 92)
	local dx, dy = 2 * (1 - 2 * s) * reach * 1.08 + 2 * s * reach, 2 * (1 - 2 * s) * 14 + 2 * s * (foot - 92)
	local length = math.sqrt(dx * dx + dy * dy)
	local lane = node.X * side * 88
	return v2(middle + side * (x + dy / length * lane), foot - y + dx / length * lane)
end

local function coreSpot()
	if mode == "side" then
		return v2(52, area.Y / 2 - 4)
	elseif mode == "tall" then
		return v2(area.X / 2, field.Size.Y.Offset - 56)
	end
	return v2(area.X / 2, area.Y - 54)
end

---------------------------------------------------------------- nodes and branches
local SIZES = { full = { 58, 86, 52 }, side = { 54, 74, 50 }, tall = { 56, 78, 50 } } -- node, capstone, VIP

local function newNode(grove, node)
	local tone = toneOf(node)
	local kind = node.Vip and "Vip" or node.Branch
	local holder = make("Frame", grove, { Name = node.Id, AnchorPoint = MIDDLE, BackgroundTransparency = 1, ZIndex = node.Capstone and 6 or 5 })
	local view = { node = node, holder = holder, scale = make("UIScale", holder) }
	view.halo = Art.picture(holder, "halo", centred(2.5, 0, { ImageColor3 = tone.glow, Visible = false }))
	view.burst = Kit.picture(holder, "burst", centred(node.Capstone and 2.1 or 1.8, 1, { ImageColor3 = tone.glow, Visible = false }))
	view.ring = Art.picture(holder, "ring", centred(1.5, 2, { ImageColor3 = tone.light, Visible = false }))
	-- a plain disc until the plate is painted
	local plain = frame(holder, centred(1, 3, { BackgroundColor3 = C.Night }), "round")
	Kit.stroke(plain, tone.glow, 3)
	view.plate = Art.picture(holder, "plate/" .. kind, centred(1.4, 3), function()
		plain.Visible = false
	end)
	view.icon = Art.picture(holder, "icon/" .. node.Icon, centred(0.7, 4))
	view.mark = make("Frame", holder, centred(1.34, 5, { BackgroundTransparency = 1, Visible = false }))
	Kit.corner(view.mark, "round")
	Kit.stroke(view.mark, WHITE, 3)
	view.badge = frame(holder, { AnchorPoint = MIDDLE, Position = UDim2.new(0.5, 0, 1, 1), Size = px(38, 18), BackgroundColor3 = C.Inset, ZIndex = 6 }, 9)
	view.badgeLine = Kit.stroke(view.badge, tone.glow, 2)
	view.count = label(view.badge, { Display = true, Size = scaled(1, 1), TextSize = 15, TextWrapped = false, Text = "" })
	view.lock = Art.picture(holder, "icon/Lock", { AnchorPoint = MIDDLE, Position = node.Vip and scaled(0.92, 0.72) or scaled(0.5, 1), Size = px(28, 28), ZIndex = 7 })
	if node.Vip then
		Art.picture(holder, "icon/Crown", { AnchorPoint = MIDDLE, Position = scaled(0.5, -0.1), Size = px(30, 30), ZIndex = 7 })
	end
	local button = make("TextButton", holder, centred(1.25, 8, { BackgroundTransparency = 1, Text = "" }))
	button.Activated:Connect(function()
		selected = node.Id
		showDetails()
		view.scale.Scale = 0.9
		tween(view.scale, 0.25, { Scale = 1 }, BACK)
	end)
	button.MouseEnter:Connect(function()
		tween(view.scale, 0.12, { Scale = 1.1 })
	end)
	button.MouseLeave:Connect(function()
		tween(view.scale, 0.12, { Scale = 1 })
	end)
	nodes[node.Id] = view
end

-- Shows a painting only up to an edge that slides along it.
local REVEAL = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.48, 0), NumberSequenceKeypoint.new(0.52, 1), NumberSequenceKeypoint.new(1, 1) })

local function newLink(grove, node, index)
	local tone, name = toneOf(node), "vine/" .. (node.Vip and "Vip" or node.Branch)
	local link = { node = node, flipped = node.X < 0 or node.X == 0 and index % 2 == 0 }
	link.base = Art.picture(grove, name, { AnchorPoint = MIDDLE, ImageColor3 = SLEEPING, ZIndex = 2 })
	link.lit = Art.picture(grove, name, { AnchorPoint = MIDDLE, ZIndex = 3, Visible = false })
	link.gradient = make("UIGradient", link.lit, { Transparency = REVEAL, Rotation = link.flipped and 180 or 0 })
	link.spark = Kit.picture(grove, "glint", { AnchorPoint = MIDDLE, Size = px(20, 20), ImageColor3 = tone.light, ZIndex = 4, Visible = false })
	links[node.Id] = link
end

-- Lays a painted branch from one point to another.
local function stretch(image, from, to, thick, flipped)
	local way = to - from
	image.Position = px((from.X + to.X) / 2, (from.Y + to.Y) / 2)
	image.Size = px(way.Magnitude * 256 / 232, thick)
	image.Rotation = math.deg(math.atan2(way.Y, way.X)) + (flipped and 180 or 0)
end

local function setLit(link, lit, time)
	local on = v2(link.flipped and -0.6 or 0.6, 0)
	if lit and not link.on then
		link.lit.Visible = true
		link.gradient.Offset = -on
	end
	if link.on ~= lit then
		link.on = lit
		if time then
			tween(link.gradient, time, { Offset = lit and on or -on }, SINE)
		else
			link.gradient.Offset = lit and on or -on
		end
	end
	link.spark.Visible = lit
end

---------------------------------------------------------------- light and noise of learning
local rng = Random.new()

local function shock(parent, at, color, size)
	local ring = frame(parent, { AnchorPoint = MIDDLE, Position = at, Size = px(30, 30), BackgroundTransparency = 1, ZIndex = 20 }, "round")
	tween(Kit.stroke(ring, color, 16), 0.5, { Thickness = 0 })
	tween(ring, 0.5, { Size = px(size, size) }).Completed:Connect(function()
		ring:Destroy()
	end)
end

local function shower(parent, at, colors, amount, far)
	for i = 1, amount do
		local angle, size = i / amount * math.pi * 2 + rng:NextNumber(-0.3, 0.3), rng:NextInteger(18, 44)
		local reach = far * rng:NextNumber(0.5, 1)
		local piece = Kit.picture(parent, "glint", { AnchorPoint = MIDDLE, Position = at, Size = px(size, size), ImageColor3 = colors[i % #colors + 1], Rotation = rng:NextInteger(0, 90), ZIndex = 21 })
		tween(piece, rng:NextNumber(0.55, 0.95), { Position = at + px(math.cos(angle) * reach, math.sin(angle) * reach), Size = px(0, 0), Rotation = rng:NextInteger(-200, 200) }).Completed:Connect(function()
			piece:Destroy()
		end)
	end
end

-- The branch fills from its root, then the node bursts open.
local function celebrate(id, fresh)
	local view, link = nodes[id], links[id]
	local tone, node = toneOf(view.node), view.node
	local grove = groves[node.Branch]
	local at = view.holder.Position
	local full = ranks[id] == node.Max
	core.pop.Scale = 0.86
	tween(core.pop, 0.35, { Scale = 1 }, BACK)
	if fresh then
		link.on = false
		setLit(link, true, 0.32)
		task.wait(0.28)
	end
	view.scale.Scale = 1.55
	tween(view.scale, 0.45, { Scale = 1 }, BACK)
	local flash = Art.picture(grove, "halo", { AnchorPoint = MIDDLE, Position = at, Size = px(260, 260), ImageColor3 = WHITE, ZIndex = 19 })
	tween(flash, 0.4, { ImageTransparency = 1, Size = px(90, 90) }).Completed:Connect(function()
		flash:Destroy()
	end)
	shock(grove, at, WHITE, 130)
	task.delay(0.08, shock, grove, at, tone.glow, full and 330 or 210)
	shower(grove, at, { tone.light, tone.glow, WHITE }, full and 32 or 20, full and 230 or 140)
end

---------------------------------------------------------------- details of the chosen node
local function newCard()
	card = { frame = frame(root, { BackgroundColor3 = C.Gold, ZIndex = 4, Active = true }, 10) }
	Kit.skin(card.frame, "plaque", 6, true)
	local body = card.frame
	local picture = make("Frame", body, { Position = px(18, 16), Size = px(62, 62), BackgroundTransparency = 1 })
	card.plate = Art.picture(picture, "plate/Luck", centred(1.4, 1))
	card.icon = Art.picture(picture, "icon/LuckRoot", centred(0.72, 2))
	card.crown = Art.picture(picture, "icon/Crown", { AnchorPoint = MIDDLE, Position = scaled(0.5, -0.06), Size = px(30, 30), ZIndex = 3 })
	card.name = label(body, { Display = true, Position = px(98, 12), Size = UDim2.new(1, -110, 0, 30), TextSize = 25, TextWrapped = false, TextXAlignment = LEFT })
	card.kind = label(body, { Position = px(98, 42), Size = UDim2.new(1, -110, 0, 16), TextSize = 13, TextXAlignment = LEFT })
	card.pips = {}
	for i = 1, 5 do
		local pip = make("Frame", body, { AnchorPoint = MIDDLE, Position = px(106 + (i - 1) * 21, 71), Size = px(11, 11), Rotation = 45, BackgroundColor3 = C.Inset })
		card.pips[i] = { frame = pip, line = Kit.stroke(pip, C.Gold, 2) }
	end
	card.text = label(body, { Position = px(18, 90), Size = UDim2.new(1, -36, 0, 36), TextSize = 14, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top })
	local box = frame(body, { Position = px(14, 130), Size = UDim2.new(1, -28, 0, 62), BackgroundColor3 = rgb(30, 20, 28), BackgroundTransparency = 0.1 }, 6)
	card.box, card.boxLine = box, Kit.stroke(box, C.Gold, 1.5, 0.6)
	card.now = label(box, { AnchorPoint = v2(1, 0), Position = UDim2.new(1, -84, 0, 4), Size = px(70, 14), TextSize = 11, TextColor3 = C.Muted, TextXAlignment = RIGHT, Text = "AGORA" })
	card.next = label(box, { AnchorPoint = v2(1, 0), Position = UDim2.new(1, -8, 0, 4), Size = px(72, 14), TextSize = 11, TextColor3 = C.Muted, TextXAlignment = RIGHT, Text = "PRÓXIMO" })
	card.rows = {}
	for i = 1, 2 do
		local y = i * 20 - 2
		card.rows[i] = {
			name = label(box, { Position = px(10, y), Size = UDim2.new(1, -150, 0, 20), TextSize = 13, TextWrapped = false, TextXAlignment = LEFT }),
			now = label(box, { Display = true, AnchorPoint = v2(1, 0), Position = UDim2.new(1, -84, 0, y), Size = px(70, 20), TextSize = 18, TextColor3 = C.Muted, TextXAlignment = RIGHT, TextWrapped = false }),
			arrow = label(box, { Display = true, AnchorPoint = v2(1, 0), Position = UDim2.new(1, -64, 0, y), Size = px(16, 20), TextSize = 18, Text = "»" }),
			next = label(box, { Display = true, AnchorPoint = v2(1, 0), Position = UDim2.new(1, -8, 0, y), Size = px(60, 20), TextSize = 21, TextXAlignment = RIGHT, TextWrapped = false }),
		}
	end
	card.need = label(body, { Position = px(18, 196), Size = UDim2.new(1, -36, 0, 34), TextSize = 14 })
	card.button, card.buttonText = Kit.button(body, { Position = px(14, 234), Size = UDim2.new(1, -28, 0, 52), BackgroundColor3 = C.Green, TextSize = 27 }, function()
		local node = PassiveTree.Get(selected)
		if node.Vip and not vip then
			if VipData.GamePassId ~= 0 then
				MarketplaceService:PromptGamePassPurchase(player, VipData.GamePassId)
			end
		elseif data and PassiveTree.CanLearn(data, selected, vip) and os.clock() >= (card.waitUntil or 0) then
			card.waitUntil = os.clock() + 0.2
			Remotes.Get("RequestLearnPassive"):FireServer(selected)
		end
	end)
	-- every total, on large screens
	card.totals = make("Frame", body, { Position = px(18, 300), Size = UDim2.new(1, -36, 1, -312), BackgroundTransparency = 1 })
	Kit.picture(card.totals, "brush", { AnchorPoint = v2(0.5, 0), Position = UDim2.new(0.5, 0, 0, -8), Size = px(230, 42) })
	label(card.totals, { Display = true, Position = px(0, 0), Size = UDim2.new(1, 0, 0, 26), TextSize = 22, TextColor3 = C.Gold, ZIndex = 2, Text = "SEUS BÔNUS" })
	card.sums = {}
	for i, total in ipairs(PassiveTree.Totals) do
		local group = table.find(PassiveTree.Order, total.Branch)
		local row = make("Frame", card.totals, { Position = UDim2.new(0, 0, (i - 1 + (group - 1) * 0.6) / 16.2, 36 - (i - 1) * 2.3), Size = UDim2.new(1, 0, 0, 17), BackgroundTransparency = 1 })
		card.sums[total.Key] = {
			name = label(row, { Size = UDim2.new(1, -70, 1, 0), TextSize = 14, TextWrapped = false, TextXAlignment = LEFT, Text = total.Name }),
			value = label(row, { Display = true, AnchorPoint = v2(1, 0), Position = scaled(1, 0), Size = UDim2.new(0, 70, 1, 0), TextSize = 17, TextWrapped = false, TextXAlignment = RIGHT }),
			color = PassiveTree.Branches[total.Branch].Light,
		}
	end
end

-- What the node says about its door: a text and its colour.
local OPEN, SHUT = rgb(140, 236, 146), rgb(255, 132, 116)
local function needOf(node, why)
	if node.Vip and not vip then
		return "Exclusivo para VIP", ROYAL
	elseif why == "node" then
		return "Requer " .. PassiveTree.Get(node.After).Name .. " no nível " .. node.AfterRank, SHUT
	elseif why == "branch" then
		local missing = node.Spent - PassiveTree.Spent(data, node.Branch)
		return "Coloque mais " .. plural(missing, "ponto", "pontos") .. " em " .. PassiveTree.Branches[node.Branch].Name, SHUT
	elseif why == "points" then
		return "Suba de nível para ganhar pontos", C.Muted
	elseif why == "max" then
		return "Tudo o que esta passiva pode dar", ROYAL
	end
	return "Custa 1 ponto • você tem " .. free, OPEN
end

function showDetails()
	local node = PassiveTree.Get(selected)
	local tone, rank = toneOf(node), ranks[selected] or 0
	local ok, why = PassiveTree.CanLearn(data or { Level = 1 }, selected, vip)
	local kind = node.Vip and "Vip" or node.Branch
	for id, view in pairs(nodes) do
		view.mark.Visible = id == selected
	end
	card.frame.BackgroundColor3 = tone.glow
	Art.set(card.plate, (rank > 0 and "full/" or "plate/") .. kind)
	Art.set(card.icon, "icon/" .. node.Icon)
	card.boxLine.Color = tone.glow
	card.crown.Visible = node.Vip == true
	card.name.Text, card.name.TextColor3 = Kit.upper(node.Name), tone.light
	local branch = PassiveTree.Branches[node.Branch]
	card.kind.Text = Kit.upper(branch.Name) .. (node.Vip and " • VIP" or node.Capstone and " • SUPREMA" or "") .. " • NÍVEL " .. rank .. "/" .. node.Max
	card.kind.TextColor3 = C.Muted
	for i, pip in ipairs(card.pips) do
		pip.frame.Visible = i <= node.Max
		pip.frame.BackgroundColor3 = i <= rank and tone.light or C.Inset
		pip.line.Color = i <= rank and WHITE or tone.glow
	end
	card.text.Text = node.Text

	local rows, now = PassiveTree.Describe(selected, math.min(rank + 1, node.Max)), PassiveTree.Describe(selected, rank)
	for _, amount in pairs(node.Effects) do
		if amount == true then
			table.insert(rows, { Name = node.Vip and "Visual exclusivo" or "Poder supremo", Value = "SIM" })
			table.insert(now, { Name = "", Value = rank > 0 and "SIM" or "NÃO" })
		end
	end
	for i, row in ipairs(card.rows) do
		local entry = rows[i]
		for _, object in pairs(row) do
			object.Visible = entry ~= nil
		end
		if entry then
			row.name.Text = entry.Name
			row.now.Text = rank == 0 and entry.Value ~= "SIM" and "0%" or now[i].Value
			row.next.Text, row.next.TextColor3 = rank == node.Max and "MÁX" or entry.Value, rank == node.Max and ROYAL or tone.light
		end
	end
	card.need.Text, card.need.TextColor3 = needOf(node, why)

	local text, color = "APRENDER", C.Green
	if node.Vip and not vip then
		local sold = VipData.GamePassId ~= 0
		text, color = sold and "VIRAR VIP" or "VIP EM BREVE", sold and C.Ember or C.Disabled
	elseif not ok then
		text, color = why == "max" and "NO MÁXIMO" or why == "points" and "SEM PONTOS" or "BLOQUEADA", C.Disabled
	end
	card.buttonText.Text, card.button.BackgroundColor3 = text, color
end

---------------------------------------------------------------- the whole window, built once
local function newCore()
	core = { frame = make("Frame", field, { AnchorPoint = MIDDLE, Size = px(104, 104), BackgroundTransparency = 1, ZIndex = 8 }) }
	core.pop = make("UIScale", core.frame)
	core.rays = Kit.picture(field, "rays", { AnchorPoint = MIDDLE, Size = px(900, 900), ImageColor3 = rgb(255, 176, 90), ImageTransparency = 0.93, ZIndex = 0 })
	core.halo = Art.picture(core.frame, "halo", centred(3.4, 0, { ImageColor3 = C.Ember }))
	core.fire = Kit.picture(core.frame, "fire", centred(1.52, 1))
	Kit.picture(core.frame, "orb", centred(1.143, 2))
	core.points = label(core.frame, { Display = true, Position = px(0, -7), Size = scaled(1, 1), TextSize = 50, TextWrapped = false, ZIndex = 3 })
	Kit.gradient(core.points, WHITE, C.Gold)
	core.caption = label(core.frame, { Display = true, Position = UDim2.new(0, 0, 0.5, 14), Size = UDim2.new(1, 0, 0, 22), TextSize = 17, TextColor3 = C.Gold, TextWrapped = false, ZIndex = 3 })
end

local function newConfirm()
	confirm = { frame = make("Frame", root, { Size = scaled(1, 1), BackgroundColor3 = C.Night, BackgroundTransparency = 0.3, Active = true, Visible = false, ZIndex = 30 }) }
	local window = frame(confirm.frame, { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = px(350, 206), BackgroundColor3 = C.Night, Active = true }, 10)
	Kit.stroke(window, C.Gold, 4)
	Kit.skin(window, "panel", 16, false, 0.7)
	confirm.pop = make("UIScale", window)
	label(window, { Display = true, Position = px(16, 14), Size = UDim2.new(1, -32, 0, 34), TextSize = 29, TextColor3 = C.Gold, Text = "REINICIAR PASSIVAS?" })
	confirm.text = label(window, { Position = px(20, 50), Size = UDim2.new(1, -40, 0, 38), TextSize = 14 })
	Kit.icon(window, "Hud", "Coin", { AnchorPoint = v2(1, 0.5), Position = UDim2.new(0.5, -8, 0, 109), Size = px(30, 30) })
	confirm.cost = label(window, { Display = true, Position = UDim2.new(0.5, 0, 0, 93), Size = px(150, 32), TextSize = 28, TextColor3 = rgb(255, 218, 120), TextXAlignment = LEFT })
	Kit.button(window, { Position = px(16, 138), Size = px(154, 52), BackgroundColor3 = C.Blue, TextSize = 24, Text = "VOLTAR" }, function()
		confirm.frame.Visible = false
	end)
	confirm.button, confirm.buttonText = Kit.button(window, { Position = px(180, 138), Size = px(154, 52), BackgroundColor3 = C.Red, TextSize = 24, Text = "REINICIAR" }, function()
		if data.Gold >= PassiveTree.ResetCost(data) then
			confirm.frame.Visible = false
			Remotes.Get("RequestResetPassives"):FireServer()
		end
	end)
end

local function showConfirm()
	local spent, cost = PassiveTree.Spent(data), PassiveTree.ResetCost(data)
	if spent == 0 then
		return
	end
	local enough = data.Gold >= cost
	confirm.text.Text = (spent == 1 and "Seu ponto volta" or "Seus " .. spent .. " pontos voltam") .. " para o núcleo e você escolhe tudo de novo."
	confirm.cost.Text = tostring(cost)
	confirm.cost.TextColor3 = enough and rgb(255, 218, 120) or SHUT
	confirm.button.BackgroundColor3 = enough and C.Red or C.Disabled
	confirm.buttonText.Text = enough and "REINICIAR" or "FALTA OURO"
	confirm.frame.Visible = true
	confirm.pop.Scale = 0.7
	tween(confirm.pop, 0.25, { Scale = 1 }, BACK)
end

local function selectBranch(id)
	shownBranch = id
	if PassiveTree.Get(selected).Branch ~= id then
		selected = id .. "Root"
	end
	arrange()
	refresh()
end

local close

local function build()
	local night = make("Frame", back, { Size = scaled(1, 1), BackgroundColor3 = rgb(12, 8, 20), Active = true })
	Art.picture(night, "sky")
	local seed = Random.new(5)
	for i = 1, 46 do
		local size = seed:NextInteger(5, 13) * (i % 9 == 0 and 2 or 1)
		local star = Kit.picture(night, "glint", { AnchorPoint = MIDDLE, Position = scaled(seed:NextNumber(), seed:NextNumber() ^ 1.2), Size = px(size, size), ImageColor3 = WHITE:Lerp(Art.Tones[PassiveTree.Order[i % 3 + 1]].light, 0.6), ImageTransparency = 0.25, ZIndex = 2 })
		if i % 3 == 0 then
			table.insert(stars, { image = star, size = size, phase = i })
		end
	end

	root = make("Frame", gui, { BackgroundTransparency = 1 })
	rootScale = make("UIScale", root)
	tree = make("ScrollingFrame", root, { BackgroundTransparency = 1, ScrollBarThickness = 0, CanvasSize = UDim2.new(), ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 1 })
	field = make("Frame", tree, { BackgroundTransparency = 1 })
	newCore()
	for index, id in ipairs(PassiveTree.Order) do
		local tone, branch = Art.Tones[id], PassiveTree.Branches[id]
		local grove = make("Frame", field, { Name = id, Size = scaled(1, 1), BackgroundTransparency = 1, ZIndex = 2 })
		groves[id] = grove
		-- the great limb behind the nodes
		local limbs = {}
		for i = 1, 3 do
			limbs[i] = Art.picture(grove, "vine/" .. id, { AnchorPoint = MIDDLE, ImageColor3 = tone.glow, ImageTransparency = 0.78, ZIndex = 1 })
		end
		local head = make("Frame", grove, { AnchorPoint = v2(0.5, 0), Size = px(260, 40), BackgroundTransparency = 1, ZIndex = 7 })
		local name = label(head, { Display = true, Size = UDim2.new(0.5, 30, 1, 0), TextSize = 34, TextWrapped = false, TextXAlignment = RIGHT, Text = Kit.upper(branch.Name) })
		Kit.gradient(name, WHITE, tone.glow)
		local count = label(head, { Display = true, Position = UDim2.new(0.5, 40, 0, 5), Size = UDim2.new(0.5, -40, 1, -5), TextSize = 21, TextWrapped = false, TextXAlignment = LEFT, TextColor3 = tone.light })
		groves[index] = { id = id, frame = grove, limbs = limbs, head = head, count = count }
	end
	for index, node in ipairs(PassiveTree.Nodes) do
		newLink(groves[node.Branch], node, index)
		newNode(groves[node.Branch], node)
	end

	-- more of the branch lies this way
	more = Art.picture(root, "icon/More", { AnchorPoint = MIDDLE, Size = px(34, 34), ZIndex = 6, Visible = false })
	title = make("Frame", root, { AnchorPoint = v2(0.5, 0), Size = px(420, 58), BackgroundTransparency = 1, ZIndex = 5 })
	Kit.picture(title, "brush", { Position = px(0, -4), Size = UDim2.new(1, 0, 1, 8) })
	local titleText = label(title, { Display = true, Size = scaled(1, 1), TextSize = 34, TextWrapped = false, ZIndex = 2, Text = "ÁRVORE DE PASSIVAS" })
	Kit.gradient(titleText, WHITE, C.Gold)

	tabs = { frame = make("Frame", root, { BackgroundTransparency = 1, ZIndex = 5 }) }
	for index, id in ipairs(PassiveTree.Order) do
		local button, text = Kit.button(tabs.frame, { Position = UDim2.new((index - 1) / 3, 3, 0, 0), Size = UDim2.new(1 / 3, -6, 1, 0), TextSize = 21 }, function()
			selectBranch(id)
		end)
		tabs[id] = { button = button, text = text }
	end
	strip = label(root, { TextSize = 12, ZIndex = 5, TextColor3 = C.Text })
	strip.RichText = false
	newCard()
	resetButton = Kit.button(root, { Size = px(150, 44), BackgroundColor3 = C.Red, TextSize = 21, Text = "REINICIAR", ZIndex = 5 }, showConfirm)
	local vipText
	vipButton, vipText = Kit.button(root, { Size = px(150, 44), BackgroundColor3 = C.Ember, TextSize = 21, ZIndex = 5 }, function()
		if VipData.GamePassId ~= 0 and not vip then
			MarketplaceService:PromptGamePassPurchase(player, VipData.GamePassId)
		end
	end)
	vipText.Text = VipData.GamePassId ~= 0 and "VIRAR VIP" or "VIP EM BREVE"
	vipText.Position, vipText.Size = px(24, 0), UDim2.new(1, -24, 1, 0)
	Art.picture(vipButton, "icon/Crown", { AnchorPoint = MIDDLE, Position = UDim2.new(0, 16, 0.5, -4), Size = px(40, 40), ZIndex = 2 })
	Kit.button(root, { AnchorPoint = v2(1, 0), Position = UDim2.new(1, -8, 0, 7), Size = px(54, 46), BackgroundColor3 = C.Red, TextSize = 28, Text = "X", ZIndex = 9 }, function()
		close()
	end)
	newConfirm()
end

---------------------------------------------------------------- arrangement
local function topInset()
	local ok, corner = pcall(function()
		return GuiService:GetGuiInset()
	end)
	return ok and typeof(corner) == "Vector2" and corner.Y or 58
end

function arrange()
	local screen, inset = gui.AbsoluteSize, topInset()
	if screen.X < 1 or not root then
		return
	end
	local height = screen.Y - inset
	mode = screen.X >= 900 and height >= 440 and "full" or screen.X > screen.Y and "side" or "tall"
	local fit
	if mode == "full" then
		fit = math.clamp(math.min(screen.X / 1280, height / 630), 0.6, 1.6)
	elseif mode == "side" then
		fit = math.clamp(math.min(screen.X / 800, height / 326), 0.85, 1.6)
	else
		fit = math.clamp(math.min(screen.X / 390, height / 740), 0.8, 1.7)
	end
	local wide, high, top = screen.X / fit, height / fit, inset / fit
	rootScale.Scale = fit
	root.Size = px(wide, high + top)

	local cardWide = mode == "full" and 330 or mode == "side" and 268 or wide - 16
	local cardHigh = mode == "full" and high - 18 or mode == "side" and 300 or 268
	card.frame.Size = px(cardWide, cardHigh)
	-- an upright phone gives the height to the tree
	local tight = mode == "tall"
	card.text.Position, card.box.Position = px(18, tight and 86 or 90), px(14, tight and 108 or 130)
	card.need.Position, card.need.Size = px(18, tight and 174 or 196), UDim2.new(1, -36, 0, tight and 26 or 34)
	card.button.Position = px(14, tight and 203 or 234)
	card.totals.Visible = mode == "full"
	card.name.TextSize = mode == "side" and 21 or 25
	if mode == "tall" then
		card.frame.Position = px(8, top + high - cardHigh - 8)
		area = v2(wide, high - cardHigh - 8 - 52 - 34)
		tree.Position = px(0, top + 52)
	else
		card.frame.Position = px(wide - cardWide - 12, top + (mode == "full" and 6 or (high - cardHigh) / 2))
		area = v2(wide - cardWide - 20, high - (mode == "side" and 22 or 0))
		tree.Position = px(0, top)
	end
	tree.Size = px(area.X, area.Y)
	local long = mode == "side" and v2(math.max(area.X, 130 + 70 * 5 + 48), area.Y) or mode == "tall" and v2(area.X, math.max(area.Y, 146 + 68 * 5 + 48)) or area
	field.Size = px(long.X, long.Y)
	tree.CanvasSize = px(long.X, long.Y)
	tree.ScrollingEnabled = long ~= area
	tree.ScrollingDirection = mode == "side" and Enum.ScrollingDirection.X or Enum.ScrollingDirection.Y

	-- the tree
	local from = coreSpot()
	core.frame.Position, core.rays.Position = px(from.X, from.Y), px(from.X, from.Y)
	core.frame.Size = mode == "full" and px(94, 94) or px(86, 86)
	core.points.TextSize = mode == "full" and 46 or 42
	core.caption.Position = UDim2.new(0, 0, 0.5, mode == "full" and 14 or 10)
	local sizes = SIZES[mode]
	for _, node in ipairs(PassiveTree.Nodes) do
		local view, link = nodes[node.Id], links[node.Id]
		local at = spotOf(node)
		local size = sizes[node.Capstone and 2 or node.Vip and 3 or 1]
		view.holder.Position, view.holder.Size = px(at.X, at.Y), px(size, size)
		link.from, link.to = node.After and spotOf(PassiveTree.Get(node.After)) or from, at
		stretch(link.base, link.from, at, 56, link.flipped)
		stretch(link.lit, link.from, at, 56, link.flipped)
	end
	for _, grove in ipairs(groves) do
		grove.frame.Visible = mode == "full" or grove.id == shownBranch
		local spots = { from }
		for i, tier in ipairs({ 2.1, 4, 6 }) do
			spots[i + 1] = spotOf({ Branch = grove.id, X = 0, Tier = tier })
			stretch(grove.limbs[i], spots[i], spots[i + 1], 250 - i * 50, i % 2 == 0)
		end
		grove.head.Visible = mode == "full"
		grove.head.Position = px(spots[4].X, 6)
	end

	-- what stands around it
	title.Visible = mode ~= "side"
	title.Position = mode == "full" and px(area.X / 2, top - 60) or px(wide / 2 + 16, top - 54)
	title.Size = mode == "full" and px(430, 58) or px(210, 50)
	title:FindFirstChildOfClass("TextLabel").Text = mode == "full" and "ÁRVORE DE PASSIVAS" or "PASSIVAS"
	title:FindFirstChildOfClass("TextLabel").TextSize = mode == "full" and 36 or 29
	tabs.frame.Visible = mode ~= "full"
	if mode == "side" then
		local left = math.max(190 / fit, 150)
		tabs.frame.Position, tabs.frame.Size = px(left, top - 50), px(wide - left - 74, 44)
	else
		tabs.frame.Position, tabs.frame.Size = px(6, top + 2), px(wide - 12, 46)
	end
	strip.Visible = mode ~= "full"
	if mode == "side" then
		strip.Position, strip.Size = px(12, top + high - 31), px(area.X - 12, 30)
		resetButton.Position, vipButton.Position = px(10, top + high - 78), px(10, top + 8)
	elseif mode == "tall" then
		strip.Position, strip.Size = px(12, top + high - cardHigh - 42), px(wide - 24, 32)
		resetButton.Position, vipButton.Position = px(8, tree.Position.Y.Offset + area.Y - 48), px(wide - 136, tree.Position.Y.Offset + area.Y - 48)
	else
		resetButton.Position, vipButton.Position = px(8, top + high - 50), px(area.X - 138, top + high - 50)
	end
	resetButton.Size, vipButton.Size = px(mode == "full" and 126 or 112, 42), px(mode == "full" and 138 or 128, 42)
	for _, button in ipairs({ resetButton, vipButton }) do
		button:FindFirstChildOfClass("TextLabel").TextSize = mode == "full" and 19 or 16
	end
end

-- Brings the chosen node of a scrolled branch into sight.
local function follow()
	local at, spare = nodes[selected].holder.Position, tree.CanvasSize
	tree.CanvasPosition = v2(
		math.clamp(at.X.Offset - area.X / 2, 0, math.max(0, spare.X.Offset - area.X)),
		math.clamp(at.Y.Offset - area.Y * 0.4, 0, math.max(0, spare.Y.Offset - area.Y)))
end

---------------------------------------------------------------- state
local function showNode(view, open, why)
	local node, tone = view.node, toneOf(view.node)
	local rank = ranks[node.Id] or 0
	local kind = node.Vip and "Vip" or node.Branch
	local working = rank > 0 and (vip or not node.Vip)
	local full = working and rank == node.Max
	local closed = rank == 0 and (why == "node" or why == "branch")
	local forbidden = node.Vip == true and not vip
	view.open = open
	Art.set(view.plate, (working and "full/" or "plate/") .. kind)
	view.plate.ImageColor3 = forbidden and rgb(214, 204, 214) or closed and SLEEPING or WHITE
	view.icon.ImageColor3 = forbidden and rgb(170, 158, 176) or closed and SLEEPING_ICON or rank == 0 and rgb(214, 208, 220) or WHITE
	view.icon.ImageTransparency = closed and 0.3 or 0
	view.halo.Visible = open or working
	view.halo.ImageTransparency = working and 0.45 or 0.6
	view.burst.Visible = full
	view.ring.Visible = open
	view.lock.Visible = forbidden or closed
	view.badge.Visible = not closed or forbidden
	view.badge.BackgroundColor3 = (full or forbidden) and ROYAL or C.Inset
	view.badgeLine.Color = (full or forbidden) and C.Outline or tone.glow
	view.count.Text = forbidden and "VIP" or full and "MÁX" or rank .. "/" .. node.Max
	view.count.TextColor3 = (full or forbidden) and WHITE or working and tone.light or C.Text
end

function refresh(animated)
	local before = ranks
	ranks, stats, free = PassiveTree.Ranks(data), PassiveTree.Stats(data, vip), PassiveTree.Free(data)
	hudBadge.Visible, hudCount.Text = free > 0, tostring(free)
	hud.Enabled = data ~= nil and data.Class ~= nil
	if not root then
		return
	end
	for _, node in ipairs(PassiveTree.Nodes) do
		local id = node.Id
		local open, why = PassiveTree.CanLearn(data, id, vip)
		showNode(nodes[id], open, why)
		local link, lit = links[id], (ranks[id] or 0) > 0 and (vip or not node.Vip)
		link.base.ImageColor3 = open and SLEEPING:Lerp(toneOf(node).glow, 0.55) or node.Vip and rgb(150, 128, 96) or SLEEPING
		if animated and (ranks[id] or 0) > (before[id] or 0) then
			task.spawn(celebrate, id, (before[id] or 0) == 0)
		else
			setLit(link, lit, animated and 0.4 or nil)
		end
	end
	core.points.Text = tostring(free)
	core.caption.Text = free == 1 and "PONTO" or "PONTOS"
	core.fire.ImageColor3 = free > 0 and WHITE or rgb(110, 84, 90)
	for _, grove in ipairs(groves) do
		local branch = PassiveTree.Branches[grove.id]
		local spent = PassiveTree.Spent(data, grove.id)
		grove.count.Text = spent .. "/" .. branch.Cost
		local tab, here = tabs[grove.id], grove.id == shownBranch
		tab.text.Text = Kit.upper(branch.Name) .. " " .. spent
		tab.button.BackgroundColor3 = here and branch.Color or C.Disabled:Lerp(C.Night, 0.35)
		tab.text.TextTransparency = here and 0 or 0.2
	end
	local words = {}
	for _, total in ipairs(PassiveTree.Totals) do
		local gain = PassiveTree.Gain(stats, total.Key)
		local sum, none = card.sums[total.Key], string.sub(gain, 2) == "0%"
		sum.value.Text = none and "—" or gain
		sum.value.TextColor3 = none and rgb(128, 116, 128) or sum.color
		sum.name.TextColor3 = none and rgb(150, 138, 146) or C.Text
		if total.Branch == shownBranch and not none then
			table.insert(words, total.Name .. " " .. gain)
		end
	end
	strip.Text = #words > 0 and table.concat(words, "  •  ") or "Sem bônus de " .. PassiveTree.Branches[shownBranch].Name .. " ainda"
	resetButton.BackgroundColor3 = PassiveTree.Spent(data) > 0 and C.Red or C.Disabled
	vipButton.Visible = not vip
	vipButton.BackgroundColor3 = VipData.GamePassId ~= 0 and C.Ember or C.Disabled
	showDetails()
end

---------------------------------------------------------------- open and close
local moving, openedAt, body, hidden

local function animate(dt)
	local now = os.clock()
	if Kit.Trading then
		close()
		return
	end
	local here = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if here and openedAt and (here.Position - openedAt).Magnitude > 70 then -- a portal took him away
		close()
		return
	end
	core.rays.Rotation = now * 4 % 360
	core.fire.Rotation = now * 26 % 360
	local beat = math.sin(now * 3.4)
	core.halo.ImageTransparency = 0.35 + beat * 0.08
	for _, view in pairs(nodes) do
		if view.open then
			view.ring.Rotation = now * 60 % 360
			local size = 1.5 + beat * 0.07
			view.ring.Size = scaled(size, size)
			view.halo.ImageTransparency = 0.42 - beat * 0.2
		end
		if view.burst.Visible then
			view.burst.Rotation = now * 14 % 360
		end
	end
	for index, node in ipairs(PassiveTree.Nodes) do
		local link = links[node.Id]
		if link.on then
			local t = (now * 0.5 + index * 0.37) % 1
			local way = link.to - link.from
			local bow = math.sin(t * math.pi) * Art.Bow * 56 * (link.flipped and -1 or 1)
			local side = v2(way.Y, -way.X).Unit * bow
			local at, size = link.from + way * t + side, 8 + 18 * math.sin(t * math.pi)
			link.spark.Position, link.spark.Size = px(at.X, at.Y), px(size, size)
		end
	end
	local left = tree.CanvasPosition
	more.Visible = mode == "tall" and left.Y > 14 or mode == "side" and field.Size.X.Offset - area.X - left.X > 14
	if more.Visible then
		local push = math.abs(math.sin(now * 3)) * 8
		more.Rotation = mode == "tall" and 0 or 90
		more.Position = mode == "tall" and px(area.X / 2 + 62, tree.Position.Y.Offset + 24 - push) or px(area.X - 22 + push, tree.Position.Y.Offset + area.Y / 2 + 48)
	end
	for _, star in ipairs(stars) do
		local size = star.size * (1 + 0.45 * math.sin(now * 1.7 + star.phase))
		star.image.Size = px(size, size)
	end
end

-- The list of players and the chat would lie on top of the window.
local function hideRoblox(hide)
	if hide then
		hidden = {}
		for _, kind in ipairs({ Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Chat }) do
			local ok, shown = pcall(function()
				return StarterGui:GetCoreGuiEnabled(kind)
			end)
			if ok and shown then
				table.insert(hidden, kind)
				StarterGui:SetCoreGuiEnabled(kind, false)
			end
		end
	else
		for _, kind in ipairs(hidden or {}) do
			StarterGui:SetCoreGuiEnabled(kind, true)
		end
		hidden = nil
	end
	ProximityPromptService.Enabled = not hide
	-- the answers of the server come out over the title, not over the tree
	local toasts = playerGui:FindFirstChild("VaultRaidersToasts")
	if toasts then
		toasts.IgnoreGuiInset = hide
	end
end

function close()
	if not isOpen then
		return
	end
	isOpen = false
	moving:Disconnect()
	if body then
		body:Disconnect()
	end
	moving, body, openedAt = nil, nil, nil
	back.Enabled, gui.Enabled, confirm.frame.Visible = false, false, false
	hideRoblox(false)
	Kit.Busy = false
end

local function open()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if isOpen or Kit.Busy or Kit.Trading or not data or not data.Class or humanoid and humanoid.Health <= 0 then
		return
	end
	Kit.ClosePanel()
	Kit.Busy, isOpen = true, true
	hideRoblox(true)
	if not root then
		build()
		-- a branch to spend on, or the one with most points
		local best = -1
		for _, id in ipairs(PassiveTree.Order) do
			local spent = PassiveTree.Spent(data, id)
			if spent > best then
				best, shownBranch, selected = spent, id, id .. "Root"
			end
		end
	end
	back.Enabled, gui.Enabled = true, true
	arrange()
	refresh()
	follow()
	local here = character and character:FindFirstChild("HumanoidRootPart")
	openedAt = here and here.Position
	body = humanoid and humanoid.Died:Connect(close)
	moving = RunService.RenderStepped:Connect(animate)
	local fit = rootScale.Scale
	rootScale.Scale = fit * 0.94
	tween(rootScale, 0.25, { Scale = fit }, BACK)
end

gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	if isOpen then
		arrange()
		follow()
	end
end)
player.CharacterRemoving:Connect(function()
	close()
end)
hudButton.Activated:Connect(open)
UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.K and not processed then
		if isOpen then
			close()
		else
			open()
		end
	end
end)

---------------------------------------------------------------- news from the server
local function apply(newData)
	data = newData
	refresh(isOpen)
end
Remotes.Get("UpdateInventory").OnClientEvent:Connect(apply)

local function readVip()
	vip = player:GetAttribute("Vip") == true
	if data then
		refresh(isOpen)
	end
end
player:GetAttributeChangedSignal("Vip"):Connect(readVip)
readVip()

while not data do
	local ok, result = pcall(function()
		return Remotes.Get("GetPlayerData"):InvokeServer()
	end)
	if data then
		break -- an UpdateInventory arrived while we waited
	elseif ok and result then
		apply(result)
	else
		task.wait(1)
	end
end

-- painted in the quiet after joining, so that the first look finds everything ready
task.wait(6)
Art.warm()
