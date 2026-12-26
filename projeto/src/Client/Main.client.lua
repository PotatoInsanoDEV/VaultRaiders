-- Status card, messages, class pick, shop, forge, guild panel and attack input.
-- Skills live in SkillBar.client, the zone banner and combo in DungeonHud.client.
-- The left middle of the screen is intentionally empty (prize wheel / gacha UI).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local StarterGui = game:GetService("StarterGui")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = require(Modules:WaitForChild("Remotes"))
local ClassData = require(Modules:WaitForChild("ClassData"))
local ItemData = require(Modules:WaitForChild("ItemData"))
local RecipeData = require(Modules:WaitForChild("RecipeData"))
local WeaponSkills = require(Modules:WaitForChild("WeaponSkills"))
local Kit = require(script.Parent:WaitForChild("HudKit"))
local HeroArt = require(script.Parent:WaitForChild("HeroArt"))
local SkillCard = require(script.Parent:WaitForChild("SkillCard"))
local Showcase = require(script.Parent:WaitForChild("Showcase"))
local ClassSelect = require(script.Parent:WaitForChild("ClassSelect"))
local Palettes = require(script.Parent:WaitForChild("Heroes"):WaitForChild("Palettes"))

local C = Kit.Colors
local make, frame, label, button = Kit.make, Kit.frame, Kit.label, Kit.button
local stroke, tween = Kit.stroke, Kit.tween

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local data
local openPanel -- nil, "Shop", "Forge" or "Guild"
local panelUpdate -- refreshes the open panel in place, so buttons survive data updates
local choosing = false -- true while the class screen is up
local touch = UserInputService.TouchEnabled

local function screenGui(name, displayOrder)
	local gui = make("ScreenGui", nil, {
		Name = name,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = displayOrder,
	})
	gui.Parent = playerGui
	return gui
end
local gui = screenGui("VaultRaidersUI", 5)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false) -- the status card shows it
local toastGui = screenGui("VaultRaidersToasts", 20) -- stays above the class screen

---------------------------------------------------------------- status card
local stats = frame(gui, { Size = UDim2.fromOffset(306, 104), Position = UDim2.fromOffset(14, 10), BackgroundColor3 = C.Night }, 8)
stroke(stats, C.Gold, 3)
Kit.skin(stats, "panel", 9, false, 0.5)
local statsScale = make("UIScale", stats)

