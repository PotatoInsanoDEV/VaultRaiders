-- Builds enemy models: part-built vault guardians with Motor6D limbs (animated
-- on each client by EnemyVisuals.client.lua). If you drop a real rig (a Model
-- with a Humanoid and a PrimaryPart) into ServerStorage > EnemyModels >
-- <ArchetypeName>, that model is cloned instead.

local ServerStorage = game:GetService("ServerStorage")

local EnemySkin = require(script.Parent.EnemySkin)

local EnemyFactory = {}

local SMOOTH = Enum.Material.SmoothPlastic
local METAL = Enum.Material.Metal
local NEON = Enum.Material.Neon
local FABRIC = Enum.Material.Fabric
local SLATE = Enum.Material.Slate
local WOOD = Enum.Material.Wood
local GLASS = Enum.Material.Glass

local rgb = Color3.fromRGB
local v3 = Vector3.new

local function getCustomModelsFolder()
	local folder = ServerStorage:FindFirstChild("EnemyModels")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "EnemyModels"
		folder.Parent = ServerStorage
	end
	return folder
end

-- Rig helper. All positions are model space: origin on the floor under the
-- monster, facing -Z, +X is its right hand side.
-- Parts are deliberately not named "Head"/"Torso" so the Humanoid never turns
-- their collisions back on.
local function newRig(name, rootY, rootSize)
	local model = Instance.new("Model")
	model.Name = name

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = rootSize
	root.CFrame = CFrame.new(0, rootY, 0)
	root.Transparency = 1
	root.Parent = model
	model.PrimaryPart = root

	local rig = { model = model, root = root }

	-- shape: nil (block), "Ball", "Cylinder" (axis = X), "Wedge"
	function rig.part(partName, size, cf, color, material, shape)
		local p
		if shape == "Wedge" then
			p = Instance.new("WedgePart")
		else
			p = Instance.new("Part")
			if shape then
				p.Shape = Enum.PartType[shape]
			end
		end
		p.Name = partName
		p.Size = size
		p.CFrame = typeof(cf) == "Vector3" and CFrame.new(cf) or cf
		p.Color = color
		p.Material = material or SMOOTH
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CanCollide = false
		p.CanTouch = false
		p.Massless = true
		p.Parent = model
		return p
	end

	-- Rigidly attach a decoration to a limb.
	function rig.deco(base, ...)
		local p = rig.part(...)
		local weld = Instance.new("Weld")
		weld.Part0 = base
		weld.Part1 = p
		weld.C0 = base.CFrame:ToObjectSpace(p.CFrame)
		weld.Parent = p
		return p
	end

	-- Animated joint. The joint frame is model aligned, so animation rotations
	-- read as model-space rotations in the rest pose.
	function rig.joint(jointName, part0, part1, pivot)
		local motor = Instance.new("Motor6D")
		motor.Name = jointName
		motor.Part0 = part0
		motor.Part1 = part1
		motor.C0 = part0.CFrame:ToObjectSpace(CFrame.new(pivot))
		motor.C1 = part1.CFrame:ToObjectSpace(CFrame.new(pivot))
		motor.Parent = part0
		return motor
	end

	return rig
end

local function at(x, y, z, rx, ry, rz)
	return CFrame.new(x, y, z) * CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
end

local function glowLight(part, color, range)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = 2
	light.Parent = part
end

