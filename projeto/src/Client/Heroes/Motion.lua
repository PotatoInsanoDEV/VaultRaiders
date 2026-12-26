-- Poses of the hero rig. A pose maps joints to rotations in degrees (Vector3):
--   Body   the whole figure around the hips; Move = its offset in studs
--   Chest, Neck, Cape
--   RArm, LArm    X raises the arm forward, Z of the right (left) arm opens it when + (-)
--   RElbow, LElbow   +X folds the forearm up
--   RLeg, LLeg    +X swings forward;  RKnee, LKnee  -X folds the shin back
--   RGrip, LGrip  Z raises the weapon, Y rolls it around its own length
-- Joints left out of a pose are at rest.

local Motion = {}

local v3, ZERO = Vector3.new, Vector3.zero
local sin, cos, rad = math.sin, math.cos, math.rad

local JOINTS = {
	Chest = "Root", Neck = "Neck", Cape = "Cape", RArm = "RShoulder", LArm = "LShoulder", RElbow = "RElbow", LElbow = "LElbow",
	RLeg = "RHip", LLeg = "LHip", RKnee = "RKnee", LKnee = "LKnee", RGrip = "RightGrip", LGrip = "LeftGrip",
}

---------------------------------------------------------------- standing and moving
-- Ready stance of each class; the big sword and the hammer trail behind the hero.
local STANCE = {
	Warrior = { Chest = v3(-6, -14, 0), Body = v3(0, -6, 0), Move = v3(0, -0.1, 0), RArm = v3(-22, 0, 24), RElbow = v3(28, 0, 0), RGrip = v3(0, 62, 142), LArm = v3(26, 0, -14), LElbow = v3(62, 0, 0), RLeg = v3(-14, 0, 8), LLeg = v3(17, 0, -5), RKnee = v3(-14, 0, 0), LKnee = v3(-22, 0, 0) },
	Mage = { Chest = v3(0, -8, 0), RArm = v3(28, 0, 14), RElbow = v3(40, 0, 0), RGrip = v3(0, 0, -62), LArm = v3(16, 0, -16), LElbow = v3(66, 0, 0), RLeg = v3(4, 0, 4), LLeg = v3(-5, 0, -4), LKnee = v3(-8, 0, 0) },
	Archer = { Chest = v3(-4, 16, 0), Body = v3(0, 8, 0), LArm = v3(34, 0, -14), LElbow = v3(30, 0, 0), LGrip = v3(0, 0, -44), RArm = v3(-10, 0, 16), RElbow = v3(48, 0, 0), RLeg = v3(-14, 0, 6), LLeg = v3(12, 0, -5), LKnee = v3(-16, 0, 0), RKnee = v3(-8, 0, 0) },
	Tank = { Chest = v3(-3, 8, 0), Move = v3(0, -0.12, 0), RArm = v3(-8, 0, 26), RElbow = v3(34, 0, 0), RGrip = v3(0, 0, 116), LArm = v3(30, 0, -20), LElbow = v3(56, 0, 0), LGrip = v3(0, 0, -72), RLeg = v3(-14, 0, 10), LLeg = v3(16, 0, -9), RKnee = v3(-14, 0, 0), LKnee = v3(-22, 0, 0) },
}
-- How each class carries itself at a run (added to the arm swing).
local CARRY = {
	Warrior = { RArm = v3(-38, 0, 26), RElbow = v3(20, 0, 0), RGrip = v3(0, 62, 158) },
	Mage = { RArm = v3(24, 0, 20), RElbow = v3(38, 0, 0), RGrip = v3(0, 0, -34) },
	Archer = { LArm = v3(14, 0, -18), LElbow = v3(42, 0, 0), LGrip = v3(0, 0, -22) },
	Tank = { RArm = v3(-20, 0, 30), RElbow = v3(26, 0, 0), RGrip = v3(0, 0, 134), LArm = v3(36, 0, -20), LElbow = v3(54, 0, 0), LGrip = v3(0, 0, -76) },
}

function Motion.idle(class, now, awakened)
	local pose = table.clone(STANCE[class] or STANCE.Warrior)
	local breath, sway = sin(now * 2.1), sin(now * 0.9)
	pose.Chest = (pose.Chest or ZERO) + v3(breath * 1.6, sway * 2, 0)
	pose.Neck = v3(4 - breath, -(pose.Chest.Y * 0.8) + sin(now * 0.55) * 7, 0)
	pose.RArm = (pose.RArm or ZERO) + v3(breath * 2, 0, breath * 1.5)
	pose.LArm = (pose.LArm or ZERO) + v3(-breath * 2, 0, -breath * 1.5)
	pose.Move = (pose.Move or ZERO) + v3(0, breath * 0.035, 0)
	pose.Cape = v3(-6 - breath * 3, sway * 3, 0)
	if awakened then -- floats, open to the storm around it
		pose.Move += v3(0, 0.5 + sin(now * 1.7) * 0.16, 0)
		pose.Chest += v3(7, 0, 0)
		pose.RLeg, pose.LLeg = v3(-10, 0, 6), v3(14, 0, -5)
		pose.RKnee, pose.LKnee = v3(-22, 0, 0), v3(-46, 0, 0)
		pose.Cape = v3(-42 - breath * 8, sway * 6, 0)
	end
	return pose
end

-- phase: stride angle, 2 pi per two steps. effort: 0 stroll .. 1 run and beyond.
function Motion.run(class, phase, effort, awakened)
	local step, lift = sin(phase), cos(phase)
	local reach = 26 + 20 * effort
	local pose = {
		Move = v3(0, math.abs(lift) * 0.2 * effort - 0.12, 0),
		Body = v3(-3 * effort, 0, lift * 1.5),
		Chest = v3(-11 * effort, step * 9, -lift * 2),
		Neck = v3(9 * effort, -step * 7, 0),
		RLeg = v3(step * reach + 6, 0, 1), LLeg = v3(-step * reach + 6, 0, -1),
		-- the shin folds while its leg swings forward and stretches before landing
		RKnee = v3(-12 - math.max(0, lift) * 78 * effort, 0, 0), LKnee = v3(-12 - math.max(0, -lift) * 78 * effort, 0, 0),
		RArm = v3(-step * 38 * effort, 0, 10), LArm = v3(step * 38 * effort, 0, -10),
		RElbow = v3(58, 0, 0), LElbow = v3(58, 0, 0),
		Cape = v3(-38 * effort - 6 * lift, step * 6, 0),
	}
	for joint, turn in pairs(CARRY[class] or {}) do
		local swing = (joint == "RArm" and -step or joint == "LArm" and step or 0) * 9
		pose[joint] = turn + v3(swing, 0, 0)
	end
	if awakened then -- skims over the ground
		pose.Move += v3(0, 0.45, 0)
		pose.Body += v3(-12, 0, 0)
		pose.Neck += v3(10, 0, 0)
		pose.Cape += v3(-22, 0, 0)
	end
	return pose
end

function Motion.air(class, rising)
	local pose = table.clone(STANCE[class] or STANCE.Warrior)
	pose.Move = ZERO
	pose.Chest = v3(rising and -10 or 6, 0, 0)
	pose.RLeg, pose.LLeg = v3(rising and 34 or 12, 0, 3), v3(rising and -16 or -8, 0, -3)
	pose.RKnee, pose.LKnee = v3(rising and -70 or -30, 0, 0), v3(-34, 0, 0)
	pose.LArm = v3(rising and 40 or 70, 0, -46)
	pose.Cape = v3(rising and -12 or -76, 0, 0)
	return pose
end

---------------------------------------------------------------- actions
-- Each is a list of { time, pose, ease, stays }. "in" = accelerates into the pose (a hit),
-- "out" = brakes into it, nothing = both. Damage lands at about 0.16 s, that of a Skill at
-- its Contact (Warrior 0.36, Mage 0.52, Archer 0.47, Tank 0.3); a skill of many hits waits
-- in the pose that `stays`, or keeps turning there (SkillSpin).
local wide = { RLeg = v3(-30, 0, 9), LLeg = v3(34, 0, -7), RKnee = v3(-12, 0, 0), LKnee = v3(-42, 0, 0) }
local function with(base, extra)
	local pose = table.clone(base)
	for key, value in pairs(extra) do
		pose[key] = value
	end
	return pose
