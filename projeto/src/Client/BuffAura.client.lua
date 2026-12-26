--!optimize 2
-- Puts the lasting looks of the buffs (BuffLook) on every hero. The server writes on the
-- character when each buff ends: BuffPower, BuffSpeed ... = server time, nil when it is
-- over; BuffElement = element of the latest one, whose colours the new looks take.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = require(Modules:WaitForChild("Remotes"))
local WeaponSkills = require(Modules:WaitForChild("WeaponSkills"))
local Art = require(script.Parent:WaitForChild("SkillArt"):WaitForChild("Kit"))
local BuffLook = require(script.Parent:WaitForChild("BuffLook"))

local FAR, NEAR = 100, 90 -- studs from the camera: looks end beyond the first, begin within the second
local STEP = 0.08 -- seconds between two looks at the attributes
local DELAY, SHELL_DELAY = 0.18, 1 -- the cast shows first, and has a gem of its own
local localPlayer = Players.LocalPlayer
local phone = UserInputService.TouchEnabled

local heroes = {} -- [character] = { [kind] = { look, element, ends, since } }
local domes = setmetatable({}, { __mode = "k" }) -- [character] = until when a skill draws its own shield

local function letGo(worn, kind)
	if worn[kind].look then
		worn[kind].look.stop()
	end
	worn[kind] = nil
end

local function refresh(character, worn, now, eye)
	local body = BuffLook.bodyOf(character)
	local mine = character == localPlayer.Character
	local far = body and not mine and (body.root.Position - eye).Magnitude or 0
	local running = 0
	for _, kind in ipairs(BuffLook.Kinds) do
		local ends = character:GetAttribute("Buff" .. kind)
		local left = type(ends) == "number" and ends - now or 0
		local one = worn[kind]
		if left > 0 and not one then
			one = { since = now, delay = kind == "Immune" and left > 1.6 and SHELL_DELAY or DELAY, element = character:GetAttribute("BuffElement") }
			worn[kind] = one
		elseif left <= 0 and one then
			letGo(worn, kind)
			one = nil
		end
		if one then
			running += 1
			-- cast again with another weapon: it takes the new colours
			if one.ends ~= ends then
				local element = character:GetAttribute("BuffElement")
				if one.ends and element ~= one.element and one.look then
					one.look.stop()
					one.look = nil
				end
				one.ends, one.element = ends, element
			end
			local hidden = far > FAR or not body or kind == "Guard" and (domes[character] or 0) > os.clock()
			if one.look and (hidden or one.look.stopped) then
				one.look.stop()
				one.look = nil
			elseif not one.look and not hidden and far < NEAR and now - one.since > one.delay then
				body.mine = mine
				one.look = BuffLook.wear(kind, body, Art.PALETTES[one.element] or Art.PALETTES.Steel, not mine or phone or running > 3)
				one.asked = os.clock()
			end
			if one.look then
				one.look.level = BuffLook.blink(left)
				if not one.look.drawn and os.clock() - one.asked > 2 then -- too much was on screen: once more
					one.look.stop()
					one.look = nil
				end
			end
		end
	end
end

-- A first skill of Kind Ward draws a dome of its own for as long as it protects.
Remotes.Get("PlayVFX").OnClientEvent:Connect(function(kind, _, _, _, character, _, skillId, class)
	local skill = kind == "Skill" and character and WeaponSkills.Get(class, skillId)
	if skill and skill.Kind == "Ward" and not skill.Second then
		domes[character] = os.clock() + skill.Duration
	end
end)

task.spawn(function() -- baked ahead, in the colours of what is in my hands
	while true do
		local character = localPlayer.Character
		local skill = character and WeaponSkills.Get(character:GetAttribute("Class"), character:GetAttribute("WeaponSkill2"))
		for kind in pairs(skill and skill.Buff or {}) do
			if table.find(BuffLook.Kinds, kind) then
				for _, piece in ipairs(BuffLook.pieces(kind)) do
					Art.ready(piece, Art.palette(skill))
					task.wait()
				end
			end
		end
		if skill and skill.Reduction then
			Art.ready("shield", Art.palette(skill))
		end
		task.wait(2)
	end
end)

while true do
	local now, eye = workspace:GetServerTimeNow(), workspace.CurrentCamera.CFrame.Position
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			heroes[player.Character] = heroes[player.Character] or {}
		end
	end
	for character, worn in pairs(heroes) do
		if character:IsDescendantOf(workspace) then
			refresh(character, worn, now, eye)
		else
			for kind in pairs(worn) do
				letGo(worn, kind)
			end
			heroes[character] = nil
		end
	end
	task.wait(STEP)
end
