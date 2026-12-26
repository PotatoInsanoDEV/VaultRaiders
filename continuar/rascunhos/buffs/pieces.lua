local v3 = Vector3.new
local Art = module("SkillFx") and module("Kit")
module("BuffPieces")
local L = game:GetService("Lighting")
L.PreviewSky, L.PreviewHorizon = Color3.fromRGB(58, 62, 120), Color3.fromRGB(110, 100, 158)
local list = { { "gale", "Star", 1 }, { "lick", "Fire", 1 }, { "hoop", "Storm", 1 }, { "shellEdge", "Sun", 1 }, { "puff", "Void", 1 }, { "tear", "Blood", 2 }, { "cure", "Blood", 1 }, { "wingR", "Sun", 0.4 }, { "serpent", "Dragon", 1.6 }, { "scale", "Dragon", 2 }, { "eye", "Steel", 1 }, { "heart", "Fire", 1 }, { "nimbus", "Sun", 1.2 }, { "hunter", "Star", 1.1 }, { "dial", "Star", 0.13 }, { "hand", "Star", 0.13 }, { "shaft", "Sun", 0.2 }, { "pennant", "Royal", 0.2 } }
local shots = {}
workspace.CurrentCamera.CFrame = CFrame.lookAt(v3(300, 40, 60), v3(300, 20, 0))
for i, one in ipairs(list) do
	local cast = Art.castOf(CFrame.new(), v3(0, 0, -10), Art.PALETTES[one[2]], nil, { quiet = true })
	local at = v3(i * 60, 20, 0)
	local kinds = one[1] == "shellEdge" and { "buff.shellEdge", "buff.shellGlass" } or { "buff." .. one[1] }
	Art.show(cast, kinds, 200, function(pieces)
		return function()
			local tilt = (one[1] == "dial" or one[1] == "hand") and CFrame.Angles(1.3, 0, 0) or one[1] == "tear" and CFrame.Angles(0, 1.2, 0) or CFrame.Angles(0, 0.35, 0)
			Art.place(pieces[1], CFrame.new(at) * tilt, one[3])
			if pieces[2] then Art.place(pieces[2], CFrame.new(at) * tilt, one[3], 0.6) end
		end
	end)
	local high = ({ lick = 0.5, shellEdge = 1.1, serpent = 0.8, shaft = 1, pennant = 1.2, wingR = 0.6, gale = 0.3 })[one[1]] or 0
	local side = ({ wingR = 0.9, pennant = 0.4 })[one[1]] or 0
	shots[i] = { from = at + v3(side, high + 1.1, 4.2), to = at + v3(side, high, 0), fov = 40 }
end
task.wait(6)
return { shots = shots }
