-- "Rooms" dungeon runner: clear a section, its gate opens, advance to the boss.
-- Returning from Run means the party won.

local EnemySpawner = require(script.Parent.EnemySpawner)

local RoomService = {}

local VICTORY_SECONDS = 12

local function inside(room, position)
	return position.X >= room.Min.X
		and position.X <= room.Max.X
		and position.Z >= room.Min.Z
		and position.Z <= room.Max.Z
end

local function playerInside(room, player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and inside(room, root.Position)
end

local function anyoneInside(session, room)
	for _, player in ipairs(session:memberList()) do
		if playerInside(room, player) then
			return true
		end
	end
	return false
end

function RoomService.Run(session)
	local def = session.def
	local total = #def.Sections

	for index, composition in ipairs(def.Sections) do
		local room = session.layout.Rooms[index]
		local boss = index == total
		local label = boss and "SALA DO CHEFE" or ("SALA " .. index .. "/" .. total)

		while not anyoneInside(session, room) do
			session:broadcast({
				Wave = index,
				Remaining = 0,
				Title = label,
				Subtitle = "Avance para a próxima sala",
			})
			task.wait(0.5)
		end

		local queue = {}
		for archetypeName, count in pairs(composition) do
			for _ = 1, count do
				table.insert(queue, archetypeName)
			end
		end

		local pending = #queue
		local function status()
			local remaining = pending + session:aliveCount()
			session:broadcast({
				Wave = index,
				Remaining = remaining,
				Boss = boss,
				Title = label,
				Subtitle = "Inimigos restantes: " .. remaining,
			})
		end
		session.onEnemyDied = status
		status()

		for i, archetypeName in ipairs(queue) do
			local isBoss = archetypeName == "Boss_Warlord"
			pending -= 1
			session:spawn(archetypeName, room.Spawns[(i - 1) % #room.Spawns + 1], {
				HealthScale = session:partyScale() * (isBoss and def.BossHealthScale or 1),
				DisplayName = isBoss and def.BossName or nil,
				Leash = 100,
				Hoard = isBoss and EnemySpawner.Hoard(1, def.Loot) or nil,
				-- straight-line AI: only chase players who are in this room
				CanTarget = function(player)
					return playerInside(room, player)
				end,
			})
			task.wait(0.25)
		end

		while session:aliveCount() > 0 do
			task.wait(0.5)
		end

		session:healMembers()
		session.checkpoint = room.Checkpoint
		if not boss then
			session:openGate(index)
		end
	end

	session.finished = true
	session:reward(def.Reward, function(stats)
		stats.WavesCleared += 1
	end)
	session:notify("Masmorra concluída! Ouro, gemas e materiais entregues!", "success")

	for t = VICTORY_SECONDS, 1, -1 do
		session:broadcast({
			Wave = total,
			Remaining = 0,
			Countdown = t,
			Title = "VITÓRIA!",
			Subtitle = "Voltando à cidade em " .. t .. "s",
		})
		task.wait(1)
	end
end

return RoomService