-- Grunt: squat stone sentry with a huge bucket helm, one cyclops eye, a spiked club.
local function buildGrunt(data)
	local rig = newRig("Grunt", 2.4, v3(2.6, 2, 2))
	local d, j, part = rig.deco, rig.joint, rig.part
	local stone, dark = data.BodyColor:Lerp(rgb(120, 130, 140), 0.4), rgb(52, 56, 66)
	local gold, glow = rgb(196, 160, 82), rgb(90, 235, 255)

	local chest = part("Chest", v3(3, 2.2, 2), v3(0, 2.9, 0), stone, SLATE)
	j("Root", rig.root, chest, v3(0, 2.2, 0))
	d(chest, "Belt", v3(3.1, 0.45, 2.1), v3(0, 2, 0), dark, METAL)
	d(chest, "Buckle", v3(0.6, 0.6, 0.2), at(0, 2, -1.1, 0, 0, 45), gold, METAL)
	d(chest, "Sigil", v3(0.55, 0.55, 0.15), at(0, 3, -1.02, 0, 0, 45), glow, NEON)

	local skull = part("Skull", v3(2.2, 1.6, 1.9), v3(0, 4.8, -0.1), dark, METAL)
	j("Neck", chest, skull, v3(0, 4, 0))
	d(skull, "HelmRim", v3(2.45, 0.25, 2.15), v3(0, 5.6, -0.1), gold, METAL)
	d(skull, "HelmKnob", v3(0.7, 0.7, 0.7), v3(0, 5.9, -0.1), gold, METAL, "Ball")
	d(skull, "Visor", v3(1.7, 0.6, 0.15), v3(0, 4.9, -1.08), rgb(12, 12, 18))
	local eye = d(skull, "Eye", v3(0.45, 0.45, 0.45), v3(0, 4.9, -1.14), glow, NEON, "Ball")
	glowLight(eye, glow, 7)

	for side, tag in pairs({ [1] = "R", [-1] = "L" }) do
		local arm = part(tag .. "Arm", v3(0.8, 2.3, 0.9), v3(side * 2, 2.65, 0), stone, SLATE)
		j(tag .. "Shoulder", chest, arm, v3(side * 1.8, 3.6, 0))
		d(arm, "Pauldron", v3(1.5, 1.5, 1.5), v3(side * 2, 3.7, 0), dark, METAL, "Ball")
		d(arm, "Fist", v3(1.1, 0.9, 1.1), v3(side * 2, 1.35, 0), dark, SLATE)
		local leg = part(tag .. "Leg", v3(1.1, 1.8, 1.2), v3(side * 0.8, 1.05, 0), stone, SLATE)
		j(tag .. "Hip", rig.root, leg, v3(side * 0.8, 1.9, 0))
		d(leg, "Boot", v3(1.35, 0.6, 1.8), v3(side * 0.8, 0.3, -0.25), dark, METAL)
		if side == 1 then
			d(arm, "Handle", v3(0.35, 0.35, 2.2), v3(2, 1.35, -1.2), rgb(105, 72, 44), WOOD)
			d(arm, "ClubHead", v3(1.1, 1.1, 1.5), v3(2, 1.35, -2.8), dark, METAL)
			for _, o in ipairs({ v3(0.7, 0, 0), v3(-0.7, 0, 0), v3(0, 0.7, 0), v3(0, -0.7, 0) }) do
				d(arm, "Spike", v3(0.4, 0.4, 0.4), CFrame.new(v3(2, 1.35, -2.8) + o) * CFrame.Angles(math.rad(45), 0, math.rad(45)), gold, METAL)
			end
		end
	end

	return rig.model, glow
end

