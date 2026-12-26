-- One energy piece at several moments beside a hero: PIECE=slash COLOR=ff7818
-- VIEW=side changes the camera, TIMES=0.1,0.2 the moments.
local Energy, Body = module("Energy"), module("Body")
local v3 = Vector3.new
local Lighting = game:GetService("Lighting")
Lighting.PreviewSky, Lighting.PreviewHorizon = Color3.fromRGB(30, 26, 52), Color3.fromRGB(74, 62, 104)
Lighting.PreviewAmbient, Lighting.PreviewSun = Color3.fromRGB(104, 100, 132), Color3.fromRGB(150, 140, 140)
local floor = Instance.new("Part")
floor.Size, floor.CFrame, floor.Anchored, floor.Color = v3(160, 1, 160), CFrame.new(0, -0.5, 0), true, Color3.fromRGB(58, 52, 70)
floor.Material = Enum.Material.Slate
floor.Parent = workspace
local hero = Body.create(CLASS or "Warrior", CFrame.new(({ impact = -5, pillar = -3, projectiles = -7, bolts = 0 })[PIECE] or 0, 0, 0))
hero.Base.Anchored = true
hero.Parent = workspace
Body.outline(hero)

local palette = Energy.palette(Color3.fromHex(COLOR or "ff7818"))
Energy.prepare(palette)
task.wait(3)

local middle = v3(0, 3, 0)
local scenes = {
	slash = { times = { 0.02, 0.06, 0.12, 0.21, 0.29, 0.37 }, from = v3(5, 9, 17), to = v3(0, 2.6, -2), run = function()
		Energy.slash(CFrame.new(middle) * CFrame.Angles(0.25, 0, 0.45), palette, { radius = 7 })
	end },
	impact = { times = { 0.02, 0.09, 0.16, 0.2, 0.25, 0.32 }, from = v3(-4, 7, 17), to = v3(1.5, 3.6, -2), run = function()
		Energy.impact(v3(3, 4, -2), palette, { size = 5 })
	end },
	cracks = { times = { 0.05, 0.12, 0.3, 1, 1.8, 2.25 }, from = v3(8, 16, 22), to = v3(0, 0.5, 0), run = function()
		Energy.cracks(Vector3.zero, palette, { radius = 13 })
	end },
	pillar = { times = { 0.04, 0.1, 0.3, 0.6, 0.9, 1.02 }, from = v3(-9, 7, 30), to = v3(3, 10, -6), run = function()
		Energy.pillar(v3(6, 0, -9), palette, {})
	end },
	flames = { times = { 0.15, 0.5, 0.9, 1.3, 1.7, 2.1 }, from = v3(4, 6, 15), to = v3(0, 4, 0), run = function()
		Energy.flames(Vector3.zero, palette, { style = STYLE or "body" })
		if STYLE == "foot" then
			Energy.flames(v3(1.4, 0, 0), palette, { style = "foot" })
		end
	end },
	threads = { times = { 0.2, 0.5, 0.8, 1.1, 1.4, 1.7 }, from = v3(4, 6, 17), to = v3(0, 3.6, 0), run = function()
		if ONLY ~= "ribbon" then
			Energy.wisps(Vector3.zero, palette)
		end
		if ONLY ~= "wisps" then
			Energy.ribbon(Vector3.zero, palette)
		end
	end },
	bolts = { times = { 0.06, 0.12, 0.2, 0.24, 0.3, 0.33 }, from = v3(3, 7, 20), to = v3(0, 4, 0), run = function()
		Energy.thorns(v3(-9, 0, -2), v3(-5, 10, -2), palette)
		Energy.thorns(v3(-9, 2, 2), v3(-2, 4, 2), palette)
		Energy.arc(v3(9, 0, -2), v3(5, 10, -2), palette, { time = 0.35 })
		Energy.arcs(Vector3.zero, palette)
	end },
	projectiles = { times = { 0.3, 0.45, 0.6 }, from = v3(-3, 7, 19), to = v3(-0.5, 4.4, 0), run = function()
		for i, kind in ipairs({ "orb", "arrow", "comet" }) do
			Energy.projectile(kind, palette, { size = 1.2 }):place(CFrame.new(({ -3.2, -0.5, 0.5 })[i], ({ 2.6, 5.2, 8 })[i], 0) * CFrame.Angles(0, 1.25, 0))
		end
	end },
}
-- everything together: an awakened hero, a flying slash and a blow landing
scenes.all = { times = { 0.1, 0.2, 0.42 }, from = v3(-13, 9, 21), to = v3(3, 4.4, -4), run = function()
	Energy.flames(Vector3.zero, palette, { style = "body" })
	Energy.cracks(Vector3.zero, palette, { radius = 9, slabs = 7 })
	Energy.arcs(Vector3.zero, palette, { black = true, radius = 3, height = 6 })
	Energy.slash(CFrame.new(1, 3.4, -1) * CFrame.Angles(0.2, -0.6, -0.5), palette, { radius = 8, side = -1, hold = 0.3, velocity = v3(14, 0, -18) })
	Energy.impact(v3(11, 4.5, -12), palette, { size = 7 })
end }
local scene = scenes[PIECE or "slash"]
scene.run()
local shots = {}
local from, to = scene.from, scene.to
if VIEW == "side" then
	from = to + v3((from - to).Z, (from - to).Y * 0.35, -(from - to).X)
elseif VIEW == "top" then
	from = to + v3(0, (from - to).Magnitude, 3)
elseif VIEW == "back" then
	from = to + v3(-(from - to).X, (from - to).Y, -(from - to).Z)
end
if ZOOM then
	from = to + (from - to) * tonumber(ZOOM)
end
for _, time in ipairs(TIMES and string.split(TIMES, ",") or scene.times) do
	table.insert(shots, { from = from, to = to, fov = 42, time = tonumber(time) })
end
return { shots = shots }
