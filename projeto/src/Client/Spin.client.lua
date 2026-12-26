-- Prize wheel and summon screens: a prize reel, the skins on offer and the big reveal,
-- where the prize steps out in 3D. Every prize can be touched before it is won: skins open
-- the live Showcase, materials tell what the forge makes of them. The 3D wheel animation is at the end.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = require(Modules:WaitForChild("Remotes"))
local ClassData = require(Modules:WaitForChild("ClassData"))
local ItemData = require(Modules:WaitForChild("ItemData"))
local SpinData = require(Modules:WaitForChild("SpinData"))
local RecipeData = require(Modules:WaitForChild("RecipeData"))
local Kit = require(script.Parent:WaitForChild("HudKit"))
local HeroArt = require(script.Parent:WaitForChild("HeroArt"))
local SkillCard = require(script.Parent:WaitForChild("SkillCard"))
local Showcase = require(script.Parent:WaitForChild("Showcase"))

local player = Players.LocalPlayer
local C = Kit.Colors
local make, frame, label, tween = Kit.make, Kit.frame, Kit.label, Kit.tween
local v2, px, scaled = Vector2.new, UDim2.fromOffset, UDim2.fromScale
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local BACK, LINEAR = Enum.EasingStyle.Back, Enum.EasingStyle.Linear
local MIDDLE = v2(0.5, 0.5)
local VER = Color3.fromRGB(150, 62, 232)
local rng = Random.new()

