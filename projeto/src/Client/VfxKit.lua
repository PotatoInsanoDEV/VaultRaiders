-- Client-only helpers shared by the spell effects: tweens, lights, camera and flash.
-- Everything spawned here is temporary and removed by Debris.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")

local VfxKit = {}

VfxKit.WHITE = Color3.new(1, 1, 1)

local random = Random.new()
VfxKit.Random = random

local folder
local function container()
	if not folder or not folder.Parent then
		folder = Instance.new("Folder")
		folder.Name = "VfxLocal"
		folder.Parent = workspace
	end
	return folder
end

-- Camera safety: nothing large or opaque may sit between the player and the arena.
local NEAR = 20

function VfxKit.viewDistance(position)
	return (workspace.CurrentCamera.CFrame.Position - position).Magnitude
end

-- True when a shape of this reach would crowd the camera or wrap the local character.
function VfxKit.isNear(position, reach)
	if VfxKit.viewDistance(position) - (reach or 0) < NEAR then
		return true
	end
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and (root.Position - position).Magnitude < 8
end

function VfxKit.part(props, life)
	local object = Instance.new("Part")
	object.Anchored = true
	object.CanCollide = false
	object.CanQuery = false
	object.CanTouch = false
	object.CastShadow = false
	object.Material = Enum.Material.Neon
	object.TopSurface = Enum.SurfaceType.Smooth
	object.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in pairs(props) do
		object[key] = value
	end
	object.Parent = container()
	Debris:AddItem(object, life)
	return object
end

-- Invisible part used to hold emitters, lights and attachments.
function VfxKit.anchor(position, life)
	return VfxKit.part({ Position = position, Transparency = 1, Size = Vector3.one * 0.2 }, life)
end

function VfxKit.tween(object, time, goal, style, direction)
	local info = TweenInfo.new(time, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
	local t = TweenService:Create(object, info, goal)
	t:Play()
	return t
end

-- Calls step(alpha, elapsed) every frame for `duration` seconds, then done().
function VfxKit.animate(duration, step, done)
	task.spawn(function()
		local elapsed = 0
		while elapsed < duration do
			step(elapsed / duration, elapsed)
			elapsed += RunService.Heartbeat:Wait()
		end
		step(1, duration)
		if done then
			done()
		end
	end)
end

function VfxKit.light(parent, color, range, brightness, time)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Parent = parent
	if time then
		VfxKit.tween(light, time, { Brightness = 0 })
	end
	return light
end

-- 0..1 closeness of the local player to a world position.
local function proximity(position, range)
	local camera = workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local listener = root and root.Position or camera.CFrame.Position
	return math.clamp(1 - (position - listener).Magnitude / (range or 60), 0, 1)
end

-- Single soft screen flash. Rate limited so overlapping casts never strobe.
local flashEffect
local lastFlash = -math.huge
function VfxKit.flash(position, color, strength)
	local amount = strength * proximity(position, 70)
	if amount <= 0.02 or os.clock() - lastFlash < 1.2 then
		return
	end
	lastFlash = os.clock()
	if not flashEffect or not flashEffect.Parent then
		flashEffect = Instance.new("ColorCorrectionEffect")
		flashEffect.Name = "VaultVfxFlash"
		flashEffect.Parent = Lighting
	end
	flashEffect.Brightness = math.min(amount * 0.35, 0.1) -- tint, not a white-out
	flashEffect.Saturation = amount
	flashEffect.TintColor = VfxKit.WHITE:Lerp(color, math.min(amount * 1.5, 0.4))
	VfxKit.tween(flashEffect, 0.45, { Brightness = 0, Saturation = 0, TintColor = VfxKit.WHITE })
end

-- Field-of-view kick that always settles back on the value it started from.
local fovKick, fovBase = 0, nil
function VfxKit.fovPunch(position, degrees)
	local amount = degrees * proximity(position, 60)
	if amount > 0.3 then
		fovBase = fovBase or workspace.CurrentCamera.FieldOfView
		fovKick = math.max(fovKick, amount)
	end
end

RunService:BindToRenderStep("VaultVfxFov", Enum.RenderPriority.Camera.Value + 2, function(dt)
	if not fovBase then
		return
	end
	fovKick *= math.exp(-6 * dt)
	if fovKick < 0.1 then
		workspace.CurrentCamera.FieldOfView = fovBase
		fovKick, fovBase = 0, nil
	else
		workspace.CurrentCamera.FieldOfView = fovBase + fovKick
	end
end)

-- Positional-only camera shake (rotation would make the default camera drift).
local shakeStrength = 0
local SHAKE_STEP = "VaultVfxShake"

function VfxKit.shake(position, strength, range)
	local falloff = proximity(position, range)
	if falloff > 0 then
		shakeStrength = math.max(shakeStrength, strength * falloff)
	end
end

RunService:BindToRenderStep(SHAKE_STEP, Enum.RenderPriority.Camera.Value + 1, function(dt)
	if shakeStrength <= 0.02 then
		shakeStrength = 0
		return
	end
	local camera = workspace.CurrentCamera
	camera.CFrame += random:NextUnitVector() * shakeStrength
	shakeStrength *= math.exp(-6 * dt)
end)

return VfxKit
