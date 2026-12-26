-- Window of the "Altar das Runas": two weapons of the player exchange their skills. It only
-- shows and asks; the server (SkillAltarService) checks everything again.
--
-- The list fills the two slots; between them each skill walks to its new weapon. Holding the
-- button sends RequestSwapSkill, and the exchange is played when the new save arrives.
-- Three shapes: wide, wide and low (phone lying) and tall (phone upright).

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local ItemData = require(Modules:WaitForChild("ItemData"))
local PaintKit = require(Modules:WaitForChild("PaintKit"))
local Remotes = require(Modules:WaitForChild("Remotes"))
local WeaponSkills = require(Modules:WaitForChild("WeaponSkills"))
local Kit = require(script.Parent:WaitForChild("HudKit"))
local HeroArt = require(script.Parent:WaitForChild("HeroArt"))
local SkillCard = require(script.Parent:WaitForChild("SkillCard"))
local Showcase = require(script.Parent:WaitForChild("Showcase"))

local player = Players.LocalPlayer
local C = Kit.Colors
local make, frame, label, button, tween = Kit.make, Kit.frame, Kit.label, Kit.button, Kit.tween
local px, scaled, v2, rgb = UDim2.fromOffset, UDim2.fromScale, Vector2.new, Color3.fromRGB
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local MIDDLE, BACK = v2(0.5, 0.5), Enum.EasingStyle.Back
local WHITE, COIN, WARN = Color3.new(1, 1, 1), rgb(255, 218, 120), rgb(255, 128, 108)
local VIOLET, CYAN = rgb(170, 84, 255), rgb(64, 218, 255) -- the two currents of the altar

local HOLD = 0.7 -- seconds on the button
local AWAY = 22 -- studs from where the window was opened
local PATIENCE = 4 -- seconds for the answer of the server
local PLAY = 1.55 -- seconds of the exchange

local gui = make("ScreenGui", nil, { Name = "SkillAltar", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 8 })
gui.Parent = player:WaitForChild("PlayerGui")

local data -- the latest save
local picks, active = {}, 1 -- weapon ids of the two slots, and the one the list fills
local openedAt, openedBy -- place and character
local root -- everything drawn, nil while closed
local ui -- the pieces of the open window
local asked -- { one, other, before, at } while the server thinks
local playing = false
local holding -- when the finger went down
local swapped = false -- these two have just been exchanged

---------------------------------------------------------------- facts
local function nameOf(id)
	return ItemData.NameFor(id, data.Class)
end

local function rarityOf(id)
	return ItemData.Rarity[ItemData.Weapons[id].Rarity].Color
end

local function owned()
	local list = {}
	for id, item in pairs(ItemData.Weapons) do
		if data.OwnedWeapons[id] then
			table.insert(list, { id = id, power = item.BaseDamage })
		end
	end
	table.sort(list, function(a, b)
		return a.power > b.power
	end)
	return list
end

local function carried()
	local parts = { data.Class, tostring(data.Level), tostring(data.Equipment and data.Equipment.Weapon) }
	for _, item in ipairs(owned()) do
		table.insert(parts, item.id .. "=" .. WeaponSkills.IdOn(data, item.id))
	end
	return table.concat(parts, ",")
end

-- What the button says, why, and whether it works.
local function verdict()
	local one, other = picks[1], picks[2]
	if asked then
		return "AGUARDE...", "As runas estão se movendo.", false
	elseif not one or not other then
		return "ESCOLHA 2 ARMAS", "Toque em uma arma da lista para colocá-la no altar. As duas trocam de habilidade: nada se perde.", false
	end
	for _, id in ipairs({ one, other }) do
		local need = ItemData.Weapons[id].LevelReq
		if data.Level < need then
			return "NÍVEL " .. need, string.format("%s só pode usar o altar no nível %d. Você está no nível %d.", nameOf(id), need, data.Level), false
		end
	end
	if WeaponSkills.IdOn(data, one) == WeaponSkills.IdOn(data, other) then
		return "HABILIDADES IGUAIS", "As duas armas já têm a mesma habilidade.", false
	end
	local cost = WeaponSkills.Cost(data, one, other)
	if data.Gold < cost then
		return "FALTA OURO", string.format("A troca custa %d de ouro. Faltam %d.", cost, cost - data.Gold), false
	end
	local first, second = WeaponSkills.On(data, one).Name, WeaponSkills.On(data, other).Name
	if swapped then
		return "TROCAR DE VOLTA", string.format("Pronto! %s agora tem %s, e %s tem %s.", nameOf(one), first, nameOf(other), second), true
	end
	return "TROCAR HABILIDADES", string.format("%s fica com %s, e %s fica com %s.", nameOf(one), second, nameOf(other), first) .. (ui.low and "" or " Nada se perde: as duas armas trocam entre si."), true
end

