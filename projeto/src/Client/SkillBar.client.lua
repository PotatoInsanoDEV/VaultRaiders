-- Skill buttons at the bottom right: Q and C the two skills of the weapon, R ultimate, F
-- awakening. Resting the mouse on Q or C shows the card of the skill.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = require(Modules:WaitForChild("Remotes"))
local ClassData = require(Modules:WaitForChild("ClassData"))
local WeaponSkills = require(Modules:WaitForChild("WeaponSkills"))
local Kit = require(script.Parent:WaitForChild("HudKit"))
local Aim = require(script.Parent:WaitForChild("Aim"))
local SkillCard = require(script.Parent:WaitForChild("SkillCard"))
local Palettes = require(script.Parent:WaitForChild("Heroes"):WaitForChild("Palettes"))

local C = Kit.Colors
local make, label = Kit.make, Kit.label
local WHITE = Color3.new(1, 1, 1)
local DIM = Color3.fromRGB(120, 108, 108)
local SMALL, BIG = 88, 118 -- button sizes before scaling
local CENTER = Vector2.new(0.5, 0.5)
local NAMES = { Ability = "PODER", Second = "PODER 2", Ultimate = "SUPREMO", Awakening = "DESPERTAR" } -- until the icons are painted
local FIRE = UserInputService.TouchEnabled and 1.38 or 1.5 -- flames against the ultimate button

local player = Players.LocalPlayer
local touch = UserInputService.TouchEnabled

local gui = make("ScreenGui", nil, {
	Name = "VaultSkillBar",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 4,
	Enabled = false,
})
gui.Parent = player:WaitForChild("PlayerGui")

---------------------------------------------------------------- slots
local function centred(size, zIndex)
	return { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(size, size), ZIndex = zIndex }
end

