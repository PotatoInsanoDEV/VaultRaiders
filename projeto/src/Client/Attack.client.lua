-- The basic attack: hold the mouse, the attack button of phones, a finger on a monster or
-- R2, and the hero keeps striking at the pace of his class. Aim chooses whom; the server
-- decides whether the blow counts.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = require(Modules:WaitForChild("Remotes"))
local ClassData = require(Modules:WaitForChild("ClassData"))
local WeaponSkills = require(Modules:WaitForChild("WeaponSkills"))
local Aim = require(script.Parent:WaitForChild("Aim"))
local Kit = require(script.Parent:WaitForChild("HudKit"))
local Palettes = require(script.Parent:WaitForChild("Heroes"):WaitForChild("Palettes"))

local v2 = Vector2.new
local MARGIN = 3.5 -- the server allows 4 studs over the range, and the monster moves meanwhile
local AGAIN = 0.07 -- a request that came a moment too early is lost: a second one follows
local SLIP = 18 -- pixels a finger may move before it turns the camera instead

local player = Players.LocalPlayer
local holding -- { source = input, or "button" / "pad", target = monster it began on, from }
local nextAt, again = 0, nil

---------------------------------------------------------------- blows
local function classOf()
	local character = player.Character
	local class = character and character:GetAttribute("Class")
	return ClassData[class] and class, character
end

local function reachOf(info)
	return info.AttackRange * Aim.stats.AttackReach + MARGIN
end

-- Seconds between two blows, shorter while a buff of my own weapon hurries them.
local function pace(class, character)
	local seconds = ClassData[class].AttackCooldown
	if (character:GetAttribute("BuffHaste") or 0) > workspace:GetServerTimeNow() then
		local most = 0
		for _, name in ipairs({ "WeaponSkill", "WeaponSkill2" }) do
			local id = character:GetAttribute(name)
			local skill = id and WeaponSkills.Get(class, id)
			most = math.max(most, skill and skill.Buff and skill.Buff.Haste or 0)
		end
		seconds *= 1 - most
	end
	return seconds
end

local function inReach(model, reach)
	for _, monster in ipairs(Aim.monsters) do
		if monster.model == model then
			return (monster.root.Position - player.Character.PrimaryPart.Position).Magnitude <= reach
		end
	end
	return false
end

local function strike(now)
	local class, character = classOf()
	local root = character and character.PrimaryPart
	if not class or not root then
		return
	end
	local reach, wait = reachOf(ClassData[class]), pace(class, character)
	local enemy = holding.target and inReach(holding.target, reach) and holding.target or Aim.enemy(reach)
	nextAt = now + wait
	local point = nil
	if enemy then
		point = enemy:GetPivot().Position
		Aim.face((point - root.Position) * Vector3.new(1, 0, 1), math.min(wait, 0.4))
	elseif not Aim.touch then
		point = Aim.point(reach) -- a blow in the air goes where the crosshair is
		Aim.face(Aim.direction(), math.min(wait, 0.4))
	end
	Remotes.Get("RequestAttack"):FireServer(enemy, point)
	again = { at = now + AGAIN, seq = character:GetAttribute("ActionSeq"), enemy = enemy, point = point }
end

---------------------------------------------------------------- the button of phones
local SIZE = 100
local gui = Kit.make("ScreenGui", nil, {
	Name = "VaultAttack",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 4,
	Enabled = false,
})
gui.Parent = player:WaitForChild("PlayerGui")
local MIDDLE = v2(0.5, 0.5)
local function centred(size, zIndex)
	return { AnchorPoint = MIDDLE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(size, size), ZIndex = zIndex }
end
local button = Kit.make("TextButton", gui, { AnchorPoint = MIDDLE, Size = UDim2.fromOffset(SIZE, SIZE), BackgroundColor3 = Kit.Colors.Inset, AutoButtonColor = false, Text = "" })
Kit.corner(button, "round")
Kit.stroke(button, Kit.Colors.Gold, 4)
local scale = Kit.make("UIScale", button)
local spark = Kit.picture(button, "burst", centred(1.55, 0))
local plate = Kit.skin(button, "orb", SIZE * 0.0715)
plate.ZIndex = 1
local icon = Kit.icon(button, "Item", "Weapons", centred(0.66, 3))

local layoutScale, laidOut = 1, 0