-- the hero looks out of a slanted window
local portrait = frame(stats, { Position = UDim2.fromOffset(6, 4), Size = UDim2.fromOffset(90, 90), BackgroundColor3 = C.Card, ClipsDescendants = true }, 0)
local portraitBack = Kit.picture(portrait, "aura", { Size = UDim2.fromScale(1, 1.6), ZIndex = 0 })
local portraitHolder = make("Frame", portrait, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
Kit.picture(portrait, "window", { ZIndex = 2 })
local levelBadge = frame(stats, { Position = UDim2.fromOffset(18, 76), Size = UDim2.fromOffset(62, 26), BackgroundColor3 = C.Gold, ZIndex = 2 }, 4)
Kit.skin(levelBadge, "button", 3, true, 0.5)
local levelText = label(levelBadge, { Display = true, Size = UDim2.fromScale(1, 1), TextSize = 18, Text = "Nv. 1" })

local classLabel = label(stats, {
	Display = true,
	Position = UDim2.fromOffset(104, 8),
	Size = UDim2.new(1, -118, 0, 28),
	TextSize = 27,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "Carregando...",
})

-- the pale "ghost" filling drains slowly behind the real one to show damage taken
local healthBar, healthGhost, healthFill = Kit.bar(stats, { Position = UDim2.fromOffset(100, 38), Size = UDim2.new(1, -112, 0, 28) }, Color3.fromRGB(255, 236, 190), C.Green)
local healthText = label(healthBar, { Display = true, Size = UDim2.fromScale(1, 1), TextSize = 22, ZIndex = 3, Text = "" })

local function currency(x, theme, icon, color)
	local image = Kit.icon(stats, theme, icon, { Position = UDim2.fromOffset(x, 70), Size = UDim2.fromOffset(24, 24) })
	local value = label(stats, {
		Display = true,
		Position = UDim2.fromOffset(x + 29, 70),
		Size = UDim2.fromOffset(70, 24),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 23,
		TextColor3 = color,
		Text = "0",
	})
	return value, image
end
local goldLabel = currency(100, "Hud", "Coin", Color3.fromRGB(255, 218, 120))
local gemLabel, gemIcon = currency(204, "Crystal", "Gem", Color3.fromRGB(160, 232, 255))

local health, maxHealth = 100, 100
local function refreshHealth()
	local ratio = math.clamp(health / math.max(maxHealth, 1), 0, 1)
	tween(healthFill, 0.15, { Size = UDim2.fromScale(ratio, 1) })
	tween(healthGhost, 0.7, { Size = UDim2.fromScale(ratio, 1) })
	healthFill.BackgroundColor3 = ratio > 0.5 and C.Green or ratio > 0.25 and Color3.fromRGB(245, 160, 40) or C.Red
	healthText.Text = string.format("%d / %d", math.ceil(health), math.floor(maxHealth))
end

-- What the player's character is wearing, as in Server/Services/WeaponService
local function wornLook()
	local worn = data.Equipment or {}
	return { Skin = worn.Skin, Weapon = data.OwnedWeapons[worn.WeaponSkin] and worn.WeaponSkin or worn.Weapon or "RustySword" }
end

local portraitKey
local portraitShown, portraitNext -- the old picture stays until the new one is ready
local function refreshPortrait()
	local look = wornLook()
	local key = table.concat({ data.Class, look.Skin or "", look.Weapon }, "/")
	if portraitKey == key then
		return
	end
	portraitKey = key
	if portraitNext then
		portraitNext:Destroy()
	end
	local holder = make("Frame", portraitHolder, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	portraitNext = holder
	HeroArt.portrait(holder, data.Class, true, look.Skin, look.Weapon, function()
		if portraitShown then
			portraitShown:Destroy()
		end
		portraitShown, portraitNext = holder, nil
		local skin = look.Skin and ItemData.Skins[look.Skin]
		portraitBack.ImageColor3 = skin and skin.Primary or Palettes.Class[data.Class].glow
	end)
end

-- 1284950 -> 1,28 mi
local function short(amount)
	if amount < 100000 then
		return tostring(amount)
	elseif amount < 1000000 then
		return math.floor(amount / 1000) .. " mil"
	end
	return (string.gsub(string.format("%.2f mi", math.floor(amount / 10000) / 100), "%.", ","))
end

local function refreshStats()
	if not data then
		return
	end
	local info = data.Class and ClassData[data.Class]
	classLabel.Text = info and Kit.upper(info.DisplayName) or "SEM CLASSE"
	levelText.Text = "Nv. " .. (data.Level or 1)
	if info then
		refreshPortrait()
	end
	goldLabel.Text, gemLabel.Text = short(data.Gold), short(data.Gems or 0)
	local showGems = (data.Gems or 0) > 0
	gemLabel.Visible, gemIcon.Visible = showGems, showGems
end

---------------------------------------------------------------- messages
-- News and loot pile up in small cards at the left edge and only the name of a skill is
-- shouted, at the foot of the screen: the hero in the middle stays in sight. While a
-- window is open its answers come out on top of it.
local function messageArea(width, anchor)
	local area = make("Frame", toastGui, { AnchorPoint = anchor, Size = UDim2.fromOffset(width, 150), BackgroundTransparency = 1 })
	make("UIListLayout", area, {
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = anchor.Y == 1 and Enum.VerticalAlignment.Bottom or Enum.VerticalAlignment.Top,
	})
	return { frame = area, scale = make("UIScale", area), width = width, list = {} }
end
local news = messageArea(300, Vector2.zero)
local answers = messageArea(300, Vector2.new(0.5, 0))
local shouts = messageArea(310, Vector2.new(0.5, 1))
news.most, answers.most, shouts.most = 4, 2, 1

local TOAST_COLORS = { info = C.Blue, success = C.Green, warning = C.Red, loot = C.Gold }
local SKILL_NAMES = { ability = true, ultimate = true }
local toastCount = 0

local function shoutCard(parent, text)
	local card = frame(parent, { Size = UDim2.new(1, 0, 0, 44), LayoutOrder = toastCount, BackgroundColor3 = C.Night }, 6)
	Kit.skin(card, "brush", 6, false, 0.55)
	return card, label(card, { Display = true, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -32, 1, 0), TextSize = 28, TextColor3 = C.Gold, Text = text })
end

-- A weapon just found: what it does counts more than its name.
local function weaponCard(area, text, skill)
	local card = frame(area.frame, { Size = UDim2.new(1, 0, 0, 84), LayoutOrder = toastCount, BackgroundColor3 = ItemData.Rarity[skill.Rarity].Color }, 6)
	Kit.skin(card, "strip", 3, true, 0.8)
	SkillCard.icon(card, skill, { Position = UDim2.fromOffset(13, 14), Size = UDim2.fromOffset(54, 54) })
	label(card, { Display = true, Position = UDim2.fromOffset(76, 50), Size = UDim2.new(1, -88, 0, 24), TextSize = 21, TextColor3 = SkillCard.color(skill):Lerp(Color3.new(1, 1, 1), 0.3), TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, Text = skill.Name })
	return card, label(card, { Position = UDim2.fromOffset(76, 9), Size = UDim2.new(1, -100, 0, 40), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Text = text })
end

-- `icon` = id of the material found, or the skill of the weapon found
local function newsCard(area, text, color, icon)
	if type(icon) == "table" then
		return weaponCard(area, text, icon)
	end
	local left = icon and 48 or 20
	local _, letters = string.gsub(text, "[^\128-\191]", "") -- an accented one has two bytes
	local lines = math.ceil((letters + 3) / ((area.width - left - 18) / 7.8)) -- 7.8 px each, room for a counter
	local card = frame(area.frame, { Size = UDim2.new(1, 0, 0, 15 + lines * 18), LayoutOrder = toastCount, BackgroundColor3 = color }, 6)
	Kit.skin(card, "strip", 3, true, 0.5)
	if icon then
		Kit.icon(card, icon, "Prize", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 30, 0.5, 0), Size = UDim2.fromOffset(28, 28) })
	end
	return card, label(card, {
		Position = UDim2.fromOffset(left, 0),
		Size = UDim2.new(1, -left - 18, 1, 0),
		TextSize = 15,
		TextXAlignment = area == news and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center,
		Text = text,
	})
