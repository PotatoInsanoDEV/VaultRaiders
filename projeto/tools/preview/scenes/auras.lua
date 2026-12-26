-- The 12 weapons of CLASS wearing their aura, upright, weakest to strongest.
-- MODE=live (default) | still (what the shop pictures use) | plain; WEAPON=Id,Id shows only those;
-- FRONT=back shows the other side, FRONT=edge the thin side; SKIN=20 = field of view, smaller is closer.
local Arsenal, v3 = module("Arsenal"), Vector3.new
local WeaponAura = module("WeaponAura")
local Lighting = game:GetService("Lighting")
Lighting.PreviewSky, Lighting.PreviewHorizon = Color3.fromRGB(58, 60, 92), Color3.fromRGB(96, 92, 130)

-- middle of the weapon seen from the hand, how far the camera stands, turn of the wrist
local VIEW = {
	Warrior = { at = v3(0, 3.7, 0), far = 19 },
	Mage = { at = v3(0, 1.8, 0), far = 23 },
	Archer = { at = v3(0.3, 0, 0), far = 19 },
	Tank = { at = v3(0, 2.6, 0), far = 27, fov = 22.5 },
}
local class = CLASS or "Warrior"
local view = VIEW[class]
local shots = {}
-- they stand in a circle around the camera, so that all of them are near
local eye = v3(0, 40, 0)
local steel = {}
for i, id in ipairs(Arsenal.Order) do
	if not WEAPON or string.find(WEAPON, id) then
		local turn = CFrame.new(eye) * CFrame.Angles(0, -i / 12 * math.pi * 2, 0)
		if FRONT == "back" or FRONT == "edge" then
			turn *= CFrame.new(0, 0, -view.far) * CFrame.Angles(0, FRONT == "back" and math.pi or math.rad(80), 0) * CFrame.new(0, 0, view.far)
		end
		local spot = turn * CFrame.new(-view.at + v3(class == "Tank" and -2 or 0, 0, -view.far))
		local stand = Instance.new("Model")
		for _, name in ipairs({ "RightPalm", "LeftPalm" }) do
			local palm = Instance.new("Part")
			palm.Name, palm.Size, palm.Anchored, palm.Transparency = name, Vector3.one * 0.2, true, 1
			palm.CFrame = spot
			palm.Parent = stand
		end
		stand.Parent = workspace
		local model = Arsenal.create(stand, class, id)
		for _, name in ipairs({ "RightWeapon", "LeftWeapon" }) do -- stand the weapon up, its flat side towards the camera
			local held = model:FindFirstChild(name)
			if held then
				local motor = held:FindFirstChildWhichIsA("Motor6D")
				local shield = class == "Tank" and name == "LeftWeapon"
				motor.C0 = shield and CFrame.new(4.4, 0.6, 0) * CFrame.Angles(0, math.rad(-90), 0) or CFrame.identity
				held.CFrame = motor.Part0.CFrame * motor.C0
			end
		end
		local low, high = -2, 6
		if MODE ~= "plain" then
			local aura = WeaponAura.wear(model, class, id, { live = MODE ~= "still" })
			if aura and aura.phase then
				table.insert(steel, aura)
			end
			if aura then -- room for the tongues of the rare ones
				low, high = (aura.form.bottom - 0.1 * aura.tier) * aura.scale, (aura.form.top + 0.12 + 0.24 * aura.tier) * aura.scale
				low = class == "Archer" and -high or low
			end
		end
		-- fitted to its height, but the small ones stay smaller; the camera only slides, never tilts
		local fit = math.deg(2 * math.atan((high - low) / 2 * 1.12 / view.far))
		local slide = (turn - turn.Position):VectorToWorldSpace(v3(0, (low + high) / 2 - view.at.Y, 0))
		table.insert(shots, { from = eye + slide, to = (turn * CFrame.new(0, 0, -view.far)).Position + slide, fov = tonumber(SKIN) or math.max(fit, view.fov or 23), time = i < 4 and 1.4 or 2.25 }) -- when some of the runes are lit
	end
end
for i, aura in ipairs(steel) do -- the three moments of the glint
	aura.phase = ({ 0.13, 0.25, 0.55 })[i] - 1.4 - os.clock()
end
return { shots = shots }
