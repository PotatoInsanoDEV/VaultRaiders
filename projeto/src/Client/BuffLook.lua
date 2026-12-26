--!optimize 2
-- What a hero wears while a buff lasts. Every kind has its own place on the body, so that
-- several can run at the same time and the hero stays in sight:
--   Speed   wind and small wings at the feet, lines behind him when he runs
--   Power   flames out of the floor, at his back       Haste   rings of lightning at the waist
--   Steal   drops that circle in to the chest          Regen   crosses that float up beside him
--   Guard   shields that turn around him               Immune  the gem around everything
--   Hidden  smoke at the feet and a body that is hardly there
--
--   BuffLook.wear(kind, body, palette, lean) -> look, or nil when too much is on screen
--       body = { character (or nil), root (or nil), at = CFrame without a root, drop, tall }
--       look.level = 0..1, how much of it shows (the last second blinks); look.stop() lets go
--   BuffLook.bodyOf(character) -> body or nil
--   BuffLook.Kinds = names, in the order of the icons;  BuffLook.pieces(kind) for baking ahead
--   BuffLook.blink(left) -> level for the seconds left

local Art = require(script.Parent:WaitForChild("SkillArt"):WaitForChild("Kit"))
local Body = require(script.Parent:WaitForChild("Heroes"):WaitForChild("Body"))
require(script.Parent:WaitForChild("BuffPieces"))

local v3 = Vector3.new
local sin, cos, rad, clamp = math.sin, math.cos, math.rad, math.clamp
local TAU = math.pi * 2
local UP = Vector3.yAxis
local place = Art.place

local FOREVER = 3600 -- seconds; stop() ends it long before
local MOST = 84 -- pieces of all heroes together, so that the skills keep theirs
local worn = 0

local BuffLook = { Kinds = { "Immune", "Power", "Speed", "Haste", "Steal", "Regen", "Guard", "Hidden" } }

local function around(ground, angle, far, high)
	return ground + v3(sin(angle) * far, high or 0, cos(angle) * far)
end

local function facing(at, roll)
	return CFrame.lookAt(at, workspace.CurrentCamera.CFrame.Position) * CFrame.Angles(0, 0, roll or 0)
end

-- WEAR[kind] = { pieces, pieces when lean, draw(pieces, s) }
-- s = { age, level, me, ground, tall (1 = a hero of 6.5 studs), speed, way }
local WEAR = {}

WEAR.Speed = { { "buff.gale", "buff.wingR", "buff.wingL", "wake", "wake", "wake" }, 4, function(pieces, s)
	local wide = (2.15 + 0.1 * sin(s.age * 7)) * s.level * s.tall
	place(pieces[1], CFrame.new(s.ground + UP * 0.05) * CFrame.Angles(0, -s.age * 9, 0), v3(wide, 2.3 * s.level * s.tall, wide))
	for i, side in ipairs({ 1, -1 }) do
		if pieces[i + 1] then
			local beat = 0.5 + 0.28 * sin(s.age * 15)
			place(pieces[i + 1], CFrame.new(s.ground) * s.me.Rotation * CFrame.new(side * 0.85 * s.tall, 0.8, 0.25) * CFrame.Angles(0, -beat * side, side * 0.1), 0.42 * s.level * s.tall)
		end
	end
	for i = 4, #pieces do -- behind him, as long as he is fast
		local run = (s.age * 3.4 + i * 0.37) % 1
		local long = clamp((s.speed - 6) / 14, 0, 1) * s.level
		local at = s.me.Position - s.way * (1.4 + run * 4.5) + s.way:Cross(UP) * (i - 5) * 1.05 + UP * ((i * 1.7) % 3 - 1.6)
		local thick = math.max(0.17 * sin(math.pi * run) * long, 0.004)
		place(pieces[i], CFrame.lookAt(at, at + s.way), v3(thick, thick, 0.01 + 0.34 * sin(math.pi * run) * long), long < 0.05 and 1 or 0)
	end
end }

