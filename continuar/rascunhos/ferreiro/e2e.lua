local Services = game:GetService("ServerScriptService").Server.Services
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local ItemData = require(RS.Modules.ItemData)
local WP = require(RS.Modules.WeaponPower)
local me = game:GetService("Players").LocalPlayer
local Store = require(Services.PlayerDataService)
require(Services.BlacksmithService)
require(Services.ShopService)
require(Services.SkillAltarService)
local body = character(CLASS, CFrame.new(), {})
local save = Store.Get(me)
save.Class, save.Gold, save.Level = CLASS, 1e7, 60
save.OwnedWeapons = { RustySword = true, KnightBlade = true, StormCleaver = true, CelestialEdge = true }
save.Equipment = { Weapon = "StormCleaver", Armor = "ClothArmor" }
local function push() RS.Remotes.UpdateInventory:FireClient(me, save) end
local function rich(n) return { IronShard = n, MysticDust = n, DragonScale = n, VoidCrystal = n } end
save.Materials = rich(9999)
local folder = Instance.new("Folder") folder.Name = "TradeRemotes" folder.Parent = RS
for _, name in ipairs({ "TradeAction", "TradeEvent" }) do local e = Instance.new("RemoteEvent") e.Name = name e.Parent = folder end
local Paint = module("PaintKit")
local real = Paint.canvas
if MODE ~= "toast" then Paint.canvas = function() return real(2, 2) end end
local Kit = module("HudKit")
client("Main") client("Blacksmith") client("SkillAltar") client("Trade") client("Spin") client("Passives")
task.wait(1) push() task.wait(0.3)
local prompts = game:GetService("ProximityPromptService").PromptTriggered
local gui = me.PlayerGui.Blacksmith
local bad = 0
local function check(ok, text)
	if not ok then bad += 1 end
	print((ok and "  ok   " or " FAIL  ") .. text)
end
local function trigger(name) prompts:fire({ Name = name }) task.wait(0.25) end
local function opened() return #gui:GetChildren() > 0 end
local function open() if not opened() then trigger("ForgePrompt") end end
local function press(name) gui:FindFirstChild(name, true).Activated:fire() end
local function texts(object)
	local list = {}
	for _, d in ipairs(object:GetDescendants()) do
		if d:IsA("TextLabel") then table.insert(list, d.Text) end
	end
	return list
end
local function has(text)
	for _, t in ipairs(texts(gui)) do if t == text then return true end end
	return false
end
local function price(name)
	local list = texts(gui:FindFirstChild(name, true))
	for _, t in ipairs(list) do if string.match(t, "^[%d%.]+$") then return tonumber((string.gsub(t, "%.", ""))), list end end
end
local function count(name)
	for _, t in ipairs(texts(gui:FindFirstChild(name, true))) do local n = string.match(t, "^%+(%d+)$") if n then return tonumber(n) end end
end

----------------------------------------------------------------
if MODE == "toast" then
	save.WeaponLevels, save.WeaponRefine = { StormCleaver = 12 }, { StormCleaver = 3 }
	push() open() task.wait(16)
	press("One") press("One") task.wait(1.2) return {}
end
open()
check(opened() and Kit.Busy, "opens")
local rng = Random.new(5)
local wrong = 0
for round = 1, 40 do
	local id = "StormCleaver"
	local r = rng:NextInteger(0, 10)
	save.WeaponRefine, save.WeaponLevels = { [id] = r }, { [id] = rng:NextInteger(1, WP.Cap(r) - 1) }
	save.Gold = rng:NextInteger(100, rng:NextNumber() < 0.5 and 4000 or 90000)
	push() task.wait(1.2)
	local name = ({ "One", "Ten", "Most" })[round % 3 + 1]
	local cost, n = price(name), name == "Ten" and count(name) or name == "One" and 1 or nil
	local gold, was = save.Gold, WP.Level(save, id)
	press(name) task.wait(1.4)
	local grew = WP.Level(save, id) - was
	if gold >= WP.LevelCost(id, was) then
		if gold - save.Gold ~= cost or (n and n ~= grew) then wrong += 1 print(name, "shown", cost, n, "server", gold - save.Gold, grew) end
	elseif save.Gold ~= gold then wrong += 1 end
end
check(wrong == 0, "40 random purchases: price and number on the button = what the server took")
wrong = 0
press("TabRefine")
for r = 0, 9 do
	save.WeaponRefine, save.WeaponLevels, save.Gold, save.Materials = { StormCleaver = r }, { StormCleaver = 5 }, 1e6, rich(500)
	push() task.wait(1.2)
	local cost = price("RefineNow")
	press("RefineNow") task.wait(4.5)
	if 1e6 - save.Gold ~= cost or WP.Refine(save, "StormCleaver") ~= r + 1 then wrong += 1 print("refine", r, cost, 1e6 - save.Gold) end
end
check(wrong == 0, "ten refines cost what the button says")

