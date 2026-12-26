-- Window of Mestre Brasa, the blacksmith: weapons gain levels for gold and are refined for
-- gold and materials. The rules are in Shared/WeaponPower; the server checks them again.
--
--   Kit.OpenBlacksmith(tab)   "Level" (default), "Refine" or "Forge"
--   Kit.OpenForge()           set by Main: the old panel with the recipes, behind the tab FORJAR
--
-- A click sends RequestLevelWeapon or RequestRefineWeapon and the hammer falls at once; the
-- numbers climb when the new save arrives. More clicks on "+1 NÍVEL" meanwhile wait in line.
-- Three shapes: wide, low (phone lying) and tall (phone upright).

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local DungeonData = require(Modules:WaitForChild("DungeonData"))
local EnemyData = require(Modules:WaitForChild("EnemyData"))
local ItemData = require(Modules:WaitForChild("ItemData"))
local PaintKit = require(Modules:WaitForChild("PaintKit"))
local Remotes = require(Modules:WaitForChild("Remotes"))
local SpinData = require(Modules:WaitForChild("SpinData"))
local WeaponPower = require(Modules:WaitForChild("WeaponPower"))
local WeaponSkills = require(Modules:WaitForChild("WeaponSkills"))
local Kit = require(script.Parent:WaitForChild("HudKit"))
local HeroArt = require(script.Parent:WaitForChild("HeroArt"))
local SkillCard = require(script.Parent:WaitForChild("SkillCard"))

local player = Players.LocalPlayer
local C = Kit.Colors
local make, frame, label, button, tween = Kit.make, Kit.frame, Kit.label, Kit.button, Kit.tween
local px, scaled, v2, rgb = UDim2.fromOffset, UDim2.fromScale, Vector2.new, Color3.fromRGB
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local MIDDLE, BACK, LINEAR = v2(0.5, 0.5), Enum.EasingStyle.Back, Enum.EasingStyle.Linear
local WHITE, INK, COIN = Color3.new(1, 1, 1), rgb(15, 10, 12), rgb(255, 218, 120)
local GAIN, WARN = rgb(128, 240, 120), rgb(255, 128, 108)
local rng = Random.new()

local AWAY = 22 -- studs from where the window was opened
local PATIENCE = 4 -- seconds for the answer of the server
local MOST_WAITING = 5 -- quick clicks kept in line
local MATERIALS = { "IronShard", "MysticDust", "DragonScale", "VoidCrystal" }
-- refines where the glow of the weapon grows (the character attribute "WeaponRefine" drives it)
local AWAKENS = { [4] = "A arma começou a brilhar!", [7] = "Uma aura de poder envolve a arma!", [10] = "A arma chegou ao auge do poder!" }

local gui = make("ScreenGui", nil, { Name = "Blacksmith", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 8 })
gui.Parent = player:WaitForChild("PlayerGui")

local data -- the latest save
local selected, tab = nil, "Level"
local known = {} -- [weapon id] = { level, refine } as last seen
local openedAt, openedBy -- place and character
local root -- everything drawn, nil while closed
local ui -- the pieces of the open window
local asked -- { id, kind, reveal = when the hammer has done its part } while the server thinks
local waiting = 0 -- clicks on "+1 NÍVEL" in line

---------------------------------------------------------------- drawings
local FIRE = { glow = rgb(255, 122, 20), glowLight = rgb(255, 200, 70) }
local GREEN = { glow = rgb(38, 158, 66), glowLight = rgb(112, 232, 104) }
local PALE = { glow = rgb(206, 200, 206), glowLight = WHITE }

local ARROW = { v2(5, 32), v2(46, 32), v2(42, 8), v2(96, 50), v2(42, 92), v2(46, 68), v2(5, 68), v2(20, 50) }
local STONE_IN = { v2(48, 15), v2(76, 24), v2(84, 52), v2(71, 79), v2(45, 85), v2(20, 74), v2(16, 45), v2(26, 23) }
local STONE = { v2(48, 4), v2(84, 16), v2(95, 52), v2(78, 88), v2(44, 96), v2(12, 82), v2(5, 44), v2(18, 14) }

Kit.define("smith/arrow", GREEN, function(pen)
	pen.shape(ARROW, pen.gold, pen.glow)
end)
Kit.define("smith/level", FIRE, function(pen)
	for i = 0, 1 do
		pen.shape({ v2(50, 8 + i * 38), v2(90, 46 + i * 38), v2(74, 58 + i * 36), v2(50, 36 + i * 38), v2(26, 58 + i * 36), v2(10, 46 + i * 38) }, i == 0 and pen.hot or pen.gold, pen.glow)
	end
end)
Kit.define("smith/refine", FIRE, function(pen)
	pen.shape(STONE, pen.gold, pen.glow)
	pen.shape(STONE_IN, pen.deep, pen.ink)
	pen.shape(Kit.Ink.star(50, 50, 32, 11, 4), pen.hot, pen.gold)
end)
-- upright, the striking faces left and right
Kit.define("smith/hammer", FIRE, function(pen)
	pen.shape({ v2(44, 30), v2(57, 30), v2(59, 98), v2(42, 98) }, rgb(150, 92, 52), rgb(92, 50, 34))
	pen.shape({ v2(41, 82), v2(60, 82), v2(60, 90), v2(41, 90) }, pen.gold, pen.glow)
	pen.shape({ v2(12, 6), v2(30, 10), v2(70, 10), v2(88, 6), v2(88, 42), v2(70, 38), v2(30, 38), v2(12, 42) }, pen.pale, pen.steel)
	pen.shape({ v2(38, 7), v2(62, 7), v2(62, 41), v2(38, 41) }, pen.gold, pen.glow)
	pen.shape(Kit.Ink.star(50, 24, 13, 5, 4), pen.hot)
end)
-- slots of the refine: a stone, and a cut one where the glow of the weapon grows
Kit.define("smith/stone", PALE, function(pen)
	pen.shape(STONE, pen.gold, pen.glow)
	pen.shape(STONE_IN, pen.night, pen.ink)
end)
Kit.define("smith/jewel", PALE, function(pen)
	pen.shape(Kit.Ink.star(50, 50, 49, 35, 8, 22.5), pen.gold, pen.glow)
	pen.shape(Kit.Ink.star(50, 50, 36, 28, 8, 22.5), pen.night, pen.ink)
end)

-- marks of our own, one for each refine
local GLYPHS = {
	{ { v2(27, 70), v2(50, 26), v2(73, 70) }, { v2(41, 60), v2(59, 60) } },
	{ { v2(24, 44), v2(38, 32), v2(56, 46), v2(74, 34) }, { v2(26, 66), v2(44, 54), v2(62, 68), v2(76, 58) } },
	{ { v2(50, 20), v2(72, 52), v2(50, 82), v2(28, 52), v2(50, 20) }, { v2(50, 44), v2(50, 62) } },
	{ { v2(50, 30), v2(70, 50), v2(50, 70), v2(30, 50), v2(50, 30) }, { v2(50, 14), v2(50, 20) }, { v2(50, 80), v2(50, 86) }, { v2(14, 50), v2(20, 50) }, { v2(80, 50), v2(86, 50) } },
	{ { v2(64, 22), v2(40, 32), v2(32, 52), v2(42, 72), v2(66, 80) }, { v2(58, 44), v2(62, 58) } },
	{ { v2(20, 50), v2(50, 28), v2(80, 50), v2(50, 72), v2(20, 50) }, { v2(50, 43), v2(50, 57) } },
	{ { v2(24, 32), v2(31, 72), v2(69, 72), v2(76, 32), v2(61, 52), v2(50, 24), v2(39, 52), v2(24, 32) } },
	{ { v2(28, 24), v2(72, 24), v2(28, 76), v2(72, 76), v2(28, 24) } },
	{ { v2(58, 18), v2(32, 54), v2(66, 46), v2(42, 84) } },
	{ { v2(50, 14), v2(58, 42), v2(86, 50), v2(58, 58), v2(50, 86), v2(42, 58), v2(14, 50), v2(42, 42), v2(50, 14) } },
}
for i, lines in ipairs(GLYPHS) do
	Kit.define("smith/glyph" .. i, PALE, function(pen)
		for _, points in ipairs(lines) do
			pen.line(points, 9, WHITE)
		end
	end)
end

-- ImageLabel with a wide drawing: draw(canvas) in pixels, once per key.
local function painting(parent, key, width, height, draw, props)
	local image = make("ImageLabel", parent, { BackgroundTransparency = 1 })
	for name, value in pairs(props) do
		image[name] = value
	end
	task.spawn(function()
		local ok, content = pcall(PaintKit.texture, "smith/" .. key, width, height, nil, draw)
		if ok then
			image.ImageContent = content
		else
			warn("[Blacksmith] " .. tostring(content))
		end
	end)
	return image
end

local function inked(canvas, points, paint, thick)
	local ring = table.clone(points)
	table.insert(ring, points[1])
	canvas:stroke(ring, thick or 7, INK)
	canvas:polygon(points, paint)
	task.wait()
end

