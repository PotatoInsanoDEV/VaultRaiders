-- The people of Aurora: who mind the stations and who stroll about. Drawn and moved on this
-- device alone, without collisions, Humanoid or physics (bodies in Heroes/Folk, gestures in
-- Heroes/Habits). They turn their heads, greet whoever comes near and give a tip or two.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Heroes = script.Parent:WaitForChild("Heroes")
local Folk = require(Heroes:WaitForChild("Folk"))
local Habits = require(Heroes:WaitForChild("Habits"))
local HudKit = require(script.Parent:WaitForChild("HudKit"))
local SpeechBubble = require(script.Parent:WaitForChild("SpeechBubble"))
local CityPlan = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("CityPlan"))

local player = Players.LocalPlayer
local v3 = Vector3.new

local SEEN, SEEN_WALKING = 85, 62 -- studs from the camera within which somebody is there at all
local SMOOTH = 42 -- within it they move every frame, beyond it every third
local LOOK = 20 -- they follow the player with their eyes
local HELLO = 13 -- they greet
local EARSHOT = 19 -- their words can be read
local INKED = 2 -- outlines, for the nearest ones only: Roblox draws about 31 in all
local MEMORY = 30 -- seconds without company before they greet again

---------------------------------------------------------------- who, where and what they say
local TURN = CFrame.Angles(0, math.pi, 0) -- keepers look along +Z, bodies along -Z
local shop, forge, guild = CityPlan.Market.Keepers.Shop, CityPlan.Market.Keepers.Forge, CityPlan.Market.Keepers.Guild

-- Points of a ring, for those who go round it.
local function ring(centre, radius, count, first)
	local list = {}
	for i = 0, count - 1 do
		local a = math.rad(first + i * 360 / count)
		list[i + 1] = { centre + v3(math.sin(a) * radius, 0, math.cos(a) * radius) }
	end
	return list
end

