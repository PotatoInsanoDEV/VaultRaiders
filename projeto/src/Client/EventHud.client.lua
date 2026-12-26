-- The events (Shared/LootData) on the screen: the banner when one starts, a chip with the
-- countdown, the panel with the weapons and chances of every boss, and the card "NOVA ARMA"
-- of who finds one. The light in the world is EventWorld's.
-- Other scripts open the panel with the player attribute "ShowLoot" = "Event", "Vault" or
-- "Catacombs"; beside a portal the chip opens it on that dungeon.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = require(Modules:WaitForChild("Remotes"))
local DungeonData = require(Modules:WaitForChild("DungeonData"))
local ItemData = require(Modules:WaitForChild("ItemData"))
local LootData = require(Modules:WaitForChild("LootData"))
local PassiveTree = require(Modules:WaitForChild("PassiveTree"))
local WeaponSkills = require(Modules:WaitForChild("WeaponSkills"))
local Client = script.Parent
local Kit = require(Client:WaitForChild("HudKit"))
local EventArt = require(Client:WaitForChild("EventArt"))
local HeroArt = require(Client:WaitForChild("HeroArt"))
local Showcase = require(Client:WaitForChild("Showcase"))
local SkillCard = require(Client:WaitForChild("SkillCard"))

local C = Kit.Colors
local make, label, tween = Kit.make, Kit.label, Kit.tween
local v2, px = Vector2.new, UDim2.fromOffset
local WHITE = Color3.new(1, 1, 1)
local LEFT, BACK = Enum.TextXAlignment.Left, Enum.EasingStyle.Back
local MIDDLE = v2(0.5, 0.5)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local touch = UserInputService.TouchEnabled
local data -- latest player data

local function newGui(name, order)
	return make("ScreenGui", playerGui, { Name = name, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = order })
end

local function serverNow()
	return workspace:GetServerTimeNow()
end

-- 312 -> "5:12"
local function clock(seconds)
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function running()
	return LootData.Events[workspace:GetAttribute("EventId")]
end

-- seconds until the event `id` starts, or nil while nobody knows
local function startsIn(id)
	local nextId, at = workspace:GetAttribute("EventNextId"), workspace:GetAttribute("EventNext")
	if not nextId or not at then
		return nil
	end
	local order = LootData.EventOrder
	local steps = (table.find(order, id) - table.find(order, nextId)) % #order
	return at + steps * LootData.EventEvery - serverNow()
end

---------------------------------------------------------------- the chip
local hud = newGui("EventHud", 4)
hud.Enabled = false -- until he has a class
local chip = make("TextButton", hud, { Name = "Chip", AnchorPoint = v2(1, 0), Size = px(158, 38), BackgroundColor3 = C.Night, AutoButtonColor = false, Text = "" })
Kit.corner(chip, 6)
local chipScale = make("UIScale", chip)
Kit.skin(chip, "brush", 7, false, 0.5)
local chipRays = Kit.picture(chip, "burst", { AnchorPoint = MIDDLE, Position = px(18, 19), Size = px(62, 56), ZIndex = 1, Visible = false })
local chipIcon = make("Frame", chip, { AnchorPoint = MIDDLE, Position = px(18, 19), Size = px(42, 42), BackgroundTransparency = 1, ZIndex = 2 })
local emblems = {}
for _, id in ipairs(LootData.EventOrder) do
	emblems[id] = Kit.picture(chipIcon, EventArt.emblem(id), { Visible = false })
end
local chipName = label(chip, { Position = px(43, 2), Size = px(112, 14), TextSize = 11, TextXAlignment = LEFT, TextWrapped = false, ZIndex = 2, Text = "" })
local chipTime = label(chip, { Display = true, Position = px(43, 14), Size = px(112, 24), TextSize = 22, TextXAlignment = LEFT, TextWrapped = false, ZIndex = 2, Text = "" })

local function placeChip()
	local screen = hud.AbsoluteSize
	if screen.X < 1 then
		return
	end
	-- under the button of the passives, by the same numbers (Passives.client)
	local layout = math.clamp(math.min(screen.X / 960, screen.Y / 540), 0.7, 1.15)
	local size = touch and 1 or math.clamp(layout, 0.9, 1.1)
	if screen.Y > screen.X then
		chip.Position = UDim2.new(1, -10, 0, 62)
		size = math.min(size, (screen.X - 14 - 318 * layout) / 158)
		size = math.max(size, 0.8)
	else
		chip.Position = UDim2.new(1, -22 - 196 * layout, 0, 12 + 50 * size)
	end
	chipScale.Scale = size
end
hud:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeChip)
placeChip()

---------------------------------------------------------------- what is shown of a weapon
local function nameOf(id)
	return ItemData.NameFor(id, data and data.Class)