-- Raider: tall lean hooded skirmisher with horns, scarf-cape and twin blades.
local function buildRaider(data)
	local rig = newRig("Raider", 3.4, v3(2.2, 2.4, 1.6))
	local d, j, part = rig.deco, rig.joint, rig.part
	local leather, dark = data.BodyColor, rgb(38, 30, 30)
	local crimson, bone, glow = rgb(170, 45, 40), rgb(220, 205, 170), rgb(255, 150, 40)

	local chest = part("Chest", v3(2.2, 2.3, 1.3), v3(0, 4.3, 0), leather, FABRIC)
	j("Root", rig.root, chest, v3(0, 3.3, 0))
	d(chest, "Waist", v3(1.6, 0.6, 1.1), v3(0, 3.1, 0), dark, FABRIC)
	d(chest, "Strap", v3(0.35, 2.7, 1.42), at(0, 4.3, 0, 0, 0, 40), dark)
	d(chest, "Loincloth", v3(1, 1.3, 0.15), at(0, 2.4, -0.65, -8), crimson, FABRIC)
	d(chest, "Scarf", v3(2.3, 0.6, 1.6), v3(0, 5.45, 0), crimson, FABRIC)
	local cape = part("Cape", v3(2, 3.2, 0.15), at(0, 3.9, 0.95, -10), crimson, FABRIC)
	j("Cape", chest, cape, v3(0, 5.4, 0.7))

	local skull = part("Skull", v3(1.3, 1.3, 1.3), v3(0, 6.1, -0.15), dark)
	j("Neck", chest, skull, v3(0, 5.5, 0))
	d(skull, "Hood", v3(1.65, 0.5, 1.7), v3(0, 6.85, 0), leather, FABRIC)
	d(skull, "HoodBack", v3(1.65, 1.4, 0.4), v3(0, 6.1, 0.6), leather, FABRIC)
	d(skull, "Mask", v3(1.2, 0.55, 0.2), v3(0, 5.75, -0.85), bone)
	for side, tag in pairs({ [1] = "R", [-1] = "L" }) do
		d(skull, "HoodSide", v3(0.25, 1.4, 1.5), v3(side * 0.75, 6.15, 0), leather, FABRIC)
		d(skull, "Horn", v3(0.3, 1.1, 0.3), at(side * 0.75, 7.4, -0.2, -15, 0, -side * 30), bone)
		d(skull, "HornTip", v3(0.18, 0.7, 0.18), at(side * 1.1, 8.1, -0.45, -35, 0, -side * 12), bone)
		local eye = d(skull, "Eye", v3(0.35, 0.14, 0.1), at(side * 0.3, 6.2, -0.82, 0, 0, side * 18), glow, NEON)
		if side == 1 then
			glowLight(eye, glow, 6)
		end

		local arm = part(tag .. "Arm", v3(0.6, 2.6, 0.65), v3(side * 1.5, 3.9, 0), leather, FABRIC)
		j(tag .. "Shoulder", chest, arm, v3(side * 1.35, 5.1, 0))
		d(arm, "Shoulder", v3(1, 0.5, 1.1), at(side * 1.55, 5.3, 0, 0, 0, -side * 20), dark, METAL)
		d(arm, "ShoulderSpike", v3(0.2, 0.7, 0.2), at(side * 1.75, 5.75, 0, 0, 0, -side * 30), bone)
		d(arm, "Bracer", v3(0.75, 0.9, 0.8), v3(side * 1.5, 3.1, 0), dark, METAL)
		d(arm, "Grip", v3(0.25, 0.25, 0.8), v3(side * 1.5, 2.55, -0.1), dark, WOOD)
		d(arm, "Guard", v3(0.7, 0.2, 0.2), v3(side * 1.5, 2.55, -0.55), bone, METAL)
		d(arm, "Blade", v3(0.14, 0.5, 1.6), v3(side * 1.5, 2.55, -1.4), rgb(205, 215, 225), METAL)
		d(arm, "BladeTip", v3(0.14, 0.4, 1), at(side * 1.5, 2.8, -2.55, 25), rgb(205, 215, 225), METAL)
		d(arm, "Edge", v3(0.16, 0.08, 1.6), v3(side * 1.5, 2.27, -1.4), glow, NEON)

		local leg = part(tag .. "Leg", v3(0.7, 2.6, 0.75), v3(side * 0.6, 1.6, 0), dark, FABRIC)
		j(tag .. "Hip", rig.root, leg, v3(side * 0.6, 2.9, 0))
		d(leg, "Knee", v3(0.8, 0.5, 0.3), v3(side * 0.6, 1.7, -0.45), bone)
		d(leg, "Boot", v3(0.9, 0.6, 1.4), v3(side * 0.6, 0.3, -0.25), leather, FABRIC)
	end

	return rig.model, glow
end

