-- Wings of the Legendary and Mythic skins, one kind per skin. Each wing is drawn whole
-- (X outwards, Y up, the shoulder joint at the origin) in sections that turn around
-- their own hinges, so it folds and beats like a real one.
--
--   local wings = Wings.wear(look, class, skinId)    nil for skins without wings; may yield
--   Wings.beat(wings, dt, fold)                      every frame; fold 0 = open, 1 = tucked back

local Regalia = require(script.Parent:WaitForChild("Regalia"))
local PaintKit = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("PaintKit"))
local Body = require(script.Parent.Parent:WaitForChild("Heroes"):WaitForChild("Body"))
local Sculpt = require(script.Parent:WaitForChild("Sculpt"))

local Wings = {}

local v3, v2 = Vector3.new, Vector2.new
local sin, cos, rad = math.sin, math.cos, math.rad
local WHITE = Color3.new(1, 1, 1)

local function p(x, y, z)
	return v3(x, y, z or 0)
end

-- Direction in the plane of the wing: 0 = outwards, 90 = up.
local function ray(degrees, length)
	return v3(cos(rad(degrees)), sin(rad(degrees)), 0) * (length or 1)
end

-- A wing: { size, sweep = degrees it leans back, rise, tuck = further back when folded, sections = { joint, axis = hinge, draw } }

---------------------------------------------------------------- Sunforged: phoenix feathers
local function phoenix()
	local wrist = p(1.9, 1.9)
	local arm = { p(0, 0), p(0.5, 1.5), wrist }
	local hand = { wrist, p(2.6, 2.5), p(3.4, 2.7) }
	local function feather(s, from, degrees, length, width, z, o)
		o = o or {}
		local c = s.c
		local tip = from + ray(degrees, length)
		s:blade({ path = { from + p(0, 0, z), from + ray(degrees - 7, length * 0.55) + p(0, 0, z * 1.6), tip + p(0, 0, z * 2 + 0.12) }, width = width, thick = o.thick or 0.1, trim = 0.055, steps = o.steps or 5, outline = Sculpt.Outline.feather,
			face = o.face or c.main, shade = o.shade or c.dark, core = o.core or 0, burn = o.burn, normal = p(0, 0, -1) })
	end
	return { size = 1, sweep = 24, rise = 4, sections = {
		{ joint = p(0, 0), axis = p(0, 1), draw = function(s, c)
			for i = 0, 5 do -- inner flight feathers
				local t = i / 5
				feather(s, Sculpt.bezier(arm, 0.2 + t * 0.75), -100 + t * 22, 1.5 + t * 1.25, 0.62, 0.02 * i, { burn = 0.72 })
			end
			for i = 0, 4 do -- golden coverts, thick enough to show on both faces
				local t = i / 4
				feather(s, Sculpt.bezier(arm, 0.12 + t * 0.82), -96 + t * 24, 1 + t * 0.35, 0.6, 0.04 + i * 0.012, { face = c.gold, shade = c.bronze, thick = 0.4, steps = 4 })
			end
			s:tube({ path = arm, steps = 7, sides = 6, radius = function(t)
				return 0.17 + 0.07 * sin(t * math.pi)
			end, color = function(t)
				return math.floor(t * 7) % 2 == 0 and c.trim or c.main
			end })
		end },
		{ joint = wrist, axis = ray(-70), draw = function(s, c)
			for i = 0, 7 do -- long flight feathers, the last ones on fire
				local t = i / 7
				feather(s, Sculpt.bezier(hand, t * 0.92), -74 + t * 122, 2.9 + sin(t * 2.6) * 0.95, 0.66, 0.02 * i, { burn = 0.62, core = 0.14 })
			end
			for i = 0, 5 do
				local t = i / 5
				feather(s, Sculpt.bezier(hand, t * 0.9), -72 + t * 112, 1.25 + t * 0.25, 0.56, 0.05 + i * 0.012, { face = c.gold, shade = c.bronze, thick = 0.44, steps = 4 })
			end
			s:tube({ path = hand, steps = 5, sides = 6, radius = function(t)
				return 0.2 * (1 - t * 0.75)
			end, color = function(t)
				return math.floor(t * 5) % 2 == 0 and c.trim or c.main
			end })
			s:at(CFrame.new(wrist), function() -- sun boss on the joint
				s.solid:plate(Sculpt.glint(0.5, 0.6, 8), { thick = 0.56, trim = 0.05, face = c.main, edge = c.trim, border = c.trim })
				s.glow:plate(Sculpt.polygon(0.26, 4), { thick = 0.7, bevel = 0.06, face = c.white, edge = c.hot })
			end)
		end },
	} }
