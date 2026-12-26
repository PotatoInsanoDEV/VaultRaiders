-- for gui.mjs: --mode "Window" (default), "Locked", "Confirm" or "Request". The save shown is made up.
local remotes = Instance.new("Folder")
remotes.Name = "TradeRemotes"
for _, name in ipairs({ "TradeAction", "TradeEvent" }) do
	local event = Instance.new("RemoteEvent")
	event.Name, event.Parent = name, remotes
end
remotes.Parent = game:GetService("ReplicatedStorage")
character(CLASS, CFrame.new(), { AwakenCharge = 63 })
client("Main")
client("SkillBar")
client("Trade")
DATA.OwnedWeapons, DATA.OwnedArmor, DATA.OwnedSkins = { RustySword = true }, { ClothArmor = true }, {}
task.wait(1)
fire("UpdateInventory", DATA)
local function tell(...)
	remotes.TradeEvent.OnClientEvent:fire(...)
end
local mode = MODE or "Window"
if mode == "Request" then
	tell("request", { From = "MariaClara_Lendaria", UserId = 7, Seconds = 15 })
	task.wait(7)
	return {}
end
local locked = mode ~= "Window"
tell("state", {
	Partner = "MariaClara_Lendaria", Version = 3, Level = 12, Gold = 18450,
	Inventory = {
		{ Category = "Armor", Id = "ChainmailArmor", Owned = 1 },
		{ Category = "Armor", Id = "ClothArmor", Owned = 1, Blocked = "Item inicial" },
		{ Category = "Materials", Id = "DragonScale", Owned = 4 },
		{ Category = "Materials", Id = "IronShard", Owned = 128 },
		{ Category = "Skins", Id = "SlateMist", Owned = 1 },
		{ Category = "Weapons", Id = "FrostFang", Owned = 1, Skill = "FrostFang" },
		{ Category = "Weapons", Id = "KnightBlade", Owned = 1, Blocked = "Equipado" },
		{ Category = "Weapons", Id = "VoidReaper", Owned = 1, Skill = "FlameEdge", Blocked = "O outro já possui" },
	},
	Mine = { Gold = 1250, Items = { { Category = "Materials", Id = "IronShard", Amount = 40 }, { Category = "Skins", Id = "SlateMist", Amount = 1 } } },
	Theirs = { Gold = 0, Items = { { Category = "Weapons", Id = "StormCleaver", Amount = 1 }, { Category = "Materials", Id = "VoidCrystal", Amount = 2 } } },
	MyLock = locked, TheirLock = locked, MyConfirm = false, TheirConfirm = mode == "Confirm",
	Countdown = mode == "Locked" and 20 or mode == "Confirm" and 0 or nil,
})
task.wait(8)
return {}