-- Beside the skill buttons, wherever SkillBar has put them: the first of these places
-- that no button covers.
local function layout()
	local screen = gui.AbsoluteSize
	if screen.X < 1 then
		return
	end
	layoutScale = math.clamp(math.min(screen.X / 960, screen.Y / 540), 0.78, 1.15)
	local radius = SIZE / 2 * layoutScale
	local others = {}
	local bar = player.PlayerGui:FindFirstChild("VaultSkillBar")
	for _, other in ipairs(bar and bar:GetChildren() or {}) do
		if other:IsA("GuiButton") and other.Visible then
			local at, own = other.Position, other:FindFirstChildOfClass("UIScale")
			table.insert(others, {
				x = at.X.Scale * screen.X + at.X.Offset, y = at.Y.Scale * screen.Y + at.Y.Offset,
				radius = other.Size.X.Offset / 2 * (own and own.Scale or 1),
			})
		end
	end
	local phone = math.min(screen.X, screen.Y) <= 500
	local places = {}
	local x0, y0 = phone and -60 or -110, phone and -55 or -150 -- Roblox's jump button, as in SkillBar
	if screen.X > screen.Y then -- beside the ultimate, then farther along the bottom
		for i = 0, 8 do
			table.insert(places, v2(x0 - (phone and 170 or 210) - i * 22, y0 - 6))
		end
	else -- an upright phone has no room there: over the buttons, near the right thumb
		for i = 0, 10 do
			table.insert(places, v2(x0 - 44, y0 - 165 - i * 16))
		end
	end
	for i, place in ipairs(places) do
		local x, y = screen.X + place.X, screen.Y + place.Y
		local free = true
		for _, other in ipairs(others) do
			free = free and (v2(x, y) - v2(other.x, other.y)).Magnitude > other.radius + radius + 8
		end
		if free or i == #places then
			button.Position = UDim2.fromOffset(x, y)
			break
		end
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

button.InputBegan:Connect(function(input)
	if (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) and input.UserInputState == Enum.UserInputState.Begin then
		holding = { source = input }
	end
end)

---------------------------------------------------------------- mouse, fingers on monsters, gamepad
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not Aim.free() or not Aim.fight then
		return
	end
	local kind = input.UserInputType
	if kind == Enum.UserInputType.MouseButton1 then
		holding = { source = input }
	elseif input.KeyCode == Enum.KeyCode.ButtonR2 then
		holding = { source = input }
	elseif kind == Enum.UserInputType.Touch and not holding then
		local at = v2(input.Position.X, input.Position.Y)
		local monster = Aim.at(at + GuiService:GetGuiInset(), 26)
		if monster then
			holding = { source = input, target = monster.model, from = at }
		end
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if holding and holding.from and holding.source == input and (v2(input.Position.X, input.Position.Y) - holding.from).Magnitude > SLIP then
		holding = nil
	end
end)

UserInputService.InputEnded:Connect(function(input)
	local source = holding and holding.source
	if source and (source == input or source.UserInputType == input.UserInputType and source.KeyCode == input.KeyCode and input.UserInputType ~= Enum.UserInputType.Touch) then
		holding = nil
	end
end)

---------------------------------------------------------------- every frame
local shownClass, press, look = nil, 0, 0

RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	local free = Aim.free() and Aim.fight
	if not free then
		holding = nil
	end
	if again and now >= again.at then
		local character = player.Character
		if free and character and character:GetAttribute("ActionSeq") == again.seq then
			Remotes.Get("RequestAttack"):FireServer(again.enemy, again.point)
		end
		again = nil
	end
	if holding and now >= nextAt then
		press = 1
		strike(now)
	end

	gui.Enabled = Aim.touch and free
	if not gui.Enabled then
		return
	end
	local class = classOf()
	if class ~= shownClass and class then
		shownClass = class
		spark.ImageColor3 = Palettes.Class[class].glow
		icon.ImageColor3 = Palettes.Class[class].glowLight
	end
	if now >= laidOut then -- SkillBar may have moved its buttons
		laidOut = now + 1
		layout()
	end
	if now >= look and class then
		look = now + 0.1
		local near = Aim.enemy(reachOf(ClassData[class])) ~= nil
		spark.ImageTransparency = near and 0.1 or 0.65
	end
	press = math.max(0, press - dt * 6)
	scale.Scale = layoutScale * (1 - press * 0.1) * (holding and 0.95 or 1)
	spark.Rotation = now * 40 % 360
	spark.Size = UDim2.fromScale(1.5 + press * 0.35, 1.5 + press * 0.35)
	icon.Rotation = -28 * press
end)
