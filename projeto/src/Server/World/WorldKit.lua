-- Small part-building helpers shared by the city and dungeon builders.

local WorldKit = {}

local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))
local GOLD = Color3.fromRGB(232, 188, 84)

function WorldKit.part(parent, props, className)
	local p = Instance.new(className or "Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for key, value in pairs(props) do
		p[key] = value
	end
	p.Parent = parent
	return p
end

function WorldKit.box(parent, cframe, size, color, material)
	return WorldKit.part(parent, { CFrame = cframe, Size = size, Color = color, Material = material or Enum.Material.SmoothPlastic })
end

-- upright cylinder centred on cframe
function WorldKit.column(parent, cframe, height, diameter, color, material)
	return WorldKit.part(parent, {
		Shape = Enum.PartType.Cylinder,
		CFrame = cframe * UPRIGHT,
		Size = Vector3.new(height, diameter, diameter),
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
	})
end

function WorldKit.ball(parent, position, diameter, color, material)
	return WorldKit.part(parent, {
		Shape = Enum.PartType.Ball,
		Position = position,
		Size = Vector3.new(diameter, diameter, diameter),
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
	})
end

function WorldKit.solid(p)
	p.CanCollide = true
	p.CanQuery = true
	return p
end

function WorldKit.light(parent, color, range, brightness)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Shadows = false
	light.Parent = parent
	return light
end

function WorldKit.sparkles(parent, color, rate)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 0.8
	emitter.Size = NumberSequence.new(0.4, 0)
	emitter.Transparency = NumberSequence.new(0.1, 1)
	emitter.Lifetime = NumberRange.new(2, 4)
	emitter.Speed = NumberRange.new(0.5, 2)
	emitter.SpreadAngle = Vector2.new(60, 60)
	emitter.Rate = rate
	emitter.Parent = parent
	return emitter
end

-- Big outlined lettering like the HUD's, `height` studs above the middle of `parent`.
-- The title goes from white to `color` over a hard dark copy of itself.
local INK = Color3.fromRGB(24, 12, 20)
function WorldKit.sign(parent, text, subtitle, color, height)
	local small = subtitle ~= nil and subtitle ~= ""
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Sign"
	billboard.Size = UDim2.fromScale(13, small and 3.6 or 2.6)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	billboard.MaxDistance = 120
	billboard.LightInfluence = 0
	billboard.Parent = parent
	local function line(value, y, size, textColor, outline)
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(0, y)
		label.Size = UDim2.fromScale(1, size)
		label.Rotation = -2
		label.Text = value
		label.TextScaled = true
		label.Font = Enum.Font.Bangers
		label.TextColor3 = textColor
		label.Parent = billboard
		local stroke = Instance.new("UIStroke")
		stroke.Color = INK
		stroke.Thickness = outline
		stroke.Parent = label
		return label
	end
	local tall = small and 0.68 or 0.94
	line(text, 0.05, tall, INK, 3)
	local title = line(text, 0, tall, Color3.new(1, 1, 1), 3)
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.52, color:Lerp(Color3.new(1, 1, 1), 0.3)),
		ColorSequenceKeypoint.new(1, color),
	})
	fade.Parent = title
	if small then
		line(subtitle, 0.7, 0.28, Color3.fromRGB(255, 240, 220), 2)
	end
end

-- walk-up portal arch facing +Z; returns its ProximityPrompt. Everything is in
-- a "Plain" folder: clients that draw something better hide it, the prompt stays.
function WorldKit.portal(position, color, title, subtitle, action, promptName)
	local model = Instance.new("Model")
	model.Name = promptName .. "Arch"
	local plain = Instance.new("Folder")
	plain.Name = "Plain"
	plain.Parent = model
	local base = CFrame.new(position)
	local stone = Color3.fromRGB(206, 196, 214)
	for _, side in ipairs({ -1, 1 }) do
		WorldKit.solid(WorldKit.box(plain, base * CFrame.new(side * 6, 6, 0), Vector3.new(2.4, 12, 3), stone, Enum.Material.Marble))
		WorldKit.box(plain, base * CFrame.new(side * 6, 12.4, 0), Vector3.new(3.2, 0.8, 3.8), GOLD, Enum.Material.Metal)
		WorldKit.ball(plain, position + Vector3.new(side * 6, 14, 0), 2, color, Enum.Material.Neon)
	end
	for i = 0, 7 do
		local angle = (i + 0.5) / 8 * math.pi
		WorldKit.box(
			plain,
			base * CFrame.new(math.cos(angle) * 6, 12 + math.sin(angle) * 6, 0) * CFrame.Angles(0, 0, angle),
			Vector3.new(2, 2.8, 2.6),
			stone,
			Enum.Material.Marble
		)
	end
	local veil = WorldKit.box(plain, base * CFrame.new(0, 7.5, 0), Vector3.new(9.6, 15, 0.4), color, Enum.Material.ForceField)
	veil.CanQuery = true
	WorldKit.light(veil, color, 24, 1.5)
	WorldKit.sparkles(veil, color, 18)
	WorldKit.column(plain, base * CFrame.new(0, 0.06, 3), 0.12, 11, color, Enum.Material.Neon).Transparency = 0.55
	WorldKit.sign(veil, title, subtitle, color, 12.5)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = promptName
	prompt.ObjectText = title
	prompt.ActionText = action
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.Parent = veil

	model.Parent = workspace
	return prompt
end

return WorldKit