-- Shaman: floating robed seer with an antlered mask, crystal staff and orbiting runes.
local function buildShaman(data)
	local rig = newRig("Shaman", 3.4, v3(2.2, 2.4, 1.8))
	local d, j, part = rig.deco, rig.joint, rig.part
	local robe, dark = data.BodyColor, rgb(38, 18, 62)
	local trim, bone, glow = rgb(205, 165, 90), rgb(225, 218, 195), rgb(200, 90, 255)

	local chest = part("Chest", v3(1.9, 1.9, 1.3), v3(0, 4.4, 0), robe, FABRIC)
	j("Root", rig.root, chest, v3(0, 3.4, 0))
	-- tiered robe, no legs: it hovers
	for i, tier in ipairs({ { 3.1, 2.2 }, { 2.3, 2.7 }, { 1.5, 3.2 } }) do
		local y, width = tier[1], tier[2]
		d(chest, "Robe", v3(0.85, width, width), at(0, y, 0, 0, 0, 90), i % 2 == 0 and dark or robe, FABRIC, "Cylinder")
	end
	d(chest, "Hem", v3(0.2, 3.35, 3.35), at(0, 1.1, 0, 0, 0, 90), trim, METAL, "Cylinder")
	d(chest, "Wisp", v3(1.4, 1.4, 1.4), v3(0, 0.9, 0), glow, NEON, "Ball").Transparency = 0.35
	d(chest, "Stole", v3(0.6, 2.8, 0.15), at(0, 3, -1.35, -16), trim, FABRIC)
	d(chest, "Amulet", v3(0.5, 0.5, 0.25), at(0, 4.5, -0.75, 0, 0, 45), glow, NEON)
	d(chest, "Collar", v3(2.6, 0.45, 1.7), v3(0, 5.35, 0.05), dark, FABRIC)

	local skull = part("Skull", v3(1.2, 1.2, 1.2), v3(0, 6.1, 0), dark)
	j("Neck", chest, skull, v3(0, 5.5, 0))
	d(skull, "Mask", v3(1.15, 1.7, 0.3), v3(0, 6.05, -0.7), bone)
	d(skull, "MaskChin", v3(0.6, 0.6, 0.28), at(0, 5.2, -0.7, 0, 0, 45), bone)
	d(skull, "ThirdEye", v3(0.25, 0.25, 0.1), at(0, 6.65, -0.88, 0, 0, 45), glow, NEON)
	for side, tag in pairs({ [1] = "R", [-1] = "L" }) do
		local eye = d(skull, "Eye", v3(0.28, 0.38, 0.12), v3(side * 0.28, 6.15, -0.88), glow, NEON)
		if side == 1 then
			glowLight(eye, glow, 9)
		end
		d(skull, "Antler", v3(0.22, 1.6, 0.22), at(side * 0.85, 7.3, 0, 0, 0, -side * 35), bone, WOOD)
		d(skull, "Tine", v3(0.16, 0.9, 0.16), at(side * 1.05, 7.95, 0, 0, 0, side * 15), bone, WOOD)
		d(skull, "Tine", v3(0.16, 0.7, 0.16), at(side * 1.55, 7.75, 0, 0, 0, -side * 70), bone, WOOD)
		d(skull, "Feather", v3(0.3, 1.3, 0.08), at(side * 0.4, 7.2, 0.5, 25, 0, -side * 15), glow:Lerp(dark, 0.4), FABRIC)

		local arm = part(tag .. "Arm", v3(0.6, 2, 0.6), v3(side * 1.35, 4.2, 0), robe, FABRIC)
		j(tag .. "Shoulder", chest, arm, v3(side * 1.2, 5.1, 0))
		d(arm, "Sleeve", v3(0.95, 0.8, 0.95), v3(side * 1.35, 3.5, 0), dark, FABRIC)
		d(arm, "Hand", v3(0.45, 0.45, 0.45), v3(side * 1.35, 2.95, 0), bone, SMOOTH, "Ball")
		if side == 1 then
			d(arm, "Staff", v3(0.3, 5.6, 0.3), v3(1.45, 3.9, -0.35), rgb(92, 62, 45), WOOD)
			for _, s in ipairs({ -1, 1 }) do
				d(arm, "Prong", v3(0.2, 1.1, 0.2), at(1.45 + s * 0.45, 7, -0.35, 0, 0, -s * 28), trim, METAL)
			end
			local orb = d(arm, "Orb", v3(0.85, 0.85, 0.85), v3(1.45, 7.35, -0.35), glow, NEON, "Ball")
			glowLight(orb, glow, 10)
		else
			d(arm, "HandFlame", v3(0.6, 0.6, 0.6), v3(-1.35, 2.6, -0.2), glow, NEON, "Ball").Transparency = 0.3
		end
	end

	local hub = part("RuneHub", v3(0.2, 0.2, 0.2), v3(0, 3.8, 0), dark)
	hub.Transparency = 1
	j("Orbit", rig.root, hub, v3(0, 3.8, 0))
	for i = 1, 3 do
		local a = i / 3 * math.pi * 2
		local pos = v3(math.cos(a) * 2.6, 3.8, math.sin(a) * 2.6)
		d(hub, "Rune", v3(0.45, 0.7, 0.2), CFrame.lookAt(pos, v3(0, 3.8, 0)) * CFrame.Angles(0, 0, math.rad(20)), glow, NEON)
	end

	return rig.model, glow
