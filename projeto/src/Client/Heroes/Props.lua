-- What the townsfolk carry. Each piece hangs from `holder` (a limb or palm of the look) at
-- the frame `at`, on the joint RightGrip or LeftGrip, so the poses of Heroes/Motion turn it
-- with RGrip and LGrip. In the hands +Y points forward when the arm hangs down.

local T = require(script.Parent:WaitForChild("Tailor"))

local v3, v2, rad = Vector3.new, Vector2.new, math.rad
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)

local HELD = CFrame.fromMatrix(Vector3.zero, v3(0, -1, 0), v3(0, 0, -1), v3(1, 0, 0))

local Props = {}

Props.Brasa = {
	RightGrip = { holder = "RightPalm", at = HELD, draw = function(solid, glow, c)
		local iron, lit, night = c.main, c.light, c.dark
		T.rod(solid, { v3(0, -0.75, 0), v3(0, 1.7, 0) }, { { 0, 0.02, c.trim }, { 0, 0.17, c.trim }, { 0.08, 0.17, c.trim }, { 0.08, 0.11, c.leather }, { 0.5, 0.11, c.leather }, { 0.5, 0.14, c.trim }, { 0.54, 0.14, c.trim }, { 0.54, 0.1, T.dark(c.leather, 0.3) }, { 1, 0.1, T.dark(c.leather, 0.3) } }, 8)
		-- head: a waisted block of iron, its striking face white-hot. X = the way it strikes
		solid:at(CFrame.new(0, 1.82, 0) * CFrame.Angles(0, 0, rad(-90)), function()
			local function ring(y, size, color)
				return { y = y, w = size, d = size * 0.94, r = 0.16, color = color }
			end
			solid:loft({
				ring(-0.86, 0.6, night), ring(-0.8, 0.78, lit), ring(-0.56, 0.82, iron), ring(-0.5, 0.64, night), ring(0.46, 0.64, iron), ring(0.5, 0.94, c.trim), ring(0.62, 0.94, c.trim), ring(0.63, 0.86, iron), ring(0.92, 0.9, lit),
			}, { segments = 12 })
			glow:at(CFrame.new(0, 1.82, 0) * CFrame.Angles(0, 0, rad(-90)), function()
				glow:loft({ ring(0.93, 0.84, c.glow), ring(1.0, 0.74, c.glowLight) }, { segments = 12, bottom = false })
			end)
		end)
		for _, turn in ipairs({ 0, 180 }) do
			glow:at(CFrame.new(-0.02, 1.82, 0) * CFrame.Angles(0, rad(turn), 0) * CFrame.new(0, 0, 0.31), function()
				glow:plate(T.star(4, 0.24, 0.1), { thick = 0.05, bevel = 0.02, oneSided = true, face = c.glowLight, edge = c.glow })
			end)
		end
	end },
}

-- Open ledger lying on her left hand, and a long white quill.
Props.Iris = {
	LeftGrip = { holder = "LeftPalm", at = HELD * CFrame.new(0, 0.1, 0), draw = function(solid, glow, c)
		local paper = rgb(252, 240, 214)
		-- lying flat: +Y is up, X points away from her
		for _, side in ipairs({ -1, 1 }) do
			solid:at(CFrame.new(0.42, 0.16, 0) * CFrame.Angles(rad(side * -14), 0, 0) * CFrame.new(0, 0, side * 0.36) * CFrame.Angles(rad(-90), 0, 0), function()
				solid:plate({ v2(-0.5, -0.36), v2(0.5, -0.36), v2(0.5, 0.36), v2(-0.5, 0.36) }, { thick = 0.08, trim = 0.05, face = c.main, edge = c.light, border = c.trim })
				solid:at(CFrame.new(0, 0, 0.07), function()
					solid:plate({ v2(-0.44, -0.33), v2(0.44, -0.33), v2(0.44, 0.33), v2(-0.44, 0.33) }, { thick = 0.1, bevel = 0.03, oneSided = true, face = paper, edge = T.dark(paper, 0.2) })
				end)
			end)
			for line = 0, 3 do
				glow:at(CFrame.new(0.42, 0.16, 0) * CFrame.Angles(rad(side * -14), 0, 0) * CFrame.new(-0.26 + line * 0.17, 0.13, side * 0.36) * CFrame.Angles(rad(-90), 0, 0), function()
					glow:plate({ v2(-0.025, -0.2), v2(0.025, -0.2), v2(0.025, 0.22 - line % 2 * 0.1), v2(-0.025, 0.22 - line % 2 * 0.1) }, { thick = 0.01, bevel = 0.002, oneSided = true, face = c.glow })
				end)
			end
		end
	end },
	RightGrip = { holder = "RightPalm", at = HELD, draw = function(solid, _, c)
		solid:at(CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, rad(-12)), function()
			for _, side in ipairs({ -1, 1 }) do
				solid:plate({ v2(0, 0.1), v2(side * 0.14, 0.4), v2(side * 0.24, 0.9), v2(side * 0.12, 0.96), v2(side * 0.2, 1.3), v2(side * 0.1, 1.7), v2(0, 1.9) }, { thick = 0.05, bevel = 0.02, face = side > 0 and c.cloth or c.clothDark, edge = c.cloth })
			end
			T.rod(solid, { v3(0, -0.5, 0), v3(0, 1.8, 0) }, { { 0, 0.005, c.trim }, { 0.12, 0.035, c.trim }, { 0.3, 0.035, c.trim }, { 1, 0.012, T.pale(c.trim, 0.5) } }, 6)
		end)
	end },
}

