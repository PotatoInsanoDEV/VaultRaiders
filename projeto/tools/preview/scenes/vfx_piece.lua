-- One private drawing of Vfx.client or Ultimate.client from three angles: KIND=hawk
-- CLASS=Archer FILE=Vfx|Ultimate. The scripts bake it for the class; this looks it up.
local v3 = Vector3.new
local MeshKit = module("MeshKit")
local seen = {}
local original = MeshKit.part
MeshKit.part = function(key, draw, options)
	local part = original(key, draw, options)
	seen[key] = part
	return part
end
client(FILE or "Vfx")
character(CLASS or "Archer", CFrame.new(0, 0, 400), {})
task.wait(6)
local part
for key, baked in pairs(seen) do
	if string.find(key, "/" .. KIND .. "/", 1, true) then
		part = baked:Clone()
	end
end
part.Anchored, part.Material = true, Enum.Material[MATERIAL or "Neon"]
part:PivotTo(CFrame.new())
part.Parent = workspace
local far = part.Size.Magnitude
print(KIND, part.Size)
local at = part.Position
local shots = {}
for i, way in ipairs({ v3(0.2, 0.5, 1), v3(-1, 0.35, -0.3), v3(0.1, 1, 0.2) }) do
	shots[i] = { from = at + way.Unit * far * 1.3, to = at, fov = 42 }
end
return { shots = shots }