WEAR.Power = { { "buff.lick", "buff.lick", "buff.lick", "buff.lick", "buff.lick", "buff.lick", "buff.lick" }, 5, function(pieces, s)
	-- on the side of the floor away from the camera, like an aura behind him
	local eye = workspace.CurrentCamera.CFrame.Position
	local from = math.atan2(s.ground.X - eye.X, s.ground.Z - eye.Z)
	for i, piece in ipairs(pieces) do
		local k = #pieces > 1 and (i - 1) / (#pieces - 1) * 2 - 1 or 0
		local run = (s.age * 1.25 + i * 0.618) % 1 -- each tongue shoots up and sinks back
		local high = (4 + 3.6 * sin(math.pi * run) ^ 0.8) * (1.16 - 0.42 * math.abs(k)) * s.level * s.tall
		local wide = (2.1 + 0.9 * sin(math.pi * run)) * s.level * s.tall
		place(piece, CFrame.new(around(s.ground, from + k * 1.7, 1.95 * s.tall, -0.1)) * CFrame.Angles(0, from + k * 1.7 + math.pi, 0) * CFrame.Angles(rad(5), 0, rad(9) * sin(s.age * 8 + i * 2)), v3(wide, math.max(high, 0.02), wide))
	end
end }

WEAR.Haste = { { "buff.hoop", "buff.hoop" }, 2, function(pieces, s)
	local beat = math.floor(s.age / 0.06)
	for i, piece in ipairs(pieces) do
		local tilt = i == 1 and 0.42 or -0.36
		local wide = (2.05 + 0.12 * sin(beat * 2.7 + i)) * s.level * s.tall
		place(piece, CFrame.new(s.ground + UP * (3.1 + 0.5 * sin(s.age * 2.4 + i * 2)) * s.tall) * CFrame.Angles(tilt, s.age * (i == 1 and 2 or -2.4), 0) * CFrame.Angles(0, beat * 1.7, 0), v3(wide, wide * 1.5, wide))
	end
end }

WEAR.Steal = { { "buff.tear", "buff.tear", "buff.tear", "buff.tear", "buff.tear" }, 4, function(pieces, s)
	local heart = s.me.Position + UP * 0.7
	local function path(i, run)
		return around(heart, i * 2.4 + run * 3.4, 3 * s.tall * (1 - run * run) + 0.6, (i % 3 - 1) * 1.7 * (1 - run))
	end
	for i, piece in ipairs(pieces) do
		local run = (s.age * 0.75 + i / #pieces) % 1
		local size = 2.4 * sin(math.pi * run) ^ 0.5 * s.level + 0.01
		place(piece, CFrame.lookAt(path(i, run), path(i, run + 0.03)), size)
	end
end }

WEAR.Regen = { { "buff.cure", "buff.cure", "buff.cure", "buff.cure" }, 4, function(pieces, s)
	for i, piece in ipairs(pieces) do
		local lap = s.age * 0.55 + i / #pieces
		local run = lap % 1
		local at = around(s.ground, i * 1.9 + math.floor(lap) * 2.4 + run * 0.7, 2.3 * s.tall, 0.4 + run * 6 * s.tall)
		place(piece, facing(at, 0.2 * sin(s.age * 4 + i)), (0.48 + i % 2 * 0.14) * s.tall * math.max(sin(math.pi * run) ^ 0.6 * s.level, 0.02))
	end
end }

WEAR.Guard = { { "shield", "shield", "shield" }, 2, function(pieces, s)
	for i, piece in ipairs(pieces) do
		local angle = i / #pieces * TAU + s.age * 1.5
		place(piece, CFrame.new(s.me.Position + UP * (0.1 + 0.22 * sin(s.age * 2.2 + i * 2))) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -2.6 * s.tall), 1.4 * s.level * s.tall)
	end
end }

WEAR.Immune = { { "buff.shellEdge", "buff.shellGlass" }, 2, function(pieces, s)
	local size = 2.85 * s.tall * (1 + 0.015 * sin(s.age * 4)) * (0.88 + 0.12 * s.level)
	local frame = CFrame.new(s.ground - UP * 0.1) * CFrame.Angles(0, s.age * 0.35, 0)
	local shine = math.max(0, sin(s.age * 2.2)) ^ 6 * 0.14 -- a wave of light now and then
	local settled = clamp(s.age / 0.5, 0, 1)
	place(pieces[1], frame, v3(size, size * 1.24, size), 1 - s.level * (1 - 0.3 * settled))
	place(pieces[2], frame, v3(size, size * 1.24, size) * 0.985, 1 - s.level * (0.16 + shine + 0.2 * (1 - settled)))
end }