end

---------------------------------------------------------------- AstralNova: floating crystal blades
local function crystal()
	local wrist = p(1.75, 1.75)
	local function shard(s, from, degrees, length, radius, tones, z)
		local c = s.c
		local at = from + p(0, 0, z or 0)
		s:crystal({ from = at, to = at + ray(degrees, length), radius = radius, flat = 0.42, neck = 0.66, foot = 0.35, tail = 0.12, tones = tones, ridge = tones and c.white or c.second, ridges = 0.045, normal = p(0, 0, -1) })
	end
	local function teal(c)
		return { c.white, c.second, c.second:Lerp(Color3.fromRGB(20, 40, 110), 0.5) }
	end
	local function night(c)
		return { c.glow, c.deep, c.ink:Lerp(c.deep, 0.35) }
	end
	return { size = 1, sweep = 24, rise = 4, sections = {
		{ joint = p(0, 0), axis = p(0, 1), draw = function(s, c)
			shard(s, p(0.05, 0), 58, 1.35, 0.24)
			shard(s, p(0.72, 1.15), 34, 1.25, 0.22, teal(c))
			for i = 0, 3 do
				local from = p(0.5 + i * 0.42, 0.42 + i * 0.36)
				shard(s, from, -92 + i * 11, 1.7 + i * 0.42, 0.31, i % 2 == 1 and night(c) or nil, i % 2 * 0.1)
				shard(s, from + p(0.2, -0.3), -88 + i * 11, 0.85 + i * 0.2, 0.13, teal(c), 0.24)
			end
		end },
		{ joint = wrist, axis = ray(-60), draw = function(s, c)
			shard(s, p(1.95, 1.95), 30, 1.9, 0.27)
			for i = 0, 5 do -- fan of blades, each apart from the bone
				local angle = -52 + i * 21
				local from = p(2.05, 1.7) + ray(angle, 0.5 + i * 0.05)
				shard(s, from, angle, 2.5 + sin(i / 5 * 2.7) * 0.95, 0.36, i % 2 == 1 and night(c) or nil, i % 2 * 0.12)
				if i < 5 then
					shard(s, p(2.05, 1.7) + ray(angle + 10, 1.1), angle + 10, 1.35, 0.14, teal(c), 0.2)
				end
			end
			s:at(CFrame.new(1.85, 1.85, -0.1), function()
				s:star(0.62, { edge = c.second })
			end)
		end },
		{ joint = p(3.6, 2.9), axis = ray(-40), draw = function(s, c) -- splinters drifting off the tip
			shard(s, p(3.95, 3.35), 62, 2, 0.24, teal(c))
			shard(s, p(3.6, 3.5), 84, 1.35, 0.17)
			shard(s, p(4.9, 3.1), 40, 0.9, 0.13)
			shard(s, p(5.35, 1.7), 8, 0.8, 0.12, teal(c))
		end },
	} }
end

