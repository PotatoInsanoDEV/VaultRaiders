-- One hero in several poses: MODE=run | idle | portrait | Attack1 | SkillSlam | Awaken ...
local Body, Arsenal, Motion, v3 = module("Body"), module("Arsenal"), module("Motion"), Vector3.new
local class, mode = CLASS or "Warrior", MODE or "run"
local floor = Instance.new("Part")
floor.Size, floor.CFrame, floor.Anchored, floor.Color = v3(1200, 1, 60), CFrame.new(0, -0.5, 0), true, Color3.fromRGB(120, 124, 150)
floor.Parent = workspace
local TIMES = { Attack1 = { 0.07, 0.12, 0.17, 0.3 }, Attack2 = { 0.06, 0.13, 0.17, 0.26 }, Attack3 = { 0.09, 0.15, 0.19, 0.3 }, Ultimate = { 0.25, 0.6, 1, 1.25 }, Awaken = { 0.3, 1.2, 1.3, 1.5 } }
local contact = ({ Warrior = 0.36, Mage = 0.52, Archer = 0.47, Tank = 0.3 })[class]
for _, move in ipairs({ "Slam", "Spin", "Dash", "Cast", "Raise", "Shoot" }) do -- wind-up, on its way, hit, after
	TIMES["Skill" .. move] = { contact * 0.5, contact * 0.82, contact, contact + 0.16 }
end
local shots = {}
for i = 1, 4 do
	local pose
	if mode == "run" then
		pose = Motion.run(class, (i - 1) / 4 * math.pi * 2, 1)
	elseif mode == "idle" then
		pose = Motion.idle(class, i, i > 2)
	elseif mode == "portrait" then
		pose = Motion.portrait(class)
	else
		pose = Motion.act(class, mode, TIMES[mode][i], Motion.idle(class, 0)) or {}
	end
	local at = CFrame.new(i * 150, 0, 0)
	local look = Body.create(class, at, SKIN)
	look.Base.Anchored = true
	Arsenal.create(look, class, WEAPON or "KnightBlade")
	look.Parent = workspace
	Body.outline(look)
	Motion.freeze(look, pose, Body.Height[class] / 6.5)
	local views = (mode == "idle" or mode == "portrait") and { v3(-6, 5, -17), v3(8, 6, 17) } or { mode == "run" and v3(17, 5, -8) or v3(-6, 8, -18) }
	local view = views[(i - 1) % #views + 1]
	table.insert(shots, { from = at.Position + view, to = at.Position + v3(0, 3.6, 0), fov = 44 })
end
return { shots = shots }
