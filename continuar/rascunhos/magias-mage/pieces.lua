-- LIST=Weapon:piece:halfsize:view,...  view f=front(-Z side) s=three quarter t=top
local v3 = Vector3.new
local Art = module("SkillFx") and module("Kit")
local WS = module("WeaponSkills")
local Lighting = game:GetService("Lighting")
Lighting.PreviewSky, Lighting.PreviewHorizon = Color3.fromRGB(58, 62, 120), Color3.fromRGB(150, 126, 158)
workspace.CurrentCamera.CFrame = CFrame.lookAt(v3(40, 30, 40), v3(0, 8, 0))
module("SkillFx").prepare("Mage", "RustySword")
local shots = {}
for i, one in ipairs(string.split(LIST, ",")) do
	local f = string.split(one, ":")
	local cast = Art.castOf(CFrame.new(), v3(0, 0, -10), Art.palette(WS.Get("Mage", f[1])), nil, { quiet = true })
	local at = v3(i * 300, 100, 0)
	Art.show(cast, { f[2] }, 100, function(pieces)
		return function() Art.place(pieces[1], CFrame.new(at), 1) end
	end)
	local far = tonumber(f[3]) * 2.4
	local dir = f[4] == "f" and v3(0, 0, -1) or f[4] == "t" and v3(0, 1, 0.01) or f[4] == "b" and v3(0.3, -0.5, 1).Unit or v3(-0.75, 0.45, -0.7).Unit
	local to = at + v3(0, tonumber(f[5] or "0"), tonumber(f[6] or "0"))
	shots[i] = { from = to + dir * far, to = to, fov = 50, time = 0 }
end
task.wait(12)
return { shots = shots }
