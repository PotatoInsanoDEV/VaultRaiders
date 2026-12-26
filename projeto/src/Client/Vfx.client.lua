--!optimize 2
-- The three basic blows of each class seen by this client, and the damage numbers. The
-- shapes come from Energy and SkillArt/Kit; the skills of button Q are in SkillFx and
-- SkillArt, the ultimates in Ultimate.client.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local Remotes = require(Modules:WaitForChild("Remotes"))
local ItemData = require(Modules:WaitForChild("ItemData"))
local PaintKit = require(Modules:WaitForChild("PaintKit"))
local Kit = require(script.Parent:WaitForChild("VfxKit"))
local Energy = require(script.Parent:WaitForChild("Energy"))
local Art = require(script.Parent:WaitForChild("SkillArt"):WaitForChild("Kit"))

local v2, v3, rgb = Vector2.new, Vector3.new, Color3.fromRGB
local rad, clamp = math.rad, math.clamp
local TAU = math.pi * 2
local UP = Vector3.yAxis
local random = Kit.Random
local show, place, easeOut = Art.show, Art.place, Art.easeOut
local stand, floorOf, many = Art.stand, Art.floorOf, Art.many
local blow, dread, slash = Art.blow, Art.dread, Art.slash
local rune, gate, trace, shoot, arrow, muzzle = Art.rune, Art.gate, Art.trace, Art.shoot, Art.arrow, Art.muzzle

---------------------------------------------------------------- who is casting
-- Skill colours of a class without a skin; a skin brings its own.
local COLORS = {
	Warrior = { white = rgb(255, 252, 236), light = rgb(255, 216, 92), main = rgb(255, 142, 18), deep = rgb(158, 24, 14), dark = rgb(15, 8, 9), rim = rgb(255, 50, 44) },
	Mage = { white = rgb(246, 252, 255), light = rgb(140, 232, 255), main = rgb(62, 118, 255), deep = rgb(66, 30, 178), dark = rgb(10, 7, 24), rim = rgb(200, 84, 255) },
	Archer = { white = rgb(250, 255, 236), light = rgb(204, 255, 126), main = rgb(58, 224, 84), deep = rgb(8, 104, 76), dark = rgb(6, 18, 15), rim = rgb(255, 210, 78) },
	Tank = { white = rgb(255, 254, 240), light = rgb(255, 236, 138), main = rgb(255, 182, 34), deep = rgb(196, 82, 12), dark = rgb(20, 12, 20), rim = rgb(154, 98, 255) },
}

local function paletteOf(character, color)
	local skin = character and ItemData.Skins[character:GetAttribute("Skin")]
	return skin and Energy.palette(skin.Primary) or character and COLORS[character:GetAttribute("Class")] or Energy.palette(color)
end

---------------------------------------------------------------- basic blows
local ATTACK = { Warrior = {}, Mage = {}, Archer = {}, Tank = {} }

ATTACK.Warrior[1] = function(cast) -- high right to low left
	task.delay(0.07, function()
		slash(cast, 34, -1, 9.5, { dip = 42, high = 0.8 })
	end)
	task.delay(0.15, function()
		blow(cast, cast.target, 4.6)
		dread(cast, floorOf(cast, cast.target), 5, 2)
	end)
end

ATTACK.Warrior[2] = function(cast) -- full turn: two crescents close a circle
	task.delay(0.05, function()
		slash(cast, -14, 1, 10, { dip = 30, high = 1 })
	end)
	task.delay(0.13, function()
		slash(cast, -14, 1, 7, { dip = 24, turn = 165 })
		blow(cast, cast.target, 4.6, true)
		dread(cast, floorOf(cast, cast.target), 6, 2)
	end)
end

ATTACK.Warrior[3] = function(cast) -- leaping slam: the cut goes on along the floor
	task.delay(0.08, function()
		slash(cast, 80, -1, 11, { turn = 34, right = 6, high = 2, time = 0.42 })
	end)
	task.delay(0.18, function()
		local ground = floorOf(cast, cast.target)
		Energy.cracks(ground, cast.palette, { radius = 7.5 * cast.big, time = 1.5, slabs = many(cast, 6), rocks = 0 })
		slash(cast, 80, -1, 7, { high = 0, ahead = 3, hold = 0.14, time = 0.3, velocity = cast.look * 62 })
		Energy.ring(ground + UP * 0.5, cast.palette, { radius = 9 * cast.big, time = 0.4 })
		blow(cast, ground + UP * 2.4, 6.8)
		dread(cast, ground, 8, 4)
		Kit.shake(ground, 0.5, 40)
	end)