end

local ACTIONS = {
	Warrior = {
		Attack1 = { -- high right to low left
			{ 0.07, with(wide, { Chest = v3(12, -44, 0), Neck = v3(0, 32, 0), RArm = v3(168, 0, 22), RElbow = v3(38, 0, 0), RGrip = v3(0, 20, 20), LArm = v3(58, 0, -20), LElbow = v3(30, 0, 0) }), "out" },
			{ 0.17, with(wide, { Move = v3(0, -0.32, -0.5), Body = v3(-6, 12, 0), Chest = v3(-26, 46, 0), Neck = v3(18, -34, 0), RArm = v3(58, 0, -38), RElbow = v3(8, 0, 0), RGrip = v3(0, 28, -136), LArm = v3(-46, 0, -30), LElbow = v3(30, 0, 0) }), "in" },
			{ 0.3, with(wide, { Move = v3(0, -0.36, -0.55), Body = v3(-6, 16, 0), Chest = v3(-28, 56, 0), Neck = v3(18, -40, 0), RArm = v3(34, 0, -50), RElbow = v3(12, 0, 0), RGrip = v3(0, 28, -160), LArm = v3(-54, 0, -34), LElbow = v3(34, 0, 0) }), "out" },
		},
		Attack2 = { -- wide backhand with a full turn
			{ 0.06, with(wide, { Body = v3(0, 34, 0), Chest = v3(-8, 40, 0), Neck = v3(0, -50, 0), RArm = v3(78, 0, -58), RElbow = v3(24, 0, 0), RGrip = v3(0, 90, -120), LArm = v3(40, 0, -10), LElbow = v3(70, 0, 0) }), "out" },
			{ 0.17, with(wide, { Move = v3(0, -0.2, -0.45), Body = v3(0, -110, 0), Chest = v3(-6, -40, 0), Neck = v3(0, 40, 0), RArm = v3(84, 0, 46), RElbow = v3(4, 0, 0), RGrip = v3(0, 90, -140), LArm = v3(20, 0, -76), LElbow = v3(14, 0, 0) }), "in" },
			{ 0.32, with(wide, { Move = v3(0, -0.2, -0.45), Body = v3(0, -326, 0), Chest = v3(-6, -44, 0), Neck = v3(0, 30, 0), RArm = v3(76, 0, 62), RElbow = v3(6, 0, 0), RGrip = v3(0, 90, -140), LArm = v3(14, 0, -80), LElbow = v3(14, 0, 0) }), "out" },
			{ 0.42, with(wide, { Body = v3(0, -360, 0), Chest = v3(-4, -30, 0), RArm = v3(30, 0, 40), RElbow = v3(16, 0, 0), RGrip = v3(0, 80, -60) }) },
		},
		Attack3 = { -- leaping two-handed slam
			{ 0.09, { Move = v3(0, 1.7, -0.3), Body = v3(12, 0, 0), Chest = v3(24, 0, 0), Neck = v3(-14, 0, 0), RArm = v3(186, 0, -6), RElbow = v3(46, 0, 0), RGrip = v3(0, 0, 34), LArm = v3(182, 0, 10), LElbow = v3(50, 0, 0), RLeg = v3(-34, 0, 5), LLeg = v3(52, 0, -5), RKnee = v3(-70, 0, 0), LKnee = v3(-88, 0, 0), Cape = v3(-20, 0, 0) }, "out" },
			{ 0.19, { Move = v3(0, -0.62, -0.7), Body = v3(-10, 0, 0), Chest = v3(-46, 0, 0), Neck = v3(34, 0, 0), RArm = v3(62, 0, -12), RElbow = v3(6, 0, 0), RGrip = v3(0, 0, -126), LArm = v3(62, 0, 16), LElbow = v3(12, 0, 0), RLeg = v3(-24, 0, 12), LLeg = v3(62, 0, -8), RKnee = v3(-34, 0, 0), LKnee = v3(-66, 0, 0), Cape = v3(-96, 0, 0) }, "in" },
			{ 0.4, { Move = v3(0, -0.6, -0.7), Body = v3(-8, 0, 0), Chest = v3(-42, 0, 0), Neck = v3(30, 0, 0), RArm = v3(56, 0, -10), RElbow = v3(8, 0, 0), RGrip = v3(0, 0, -122), LArm = v3(56, 0, 14), LElbow = v3(14, 0, 0), RLeg = v3(-24, 0, 12), LLeg = v3(60, 0, -8), RKnee = v3(-34, 0, 0), LKnee = v3(-64, 0, 0), Cape = v3(-30, 0, 0) } },
		},
		SkillSlam = { -- high leap, then the blade goes into the ground
			{ 0.08, { Move = v3(0, -0.6, 0), Chest = v3(-24, -10, 0), RArm = v3(-30, 0, 30), RElbow = v3(20, 0, 0), RGrip = v3(0, 40, 130), LArm = v3(-34, 0, -24), RLeg = v3(40, 0, 6), LLeg = v3(40, 0, -6), RKnee = v3(-80, 0, 0), LKnee = v3(-80, 0, 0) }, "out" },
			{ 0.24, { Move = v3(0, 3.4, -0.4), Body = v3(14, 0, 0), Chest = v3(22, 0, 0), Neck = v3(-22, 0, 0), RArm = v3(188, 0, -6), RElbow = v3(40, 0, 0), RGrip = v3(0, 0, 40), LArm = v3(184, 0, 10), LElbow = v3(46, 0, 0), RLeg = v3(-40, 0, 5), LLeg = v3(60, 0, -5), RKnee = v3(-84, 0, 0), LKnee = v3(-100, 0, 0), Cape = v3(-60, 0, 0) }, "out" },
			{ 0.36, { Move = v3(0, -0.8, -0.8), Body = v3(-8, 0, 0), Chest = v3(-52, 0, 0), Neck = v3(40, 0, 0), RArm = v3(58, 0, -12), RElbow = v3(4, 0, 0), RGrip = v3(0, 0, -132), LArm = v3(58, 0, 16), LElbow = v3(10, 0, 0), RLeg = v3(-20, 0, 14), LLeg = v3(74, 0, -8), RKnee = v3(-50, 0, 0), LKnee = v3(-84, 0, 0), Cape = v3(-110, 0, 0) }, "in", true },
			{ 0.75, { Move = v3(0, -0.75, -0.8), Body = v3(-8, 0, 0), Chest = v3(-46, 0, 0), Neck = v3(36, 0, 0), RArm = v3(54, 0, -12), RElbow = v3(6, 0, 0), RGrip = v3(0, 0, -128), LArm = v3(54, 0, 16), LElbow = v3(12, 0, 0), RLeg = v3(-20, 0, 14), LLeg = v3(72, 0, -8), RKnee = v3(-50, 0, 0), LKnee = v3(-82, 0, 0), Cape = v3(-24, 0, 0) } },
		},
		SkillSpin = { -- winds up low, then turns around the blade held out flat
			{ 0.2, with(wide, { Move = v3(0, -0.5, 0), Body = v3(0, 58, 0), Chest = v3(-14, 46, 0), Neck = v3(4, -70, 0), RArm = v3(70, 0, -62), RElbow = v3(34, 0, 0), RGrip = v3(0, 90, -120), LArm = v3(56, 0, 6), LElbow = v3(80, 0, 0), Cape = v3(-20, 0, 0) }), "out" },
			{ 0.36, with(wide, { Move = v3(0, -0.55, 0), Body = v3(0, -120, 0), Chest = v3(-12, -34, 0), Neck = v3(6, 30, 0), RArm = v3(86, 0, 62), RElbow = v3(2, 0, 0), RGrip = v3(0, 90, -146), LArm = v3(30, 0, -84), LElbow = v3(10, 0, 0), RLeg = v3(-34, 0, 22), LLeg = v3(38, 0, -20), RKnee = v3(-30, 0, 0), LKnee = v3(-56, 0, 0), Cape = v3(-86, 0, 0) }), "in", true },
			{ 0.52, with(wide, { Move = v3(0, -0.5, 0), Body = v3(0, -345, 0), Chest = v3(-16, -48, 0), Neck = v3(8, 44, 0), RArm = v3(80, 0, 84), RElbow = v3(4, 0, 0), RGrip = v3(0, 90, -146), LArm = v3(24, 0, -84), LElbow = v3(12, 0, 0), RLeg = v3(-34, 0, 20), LLeg = v3(44, 0, -16), RKnee = v3(-26, 0, 0), LKnee = v3(-60, 0, 0), Cape = v3(-70, 0, 0) }), "out" },
			{ 0.74, with(wide, { Move = v3(0, -0.45, 0), Body = v3(0, -360, 0), Chest = v3(-16, -50, 0), Neck = v3(8, 46, 0), RArm = v3(72, 0, 84), RElbow = v3(8, 0, 0), RGrip = v3(0, 90, -140), LArm = v3(20, 0, -76), LElbow = v3(18, 0, 0), RLeg = v3(-32, 0, 18), LLeg = v3(42, 0, -16), RKnee = v3(-24, 0, 0), LKnee = v3(-56, 0, 0) }) },
		},
		SkillDash = { -- sword drawn back beside the hip, then a lunge that ends in one long thrust
			{ 0.2, { Move = v3(0, -0.95, 0.5), Body = v3(-10, 0, 0), Chest = v3(-26, -52, 0), Neck = v3(26, 46, 0), RArm = v3(-34, 0, 40), RElbow = v3(84, 0, 0), RGrip = v3(0, 0, -118), LArm = v3(82, 0, 22), LElbow = v3(24, 0, 0), RLeg = v3(-46, 0, 10), LLeg = v3(70, 0, -8), RKnee = v3(-34, 0, 0), LKnee = v3(-96, 0, 0), Cape = v3(-24, 0, 0) }, "out" },
			{ 0.3, { Move = v3(0, -0.6, -1.1), Body = v3(-30, 0, 0), Chest = v3(-18, 44, 0), Neck = v3(38, -36, 0), RArm = v3(142, 0, -4), RElbow = v3(0, 0, 0), RGrip = v3(0, 0, -178), LArm = v3(-56, 0, -40), LElbow = v3(8, 0, 0), RLeg = v3(-62, 0, 5), LLeg = v3(66, 0, -6), RKnee = v3(-6, 0, 0), LKnee = v3(-74, 0, 0), Cape = v3(-112, 0, 0) }, "in", true },
			{ 0.52, { Move = v3(0, -0.7, -1), Body = v3(-24, 0, 0), Chest = v3(-18, 46, 0), Neck = v3(32, -38, 0), RArm = v3(136, 0, -6), RElbow = v3(2, 0, 0), RGrip = v3(0, 0, -174), LArm = v3(-50, 0, -40), LElbow = v3(12, 0, 0), RLeg = v3(-58, 0, 6), LLeg = v3(70, 0, -6), RKnee = v3(-10, 0, 0), LKnee = v3(-82, 0, 0), Cape = v3(-100, 0, 0) } },
			{ 0.7, { Move = v3(0, -0.7, -0.6), Body = v3(-10, 0, 0), Chest = v3(-14, -40, 0), Neck = v3(16, 34, 0), RArm = v3(64, 0, 74), RElbow = v3(4, 0, 0), RGrip = v3(0, 40, -150), LArm = v3(-30, 0, -40), LElbow = v3(30, 0, 0), RLeg = v3(-40, 0, 10), LLeg = v3(64, 0, -8), RKnee = v3(-16, 0, 0), LKnee = v3(-80, 0, 0), Cape = v3(-50, 0, 0) }, "out" },
		},
		SkillCast = { -- the blade swings up and points ahead, the free hand holds the wrist
			{ 0.2, with(wide, { Move = v3(0, 0.2, 0.2), Chest = v3(18, -40, 0), Neck = v3(-6, 34, 0), RArm = v3(170, 0, 30), RElbow = v3(30, 0, 0), RGrip = v3(0, 0, -40), LArm = v3(60, 0, -40), LElbow = v3(40, 0, 0), Cape = v3(-20, 0, 0) }), "out" },
			{ 0.36, { Move = v3(0, -0.6, -0.5), Body = v3(-6, 0, 0), Chest = v3(-18, 32, 0), Neck = v3(14, -28, 0), RArm = v3(116, 0, -8), RElbow = v3(2, 0, 0), RGrip = v3(0, 0, -172), LArm = v3(106, 0, 34), LElbow = v3(26, 0, 0), RLeg = v3(-44, 0, 12), LLeg = v3(60, 0, -10), RKnee = v3(-8, 0, 0), LKnee = v3(-72, 0, 0), Cape = v3(-104, 0, 0) }, "in", true },
			{ 0.7, { Move = v3(0, -0.55, -0.4), Body = v3(-4, 0, 0), Chest = v3(-14, 28, 0), Neck = v3(12, -26, 0), RArm = v3(108, 0, -6), RElbow = v3(6, 0, 0), RGrip = v3(0, 0, -168), LArm = v3(100, 0, 32), LElbow = v3(30, 0, 0), RLeg = v3(-42, 0, 12), LLeg = v3(56, 0, -10), RKnee = v3(-8, 0, 0), LKnee = v3(-68, 0, 0), Cape = v3(-60, 0, 0) } },
		},
		SkillRaise = { -- crouch, then the blade stabs the sky
			{ 0.16, { Move = v3(0, -0.9, 0), Chest = v3(-32, -16, 0), Neck = v3(10, 8, 0), RArm = v3(24, 0, -30), RElbow = v3(60, 0, 0), RGrip = v3(0, 0, -150), LArm = v3(-20, 0, -40), LElbow = v3(40, 0, 0), RLeg = v3(44, 0, 10), LLeg = v3(48, 0, -10), RKnee = v3(-88, 0, 0), LKnee = v3(-90, 0, 0), Cape = v3(-10, 0, 0) }, "out" },
			{ 0.36, { Move = v3(0, 0.85, 0), Chest = v3(20, -14, 0), Neck = v3(-30, 8, 0), RArm = v3(180, 0, 6), RElbow = v3(0, 0, 0), RGrip = v3(0, 0, -176), LArm = v3(-26, 0, -66), LElbow = v3(16, 0, 0), RLeg = v3(-14, 0, 10), LLeg = v3(34, 0, -10), RKnee = v3(-10, 0, 0), LKnee = v3(-66, 0, 0), Cape = v3(-96, 0, 0) }, "in", true },
			{ 0.8, { Move = v3(0, 0.55, 0), Chest = v3(18, -12, 0), Neck = v3(-26, 8, 0), RArm = v3(176, 0, 8), RElbow = v3(2, 0, 0), RGrip = v3(0, 0, -174), LArm = v3(-22, 0, -60), LElbow = v3(20, 0, 0), RLeg = v3(-12, 0, 10), LLeg = v3(28, 0, -10), RKnee = v3(-10, 0, 0), LKnee = v3(-56, 0, 0), Cape = v3(-70, 0, 0) } },
		},
		Ultimate = { -- calls the titan's blade, then brings it down (1.2 s)
			{ 0.25, { Move = v3(0, 0.5, 0), Chest = v3(18, 0, 0), Neck = v3(-26, 0, 0), RArm = v3(176, 0, 8), RElbow = v3(4, 0, 0), RGrip = v3(0, 0, -132), LArm = v3(-30, 0, -44), LElbow = v3(20, 0, 0), RLeg = v3(-8, 0, 8), LLeg = v3(10, 0, -8), LKnee = v3(-20, 0, 0), Cape = v3(-70, 0, 0) }, "out" },
			{ 1.05, { Move = v3(0, 1.3, 0), Chest = v3(24, 0, 0), Neck = v3(-30, 0, 0), RArm = v3(184, 0, 4), RElbow = v3(4, 0, 0), RGrip = v3(0, 0, -126), LArm = v3(-36, 0, -50), LElbow = v3(20, 0, 0), RLeg = v3(-14, 0, 8), LLeg = v3(16, 0, -8), RKnee = v3(-20, 0, 0), LKnee = v3(-40, 0, 0), Cape = v3(-90, 0, 0) } },
			{ 1.2, { Move = v3(0, -0.7, -0.6), Body = v3(-8, 0, 0), Chest = v3(-44, 0, 0), Neck = v3(34, 0, 0), RArm = v3(60, 0, -8), RElbow = v3(4, 0, 0), RGrip = v3(0, 0, -132), LArm = v3(-40, 0, -30), LElbow = v3(20, 0, 0), RLeg = v3(-20, 0, 12), LLeg = v3(66, 0, -8), RKnee = v3(-44, 0, 0), LKnee = v3(-74, 0, 0), Cape = v3(-110, 0, 0) }, "in" },
			{ 2.1, { Move = v3(0, -0.65, -0.6), Body = v3(-8, 0, 0), Chest = v3(-40, 0, 0), Neck = v3(30, 0, 0), RArm = v3(56, 0, -8), RElbow = v3(6, 0, 0), RGrip = v3(0, 0, -128), LArm = v3(-34, 0, -28), LElbow = v3(24, 0, 0), RLeg = v3(-20, 0, 12), LLeg = v3(64, 0, -8), RKnee = v3(-44, 0, 0), LKnee = v3(-72, 0, 0), Cape = v3(-30, 0, 0) } },
		},
	},
	Mage = {
		Attack1 = { -- staff thrust
			{ 0.07, { Chest = v3(8, -34, 0), Neck = v3(0, 26, 0), RArm = v3(40, 0, 34), RElbow = v3(100, 0, 0), RGrip = v3(0, 0, -80), LArm = v3(70, 0, 10), LElbow = v3(20, 0, 0), RLeg = v3(-18, 0, 5), LLeg = v3(18, 0, -4) }, "out" },
			{ 0.17, { Move = v3(0, -0.1, -0.3), Chest = v3(-14, 34, 0), Neck = v3(8, -26, 0), RArm = v3(92, 0, -10), RElbow = v3(4, 0, 0), RGrip = v3(0, 0, -136), LArm = v3(-24, 0, -34), LElbow = v3(40, 0, 0), RLeg = v3(-28, 0, 6), LLeg = v3(28, 0, -4), LKnee = v3(-34, 0, 0) }, "in" },
			{ 0.36, { Move = v3(0, -0.1, -0.3), Chest = v3(-12, 30, 0), Neck = v3(8, -24, 0), RArm = v3(88, 0, -8), RElbow = v3(8, 0, 0), RGrip = v3(0, 0, -130), LArm = v3(-20, 0, -30), LElbow = v3(40, 0, 0), RLeg = v3(-26, 0, 6), LLeg = v3(26, 0, -4), LKnee = v3(-32, 0, 0) } },
		},
		Attack2 = { -- the free hand throws
			{ 0.07, { Chest = v3(6, 38, 0), Neck = v3(0, -30, 0), LArm = v3(30, 0, -50), LElbow = v3(110, 0, 0), RArm = v3(40, 0, 30), RElbow = v3(40, 0, 0), RGrip = v3(0, 0, -70), RLeg = v3(16, 0, 5), LLeg = v3(-16, 0, -4) }, "out" },
			{ 0.17, { Move = v3(0, 0, -0.3), Chest = v3(-14, -36, 0), Neck = v3(8, 28, 0), LArm = v3(98, 0, 14), LElbow = v3(2, 0, 0), RArm = v3(-14, 0, 50), RElbow = v3(50, 0, 0), RGrip = v3(0, 0, -20), RLeg = v3(28, 0, 5), LLeg = v3(-26, 0, -4), RKnee = v3(-30, 0, 0) }, "in" },
			{ 0.36, { Move = v3(0, 0, -0.3), Chest = v3(-12, -32, 0), Neck = v3(8, 26, 0), LArm = v3(94, 0, 12), LElbow = v3(6, 0, 0), RArm = v3(-12, 0, 48), RElbow = v3(50, 0, 0), RGrip = v3(0, 0, -20), RLeg = v3(26, 0, 5), LLeg = v3(-24, 0, -4), RKnee = v3(-28, 0, 0) } },
		},
		Attack3 = { -- both arms bring the magic down
			{ 0.09, { Move = v3(0, 0.8, 0), Chest = v3(20, 0, 0), Neck = v3(-14, 0, 0), RArm = v3(170, 0, 20), RElbow = v3(16, 0, 0), RGrip = v3(0, 0, -100), LArm = v3(170, 0, -20), LElbow = v3(16, 0, 0), RLeg = v3(-14, 0, 5), LLeg = v3(20, 0, -5), RKnee = v3(-34, 0, 0), LKnee = v3(-50, 0, 0) }, "out" },
			{ 0.19, { Move = v3(0, -0.15, -0.3), Chest = v3(-28, 0, 0), Neck = v3(20, 0, 0), RArm = v3(84, 0, 6), RElbow = v3(2, 0, 0), RGrip = v3(0, 0, -140), LArm = v3(84, 0, -6), LElbow = v3(2, 0, 0), RLeg = v3(-28, 0, 7), LLeg = v3(34, 0, -6), LKnee = v3(-40, 0, 0), Cape = v3(-80, 0, 0) }, "in" },
			{ 0.42, { Move = v3(0, -0.15, -0.3), Chest = v3(-24, 0, 0), Neck = v3(18, 0, 0), RArm = v3(80, 0, 6), RElbow = v3(6, 0, 0), RGrip = v3(0, 0, -134), LArm = v3(80, 0, -6), LElbow = v3(6, 0, 0), RLeg = v3(-28, 0, 7), LLeg = v3(32, 0, -6), LKnee = v3(-38, 0, 0) } },
		},
		SkillCast = { -- gathers the power overhead and hurls it
			{ 0.2, { Move = v3(0, 0.9, 0), Chest = v3(22, -10, 0), Neck = v3(-18, 6, 0), RArm = v3(168, 0, 16), RElbow = v3(20, 0, 0), RGrip = v3(0, 0, -96), LArm = v3(168, 0, -16), LElbow = v3(20, 0, 0), RLeg = v3(-16, 0, 5), LLeg = v3(24, 0, -5), RKnee = v3(-40, 0, 0), LKnee = v3(-60, 0, 0), Cape = v3(-50, 0, 0) }, "out" },
			{ 0.36, { Move = v3(0, -0.2, -0.5), Chest = v3(-32, 0, 0), Neck = v3(24, 0, 0), RArm = v3(94, 0, 0), RElbow = v3(0, 0, 0), RGrip = v3(0, 0, -146), LArm = v3(94, 0, 0), LElbow = v3(0, 0, 0), RLeg = v3(-34, 0, 8), LLeg = v3(42, 0, -6), LKnee = v3(-50, 0, 0), Cape = v3(-90, 0, 0) }, "in" },
			{ 0.52, { Move = v3(0, -0.2, -0.5), Chest = v3(-30, 0, 0), Neck = v3(23, 0, 0), RArm = v3(92, 0, 1), RElbow = v3(2, 0, 0), RGrip = v3(0, 0, -143), LArm = v3(92, 0, -1), LElbow = v3(2, 0, 0), RLeg = v3(-34, 0, 8), LLeg = v3(41, 0, -6), LKnee = v3(-49, 0, 0), Cape = v3(-60, 0, 0) }, nil, true },
			{ 0.75, { Move = v3(0, -0.2, -0.5), Chest = v3(-28, 0, 0), Neck = v3(22, 0, 0), RArm = v3(90, 0, 2), RElbow = v3(4, 0, 0), RGrip = v3(0, 0, -140), LArm = v3(90, 0, -2), LElbow = v3(4, 0, 0), RLeg = v3(-34, 0, 8), LLeg = v3(40, 0, -6), LKnee = v3(-48, 0, 0), Cape = v3(-20, 0, 0) } },
		},
		SkillRaise = { -- sweeps the staff up and floats, commanding the sky with both arms
			{ 0.18, { Move = v3(0, -0.5, 0), Chest = v3(-30, 18, 0), Neck = v3(8, -10, 0), RArm = v3(30, 0, 36), RElbow = v3(30, 0, 0), RGrip = v3(0, 0, -70), LArm = v3(26, 0, -30), LElbow = v3(50, 0, 0), RLeg = v3(30, 0, 6), LLeg = v3(34, 0, -6), RKnee = v3(-60, 0, 0), LKnee = v3(-66, 0, 0), Cape = v3(-10, 0, 0) }, "out" },
			{ 0.46, { Move = v3(0, 1.7, 0), Chest = v3(24, -14, 0), Neck = v3(-34, 10, 0), RArm = v3(174, 0, 14), RElbow = v3(2, 0, 0), RGrip = v3(0, 0, -96), LArm = v3(150, 0, -48), LElbow = v3(12, 0, 0), RLeg = v3(-14, 0, 5), LLeg = v3(30, 0, -5), RKnee = v3(-22, 0, 0), LKnee = v3(-72, 0, 0), Cape = v3(-92, 0, 0) }, "in" },
			{ 0.52, { Move = v3(0, 1.75, 0), Chest = v3(24, -14, 0), Neck = v3(-34, 10, 0), RArm = v3(176, 0, 14), RElbow = v3(0, 0, 0), RGrip = v3(0, 0, -96), LArm = v3(152, 0, -48), LElbow = v3(10, 0, 0), RLeg = v3(-14, 0, 5), LLeg = v3(30, 0, -5), RKnee = v3(-22, 0, 0), LKnee = v3(-72, 0, 0), Cape = v3(-90, 0, 0) }, nil, true },
			{ 0.66, { Move = v3(0, 1.2, -0.3), Chest = v3(-14, 10, 0), Neck = v3(8, -8, 0), RArm = v3(112, 0, 4), RElbow = v3(6, 0, 0), RGrip = v3(0, 0, -124), LArm = v3(84, 0, -40), LElbow = v3(20, 0, 0), RLeg = v3(-22, 0, 5), LLeg = v3(28, 0, -5), RKnee = v3(-20, 0, 0), LKnee = v3(-60, 0, 0), Cape = v3(-70, 0, 0) }, "out" },
			{ 0.86, { Move = v3(0, 0.7, -0.3), Chest = v3(-12, 8, 0), Neck = v3(8, -6, 0), RArm = v3(104, 0, 6), RElbow = v3(10, 0, 0), RGrip = v3(0, 0, -118), LArm = v3(76, 0, -36), LElbow = v3(26, 0, 0), RLeg = v3(-20, 0, 5), LLeg = v3(24, 0, -5), RKnee = v3(-16, 0, 0), LKnee = v3(-50, 0, 0), Cape = v3(-50, 0, 0) } },
		},
		Ultimate = { -- floats with open arms, then crushes the void between both hands (1 s)
			{ 0.4, { Move = v3(0, 2.4, 0), Chest = v3(18, 0, 0), Neck = v3(-10, 0, 0), RArm = v3(100, 0, 76), RElbow = v3(18, 0, 0), RGrip = v3(0, 0, -80), LArm = v3(100, 0, -76), LElbow = v3(18, 0, 0), RLeg = v3(-10, 0, 5), LLeg = v3(20, 0, -5), RKnee = v3(-26, 0, 0), LKnee = v3(-60, 0, 0), Cape = v3(-76, 0, 0) }, "out" },
			{ 1, { Move = v3(0, 2.7, 0), Chest = v3(-10, 0, 0), Neck = v3(8, 0, 0), RArm = v3(92, 0, -8), RElbow = v3(26, 0, 0), RGrip = v3(0, 0, -100), LArm = v3(92, 0, 8), LElbow = v3(26, 0, 0), RLeg = v3(-14, 0, 5), LLeg = v3(24, 0, -5), RKnee = v3(-36, 0, 0), LKnee = v3(-70, 0, 0), Cape = v3(-96, 0, 0) }, "in" },
			{ 2.8, { Move = v3(0, 2.5, 0), Chest = v3(-6, 0, 0), Neck = v3(6, 0, 0), RArm = v3(98, 0, 4), RElbow = v3(16, 0, 0), RGrip = v3(0, 0, -100), LArm = v3(98, 0, -4), LElbow = v3(16, 0, 0), RLeg = v3(-14, 0, 5), LLeg = v3(24, 0, -5), RKnee = v3(-36, 0, 0), LKnee = v3(-70, 0, 0), Cape = v3(-80, 0, 0) } },
		},
	},
	Tank = {
		Attack1 = { -- hammer from high right
			{ 0.08, with(wide, { Chest = v3(12, -40, 0), Neck = v3(0, 30, 0), RArm = v3(158, 0, 26), RElbow = v3(46, 0, 0), RGrip = v3(0, 0, 20), LArm = v3(52, 0, -8), LElbow = v3(66, 0, 0), LGrip = v3(0, 0, -104) }), "out" },
			{ 0.18, with(wide, { Move = v3(0, -0.3, -0.45), Chest = v3(-26, 38, 0), Neck = v3(18, -28, 0), RArm = v3(62, 0, -28), RElbow = v3(6, 0, 0), RGrip = v3(0, 0, -124), LArm = v3(10, 0, -40), LElbow = v3(60, 0, 0), LGrip = v3(0, 0, -60) }), "in" },
			{ 0.38, with(wide, { Move = v3(0, -0.3, -0.45), Chest = v3(-24, 42, 0), Neck = v3(18, -30, 0), RArm = v3(48, 0, -34), RElbow = v3(10, 0, 0), RGrip = v3(0, 0, -130), LArm = v3(8, 0, -40), LElbow = v3(60, 0, 0), LGrip = v3(0, 0, -60) }) },
		},
		Attack2 = { -- shield bash
			{ 0.07, with(wide, { Chest = v3(4, 40, 0), Neck = v3(0, -30, 0), LArm = v3(20, 0, -34), LElbow = v3(96, 0, 0), LGrip = v3(0, 0, -116), RArm = v3(-20, 0, 34), RElbow = v3(30, 0, 0), RGrip = v3(0, 0, 110) }), "out" },
			{ 0.17, { Move = v3(0, -0.15, -1.1), Body = v3(-8, 0, 0), Chest = v3(-16, -40, 0), Neck = v3(10, 32, 0), LArm = v3(90, 0, 6), LElbow = v3(12, 0, 0), LGrip = v3(0, 0, -102), RArm = v3(-40, 0, 40), RElbow = v3(40, 0, 0), RGrip = v3(0, 0, 100), RLeg = v3(44, 0, 6), LLeg = v3(-36, 0, -7), RKnee = v3(-48, 0, 0), LKnee = v3(-10, 0, 0), Cape = v3(-80, 0, 0) }, "in" },
			{ 0.36, { Move = v3(0, -0.15, -1), Body = v3(-6, 0, 0), Chest = v3(-14, -36, 0), Neck = v3(8, 30, 0), LArm = v3(86, 0, 4), LElbow = v3(16, 0, 0), LGrip = v3(0, 0, -102), RArm = v3(-36, 0, 38), RElbow = v3(40, 0, 0), RGrip = v3(0, 0, 100), RLeg = v3(42, 0, 6), LLeg = v3(-34, 0, -7), RKnee = v3(-46, 0, 0), LKnee = v3(-10, 0, 0) } },
		},
		Attack3 = { -- both arms, ground slam
			{ 0.1, { Move = v3(0, 0.9, -0.2), Chest = v3(24, 0, 0), Neck = v3(-14, 0, 0), RArm = v3(182, 0, 6), RElbow = v3(40, 0, 0), RGrip = v3(0, 0, 30), LArm = v3(150, 0, -10), LElbow = v3(40, 0, 0), LGrip = v3(0, 0, -90), RLeg = v3(-28, 0, 8), LLeg = v3(40, 0, -8), RKnee = v3(-50, 0, 0), LKnee = v3(-70, 0, 0) }, "out" },
			{ 0.2, { Move = v3(0, -0.6, -0.6), Body = v3(-8, 0, 0), Chest = v3(-44, 0, 0), Neck = v3(34, 0, 0), RArm = v3(60, 0, -8), RElbow = v3(4, 0, 0), RGrip = v3(0, 0, -118), LArm = v3(40, 0, -30), LElbow = v3(40, 0, 0), LGrip = v3(0, 0, -70), RLeg = v3(-24, 0, 14), LLeg = v3(60, 0, -12), RKnee = v3(-34, 0, 0), LKnee = v3(-64, 0, 0), Cape = v3(-90, 0, 0) }, "in" },
			{ 0.44, { Move = v3(0, -0.58, -0.6), Body = v3(-8, 0, 0), Chest = v3(-40, 0, 0), Neck = v3(30, 0, 0), RArm = v3(56, 0, -8), RElbow = v3(6, 0, 0), RGrip = v3(0, 0, -114), LArm = v3(38, 0, -30), LElbow = v3(40, 0, 0), LGrip = v3(0, 0, -70), RLeg = v3(-24, 0, 14), LLeg = v3(58, 0, -12), RKnee = v3(-34, 0, 0), LKnee = v3(-62, 0, 0) } },
		},
		SkillRaise = { -- plants the shield
			{ 0.18, { Move = v3(0, 0.4, 0), Chest = v3(14, 24, 0), Neck = v3(0, -20, 0), LArm = v3(140, 0, -16), LElbow = v3(30, 0, 0), LGrip = v3(0, 0, -80), RArm = v3(-30, 0, 40), RElbow = v3(30, 0, 0), RGrip = v3(0, 0, 110), RLeg = v3(-14, 0, 8), LLeg = v3(36, 0, -8), LKnee = v3(-60, 0, 0) }, "out" },
			{ 0.3, { Move = v3(0, -0.7, -0.3), Body = v3(-4, 0, 0), Chest = v3(-14, -10, 0), Neck = v3(8, 8, 0), LArm = v3(66, 0, 12), LElbow = v3(24, 0, 0), LGrip = v3(0, 0, -90), RArm = v3(-34, 0, 44), RElbow = v3(50, 0, 0), RGrip = v3(0, 0, 96), RLeg = v3(-34, 0, 16), LLeg = v3(66, 0, -14), RKnee = v3(-34, 0, 0), LKnee = v3(-80, 0, 0), Cape = v3(-80, 0, 0) }, "in", true },
			{ 0.95, { Move = v3(0, -0.68, -0.3), Body = v3(-4, 0, 0), Chest = v3(-12, -10, 0), Neck = v3(8, 8, 0), LArm = v3(64, 0, 12), LElbow = v3(26, 0, 0), LGrip = v3(0, 0, -90), RArm = v3(-32, 0, 44), RElbow = v3(50, 0, 0), RGrip = v3(0, 0, 96), RLeg = v3(-34, 0, 16), LLeg = v3(64, 0, -14), RKnee = v3(-34, 0, 0), LKnee = v3(-78, 0, 0) } },
		},
		SkillSlam = { -- jumps with the hammer over the head and drives it into the floor
			{ 0.15, { Move = v3(0, 2.1, -0.2), Body = v3(10, 0, 0), Chest = v3(26, -8, 0), Neck = v3(-22, 6, 0), RArm = v3(186, 0, 4), RElbow = v3(44, 0, 0), RGrip = v3(0, 0, 34), LArm = v3(158, 0, -14), LElbow = v3(40, 0, 0), LGrip = v3(0, 0, -90), RLeg = v3(-36, 0, 10), LLeg = v3(58, 0, -10), RKnee = v3(-72, 0, 0), LKnee = v3(-92, 0, 0), Cape = v3(-40, 0, 0) }, "out" },
			{ 0.3, { Move = v3(0, -0.8, -0.7), Body = v3(-8, 0, 0), Chest = v3(-52, 0, 0), Neck = v3(40, 0, 0), RArm = v3(62, 0, -10), RElbow = v3(2, 0, 0), RGrip = v3(0, 0, -122), LArm = v3(30, 0, -48), LElbow = v3(40, 0, 0), LGrip = v3(0, 0, -70), RLeg = v3(-24, 0, 18), LLeg = v3(72, 0, -14), RKnee = v3(-46, 0, 0), LKnee = v3(-80, 0, 0), Cape = v3(-110, 0, 0) }, "in", true },
			{ 0.72, { Move = v3(0, -0.75, -0.7), Body = v3(-8, 0, 0), Chest = v3(-46, 0, 0), Neck = v3(36, 0, 0), RArm = v3(58, 0, -10), RElbow = v3(4, 0, 0), RGrip = v3(0, 0, -118), LArm = v3(28, 0, -46), LElbow = v3(42, 0, 0), LGrip = v3(0, 0, -70), RLeg = v3(-24, 0, 18), LLeg = v3(70, 0, -14), RKnee = v3(-46, 0, 0), LKnee = v3(-78, 0, 0), Cape = v3(-26, 0, 0) } },
		},
		SkillSpin = { -- hammer at arm's length, the shield flies out on the other side
			{ 0.16, with(wide, { Move = v3(0, -0.5, 0), Body = v3(0, 50, 0), Chest = v3(-10, 40, 0), Neck = v3(4, -60, 0), RArm = v3(66, 0, -56), RElbow = v3(34, 0, 0), RGrip = v3(0, 90, -110), LArm = v3(40, 0, -20), LElbow = v3(70, 0, 0), LGrip = v3(0, 0, -90) }), "out" },
			{ 0.3, with(wide, { Move = v3(0, -0.55, 0), Body = v3(0, -110, 0), Chest = v3(-8, -26, 0), Neck = v3(6, 24, 0), RArm = v3(88, 0, 70), RElbow = v3(0, 0, 0), RGrip = v3(0, 90, -146), LArm = v3(82, 0, -76), LElbow = v3(12, 0, 0), LGrip = v3(0, 0, -90), RLeg = v3(-26, 0, 24), LLeg = v3(30, 0, -24), RKnee = v3(-30, 0, 0), LKnee = v3(-48, 0, 0), Cape = v3(-90, 0, 0) }), "in", true },
			{ 0.46, with(wide, { Move = v3(0, -0.5, 0), Body = v3(0, -345, 0), Chest = v3(-14, -40, 0), Neck = v3(8, 36, 0), RArm = v3(80, 0, 86), RElbow = v3(2, 0, 0), RGrip = v3(0, 90, -146), LArm = v3(60, 0, -70), LElbow = v3(20, 0, 0), LGrip = v3(0, 0, -90), RLeg = v3(-28, 0, 20), LLeg = v3(36, 0, -20), RKnee = v3(-26, 0, 0), LKnee = v3(-52, 0, 0), Cape = v3(-66, 0, 0) }), "out" },
			{ 0.66, with(wide, { Move = v3(0, -0.45, 0), Body = v3(0, -360, 0), Chest = v3(-14, -40, 0), Neck = v3(8, 36, 0), RArm = v3(70, 0, 84), RElbow = v3(8, 0, 0), RGrip = v3(0, 90, -140), LArm = v3(50, 0, -56), LElbow = v3(34, 0, 0), LGrip = v3(0, 0, -86) }) },
		},
		SkillDash = { -- shield in front of the face, shoulder first, like a battering ram
			{ 0.15, { Move = v3(0, -0.8, 0.5), Body = v3(-8, 0, 0), Chest = v3(-22, 34, 0), Neck = v3(18, -28, 0), LArm = v3(40, 0, -20), LElbow = v3(100, 0, 0), LGrip = v3(0, 0, -120), RArm = v3(-30, 0, 44), RElbow = v3(40, 0, 0), RGrip = v3(0, 0, 100), RLeg = v3(56, 0, 9), LLeg = v3(-40, 0, -10), RKnee = v3(-92, 0, 0), LKnee = v3(-32, 0, 0), Cape = v3(-20, 0, 0) }, "out" },
			{ 0.24, { Move = v3(0, -0.55, -1.1), Body = v3(-30, 0, 0), Chest = v3(-14, -38, 0), Neck = v3(34, 32, 0), LArm = v3(126, 0, 12), LElbow = v3(14, 0, 0), LGrip = v3(0, 0, -106), RArm = v3(-60, 0, 36), RElbow = v3(30, 0, 0), RGrip = v3(0, 0, 90), RLeg = v3(66, 0, 7), LLeg = v3(-58, 0, -7), RKnee = v3(-70, 0, 0), LKnee = v3(-6, 0, 0), Cape = v3(-114, 0, 0) }, "in", true },
			{ 0.46, { Move = v3(0, -0.6, -1), Body = v3(-24, 0, 0), Chest = v3(-14, -36, 0), Neck = v3(28, 30, 0), LArm = v3(120, 0, 10), LElbow = v3(14, 0, 0), LGrip = v3(0, 0, -106), RArm = v3(-54, 0, 38), RElbow = v3(34, 0, 0), RGrip = v3(0, 0, 92), RLeg = v3(68, 0, 7), LLeg = v3(-54, 0, -7), RKnee = v3(-78, 0, 0), LKnee = v3(-8, 0, 0), Cape = v3(-90, 0, 0) } },
			{ 0.64, { Move = v3(0, -0.5, -0.6), Body = v3(-6, 0, 0), Chest = v3(-10, -44, 0), Neck = v3(10, 36, 0), LArm = v3(78, 0, -50), LElbow = v3(6, 0, 0), LGrip = v3(0, 0, -100), RArm = v3(-30, 0, 44), RElbow = v3(40, 0, 0), RGrip = v3(0, 0, 100), RLeg = v3(56, 0, 9), LLeg = v3(-36, 0, -10), RKnee = v3(-70, 0, 0), LKnee = v3(-14, 0, 0), Cape = v3(-40, 0, 0) }, "out" },
		},
		Ultimate = { -- roar, then the first stomp (0.6 s)
			{ 0.32, { Move = v3(0, 0.7, 0), Chest = v3(26, 0, 0), Neck = v3(-24, 0, 0), RArm = v3(120, 0, 60), RElbow = v3(60, 0, 0), RGrip = v3(0, 0, 0), LArm = v3(120, 0, -60), LElbow = v3(60, 0, 0), LGrip = v3(0, 0, -90), RLeg = v3(84, 0, 10), RKnee = v3(-96, 0, 0), LLeg = v3(-6, 0, -8), Cape = v3(-40, 0, 0) }, "out" },
			{ 0.6, { Move = v3(0, -0.6, 0), Chest = v3(-24, 0, 0), Neck = v3(22, 0, 0), RArm = v3(30, 0, 60), RElbow = v3(70, 0, 0), RGrip = v3(0, 0, 10), LArm = v3(30, 0, -60), LElbow = v3(70, 0, 0), LGrip = v3(0, 0, -90), RLeg = v3(46, 0, 18), RKnee = v3(-66, 0, 0), LLeg = v3(-22, 0, -18), LKnee = v3(-30, 0, 0), Cape = v3(-90, 0, 0) }, "in" },
			{ 1.1, { Move = v3(0, -0.5, 0), Chest = v3(-16, 0, 0), Neck = v3(16, 0, 0), RArm = v3(26, 0, 54), RElbow = v3(74, 0, 0), RGrip = v3(0, 0, 10), LArm = v3(26, 0, -54), LElbow = v3(74, 0, 0), LGrip = v3(0, 0, -90), RLeg = v3(42, 0, 18), RKnee = v3(-60, 0, 0), LLeg = v3(-22, 0, -18), LKnee = v3(-30, 0, 0) } },
		},
	},
	Archer = {},
}
-- The archer always draws the same way: turned sideways, bow arm straight, elbow high.
local function shot(tilt, hop, hold, stay)
	local draw = { Move = v3(0, hop, 0), Body = v3(0, -46, 0), Chest = v3(tilt * 0.4, -30, 0), Neck = v3(tilt > 60 and -26 or 0, 70, 0), LArm = v3(88 + tilt, 0, -58), LElbow = v3(2, 0, 0), LGrip = v3(0, 0, -90), RArm = v3(84 + tilt, 0, 66), RElbow = v3(128, 0, 0), RLeg = v3(-16, 0, 14), LLeg = v3(18, 0, -14), RKnee = v3(hop > 0 and -60 or -10, 0, 0), LKnee = v3(hop > 0 and -40 or -20, 0, 0) }
	local loose = with(draw, { Chest = v3(tilt * 0.4 + 4, -40, 0), Neck = v3(tilt > 60 and -26 or 0, 78, 0), RArm = v3(50 + tilt, 0, 104), RElbow = v3(40, 0, 0), Cape = v3(-60, 0, 0) })
	return { { hold * 0.7, draw, "out" }, { hold, draw }, { hold + 0.05, loose, "out", stay }, { hold + 0.2, loose } }