-- Route = points in order, each with what they look at while they rest there; Rests = for how
-- many seconds. Speed in studs per second, Step = studs per step.
local PEOPLE = {
	{
		Id = "Bia", Name = "Bia", Stand = shop * TURN,
		Hello = { "Oi, oi! Hoje o arsenal está tinindo!", "Você voltou! Vem ver as novidades!" },
		Tips = {
			"Arma mais forte pede nível mais alto. Volte sempre que subir!",
			"Uma boa armadura aumenta a sua vida. Não vá só de coragem!",
			"Visuais mudam a aparência, não a força. Mas que ficam lindos, ficam!",
			"Juntou ouro no cofre? Gaste comigo antes que ele fuja!",
		},
	},
	{
		-- a step aside, so that the hammer falls on the anvil of the counter
		Id = "Brasa", Name = "Mestre Brasa", Stand = forge * CFrame.new(0.7, 0, 0) * TURN * CFrame.Angles(0, math.rad(-37), 0), Sparks = forge * v3(-2.6, 4.75, 2.75),
		Hello = { "Hum! Chegue perto, o fogo não morde.", "De volta? Então trouxe material!" },
		Tips = {
			"Escama de Dragão? Só o Senhor da Guerra carrega. Vá buscar!",
			"Capangas e Saqueadores largam Fragmentos de Ferro. Guarde todos.",
			"O Ceifador do Vazio pede escamas, cristais e muito Pó Místico.",
			"A Placa do Vazio é a minha obra-prima. Leva dez Fragmentos de Ferro.",
		},
	},
	{
		Id = "Iris", Name = "Conselheira Íris", Stand = guild * TURN,
		Hello = { "Bem-vindo à Casa das Guildas.", "Um momento... pronto, já anotei a sua visita." },
		Tips = {
			"Funde a sua guilda: basta um nome de 3 a 20 letras.",
			"O banco da guilda guarda ouro para todos os membros.",
			"No Cofre de Cristal, um chefe aparece a cada quatro ondas.",
			"Chefes derrotados no Cofre rendem gemas. Está nos meus registros.",
		},
	},
	{
		Id = "Astra", Name = "Astra", Stand = CityPlan.Plaza.Keepers.Capsules * TURN,
		Hello = { "As estrelas disseram que você viria...", "Eu já sabia que era você." },
		Tips = {
			"Três em cada cem cápsulas guardam algo Lendário...",
			"Visual repetido? As estrelas devolvem parte do seu ouro.",
			"A roleta gira de graça a cada trinta minutos. O destino é generoso.",
			"Vejo catacumbas... e um Guardião Estelar esperando na última sala.",
		},
	},
	{
		Id = "Teo", Name = "Téo", Speed = 7.5, Step = 2.3, Rests = { [3] = 4, [9] = 5 }, Route = ring(CityPlan.Plaza.Fountain.At, 14, 12, 40),
		Hello = { "Opa! Carta pra você? Não... hoje não!", "Com licença, entrega urgente!" },
		Tips = {
			"Quer trocar itens? É só chegar perto de outro jogador!",
			"O círculo de trocas fica depois da fonte, do lado da forja.",
			"Os portais ficam no fim da avenida. Eu não entro lá, não!",
			"No Cofre de Cristal, sua vida volta inteira entre as ondas!",
		},
	},
	{
		Id = "Flora", Name = "Dona Flora", Speed = 3.2, Step = 1.5, Rests = { 9, 0, 11 },
		Route = { { v3(-21, 0, 13) }, { v3(-26, 0, 17.5) }, { v3(-25.6, 0, 25.4), v3(-30, 0, 28) }, { v3(-22.5, 0, 19) } },
		Hello = { "Bom dia, meu bem! Aceita uma flor?", "Olha só quem veio passear!" },
		Tips = {
			"O palco é para exibir o seu visual. Suba lá e brilhe!",
			"Seu despertar enche durante a luta. Guarde para o chefe!",
			"Descanse na praça, meu bem. Os monstros sabem esperar.",
		},
	},
	{
		Id = "Rui", Name = "Sentinela Rui", Speed = 3.6, Step = 2, Rests = { 12, 0, 12, 0 },
		Route = { { v3(-9, 0, -64), v3(-9, 0, -40) }, { v3(0, 0, -62) }, { v3(9, 0, -64), v3(9, 0, -40) }, { v3(0, 0, -65.5) } },
		Hello = { "Alto! Ah, é você. Pode passar.", "Portais em ordem. Prossiga com cuidado." },
		Tips = {
			"Cofre de Cristal: ondas sem fim e um chefe a cada quatro.",
			"As Catacumbas têm salas em sequência. Limpe uma para abrir a outra.",
			"O Guardião Estelar paga em ouro, gemas e uma Escama de Dragão.",
			"Lute ao lado de aliados. Sozinho, até eu penso duas vezes.",
		},
	},
}

---------------------------------------------------------------- arriving
local home = Instance.new("Folder")
home.Name = "Townsfolk"
home.Parent = workspace

local sparks = Instance.new("ParticleEmitter")
sparks.Enabled, sparks.LightEmission, sparks.Color = false, 1, ColorSequence.new(Color3.fromRGB(255, 214, 120), Color3.fromRGB(255, 96, 20))
sparks.Size = NumberSequence.new(0.34, 0)
sparks.Lifetime, sparks.Speed = NumberRange.new(0.25, 0.6), NumberRange.new(8, 17)
sparks.SpreadAngle, sparks.Acceleration = Vector2.new(70, 70), v3(0, -42, 0)

local inks = {}
for i = 1, INKED do
	local ink = Instance.new("Highlight")
	ink.FillTransparency, ink.OutlineColor, ink.DepthMode, ink.Enabled = 1, Color3.fromRGB(20, 10, 26), Enum.HighlightDepthMode.Occluded, false
	ink.Parent = home
	inks[i] = ink
end

local crowd = {} -- those whose body is ready

