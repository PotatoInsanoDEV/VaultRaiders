-- for gui.mjs --world: the live demonstration. --mode "skill:VoidReaper", "weapon:DragonFury" or "skin:StarEater",
-- a third part waits that many seconds after it is ready: "skill:VoidReaper:0.8"; a fourth part closes it and prints what is left
local Showcase = module("Showcase")
local part = string.split(MODE or "skill:DragonFury:1", ":")
character(CLASS, CFrame.new(), { Weapon = part[1] == "skin" and "KnightBlade" or "RustySword", WeaponSkill = part[1] == "skin" and "KnightBlade" or "RustySword" })
local Lighting = game:GetService("Lighting")
Lighting.PreviewAmbient, Lighting.PreviewSun = Color3.fromRGB(150, 132, 146), Color3.fromRGB(210, 180, 164)
workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
task.wait(1)
local before = #workspace:GetDescendants()
Showcase.open({ class = CLASS, [part[1]] = part[2] })
local gui = game:GetService("Players").LocalPlayer.PlayerGui.Showcase
local cover = gui:GetChildren()[2]
while cover.Visible do
	task.wait()
end
task.wait(tonumber(part[3] or 1))
if part[4] then -- leaves again and tells what stayed behind
	Showcase.close()
	task.wait(1)
	print("open", Showcase.isOpen(), "camera", workspace.CurrentCamera.CameraType, "objects", before, #workspace:GetDescendants(), "gui", gui.Parent)
	for _, object in ipairs(workspace:GetChildren()) do
		print("  left:", object.ClassName, object.Name, #object:GetDescendants())
	end
end
return {}
