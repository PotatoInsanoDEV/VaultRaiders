-- Physical prize wheel and capsule machine. Clients animate the wheel; the
-- server only stores the resting angle. Each rotating part keeps its offset
-- from the hub (angle 0) in the "Offset" attribute. Parts called or inside "Plain" are the
-- simple look: clients hide them under the art of Client/Arena/Town/Plaza.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SpinData = require(ReplicatedStorage.Modules.SpinData)
local Plan = require(ReplicatedStorage.Modules.CityPlan)
local Kit = require(script.Parent.WorldKit)

local SpinWheel = {}

local WHEEL, CAPSULES = Plan.Plaza.Wheel, Plan.Plaza.Capsules
local RADIUS = WHEEL.Radius
local HUB_HEIGHT = WHEEL.Hub

local model, plain, hub

local function part(parent, props, className)
	local object = Instance.new(className or "Part")
	object.Anchored = true
	object.CanCollide = false
	object.TopSurface = Enum.SurfaceType.Smooth
	object.BottomSurface = Enum.SurfaceType.Smooth
	object.Material = Enum.Material.SmoothPlastic
	for key, value in pairs(props) do
		object[key] = value
	end
	object.Parent = parent
	return object
end

local function rotating(object)
	object:SetAttribute("Offset", hub:ToObjectSpace(object.CFrame))
	return object
end

-- `y` and `height` are shares of the plate, from its outer end.
local function text(parent, value, y, height)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(0, y)
	label.Size = UDim2.fromScale(1, height)
	label.Text = value
	label.TextScaled = true
	label.Font = Enum.Font.Bangers
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(24, 12, 20)
	stroke.Thickness = 5
	stroke.Parent = label
end

local function station(target, promptName, place)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = promptName
	prompt.ObjectText = place.Title
	prompt.ActionText = place.Action
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = target
	Kit.sign(target, place.Title, nil, place.Color, place.Sign - target.Size.Y / 2)
end

local function buildWheel()
	local base = Plan.frame(WHEEL)
	hub = base * CFrame.new(0, HUB_HEIGHT, 0)

	local dark = Color3.fromRGB(45, 35, 60)
	local gold = Color3.fromRGB(240, 190, 60)

	part(plain, { Size = Vector3.new(12, 1, 5), CFrame = base * CFrame.new(0, 0.5, 0), Color = dark, CanCollide = true })
	-- the two guardians of the art stand here
	for _, x in ipairs({ -1, 1 }) do
		part(plain, { Size = Vector3.new(2.4, HUB_HEIGHT, 2.4), CFrame = base * CFrame.new(x * (RADIUS + 2.1), HUB_HEIGHT / 2, -0.4), Color = dark, CanCollide = true })
	end
	part(plain, { Size = Vector3.new(RADIUS * 2 + 4, 1.2, 1), CFrame = hub * CFrame.new(0, 0, -1.2), Color = dark })

	local slice = math.pi * 2 / #SpinData.Wheel
	local height = RADIUS * math.cos(slice / 2)
	local halfBase = RADIUS * math.sin(slice / 2)
	for index, prize in ipairs(SpinData.Wheel) do
		local angle = (index - 1) * slice
		local radial = hub:VectorToWorldSpace(Vector3.new(math.sin(angle), math.cos(angle), 0))
		local tangent = hub:VectorToWorldSpace(Vector3.new(math.cos(angle), -math.sin(angle), 0))

		-- two right wedges make one triangular slice
		for _, side in ipairs({ 1, -1 }) do
			local t = tangent * side
			local position = hub.Position + radial * (height / 2) + t * (halfBase / 2)
			rotating(part(model, {
				Name = "Plain",
				Size = Vector3.new(0.8, height, halfBase),
				CFrame = CFrame.fromMatrix(position, (-radial):Cross(-t), -radial, -t),
				Color = prize.Color,
			}, "WedgePart"))
		end

		local back = -hub.ZVector
		local plate = rotating(part(model, {
			Size = Vector3.new(halfBase * 1.6, RADIUS * 0.76, 0.1),
			CFrame = CFrame.fromMatrix(hub.Position + radial * (RADIUS * 0.6) + hub.ZVector * 0.84, radial:Cross(back), radial, back),
			Transparency = 1,
		}))
		local surface = Instance.new("SurfaceGui")
		surface.Face = Enum.NormalId.Front
		surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		surface.PixelsPerStud = 50
		surface.LightInfluence = 0
		surface.Parent = plate
		-- the icon of the art shows between the two lines
		text(surface, prize.Label, 0.03, 0.27)
		text(surface, string.format("%g%%", SpinData.WheelChance(index)), 0.84, 0.14)

		-- peg/bulb on the rim between slices
		local edge = angle + slice / 2
		rotating(part(model, {
			Name = "Plain",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.8, 0.8, 0.8),
			CFrame = hub * CFrame.new(math.sin(edge) * RADIUS, math.cos(edge) * RADIUS, 0.5),
			Color = Color3.fromRGB(255, 240, 170),
			Material = Enum.Material.Neon,
		}))
	end

	rotating(part(model, {
		Name = "Plain",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.6, 2.2, 2.2),
		CFrame = hub * CFrame.new(0, 0, 0.3) * CFrame.Angles(0, math.pi / 2, 0),
		Color = gold,
		Material = Enum.Material.Metal,
	}))

	-- fixed pointer at the top, tip pointing down
	for _, side in ipairs({ 1, -1 }) do
		local up = hub.UpVector
		local back = -hub.RightVector * side
		part(plain, {
			Size = Vector3.new(0.5, 2, 0.8),
			CFrame = CFrame.fromMatrix(
				(hub * CFrame.new(side * 0.4, RADIUS + 0.4, 1.1)).Position,
				(-up):Cross(back),
				-up,
				back
			),
			Color = Color3.fromRGB(235, 50, 70),
			Material = Enum.Material.Neon,
		}, "WedgePart")
	end

	local console = part(plain, {
		Name = "WheelConsole",
		Size = Vector3.new(3, 2.5, 1.5),
		CFrame = base * CFrame.new(0, 1.25, 3.5),
		Color = gold,
		CanCollide = true,
	})
	station(console, "SpinWheelPrompt", WHEEL)
