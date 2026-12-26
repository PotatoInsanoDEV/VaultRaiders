-- Mesh art, painted sky and light of every place: the city and the dungeons. The server
-- builds plain solid parts (they stay if meshes cannot be made); each client bakes the art
-- once, shows it while its player is there and hides everything called "Plain" under it.
-- The city comes first, area by area; the dungeons are baked ahead after it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local DungeonData = require(Modules:WaitForChild("DungeonData"))
local Remotes = require(Modules:WaitForChild("Remotes"))
local Arena = script.Parent:WaitForChild("Arena")
local Quarry = require(Arena:WaitForChild("Quarry"))
local Mood = require(Arena:WaitForChild("Mood"))
local Sight = require(Arena:WaitForChild("Sight"))

local NEAR = 600 -- studs from the origin of a place that count as being there
local QUIET = 25 -- seconds in the city before the dungeons are baked ahead
local BOSS_TIME = 1.4
local CURTAIN = 0.9 -- seconds of darkness after a portal

local player = Players.LocalPlayer
local places = {} -- { def, art, set, shown, sky = the painted sky is up, done }

local city = { art = require(Arena:WaitForChild("City")) }
city.def = city.art.def
table.insert(places, city)
for _, def in ipairs(DungeonData) do
	local module = Arena:FindFirstChild(def.Id)
	if module then
		table.insert(places, { def = def, art = require(module) })
	end
end

---------------------------------------------------------------- plain parts under the art
local function hide(object)
	if object:IsA("BasePart") then
		object.Transparency = 1
	elseif object:IsA("Light") or object:IsA("ParticleEmitter") then
		object.Enabled = false
	end
end

local function cover(plain)
	-- parts that stream in again come back visible
	plain.DescendantAdded:Connect(hide)
	hide(plain)
	for _, object in ipairs(plain:GetDescendants()) do
		hide(object)
	end
end

local function hidePlain(place, area)
	local folder = workspace:WaitForChild(place.def.Id, 10)
	local plain = folder and folder:WaitForChild("Plain", 10)
	if plain and area then
		plain = plain:WaitForChild(area, 10)
	end
	if plain then
		cover(plain)
	end
end

-- What stands outside the folder of the city, and the area that draws it.
local OUTSIDE = { PortalPromptArch = "Citadel", PrizeCorner = "Plaza" }
local drawn = {}
local function coverModel(model)
	local function look(child)
		if child.Name == "Plain" then
			cover(child)
		end
	end
	model.ChildAdded:Connect(look)
	for _, child in ipairs(model:GetChildren()) do
		look(child)
	end
end

-- the way out is one of the city's marble arches: dark stone fits in the dungeons
local EXIT_STONE = Color3.fromRGB(76, 64, 70)
local function darken(object)
	if object:IsA("BasePart") and object.Material == Enum.Material.Marble then
		object.Material, object.Color = Enum.Material.SmoothPlastic, EXIT_STONE
	end
end
local function restyle(model)
	if model.Name == "ExitPromptArch" then
		model.DescendantAdded:Connect(darken)
		for _, object in ipairs(model:GetDescendants()) do
			darken(object)
		end
	elseif drawn[OUTSIDE[model.Name]] then
		coverModel(model)
	end
end
workspace.ChildAdded:Connect(restyle)
for _, child in ipairs(workspace:GetChildren()) do
	restyle(child)
end

---------------------------------------------------------------- building
local current

local function show(place, sky)
	place.shown = true
	place.sky = place.sky or sky
	if current == place then
		place.set.folder.Parent = workspace
		Mood.enter(place.art.mood, place.sky)
	end
end

-- Whoever stands in an unfinished place gets the bench alone.
local function queue()
	local waiting = current ~= nil and not current.done
	for _, place in ipairs(places) do
		if place.set then
			place.set.paused = waiting and place ~= current
		end
	end
end

local function build(place)
	if place.set then
		return
	end
	place.set = Quarry.set(place.def.Id, place.art.stone)
	queue()
	if place == city then
		city.art.build(city.set, city.def, function(area)
			show(city, area == "Heaven")
			drawn[area] = true
			for _, child in ipairs(workspace:GetChildren()) do
				if OUTSIDE[child.Name] == area then
					coverModel(child)
				end
			end
			if area ~= "Heaven" then
				task.spawn(hidePlain, city, area)
			end
		end)
		city.set.folder:SetAttribute("Done", true) -- Townsfolk waits for the bench
	elseif place.art.build(place.set, place.def) then
		show(place, true)
		task.spawn(hidePlain, place)
	end
	place.done = true
	queue()
end

---------------------------------------------------------------- where the player is
local function here()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return current
	end
	for _, place in ipairs(places) do
		if (root.Position - place.def.Origin).Magnitude < NEAR then
			return place
		end
	end
	return current
end

-- Darkness over a journey: a place that comes back needs a moment to be drawn again.
local curtain = Instance.new("ScreenGui")
curtain.Name = "TravelCurtain"
curtain.IgnoreGuiInset, curtain.ResetOnSpawn, curtain.DisplayOrder, curtain.Enabled = true, false, 3, false
local night = Instance.new("Frame")
night.Size, night.BorderSizePixel, night.BackgroundColor3 = UDim2.fromScale(1, 1), 0, Color3.fromRGB(13, 8, 16)
night.Parent = curtain
curtain.Parent = player:WaitForChild("PlayerGui")
local journey = 0

local function drawCurtain()
	journey += 1
	local mine = journey
	night.BackgroundTransparency, curtain.Enabled = 0, true
	task.delay(CURTAIN, function()
		if journey ~= mine then
			return
		end
		local lift = TweenService:Create(night, TweenInfo.new(0.4), { BackgroundTransparency = 1 })
		lift:Play()
		lift.Completed:Wait()
		if journey == mine then
			curtain.Enabled = false
		end
	end)
end

local bossWave, boss = false, 0

local function travel(place)
	local first = current == nil
	if not first then
		drawCurtain()
	end
	if current and current.set then
		current.set.folder.Parent = nil
	end
	current = place
	queue()
	if place.shown then
		place.set.folder.Parent = workspace
	end
	Mood.enter(place.art.mood, place.sky)
	task.spawn(build, place)
	-- the camera would keep its old heading after the portal
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root and not first then
		local at = root.CFrame
		workspace.CurrentCamera.CFrame = CFrame.lookAt(at.Position + at.LookVector * -12 + Vector3.new(0, 5, 0), at.Position + Vector3.new(0, 1.5, 0))
	end
end

Remotes.Get("WaveStatus").OnClientEvent:Connect(function(info)
	bossWave = info.Boss == true and not info.InCity
end)

travel(city) -- every life begins here, even before the character is there

local clock, nextLook = 0, 0
RunService.Heartbeat:Connect(function(dt)
	clock += dt
	if clock >= nextLook then
		nextLook = clock + 0.15
		local place = here()
		if place ~= current then
			travel(place)
		end
	end
	local goal = bossWave and current ~= city and 1 or 0
	boss = boss < goal and math.min(goal, boss + dt / BOSS_TIME) or math.max(goal, boss - dt / BOSS_TIME)
	if current.shown then
		current.set:tint(boss)
		current.set:move(clock)
		if current.art.step then
			current.art.step(current.set, clock)
		end
	end
	Mood.step(dt, boss)
end)

RunService:BindToRenderStep("CitySight", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if current == city then
		Sight.step(dt)
	end
end)

task.wait(QUIET)
while not city.done do
	task.wait(0.5)
end
for _, place in ipairs(places) do
	build(place)
end
