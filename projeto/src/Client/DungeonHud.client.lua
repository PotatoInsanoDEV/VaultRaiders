-- What is happening in the fight: the zone banner at the top and the combo counter.
-- The dungeon server sends WaveStatus with Title / Subtitle, Wave, Remaining,
-- Countdown and Boss.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = require(Modules:WaitForChild("Remotes"))
local Kit = require(script.Parent:WaitForChild("HudKit"))

local C = Kit.Colors
local make, label, tween = Kit.make, Kit.label, Kit.tween
local BOSS_TINT = Color3.fromRGB(255, 120, 120)
local ANNOUNCE_TIME = 3.5

local player = Players.LocalPlayer
local gui = make("ScreenGui", nil, {
	Name = "VaultZone",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 4,
})
gui.Parent = player:WaitForChild("PlayerGui")

---------------------------------------------------------------- zone banner
-- A change of zone is announced on a big stroke that fades out. Fights keep one
-- slim line with the enemies left.
local announce = make("Frame", gui, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 4),
	Size = UDim2.fromOffset(400, 62),
	BackgroundTransparency = 1,
	Visible = false,
})
local announceScale = make("UIScale", announce)
local stroke = Kit.picture(announce, "brush", { Position = UDim2.fromOffset(-30, -10), Size = UDim2.new(1, 60, 1, 16) })
local title = label(announce, { Display = true, Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 32), TextSize = 32, Text = "" })
local subtitle = label(announce, { Position = UDim2.fromOffset(0, 35), Size = UDim2.new(1, 0, 0, 16), TextSize = 13, TextColor3 = C.Gold, Text = "" })

local slim = make("Frame", gui, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 2),
	Size = UDim2.fromOffset(300, 34),
	BackgroundTransparency = 1,
	Visible = false,
})
local slimScale = make("UIScale", slim)
local slimText = label(slim, { Display = true, Size = UDim2.new(1, 0, 0, 22), TextSize = 21, TextWrapped = false, Text = "" })
local _, slimFill = Kit.bar(slim, { Position = UDim2.fromOffset(20, 23), Size = UDim2.new(1, -40, 0, 11) }, C.Gold)

local layoutScale = 1
local announced -- last title shown big
local announceId = 0
local fighting = false
local wave, waveTotal = nil, 0

local function setAnnounceAlpha(transparency, time)
	local goals = { [stroke] = { ImageTransparency = transparency }, [title] = { TextTransparency = transparency }, [subtitle] = { TextTransparency = transparency } }
	for object, goal in pairs(goals) do
		tween(object, time, goal)
		local outline = object:FindFirstChildOfClass("UIStroke")
		if outline then
			tween(outline, time, { Transparency = transparency })
		end
	end
end

local function announceZone()
	announceId += 1
	local id = announceId
	announce.Visible, slim.Visible = true, false
	setAnnounceAlpha(0, 0.1)
	announceScale.Scale = layoutScale * 1.35
	tween(announceScale, 0.4, { Scale = layoutScale }, Enum.EasingStyle.Back)
	task.delay(ANNOUNCE_TIME, function()
		if announceId ~= id then
			return
		end
		setAnnounceAlpha(1, 0.5)
		task.wait(0.45)
		if announceId == id then
			announce.Visible, slim.Visible = false, fighting
		end
	end)
end

local function onStatus(info)
	local boss = info.Boss == true
	fighting = not info.InCity
	title.Text, subtitle.Text = info.Title, info.Subtitle or ""
	stroke.ImageColor3 = boss and BOSS_TINT or Color3.new(1, 1, 1)

	if info.Wave ~= wave then
		wave, waveTotal = info.Wave, 0
	end
	waveTotal = math.max(waveTotal, info.Remaining or 0)
	local ratio, line = 0, info.Subtitle or ""
	if info.Countdown then
		ratio = math.clamp(info.Countdown / 10, 0, 1)
	elseif info.Remaining and info.Remaining > 0 then
		ratio = info.Remaining / waveTotal
		line = info.Title .. "  •  " .. info.Remaining .. (info.Remaining == 1 and " INIMIGO" or " INIMIGOS")
	end
	slimText.Text = line
	slimText.TextColor3 = boss and C.Red or C.Text
	slimFill.BackgroundColor3 = boss and C.Red or C.Gold
	tween(slimFill, 0.25, { Size = UDim2.fromScale(ratio, 1) })

	if info.Title ~= announced then
		announced = info.Title
		announceZone()
	elseif not announce.Visible then
		slim.Visible = fighting
	end
end

Remotes.Get("WaveStatus").OnClientEvent:Connect(function(info)
	if info.Title then
		onStatus(info)
	end
end)

-- the first zone, once the player has a class
local function welcome(data)
	if data and data.Class and not announced then
		onStatus({ Title = "CIDADE DE AURORA", Subtitle = "Escolha um portal ao norte", InCity = true })
	end