local function arrive(def, index)
	local someone = Folk.create(def.Id)
	local self = {
		def = def, someone = someone, clock = index * 3.7, frame = index,
		greet = 0, greeting = -math.huge, met = -math.huge, turn = 0, tilt = 0, walk = 0, stride = 0, rest = 0, owed = 0, tip = 0, hello = 0,
		height = Folk.People[def.Id].height,
	}
	if def.Route then
		local from, to = def.Route[1][1], def.Route[2][1]
		self.at, self.goal, self.facing, self.floor = from, 2, to, CFrame.lookAt(from, to)
	else
		self.at, self.floor = def.Stand.Position, def.Stand
	end
	if def.Sparks then
		local anvil = Instance.new("Part")
		anvil.Name, anvil.Size, anvil.CFrame, anvil.Transparency = "Sparks", v3(0.4, 0.1, 0.4), CFrame.new(def.Sparks), 1
		anvil.Anchored, anvil.CanCollide, anvil.CanQuery, anvil.CanTouch = true, false, false, false
		anvil.Parent = someone.model
		sparks.Parent = anvil
		self.blows = Habits.blows(self.clock)
	end
	someone.model.Name = def.Id
	Folk.pose(someone, self.floor, Habits.pose(def.Id, self.clock, {}))
	table.insert(crowd, self)
end

---------------------------------------------------------------- a day in town
local function approach(value, goal, dt, speed)
	return value + (goal - value) * (1 - math.exp(-dt * speed))
end

-- `company` = where the player stands when he is close enough to stop for.
local function walk(self, dt, company)
	local def = self.def
	local place = def.Route[self.goal]
	local speed = 0
	if company then
		self.facing = company
	elseif self.rest > 0 then
		self.facing = place[2] or self.facing
		self.rest -= dt
		if self.rest <= 0 then
			self.goal = self.goal % #def.Route + 1
		end
	else
		local way = place[1] - self.at
		local far = way.Magnitude
		self.facing = place[1]
		if far > def.Speed * dt + 0.05 then
			speed = def.Speed
			self.at += way / far * speed * dt
		else
			self.rest = def.Rests[self.goal] or 0
			if self.rest == 0 then
				speed = def.Speed
				self.goal = self.goal % #def.Route + 1
			end
		end
	end
	self.walk = approach(self.walk, speed > 0 and 1 or 0, dt, 7)
	self.stride += speed * dt * math.pi / def.Step
	local way = (self.facing - self.at) * v3(1, 0, 1)
	local heading = self.floor.Rotation
	if way.Magnitude > 0.3 then
		heading = heading:Lerp(CFrame.lookAt(Vector3.zero, way), 1 - math.exp(-dt * 4.5))
	end
	self.floor = heading + self.at
end

-- `body` = position of the local player or nil.
local function think(self, dt, now, body)
	self.clock += dt
	local def = self.def
	local near = body and (body - self.at).Magnitude or math.huge
	self.near = near
	if near < HELLO then
		if now - self.met > MEMORY then
			self.greeting, self.fresh = now, true
		end
		self.met = now
	end
	local greets = now - self.greeting < 2.6
	self.greet = approach(self.greet, greets and 1 or 0, dt, 7)
	if def.Route then
		walk(self, dt, near < 7 and body * v3(1, 0, 1) or nil)
	end
	-- the head follows the player, unless he stands behind; Brasa minds his iron
	local turn, tilt = 0, 0
	if near < LOOK and (greets or not def.Sparks) then
		local to = self.floor:PointToObjectSpace(body + v3(0, 1.6, 0)) - v3(0, self.height * 0.88, 0)
		local yaw = math.deg(math.atan2(-to.X, -to.Z))
		if math.abs(yaw) < 115 then
			turn = math.clamp(yaw, -68, 68)
			tilt = math.clamp(math.deg(math.atan2(to.Y, math.sqrt(to.X * to.X + to.Z * to.Z))), -24, 20) * 0.7
		end
	end
	self.turn, self.tilt = approach(self.turn, turn, dt, 5), approach(self.tilt, tilt, dt, 5)
end