end

local function flightTime(from, to)
	return clamp((to - from).Magnitude / 230, 0.05, 0.15)
end

ATTACK.Mage[1] = function(cast) -- one ringed sphere inside a coil of light
	local from = muzzle(cast, 1.4, 1.4, 3)
	local time = flightTime(from, cast.target)
	gate(cast, from, 3.6 * cast.big, 0.45)
	task.delay(0.12, function()
		trace(cast, "coil", from, cast.target, time, 1.1 * cast.big)
		shoot(Energy.projectile("orb", cast.palette, { size = 2.4 * cast.big }), from, cast.target, time, Vector3.zero, function()
			blow(cast, cast.target, 6, true)
			dread(cast, floorOf(cast, cast.target), 5, 2)
		end)
	end)
end

ATTACK.Mage[2] = function(cast) -- three spheres that meet on the target
	local from = muzzle(cast, -1.6, 1.2, 2.6)
	local time = flightTime(from, cast.target) + 0.06
	gate(cast, from, 3 * cast.big, 0.42)
	local right = cast.look:Cross(UP)
	local away = (cast.target - from).Magnitude * 0.5
	task.delay(0.12, function()
		for i, bend in ipairs({ right * away, -right * away, UP * away }) do
			shoot(Energy.projectile("orb", cast.palette, { size = 2.3 * cast.big }), from, cast.target, time, bend, i == 1 and function()
				blow(cast, cast.target, 7)
				for _, side in ipairs({ -1, 1 }) do
					Energy.ring(cast.target, cast.palette, { radius = 11 * cast.big, time = 0.45, normal = (UP * 0.8 + right * side + cast.look * 0.4).Unit })
				end
				dread(cast, floorOf(cast, cast.target), 6, 2)
			end or nil)
		end
	end)
end

ATTACK.Mage[3] = function(cast) -- a heavy sphere falls out of a circle in the sky
	local ground = floorOf(cast, cast.target)
	local sky = cast.target + UP * 13 - cast.look * 4
	rune(cast, CFrame.lookAt(sky, sky + cast.look) * CFrame.Angles(rad(52), 0, 0), 7.5 * cast.big, 0.62, 6)
	task.delay(0.15, function()
		trace(cast, "wake", sky, cast.target, 0.14, 2.4 * cast.big)
		shoot(Energy.projectile("orb", cast.palette, { size = 3.4 * cast.big }), sky, cast.target, 0.14, Vector3.zero, function()
			Energy.cracks(ground, cast.palette, { radius = 9 * cast.big, time = 1.4, slabs = many(cast, 6), rocks = many(cast, 3) })
			Energy.ring(ground + UP * 0.5, cast.palette, { radius = 11 * cast.big, time = 0.45 })
			blow(cast, cast.target, 8)
			dread(cast, ground, 8, 4)
			Kit.shake(ground, 0.45, 40)
		end)
	end)
end

ATTACK.Archer[1] = function(cast)
	local from = muzzle(cast, 0.8, 1.2, 2.6)
	local time = flightTime(from, cast.target)
	task.delay(0.13, function()
		Energy.ring(from, cast.palette, { radius = 3 * cast.big, time = 0.26, normal = cast.look })
		arrow(cast, from, cast.target, time, 2 * cast.big, nil, function()
			blow(cast, cast.target, 5.6)
			dread(cast, floorOf(cast, cast.target), 4, 1)
		end)
	end)
end

ATTACK.Archer[2] = function(cast) -- two arrows that meet on the target
	local time = flightTime(cast.start, cast.target) + 0.03
	task.delay(0.13, function()
		for _, side in ipairs({ -1, 1 }) do
			local from = muzzle(cast, side * 4.5, 2.4, 1)
			Energy.ring(from, cast.palette, { radius = 2.4 * cast.big, time = 0.26, normal = cast.target - from })
			arrow(cast, from, cast.target, time, 1.7 * cast.big, nil, side == 1 and function()
				blow(cast, cast.target, 6.4)
				Energy.glint(cast.target + UP * 2, cast.palette, { size = 7 })
				dread(cast, floorOf(cast, cast.target), 5, 2)
			end or nil)
		end
	end)
end

ATTACK.Archer[3] = function(cast) -- leaping shot: the arrow becomes a hawk
	local from = muzzle(cast, 0.6, 3.6, 2.6)
	local time = flightTime(from, cast.target) + 0.06
	task.delay(0.15, function()
		Energy.ring(from, cast.palette, { radius = 4.4 * cast.big, time = 0.32, normal = cast.look })
		arrow(cast, from, cast.target, time, 2 * cast.big, 28, function()
			Energy.ring(cast.target, cast.palette, { radius = 10 * cast.big, time = 0.4, normal = cast.look })
			blow(cast, cast.target, 8)
			dread(cast, floorOf(cast, cast.target), 7, 3)
		end)
	end)
