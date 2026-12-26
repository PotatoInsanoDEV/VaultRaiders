-- "Wave" dungeon runner: endless waves with a boss every 4th one. DungeonService
-- starts Run(session) when someone enters and cancels it when the arena empties.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LootData = require(ReplicatedStorage.Modules.LootData)
local WaveData = require(ReplicatedStorage.Modules.WaveData)
local EnemySpawner = require(script.Parent.EnemySpawner)

local WaveService = {}

local FIRST_COUNTDOWN = 6
local COUNTDOWN_SECONDS = 10
local LOOP_SCALE_PER_CYCLE = 0.18 -- +18% stats each time the wave list repeats
local BOSS_EVERY = 4
local MOST_BOSSES = 4 -- at once
local LEASH = 160 -- wider than the arena

local function countdown(session, seconds, wave, title)
	for t = seconds, 1, -1 do
		session:broadcast({
			Wave = wave,
			Remaining = 0,
			Countdown = t,
			Title = title,
			Subtitle = "Próxima onda em " .. t .. "s",
		})
		task.wait(1)
	end
end

function WaveService.Run(session)
	local wave = 0
	countdown(session, FIRST_COUNTDOWN, 1, "PREPARE-SE!")

	while true do
		wave += 1
		local composition = WaveData[((wave - 1) % #WaveData) + 1]
		local cycle = math.floor((wave - 1) / #WaveData)
		local scale = 1 + cycle * LOOP_SCALE_PER_CYCLE
		local boss = wave % BOSS_EVERY == 0

		local queue, bosses = {}, 0
		for archetypeName, count in pairs(composition) do
			if archetypeName == "Boss_Warlord" then
				count = math.min(count + cycle, MOST_BOSSES) -- else wave 12 would be easier than wave 8
				bosses = count
			end
			for _ = 1, count do
				table.insert(queue, archetypeName)
			end
		end

		-- the bosses of a wave guard one weapon: the last to fall leaves it
		local hoard = bosses > 0 and EnemySpawner.Hoard(bosses, LootData.VaultSource(wave)) or nil

		local pending = #queue
		local function status()
			local remaining = pending + session:aliveCount()
			session:broadcast({
				Wave = wave,
				Remaining = remaining,
				Boss = boss,
				Title = (boss and "CHEFE! ONDA " or "ONDA ") .. wave,
				Subtitle = "Inimigos restantes: " .. remaining,
			})
		end
		session.onEnemyDied = status
		status()

		for _, archetypeName in ipairs(queue) do
			local point = session.layout.Spawns[math.random(1, #session.layout.Spawns)]
			pending -= 1
			session:spawn(archetypeName, point + Vector3.new(math.random(-3, 3), 0, math.random(-3, 3)), {
				HealthScale = scale * session:partyScale(),
				DamageScale = scale,
				Leash = LEASH,
				Hoard = hoard,
			})
			task.wait(0.35)
		end

		while session:aliveCount() > 0 do
			task.wait(0.5)
		end

		session:reward({ Gold = 20 + wave * 2, Gems = boss and 2 or 0 }, function(stats)
			stats.WavesCleared += 1
			stats.BestWave = math.max(stats.BestWave, wave)
		end)

		session:healMembers()
		countdown(session, COUNTDOWN_SECONDS, wave, "ONDA " .. wave .. " VENCIDA!")
	end
end

return WaveService
