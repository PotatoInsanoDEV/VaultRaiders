--!optimize 2
-- "Cidade de Aurora", assembled from the areas in Town. Each module has
--   build(set, base, plan)   adds its drawings; true = shown, so the plain parts of the
--                            area with the same name (CityBuilder) may go
--   step(set, time)          optional, its own motion, every frame while the city is seen
-- An area that fails says so once and keeps its plain parts; the others go on.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Plan = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("CityPlan"))
local Town = script.Parent:WaitForChild("Town")

local City = { def = Plan }

-- What is seen first is baked first.
City.Areas = { "Heaven", "Ground", "Plaza", "Citadel", "Houses", "Market", "Altar", "Nature" }

local moving = {}

-- `shown(area)` is called as soon as an area stands.
function City.build(set, _, shown)
	local base = CFrame.new(Plan.Origin)
	for _, name in ipairs(City.Areas) do
		local ok, result = pcall(function()
			local area = require(Town:WaitForChild(name))
			if not area.build(set, base, Plan) then
				return false
			end
			if area.step then
				table.insert(moving, { name = name, step = area.step })
			end
			return true
		end)
		if not ok then
			warn("[City] " .. name .. ": " .. tostring(result))
		elseif result then
			shown(name)
		end
	end
	return true
end

function City.step(set, time)
	for i = #moving, 1, -1 do
		local ok, problem = pcall(moving[i].step, set, time)
		if not ok then
			warn("[City] " .. moving[i].name .. ": " .. tostring(problem))
			table.remove(moving, i)
		end
	end
end

City.mood = { calm = Plan.Light, boss = {} }

return City