end

-- Boss: colossal vault warlord. Wide pauldrons, horned crown, core furnace, greataxe.
local function buildWarlord(data)
	local rig = newRig("Boss_Warlord", 6, v3(5, 4, 3.5))
	local d, j, part = rig.deco, rig.joint, rig.part
	local armor, iron = data.BodyColor:Lerp(rgb(60, 20, 30), 0.35), rgb(40, 40, 48)
	local gold, glow = rgb(225, 175, 70), rgb(255, 70, 35)

	local chest = part("Chest", v3(6, 4, 3.4), v3(0, 8, 0), armor, METAL)
	j("Root", rig.root, chest, v3(0, 5.8, 0))
	d(chest, "Abdomen", v3(4, 1.4, 2.6), v3(0, 5.6, 0), iron, METAL)
	d(chest, "Belt", v3(4.6, 0.8, 3), v3(0, 4.9, 0), gold, METAL)
	d(chest, "Tasset", v3(1.8, 2.4, 0.3), at(0, 3.6, -1.5, -8), armor, FABRIC)
	d(chest, "TassetTrim", v3(1.8, 0.3, 0.4), at(0, 2.45, -1.67, -8), gold, METAL)
	d(chest, "CoreRing", v3(0.4, 2.4, 2.4), at(0, 8.1, -1.75, 0, 90, 0), gold, METAL, "Cylinder")
	local core = d(chest, "Core", v3(1.6, 1.6, 1.6), v3(0, 8.1, -1.5), glow, NEON, "Ball")
	glowLight(core, glow, 18)
	d(chest, "Collar", v3(4.2, 1, 3.8), v3(0, 10.2, 0.1), iron, METAL)
	local cape = part("Cape", v3(5.4, 7.5, 0.25), at(0, 6.3, 2.5, -9), rgb(95, 15, 25), FABRIC)
	j("Cape", chest, cape, v3(0, 9.9, 1.9))
	for i, c in ipairs({ { -1.6, 10.4, 25 }, { 0, 11.2, 0 }, { 1.6, 10.4, -25 } }) do
		d(chest, "BackCrystal", v3(0.9, 3.2 - (i % 2) * 0.6, 0.9), at(c[1], c[2], 2, 30, 45, c[3]), glow, GLASS)
	end

	local skull = part("Skull", v3(2.6, 2.4, 2.4), v3(0, 11.6, -0.4), iron, METAL)
	j("Neck", chest, skull, v3(0, 10.4, 0))
	d(skull, "Jaw", v3(2.2, 0.8, 1), v3(0, 10.7, -1.4), armor, METAL)
	d(skull, "Brow", v3(2.9, 0.5, 0.6), v3(0, 12.35, -1.55), gold, METAL)
	d(skull, "Crown", v3(2.8, 0.5, 2.6), v3(0, 12.95, -0.4), gold, METAL)
	d(skull, "CrownGem", v3(0.6, 0.9, 0.3), at(0, 13.5, -1.6, 0, 0, 45), glow, NEON)
	for side, tag in pairs({ [1] = "R", [-1] = "L" }) do
		d(skull, "Eye", v3(0.65, 0.3, 0.15), at(side * 0.6, 11.8, -1.65, 0, 0, side * 15), glow, NEON)
		d(skull, "Tusk", v3(0.3, 0.9, 0.3), at(side * 0.7, 11.2, -1.9, -15, 0, -side * 12), rgb(225, 215, 190))
		d(skull, "Horn", v3(1.9, 0.8, 0.8), at(side * 2, 12.7, -0.4, 0, 0, side * 20), iron, SLATE)
		d(skull, "HornMid", v3(0.6, 1.8, 0.6), at(side * 3, 13.7, -0.4, 0, 0, -side * 15), iron, SLATE)
		d(skull, "HornTip", v3(0.35, 1.2, 0.35), at(side * 3.05, 15, -0.4, 0, 0, side * 15), gold, METAL)

		local arm = part(tag .. "Arm", v3(1.6, 4.6, 1.8), v3(side * 4.1, 6.9, 0), iron, METAL)
		j(tag .. "Shoulder", chest, arm, v3(side * 3.6, 9.2, 0))
		d(arm, "Pauldron", v3(3.4, 1.8, 3.6), at(side * 4.3, 9.9, 0, 0, 0, -side * 14), armor, METAL)
		d(arm, "PauldronTrim", v3(3.55, 0.35, 3.75), at(side * 4.1, 9.05, 0, 0, 0, -side * 14), gold, METAL)
		for _, z in ipairs({ -1, 1 }) do
			d(arm, "Spike", v3(0.55, 2, 0.55), at(side * 5, 11.2, z, 0, 0, -side * 28), gold, METAL)
		end
		d(arm, "Gauntlet", v3(2.2, 2, 2.4), v3(side * 4.1, 4.9, 0), armor, METAL)
		d(arm, "Rune", v3(0.15, 0.9, 0.9), at(side * 5.25, 4.9, 0, 45), glow, NEON)

		local leg = part(tag .. "Leg", v3(2, 4, 2.2), v3(side * 1.6, 2.8, 0), iron, METAL)
		j(tag .. "Hip", rig.root, leg, v3(side * 1.6, 4.8, 0))
		d(leg, "Knee", v3(2.3, 1.2, 0.8), v3(side * 1.6, 2.8, -1.2), gold, METAL)
		d(leg, "Boot", v3(2.5, 1.4, 3.4), v3(side * 1.6, 0.7, -0.45), armor, METAL)

		if side == 1 then
			local hy = 4.9
			d(arm, "Haft", v3(0.6, 0.6, 9), v3(4.1, hy, -2.8), rgb(80, 50, 35), WOOD)
			d(arm, "Pommel", v3(1, 1, 1), v3(4.1, hy, 1.9), gold, METAL, "Ball")
			d(arm, "AxeHub", v3(1, 1.4, 1.8), v3(4.1, hy, -6.4), gold, METAL)
			for _, s in ipairs({ -1, 1 }) do
				d(arm, "AxeBlade", v3(0.4, 2.2, 2.6), v3(4.1, hy + s * 1.7, -6.4), iron, METAL)
				d(arm, "AxeCrescent", v3(0.35, 0.8, 4), v3(4.1, hy + s * 3, -6.4), iron, METAL)
				d(arm, "AxeEdge", v3(0.45, 0.2, 4.1), v3(4.1, hy + s * 3.45, -6.4), glow, NEON)
			end
			d(arm, "AxeSpike", v3(0.5, 0.5, 1.6), v3(4.1, hy, -8), gold, METAL)
		end
	end

	return rig.model, glow
