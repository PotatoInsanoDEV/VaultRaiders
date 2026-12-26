-- What strengthens a hero for some seconds: the Buff fields of Shared/WeaponSkills, and the
-- Reduction of a shield under the name Guard. The same buff twice does not add up: the
-- stronger one counts while it lasts, and the longer one goes on after it.
-- Clients read the character attributes "BuffPower", "BuffSpeed", ... (server time at which
-- each ends, nil when over) and "BuffElement" (element of the last one).

local Players = game:GetService("Players")

local BuffService = {}

BuffService.Changed = Instance.new("BindableEvent") -- (player), when one begins or ends

local NAMES = { "Power", "Speed", "Haste", "Steal", "Regen", "Immune", "Hidden", "Guard" }
local OWN_TIME = { Immune = true, Hidden = true } -- their number is the seconds, not a strength
local REGEN_STEP = 0.5
local SLACK = 0.001 -- a timer may ring a hair too early

local active = {} -- [player] = { character, layers = { [name] = { { amount, till }, ... } }, healing, over }

-- Strength of a buff at this moment (0 without it) and the os.clock() of its end.
function BuffService.Get(player, name)
	local state = active[player]
	local amount, till = 0, 0
	local now = os.clock()
	for _, layer in ipairs(state and state.character == player.Character and state.layers[name] or {}) do
		if now < layer.till - SLACK then
			amount, till = math.max(amount, layer.amount), math.max(till, layer.till)
		end
	end
	return amount, till
end

function BuffService.Has(player, name)
	return BuffService.Get(player, name) > 0
end

local function publish(player, name)
	local state = active[player]
	if not state then
		return
	end
	local amount, till = BuffService.Get(player, name)
	state.character:SetAttribute("Buff" .. name, amount > 0 and workspace:GetServerTimeNow() + till - os.clock() or nil)
	if amount == 0 then
		state.layers[name] = nil
	end
	if not next(state.layers) then
		state.character:SetAttribute("BuffElement", nil)
		active[player] = nil
	end
end

local function livingBody(player)
	local body = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return body and body.Health > 0 and body or nil
end

-- Heals until the buff is over, whatever is added to it meanwhile.
local function regenerate(player, state)
	local body = livingBody(player)
	local last = os.clock()
	while active[player] == state and body do
		local share, till = BuffService.Get(player, "Regen")
		if share == 0 then
			break
		end
		task.wait(math.min(REGEN_STEP, till - last))
		if state.over or body.Health <= 0 then
			break
		end
		local now = os.clock()
		body.Health = math.min(body.MaxHealth, body.Health + body.MaxHealth * share * (math.min(now, till) - last))
		last = now
	end
	state.healing = nil
end

function BuffService.Add(player, name, amount, seconds, element)
	local character = player.Character
	if not livingBody(player) or not (amount > 0 and seconds > 0) then
		return
	end
	local state = active[player]
	if not state or state.character ~= character then
		state = { character = character, layers = {} }
		active[player] = state
	end
	local till = os.clock() + seconds
	local kept, news = {}, true
	for _, layer in ipairs(state.layers[name] or {}) do
		if layer.till > till or layer.amount > amount then
			table.insert(kept, layer)
			news = news and not (layer.till >= till and layer.amount >= amount)
		end
	end
	if news then
		table.insert(kept, { amount = amount, till = till })
	end
	state.layers[name] = kept
	character:SetAttribute("BuffElement", element)
	publish(player, name)
	BuffService.Changed:Fire(player)
	if name == "Regen" and not state.healing then
		state.healing = true
		task.spawn(regenerate, player, state)
	end
	task.delay(seconds, function()
		if active[player] == state then
			publish(player, name)
			BuffService.Changed:Fire(player)
		end
	end)
end

function BuffService.Remove(player, name)
	local state = active[player]
	if state and state.layers[name] then
		state.layers[name] = {}
		publish(player, name)
		BuffService.Changed:Fire(player)
	end
end

-- Death ends them all.
function BuffService.Clear(player)
	local state = active[player]
	if not state then
		return
	end
	active[player], state.over = nil, true
	for _, name in ipairs(NAMES) do
		state.character:SetAttribute("Buff" .. name, nil)
	end
	state.character:SetAttribute("BuffElement", nil)
	BuffService.Changed:Fire(player)
end

local function living(player, near, radius)
	local root = livingBody(player) and player.Character:FindFirstChild("HumanoidRootPart")
	return root and (root.Position - near).Magnitude <= radius
end

-- The strengthening part of a skill, from the moment it is cast. partyRadius: how far
-- skill.Buff.Party reaches now. Ready is up to CombatService, which keeps the cooldowns.
function BuffService.Cast(player, skill, position, partyRadius)
	if skill.Reduction then
		BuffService.Add(player, "Guard", skill.Reduction, skill.Duration, skill.Element)
	end
	for _, name in ipairs(NAMES) do
		local amount = skill.Buff and skill.Buff[name]
		if amount then
			BuffService.Add(player, name, OWN_TIME[name] and 1 or amount, OWN_TIME[name] and amount or skill.Duration, skill.Element)
			if partyRadius and not OWN_TIME[name] then
				for _, friend in ipairs(Players:GetPlayers()) do
					if friend ~= player and living(friend, position, partyRadius) then
						BuffService.Add(friend, name, amount, skill.Duration, skill.Element)
					end
				end
			end
		end
	end
end

Players.PlayerRemoving:Connect(BuffService.Clear)

return BuffService
