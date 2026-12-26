# TEMPORARY test keys. "python tools/tour.py on" adds them, "python tools/tour.py" removes them.
# 1-4 class, 5 next skin, 6 next weapon, 7 fill the awakening, 8 front camera, 9 vault, 0 catacombs, T auto-attack, G god mode
import os, sys
C, S = 'src/Client/Tour.client.lua', 'src/Server/Tour.server.lua'
SERVER = r'''-- TEMP TOUR
local remote = Instance.new("RemoteEvent")
remote.Name = "TourRemote"
remote.Parent = game:GetService("ReplicatedStorage")
local Services = script.Parent:WaitForChild("Services")
local Data = require(Services.PlayerDataService)
local Combat = require(Services.CombatService)
local Items = require(game.ReplicatedStorage.Modules.ItemData)
local Remotes = require(game.ReplicatedStorage.Modules.Remotes)
local god = {}
remote.OnServerEvent:Connect(function(player, what, value)
	local data, character = Data.Get(player), player.Character
	if what == "Class" then data.Class = value
	elseif what == "Skin" then data.Equipment.Skin = value
	elseif what == "Weapon" then data.OwnedWeapons[value] = true data.Equipment.Weapon = value
	elseif what == "Charge" then character:SetAttribute("AwakenCharge", 100) return
	elseif what == "Gold" then data.Gold += 5000
	elseif what == "God" then god[player] = not god[player] return
	end
	Combat.SetupCharacter(player, character)
	Remotes.Get("UpdateInventory"):FireClient(player, data)
end)
while task.wait(0.2) do
	for player, on in pairs(god) do
		local h = on and player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if h and h.Health > 0 then h.Health = h.MaxHealth end
	end
end
'''
CLIENT = r'''-- TEMP TOUR
local player = game.Players.LocalPlayer
local remote = game.ReplicatedStorage:WaitForChild("TourRemote")
local Modules = game.ReplicatedStorage:WaitForChild("Modules")
local Items, Remotes = require(Modules.ItemData), require(Modules.Remotes)
local skins = { "FrostWarden", "BloodEclipse", "StormPulse", "AstralNova", "Sunforged", "StarEater", "ThunderKing", "RoseThorn", "EmberSoul", "TideCaller" }
local weapons = { "FrostFang", "FlameEdge", "StormCleaver", "VoidReaper", "SolarBrand", "DragonFury", "CelestialEdge" }
local classes = { One = "Warrior", Two = "Mage", Three = "Archer", Four = "Tank" }
local s, w, auto, front = 0, 0, false, false
local function root() return player.Character and player.Character:FindFirstChild("HumanoidRootPart") end
local function enter(x)
	player.Character:PivotTo(CFrame.new(x, 4, -60))
	task.wait(2)
	local best, dist
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("ProximityPrompt") and d.Name == "PortalPrompt" then
			local at = d.Parent:IsA("Attachment") and d.Parent.WorldPosition or d.Parent.Position
			local m = (at - root().Position).Magnitude
			if not dist or m < dist then best, dist = d, m end
		end
	end
	if not best then warn("[TOUR] sem portal") return end
	best:InputHoldBegin() task.wait(best.HoldDuration + 0.3) best:InputHoldEnd()
end
game:GetService("UserInputService").InputBegan:Connect(function(input)
	local key = input.KeyCode.Name
	if classes[key] then remote:FireServer("Class", classes[key])
	elseif key == "Five" then s = s % #skins + 1 print("[TOUR] skin", skins[s]) remote:FireServer("Skin", skins[s])
	elseif key == "Six" then w = w % #weapons + 1 print("[TOUR] arma", weapons[w]) remote:FireServer("Weapon", weapons[w])
	elseif key == "Seven" then remote:FireServer("Charge")
	elseif key == "Eight" then
		front = not front
		workspace.CurrentCamera.CameraType = front and Enum.CameraType.Scriptable or Enum.CameraType.Custom
	elseif key == "Nine" then enter(-20)
	elseif key == "Zero" then enter(20)
	elseif ({ Z = "ShopPrompt", X = "ForgePrompt", C = "SpinWheelPrompt", V = "GachaPrompt", B = "GuildBoardPrompt", M = "ExitPrompt" })[key] then
		local name = ({ Z = "ShopPrompt", X = "ForgePrompt", C = "SpinWheelPrompt", V = "GachaPrompt", B = "GuildBoardPrompt", M = "ExitPrompt" })[key]
		local d = workspace:FindFirstChild(name, true)
		if not d then warn("[TOUR] sem " .. name) return end
		local at = d.Parent:IsA("Attachment") and d.Parent.WorldPosition or d.Parent.Position
		local away = (Vector3.new(0, at.Y, 0) - at).Unit * 7
		player.Character:PivotTo(CFrame.lookAt(at + away + Vector3.new(0, 1, 0), at + Vector3.new(0, 1, 0)))
		workspace.CurrentCamera.CFrame = CFrame.lookAt(at + away * 2.4 + Vector3.new(0, 6, 0), at)
		task.wait(1.5) d:InputHoldBegin() task.wait(d.HoldDuration + 0.3) d:InputHoldEnd()
	elseif key == "N" then
		local at = root().Position + Vector3.new(0, 0.5, -28)
		player.Character:PivotTo(CFrame.lookAt(at, at - Vector3.zAxis))
		workspace.CurrentCamera.CFrame = CFrame.lookAt(at + Vector3.new(0, 5, 13), at)
	elseif key == "T" then auto = not auto
	elseif key == "H" then local f = workspace:FindFirstChild("Townsfolk") if f then f.Parent = nil end
	elseif key == "G" then remote:FireServer("God") remote:FireServer("Gold")
	elseif key == "P" then print("[TOUR] fps", math.floor(1 / game:GetService("RunService").RenderStepped:Wait()), "mem", math.floor(game:GetService("Stats"):GetTotalMemoryUsageMb()), "parts", #workspace:GetDescendants())
	end
end)
game:GetService("RunService").RenderStepped:Connect(function()
	if front and root() then
		local at = root().Position + Vector3.new(0, 0.8, 0)
		workspace.CurrentCamera.CFrame = CFrame.lookAt(at + root().CFrame.LookVector * 11 + root().CFrame.RightVector * 3 + Vector3.new(0, 1.5, 0), at)
	end
end)
game:GetService("UserInputService").InputBegan:Connect(function(input, sunk)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		local list = {}
		for i, o in ipairs(player.PlayerGui:GetGuiObjectsAtPosition(input.Position.X, input.Position.Y)) do
			if i <= 7 then table.insert(list, o:GetFullName():gsub("Players.[^.]*.PlayerGui.", "") .. (o.Active and "*" or "")) end
		end
		print("[TOUR] clique", math.floor(input.Position.X), math.floor(input.Position.Y), sunk, table.concat(list, " | "))
	end
end)
while task.wait(0.2) do
	if auto and root() then
		local best, dist
		for _, m in ipairs(workspace:GetChildren()) do
			local h = m:GetAttribute("Archetype") and m.PrimaryPart and m:FindFirstChildOfClass("Humanoid")
			if h and h.Health > 0 then
				local d = (m.PrimaryPart.Position - root().Position).Magnitude
				if not dist or d < dist then best, dist = m, d end
			end
		end
		if best then
			local range = player:GetAttribute("x") or ({ Mage = 22, Archer = 24 })[player.Character:GetAttribute("Class")] or 6
			if dist > range then player.Character.Humanoid:MoveTo(best.PrimaryPart.Position) else player.Character.Humanoid:MoveTo(root().Position) end
			Remotes.Get("RequestAttack"):FireServer(best)
		end
	end
end
'''
if len(sys.argv) > 1:
    open(C, 'w', encoding='utf-8', newline='\n').write(CLIENT)
    open(S, 'w', encoding='utf-8', newline='\n').write(SERVER)
else:
    for p in (C, S):
        if os.path.exists(p): os.remove(p)