end
ACTIONS.Archer.Attack1, ACTIONS.Archer.Attack2, ACTIONS.Archer.Attack3 = shot(0, 0, 0.13), shot(8, 0, 0.13), shot(-8, 1.3, 0.15)
ACTIONS.Archer.Ultimate = shot(58, 0.4, 0.7)
-- The skills leave the bow 0.15 s before they land at 0.47 s.
ACTIONS.Archer.SkillShoot, ACTIONS.Archer.SkillRaise = shot(12, 0.9, 0.32, true), shot(66, 0.5, 0.32, true)

-- No skill of the table needs these today: the nearest move of the class stands in.
for class, moves in pairs({
	Warrior = { SkillShoot = "SkillCast" },
	Mage = { SkillSlam = "SkillCast", SkillSpin = "SkillRaise", SkillDash = "SkillCast", SkillShoot = "SkillCast" },
	Archer = { SkillSlam = "SkillShoot", SkillSpin = "SkillShoot", SkillDash = "SkillShoot", SkillCast = "SkillShoot" },
	Tank = { SkillCast = "SkillRaise", SkillShoot = "SkillRaise" },
}) do
	for move, standIn in pairs(moves) do
		ACTIONS[class][move] = ACTIONS[class][standIn]
	end
end

-- The same transformation for everyone: curl up, hold the power in, burst open at 1.3 s.
local AWAKEN = {
	{ 0.3, { Move = v3(0, -0.75, 0), Chest = v3(-46, 0, 0), Neck = v3(-10, 0, 0), RArm = v3(54, 0, -26), RElbow = v3(96, 0, 0), RGrip = v3(0, 0, -60), LArm = v3(54, 0, 26), LElbow = v3(96, 0, 0), LGrip = v3(0, 0, -60), RLeg = v3(46, 0, 12), LLeg = v3(46, 0, -12), RKnee = v3(-86, 0, 0), LKnee = v3(-86, 0, 0) }, "out" },
	{ 1.22, { Move = v3(0, -0.95, 0), Chest = v3(-54, 0, 0), Neck = v3(-14, 0, 0), RArm = v3(60, 0, -32), RElbow = v3(104, 0, 0), RGrip = v3(0, 0, -60), LArm = v3(60, 0, 32), LElbow = v3(104, 0, 0), LGrip = v3(0, 0, -60), RLeg = v3(52, 0, 12), LLeg = v3(52, 0, -12), RKnee = v3(-94, 0, 0), LKnee = v3(-94, 0, 0) } },
	{ 1.36, { Move = v3(0, 1.5, 0), Chest = v3(30, 0, 0), Neck = v3(-34, 0, 0), RArm = v3(24, 0, 78), RElbow = v3(26, 0, 0), RGrip = v3(0, 40, -50), LArm = v3(24, 0, -78), LElbow = v3(26, 0, 0), LGrip = v3(0, 0, -60), RLeg = v3(-14, 0, 14), LLeg = v3(6, 0, -14), RKnee = v3(-14, 0, 0), LKnee = v3(-30, 0, 0), Cape = v3(-90, 0, 0) }, "out" },
	{ 2.3, { Move = v3(0, 1.3, 0), Chest = v3(24, 0, 0), Neck = v3(-26, 0, 0), RArm = v3(20, 0, 70), RElbow = v3(30, 0, 0), RGrip = v3(0, 40, -50), LArm = v3(20, 0, -70), LElbow = v3(30, 0, 0), LGrip = v3(0, 0, -60), RLeg = v3(-14, 0, 12), LLeg = v3(8, 0, -12), RKnee = v3(-18, 0, 0), LKnee = v3(-36, 0, 0), Cape = v3(-70, 0, 0) } },
}

