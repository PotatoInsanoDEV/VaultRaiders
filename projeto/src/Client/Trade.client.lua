-- Trade request popup and trade window. Draws server snapshots; decides nothing.

-- You cannot trade with yourself. Runs first so nothing below can stop it.
task.spawn(function()
	while true do
		local character = game:GetService("Players").LocalPlayer.Character
		local prompt = character and character:FindFirstChild("TradePrompt", true)
		if prompt then
			prompt.Enabled = false
		end
		task.wait(0.25)
	end
end)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ItemData = require(ReplicatedStorage.Modules.ItemData)
local WeaponSkills = require(ReplicatedStorage.Modules.WeaponSkills)
local Kit = require(script.Parent:WaitForChild("HudKit"))
local SkillCard = require(script.Parent:WaitForChild("SkillCard"))

local folder = ReplicatedStorage:WaitForChild("TradeRemotes")
local action = folder:WaitForChild("TradeAction")
local update = folder:WaitForChild("TradeEvent")

local player = Players.LocalPlayer
local C = Kit.Colors
local make, frame, label, button = Kit.make, Kit.frame, Kit.label, Kit.button
local px = UDim2.fromOffset
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local gui = make("ScreenGui", nil, {
	Name = "Trade",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 8,
})
gui.Parent = player:WaitForChild("PlayerGui")

---------------------------------------------------------------- request popup
local POPUP_W, POPUP_H = 372, 124
local popup = frame(gui, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = px(POPUP_W, POPUP_H), BackgroundColor3 = C.Night, Active = true, Visible = false }, 8)
Kit.stroke(popup, C.Gold, 3)
Kit.skin(popup, "panel", 10, false, 0.5)
local popupScale = make("UIScale", popup)
local popupText = label(popup, { Display = true, Position = px(20, 10), Size = UDim2.new(1, -40, 0, 44), TextSize = 22 })
local _, popupTime = Kit.bar(popup, { Position = px(18, 53), Size = UDim2.new(1, -36, 0, 9) }, C.Gold)
local requesterId

local function respond(accept)
	if requesterId then
		action:FireServer("respond", requesterId, accept)
	end
	requesterId = nil
	popup.Visible = false
end

button(popup, { Position = px(16, 66), Size = px(164, 48), BackgroundColor3 = C.Green, TextSize = 23, Text = "ACEITAR" }, function()
	respond(true)
end)
button(popup, { Position = px(192, 66), Size = px(164, 48), BackgroundColor3 = C.Red, TextSize = 23, Text = "RECUSAR" }, function()
	respond(false)
end)

---------------------------------------------------------------- trade window
local WIDE, HIGH = 760, 470
local BAG, MINE = 300, 224 -- widths of the first two columns; the third takes the rest
local window = frame(gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = px(WIDE, HIGH), BackgroundColor3 = C.Night, Visible = false, Active = true }, 10)
Kit.stroke(window, C.Gold, 4)
Kit.skin(window, "panel", 28)
local windowScale = make("UIScale", window)