-- Radial cooldown: each half of the button clips a dark copy of its silhouette,
-- whose gradient hides one side of it.
local function sweepHalf(button, mask, reach, offset)
	local clip = make("Frame", button, {
		Position = UDim2.fromScale(offset, 0),
		Size = UDim2.fromScale(0.5, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 4,
		Visible = false,
	})
	local dark = Kit.picture(clip, mask, {
		AnchorPoint = CENTER,
		Position = UDim2.fromScale(1 - offset * 2, 0.5),
		Size = UDim2.fromScale(reach * 2, reach),
		ImageColor3 = C.Night,
		ImageTransparency = 0.25,
	})
	local gradient = make("UIGradient", dark, {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(0.501, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
	return clip, gradient
end

-- `reach` is how much larger the painted plate is than the button (its glow)
local function newSlot(kind, key, size, plate, reach)
	local button = make("TextButton", gui, {
		AnchorPoint = CENTER,
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = C.Inset,
		AutoButtonColor = false,
		Text = "",
	})
	Kit.corner(button, plate == "orb" and "round" or 8)
	Kit.stroke(button, C.Gold, 4)
	local slot = { kind = kind, button = button, pop = 0, scale = make("UIScale", button) }
	slot.plate = Kit.skin(button, plate, size * (reach - 1) / 2)
	slot.plate.ZIndex = 1
	slot.holder = make("Frame", button, centred(0.84, 3))
	slot.holder.BackgroundTransparency = 1
	slot.leftClip, slot.leftSweep = sweepHalf(button, plate .. "Mask", reach, 0)
	slot.rightClip, slot.rightSweep = sweepHalf(button, plate .. "Mask", reach, 0.5)
	slot.number = label(button, {
		Display = true,
		Size = UDim2.fromScale(1, 1),
		TextSize = size * 0.5,
		ZIndex = 5,
		Text = "",
	})
	if not touch then
		local plateKey = Kit.frame(button, {
			AnchorPoint = CENTER,
			Position = UDim2.fromScale(plate == "orb" and 0.5 or 0.42, 1),
			Size = UDim2.fromOffset(32, 26),
			BackgroundColor3 = C.Gold,
			ZIndex = 6,
		}, 5)
		Kit.skin(plateKey, "button", 2, true, 0.5)
		label(plateKey, { Display = true, Size = UDim2.fromScale(1, 1), TextSize = 20, ZIndex = 2, Text = key })
	end
	return slot
end

local ability = newSlot("Ability", "Q", SMALL, "slot", 1.176)
local second = newSlot("Second", "C", SMALL, "slot", 1.176)
local ultimate = newSlot("Ultimate", "R", BIG, "orb", 1.143)
local awakening = newSlot("Awakening", "F", SMALL, "slot", 1.176)
local slots = { ability, second, ultimate, awakening }

-- light of the element behind the weapon's skills; it bursts when another skill arrives
for _, slot in ipairs({ ability, second }) do
	slot.spirit, slot.pulse = Kit.picture(slot.button, "burst", centred(1.5, 0)), 0
end

-- two rings of flame turning against each other while the ultimate is ready
local backFire = Kit.picture(ultimate.button, "fire", centred(FIRE, 0))
backFire.ImageColor3 = Color3.fromRGB(220, 90, 70)
local frontFire = Kit.picture(ultimate.button, "fire", centred(FIRE, 0))

-- the awakening gauge fills its slot from the bottom
local gauge = make("Frame", awakening.button, {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.fromScale(0, 1),
	Size = UDim2.fromScale(1, 0),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
	ZIndex = 2,
})
local liquid = Kit.picture(gauge, "slotMask", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, SMALL * 0.088),
	Size = UDim2.fromOffset(SMALL * 1.176, SMALL * 1.176),
})
local burst = Kit.picture(awakening.button, "burst", centred(2, 0))
local glints = {}
for i, spot in ipairs({ Vector2.new(0.02, 0.12), Vector2.new(1.02, 0.3), Vector2.new(0.9, 0.95) }) do
	glints[i] = Kit.picture(awakening.button, "glint", {
		AnchorPoint = CENTER,
		Position = UDim2.fromScale(spot.X, spot.Y),
		Size = UDim2.fromOffset(34, 34),
		ZIndex = 7,
	})
end
local shout = label(awakening.button, {
	Display = true,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 0, -14),
	Size = UDim2.fromOffset(170, 34),
	TextSize = 32,
	TextWrapped = false,
	Rotation = -5,
	ZIndex = 7,
	Text = "DESPERTAR!",
})
Kit.gradient(shout, WHITE, C.Gold)
local shoutScale = make("UIScale", shout)

---------------------------------------------------------------- layout
local layoutScale = 1

local function place(slot, x, y)
	slot.button.Position = UDim2.new(1, x, 1, y)
end

local function layout()
	local screen = gui.AbsoluteSize
	if screen.X < 1 then
		return
	end
	layoutScale = math.clamp(math.min(screen.X / 960, screen.Y / 540), touch and 0.72 or 0.65, 1.15)
	local small, big = SMALL / 2 * layoutScale, BIG / 2 * layoutScale
	if not touch then
		place(ultimate, -34 - big, -30 - big)
		place(second, -66 - big * 2 - small, -34 - small)
		place(ability, -80 - big * 2 - small * 3, -34 - small)
		place(awakening, -94 - big * 2 - small * 5, -34 - small)
		return
	end
	-- an arc around Roblox's jump button, which is large on tablets; on phones it is
	-- smaller, but thumbs miss it by as much
	local phone = math.min(screen.X, screen.Y) <= 500
	local x, y, radius = phone and -60 or -110, phone and -55 or -150, phone and 48 or 60
	place(ultimate, x - radius - big - 16, y)
	place(awakening, x, y - radius - small - 14)
	place(ability, x - small * 2 - 16, y - big - small - 20)
	place(second, x - small * 4 - 30, y - big - small - 20)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

---------------------------------------------------------------- state
local shownClass

local function currentClass()
	local character = player.Character
	local class = character and character:GetAttribute("Class")
	return ClassData[class] and class, character
end

local function setClass(class)
	shownClass = class
	gui.Enabled = class ~= nil
	if not class then
		return
	end
	local colors = Palettes.Class[class]
	for _, slot in ipairs({ ultimate, awakening }) do
		slot.holder:ClearAllChildren()
		local name = label(slot.holder, { Display = true, Size = UDim2.fromScale(1, 1), TextSize = 19, Text = NAMES[slot.kind] })
		slot.icon = Kit.icon(slot.holder, class, slot.kind, nil, function()
			name:Destroy()
		end)
	end
	liquid.ImageColor3 = colors.glow
	burst.ImageColor3 = colors.glow
end

---------------------------------------------------------------- the two skills of the weapon
local card, cardUntil = nil, 0
local resting = 0 -- grows with every visit of the mouse, so a late timer knows it is late

local function hideCard()
	if card then
		card:Destroy()
		card = nil
	end
end

local function showCard(slot, seconds)
	hideCard()
	if not slot.skill then
		return
	end
	local screen, at = gui.AbsoluteSize, slot.button.Position
	card = SkillCard.new(gui, slot.skill, { Compact = true, Width = math.min(320, screen.X - 24), AnchorPoint = Vector2.new(1, 1), ZIndex = 9 })
	local right = math.min(screen.X + at.X.Offset + card.Size.X.Offset / 2, screen.X - 12)
	card.Position = UDim2.fromOffset(right, screen.Y + at.Y.Offset - SMALL / 2 * layoutScale - 24)
	Kit.tween(make("UIScale", card, { Scale = 0.7 }), 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
	cardUntil = os.clock() + (seconds or 60)
end

local function setSkill(slot, skill)
	local before = slot.skill
	slot.skill = skill
	slot.button.Visible = skill ~= nil
	hideCard()
	slot.holder:ClearAllChildren()
	if not skill then
		return
	end
	local name = label(slot.holder, { Display = true, Size = UDim2.fromScale(1, 1), TextSize = 19, Text = NAMES[slot.kind] })
	SkillCard.icon(slot.holder, skill, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.04, 1.04) })
	task.delay(1.5, function() -- painted by then, and drawn over it anyway
		name:Destroy()
	end)
	name.ZIndex = 0
	slot.spirit.ImageColor3 = SkillCard.color(skill)
	if before and before.Class == skill.Class then
		slot.pop, slot.pulse = 0.9, 1
		if slot == ability then -- both change together: one card is enough
			task.defer(showCard, slot, 3.5)
		end
	end
