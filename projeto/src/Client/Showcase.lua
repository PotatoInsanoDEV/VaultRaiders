--!optimize 2
-- Live full-screen demonstration of a skill, a weapon or a skin: the player's class on a
-- stage far above the world (ShowStage), doing the real thing again and again. Only the
-- local camera travels; the real hero stays where he is and cannot act meanwhile.
--
--   Showcase.open({ class, weapon, skin, skill, title, rarity, chapter })   all optional, returns at once
--       skill = skill id; the weapon's own one when missing. skin alone = pose, run and fight.
--       weapon = the weapon in his hand first, then the skill; with a skill given it
--       begins with the skill, unless chapter = "weapon".
--       title, rarity = what is written above; the item's own when missing
--   Showcase.close()        gives camera, controls and interface back; safe at any time
--   Showcase.isOpen()

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local ClassData = require(Modules:WaitForChild("ClassData"))
local ItemData = require(Modules:WaitForChild("ItemData"))
local WeaponSkills = require(Modules:WaitForChild("WeaponSkills"))
local Client = script.Parent
local Kit = require(Client:WaitForChild("HudKit"))
local SkillCard = require(Client:WaitForChild("SkillCard"))
local SkillIcons = require(Client:WaitForChild("SkillIcons"))

local Showcase = {}

local player = Players.LocalPlayer
local C = Kit.Colors
local make, label = Kit.make, Kit.label
local v2, v3 = Vector2.new, Vector3.new
local px = UDim2.fromOffset
local sin, cos, rad, clamp = math.sin, math.cos, math.rad, math.clamp
local WHITE = Color3.new(1, 1, 1)
local FEET = 3 -- studs from the root to the floor
local FOV = 38
local PATIENCE = 14 -- seconds to wait for a drawing before the show begins without it
local STRAY = 40 -- the real hero was taken somewhere else
local VER = Color3.fromRGB(150, 62, 232)

local current -- the open session
local stage

-- arrow that goes around, for the camera buttons
for side, name in pairs({ [-1] = "show/left", [1] = "show/right" }) do
	Kit.define(name, { glow = C.Gold, glowLight = WHITE }, function(pen)
		local points, head = {}, {}
		for i = 0, 10 do
			local a = rad(200 - i * 17)
			points[i + 1] = v2(50 + cos(a) * 34 * side, 58 - sin(a) * 26)
		end
		pen.line(points, 22, pen.ink)
		pen.line(points, 13, pen.hot)
		for i, p in ipairs({ { 64, 60 }, { 98, 54 }, { 86, 90 } }) do
			head[i] = v2(50 + (p[1] - 50) * side, p[2])
		end
		pen.shape(head, pen.hot, pen.gold)
	end)
end

---------------------------------------------------------------- what is shown
-- Everything an "open" needs to know, with the gaps filled.
local function describe(o)
	local character = player.Character
	local own = character and character:GetAttribute("Class")
	local class = o.class or own or "Warrior"
	local about = { class = class, weapon = o.weapon, skin = o.skin }
	if o.weapon or o.skill then
		about.skill = WeaponSkills.Get(class, o.skill or o.weapon)
	end
	about.kind = o.skin and not about.skill and "skin" or o.weapon and "weapon" or "skill"
	if not about.skin and character and own == class then
		about.skin = character:GetAttribute("Skin") -- as he looks now
	end
	if about.kind == "skin" then
		about.weapon = character and own == class and character:GetAttribute("Weapon") or "RustySword"
		about.skill = WeaponSkills.Get(class, character and own == class and character:GetAttribute("WeaponSkill") or about.weapon)
	end
	about.skill = about.skill or WeaponSkills.Get(class, "RustySword")
	about.weapon = about.weapon or about.skill.Id
	local item = about.kind == "skin" and ItemData.Skins[o.skin] or about.kind == "weapon" and ItemData.Weapons[o.weapon]
	about.title = o.title or about.kind == "skin" and item and item.DisplayName or about.kind == "weapon" and ItemData.NameFor(o.weapon, class) or about.skill.Name
	about.rarity = o.rarity or item and item.Rarity or about.skill.Rarity
	about.first = about.kind == "weapon" and (o.chapter == "weapon" or not o.skill) and "weapon" or about.kind == "skin" and "pose" or "skill"
	return about
end

