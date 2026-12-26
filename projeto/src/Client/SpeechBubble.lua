-- Brush-stroke speech bubble: a name in gold over a line or two of text, floating above
-- somebody's head at a fixed size on the screen. It takes no clicks.
--
--   local bubble = SpeechBubble.new(parent, part)     its tip points at `part`
--   bubble:say(name, text)
--   bubble:hush()             closes
--   bubble:step(now)          every frame: writes the letters, opens and closes

local HudKit = require(script.Parent:WaitForChild("HudKit"))

local SpeechBubble = {}
SpeechBubble.__index = SpeechBubble

local C, make = HudKit.Colors, HudKit.make
local WIDTH, HEIGHT = 330, 98
local LETTERS = 48 -- per second
local POP = 0.14 -- seconds to open or close

-- The painted plate and its lettering inside any parent.
function SpeechBubble.draw(parent)
	local body = make("Frame", parent, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(1, 1) })
	-- the tip sticks out below the brush
	local tip = make("Frame", body, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(20, 20), Rotation = 45, BackgroundColor3 = C.Outline })
	HudKit.stroke(tip, C.Gold, 2)
	local plate = HudKit.frame(body, { Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 1, -24), BackgroundColor3 = C.Night }, 16)
	HudKit.stroke(plate, C.Gold, 2)
	HudKit.skin(plate, "panel", 9, false, 0.42)
	local name = HudKit.label(plate, { Display = true, Position = UDim2.fromOffset(20, 6), Size = UDim2.new(1, -40, 0, 22), TextSize = 21, TextColor3 = C.Gold, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = false, ZIndex = 2 })
	local text = HudKit.label(plate, { Position = UDim2.fromOffset(20, 29), Size = UDim2.new(1, -40, 1, -32), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 2 })
	return body, name, text
end

function SpeechBubble.new(parent, part)
	local gui = make("BillboardGui", parent, {
		Name = "SpeechBubble",
		Adornee = part,
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		SizeOffset = Vector2.new(0, 0.5), -- grows upwards from the head
		AlwaysOnTop = true, -- the roofs of the stalls hang low
		LightInfluence = 0,
		Active = false,
		ClipsDescendants = false,
		Enabled = false,
		ResetOnSpawn = false,
	})
	local body, name, text = SpeechBubble.draw(gui)
	return setmetatable({ gui = gui, size = make("UIScale", body, { Scale = 0 }), name = name, text = text, shown = 0, talking = false, began = 0, last = 0 }, SpeechBubble)
end

function SpeechBubble:say(name, text)
	-- smaller on a phone
	local camera = workspace.CurrentCamera
	local small = camera and camera.ViewportSize.Y < 520
	self.gui.Size = small and UDim2.fromOffset(WIDTH * 0.8, HEIGHT * 0.9) or UDim2.fromOffset(WIDTH, HEIGHT)
	self.text.TextSize = small and 12 or 14
	self.name.Text, self.text.Text = HudKit.upper(name), text
	self.text.MaxVisibleGraphemes = 0
	self.talking, self.began = true, self.last
end

function SpeechBubble:hush()
	self.talking = false
end

function SpeechBubble:step(now)
	local dt = now - self.last
	self.last = now
	if not self.talking and self.shown == 0 then
		return
	end
	local step = math.min(dt, 0.1) / POP
	self.shown = math.clamp(self.shown + (self.talking and step or -step), 0, 1)
	self.size.Scale = self.shown * (1.3 - 0.3 * self.shown) -- a little past its size, then back
	self.gui.Enabled = self.shown > 0
	if self.talking then
		self.text.MaxVisibleGraphemes = math.floor((now - self.began) * LETTERS)
	end
end

return SpeechBubble