local function move(self)
	Folk.pose(self.someone, self.floor, Habits.pose(self.def.Id, self.clock, { greet = self.greet, walk = self.walk, stride = self.stride, turn = self.turn, tilt = self.tilt }))
	if self.def.Sparks then
		local blows = Habits.blows(self.clock)
		if blows > self.blows and self.greet < 0.2 then
			sparks:Emit(16)
		end
		self.blows = blows
	end
end

---------------------------------------------------------------- words
local voice = Instance.new("Part") -- the bubble hangs from it
voice.Name, voice.Size, voice.Transparency = "Voice", Vector3.one * 0.2, 1
voice.Anchored, voice.CanCollide, voice.CanQuery, voice.CanTouch = true, false, false, false
voice.Parent = home
local bubble = SpeechBubble.new(player:WaitForChild("PlayerGui"), voice)
local speaker, ends, again = nil, 0, 0

-- Only the nearest one talks: a greeting first, then a tip now and then.
local function talk(now, nearest)
	if nearest and (nearest.near > EARSHOT or HudKit.Busy) then
		nearest = nil
	end
	if speaker and speaker ~= nearest or now > ends then
		bubble:hush()
	end
	if speaker ~= nearest then
		speaker, again = nearest, now + 0.35
	end
	if speaker and now > again then
		local def = speaker.def
		local list = speaker.fresh and def.Hello or def.Tips
		local key = speaker.fresh and "hello" or "tip"
		speaker[key] = speaker[key] % #list + 1
		speaker.fresh = false
		local text = list[speaker[key]]
		bubble:say(def.Name, text)
		ends = now + 2.4 + #text * 0.055
		again = ends + (list == def.Hello and 0.6 or 5)
	end
	if speaker then
		voice.Position = speaker.at + v3(0, speaker.height + 1.5, 0)
	end
	bubble:step(now)
end

---------------------------------------------------------------- every frame
local function onScreen(camera, point)
	local spot = camera:WorldToViewportPoint(point)
	local size = camera.ViewportSize
	return spot.Z > 0 and spot.X > -0.15 * size.X and spot.X < 1.15 * size.X and spot.Y > -0.4 * size.Y and spot.Y < 1.4 * size.Y
end

local function outline(shown)
	table.sort(shown, function(a, b)
		return a.away < b.away
	end)
	for i, ink in ipairs(inks) do
		local self = shown[i]
		local on = self ~= nil and self.away < 36
		ink.Enabled = on
		if on then
			ink.Adornee = self.someone.model
			-- as with the heroes: the line keeps its width, so far away it must fade
			ink.OutlineTransparency = math.floor(math.clamp((self.away - 11) / 25, 0, 1) * 20) / 20
		end
	end
end

local shown = {}
RunService.Stepped:Connect(function(_, dt)
	local camera = workspace.CurrentCamera
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local body, eye, now = root and root.Position, camera.CFrame.Position, os.clock()
	table.clear(shown)
	local nearest
	for _, self in ipairs(crowd) do
		local model = self.someone.model
		self.away = (self.at - eye).Magnitude
		self.owed = math.min(self.owed + dt, 0.25)
		self.frame += 1
		if self.away > (self.def.Route and SEEN_WALKING or SEEN) then
			model.Parent = nil
		elseif self.away < SMOOTH or self.frame % 3 == 0 then
			model.Parent = home
			think(self, self.owed, now, body)
			self.owed = 0
			if self.away < 12 or onScreen(camera, self.at + v3(0, 3, 0)) then
				move(self)
				table.insert(shown, self)
				if not nearest or self.near < nearest.near then
					nearest = self
				end
			end
		end
	end
	outline(shown)
	talk(now, nearest)
end)

-- The city itself is baked first (ArenaArt).
local patience = 60
repeat
	patience -= task.wait(0.5)
	local art = workspace:FindFirstChild("CityArt")
until art and art:GetAttribute("Done") or patience <= 0
for i, def in ipairs(PEOPLE) do
	local ok, problem = pcall(arrive, def, i)
	if not ok then
		warn("[Townsfolk] " .. def.Id .. ": " .. tostring(problem))
	end
end
