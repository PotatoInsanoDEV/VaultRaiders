-- The name of the form on a stroke of ink: across the screen for the hero who
-- awakens, above the head for the others.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PaintKit = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("PaintKit"))
local HudKit = require(script.Parent.Parent:WaitForChild("HudKit"))

local Banner = {}

local WIDE, HIGH = 640, 176
local make = HudKit.make

-- Dry brush stroke: ink over a coloured stroke, ragged ends, bristle gaps and drops.
function Banner.paint(canvas, c)
	local noise = math.noise
	local function brush(y0, height, seed, color, from, to)
		local function distance(x, y)
			local t = (x - from) / (to - from)
			local middle = y0 + math.sin(t * 2.6 + 0.4) * -9 + noise(x / 60, seed) * 5
			local half = height * (0.72 + 0.28 * math.sin(math.clamp(t, 0, 1) * math.pi) ^ 0.5) + noise(x / 26, seed + 4.3) * 7
			local edge = math.abs(y - middle) - half
			-- each bristle starts and stops at its own place
			local bristle = noise(y / 5.5, seed + 9.1) * 46 + noise(y / 1.9, seed + 2.7) * 18
			local ends = math.max(from + bristle + 26 - x, x - (to + bristle * 1.7 - 40))
			local gap = noise(y / 2.4, x / 210, seed) * 30 - 15 + math.clamp(t - 0.62, 0, 1) * 26
			return math.max(edge, ends, gap)
		end
		for top = 0, HIGH - 1, 8 do -- a few rows per frame
			canvas:fill(0, top, WIDE, top + 7, distance, color, 1, 1.6)
			task.wait()
		end
	end
	brush(96, 52, 3, c.deep, 18, 626)
	brush(82, 50, 6, c.main, 30, 610)
	brush(89, 45, 11, c.dark, 24, 604)
	local dice = Random.new(4)
	for i = 1, 26 do
		local x, y = dice:NextNumber(20, WIDE - 20), i % 2 == 0 and dice:NextNumber(14, 34) or dice:NextNumber(142, 164)
		local size = dice:NextNumber(1.2, 5)
		canvas:ellipse(x, y, size * 1.5, size, i % 3 == 0 and c.main or c.dark, 1, -8)
	end
	canvas:stroke({ Vector2.new(70, 134), Vector2.new(320, 128), Vector2.new(570, 119) }, function(t)
		return 4.5 * math.sin(t * math.pi)
	end, c.light)
end

-- Finished stroke of a form; paints it the first time. Yields.
local function stroke(form, colours)
	return PaintKit.texture("awakening/" .. form, WIDE, HIGH, nil, function(canvas)
		Banner.paint(canvas, colours)
	end)
end

function Banner.prepare(form, colours)
	task.spawn(pcall, stroke, form, colours)
end

local function build(parent, name, colours, form)
	local box = make("Frame", parent, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	make("UIAspectRatioConstraint", box, { AspectRatio = WIDE / HIGH })
	local ink = make("ImageLabel", box, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	task.spawn(function()
		local ok, content = pcall(stroke, form, colours)
		if ok then
			ink.ImageContent = content
		end
	end)
	local title = make("TextLabel", box, {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.82, 0.42), Rotation = -2,
		Font = HudKit.Display, TextScaled = true, TextColor3 = colours.white, Text = HudKit.upper(name), ZIndex = 2,
	})
	make("UIStroke", title, { Color = colours.dark, Thickness = 3 })
	return box, ink, title
end

-- `form` = its id, `wait` = seconds until the strike, when the name slams in.
function Banner.show(character, form, name, colours, wait)
	local own = character == Players.LocalPlayer.Character
	task.delay(wait, function()
		local root = character:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		local holder
		if own then
			holder = make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), { Name = "AwakeningName", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6 })
		else
			holder = make("BillboardGui", root, { Name = "AwakeningName", Size = UDim2.fromScale(11, 3), StudsOffsetWorldSpace = Vector3.new(0, 9, 0), MaxDistance = 90, LightInfluence = 0 })
		end
		local frame = own and make("Frame", holder, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.7), Size = UDim2.fromScale(0.62, 0.24), BackgroundTransparency = 1 }) or holder
		if own then
			make("UISizeConstraint", frame, { MaxSize = Vector2.new(760, 210) })
		end
		local box, ink, title = build(frame, name, colours, form)
		local zoom = make("UIScale", box, { Scale = 1.9 })
		ink.ImageTransparency, title.TextTransparency = 1, 1
		HudKit.tween(zoom, 0.16, { Scale = 1 }, Enum.EasingStyle.Quart)
		HudKit.tween(ink, 0.1, { ImageTransparency = 0 })
		HudKit.tween(title, 0.12, { TextTransparency = 0 })
		task.wait(0.2)
		HudKit.tween(zoom, 1.7, { Scale = 1.05 }, Enum.EasingStyle.Linear)
		task.wait(1.7)
		HudKit.tween(box, 0.28, { Position = UDim2.fromScale(0.56, 0.5) })
		HudKit.tween(ink, 0.28, { ImageTransparency = 1 })
		HudKit.tween(title, 0.24, { TextTransparency = 1 })
		HudKit.tween(title:FindFirstChildOfClass("UIStroke"), 0.2, { Transparency = 1 })
		task.wait(0.3)
		holder:Destroy()
	end)
end

return Banner
