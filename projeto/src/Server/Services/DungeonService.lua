-- Portals, teleporting, party membership and dungeon reset. Each dungeon has one
-- shared session per server: it starts when the first player enters and resets
-- as soon as nobody is left (everyone died, left or walked out).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DungeonData = require(ReplicatedStorage.Modules.DungeonData)
local Remotes = require(ReplicatedStorage.Modules.Remotes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EnemySpawner = require(script.Parent.EnemySpawner)
local EventService = require(script.Parent.EventService)

local runners = {
	Wave = require(script.Parent.WaveService),
	Rooms = require(script.Parent.RoomService),
}

local WorldFolder = script.Parent.Parent.World
local WorldKit = require(WorldFolder.WorldKit)

local DungeonService = {}

local sessions = {} -- [id] = session
local memberOf = {} -- [player] = session
local travelling = {} -- [player] = true while teleporting

local Session = {}
Session.__index = Session

function Session:memberList()
	local list = {}
	for player in pairs(self.members) do
		table.insert(list, player)
	end
	return list
end

function Session:healMembers()
	for player in pairs(self.members) do
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			humanoid.Health = humanoid.MaxHealth
		end
	end
end

function Session:partyScale()
	return 1 + 0.45 * math.max(0, #self:memberList() - 1)
end

function Session:aliveCount()
	local count = 0
	for model in pairs(self.enemies) do
		if model.Parent then
			count += 1
		else
			self.enemies[model] = nil
		end
	end
	return count
end

function Session:spawn(archetypeName, cframe, options)
	local canTarget = options.CanTarget
	options.CanTarget = function(player)
		return self.members[player] == true and (not canTarget or canTarget(player))
	end
	options.OnDied = function(model)
		self.enemies[model] = nil
		if self.onEnemyDied then
			self.onEnemyDied()
		end
	end
	local model = EnemySpawner.Spawn(archetypeName, cframe, options)
	if model then
		self.enemies[model] = true
	end
end

function Session:broadcast(info)
	self.lastStatus = info
	for player in pairs(self.members) do
		Remotes.Get("WaveStatus"):FireClient(player, info)
	end
end

function Session:notify(text, kind)
	for player in pairs(self.members) do
		Remotes.Get("Notify"):FireClient(player, text, kind)
	end
end

function Session:reward(reward, updateStats)
	for player in pairs(self.members) do
		local data = PlayerDataService.Get(player)
		if data then
			EnemySpawner.Reward(player, data, reward)
			updateStats(data.Stats)
			Remotes.Get("UpdateInventory"):FireClient(player, data)
		end
	end
end

local function setGate(gate, open)
	gate.CanCollide = not open
	gate.CanQuery = not open
	gate.Transparency = open and 1 or gate:GetAttribute("ClosedTransparency")
	for _, child in ipairs(gate:GetChildren()) do
		if child:IsA("ParticleEmitter") or child:IsA("Light") then
			child.Enabled = not open
		end
	end
end

function Session:openGate(index)
	local gate = self.layout.Gates and self.layout.Gates[index]
	if gate then
		setGate(gate, true)
		self:notify("O portão se abriu!", "success")
	end
end

local function cityStatus(player)
	Remotes.Get("WaveStatus"):FireClient(player, {
		Wave = 0,
		Remaining = 0,
		InCity = true,
		Title = "CIDADE DE AURORA",
		Subtitle = "Escolha um portal ao norte",
	})
end

local function teleport(player, cframe)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false
	end
	travelling[player] = true
	pcall(function()
		player:RequestStreamAroundAsync(cframe.Position, 5)
	end)
	travelling[player] = nil
	if player.Character ~= character or humanoid.Health <= 0 then
		return false
	end
	character:PivotTo(cframe)
	return true
end

local function resetSession(session)
	if session.thread and session.thread ~= coroutine.running() then
		task.cancel(session.thread)
	end
	session.thread = nil
	for model in pairs(session.enemies) do
		model:Destroy()
	end
	table.clear(session.enemies)
	session.onEnemyDied = nil
	session.lastStatus = nil
	session.finished = false
	session.checkpoint = session.layout.Entry
	for _, gate in ipairs(session.layout.Gates or {}) do
		setGate(gate, false)
	end
end

local function removeMember(player)
	local session = memberOf[player]
	if not session then
		return
	end
	memberOf[player] = nil
	session.members[player] = nil
	if player.Parent then
		cityStatus(player)
	end
	if not next(session.members) then
		resetSession(session)
	end
end

local function returnToCity(player)
	local session = memberOf[player]
	if not session then
		return
	end
	local portal = session.def.PortalPosition
	removeMember(player)
	local from = Vector3.new(portal.X * 0.25, 4, portal.Z + 30) -- in the open, away from the trees
	teleport(player, CFrame.lookAt(from, Vector3.new(0, from.Y, 0)))
end

local function startRun(session)
	session.thread = task.spawn(function()
		runners[session.def.Type].Run(session)
		-- only finite dungeons get here
		session.thread = nil
		for _, player in ipairs(session:memberList()) do
			task.spawn(returnToCity, player)
		end
	end)
end

local function enter(player, session)
	local data = PlayerDataService.Get(player)
	if not data or not data.Class then
		Remotes.Get("Notify"):FireClient(player, "Escolha uma classe primeiro.", "warning")
		return
	end
	if memberOf[player] or travelling[player] then
		return
	end
	if session.finished then
		Remotes.Get("Notify"):FireClient(player, "A masmorra está sendo reiniciada. Aguarde.", "warning")
		return
	end
	if not teleport(player, session.checkpoint) or session.finished then
		return
	end
	memberOf[player] = session
	session.members[player] = true
	Remotes.Get("Notify"):FireClient(player, session.def.Name, "info")
	if not session.thread then
		startRun(session)
	elseif session.lastStatus then
		Remotes.Get("WaveStatus"):FireClient(player, session.lastStatus)
	end
end

local function watchPlayer(player)
	local function onCharacter(character)
		removeMember(player) -- every respawn happens in the city
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid then
			humanoid.Died:Connect(function()
				removeMember(player)
			end)
		end
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

function DungeonService.Start()
	for _, def in ipairs(DungeonData) do
		local layout = require(WorldFolder[def.Builder]).Build(def)
		local session = setmetatable({
			def = def,
			layout = layout,
			members = {},
			enemies = {},
			checkpoint = layout.Entry,
			finished = false,
		}, Session)
		sessions[def.Id] = session

		local portalPrompt = WorldKit.portal(def.PortalPosition, def.Color, def.Name, def.Subtitle, "Entrar", "PortalPrompt")
		portalPrompt.Triggered:Connect(function(player)
			enter(player, session)
		end)

		local exitPrompt = WorldKit.portal(layout.ExitPosition, Color3.fromRGB(255, 196, 90), "Voltar à Cidade", "", "Sair", "ExitPrompt")
		exitPrompt.Triggered:Connect(function(player)
			if memberOf[player] == session then
				returnToCity(player)
			end
		end)
	end

	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in ipairs(Players:GetPlayers()) do
		watchPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		removeMember(player)
		travelling[player] = nil
	end)
	EventService.Start()
end

return DungeonService
