-- TEMP STUDIO
local RS = game:GetService("ReplicatedStorage")
local M = require(RS.Modules.MeshKit)
local P = require(RS.Modules:WaitForChild("PaintKit"))
local v3, v2, rgb = Vector3.new, Vector2.new, Color3.fromRGB
local base = CFrame.new(0, 900, 0)
local function show(name, x, make)
	local t = os.clock()
	local ok, part = pcall(make)
	print("[PROBE]", name, ok, ok and part.Size or part, math.floor((os.clock() - t) * 1000) .. "ms")
	if ok then
		part.Anchored = true
		part:PivotTo(base * CFrame.new(x, 0, 0))
		part.Parent = workspace
	end
	return ok and part
end
task.wait(4)
local floor = Instance.new("Part")
floor.Size = v3(80, 1, 40) floor.Position = v3(0, 896.5, 0) floor.Anchored = true floor.Color = rgb(70, 74, 100) floor.Parent = workspace
local hair = show("hair", -12, function()
	return M.part("hair", function(s)
		local r = Random.new(4)
		s:loft({ { y = -0.6, w = 1.5, d = 1.5, r = 1, color = rgb(150, 140, 170) }, { y = 0.1, w = 2, d = 2, r = 1, color = rgb(190, 180, 205) }, { y = 0.7, w = 1.5, d = 1.5, r = 1, color = rgb(200, 190, 215) }, { y = 1, w = 0.5, d = 0.5, r = 1, color = rgb(210, 200, 225) } })
		for ring = 0, 3 do
			local n = 12 - ring * 2
			for i = 0, n - 1 do
				local a = (i + ring * 0.5) / n * math.pi * 2
				local out = v3(math.sin(a), 0, math.cos(a))
				local h = -0.1 + ring * 0.33
				local len = 1.2 + r:NextNumber(-0.2, 0.3)
				local up = -0.25 + ring * 0.45
				local from = out * (0.85 - ring * 0.2) + v3(0, h, 0)
				s:lock({ path = { from, from + out * len * 0.5 + v3(0, len * (up + 0.35), 0), from + out * len + v3(0, len * up, 0) }, width = 0.62, thick = 0.26, normal = out * 0.6 + v3(0, 1, 0), root = rgb(226, 214, 232), tip = rgb(255, 250, 250), shade = rgb(120, 100, 140) })
			end
		end
	end)
end)
local ink = hair and Instance.new("Highlight")
if ink then ink.FillTransparency = 1 ink.OutlineColor = rgb(30, 14, 30) ink.DepthMode = Enum.HighlightDepthMode.Occluded ink.Parent = hair end
show("blade", -6, function()
	return M.part("blade", function(s)
		local o = { v2(-0.3, -3), v2(0.35, -3) }
		for i = 0, 6 do table.insert(o, v2(0.55, -2.6 + i * 0.8)) table.insert(o, v2(0.95, -2.2 + i * 0.8)) end
		for _, p in ipairs({ v2(0.5, 3.2), v2(-0.5, 4.6), v2(-0.45, 2), v2(-0.6, -1) }) do table.insert(o, p) end
		s:plate(o, { thick = 0.3, bevel = 0.06, trim = 0.08, face = rgb(34, 24, 32), edge = rgb(255, 150, 40), border = rgb(120, 40, 30) })
	end)
end)
local bands = { { 0, rgb(255, 255, 255), 1 }, { 0.12, rgb(255, 214, 70), 1 }, { 0.35, rgb(255, 120, 20), 1 }, { 0.6, rgb(20, 8, 14), 1 }, { 0.85, rgb(255, 70, 110), 0.5 } }
for i, material in ipairs({ Enum.Material.Neon, Enum.Material.SmoothPlastic }) do
	local c = show("crescent" .. material.Name, -1 + i * 6 - 4, function()
		return M.part("crescent", function(s) s:crescent({ radius = 3, width = 1.6, from = -100, to = 100, bands = bands, lift = 0.4 }) end, { twoSided = true })
	end)
	if c then c.Material = material c:PivotTo(base * CFrame.new(-1 + i * 6 - 4, 0, 0) * CFrame.Angles(math.rad(70), 0, 0)) end
end
local head = show("head", 13, function()
	return M.part("head", function(s)
		s:loft({ { y = -1, w = 1, d = 1.2, r = 0.7 }, { y = -0.8, w = 1.7, d = 1.7, r = 0.6 }, { y = 0, w = 2, d = 1.9, r = 0.6 }, { y = 0.8, w = 1.9, d = 1.8, r = 0.7 }, { y = 1, w = 1.2, d = 1.2, r = 0.8 } }, { segments = 28 })
	end, { crease = 70 })
end)
if head then
	head.TextureContent = P.texture("face", 512, 256, rgb(255, 214, 186), function(c)
		for _, side in ipairs({ -1, 1 }) do
			local x = 256 + side * 34
			c:ellipse(x, 130, 17, 25, rgb(250, 250, 255))
			c:ellipse(x + side, 134, 13, 21, function(_, y) return rgb(120, 40, 20):Lerp(rgb(255, 180, 60), math.clamp((y - 116) / 38, 0, 1)) end)
			c:ellipse(x + side, 134, 5, 10, rgb(50, 14, 14))
			c:ellipse(x - 5, 124, 5, 6, rgb(255, 255, 255))
			c:stroke(P.curve({ v2(x - side * 18, 118), v2(x, 104), v2(x + side * 22, 116) }), function(t) return 4 + 5 * t end, rgb(36, 14, 26))
			c:stroke({ v2(x - side * 16, 92), v2(x + side * 20, 86) }, function(t) return 6 - 3 * t end, rgb(120, 90, 120))
		end
		c:stroke(P.curve({ v2(247, 172), v2(256, 175), v2(265, 171) }), 3, rgb(130, 50, 50))
	end)
	print("[PROBE] textura ok")
end

return { shots = { { from = v3(0, 903, -24), to = v3(0, 900.4, 0), fov = 60 }, { from = v3(-9, 903, -8), to = v3(-12, 900.4, 0), fov = 40 }, { from = v3(12, 900.6, -6), to = v3(13, 900, 0), fov = 30 }, { from = v3(-1, 903, -14), to = v3(-1, 900.4, 0), fov = 50 } } }
