-- Full-screen hero select, like a fighting game: four tall slanted cards with the
-- 3D heroes, tap to preview, big button to confirm.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local ClassData = require(Modules:WaitForChild("ClassData"))
local WeaponSkills = require(Modules:WaitForChild("WeaponSkills"))
local Kit = require(script.Parent:WaitForChild("HudKit"))
local HeroArt = require(script.Parent:WaitForChild("HeroArt"))
local SkillCard = require(script.Parent:WaitForChild("SkillCard"))
local Showcase = require(script.Parent:WaitForChild("Showcase"))
local Palettes = require(script.Parent:WaitForChild("Heroes"):WaitForChild("Palettes"))

local C = Kit.Colors
local make, label, tween = Kit.make, Kit.label, Kit.tween

local ORDER = { "Warrior", "Mage", "Archer", "Tank" }
local CARD_W, CARD_H, STEP = 248, 440, 232
local MARGIN = 146 -- room for weapons wider than the outer cards
local HEADROOM = 110 -- and for hats taller than them
local TOP = 118 -- of the cards, so that the hats stay under the title
local FIRST = "RustySword" -- the weapon every hero begins with
local STRIP_W = #ORDER * STEP + CARD_W - STEP + MARGIN * 2
local WHITE, SHADOW = Color3.new(1, 1, 1), Color3.fromRGB(120, 112, 118)

local ClassSelect = {}

-- One hero card. Returns its holder (moved by the entrance), and the pieces that
-- change when it is chosen.
local function newCard(parent, key)
	local info, colors = ClassData[key], Palettes.Class[key]
	local holder = make("Frame", parent, { Size = UDim2.fromOffset(CARD_W, CARD_H), BackgroundTransparency = 1 })
	local button = make("TextButton", holder, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.Night,
		AutoButtonColor = false,
		Text = "",
	})
	Kit.corner(button, 10)
	Kit.stroke(button, C.Gold, 3)
	local card = { holder = holder, button = button, scale = make("UIScale", button) }
	card.plate = Kit.skin(button, "card", 0)
	card.plate.ZIndex = 1
	card.aura = Kit.picture(button, "aura", { ImageColor3 = colors.glow, ZIndex = 2 })

	-- the hero may step out of the card
	local art = make("Frame", button, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, -HEADROOM),
		Size = UDim2.fromOffset(540, 576),
		BackgroundTransparency = 1,
		ZIndex = 3,
	})
	card.orbit = HeroArt.portrait(art, key)
	card.view = art:FindFirstChildOfClass("ViewportFrame")
	card.view.CurrentCamera.FieldOfView = 39 -- leaves air above the head for tall hats

	Kit.picture(button, "footer", { ZIndex = 4 })
	Kit.picture(button, "brush", { Position = UDim2.fromOffset(-24, 300), Size = UDim2.new(1, 34, 0, 72), ZIndex = 4 })
	label(button, {
		Display = true,
		Position = UDim2.fromOffset(0, 312),
		Size = UDim2.new(1, -14, 0, 48),
		TextSize = 46,
		ZIndex = 5,
		Text = Kit.upper(info.DisplayName),
	})

	local bars = {
		{ "VIDA", info.BaseHealth / 240, C.Green },
		{ "DANO", info.BaseDamage / info.AttackCooldown / 36, C.Red },
		{ "VELOZ", info.MoveSpeed / 18, C.Blue },
		{ "ALCANCE", info.AttackRange / 40, C.Gold },
	}
	for i, bar in ipairs(bars) do
		local x, y = 28 + (i - 1) % 2 * 98, 370 + (i - 1) // 2 * 27
		x -= (y - 370) * 0.1
		label(button, { Display = true, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(90, 15), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5, Text = bar[1] })
		local _, filling = Kit.bar(button, { Position = UDim2.fromOffset(x, y + 15), Size = UDim2.fromOffset(92, 9), ZIndex = 5 }, bar[3])
		filling.Size = UDim2.fromScale(math.clamp(bar[2], 0.12, 1), 1)
	end
	return card
end

