-- "Press E" cards of the shops, portals and trades, in the brush style of the HUD. They hang
-- to the right of the hero instead of in front of them, and work by key, click and touch.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local HudKit = require(script.Parent:WaitForChild("HudKit"))

local C, make = HudKit.Colors, HudKit.make
local WIDTH, HEIGHT = 224, 70
local SIDE = 7 -- studs to the right of the prompt, as the camera sees it
local POP = 0.12 -- seconds to open

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local cards = {} -- [prompt] = { gui, size, fill, shown, held }

local function custom(object)
	if object:IsA("ProximityPrompt") then
		object.Style = Enum.ProximityPromptStyle.Custom
	end
end

local function keyName(prompt, inputType)
	if inputType == Enum.ProximityPromptInputType.Touch then
		return "!"
	elseif inputType == Enum.ProximityPromptInputType.Gamepad then
		return (prompt.GamepadKeyCode.Name:gsub("^Button", ""))
	end
	return prompt.KeyboardKeyCode.Name
end

local function draw(prompt, inputType)
	local camera = workspace.CurrentCamera
	local small = camera and camera.ViewportSize.Y < 520
	local gui = make("BillboardGui", playerGui, {
		Name = "PromptCard",
		Adornee = prompt.Parent,
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		StudsOffset = Vector3.new(SIDE, 0, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		Active = true, -- a tap on the card counts
		ClipsDescendants = false,
		ResetOnSpawn = false,
	})
	local body = make("Frame", gui, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) })
	local plate = HudKit.frame(body, { Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 1, -12), BackgroundColor3 = C.Night }, 14)
	HudKit.stroke(plate, C.Gold, 2)
	HudKit.skin(plate, "panel", 8, false, 0.36)
	local key = HudKit.frame(plate, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(36, 36), BackgroundColor3 = C.Gold, ZIndex = 2 }, 9)
	HudKit.stroke(key, C.Outline, 2)
	HudKit.label(key, { Display = true, Size = UDim2.fromScale(1, 1), Text = keyName(prompt, inputType), TextSize = 26, TextColor3 = C.Text, ZIndex = 3 })
	HudKit.label(plate, { Position = UDim2.fromOffset(58, 7), Size = UDim2.new(1, -66, 0, 15), Text = prompt.ObjectText, TextSize = 12, TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2 })
	HudKit.label(plate, { Display = true, Position = UDim2.fromOffset(58, 22), Size = UDim2.new(1, -66, 0, 26), Text = HudKit.upper(prompt.ActionText), TextSize = 23, TextColor3 = C.Gold, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = false, ZIndex = 2 })
	-- fills while the key is held
	local fill = make("Frame", plate, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -5), Size = UDim2.fromOffset(0, 3), BackgroundColor3 = C.Ember, ZIndex = 3 })

	local tap = make("TextButton", body, { BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), ZIndex = 5 })
	local card = { gui = gui, size = make("UIScale", body, { Scale = 0 }), full = small and 0.86 or 1, fill = fill, shown = 0 }
	local pressed = false
	tap.InputBegan:Connect(function(input)
		if (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) and input.UserInputState ~= Enum.UserInputState.Change then
			pressed = true
			prompt:InputHoldBegin()
		end
	end)
	local function let()
		if pressed then
			pressed = false
			prompt:InputHoldEnd()
		end
	end
	tap.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			let()
		end
	end)
	-- the finger may lift outside of the card
	card.release = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			let()
		end
	end)
	card.let = let
	return card
end

local function drop(prompt)
	local card = cards[prompt]
	if card then
		cards[prompt] = nil
		card.let()
		card.release:Disconnect()
		card.gui:Destroy()
	end
end

workspace.DescendantAdded:Connect(custom)
for _, object in ipairs(workspace:GetDescendants()) do
	custom(object)
end

ProximityPromptService.PromptShown:Connect(function(prompt, inputType)
	if prompt.Style ~= Enum.ProximityPromptStyle.Custom then
		return
	end
	drop(prompt)
	cards[prompt] = draw(prompt, inputType)
end)
ProximityPromptService.PromptHidden:Connect(drop)
ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
	if cards[prompt] then
		cards[prompt].held = os.clock()
	end
end)
ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt)
	if cards[prompt] then
		cards[prompt].held = nil
	end
end)

RunService.RenderStepped:Connect(function(dt)
	for prompt, card in pairs(cards) do
		card.shown = math.min(1, card.shown + dt / POP)
		card.size.Scale = card.full * card.shown * (1.3 - 0.3 * card.shown)
		card.gui.Enabled = not HudKit.Busy and not HudKit.Trading
		local done = card.held and prompt.HoldDuration > 0 and math.min(1, (os.clock() - card.held) / prompt.HoldDuration) or 0
		card.fill.Size = UDim2.new(done, -24 * done, 0, 3)
	end
end)
