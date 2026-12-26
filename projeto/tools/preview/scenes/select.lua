-- for gui.mjs: the class screen; --mode Mage chooses that hero, "Mage see" also presses
-- his VER (add --world), "Mage back" returns from there. Draw it with --noclass.
local mode = string.split(MODE or "", " ")
client("Main")
workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
task.wait(9)
for _, object in ipairs(game:GetService("Players").LocalPlayer.PlayerGui.VaultRaidersClassSelect:GetDescendants()) do
	if MODE and object:IsA("TextLabel") and object.Text == string.upper(module("ClassData")[mode[1]].DisplayName) then
		object.Parent.Activated:fire()
	end
end
task.wait(1)
if mode[2] then
	local player = game:GetService("Players").LocalPlayer
	for _, object in ipairs(player.PlayerGui.VaultRaidersClassSelect:GetDescendants()) do
		if object:IsA("TextLabel") and object.Text == "VER" then
			object.Parent.Activated:fire()
		end
	end
	task.wait(12)
	print("showing", module("Showcase").isOpen(), "class screen", player.PlayerGui.VaultRaidersClassSelect.Enabled)
	if mode[2] == "back" then
		module("Showcase").close()
		task.wait(2)
		print("showing", module("Showcase").isOpen(), "class screen", player.PlayerGui.VaultRaidersClassSelect.Enabled)
	end
end
return {}