end

ATTACK.Tank[1] = function(cast) -- hammer from high right
	task.delay(0.08, function()
		slash(cast, 48, -1, 8.5, { dip = 40, high = 0.8 })
	end)
	task.delay(0.16, function()
		Energy.slabs(floorOf(cast, cast.target), cast.palette, { radius = 3.4, count = many(cast, 5), time = 0.9, size = 0.7 * cast.big })
		blow(cast, cast.target, 5.2)
		dread(cast, floorOf(cast, cast.target), 5, 2)
	end)
end

ATTACK.Tank[2] = function(cast) -- the shield bash throws a shield of light ahead
	local life = 0.5
	task.delay(0.1, show, cast, { "shield", "shieldGlass" }, life, function(pieces)
		local base = stand(cast)
		return function(age)
			local push = easeOut(age / 0.24)
			local size = (2.4 + 4.6 * push) * cast.big
			local frame = base * CFrame.new(0, 1.4, -2.2 - 5.5 * push) * CFrame.Angles(0, 0, rad(30))
			local fade = clamp((age - 0.26) / (life - 0.26), 0, 1)
			place(pieces[1], frame, size * (1 + fade * 0.35), fade)
			place(pieces[2], frame, size * (1 + fade * 0.35), 0.45 + 0.55 * fade)
		end
	end)
	task.delay(0.15, function()
		blow(cast, cast.target, 5)
		for i = 1, 3 do -- shock running through the target
			task.delay(i * 0.05, function()
				Energy.ring(stand(cast).Position + cast.look * (3 + i * 3.6), cast.palette, { radius = (2 + i * 1.7) * cast.big, time = 0.34, normal = cast.look })
			end)
		end
		dread(cast, floorOf(cast, cast.target), 5, 2)
	end)
end

ATTACK.Tank[3] = function(cast) -- both arms, ground slam
	task.delay(0.09, function()
		slash(cast, 82, -1, 9.5, { turn = -36, right = -5, high = 1.8, time = 0.4 })
	end)
	task.delay(0.19, function()
		local ground = floorOf(cast, stand(cast).Position + cast.look * 5)
		Energy.cracks(ground, cast.palette, { radius = 9 * cast.big, time = 1.6, slabs = many(cast, 8), rocks = many(cast, 3) })
		blow(cast, ground + UP * 2, 6.4, true)
		dread(cast, ground, 9, 4)
		Kit.shake(ground, 0.6, 40)
	end)
end

local function attack(cast)
	local moves = ATTACK[cast.class]
	if moves then
		local number = tonumber(string.match(cast.action or "", "^Attack(%d)$")) or 1
		moves[number](cast)
	else
		blow(cast, cast.target, 4.5)
	end
end
---------------------------------------------------------------- damage numbers
-- Painted digits (slanted, thick black outline, hard colour steps) and a comic burst.
local CELL = v2(72, 92)
local DIGITS = { -- strokes in a 1 x 1 box, 0 to 9
	[0] = { { 0.5, 0.08 }, { 0.76, 0.2 }, { 0.82, 0.5 }, { 0.74, 0.8 }, { 0.5, 0.92 }, { 0.26, 0.8 }, { 0.18, 0.5 }, { 0.24, 0.2 }, { 0.5, 0.08 } },
	{ { 0.24, 0.3 }, { 0.56, 0.1 }, { 0.56, 0.92 } },
	{ { 0.2, 0.26 }, { 0.36, 0.1 }, { 0.64, 0.1 }, { 0.8, 0.26 }, { 0.7, 0.48 }, { 0.22, 0.9 }, { 0.84, 0.9 } },
	{ { 0.2, 0.1 }, { 0.78, 0.1 }, { 0.48, 0.42 }, { 0.74, 0.5 }, { 0.8, 0.72 }, { 0.62, 0.91 }, { 0.34, 0.91 }, { 0.17, 0.76 } },
	{ { 0.64, 0.92 }, { 0.64, 0.1 }, { 0.16, 0.66 }, { 0.88, 0.66 } },
	{ { 0.78, 0.1 }, { 0.3, 0.1 }, { 0.24, 0.44 }, { 0.56, 0.4 }, { 0.8, 0.54 }, { 0.77, 0.8 }, { 0.52, 0.92 }, { 0.18, 0.84 } },
	{ { 0.7, 0.09 }, { 0.36, 0.26 }, { 0.2, 0.56 }, { 0.26, 0.82 }, { 0.5, 0.92 }, { 0.76, 0.8 }, { 0.76, 0.6 }, { 0.52, 0.48 }, { 0.26, 0.6 } },
	{ { 0.18, 0.1 }, { 0.82, 0.1 }, { 0.44, 0.92 } },
	{ { 0.5, 0.48 }, { 0.26, 0.36 }, { 0.28, 0.16 }, { 0.5, 0.08 }, { 0.72, 0.16 }, { 0.74, 0.36 }, { 0.5, 0.48 }, { 0.22, 0.62 }, { 0.24, 0.84 }, { 0.5, 0.92 }, { 0.76, 0.84 }, { 0.78, 0.62 }, { 0.5, 0.48 } },
	{ { 0.3, 0.91 }, { 0.64, 0.74 }, { 0.8, 0.44 }, { 0.74, 0.18 }, { 0.5, 0.08 }, { 0.24, 0.2 }, { 0.24, 0.4 }, { 0.48, 0.52 }, { 0.74, 0.4 } },
}
local INK = rgb(22, 10, 18)
local PAINT = { -- top, middle, bottom of a digit
	normal = { rgb(255, 255, 250), rgb(255, 238, 150), rgb(255, 196, 52) },
	big = { rgb(255, 255, 240), rgb(255, 216, 60), rgb(255, 104, 22) },
}

