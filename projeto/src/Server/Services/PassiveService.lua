-- Learning and resetting passives (Shared/PassiveTree), and their totals for the services
-- that use them. Clients read the character attribute "SkillReach": how much larger the
-- art of the current skill is.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PassiveTree = require(ReplicatedStorage.Modules.PassiveTree)
local Remotes = require(ReplicatedStorage.Modules.Remotes)
local PlayerDataService = require(script.Parent.PlayerDataService)
local VipService = require(script.Parent.VipService)

local PassiveService = {}

PassiveService.Changed = Instance.new("BindableEvent") -- (player), after his totals changed

local LEARN_WAIT, RESET_WAIT = 0.1, 1 -- seconds between requests
local GOLD = Color3.fromRGB(255, 205, 84)

local cache = {} -- [player] = { data, vip, stats }
local nextLearn, nextReset = {}, {} -- [player] = os.clock()
local casts = {} -- [player] = skills used since he appeared
local wounded = {} -- [monster] = { [player] = true }

local function notify(player, text, kind)
	Remotes.Get("Notify"):FireClient(player, text, kind)
end

-- All totals of PassiveTree.Stats; neutral while the save loads. Do not change the table.
function PassiveService.Stats(player)
	local data, vip = PlayerDataService.Get(player), VipService.IsVip(player)
	local known = cache[player]
	if not known or known.data ~= data or known.vip ~= vip then
		known = { data = data, vip = vip, stats = PassiveTree.Stats(data, vip) }
		if data then
			cache[player] = known
		end
	end
	return known.stats
end

---------------------------------------------------------------- what others can see
local function golden(root, class, name, props)
	local object = Instance.new(class)
	object.Name = name
	for key, value in pairs(props) do
		object[key] = value
	end
	object.Parent = root
	return object
end

local function dress(character, stats)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	for _, name in ipairs({ "VipTrail", "VipTrailTop", "VipTrailFoot", "VipGlow" }) do
		local old = root:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	if stats.GoldenTrail then
		golden(root, "Trail", "VipTrail", {
			Attachment0 = golden(root, "Attachment", "VipTrailTop", { Position = Vector3.new(0, -1.1, 0.4) }),
			Attachment1 = golden(root, "Attachment", "VipTrailFoot", { Position = Vector3.new(0, -2.7, 0.4) }),
			Color = ColorSequence.new(Color3.fromRGB(255, 246, 206), GOLD),
			Transparency = NumberSequence.new(0.25, 1),
			WidthScale = NumberSequence.new(1, 0.1),
			Lifetime = 0.55,
			LightEmission = 0.8,
			FaceCamera = false,
		})
	end
	if stats.GoldenGlow then
		golden(root, "PointLight", "VipGlow", { Color = GOLD, Brightness = 1.6, Range = 13 })
	end
end

local function refresh(player)
	local stats = PassiveService.Stats(player)
	local character = player.Character
	if character then
		character:SetAttribute("SkillReach", stats.SkillReach)
		dress(character, stats)
	end
	PassiveService.Changed:Fire(player)
end

---------------------------------------------------------------- for the other services
-- Call once per skill used: its size, already in the attribute "SkillReach" for the art.
function PassiveService.NextCast(player)
	casts[player] = (casts[player] or 0) + 1
	local reach = PassiveTree.ReachOf(PassiveService.Stats(player), casts[player])
	if player.Character then
		player.Character:SetAttribute("SkillReach", reach)
	end
	return reach
end

-- Damage of one hit on `enemy` with the passives, and whether it was critical.
-- hit = { Skill = true for skills, Boss = true, Awakened = true }
function PassiveService.Damage(player, amount, enemy, hit)
	local hurt = wounded[enemy]
	if not hurt then
		hurt = {}
		wounded[enemy] = hurt
		enemy.Destroying:Once(function()
			wounded[enemy] = nil
		end)
	end
	local first = not hurt[player]
	hurt[player] = true
	return PassiveTree.Damage(PassiveService.Stats(player), amount, {
		Skill = hit.Skill, Boss = hit.Boss, Awakened = hit.Awakened, First = first, Roll = math.random(),
	})
