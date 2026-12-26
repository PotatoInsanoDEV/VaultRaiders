-- Hours of play until the first weapon of each rarity. The pace is a model: see PACE.
local Modules = game:GetService("ReplicatedStorage").Modules
local LootData = require(Modules.LootData)
local PassiveTree = require(Modules.PassiveTree)
local ItemData = require(Modules.ItemData)

local HOUR = 3600
-- { until hour, last boss wave of a run }: from bots with the weapon a player has by then
local PACE = {
	solo = { block = 110, depth = { { 0.7, 4 }, { 3, 8 }, { 6, 12 }, { 10, 16 }, { math.huge, 24 } } },
	four = { block = 100, depth = { { 0.7, 8 }, { 3, 12 }, { 6, 20 }, { math.huge, 28 } } },
}
local BREAK = 60 -- between two runs: falling, the city, the blacksmith
local MONSTERS = 22 -- common ones in four waves
local NONE = PassiveTree.Stats(nil)
local LUCK = table.clone(NONE)
for _, node in ipairs(PassiveTree.Nodes) do
	if node.Branch == "Luck" and not node.Vip then
		for key, amount in pairs(node.Effects) do
			LUCK[key] = amount == true or LUCK[key] + amount * node.Max
		end
	end
end
local rng = Random.new(7)

local function play(pace, lucky, hours)
	local owned, first, pity = { RustySword = true, IronSword = true, SoldierSword = true }, {}, 0
	local now, bonusAt = rng:NextNumber(0, 1200), nil -- joined at any moment of the clock
	local start, wins, news, certain = now, 0, 0, 0
	local function got(id)
		local rarity = ItemData.Weapons[id].Rarity
		first[rarity] = first[rarity] or (now - start) / HOUR
		owned[id] = true
		news += 1
	end
	local cache = {}
	local function odds(source, stats, again)
		local key = source .. (again and 1 or 0) .. (stats == LUCK and "L" or "")
		cache[key] = cache[key] or LootData.Odds(source, stats, again)
		return cache[key]
	end
	while now - start < hours * HOUR and not (first.Mythic and first.Legendary and first.Epic and first.Rare) do
		local hour = (now - start) / HOUR
		-- the branch is full at level 25 or so, about an hour in
		local stats = lucky and hour > 1 and LUCK or NONE
		local depth
		for _, step in ipairs(pace.depth) do
			if hour < step[1] then
				depth = step[2]
				break
			end
		end
		for wave = 4, depth, 4 do
			now += pace.block
			local id = LootData.Pick(odds("Monsters", stats), rng:NextNumber() / MONSTERS) -- about 22 rolls in one
			if id and not owned[id] then
				got(id)
			end
			local into = (now - LootData.EventFirst) % LootData.EventEvery
			local event = now > LootData.EventFirst and into < LootData.EventLength
			local source, again = LootData.VaultSource(wave), false
			if event then
				source = LootData.EventAt((now - LootData.EventFirst) // LootData.EventEvery + 1)
				again = not LootData.IsFirst(bonusAt, now)
				bonusAt = again and bonusAt or now
			end
			wins += 1
			local list = odds(source, stats, again)
			id = LootData.Pick(list, rng:NextNumber())
			local missing = LootData.PickNew(list, owned, 0)
			if id and not owned[id] then
				got(id)
				pity = 0
			elseif missing then
				if pity >= LootData.Pity then
					got(LootData.PickNew(list, owned, rng:NextNumber()))
					certain += 1
					pity = 0
				else
					pity += 1
				end
			end
		end
		now += BREAK
	end
	return first, wins / ((now - start) / HOUR), certain
end

for _, who in ipairs({ "solo", "four" }) do
	for _, lucky in ipairs({ false, true }) do
		local times, rate, sure = { Rare = {}, Epic = {}, Legendary = {}, Mythic = {} }, 0, 0
		for run = 1, RUNS do
			local first, wins, certain = play(PACE[who], lucky, 40)
			rate, sure = rate + wins, sure + certain
			for rarity, list in pairs(times) do
				table.insert(list, first[rarity] or 40)
			end
		end
		local text = ""
		for _, rarity in ipairs({ "Rare", "Epic", "Legendary", "Mythic" }) do
			local list, sum = times[rarity], 0
			table.sort(list)
			for _, value in ipairs(list) do
				sum += value
			end
			text ..= string.format("  %s %5.2f (%.2f-%.2f)", rarity, sum / #list, list[math.ceil(#list * 0.1)], list[math.ceil(#list * 0.9)])
		end
		say(string.format("%s %-7s mean (10%%-90%%) hours:%s  %d boss wins/h, %.1f certain", who, lucky and "luck" or "no luck", text, rate / RUNS, sure / RUNS))
	end
end
return { summary = "done" }
