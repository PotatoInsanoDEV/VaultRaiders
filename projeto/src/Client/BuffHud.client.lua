-- The buffs running on my hero: a small row in the middle of the foot of the screen, over
-- the place where Main shouts the names of the skills. Icon, a band that empties and the
-- seconds left; the last second blinks. The colours are those of the kind, not of the
-- weapon, so that they are learnt once.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Kit = require(script.Parent:WaitForChild("HudKit"))
local BuffIcons = require(script.Parent:WaitForChild("BuffIcons"))
local BuffLook = require(script.Parent:WaitForChild("BuffLook"))

local C = Kit.Colors
local make = Kit.make
local WHITE = Color3.new(1, 1, 1)
local SIZE, GAP = 48, 10 -- of one buff before scaling
local BAND = 7

local player = Players.LocalPlayer
local gui = make("ScreenGui", nil, {
	Name = "VaultBuffs",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 4,
})
gui.Parent = player:WaitForChild("PlayerGui")

local row = make("Frame", gui, {
	AnchorPoint = Vector2.new(0.5, 1),
	Size = UDim2.fromOffset(0, SIZE + BAND + 6),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundTransparency = 1,
})
local rowScale = make("UIScale", row)
make("UIListLayout", row, {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	Padding = UDim.new(0, GAP),
	SortOrder = Enum.SortOrder.LayoutOrder,
})

---------------------------------------------------------------- one buff
local function newChip(kind, order)
	local color = BuffIcons.Colors[kind]
	local holder = make("Frame", row, { Size = UDim2.fromOffset(SIZE, SIZE + BAND + 6), BackgroundTransparency = 1, LayoutOrder = order, Visible = false })
	local card = make("Frame", holder, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local chip = { kind = kind, holder = holder, card = card, scale = make("UIScale", card) }
	local plate = Kit.frame(card, { Size = UDim2.fromOffset(SIZE, SIZE), BackgroundColor3 = color:Lerp(C.Night, 0.72) }, 9)
	chip.edge = Kit.stroke(plate, color, 2.5)
	Kit.picture(plate, BuffIcons.name(kind), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromScale(0.94, 0.94), ZIndex = 2 })
	chip.time = Kit.label(plate, {
		Display = true,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 1, 1, 3),
		Size = UDim2.fromOffset(SIZE, 22),
		TextSize = 21,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		ZIndex = 4,
		Text = "",
	})
	local band = Kit.frame(card, { Position = UDim2.fromOffset(0, SIZE + 5), Size = UDim2.fromOffset(SIZE, BAND), BackgroundColor3 = C.Night }, 3)
	Kit.stroke(band, C.Outline, 1.5)
	chip.left = Kit.frame(band, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color:Lerp(WHITE, 0.18), ZIndex = 2 }, 3)
	return chip
end

local chips = {}
for i, kind in ipairs(BuffLook.Kinds) do
	chips[i] = newChip(kind, i)
end

---------------------------------------------------------------- layout
-- Main puts the name of the skill at the foot: 12 up, or 300 on an upright phone, whose
-- skill buttons are below; its card is 44 high.
local function layout()
	local screen = gui.AbsoluteSize
	if screen.X < 1 then
		return
	end
	local scale = math.clamp(math.min(screen.X / 960, screen.Y / 540), 0.65, 1.15)
	rowScale.Scale = math.max(scale, 0.78) -- the numbers stay readable
	-- the four skill buttons take 480 from the right: on a narrow screen the row goes over them
	local free = screen.X / 2 - 480 * scale > 110 * rowScale.Scale
	row.Position = UDim2.new(0.5, 0, 1, (screen.Y > screen.X and -356 or free and -66 or -150) * scale)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

---------------------------------------------------------------- every frame
RunService.Heartbeat:Connect(function()
	local character = player.Character
	local now = workspace:GetServerTimeNow()
	gui.Enabled = character ~= nil and not Kit.Showing and not Kit.Busy
	for _, chip in ipairs(chips) do
		local ends = character and character:GetAttribute("Buff" .. chip.kind)
		local left = type(ends) == "number" and ends - now or 0
		if left <= 0 then
			if chip.ends then
				chip.ends = nil
				chip.holder.Visible = false
			end
		else
			if chip.ends ~= ends then -- begins, or is cast again
				chip.ends, chip.whole = ends, left
				chip.holder.Visible = true
				chip.scale.Scale = 1.5
				Kit.tween(chip.scale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
			end
			local text = left < 3 and string.format("%.1f", left) or tostring(math.ceil(left))
			if chip.shown ~= text then
				chip.shown = text
				chip.time.Text = text
			end
			chip.left.Size = UDim2.fromScale(math.clamp(left / chip.whole, 0.02, 1), 1)
			local lit = BuffLook.blink(left) == 1
			if chip.lit ~= lit then
				chip.lit = lit
				chip.edge.Color = lit and BuffIcons.Colors[chip.kind] or WHITE
				chip.time.TextColor3 = lit and C.Text or C.Red
			end
		end
	end
end)
