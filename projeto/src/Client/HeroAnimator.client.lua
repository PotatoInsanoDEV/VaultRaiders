-- Moves the hero rigs of every player: stance, run, jump and skills. The poses are
-- in Heroes/Motion; this script decides which one plays. Local only.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local WeaponSkills = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("WeaponSkills"))
local Heroes = script.Parent:WaitForChild("Heroes")
local Motion = require(Heroes:WaitForChild("Motion"))
local Body = require(Heroes:WaitForChild("Body"))

local localPlayer = Players.LocalPlayer
local FAR = 140 -- studs from the camera beyond which rigs move at a third of the rate
local TURNS_TO_TARGET = { Attack1 = true, Attack2 = true, Attack3 = true }
local NO_RUN = { SkillDash = true, SkillSpin = true } -- moves that need their own legs
local states = setmetatable({}, { __mode = "k" }) -- [character] = state

local function faceTarget(character)
	local target = character:GetAttribute("ActionTarget")
	local root = character:FindFirstChild("HumanoidRootPart")
	if typeof(target) == "Vector3" and root then
		local flat = Vector3.new(target.X, root.Position.Y, target.Z)
		if (flat - root.Position).Magnitude > 0.5 then
			root.CFrame = CFrame.lookAt(root.Position, flat)
		end
	end
end

-- The skill behind an action, or nil when it is another kind of move.
local function skillOf(character, action)
	return action and string.sub(action, 1, 5) == "Skill" and WeaponSkills.Get(character:GetAttribute("Class"), character:GetAttribute("ActionSkill") or character:GetAttribute("WeaponSkill")) or nil
end

local function stateOf(character)
	local state = states[character]
	if not state then
		state = { phase = 0, moving = 0, flying = 0, at = -10, frame = 0 }
		states[character] = state
		character:GetAttributeChangedSignal("ActionSeq"):Connect(function()
			state.at = os.clock()
			state.action = character:GetAttribute("Action")
			local skill = skillOf(character, state.action)
			state.hold, state.lap = Motion.hold(skill)
			-- a skill around the hero aims at himself: nothing to turn to
			local aims = TURNS_TO_TARGET[state.action] or skill and (skill.Range or 0) > 0
			if character == localPlayer.Character and aims then
				faceTarget(character)
			end
		end)
	end
	return state
end

-- The ink line keeps its width on screen, so far away it would swallow the hero.
local function thinInk(state, look, distance)
	if state.inked ~= look then
		state.inked, state.inks = look, {}
		for _, object in ipairs(look:GetDescendants()) do
			if object:IsA("Highlight") then
				table.insert(state.inks, object)
			end
		end
	end
	local transparency = math.floor(math.clamp((distance - 11) / 26, 0, 0.85) * 20) / 20
	for _, ink in ipairs(state.inks) do
		ink.OutlineTransparency = transparency
	end
end

local function approach(value, goal, dt, speed)
	return value + (goal - value) * (1 - math.exp(-dt * speed))
end

local function animate(character, look, state, now, dt)
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		return
	end
	if state.look ~= look then
		state.look, state.motors = look, Motion.motors(look)
	end
	if not state.motors.RightGrip and not state.motors.LeftGrip and look:FindFirstChild("ClassWeapon") then
		state.motors = Motion.motors(look) -- the weapon arrives a moment after the body
	end
	local class = character:GetAttribute("Class")
	local awakened = character:GetAttribute("Awakened") ~= nil
	local velocity = root.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local airborne = humanoid.FloorMaterial == Enum.Material.Air and math.abs(velocity.Y) > 4

	state.moving = approach(state.moving, math.clamp(speed / 7, 0, 1), dt, 11)
	state.flying = approach(state.flying, airborne and 1 or 0, dt, 14)
	state.phase += dt * (4 + speed * 0.42)

	local pose = Motion.idle(class, now, awakened)
	if state.moving > 0.02 then
		pose = Motion.blend(pose, Motion.run(class, state.phase, math.clamp(speed / 16, 0.4, 1.15), awakened), state.moving)
	end
	if state.flying > 0.02 then
		pose = Motion.blend(pose, Motion.air(class, velocity.Y > 0), state.flying)
	end

	if state.action then
		local acted = Motion.act(class, state.action, now - state.at, pose, state.hold, state.lap)
		if acted then
			if state.moving > 0.3 and not NO_RUN[state.action] then -- the legs keep running under the blow
				acted.RLeg, acted.LLeg, acted.RKnee, acted.LKnee = pose.RLeg, pose.LLeg, pose.RKnee, pose.LKnee
			end
			pose = acted
		else
			state.action = nil
		end
	end
	Motion.apply(state.motors, pose, (Body.Height[class] or 6.5) / 6.5)
end

RunService.Stepped:Connect(function(_, dt)
	local now = os.clock()
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local look = character and character:FindFirstChild("HeroLook")
		if look and character.PrimaryPart then
			local state = stateOf(character)
			state.frame += 1
			state.wait = (state.wait or 0) + dt
			local distance = (character.PrimaryPart.Position - eye).Magnitude
			if state.frame % 20 == 1 then
				thinInk(state, look, distance)
			end
			if state.frame % 3 == 0 or distance < FAR then
				animate(character, look, state, now, state.wait)
				state.wait = 0
			end
		end
	end
end)