end

local function showToast(text, kind, icon)
	local area = SKILL_NAMES[kind] and shouts or Kit.Busy and answers or news
	-- repeated messages (loot drops) stack into a counter instead of piling up
	local entry
	for _, other in ipairs(area.list) do
		if other.text == text then
			entry = other
		end
	end
	if entry then
		entry.count += 1
		entry.body.Text = text .. "  x" .. entry.count
	else
		toastCount += 1
		entry = { text = text, count = 1 }
		if area == shouts then
			entry.card, entry.body = shoutCard(area.frame, text)
		else
			local rarity = type(icon) == "string" and ItemData.Rarity[ItemData.Materials[icon].Rarity].Color
			entry.card, entry.body = newsCard(area, text, rarity or TOAST_COLORS[kind] or C.Blue, icon)
		end
		local pop = make("UIScale", entry.card, { Scale = 0.6 })
		tween(pop, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		table.insert(area.list, entry)
		while #area.list > area.most do
			table.remove(area.list, 1).card:Destroy()
		end
	end
	entry.stamp = os.clock()
	local stamp = entry.stamp
	task.delay(area == shouts and 1.6 or 2.5 + #text * 0.03, function()
		local index = table.find(area.list, entry)
		if index and entry.stamp == stamp then
			table.remove(area.list, index)
			entry.card:Destroy()
		end
	end)
end

---------------------------------------------------------------- modal panel shell
local panel = frame(gui, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	BackgroundColor3 = C.Night,
	Visible = false,
	Active = true,
	ZIndex = 10,
}, 10)
stroke(panel, C.Gold, 4)
Kit.skin(panel, "panel", 28)
local panelScale = make("UIScale", panel)
local header = make("Frame", panel, { Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 54), BackgroundTransparency = 1 })
local panelTitle = label(header, {
	Display = true,
	Position = UDim2.fromOffset(14, 4),
	Size = UDim2.new(1, -70, 0, 32),
	TextSize = 34,
	TextColor3 = C.Gold,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "",
})
local panelSubtitle = label(header, {
	Position = UDim2.fromOffset(14, 37),
	Size = UDim2.new(1, -70, 0, 18),
	TextSize = 14,
	TextColor3 = C.Muted,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "",
})
local closeButton = button(header, {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -2, 0.5, 0),
	Size = UDim2.fromOffset(52, 48),
	BackgroundColor3 = C.Red,
	TextSize = 28,
	Text = "X",
})
local body -- ScrollingFrame holding the open panel's rows
local mirror -- the hero beside them, see fittingRoom

local panelSize = Vector2.new(460, 430)
local function panelFit()
	local screen = gui.AbsoluteSize
	return math.min(1.15, (screen.X - 40) / panelSize.X, (screen.Y - 28) / panelSize.Y)
end

-- A short screen gets a shorter list, not smaller buttons.
local function sizePanel(width, height)
	local screen = gui.AbsoluteSize
	local fit = math.min(1, (screen.X - 40) / width)
	panelSize = Vector2.new(width, math.clamp((screen.Y - 28) / fit, 290, height))
end

local panels = {}

local function show(name, instant)
	local wasOpen = openPanel == name
	openPanel = name
	Kit.Busy = name ~= nil or choosing or Kit.Trading
	panelUpdate = nil
	if body then
		body:Destroy()
		body = nil
	end
	if mirror then
		mirror:Destroy()
		mirror = nil
	end
	panel.Visible = name ~= nil
	if name then
		panels[name]()
		panel.Size = UDim2.fromOffset(panelSize.X, panelSize.Y)
		if wasOpen or instant then
			panelScale.Scale = panelFit()
		else
			panelScale.Scale = panelFit() * 0.7
			tween(panelScale, 0.28, { Scale = panelFit() }, Enum.EasingStyle.Back)
		end
	end