end
local function tintOf(id)
	return ItemData.Rarity[ItemData.Weapons[id].Rarity].Color
end

-- The table of a source as it is for this player now, and whether the event was won before.
local function oddsOf(source)
	local event = running()
	local again = event ~= nil and event.Id == source and not LootData.IsFirst(data and data.EventBonusAt, serverNow())
	local stats = PassiveTree.Stats(data, player:GetAttribute("Vip") == true)
	return LootData.Odds(source, stats, again), again, stats
end

---------------------------------------------------------------- the panel
local TABS = {
	{ id = "Event", name = "EVENTOS", color = C.Red, sources = LootData.EventOrder },
	{ id = "Vault", name = "COFRE", color = Color3.fromRGB(24, 150, 170), sources = LootData.Dungeons.Vault },
	{ id = "Catacombs", name = "CATACUMBAS", color = Color3.fromRGB(128, 78, 224), sources = LootData.Dungeons.Catacombs },
}
local panelGui = newGui("EventLoot", 7)
panelGui.Enabled = false
local panel -- everything of it, built at the first opening
local isOpen, shownTab, shownSource, openedAt, ticking, dying = false, TABS[1], "Blood", nil, nil, nil
local cells = {} -- [weapon id]
local shownClass
local CELL = v2(146, 182)
local PAD = 24 -- free of the burning rim, on every side

local function close()
	if not isOpen then
		return
	end
	isOpen = false
	ticking:Disconnect()
	if dying then
		dying:Disconnect()
	end
	ticking, dying = nil, nil
	panelGui.Enabled = false
	Kit.Busy = false
end

local function newCell(id)
	local item, color = ItemData.Weapons[id], tintOf(id)
	local cell = { id = id }
	local button = make("TextButton", panel.grid, { Name = id, Size = px(CELL.X, CELL.Y), BackgroundColor3 = color:Lerp(C.Night, 0.76), AutoButtonColor = false, Text = "", Visible = false })
	Kit.corner(button, 8)
	Kit.stroke(button, color:Lerp(C.Night, 0.25), 2)
	Kit.gradient(button, WHITE, Color3.fromRGB(120, 104, 122))
	cell.button = button
	Kit.picture(button, "burst", { AnchorPoint = MIDDLE, Position = px(CELL.X / 2, 54), Size = px(140, 116), ImageColor3 = color:Lerp(C.Night, 0.45) })
	cell.view = make("Frame", button, { Position = px(5, 4), Size = px(CELL.X - 10, 102), BackgroundTransparency = 1, ZIndex = 2 })
	cell.name = label(button, { Position = px(6, 104), Size = px(CELL.X - 12, 32), TextSize = 13, ZIndex = 3, Text = "" })
	label(button, { Position = px(6, 135), Size = px(CELL.X - 12, 14), TextSize = 11, TextColor3 = color:Lerp(WHITE, 0.3), ZIndex = 3, Text = SkillCard.rarityName(item.Rarity) })
	cell.chance = label(button, { Display = true, Position = px(6, 149), Size = px(CELL.X - 12, 30), TextSize = 27, TextWrapped = false, ZIndex = 3, Text = "" })
	cell.owned = Kit.frame(button, { Position = px(5, 5), Size = px(66, 18), BackgroundColor3 = C.Green, ZIndex = 4 }, 5)
	label(cell.owned, { Size = UDim2.fromScale(1, 1), TextSize = 11, ZIndex = 4, Text = "VOCÊ TEM" })
	button.Activated:Connect(function()
		if isOpen and data and not Showcase.isOpen() then
			Showcase.open({ class = data.Class, weapon = id, skill = id, chapter = "weapon" })
		end
	end)
	cells[id] = cell
	return cell
end

