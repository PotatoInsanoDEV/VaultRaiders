-- The 12 bows side by side, weakest to strongest. FRONT=1 shows what the enemy sees; ONE=11 a single one, larger.
local Arsenal, Body, v3 = module("Arsenal"), module("Body"), Vector3.new
local shots = {}
for i, id in ipairs(Arsenal.Order) do
	if not ONE or tonumber(ONE) == i then
		local stand = Instance.new("Model")
		for _, name in ipairs({ "RightHand", "LeftHand" }) do
			local hand = Instance.new("Part")
			hand.Name, hand.Size, hand.Anchored, hand.Transparency = name, v3(0.2, 0.2, 0.2), true, 1
			hand.CFrame = CFrame.new(0, 20, i * 200)
			hand.Parent = stand
		end
		stand.Parent = workspace
		Arsenal.create(stand, "Archer", id)
		local at = v3(0, 20, i * 200 - 0.3)
		for _, from in ipairs(ONE and { v3(-15, 0, 0), v3(-12, 3, -11), v3(-3, 1, -15), v3(9, 5, 11) } or { FRONT and v3(-6, 3, -14) or v3(-17, 0, 0) }) do
			table.insert(shots, { from = at + from, to = at, fov = 32 })
		end
	end
end
return { shots = shots }