local title = label(window, { Display = true, Position = px(22, 12), Size = px(388, 36), TextSize = 27, TextColor3 = C.Gold, TextXAlignment = LEFT, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
local status = label(window, { Position = px(418, 12), Size = px(320, 36), TextSize = 13, TextColor3 = C.Muted, TextXAlignment = RIGHT })

local function column(x, width, top)
	local panel = frame(window, { Position = px(x, 54), Size = UDim2.new(0, width, 1, -128), BackgroundColor3 = C.Gold }, 8)
	Kit.skin(panel, "plaque", 4, true)
	local list = make("ScrollingFrame", panel, {
		Position = px(8, top),
		Size = UDim2.new(1, -14, 1, -top - 8),
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = C.Gold,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	})
	make("UIListLayout", list, { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })
	make("UIPadding", list, { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 9) })
	return panel, list
end

local function offerColumn(x, width)
	local panel, list = column(x, width, 56)
	local head = label(panel, { Display = true, Position = px(22, 8), Size = UDim2.new(1, -34, 0, 24), TextSize = 20, TextXAlignment = LEFT })
	Kit.icon(panel, "Hud", "Coin", { Position = px(20, 33), Size = px(20, 20) })
	local gold = label(panel, { Display = true, Position = px(46, 32), Size = UDim2.new(1, -58, 0, 22), TextSize = 20, TextColor3 = Color3.fromRGB(255, 218, 120), TextXAlignment = LEFT })
	return { panel = panel, list = list, head = head, gold = gold, cards = {} }
end

local bagPanel, bagList = column(16, BAG, 58)
local bag = { list = bagList, cards = {} }
local mine = offerColumn(16 + BAG + 8, MINE)
local theirs = offerColumn(16 + BAG + MINE + 16, WIDE - BAG - MINE - 48)

local state

---------------------------------------------------------------- gold
local goldRow = frame(bagPanel, { Position = px(12, 9), Size = UDim2.new(1, -28, 0, 46), BackgroundColor3 = C.Ember }, 6)
Kit.skin(goldRow, "strip", 2, true, 0.8)
Kit.icon(goldRow, "Hud", "Coin", { Position = px(12, 10), Size = px(26, 26) })
local goldBox = make("TextBox", goldRow, {
	Position = px(48, 0),
	Size = UDim2.new(1, -60, 1, 0),
	BackgroundTransparency = 1,
	Font = Kit.Body,
	TextSize = 15,
	TextColor3 = Color3.fromRGB(255, 218, 120),
	TextXAlignment = LEFT,
	PlaceholderColor3 = C.Muted,
	ClearTextOnFocus = true,
	Text = "",
})
local typing = false
local function showGold()
	goldBox.Text = state and state.Mine.Gold > 0 and "Ofertando " .. state.Mine.Gold or ""
end
goldBox:GetPropertyChangedSignal("CursorPosition"):Connect(function()
	typing = goldBox.CursorPosition >= 0
end)
goldBox.FocusLost:Connect(function()
	typing = false
	local amount = tonumber(goldBox.Text)
	if state and amount and amount >= 0 and amount <= 1000000000 then
		action:FireServer("offer", "Gold", "", math.floor(amount))
	end
	showGold()
end)

---------------------------------------------------------------- the three buttons
local function wide(index, color, text, onClick)
	return button(window, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16 + (index - 1) * 244, 1, -13), Size = px(240, 54), BackgroundColor3 = color, TextSize = 25, Text = text }, onClick)
end
local lockButton, lockText = wide(1, C.Blue, "", function()
	if state and state.MyLock then
		action:FireServer("unlock")
	elseif state then
		action:FireServer("lock", state.Version)
	end
end)
local confirmReady = false
local confirmButton, confirmText = wide(2, C.Disabled, "", function()
	if state and confirmReady and not state.MyConfirm then
		action:FireServer("confirm", state.Version)
	end
end)
wide(3, C.Red, "CANCELAR", function()
	action:FireServer("cancel")
end)

---------------------------------------------------------------- cards
local function describe(entry)
	local item = ItemData[entry.Category][entry.Id]
	local class = player.Character and player.Character:GetAttribute("Class")
	local name = entry.Category == "Materials" and item.DisplayName or ItemData.NameFor(entry.Id, class)
	local detail = item.BaseDamage and "+" .. item.BaseDamage .. " de dano • nível " .. item.LevelReq
		or item.HealthBonus and "+" .. item.HealthBonus .. " de vida"
		or entry.Category == "Skins" and "Visual"
		or nil
	return name, detail, item
end

-- A weapon takes its skill along: the one this player would get out of it.
local SKILL_LINE = 28
local function skillOf(entry)
	local class = player.Character and player.Character:GetAttribute("Class")
	return entry.Category == "Weapons" and class and WeaponSkills.Get(class, entry.Skill or entry.Id) or nil
end