local function build(playerGui, onConfirm)
	local gui = make("ScreenGui", nil, {
		Name = "VaultRaidersClassSelect",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 15,
		Enabled = false,
	})
	gui.Parent = playerGui

	local backdrop = make("Frame", gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, Active = true })
	Kit.gradient(backdrop, Color3.fromRGB(58, 16, 14), Color3.fromRGB(10, 6, 9))
	Kit.picture(backdrop, "aura", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.5, 1.9), ImageColor3 = Color3.fromRGB(120, 30, 16), ImageTransparency = 0.45 })

	local stage = make("Frame", gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1 })
	local stageScale = make("UIScale", stage)

	local title = label(stage, {
		Display = true,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(400, 44),
		TextSize = 40,
		ZIndex = 2,
		Text = "ESCOLHA SEU HERÓI",
	})
	Kit.gradient(title, WHITE, C.Gold)
	local titleScale = make("UIScale", title)

	local scroller = make("ScrollingFrame", stage, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, TOP - HEADROOM),
		BackgroundTransparency = 1,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = C.Gold,
		CanvasSize = UDim2.fromOffset(STRIP_W, 0),
	})

	-- what the chosen hero does
	local about = make("Frame", stage, { BackgroundTransparency = 1 })
	local aboutIcon = make("Frame", about, { Position = UDim2.fromOffset(4, 6), Size = UDim2.fromOffset(74, 74), BackgroundTransparency = 1 })
	local aboutTitle = label(about, { Display = true, Position = UDim2.fromOffset(88, 6), Size = UDim2.new(1, -180, 0, 28), TextSize = 27, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, Text = "TOQUE EM UM HERÓI" })
	local aboutText = label(about, {
		Position = UDim2.fromOffset(88, 36),
		Size = UDim2.new(1, -92, 0, 56),
		TextSize = 16,
		TextColor3 = C.Muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = "A escolha é permanente.",
	})

	local selected, hovered, pending
	local see = Kit.button(about, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, -4), Size = UDim2.fromOffset(80, 40), BackgroundColor3 = Color3.fromRGB(150, 62, 232), TextSize = 24, Text = "VER", Visible = false }, function()
		if selected and not pending then
			Showcase.open({ class = selected, weapon = FIRST, skill = FIRST })
		end
	end)

	local confirm, confirmText = Kit.button(stage, {
		Size = UDim2.fromOffset(390, 88),
		BackgroundColor3 = C.Disabled,
		TextSize = 38,
	})

	local cards = {}

	local function refresh()
		for key, card in pairs(cards) do
			local chosen = key == selected
			local lit = chosen or not selected or key == hovered
			tween(card.scale, 0.2, { Scale = chosen and 1.05 or key == hovered and 1.02 or 1 }, Enum.EasingStyle.Back)
			tween(card.aura, 0.2, { ImageTransparency = chosen and 0 or lit and 0.35 or 0.8 })
			card.plate.ImageColor3 = lit and WHITE or SHADOW
			card.view.ImageColor3 = lit and WHITE or SHADOW
			card.holder.ZIndex = chosen and 2 or 1
		end
		confirm.BackgroundColor3 = selected and not pending and C.Red or C.Disabled
		confirmText.Text = pending and "ABRINDO O COFRE..." or selected and "LUTAR!" or "ESCOLHA UM HERÓI"
	end

	local function choose(key)
		selected = key
		local skill = WeaponSkills.Get(key, FIRST)
		aboutIcon:ClearAllChildren()
		SkillCard.icon(aboutIcon, skill)
		see.Visible = true
		aboutTitle.Text = skill.Name
		aboutTitle.TextColor3 = Palettes.Class[key].glowLight
		aboutText.Text = skill.Text .. "\nA escolha é permanente."
		refresh()
	end

	confirm.Activated:Connect(function()
		if selected and not pending then
			onConfirm(selected)
		end
	end)

	for index, key in ipairs(ORDER) do
		local card = newCard(scroller, key)
		card.x = MARGIN + (index - 1) * STEP
		cards[key] = card
		card.button.MouseEnter:Connect(function()
			hovered = key
			refresh()
		end)
		card.button.MouseLeave:Connect(function()
			if hovered == key then
				hovered = nil
				refresh()
			end
		end)
		card.button.Activated:Connect(function()
			if not pending then
				choose(key)
			end
		end)
	end

	local function layout()
		local screen = gui.AbsoluteSize
		if screen.X < 1 then
			return
		end
		local tall = screen.Y > screen.X
		local height = tall and 782 or 674
		local scale = tall and math.min(1.3, screen.X / 420, screen.Y / height) or math.min(1.6, screen.Y / height, screen.X / (STRIP_W - MARGIN * 2 + 74))
		stageScale.Scale = scale
		local width = screen.X / scale
		stage.Size = UDim2.fromOffset(width, height)
		-- cards that don't fit side by side (phones) scroll horizontally
		scroller.Size = UDim2.fromOffset(math.min(width, STRIP_W), HEADROOM + CARD_H + 12)
		scroller.CanvasPosition = Vector2.new(tall and 0 or math.max(0, STRIP_W - width) / 2 * scale, 0)
		about.Size = UDim2.fromOffset(410, 88)
		aboutTitle.TextSize, aboutText.TextSize = 27, 17
		if tall then -- one below the other
			about.Position = UDim2.new(0.5, -205, 0, 580)
			confirm.Position = UDim2.new(0.5, -195, 0, 678)
		else
			about.Position = UDim2.new(0.5, -420, 0, 580)
			confirm.Position = UDim2.new(0.5, 26, 0, 580)
			if scale < 0.8 then -- on a phone the same words need more room to be read
				about.Size, about.Position = UDim2.fromOffset(700, 100), UDim2.new(0.5, -600, 0, 570)
				confirm.Position = UDim2.new(0.5, 130, 0, 580)
				aboutTitle.TextSize, aboutText.TextSize = 32, 24
			end
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	local animation
	local function open()
		gui.Enabled = true
		layout()
		titleScale.Scale = 0.3
		tween(titleScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
		for index, key in ipairs(ORDER) do
			local card = cards[key]
			card.holder.Position = UDim2.fromOffset(card.x, 700)
			task.delay(index * 0.09, tween, card.holder, 0.5, { Position = UDim2.fromOffset(card.x, HEADROOM) }, Enum.EasingStyle.Back)
		end
		refresh()
		animation = RunService.RenderStepped:Connect(function()
			for key, card in pairs(cards) do
				card.orbit(key == selected and math.sin(os.clock() * 1.8) * 22 or 12)
			end
		end)
	end

	return {
		open = open,
		close = function()
			if animation then
				animation:Disconnect()
			end
			gui:Destroy()
		end,
		setPending = function(value)
			pending = value
			refresh()
		end,
	}
end

-- onConfirm(classKey) is called when the player presses the big button. The screen
-- exists only while open: most players already have a class.
function ClassSelect.new(playerGui, onConfirm)
	local screen
	return {
		open = function()
			screen = screen or build(playerGui, onConfirm)
			screen.open()
		end,
		close = function()
			if screen then
				screen.close()
				screen = nil
			end
		end,
		setPending = function(value)
			if screen then
				screen.setPending(value)
			end
		end,
	}
end

return ClassSelect