---------------------------------------------------------------- StarEater: wings cut from the night sky
local function night()
	local shoulder, elbow, wrist = p(0, 0), p(1.1, 1.75), p(2.6, 2.35)
	local tips = { p(5.6, 4.9), p(6.1, 1.5), p(4.9, -1.5), p(2.6, -2.5), p(0.35, -1.9) } -- fingers, then the body end
	local function uv(at)
		return v2(math.clamp((at.X + 0.2) / 6.6, 0, 1), math.clamp((5.1 - at.Y) / 7.8, 0, 1))
	end
	-- skin between two fingers, hanging in scallops with a golden hem
	local function panel(s, a, b, rootA, rootB, stars)
		local columns, lines = 6, 4
		local grid, hem = {}, {}
		for i = 0, columns do
			local u = i / columns
			local slack = 1 - 0.24 * sin(math.pi * u) ^ 0.8
			local root = rootA:Lerp(rootB, u)
			local edge = root + (a:Lerp(b, u) * 1 + ((a + b) / 2 - wrist).Unit * sin(math.pi * u) * 0.55 - root) * slack
			grid[i] = {}
			for j = 0, lines do
				local v = j / lines
				grid[i][j] = root:Lerp(edge, v) + p(0, 0, 0.34 * sin(math.pi * u) * v)
			end
			hem[i + 1] = edge + p(0, 0, 0.34 * sin(math.pi * u))
		end
		local cloth = s.cloth
		for _, up in ipairs({ 1, -1 }) do
			local ids = {}
			for i = 0, columns do
				ids[i] = {}
				for j = 0, lines do
					ids[i][j] = cloth:point(grid[i][j] + p(0, 0, up * 0.02))
				end
			end
			for i = 0, columns - 1 do
				for j = 0, lines - 1 do
					local list = { { i, j }, { i, j + 1 }, { i + 1, j + 1 }, { i + 1, j } }
					if up < 0 then
						list = { list[4], list[3], list[2], list[1] }
					end
					local c, t = {}, {}
					for k, at in ipairs(list) do
						c[k], t[k] = ids[at[1]][at[2]], uv(grid[at[1]][at[2]])
					end
					cloth:quad(c[1], c[2], c[3], c[4], WHITE, t)
				end
			end
		end
		for _, star in ipairs(stars) do -- { across, along, size, golden }
			local u, v = star[1], star[2]
			local i, j = math.floor(u * columns), math.floor(v * lines)
			local at = grid[i][j]
			local normal = (grid[i + 1][j] - at):Cross(at - grid[i][j + 1]).Unit
			local right = (Vector3.xAxis - normal * normal.X).Unit
			s:at(CFrame.fromMatrix(at, right, normal:Cross(right)), function()
				s:star(star[3], { thin = 5, high = 0.06, edge = star[4] and s.c.second or s.c.hot })
			end)
		end
		s:blade({ points = hem, width = 0.15, thick = 0.12, trim = 0.045, normal = p(0, 0, -1), line = s.c.second, lineGlow = true, face = s.c.white, faceGlow = true, outline = function()
			return 1
		end })
	end
	local function finger(s, tip, width)
		local c = s.c
		local bend = wrist:Lerp(tip, 0.5) + p(-(tip - wrist).Unit.Y, (tip - wrist).Unit.X) * 0.35
		s:blade({ path = { wrist, bend, tip + (tip - wrist).Unit * 0.45 }, width = width, thick = 0.26, trim = 0.06, line = c.second, face = c.dark, shade = c.ink, outline = Sculpt.Outline.spike, burn = 0.82, burnFace = c.white, burnLine = c.second, steps = 6, normal = p(0, 0, -1) })
	end
	local function paint(c)
		return { "skin/nightsky", 256, 256, Color3.fromRGB(30, 14, 72), function(canvas)
			local random = Random.new(5)
			for band, tone in ipairs({ { 2.1, Color3.fromRGB(58, 24, 130) }, { 1.5, c.deep }, { 1, c.glow }, { 0.55, c.rim }, { 0.24, Color3.fromRGB(255, 206, 236) } }) do -- a nebula in flat bands
				canvas:fill(0, 0, 255, 255, function(x, y)
					local along = x * 0.84 - y * 0.54 + 140
					local across = x * 0.54 + y * 0.84 - 176 + 20 * sin(along * 0.03) + 9 * sin(along * 0.085 + 1) + 4 * sin(x * 0.19 + y * 0.11)
					local width = 36 * tone[1] * (0.62 + 0.38 * sin(along * 0.021 + 0.6) + 0.12 * sin(along * 0.12 + band))
					return math.abs(across) - width
				end, tone[2], 1, 1.5)
			end
			for _ = 1, 120 do
				local size = random:NextNumber(0.5, 1.5)
				canvas:ellipse(random:NextNumber(0, 255), random:NextNumber(0, 255), size, size, random:NextNumber() < 0.3 and c.second or c.white)
			end
			local before
			for _, at in ipairs({ v2(18, 40), v2(52, 22), v2(84, 48), v2(120, 30), v2(150, 60), v2(138, 98), v2(182, 118) }) do -- a constellation
				if before then
					canvas:stroke({ before, at }, 1.3, c.second, 0.75)
				end
				canvas:ellipse(at.X, at.Y, 3, 3, c.white)
				before = at
			end
		end }
	end
	return { size = 1.02, sweep = 26, rise = 6, tuck = 32, sections = {
		{ joint = shoulder, axis = p(0, 1), draw = function(s, c)
			s.paint = paint(c)
			panel(s, tips[3], tips[4], wrist, wrist, { { 0.5, 0.5, 0.4 }, { 0.34, 0.76, 0.22, true } })
			panel(s, tips[4], tips[5], wrist, shoulder, { { 0.34, 0.5, 0.42, true }, { 0.6, 0.76, 0.26 } })
			finger(s, tips[4], 0.4)
			s:tube({ path = { shoulder, elbow + p(-0.35, 0.25), wrist }, steps = 9, sides = 7, radius = function(t)
				return 0.24 * (1 - t * 0.25) * (math.floor(t * 9 + 0.01) % 3 == 0 and 1.2 or 0.95)
			end, color = function(t)
				return math.floor(t * 9) % 3 == 0 and c.second or c.dark:Lerp(c.main, 0.5)
			end })
		end },
		{ joint = wrist, axis = tips[3] - wrist, draw = function(s, c)
			s.paint = paint(c)
			panel(s, tips[2], tips[3], wrist, wrist, { { 0.5, 0.76, 0.5, true }, { 0.67, 0.5, 0.26 } })
			finger(s, tips[3], 0.42)
		end },
		{ joint = wrist, axis = tips[2] - wrist, draw = function(s, c)
			s.paint = paint(c)
			panel(s, tips[1], tips[2], wrist, wrist, { { 0.34, 0.76, 0.56 }, { 0.67, 0.76, 0.28, true }, { 0.5, 0.5, 0.3, true } })
			finger(s, tips[2], 0.44)
			finger(s, tips[1], 0.56)
			for i, way in ipairs({ 112, 78 }) do -- claws on the wrist
				s:blade({ path = { wrist, wrist + ray(way, 0.6), wrist + ray(way + 26, 1.25 - i * 0.3) }, width = 0.4, thick = 0.24, trim = 0.06, line = c.second, face = c.ink, outline = Sculpt.Outline.spike, burn = 0.7, steps = 6 })
			end
			s:at(CFrame.new(wrist), function()
				s.solid:plate(Sculpt.polygon(0.4, 6), { thick = 0.62, trim = 0.07, face = c.dark, edge = c.second, border = c.second })
				s:star(0.34, { thin = 3, high = 0.42 })
			end)
		end },
	} }