-- 320 x 132: iron lit from above by the work and from below by the coals
local function drawAnvil(canvas)
	local function iron(top, bottom)
		return function(_, y)
			local k = math.clamp((y - top) / (bottom - top), 0, 1)
			return k < 0.3 and rgb(116, 100, 112) or k < 0.72 and rgb(72, 60, 72) or rgb(132, 58, 34)
		end
	end
	inked(canvas, { v2(84, 106), v2(236, 106), v2(268, 127), v2(52, 127) }, iron(104, 130))
	inked(canvas, { v2(112, 58), v2(214, 58), v2(202, 82), v2(216, 108), v2(104, 108), v2(118, 82) }, iron(56, 112))
	inked(canvas, { v2(6, 26), v2(62, 16), v2(78, 10), v2(308, 10), v2(314, 18), v2(310, 44), v2(268, 60), v2(112, 60), v2(66, 48), v2(28, 38) }, iron(8, 62))
	-- the bright working face, and the scars of the hammer
	canvas:polygon({ v2(16, 25), v2(64, 19), v2(80, 13), v2(304, 13), v2(306, 19), v2(82, 20), v2(66, 26) }, rgb(255, 226, 170))
	for i = 0, 4 do
		canvas:stroke({ v2(104 + i * 44, 24), v2(118 + i * 44, 30) }, 3, rgb(176, 152, 158))
	end
	canvas:stroke({ v2(116, 52), v2(262, 52) }, 4, rgb(255, 138, 50))
	canvas:polygon({ v2(160, 26), v2(172, 40), v2(160, 54), v2(148, 40) }, INK)
	canvas:polygon({ v2(160, 31), v2(168, 40), v2(160, 49), v2(152, 40) }, rgb(255, 176, 60))
end

-- 384 x 84: a bed of burning coals
local function drawCoals(canvas)
	local random = Random.new(11)
	for row = 0, 2 do
		for i = 0, 11 do
			local x = i * 35 + (row % 2) * 17 + random:NextInteger(-5, 5)
			local y = 28 + row * 21 + random:NextInteger(-4, 4) + math.abs(x - 192) * 0.03
			local size, heat = random:NextInteger(18, 25), random:NextNumber()
			local points, core = {}, {}
			for n = 0, 6 do
				local a = (n + random:NextNumber(-0.3, 0.3)) / 7 * math.pi * 2 + heat * 3
				local far = size * random:NextNumber(0.72, 1.12)
				points[n + 1] = v2(x + math.cos(a) * far, y + math.sin(a) * far * 0.78)
				core[n + 1] = v2(x + math.cos(a) * far * 0.6, y - 2 + math.sin(a) * far * 0.42)
			end
			local hot = heat > 0.42
			inked(canvas, points, hot and rgb(232, 70, 16) or rgb(74, 26, 24), 5)
			canvas:polygon(core, hot and (heat > 0.75 and rgb(255, 226, 120) or rgb(255, 158, 40)) or rgb(150, 38, 18))
		end
	end
end

---------------------------------------------------------------- facts
local function rarityOf(id)
	return ItemData.Rarity[ItemData.Weapons[id].Rarity].Color
end

-- dimmed gold looks olive, so the light of legends is fire
local function lightOf(id)
	return ItemData.Weapons[id].Rarity == "Legendary" and C.Ember or rarityOf(id)
end

local function inHand()
	return data.Equipment and data.Equipment.Weapon
end

-- The weapon in his hands first, then the strongest.
local function owned()
	local list = {}
	for id in pairs(ItemData.Weapons) do
		if data.OwnedWeapons[id] then
			table.insert(list, id)
		end
	end
	local hand = inHand()
	table.sort(list, function(a, b)
		if (a == hand) ~= (b == hand) then
			return a == hand
		end
		return ItemData.Weapons[a].BaseDamage > ItemData.Weapons[b].BaseDamage
	end)
	return list
end

-- 18450 -> 18.450
local function dots(amount)
	local text = tostring(math.floor(amount))
	local found
	repeat
		text, found = string.gsub(text, "^(%d+)(%d%d%d)", "%1.%2")
	until found == 0
	return text
end

-- How many levels, up to `most`, the gold pays for, and their price. The first one counts
-- even when it is too dear, to show its price. `rich` does not look at the gold.
local function plan(id, most, rich)
	local level, cap = WeaponPower.Level(data, id), WeaponPower.Cap(WeaponPower.Refine(data, id))
	local count, cost = 0, 0
	while count < most and level + count < cap do
		local price = WeaponPower.LevelCost(id, level + count)
		if not rich and count > 0 and cost + price > data.Gold then
			break
		end
		count, cost = count + 1, cost + price
	end
	return count, cost
end