local EASE = {
	["in"] = function(k)
		return k * k * k
	end,
	out = function(k)
		return 1 - (1 - k) ^ 3
	end,
}
local function smooth(k)
	return k * k * (3 - 2 * k)
end
local RECOVER = 0.22

function Motion.blend(from, to, k)
	if k <= 0 then
		return from
	elseif k >= 1 then
		return to
	end
	local pose = {}
	for joint, turn in pairs(from) do
		pose[joint] = turn:Lerp(to[joint] or ZERO, k)
	end
	for joint, turn in pairs(to) do
		if not from[joint] then
			pose[joint] = turn * k
		end
	end
	return pose
end

-- How long the body holds or spins after the first hit of a skill, and the seconds of one
-- turn: the last two arguments of Motion.act. A shield or an aura frees the arms at once.
local LONGEST = 2.2
function Motion.hold(skill)
	if not skill or not skill.Ticks or skill.Kind == "Ward" then
		return 0, nil
	end
	local lap = skill.Move == "Spin" and skill.Interval or nil
	local seconds = (skill.Ticks - 1) * skill.Interval
	return lap and seconds or math.min(seconds, LONGEST), lap
end

-- Pose of an action t seconds in, laid over `base` (what the legs were doing).
-- nil when it is over. `hold` and `lap` come from Motion.hold.
function Motion.act(class, action, t, base, hold, lap)
	local keys = action == "Awaken" and AWAKEN or ACTIONS[class] and ACTIONS[class][action]
	if not keys then
		return nil
	end
	local before, start = base, 0
	for _, key in ipairs(keys) do
		if t < key[1] then
			local k = (t - start) / (key[1] - start)
			return Motion.blend(before, key[2], (EASE[key[3]] or smooth)(k))
		end
		before, start = key[2], key[1]
		if key[4] and hold and hold > 0 then
			local stayed = t - start
			if stayed < hold then
				local pose = table.clone(before)
				if lap then
					pose.Body = pose.Body - v3(0, 360 * (stayed / lap % 1), 0)
				else -- the strain of a long skill: trembles, the cape keeps flying
					pose.Chest = (pose.Chest or ZERO) + v3(sin(t * 52) * 1.4, sin(t * 9) * 3, 0)
					pose.Cape = (pose.Cape or ZERO) + v3(sin(t * 15) * 12, sin(t * 11) * 6, 0)
				end
				return pose
			end
			t -= hold
		end
	end
	if t < start + RECOVER then
		local rest = before
		if rest.Body and math.abs(rest.Body.Y) > 300 then -- a full turn ends where it began
			rest = with(rest, { Body = rest.Body + v3(0, 360, 0) })
		end
		return Motion.blend(rest, base, smooth((t - start) / RECOVER))
	end
	return nil
