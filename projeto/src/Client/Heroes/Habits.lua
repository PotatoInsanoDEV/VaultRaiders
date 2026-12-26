-- What each of the townsfolk does all day. Habits.pose(name, now, o) gives a pose for
-- Heroes/Motion; `now` = seconds. o (all optional):
--   greet  0..1, how much of the greeting shows;  hello = seconds since it began
--   walk   0..1, strolling;  stride = angle of the step
--   turn, tilt = where the head looks, in degrees

local Motion = require(script.Parent:WaitForChild("Motion"))

local Habits = {}

local v3, ZERO = Vector3.new, Vector3.zero
local sin, cos = math.sin, math.cos

local function smooth(k)
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

-- Rises to 1 between a and b, falls back between c and d.
local function during(t, a, b, c, d)
	return smooth((t - a) / (b - a)) * (1 - smooth((t - c) / (d - c)))
end

-- RGrip that points what the hand holds `pitch` degrees above the horizon.
local function level(pose, side, pitch)
	pose[side .. "Grip"] = v3(0, 0, pitch - (pose[side .. "Arm"].X + pose[side .. "Elbow"].X))
end

---------------------------------------------------------------- Brasa at the anvil
-- Four blows, then he turns the blade in his eyes. Blows fall at BEAT, 2 BEAT ...
local BEAT, BLOWS, ROUND = 1.05, 4, 7
local FALL = 0.13 -- seconds the hammer takes to come down

-- Blows struck so far; the sparks fly when it grows.
function Habits.blows(now)
	return now // ROUND * BLOWS + math.min((now % ROUND) // BEAT, BLOWS)
end

local function brasa(now)
	local t = now % ROUND
	local up -- 1 = hammer over the head, 0 = on the steel
	if t < BEAT * BLOWS + 0.1 then
		local part = t % BEAT
		local first = t < BEAT and 0 or 1
		if part < 0.16 then -- bounces off the steel
			up = first * 0.1 * sin(part / 0.16 * math.pi)
		else
			up = smooth((part - 0.16) / 0.55)
			if part > BEAT - FALL then
				up *= 1 - ((part - BEAT + FALL) / FALL) ^ 2
			end
		end
	else
		up = 0
	end
	local look = during(t, BEAT * BLOWS + 0.3, BEAT * BLOWS + 0.9, ROUND - 0.5, ROUND)
	local pose = {
		Chest = v3(-13 + 17 * up + 6 * look, 7 - 20 * up, 0),
		Move = v3(0, -0.1 + 0.07 * up, 0),
		Neck = v3(-4 - 7 * up - 8 * look, 0, 5 * look),
		RArm = v3(51 + 75 * up - 29 * look, 0, -4 + 22 * up + 16 * look), RElbow = v3(84 + 8 * up - 38 * look, 0, 0),
		LArm = v3(38 + 4 * up, 0, -12 - 6 * up), LElbow = v3(46 + 14 * look, 0, 0),
		RLeg = v3(-12, 0, 7), LLeg = v3(13, 0, -7), RKnee = v3(-10, 0, 0), LKnee = v3(-18, 0, 0),
		Cape = v3(-3 + 3 * up, 0, 0),
	}
	level(pose, "R", 30 + 82 * up + 34 * look)
	return pose
end

---------------------------------------------------------------- the others who mind a station
-- Bia cannot stand still: bounces, claps, waves at the street.
local function bia(now)
	local t = now % 11
	local beat = math.abs(sin(now * 2.7))
	local clap, wave = during(t, 3.2, 3.6, 5, 5.4), during(t, 7, 7.5, 9.4, 9.9)
	local rest = {
		Move = v3(sin(now * 1.35) * 0.06, beat * 0.09, 0),
		Chest = v3(-2, sin(now * 1.35) * 7, sin(now * 1.35) * 2.5),
		Neck = v3(2, sin(now * 0.7) * 16, sin(now * 1.35) * 6),
		RArm = v3(34 + beat * 6, 0, 8), RElbow = v3(66, 0, 0), LArm = v3(34 + beat * 6, 0, -8), LElbow = v3(66, 0, 0),
		RLeg = v3(2, 0, 3), LLeg = v3(-2, 0, -3),
		Cape = v3(-2 - beat * 3, 0, 0),
	}
	local slap = math.abs(sin(now * 9)) * 15
	rest = Motion.blend(rest, {
		Move = v3(0, 0.05 + math.abs(sin(now * 9)) * 0.1, 0), Chest = v3(3, 0, 0), Neck = v3(4, 0, sin(now * 4.5) * 9),
		RArm = v3(66, 0, -30 + slap), RElbow = v3(46, 0, 0), LArm = v3(66, 0, 30 - slap), LElbow = v3(46, 0, 0),
	}, clap)
	return Motion.blend(rest, Habits.wave(now, 172), wave * 0.98)