local function digits(style)
	return PaintKit.texture("vfx/digits/" .. style, CELL.X * 10, CELL.Y, nil, function(canvas)
		local colors = PAINT[style]
		for digit = 0, 9 do
			local points = {}
			for i, p in ipairs(DIGITS[digit]) do -- leaning to the right
				points[i] = v2(digit * CELL.X + 15 + p[1] * 36 + (0.5 - p[2]) * 13, 13 + p[2] * 66)
			end
			canvas:stroke(points, 27, INK)
			task.wait() -- one digit per frame
			canvas:stroke(points, 14, function(_, y)
				return colors[y < 43 and 1 or y < 63 and 2 or 3]
			end)
			task.wait()
		end
	end)
end

local BURST = v2(200, 140)
local function burst()
	return PaintKit.texture("vfx/burst", BURST.X, BURST.Y, nil, function(canvas)
		local dice, spikes = Random.new(5), {}
		for i = 0, 27 do
			spikes[i] = i % 2 == 0 and dice:NextNumber(0.8, 1) or dice:NextNumber(0.52, 0.6)
		end
		-- layers: ink, crimson, orange, ink again behind the digits
		for _, layer in ipairs({ { 1, INK }, { 0.89, rgb(255, 60, 34) }, { 0.76, rgb(255, 170, 30) }, { 0.64, INK } }) do
			canvas:fill(0, 0, BURST.X, BURST.Y, function(x, y)
				local dx, dy = (x - BURST.X / 2) / BURST.X * 2, (y - BURST.Y / 2) / BURST.Y * 2
				local turn = math.atan2(dy, dx) / TAU % 1 * 28
				local i = math.floor(turn)
				local reach = spikes[i % 28] + (spikes[(i + 1) % 28] - spikes[i % 28]) * (turn - i)
				return (math.sqrt(dx * dx + dy * dy) - reach * layer[1]) * BURST.Y / 2
			end, layer[2])
			task.wait()
		end
	end)
end

local art = {} -- finished textures: normal, big, burst
local MAX_NUMBERS = 22
local numbers, nextNumber = {}, 1

local function image(parent, size, zindex)
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = v2(0.5, 0.5)
	label.Size = size
	label.ZIndex = zindex
	label.Parent = parent
	return label
end

local function newNumber()
	local holder = Instance.new("Part")
	holder.Size, holder.Transparency = Vector3.one * 0.2, 1
	holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch = true, false, false, false
	holder.Parent = Art.folder
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromOffset(300, 200)
	board.AlwaysOnTop = true
	board.MaxDistance = 170
	board.Parent = holder
	local sheet = Instance.new("Frame")
	sheet.BackgroundTransparency = 1
	sheet.AnchorPoint = v2(0.5, 0.5)
	sheet.Position = UDim2.fromScale(0.5, 0.5)
	sheet.Size = UDim2.fromScale(1, 1)
	sheet.Parent = board
	local scale = Instance.new("UIScale")
	scale.Parent = sheet
	local number = { holder = holder, board = board, sheet = sheet, scale = scale, digits = {}, turn = 0 }
	number.burst = image(sheet, UDim2.fromOffset(BURST.X, BURST.Y), 1)
	number.burst.Name = "Burst"
	number.burst.Position = UDim2.fromScale(0.5, 0.5)
	for i = 1, 5 do
		number.digits[i] = image(sheet, UDim2.fromOffset(CELL.X, CELL.Y), 1 + i)
	end
	return number