end

-- Pose for pictures: weapon up, facing the camera.
local PORTRAIT = {
	Warrior = { Chest = v3(2, 12, 0), Neck = v3(2, -9, 0), RArm = v3(12, 0, 62), RElbow = v3(18, 0, 0), RGrip = v3(0, 62, -30), LArm = v3(-8, 0, -30), LElbow = v3(58, 0, 0), RLeg = v3(-6, 0, 11), LLeg = v3(10, 0, -9), LKnee = v3(-14, 0, 0), Cape = v3(-26, 0, 0) },
	Mage = { Chest = v3(2, 12, 0), Neck = v3(2, -10, 0), RArm = v3(30, 0, 34), RElbow = v3(40, 0, 0), RGrip = v3(0, -30, -62), LArm = v3(40, 0, -30), LElbow = v3(84, 0, 0), RLeg = v3(-4, 0, 6), LLeg = v3(8, 0, -6), LKnee = v3(-16, 0, 0), Cape = v3(-24, 0, 0) },
	Archer = { Chest = v3(2, -16, 0), Neck = v3(2, 14, 0), LArm = v3(12, 0, -56), LElbow = v3(20, 0, 0), LGrip = v3(0, -60, -30), RArm = v3(-10, 0, 30), RElbow = v3(74, 0, 0), RLeg = v3(8, 0, 7), LLeg = v3(-6, 0, -9), RKnee = v3(-16, 0, 0), Cape = v3(-24, 0, 0) },
	Tank = { Chest = v3(2, 10, 0), Neck = v3(2, -8, 0), RArm = v3(10, 0, 40), RElbow = v3(40, 0, 0), RGrip = v3(0, 0, -20), LArm = v3(30, 0, -34), LElbow = v3(44, 0, 0), LGrip = v3(0, 0, -70), RLeg = v3(-6, 0, 13), LLeg = v3(8, 0, -13), LKnee = v3(-10, 0, 0), Cape = v3(-20, 0, 0) },
}
function Motion.portrait(class)
	return PORTRAIT[class] or PORTRAIT.Warrior