end

-- Íris writes; now and then she looks up and thinks with the quill at her chin.
local function iris(now)
	local t = now % 12
	local think = during(t, 6.4, 7.2, 10.2, 11)
	local line = (now * 0.42) % 1 -- the hand runs along a line and jumps back
	local stroke = (line < 0.86 and line / 0.86 or (1 - line) / 0.14) * 9 - 4
	local breath = sin(now * 1.6)
	local pose = Motion.blend({
		Chest = v3(-1 + breath, 5, 0), Neck = v3(-15, 7 - stroke * 0.5, 2),
		LArm = v3(24 + breath, 0, 15), LElbow = v3(66, 0, 0),
		RArm = v3(43 + sin(now * 17) * 0.8, 0, -23 + stroke), RElbow = v3(70 + sin(now * 13) * 1.4, 0, 0),
		RLeg = v3(2, 0, 2), LLeg = v3(-3, 0, -2), Cape = v3(-3 - breath, 0, 0),
	}, {
		Chest = v3(3 + breath, -6, 0), Neck = v3(8, -20, 8),
		LArm = v3(18 + breath, 0, 6), LElbow = v3(72, 0, 0),
		RArm = v3(47, 0, -12), RElbow = v3(116, 0, 0),
		RLeg = v3(2, 0, 2), LLeg = v3(-3, 0, -2), Cape = v3(-3 - breath, 0, 0),
	}, think)
	level(pose, "L", 84)
	level(pose, "R", 128 + sin(now * 17) * 3 * (1 - think))
	return pose
end

-- Astra hangs in the air and strokes the ball without touching it.
local function astra(now)
	local a, b = sin(now * 0.8), cos(now * 0.8)
	return {
		Move = v3(sin(now * 0.45) * 0.08, 0.42 + sin(now * 1.1) * 0.14, 0),
		Chest = v3(-2 + sin(now * 1.1 + 1) * 2, a * 4, 0),
		Neck = v3(-9 + b * 3, a * 8, a * 5),
		RArm = v3(42 + a * 10, 0, 2 + b * 7), RElbow = v3(52 - a * 8, 0, 0),
		LArm = v3(42 - a * 10, 0, -2 + b * 7), LElbow = v3(52 + a * 8, 0, 0),
		RGrip = v3(0, now * 46 % 360, 0),
		Cape = v3(-7 + sin(now * 1.1 - 0.8) * 5, a * 3, 0),
	}
end

---------------------------------------------------------------- those who walk
local function stroll(o, swing)
	local step, lift = sin(o.stride or 0), cos(o.stride or 0)
	return {
		Move = v3(0, math.abs(lift) * 0.1 - 0.06, 0),
		Chest = v3(-2, step * 5, -lift * 1.4), Neck = v3(2, -step * 4, 0),
		RLeg = v3(step * 25 * swing + 2, 0, 1), LLeg = v3(-step * 25 * swing + 2, 0, -1),
		RKnee = v3(-7 - math.max(0, lift) * 34 * swing, 0, 0), LKnee = v3(-7 - math.max(0, -lift) * 34 * swing, 0, 0),
		RArm = v3(-step * 24 * swing, 0, 5), LArm = v3(step * 24 * swing, 0, -5), RElbow = v3(20, 0, 0), LElbow = v3(20, 0, 0),
		Cape = v3(-14 - 4 * lift, step * 5, 0),
	}
end

-- Téo trots, then stops to go through his letters.
local function teo(now, o)
	local breath = sin(now * 3)
	local rest = {
		Move = v3(0, breath * 0.03, 0), Chest = v3(-4 + breath, 12, 0), Neck = v3(-12, 14 + sin(now * 2.2) * 5, 0),
		RArm = v3(52 + sin(now * 5) * 5, 0, -30), RElbow = v3(48 + sin(now * 5) * 8, 0, 0), LArm = v3(16, 0, -10), LElbow = v3(64, 0, 0),
		RLeg = v3(4, 0, 4), LLeg = v3(-4, 0, -3), Cape = v3(-8 - breath * 5, sin(now * 1.7) * 8, 0),
	}
	return Motion.blend(rest, Motion.run("Folk", o.stride or 0, 0.5), o.walk or 0)
end

