-- 3D pictures for ViewportFrames: heroes wearing their complete skin, and prizes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local ItemData = require(Modules:WaitForChild("ItemData"))
local MeshKit = require(Modules:WaitForChild("MeshKit"))
local Kit = require(script.Parent:WaitForChild("HudKit"))
local Heroes = script.Parent:WaitForChild("Heroes")
local Body = require(Heroes:WaitForChild("Body"))
local Arsenal = require(Heroes:WaitForChild("Arsenal"))
local Motion = require(Heroes:WaitForChild("Motion"))
local WeaponAura = require(script.Parent:WaitForChild("WeaponAura"))
local Skins = script.Parent:WaitForChild("Skins")
local Regalia = require(Skins:WaitForChild("Regalia"))
local Sculpt = require(Skins:WaitForChild("Sculpt"))
local Wings = require(Skins:WaitForChild("Wings"))

local HeroArt = {}

local v3, rgb = Vector3.new, Color3.fromRGB
local FOLD = 0.35 -- wings a little closed, so the hero stays large in the picture

-- Motion.portrait holds a middle-sized weapon; these keep every size of sword and
-- hammer off the face.
local HOLD = {
	Warrior = { RArm = v3(10, 0, 42), RElbow = v3(20, 0, 0), RGrip = v3(0, 60, -50) },
	Tank = { RArm = v3(10, 0, 40), RElbow = v3(75, 0, 0), RGrip = v3(0, 90, 80) },
}

---------------------------------------------------------------- building
local moulds = {} -- [key] = finished model, cloned for every picture
local building = false

-- Finished model of `key`, made once by make(). Models are built one at a time; those
-- nobody waits for any more are skipped (the meshes already baked stay in MeshKit).
local function mould(key, wanted, make)
	while building and not moulds[key] and wanted() do
		task.wait()
	end
	if moulds[key] or not wanted() then
		return moulds[key]
	end
	building = true
	local ok, model = pcall(make)
	building = false
	if not ok then
		warn("[HeroArt] " .. tostring(model))
		return nil
	end
	moulds[key] = model
	return model
end

-- Viewports have no physics and draw no lights or outlines: only the posed parts stay.
local function still(model)
	for _, object in ipairs(model:GetDescendants()) do
		if object:IsA("BasePart") then
			object.Anchored = true
		elseif object:IsA("JointInstance") or object:IsA("Light") or object:IsA("Highlight") then
			object:Destroy()
		end
	end
	return model
end

-- Without a weapon he holds the one of the class cards.
local function hero(class, skin, weapon, wanted)
	return mould(table.concat({ class, skin or "", weapon or "" }, "/"), wanted, function()
		local look = Body.create(class, CFrame.Angles(0, math.pi, 0), skin) -- facing the camera
		local function wear(create, ...) -- without a missing ornament the hero still shows
			local ok, result = pcall(create, look, class, ...)
			if not ok then
				warn("[HeroArt] " .. tostring(result))
			end
			return ok and result or nil
		end
		local wings
		if wanted() then
			wear(Arsenal.create, weapon or "KnightBlade")
			if weapon and look:FindFirstChild("ClassWeapon") then -- the glow it has in the game, standing still
				local ok, problem = pcall(WeaponAura.wear, look.ClassWeapon, class, weapon, { live = false })
				if not ok then
					warn("[HeroArt] " .. tostring(problem))
				end
			end
		end
		if skin and wanted() then
			wear(Regalia.wear, skin)
			wings = wear(Wings.wear, skin)
		end
		if not wanted() then
			look:Destroy()
			return nil
		end
		if wings then
			wings.fold = FOLD
			Wings.beat(wings, 0, FOLD)
		end
		local pose = table.clone(Motion.portrait(class))
		for joint, turn in pairs(weapon and HOLD[class] or {}) do
			pose[joint] = turn
		end
		Motion.freeze(look, pose, Body.Height[class] / 6.5)
		return still(look)
	end)
