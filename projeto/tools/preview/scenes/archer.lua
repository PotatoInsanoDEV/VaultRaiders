-- The Archer closer: VIEW=head, back or pose (three quarter views of MODE=idle | portrait | run | Attack1); COUNT=1 prints triangles per mesh.
local Body, Motion = module("Body"), module("Motion")
local MeshKit = require(game:GetService("ReplicatedStorage").Modules.MeshKit)
if COUNT then
	local part, total = MeshKit.part, 0
	function MeshKit.part(key, draw, options)
		return part(key, function(shape)
			draw(shape)
			total += #shape.faces
			print(key, #shape.faces, total)
		end, options)
	end
end
local v3 = Vector3.new
local floor = Instance.new("Part")
floor.Size, floor.CFrame, floor.Anchored, floor.Color = v3(60, 1, 60), CFrame.new(0, -0.5, 0), true, Color3.fromRGB(120, 124, 150)
floor.Material = Enum.Material.Slate
floor.Parent = workspace
local model = Body.create("Archer", CFrame.new(), SKIN)
model.Base.Anchored = true
model.Parent = workspace
Body.outline(model)
if WEAPON then
	module("Arsenal").create(model, "Archer", WEAPON)
end
local function shot(from, to, fov)
	return { from = from, to = to, fov = fov or 34 }
end
if VIEW == "head" then
	local at = v3(0, 6, 0.3)
	return { shots = { shot(v3(0, 6.2, -7), at), shot(v3(-6, 6.6, -2.5), at), shot(v3(6, 6.4, -2.5), at), shot(v3(1, 9.5, -5), at) } }
elseif VIEW == "back" then
	return { shots = { shot(v3(0, 6, 14), v3(0, 3.5, 0)), shot(v3(-12, 5, 4), v3(0, 3.5, 0)), shot(v3(10, 6, 8), v3(0, 3.5, 0)), shot(v3(3, 7, 7), v3(0, 5, 0)) } }
end
local mode = MODE or "portrait"
local pose = mode == "portrait" and Motion.portrait("Archer") or mode == "idle" and Motion.idle("Archer", 1, false) or mode == "run" and Motion.run("Archer", 1.2, 1) or Motion.act("Archer", mode, 0.12, Motion.idle("Archer", 0))
Motion.freeze(model, pose, Body.Height.Archer / 6.5)
local at = v3(0, 3.6, 0)
return { shots = { shot(v3(4, 4.4, -13), at, 38), shot(v3(-7, 4.6, -11.5), at, 38), shot(v3(-13, 5, 3), at, 38), shot(v3(7, 7, 11), at, 38) } }