local function build()
	panel = {}
	local shade = make("TextButton", panelGui, { Size = UDim2.new(1, 0, 1, 120), Position = px(0, -80), BackgroundColor3 = C.Inset, BackgroundTransparency = 0.45, AutoButtonColor = false, Text = "" })
	shade.Activated:Connect(close)
	local root = make("TextButton", panelGui, { Name = "Root", AnchorPoint = MIDDLE, Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = C.Panel, AutoButtonColor = false, Text = "" })
	Kit.corner(root, 10)
	Kit.skin(root, "panel", 14)
	panel.root, panel.scale = root, make("UIScale", root)

	panel.title = label(root, { Display = true, TextSize = 32, TextXAlignment = LEFT, TextWrapped = false, Text = "ARMAS DOS CHEFES" })
	panel.tabs = {}
	for _, tab in ipairs(TABS) do
		local button, text = Kit.button(root, { Size = px(120, 38), Text = tab.name, TextSize = 20, BackgroundColor3 = tab.color }, function()
			panel.choose(tab.id)
		end)
		button.Name = "Tab" .. tab.id
		panel.tabs[tab.id] = { button = button, text = text, color = tab.color }
	end
	panel.close = Kit.button(root, { Size = px(42, 38), Text = "X", TextSize = 24, BackgroundColor3 = C.Red }, close)

	-- what is chosen
	local info = Kit.frame(root, { BackgroundColor3 = C.Inset, ClipsDescendants = true }, 8)
	panel.info = info
	panel.sky = make("Frame", info, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE })
	Kit.corner(panel.sky, 8)
	panel.paint = Kit.gradient(panel.sky, C.Card, C.Inset)
	panel.rays = Kit.picture(info, "rays", { AnchorPoint = MIDDLE, ImageTransparency = 0.72 })
	panel.emblem = make("Frame", info, { AnchorPoint = MIDDLE, BackgroundTransparency = 1, ZIndex = 2 })
	panel.emblems = {}
	for _, id in ipairs({ "Blood", "Gold", "Astral", "Vault", "Catacombs" }) do
		panel.emblems[id] = Kit.picture(panel.emblem, EventArt.emblem(id), { Visible = false, ZIndex = 2 })
	end
	panel.name = label(info, { Display = true, TextSize = 28, ZIndex = 3, Text = "" })
	panel.boss = label(info, { TextSize = 14, TextColor3 = C.Gold, ZIndex = 3, Text = "" })
	panel.rule = label(info, { TextSize = 14, ZIndex = 3, Text = "" })
	panel.time = label(info, { Display = true, TextSize = 24, TextWrapped = false, ZIndex = 3, Text = "" })
	panel.pity = make("Frame", info, { BackgroundTransparency = 1, ZIndex = 3 })
	panel.pityText = label(panel.pity, { Size = UDim2.new(1, 0, 0, 30), TextSize = 12, ZIndex = 3, Text = "" })
	local _, fill = Kit.bar(panel.pity, { Position = px(0, 32), Size = UDim2.new(1, 0, 0, 12), ZIndex = 3 }, C.Gold)
	panel.pityFill = fill

	-- where from, and what falls there
	panel.chips = {}
	for _, tab in ipairs(TABS) do
		for _, source in ipairs(tab.sources) do
			local key = tab.id .. source
			local button, text = Kit.button(root, { Size = px(100, 32), Text = Kit.upper(LootData.Sources[source].Short), TextSize = 16, BackgroundColor3 = tab.color }, function()
				panel.choose(tab.id, source)
			end)
			button.Name = "Source" .. key
			panel.chips[key] = { button = button, text = text }
		end
	end
	panel.grid = make("ScrollingFrame", root, { Name = "Grid", BackgroundTransparency = 1, ScrollBarThickness = 5, ScrollBarImageColor3 = C.Gold, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = px(0, 0) })
	panel.note = label(root, { TextSize = 13, TextColor3 = C.Muted, Text = "" })
end

