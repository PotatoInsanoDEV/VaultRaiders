-- The 12 weapons of a class side by side, weakest to strongest: CLASS=Warrior
-- HAND=Left turns them so that the front (+X) faces the camera.
local ItemData = require(game:GetService("ReplicatedStorage").Modules.ItemData)
local Arsenal, Body, v3 = module("Arsenal"), module("Body"), Vector3.new
local shots = {}
for i, id in ipairs(Arsenal.Order) do
	local stand = Instance.new("Model")
	for _, name in ipairs({ "RightHand", "LeftHand" }) do
		local hand = Instance.new("Part")
		hand.Name, hand.Size, hand.Anchored, hand.Transparency = name, Vector3.one * 0.2, true, 1
		hand.CFrame = CFrame.new(i * 40 + (name == "RightHand" and 2 or -2), 20, 0) * CFrame.Angles(0, 0, 0)
		hand.Parent = stand
	end
	stand.Parent = workspace
	Arsenal.create(stand, CLASS or "Warrior", id)
	local spin = FRONT and v3(0, 1, -16) or v3(-14, 3, 0) -- the side of the blade, or its front
	local at = v3(i * 40 + (FRONT and 0 or 2), 21.4, FRONT and 0 or -1.8)
	table.insert(shots, { from = at + (FRONT and spin or v3(14, 2, -1)), to = at, fov = 34 })
end
return { shots = shots }