---------------------------------------------------------------- the hero on the stage
local function newHero(about, folder)
	local Heroes = Client:WaitForChild("Heroes")
	local Body, Arsenal, Motion = require(Heroes:WaitForChild("Body")), require(Heroes:WaitForChild("Arsenal")), require(Heroes:WaitForChild("Motion"))
	local character = Instance.new("Model")
	character.Name = "ShowHero"
	local root = make("Part", character, { Name = "HumanoidRootPart", Size = v3(2, 2, 1), Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false })
	character.PrimaryPart = root
	for name, value in pairs({ Class = about.class, Weapon = about.weapon, WeaponSkill = about.skill.Id, Skin = about.skin or nil }) do
		character:SetAttribute(name, value)
	end
	local look = Body.create(about.class, root.CFrame * CFrame.new(0, -FEET, 0), about.skin)
	local weapon = Arsenal.create(look, about.class, about.weapon) or look:FindFirstChild("ClassWeapon")
	local joint = Instance.new("Weld")
	joint.Part0, joint.Part1, joint.C0 = root, look.Base, CFrame.new(0, -FEET, 0)
	joint.Parent = look.Base
	look.Parent = character
	Body.outline(look)
	character.Parent = folder
	local hero = {
		character = character, root = root, look = look, weapon = weapon, class = about.class, motion = Motion,
		size = Body.Height[about.class] / 6.5, motors = Motion.motors(look), speed = 0, moving = 0, phase = 0,
	}
	hero.home = CFrame.new()
	return hero
end

-- What may come late or fail: the show goes on without it.
local function dress(hero, about, folder)
	local ok, problem = pcall(function()
		local WeaponAura = require(Client:WaitForChild("WeaponAura", 5))
		hero.aura = WeaponAura.wear(hero.weapon or hero.look.ClassWeapon, about.class, about.weapon, { live = true, mine = true })
	end)
	if not ok then
		warn("[Showcase] aura: " .. tostring(problem))
	end
	if about.skin then
		ok, problem = pcall(function()
			local SkinLook = require(Client:WaitForChild("SkinLook", 5))
			hero.skin = SkinLook.wear(hero.look, about.class, about.skin, { share = 1, parent = folder })
			if hero.skin then
				SkinLook.settle(hero.skin, true, false)
			end
			hero.skinLook = SkinLook
			hero.wings = require(Client:WaitForChild("Skins"):WaitForChild("Wings"))
		end)
		if not ok then
			warn("[Showcase] visual: " .. tostring(problem))
		end
	end
end

local function removeHero(hero)
	if hero.skin then
		pcall(hero.skinLook.remove, hero.skin)
	end
	if hero.aura then
		pcall(hero.aura.stop, hero.aura)
	end
	hero.character:Destroy()
end

local function act(hero, action, skill)
	hero.action, hero.actedAt = action, os.clock()
	hero.hold, hero.lap = hero.motion.hold(skill)
	if hero.aura then
		pcall(hero.aura.swing, hero.aura, skill and skill.Contact + hero.hold + 0.25 or 0.4, skill and 1.6 or 1)
	end
end

-- Pose of this moment; like HeroAnimator, after the default animations.
local function pose(hero, now, dt)
	local Motion = hero.motion
	hero.moving += ((hero.speed > 1 and 1 or 0) - hero.moving) * (1 - math.exp(-dt * 11))
	hero.phase += dt * (4 + hero.speed * 0.42)
	local posed = Motion.idle(hero.class, now)
	if hero.moving > 0.02 then
		posed = Motion.blend(posed, Motion.run(hero.class, hero.phase, clamp(hero.speed / 16, 0.4, 1.15)), hero.moving)
	end
	if hero.action then
		local acted = Motion.act(hero.class, hero.action, now - hero.actedAt, posed, hero.hold, hero.lap)
		if not acted then
			hero.action = nil
		end
		posed = acted or posed
	end
	Motion.apply(hero.motors, posed, hero.size)
	if hero.skin and hero.skin.wings then
		local fold = hero.speed > 1 and 0.7 or hero.action and 0.6 or 0
		hero.wings.beat(hero.skin.wings, dt, fold)
	end
end

---------------------------------------------------------------- where everybody stands
-- Places around `center` for the dummies, relative to the middle of the stage. The skill
-- goes along -Z. Returns hero, target, dummies, order of hits (Chain, Volley), camera angle.
local function arrange(skill, upright)
	local range, radius = skill.Range or 0, skill.Radius or 8
	local kind = skill.Kind
	local function around(center, reach, angles)
		local list = {}
		for i, degrees in ipairs(angles) do
			list[i] = center + v3(sin(rad(degrees)), 0, -cos(rad(degrees))) * reach
		end
		return list
	end
	if range <= 0 then -- around the hero
		return Vector3.zero, Vector3.zero, around(Vector3.zero, clamp(radius * 0.62, 6, 15), { -38, 34, 152 }), nil, upright and 158 or 148
	end
	if kind == "Line" or kind == "Dash" then
		local from = v3(0, 0, range / 2)
		local side = math.min((skill.Width or 6) * 0.22, 2.4)
		return from, from - v3(0, 0, range), { from + v3(side, 0, -range * 0.4), from + v3(-side, 0, -range * 0.62), from + v3(side * 0.6, 0, -range * 0.86) }, nil, upright and 22 or 58
	elseif kind == "Chain" then
		local from, list = v3(0, 0, math.min(range, 30) / 2), {}
		local hop = math.min(skill.Hop or 14, 13)
		for i, spot in ipairs({ { -0.32, 0.5 }, { 0.5, 0.92 }, { -0.52, 1.35 }, { 0.42, 1.8 } }) do
			list[i] = from + v3(spot[1] * hop, 0, -spot[2] * hop - 3)
		end
		local order = {}
		for i = 1, skill.Hits or 4 do
			order[i] = i <= 4 and i or 8 - i > 0 and 8 - i or (i - 1) % 4 + 1
		end
		return from, from - v3(0, 0, range), list, order, upright and 20 or 52
	elseif kind == "Volley" then
		local reach = math.min(range * 0.75, 26)
		local from = v3(0, 0, reach / 2)
		local list, order = around(from, reach, { 0, -20, 20, -40, 40 }), {}
		for i = 1, skill.Hits or 5 do
			order[i] = (i - 1) % 5 + 1
		end
		return from, from - v3(0, 0, range), list, order, upright and 14 or 38
	end
	-- an area some way ahead: a little nearer than it reaches, to see both well
	local far = math.min(range, math.max(radius + 9, 22))
	local from = v3(0, 0, far / 2)
	return from, from - v3(0, 0, far), around(from - v3(0, 0, far), clamp(radius * 0.52, 4.5, 11), { 20, 140, 262 }), nil, upright and 24 or 56
