-- The Mage posed like HeroAnimator does: SKIN, WEAPON, MODE=idle|walk|cast|black, FRONT=body|head|torso|game (camera)
local Body = module("Body")
local v3, rad = Vector3.new, math.rad
local floor = Instance.new("Part")
floor.Size, floor.CFrame, floor.Anchored, floor.Color = v3(80, 1, 80), CFrame.new(0, -0.5, 0), true, Color3.fromRGB(120, 124, 150)
floor.Material = Enum.Material.Slate
floor.Parent = workspace
local model = Body.create(CLASS or "Mage", CFrame.new(), SKIN)
model.Base.Anchored = true
model.Parent = workspace
Body.outline(model)
if WEAPON then
	module("Arsenal").create(model, CLASS or "Mage", WEAPON)
end
local poses = {
	idle = { RShoulder = { 22, 5 }, LShoulder = { 3, -5 }, Cape = { -5, 0 } },
	walk = { RShoulder = { 30, 5 }, LShoulder = { -34, -5 }, Cape = { -37, 0 }, RHip = { -38, 0 }, LHip = { 38, 0 }, Root = { -6, 0 } },
	kick = { RShoulder = { 12, 5 }, LShoulder = { 38, -5 }, Cape = { -37, 0 }, RHip = { 38, 0 }, LHip = { -38, 0 }, Root = { -6, 0 } },
	cast = { RShoulder = { 107, 5 }, LShoulder = { 53, -5 }, Cape = { -5, 0 }, Root = { -12, 0 }, RightGrip = { 0, -100 } },
}
for _, motor in ipairs(model:GetDescendants()) do
	local turn = motor:IsA("Motor6D") and (poses[MODE] or poses.idle)[motor.Name]
	if turn then
		motor.Transform = CFrame.Angles(rad(turn[1]), 0, rad(turn[2]))
	end
end
if MODE == "black" then
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Color = Color3.new()
		end
	end
end
local mid = WEAPON and v3(0, 5.3, 0) or v3(0, 4.2, 0)
local views = {
	body = {
		{ from = v3(-4.5, 5, -15), to = mid, fov = 34 }, { from = v3(13, 5.5, -7), to = mid, fov = 34 },
		{ from = v3(5, 7, 15), to = mid, fov = 34 }, { from = v3(-14, 5, 3), to = mid, fov = 34 },
	},
	head = {
		{ from = v3(-1.8, 5.9, -6.5), to = v3(0, 6.1, 0), fov = 38 }, { from = v3(4.5, 6.2, -5), to = v3(0, 6.1, 0), fov = 38 },
		{ from = v3(-1, 7.6, 7), to = v3(0, 5.9, 0), fov = 38 }, { from = v3(0, 9, -6), to = v3(0, 6, 0), fov = 38 },
	},
	torso = {
		{ from = v3(-1.5, 4.2, -6.5), to = v3(0, 3.8, 0), fov = 36 }, { from = v3(-5.5, 4, -3.5), to = v3(0, 3.5, 0), fov = 36 },
		{ from = v3(2, 2, -6), to = v3(0, 1.6, 0), fov = 36 }, { from = v3(2, 3.5, 7), to = v3(0, 2.8, 0), fov = 40 },
	},
	game = { { from = v3(3, 11, 14), to = v3(0, 4, 0), fov = 45 }, { from = v3(0, 4.6, -14), to = mid, fov = 34 } },
}
local shots = views[FRONT or "body"]
if WEAPON and FRONT ~= "head" then -- step back to fit the staff
	for _, shot in ipairs(shots) do
		shot.from = shot.to + (shot.from - shot.to) * 1.3
	end
end
return { shots = shots }
