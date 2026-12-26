-- Simple chase-and-attack AI loop for one enemy model.
-- Picks the nearest living player (threat table lets Tank's taunt override). A hero with
-- the buff Hidden is seen by nobody.

local Players = game:GetService("Players")

local BuffService = require(script.Parent.BuffService)

local EnemyAI = {}

-- Delay between the swing starting (clients animate it) and the hit landing.
local WINDUP = 0.3

local threatOverride = {} -- [enemyModel] = {player=, until=os.clock()}

function EnemyAI.SetTaunt(enemyModel, player, duration)
	threatOverride[enemyModel] = { player = player, until_ = os.clock() + duration }
end

-- Stun and slow. The speed is always worked out again from the monster's own one, so
-- nothing can leave it slow or standing for good. Clients read the attributes.
local BOSS_STUN = 0.25 -- share of the time a boss stays stunned
local status = {} -- [enemyModel] = { humanoid, speed, stunUntil, slowUntil, slow }

local function isStunned(enemyModel)
	local state = status[enemyModel]
	return state ~= nil and os.clock() < state.stunUntil - 0.001
end

local function refresh(enemyModel)
	local state = status[enemyModel]
	if not state then
		return
	end
	local stunned = isStunned(enemyModel)
	local slowed = os.clock() < state.slowUntil - 0.001
	local speed = stunned and 0 or state.speed * (slowed and 1 - state.slow or 1)
	if state.humanoid.WalkSpeed ~= speed then
		state.humanoid.WalkSpeed = speed
	end
	enemyModel:SetAttribute("Stunned", stunned or nil)
	enemyModel:SetAttribute("Slowed", slowed or nil)
end

function EnemyAI.Stun(enemyModel, seconds)
	local state = status[enemyModel]
	if not state then
		return
	end
	if enemyModel:GetAttribute("IsBoss") then
		seconds *= BOSS_STUN
	end
	state.stunUntil = math.max(state.stunUntil, os.clock() + seconds)
	refresh(enemyModel)
	task.delay(seconds, refresh, enemyModel)
end

-- share: 0.5 is half the speed. The stronger of two slows counts.
function EnemyAI.Slow(enemyModel, share, seconds)
	local state = status[enemyModel]
	if not state then
		return
	end
	local now = os.clock()
	state.slow = now < state.slowUntil and math.max(state.slow, share) or share
	state.slowUntil = math.max(state.slowUntil, now + seconds)
	refresh(enemyModel)
	task.delay(seconds, refresh, enemyModel)
end

local function getRoot(character)
	return character and character:FindFirstChild("HumanoidRootPart")
end

-- data.Leash (studs) and data.CanTarget(player) keep enemies on nearby players only
local function allowed(enemyModel, data, character)
	local player = Players:GetPlayerFromCharacter(character)
	local root = getRoot(character)
	local myRoot = enemyModel.PrimaryPart
	if not (player and root and myRoot) or BuffService.Has(player, "Hidden") then
		return false
	end
	if data.Leash and (root.Position - myRoot.Position).Magnitude > data.Leash then
		return false
	end
	return not data.CanTarget or data.CanTarget(player)
end

local function pickTarget(enemyModel, data)
	local override = threatOverride[enemyModel]
	if override and os.clock() < override.until_ then
		local char = override.player.Character
		if char and char:FindFirstChildOfClass("Humanoid") and char:FindFirstChildOfClass("Humanoid").Health > 0 and allowed(enemyModel, data, char) then
			return char
		end
	end

	local myRoot = enemyModel.PrimaryPart
	if not myRoot then
		return nil
	end

	local closest, closestDist
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and getRoot(char)
		if hum and hum.Health > 0 and root and allowed(enemyModel, data, char) then
			local dist = (root.Position - myRoot.Position).Magnitude
			if not closestDist or dist < closestDist then
				closest = char
				closestDist = dist
			end
		end
	end
	return closest
end

function EnemyAI.Start(enemyModel, data, onAttack)
	local humanoid = enemyModel:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	local running = true
	status[enemyModel] = { humanoid = humanoid, speed = humanoid.WalkSpeed, stunUntil = 0, slowUntil = 0, slow = 0 }
	enemyModel.AncestryChanged:Connect(function(_, parent)
		if not parent then
			running = false
			threatOverride[enemyModel], status[enemyModel] = nil, nil
		end
	end)

	task.spawn(function()
		local lastAttack = 0
		while running and enemyModel.Parent and humanoid.Health > 0 do
			refresh(enemyModel)
			local target = pickTarget(enemyModel, data)
			local root = enemyModel.PrimaryPart

			if root and isStunned(enemyModel) then
				humanoid:MoveTo(root.Position)
			elseif target and root then
				local targetRoot = getRoot(target)
				if targetRoot then
					local dist = (targetRoot.Position - root.Position).Magnitude
					if dist > data.AttackRange * 0.8 then
						humanoid:MoveTo(targetRoot.Position)
					else
						-- stand still and keep facing the victim
						humanoid:MoveTo(root.Position)
						local look = Vector3.new(targetRoot.Position.X, root.Position.Y, targetRoot.Position.Z)
						if (look - root.Position).Magnitude > 0.5 then
							root.CFrame = CFrame.lookAt(root.Position, look)
						end
					end
					if dist <= data.AttackRange and os.clock() - lastAttack >= data.AttackCooldown then
						lastAttack = os.clock()
						-- clients react to AttackSeq, so it is set last
						enemyModel:SetAttribute("AttackTarget", targetRoot.Position)
						enemyModel:SetAttribute("AttackSeq", (enemyModel:GetAttribute("AttackSeq") or 0) + 1)
						task.delay(WINDUP, function()
							if not running or humanoid.Health <= 0 or isStunned(enemyModel) or not targetRoot.Parent or not root.Parent then
								return
							end
							-- a player who got well clear, or out of sight, during the wind-up dodges
							if (targetRoot.Position - root.Position).Magnitude <= data.AttackRange * 1.35 and allowed(enemyModel, data, target) then
								onAttack(target, data)
							end
						end)
					end
				end
			elseif root then
				humanoid:MoveTo(root.Position) -- nobody in reach: hold position
			end

			task.wait(0.2)
		end
	end)
end

return EnemyAI