local function arrange()
	local screen = panelGui.AbsoluteSize
	if screen.X < 1 or not panel then
		return
	end
	local tall = screen.Y > screen.X
	local fit = tall and math.clamp(math.min(screen.X / 390, screen.Y / 740), 0.8, 1.7) or math.clamp(math.min(screen.X / 980, screen.Y / 600), 0.84, 1.5)
	local wide = math.min(screen.X / fit - 26, tall and 440 or 950)
	local high = math.min(screen.Y / fit - 24, tall and 800 or 556)
	panel.scale.Scale = fit
	panel.fit = fit
	panel.root.Size = px(wide, high)

	-- tabs beside the title, or below it
	local tabsX, tabsY, tabWide = PAD, 62, (wide - PAD * 2 - 12) / 3
	if not tall then
		tabsX, tabsY, tabWide = PAD + 266, 18, math.min(170, (wide - PAD * 2 - 266 - 56 - 12) / 3)
	end
	panel.title.Position, panel.title.Size = px(PAD + 6, 18), px(260, 38)
	for i, tab in ipairs(TABS) do
		panel.tabs[tab.id].button.Position = px(tabsX + (i - 1) * (tabWide + 6), tabsY)
		panel.tabs[tab.id].button.Size = px(tabWide, 38)
		panel.tabs[tab.id].text.TextSize = tall and 17 or 20
	end
	panel.close.Position = px(wide - PAD - 44, 18)

	local info, gridX, gridY = panel.info, PAD, 0
	if tall then
		info.Position, info.Size = px(PAD, 108), px(wide - PAD * 2, 170)
		panel.emblem.Position, panel.emblem.Size = px(58, 56), px(92, 92)
		panel.rays.Position, panel.rays.Size = px(58, 56), px(230, 230)
		local x, w = 112, wide - PAD * 2 - 112 - 8
		panel.name.Position, panel.name.Size, panel.name.TextXAlignment = px(x, 6), px(w, 30), LEFT
		panel.boss.Position, panel.boss.Size, panel.boss.TextXAlignment = px(x, 36), px(w, 18), LEFT
		panel.rule.Position, panel.rule.Size, panel.rule.TextXAlignment = px(x, 54), px(w, 34), LEFT
		panel.time.Position, panel.time.Size, panel.time.TextXAlignment = px(x, 90), px(w, 26), LEFT
		panel.pity.Position, panel.pity.Size = px(14, 118), UDim2.new(1, -28, 0, 46)
		gridY = 286
	else
		local column, body = 250, high - 66 - PAD
		info.Position, info.Size = px(PAD, 66), px(column, body)
		-- a phone has no height: the emblem shrinks
		local big = math.clamp(body - 236, 74, 150)
		panel.emblem.Position, panel.emblem.Size = px(column / 2, big / 2 + 6), px(big, big)
		panel.rays.Position, panel.rays.Size = px(column / 2, big / 2 + 6), px(330, 330)
		local y = big + 10
		for _, line in ipairs({ { panel.name, 32 }, { panel.boss, 18 }, { panel.rule, 38 }, { panel.time, 30 } }) do
			line[1].Position, line[1].Size, line[1].TextXAlignment = px(8, y), px(column - 16, line[2]), Enum.TextXAlignment.Center
			y += line[2] + 3
		end
		panel.pity.Position, panel.pity.Size = px(14, body - 54), px(column - 28, 46)
		gridX, gridY = PAD + column + 14, 66
	end

	local room = wide - gridX - PAD
	local shown = #shownTab.sources
	local chipWide = math.min(170, (room - (shown - 1) * 5) / shown)
	for i, source in ipairs(shownTab.sources) do
		local entry = panel.chips[shownTab.id .. source]
		entry.button.Position, entry.button.Size = px(gridX + (i - 1) * (chipWide + 5), gridY), px(chipWide, 32)
		entry.text.TextSize = chipWide < 78 and 11 or chipWide < 110 and 14 or 17
	end
	local noteHigh = 32
	panel.grid.Position, panel.grid.Size = px(gridX, gridY + 40), px(room, high - gridY - 40 - noteHigh - PAD - 4)
	panel.note.Position, panel.note.Size = px(gridX, high - noteHigh - PAD + 4), px(room, noteHigh)

	-- as many cells as fit side by side, stretched over the whole width
	local columns = math.max(2, math.floor((room - 8 + 8) / (CELL.X + 8)))
	local cellWide = math.min(CELL.X, (room - 10 - (columns - 1) * 8) / columns)
	local left = (room - 8 - columns * cellWide - (columns - 1) * 8) / 2
	local odds = oddsOf(shownSource)
	for i, entry in ipairs(odds) do
		local cell = cells[entry.Id]
		if cell then
			local column, row = (i - 1) % columns, (i - 1) // columns
			local size = cellWide / CELL.X
			cell.button.Position = px(left + column * (cellWide + 8), 3 + row * (CELL.Y + 8))
			cell.button.Size = px(cellWide, CELL.Y)
			cell.view.Size = px(cellWide - 10, 102)
			cell.view.Position = px(5, 4)
			for _, text in ipairs(cell.button:GetChildren()) do
				if text:IsA("TextLabel") then
					text.Size = px(cellWide - 12, text.Size.Y.Offset)
				elseif text:IsA("ImageLabel") then
					text.Position, text.Size = px(cellWide / 2, 54), px(140 * size, 116)
				end
			end
		end
	end
	panel.grid.CanvasSize = px(0, math.ceil(#odds / columns) * (CELL.Y + 8) + 2)
end

local function showTime()
	local event = LootData.Events[shownSource]
	local now = running()
	if not event then
		-- the dungeons: the event takes the place of their bosses
		panel.time.Text = now and LootData.Sources[shownSource].Boss and "AGORA: " .. Kit.upper(now.Name) or ""
		panel.time.TextColor3 = now and now.Light or C.Text
		return
	end
	if now == event then
		panel.time.Text = "ACABA EM " .. clock((workspace:GetAttribute("EventEnds") or 0) - serverNow())
		panel.time.TextColor3 = C.Green
	else
		local left = startsIn(event.Id)
		panel.time.Text = left and "COMEÇA EM " .. clock(left) or ""
		panel.time.TextColor3 = event.Light
	end
end

local function refresh()
	if not isOpen or not data then
		return
	end
	if shownClass ~= data.Class then -- another class holds other weapons
		shownClass = data.Class
		for _, cell in pairs(cells) do
			cell.button:Destroy()
		end
		table.clear(cells)
	end
	for _, tab in ipairs(TABS) do
		local here = tab == shownTab
		local entry = panel.tabs[tab.id]
		entry.button.BackgroundColor3 = here and entry.color or C.Disabled:Lerp(C.Night, 0.45)
		entry.text.TextTransparency = here and 0 or 0.2
		for _, source in ipairs(tab.sources) do
			local piece = panel.chips[tab.id .. source]
			local event = LootData.Events[source]
			piece.button.Visible = here
			piece.button.BackgroundColor3 = source == shownSource and (event and event.Color:Lerp(C.Night, 0.15) or tab.color) or C.Disabled:Lerp(C.Night, 0.45)
		end
	end

	local source, event = LootData.Sources[shownSource], LootData.Events[shownSource]
	local art = event and event.Id or shownTab.id
	for id, image in pairs(panel.emblems) do
		image.Visible = id == art
	end
	local top = event and event.Color or shownTab.color
	panel.paint.Color = ColorSequence.new(top:Lerp(C.Night, 0.35), (event and event.Deep or shownTab.color:Lerp(C.Night, 0.7)):Lerp(C.Inset, 0.45))
	panel.rays.ImageColor3 = event and event.Light or top:Lerp(WHITE, 0.5)
	panel.name.Text = event and Kit.upper(event.Name) or source.Boss and Kit.upper(shownTab.name) or "MONSTROS"
	panel.boss.Text = event and "Chefe: " .. event.Boss or source.Name
	panel.rule.Text = event and event.Rule or source.Wave and "Quanto mais longe a onda, melhores as armas" or source.Boss and "Guarda a última sala das Catacumbas" or "Caem raramente de qualquer inimigo"
	showTime()

	local odds, again, stats = oddsOf(shownSource)
	local missing = false
	for _, cell in pairs(cells) do
		cell.button.Visible = false
	end
	for i, entry in ipairs(odds) do
		local cell = cells[entry.Id]
		if not cell then
			cell = newCell(entry.Id)
			HeroArt.weapon(cell.view, data.Class, entry.Id, 24)
		end
		local owned = data.OwnedWeapons[entry.Id] == true
		missing = missing or not owned
		cell.button.Visible, cell.button.LayoutOrder = true, i
		cell.name.Text = nameOf(entry.Id)
		cell.chance.Text = LootData.Percent(entry.Chance)
		cell.owned.Visible = owned
	end

	-- the certain weapon, for bosses that still have something new
	panel.pity.Visible = source.Boss == true and missing
	local without = type(data.LootPity) == "number" and data.LootPity or 0
	local left = math.max(1, LootData.Pity + 1 - without)
	panel.pityText.Text = left == 1 and "O próximo chefe deixa uma arma nova, com certeza!" or "Arma nova garantida em até " .. left .. " vitórias contra chefes"
	panel.pityFill.Size = UDim2.fromScale(math.clamp(without / LootData.Pity, 0.03, 1), 1)

	local words = {}
	if again then
		table.insert(words, "Você já venceu neste evento: as chances cheias voltam no próximo.")
	elseif event then
		table.insert(words, "Chances da sua primeira vitória em cada evento.")
	else
		table.insert(words, source.Boss and "Chance por vitória contra os chefes da onda." or "Chance por inimigo derrotado.")
	end
	if shownTab.id == "Catacombs" and source.Boss then
		words[1] = "Chance por vitória contra o chefe."
	end
	if stats.DropLuck > 1 then
		table.insert(words, "Sua sorte de +" .. math.floor((stats.DropLuck - 1) * 100 + 0.5) .. "% já está na conta.")
	end
	table.insert(words, "Repetida vira materiais.")
	panel.note.Text = table.concat(words, " ")
	arrange()
end

local function open(tabId, source)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if isOpen or Kit.Busy or Kit.Trading or not data or not data.Class or humanoid and humanoid.Health <= 0 then
		return
	end
	Kit.ClosePanel()
	Kit.Busy, isOpen = true, true
	if not panel then
		build()
		function panel.choose(id, wanted)
			for _, tab in ipairs(TABS) do
				if tab.id == id then
					shownTab = tab
				end
			end
			local event = running()
			shownSource = wanted or id == "Event" and (event and event.Id or workspace:GetAttribute("EventNextId")) or shownTab.sources[1]
			panel.grid.CanvasPosition = Vector2.zero
			refresh()
		end
	end
	panelGui.Enabled = true
	panel.choose(tabId, source)
	local here = character and character:FindFirstChild("HumanoidRootPart")
	openedAt = here and here.Position
	dying = humanoid and humanoid.Died:Connect(close)
	local spoken, wasRunning = 0, running()
	ticking = RunService.RenderStepped:Connect(function()
		here = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if Kit.Trading or here and openedAt and (here.Position - openedAt).Magnitude > 70 then
			close() -- a trade or a portal took him away
			return
		end
		panel.rays.Rotation = os.clock() * 6 % 360
		if os.clock() - spoken > 0.25 then
			spoken = os.clock()
			if running() ~= wasRunning then
				wasRunning = running()
				refresh()
			end
			showTime()
		end
	end)
	panel.scale.Scale = panel.fit * 0.92
	tween(panel.scale, 0.22, { Scale = panel.fit }, BACK)
end
panelGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	if isOpen then
		arrange()
	end
end)
player.CharacterRemoving:Connect(close)

-- the dungeon of the portal he stands at
local portal
ProximityPromptService.PromptShown:Connect(function(prompt)
	if prompt.Name == "PortalPrompt" then
		for _, dungeon in ipairs(DungeonData) do
			if dungeon.Name == prompt.ObjectText then
				portal = { prompt = prompt, id = dungeon.Id }
			end
		end
	end
end)
ProximityPromptService.PromptHidden:Connect(function(prompt)
	if portal and portal.prompt == prompt then
		portal = nil
	end
end)
chip.Activated:Connect(function()
	if isOpen then
		close()
	else
		open(portal and portal.id or "Event")
	end
end)
player:GetAttributeChangedSignal("ShowLoot"):Connect(function()
	local wanted = player:GetAttribute("ShowLoot")
	if wanted then
		player:SetAttribute("ShowLoot", nil)
		for _, tab in ipairs(TABS) do
			if tab.id == wanted then
				open(wanted)
			end
		end
	end
end)

---------------------------------------------------------------- the banner
local stage = newGui("EventStage", 6) -- banner and card of the found weapon; catches no touch
local BANNER = v2(560, 168)

-- scale for something `size` big near the top, and the y below the zone banner and the chip
local function topPlace(size)
	local screen = stage.AbsoluteSize
	local layout = math.clamp(math.min(screen.X / 960, screen.Y / 540), 0.7, 1.15)
	local tall = screen.Y > screen.X
	local y = tall and 12 + (112 + 74) * layout or math.max(6 + 68 * layout, 14 + 88 * (touch and 1 or math.clamp(layout, 0.9, 1.1)))
	local most = tall and 1.3 or math.max(0.5, (screen.Y * 0.66 - y) / size.Y)
	return math.min((screen.X - 12) / size.X, layout * 1.06, most), y
end

local function fadeAll(root, time)
	for _, object in ipairs(root:GetDescendants()) do
		if object:IsA("ImageLabel") then
			tween(object, time, { ImageTransparency = 1 })
		elseif object:IsA("TextLabel") then
			tween(object, time, { TextTransparency = 1 })
		elseif object:IsA("UIStroke") then
			tween(object, time, { Transparency = 1 })
		elseif object:IsA("ViewportFrame") then
			tween(object, time, { ImageTransparency = 1 })
		elseif object:IsA("Frame") and object.BackgroundTransparency < 1 then
			tween(object, time, { BackgroundTransparency = 1 })
		end
	end
end

local function showBanner(event)
	local size, y = topPlace(BANNER)
	local holder = make("Frame", stage, { Name = "Banner", AnchorPoint = v2(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), Size = px(BANNER.X, BANNER.Y), BackgroundTransparency = 1 })
	make("UIScale", holder, { Scale = size })
	-- two cuts of light cross the screen, the sky tears open between them
	for i, cut in ipairs({ { event.Light, 10, -1, 40 }, { event.Color, 24, 1, 122 } }) do
		local line = make("Frame", holder, { AnchorPoint = MIDDLE, Position = px(BANNER.X / 2 + cut[3] * 900, cut[4]), Size = px(1100, cut[2]), BackgroundColor3 = cut[1], ZIndex = 5 })
		make("UIGradient", line, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) })
		tween(line, 0.16 + i * 0.05, { Position = px(BANNER.X / 2, cut[4]) }, Enum.EasingStyle.Quart)
		task.delay(0.22, function()
			tween(line, 0.3, { Position = px(BANNER.X / 2 - cut[3] * 700, cut[4]), Size = px(1100, 0) })
		end)
		task.delay(0.6, function()
			line:Destroy()
		end)
	end
	local body = make("Frame", holder, { AnchorPoint = MIDDLE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local open_ = make("UIScale", body, { Scale = 0.3 })
	EventArt.sky(body, event.Id, { ZIndex = 1 })
	local rays = Kit.picture(body, "burst", { AnchorPoint = MIDDLE, Position = px(96, 82), Size = px(200, 176), ImageColor3 = event.Deep, ImageTransparency = 0.25, ZIndex = 2 })
	local emblem = Kit.picture(body, EventArt.emblem(event.Id), { AnchorPoint = MIDDLE, Position = px(96, 82), Size = px(210, 210), ZIndex = 3 })
	tween(emblem, 0.35, { Size = px(146, 146) }, BACK)
	local text = make("Frame", body, { Position = px(230, 0), Size = px(296, BANNER.Y), BackgroundTransparency = 1, ZIndex = 4 })
	label(text, { Position = px(0, 26), Size = px(290, 16), TextSize = 13, TextColor3 = event.Light, TextXAlignment = LEFT, ZIndex = 4, Text = "EVENTO COMEÇOU" })
	local name = label(text, { Display = true, Position = px(0, 40), Size = px(290, 48), TextSize = 50, TextXAlignment = LEFT, TextWrapped = false, ZIndex = 4, Text = Kit.upper(event.Name) })
	name:FindFirstChildOfClass("UIStroke").Thickness = 3
	Kit.gradient(name, WHITE, event.Light)
	label(text, { Position = px(0, 89), Size = px(290, 18), TextSize = 15, TextXAlignment = LEFT, TextWrapped = false, ZIndex = 4, Text = "Todo chefe vira " .. event.Boss })
	label(text, { Position = px(0, 108), Size = px(262, 34), TextSize = 13, TextColor3 = C.Muted, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 4, Text = event.Rule })
	tween(text, 0.4, { Position = px(196, 0) }, Enum.EasingStyle.Quart)
	tween(open_, 0.28, { Scale = 1 }, BACK)
	tween(rays, 5, { Rotation = 40 }, Enum.EasingStyle.Linear)
	task.wait(4.6)
	tween(open_, 0.35, { Scale = 1.08 })
	fadeAll(holder, 0.35)
	task.wait(0.4)
	holder:Destroy()
end

---------------------------------------------------------------- the card of a found weapon
local CARD = v2(500, 214)
local STATUS = {
	equipped = { "EQUIPADA", C.Green },
	kept = { "GUARDADA: a sua, já melhorada, bate mais forte", C.Gold },
	level = { "PRECISA DO NÍVEL %d", C.Red },
}

local function showDrop(id, status)
	local item, color = ItemData.Weapons[id], tintOf(id)
	local light = color:Lerp(WHITE, 0.45)
	local size, y = topPlace(CARD)
	local holder = make("Frame", stage, { Name = "Drop", AnchorPoint = v2(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), Size = px(CARD.X, CARD.Y), BackgroundTransparency = 1 })
	make("UIScale", holder, { Scale = size })
	local body = make("Frame", holder, { AnchorPoint = MIDDLE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local pop = make("UIScale", body, { Scale = 0.4 })
	local rays = Kit.picture(body, "rays", { AnchorPoint = MIDDLE, Position = px(112, 104), Size = px(380, 380), ImageColor3 = color, ImageTransparency = 0.45, ZIndex = 0 })
	local plate = Kit.frame(body, { Position = px(0, 26), Size = px(CARD.X, 164), BackgroundColor3 = C.Night, ZIndex = 1 }, 8)
	Kit.skin(plate, "plaque", 12).ImageColor3 = light
	Kit.picture(body, "burst", { AnchorPoint = MIDDLE, Position = px(112, 106), Size = px(228, 204), ImageColor3 = color, ZIndex = 2 })
	Kit.picture(body, "burst", { AnchorPoint = MIDDLE, Position = px(112, 106), Size = px(176, 158), ImageColor3 = color:Lerp(C.Night, 0.7), Rotation = 24, ZIndex = 2 })
	local view = make("Frame", body, { AnchorPoint = MIDDLE, Position = px(112, 104), Size = px(196, 204), BackgroundTransparency = 1, ZIndex = 3 })
	HeroArt.turn(nil, HeroArt.weapon(view, data.Class, id, 22))

	local right = make("Frame", body, { Position = px(260, 0), Size = px(272, CARD.Y), BackgroundTransparency = 1, ZIndex = 4 })
	local head = label(right, { Display = true, Position = px(-6, 8), Size = px(272, 38), TextSize = 38, TextXAlignment = LEFT, TextWrapped = false, ZIndex = 5, Text = "NOVA ARMA" })
	head:FindFirstChildOfClass("UIStroke").Thickness = 3
	Kit.gradient(head, WHITE, color:Lerp(WHITE, 0.15))
	label(right, { Display = true, Position = px(0, 46), Size = px(262, 28), TextSize = 25, TextXAlignment = LEFT, TextWrapped = false, TextColor3 = light, ZIndex = 4, Text = nameOf(id) })
	local note = STATUS[status] or STATUS.kept
	label(right, { Position = px(0, 73), Size = px(262, 16), TextSize = 12, TextXAlignment = LEFT, TextWrapped = false, ZIndex = 4, Text = SkillCard.rarityName(item.Rarity) .. "  •  Dano " .. item.BaseDamage })
	for i, second in ipairs({ false, true }) do
		local skill = WeaponSkills.On(data, id, second)
		if skill then
			local top = 92 + (i - 1) * 34
			SkillCard.icon(right, skill, { Position = px(0, top), Size = px(32, 32), ZIndex = 4 })
			label(right, { Display = true, Position = px(39, top + 4), Size = px(222, 24), TextSize = 19, TextXAlignment = LEFT, TextWrapped = false, TextColor3 = SkillCard.color(skill):Lerp(WHITE, 0.35), ZIndex = 4, Text = skill.Name })
		end
	end
	label(right, { Position = px(0, 164), Size = px(262, 18), TextSize = 12, TextXAlignment = LEFT, TextWrapped = false, TextColor3 = note[2]:Lerp(WHITE, 0.25), ZIndex = 4, Text = string.format(note[1], item.LevelReq) })

	local flash = make("Frame", body, { AnchorPoint = MIDDLE, Position = px(CARD.X / 2, 106), Size = px(CARD.X, 6), BackgroundColor3 = light, ZIndex = 8 })
	tween(flash, 0.35, { Size = px(CARD.X * 1.5, 150), BackgroundTransparency = 1 }, Enum.EasingStyle.Quart)
	tween(right, 0.35, { Position = px(224, 0) }, Enum.EasingStyle.Quart)
	tween(pop, 0.3, { Scale = 1 }, BACK)
	tween(rays, 6, { Rotation = 50 }, Enum.EasingStyle.Linear)
	task.wait(5)
	tween(pop, 0.3, { Scale = 0.86 })
	fadeAll(holder, 0.3)
	task.wait(0.35)
	holder:Destroy()
end

-- One after the other, and never over a window.
local queue, playing = {}, false
local function play(show, ...)
	table.insert(queue, { show, ... })
	if playing then
		return
	end
	playing = true
	task.spawn(function()
		while #queue > 0 do
			while Kit.Busy or Kit.Trading or Kit.Showing or not (data and data.Class) do
				task.wait(0.2)
			end
			local entry = table.remove(queue, 1)
			local ok, problem = pcall(table.unpack(entry))
			if not ok then
				warn("[EventHud] " .. tostring(problem))
			end
		end
		playing = false
	end)
end

Remotes.Get("WeaponDrop").OnClientEvent:Connect(function(finder, id, _, status)
	if finder == player and ItemData.Weapons[id] then
		play(showDrop, id, status)
	end
end)

---------------------------------------------------------------- the clock
local shown -- id on the chip
local function tick_()
	local event = running()
	local nextId = workspace:GetAttribute("EventNextId")
	local look = event or LootData.Events[nextId]
	chip.Visible = look ~= nil
	if not look then
		return
	end
	if shown ~= look.Id then
		shown = look.Id
		for id, image in pairs(emblems) do
			image.Visible = id == shown
		end
	end
	local left = event and (workspace:GetAttribute("EventEnds") or 0) - serverNow() or startsIn(nextId) or 0
	local soon = not event and left <= LootData.EventWarning
	chipRays.Visible = event ~= nil or soon
	chipRays.ImageColor3 = look.Color
	chipName.Text = event and Kit.upper(look.Name) or "PRÓXIMO EVENTO"
	chipName.TextColor3 = event and look.Light or C.Muted
	chipTime.Text = clock(left)
	chipTime.TextColor3 = event and WHITE or soon and look.Light or C.Text
end

local bannered
local function onEvent()
	local event = running()
	tick_()
	if event and bannered ~= workspace:GetAttribute("EventEnds") then
		bannered = workspace:GetAttribute("EventEnds")
		play(function()
			if running() == event then -- still, after the windows were closed
				showBanner(event)
			end
		end)
	end
end
workspace:GetAttributeChangedSignal("EventId"):Connect(onEvent)

local function apply(newData)
	data = newData
	hud.Enabled = data ~= nil and data.Class ~= nil
	refresh()
end
Remotes.Get("UpdateInventory").OnClientEvent:Connect(apply)
player:GetAttributeChangedSignal("Vip"):Connect(refresh)

task.spawn(function()
	while true do
		tick_()
		task.wait(0.25)
	end
end)
RunService.Heartbeat:Connect(function()
	if chipRays.Visible then
		local beat = math.sin(os.clock() * 4)
		chipRays.Rotation = os.clock() * 20 % 360
		chipIcon.Size = px(42 + beat * 2, 42 + beat * 2)
	end
end)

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
onEvent()

-- painted in the quiet after joining, the sky of the next event first
task.wait(9)
for i = 0, #LootData.EventOrder - 1 do
	local from = table.find(LootData.EventOrder, workspace:GetAttribute("EventNextId") or "Blood")
	EventArt.warm(LootData.EventOrder[(from - 1 + i) % #LootData.EventOrder + 1])
	task.wait(3)
end