-- Where a material comes from, best source first, read from the game's own tables.
local sources = {}
for _, id in ipairs(MATERIALS) do
	local list = {}
	for _, enemy in pairs(EnemyData) do
		if enemy.DropTable and enemy.DropTable[id] then
			table.insert(list, { enemy.DisplayName, enemy.DropTable[id] })
		end
	end
	table.sort(list, function(a, b)
		return a[2] > b[2]
	end)
	local names = {}
	for i = 1, math.min(2, #list) do
		table.insert(names, list[i][1])
	end
	for _, dungeon in ipairs(DungeonData) do
		if #names < 2 and dungeon.Reward and dungeon.Reward.Materials and dungeon.Reward.Materials[id] then
			table.insert(names, dungeon.Name)
		end
	end
	for _, prize in ipairs(SpinData.Wheel) do
		if #names < 2 and prize.Material == id then
			table.insert(names, "Roleta da Sorte")
		end
	end
	sources[id] = names
end

---------------------------------------------------------------- pieces
-- Returns set(value, animate): the number climbs from the old value to the new one.
local function counter(object, format)
	local shown, turn = nil, 0
	local size = object.Size -- it grows around its middle
	object.AnchorPoint, object.Position = MIDDLE, object.Position + UDim2.new(size.X.Scale / 2, size.X.Offset / 2, size.Y.Scale / 2, size.Y.Offset / 2)
	return function(value, animate)
		turn += 1
		local mine, from = turn, shown
		shown = value
		if not animate or not from or from == value then
			object.Text = format(value)
			return
		end
		local pop = object:FindFirstChildOfClass("UIScale") or make("UIScale", object)
		pop.Scale = 1.3
		tween(pop, 0.45, { Scale = 1 }, BACK)
		task.spawn(function()
			local started, part = os.clock(), 0
			repeat
				part = math.min(1, (os.clock() - started) / 0.4)
				object.Text = format(math.floor(from + (value - from) * part + 0.5))
				RunService.RenderStepped:Wait()
			until part >= 1 or turn ~= mine or not object.Parent
		end)
	end
end

local function whole(value)
	return dots(value)
end
-- the purse has no room for more: 12345678 -> 12,3 mi
local function purseText(value)
	return value < 1e7 and dots(value) or (string.gsub(string.format("%.1f mi", math.floor(value / 1e5) / 10), "%.", ","))
end
local function percent(value)
	return value .. "%"
end

local function vanish(object, time)
	task.delay(time, function()
		object:Destroy()
	end)
end

-- turns for ten minutes, or until it is destroyed
local function spin(image, speed)
	local turn = tween(image, 600, { Rotation = 600 * speed }, LINEAR)
	image.Destroying:Connect(function()
		turn:Cancel()
	end)
end

local function rays(parent, size, color, transparency, at)
	local image = Kit.picture(parent, "rays", { AnchorPoint = MIDDLE, Position = at or scaled(0.5, 0.5), Size = px(size, size), ImageColor3 = color, ImageTransparency = transparency })
	spin(image, 9)
	return image
end

-- hard ring running outwards
local function shock(parent, at, color, reach, delay, thick)
	task.delay(delay or 0, function()
		if not parent.Parent then
			return
		end
		local ring = frame(parent, { AnchorPoint = MIDDLE, Position = at, Size = px(20, 20), BackgroundTransparency = 1, ZIndex = 8 }, "round")
		local line = Kit.stroke(ring, color, thick or 14)
		tween(ring, 0.45, { Size = px(reach, reach) })
		tween(line, 0.45, { Thickness = 0 })
		vanish(ring, 0.5)
	end)
end

-- sparks of the hammer: slivers flying out and falling
local function sparks(parent, x, y, amount, reach)
	for i = 1, amount do
		local angle = rng:NextNumber(-math.pi, 0) + rng:NextNumber(-0.35, 0.35)
		local far = reach * rng:NextNumber(0.45, 1)
		local tip = v2(x + math.cos(angle) * far, y + math.sin(angle) * far * 0.9)
		local color = i % 3 == 0 and WHITE or i % 3 == 1 and rgb(255, 214, 90) or C.Ember
		local piece
		if i % 4 == 0 then
			piece = Kit.picture(parent, "glint", { AnchorPoint = MIDDLE, Position = px(x, y), Size = px(34, 34), ImageColor3 = color, ZIndex = 9 })
		else
			piece = frame(parent, { AnchorPoint = MIDDLE, Position = px(x, y), Size = px(rng:NextInteger(14, 30), 4), Rotation = math.deg(angle), BackgroundColor3 = color, ZIndex = 9 }, 2)
		end
		local time = rng:NextNumber(0.16, 0.3)
		tween(piece, time, { Position = px(tip.X, tip.Y) })
		task.delay(time, function()
			if piece.Parent then
				tween(piece, 0.35, { Position = px(tip.X + math.cos(angle) * far * 0.3, tip.Y + reach * 0.5), Size = px(2, 2), Rotation = math.deg(angle) + 120 }, Enum.EasingStyle.Sine)
			end
			task.wait(0.37)
			piece:Destroy()
		end)
	end
end

-- One number that grows: what it is, now, a green arrow, next. style "row" (one or two lines,
-- by its height) or "tile". Returns { set = function(now, next, animate), icon = holder }.
local function fact(parent, x, y, w, h, style, caption, format)
	local card = frame(parent, { Position = px(x, y), Size = px(w, h), BackgroundColor3 = rgb(196, 120, 52) }, 6)
	Kit.skin(card, "strip", 2, true, h < 50 and 0.6 or 0.8)
	local tile, big = style == "tile", h >= 58
	local text = tile and 21 or big and math.min(40, h * 0.5) or 23
	local names = label(card, { TextColor3 = C.Muted, TextSize = 14, TextWrapped = false, TextXAlignment = LEFT, ZIndex = 2, Text = caption })
	local now = label(card, { Display = true, TextSize = text, TextWrapped = false, TextXAlignment = RIGHT, ZIndex = 2 })
	local next = label(card, { Display = true, TextSize = text, TextWrapped = false, TextXAlignment = LEFT, TextColor3 = GAIN, ZIndex = 2 })
	local arrow = Kit.picture(card, "smith/arrow", { AnchorPoint = MIDDLE, ZIndex = 2 })
	local icon
	if tile then
		names.Position, names.Size, names.TextXAlignment = px(2, 6), px(w - 4, 15), Enum.TextXAlignment.Center
		now.Position, now.Size = px(0, 22), px(w / 2 - 12, h - 27)
		next.Position, next.Size = px(w / 2 + 12, 22), px(w / 2 - 12, h - 27)
		arrow.Position, arrow.Size = px(w / 2, 22 + (h - 27) / 2), px(18, 18)
	else
		local side = math.min(h - 10, 50)
		icon = make("Frame", card, { AnchorPoint = v2(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = px(side, side), BackgroundTransparency = 1, ZIndex = 2 })
		local from = side + 22
		if big then
			names.Position, names.Size = px(from, h * 0.1 + 2), px(w - from - 10, 18)
			local top, tall = h * 0.1 + 20, h * 0.8 - 20
			now.TextXAlignment = LEFT
			now.Position, now.Size = px(from, top), px(96, tall)
			arrow.Position, arrow.Size = px(from + 116, top + tall / 2), px(38, 34)
			next.Position, next.Size = px(from + 148, top), px(w - from - 156, tall)
		else
			names.Position, names.Size = px(from, 0), px(w - from - 170, h)
			now.Position, now.Size = px(w - 176, 0), px(66, h)
			arrow.Position, arrow.Size = px(w - 93, h / 2), px(22, 22)
			next.Position, next.Size = px(w - 76, 0), px(68, h)
		end
	end
	local setNow, setNext = counter(now, format), counter(next, format)
	return {
		icon = icon,
		set = function(a, b, animate)
			setNow(a, animate)
			next.Visible, arrow.Visible = b ~= nil, b ~= nil
			if b then
				setNext(b, animate)
			end
		end,
	}
end

-- Button with its price under the words. Returns { set = function(text, cost, color) }.
local function priced(parent, props, onClick)
	local h, w = props.Size.Y.Offset, props.Size.X.Offset
	local object, text = button(parent, props, onClick)
	local size = math.clamp(h * 0.27, 17, 24)
	text.Size = UDim2.new(1, 0, 0, h * 0.58)
	text.Position = px(0, 2)
	local coin = Kit.icon(object, "Hud", "Coin", { AnchorPoint = v2(0, 0.5), Size = px(size + 2, size + 2), ZIndex = 2 })
	local price = label(object, { Display = true, AnchorPoint = v2(0, 0.5), Size = px(w - 30, size + 4), TextSize = size, TextColor3 = COIN, TextXAlignment = LEFT, TextWrapped = false, ZIndex = 2 })
	return {
		object = object,
		set = function(words, cost, color)
			text.Text, object.BackgroundColor3 = words, color
			local value = dots(cost)
			local left = (w - (#value * size * 0.44 + size + 8)) / 2
			coin.Position, price.Position = px(left, h * 0.71), px(left + size + 8, h * 0.71)
			price.Text = value
		end,
	}
end

---------------------------------------------------------------- the left list
local choose

local function newRack(window, x, y, w, h, tall)
	local rack = frame(window, { Position = px(x, y), Size = px(w, h), BackgroundColor3 = C.Gold }, 8)
	Kit.skin(rack, "plaque", 3, true, tall and 0.6 or 1)
	ui.list = make("ScrollingFrame", rack, {
		Position = px(8, tall and 5 or 8),
		Size = UDim2.new(1, tall and -16 or -13, 1, tall and -10 or -16),
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = tall and Enum.AutomaticSize.X or Enum.AutomaticSize.Y,
		ScrollBarThickness = tall and 3 or 5,
		ScrollBarImageColor3 = C.Gold,
		ScrollingDirection = tall and Enum.ScrollingDirection.X or Enum.ScrollingDirection.Y,
	})
	make("UIListLayout", ui.list, { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = tall and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical })
	make("UIPadding", ui.list, { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, tall and 3 or 9), PaddingBottom = UDim.new(0, 3) })
	ui.listWide, ui.listHigh, ui.listTall = w - 25, h - 16, tall
end

-- Card of a weapon: its own picture on a light of its rarity, name, level, refine.
local function newCard(id, order)
	local color, chip, low = rarityOf(id), ui.listTall, ui.shape == "low"
	local wide, high = ui.listWide, low and 58 or 74
	if chip then
		wide, high = 82, ui.listHigh
	end
	local row = make("TextButton", ui.list, { Name = id, Size = chip and px(wide, high) or UDim2.new(1, 0, 0, high), BackgroundColor3 = color, AutoButtonColor = false, Text = "", LayoutOrder = order })
	Kit.corner(row, 6)
	local plate = Kit.skin(row, chip and "plaque" or "strip", 2, true, chip and 0.45 or 0.8)
	plate.ZIndex = 1
	-- fills the chosen card with the light of its rarity
	local lit = frame(row, { Position = px(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundColor3 = lightOf(id), BackgroundTransparency = 0.35, Visible = false, ZIndex = 2 }, 4)
	make("UIGradient", lit, { Rotation = chip and 90 or 0, Transparency = NumberSequence.new(0, 0.85) })
	local side = chip and math.min(46, high - 20) or high - 12
	local window = make("Frame", row, { AnchorPoint = v2(chip and 0.5 or 0, chip and 0 or 0.5), Position = chip and UDim2.new(0.5, 0, 0, high < 60 and 1 or 5) or UDim2.new(0, 7, 0.5, 0), Size = px(side, side), BackgroundTransparency = 1, ZIndex = 3 })
	Kit.picture(window, "burst", { ImageColor3 = lightOf(id):Lerp(C.Night, 0.55) })
	HeroArt.weapon(make("Frame", window, { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = scaled(1.16, 1.16), BackgroundTransparency = 1, ZIndex = 2 }), data.Class, id, 42)

	local card = { row = row, lit = lit, plate = plate, color = color }
	if chip then
		card.level = label(row, { Display = true, Position = UDim2.new(0, 0, 1, -24), Size = UDim2.new(1, 0, 0, 20), TextSize = 17, TextColor3 = C.Muted, ZIndex = 4 })
	else
		local left = side + 14
		label(row, { Display = true, Position = px(left, 6), Size = px(wide - left - 6, high - 31), TextSize = low and 16 or 18, TextColor3 = color:Lerp(WHITE, 0.45), TextXAlignment = LEFT, ZIndex = 4, Text = ItemData.NameFor(id, data.Class) })
		card.level = label(row, { Position = UDim2.new(0, left, 1, -25), Size = px(50, 18), TextSize = 14, TextColor3 = C.Muted, TextXAlignment = LEFT, TextWrapped = false, ZIndex = 4 })
	end
	-- "+3" on a small seal
	card.seal = frame(row, { AnchorPoint = v2(1, chip and 0 or 1), Position = chip and UDim2.new(1, 0, 0, 0) or UDim2.new(1, -7, 1, -6), Size = px((chip or low) and 34 or 38, chip and 23 or 24), BackgroundColor3 = C.Ember, Visible = false, ZIndex = 5 }, 4)
	Kit.skin(card.seal, "button", 2, true, 0.45)
	card.refine = label(card.seal, { Display = true, Size = scaled(1, 1), TextSize = 18, TextWrapped = false, ZIndex = 2 })
	if inHand() == id then
		local mark
		if chip then
			mark = Kit.picture(row, "glint", { Position = px(1, 1), Size = px(22, 22), ImageColor3 = COIN, ZIndex = 5 })
		else
			mark = label(row, { Position = UDim2.new(0, side + 14 + (low and 41 or 48), 1, -25), Size = px(84, 18), TextSize = 12, TextColor3 = C.Gold, TextXAlignment = LEFT, TextWrapped = false, ZIndex = 4, Text = low and "EM USO" or "EQUIPADA" })
		end
		mark.Name = "InHand"
	end
	row.Activated:Connect(function()
		choose(id)
	end)
	return card
end

local function drawList()
	local ids = owned()
	local signature = data.Class .. "/" .. table.concat(ids, ",") .. "/" .. tostring(inHand())
	if ui.listKey ~= signature then
		ui.listKey = signature
		for _, card in pairs(ui.cards or {}) do
			card.row:Destroy()
		end
		ui.cards = {}
		for order, id in ipairs(ids) do
			ui.cards[id] = newCard(id, order)
		end
	end
	for id, card in pairs(ui.cards) do
		local refine, on = WeaponPower.Refine(data, id), id == selected
		card.level.Text = "Nv. " .. WeaponPower.Level(data, id)
		card.seal.Visible = refine > 0
		card.refine.Text = "+" .. refine
		card.lit.Visible = on
		card.row.BackgroundColor3 = on and card.color:Lerp(WHITE, 0.35) or card.color:Lerp(C.Night, 0.25)
	end
end

---------------------------------------------------------------- the anvil
local function newStage(window, x, y, w, h)
	local panel = frame(window, { Position = px(x, y), Size = px(w, h), BackgroundColor3 = C.Gold }, 8)
	Kit.skin(panel, "plaque", 5, true)
	local clip = make("Frame", panel, { Position = px(8, 7), Size = UDim2.new(1, -16, 1, -14), BackgroundTransparency = 1, ClipsDescendants = true })
	local cw, ch = w - 16, h - 14
	local ground = make("Frame", clip, { Size = scaled(1, 1), BackgroundTransparency = 1 }) -- shakes under the hammer
	local short = ch < 230
	local cx, cy = cw / 2, ch * (short and 0.46 or 0.45)
	local stage = { panel = panel, clip = clip, ground = ground, w = cw, h = ch, x = cx, y = cy, shake = 0, lean = cw > ch * 1.25 and 62 or cw > ch * 1.05 and 52 or 34 }

	stage.rays = rays(ground, math.max(cw, ch) * 1.5, C.Ember, 0.6, px(cx, cy))
	-- the heat of the coals climbs the wall
	stage.heat = make("Frame", ground, { AnchorPoint = v2(0, 1), Position = scaled(0, 1), Size = scaled(1, 0.62), BackgroundColor3 = C.Ember, ZIndex = 2 })
	make("UIGradient", stage.heat, { Rotation = 90, Transparency = NumberSequence.new(1, 0.28) })
	stage.fire = Kit.picture(ground, "fire", { AnchorPoint = MIDDLE, Position = px(cx, cy), Size = px(ch * 0.98, ch * 0.98), Visible = false, ZIndex = 2 })
	spin(stage.fire, -14)
	stage.burst = Kit.picture(ground, "burst", { AnchorPoint = MIDDLE, Position = px(cx, cy), Size = px(ch * 0.7, ch * 0.7), Visible = false, ZIndex = 2 })

	local foot = short and math.min(44, ch * 0.3) or 74
	painting(ground, "coals", 384, 84, drawCoals, { AnchorPoint = v2(0.5, 1), Position = px(cx, ch + 10), Size = px(math.max(cw + 20, foot * 4.4), foot * 1.1), ZIndex = 3 })
	local anvil = math.min(cw * 0.74, ch * 1.1, short and 190 or 270)
	painting(ground, "anvil", 320, 132, drawAnvil, { AnchorPoint = v2(0.5, 1), Position = px(cx, ch - foot * 0.36), Size = px(anvil, anvil * 0.4125), ZIndex = 4 })
	local front = Kit.picture(ground, "glint", { AnchorPoint = MIDDLE, Position = px(cx, ch - foot * 0.36 - anvil * 0.38), Size = px(anvil * 0.8, 26), ImageColor3 = rgb(255, 210, 120), ImageTransparency = 0.25, ZIndex = 5 })
	stage.glow = front

	stage.embers = {}
	for i = 1, short and 7 or 12 do
		local ember = frame(ground, { AnchorPoint = MIDDLE, Size = px(4, 4), Rotation = 45, BackgroundColor3 = i % 3 == 0 and rgb(255, 226, 130) or C.Ember, ZIndex = i % 2 == 0 and 5 or 7 }, 1)
		stage.embers[i] = { ember, i * 0.618 % 1, rng:NextNumber(0.24, 0.5), rng:NextNumber(3, 6) }
	end
	stage.twinkles = {}
	for i = 1, 9 do
		stage.twinkles[i] = Kit.picture(ground, "glint", { AnchorPoint = MIDDLE, Position = px(cx + math.sin(i * 2.4) * cw * (0.2 + i % 3 * 0.1), cy + math.cos(i * 2.4) * ch * (0.2 + i % 2 * 0.12)), Size = px(8, 8), Visible = false, ZIndex = 7 })
	end
	stage.holder = make("Frame", ground, { AnchorPoint = MIDDLE, Position = px(cx, cy), Size = px(cw * 1.02, ch * (short and 1.12 or 0.84)), BackgroundTransparency = 1, ZIndex = 6 })
	stage.pop = make("UIScale", stage.holder)

	local high = short and 38 or 50
	local plate = make("Frame", panel, { Position = px(-6, short and -9 or -12), Size = px(w + 12, high), BackgroundTransparency = 1, ZIndex = 6 })
	Kit.picture(plate, "brush")
	stage.title = label(plate, { Display = true, Position = px(20, 0), Size = px(w - 28, high - 1), TextSize = short and 19 or 24, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2 })
	-- the small cards of an upright phone have no room for the word
	stage.inHand = label(panel, { Position = px(18, high - 12), Size = px(120, 18), TextSize = 13, TextColor3 = C.Gold, TextXAlignment = LEFT, TextWrapped = false, Visible = false, ZIndex = 6, Text = "EQUIPADA" })
	ui.stage = stage
end

-- The light behind the weapon grows at +4, +7 and +10, as it does in the hero's hands.
local function dress()
	local stage, refine = ui.stage, WeaponPower.Refine(data, selected)
	local grade = refine >= 10 and 3 or refine >= 7 and 2 or refine >= 4 and 1 or 0
	local light = lightOf(selected)
	stage.panel.BackgroundColor3 = rarityOf(selected)
	stage.rays.ImageColor3, stage.rays.ImageTransparency = light, 0.66 - grade * 0.12
	stage.burst.Visible, stage.burst.ImageColor3 = grade >= 1, light:Lerp(C.Night, 0.52 - grade * 0.12)
	stage.fire.Visible = grade >= 2
	stage.fire.ImageTransparency = grade == 2 and 0.45 or 0
	for i, glint in ipairs(stage.twinkles) do
		glint.Visible = i <= grade * 3
		glint.ImageColor3 = i % 2 == 0 and WHITE or light:Lerp(WHITE, 0.4)
	end
	stage.title.Text = WeaponPower.Title(data, selected)
	stage.title.TextColor3 = rarityOf(selected):Lerp(WHITE, 0.4)
	stage.inHand.Visible = ui.shape == "tall" and inHand() == selected
	if stage.shown ~= selected then
		stage.shown = selected
		stage.holder:ClearAllChildren()
		stage.pop = make("UIScale", stage.holder, { Scale = 0.7 })
		tween(stage.pop, 0.35, { Scale = 1 }, BACK)
		local _, view = HeroArt.turn(26, HeroArt.weapon(stage.holder, data.Class, selected, stage.lean))
		stage.view = view
	end
end

-- The hammer falls `count` times. Returns the seconds until its last blow.
local SWING, PAUSE = 0.1, 0.24
local function hammer(count, strong)
	local stage = ui.stage
	local size = math.clamp(stage.h * 0.46, 92, 168)
	local hand = make("Frame", stage.ground, { AnchorPoint = MIDDLE, Position = px(stage.x + size * 0.82, stage.y - size * 0.06), Size = px(2, 2), Rotation = 34, BackgroundTransparency = 1, ZIndex = 10 })
	Kit.picture(hand, "smith/hammer", { AnchorPoint = v2(0.5, 1), Position = scaled(0.5, 0.5), Size = px(size, size) })
	task.spawn(function()
		for blow = 1, count do
			tween(hand, SWING, { Rotation = -84 }, LINEAR)
			task.wait(SWING)
			if not stage.ground.Parent then
				return
			end
			local last = blow == count
			local power = strong and (last and 1.5 or 1) or 0.8
			sparks(stage.ground, stage.x, stage.y, math.floor(12 * power), stage.h * 0.42 * power)
			shock(stage.ground, px(stage.x, stage.y), last and WHITE or rgb(255, 200, 90), stage.h * 0.62 * power)
			local flash = Kit.picture(stage.ground, "glint", { AnchorPoint = MIDDLE, Position = px(stage.x, stage.y), Size = px(stage.h * 0.9 * power, stage.h * 0.9 * power), Rotation = blow * 24, ZIndex = 9 })
			tween(flash, 0.26, { Size = px(20, 20), ImageTransparency = 0.6, Rotation = blow * 24 + 50 })
			vanish(flash, 0.27)
			stage.shake = 7 * power
			stage.pop.Scale = 0.9
			tween(stage.pop, 0.24, { Scale = 1 }, BACK)
			if stage.view and stage.view.Parent then -- the steel glows and cools down
				stage.view.Ambient, stage.view.LightColor, stage.view.ImageColor3 = WHITE, WHITE, rgb(255, 176, 96)
				tween(stage.view, 0.5, { Ambient = rgb(176, 164, 178), LightColor = rgb(255, 245, 225), ImageColor3 = WHITE })
			end
			tween(hand, PAUSE - SWING, { Rotation = 30 })
			task.wait(PAUSE - SWING)
		end
		hand:Destroy()
	end)
	return SWING + (count - 1) * PAUSE
end

-- words rising from the weapon
local function rise(text, color, order)
	local stage = ui.stage
	local words = label(stage.ground, { Display = true, AnchorPoint = MIDDLE, Position = px(stage.x, stage.y + stage.h * 0.08 - order * 30), Size = px(stage.w, 40), TextSize = stage.h < 230 and 27 or 36, TextColor3 = color, TextWrapped = false, ZIndex = 11, Text = text })
	local pop = make("UIScale", words, { Scale = 0.4 })
	tween(pop, 0.2, { Scale = 1 }, BACK)
	tween(words, 1.1, { Position = px(stage.x, stage.y - stage.h * 0.1 - order * (stage.h < 230 and 27 or 34)) })
	task.delay(0.85, function()
		if words.Parent then
			tween(words, 0.3, { TextTransparency = 1 })
			tween(words:FindFirstChildOfClass("UIStroke"), 0.3, { Transparency = 1 })
		end
		task.wait(0.32)
		words:Destroy()
	end)
end

---------------------------------------------------------------- under the anvil: level bar or runes
local function newFoot(window, x, y, w, h)
	local level = frame(window, { Position = px(x, y), Size = px(w, h), BackgroundColor3 = C.Gold }, 6)
	Kit.skin(level, "strip", 3, true, h < 50 and 0.6 or 0.8)
	local text = math.min(27, h * 0.44)
	local words = label(level, { Display = true, Position = px(18, 4), Size = px(w * 0.6, h * 0.5), TextSize = text, TextXAlignment = LEFT, TextWrapped = false, ZIndex = 2 })
	local cap = label(level, { Position = px(w - 156, 4), Size = px(138, h * 0.5), TextSize = 14, TextColor3 = C.Muted, TextXAlignment = RIGHT, TextWrapped = false, ZIndex = 2 })
	local _, fill = Kit.bar(level, { Position = px(16, h * 0.58), Size = px(w - 32, h * 0.28), ZIndex = 2 }, C.Ember)
	ui.levelFoot = { frame = level, cap = cap, fill = fill, set = counter(words, function(value)
		return "NÍVEL " .. value
	end) }

	-- ten slots; the three where the glow grows are cut stones, a little larger
	local runes = frame(window, { Position = px(x, y), Size = px(w, h), BackgroundColor3 = C.Ember }, 6)
	Kit.skin(runes, "strip", 3, true, h < 50 and 0.6 or 0.8)
	local step = (w - 20) / WeaponPower.MaxRefine
	ui.runes = { frame = runes }
	for i = 1, WeaponPower.MaxRefine do
		local jewel = AWAKENS[i] ~= nil
		local size = math.min(step * (jewel and 1.2 or 1), h * (jewel and 0.84 or 0.7))
		local slot = make("Frame", runes, { AnchorPoint = MIDDLE, Position = px(10 + step * (i - 0.5), h / 2), Size = px(size, size), BackgroundTransparency = 1, ZIndex = jewel and 3 or 2 })
		local glow = Kit.picture(slot, "burst", { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = scaled(1.5, 1.5), ImageColor3 = C.Ember })
		local stone = Kit.picture(slot, jewel and "smith/jewel" or "smith/stone", { ZIndex = 2 })
		local glyph = Kit.picture(slot, "smith/glyph" .. i, { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = scaled(0.8, 0.8), ZIndex = 3 })
		ui.runes[i] = { slot = slot, glow = glow, stone = stone, glyph = glyph, jewel = jewel, pop = make("UIScale", slot), size = size }
	end
end

local function drawRunes(refine)
	for i, rune in ipairs(ui.runes) do
		local lit = i <= refine
		rune.lit = lit
		rune.glow.Visible = lit
		rune.next = i == refine + 1
		rune.stone.ImageColor3 = lit and (rune.jewel and rgb(255, 236, 150) or rgb(255, 170, 56)) or rune.next and rgb(222, 168, 124) or rgb(140, 124, 130)
		rune.glyph.ImageColor3 = lit and rgb(255, 250, 220) or rune.next and rgb(224, 150, 96) or rgb(112, 96, 104)
		rune.glyph.ImageTransparency = 0
	end
end

local function ignite(index)
	local rune = ui.runes[index]
	if not rune then
		return
	end
	rune.slot.ZIndex = 5
	rune.pop.Scale = 2.4
	tween(rune.pop, 0.5, { Scale = 1 }, BACK)
	shock(rune.slot, scaled(0.5, 0.5), WHITE, rune.size * 3, 0, 5)
	shock(rune.slot, scaled(0.5, 0.5), C.Ember, rune.size * 4.2, 0.08, 4)
	for n = 1, 8 do
		local angle = n / 8 * math.pi * 2
		local spark = Kit.picture(rune.slot, "glint", { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = px(30, 30), ImageColor3 = n % 2 == 0 and WHITE or COIN, ZIndex = 6 })
		tween(spark, 0.55, { Position = UDim2.new(0.5, math.cos(angle) * 62, 0.5, math.sin(angle) * 46), Size = px(4, 4), Rotation = 140 })
		vanish(spark, 0.56)
	end
	task.delay(0.5, function()
		rune.slot.ZIndex = rune.jewel and 3 or 2
	end)
end

---------------------------------------------------------------- the right side
local request, show

-- Big message in place of the buttons: the cap, or the end of the road.
local function newWall(page, y, w, h, icon, onClick)
	local wall = frame(page, { Position = px(0, y), Size = px(w, h), BackgroundColor3 = C.Ember, Visible = false }, 8)
	Kit.skin(wall, "plaque", 3, true, h < 140 and 0.6 or 0.9)
	local side = math.min(h * (onClick and 0.42 or 0.6), 78)
	local emblem = make("Frame", wall, { AnchorPoint = v2(0, 0.5), Position = px(18, onClick and h * 0.31 or h / 2), Size = px(side, side), BackgroundTransparency = 1, ZIndex = 2 })
	Kit.picture(emblem, "burst", { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = scaled(1.35, 1.35), ImageColor3 = rgb(150, 56, 20) })
	Kit.picture(emblem, icon, { ZIndex = 2 })
	local left, room = side + 32, onClick and h * 0.6 or h
	local title = label(wall, { Display = true, Position = px(left, room * 0.1), Size = px(w - left - 12, room * 0.42), TextSize = h < 140 and 21 or 26, TextColor3 = C.Gold, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Bottom, ZIndex = 2 })
	local text = label(wall, { Position = px(left, room * 0.54), Size = px(w - left - 14, room * 0.42), TextSize = h < 140 and 14 or 15, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 2 })
	if onClick then
		button(wall, { AnchorPoint = v2(0.5, 1), Position = px(w / 2, h - 10), Size = px(w - 32, math.max(44, h * 0.32)), BackgroundColor3 = C.Green, TextSize = h < 140 and 23 or 28, Text = "IR PARA O REFINO", ZIndex = 2 }, onClick)
	end
	return { frame = wall, title = title, text = text }
end

local function newLevelPage(window, x, y, w, h)
	local page = make("Frame", window, { Position = px(x, y), Size = px(w, h), BackgroundTransparency = 1 })
	local small = h < 340
	local first, second = small and 62 or 90, small and 54 or 74
	local gap = small and 6 or 9
	local bottom = first + second + gap
	local rowHigh = math.min(92, (h - bottom - gap * 3) / 3)
	local level = fact(page, 0, 0, w, rowHigh, "row", rowHigh >= 58 and "Nível da arma" or "Nível", whole)
	Kit.picture(level.icon, "smith/level")
	local damage = fact(page, 0, rowHigh + gap, w, rowHigh, "row", rowHigh >= 58 and "Dano da arma" or "Dano", whole)
	Kit.icon(damage.icon, "Item", "Weapons")
	local skill = fact(page, 0, (rowHigh + gap) * 2, w, rowHigh, "row", rowHigh >= 58 and "Força das habilidades" or "Habilidades", percent)

	local top = h - bottom
	local buttons = make("Frame", page, { Position = px(0, top), Size = px(w, bottom), BackgroundTransparency = 1 })
	local half = (w - gap) / 2
	local one = priced(buttons, { Position = px(0, 0), Size = px(w, first), TextSize = small and 28 or 38 }, function()
		request("Level", 1)
	end)
	local ten = priced(buttons, { Position = px(0, first + gap), Size = px(half, second), TextSize = small and 23 or 28 }, function()
		request("Level", 10)
	end)
	local most = priced(buttons, { Position = px(half + gap, first + gap), Size = px(half, second), TextSize = small and 23 or 28 }, function()
		request("Level", "max")
	end)
	one.object.Name, ten.object.Name, most.object.Name = "One", "Ten", "Most"
	local wall = newWall(page, top, w, bottom, "smith/refine", function()
		show("Refine")
	end)
	local peak = newWall(page, top, w, bottom, "smith/level")
	peak.title.Text, peak.text.Text = "NÍVEL MÁXIMO!", "Esta arma chegou ao último nível."
	ui.levelPage = { frame = page, level = level, damage = damage, skill = skill, buttons = buttons, one = one, ten = ten, most = most, wall = wall, peak = peak }
end

-- One material: picture, name, where it comes from, owned / needed.
local function newMaterial(page, id, w)
	local item = ItemData.Materials[id]
	local row = frame(page, { Size = px(w, 40), BackgroundColor3 = ItemData.Rarity[item.Rarity].Color, Visible = false }, 6)
	Kit.skin(row, "strip", 2, true, 0.6)
	local icon = Kit.icon(row, id, "Prize", { AnchorPoint = MIDDLE, ZIndex = 2 })
	local name = label(row, { TextXAlignment = LEFT, TextWrapped = false, ZIndex = 2, Text = item.DisplayName })
	local where = label(row, { TextColor3 = C.Muted, TextXAlignment = LEFT, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2 })
	local count = label(row, { Display = true, TextXAlignment = RIGHT, TextWrapped = false, ZIndex = 2 })
	return {
		row = row,
		set = function(y, h, have, need)
			local line, low = h < 36, h < 44 -- everything on one line; small letters
			local side = math.min(40, h - 6)
			row.Position, row.Size, row.Visible = px(0, y), px(w, h), true
			icon.Position, icon.Size = px(12 + side / 2, h / 2), px(side, side)
			local left = side + 20
			name.TextSize, where.TextSize, count.TextSize = low and 13 or 15, low and 12 or 13, low and 19 or 25
			name.Position, name.Size = px(left, line and 0 or h / 2 - (low and 17 or 19)), px(line and 124 or w - left - 88, line and h or 20)
			where.Position, where.Size = px(line and left + 126 or left, line and 0 or h / 2 + (low and -1 or 1)), px(line and w - left - 126 - 56 or w - left - 88, line and h or 17)
			where.Text = line and sources[id][1] or table.concat(sources[id], ", ")
			count.Position, count.Size = px(w - 92, 0), px(78, h)
			count.Text = have .. "/" .. need
			count.TextColor3 = have >= need and GAIN or WARN
		end,
	}
end

local function newRefinePage(window, x, y, w, h)
	local page = make("Frame", window, { Position = px(x, y), Size = px(w, h), BackgroundTransparency = 1, Visible = false })
	local small = h < 400
	local gap = small and 5 or 6
	local cards, top = {}, nil
	local captions = { "Dano", "Habilidades", "Limite de nível" }
	if small then
		local wide = (w - gap * 2) / 3
		for i, caption in ipairs(captions) do
			cards[i] = fact(page, (i - 1) * (wide + gap), 0, wide, 52, "tile", i == 3 and "Nível máx." or caption, i == 2 and percent or whole)
		end
		top = 52 + gap
	else
		for i, caption in ipairs(captions) do
			cards[i] = fact(page, 0, (i - 1) * (44 + 4), w, 44, "row", caption, i == 2 and percent or whole)
		end
		Kit.icon(cards[1].icon, "Item", "Weapons")
		Kit.picture(cards[3].icon, "smith/level")
		top = 48 * 3 + 4
	end
	local foot = small and 58 or 82
	local materials = {}
	for _, id in ipairs(MATERIALS) do
		materials[id] = newMaterial(page, id, w)
	end
	-- the next refine where the glow grows
	local promise = frame(page, { Size = px(w, 40), BackgroundColor3 = C.Ember, Visible = false }, 6)
	Kit.skin(promise, "strip", 2, true, 0.6)
	local jewel = Kit.picture(promise, "smith/jewel", { AnchorPoint = MIDDLE, ImageColor3 = rgb(255, 214, 110), ZIndex = 2 })
	Kit.picture(jewel, "glint", { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = scaled(0.7, 0.7) })
	local words = label(promise, { TextColor3 = COIN, TextXAlignment = LEFT, ZIndex = 2 })

	local action = priced(page, { Position = px(0, h - foot), Size = px(w, foot), TextSize = small and 27 or 38 }, function()
		request("Refine")
	end)
	action.object.Name = "RefineNow"
	local peak = newWall(page, top, w, h - top, "smith/refine")
	peak.title.Text, peak.text.Text = "REFINO MÁXIMO!", "Esta arma não pode ficar mais perfeita. Mestre Brasa está orgulhoso."
	ui.refinePage = { frame = page, cards = cards, materials = materials, promise = promise, jewel = jewel, words = words, action = action, peak = peak, top = top, room = h - top - foot - gap, gap = gap, w = w }
end

---------------------------------------------------------------- showing the save
local TABS = { { "Level", "MELHORAR", "smith/level" }, { "Refine", "REFINAR", "smith/refine" }, { "Forge", "FORJAR", "smith/hammer" } }

local function lacking(refine)
	local gold, materials = WeaponPower.RefineCost(selected, refine + 1)
	for _, id in ipairs(MATERIALS) do
		local need, have = materials[id] or 0, data.Materials and data.Materials[id] or 0
		if have < need then
			return string.format("Falta %s: %d", ItemData.Materials[id].DisplayName, need - have)
		end
	end
	return data.Gold < gold and "Faltam " .. dots(gold - data.Gold) .. " de ouro" or nil
end

local function drawLevelPage(level, refine, cap, animate)
	local page = ui.levelPage
	local more = level < cap
	page.level.set(level, more and level + 1 or nil, animate)
	page.damage.set(WeaponPower.DamageAt(selected, level, refine), more and WeaponPower.DamageAt(selected, level + 1, refine) or nil, animate)
	page.skill.set(math.floor(WeaponPower.SkillScaleAt(level, refine) * 100 + 0.5), more and math.floor(WeaponPower.SkillScaleAt(level + 1, refine) * 100 + 0.5) or nil, animate)
	local peak = not more and refine >= WeaponPower.MaxRefine
	page.buttons.Visible, page.wall.frame.Visible, page.peak.frame.Visible = more, not more and not peak, peak
	if not more then
		page.wall.title.Text = "LIMITE DE NÍVEL: " .. cap
		page.wall.text.Text = "Refine a arma para liberar mais níveis."
		return
	end
	local locked = ui.locked
	local _, price = plan(selected, 1)
	local ready = data.Gold >= price
	page.one.set("+1 NÍVEL", price, ready and C.Green or C.Red)
	local tens, tensPrice = plan(selected, 10, not ready)
	page.ten.set("+" .. tens, tensPrice, locked and C.Disabled or ready and C.Blue or C.Red)
	local _, allPrice = plan(selected, math.huge, not ready)
	page.most.set("MÁXIMO", allPrice, locked and C.Disabled or ready and C.Ember or C.Red)
end

local function drawRefinePage(level, refine, cap, animate)
	local page = ui.refinePage
	local goal = refine < WeaponPower.MaxRefine and refine + 1 or nil
	page.cards[1].set(WeaponPower.DamageAt(selected, level, refine), goal and WeaponPower.DamageAt(selected, level, goal), animate)
	page.cards[2].set(math.floor(WeaponPower.SkillScaleAt(level, refine) * 100 + 0.5), goal and math.floor(WeaponPower.SkillScaleAt(level, goal) * 100 + 0.5), animate)
	page.cards[3].set(cap, goal and WeaponPower.Cap(goal), animate)
	for _, material in pairs(page.materials) do
		material.row.Visible = false
	end
	page.promise.Visible, page.action.object.Visible, page.peak.frame.Visible = false, goal ~= nil, goal == nil
	if not goal then
		return
	end
	local gold, needs = WeaponPower.RefineCost(selected, goal)
	local list = {}
	for _, id in ipairs(MATERIALS) do
		if needs[id] then
			table.insert(list, id)
		end
	end
	local rows = math.min(#list + 1, 4) -- the promise of the next glow takes the last one
	local high = math.min(88, (page.room - (rows - 1) * 4) / rows)
	for i, id in ipairs(list) do
		page.materials[id].set(page.top + (i - 1) * (high + 4), high, data.Materials and data.Materials[id] or 0, needs[id])
	end
	if #list < 4 then
		local milestone = goal
		while not AWAKENS[milestone] do
			milestone += 1
		end
		local side = math.min(high - 6, 46)
		page.promise.Position, page.promise.Size, page.promise.Visible = px(0, page.top + #list * (high + 4)), px(page.w, high), true
		page.jewel.Position, page.jewel.Size = px(12 + side / 2, high / 2), px(side, side)
		page.words.Position, page.words.Size = px(side + 22, 0), px(page.w - side - 36, high)
		page.words.TextSize = high < 44 and 14 or 15
		page.words.Text = milestone == goal and "Este refino desperta um brilho novo na arma!" or "No +" .. milestone .. " a arma desperta um brilho novo."
	end
	page.action.set(ui.locked and "FORJANDO..." or "REFINAR +" .. goal, gold, ui.locked and C.Disabled or lacking(refine) and C.Red or C.Green)
end

local function refresh(animate)
	if not root or not ui.stage then
		return
	end
	local level, refine = WeaponPower.Level(data, selected), WeaponPower.Refine(data, selected)
	local cap = WeaponPower.Cap(refine)
	known[selected] = { level, refine }
	ui.setGold(data.Gold, animate)
	drawList()
	dress()
	ui.levelFoot.set(level, animate)
	ui.levelFoot.cap.Text = "limite " .. cap
	tween(ui.levelFoot.fill, animate and 0.4 or 0.01, { Size = scaled(math.max(0.03, level / cap), 1) })
	ui.levelFoot.fill.BackgroundColor3 = level >= cap and C.Gold or C.Ember
	drawRunes(refine)
	drawLevelPage(level, refine, cap, animate)
	drawRefinePage(level, refine, cap, animate)

	local skill = WeaponSkills.On(data, selected)
	if skill and ui.skill ~= skill then -- the skill he strengthens, with its own picture
		ui.skill = skill
		for _, card in ipairs({ ui.levelPage.skill, ui.refinePage.cards[2] }) do
			if card.icon then
				card.icon:ClearAllChildren()
				SkillCard.icon(card.icon, skill)
			end
		end
	end

	local refining = tab == "Refine"
	ui.levelPage.frame.Visible, ui.refinePage.frame.Visible = not refining, refining
	ui.levelFoot.frame.Visible, ui.runes.frame.Visible = not refining, refining
	for id, piece in pairs(ui.tabs) do
		piece.BackgroundColor3 = id == tab and C.Ember or rgb(92, 74, 74)
	end
end

function choose(id)
	if selected ~= id and not asked then
		selected = id
		waiting = 0
		refresh(false)
	end
end

-- A refusal of the window itself, on a red strip over its foot.
local function notice(text)
	if ui.notice then
		ui.notice:Destroy()
	end
	local strip = frame(ui.window, { AnchorPoint = MIDDLE, Position = ui.noticeAt, Size = px(330, 46), BackgroundColor3 = C.Red, ZIndex = 30 }, 6)
	Kit.skin(strip, "strip", 3, true, 0.7)
	label(strip, { Position = px(14, 0), Size = UDim2.new(1, -28, 1, 0), TextSize = 15, ZIndex = 2, Text = text })
	tween(make("UIScale", strip, { Scale = 0.6 }), 0.22, { Scale = 1 }, BACK)
	ui.notice = strip
	task.delay(2.2, function()
		strip:Destroy()
	end)
end

---------------------------------------------------------------- +4, +7 and +10
local function celebrate(refine)
	local screen = gui.AbsoluteSize
	local fit = math.min(1.1, screen.X / 620, screen.Y / 560)
	local light = lightOf(selected)
	local mine = make("TextButton", root, { Size = scaled(1, 1), BackgroundColor3 = C.Night, BackgroundTransparency = 1, AutoButtonColor = false, Text = "", ZIndex = 40 })
	tween(mine, 0.2, { BackgroundTransparency = 0.12 })
	local board = make("Frame", mine, { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = px(600, 540), BackgroundTransparency = 1 })
	make("UIScale", board, { Scale = fit })
	local centre = px(300, 235)
	rays(board, math.max(screen.X, screen.Y) / fit * 1.6, light, 0.4, centre)
	local flare = make("Frame", board, { AnchorPoint = MIDDLE, Position = centre, Size = px(430, 430), BackgroundTransparency = 1, ZIndex = 2 })
	local flareScale = make("UIScale", flare, { Scale = 0.2 })
	if refine >= 7 then
		local fire = Kit.picture(flare, "fire", { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = scaled(1.32, 1.32) })
		spin(fire, -24)
	end
	Kit.picture(flare, "burst", { ImageColor3 = light:Lerp(INK, 0.25), ZIndex = 2 })
	tween(flareScale, 0.45, { Scale = 1 }, BACK)
	local holder = make("Frame", board, { AnchorPoint = MIDDLE, Position = centre, Size = px(560, 430), BackgroundTransparency = 1, ZIndex = 4 })
	local pop = make("UIScale", holder, { Scale = 1.7 })
	tween(pop, 0.5, { Scale = 1 }, BACK)
	HeroArt.turn(30, HeroArt.weapon(holder, data.Class, selected, 48))

	local banner = make("Frame", board, { AnchorPoint = MIDDLE, Position = px(300, 440), Size = px(560, 104), BackgroundTransparency = 1, ZIndex = 6 })
	Kit.picture(banner, "brush")
	local words = label(banner, { Display = true, Size = scaled(1, 1), TextSize = 56, TextWrapped = false, ZIndex = 2, Text = refine >= WeaponPower.MaxRefine and "REFINO MÁXIMO!" or "REFINO +" .. refine .. "!" })
	Kit.gradient(words, WHITE, C.Gold)
	tween(make("UIScale", banner, { Scale = 0.3 }), 0.35, { Scale = 1 }, BACK)
	label(board, { Display = true, Position = px(20, 494), Size = px(560, 36), TextSize = 27, TextColor3 = COIN, ZIndex = 6, Text = AWAKENS[refine] })

	shock(board, centre, WHITE, 900)
	shock(board, centre, light, 1200, 0.12)
	for n = 1, 14 + refine * 2 do
		local angle = n * 2.4
		local far = rng:NextInteger(190, 420)
		local glint = Kit.picture(board, "glint", { AnchorPoint = MIDDLE, Position = centre, Size = px(rng:NextInteger(26, 64), rng:NextInteger(26, 64)), ImageColor3 = n % 3 == 0 and WHITE or n % 3 == 1 and COIN or light:Lerp(WHITE, 0.3), ZIndex = 5 })
		tween(glint, rng:NextNumber(0.4, 0.8), { Position = px(300 + math.cos(angle) * far, 235 + math.sin(angle) * far * 0.8), Rotation = rng:NextInteger(-160, 160) }).Completed:Connect(function()
			tween(glint, rng:NextNumber(1, 1.8), { Position = px(300 + math.cos(angle) * far * 1.15, 300 + math.sin(angle) * far * 0.8), Size = px(2, 2) }, Enum.EasingStyle.Sine)
		end)
	end
	local function away()
		if mine.Parent then
			mine:Destroy()
		end
	end
	mine.Activated:Connect(away)
	task.delay(3.4, away)
end

---------------------------------------------------------------- asking the server
-- What a new save says about the weapon on the anvil, once the hammer has done its part.
local function reveal(level, refine)
	local before = known[selected]
	local job = asked
	asked = nil
	if ui then
		ui.locked = false
	end
	local from, wasRefine = before[1], before[2]
	local gain = WeaponPower.DamageAt(selected, level, refine) - WeaponPower.DamageAt(selected, from, wasRefine)
	refresh(true)
	if refine > wasRefine then
		ignite(refine)
		if AWAKENS[refine] then
			celebrate(refine)
		else
			rise("+" .. refine .. "!", COIN, 1)
			rise("+" .. gain .. " DANO", GAIN, 0)
		end
	elseif level > from then
		rise("NÍVEL " .. level .. "!", COIN, 1)
		rise("+" .. gain .. " DANO", GAIN, 0)
	end
	if waiting > 0 and job and job.kind == "Level" then
		waiting -= 1
		request("Level", 1)
	end
end

local function send(kind, times)
	local job = { id = selected, kind = kind }
	asked = job
	local strong = kind == "Refine" or times > 1
	job.reveal = os.clock() + hammer(kind == "Refine" and 3 or strong and 2 or 1, strong)
	if kind == "Refine" then
		Remotes.Get("RequestRefineWeapon"):FireServer(selected)
	else
		Remotes.Get("RequestLevelWeapon"):FireServer(selected, times)
	end
	-- the buttons turn grey only when the answer takes its time
	task.delay(strong and 0 or 0.3, function()
		if asked == job and ui then
			ui.locked = true
			refresh(false)
		end
	end)
	task.delay(PATIENCE, function()
		if asked == job then
			asked, waiting = nil, 0
			if ui then
				ui.locked = false
				refresh(false)
				notice("O ferreiro não respondeu. Tente de novo.")
			end
		end
	end)
end

function request(kind, times)
	if asked then
		if kind == "Level" and times == 1 and asked.kind == "Level" then
			waiting = math.min(waiting + 1, MOST_WAITING)
		end
		return
	end
	local refine = WeaponPower.Refine(data, selected)
	if kind == "Refine" then
		local problem = refine < WeaponPower.MaxRefine and lacking(refine)
		if problem then
			notice(problem)
		elseif refine < WeaponPower.MaxRefine then
			send(kind)
		end
		return
	end
	local count, price = plan(selected, times == "max" and math.huge or times)
	if count == 0 then
		waiting = 0
	elseif data.Gold < price then
		waiting = 0
		notice("Faltam " .. dots(price - data.Gold) .. " de ouro")
	else
		send(kind, count) -- what the button said, even if more gold comes in meanwhile
	end
end

---------------------------------------------------------------- the window
-- `quiet` leaves Kit.Busy alone: another window has just taken the screen.
local function close(quiet)
	if not root then
		return
	end
	root:Destroy()
	root, ui, asked, waiting = nil, nil, nil, 0
	gui.Enabled = true
	if not quiet then
		Kit.Busy = Kit.Trading
	end
end

function show(name)
	if name == "Forge" then
		if Kit.OpenForge then
			close()
			Kit.OpenForge()
		else
			notice("A forja das relíquias está fechada agora.")
		end
	elseif tab ~= name and not asked then
		tab = name
		refresh(false)
	end
end

local function build(animate)
	if root then
		root:Destroy()
	end
	asked, waiting = nil, 0
	root = make("Frame", gui, { Size = scaled(1, 1), BackgroundColor3 = C.Night, BackgroundTransparency = 0.45, Active = true })
	local screen = gui.AbsoluteSize
	local shape = screen.Y > screen.X and "tall" or screen.Y < 440 and "low" or "wide"
	local wide, high, fit
	if shape == "tall" then
		wide = 376
		fit = math.min(1.5, (screen.X - 14) / wide)
		high = math.clamp((screen.Y - 26) / fit, 600, 780)
		fit = math.min(fit, (screen.Y - 20) / high)
	elseif shape == "low" then
		wide = math.clamp(screen.X - 26, 770, 880)
		fit = math.min(1, (screen.X - 26) / wide)
		high = (screen.Y - 16) / fit
	else
		wide = 1010
		fit = math.min(1.15, (screen.X - 50) / wide, math.max(0.82, (screen.Y - 54) / 580))
		high = math.min(580, (screen.Y - 54) / fit)
	end
	local holder = make("Frame", root, { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = px(wide, high), BackgroundTransparency = 1 })
	local scale = make("UIScale", holder, { Scale = fit })
	if animate then
		scale.Scale = fit * 0.7
		tween(scale, 0.28, { Scale = fit }, BACK)
	end
	if shape == "wide" then
		rays(holder, 1500, C.Ember, 0.82)
	end
	local window = frame(holder, { Size = scaled(1, 1), BackgroundColor3 = C.Night, ZIndex = 2 }, 10)
	Kit.stroke(window, C.Gold, 4)
	Kit.skin(window, "panel", shape == "wide" and 28 or 12, false, shape == "wide" and 1 or 0.5)
	ui = { window = window, shape = shape, tabs = {} }

	-- title, gold, tabs, X
	local wideShape, tall = shape == "wide", shape == "tall"
	local title = label(window, { Display = true, Position = px(wideShape and 24 or 18, wideShape and 12 or 7), Size = px(160, wideShape and 42 or 38), TextSize = wideShape and 38 or 27, TextXAlignment = LEFT, TextWrapped = false, Text = "FERREIRO" })
	Kit.gradient(title, WHITE, C.Gold)
	local cross = math.max(wideShape and 54 or 46, 44 / fit)
	button(window, { AnchorPoint = v2(1, 0), Position = px(wide - (wideShape and 12 or 8), wideShape and 10 or 5), Size = px(cross, wideShape and 48 or 42), BackgroundColor3 = C.Red, TextSize = 27, Text = "X", ZIndex = 5 }, function()
		close()
	end)
	local purse = tall and 148 or wide - cross - (wideShape and 158 or 124)
	Kit.icon(window, "Hud", "Coin", { Position = px(purse, wideShape and 19 or 14), Size = px(wideShape and 30 or 24, wideShape and 30 or 24) })
	local gold = label(window, { Display = true, Position = px(purse + (wideShape and 37 or 30), wideShape and 14 or 7), Size = px(100, wideShape and 40 or 38), TextSize = wideShape and 27 or 23, TextColor3 = COIN, TextXAlignment = LEFT, TextWrapped = false })
	ui.setGold = counter(gold, purseText)
	local tabX, tabY, tabWide, tabHigh, tabGap = 190, 11, 152, 46, 10
	if tall then
		tabX, tabY, tabWide, tabHigh, tabGap = 14, 52, (wide - 28 - 12) / 3, 44, 6
	elseif not wideShape then
		tabX, tabY, tabWide, tabHigh, tabGap = 124, 5, math.min(134, (purse - 124 - 26) / 3), 42, 6
	end
	for i, entry in ipairs(TABS) do
		local piece, words = button(window, { Position = px(tabX + (i - 1) * (tabWide + tabGap), tabY), Size = px(tabWide, tabHigh), BackgroundColor3 = C.Disabled, TextSize = wideShape and 24 or 20, Text = entry[2], ZIndex = 3 }, function()
			show(entry[1])
		end)
		piece.Name = "Tab" .. entry[1]
		local side = wideShape and 30 or 24
		Kit.picture(piece, entry[3], { AnchorPoint = v2(0, 0.5), Position = UDim2.new(0, wideShape and 12 or 8, 0.5, 0), Size = px(side, side), ZIndex = 2 })
		words.Position, words.Size = px(side + 10, 0), UDim2.new(1, -side - 16, 1, 0)
		ui.tabs[entry[1]] = piece
	end

	-- list, anvil, facts
	if tall then
		local w = wide - 28
		local short = high < 690 -- small phones: the anvil keeps its room
		local rack, foot = short and 70 or 84, short and 44 or 56
		local page = math.min(290, high * 0.4)
		local top = 104
		local stage = high - top - 12 - rack - foot - page - 16 - 12
		newRack(window, 14, top, w, rack, true)
		newStage(window, 14, top + rack + 16, w, stage)
		newFoot(window, 14, top + rack + 16 + stage + 6, w, foot)
		newLevelPage(window, 14, high - page - 12, w, page)
		newRefinePage(window, 14, high - page - 12, w, page)
		ui.noticeAt = px(wide / 2, high - page - 12)
	else
		local top, edge = wideShape and 78 or 58, wideShape and 20 or 12
		local tallness = high - top - edge
		local listWide, stageWide, gap = wideShape and 268 or 222, wideShape and 340 or wide * 0.27, wideShape and 14 or 10
		local foot = wideShape and 66 or 46
		local left = wideShape and 20 or 14
		newRack(window, left, top, listWide, tallness)
		newStage(window, left + listWide + gap, top, stageWide, tallness - foot - (wideShape and 10 or 6))
		newFoot(window, left + listWide + gap, top + tallness - foot, stageWide, foot)
		local x = left + listWide + stageWide + gap * 2
		newLevelPage(window, x, top, wide - x - left, tallness)
		newRefinePage(window, x, top, wide - x - left, tallness)
		ui.noticeAt = px(x + (wide - x - left) / 2, high - (wideShape and 206 or 146))
	end
	refresh(false)
end

local function open(name)
	local character = player.Character
	local body = character and character:FindFirstChild("HumanoidRootPart")
	if not body or not data or not data.Class or Kit.Trading then
		return
	end
	if name == "Forge" and Kit.OpenForge then
		close()
		Kit.OpenForge()
		return
	end
	local list = owned()
	if #list == 0 then
		return
	end
	Kit.ClosePanel()
	Kit.Busy = true
	openedBy, openedAt = character, body.Position
	tab = name == "Refine" and "Refine" or "Level"
	if root then
		refresh(false)
		return
	end
	selected = list[1]
	build(true)
end

function Kit.OpenBlacksmith(name)
	open(name)
end

---------------------------------------------------------------- events
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "ForgePrompt" then
		task.defer(open, "Level") -- after the other windows have closed
	elseif root then
		-- the windows of the other stations look after Kit.Busy themselves
		close(prompt.Name ~= "PortalPrompt" and prompt.Name ~= "ExitPrompt" and prompt.Name ~= "TradePrompt")
	end
end)

Remotes.Get("UpdateInventory").OnClientEvent:Connect(function(new)
	data = new
	if not root then
		return
	elseif not data.Class then
		close()
		return
	end
	if not data.OwnedWeapons[selected] then -- sold or traded away
		selected = owned()[1]
		asked, waiting, ui.locked = nil, 0, false
		if not selected then
			close()
			return
		end
		refresh(false)
		return
	end
	local before = known[selected]
	local level, refine = WeaponPower.Level(data, selected), WeaponPower.Refine(data, selected)
	if before and (level > before[1] or refine > before[2]) then
		local job, mine = asked, root
		task.delay(job and math.max(0, job.reveal - os.clock()) or 0, function()
			if root == mine and asked == job then
				reveal(WeaponPower.Level(data, selected), WeaponPower.Refine(data, selected))
			end
		end)
	elseif not asked then
		refresh(true)
	end
end)

-- the server refused this order: Main shows its words, the buttons work again
Remotes.Get("Notify").OnClientEvent:Connect(function(_, kind, from)
	if root and asked and kind == "warning" and from == "Blacksmith" then
		asked, waiting, ui.locked = nil, 0, false
		refresh(false)
	end
end)

gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	if root and gui.AbsoluteSize.X > 1 then
		build(false)
	end
end)

RunService.RenderStepped:Connect(function(delta)
	if not root then
		return
	end
	if Kit.Trading then
		close(true)
		return
	end
	-- walked or was taken away, or died
	local character = player.Character
	local body = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character ~= openedBy or not body or (body.Position - openedAt).Magnitude > AWAY or humanoid and humanoid.Health <= 0 then
		close()
		return
	end
	gui.Enabled = not Kit.Showing
	if not Kit.Showing then
		Kit.Busy = true -- another window may have closed behind this one
	end
	local stage, now = ui.stage, os.clock()
	if not stage then
		return
	end
	stage.shake = math.max(0, stage.shake - delta * 26)
	stage.ground.Position = px(math.sin(now * 90) * stage.shake, math.cos(now * 71) * stage.shake)
	local breath = 0.5 + 0.5 * math.sin(now * 2.6)
	stage.heat.BackgroundTransparency = 0.18 + breath * 0.22
	stage.glow.ImageTransparency = 0.2 + breath * 0.4
	for _, ember in ipairs(stage.embers) do -- { frame, phase, speed, size }
		local way = (now * ember[3] + ember[2]) % 1
		local size = ember[4] * (1 - way * 0.7)
		ember[1].Position = px(stage.w * (ember[2] * 1.7 % 1) + math.sin(now * 2 + ember[2] * 20) * 12, stage.h * (0.94 - way * 0.86))
		ember[1].Size = px(size, size)
		ember[1].BackgroundTransparency = math.max(0, way * 1.6 - 0.6)
	end
	for i, glint in ipairs(stage.twinkles) do
		if glint.Visible then
			local size = 10 + 26 * math.max(0, math.sin(now * 3 + i * 1.9))
			glint.Size = px(size, size)
		end
	end
	if ui.runes.frame.Visible then
		for i, rune in ipairs(ui.runes) do
			if rune.lit then
				rune.glow.ImageTransparency = 0.35 + 0.3 * math.sin(now * 3 - i * 0.7)
				rune.glow.Rotation = now * 20 + i * 30
			elseif rune.next then
				rune.glyph.ImageTransparency = 0.25 + 0.25 * math.sin(now * 5)
			end
		end
	end
end)

-- the first save may have come before this script
while not data do
	local ok, result = pcall(function()
		return Remotes.Get("GetPlayerData"):InvokeServer()
	end)
	if data then
		break
	elseif ok and result then
		data = result
	else
		task.wait(1)
	end
end