end
closeButton.Activated:Connect(function()
	show(nil)
end)
function Kit.ClosePanel()
	show(nil)
end

-- The hero trying things on, left of the list; call it before startList. Returns
-- try(slot, id, color): shows the player's look with that "Weapon" or "Skin" instead,
-- and the skill of the weapon in his hand.
local MIRROR = 300 -- as wide as the small card of a skill
local mirrorWidth
local narrow = false -- upright phone: buttons one above the other
local function fittingRoom(height)
	local screen = gui.AbsoluteSize
	narrow = screen.X < screen.Y
	if narrow then
		sizePanel(math.clamp(screen.X - 40, 340, 460), height + 120)
		return function() end -- no room on an upright phone
	end
	local list = math.clamp(screen.X - 54 - MIRROR, 500, 580)
	mirrorWidth = math.clamp(screen.X - 54 - list, 230, MIRROR)
	sizePanel(list + mirrorWidth + 14, height)
	mirror = frame(panel, { Position = UDim2.fromOffset(18, 74), Size = UDim2.fromOffset(mirrorWidth, panelSize.Y - 92), BackgroundColor3 = C.Gold }, 8)
	Kit.skin(mirror, "plaque", 5, true)
	local window = make("Frame", mirror, { Position = UDim2.fromOffset(8, 7), Size = UDim2.new(1, -16, 1, -14), BackgroundTransparency = 1, ClipsDescendants = true })
	local light = Kit.picture(window, "rays", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(480, 480), ImageTransparency = 0.72 })
	local holder = make("Frame", window, { Size = UDim2.new(1, 0, 1, -96), BackgroundTransparency = 1 })
	local brush = Kit.picture(mirror, "brush", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -62), Size = UDim2.new(1, 26, 0, 50), ZIndex = 2 })
	local name = label(mirror, { Display = true, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -68), Size = UDim2.new(1, -20, 0, 36), TextSize = mirrorWidth < 240 and 18 or 22, ZIndex = 3 })
	local shown, card, cardOf
	local short = panelSize.Y < 380 -- a phone lying down: a look needs the room of the card
	return function(slot, id, color, power)
		local skill = power or slot == "Weapon" and WeaponSkills.On(data, id) or WeaponSkills.On(data, (data.Equipment or {}).Weapon or "RustySword")
		if skill ~= cardOf then
			if card then
				card:Destroy()
			end
			cardOf = skill
			card = SkillCard.new(mirror, skill, { Compact = true, Width = mirrorWidth - 4, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 4), ZIndex = 4 })
		end
		if short then
			local plain = slot == "Skin"
			card.Visible = not plain
			holder.Size = UDim2.new(1, 0, 1, plain and -26 or -96)
			brush.Position, name.Position = UDim2.new(0.5, 0, 1, plain and 0 or -62), UDim2.new(0.5, 0, 1, plain and -6 or -68)
		end
		local look = wornLook()
		if slot then
			look[slot] = id
		end
		local legend = not color or color == ItemData.Rarity.Legendary.Color
		mirror.BackgroundColor3, light.ImageColor3 = color or C.Gold, legend and C.Ember or color -- dimmed gold looks olive
		name.Text = slot and ItemData.NameFor(id, data.Class) or "SEU HERÓI"
		local key = (look.Skin or "") .. "/" .. look.Weapon
		if key ~= shown then
			shown = key
			holder:ClearAllChildren()
			HeroArt.turn(nil, HeroArt.portrait(holder, data.Class, false, look.Skin, look.Weapon))
		end
	end
end

local order, canvasHeight = 0, 0
local function startList()
	order, canvasHeight = 0, 0
	local left = mirror and mirrorWidth + 26 or 12
	body = make("ScrollingFrame", panel, {
		Position = UDim2.fromOffset(left, 74),
		Size = UDim2.new(1, -left - 12, 1, -86),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = C.Gold,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = UDim2.new(),
	})
	make("UIListLayout", body, { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder })
	make("UIPadding", body, {
		PaddingTop = UDim.new(0, 4),
		PaddingLeft = UDim.new(0, 4),
		PaddingRight = UDim.new(0, 12),
	})
end

local function addRow(height, color)
	order += 1
	canvasHeight += height + 10
	body.CanvasSize = UDim2.fromOffset(0, canvasHeight + 8)
	return frame(body, {
		Size = UDim2.new(1, 0, 0, height),
		LayoutOrder = order,
		BackgroundColor3 = color or C.Card,
	}, 14)
end

local function section(text)
	local row = addRow(24)
	row.BackgroundTransparency = 1
	label(row, { Display = true, Size = UDim2.fromScale(1, 1), TextSize = 22, TextColor3 = C.Gold, TextXAlignment = Enum.TextXAlignment.Left, Text = text })
