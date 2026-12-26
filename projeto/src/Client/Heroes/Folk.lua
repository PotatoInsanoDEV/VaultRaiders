-- The people of Aurora: who they are and how they move. Their bodies come out of
-- Heroes/Body like those of the heroes (one drawing module each, named after them), but
-- without joints, Humanoid or physics: Folk.pose places the anchored parts directly.
--
--   local someone = Folk.create("Bia")            may yield while the meshes are baked
--   Folk.pose(someone, cframe, pose)        pose as in Heroes/Motion, facing -Z
--   someone.model, someone.parts, someone.scale

local Heroes = script.Parent
local Body = require(Heroes:WaitForChild("Body"))
local Motion = require(Heroes:WaitForChild("Motion"))
local Palettes = require(Heroes:WaitForChild("Palettes"))
local Props = require(Heroes:WaitForChild("Props"))
local MeshKit = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("MeshKit"))

local Folk = {}

local rgb = Color3.fromRGB

-- height in studs, width of the body, colours (see Heroes/Palettes; `under` shows in bent
-- elbows and knees)
Folk.People = {
	Bia = { height = 6.1, width = 0.9, palette = {
		main = rgb(30, 116, 122), light = rgb(96, 196, 184), dark = rgb(16, 58, 70), under = rgb(236, 214, 190), cloth = rgb(250, 236, 212), clothDark = rgb(206, 170, 152),
		trim = rgb(240, 176, 66), glow = rgb(255, 176, 60), glowLight = rgb(255, 236, 160), hair = rgb(250, 112, 92), hairTip = rgb(255, 190, 124), hairShade = rgb(172, 48, 76),
		skin = rgb(252, 212, 186), eye = rgb(18, 132, 108), eyeLight = rgb(150, 255, 196), leather = rgb(132, 76, 48),
	} },
	Brasa = { height = 7.5, width = 1.3, palette = {
		main = rgb(84, 72, 78), light = rgb(158, 144, 148), dark = rgb(40, 32, 38), under = rgb(222, 150, 112), shirt = rgb(58, 46, 54), cloth = rgb(146, 84, 50), clothDark = rgb(92, 48, 34),
		trim = rgb(236, 164, 62), glow = rgb(255, 104, 20), glowLight = rgb(255, 206, 90), hair = rgb(58, 46, 54), hairTip = rgb(110, 50, 40), hairShade = rgb(28, 20, 28),
		skin = rgb(222, 150, 112), eye = rgb(170, 70, 14), eyeLight = rgb(255, 190, 80), leather = rgb(104, 62, 42),
	} },
	Iris = { height = 6.9, width = 0.88, palette = {
		main = rgb(42, 58, 122), light = rgb(118, 152, 218), dark = rgb(22, 28, 68), under = rgb(42, 58, 122), cloth = rgb(238, 238, 250), clothDark = rgb(168, 172, 212),
		trim = rgb(234, 190, 104), glow = rgb(70, 190, 255), glowLight = rgb(206, 246, 255), hair = rgb(48, 42, 74), hairTip = rgb(92, 96, 164), hairShade = rgb(24, 18, 44),
		skin = rgb(255, 224, 206), eye = rgb(82, 58, 178), eyeLight = rgb(196, 184, 255), leather = rgb(74, 50, 66),
	} },
	Astra = { height = 6.7, width = 0.88, palette = {
		main = rgb(50, 34, 104), light = rgb(132, 96, 200), dark = rgb(28, 18, 62), under = rgb(150, 98, 86), cloth = rgb(128, 66, 178), clothDark = rgb(76, 38, 124),
		trim = rgb(244, 194, 96), glow = rgb(224, 96, 232), glowLight = rgb(255, 214, 250), hair = rgb(255, 176, 206), hairTip = rgb(255, 226, 236), hairShade = rgb(176, 84, 150),
		skin = rgb(176, 118, 100), eye = rgb(196, 116, 20), eyeLight = rgb(255, 238, 130), leather = rgb(74, 44, 90),
	} },
	Teo = { height = 5.2, width = 0.96, palette = {
		main = rgb(58, 128, 206), light = rgb(138, 196, 246), dark = rgb(30, 52, 98), under = rgb(250, 206, 172), shirt = rgb(74, 66, 92), cloth = rgb(250, 242, 226), clothDark = rgb(204, 182, 170),
		trim = rgb(238, 182, 74), glow = rgb(250, 190, 48), glowLight = rgb(255, 232, 140), hair = rgb(120, 74, 52), hairTip = rgb(196, 124, 70), hairShade = rgb(66, 36, 36),
		skin = rgb(250, 206, 172), eye = rgb(24, 96, 188), eyeLight = rgb(130, 220, 255), leather = rgb(142, 88, 54),
	} },
	Flora = { height = 6.2, width = 0.9, palette = {
		main = rgb(72, 150, 92), light = rgb(150, 212, 126), dark = rgb(38, 88, 70), under = rgb(196, 132, 100), cloth = rgb(206, 168, 246), clothDark = rgb(150, 108, 206),
		trim = rgb(240, 188, 88), glow = rgb(255, 196, 78), glowLight = rgb(255, 244, 190), hair = rgb(126, 184, 88), hairTip = rgb(214, 232, 126), hairShade = rgb(58, 110, 74),
		skin = rgb(196, 132, 100), eye = rgb(120, 60, 150), eyeLight = rgb(240, 180, 255), leather = rgb(168, 108, 62),
	} },
	Rui = { height = 6.9, width = 1.06, palette = {
		main = rgb(232, 222, 214), light = rgb(255, 250, 240), dark = rgb(92, 84, 116), under = rgb(62, 60, 92), cloth = rgb(38, 92, 178), clothDark = rgb(22, 52, 118),
		trim = rgb(236, 178, 72), glow = rgb(56, 208, 232), glowLight = rgb(204, 252, 255), hair = rgb(146, 144, 160), hairTip = rgb(206, 206, 218), hairShade = rgb(84, 80, 104),
		skin = rgb(236, 186, 154), eye = rgb(36, 84, 130), eyeLight = rgb(150, 214, 240), leather = rgb(96, 62, 54),
	} },
}

