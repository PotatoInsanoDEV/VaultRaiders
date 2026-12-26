# TEMPORARY test player appended to Main.client. "python tools/bot.py on" adds it,
# "python tools/bot.py" removes it.
import os, sys, re
p='\\\\?\\'+os.path.abspath('src/Client/Main.client.lua')
s=open(p,encoding='utf-8').read()
s=re.sub(r'\n-- TEMP BOT\n.*?-- END BOT\n','',s,flags=re.S)
BOT=r'''
-- TEMP BOT
task.spawn(function()
	local function log(...) print("[BOT]", ...) end
	local lastTitle, status = "", {}
	Remotes.Get("Notify").OnClientEvent:Connect(function(text) log("aviso:", text) end)
	Remotes.Get("WaveStatus").OnClientEvent:Connect(function(info)
		status = info
		if info.Title ~= lastTitle then
			lastTitle = info.Title
			log("estado:", info.Title, "nv", data and data.Level, "ouro", data and data.Gold)
		end
	end)
	local function character() return player.Character end
	local function root() return character() and character():FindFirstChild("HumanoidRootPart") end
	local function alive()
		local h = character() and character():FindFirstChildOfClass("Humanoid")
		return h ~= nil and h.Health > 0
	end
	local function go(position, look)
		if root() then character():PivotTo(CFrame.lookAt(position, Vector3.new(look.X, position.Y, look.Z))) end
	end
	local function use(name, near)
		local best, dist
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("ProximityPrompt") and d.Name == name then
				local at = d.Parent:IsA("Attachment") and d.Parent.WorldPosition or d.Parent.Position
				local m = (at - near).Magnitude
				if not dist or m < dist then best, dist = d, m end
			end
		end
		if not best then log("ERRO sem prompt", name) return false end
		local at = best.Parent:IsA("Attachment") and best.Parent.WorldPosition or best.Parent.Position
		go(Vector3.new(at.X, 4, at.Z + 6), at)
		task.wait(1.5)
		best:InputHoldBegin()
		task.wait(best.HoldDuration + 0.3)
		best:InputHoldEnd()
		task.wait(1.5)
		return true
	end
	repeat task.wait(0.5) until data
	task.wait(5)
	Remotes.Get("RequestChooseClass"):FireServer("Warrior")
	repeat task.wait(0.5) until data.Class and alive()
	task.wait(5)

	log("FOTO andar")
	local walkStart = os.clock()
	local walking = RunService.Stepped:Connect(function()
		local r, h = root(), character() and character():FindFirstChildOfClass("Humanoid")
		if not r or not h then return end
		local a = (os.clock() - walkStart) * 0.5
		h:Move(Vector3.new(math.cos(a), 0, math.sin(a)))
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Scriptable
		local side = a * 0.7
		camera.CFrame = CFrame.lookAt(r.Position + (r.CFrame * CFrame.Angles(0, side, 0)).LookVector * 11 + Vector3.new(0, 2, 0), r.Position + Vector3.new(0, 0.4, 0))
	end)
	task.wait(8)
	walking:Disconnect()
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	log("FOTO roleta")
	use("SpinWheelPrompt", Vector3.zero)
	task.wait(10)

	local deaths = 0
	local function fight(label, portal, finished, advance)
		go(Vector3.new(0, 4, -45), Vector3.new(0, 4, -68))
		task.wait(4)
		log("entrando em", label)
		if not use("PortalPrompt", portal) then return end
		local started, lastHit, lastReport = os.clock(), os.clock(), 0
		while task.wait(0.35) do
			if finished() then log(label, "CONCLUIDO em", math.floor(os.clock() - started), "s") break end
			if os.clock() - started > 330 then log("ERRO tempo esgotado", label) break end
			if not alive() then
				deaths += 1
				log("MORREU em", status.Title, "mortes", deaths)
				repeat task.wait(1) until alive()
				task.wait(3)
				if deaths >= 2 then break end
				use("PortalPrompt", portal)
				continue
			end
			local r = root()
			local best, dist
			for _, model in ipairs(workspace:GetChildren()) do
				if model:GetAttribute("Archetype") and model.PrimaryPart and r then
					local m = (model.PrimaryPart.Position - r.Position).Magnitude
					if m < 140 and (not dist or m < dist) then best, dist = model, m end
				end
			end
			if best then
				lastHit = os.clock()
				local at = best.PrimaryPart.Position
				local away = Vector3.new(r.Position.X - at.X, 0, r.Position.Z - at.Z)
				away = away.Magnitude > 0.1 and away.Unit or Vector3.zAxis
				go(Vector3.new(at.X, r.Position.Y, at.Z) + away * 6, at)
				Remotes.Get("RequestAttack"):FireServer(best)
				Remotes.Get("RequestAbility"):FireServer()
				Remotes.Get("RequestUltimate"):FireServer()
			elseif advance and os.clock() - lastHit > 2 then
				go(r.Position + Vector3.new(-r.Position.X - 2000, 0, -9), r.Position + Vector3.new(0, 0, -99))
				lastHit = os.clock() - 1.5
			end
			if os.clock() - lastReport > 20 then
				lastReport = os.clock()
				local h = character():FindFirstChildOfClass("Humanoid")
				log("vida", math.floor(h.Health), "alvo", best and best.Name, "restam", status.Remaining, "pos", r.Position)
			end
		end
	end

	fight("Cofre", Vector3.new(-20, 0, -68), function() return status.Wave == 5 end)
	if alive() then use("ExitPrompt", root().Position) end
	task.wait(3)
	deaths = 0
	fight("Catacumbas", Vector3.new(20, 0, -68), function() return status.Title == "VITÓRIA!" end, true)
	task.wait(18)

	go(Vector3.new(0, 4, -45), Vector3.new(0, 4, -68))
	task.wait(4)
	log("FOTO gacha, ouro", data.Gold, "nv", data.Level)
	use("GachaPrompt", Vector3.zero)
	task.wait(12)

	log("loja: comprando KnightBlade, ouro", data.Gold)
	Remotes.Get("RequestBuyItem"):FireServer("Weapons", "KnightBlade")
	task.wait(1.5)
	Remotes.Get("RequestEquipItem"):FireServer("Weapons", "KnightBlade")
	task.wait(1.5)
	Remotes.Get("RequestCraftItem"):FireServer("VoidReaper")
	task.wait(1.5)
	Remotes.Get("RequestCreateGuild"):FireServer("Testadores")
	task.wait(4)
	log("FIM nv", data.Level, "ouro", data.Gold)
end)
-- END BOT
'''
if len(sys.argv)>1: s+=BOT
open(p,'w',encoding='utf-8',newline='\n').write(s)