end

local function buildGacha()
	local base = Plan.frame(CAPSULES)
	local body = part(plain, {
		Name = "GachaMachine",
		Size = Vector3.new(5, 4, 5),
		CFrame = base * CFrame.new(0, 2, 0),
		Color = Color3.fromRGB(200, 50, 90),
		CanCollide = true,
	})
	part(plain, {
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(5.5, 5.5, 5.5),
		CFrame = base * CFrame.new(0, 6.4, 0),
		Color = Color3.fromRGB(180, 230, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.6,
		CanCollide = true,
	})
	for i, rarity in ipairs(SpinData.Rarities) do
		local angle = i * math.pi / 2
		part(plain, {
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.8, 1.8, 1.8),
			CFrame = base * CFrame.new(math.cos(angle) * 1.1, 5.2 + i * 0.4, math.sin(angle) * 1.1),
			Color = require(ReplicatedStorage.Modules.ItemData).Rarity[rarity.Id].Color,
			Material = Enum.Material.Neon,
		})
	end
	part(plain, {
		Size = Vector3.new(2, 1.2, 0.3),
		CFrame = base * CFrame.new(0, 1.5, 2.6),
		Color = Color3.fromRGB(30, 20, 35),
	})
	station(body, "GachaPrompt", CAPSULES)
end

function SpinWheel.Build()
	if model then
		return
	end
	model = Instance.new("Model")
	model.Name = "PrizeCorner"
	plain = Instance.new("Folder")
	plain.Name = "Plain"
	plain.Parent = model
	buildWheel()
	buildGacha()
	model:SetAttribute("Angle", 0)
	model:SetAttribute("Hub", hub)
	model.Parent = workspace
end

-- Where the two stations stand, for server-side distance checks
SpinWheel.Positions = { Wheel = WHEEL.At, Gacha = CAPSULES.At }

function SpinWheel.GetAngle()
	return model:GetAttribute("Angle")
end

-- Moves the parts to the resting angle (radians, counterclockwise)
function SpinWheel.SetAngle(angle)
	model:SetAttribute("Angle", angle)
	local turned = hub * CFrame.Angles(0, 0, angle)
	for _, object in ipairs(model:GetChildren()) do
		local offset = object:GetAttribute("Offset")
		if offset then
			object.CFrame = turned * offset
		end
	end
end

return SpinWheel
