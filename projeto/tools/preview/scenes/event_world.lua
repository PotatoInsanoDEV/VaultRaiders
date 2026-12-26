-- for run.mjs: a boss in the aura of each event, and the light over dropped weapons.
-- MODE=boss (default; EVENT=Blood shows only one) | drop (CLASS=Mage, WEAPON=VoidReaper,DragonFury)
local v3 = Vector3.new
local Lighting = game:GetService("Lighting")
Lighting.PreviewSky, Lighting.PreviewHorizon = Color3.fromRGB(30, 26, 52), Color3.fromRGB(74, 62, 104)
Lighting.PreviewAmbient, Lighting.PreviewSun = Color3.fromRGB(112, 108, 138), Color3.fromRGB(170, 158, 150)
local floor = Instance.new("Part")
floor.Size, floor.CFrame, floor.Anchored, floor.Color = v3(400, 1, 200), CFrame.new(0, -0.5, 0), true, Color3.fromRGB(58, 52, 70)
floor.Material = Enum.Material.Slate
floor.Parent = workspace
local shots = {}
workspace:SetAttribute("EventId", EVENT or "Blood")
client("EventWorld")
if MODE == "drop" then
	local Body = module("Body")
	local finder = game:GetService("Players").LocalPlayer
	local hero = Body.create(CLASS or "Warrior", CFrame.new(0, 0, 0))
	hero.Base.Anchored = true
	hero:SetAttribute("Class", CLASS or "Warrior")
	hero.Parent = workspace
	finder.Character = hero
	Body.outline(hero)
	task.wait(8)
	for i, id in ipairs(string.split(WEAPON or "KnightBlade,FlameEdge,SolarBrand,CelestialEdge", ",")) do
		local x = (i - 2.5) * 14
		fire("WeaponDrop", finder, id, v3(x, 4, -8), "equipped")
		for _, time in ipairs({ 0.12, 1.3 }) do
			table.insert(shots, { from = v3(x + 6, 9, 20), to = v3(x, 6.5, -8), fov = 46, time = time })
		end
	end
else
	local EnemyData = require(game:GetService("ReplicatedStorage").Modules.EnemyData)
	local EnemyFactory = require(game:GetService("ServerScriptService").Server.Services.EnemyFactory)
	task.wait(1)
	for i, id in ipairs(EVENT and { EVENT } or { "Blood", "Gold", "Astral" }) do
		local x = (i - 2) * 40
		pcall(EnemyFactory.Create, "Boss_Warlord", EnemyData.Boss_Warlord, CFrame.new(x, 0, 0) * CFrame.Angles(0, math.pi, 0)) -- its last step belongs to the real server
		local model
		for _, child in ipairs(workspace:GetChildren()) do
			model = child:GetAttribute("Archetype") and not child:GetAttribute("EventBoss") and child or model
		end
		for _, part in ipairs(model:GetDescendants()) do
			if part:IsA("BasePart") then
				part.Anchored = true
			end
		end
		model:SetAttribute("EventBoss", id)
		for _, time in ipairs({ 0.2, 1.6 }) do
			table.insert(shots, { from = v3(x + 8, 11, 34), to = v3(x, 8, 0), fov = 44, time = time })
		end
	end
	task.wait(6)
end
return { shots = shots }