end

-- Moment and dummies of every blow, and what is written over them.
local function blows(skill, order, count)
	local list = {}
	local ticks = order and #order or skill.Ticks or 1
	for n = 1, skill.Damage and ticks or 0 do
		local hit = { at = skill.Contact + (n - 1) * (skill.Interval or 0), power = clamp((skill.Damage or 20) / 90, 0.35, 1.3) }
		if order then
			hit.targets = { order[n] }
		else
			hit.targets = {}
			for i = 1, count do
				hit.targets[i] = i
			end
		end
		list[n] = hit
	end
	return list
end

local function lengthOf(skill)
	return skill.Contact + math.max(((skill.Ticks or skill.Hits or 1) - 1) * (skill.Interval or 0), skill.Duration or 0)
end

---------------------------------------------------------------- the interface
local function hint(parent, props)
	props.Display, props.TextSize, props.TextColor3 = true, props.TextSize or 18, props.TextColor3 or C.Muted
	return label(parent, props)
end

-- What a skin brings, read from what the hero really wears.
local function skinCard(parent, session, width)
	local about, hero = session.about, session.hero
	local skin = ItemData.Skins[about.skin]
	local color = ItemData.Rarity[skin.Rarity].Color
	local parts = { "Cores próprias", "Adornos" }
	local worn = hero and hero.skin
	if worn then
		if worn.wings then
			table.insert(parts, "Asas vivas")
		end
		if #worn.circle > 0 then
			table.insert(parts, "Círculo mágico")
		end
		if #worn.relics > 0 then
			table.insert(parts, "Relíquias em órbita")
		end
		if worn.tier >= 3 then
			table.insert(parts, "Aura de energia")
			table.insert(parts, "Efeito ao usar poder")
		end
	end
	local rows = {}
	local x, row = 0, 0
	for _, text in ipairs(parts) do
		local wide = math.ceil(SkillCard.letters(text) * 8.4 + 22)
		if x > 0 and x + wide > width - 32 then
			x, row = 0, row + 1
		end
		table.insert(rows, { text, x, row, wide })
		x += wide + 6
	end
	local card = Kit.frame(parent, { Size = px(width, 60 + (row + 1) * 30), BackgroundColor3 = color }, 8)
	Kit.skin(card, "plaque", 3, true, 0.9)
	label(card, { Display = true, Position = px(18, 12), Size = px(width - 36, 28), TextSize = 23, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2, Text = "O que vem no visual" })
	for _, chip in ipairs(rows) do
		local back = Kit.frame(card, { Position = px(17 + chip[2], 46 + chip[3] * 30), Size = px(chip[4], 25), BackgroundColor3 = C.Card, ZIndex = 2 }, 5)
		Kit.stroke(back, color, 1.5, 0.35)
		label(back, { Size = UDim2.fromScale(1, 1), TextSize = 14, TextWrapped = false, ZIndex = 2, Text = chip[1] })
	end
	return card
end

local setChapter