WEAR.Hidden = { { "buff.puff", "buff.puff", "buff.puff", "buff.puff" }, 3, function(pieces, s)
	for i, piece in ipairs(pieces) do
		local lap = s.age * 0.6 + i / #pieces
		local run = lap % 1
		local at = around(s.ground, i * 1.7 + math.floor(lap) * 2.4 + run * 1.3, (1 + run * 1.1) * s.tall, 0.35 + run * 1.3)
		place(piece, CFrame.new(at) * CFrame.Angles(run, i + s.age * 0.4, 0), math.max((1 + i % 2 * 0.3) * sin(math.pi * run) ^ 0.7 * s.level, 0.02), 0.12)
	end
end }

---------------------------------------------------------------- a body that is hardly there
local function newFade(body)
	local kept = {} -- [part] = what its LocalTransparencyModifier was
	local fade = {}
	function fade.set(amount)
		local look = body.character:FindFirstChild("HeroLook") -- built anew when he changes clothes
		for _, part in ipairs(look and look:GetDescendants() or {}) do
			if part:IsA("BasePart") then
				kept[part] = kept[part] or part.LocalTransparencyModifier
				part.LocalTransparencyModifier = math.max(kept[part], amount)
			end
		end
	end
	function fade.stop()
		for part, before in pairs(kept) do
			if part.Parent then
				part.LocalTransparencyModifier = before
			end
		end
	end
	return fade
end

---------------------------------------------------------------- wearing
function BuffLook.bodyOf(character)
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local class = character:GetAttribute("Class")
	if not root or not Body.Height[class] then
		return nil
	end
	return { character = character, root = root, drop = humanoid and humanoid.HipHeight + root.Size.Y / 2 or 3, tall = Body.Height[class] / 6.5 }
end

function BuffLook.pieces(kind)
	return WEAR[kind][1]
end

-- Two warnings a beat in the last second, never quite gone.
function BuffLook.blink(left)
	if left > 1 then
		return 1
	end
	return (left * 5) % 1 > 0.45 and 1 or 0.32
end

function BuffLook.wear(kind, body, palette, lean)
	local wear = WEAR[kind]
	local kinds = lean and table.move(wear[1], 1, wear[2], 1, {}) or wear[1]
	if worn + #kinds > MOST then
		return nil
	end
	worn += #kinds
	local look = { level = 1, kind = kind }
	local order = { palette = palette } -- stands for the cast in Art.show
	local fade = kind == "Hidden" and body.character and newFade(body)
	local state = { tall = body.tall or 1, speed = 0, way = -Vector3.zAxis }
	local shown, ended, nextFade = 0, nil, 0
	Art.show(order, kinds, FOREVER, function(pieces)
		look.drawn = true
		local before
		return function(age)
			if body.root and not body.root.Parent then
				return false
			end
			local me = body.root and body.root.CFrame or body.at
			local dt = before and math.max(age - before, 1e-3) or 1
			before = age
			ended = ended or look.stopped and age
			local gone = ended and clamp((age - ended) / 0.25, 0, 1) or 0
			if gone >= 1 then
				return false
			end
			-- no jumps: pieces grow, blink and leave within a few frames
			shown += clamp(look.level - shown, -dt * 14, dt * 7)
			local velocity = body.root and body.root.AssemblyLinearVelocity or Vector3.zero
			local flat = v3(velocity.X, 0, velocity.Z)
			state.age, state.level = age, math.max(shown * (1 - gone), 0.02)
			state.me, state.ground = me, me.Position - UP * body.drop
			state.speed = flat.Magnitude
			if state.speed > 1 then
				state.way = flat.Unit
			end
			wear[3](pieces, state)
			if fade and age >= nextFade then -- the camera of Roblox writes the same number now and then
				nextFade = age + 0.05
				fade.set((body.mine and 0.55 or 0.72) * state.level)
			end
			return true
		end
	end)
	function look.stop()
		if look.stopped then
			return
		end
		look.stopped = true
		worn -= #kinds
		if fade then
			task.delay(0.2, fade.stop)
		end
	end
	return look
end

return BuffLook
