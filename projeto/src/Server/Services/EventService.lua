-- The clock of the events (Shared/LootData): every twenty minutes one of them runs, the
-- same for everybody in the server. EnemySpawner asks Current() for each monster it makes.
-- Clients read the attributes of workspace: "EventId" and "EventEnds" while one runs,
-- "EventNext" and "EventNextId" for the next one (server times).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LootData = require(ReplicatedStorage.Modules.LootData)
local Remotes = require(ReplicatedStorage.Modules.Remotes)

local EventService = {}

local current -- the event that runs now
local started = false

-- An entry of LootData.Events, or nil.
function EventService.Current()
	return current
end

local function tell(text)
	Remotes.Get("Notify"):FireAllClients(text, "info")
end

local function waitUntil(moment)
	local left = moment - workspace:GetServerTimeNow()
	while left > 0 do
		task.wait(left)
		left = moment - workspace:GetServerTimeNow()
	end
end

local function run(event, begins)
	waitUntil(begins - LootData.EventWarning)
	tell("Em " .. LootData.EventWarning // 60 .. " minutos: " .. event.Name .. "! Os chefes das masmorras vão guardar armas raras.")
	waitUntil(begins)
	current = event
	workspace:SetAttribute("EventEnds", begins + LootData.EventLength)
	workspace:SetAttribute("EventId", event.Id) -- last: the banner of the clients starts from it
end

function EventService.Start()
	if started then
		return
	end
	started = true
	local first = workspace:GetServerTimeNow() + LootData.EventFirst
	local function announce(number)
		workspace:SetAttribute("EventNextId", LootData.EventAt(number))
		workspace:SetAttribute("EventNext", first + (number - 1) * LootData.EventEvery)
	end
	announce(1)
	task.spawn(function()
		local number = 1
		while true do
			local event = LootData.Events[LootData.EventAt(number)]
			local begins = first + (number - 1) * LootData.EventEvery
			run(event, begins)
			announce(number + 1)
			waitUntil(begins + LootData.EventLength)
			current = nil
			workspace:SetAttribute("EventId", nil)
			workspace:SetAttribute("EventEnds", nil)
			tell(event.Name .. " acabou. O próximo evento começa em " .. math.floor((LootData.EventEvery - LootData.EventLength) / 60 + 0.5) .. " minutos.")
			number += 1
		end
	end)
end

return EventService
