-- Awakenings as everybody sees them. The server only sets attributes on the
-- character: "Awakened" (class name, nil when it ends) and "AwakenEnds" (server
-- time). The weapon he holds at that moment ("Weapon") picks the form, which then stays
-- until it ends. The show itself is in Awakenings/Stage, in one module per class and one
-- per element of the weapons.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ClassData = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("ClassData"))
local Awakenings = script.Parent:WaitForChild("Awakenings")
local Stage = require(Awakenings:WaitForChild("Stage"))
local Forge = require(Awakenings:WaitForChild("Forge"))
local Banner = require(Awakenings:WaitForChild("Banner"))

local WHITE = Color3.new(1, 1, 1)
local localPlayer = Players.LocalPlayer
local stages = {} -- [character] = Stage

---------------------------------------------------------------- light of the scene
local mood

-- How dark the world gets around an awakening, 0..1, and how much of its colour stays.
local function weight(stage)
	local age, strike = stage.age, Stage.Strike
	local dark = math.clamp(age / 0.45, 0, 1) * math.clamp((strike + 0.9 - age) / 0.9, 0, 1)
	local tint = age > strike and stage.level * 0.35 or dark * 0.6
	if stage.character ~= localPlayer.Character then
		local root = stage.character:FindFirstChild("HumanoidRootPart")
		local far = root and (root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude or 200
		local near = math.clamp(1.4 - far / 70, 0, 1) * 0.35
		dark, tint = dark * near, tint * near
	end
	return dark, tint
end

local function light()
	local dark, tint, color = 0, 0, WHITE
	for _, stage in pairs(stages) do
		if not stage.age then
			continue
		end
		local a, b = weight(stage)
		dark = math.max(dark, a)
		if b > tint then
			tint, color = b, stage.form.colours.light
		end
	end
	if dark + tint < 0.005 then
		if mood then
			mood:Destroy()
			mood = nil
		end
		return
	end
	if not mood then
		mood = Instance.new("ColorCorrectionEffect")
		mood.Name = "AwakeningMood"
		mood.Parent = Lighting
	end
	mood.Brightness = -0.2 * dark
	mood.Contrast = 0.22 * dark + 0.06 * tint
	mood.Saturation = -0.3 * dark
	mood.TintColor = WHITE:Lerp(color, tint * 0.45)
end

---------------------------------------------------------------- who is awake
local function finish(character)
	if stages[character] then
		stages[character]:destroy()
		stages[character] = nil
	end
end

local function refresh(character)
	local class = character:GetAttribute("Awakened")
	if not class or not ClassData[class] or not character.Parent then
		return
	end
	local info = ClassData[class].Awakening
	local begun = (character:GetAttribute("AwakenEnds") or 0) - info.Duration
	if stages[character] and stages[character].begun == begun then
		return
	end
	finish(character)
	local weapon = character:GetAttribute("Weapon")
	Stage.prepare(class, weapon)
	stages[character] = Stage.new(character, class, weapon, begun)
	if workspace:GetServerTimeNow() - begun < Stage.Strike then
		local form = stages[character].form
		Banner.show(character, form.name, form.title, form.colours, Stage.Strike - (workspace:GetServerTimeNow() - begun))
	end
end

-- Bakes the hero's own form while nothing is happening yet, so it never stutters a fight.
local QUIET = 12 -- seconds after he appears
local CHOSEN = 2.5 -- seconds after he takes another weapon; trying many bakes only the last
local function rehearse(character, wait)
	local class, weapon = character:GetAttribute("Class"), character:GetAttribute("Weapon")
	task.delay(wait, function()
		if character.Parent and ClassData[class] and character:GetAttribute("Class") == class and character:GetAttribute("Weapon") == weapon then
			Stage.prepare(class, weapon)
		end
	end)
end

local function watch(character)
	local born = os.clock()
	if character == localPlayer.Character then
		for _, name in ipairs({ "Class", "Weapon" }) do
			character:GetAttributeChangedSignal(name):Connect(function()
				rehearse(character, os.clock() - born < QUIET and QUIET or CHOSEN)
			end)
		end
		rehearse(character, QUIET)
	end
	character:GetAttributeChangedSignal("Awakened"):Connect(function()
		task.defer(refresh, character) -- "AwakenEnds" arrives in the same breath
	end)
	character:GetAttributeChangedSignal("AwakenCharge"):Connect(function()
		local class = character:GetAttribute("Class")
		if ClassData[class] and (character:GetAttribute("AwakenCharge") or 0) >= 50 then
			Stage.prepare(class, character:GetAttribute("Weapon"))
		end
	end)
	refresh(character)
end

local function watchPlayer(player)
	player.CharacterAdded:Connect(watch)
	player.CharacterRemoving:Connect(finish)
	if player.Character then
		watch(player.Character)
	end
end

Players.PlayerAdded:Connect(watchPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	watchPlayer(player)
end

RunService.RenderStepped:Connect(function(dt)
	if not next(stages) and not mood then
		return
	end
	local now = workspace:GetServerTimeNow()
	for character, stage in pairs(stages) do
		local over = character:GetAttribute("Awakened") == nil
		local ok, alive = pcall(stage.update, stage, now, dt, over)
		if not ok then
			warn("[Awakening] " .. tostring(alive))
		end
		if not ok or not alive then
			finish(character)
		end
	end
	Forge.flush()
	light()
end)