-- Crystal ball between her hands, with a ring of stars. It turns with RGrip.Y.
Props.Astra = {
	RightGrip = { holder = "Chest", at = CFrame.new(0, -0.5, -1.75), draw = function(solid, glow, c)
		local rows = {}
		for i = 0, 6 do
			local a = rad(i * 30 - 90)
			local tone = i < 2 and T.dark(c.glow, 0.55) or i < 4 and T.dark(c.glow, 0.36) or T.dark(c.glow, 0.14)
			rows[i + 1] = { y = math.sin(a) * 0.52, w = math.max(math.cos(a), 0.02) * 1.04, d = math.max(math.cos(a), 0.02) * 1.04, r = 1, color = tone }
		end
		solid:loft(rows, { segments = 14, top = false, bottom = false })
		-- a star asleep inside, seen from both sides, and the light on the glass
		for _, turn in ipairs({ 0, 180 }) do
			glow:at(CFrame.Angles(0, rad(turn), 0) * CFrame.new(0, 0, 0.5), function()
				glow:plate(T.star(4, 0.27, 0.07), { thick = 0.06, bevel = 0.01, oneSided = true, face = c.glowLight })
			end)
		end
		local tilt = CFrame.Angles(rad(18), 0, rad(14))
		T.hoop(solid, tilt * CFrame.Angles(rad(90), 0, 0), 0.86, 0.035, c.trim, 24)
		for i = 0, 2 do
			glow:at(tilt * CFrame.Angles(0, rad(i * 120), 0) * CFrame.new(0, 0, -0.86), function()
				glow:plate(T.star(4, 0.17, 0.07), { thick = 0.1, bevel = 0.02, face = c.glowLight, edge = c.glow })
			end)
		end
	end },
}

