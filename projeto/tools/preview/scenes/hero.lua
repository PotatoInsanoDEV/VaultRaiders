-- One hero from three sides plus a close-up: CLASS=Mage SKIN=StarEater WEAPON=VoidReaper
local class, skin = CLASS or "Warrior", SKIN
local Body = module("Body")
local floor = Instance.new("Part")
floor.Size, floor.CFrame, floor.Anchored, floor.Color = Vector3.new(60, 1, 60), CFrame.new(0, -0.5, 0), true, Color3.fromRGB(120, 124, 150)
floor.Material = Enum.Material.Slate
floor.Parent = workspace
local model = Body.create(class, CFrame.new(), skin)
model.Base.Anchored = true
model.Parent = workspace
Body.outline(model)
if WEAPON then
	module("Arsenal").create(model, class, WEAPON)
end
local v3 = Vector3.new
return { shots = {
	{ from = v3(-4.5, 4.6, -14), to = v3(0, 3.5, 0), fov = 34 },
	{ from = v3(12, 5, -6), to = v3(0, 3.5, 0), fov = 34 },
	{ from = v3(5, 6, 14), to = v3(0, 3.5, 0), fov = 34 },
	{ from = v3(-1.8, 5.9, -5.4), to = v3(0, 5.5, 0), fov = 34 },
} }
