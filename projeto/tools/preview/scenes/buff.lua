-- The second skills that strengthen or protect (BuffArt) and what stays on the hero
-- (BuffLook), through the real SkillCasts and BuffAura. One hero after the other casts.
--   MODE=cast (default)   CLASS=Mage IDS=RustySword,CelestialEdge (left out: all of the class)
--                         TIMES=0.1,0.45 seconds after the contact   VIEW=game|front  AWAKE=yes
--   MODE=wear             KINDS=Power,Speed+Haste,... on one hero of CLASS each; ELEMENT=Fire
--                         SKIN=StarEater WEAPON=DragonFury LEFT=0.4 (seconds left) SPEED=16
--   MODE=ally             two heroes near the caster, who shares the buff with them
-- node tools/preview/run.mjs tools/preview/scenes/buff.lua out.png --size 420x320 --columns 5 CLASS=Mage
-- (check.mjs calls the command-line names below unknown globals: harmless. The fill of the
-- silhouettes, a Highlight, is not drawn by render.mjs.)
local v3, rgb = Vector3.new, Color3.fromRGB
local class, mode = CLASS or "Warrior", MODE or "cast"
local WeaponSkills = module("WeaponSkills")
local Order = module("Arsenal").Order
local Lighting = game:GetService("Lighting")
Lighting.PreviewSky, Lighting.PreviewHorizon = rgb(58, 62, 120), rgb(150, 126, 158)
Lighting.PreviewAmbient, Lighting.PreviewSun = rgb(122, 114, 148), rgb(156, 136, 122)
local GAP = 300 -- studs between two heroes, so that nobody is in the picture of another

local function floor(x)
	local part = Instance.new("Part")
	part.Size, part.CFrame, part.Anchored, part.Color, part.Material, part.Parent = v3(150, 1, 150), CFrame.new(x, -0.5, 0), true, rgb(92, 88, 112), Enum.Material.Slate, workspace
	for i = -6, 6 do -- tiles of 10 studs give it a scale
		for _, size in ipairs({ v3(0.15, 0.04, 120), v3(120, 0.04, 0.15) }) do
			local line = Instance.new("Part")
			line.Size, line.CFrame, line.Anchored, line.Color, line.Parent = size, CFrame.new(size.X < 1 and x + i * 10 or x, 0, size.X < 1 and 0 or i * 10), true, rgb(76, 72, 96), workspace
		end
	end
end
local VIEWS = { game = { v3(2.5, 8.5, 17), v3(0, 4.2, 0), 62 }, front = { v3(-7, 6, -16), v3(0, 4.2, 0), 58 } }
local view = VIEWS[VIEW or "game"]
local function look(x)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(view[1] + v3(x, 0, 0), view[2] + v3(x, 0, 0))
end

local function begin() -- once everybody is there: newcomers are not announced here
	client("HeroDresser")
	client("HeroAnimator")
	client("SkillCasts")
	client("BuffAura")
end
local shots = {}
local function shot(x, time)
	table.insert(shots, { from = view[1] + v3(x, 0, 0), to = view[2] + v3(x, 0, 0), fov = view[3], time = time })
end

if mode == "wear" then
	local list = string.split(KINDS or "Speed,Power,Haste,Steal,Regen,Guard,Immune,Hidden,Power+Speed,Power+Haste+Steal,Immune+Power+Speed,Power+Haste+Speed+Immune", ",")
	local elements = string.split(ELEMENT or "Star,Fire,Storm,Blood,Sun,Royal,Sun,Void,Dragon,Blood,Star,Star", ",")
	for i, kinds in ipairs(list) do
		floor(i * GAP)
		local hero = character(class, CFrame.new(i * GAP, 0, 0), { Weapon = WEAPON, Skin = SKIN, Awakened = AWAKE and class or nil })
		task.defer(function()
			task.wait(8)
			look(i * GAP)
			hero:SetAttribute("BuffElement", elements[(i - 1) % #elements + 1])
			for _, kind in ipairs(string.split(kinds, "+")) do
				hero:SetAttribute("Buff" .. kind, workspace:GetServerTimeNow() + (LEFT and tonumber(LEFT) + 1 + #list * 1.5 + i * 1.5 - 0.05 or 60))
			end
			if SPEED then
				hero.PrimaryPart.AssemblyLinearVelocity = v3(0, 0, -tonumber(SPEED))
			end
		end)
	end
	begin()
	task.wait(9) -- until everybody is dressed
	local EACH = 1.5 -- looks begin when the camera is near
	for _ = 1, 2 do -- the first round bakes the meshes
		for i in ipairs(list) do
			look(i * GAP)
			task.wait(EACH / 2)
		end
	end
	for i in ipairs(list) do
		shot(i * GAP, i * EACH - 0.05)
	end
	task.spawn(function()
		for i in ipairs(list) do
			look(i * GAP)
			task.wait(EACH)
		end
	end)
	return { shots = shots }
end

local ids = {}
for _, id in ipairs(IDS and string.split(IDS, ",") or Order) do
	local skill = WeaponSkills.Get(class, id .. "2")
	if skill.Kind == "Buff" or skill.Kind == "Ward" then
		table.insert(ids, id)
	end
end
local moments = string.split(TIMES or "0.12,0.5", ",")
local heroes = {}
for i, id in ipairs(ids) do
	floor(i * GAP)
	heroes[i] = character(class, CFrame.new(i * GAP, 0, 0), { Weapon = id, WeaponSkill = id, WeaponSkill2 = id .. "2", Skin = SKIN, Awakened = AWAKE and class or nil })
	if mode == "ally" then
		character("Mage", CFrame.new(i * GAP - 8, 0, -7), {})
		character("Archer", CFrame.new(i * GAP + 8, 0, -9), {})
	end
end
begin()
look(GAP)
task.wait(9)
for _, id in ipairs(ids) do -- baked ahead, as in the game
	module("SkillFx").prepare(class, id .. "2")
end
task.wait(2)
local EACH = 3
for i, id in ipairs(ids) do
	local skill = WeaponSkills.Get(class, id .. "2")
	local hero, start = heroes[i], (i - 1) * EACH + 0.1
	task.delay(start, function()
		look(i * GAP)
		local root = hero.PrimaryPart
		hero:SetAttribute("Action", "Skill" .. skill.Move)
		hero:SetAttribute("ActionSeq", 1)
		fire("PlayVFX", "Skill", root.CFrame, root.Position, Color3.new(1, 1, 1), hero, {}, id .. "2", class)
		task.wait(skill.Contact)
		hero:SetAttribute("BuffElement", skill.Element)
		local now = workspace:GetServerTimeNow()
		for kind, value in pairs(skill.Buff or {}) do
			if type(value) == "number" and kind ~= "Party" then
				hero:SetAttribute("Buff" .. kind, now + ((kind == "Immune" or kind == "Hidden") and value or skill.Duration))
			end
		end
		if skill.Reduction then
			hero:SetAttribute("BuffGuard", now + skill.Duration)
		end
	end)
	for _, moment in ipairs(moments) do
		shot(i * GAP, start + skill.Contact + tonumber(moment))
	end
end
return { shots = shots }