end

if not touch then -- a finger that rests on a button is aiming
	for _, slot in ipairs({ ability, second }) do
		slot.button.MouseEnter:Connect(function()
			resting += 1
			local mine = resting
			task.delay(0.25, function()
				if resting == mine and not Kit.Busy and not Aim.held then
					showCard(slot)
				end
			end)
		end)
		slot.button.MouseLeave:Connect(function()
			resting += 1
			hideCard()
		end)
	end
end

local function startCooldown(slot, seconds, total)
	slot.readyAt = os.clock() + seconds
	slot.length = math.max(total, 0.1)
	slot.pop = 0.12
end

local function drawCooldown(slot, now)
	local left = (slot.readyAt or 0) - now
	local cooling = left > 0
	slot.leftClip.Visible, slot.rightClip.Visible = cooling, cooling
	if cooling then
		local swept = (1 - math.clamp(left / slot.length, 0, 1)) * 360
		slot.rightSweep.Rotation = swept < 180 and swept - 180 or 0
		slot.leftSweep.Rotation = swept > 180 and swept - 180 or 0
	end
	slot.number.Text = cooling and tostring(math.ceil(left)) or ""
	slot.plate.ImageColor3 = cooling and DIM or WHITE
	if slot.cooling and not cooling then
		slot.pop = 0.35
	end
	slot.cooling = cooling
	return not cooling
end

local function drawAwakening(character, now)
	local form = ClassData[shownClass].Awakening
	local awake = character:GetAttribute("Awakened") ~= nil
	local charge = character:GetAttribute("AwakenCharge") or 0
	local left = awake and math.max(0, (character:GetAttribute("AwakenEnds") or 0) - workspace:GetServerTimeNow()) or 0
	local ready = not awake and charge >= 100
	if ready and not awakening.ready or awake and not awakening.awake then
		awakening.pop = 0.6
	end
	awakening.ready, awakening.awake = ready, awake

	local level = awake and math.clamp(left / form.Duration, 0, 1) or math.clamp(charge / 100, 0, 1)
	gauge.Size = UDim2.fromScale(1, level)
	local bright = ready and math.sin(now * 9) > 0
	liquid.ImageTransparency = (ready or awake) and 0 or 0.35
	liquid.ImageColor3 = bright and Palettes.Class[shownClass].glowLight or Palettes.Class[shownClass].glow
	awakening.plate.ImageColor3 = (ready or awake) and WHITE or DIM
	awakening.icon.ImageTransparency = awake and 0.55 or 0
	awakening.number.Text = awake and tostring(math.ceil(left)) or ready and "" or math.floor(charge) .. "%"
	awakening.number.TextSize = awake and SMALL * 0.6 or SMALL * 0.3
	awakening.number.TextYAlignment = awake and Enum.TextYAlignment.Center or Enum.TextYAlignment.Top

	burst.Visible, shout.Visible = ready or awake, ready
	if burst.Visible then
		local size = (ready and 1.95 or 1.7) + math.sin(now * 9) * 0.12
		burst.Size = UDim2.fromScale(size, size)
		burst.Rotation = now * 50 % 360
	end
	shoutScale.Scale = 1 + math.abs(math.sin(now * 4.5)) * 0.16
	for i, glint in ipairs(glints) do
		glint.Visible = ready
		local twinkle = math.abs(math.sin(now * 3 + i * 1.3))
		glint.Size = UDim2.fromOffset(40 * twinkle, 40 * twinkle)
	end
