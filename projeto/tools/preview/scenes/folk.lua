-- The townsfolk alone: WHO=Bia,Brasa,Iris,Astra,Teo,Flora,Rui, from the front, side, back and close;
-- LIFE=0.5,2,8 shows their habits at those seconds instead (add w to walk, g to greet: LIFE=2g), INFO=yes counts triangles
local v3 = Vector3.new
local Folk, Habits = module("Folk"), module("Habits")
local floor = Instance.new("Part")
floor.Size, floor.CFrame, floor.Anchored, floor.Color = v3(400, 1, 400), CFrame.new(0, -0.5, 0), true, Color3.fromRGB(206, 192, 186)
floor.Parent = workspace
if INFO then -- triangles of every part
	local MeshKit = module("MeshKit")
	local part = MeshKit.part
	function MeshKit.part(key, draw, options)
		return part(key, function(shape)
			draw(shape)
			print(#shape.faces, key)
		end, options)
	end
end
local names = string.split(WHO or "Bia", ",")
local shots = {}
for i, name in ipairs(names) do
	local x = (i - 1) * 40
	local someone = Folk.create(name)
	someone.model.Parent = workspace
	Folk.pose(someone, CFrame.new(x, 0, 0), {})
	local ink = Instance.new("Highlight")
	ink.FillTransparency, ink.OutlineColor, ink.Parent = 1, Color3.fromRGB(20, 10, 26), someone.model
	print(name, #someone.parts, "parts")
	if LIFE then
		-- one copy per moment, side by side
		for k, moment in ipairs(string.split(LIFE, ",")) do
			local at = CFrame.new(x + (k - 1) * 14, 0, 40)
			local copy = k == 1 and someone or Folk.create(name)
			copy.model.Parent = workspace
			local now = tonumber((string.gsub(moment, "[wg]", "")))
			Folk.pose(copy, at, Habits.pose(name, now, { greet = string.find(moment, "g") and 1, walk = string.find(moment, "w") and 1, stride = now * 6 }))
			local hand = copy.limbs.RightGrip
			print(name, moment, hand and at:PointToObjectSpace(hand * v3(1, 1.82, 0) * 1))
			table.insert(shots, { from = at * v3(-7, 6, -13), to = at * v3(0, 3.6, 0), fov = 40 })
		end
		continue
	end
	for _, view in ipairs({ { v3(-4.5, 4.8, -14), v3(0, 3.5, 0) }, { v3(13, 5, -5), v3(0, 3.5, 0) }, { v3(5, 6, 14), v3(0, 3.5, 0) }, { v3(-1.8, 5.9, -6.4), v3(0, 5.4, 0) } }) do
		table.insert(shots, { from = view[1] + v3(x, 0, 0), to = view[2] + v3(x, 0, 0), fov = 36 })
	end
end
-- the light of the city, see scenes/city.lua
local Light, Lighting = module("CityPlan").Light, game:GetService("Lighting")
local top = Light.ColorShift_Top
Lighting.PreviewAmbient = Light.OutdoorAmbient:Lerp(Color3.new(), 0.15)
Lighting.PreviewSun = Color3.new(top.R * Light.Brightness * 0.28, top.G * Light.Brightness * 0.28, top.B * Light.Brightness * 0.28)
Lighting.PreviewSky, Lighting.PreviewHorizon = Light.Haze:Lerp(Color3.new(), 0.2), Light.Haze
return { shots = shots }
