-- AWAKE=1 SKILL=1 DARK=1 FOLD=0..1 (with PART=regalia)
-- Skins side by side: SKIN=a,b,c (default all) CLASS=Warrior VIEW=front|back|side|head|game TIME=1.5 PART=regalia (ornaments only) SPEED=16 (running)
local v3 = Vector3.new
local GAP = tonumber(APART or 16)
local floor = Instance.new("Part")
floor.Size, floor.CFrame, floor.Anchored, floor.Color = v3(900, 1, 300), CFrame.new(200, -0.5, 0), true, DARK and Color3.fromRGB(58, 52, 70) or Color3.fromRGB(120, 124, 150)
floor.Material = Enum.Material.Slate
floor.Parent = workspace
if DARK then
	local Lighting = game:GetService("Lighting")
	Lighting.PreviewSky, Lighting.PreviewHorizon = Color3.fromRGB(30, 26, 52), Color3.fromRGB(74, 62, 104)
	Lighting.PreviewAmbient, Lighting.PreviewSun = Color3.fromRGB(104, 100, 132), Color3.fromRGB(150, 140, 140)
end
local ALL = "CopperSpark,MossDrifter,SlateMist,EmberSoul,TideCaller,RoseThorn,FrostWarden,StormPulse,BloodEclipse,AstralNova,Sunforged,StarEater,ThunderKing"
local names = string.split(SKIN and SKIN ~= "all" and SKIN or ALL, ",")
local classes = string.split(CLASS or "Warrior", ",")
local list = {}
for _, class in ipairs(classes) do
	for _, name in ipairs(names) do
		table.insert(list, { class, name ~= "none" and name or nil })
	end
end
if PART == "regalia" then
	for i, entry in ipairs(list) do
		local look = module("Body").create(entry[1], CFrame.new(i * GAP, 0, 0), entry[2])
		look.Base.Anchored = true
		look.Parent = workspace
		module("Body").outline(look)
		if entry[2] then
			module("Regalia").wear(look, entry[1], entry[2])
			local wings = module("Wings").wear(look, entry[1], entry[2])
			if wings then
				module("Wings").beat(wings, 0.4, tonumber(FOLD or 0))
			end
		end
	end
else
	for i, entry in ipairs(list) do
		local hero = character(entry[1], CFrame.new(i * GAP, 0, 0), { Skin = entry[2], Weapon = WEAPON or "SoldierSword" })
		if SPEED then
			hero.HumanoidRootPart.AssemblyLinearVelocity = v3(0, 0, -tonumber(SPEED))
		end
	end
	client("HeroDresser")
	client("HeroAnimator")
	client("SkinAura")
	task.wait(tonumber(WAIT or 5))
end
if AWAKE then
	for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
		player.Character:SetAttribute("Awakened", "Warrior")
	end
	task.wait(1)
end
if SKILL then -- the flourish of the skin
	for i, player in ipairs(game:GetService("Players"):GetPlayers()) do
		fire("PlayVFX", "Warrior", CFrame.new(i * GAP, 3, 0), v3(i * GAP, 3, -10), nil, player.Character)
	end
end
local views = {
	front = { v3(-5, 6.2, -21), v3(0, 5.2, 0), 40 }, back = { v3(5, 8, 20), v3(0, 5.2, 0), 40 }, side = { v3(19, 6, -4), v3(0, 4.6, 0), 40 },
	bust = { v3(-3, 6.6, -13.5), v3(0, 6.3, 0), 34 }, game = { v3(0, 10, 17), v3(0, 5, 0), 55 }, wide = { v3(0, 14, 34), v3(0, 6, 0), 50 }, wing = { v3(6, 8, 11), v3(3, 6.5, 0), 40 }, top = { v3(0, 22, 8), v3(0, 2, 0), 40 }, rear = { v3(4, 8, 13), v3(0, 6.3, 0), 34 },
}
local shots = {}
for _, view in ipairs(string.split(VIEW or "front", ",")) do
	for _, time in ipairs(string.split(TIME or "1", ",")) do
		for i in ipairs(list) do
			local v = views[view]
			table.insert(shots, { from = v[1] + v3(i * GAP, 0, 0), to = v[2] + v3(i * GAP, 0, 0), fov = v[3], time = tonumber(time) })
		end
	end
end
return { shots = shots }