---------------------------------------------------------------- painted pieces
-- Fat arrow to the right with an ink rim, white: ImageColor3 gives it the colour.
local function arrow(parent, props)
	local image = make("ImageLabel", parent, { BackgroundTransparency = 1 })
	for key, value in pairs(props) do
		image[key] = value
	end
	task.spawn(function()
		local ok, content = pcall(PaintKit.texture, "altar/arrow", 160, 88, nil, function(canvas)
			local shape = { v2(8, 28), v2(30, 34), v2(92, 30), v2(88, 8), v2(152, 44), v2(88, 80), v2(92, 58), v2(30, 54), v2(8, 60), v2(22, 44) }
			local ring = table.clone(shape)
			table.insert(ring, shape[1])
			canvas:stroke(ring, 13, rgb(15, 10, 12))
			canvas:polygon(shape, function(_, y)
				return y < 44 and WHITE or rgb(168, 160, 176)
			end)
			canvas:polygon({ v2(98, 24), v2(134, 43), v2(100, 40) }, WHITE)
		end)
		if ok then
			image.ImageContent = content
		else
			warn("[SkillAltar] " .. tostring(content))
		end
	end)
	return image
end

local function rays(parent, size, color, transparency, props)
	local image = Kit.picture(parent, "rays", { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = px(size, size), ImageColor3 = color, ImageTransparency = transparency })
	for key, value in pairs(props or {}) do
		image[key] = value
	end
	tween(image, 600, { Rotation = 600 * 9 }, Enum.EasingStyle.Linear)
	return image
end

---------------------------------------------------------------- opening and closing
-- `quiet` leaves Kit.Busy alone: another window has just taken the screen.
local function close(quiet)
	if not root then
		return
	end
	root:Destroy()
	root, ui, asked, playing, holding = nil, nil, nil, false, nil
	gui.Enabled = true
	if not quiet then
		Kit.Busy = Kit.Trading
	end
end

local function see(id)
	if Kit.Showing or playing then
		return
	end
	local skill = WeaponSkills.On(data, id)
	Showcase.open({ class = data.Class, weapon = id, skin = data.Equipment and data.Equipment.Skin, skill = skill.Id, title = skill.Name, rarity = skill.Rarity })
end

---------------------------------------------------------------- the two slots
local refresh

local function choose(slot, id)
	if playing or asked then
		return
	end
	local other = 3 - slot
	if id and picks[other] == id then
		picks[other] = picks[slot]
	end
	picks[slot], swapped = id, false
	active = not picks[1] and 1 or not picks[2] and 2 or slot
	refresh()
end

-- Shape and height of the two cards: the fullest that fits in both slots, so they line up.
local function cardShape()
	local place, high = ui.slots[1], 0
	for _, shape in ipairs({ {}, { Text = false }, { Compact = true } }) do
		shape.Width, high = place.width - 16, 0
		for slot = 1, 2 do
			if picks[slot] then
				high = math.max(high, SkillCard.height(WeaponSkills.On(data, picks[slot]), shape))
			end
		end
		if high <= place.height - 128 or shape.Compact then
			return shape, high
		end
	end
	return nil, high
end