-- Basket hanging from her left hand, full of flowers.
Props.Flora = {
	LeftGrip = { holder = "LeftPalm", at = HELD, draw = function(solid, _, c)
		local wicker, night = c.leather, T.dark(c.leather, 0.35)
		solid:at(CFrame.new(0, -1.02, 0), function() -- +Y is up once the hand is raised
			solid:loft({
				{ y = -0.42, w = 0.8, d = 1.1, r = 0.8, color = night }, { y = -0.36, w = 0.92, d = 1.24, r = 0.8, color = wicker }, { y = -0.1, w = 1.04, d = 1.4, r = 0.8, color = wicker }, { y = -0.09, w = 1.1, d = 1.46, r = 0.8, color = night }, { y = 0.02, w = 1.12, d = 1.48, r = 0.8, color = night }, { y = 0.03, w = 1.08, d = 1.44, r = 0.8, color = wicker }, { y = 0.26, w = 1.18, d = 1.56, r = 0.8, color = wicker },
				{ y = 0.27, w = 1.28, d = 1.66, r = 0.8, color = c.trim }, { y = 0.38, w = 1.28, d = 1.66, r = 0.8, color = c.trim }, { y = 0.34, w = 1.0, d = 1.4, r = 0.8, color = c.dark },
			}, { segments = 14 })
			T.hoop(solid, CFrame.new(0, 0.28, 0) * CFrame.Angles(0, rad(90), 0), 0.74, 0.05, wicker, 12, -90, 90)
			local tints = { rgb(255, 122, 156), rgb(255, 248, 238), rgb(188, 128, 246), rgb(255, 196, 78), rgb(255, 122, 156), rgb(120, 190, 255) }
			for i, spot in ipairs({ v3(0.1, 0.62, -0.44), v3(-0.24, 0.6, -0.06), v3(0.26, 0.7, 0.04), v3(-0.06, 0.6, 0.42), v3(0.34, 0.5, 0.46), v3(-0.36, 0.5, -0.46) }) do
				local at = CFrame.new(spot) * CFrame.Angles(rad(-90 + spot.Z * 60), 0, 0) * CFrame.Angles(0, rad(spot.X * 60), 0)
				for k = 0, 4 do
					solid:at(at * CFrame.Angles(0, 0, rad(k * 72 + i * 20)) * CFrame.Angles(rad(16), 0, 0), function()
						solid:plate(T.petal(0.32, 0.28, 0.6), { thick = 0.05, bevel = 0.03, oneSided = true, face = tints[i], edge = T.dark(tints[i], 0.22) })
					end)
				end
				solid:at(at * CFrame.new(0, 0, 0.05), function()
					solid:plate(T.round(6, 0.1), { thick = 0.08, bevel = 0.03, oneSided = true, face = i == 4 and c.leather or rgb(255, 196, 78) })
				end)
				solid:at(CFrame.new(spot * v3(1.5, 0.72, 1.3)) * CFrame.Angles(rad(-60), rad(i * 60), 0), function()
					solid:plate(T.petal(0.5, 0.22), { thick = 0.04, bevel = 0.07, face = c.main, edge = c.light })
				end)
			end
		end)
	end },
}

-- Halberd, held a little below its middle.
Props.Rui = {
	RightGrip = { holder = "RightPalm", at = HELD, draw = function(solid, glow, c)
		local steel = rgb(222, 226, 240)
		T.rod(solid, { v3(0, -2.5, 0), v3(0, 4.4, 0) }, { { 0, 0.01, c.trim }, { 0.03, 0.12, c.trim }, { 0.06, 0.08, c.trim }, { 0.06, 0.07, c.cloth }, { 0.3, 0.07, c.cloth }, { 0.3, 0.1, c.trim }, { 0.32, 0.1, c.trim }, { 0.32, 0.075, c.leather }, { 0.46, 0.075, c.leather }, { 0.46, 0.1, c.trim }, { 0.48, 0.1, c.trim }, { 0.48, 0.07, c.cloth }, { 0.88, 0.07, c.cloth }, { 0.88, 0.13, c.trim }, { 1, 0.13, c.trim } }, 8)
		local o = { thick = 0.16, bevel = 0.07, trim = 0.05, face = steel, edge = WHITE, border = c.trim }
		solid:at(CFrame.new(0, 4.1, 0), function()
			solid:plate({ v2(0.1, 0.2), v2(-0.2, 0.44), v2(-0.62, 0.72), v2(-1.0, 0.6), v2(-0.92, 0), v2(-0.98, -0.62), v2(-0.6, -0.56), v2(-0.24, -0.26), v2(0.1, -0.2) }, o)
			solid:plate({ v2(-0.1, 0.16), v2(0.3, 0.3), v2(0.86, 0.02), v2(0.5, -0.06), v2(0.28, -0.24), v2(-0.1, -0.16) }, o)
			solid:plate({ v2(-0.14, 0.3), v2(-0.24, 0.7), v2(0, 1.8), v2(0.24, 0.7), v2(0.14, 0.3) }, o)
		end)
		glow:at(CFrame.new(0, 4.14, 0), function()
			glow:plate({ v2(0, 0.34), v2(0.2, 0), v2(0, -0.34), v2(-0.2, 0) }, { thick = 0.36, bevel = 0.1, face = c.glowLight, edge = c.glow })
		end)
		for i = 0, 1 do -- pennant
			solid:lock({ path = { v3(0.06, 3.6 - i * 0.2, 0), v3(0.7, 3.5 - i * 0.3, 0.1), v3(0.9, 3.0 - i * 0.3, -0.1), v3(1.5 - i * 0.3, 2.9 - i * 0.4, 0) }, width = 0.4, thick = 0.06, normal = v3(0, 0, 1), steps = 6, taper = 3, root = c.cloth, tip = c.cloth, shade = c.clothDark })
		end
	end },
}

return Props