-- One card per item, kept while the item stays on the list: a button does not vanish under
-- the finger. `fill(card, entry, text)` adds the buttons and returns refresh(entry).
local function draw(area, entries, height, room, fill)
	local seen = {}
	for order, entry in ipairs(entries) do
		local key = entry.Category .. "/" .. entry.Id .. (entry.Skill or "") .. (entry.Blocked and "/-" or "")
		seen[key] = true
		local card = area.cards[key]
		if not card then
			local name, detail, item = describe(entry)
			local color = ItemData.Rarity[item.Rarity].Color
			local skill = skillOf(entry)
			local foot = skill and SKILL_LINE or 0
			local row = frame(area.list, { Size = UDim2.new(1, 0, 0, height + foot), BackgroundColor3 = color }, 6)
			Kit.skin(row, "strip", 2, true, 0.8)
			local material = entry.Category == "Materials"
			Kit.icon(row, material and entry.Id or "Item", material and "Prize" or entry.Category, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0, 28, 0.5, -foot / 2),
				Size = px(34, 34),
				ImageColor3 = material and Color3.new(1, 1, 1) or color:Lerp(Color3.new(1, 1, 1), 0.2),
			})
			label(row, { Position = px(50, 6), Size = UDim2.new(1, -56 - room, 1, -29 - foot), TextSize = 14, TextXAlignment = LEFT, Text = name })
			local text = label(row, { Position = UDim2.new(0, 50, 1, -24 - foot), Size = UDim2.new(1, -56 - room, 0, 16), TextSize = 12, TextColor3 = C.Muted, TextXAlignment = LEFT, TextWrapped = false, Text = detail or "" })
			if skill then
				SkillCard.icon(row, skill, { Position = UDim2.new(0, 13, 1, -SKILL_LINE - 5), Size = px(26, 26) })
				label(row, { Display = true, Position = UDim2.new(0, 43, 1, -SKILL_LINE - 4), Size = UDim2.new(1, -50 - room, 0, 24), TextSize = SkillCard.letters(skill.Name) > 16 and 15 or 17, TextColor3 = SkillCard.color(skill):Lerp(Color3.new(1, 1, 1), 0.4), TextXAlignment = LEFT, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Text = skill.Name })
			end
			card = { row = row, refresh = fill(row, entry, text, item) }
			area.cards[key] = card
		end
		card.row.LayoutOrder = order
		card.refresh(entry)
	end
	for key, card in pairs(area.cards) do
		if not seen[key] then
			card.row:Destroy()
			area.cards[key] = nil
		end
	end
end

local function amountOffered(entry)
	for _, offered in ipairs(state.Mine.Items) do
		if offered.Category == entry.Category and offered.Id == entry.Id then
			return offered.Amount
		end
	end
	return 0
end

local function offer(entry, amount)
	action:FireServer("offer", entry.Category, entry.Id, amount)
end

local function smallButton(row, x, width, text, color, onClick)
	return button(row, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, 0.5, 0), Size = px(width, 54), BackgroundColor3 = color, TextSize = 18, Text = text }, onClick)
end

local function fillBag(row, entry, text)
	if entry.Blocked then
		row.BackgroundColor3 = C.Disabled
		return function(now)
			text.Text = now.Blocked
		end
	elseif entry.Category ~= "Materials" then
		local toggle, toggleText = smallButton(row, -7, 108, "", C.Blue, function()
			offer(entry, amountOffered(entry) > 0 and 0 or 1)
		end)
		return function()
			local on = amountOffered(entry) > 0
			toggleText.Text, toggle.BackgroundColor3 = on and "RETIRAR" or "OFERTAR", on and C.Red or C.Blue
		end
	end
	local owned = entry.Owned
	local function add(amount)
		return function()
			offer(entry, math.min(owned, amountOffered(entry) + amount))
		end
	end
	smallButton(row, -64, 54, "+1", C.Blue, add(1))
	local _, moreText = smallButton(row, -7, 54, "", C.Blue, add(10))
	return function(now)
		owned = now.Owned
		text.Text = amountOffered(now) .. " de " .. owned
		moreText.Text = owned <= 10 and "TUDO" or "+10"
	end
end

local function fillMine(row, entry, text)
	if entry.Category ~= "Materials" then
		text.Text = "" -- its numbers are in the bag
	end
	smallButton(row, -7, 54, entry.Category == "Materials" and "-1" or "X", C.Red, function()
		offer(entry, math.max(0, amountOffered(entry) - 1))
	end)
	return function(now)
		if now.Category == "Materials" then
			text.Text = "x" .. now.Amount
			text.TextSize, text.TextColor3 = 15, C.Gold
		end
	end
end

local function fillTheirs(_, _, text, item)
	return function(now)
		if now.Category == "Materials" then
			text.Text = "x" .. now.Amount
			text.TextSize, text.TextColor3 = 15, C.Gold
		elseif item.LevelReq and state.Level < item.LevelReq then
			text.TextColor3 = Color3.fromRGB(255, 120, 104) -- he could not use it yet
		end
	end