local function drawSlot(slot)
	local place = ui.slots[slot]
	local id = picks[slot]
	local shape, common = nil, 0
	if id and not ui.tall then
		shape, common = cardShape()
	end
	local key = table.concat({ id or "", id and WeaponSkills.IdOn(data, id) or "", common, tostring(data.Level), data.Equipment and data.Equipment.Weapon or "" }, "/")
	local mark = active == slot and not playing
	place.tab.BackgroundColor3 = mark and C.Gold or C.Disabled
	place.pick.Visible = mark
	if place.key == key then
		return
	end
	place.key = key
	place.holder:ClearAllChildren()
	place.panel.BackgroundColor3 = id and rarityOf(id) or C.Disabled
	local holder, w, h, tall = place.holder, place.width, place.height, ui.tall
	if not id then
		rays(holder, math.min(w, h) * 1.2, slot == 1 and VIOLET or CYAN, 0.8)
		label(holder, { Display = true, AnchorPoint = MIDDLE, Position = scaled(0.5, tall and 0.34 or 0.4), Size = px(90, 80), TextSize = 74, TextColor3 = C.Gold, Text = "?" })
		label(holder, { AnchorPoint = v2(0.5, 0), Position = scaled(0.5, tall and 0.62 or 0.56), Size = px(210, 44), TextSize = 15, TextColor3 = C.Muted, Text = "Escolha uma arma na lista" })
		return
	end

	local skill = WeaponSkills.On(data, id)
	local color = SkillCard.color(skill)
	local art
	if tall then -- picture on the left, words on the right
		art = make("Frame", holder, { Position = px(8, 8), Size = px(128, h - 16), BackgroundTransparency = 1, ClipsDescendants = true })
		SkillCard.new(holder, skill, { Compact = true, Width = w - 148, Position = px(140, 38), ZIndex = 3 })
	else
		shape.ZIndex = 3
		local card = SkillCard.new(holder, skill, shape)
		card.Size, card.Position = px(w - 16, common), px(8, h - common - 8)
		art = make("Frame", holder, { Position = px(8, 8), Size = px(w - 16, h - common - 22), BackgroundTransparency = 1, ClipsDescendants = true })
	end
	local wide, high = art.Size.X.Offset, art.Size.Y.Offset
	rays(art, math.max(wide, high) * 1.35, color, 0.5)
	Kit.picture(art, "burst", { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = px(math.min(wide, high) * 1.05, math.min(wide, high) * 1.05), ImageColor3 = color:Lerp(C.Night, 0.55), ImageTransparency = 0.25 })
	local lean = wide > high * 1.15 and 58 or 32
	HeroArt.turn(26, HeroArt.weapon(make("Frame", art, { Position = px(0, tall and 0 or 6), Size = UDim2.new(1, 0, 1, tall and 0 or -26), BackgroundTransparency = 1, ZIndex = 2 }), data.Class, id, lean))
	-- its name on a brush stroke
	local title = make("Frame", holder, { Position = tall and px(138, 4) or px(4, art.Size.Y.Offset - 24), Size = tall and px(w - 146, 34) or px(w - 8, 38), BackgroundTransparency = 1, ZIndex = 4 })
	if not tall then
		Kit.picture(title, "brush", { Position = px(-6, -5), Size = UDim2.new(1, 12, 1, 10) })
	end
	label(title, { Display = true, Position = px(tall and 6 or 16, 0), Size = UDim2.new(1, tall and -10 or -32, 1, 0), TextSize = tall and 23 or 24, TextColor3 = rarityOf(id):Lerp(WHITE, 0.35), TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = tall and LEFT or Enum.TextXAlignment.Center, ZIndex = 2, Text = nameOf(id) })
	local locked = data.Level < ItemData.Weapons[id].LevelReq
	local note = locked and "Pede nível " .. ItemData.Weapons[id].LevelReq or data.Equipment and data.Equipment.Weapon == id and "Equipada" or nil
	button(holder, { AnchorPoint = v2(1, 0), Position = tall and px(w - 8, 111) or px(w - 10, 8), Size = px(tall and 104 or ui.low and 96 or 84, tall and 48 or ui.low and 50 or 42), BackgroundColor3 = C.Blue, TextSize = 22, Text = "VER", ZIndex = 5 }, function()
		see(id)
	end)
	if note then
		label(holder, { Position = tall and px(146, 114) or px(60, 14), Size = px(tall and 130 or w - 160, 38), TextSize = ui.low and 17 or 15, TextColor3 = locked and WARN or C.Gold, TextXAlignment = LEFT, ZIndex = 5, Text = note })
	end
end

local function newSlot(slot, x, y, width, height)
	local panel = frame(ui.window, { Position = px(x, y), Size = px(width, height), BackgroundColor3 = C.Disabled }, 8)
	-- a gold rim says which slot the list fills
	local pick = Kit.picture(panel, "plaque", { Position = px(-8, -8), Size = UDim2.new(1, 16, 1, 16), ImageColor3 = C.Gold, ZIndex = 0 })
	Kit.skin(panel, "plaque", 3, true)
	local tap = make("TextButton", panel, { Name = "Slot" .. slot, Size = scaled(1, 1), BackgroundTransparency = 1, AutoButtonColor = false, Text = "", ZIndex = 1 })
	tap.Activated:Connect(function()
		if not playing and not asked and active ~= slot then
			active = slot
			refresh()
		end
	end)
	local holder = make("Frame", panel, { Size = scaled(1, 1), BackgroundTransparency = 1, ZIndex = 2 })
	local tab = frame(panel, { Position = px(-6, -8), Size = px(48, 40), BackgroundColor3 = C.Gold, ZIndex = 6 }, 6)
	Kit.skin(tab, "button", 3, true, 0.7)
	label(tab, { Display = true, Size = scaled(1, 1), TextSize = 26, ZIndex = 2, Text = tostring(slot) })
	return { panel = panel, holder = holder, tab = tab, pick = pick, width = width, height = height, centre = v2(x + width / 2, y + height / 2) }
end