end

local builders = {
	Grunt = buildGrunt,
	Raider = buildRaider,
	Shaman = buildShaman,
	Boss_Warlord = buildWarlord,
}

local function buildProceduralModel(archetypeName, data)
	local builder = builders[archetypeName] or (data.IsBoss and buildWarlord or buildGrunt)
	local model, glow = builder(data)
	model.Name = archetypeName

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15 -- so HipHeight is honoured
	humanoid.RequiresNeck = false
	humanoid.BreakJointsOnDeath = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.MaxHealth = data.Health
	humanoid.Health = data.Health
	humanoid.WalkSpeed = data.MoveSpeed
	local root = model.PrimaryPart
	humanoid.HipHeight = root.Position.Y - root.Size.Y / 2
	humanoid.Parent = model

	model:SetAttribute("GlowColor", glow)
	model:SetAttribute("BarHeight", EnemySkin.apply(archetypeName, model))
	return model
end

local BAR_HEIGHT = { Grunt = 4.6, Raider = 5.8, Shaman = 6.2, Boss_Warlord = 11.5 }

local function addHealthBar(model, archetypeName, data)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model.PrimaryPart
	if not humanoid or not root then
		return
	end
	local boss = data.IsBoss

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "HealthBar"
	billboard.Size = boss and UDim2.fromScale(10, 1.9) or UDim2.fromScale(4, 1)
	billboard.StudsOffsetWorldSpace = v3(0, model:GetAttribute("BarHeight") or BAR_HEIGHT[archetypeName] or data.Size.Y, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = boss and 400 or 110

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 0.6)
	label.Text = (boss and "☠ " or "") .. data.DisplayName
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = boss and rgb(255, 80, 70) or rgb(245, 240, 230)
	label.TextStrokeTransparency = 0.2
	label.Parent = billboard

	local back = Instance.new("Frame")
	back.Position = UDim2.fromScale(0, 0.66)
	back.Size = UDim2.fromScale(1, 0.3)
	back.BackgroundColor3 = rgb(20, 16, 24)
	back.BorderSizePixel = 0
	back.Parent = billboard
	local stroke = Instance.new("UIStroke")
	stroke.Color = boss and rgb(225, 175, 70) or rgb(0, 0, 0)
	stroke.Thickness = boss and 2 or 1
	stroke.Parent = back

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = rgb(235, 60, 60)
	fill.BorderSizePixel = 0
	fill.Parent = back
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(140, 140, 140))
	gradient.Parent = fill

	humanoid.HealthChanged:Connect(function(health)
		fill.Size = UDim2.fromScale(math.clamp(health / humanoid.MaxHealth, 0, 1), 1)
	end)

	billboard.Parent = root
