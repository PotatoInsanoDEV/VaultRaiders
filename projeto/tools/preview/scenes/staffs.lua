-- The 12 staffs upright: MODE=side|front|back, close-ups of the heads with FRONT=early|mid|late
local Arsenal, Body, v3 = module("Arsenal"), module("Body"), Vector3.new
local shots = {}
local first = ({ early = 1, mid = 5, late = 9 })[FRONT]
local from = ({ side = v3(18, 1.5, 0), back = v3(5, 4, 17), front = v3(-6, 2, -17) })[MODE or "back"]
for i, id in ipairs(Arsenal.Order) do
	if not first or i >= first and i < first + 4 then
		local stand = Instance.new("Model")
		local hand = Instance.new("Part")
		hand.Name, hand.Size, hand.Anchored, hand.Transparency = "RightHand", Vector3.one * 0.2, true, 1
		hand.CFrame = CFrame.new(i * 60, 20, 0) * CFrame.Angles(math.rad(22), 0, math.rad(5))
		hand.Parent = stand
		stand.Parent = workspace
		Arsenal.create(stand, "Mage", id)
		local at = v3(i * 60, first and 22.6 + first * 0.24 or 22.6, 0)
		table.insert(shots, { from = at + (first and from * 0.5 or from), to = at, fov = 34 })
	end
end
return { shots = shots }