end

local function showNumber(position, amount, _, critical)
	if not (art.normal and art.big and art.burst) then
		return
	end
	local number = numbers[nextNumber] or newNumber()
	numbers[nextNumber] = number
	nextNumber = nextNumber % MAX_NUMBERS + 1
	number.turn += 1
	local turn = number.turn

	local text = tostring(clamp(math.floor(amount + 0.5), 1, 99999))
	local big = critical == true or amount >= 60
	local size = 0.5 + 0.55 * clamp(math.log(amount + 1) / math.log(260), 0, 1.2)
	for i, label in ipairs(number.digits) do
		label.Visible = i <= #text
		if label.Visible then
			label.ImageContent = big and art.big or art.normal
			label.ImageRectOffset = v2(tonumber(string.sub(text, i, i)) * CELL.X, 0)
			label.ImageRectSize = CELL
			local from = i - (#text + 1) / 2 -- each digit a little higher than the one before
			label.Position = UDim2.new(0.5, from * 43, 0.5, -from * 6)
		end
	end
	number.burst.Visible = big
	number.burst.ImageContent = art.burst
	number.burst.Size = UDim2.fromOffset(BURST.X * (0.8 + 0.2 * #text), BURST.Y * 1.1)
	number.burst.Rotation = random:NextNumber(-10, 10)
	number.sheet.Rotation = random:NextNumber(-7, 3)

	local spot = position + v3(random:NextNumber(-1.8, 1.8), big and 4 or 3, random:NextNumber(-1.8, 1.8))
	number.holder.Position = spot
	number.board.Enabled = true
	number.scale.Scale = size * 1.9 -- slams down on the hit, stays, then jumps away
	Kit.tween(number.scale, 0.13, { Scale = size }, Enum.EasingStyle.Back)
	Kit.tween(number.holder, 0.8, { Position = spot + UP * 1.8 })
	task.delay(big and 0.75 or 0.5, function()
		if number.turn == turn then
			Kit.tween(number.scale, 0.18, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			task.wait(0.2)
			number.board.Enabled = number.turn ~= turn
		end
	end)
end

---------------------------------------------------------------- wiring
Remotes.Get("PlayVFX").OnClientEvent:Connect(function(kind, origin, target, color, caster)
	if kind == "Attack" then
		attack(Art.castOf(origin, target, paletteOf(caster, color or Kit.WHITE), caster))
	end
end)

-- The server deals the damage at the moment the blow is seen (ClassData.Contact).
Remotes.Get("PlayDamageEffect").OnClientEvent:Connect(showNumber)

-- Bakes what a class will need as soon as somebody plays it, so the first blow is not late.
local GROUPS = {
	Warrior = { "slash", "impact", "cracks", "slabs", "rocks" },
	Mage = { "orb", "impact", "cracks", "slabs", "rocks" },
	Archer = { "arrow", "impact", "cracks", "slabs" },
	Tank = { "slash", "impact", "cracks", "slabs", "rocks" },
}
local OWN = {
	Warrior = {},
	Mage = { "rune", "coil", "wake" },
	Archer = { "wake", "hawk" },
	Tank = { "shield", "shieldGlass" },
}

local function prepare(character)
	local class = character:GetAttribute("Class")
	if not GROUPS[class] then
		return
	end
	local palette = paletteOf(character)
	Energy.prepare(palette, GROUPS[class])
	for _, kind in ipairs(OWN[class]) do
		Art.ready(kind, palette)
		task.wait()
	end
end

local function watch(character)
	for _, name in ipairs({ "Class", "Skin" }) do
		character:GetAttributeChangedSignal(name):Connect(function()
			prepare(character)
		end)
	end
	character:GetAttributeChangedSignal("Awakened"):Connect(function()
		if character:GetAttribute("Awakened") then
			Energy.prepare(paletteOf(character), { "thorns" })
		end
	end)
	prepare(character)
end

local function watchPlayer(player)
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end
end

Players.PlayerAdded:Connect(watchPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	watchPlayer(player)
end

for name, paint in pairs({ normal = digits, big = digits, burst = burst }) do
	task.spawn(function()
		local ok, content = pcall(paint, name)
		if ok then
			art[name] = content
		else
			warn("[Vfx] " .. tostring(content))
		end
	end)
end