end

---------------------------------------------------------------- applying
function Motion.motors(look)
	local motors = {}
	for _, object in ipairs(look:GetDescendants()) do
		if object:IsA("Motor6D") then
			motors[object.Name] = object
		end
	end
	return motors
end

local function turn(degrees)
	return CFrame.fromEulerAnglesYXZ(rad(degrees.X), rad(degrees.Y), rad(degrees.Z))
end

-- `scale` = height of the hero / 6.5, for offsets.
function Motion.apply(motors, pose, scale)
	local hips = motors.Root and motors.Root.C0.Position
	if not hips then
		return
	end
	local body = CFrame.new((pose.Move or ZERO) * scale) * turn(pose.Body or ZERO)
	for joint, name in pairs(JOINTS) do
		local motor = motors[name]
		if motor then
			local rotation = pose[joint] and turn(pose[joint]) or CFrame.identity
			if joint == "Chest" then
				rotation = body * rotation
			elseif joint == "RLeg" or joint == "LLeg" then -- carried by the body, but jointed to the base
				local arm = CFrame.new(motor.C0.Position - hips)
				rotation = arm:Inverse() * body * arm * rotation
			elseif pose[joint] and (joint == "RGrip" or joint == "LGrip") then -- raise first, then roll
				rotation = CFrame.Angles(0, 0, rad(pose[joint].Z)) * CFrame.Angles(0, rad(pose[joint].Y), 0)
			end
			motor.Transform = rotation
		end
	end
end

-- Moves the parts of a still model (viewports have no physics) into a pose.
function Motion.freeze(look, pose, scale)
	local motors = Motion.motors(look)
	Motion.apply(motors, pose, scale)
	local children = {}
	for _, joint in ipairs(look:GetDescendants()) do
		if joint:IsA("JointInstance") and joint.Part0 and joint.Part1 then
			children[joint.Part0] = children[joint.Part0] or {}
			table.insert(children[joint.Part0], joint)
		end
	end
	local function visit(part)
		for _, joint in ipairs(children[part] or {}) do
			local move = joint:IsA("Motor6D") and joint.Transform or CFrame.identity
			joint.Part1.CFrame = part.CFrame * joint.C0 * move * joint.C1:Inverse()
			visit(joint.Part1)
		end
	end
	visit(look.Base)
end

return Motion