for name, person in pairs(Folk.People) do
	Body.Height[name], Body.Width[name] = person.height, person.width
	Palettes.Class[name] = person.palette
end

-- Puts what `name` carries on its jointed look.
local function equip(look, name)
	local scale = Body.Height[name] / 6.5
	for joint, prop in pairs(Props[name] or {}) do
		local holder = look:FindFirstChild(prop.holder)
		local grip = holder:Clone()
		grip.Name, grip.CFrame = joint, holder.CFrame * (prop.at.Rotation + prop.at.Position * scale)
		grip:ClearAllChildren()
		grip.Parent = look
		local motor = Instance.new("Motor6D")
		motor.Name = joint
		motor.Part0, motor.Part1, motor.C0 = holder, grip, holder.CFrame:ToObjectSpace(grip.CFrame)
		motor.Parent = grip
		local shapes = { solid = MeshKit.shape(), glow = MeshKit.shape() }
		prop.draw(shapes.solid, shapes.glow, Palettes.Class[name])
		for kind, shape in pairs(shapes) do
			if #shape.faces > 0 then
				local part = MeshKit.part("folk/" .. name .. joint .. kind, function(target)
					target.points, target.faces = shape.points, shape.faces
				end, { crease = 38 })
				if kind == "glow" then
					part.Material, part.CastShadow = Enum.Material.Neon, false
				end
				MeshKit.scale(part, scale)
				part:PivotTo(grip.CFrame)
				part.Parent = look
				local weld = Instance.new("Weld")
				weld.Part0, weld.Part1, weld.C0 = grip, part, grip.CFrame:ToObjectSpace(part.CFrame)
				weld.Parent = part
			end
		end
	end
end

-- Turns a jointed look into anchored parts and the table of frames that moves them.
function Folk.create(name)
	local look = Body.create(name, CFrame.identity)
	look.Name = name
	equip(look, name)
	local motors, holder, parts = Motion.motors(look), {}, {}
	local joints = {}
	for joint, motor in pairs(motors) do
		joints[joint] = { C0 = motor.C0, back = motor.C1:Inverse(), from = motor.Part0.Name, to = motor.Part1.Name, Transform = CFrame.identity }
	end
	for _, weld in ipairs(look:GetDescendants()) do
		if weld:IsA("Weld") then
			local seat = weld.C0 * weld.C1:Inverse()
			if weld.Part1.Transparency < 1 then
				table.insert(parts, weld.Part1)
				table.insert(holder, { weld.Part0.Name, seat })
			else -- the palms never turn
				joints[weld.Part1.Name] = { C0 = seat, back = CFrame.identity, from = weld.Part0.Name, to = weld.Part1.Name, Transform = CFrame.identity }
			end
		end
	end
	for _, object in ipairs(look:GetDescendants()) do
		if object:IsA("JointInstance") or object:IsA("BasePart") and object.Transparency >= 1 then
			object:Destroy()
		end
	end
	for _, part in ipairs(parts) do
		part.Anchored = true
	end
	-- parents first
	local order, known = {}, { Base = true }
	while next(joints) do
		for joint, item in pairs(joints) do
			if known[item.from] then
				known[item.to] = true
				item.name = joint
				table.insert(order, item)
				joints[joint] = nil
				break
			end
		end
	end
	local rig = {}
	for _, item in ipairs(order) do
		rig[item.name] = item
	end
	return { name = name, model = look, parts = parts, holder = holder, order = order, rig = rig, scale = Body.Height[name] / 6.5, frames = {}, limbs = {} }
end

-- Stands on `floor` facing its -Z.
function Folk.pose(someone, floor, pose)
	Motion.apply(someone.rig, pose, someone.scale)
	local limbs, frames = someone.limbs, someone.frames
	limbs.Base = floor
	for _, joint in ipairs(someone.order) do
		limbs[joint.to] = limbs[joint.from] * joint.C0 * joint.Transform * joint.back
	end
	for i, item in ipairs(someone.holder) do
		frames[i] = limbs[item[1]] * item[2]
	end
	workspace:BulkMoveTo(someone.parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

return Folk