end

---------------------------------------------------------------- prizes
-- One piece of each prize: { skin that lends its colours, function(sculpture, colours) }
local PIECE = {
	Gold = { "Sunforged", function(s)
		s.solid:plate(Sculpt.polygon(1, 20), { thick = 0.34, bevel = 0.05, trim = 0.14, face = rgb(255, 176, 44), edge = rgb(206, 104, 24), border = rgb(255, 226, 120) })
		s.solid:plate(Sculpt.glint(0.66, 3), { thick = 0.38, bevel = 0.04, face = rgb(255, 250, 214), edge = rgb(206, 104, 24) })
	end },
	IronShard = { "SlateMist", function(s)
		local tones = { rgb(214, 210, 214), rgb(138, 130, 138), rgb(66, 56, 62) }
		s:crystal({ from = v3(0, -1.5, 0), to = v3(0.15, 1.6, 0), radius = 0.62, sides = 5, flat = 0.6, tones = tones, ridge = rgb(255, 255, 255), neck = 0.5, foot = 0.25 })
		s:crystal({ from = v3(0.3, -1.2, 0.2), to = v3(1, 0.4, 0.2), radius = 0.34, sides = 5, flat = 0.6, tones = tones, ridge = rgb(255, 255, 255), neck = 0.5, foot = 0.3 })
	end },
	MysticDust = { "TideCaller", function(s, c)
		s:star(1.15, { edge = c.glow, thin = 5 })
		s:at(CFrame.Angles(math.rad(68), 0, math.rad(18)), function()
			s:arc({ radius = 1.3, segments = 30, from = 30, to = 330, sharp = true, profile = s:hoop(0.2, 0.09, { line = c.white, lineGlow = true }) })
		end)
		for i = 1, 5 do
			local angle = i * 2.4
			s:at(CFrame.new(math.sin(angle) * (0.8 + i * 0.13), math.cos(angle) * 1.2, i % 2 * 0.5 - 0.25), function()
				s:star(0.2 + i % 3 * 0.09, { edge = c.hot })
			end)
		end
	end },
	DragonScale = { "BloodEclipse", function(s, c)
		for i = 2, 0, -1 do -- three plates, the largest behind
			local k = 1 - i * 0.24
			s:blade({ path = { v3(0, 1.5 * k, i * 0.16), v3(0, 0.3, i * 0.16 + 0.5 * k), v3(0, -1.7 * k, i * 0.16) }, width = 2.5 * k, normal = v3(0, 0, 1), thick = 0.42, trim = 0.09, line = i == 2 and c.hot or rgb(255, 190, 64), lineGlow = i == 2,
				face = i % 2 == 0 and rgb(150, 40, 190) or rgb(84, 20, 120), core = i == 2 and 0.5 or 0, coreColor = c.hot, outline = function(t)
					return math.sin(math.pi * t ^ 0.7) ^ 0.62
				end, steps = 10 })
		end
	end },
	VoidCrystal = { "StarEater", function(s, c)
		local tones = { c.glow, c.deep, c.ink }
		s:crystal({ from = v3(0, -1.5, 0), to = v3(0, 1.9, 0), radius = 0.72, tones = tones, ridge = c.second, ridges = 0.05, neck = 0.62, foot = 0.4 })
		for i, side in ipairs({ -1, 1, -1 }) do
			local low = i == 3 and 0.3 or 0
			s:crystal({ from = v3(side * 0.25, -1.4, 0.35 - i * 0.2), to = v3(side * (1.25 - low), 0.5 - i * 0.25, 0.55 - i * 0.3), radius = 0.36, tones = tones, ridge = c.white, neck = 0.6, foot = 0.4 })
		end
	end },
}

