-- Client-side looks for enemies: procedural idle/walk/attack motion on their
-- Motor6D joints, plus spawn and death effects. Purely cosmetic.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local ATTACK_TIME = 0.75
local HIT_AT = 0.3 -- matches the server wind-up in EnemyAI

local enemies = {} -- [model] = state

local rad, sin = math.rad, math.sin

local function effectPart(props)
	local p = Instance.new("Part")
	p.Name = "EnemyFx"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	for key, value in pairs(props) do
		p[key] = value
	end
	p.Parent = workspace.CurrentCamera
	return p
end

local function fade(p, duration, goal, style)
	goal.Transparency = goal.Transparency or 1
	TweenService:Create(p, TweenInfo.new(duration, style or Enum.EasingStyle.Quad), goal):Play()
	Debris:AddItem(p, duration + 0.1)
end

local function ring(position, color, from, to, duration)
	local p = effectPart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.15, from, from),
		CFrame = CFrame.new(position) * CFrame.Angles(0, 0, rad(90)),
		Color = color,
		Transparency = 0.2,
	})
	fade(p, duration, { Size = Vector3.new(0.05, to, to) })
end

local function spawnEffect(model, state)
	local root = state.root
	local color, big = state.color, state.boss
	local ground = Vector3.new(root.Position.X, 0.2, root.Position.Z)
	local width = big and 14 or 6

	ring(ground, color, 1, width * 1.6, 0.7)
	local pillar = effectPart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(big and 40 or 18, width * 0.6, width * 0.6),
		CFrame = CFrame.new(ground + Vector3.new(0, big and 20 or 9, 0)) * CFrame.Angles(0, 0, rad(90)),
		Color = color,
		Transparency = 0.35,
	})
	fade(pillar, big and 1.1 or 0.6, { Size = Vector3.new(pillar.Size.X, 0.1, 0.1) })

	-- materialise: from solid glow back to the real look
	local flash = Instance.new("Highlight")
	flash.FillColor = color
	flash.OutlineColor = Color3.new(1, 1, 1)
	flash.FillTransparency = 0
	flash.DepthMode = Enum.HighlightDepthMode.Occluded
	flash.Parent = model
	TweenService:Create(flash, TweenInfo.new(0.8), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
	Debris:AddItem(flash, 0.85)
end

local function deathEffect(state)
	local position, color, big = state.lastPosition, state.color, state.boss
	local ground = Vector3.new(position.X, 0.2, position.Z)

	ring(ground, color, 2, big and 36 or 12, big and 1 or 0.55)
	local burst = effectPart({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * (big and 5 or 2),
		Position = position,
		Color = Color3.new(1, 1, 1),
		Transparency = 0.1,
	})
	fade(burst, big and 0.7 or 0.35, { Size = Vector3.one * (big and 22 or 8), Color = color })

	-- debris shards in the monster's own colours
	for i = 1, big and 40 or 14 do
		local shade = state.palette[math.random(1, math.max(1, #state.palette))] or color
		local scale = (big and 1.6 or 0.7) * (0.5 + math.random())
		local start = position + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * (big and 6 or 2)
		local shard = effectPart({
			Size = Vector3.one * scale,
			CFrame = CFrame.new(start),
			Color = i % 4 == 0 and color or shade,
			Material = i % 4 == 0 and Enum.Material.Neon or Enum.Material.Slate,
		})
		local angle = math.random() * math.pi * 2
		local reach = (big and 16 or 7) * (0.3 + math.random())
		local landing = Vector3.new(start.X + math.cos(angle) * reach, scale / 2, start.Z + math.sin(angle) * reach)
		fade(shard, 0.8 + math.random() * 0.4, {
			CFrame = CFrame.new(landing) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6),
		}, Enum.EasingStyle.Quart)
	end

	-- released soul wisps
	for _ = 1, big and 10 or 3 do
		local offset = Vector3.new(math.random(-20, 20), 0, math.random(-20, 20)) / (big and 4 or 10)
		local wisp = effectPart({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * (big and 1.4 or 0.7),
			Position = position + offset,
			Color = color,
		})
		fade(wisp, 1 + math.random() * 0.6, { Position = wisp.Position + Vector3.new(0, big and 18 or 8, 0), Size = Vector3.one * 0.1 })
	end
end

local function shamanBolt(model, state, target)
	local origin = model:FindFirstChild("Orb")
	if not origin or typeof(target) ~= "Vector3" then
		return
	end
	task.delay(HIT_AT - 0.18, function()
		if not origin.Parent then
			return
		end
		local bolt = effectPart({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 1.3,
			Position = origin.Position,
			Color = state.color,
		})
		local light = Instance.new("PointLight")
		light.Color = state.color
		light.Range = 12
		light.Parent = bolt
		TweenService:Create(bolt, TweenInfo.new(0.18, Enum.EasingStyle.Linear), { Position = target }):Play()
		Debris:AddItem(bolt, 0.2)
		task.delay(0.18, function()
			ring(target - Vector3.new(0, 2.5, 0), state.color, 1, 8, 0.4)
		end)
	end)
end

-- joints and colours may replicate a moment after the model does
local function collect(model, state)
	table.clear(state.motors)
	table.clear(state.palette)
	for _, object in ipairs(model:GetDescendants()) do
		if object:IsA("Motor6D") then
			state.motors[object.Name] = object
		elseif object:IsA("BasePart") and object.Transparency < 1 and object.Material ~= Enum.Material.Neon then
			table.insert(state.palette, object.Color)
		end
	end
end

local function track(model)
	if not model:IsA("Model") or enemies[model] then
		return
	end
	task.defer(function()
		local archetype = model:GetAttribute("Archetype")
		local root = archetype and model:WaitForChild("HumanoidRootPart", 5)
		if not root or model.Parent ~= workspace or enemies[model] then
			return
		end
		local state = {
			root = root,
			archetype = archetype,
			boss = model:GetAttribute("IsBoss"),
			color = model:GetAttribute("GlowColor") or Color3.fromRGB(255, 90, 60),
			motors = {},
			palette = {},
			age = 0,
			phase = math.random() * 10,
			stride = 0,
			walk = 0,
			lastPosition = root.Position,
			attackAt = -10,
			swing = 0,
		}
		collect(model, state)
		enemies[model] = state
		spawnEffect(model, state)

		model:GetAttributeChangedSignal("AttackSeq"):Connect(function()
			state.attackAt = os.clock()
			state.swing += 1
			if state.archetype == "Shaman" then
				shamanBolt(model, state, model:GetAttribute("AttackTarget"))
			end
		end)
	end)
end

-- 0..1 wind up, then a fast strike, then recover. Returns (windup, strike) weights.
local function attackCurve(t)
	if t < 0 or t > ATTACK_TIME then
		return 0, 0
	elseif t < HIT_AT * 0.7 then
		local k = t / (HIT_AT * 0.7)
		return 1 - (1 - k) ^ 2, 0
	elseif t < HIT_AT then
		local k = (t - HIT_AT * 0.7) / (HIT_AT * 0.3)
		return 1 - k, k
	end
	local k = (t - HIT_AT) / (ATTACK_TIME - HIT_AT)
	return 0, 1 - k * k
end

local function pose(motor, x, y, z, offset)
	if motor then
		local cf = CFrame.Angles(x, y or 0, z or 0)
		motor.Transform = offset and (CFrame.new(offset) * cf) or cf
	end
end

local function animate(state, now, dt)
	local m = state.motors
	local t = now + state.phase
	local velocity = state.root.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	state.walk += (math.clamp(speed / 6, 0, 1) - state.walk) * math.min(1, dt * 10)

	local boss = state.boss
	local archetype = state.archetype
	local walk = state.walk
	state.stride += dt * (boss and 5 or archetype == "Raider" and 11 or 8.5) * walk
	local step = sin(state.stride)
	local breathe = sin(t * (boss and 1.6 or 2.4))
	local windup, strike = attackCurve(now - state.attackAt)

	local bob = math.abs(math.cos(state.stride)) * (boss and 0.45 or 0.25) * walk
	local lean, twist = 0, 0
	local rx, rz = breathe * rad(3), rad(5) + breathe * rad(3)
	local lx, lz = breathe * rad(3), -rz
	local headX, headY = breathe * rad(3), sin(t * 0.7) * rad(12) * (1 - walk)
	local legSwing = step * rad(boss and 28 or 40) * walk

	if archetype == "Shaman" then
		bob = sin(t * 2) * 0.3 + 0.35
		lean = -rad(12) * walk
		rx = rad(25) + breathe * rad(4)
		lx = rad(35) + sin(t * 3) * rad(8)
		rx += windup * rad(80) + strike * rad(45)
		lx += windup * rad(110) + strike * rad(55)
		lean += windup * rad(12) - strike * rad(18)
	elseif archetype == "Raider" then
		lean = -rad(10) - rad(14) * walk
		headX += rad(10)
		rx = rad(20) - step * rad(35) * walk
		lx = rad(20) + step * rad(35) * walk
		-- alternates a left/right slash, twisting through it
		local side = state.swing % 2 == 0 and 1 or -1
		local lead = windup * rad(150) + strike * rad(35)
		if side == 1 then
			rx += lead
		else
			lx += lead
		end
		twist = side * (strike * rad(35) - windup * rad(30))
		lean -= strike * rad(15)
	else
		-- heavy overhead slam (Grunt and Warlord)
		lean = -rad(5) * walk
		rx = (boss and rad(18) or rad(12)) - step * rad(18) * walk + breathe * rad(3)
		lx = step * rad(35) * walk
		rx += windup * rad(150) + strike * rad(45)
		lx += windup * rad(120) + strike * rad(35)
		lean += windup * rad(15) - strike * rad(25)
		headX += strike * rad(10)
	end

	pose(m.Root, lean, twist + step * rad(6) * walk, 0, Vector3.new(0, bob + breathe * 0.05, -strike * (boss and 0.8 or 0.4)))
	pose(m.Neck, headX - lean * 0.6, headY - twist * 0.6)
	pose(m.RShoulder, rx, 0, rz)
	pose(m.LShoulder, lx, 0, lz)
	pose(m.RHip, legSwing)
	pose(m.LHip, -legSwing)
	pose(m.Cape, -rad(4) - rad(28) * walk - breathe * rad(4))
	pose(m.Orbit, 0, t * (1.4 + windup * 3), 0, Vector3.new(0, sin(t * 3) * 0.25, 0))

	if boss then
		-- footfall dust on each step
		local foot = step >= 0
		if walk > 0.6 and foot ~= state.foot then
			state.foot = foot
			ring(Vector3.new(state.root.Position.X, 0.2, state.root.Position.Z), Color3.fromRGB(170, 140, 120), 3, 11, 0.35)
		end
	end
end

RunService.Stepped:Connect(function(_, dt)
	local now = os.clock()
	for model, state in pairs(enemies) do
		if model.Parent == workspace and state.root.Parent then
			state.lastPosition = state.root.Position
			state.age += dt
			if state.age < 1 then
				collect(model, state)
			end
			animate(state, now, dt)
		end
	end
end)

workspace.ChildAdded:Connect(track)
workspace.ChildRemoved:Connect(function(child)
	local state = enemies[child]
	if state then
		enemies[child] = nil
		deathEffect(state)
	end
end)
for _, child in ipairs(workspace:GetChildren()) do
	track(child)
end