-- gold that arrives while the order is on its way
press("TabLevel")
RS:SetAttribute("Lag", 0.3)
save.WeaponRefine, save.WeaponLevels = { StormCleaver = 10 }, { StormCleaver = 5 }
save.Gold = 0 for l = 5, 8 do save.Gold += WP.LevelCost("StormCleaver", l) end
push() task.wait(1.5)
local n = count("Ten")
press("Ten") task.wait(0.1) save.Gold += 200000 task.wait(2)
check(WP.Level(save, "StormCleaver") - 5 == n, "button '+" .. n .. "' while gold comes in: bought " .. WP.Level(save, "StormCleaver") - 5)
save.WeaponLevels, save.Gold = { StormCleaver = 5 }, 3000 push() task.wait(1.5)
n = price("Most") press("Most") task.wait(0.1) save.Gold += 200000 task.wait(2)
check(203000 - save.Gold == n, "the price on MAXIMO while gold comes in: " .. n .. " paid " .. 203000 - save.Gold)

-- a warning about something else while refining to +4
save.WeaponRefine, save.Gold = { StormCleaver = 3 }, 1e6
press("TabRefine") push() task.wait(1.5)
press("RefineNow") task.wait(0.1) fire("Notify", "Alguém recusou a troca.", "warning") task.wait(0.05)
press("RefineNow") task.wait(1.4)
check(has("REFINO +4!"), "a foreign warning does not swallow the celebration") 
task.wait(4)
check(WP.Refine(save, "StormCleaver") == 4, "nor lets a second click refine twice: +" .. WP.Refine(save, "StormCleaver"))
-- answers later than the patience
RS:SetAttribute("Lag", 2.5)
save.WeaponRefine = { StormCleaver = 0 } save.WeaponLevels = { StormCleaver = 1 }
push() task.wait(3) press("TabLevel")
press("One") task.wait(7)
check(WP.Level(save, "StormCleaver") == 2, "5 s of lag: one level, not lost, not doubled")
RS:SetAttribute("Lag", 0.05)

-- resized while the server thinks
press("One") gui:GetPropertyChangedSignal("AbsoluteSize"):fire() task.wait(1.5)
check(opened() and WP.Level(save, "StormCleaver") == 3 and has("NÍVEL 3"), "turned the phone while the hammer falls")

-- sold on the anvil, by the real shop
press("KnightBlade") task.wait(0.3)
save.WeaponLevels.KnightBlade, save.WeaponRefine.KnightBlade = 9, 2
push() task.wait(0.5)
press("One") RS.Remotes.RequestSellItem:FromClient("Weapons", "KnightBlade") task.wait(2)
check(opened() and WP.Level(save, "KnightBlade") == 1 and not (save.WeaponLevels.KnightBlade), "sold while the hammer falls: nothing remembered")
press("One") task.wait(1)

press("One") press("One") press("One")
press("TabForge") task.wait(0.4)
check(not opened() and Kit.Busy and me.PlayerGui.VaultRaidersUI and Kit.OpenForge ~= nil, "FORJAR shows the recipes")
trigger("ForgePrompt") check(opened() and Kit.Busy, "and the prompt comes back to the smith")
---------------------------------------------------------------- windows of the others
for _, other in ipairs({ "ShopPrompt", "GuildBoardPrompt", "SpinWheelPrompt", "GachaPrompt", "SkillAltarPrompt", "PortalPrompt", "ExitPrompt", "TradePrompt" }) do
	open()
	trigger(other)
	local free = other == "PortalPrompt" or other == "ExitPrompt" or other == "TradePrompt"
	check(not opened() and Kit.Busy == not free, other .. ": ours closed, Busy=" .. tostring(Kit.Busy))
	trigger("ForgePrompt")
	check(opened() and Kit.Busy, "  and back to the smith")
	body.HumanoidRootPart.CFrame = CFrame.new(90, 3, 0) task.wait(1)
	check(not Kit.Busy and not opened(), "  walked away: free, Busy=" .. tostring(Kit.Busy))
	body.HumanoidRootPart.CFrame = CFrame.new(0, 3, 0) task.wait(0.1)
	Kit.ClosePanel()
end
open()
local events = RS.TradeRemotes and RS.TradeRemotes:FindFirstChild("TradeEvent")
if events then
	events.OnClientEvent:fire("state", { Partner = "Bia", Version = 1, Level = 5, Gold = 5, Inventory = {}, Mine = { Gold = 0, Items = {} }, Theirs = { Gold = 0, Items = {} } })
	task.wait(0.2) check(not opened() and Kit.Busy, "trade opens over it")
	events.OnClientEvent:fire("closed") task.wait(0.2) check(not Kit.Busy, "trade closed: free")
end

---------------------------------------------------------------- leaks
task.wait(6)
local function open_close(k) for _ = 1, k do open() task.wait(0.4) press("TabRefine") press("CelestialEdge") press("StormCleaver") task.wait(0.3) trigger("PortalPrompt") end task.wait(3) end
open_close(2)
local loops, tweens, toplevel = Run:Loops(), Run:Tweens(), #me.PlayerGui:GetDescendants()
open_close(10)
print("render loops", loops, Run:Loops(), "tweens", tweens, Run:Tweens(), "gui objects", toplevel, #me.PlayerGui:GetDescendants())
check(Run:Loops() == loops, "no render loop left behind")
check(#me.PlayerGui:GetDescendants() <= toplevel + 5, "no pictures left behind")
print(bad == 0 and "ALL GOOD" or bad .. " FAILED")
return {}