-- Places for `amount` pieces: a fan, or a treasure of coins for gold.
local function places(id, amount)
	local list = {}
	if id ~= "Gold" then
		for i = 1, amount do
			local k = i - (amount + 1) / 2
			list[i] = CFrame.new(k * 2.2, -math.abs(k) * 0.3, -math.abs(k) * 0.6) * CFrame.Angles(0, 0, -k * 0.24)
		end
		return list
	end
	local columns = { v3(0, 0, -1.2), v3(-1.7, 0, -0.7), v3(1.7, 0, -0.7), v3(-0.9, 0, 0.9), v3(1, 0, 0.8) }
	local count = math.clamp(amount // 24, 3, 24)
	for i = 0, count - 1 do
		local column = columns[i % #columns + 1]
		list[i + 1] = CFrame.new(column + v3(math.sin(i * 5) * 0.12, i // #columns * 0.36, math.cos(i * 7) * 0.12)) * CFrame.Angles(math.pi / 2, 0, i)
	end
	table.insert(list, CFrame.new(0, 1.15 + count * 0.05, 1.5) * CFrame.Angles(-0.2, 0.25, 0.12)) -- one stands in front
	return list
end

local function prize(id, amount, wanted)
	return mould("prize/" .. id .. amount, wanted, function()
		local model = Instance.new("Model")
		for _, place in ipairs(places(id, amount)) do
			for _, part in ipairs(Sculpt.parts("prize/" .. id, PIECE[id][1], PIECE[id][2])) do
				part:PivotTo(place)
				part.Parent = model
			end
		end
		return still(model)
	end)
end

-- Ball of dark rock around a burning heart. Its parts are "Chunk" (twenty, all alike)
-- and "Heart", whose Color can change.
local function core(wanted)
	return mould("core", wanted, function()
		local model = Instance.new("Model")
		local golden = (1 + math.sqrt(5)) / 2
		local tips = {}
		for _, a in ipairs({ -1, 1 }) do
			for _, b in ipairs({ -golden, golden }) do
				table.insert(tips, v3(0, a, b))
				table.insert(tips, v3(a, b, 0))
				table.insert(tips, v3(b, 0, a))
			end
		end
		local function near(a, b)
			return (a - b).Magnitude < 2.1 -- neighbouring tips are 2 apart
		end
		local high = golden * golden / math.sqrt(3) -- from the centre to a face
		local reach = 2 / math.sqrt(3) * 0.85
		for i = 1, 10 do
			for j = i + 1, 11 do
				for k = j + 1, 12 do
					local a, b, c = tips[i], tips[j], tips[k]
					if near(a, b) and near(b, c) and near(a, c) then
						local middle = (a + b + c) / 3
						local out, up = middle.Unit, (a - middle).Unit
						local chunk = MeshKit.part("prize/chunk", function(shape)
							local top, foot = {}, {}
							for n = 0, 2 do
								local turn = n * math.pi * 2 / 3
								local corner = v3(math.sin(turn), math.cos(turn), 0) * reach
								top[n + 1], foot[n + 1] = shape:point(corner), shape:point(corner * 0.7 - v3(0, 0, high * 0.35))
							end
							local peak = shape:point(v3(reach * 0.12, reach * 0.1, reach * 0.3))
							local tones = { rgb(118, 88, 84), rgb(78, 57, 56), rgb(48, 34, 37) }
							for n = 1, 3 do
								local m = n % 3 + 1
								shape:tri(top[m], top[n], peak, tones[n])
								shape:quad(foot[n], top[n], top[m], foot[m], rgb(24, 16, 19))
							end
						end, { crease = 5 })
						chunk.Name = "Chunk"
						chunk.CFrame = CFrame.fromMatrix(middle, up:Cross(out), up, out) * chunk.PivotOffset:Inverse()
						chunk.Parent = model
					end
				end
			end
		end
		local heart = Kit.make("Part", model, { Name = "Heart", Shape = Enum.PartType.Ball, Size = Vector3.one * high * 2.06, Material = Enum.Material.Neon, Color = Kit.Colors.Ember, CastShadow = false })
		heart.CFrame = CFrame.identity
		return still(model)
	end)
end

---------------------------------------------------------------- framing
-- Corners of everything visible. `share`: how much of their boxes the shapes fill.
local function outline(model, share)
	local list = {}
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local half = part.Size * share / 2
			for i = 0, 7 do
				table.insert(list, part.CFrame * v3(i % 2 < 1 and half.X or -half.X, i % 4 < 2 and half.Y or -half.Y, i < 4 and half.Z or -half.Z))
			end
		end
	end
	return list
end

-- Middle of the points and the distance that keeps them all in sight from every side.
local function fit(points, fieldOfView, aspect)
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, p in ipairs(points) do
		low, high = low:Min(p), high:Max(p)
	end
	local middle, distance = (low + high) / 2, 1
	local tall = math.tan(math.rad(fieldOfView / 2)) * 1.06
	for step = 0, 11 do
		local angle = step * math.pi / 6
		local s, c = math.sin(angle), math.cos(angle)
		for _, point in ipairs(points) do
			local p = point - middle
			local near = p.X * s + p.Z * c
			distance = math.max(distance, near + math.abs(p.X * c - p.Z * s) / (tall * aspect), near + math.abs(p.Y) / tall * 1.08)
		end
	end
	return middle, distance
end

-- place() for picture: all of the model in sight.
local function whole(share)
	local points
	return function(model, fieldOfView, size)
		points = points or outline(model, share)
		return fit(points, fieldOfView, size.Y > 0 and size.X / size.Y or 1)
	end
end

local function viewport(parent)
	local view = Kit.make("ViewportFrame", parent, {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(176, 164, 178),
		LightColor = Color3.fromRGB(255, 245, 225),
		LightDirection = v3(-0.6, -0.8, -1),
	})
	local camera = Kit.make("Camera", view, { FieldOfView = 28 })
	view.CurrentCamera = camera
	return view, Kit.make("WorldModel", view), camera
end

-- Fills parent with the model find(wanted) returns once it exists. place(model) gives the
-- point to look at and the distance. Returns the orbit function and the ViewportFrame.
local function picture(parent, find, place, ready)
	local view, world, camera = viewport(parent)
	local target, distance, lastAngle = v3(0, 2.7, 0), 13, 12
	local function orbit(angle)
		lastAngle = angle
		local offset = CFrame.Angles(0, math.rad(angle), 0):VectorToWorldSpace(v3(0, distance * 0.09, distance))
		camera.CFrame = CFrame.lookAt(target + offset, target)
	end
	orbit(lastAngle)
	local function wanted()
		return view.Parent ~= nil
	end

	task.spawn(function()
		local wait = Kit.picture(view, "glint", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(44, 44), ImageColor3 = Kit.Colors.Gold })
		Kit.tween(wait, 60, { Rotation = 60 * 200 }, Enum.EasingStyle.Linear)
		local source = find(wanted)
		if not wanted() then
			return
		end
		wait:Destroy()
		if not source then
			return
		end
		local model = source:Clone()
		model.Parent = world
		local function frame()
			target, distance = place(model, camera.FieldOfView, view.AbsoluteSize)
			orbit(lastAngle)
		end
		frame()
		view:GetPropertyChangedSignal("AbsoluteSize"):Connect(frame)
		if ready then
			ready(model)
		end
	end)
	return orbit, view
end

---------------------------------------------------------------- pictures
-- Fills parent with a hero; returns a function(angleDegrees) that orbits the camera and
-- the ViewportFrame. `skin` and `weapon` are optional item ids. The hero appears once its
-- meshes are built, then ready(model) runs. With a skin or weapon everything fits inside;
-- without them the framing is the fixed one of the class cards.
function HeroArt.portrait(parent, classKey, headshot, skin, weapon, ready)
	skin = skin and ItemData.Skins[skin] and skin or nil
	weapon = weapon or skin and "KnightBlade" or nil
	local height = Body.Height[classKey]
	return picture(parent, function(wanted)
		return hero(classKey, skin, weapon, wanted)
	end, headshot and function(model)
		local tank = classKey == "Tank" -- a big mane needs more room
		return model.Skull.Position + v3(0, tank and 0 or 0.2, 0), (skin and 6 or 5.4) + (tank and 1.2 or 0)
	end or weapon and whole(0.74) or function()
		return v3(0, height * 0.54, 0), height * 2.5
	end, ready)
end

-- "Gold" or a material id. Everything fits inside; returns the same as portrait.
function HeroArt.prize(parent, id, amount, ready)
	return picture(parent, function(wanted)
		return prize(id, amount, wanted)
	end, whole(0.92), ready)
end

-- The sealed core of the summons, see core().
function HeroArt.core(parent, ready)
	return picture(parent, core, function()
		return Vector3.zero, 13
	end, ready)
end

-- The weapon of a class by itself: anchored parts, upright around the origin, 4 studs high,
-- its flat side to +Z. Clone it; made once.
function HeroArt.arm(classKey, weaponId, wanted)
	return mould("arm/" .. classKey .. "/" .. weaponId, wanted or function()
		return true
	end, function()
		local hands = Instance.new("Model")
		for _, name in ipairs({ "RightPalm", "LeftPalm" }) do
			Kit.make("Part", hands, { Name = name, Size = Vector3.one * 0.1, Transparency = 1, CFrame = CFrame.identity })
		end
		local held = Arsenal.create(hands, classKey, weaponId)
		local grip = held:FindFirstChild("RightWeapon") or held:FindFirstChild("LeftWeapon")
		local model, list = Instance.new("Model"), {}
		local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
		for _, part in ipairs(grip:GetChildren()) do
			if part:IsA("BasePart") then
				local at = grip.CFrame:ToObjectSpace(part.CFrame)
				for i = 0, 7 do
					local corner = at * (part.Size / 2 * v3(i % 2 < 1 and 1 or -1, i % 4 < 2 and 1 or -1, i < 4 and 1 or -1))
					low, high = low:Min(corner), high:Max(corner)
				end
				table.insert(list, { part, at })
			end
		end
		local size, middle = 4 / (high.Y - low.Y), (low + high) / 2
		for _, item in ipairs(list) do
			local part = item[1]
			part.Size *= size
			part.CFrame = item[2].Rotation + (item[2].Position - middle) * size
			part.Parent = model
		end
		hands:Destroy()
		return still(model)
	end)
end

-- Fills parent with a weapon alone, leaning by `lean` degrees; returns the same as portrait.
function HeroArt.weapon(parent, classKey, weaponId, lean, ready)
	return picture(parent, function(wanted)
		local source = HeroArt.arm(classKey, weaponId, wanted)
		local model = source and source:Clone()
		for _, part in ipairs(model and model:GetChildren() or {}) do
			part.CFrame = CFrame.Angles(0, 0, math.rad(-(lean or 0))) * part.CFrame
		end
		return model
	end, whole(0.86), ready)
end

-- HeroArt.turn(swing, HeroArt.portrait(...)) keeps a picture turning, once it has
-- appeared: `swing` degrees to each side, or all the way round when nil.
function HeroArt.turn(swing, orbit, view)
	local world = view:FindFirstChildOfClass("WorldModel")
	local started, connection
	connection = RunService.RenderStepped:Connect(function()
		if not view.Parent then
			connection:Disconnect()
		elseif started then
			local time = os.clock() - started
			local around = time * 0.45
			orbit(12 + (swing and math.sin(time * 0.9) * swing or math.deg(around - math.sin(around) * 0.75))) -- lingers on the front
		elseif #world:GetChildren() > 0 then
			started = os.clock()
		end
	end)
	return orbit, view
end

return HeroArt