---------------------------------------------------------------- the way between them
-- Two arrows; each carries the icon of a skill on its tail and pushes it to the other weapon.
local function drawWay()
	local way = ui.way
	way.holder:ClearAllChildren()
	way.walkers = {}
	local one, other = picks[1], picks[2]
	for slot = 1, 2 do
		local id = picks[slot]
		local skill = id and WeaponSkills.On(data, id)
		local color = skill and SkillCard.color(skill) or C.Disabled
		local ahead = slot == 1
		local at = ui.tall and px(ahead and 62 or way.width - 62, way.height / 2) or px(way.width / 2, way.height / 2 + (ahead and -48 or 30))
		local turn = (ui.tall and 90 or 0) + (ahead and 0 or 180)
		local body = arrow(way.holder, { AnchorPoint = MIDDLE, Position = at, Size = ui.tall and px(82, 60) or px(way.width - 4, 62), Rotation = turn, ImageColor3 = color, ImageTransparency = one and other and 0 or 0.5 })
		if one and other then
			local icon = SkillCard.icon(way.holder, skill, { AnchorPoint = MIDDLE, Position = at, Size = px(48, 48), ZIndex = 3 })
			table.insert(way.walkers, { icon = icon, arrow = body, at = at, ahead = ahead and 1 or -1 })
		end
	end
	if one and other then
		local cost = WeaponSkills.Cost(data, one, other)
		local tag = make("Frame", way.holder, { AnchorPoint = MIDDLE, Position = ui.tall and scaled(0.5, 0.5) or px(way.width / 2, way.height / 2 + 92), Size = px(104, 34), BackgroundTransparency = 1, ZIndex = 4 })
		Kit.picture(tag, "brush", { Position = px(-14, -8), Size = UDim2.new(1, 28, 1, 16) })
		Kit.icon(tag, "Hud", "Coin", { Position = px(6, 4), Size = px(26, 26), ZIndex = 2 })
		label(tag, { Display = true, Position = px(36, 0), Size = UDim2.new(1, -40, 1, 0), TextSize = 25, TextColor3 = data.Gold >= cost and COIN or WARN, TextXAlignment = LEFT, TextWrapped = false, ZIndex = 2, Text = tostring(cost) })
	end
end