end

---------------------------------------------------------------- the whole window
local function refreshButtons()
	local remaining = state.Countdown and math.max(0, state.readyAt - os.clock())
	confirmReady = state.MyLock and state.TheirLock and remaining == 0
	lockText.Text = state.MyLock and "DESTRAVAR" or "TRAVAR OFERTA"
	lockButton.BackgroundColor3 = state.MyLock and C.Disabled or C.Blue
	confirmButton.BackgroundColor3 = (confirmReady and not state.MyConfirm) and C.Green or C.Disabled
	if state.MyConfirm then
		confirmText.Text = "AGUARDANDO..."
	elseif remaining and remaining > 0 then
		confirmText.Text = "CONFIRMAR (" .. math.ceil(remaining) .. ")"
	else
		confirmText.Text = "CONFIRMAR"
	end
	if state.TheirConfirm then
		status.Text = state.Partner .. " confirmou. Confira antes de confirmar."
	elseif state.MyLock and state.TheirLock then
		status.Text = "Ofertas travadas. Confira tudo antes de confirmar."
	elseif state.TheirLock then
		status.Text = state.Partner .. " travou a oferta."
	elseif state.MyLock then
		status.Text = "Esperando " .. state.Partner .. " travar a oferta."
	else
		status.Text = "Escolham o que dar e travem a oferta. Qualquer mudança destrava os dois lados."
	end
end

local function drawOffer(area, shown, heading, locked, confirmed, room, fill)
	area.head.Text = heading .. (confirmed and " • OK!" or locked and " • TRAVADO" or "")
	area.panel.BackgroundColor3 = locked and C.Green or C.Gold
	area.gold.Text = tostring(shown.Gold)
	draw(area, shown.Items, 58, room, fill)
end

local function render()
	title.Text = "TROCA COM " .. Kit.upper(state.Partner)
	goldBox.PlaceholderText = "Ouro a dar (de " .. state.Gold .. ")"
	if not typing then
		showGold()
	end
	local entries = {} -- what can be given comes first
	for _, blocked in ipairs({ false, true }) do
		for _, entry in ipairs(state.Inventory) do
			if (entry.Blocked ~= nil) == blocked then
				table.insert(entries, entry)
			end
		end
	end
	draw(bag, entries, 60, 116, fillBag)
	drawOffer(mine, state.Mine, "VOCÊ DÁ", state.MyLock, state.MyConfirm, 60, fillMine)
	drawOffer(theirs, state.Theirs, "VOCÊ RECEBE", state.TheirLock, state.TheirConfirm, 0, fillTheirs)
	refreshButtons()
end

local function layout()
	local screen = gui.AbsoluteSize
	if screen.X < 1 then
		return
	end
	popupScale.Scale = math.min(1, (screen.X - 24) / POPUP_W)
	-- a short screen gets shorter lists, not smaller buttons
	local fit = math.min(1.15, (screen.X - 40) / WIDE, math.max(0.82, (screen.Y - 28) / HIGH))
	windowScale.Scale = fit
	window.Size = px(WIDE, math.min(HIGH, (screen.Y - 28) / fit))
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

update.OnClientEvent:Connect(function(kind, payload)
	if kind == "request" then
		requesterId = payload.UserId
		popupText.Text = payload.From .. " quer trocar com você"
		popup.Visible = true
		popupTime.Size = UDim2.fromScale(1, 1)
		Kit.tween(popupTime, payload.Seconds, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Linear)
	elseif kind == "requestClosed" then
		requesterId = nil
		popup.Visible = false
	elseif kind == "state" then
		state = payload
		state.readyAt = os.clock() + (payload.Countdown or 0)
		popup.Visible = false
		if not window.Visible then
			Kit.Trading = true
			Kit.ClosePanel()
			window.Visible = true
		end
		render()
	elseif kind == "closed" then
		state = nil
		window.Visible = false
		Kit.Trading = false
		Kit.ClosePanel()
		goldBox:ReleaseFocus()
	end
end)

task.spawn(function()
	while true do
		task.wait(0.2)
		if state and state.Countdown then
			refreshButtons()
		end
	end
end)
