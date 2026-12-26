-- A hero awakening: CLASS=Mage SKIN=StarEater WEAPON=VoidReaper TIMES=0.6,1.3,3 (the weapon picks the form)
-- PIECE=eclipse shows one flat drawing alone, with KIT=1 one of the element. INFO=yes counts the parts,
-- LABEL=yes writes the name of the form, OTHER=yes shows him as another player sees him (nothing fades for the owner).
-- VIEW=front|wide|back|game|side|close, SKY=day, RUN=1 (he runs), END=2.4 (the form ends then), SWAP=FrostFang (takes that weapon at 2 s)
local v3 = Vector3.new
local class = CLASS or "Warrior"
local Lighting = game:GetService("Lighting")
if SKY ~= "day" then
	Lighting.PreviewSky, Lighting.PreviewHorizon = Color3.fromRGB(30, 26, 52), Color3.fromRGB(74, 62, 104)
	Lighting.PreviewAmbient, Lighting.PreviewSun = Color3.fromRGB(110, 106, 136), Color3.fromRGB(150, 140, 140)
end
local floor = Instance.new("Part")
floor.Size, floor.CFrame, floor.Anchored, floor.Color = v3(400, 1, 400), CFrame.new(0, -0.5, 0), true, SKY == "day" and Color3.fromRGB(120, 124, 150) or Color3.fromRGB(58, 52, 70)
floor.Material = Enum.Material.Slate
floor.Parent = workspace

if PIECE then -- one flat drawing of the form, without a hero
	local Stage, Forge = module("Stage"), module("Forge")
	local form = Stage.form(class, WEAPON) -- KIT=1: a drawing of the element instead of the class
	form = KIT and form.element.kit or form
	local shots = {}
	for page = 1, form.drawings[PIECE].frames or 1 do
		local piece = Forge.take(form, PIECE)
		Forge.show(piece, CFrame.new(page * 60, 20, 0), 1, page)
		local size = tonumber(ZOOM or "30")
		table.insert(shots, { from = v3(page * 60 + (VIEW == "side" and size or 0), 20 + tonumber(RISE or "5"), VIEW == "side" and 0 or -size), to = v3(page * 60, 20 + tonumber(RISE or "5"), 0), fov = 40 })
	end
	Forge.flush()
	return { shots = shots }
end

local hero = character(class, CFrame.new(), { Skin = SKIN, Weapon = WEAPON or "KnightBlade" })
client("HeroDresser")
client("HeroAnimator")
client("Awakening")
hero:SetAttribute("AwakenCharge", 100)
if OTHER then
	game:GetService("Players").LocalPlayer.Character = nil
end
task.wait(9)
local duration = require(game:GetService("ReplicatedStorage").Modules.ClassData)[class].Awakening.Duration
hero:SetAttribute("AwakenEnds", workspace:GetServerTimeNow() + duration)
hero:SetAttribute("Awakened", class)
hero:SetAttribute("Action", "Awaken")
hero:SetAttribute("ActionSeq", 1)
if END then
	task.delay(tonumber(END), function()
		hero:SetAttribute("Awakened", nil)
	end)
end
if SWAP then -- another weapon in the middle of the form must not change it
	task.delay(2, function()
		hero:SetAttribute("Weapon", SWAP)
	end)
end
local root = hero.HumanoidRootPart
local spot = Vector3.zero
if RUN then
	local begun = workspace:GetServerTimeNow()
	game:GetService("RunService").Heartbeat:Connect(function(dt)
		if workspace:GetServerTimeNow() - begun > 2.4 then
			root.AssemblyLinearVelocity = v3(20, 0, 0)
			root.CFrame = CFrame.lookAt(root.Position + v3(20, 0, 0) * dt, root.Position + v3(40, 0, 0))
		end
	end)
end
local views = {
	front = { v3(-3, 5.5, -21), v3(0, 6, 0), 44 }, wide = { v3(-12, 11, -40), v3(0, 9, 0), 46 }, back = { v3(4, 9, 22), v3(0, 5.5, 0), 48 },
	form = { v3(-3, 8, -38), v3(0, 10.4, 0), 42 }, own = { v3(2, 9.5, 14), v3(0, 5.4, 0), 70 }, -- own = the player's own camera
	game = { v3(5, 17, 27), v3(0, 3, 0), 60 }, side = { v3(24, 7, -3), v3(0, 6, 0), 46 }, close = { v3(-3, 6, -12), v3(0, 6.2, 0), 46 },
}
if RUN then -- billboards need the camera to run along
	local view, begun = views[string.split(VIEW or "front", ",")[1]], workspace:GetServerTimeNow()
	game:GetService("RunService").Heartbeat:Connect(function()
		local moved = v3(math.max(0, workspace:GetServerTimeNow() - begun - 2.4) * 20, 0, 0)
		workspace.CurrentCamera.CFrame = CFrame.lookAt(moved + view[1], moved + view[2])
	end)
end
if LABEL then
	local sign = Instance.new("Part")
	sign.Size, sign.CFrame, sign.Anchored, sign.Transparency = Vector3.one * 0.1, CFrame.new(-1, 1.2, -13), true, 1
	sign.Parent = workspace
	local board = Instance.new("BillboardGui")
	board.Size, board.MaxDistance, board.Parent = UDim2.fromScale(15, 1.3), 200, sign
	local text = Instance.new("TextLabel")
	text.Size, text.BackgroundTransparency, text.TextScaled = UDim2.fromScale(1, 1), 1, true
	text.TextColor3 = Color3.new(1, 1, 1)
	text.Text = require(game:GetService("ReplicatedStorage").Modules.AwakeningForms).Get(class, WEAPON).Name
	text.Parent = board
	local stroke = Instance.new("UIStroke")
	stroke.Thickness, stroke.Parent = 3, text
end
if INFO then
	for _, time in ipairs({ 1.5, 2.2, 6 }) do
		task.delay(time, function()
			local shown, parts = 0, {}
			for _, name in ipairs({ "AwakeningLocal", "EnergyLocal", "VfxLocal" }) do
				local folder = workspace:FindFirstChild(name)
				for _, part in ipairs(folder and folder:GetDescendants() or {}) do
					if part:IsA("BasePart") then
						parts[name] = (parts[name] or 0) + 1
						shown += part.Transparency < 1 and 1 or 0
					end
				end
			end
			print(class, WEAPON, time .. "s", "shown", shown, "awakening parts", parts.AwakeningLocal, "energy parts", parts.EnergyLocal or 0)
		end)
	end
end
local shots = {}
for _, name in ipairs(string.split(VIEW or "front", ",")) do
	for _, time in ipairs(string.split(TIMES or "0.6,1.3,1.6,3,6", ",")) do
		local t = tonumber(time)
		local moved = RUN and v3(math.max(0, t - 2.4) * 20, 0, 0) or spot
		table.insert(shots, { from = moved + views[name][1], to = moved + views[name][2], fov = views[name][3], time = t })
	end
end
return { shots = shots }