---------------------------------------------------------------- the list of weapons
local function drawList()
	local list = ui.list
	local signature = carried()
	if ui.listKey ~= signature then
		ui.listKey = signature
		for _, row in pairs(ui.rows or {}) do
			row.row:Destroy()
		end
		ui.rows = {}
		for order, item in ipairs(owned()) do
			local id = item.id
			local skill = WeaponSkills.On(data, id)
			local color = rarityOf(id)
			local row = make("TextButton", list, { Name = id, Size = UDim2.new(1, 0, 0, 62), BackgroundColor3 = color, AutoButtonColor = false, Text = "", LayoutOrder = order })
			Kit.corner(row, 6)
			Kit.skin(row, "strip", 2, true, 0.8)
			SkillCard.icon(row, skill, { AnchorPoint = v2(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = px(46, 46), ZIndex = 2 })
			label(row, { Display = true, Position = px(62, 7), Size = UDim2.new(1, -108, 0, 25), TextSize = 20, TextColor3 = color:Lerp(WHITE, 0.4), TextXAlignment = LEFT, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2, Text = nameOf(id) })
			local need = ItemData.Weapons[id].LevelReq
			local locked = data.Level < need
			local _, tone = SkillCard.element(skill)
			label(row, { Position = px(62, 32), Size = UDim2.new(1, locked and -146 or -108, 0, 20), TextSize = ui.low and 16 or 14, TextColor3 = tone, TextXAlignment = LEFT, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2, Text = skill.Name })
			if locked then
				label(row, { AnchorPoint = v2(1, 0), Position = UDim2.new(1, -20, 0, 32), Size = px(60, 20), TextSize = ui.low and 16 or 14, TextColor3 = WARN, TextXAlignment = RIGHT, TextWrapped = false, ZIndex = 2, Text = "Nv. " .. need })
			end
			local badge = frame(row, { AnchorPoint = v2(1, 0.5), Position = UDim2.new(1, -8, 0.5, locked and -10 or 0), Size = px(34, 30), BackgroundColor3 = C.Gold, Visible = false, ZIndex = 3 }, 5)
			Kit.skin(badge, "button", 2, true, 0.55)
			local number = label(badge, { Display = true, Size = scaled(1, 1), TextSize = 21, ZIndex = 2 })
			row.Activated:Connect(function()
				if picks[active] ~= id then
					choose(active, id)
				end
			end)
			ui.rows[id] = { row = row, badge = badge, number = number }
		end
	end
	for id, row in pairs(ui.rows) do
		local slot = picks[1] == id and 1 or picks[2] == id and 2
		row.badge.Visible = slot ~= nil and slot ~= false
		row.number.Text = tostring(slot or "")
	end
end

---------------------------------------------------------------- the foot: words and the button
local function drawFoot()
	local text, why, ready = verdict()
	ui.ready = ready
	ui.actionText.Text = text
	ui.action.BackgroundColor3 = ready and C.Green or C.Disabled
	ui.hint.Visible = ready
	ui.why.Text = why
	ui.why.TextColor3 = (ready or not (picks[1] and picks[2]) or asked) and C.Text or WARN
	ui.gold.Text = tostring(data.Gold)
end

function refresh()
	if not root or not data or not ui.slots then
		return
	end
	drawList()
	drawSlot(1)
	drawSlot(2)
	drawWay()
	drawFoot()
end

---------------------------------------------------------------- the exchange
local function shock(parent, at, color, reach, delay)
	task.delay(delay or 0, function()
		if not parent.Parent then
			return
		end
		local ring = frame(parent, { AnchorPoint = MIDDLE, Position = at, Size = px(20, 20), BackgroundTransparency = 1, ZIndex = 32 }, "round")
		local line = Kit.stroke(ring, color, 16)
		tween(ring, 0.55, { Size = px(reach, reach) })
		tween(line, 0.55, { Thickness = 0, Transparency = 1 })
		task.delay(0.6, function()
			ring:Destroy()
		end)
	end)
end

-- Both skills leave their weapons, circle each other and strike the other one.
local function play(first, second)
	playing, asked = true, nil
	local mine, window = root, ui.window
	local veil = make("Frame", window, { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = scaled(6, 6), BackgroundColor3 = C.Night, BackgroundTransparency = 1, ZIndex = 28, Active = true })
	tween(veil, 0.2, { BackgroundTransparency = 0.25 })
	local a, b = ui.slots[1].centre, ui.slots[2].centre
	local middle = (a + b) / 2
	local stage = make("Frame", window, { Size = scaled(1, 1), BackgroundTransparency = 1, ZIndex = 30 })
	local light = rays(stage, 900, VIOLET, 1, { Position = px(middle.X, middle.Y) })
	local glow = Kit.picture(stage, "burst", { AnchorPoint = MIDDLE, Position = px(middle.X, middle.Y), Size = px(0, 0), ImageColor3 = WHITE, ZIndex = 4 })
	local flyers = {}
	for i, skill in ipairs({ first, second }) do
		local color = SkillCard.color(skill)
		local holder = make("Frame", stage, { AnchorPoint = MIDDLE, Size = px(132, 132), BackgroundTransparency = 1, ZIndex = 6 })
		Kit.picture(holder, "burst", { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = scaled(1.5, 1.5), ImageColor3 = color })
		SkillCard.icon(holder, skill, { ZIndex = 2 })
		local tail = {}
		for k = 1, 9 do
			tail[k] = Kit.picture(stage, "glint", { AnchorPoint = MIDDLE, Size = px(74 - k * 6, 74 - k * 6), ImageColor3 = k % 3 == 0 and WHITE or color, ImageTransparency = k * 0.08, ZIndex = 5 })
		end
		flyers[i] = { holder = holder, scale = make("UIScale", holder), tail = tail, from = i == 1 and a or b, to = i == 1 and b or a, color = color }
	end
	-- share of the way 0..1 -> place: out, a full turn around the middle, in
	local function path(flyer, t)
		local k = t * t * (3 - 2 * t)
		local straight = flyer.from:Lerp(flyer.to, k)
		local away = flyer.to - flyer.from
		local side = v2(-away.Y, away.X) / away.Magnitude
		return straight + side * math.sin(k * math.pi) * math.min(150, away.Magnitude * 0.42)
	end

	local started, struck, crossed = os.clock(), false, false
	local connection
	connection = RunService.RenderStepped:Connect(function()
		if root ~= mine then
			connection:Disconnect()
			return
		end
		local time = os.clock() - started
		local t = math.clamp((time - 0.22) / 0.78, 0, 1)
		light.ImageTransparency = 1 - math.clamp(time / 0.3, 0, 1) * (time < 1.1 and 0.6 or math.max(0, 0.6 - (time - 1.1) * 1.6))
		for i, flyer in ipairs(flyers) do
			local at = path(flyer, t)
			flyer.holder.Position = px(at.X, at.Y)
			flyer.holder.Rotation = math.sin(time * 26 + i * 3) * 7 * (1 - t)
			flyer.scale.Scale = time < 0.22 and 0.4 + 0.7 * time / 0.22 or 1.1 + 0.35 * math.sin(t * math.pi)
			for k, glint in ipairs(flyer.tail) do
				local behind = path(flyer, math.max(0, t - k * 0.035))
				glint.Position = px(behind.X, behind.Y)
				glint.Rotation = time * 240 + k * 40
				glint.Visible = t > k * 0.035 and t < 1
			end
		end
		if t >= 0.5 and not crossed then
			crossed = true
			glow.Size = px(330, 330)
			tween(glow, 0.4, { Size = px(60, 60), ImageTransparency = 1, Rotation = 70 })
			shock(stage, px(middle.X, middle.Y), WHITE, 640)
		end
		if t >= 1 and not struck then
			struck = true
			veil:Destroy()
			refresh() -- the cards already carry the new skills
			for _, flyer in ipairs(flyers) do
				flyer.holder.Visible = false
				shock(stage, px(flyer.to.X, flyer.to.Y), flyer.color, 420)
				shock(stage, px(flyer.to.X, flyer.to.Y), WHITE, 300, 0.08)
				for n = 1, 10 do
					local angle = n / 10 * math.pi * 2 + n % 2 * 0.3
					local spark = Kit.picture(stage, "glint", { AnchorPoint = MIDDLE, Position = px(flyer.to.X, flyer.to.Y), Size = px(56, 56), ImageColor3 = n % 3 == 0 and WHITE or flyer.color, ZIndex = 7 })
					tween(spark, 0.6, { Position = px(flyer.to.X + math.cos(angle) * 190, flyer.to.Y + math.sin(angle) * 170), Size = px(8, 8), Rotation = 160 })
				end
			end
			for _, slot in ipairs(ui.slots) do
				local pop = slot.panel:FindFirstChildOfClass("UIScale") or make("UIScale", slot.panel)
				pop.Scale = 1.07
				tween(pop, 0.35, { Scale = 1 }, BACK)
			end
			local banner = make("Frame", stage, { AnchorPoint = MIDDLE, Position = px(middle.X, ui.tall and middle.Y or middle.Y - ui.slots[1].height * 0.3), Size = px(ui.tall and 400 or 500, 92), BackgroundTransparency = 1, ZIndex = 9 })
			Kit.picture(banner, "brush")
			local words = label(banner, { Display = true, Size = scaled(1, 1), TextSize = ui.tall and 33 or 42, TextColor3 = WHITE, TextWrapped = false, ZIndex = 2, Text = "HABILIDADES TROCADAS!" })
			Kit.gradient(words, WHITE, C.Gold)
			local pop = make("UIScale", banner, { Scale = 0.4 })
			tween(pop, 0.3, { Scale = 1 }, BACK)
			task.delay(PLAY - 0.2, function()
				tween(pop, 0.18, { Scale = 0 })
			end)
			playing, swapped = false, true
			refresh()
		end
		if time > PLAY + 1 then
			connection:Disconnect()
			stage:Destroy()
		end
	end)
end

local function send()
	if not root or playing or asked or not select(3, verdict()) then
		return
	end
	local one, other = picks[1], picks[2]
	local mine = { one = one, other = other, first = WeaponSkills.IdOn(data, one), second = WeaponSkills.IdOn(data, other) }
	asked = mine
	Remotes.Get("RequestSwapSkill"):FireServer(one, other)
	drawFoot()
	task.delay(PATIENCE, function() -- refused: the reason came as a message
		if asked == mine then
			asked = nil
			refresh()
		end
	end)
end

---------------------------------------------------------------- the window
-- One weapon is not enough: where the others come from, each with a weapon found there.
local WAYS = {
	{ "LOJA", "Compre armas com o seu ouro, à esquerda da fonte.", C.Gold, function(item)
		return not item.CraftOnly and item.Price > 0
	end },
	{ "FORJA", "Junte materiais e forje armas raras, ao lado deste altar.", C.Ember, function(item)
		return item.CraftOnly
	end },
	{ "PORTAIS", "Os monstros das masmorras também deixam armas cair.", VIOLET, function(item)
		return item.Drop
	end },
}

-- The best weapon of a way that the player does not have; `shown` ones are not repeated.
local function example(fits, shown)
	local best
	for id, item in pairs(ItemData.Weapons) do
		if fits(item) and not shown[id] and not data.OwnedWeapons[id] and (not item.Class or item.Class == data.Class) and (not best or item.BaseDamage > ItemData.Weapons[best].BaseDamage) then
			best = id
		end
	end
	return best
end

local function drawPoor(window, wide, high, top)
	local tall = ui.tall
	label(window, { Display = true, Position = px(26, top), Size = px(wide - 52, 34), TextSize = 28, TextColor3 = COIN, Text = "O altar precisa de duas armas" })
	label(window, { Position = px(30, top + 34), Size = px(wide - 60, tall and 44 or 28), TextSize = 16, Text = "Aqui duas armas suas trocam de habilidade e nada se perde. Consiga mais uma e volte!" })
	local first = top + (tall and 86 or 70)
	local gap = 14
	local width = tall and wide - 36 or (wide - 40 - 2 * gap) / 3
	local height = tall and 138 or high - first - 18
	local shown = {}
	for i, way in ipairs(WAYS) do
		local color = way[3]
		local card = frame(window, { Position = tall and px(18, first + (i - 1) * (height + gap)) or px(20 + (i - 1) * (width + gap), first), Size = px(width, height), BackgroundColor3 = color }, 8)
		Kit.skin(card, "plaque", 3, true)
		local art = make("Frame", card, { Position = px(8, 8), Size = tall and px(130, height - 16) or px(width - 16, height - 106), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2 })
		local wideArt, highArt = art.Size.X.Offset, art.Size.Y.Offset
		rays(art, math.max(wideArt, highArt) * 1.35, color, 0.55)
		local id = example(way[4], shown)
		if id then
			shown[id] = true
			HeroArt.turn(26, HeroArt.weapon(make("Frame", art, { Size = scaled(1, 1), BackgroundTransparency = 1, ZIndex = 2 }), data.Class, id, wideArt > highArt * 1.15 and 58 or 32))
		end
		label(card, { Display = true, Position = tall and px(150, 18) or px(0, height - 98), Size = tall and px(width - 166, 32) or px(width, 32), TextSize = 29, TextColor3 = color:Lerp(WHITE, 0.3), TextXAlignment = tall and LEFT or Enum.TextXAlignment.Center, ZIndex = 3, Text = way[1] })
		label(card, { Position = tall and px(150, 52) or px(20, height - 66), Size = tall and px(width - 170, 70) or px(width - 40, 52), TextSize = 16, TextXAlignment = tall and LEFT or Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 3, Text = way[2] })
	end
end

local function build(animate)
	if root then
		root:Destroy()
	end
	holding = nil
	root = make("Frame", gui, { Size = scaled(1, 1), BackgroundColor3 = C.Night, BackgroundTransparency = 0.45, Active = true })
	local screen = gui.AbsoluteSize
	local tall = screen.Y > screen.X
	local wide, high, fit
	if tall then
		wide = 440
		fit = math.min(1.3, (screen.X - 18) / wide)
		high = math.min(900, (screen.Y - 40) / fit)
	else
		wide = 1010
		fit = math.min(1.12, (screen.X - 28) / wide, math.max(0.8, (screen.Y - 64) / 600))
		high = math.min(600, (screen.Y - 30) / fit)
	end
	local poor = #owned() < 2
	if poor then -- less to show
		high = math.min(tall and 636 or 470, high)
	end
	local low = high < 440
	local holder = make("Frame", root, { AnchorPoint = MIDDLE, Position = scaled(0.5, 0.5), Size = px(wide, high), BackgroundTransparency = 1 })
	local scale = make("UIScale", holder, { Scale = fit })
	if animate then
		scale.Scale = fit * 0.7
		tween(scale, 0.28, { Scale = fit }, BACK)
	end
	rays(holder, 1500, VIOLET, 0.82)
	local window = frame(holder, { Size = scaled(1, 1), BackgroundColor3 = C.Night, ZIndex = 2 }, 10)
	Kit.stroke(window, C.Gold, 4)
	Kit.skin(window, "panel", 28)
	ui = { window = window, tall = tall, low = low, fit = fit }

	local head = low and 46 or 60
	local title = label(window, { Display = true, Position = px(22, low and 8 or 12), Size = px(300, 38), TextSize = low and 31 or 36, TextColor3 = WHITE, TextXAlignment = LEFT, TextWrapped = false, Text = "ALTAR DAS RUNAS" })
	Kit.gradient(title, WHITE, VIOLET:Lerp(WHITE, 0.35))
	if not tall then
		label(window, { Position = px(290, low and 10 or 14), Size = px(wide - 290 - 210, 36), TextSize = low and 17 or 15, TextColor3 = C.Muted, TextXAlignment = LEFT, Text = "Duas armas trocam de habilidade entre si. Nada se perde." })
	end
	Kit.icon(window, "Hud", "Coin", { AnchorPoint = v2(1, 0), Position = px(wide - 158, low and 12 or 17), Size = px(28, 28) })
	ui.gold = label(window, { Display = true, Position = px(wide - 152, low and 10 or 14), Size = px(80, 34), TextSize = 24, TextColor3 = COIN, TextXAlignment = LEFT, TextWrapped = false, Text = tostring(data.Gold) })
	-- never smaller than a finger
	button(window, { AnchorPoint = v2(1, 0), Position = px(wide - 10, low and 4 or 8), Size = px(math.max(52, 44 / fit), math.max(42, 40 / fit)), BackgroundColor3 = C.Red, TextSize = 27, Text = "X", ZIndex = 5 }, function()
		close()
	end)
	if poor then
		drawPoor(window, wide, high, head + (low and 0 or 8))
		return
	end

	-- measures of the columns, or of the rows when upright
	local foot = tall and 146 or low and 66 or 84
	local listAt, listSize, slots, way
	if tall then
		local slotHigh, gap = 164, 66
		slots = { { 16, head, wide - 32, slotHigh }, { 16, head + slotHigh + gap, wide - 32, slotHigh } }
		way = { 16, head + slotHigh, wide - 32, gap }
		local y = head + slotHigh * 2 + gap + 12
		listAt, listSize = px(16, y), px(wide - 32, high - y - foot)
	else
		local listWide, between = 276, 104
		local slotWide = (wide - 32 - listWide - 16 - between) / 2
		local slotHigh = high - head - foot - 8
		local x = 16 + listWide + 16
		slots = { { x, head + 4, slotWide, slotHigh }, { x + slotWide + between, head + 4, slotWide, slotHigh } }
		way = { x + slotWide, head + 4, between, slotHigh }
		listAt, listSize = px(16, head + 4), px(listWide, slotHigh)
	end
	local rack = frame(window, { Position = listAt, Size = listSize, BackgroundColor3 = C.Gold }, 8)
	Kit.skin(rack, "plaque", 3, true)
	ui.list = make("ScrollingFrame", rack, { Position = px(8, 8), Size = UDim2.new(1, -14, 1, -16), BackgroundTransparency = 1, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = C.Gold, ScrollingDirection = Enum.ScrollingDirection.Y })
	make("UIListLayout", ui.list, { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })
	make("UIPadding", ui.list, { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 9), PaddingBottom = UDim.new(0, 3) })
	local wayHolder = make("Frame", window, { Position = px(way[1], way[2]), Size = px(way[3], way[4]), BackgroundTransparency = 1, ZIndex = 4 })
	ui.way = { holder = wayHolder, width = way[3], height = way[4], walkers = {} }
	ui.slots = {}
	for i, s in ipairs(slots) do
		ui.slots[i] = newSlot(i, table.unpack(s))
	end

	-- the button fills while it is held
	local actionWide = tall and wide - 32 or 330
	local actionHigh = low and 52 or 62
	ui.why = label(window, { Position = tall and px(20, high - foot + 6) or px(22, high - foot + 2), Size = tall and px(wide - 40, 62) or px(wide - 48 - actionWide - 16, foot - 14), TextSize = low and 18 or 16, TextXAlignment = tall and Enum.TextXAlignment.Center or LEFT })
	ui.action, ui.actionText = button(window, { Position = px(wide - 16 - actionWide, high - actionHigh - (low and 10 or 14)), Size = px(actionWide, actionHigh), BackgroundColor3 = C.Disabled, TextSize = low and 27 or 30, ZIndex = 3 })
	ui.action.Name = "Exchange"
	ui.actionText.Size, ui.actionText.ZIndex = UDim2.new(1, 0, 1, -14), 3
	ui.hint = label(ui.action, { AnchorPoint = v2(0.5, 1), Position = UDim2.new(0.5, 0, 1, -7), Size = UDim2.new(1, -20, 0, 16), TextSize = 14, ZIndex = 3, Visible = false, Text = "segure para confirmar" })
	ui.fill = frame(ui.action, { Position = px(7, 6), Size = UDim2.new(0, 0, 1, -12), BackgroundColor3 = WHITE, BackgroundTransparency = 0.45, ZIndex = 2 }, 4)
	local function touches(input)
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.ButtonA
	end
	ui.action.InputBegan:Connect(function(input)
		if touches(input) and ui.ready then
			holding = os.clock()
		end
	end)
	ui.action.InputEnded:Connect(function(input) -- also when the finger or the mouse leaves it
		if touches(input) or input.UserInputType == Enum.UserInputType.MouseMovement then
			holding = nil
		end
	end)
	refresh()