end

-- Row of an item: picture in the rarity's colour, title, description and one action button.
-- o = { height, color, kind, id = weapon to picture, title, text, skill = the skill shown
--       under the text, see() = demonstration behind the button "VER", onClick, onTouch =
--       the rest of the row }. Returns setAction(text, color), the label of the text.
local VER = Color3.fromRGB(150, 62, 232)
local function itemRow(o)
	local row = addRow(narrow and math.max(o.height, 104) or o.height, o.color)
	if o.onTouch then
		make("TextButton", row, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, AutoButtonColor = false, Text = "" }).Activated:Connect(o.onTouch)
	end
	stroke(row, o.color, 2)
	Kit.skin(row, "strip", 3, true)
	local left = narrow and 54 or 76
	if o.id then
		HeroArt.weapon(make("Frame", row, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.new(0, left - 14, 1, -14), BackgroundTransparency = 1 }), data.Class, o.id, 24)
	else
		Kit.icon(row, "Item", o.kind, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, left / 2, 0.5, 0), Size = UDim2.fromOffset(50, 50), ImageColor3 = o.color:Lerp(Color3.new(1, 1, 1), 0.2) })
	end
	local right = narrow and 118 or o.see and 206 or 130 -- taken by the buttons
	local wide = panelSize.X - (mirror and mirrorWidth + 38 or 24) - 16 - left - right
	label(row, {
		Display = true,
		Position = UDim2.fromOffset(left, 9),
		Size = UDim2.new(1, -left - right, 0, 24),
		TextSize = math.clamp(math.floor(wide / SkillCard.letters(o.title) / 0.47), 16, 22),
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = o.title,
	})
	local detail = label(row, {
		Position = UDim2.fromOffset(left, 34),
		Size = UDim2.new(1, -left - right, 1, o.skill and -74 or -38),
		TextSize = 14,
		TextColor3 = C.Muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = o.text,
	})
	if o.skill then
		SkillCard.icon(row, o.skill, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, left - 2, 1, -8), Size = UDim2.fromOffset(30, 30) })
		label(row, { Display = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, left + 33, 1, -10), Size = UDim2.new(1, -left - right - 33, 0, 26), TextSize = math.clamp(math.floor((wide - 33) / SkillCard.letters(o.skill.Name) / 0.46), 15, 19),
			TextColor3 = SkillCard.color(o.skill):Lerp(Color3.new(1, 1, 1), 0.42), TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, Text = o.skill.Name })
	end
	local action, actionText = button(row, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = narrow and o.see and UDim2.new(1, -10, 0.5, -23) or UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(108, narrow and o.see and 42 or 48),
		TextSize = 19,
	}, o.onClick)
	if o.see then
		button(row, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = narrow and UDim2.new(1, -10, 0.5, 24) or UDim2.new(1, -128, 0.5, 0),
			Size = narrow and UDim2.fromOffset(108, 40) or UDim2.fromOffset(70, 48),
			BackgroundColor3 = VER,
			TextSize = 21,
			Text = "VER",
		}, o.see)
	end
	return function(text, color)
		actionText.Text, action.BackgroundColor3 = text, color
	end, detail
end

---------------------------------------------------------------- shop
local function sortedIds(category)
	local ids = {}
	for id in pairs(category) do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		local pa = type(category[a]) == "table" and (category[a].BaseDamage or category[a].Price) or 0
		local pb = type(category[b]) == "table" and (category[b].BaseDamage or category[b].Price) or 0
		if pa == pb then
			return a < b
		end
		return pa < pb
	end)
	return ids
end

local SHOP_GROUPS = {
	{ type = "Weapons", owned = "OwnedWeapons", slot = "Weapon", title = "ARMAS" },
	{ type = "Armor", owned = "OwnedArmor", slot = "Armor", title = "ARMADURAS" },
	{ type = "Skins", owned = "OwnedSkins", slot = "Skin", title = "VISUAIS" },
}

local function shopVisible(group, id)
	local item = ItemData[group.type][id]
	if item.Class and item.Class ~= data.Class then
		return false
	end
	return data[group.owned][id] or (not item.CraftOnly and item.Price ~= nil)
end

local function shopSignature()
	local parts = {}
	for _, group in ipairs(SHOP_GROUPS) do
		for _, id in ipairs(sortedIds(ItemData[group.type])) do
			if shopVisible(group, id) then
				table.insert(parts, id .. (group.slot == "Weapon" and WeaponSkills.IdOn(data, id) or ""))
			end
		end
	end
	table.insert(parts, data.Equipment.Weapon) -- its skill is written in the looks
	return table.concat(parts, ",")
end