end

-- Call after every level gained.
function PassiveService.OnLevel(player)
	local data = PlayerDataService.Get(player)
	local points = data and PassiveTree.PointsAt(data.Level) or 0
	if points > 0 then
		notify(player, points == 1 and "+1 ponto de passiva!" or "+" .. points .. " pontos de passiva!", "success")
	end
end

---------------------------------------------------------------- requests
local function refusal(data, entry, why)
	if why == "vip" then
		return "Exclusivo para VIP."
	elseif why == "max" then
		return entry.Name .. " já está no máximo."
	elseif why == "points" then
		return "Sem pontos de passiva. Suba de nível para ganhar mais."
	elseif why == "node" then
		return "Precisa de " .. PassiveTree.Get(entry.After).Name .. " no nível " .. entry.AfterRank .. "."
	end
	local missing = entry.Spent - PassiveTree.Spent(data, entry.Branch)
	return "Faltam " .. missing .. " pontos em " .. PassiveTree.Branches[entry.Branch].Name .. "."
end

Remotes.Get("RequestLearnPassive").OnServerEvent:Connect(function(player, id)
	local data, entry = PlayerDataService.Get(player), PassiveTree.Get(id)
	local now = os.clock()
	if not data or not data.Class or not entry or now < (nextLearn[player] or 0) then
		return
	end
	nextLearn[player] = now + LEARN_WAIT
	local allowed, why = PassiveTree.CanLearn(data, id, VipService.IsVip(player))
	if not allowed then
		notify(player, refusal(data, entry, why), "warning")
		return
	end
	local ranks = PassiveTree.Ranks(data) -- a clean copy: leaves broken entries behind
	ranks[id] = (ranks[id] or 0) + 1
	data.Passives = ranks
	cache[player] = nil
	refresh(player)
	Remotes.Get("UpdateInventory"):FireClient(player, data)
	notify(player, entry.Name .. (entry.Max > 1 and " nível " .. ranks[id] or "") .. (ranks[id] == entry.Max and " • MÁXIMO!" or "!"), "success")
end)

Remotes.Get("RequestResetPassives").OnServerEvent:Connect(function(player)
	local data = PlayerDataService.Get(player)
	local now = os.clock()
	if not data or now < (nextReset[player] or 0) then
		return
	end
	nextReset[player] = now + RESET_WAIT
	local spent, cost = PassiveTree.Spent(data), PassiveTree.ResetCost(data)
	if spent == 0 then
		notify(player, "Nenhum ponto para devolver.", "warning")
		return
	elseif data.Gold < cost then
		notify(player, "Ouro insuficiente para reiniciar.", "warning")
		return
	end
	data.Gold -= cost
	data.Passives = {}
	cache[player] = nil
	refresh(player)
	Remotes.Get("UpdateInventory"):FireClient(player, data)
	notify(player, "Passivas reiniciadas: " .. spent .. (spent == 1 and " ponto devolvido!" or " pontos devolvidos!"), "success")
end)

---------------------------------------------------------------- players
VipService.Changed.Event:Connect(refresh)

local function hookPlayer(player)
	local function setup(character)
		while player.Parent and not PlayerDataService.Get(player) do
			task.wait(0.1)
		end
		character:WaitForChild("HumanoidRootPart", 10)
		if player.Character == character then
			casts[player] = nil
			refresh(player)
		end
	end
	player.CharacterAdded:Connect(setup)
	if player.Character then
		task.spawn(setup, player.Character)
	end
end
Players.PlayerAdded:Connect(hookPlayer)
Players.PlayerRemoving:Connect(function(player)
	cache[player], casts[player], nextLearn[player], nextReset[player] = nil, nil, nil, nil
end)
for _, player in ipairs(Players:GetPlayers()) do
	hookPlayer(player)
end

return PassiveService
