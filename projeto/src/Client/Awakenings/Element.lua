-- What an element adds to the form of any class. One module per element (Elements/*):
--   ray(shape, c, long, wide, k, i)   flat spike from the origin upwards: halos, spikes, burst
--   flare = the same, softer, for the explosion (may be left out)
--   solid(shape, c, path, width)      the same as a body: horns, antlers, shoulders
--   core(shape, c, k)                 round emblem of radius 1, front towards -Z
--   aura (Brush.aura), stripes and stars of the ribbon, motes = { mode, count, size,
--   pick = true when each keeps one page },
--   rise = true when its splinters fly up at the end, drawings = { mote, floor, ... },
--   dress(take, form, rich) -> function(at) with its great object behind the hero
-- The drawings of an element are baked once and shared by the four classes.

local Forge = require(script.Parent:WaitForChild("Forge"))
local Brush = require(script.Parent:WaitForChild("Brush"))

local Element = {}

local v3 = Vector3.new
local sin, cos = math.sin, math.cos
local TAU = math.pi * 2

---------------------------------------------------------------- drawings every element gets from its own spike
-- The explosion behind the hero: spikes of the element, white streaks between them.
local function burst(e)
	return { frames = 3, flat = true, draw = function(shape, c, k)
		local dice = Random.new(31)
		for i = 1, 22 do
			local angle = (i + dice:NextNumber(-0.3, 0.3)) / 22 * TAU
			local long = i % 3 == 0 and dice:NextNumber(10, 13) or dice:NextNumber(5, 9)
			shape:at(CFrame.new(0, 0, (i % 3) * 0.3), function()
				Brush.out(shape, angle, 2.6 + k * 7, function()
					(i % 3 ~= 0 and e.flare or e.ray)(shape, c, long * (1 - k * 0.35), (0.34 + long * 0.05) * (1 - k * 0.6), k, i)
				end)
			end)
		end
		for _ = 1, 14 do
			local angle, from = dice:NextNumber(0, TAU), dice:NextNumber(5, 9) + k * 4
			Forge.kite(shape, angle, from, from + dice:NextNumber(4, 8), 0.1, -0.35, c.white, 0.5)
		end
	end }
end

local ready = {}
function Element.get(name, palette)
	if not ready[name] then
		local e = require(script.Parent:WaitForChild("Elements"):WaitForChild(name))
		e.drawings.needles = e.drawings.needles or burst(e)
		e.drawings.shard = e.drawings.shard or e.drawings.mote
		e.kit = { name = "Element/" .. name, colours = palette, drawings = e.drawings }
		ready[name] = e
	end
	return ready[name]
end

---------------------------------------------------------------- small things in the air
-- Each mode places mote i of n: position relative to the floor (seen by the viewer),
-- roll, size and page.
local DRIFT = {
	orbit = function(at, i, n) -- hangs on a tilted ring
		local a = i / n * TAU + at.clock * 0.9
		local spot = CFrame.new(0, 4.4, 0) * CFrame.Angles(-0.46, 0, i % 2 == 0 and 0.16 or -0.16) * v3(sin(a) * 5 * at.rise, 0.3 * sin(at.clock * 2 + i), -cos(a) * 5 * at.rise)
		return spot, 0.12 * sin(at.clock * 1.7 + i), 1
	end,
	flutter = function(at, i) -- bats: wild loops, wings beating
		local a = i * 2.4 + at.clock * (1.1 + i % 3 * 0.25)
		local r = (4.4 + i % 3 * 1.1 + 0.7 * sin(at.clock * 1.9 + i)) * (0.4 + 0.6 * at.rise + at.burst)
		return v3(sin(a) * r, 5.2 + (i % 4) * 1.6 + sin(at.clock * 2.3 + i * 2), -cos(a) * r * 0.8), 0.45 * cos(a), 1, math.floor(at.clock * 9 + i)
	end,
	fall = function(at, i) -- snow
		local life = (at.clock * 0.28 + i * 0.618) % 1
		local a = i * 2.4 + at.clock * 0.5
		return v3(sin(a) * (2.6 + i % 4), 11 * (1 - life), 2.2 - cos(a) * (2 + i % 3)), at.clock * 1.4 + i, sin(math.pi * life) ^ 0.5
	end,
	rise = function(at, i) -- feathers of fire, embers
		local life = (at.clock * 0.4 + i * 0.618) % 1
		local a = i * 2.4 - at.clock * 1.7
		local r = (2.8 + 2.4 * life + i % 3 * 0.5) * (0.5 + 0.5 * at.rise)
		return v3(sin(a) * r, 0.4 + 11 * life, -cos(a) * r), 0.7 * sin(at.clock * 3 + i), sin(math.pi * life) ^ 0.6
	end,
	spark = function(at, i) -- jumps from place to place
		local beat = at.clock * 2.2 + i * 0.37
		local life, dice = beat % 1, Random.new(math.floor(beat) * 7 + i)
		local a, r = dice:NextNumber(0, TAU), dice:NextNumber(3, 5.6)
		return v3(sin(a) * r, dice:NextNumber(0.6, 9), -cos(a) * r), dice:NextNumber(-1.4, 1.4), life < 0.5 and 1.1 - life or 0, math.floor(at.clock * 16)
	end,
	shatter = function(at, i) -- splinters that hang, tremble and are sucked back
		local life = (at.clock * 0.3 + i * 0.618) % 1
		local a = i * 2.4 + 1.2 * life ^ 3
		local r = (5.8 - 3.6 * life ^ 4) * (0.5 + 0.5 * at.rise)
		return v3(sin(a) * r, 1.2 + (i * 1.7) % 8 + 0.12 * sin(at.clock * 11 + i), -cos(a) * r), i + life * 1.5, sin(math.pi * life) ^ 0.5
	end,
	twinkle = function(at, i)
		local beat = at.clock * 0.6 + i * 0.618
		local life, round = beat % 1, math.floor(beat) + i * 7
		local a, r = (round * 2.4) % TAU, 3.2 + (round * 1.37) % 3.4
		return v3(sin(a) * r, 1.2 + (round * 0.77) % 1 * 13, cos(a) > 0 and 2 or -1.6), life * 0.9, sin(math.pi * life) ^ 2
	end,
}

---------------------------------------------------------------- floor, motes and the great object
-- take(name, from) borrows a drawing; `rich` = false for other heroes and phones.
function Element.dress(e, take, form, rich)
	local function own(name, from, only)
		return take(name, from or e.kit, only)
	end
	local floor, motes = own("floor"), {}
	for i = 1, math.ceil(e.motes.count * (rich and 1 or 0.5)) do
		motes[i] = own("mote", nil, e.motes.pick and (i - 1) % e.drawings.mote.frames + 1)
	end
	local great = e.dress(own, form, rich)
	local pages = e.drawings.floor.frames
	local drift, lay = DRIFT[e.motes.mode], CFrame.Angles(math.rad(90), 0, 0)
	return function(at)
		local wide = at.rise * form.reach * (1 + 0.45 * at.burst)
		Forge.show(floor, CFrame.new(at.floor + v3(0, 0.07, 0)) * CFrame.Angles(0, pages and 0 or at.clock * 0.25, 0) * lay, v3(wide, wide, 1), pages and math.floor(at.clock * 9))
		for i, mote in ipairs(motes) do
			local spot, roll, size, page = drift(at, i, #motes)
			Forge.show(mote, CFrame.new(at.floor) * at.view * CFrame.new(spot) * CFrame.Angles(0, 0, roll), size * e.motes.size * at.rise, page)
		end
		great(at)
	end
end


return Element
