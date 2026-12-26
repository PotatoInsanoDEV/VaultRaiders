-- for gui.mjs: --mode "Shop" | "Forge" | "GuildBoard" | "Status"; a second word is the skin worn, a third one a row to touch
local screen, skin, touch = table.unpack(string.split(MODE or "Shop", " "))
client("Main")
client("SkillBar")
character(CLASS, CFrame.new(), { AwakenCharge = 63 })
DATA.OwnedWeapons = { RustySword = true, KnightBlade = true, StormCleaver = true, VoidReaper = true }
DATA.OwnedArmor = { ClothArmor = true }
DATA.OwnedSkins = { StarEater = true, Sunforged = true }
DATA.Equipment = { Weapon = "KnightBlade", Armor = "ClothArmor", Skin = skin ~= "none" and skin or nil }
DATA.Materials = { IronShard = 3 }
task.wait(1)
fire("UpdateInventory", DATA)
if screen ~= "Status" then
	game:GetService("ProximityPromptService").PromptTriggered:fire({ Name = screen .. "Prompt" })
end
task.wait(1)
if touch then
	local name = module("ItemData").NameFor(touch, CLASS)
	for _, object in ipairs(game:GetService("Players").LocalPlayer.PlayerGui.VaultRaidersUI:GetDescendants()) do
		if object:IsA("TextLabel") and object.Text == name and object.Parent:FindFirstChildOfClass("TextButton") then
			object.Parent:FindFirstChildOfClass("TextButton").Activated:fire()
			local list, above = object:FindFirstAncestorOfClass("ScrollingFrame"), 0
			for _, row in ipairs(list:GetChildren()) do
				above += row:IsA("Frame") and row.LayoutOrder < object.Parent.LayoutOrder and row.Size.Y.Offset + 10 or 0
			end
			list.CanvasPosition = Vector2.new(0, above - 30)
			break
		end
	end
end
task.wait(8)
return {}