function panels.Shop()
	panelTitle.Text = "ARSENAL DO COFRE"
	local try = fittingRoom(520)
	startList()
	try()
	local updates = {}
	for _, group in ipairs(SHOP_GROUPS) do
		section(group.title)
		for _, id in ipairs(sortedIds(ItemData[group.type])) do
			if shopVisible(group, id) then
				local item = ItemData[group.type][id]
				local color = ItemData.Rarity[item.Rarity].Color
				local weapon = group.slot == "Weapon"
				local setAction = itemRow({
					height = weapon and 100 or 68, color = color, kind = group.type, id = weapon and id, title = ItemData.NameFor(id, data.Class),
					text = item.BaseDamage and ("+" .. item.BaseDamage .. " de dano • nível " .. item.LevelReq)
						or item.HealthBonus and ("+" .. item.HealthBonus .. " de vida")
						or mirror and "Toque para provar"
						or "Aura e efeitos próprios",
					skill = weapon and WeaponSkills.On(data, id),
					see = weapon and function()
						Showcase.open({ class = data.Class, weapon = id, skill = WeaponSkills.IdOn(data, id), chapter = "weapon" })
					end or group.slot == "Skin" and function()
						Showcase.open({ class = data.Class, skin = id })
					end or nil,
					onClick = function()
						if data.Equipment[group.slot] ~= id then
							Remotes.Get(data[group.owned][id] and "RequestEquipItem" or "RequestBuyItem"):FireServer(group.type, id)
						end
					end,
					onTouch = group.slot ~= "Armor" and function()
						try(group.slot, id, color)
					end,
				})
				table.insert(updates, function()
					if data.Equipment[group.slot] == id then
						setAction("EQUIPADO", C.Disabled)
					elseif data[group.owned][id] and item.LevelReq and data.Level < item.LevelReq then
						setAction("NÍVEL " .. item.LevelReq, C.Disabled)
					elseif data[group.owned][id] then
						setAction("EQUIPAR", C.Blue)
					else
						setAction(item.Price .. " OURO", data.Gold >= item.Price and C.Green or C.Red)
					end
				end)
			end
		end
	end
	section("VISUAL DA ARMA (não muda o dano)")
	for _, id in ipairs(sortedIds(ItemData.Weapons)) do
		local item = ItemData.Weapons[id]
		if data.OwnedWeapons[id] then
			local color = ItemData.Rarity[item.Rarity].Color
			local mine = WeaponSkills.On(data, data.Equipment.Weapon or "RustySword")
			local setAction = itemRow({
				height = 100, color = color, id = id, title = ItemData.NameFor(id, data.Class), text = "Só a aparência. Seu poder:", skill = mine,
				see = function()
					Showcase.open({ class = data.Class, weapon = id, skill = mine.Id, chapter = "weapon" })
				end,
				onClick = function()
					Remotes.Get("RequestEquipItem"):FireServer("WeaponSkin", id)
				end,
				onTouch = function()
					try("Weapon", id, color, mine)
				end,
			})
			table.insert(updates, function()
				if data.Equipment.WeaponSkin == id then
					setAction("TIRAR", C.Red)
				else
					setAction("USAR VISUAL", C.Blue)
				end
			end)
		end
	end
	local signature = shopSignature()
	panelUpdate = function()
		if shopSignature() ~= signature then
			local position = body.CanvasPosition
			show("Shop")
			body.CanvasPosition = position
			return
		end
		panelSubtitle.Text = "Ouro disponível: " .. data.Gold
		for _, update in ipairs(updates) do
			update()
		end
	end
	panelUpdate()
end