-- Draws the buttons and texts for the present size of the screen and tells the free
-- rectangle for the camera.
local function draw(session)
	local gui, about = session.gui, session.about
	local screen = gui.AbsoluteSize
	if screen.X < 1 then
		return
	end
	if session.front then
		session.front:Destroy()
	end
	local W, H = screen.X, screen.Y
	local upright = H > W
	session.upright = upright
	local top = GuiService:GetGuiInset().Y
	local front = make("Frame", gui, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 })
	session.front = front
	local big = clamp(math.min(W / 1180, H / 660), 1, 1.35)
	for _, side in ipairs({ 0, 1 }) do -- darkness for the letters
		local bar = make("Frame", front, { AnchorPoint = v2(0, side), Position = UDim2.fromScale(0, side), Size = UDim2.new(1, 0, 0, (side == 0 and 110 or 90) * big), BackgroundColor3 = C.Night, ZIndex = 1 })
		make("UIGradient", bar, { Rotation = side == 0 and 90 or -90, Transparency = NumberSequence.new(0.25, 1) })
	end

	local grade = ItemData.Rarity[about.rarity]
	local bright = grade.Color:Lerp(WHITE, 0.25)
	local cardWide = upright and math.min(W - 24, 420) or 340
	local card = about.kind == "skin" and skinCard(front, session, cardWide) or SkillCard.new(front, about.skill, { Width = cardWide })
	card.ZIndex = 4
	make("UIScale", card, { Scale = big })
	local cardTall = card.Size.Y.Offset * big
	local column = upright and 0 or cardWide * big + 30

	-- title
	local middle, titleTop = (W - column) / 2, upright and top + 2 or 8
	local titleSize = clamp((W - column - 40) / (SkillCard.letters(about.title) * 0.5), 22, 38 * big)
	label(front, { Display = true, AnchorPoint = v2(0.5, 0), Position = px(middle, titleTop), Size = px(W - column - 20, titleSize + 4), TextSize = titleSize, TextColor3 = WHITE, TextWrapped = false, ZIndex = 4, Text = Kit.upper(about.title) })
	local rarityName = SkillCard.rarityName(about.rarity)
	label(front, { Display = true, AnchorPoint = v2(0.5, 0), Position = px(middle, titleTop + titleSize + 4), Size = px(300, 24), TextSize = 20, TextColor3 = bright, TextWrapped = false, ZIndex = 4, Text = rarityName .. " • " .. Kit.upper(ClassData[about.class].DisplayName) })
	local freeTop = titleTop + titleSize + 34

	-- foot: back, camera, again
	local tall = math.max(46, 48 * big)
	local foot = H - tall / 2 - (upright and 18 or 12)
	local function button(x, width, text, color, onClick)
		return Kit.button(front, { AnchorPoint = v2(0.5, 0.5), Position = px(x, foot), Size = px(width, tall), BackgroundColor3 = color, TextSize = 22, Text = text, ZIndex = 4 }, onClick)
	end
	local backWide, againWide = 122 * big, 136 * big
	if upright then -- four buttons side by side on a narrow phone
		local words = W - 60 - 2 * tall
		backWide, againWide = math.min(backWide, words * 0.47), math.min(againWide, words * 0.53)
	end
	button(14 + backWide / 2, backWide, "VOLTAR", C.Red, Showcase.close)
	local center = upright and (W + backWide + 8) / 2 or math.max(middle, backWide + 40 + againWide / 2 + tall)
	button(center, againWide, "REPETIR", C.Green, function()
		session.again()
	end)
	for side, name in pairs({ [-1] = "show/left", [1] = "show/right" }) do
		local turn = button(center + side * (againWide / 2 + tall / 2 + 8), tall, "", C.Blue, function()
			session.turn += side * 45
		end)
		Kit.picture(turn, name, { AnchorPoint = v2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = px(tall * 0.66, tall * 0.66), ZIndex = 5 })
	end
	if not UserInputService.TouchEnabled and not upright then
		hint(front, { AnchorPoint = v2(0.5, 1), Position = px(center, foot - tall / 2 - 4), Size = px(300, 22), TextSize = 16, ZIndex = 4, Text = "Arraste para girar a câmera" })
	end

	-- chapters
	session.tabs = {}
	local chapters = session.chapters
	local tabTall, tabsTop = 42 * big, upright and freeTop or 0
	local room = upright and W - 24 or cardWide * big
	local left = upright and 12 or W - 16 - room
	local tabbed = #chapters > 1
	if upright then
		card.AnchorPoint, card.Position = v2(0.5, 1), px(W / 2, foot - tall / 2 - 12)
	else
		local whole = cardTall + (tabbed and tabTall + 12 or 0)
		tabsTop = math.max(top + 6, (H - whole) * 0.42)
		if tabsTop + whole > H - 8 then
			tabsTop = math.max(8, H - 8 - whole)
		end
		card.AnchorPoint, card.Position = v2(1, 0), px(W - 16, tabsTop + (tabbed and tabTall + 12 or 0))
	end
	for i, chapter in ipairs(tabbed and chapters or {}) do
		local wide = (room - 8 * (#chapters - 1)) / #chapters
		local tab = Kit.button(front, { Position = px(left + (i - 1) * (wide + 8), tabsTop), Size = px(wide, tabTall), BackgroundColor3 = C.Card, TextSize = 20, Text = chapter.name, ZIndex = 4 }, function()
			session.chosen = true
			setChapter(session, chapter.id)
		end)
		session.tabs[chapter.id] = tab
	end
	session.paintTabs = function()
		for id, tab in pairs(session.tabs) do
			tab.BackgroundColor3 = id == session.chapter and VER or C.Card
		end
	end
	session.paintTabs()

	-- free rectangle in pixels
	session.free = upright and { 0, freeTop + (tabbed and tabTall or 0) + 4, W, H - 24 - tall - cardTall - 18 } or { 8, freeTop - 6, W - column, H - tall - 26 }
	session.screen = screen
end

---------------------------------------------------------------- camera
-- Moves back along the angle until every point fits into the free rectangle.
local function frameOf(session, points, around, above)
	local screen, free = session.screen, session.free
	local ty = math.tan(rad(FOV / 2))
	local tx = ty * screen.X / screen.Y
	local l, r = (free[1] / screen.X * 2 - 1) * tx, (free[3] / screen.X * 2 - 1) * tx
	local b, t = (1 - free[4] / screen.Y * 2) * ty, (1 - free[2] / screen.Y * 2) * ty
	local a, e = rad(around), rad(above)
	local back = v3(sin(a) * cos(e), sin(e), cos(a) * cos(e))
	local right = v3(cos(a), 0, -sin(a))
	local up = back:Cross(right)
	local far = 0
	local x0, x1, y0, y1 = math.huge, -math.huge, math.huge, -math.huge
	local spots = {}
	for i, p in ipairs(points) do
		local x, y, z = p:Dot(right), p:Dot(up), -p:Dot(back)
		spots[i] = { x, y, z }
		x0, x1 = math.min(x0, x - l * z), math.max(x1, x - r * z)
		y0, y1 = math.min(y0, y - b * z), math.max(y1, y - t * z)
	end
	far = math.max((x1 - x0) / (r - l), (y1 - y0) / (t - b), 10)
	-- the freedom left over is shared by both sides
	local cx0, cx1, cy0, cy1 = -math.huge, math.huge, -math.huge, math.huge
	for _, s in ipairs(spots) do
		local depth = s[3] + far
		cx0, cx1 = math.max(cx0, s[1] - r * depth), math.min(cx1, s[1] - l * depth)
		cy0, cy1 = math.max(cy0, s[2] - t * depth), math.min(cy1, s[2] - b * depth)
	end
	return right * (cx0 + cx1) / 2 + up * (cy0 + cy1) / 2 + back * far, right, up, back
end

---------------------------------------------------------------- chapters
local function box(list, center, wide, tall)
	for _, x in ipairs({ -wide, wide }) do
		for _, z in ipairs({ -wide, wide }) do
			table.insert(list, center + v3(x, 0, z))
			table.insert(list, center + v3(x, tall, z))
		end
	end
	return list
end

local function place(hero, at, facing)
	hero.root.CFrame = CFrame.lookAt(stage.Center + at + v3(0, FEET, 0), stage.Center + facing + v3(0, FEET, 0))
end

local function stopCast(session)
	if session.cast and session.cast.stop then
		pcall(session.cast.stop)
	end
	session.cast, session.hits = nil, nil
end

local function cast(session)
	stopCast(session)
	local skill, hero, plan = session.about.skill, session.hero, session.plan
	place(hero, plan.hero, plan.hero + v3(0, 0, -10))
	local origin = hero.root.CFrame
	local target = stage.Center + plan.target + v3(0, FEET, 0)
	local aimed = nil
	if plan.order then
		aimed = {}
		for i, index in ipairs(plan.order) do
			aimed[i] = plan.models[index]
		end
	end
	hero.character:SetAttribute("Action", "Skill" .. skill.Move)
	act(hero, "Skill" .. skill.Move, skill)
	session.castAt, session.hits, session.nextHit = os.clock(), blows(skill, plan.order, #plan.models), 1
	session.dash = skill.Kind == "Dash" and { origin, target } or nil
	if session.fx then
		local ok, result = pcall(session.fx.play, session.about.class, skill.Id, origin, target, hero.character, aimed, { quiet = true, drop = FEET })
		if ok then
			session.cast = result
		else
			warn("[Showcase] " .. tostring(result))
		end
	end
	if hero.skin then
		pcall(hero.skinLook.flourish, hero.skin)
	end
	local boon = skill.Reduction and "-" .. math.floor(skill.Reduction * 100 + 0.5) .. "% DANO" or skill.Heal and "+VIDA"
	session.boon = boon and { text = boon, at = skill.Contact + 0.15, color = skill.Heal and not skill.Reduction and C.Green or C.Gold } or nil
end

function setChapter(session, id)
	session.chapter, session.chapterAt = id, os.clock()
	session.paintTabs()
	stopCast(session)
	local hero, skill = session.hero, session.about.skill
	hero.speed, hero.action, session.dash, session.boon = 0, nil, nil, nil
	session.turn, session.turned, session.rise = 0, 0, 0
	session.points, session.plan = {}, nil
	if id == "skill" then
		local at, target, spots, order, around = arrange(skill, session.upright)
		local places = {}
		for i, spot in ipairs(spots) do
			places[i] = stage.Center + spot
		end
		session.plan = { hero = at, target = target, order = order, models = stage:dummies(places, stage.Center + at), spots = spots }
		place(hero, at, at + v3(0, 0, -10))
		local wide = hero.skin and hero.skin.wings and 4.4 or 3.2
		local points = box({}, at, wide, 8.5)
		for _, spot in ipairs(spots) do
			box(points, spot, 1.6, 8)
		end
		if skill.Kind == "Dash" then
			box(points, target, wide, 8.5)
		end
		if skill.Radius then
			local center = (skill.Range or 0) > 0 and target or at
			for i = 0, 7 do
				table.insert(points, center + v3(sin(i * 0.785), 0, cos(i * 0.785)) * skill.Radius * 0.8)
			end
			table.insert(points, center + v3(0, skill.Kind == "Rain" and 17 or 11, 0))
		end
		session.points = points
		session.around, session.above = around, session.upright and 30 or 20
		session.castAt = os.clock() - 60
		session.nextCast = os.clock() + 0.5
	else
		stage:dummies({}, stage.Center)
		local close = id == "weapon"
		session.around, session.above = 158, 9
		session.points = box({}, Vector3.zero, close and 3.1 or session.about.kind == "skin" and hero.skin and hero.skin.wings and 5.4 or 3.6, close and 8.6 or 9.6)
		place(hero, Vector3.zero, v3(0, 0, -10))
		session.nextBlow, session.blow = os.clock() + 1.4, 0
	end
end

-- seconds each chapter lasts before the next one takes over, as long as nobody chose
local LASTS = { weapon = 7.5, pose = 7, run = 6 }

local function follow(session)
	for i, chapter in ipairs(session.chapters) do
		if chapter.id == session.chapter then
			return session.chapters[i % #session.chapters + 1].id
		end
	end
end

local function perform(session, now, dt)
	local hero, skill = session.hero, session.about.skill
	local age = now - session.chapterAt
	local limit = LASTS[session.chapter]
	if limit and age > limit and not session.chosen then
		setChapter(session, follow(session))
		return
	end
	if session.chapter == "run" then
		local reach = 15
		hero.speed = 17
		local a = age * hero.speed / reach
		local at = v3(cos(a), 0, sin(a)) * reach
		place(hero, at, at + v3(-sin(a), 0, cos(a)))
		session.focus, session.heading = at, 180 - math.deg(a)
	else
		session.focus, session.heading = nil, 0
	end
	if (session.chapter == "weapon") and now >= session.nextBlow then
		session.blow = session.blow % 3 + 1
		act(hero, "Attack" .. session.blow)
		session.nextBlow = now + (session.blow == 3 and 2.4 or 0.62)
	end
	if session.chapter ~= "skill" then
		return
	end
	if now >= session.nextCast then
		session.nextCast = now + math.min(lengthOf(skill), 5.5) + 1.7
		cast(session)
		session.casts = (session.casts or 0) + 1
	end
	local since = now - session.castAt
	if session.dash then -- the run through the line, as SkillCasts does it
		local from, to = session.dash[1], session.dash[2]
		local k = clamp((since - skill.Contact + 0.12) / 0.24, 0, 1)
		hero.root.CFrame = from.Rotation + from.Position:Lerp(v3(to.X, from.Position.Y, to.Z), 1 - (1 - k) ^ 3)
	end
	while session.hits and session.hits[session.nextHit] and since >= session.hits[session.nextHit].at do
		local hit = session.hits[session.nextHit]
		session.nextHit += 1
		local center = (skill.Range or 0) > 0 and skill.Radius and skill.Kind ~= "Chain" and skill.Kind ~= "Volley" and session.plan.target or session.plan.hero
		for _, index in ipairs(hit.targets) do
			stage:strike(index, stage.Center + center, hit.power * (skill.Kind == "Vortex" and -0.6 or 1), tostring(math.floor(skill.Damage)), SkillIcons.Light[skill.Element])
		end
		session.shake = math.max(session.shake or 0, 0.25 + hit.power * 0.45)
	end
	if session.boon and since >= session.boon.at then
		stage:number(hero.root.Position + v3(0, 5.5, 0), session.boon.text, session.boon.color, 1.05)
		session.boon = nil
	end
	if session.about.kind == "skin" and session.casts and session.casts >= 2 and since > lengthOf(skill) + 1.4 and not session.chosen then
		session.casts = 0
		setChapter(session, follow(session))
	end
end

---------------------------------------------------------------- opening and closing
local function controls()
	local scripts = player:FindFirstChild("PlayerScripts")
	local module = scripts and scripts:FindFirstChild("PlayerModule")
	return module and require(module):GetControls()
end

local function hideOthers(session)
	local home = player:WaitForChild("PlayerGui")
	local function hide(gui)
		if gui:IsA("ScreenGui") and gui ~= session.gui and gui.Enabled then
			session.hidden[gui] = true
			gui.Enabled = false
		end
	end
	for _, gui in ipairs(home:GetChildren()) do
		hide(gui)
	end
	table.insert(session.links, home.ChildAdded:Connect(function(gui)
		task.defer(function()
			if current == session then
				hide(gui)
			end
		end)
	end))
end

function Showcase.isOpen()
	return current ~= nil
end

function Showcase.close()
	local session = current
	if not session then
		return
	end
	current = nil
	RunService:UnbindFromRenderStep("Showcase")
	for _, link in ipairs(session.links) do
		link:Disconnect()
	end
	stopCast(session)
	if session.hero then
		pcall(removeHero, session.hero)
	end
	if stage then
		stage:dummies({}, stage.Center)
		stage:leave()
	end
	local camera = workspace.CurrentCamera
	camera.FieldOfView = session.camera[2]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character == session.character and session.camera[1] ~= Enum.CameraType.Custom then
		camera.CameraType = session.camera[1] -- somebody else was holding it
	else
		camera.CameraType = Enum.CameraType.Custom
		if humanoid then
			camera.CameraSubject = humanoid
		end
	end
	if character == session.character and not session.strayed then
		camera.CFrame = session.camera[3]
	end
	pcall(function()
		controls():Enable()
	end)
	ProximityPromptService.Enabled = session.prompts
	for gui in pairs(session.hidden) do
		if gui.Parent then
			gui.Enabled = true
		end
	end
	Kit.Showing = false
	Kit.Busy = session.busy
	-- the dark opens over the world that is back
	local gui, cover = session.gui, session.cover
	if session.front then
		session.front:Destroy()
	end
	session.surface.Active = false
	cover.Visible, cover.BackgroundTransparency = true, 0
	cover:ClearAllChildren()
	Kit.tween(cover, 0.3, { BackgroundTransparency = 1 })
	task.delay(0.35, function()
		gui:Destroy()
	end)
end

-- Every frame, after the default camera.
local function step(session, dt)
	local now = os.clock()
	if not Kit.Busy then -- the panel behind was closed meanwhile
		session.busy, Kit.Busy = false, true
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character ~= session.character or session.spot and (not root or (root.Position - session.spot).Magnitude > STRAY) then
		session.strayed = true
		Showcase.close()
		return
	end
	if not session.ready then
		return
	end
	local camera = workspace.CurrentCamera
	perform(session, now, dt)
	local ease = 1 - math.exp(-dt * 7)
	session.turned += (session.turn - session.turned) * ease
	local around = session.around + session.turned + session.heading
	if session.chapter == "weapon" or session.chapter == "pose" then
		around += (now - session.chapterAt) * 24
	elseif session.chapter == "skill" then
		around += sin((now - session.chapterAt) * 0.35) * 9
	else
		around += sin((now - session.chapterAt) * 0.5) * 30
	end
	local offset, right, up, back = frameOf(session, session.points, around, clamp(session.above + session.rise, 3, 70))
	local at = stage.Center + (session.focus or Vector3.zero) + offset
	local shake = session.shake or 0
	if shake > 0.01 then
		at += (right * (math.noise(now * 21, 1) * shake) + up * (math.noise(now * 21, 7) * shake)) * 1.6
		session.shake = shake * math.exp(-dt * 6)
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = FOV
	camera.CFrame = CFrame.fromMatrix(at, right, up, back)
	stage:step(now, dt, at)
	local hero = session.hero
	if hero.skin then
		local parts, frames = {}, {}
		hero.skinLook.surround(hero.skin, now, parts, frames)
		if #parts > 0 then
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
end

local function guarded(session, what, ...)
	local ok, problem = pcall(what, session, ...)
	if not ok and current == session then
		warn("[Showcase] " .. tostring(problem))
		Showcase.close()
	end
end

-- Runs `work` for at most `patience` seconds; it may go on by itself afterwards.
local function hurry(work, patience)
	local done = false
	task.spawn(function()
		local ok, problem = pcall(work)
		if not ok then
			warn("[Showcase] " .. tostring(problem))
		end
		done = true
	end)
	local till = os.clock() + patience
	while not done and os.clock() < till do
		task.wait()
	end
end

local function prepare(session)
	local about = session.about
	if not stage then
		local Stage = require(Client:WaitForChild("ShowStage"))
		local made = Stage.new()
		stage = stage or made
	end
	if current ~= session then
		return
	end
	local color = SkillCard.color(about.skill)
	if about.kind == "skin" then
		color = ItemData.Skins[about.skin].Primary
	end
	stage:enter(color, about.kind == "skin" and ItemData.Skins[about.skin].Secondary or SkillIcons.Light[about.skill.Element])
	local folder = stage.set.folder
	local hero = newHero(about, folder)
	hero.root.CFrame = CFrame.new(stage.Center + v3(0, FEET, 0))
	if current ~= session then
		removeHero(hero)
		return
	end
	session.hero = hero
	hurry(function()
		dress(hero, about, folder)
		if current ~= session then
			removeHero(hero) -- what arrived after the end
		end
	end, PATIENCE)
	hurry(function()
		session.fx = require(Client:WaitForChild("SkillFx", 5))
		session.fx.prepare(about.class, about.skill.Id)
	end, PATIENCE)
	if current ~= session then
		return
	end
	draw(session)
	setChapter(session, about.first)
	table.insert(session.links, RunService.Stepped:Connect(function(_, dt)
		guarded(session, function()
			pose(session.hero, os.clock(), dt)
		end)
	end))
	session.ready = true
	for _, object in ipairs(session.cover:GetChildren()) do
		object:Destroy()
	end
	Kit.tween(session.cover, 0.35, { BackgroundTransparency = 1 })
	task.delay(0.4, function()
		if current == session then
			session.cover.Visible = false
		end
	end)
end

function Showcase.open(o)
	Showcase.close()
	local about = describe(o or {})
	if not about.skill then
		return
	end
	local camera, character = workspace.CurrentCamera, player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local gui = make("ScreenGui", player:WaitForChild("PlayerGui"), { Name = "Showcase", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 60 })
	local session = {
		about = about, gui = gui, links = {}, hidden = {}, character = character, spot = root and root.Position,
		camera = { camera.CameraType, camera.FieldOfView, camera.CFrame }, busy = Kit.Busy, prompts = ProximityPromptService.Enabled,
		turn = 0, turned = 0, rise = 0, heading = 0,
	}
	session.chapters = about.kind == "skin" and { { id = "pose", name = "POSE" }, { id = "run", name = "CORRIDA" }, { id = "skill", name = "PODER" } }
		or about.kind == "weapon" and { { id = "weapon", name = "ARMA" }, { id = "skill", name = "PODER" } } or { { id = "skill", name = "PODER" } }
	current = session
	Kit.Busy, Kit.Showing = true, true

	-- catches every touch, so nothing behind is hit; dragging turns the camera
	local surface = make("TextButton", gui, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Active = true })
	session.surface = surface
	local cover = make("Frame", gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Night, ZIndex = 20 })
	session.cover = cover
	local spin = Kit.picture(cover, "glint", { AnchorPoint = v2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = px(120, 120), ImageColor3 = SkillCard.color(about.skill), ZIndex = 21 })
	hint(cover, { AnchorPoint = v2(0.5, 0), Position = UDim2.new(0.5, 0, 0.46, 70), Size = px(320, 30), TextSize = 24, TextColor3 = WHITE, ZIndex = 21, Text = "PREPARANDO O PALCO..." })
	local leave = Kit.button(cover, { AnchorPoint = v2(0.5, 0), Position = UDim2.new(0.5, 0, 0.46, 112), Size = px(130, 44), BackgroundColor3 = C.Card, Text = "VOLTAR", ZIndex = 21 }, Showcase.close)
	leave.ZIndex = 21
	Kit.tween(spin, 16, { Rotation = 1440 }, Enum.EasingStyle.Linear)

	function session.again()
		if session.chapter == "skill" then
			session.nextCast = 0
		elseif session.ready then
			setChapter(session, session.chapter)
		end
	end

	local held
	local function grab(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			held = input.Position
		end
	end
	for _, link in ipairs({
		surface.InputBegan:Connect(grab),
		UserInputService.InputChanged:Connect(function(input)
			if held and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local moved = input.Position - held
				held = input.Position
				session.turn -= moved.X * 0.45
				session.turned -= moved.X * 0.45
				session.rise = clamp(session.rise + moved.Y * 0.25, -16, 40)
			end
		end),
		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				held = nil
			end
		end),
		gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			if session.ready then
				draw(session)
				setChapter(session, session.chapter)
			end
		end),
	}) do
		table.insert(session.links, link)
	end

	-- every way the real hero can leave
	local function away()
		if current == session then
			session.strayed = true
			Showcase.close()
		end
	end
	table.insert(session.links, player.CharacterAdded:Connect(away))
	table.insert(session.links, player.CharacterRemoving:Connect(away))
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local health = humanoid.Health
		table.insert(session.links, humanoid.Died:Connect(away))
		table.insert(session.links, humanoid.HealthChanged:Connect(function(value)
			if value < health - 0.5 and current == session then -- somebody is hitting him
				Showcase.close()
			end
			health = value
		end))
	end
	if character then
		table.insert(session.links, character:GetAttributeChangedSignal("Class"):Connect(away))
	end

	hideOthers(session)
	ProximityPromptService.Enabled = false
	pcall(function()
		controls():Disable()
	end)
	RunService:BindToRenderStep("Showcase", Enum.RenderPriority.Camera.Value + 5, function(dt)
		if current == session then
			guarded(session, step, dt)
		end
	end)
	task.spawn(guarded, session, prepare)
end

return Showcase
