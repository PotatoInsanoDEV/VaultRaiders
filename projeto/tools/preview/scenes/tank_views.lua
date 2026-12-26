-- The Tank from many sides: MODE=full (default), close, black (silhouettes next to the Warrior), pose
local Body, Arsenal, v3 = module("Body"), module("Arsenal"), Vector3.new
local floor = Instance.new("Part")
floor.Size, floor.CFrame, floor.Anchored, floor.Color = v3(60, 1, 60), CFrame.new(0, -0.5, 0), true, Color3.fromRGB(120, 124, 150)
floor.Material = Enum.Material.Slate
floor.Parent = workspace

local function hero(class, at, skin, weapon)
	local model = Body.create(class, at, skin)
	model.Base.Anchored = true
	model.Parent = workspace
	Body.outline(model)
	if weapon then
		Arsenal.create(model, class, weapon)
	end
	return model
end

if MODE == "black" then
	hero("Tank", CFrame.new(-2.6, 0, 0), SKIN, WEAPON)
	hero("Warrior", CFrame.new(3, 0, 0), SKIN, WEAPON)
	for _, object in ipairs(workspace:GetDescendants()) do
		if object:IsA("BasePart") and object ~= floor then
			object.Color = Color3.new()
		end
	end
	return { shots = { { from = v3(0, 4.6, -20), to = v3(0, 3.6, 0), fov = 34 }, { from = v3(0, 6, 20), to = v3(0, 3.6, 0), fov = 34 } } }
end

if MODE == "pose" then -- idle, run, blow, slam, block and shout, two views of each
	local Motion = module("Motion")
	local idle = Motion.idle("Tank", 0)
	local shots = {}
	for i, pose in ipairs({ idle, Motion.run("Tank", 1.2, 1), Motion.act("Tank", "Attack1", 0.17, idle), Motion.act("Tank", "Attack3", 0.1, idle), Motion.act("Tank", "SkillRaise", 0.5, idle), (Motion.act("Tank", "Ultimate", 0.31, idle)) }) do
		local at = v3(i * 60 - 200, 0, 0)
		Motion.freeze(hero("Tank", CFrame.new(at), SKIN, WEAPON), pose, Body.Height.Tank / 6.5)
		shots[i] = { from = at + v3(-7, 5.5, -17), to = at + v3(0, 4, 0), fov = 38 }
		shots[i + 6] = { from = at + v3(5, 8, 17), to = at + v3(0, 4, 0), fov = 38 }
	end
	floor.Size = v3(600, 1, 60)
	return { shots = shots }
end

local model = hero("Tank", CFrame.new(), SKIN, WEAPON)
if MODE == "close" then
	return { shots = {
		{ from = v3(-1.9, 6.6, -5.6), to = v3(0, 5.9, 0), fov = 34 },
		{ from = v3(3.6, 6.4, -4.4), to = v3(0.2, 5.6, 0), fov = 36 },
		{ from = v3(-2.4, 5.4, -6.4), to = v3(0, 3.9, 0), fov = 36 },
		{ from = v3(3, 7.4, 6.4), to = v3(0, 5, 0), fov = 40 },
	} }
end
return { shots = {
	{ from = v3(-4.5, 5, -15.5), to = v3(0, 3.8, 0), fov = 34 },
	{ from = v3(12, 5, -9), to = v3(0, 3.8, 0), fov = 34 },
	{ from = v3(5, 7, 15), to = v3(0, 3.8, 0), fov = 34 },
	{ from = v3(-13, 5, -6), to = v3(0, 3.8, 0), fov = 34 },
} }