end

---------------------------------------------------------------- ThunderKing: feathers of lightning
local function thunder()
	local wrist, hand = p(2, 2.1), p(3.5, 3)
	local function bolt(s, from, degrees, length, width, z, turn)
		local c = s.c
		local to = from + ray(degrees, length)
		local points = Sculpt.zigzag(from, to, 3, length * 0.1 * (turn or 1), ray(degrees + 90))
		for i, point in ipairs(points) do
			points[i] = point + p(0, 0, z)
		end
		s:bolt(points, width, p(0, 0, -1), { trim = width * 0.17, thick = width * 0.34, core = 0.42, outline = function(t)
			return (0.72 + 0.28 * sin(t * math.pi)) * (1 - t ^ 2.4)
		end })
		-- a golden echo behind it
		for i, point in ipairs(points) do
			points[i] = point + p(0, 0, 0.16) + ray(degrees - 90, width * 0.42)
		end
		s:blade({ points = points, width = width * 0.6, normal = p(0, 0, -1), thick = 0.1, trim = 0.05, line = c.trim, face = c.main, outline = Sculpt.Outline.spike })
	end
	local function plates(s, from, to, width) -- armoured leading edge
		local c = s.c
		local along = to - from
		for i = 0, 1 do
			local a = from + along * (i * 0.42)
			s:blade({ path = { a, a + along * 0.34 + ray(130, 0.16), a + along * 0.66 }, width = width, thick = 0.4 - i * 0.06, trim = 0.07, line = c.second, face = c.main, shade = c.dark, core = 0.18, coreColor = c.glow, steps = 5, normal = p(0, 0, -1) })
		end
	end
	return { size = 1.05, sweep = 24, rise = 6, sections = {
		{ joint = p(0, 0), axis = p(0, 1), draw = function(s)
			for i = 0, 3 do
				local t = i / 3
				bolt(s, p(0.35, 0.35):Lerp(wrist, t * 0.9), -100 + t * 30, 1.9 + t * 1.15, 0.62, i % 2 * 0.1, i % 2 == 0 and 1 or -1)
			end
			plates(s, p(-0.05, -0.1), wrist + p(0.1, 0.12), 0.62)
		end },
		{ joint = wrist, axis = ray(-62), draw = function(s)
			for i = 0, 2 do
				local t = i / 2
				bolt(s, wrist:Lerp(hand, 0.12 + t * 0.7), -54 + t * 44, 3.3 + t * 0.35, 0.72, i % 2 * 0.12, i % 2 == 0 and -1 or 1)
			end
			plates(s, wrist, hand + p(0.1, 0.1), 0.56)
			s:at(CFrame.new(wrist), function()
				s.solid:plate(Sculpt.polygon(0.46, 6), { thick = 0.6, trim = 0.08, face = s.c.dark, edge = s.c.second, border = s.c.second })
				s:bolt({ p(0.14, 0.36), p(-0.14, -0.02), p(0.12, 0.05), p(-0.12, -0.38) }, 0.26, p(0, 0, -1), { thick = 0.74, outline = function(t)
					return 0.35 + sin(math.pi * t) * 0.65
				end, line = s.c.glow, face = s.c.white, core = 0, lineGlow = true })
			end)
		end },
		{ joint = hand, axis = ray(-30), draw = function(s)
			for i = 0, 2 do
				local t = i / 2
				bolt(s, hand + ray(10 + t * 60, 0.12), 14 + t * 48, 3.2 - i * 0.1, 0.72 - i * 0.04, i % 2 * 0.12, i % 2 == 0 and 1 or -1)
			end
			bolt(s, hand + ray(80, 0.1), 88, 1.7, 0.42, 0)
		end },
	} }