end

local function open()
	local character = player.Character
	local body = character and character:FindFirstChild("HumanoidRootPart")
	if root or not body or not data or not data.Class or Kit.Trading then
		return
	end
	Kit.ClosePanel()
	Kit.Busy = true
	openedBy, openedAt = character, body.Position
	-- the weapon in his hands comes first
	local hand = data.Equipment and data.Equipment.Weapon
	picks, active, swapped = {}, 1, false
	if hand and data.OwnedWeapons[hand] and ItemData.Weapons[hand] then
		picks[1], active = hand, 2
	end
	build(true)
end

---------------------------------------------------------------- events
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "SkillAltarPrompt" then
		open()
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
	for slot = 1, 2 do -- sold or traded away
		if picks[slot] and not data.OwnedWeapons[picks[slot]] then
			picks[slot] = nil
		end
	end
	local job = asked
	if job and WeaponSkills.IdOn(data, job.one) == job.second and WeaponSkills.IdOn(data, job.other) == job.first then
		play(WeaponSkills.Get(data.Class, job.first), WeaponSkills.Get(data.Class, job.second))
	elseif not ui.slots then
		if #owned() >= 2 then
			build(false)
		end
	elseif not playing then
		refresh()
	end
end)

gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	if root and gui.AbsoluteSize.X > 1 then
		playing = false
		build(false)
	end
end)

RunService.RenderStepped:Connect(function()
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
	if not ui.slots then
		return
	end
	-- the arrows push, the icons follow a moment later
	for _, walker in ipairs(ui.way.walkers) do
		local time = os.clock() * 5
		local push, late = math.max(0, math.sin(time)) * 7, math.max(0, math.sin(time - 0.5)) * 7
		local tail = ui.tall and 16 or 26
		walker.arrow.Position = walker.at + (ui.tall and px(0, push * walker.ahead) or px(push * walker.ahead, 0))
		walker.icon.Position = walker.at + (ui.tall and px(0, (late - tail) * walker.ahead) or px((late - tail) * walker.ahead, 0))
	end
	local done = 0
	if holding and ui.ready and not Kit.Showing then
		done = math.min(1, (os.clock() - holding) / HOLD)
		if done >= 1 then
			holding = nil
			send()
		end
	end
	ui.fill.Size = UDim2.new(done, -14 * done, 1, -12)
	ui.fill.Visible = done > 0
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