---------------------------------------------------------------- forge
function panels.Forge()
	panelTitle.Text = "FORJA DAS RELÍQUIAS"
	panelSubtitle.Text = "Junte materiais dos inimigos para criar itens lendários."
	local try = fittingRoom(430)
	startList()
	try()
	local tried = false
	local updates = {}
	for _, recipe in ipairs(RecipeData) do
		local item = ItemData[recipe.ResultType][recipe.Result]
		local ownedKey = "Owned" .. recipe.ResultType
		local ids = sortedIds(recipe.Materials)
		local color = ItemData.Rarity[item.Rarity].Color
		local slot = recipe.ResultType == "Weapons" and "Weapon" or recipe.ResultType == "Skins" and "Skin"
		local weapon = slot == "Weapon"
		local setAction, detail = itemRow({
			height = 46 + (#ids + 1) * 19 + (weapon and 36 or 0), color = color, kind = recipe.ResultType, id = weapon and recipe.Result, title = ItemData.NameFor(recipe.Result, data.Class), text = "",
			skill = weapon and WeaponSkills.On(data, recipe.Result),
			see = slot and function()
				Showcase.open({ class = data.Class, [weapon and "weapon" or "skin"] = recipe.Result })
			end or nil,
			onClick = function()
				if not data[ownedKey][recipe.Result] then
					Remotes.Get("RequestCraftItem"):FireServer(recipe.Result)
				end
			end,
			onTouch = slot and function()
				try(slot, recipe.Result, color)
			end,
		})
		if slot and not tried then -- the first relic is already in his hands
			tried = true
			try(slot, recipe.Result, color)
		end
		table.insert(updates, function()
			local ready = data.Gold >= recipe.Gold
			local lines = { string.format("Ouro %d/%d", data.Gold, recipe.Gold) }
			for _, id in ipairs(ids) do
				local have, need = data.Materials[id] or 0, recipe.Materials[id]
				ready = ready and have >= need
				table.insert(lines, string.format("%s %d/%d", ItemData.Materials[id].DisplayName, have, need))
			end
			detail.Text = table.concat(lines, "\n")
			if data[ownedKey][recipe.Result] then
				setAction("FORJADO", C.Disabled)
			else
				setAction("FORJAR", ready and C.Green or C.Red)
			end
		end)
	end
	panelUpdate = function()
		for _, update in ipairs(updates) do
			update()
		end
	end
	panelUpdate()
end

---------------------------------------------------------------- guild
local function wideButton(text, color, onClick)
	local row = addRow(50)
	row.BackgroundTransparency = 1
	button(row, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, TextSize = 24, Text = text }, onClick)
end