local gui = make("ScreenGui", nil, {
	Name = "SpinUI",
	ResetOnSpawn = false,
	DisplayOrder = 30,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
gui.Parent = player:WaitForChild("PlayerGui")

-- { colour, light, name, tier 1 to 4 } of each rarity on offer; dimmed gold looks olive,
-- so its light is fire
local RARITY = {}
for tier, rarity in ipairs(SpinData.Rarities) do
	local color = ItemData.Rarity[rarity.Id].Color
	RARITY[rarity.Id] = { color = color, light = rarity.Id == "Legendary" and Color3.fromRGB(255, 122, 24) or color, name = Kit.upper(rarity.Name), tier = tier }
end

local function heroClass()
	local class = player.Character and player.Character:GetAttribute("Class")
	return ClassData[class] and class or "Warrior"
end

local function watch(id)
	Showcase.open({ class = heroClass(), skin = id })
end

-- What the forge makes with a material.
local function uses(id)
	local list = {}
	for _, recipe in ipairs(RecipeData) do
		if recipe.Materials[id] then
			table.insert(list, ItemData.NameFor(recipe.Result, heroClass()) .. " (" .. recipe.Materials[id] .. ")")
		end
	end
	return #list > 0 and "A forja usa em: " .. table.concat(list, ", ") or "Material para a Forja das Relíquias"
end

-- 1.5 -> "1,5%"
local function percent(value)
	return (string.gsub(string.format("%.3g%%", value), "%.", ","))
end

---------------------------------------------------------------- moving light
local function rays(parent, size, color, transparency)
	local image = Kit.picture(parent, "rays", { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = px(size, size), ImageColor3 = color, ImageTransparency = transparency, ZIndex = 0 })
	TweenService:Create(image, TweenInfo.new(36, LINEAR, Enum.EasingDirection.In, -1), { Rotation = 360 }):Play()
	return image
end

-- hard ring running outwards
local function shock(parent, color, size)
	local ring = frame(parent, { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = px(60, 60), BackgroundTransparency = 1, ZIndex = 6 }, "round")
	local line = Kit.stroke(ring, color, 26)
	tween(line, 0.5, { Thickness = 0 })
	tween(ring, 0.5, { Size = px(size, size) }).Completed:Connect(function()
		ring:Destroy()
	end)
end

-- glints and slivers thrown from the middle, falling out of the screen
local function shower(parent, colors, amount)
	for i = 1, amount do
		local color, size = colors[rng:NextInteger(1, #colors)], rng:NextInteger(16, 44)
		local props = { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = px(size, size), ZIndex = 7, Rotation = rng:NextInteger(0, 90) }
		local piece
		if i % 3 == 0 then
			props.Size, props.BackgroundColor3 = px(size * 0.7, size * 0.22), color
			piece = frame(parent, props, 1)
		else
			props.ImageColor3 = color
			piece = Kit.picture(parent, "glint", props)
		end
		local x = rng:NextNumber(-0.1, 1.1)
		tween(piece, rng:NextNumber(0.3, 0.6), { Position = scaled(x, rng:NextNumber(-0.1, 0.6)), Rotation = rng:NextInteger(-200, 200) }).Completed:Connect(function()
			tween(piece, rng:NextNumber(0.9, 1.7), { Position = scaled(x, 1.3), Rotation = rng:NextInteger(-400, 400) }, Enum.EasingStyle.Sine).Completed:Connect(function()
				piece:Destroy()
			end)
		end)
	end
end

---------------------------------------------------------------- the open screen
local overlay
local mode -- "Wheel" or "Gacha"
local busy = false
local freeAt, gold, owned = 0, 0, {}
local marks = {} -- [skin] = "TEM" on its card
local noticeUntil = 0 -- a refusal stays readable until then
local openedAt -- where the player stood when the screen opened
local action, actionText, status
local panelW, panelH = 760, 440 -- of the open screen, see open()

local function close()
	if overlay then
		overlay:Destroy()
		Kit.Busy = false
	end
	overlay, mode, action, actionText, status = nil, nil, nil, nil, nil
	table.clear(marks)
end

local function refreshButton()
	if not mode then
		return
	end
	local text
	local wait = math.ceil(freeAt - os.clock())
	if mode == "Gacha" then
		local have, total = 0, 0
		for id, skin in pairs(ItemData.Skins) do
			if skin.Gacha then
				total += 1
				have += owned[id] and 1 or 0
				if marks[id] then
					marks[id].Visible = owned[id] == true
				end
			end
		end
		actionText.Text = "INVOCAR • " .. SpinData.GachaCost .. " OURO"
		text = string.format("Ouro: %d  •  Coleção: %d/%d", gold, have, total) .. (panelW > 700 and "  •  Repetida devolve parte do ouro" or "")
	elseif wait <= 0 then
		actionText.Text = "GIRAR GRÁTIS!"
		text = "Seu ouro: " .. gold
	else
		actionText.Text = "GIRAR • " .. SpinData.WheelCost .. " OURO"
		text = string.format("Seu ouro: %d   •   Grátis em %02d:%02d", gold, wait // 60, wait % 60)
	end
	if os.clock() >= noticeUntil then
		status.Text, status.TextColor3 = text, C.Muted
	end
end

local function notice(text)
	noticeUntil = os.clock() + 2.5
	status.Text, status.TextColor3 = text, Color3.fromRGB(255, 120, 104)
end

local function fetchState()
	local state = Remotes.Get("GetSpinState"):InvokeServer()
	if state then
		gold, owned = state.Gold, state.Owned or {}
		freeAt = os.clock() + state.FreeIn
		refreshButton()
	end
end

---------------------------------------------------------------- the reveal
-- { rarity, title, name, detail, art = function(holder, ready), buttons = { { text, colour, onClick }, ... },
--   see = function: the demonstration behind "VER AO VIVO" }
-- Built hidden, so the 3D prize is ready in time. Returns appear() and whether it is ready.
local function newReveal(parent, o)
	local screen = gui.AbsoluteSize
	local wide = screen.X > screen.Y
	local width, height = wide and 1030 or 520, wide and 560 or 1000
	local fit = math.min(screen.X / width, screen.Y / height)
	local color, light, tier = o.rarity.color, o.rarity.light, o.rarity.tier
	local bright = color:Lerp(WHITE, 0.35)

	local back = make("Frame", parent, { Size = scaled(1, 1), BackgroundColor3 = C.Night:Lerp(light, 0.08), Active = true, Visible = false, ZIndex = 8 })
	local board = make("Frame", back, { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = px(width, height), BackgroundTransparency = 1 })
	make("UIScale", board, { Scale = fit })

	-- the light and the prize share one centre
	local centre = make("Frame", board, { AnchorPoint = MIDDLE, Position = px(wide and 300 or 260, 280), Size = px(560, 560), BackgroundTransparency = 1 })
	rays(centre, math.max(screen.X, screen.Y) / fit * 2.1, light, 0.45)
	local flare = make("Frame", centre, { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = px(520, 520), BackgroundTransparency = 1 })
	local flareScale = make("UIScale", flare, { Scale = 0 })
	if tier >= 4 then
		Kit.picture(flare, "fire", { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = scaled(1.3, 1.3) })
	end
	Kit.picture(flare, "burst", { ImageColor3 = light:Lerp(BLACK, 0.3) })
	local holder = make("Frame", centre, { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = px(wide and 580 or 520, 560), BackgroundTransparency = 1, ZIndex = 2 })
	local pop = make("UIScale", holder, { Scale = 0.3 })
	for i = 1, 3 + tier * 2 do -- twinkling around it
		local angle = i * 2.4
		local spark = Kit.picture(centre, "glint", { AnchorPoint = MIDDLE, Position = px(280 + math.sin(angle) * (200 + i % 3 * 40), 280 + math.cos(angle) * (180 + i % 2 * 60)), Size = px(8, 8), ImageColor3 = i % 2 == 0 and WHITE or bright, ZIndex = i % 2 * 2 + 1 })
		TweenService:Create(spark, TweenInfo.new(0.5 + i % 4 * 0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, i % 5 * 0.2), { Size = px(46 + i % 3 * 18, 46 + i % 3 * 18) }):Play()
	end

	local ready = false
	o.art(holder, function()
		ready = true
	end)

	local text = make("Frame", board, { Position = px(wide and 560 or 30, wide and 72 or 520), Size = px(440, 420), BackgroundTransparency = 1, ZIndex = 5 })
	local function row(y, tall)
		return make("Frame", text, { Position = px(70, y), Size = UDim2.new(1, 0, 0, tall), BackgroundTransparency = 1, Visible = false })
	end
	local rows = { row(0, 96), row(98, 44), row(146, 116), row(262, 58), row(328, 62), row(400, 56) }
	Kit.picture(rows[1], "brush", { Position = px(-12, 0), Size = UDim2.new(1, 24, 1, 0) })
	label(rows[1], { Display = true, Size = scaled(1, 1), TextSize = 56, TextColor3 = bright, Text = o.title })
	for i = 1, tier do
		Kit.picture(rows[2], "glint", { AnchorPoint = MIDDLE, Position = px(220 + (i - (tier + 1) / 2) * 46, 22), Size = px(46, 46), ImageColor3 = bright })
	end
	label(rows[3], { Display = true, Size = scaled(1, 1), TextSize = 52, Text = o.name })
	label(rows[4], { Size = scaled(1, 1), TextSize = 23, TextColor3 = C.Gold, Text = o.detail })
	local buttonWide = (440 - (#o.buttons - 1) * 16) / #o.buttons
	for i, entry in ipairs(o.buttons) do
		Kit.button(rows[5], { Position = px((i - 1) * (buttonWide + 16), 0), Size = px(buttonWide, 62), BackgroundColor3 = entry[2], TextSize = 32, Text = entry[1] }, function()
			back:Destroy()
			if entry[3] then
				entry[3]()
			end
		end)
	end
	if o.see then
		Kit.button(rows[6], { Size = scaled(1, 1), BackgroundColor3 = VER, TextSize = 30, Text = "VER AO VIVO" }, o.see)
	end

	local function appear()
		back.Visible = true
		local flash = make("Frame", back, { Size = scaled(1, 1), BackgroundColor3 = WHITE, ZIndex = 20 })
		tween(flash, 0.45, { BackgroundTransparency = 1 }).Completed:Connect(function()
			flash:Destroy()
		end)
		tween(flareScale, 0.45, { Scale = 1 }, BACK)
		tween(pop, 0.55, { Scale = 1 }, BACK)
		shock(centre, WHITE, 900)
		task.delay(0.12, shock, centre, color, 1300)
		shower(back, { color, bright, WHITE, C.Gold }, 10 + tier * 14)
		for i, entry in ipairs(rows) do
			task.delay(0.2 + i * 0.09, function()
				entry.Visible = true
				tween(entry, 0.3, { Position = px(0, entry.Position.Y.Offset) }, BACK)
			end)
		end
	end
	return appear, function()
		return ready
	end
end

---------------------------------------------------------------- prize wheel
local CARD, GAP = 134, 10
local COUNT, FIRST, LAST = 52, 8, 40 -- cards on the strip; the prize lands after LAST, then goes back to FIRST unseen
local REEL = 712 -- width of the window on the strip, set by buildWheel
local strip, cards, pointer

local function wheelRarity(prize)
	if prize.Material then
		return RARITY[ItemData.Materials[prize.Material].Rarity]
	end
	return RARITY[prize.Weight >= 18 and "Common" or prize.Weight >= 5 and "Rare" or "Legendary"]
end

local function stripAt(slot, shift)
	return px(REEL / 2 - (slot - 1) * (CARD + GAP) - CARD / 2 - shift, 0)
end

-- Card over the wheel: the prize in 3D, its chance and what it is good for.
local function showPrize(index)
	if busy then
		return
	end
	local prize = SpinData.Wheel[index]
	local rarity = wheelRarity(prize)
	local bright = rarity.color:Lerp(WHITE, 0.35)
	local screen = gui.AbsoluteSize
	local wide = screen.X > screen.Y
	local width, height = wide and 600 or 340, wide and 300 or 500
	local back = make("TextButton", overlay, { Size = scaled(1, 1), BackgroundColor3 = C.Night, BackgroundTransparency = 0.25, AutoButtonColor = false, Text = "", ZIndex = 7 })
	local function leave()
		back:Destroy()
	end
	back.Activated:Connect(leave)
	local card = frame(back, { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = px(width, height), BackgroundColor3 = rarity.color, Active = true }, 8)
	Kit.skin(card, "plaque", 6, true)
	tween(make("UIScale", card, { Scale = 0.6 }), 0.25, { Scale = math.clamp(math.min((screen.X - 40) / width, (screen.Y - 40) / height), 1, 1.35) }, BACK)
	local window = make("Frame", card, { Position = px(9, 8), Size = px(width - 18, height - 16), BackgroundTransparency = 1, ClipsDescendants = true })
	local centre = make("Frame", window, { Position = px(5, 6), Size = wide and px(240, height - 28) or px(width - 28, 210), BackgroundTransparency = 1 })
	rays(centre, 1300, rarity.light, 0.72)
	HeroArt.turn(28, HeroArt.prize(make("Frame", centre, { Size = scaled(1, 1), BackgroundTransparency = 1, ZIndex = 2 }), prize.Material or "Gold", prize.Gold or prize.Amount))
	local text = make("Frame", card, { Position = wide and px(262, 16) or px(18, 228), Size = px(wide and width - 280 or width - 36, 262), BackgroundTransparency = 1, ZIndex = 2 })
	label(text, { Display = true, Size = UDim2.new(1, 0, 0, 40), TextSize = 32, TextColor3 = WHITE, Text = Kit.upper(prize.Label) })
	label(text, { Display = true, Position = px(0, 40), Size = UDim2.new(1, 0, 0, 26), TextSize = 21, TextColor3 = bright, Text = rarity.name .. " • CHANCE " .. percent(SpinData.WheelChance(index)) })
	label(text, { Position = px(0, 72), Size = UDim2.new(1, 0, 0, 104), TextSize = 17, Text = prize.Gold and "Ouro compra armas, armaduras e visuais no Arsenal, giros e cápsulas." or uses(prize.Material) })
	Kit.button(text, { AnchorPoint = v2(0.5, 0), Position = UDim2.new(0.5, 0, 0, wide and 198 or 190), Size = px(180, 52), BackgroundColor3 = C.Blue, TextSize = 26, Text = "OK" }, leave)
end

local function prizeCard(index, slot)
	local prize = SpinData.Wheel[index]
	local color = wheelRarity(prize).color
	local card = frame(strip, { AnchorPoint = MIDDLE, Position = px((slot - 1) * (CARD + GAP) + CARD / 2, 92), Size = px(CARD, 164), BackgroundColor3 = color }, 8)
	Kit.skin(card, "plaque", 4, true).ScaleType = Enum.ScaleType.Stretch
	Kit.icon(card, prize.Material or "Hud", prize.Material and "Prize" or "Coin", { AnchorPoint = MIDDLE, Position = UDim2.new(0.5, 0, 0, 52), Size = px(82, 82) })
	label(card, { Display = true, Position = px(6, 92), Size = UDim2.new(1, -12, 0, 40), TextSize = prize.Gold and 34 or 25, Text = Kit.upper(prize.Label) })
	label(card, { Position = px(6, 132), Size = UDim2.new(1, -12, 0, 18), TextSize = 15, TextColor3 = color:Lerp(WHITE, 0.4), Text = percent(SpinData.WheelChance(index)) })
	make("TextButton", card, { Size = scaled(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 3 }).Activated:Connect(function()
		showPrize(index)
	end)
	return { frame = card, scale = make("UIScale", card) }
end

local function buildWheel(panel)
	local top = panelH > 400 and 84 or 62
	REEL = panelW - 48
	local reel = frame(panel, { Position = px(24, top), Size = px(REEL, 184), BackgroundColor3 = C.Inset, ClipsDescendants = true }, 4)
	strip = make("Frame", reel, { BackgroundTransparency = 1, Size = px(COUNT * (CARD + GAP), 184), Position = stripAt(FIRST + 1, 0) })
	cards = {}
	for slot = 1, COUNT do
		cards[slot] = prizeCard((slot - 1) % #SpinData.Wheel + 1, slot)
	end
	for side = 0, 1 do -- the ends sink into the dark
		local shade = make("Frame", reel, { AnchorPoint = v2(side, 0), Position = scaled(side, 0), Size = UDim2.new(0, 110, 1, 0), BackgroundColor3 = C.Night, ZIndex = 3 })
		make("UIGradient", shade, { Rotation = side * 180, Transparency = NumberSequence.new(0, 1) })
		make("Frame", panel, { Position = px(24, top - 2 + side * 186), Size = px(REEL, 3), BackgroundColor3 = C.Gold, ZIndex = 4 })
	end
	pointer = make("Frame", panel, { AnchorPoint = MIDDLE, Position = UDim2.new(0.5, 0, 0, top + 92), Size = px(4, 190), BackgroundTransparency = 1, ZIndex = 5 })
	for side = 0, 1 do
		local needle = make("Frame", pointer, { AnchorPoint = v2(0, side), Position = scaled(0, side), Size = px(4, 20), BackgroundColor3 = WHITE })
		Kit.stroke(needle, C.Ember, 2)
		local jewel = make("Frame", pointer, { AnchorPoint = MIDDLE, Position = scaled(0.5, side), Size = px(24, 24), Rotation = 45, BackgroundColor3 = C.Gold })
		Kit.stroke(jewel, C.Outline, 3)
	end
end

-- Rolls the reel until the prize picked by the server sits under the pointer.
local function rollReel(index, duration)
	local mine, slot, shift = overlay, LAST + index, rng:NextInteger(-44, 44)
	tween(strip, duration, { Position = stripAt(slot, shift) }, Enum.EasingStyle.Quart)
	local started, passed = os.clock(), nil
	while overlay == mine and os.clock() - started < duration + 0.1 do
		local under = (REEL / 2 - strip.Position.X.Offset) // (CARD + GAP)
		if under ~= passed then -- the pointer ticks over every card
			passed = under
			pointer.Rotation = -7
			tween(pointer, 0.16, { Rotation = 0 }, BACK)
		end
		RunService.RenderStepped:Wait()
	end
	if overlay ~= mine then
		return false
	end
	local card = cards[slot]
	card.frame.ZIndex = 2
	tween(strip, 0.2, { Position = stripAt(slot, 0) })
	tween(card.scale, 0.25, { Scale = 1.12 }, BACK)
	task.wait(0.55)
	if overlay ~= mine then
		return false
	end
	card.frame.ZIndex, card.scale.Scale = 1, 1
	strip.Position = stripAt(FIRST + index, 0)
	return true
end

local function playWheel(result)
	local prize = SpinData.Wheel[result.Index]
	local rarity = wheelRarity(prize)
	local appear = newReveal(overlay, {
		rarity = rarity,
		title = prize.Gold and rarity.tier == 4 and "SORTE GRANDE!" or "VOCÊ GANHOU",
		name = Kit.upper(prize.Label), detail = prize.Gold and "Já está na sua bolsa" or uses(prize.Material),
		art = function(holder, ready)
			HeroArt.turn(28, HeroArt.prize(holder, prize.Material or "Gold", prize.Gold or prize.Amount, ready))
		end,
		buttons = { { "PEGAR!", C.Green } },
	})
	if rollReel(result.Index, result.Duration) then
		appear()
		fetchState()
	end
end

---------------------------------------------------------------- summons
local function buildGacha(panel)
	HeroArt.core(make("Frame", panel, { Visible = false })) -- made before it is needed
	local upright = panelH > panelW
	local top, foot = upright and 58 or panelH > 400 and 58 or 44, 96 -- foot: status and the button
	local windowWide = upright and panelW - 36 or math.clamp(panelW * 0.34, 240, 330)
	local windowTall = upright and math.floor(panelH * 0.36) or panelH - top - foot - 4
	local window = frame(panel, { Position = px(18, top), Size = px(windowWide, windowTall), BackgroundColor3 = C.Gold }, 8)
	Kit.skin(window, "plaque", 5, true)
	local inside = make("Frame", window, { Position = px(8, 7), Size = UDim2.new(1, -16, 1, -14), BackgroundTransparency = 1, ClipsDescendants = true })
	local light = rays(inside, 560, C.Gold, 0.65)
	local holder = make("Frame", inside, { Size = UDim2.new(1, 0, 1, panelH > 400 and -72 or -44), BackgroundTransparency = 1 })
	Kit.picture(window, "brush", { AnchorPoint = v2(0.5, 1), Position = UDim2.new(0.5, 0, 1, -40), Size = UDim2.new(1, 26, 0, 48), ZIndex = 2 })
	local name = label(window, { Display = true, AnchorPoint = v2(0.5, 1), Position = UDim2.new(0.5, 0, 1, -46), Size = UDim2.new(1, -20, 0, 34), TextSize = 24, TextWrapped = false, ZIndex = 3 })
	local shown, ready
	Kit.button(window, { AnchorPoint = v2(0.5, 1), Position = UDim2.new(0.5, 0, 1, 2), Size = px(math.min(windowWide - 30, 230), 44), BackgroundColor3 = VER, TextSize = 25, Text = "VER AO VIVO", ZIndex = 4 }, function()
		watch(shown)
	end)

	local chips = {}
	local function try(id)
		if id == shown then
			return
		end
		if chips[shown] then
			chips[shown].Enabled = false
		end
		shown, ready = id, false
		if chips[id] then
			chips[id].Enabled = true
		end
		local look = RARITY[ItemData.Skins[id].Rarity]
		window.BackgroundColor3, light.ImageColor3 = look.color, look.light
		name.Text = ItemData.Skins[id].DisplayName
		holder:ClearAllChildren()
		HeroArt.turn(22, HeroArt.portrait(holder, heroClass(), false, id, nil, function()
			ready = ready or id == shown
		end))
	end

	-- every skin on offer, the rarest first
	local list = make("ScrollingFrame", panel, {
		Position = upright and px(14, top + windowTall + 16) or px(windowWide + 32, top - 4),
		Size = upright and px(panelW - 24, panelH - top - windowTall - foot - 20) or px(panelW - windowWide - 44, panelH - top - foot + 4),
		BackgroundTransparency = 1, ScrollBarThickness = 6, ScrollBarImageColor3 = C.Gold, ScrollingDirection = Enum.ScrollingDirection.Y,
	})
	local room = list.Size.X.Offset - 12
	local columns = math.max(3, room // 132)
	local wide, tall = math.floor((room - 8 * (columns - 1)) / columns), 142 -- taller when all of them fit
	local total, count = 0, 0
	for _, rarity in ipairs(SpinData.Rarities) do
		total += rarity.Weight
	end
	local waiting, offered = {}, 0
	for _, rarity in ipairs(SpinData.Rarities) do
		offered += #SpinData.GachaPool(rarity.Id)
	end
	tall = math.clamp(list.Size.Y.Offset / math.ceil(offered / columns) - 10, tall, 210)
	for tier = #SpinData.Rarities, 1, -1 do
		local rarity = SpinData.Rarities[tier]
		local look, pool = RARITY[rarity.Id], SpinData.GachaPool(rarity.Id)
		for _, id in ipairs(pool) do
			local skin = ItemData.Skins[id]
			local card = make("TextButton", list, { Position = px(4 + count % columns * (wide + 8), 4 + count // columns * (tall + 8)), Size = px(wide, tall), BackgroundColor3 = look.color, AutoButtonColor = false, Text = "" })
			count += 1
			Kit.corner(card, 8)
			Kit.skin(card, "plaque", 3, true, 0.7)
			local face = make("Frame", card, { Position = px(8, 7), Size = UDim2.new(1, -16, 1, -57), BackgroundTransparency = 1, ClipsDescendants = true })
			Kit.picture(face, "aura", { Position = scaled(-0.1, -0.1), Size = scaled(1.2, 1.7), ImageColor3 = skin.Primary, ZIndex = 0 })
			table.insert(waiting, { id, make("Frame", face, { Size = scaled(1, 1), BackgroundTransparency = 1 }) })
			label(card, { Display = true, Position = UDim2.new(0, 4, 1, -52), Size = UDim2.new(1, -8, 0, 24), TextSize = math.clamp(math.floor(wide / SkillCard.letters(skin.DisplayName) / 0.46), 14, 19), TextColor3 = WHITE, TextWrapped = false, ZIndex = 2, Text = skin.DisplayName })
			label(card, { Display = true, Position = UDim2.new(0, 4, 1, -30), Size = UDim2.new(1, -8, 0, 20), TextSize = 16, TextColor3 = look.color:Lerp(WHITE, 0.35), TextWrapped = false, ZIndex = 2, Text = look.name .. " " .. percent(rarity.Weight / total * 100 / #pool) })
			marks[id] = frame(card, { AnchorPoint = v2(1, 0), Position = UDim2.new(1, -5, 0, 5), Size = px(44, 24), BackgroundColor3 = C.Green, Visible = false, ZIndex = 3 }, 5)
			Kit.skin(marks[id], "button", 2, true, 0.5)
			label(marks[id], { Display = true, Size = scaled(1, 1), TextSize = 16, ZIndex = 3, Text = "TEM" })
			local border = Kit.stroke(card, WHITE, 3)
			chips[id] = border
			card.Activated:Connect(function()
				try(id)
			end)
			task.defer(function() -- the plate behind the card switches its strokes off
				border.Enabled = id == shown
			end)
		end
	end
	list.CanvasSize = px(0, math.ceil(count / columns) * (tall + 8) + 6)
	try(SpinData.GachaPool("Legendary")[1])

	-- the faces one by one, always after the hero in the large picture
	task.spawn(function()
		for _, entry in ipairs(waiting) do
			while not ready and list.Parent do
				task.wait(0.05)
			end
			if not entry[2]:IsDescendantOf(gui) then
				return
			end
			local done = false
			HeroArt.portrait(entry[2], heroClass(), true, entry[1], nil, function()
				done = true
			end)
			local since = os.clock()
			while not done and entry[2]:IsDescendantOf(gui) and os.clock() - since < 15 do
				task.wait()
			end
		end
	end)
end

-- The sealed core shakes and climbs from rarity to rarity up to the real one, then
-- bursts. Touching the screen hurries it. Returns false if the screen was closed.
local function openCore(tier, isReady)
	local mine, hurry, model = overlay, false, nil
	local stage = make("TextButton", overlay, { Size = scaled(1, 1), BackgroundColor3 = C.Night, AutoButtonColor = false, Text = "", ZIndex = 7 })
	stage.Activated:Connect(function()
		hurry = true
	end)
	local centre = make("Frame", stage, { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = px(460, 460), BackgroundTransparency = 1 })
	local size = make("UIScale", centre, { Scale = 0 })
	local fit = math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) / 560
	local light = rays(centre, 1700, C.Ember, 0.8)
	local orbit = HeroArt.core(centre, function(core)
		model = core
	end)
	tween(size, 0.35, { Scale = fit * 0.8 }, BACK)

	local function tremble(time, strength)
		local started = os.clock()
		while overlay == mine and not hurry and os.clock() - started < time do
			local now = os.clock()
			centre.Rotation = math.sin(now * 46) * strength
			centre.Position = UDim2.new(0.5, math.sin(now * 61) * strength * 1.6, 0.5, math.cos(now * 53) * strength * 1.6)
			orbit(now * 70)
			RunService.RenderStepped:Wait()
		end
		return overlay == mine
	end
	if not tremble(0.5, 1) then
		return false
	end
	for step = 1, tier do
		local look = RARITY[SpinData.Rarities[step].Id]
		if model then
			model.Heart.Color = look.color
		end
		light.ImageColor3, light.ImageTransparency = look.light, 0.75 - step * 0.1
		size.Scale = fit * (0.92 + step * 0.06)
		tween(size, 0.3, { Scale = fit * (0.8 + step * 0.06) })
		shock(centre, look.color, 700 + step * 160)
		if not tremble(0.55, 1 + step * 1.6) then
			return false
		end
	end
	local waited = os.clock()
	while not isReady() and os.clock() - waited < 3 do -- the hero is still getting dressed
		hurry = false
		if not tremble(0.1, 8) then
			return false
		end
	end
	if model then -- the shell flies apart
		local places, started = {}, os.clock()
		for _, part in ipairs(model:GetChildren()) do
			if part.Name == "Chunk" then
				places[part] = part.CFrame
			end
		end
		tween(model.Heart, 0.22, { Size = model.Heart.Size * 1.9, Color = WHITE })
		repeat
			local far = (os.clock() - started) / 0.24
			for part, place in pairs(places) do
				part.CFrame = place + place.Position.Unit * far * 3.4
			end
			RunService.RenderStepped:Wait()
		until far >= 1 or overlay ~= mine
	end
	stage:Destroy()
	return overlay == mine
end

local function playSummon(result)
	local skin = ItemData.Skins[result.SkinId]
	local rarity = RARITY[skin.Rarity]
	local appear, isReady = newReveal(overlay, {
		rarity = rarity, title = rarity.name, name = skin.DisplayName,
		detail = result.Refund > 0 and "Repetida: +" .. result.Refund .. " de ouro" or "VISUAL NOVO!",
		art = function(holder, ready)
			HeroArt.turn(18, HeroArt.portrait(holder, heroClass(), false, result.SkinId, nil, ready))
		end,
		buttons = { { "EQUIPAR", C.Green, function()
			Remotes.Get("RequestEquipItem"):FireServer("Skins", result.SkinId)
		end }, { "OK", C.Blue } },
		see = function()
			watch(result.SkinId)
		end,
	})
	if openCore(rarity.tier, isReady) then
		appear()
		fetchState()
	end
end

---------------------------------------------------------------- opening
local function open(newMode)
	if busy then
		return
	end
	close()
	mode = newMode
	noticeUntil = 0
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	openedAt = root and root.Position
	local wheel = mode == "Wheel"

	overlay = make("Frame", gui, { Size = scaled(1, 1), BackgroundColor3 = C.Night, BackgroundTransparency = 0.3, Active = true })
	task.defer(function() -- after Main has closed its own panel
		if mode then
			Kit.Busy = true
		end
	end)
	local screen = gui.AbsoluteSize
	-- a small screen gets a smaller panel, not smaller letters
	local upright = screen.Y > screen.X
	panelW = math.clamp(screen.X - (upright and 24 or 70), 340, wheel and 760 or 960)
	panelH = math.clamp(screen.Y - (upright and 130 or 60), 326, wheel and 440 or upright and 800 or 570)
	local fit = math.min(1.2, screen.X / (panelW + 24), screen.Y / (panelH + 58))
	local holder = make("Frame", overlay, { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.52), Size = px(panelW, panelH), BackgroundTransparency = 1 })
	tween(make("UIScale", holder, { Scale = fit * 0.6 }), 0.3, { Scale = fit }, BACK)
	rays(holder, 1500, C.Ember, 0.8)
	local panel = frame(holder, { Size = scaled(1, 1), BackgroundColor3 = C.Night, ZIndex = 2 }, 10)
	Kit.stroke(panel, C.Gold, 4)
	Kit.skin(panel, "panel", 28)

	local banner = make("Frame", panel, { AnchorPoint = MIDDLE, Position = UDim2.new(0.5, 0, 0, panelH > 400 and 14 or 8), Size = px(math.min(470, panelW - 90), upright and 70 or panelH > 400 and 88 or 66), BackgroundTransparency = 1, ZIndex = 6 })
	Kit.picture(banner, "brush")
	local title = label(banner, { Display = true, Size = scaled(1, 1), TextSize = upright and 32 or panelH > 400 and 46 or 36, TextColor3 = WHITE, Text = wheel and "ROLETA DA SORTE" or "CÁPSULAS ASTRAIS" })
	Kit.gradient(title, WHITE, C.Gold)
	-- never smaller than a finger on a phone
	Kit.button(panel, { AnchorPoint = MIDDLE, Position = UDim2.new(1, -22, 0, 26), Size = px(math.max(54, 46 / fit), math.max(50, 46 / fit)), BackgroundColor3 = C.Red, TextSize = 28, Text = "X", ZIndex = 7 }, function()
		if not busy then
			close()
		end
	end)

	local roomy = wheel and panelH > 400
	if wheel then
		label(panel, { Display = true, Position = UDim2.new(0, 20, 0, roomy and 291 or 252), Size = UDim2.new(1, -40, 0, 22), TextSize = 18, TextColor3 = C.Gold, Visible = panelH > 340, Text = "Toque em um prêmio para ver" })
	end
	status = label(panel, { Position = UDim2.new(0, 20, 1, roomy and -124 or -88), Size = UDim2.new(1, -40, 0, 22), TextSize = 17, TextColor3 = C.Muted, Text = "" })
	action, actionText = Kit.button(panel, { AnchorPoint = MIDDLE, Position = UDim2.new(0.5, 0, 1, roomy and -52 or -34), Size = px(math.min(400, panelW - 40), roomy and 70 or 58), BackgroundColor3 = wheel and C.Green or VER, TextSize = roomy and 36 or upright and 28 or 32 })
	if wheel then
		buildWheel(panel)
	else
		buildGacha(panel)
	end

	local mine = overlay
	action.Activated:Connect(function()
		if busy or overlay ~= mine then
			return
		end
		busy = true
		local ok, result = pcall(function()
			return Remotes.Get(wheel and "RequestSpin" or "RequestSummon"):InvokeServer()
		end)
		if overlay == mine then
			if not ok or not result or not result.Ok then
				notice(ok and result and result.Message or "Não deu certo. Tente de novo.")
			else
				local played, problem = pcall(wheel and playWheel or playSummon, result)
				if not played then
					warn("[Spin] " .. tostring(problem))
				end
			end
		end
		busy = false
	end)

	refreshButton()
	fetchState()
end

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "SpinWheelPrompt" then
		open("Wheel")
	elseif prompt.Name == "GachaPrompt" then
		open("Gacha")
	end
end)

task.spawn(function()
	while true do
		task.wait(0.5)
		if mode then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if not root or (openedAt and (root.Position - openedAt).Magnitude > 25) then
				close() -- walked or teleported away
			elseif not busy then
				refreshButton()
			end
		end
	end
end)

local connection
Remotes.Get("WheelSpin").OnClientEvent:Connect(function(from, to, duration)
	local model = workspace:FindFirstChild("PrizeCorner")
	if not model then
		return
	end
	local hub = model:GetAttribute("Hub")
	local parts = {}
	for _, object in ipairs(model:GetChildren()) do
		local offset = object:GetAttribute("Offset")
		if offset then
			parts[object] = offset
		end
	end
	if connection then
		connection:Disconnect()
	end
	local elapsed = 0
	connection = RunService.RenderStepped:Connect(function(delta)
		elapsed = math.min(elapsed + delta, duration)
		local eased = 1 - (1 - elapsed / duration) ^ 4
		local angle = from + (to - from) * eased
		local turned = hub * CFrame.Angles(0, 0, angle)
		model:SetAttribute("Angle", angle) -- the art of the wheel follows it (Arena/Town/Prizes)
		for object, offset in pairs(parts) do
			object.CFrame = turned * offset
		end
		if elapsed >= duration then
			connection:Disconnect()
		end
	end)
end)