end

local KINDS = { Sunforged = phoenix, AstralNova = crystal, StarEater = night, ThunderKing = thunder }

---------------------------------------------------------------- wearing them
-- shoulder blades of each class, in the space Body draws in
local ROOT = { Warrior = v3(0.3, 4.55, 0.62), Mage = v3(0.28, 4.5, 0.7), Archer = v3(0.3, 4.5, 0.85), Tank = v3(0.45, 4.7, 0.72) }

local built = {}
function Wings.wear(look, class, skinId)
	if not KINDS[skinId] or not look:FindFirstChild("Chest") then
		return nil
	end
	built[skinId] = built[skinId] or KINDS[skinId]()
	local kind = built[skinId]
	local scale = Body.Height[class] / 6.5
	local wings = { joints = {}, clock = 0, fold = 0, tuck = kind.tuck or 60 }
	local group = look:FindFirstChild("CapeCloth") or look
	for _, side in ipairs({ 1, -1 }) do
		local mirror = v3(side, 1, 1)
		local before = look.Chest
		local rest = Regalia.rest("Chest", class)
		for i, section in ipairs(kind.sections) do
			local at = i == 1 and ROOT[class] or section.joint * kind.size
			local offset = CFrame.new((at - rest) * mirror * scale)
			if i == 1 then
				offset *= CFrame.Angles(0, rad(-side * kind.sweep), 0) * CFrame.Angles(0, 0, rad(side * kind.rise))
			end
			local joint = Instance.new("Part")
			joint.Name = "WingJoint"
			joint.Size, joint.Transparency, joint.CastShadow = Vector3.one * 0.2, 1, false
			joint.CanCollide, joint.CanQuery, joint.CanTouch, joint.Massless = false, false, false, true
			joint.CFrame = before.CFrame * offset
			joint.Parent = group
			local motor = Instance.new("Motor6D")
			motor.Name = (side > 0 and "RWing" or "LWing") .. i
			motor.Part0, motor.Part1, motor.C0 = before, joint, offset
			motor.Parent = joint
			-- mirrored axis: a positive turn sweeps both wings back
			table.insert(wings.joints, { motor = motor, axis = (section.axis * v3(-1, -side, 1)).Unit, side = side, index = i })
			for _, part in ipairs(Sculpt.parts(skinId .. "/wing" .. i .. (side > 0 and "R" or "L"), skinId, function(s, c)
				s:at(CFrame.identity, function()
					s:at(CFrame.new(-section.joint), function()
						section.draw(s, c)
					end)
				end, mirror)
			end)) do
				Regalia.weld(joint, part, CFrame.identity, scale * kind.size)
				part.Parent = group
			end
			before, rest = joint, at
			if i == 1 then
				rest = Vector3.zero
			end
		end
	end
	return wings
end

function Wings.beat(wings, dt, fold)
	wings.fold += (fold - wings.fold) * (1 - math.exp(-dt * 6))
	wings.clock += dt * (2.1 + wings.fold * 2.4)
	for _, joint in ipairs(wings.joints) do
		local i = joint.index
		local wave = sin(wings.clock - (i - 1) * 0.85) -- the tips trail behind the shoulders
		local back = (i == 1 and 11 or 9) * wave + wings.fold * (i == 1 and wings.tuck or 20) - (i > 1 and 4 or 0)
		local turn = CFrame.fromAxisAngle(joint.axis, rad(back))
		if i == 1 then -- the shoulder also lifts and drops the whole wing
			turn = CFrame.Angles(0, 0, rad(joint.side * (5 * sin(wings.clock + 0.7) - wings.fold * 14))) * turn
		end
		joint.motor.Transform = turn
	end
end

return Wings