end

RunService.RenderStepped:Connect(function(dt)
	local class, character = currentClass()
	if class ~= shownClass then
		setClass(class)
	end
	if not class then
		return
	end
	local now = os.clock()
	local other = character:GetAttribute("WeaponSkill2")
	local skill, skill2 = WeaponSkills.Get(class, character:GetAttribute("WeaponSkill") or "RustySword"), other and WeaponSkills.Get(class, other) or nil
	if skill2 ~= second.skill or second.button.Visible ~= (skill2 ~= nil) then
		setSkill(second, skill2)
	end
	if skill ~= ability.skill then
		setSkill(ability, skill)
	end
	if card and (now > cardUntil or Kit.Busy) then
		hideCard()
	end
	for i, slot in ipairs({ ability, second }) do
		local awake = drawCooldown(slot, now)
		slot.pulse *= math.max(0, 1 - dt * 2.2)
		local reach = (awake and 1.5 or 1.3) + slot.pulse * 1.5 + math.sin(now * 3 + i) * 0.05
		slot.spirit.Size, slot.spirit.Rotation = UDim2.fromScale(reach, reach), now * 24 % 360
		slot.spirit.ImageTransparency = awake and 0.15 or 0.6
	end
	local charged = drawCooldown(ultimate, now)
	frontFire.Visible, backFire.Visible = charged, charged
	if charged then
		local size = FIRE + math.sin(now * 5) * 0.04
		frontFire.Size, backFire.Size = UDim2.fromScale(size, size), UDim2.fromScale(size + 0.12, size + 0.12)
		frontFire.Rotation, backFire.Rotation = now * 40 % 360, -now * 25 % 360
	end
	drawAwakening(character, now)
	for _, slot in ipairs(slots) do
		slot.pop *= math.max(0, 1 - dt * 9)
		slot.scale.Scale = layoutScale * (1 + slot.pop)
	end
end)

---------------------------------------------------------------- input
-- The skills that are aimed: hold to see where they fall, let go to cast (Client/Aim).
Aim.button(ability.button, "First")
Aim.button(second.button, "Second")
Aim.button(ultimate.button, "Ultimate")
local AIMED = { [Enum.KeyCode.Q] = "First", [Enum.KeyCode.C] = "Second", [Enum.KeyCode.R] = "Ultimate" }

local function useAwakening()
	if not Kit.Busy and awakening.ready then
		Remotes.Get("RequestAwaken"):FireServer()
	end
end
awakening.button.Activated:Connect(useAwakening)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not shownClass then
		return
	end
	if AIMED[input.KeyCode] then
		Aim.press(AIMED[input.KeyCode])
	elseif input.KeyCode == Enum.KeyCode.F then
		useAwakening()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if AIMED[input.KeyCode] then
		Aim.release(AIMED[input.KeyCode])
	end
end)

local SLOTS = { ability = ability, ability2 = second, ultimate = ultimate }
Remotes.Get("Notify").OnClientEvent:Connect(function(text, kind, seconds)
	local class = currentClass()
	if not class or type(text) ~= "string" then
		return
	end
	local slot = SLOTS[kind]
	if slot then
		local length = tonumber(seconds) or slot.skill and slot.skill.Cooldown or ClassData[class].Ultimate.Cooldown
		startCooldown(slot, length, length)
		if slot.skill and slot.skill.Buff and slot.skill.Buff.Ready then
			ability.readyAt = 0 -- this one gives the first skill back
		end
	end
	-- the server says how long is left when it refuses an early request
	local which, left = string.match(text, "^(.-) em recarga %((%d+)s%)")
	local late = which == "Habilidade" and ability or which == "Segunda habilidade" and second or nil
	if late then
		left = tonumber(left)
		startCooldown(late, left, math.max(late.skill and late.skill.Cooldown or 0, left))
	end
end)