end
Remotes.Get("UpdateInventory").OnClientEvent:Connect(welcome)

---------------------------------------------------------------- combo counter
local COMBO_TIME = 3
local RANKS = { -- hits, word, colour
	{ 60, "LENDÁRIO!", Color3.fromRGB(255, 70, 210) },
	{ 35, "INSANO!", Color3.fromRGB(190, 96, 255) },
	{ 20, "BRUTAL!", Color3.fromRGB(255, 58, 48) },
	{ 10, "ÓTIMO!", Color3.fromRGB(255, 132, 24) },
	{ 0, "", C.Gold },
}

local combo = make("Frame", gui, {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -22, 0.36, 0),
	Size = UDim2.fromOffset(190, 132),
	BackgroundTransparency = 1,
	Rotation = -5,
	Visible = false,
})
local comboScale = make("UIScale", combo)
local splash = Kit.picture(combo, "burst", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.36),
	Size = UDim2.fromOffset(170, 150),
	ZIndex = 0,
})
local count = label(combo, { Display = true, Size = UDim2.new(1, 0, 0, 86), TextSize = 88, TextWrapped = false, ZIndex = 2, Text = "" })
count:FindFirstChildOfClass("UIStroke").Thickness = 4
local countPaint = Kit.gradient(count, Color3.new(1, 1, 1), C.Gold)
local countScale = make("UIScale", count)
Kit.picture(combo, "brush", { Position = UDim2.fromOffset(-6, 72), Size = UDim2.new(1, 12, 0, 46) })
label(combo, { Display = true, Position = UDim2.fromOffset(0, 80), Size = UDim2.new(1, 0, 0, 30), TextSize = 30, ZIndex = 2, Text = "GOLPES" })
local _, timer = Kit.bar(combo, { Position = UDim2.fromOffset(28, 114), Size = UDim2.new(1, -56, 0, 10), ZIndex = 2 }, C.Gold)
local rank = label(combo, {
	Display = true,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0, -8),
	Size = UDim2.fromOffset(190, 34),
	TextSize = 32,
	ZIndex = 3,
	Text = "",
})

local hits, lastHit, pop = 0, 0, 0

-- every player hears of every hit: count only those of the local hero
Remotes.Get("PlayDamageEffect").OnClientEvent:Connect(function(_, _, attacker)
	if not attacker or attacker ~= player.Character then
		return
	end
	hits += 1
	lastHit, pop = os.clock(), 0.55
	for _, step in ipairs(RANKS) do
		if hits >= step[1] then
			rank.TextColor3 = step[3]
			rank.Text = step[2]
			splash.ImageColor3, timer.BackgroundColor3 = step[3], step[3]
			countPaint.Color = ColorSequence.new(Color3.new(1, 1, 1), step[3])
			break
		end
	end
	count.Text = tostring(hits)
	combo.Visible = hits >= 2
end)

RunService.RenderStepped:Connect(function(dt)
	if hits == 0 then
		return
	end
	local left = 1 - (os.clock() - lastHit) / COMBO_TIME
	if left <= 0 then
		hits, combo.Visible = 0, false
		return
	end
	timer.Size = UDim2.fromScale(left, 1)
	pop *= math.max(0, 1 - dt * 10)
	countScale.Scale = 1 + pop
	splash.ImageTransparency = math.clamp(1 - pop * 1.8, 0, 1)
	splash.Rotation = hits * 47 % 360
end)

---------------------------------------------------------------- layout
local function layout()
	local screen = gui.AbsoluteSize
	if screen.X < 1 then
		return
	end
	layoutScale = math.clamp(math.min(screen.X / 960, screen.Y / 540), 0.7, 1.15)
	announceScale.Scale, slimScale.Scale, comboScale.Scale = layoutScale, layoutScale, layoutScale
	-- on narrow screens the banner drops below the status card
	local top = screen.Y > screen.X and 12 + 112 * layoutScale or 2
	-- and on small ones it is shorter and gives way to the card
	local tall, wide = screen.Y > screen.X, screen.X < 800 and 300 or 400
	announce.Size = UDim2.fromOffset(wide, 62)
	local middle = tall and screen.X / 2 or math.max(screen.X / 2, 14 + (306 + 20 + wide / 2) * layoutScale)
	announce.Position = UDim2.fromOffset(middle, top + 4)
	slim.Position = UDim2.fromOffset(middle, top)
	combo.Position = UDim2.new(1, -22, UserInputService.TouchEnabled and (screen.Y < 400 and 0.24 or 0.3) or 0.38, 0)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

local ok, data = pcall(function()
	return Remotes.Get("GetPlayerData"):InvokeServer()
end)
if ok then
	welcome(data)
end