end

function EnemyFactory.Create(archetypeName, data, cframe)
	local customFolder = getCustomModelsFolder()
	local customTemplate = customFolder:FindFirstChild(archetypeName)

	local model
	if customTemplate then
		model = customTemplate:Clone()
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.MaxHealth = data.Health
			humanoid.Health = data.Health
			humanoid.WalkSpeed = data.MoveSpeed
		end
	else
		model = buildProceduralModel(archetypeName, data)
		-- stand on the arena floor (y = 0) whatever height the spawn point is at
		local y = model.PrimaryPart.Position.Y
		cframe = cframe.Rotation + Vector3.new(cframe.X, y + 0.05, cframe.Z)
	end

	addHealthBar(model, archetypeName, data)
	model:SetAttribute("Archetype", archetypeName)
	model:SetAttribute("IsBoss", data.IsBoss or false)
	if model.PrimaryPart then
		model:PivotTo(cframe)
	end
	model.Parent = workspace
	if model.PrimaryPart and not model.PrimaryPart.Anchored then
		model.PrimaryPart:SetNetworkOwner(nil)
	end

	local humanoidDiedTag = Instance.new("BoolValue")
	humanoidDiedTag.Name = "_EnemyTag"
	humanoidDiedTag.Parent = model

	return model
end

return EnemyFactory