-- Flora keeps the basket upright; standing, she bends to smell the flowers.
local function flora(now, o)
	local t, breath = now % 9, sin(now * 1.7)
	local smell = during(t, 2, 3, 6, 7)
	local rest = {
		Chest = v3(breath - 13 * smell, sin(now * 0.8) * 5, sin(now * 0.8) * 2), Neck = v3(2 - 12 * smell, sin(now * 0.5) * 14 * (1 - smell), 5 * smell),
		RArm = v3(12 + 44 * smell, 0, 9 - 16 * smell), RElbow = v3(30 + 32 * smell, 0, 0),
		Cape = ZERO,
	}
	local pose = Motion.blend(rest, stroll(o, 0.42), o.walk or 0)
	pose.LArm, pose.LElbow = v3(24 + sin(o.stride or now) * 3, 0, -13), v3(66, 0, 0)
	level(pose, "L", 90)
	return pose
end

-- Rui: halberd upright at his side, a slow look over the square.
local function rui(now, o)
	local breath = sin(now * 1.5)
	local rest = {
		Chest = v3(1 + breath, 4, 0), Neck = v3(0, sin(now * 0.45) * 34, 0),
		LArm = v3(-3 + breath, 0, -11), LElbow = v3(16, 0, 0),
		RLeg = v3(2, 0, 6), LLeg = v3(-2, 0, -6), Cape = v3(-4 - breath * 2, sin(now * 0.8) * 3, 0),
	}
	local pose = Motion.blend(rest, stroll(o, 0.85), o.walk or 0)
	pose.RArm, pose.RElbow = v3(20 + breath, 0, 14), v3(62, 0, 0)
	level(pose, "R", 90)
	return pose
end

---------------------------------------------------------------- greetings
-- The right arm up, the hand to and fro.
function Habits.wave(now, high)
	return {
		Move = v3(0, 0.05 + math.abs(sin(now * 5)) * 0.08, 0), Chest = v3(3, 5, -4), Neck = v3(5, 0, 7),
		RArm = v3(high or 158, 0, 24 + sin(now * 10) * 15), RElbow = v3(14, 0, 0), LArm = v3(16, 0, -14), LElbow = v3(54, 0, 0),
	}
end

local GREETINGS = {
	Bia = function(now)
		return Habits.wave(now, 172)
	end,
	-- hammer on the shoulder, a fist to the chest
	Brasa = function(now)
		local pose = { Chest = v3(5, 0, 0), Neck = v3(3, 0, 0), RArm = v3(42, 0, 22), RElbow = v3(104, 0, 0), LArm = v3(46, 0, 26), LElbow = v3(88 + math.max(0, sin(now * 6)) * 10, 0, 0) }
		level(pose, "R", 150)
		return pose
	end,
	-- a bow, the quill to one side
	Iris = function()
		local pose = { Chest = v3(-8, 0, 0), Neck = v3(-13, 0, 0), RArm = v3(40, 0, 40), RElbow = v3(54, 0, 0), LArm = v3(28, 0, 4), LElbow = v3(66, 0, 0), Cape = v3(12, 0, 0) }
		level(pose, "L", 86)
		level(pose, "R", 100)
		return pose
	end,
	-- both arms open, the ball between them
	Astra = function(now)
		return {
			Move = v3(0, 0.75 + sin(now * 1.1) * 0.12, 0), Chest = v3(7, 0, 0), Neck = v3(-3, 0, 0), RArm = v3(62, 0, 46), RElbow = v3(24, 0, 0), LArm = v3(62, 0, -46), LElbow = v3(24, 0, 0),
			RGrip = v3(0, now * 46 % 360, 0), Cape = v3(-16, 0, 0),
		}
	end,
	Teo = function(now)
		return Habits.wave(now, 164)
	end,
	Flora = function(now)
		local pose = Habits.wave(now, 150)
		pose.LArm, pose.LElbow = v3(24, 0, -13), v3(66, 0, 0)
		level(pose, "L", 90)
		return pose
	end,
	-- salute, the halberd stays at attention
	Rui = function()
		local pose = { Chest = v3(3, 0, 0), Neck = v3(2, 0, 0), RArm = v3(20, 0, 14), RElbow = v3(62, 0, 0), LArm = v3(48, 0, 24), LElbow = v3(92, 0, 0) }
		level(pose, "R", 90)
		return pose
	end,
}

local DAILY = { Bia = bia, Brasa = brasa, Iris = iris, Astra = astra, Teo = teo, Flora = flora, Rui = rui }

function Habits.pose(name, now, o)
	local pose = DAILY[name](now, o)
	local greet = o.greet or 0
	if greet > 0 then
		pose = Motion.blend(pose, GREETINGS[name](now), smooth(greet))
	end
	-- the chest helps the head a little
	local turn = o.turn or 0
	pose.Chest = (pose.Chest or ZERO) + v3(0, turn * 0.22, 0)
	pose.Neck = (pose.Neck or ZERO) + v3(o.tilt or 0, turn * 0.78, 0)
	return pose
end

return Habits