function panels.Guild()
	sizePanel(420, 340)
	panelTitle.Text = "SALÃO DAS GUILDAS"
	panelSubtitle.Text = "Carregando..."
	startList()
	local myBody = body
	local guildId = data.GuildId
	panelUpdate = function()
		if data.GuildId ~= guildId then
			show("Guild")
		end
	end
	task.spawn(function()
		local ok, guild = pcall(function()
			return Remotes.Get("GetGuildData"):InvokeServer()
		end)
		if body ~= myBody then
			return -- panel was closed or rebuilt while we waited
		end
		if ok and guild then
			panelSubtitle.Text = "Sua companhia de invasores"
			local card = addRow(80, C.Gold)
			Kit.skin(card, "strip", 3, true)
			label(card, { Display = true, Size = UDim2.fromScale(1, 1), TextSize = 26, Text = guild.Name .. "\n" .. #guild.Members .. " membro(s)" })
			wideButton("SAIR DA GUILDA", C.Red, function()
				Remotes.Get("RequestLeaveGuild"):FireServer()
			end)
		else
			panelSubtitle.Text = ok and "Funde uma guilda ou entre em uma existente." or "Guildas indisponíveis no momento."
			local row = addRow(50, C.Gold)
			Kit.skin(row, "strip", 3, true)
			local input = make("TextBox", row, {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Font = Enum.Font.GothamBold,
				TextSize = 16,
				TextColor3 = C.Text,
				PlaceholderColor3 = C.Muted,
				ClearTextOnFocus = false,
				Text = "",
				PlaceholderText = "Nome da guilda (3 a 20 letras)",
			})
			wideButton("CRIAR GUILDA", C.Green, function()
				Remotes.Get("RequestCreateGuild"):FireServer(input.Text)
			end)
			wideButton("ENTRAR EM GUILDA", C.Blue, function()
				Remotes.Get("RequestJoinGuild"):FireServer(input.Text)
			end)
		end
	end)
end

---------------------------------------------------------------- class selection
local classScreen
classScreen = ClassSelect.new(playerGui, function(key)
	classScreen.setPending(true)
	task.spawn(function()
		-- the server silently ignores the pick while the save is still loading, so retry
		for _ = 1, 5 do
			Remotes.Get("RequestChooseClass"):FireServer(key)
			task.wait(1.2)
			if data and data.Class then
				return
			end
		end
		classScreen.setPending(false)
		showToast("Não foi possível escolher a classe. Tente novamente.", "warning")
	end)
end)

local function setChoosing(value)
	choosing = value
	Kit.Busy = value
	gui.Enabled = not value
	if value then
		show(nil)
		classScreen.open()
	else
		classScreen.close()
	end
end

---------------------------------------------------------------- responsive layout
local function layout()
	local screen = gui.AbsoluteSize
	if screen.X < 1 then
		return
	end
	local layoutScale = math.clamp(math.min(screen.X / 960, screen.Y / 540), 0.65, 1.15)
	-- an upright phone has the zone banner below the status card, and the skill buttons
	-- across the foot of the screen
	local tall = screen.Y > screen.X
	statsScale.Scale = layoutScale
	shouts.scale.Scale = layoutScale
	news.scale.Scale, answers.scale.Scale = math.max(tall and 0.72 or 0.8, layoutScale), math.max(0.95, layoutScale) -- small print
	news.frame.Position = UDim2.fromOffset(12, 10 + (tall and 200 or 116) * layoutScale)
	news.most = screen.Y < 400 and 3 or 4
	answers.frame.Position = UDim2.new(0.5, 0, 0, 4)
	shouts.frame.Position = UDim2.new(0.5, 0, 1, (tall and -300 or -12) * layoutScale)

	if openPanel then
		show(openPanel, true) -- other sizes, other rows
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

---------------------------------------------------------------- input
local function enemyFrom(object)
	while object and object ~= workspace do
		if object:GetAttribute("Archetype") then
			return object
		end
		object = object.Parent
	end
	return nil
end

-- raycast from the input's own position: reliable for both mouse and touch
local function enemyAt(position)
	local camera = workspace.CurrentCamera
	local ray = camera:ScreenPointToRay(position.X, position.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
	return hit and enemyFrom(hit.Instance)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or choosing or Kit.Showing then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if openPanel then
			return
		end
		local enemy = enemyAt(input.Position)
		if enemy then
			Remotes.Get("RequestAttack"):FireServer(enemy)
		end
	end
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local names = { ShopPrompt = "Shop", ForgePrompt = "Forge", GuildBoardPrompt = "Guild" }
	if Kit.Trading then
		return
	elseif data and data.Class and names[prompt.Name] then
		show(names[prompt.Name])
	elseif prompt.Name == "SpinWheelPrompt" or prompt.Name == "GachaPrompt" then
		show(nil) -- the prize screens (Spin.client) take the centre
	end
end)

---------------------------------------------------------------- server events
local function applyData(newData)
	data = newData
	refreshStats()
	if not data.Class then
		if not choosing then
			setChoosing(true)
		end
	elseif choosing then
		setChoosing(false)
		showToast(touch and "Toque nos inimigos para atacar. Os botões à direita usam seus poderes."
			or "Clique nos inimigos para atacar. Use Q, R e F para seus poderes.", "info")
	elseif panelUpdate then
		panelUpdate()
	end
end

-- server messages use internal ids for loot and forged items
local function prettify(text)
	for id, material in pairs(ItemData.Materials) do
		text = string.gsub(text, id, material.DisplayName)
	end
	for _, recipe in ipairs(RecipeData) do
		text = string.gsub(text, recipe.Result, ItemData[recipe.ResultType][recipe.Result].DisplayName)
	end
	for id, weapon in pairs(ItemData.Weapons) do -- a sword is a staff to a Mage
		text = string.gsub(text, weapon.DisplayName, ItemData.NameFor(id, data and data.Class))
	end
	return text
end

-- "Você encontrou: Pó Místico!" -> its name and id
local function foundMaterial(text)
	local name = string.match(text, "^Você encontrou: (.+)!$")
	for id, material in pairs(ItemData.Materials) do
		if name == material.DisplayName then
			return name, id
		end
	end
	return text
end

-- "Arma nova: Mangual do Cavaleiro! (...)" -> its skill
local function foundWeapon(text)
	local name = data and data.Class and string.match(text, "^Arma nova: (.-)!")
	for id in pairs(name and ItemData.Weapons or {}) do
		if ItemData.NameFor(id, data.Class) == name then
			return WeaponSkills.Get(data.Class, id)
		end
	end
	return nil
end

Remotes.Get("Notify").OnClientEvent:Connect(function(text, kind)
	-- SkillBar shows the time left on the button
	if kind ~= "awaken" and not string.match(text, "^Habilidade em recarga") then -- the awakening has its own banner
		local message, icon = foundMaterial(prettify(text))
		showToast(message, kind, icon or foundWeapon(message))
	end
end)

local function setHealth(current, maximum)
	health, maxHealth = current, maximum
	refreshHealth()
end

Remotes.Get("UpdateHUD").OnClientEvent:Connect(function(info)
	setHealth(info.Health, info.MaxHealth)
end)

-- also read the Humanoid directly, so the bar is right even if UpdateHUD was missed
local function watchCharacter(character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	local function update()
		if player.Character == character then
			setHealth(humanoid.Health, humanoid.MaxHealth)
		end
	end
	humanoid.HealthChanged:Connect(update)
	humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(update)
	update()
end
player.CharacterAdded:Connect(watchCharacter)
if player.Character then
	task.spawn(watchCharacter, player.Character)
end

Remotes.Get("UpdateInventory").OnClientEvent:Connect(applyData)

Remotes.Get("GuildUpdate").OnClientEvent:Connect(function()
	if openPanel == "Guild" then
		show("Guild")
	end
end)

refreshHealth()
-- the save may take a while to load; keep asking until we have it
while not data do
	local ok, result = pcall(function()
		return Remotes.Get("GetPlayerData"):InvokeServer()
	end)
	if data then
		break -- an UpdateInventory arrived while we waited
	elseif ok and result then
		applyData(result)
	else
		task.wait(1)
	end
end
