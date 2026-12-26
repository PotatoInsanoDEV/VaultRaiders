-- The 12 Tank weapons, weakest to strongest: MODE=hammers (default), shields, backs. WEAPON=Id,Id shows only those.
local Arsenal, v3 = module("Arsenal"), Vector3.new
local shots = {}
for i, id in ipairs(Arsenal.Order) do
	if not WEAPON or string.find(WEAPON, id) then
		local at = CFrame.new(i * 60, 20, 0)
		local stand = Instance.new("Model")
		for name, x in pairs({ RightHand = 10, LeftHand = -10 }) do
			local hand = Instance.new("Part")
			hand.Name, hand.Size, hand.Anchored, hand.Transparency = name, Vector3.one * 0.2, true, 1
			hand.CFrame = at * CFrame.new(x, 0, 0) * CFrame.Angles(name == "RightHand" and math.rad(45) or 0, 0, 0)
			hand.Parent = stand
		end
		stand.Parent = workspace
		Arsenal.create(stand, "Tank", id)
		local to, from = at * v3(10, 3.4, 0), v3(14, 2.5, -9)
		if MODE == "shields" then
			to, from = at * v3(-10, 0.9, -0.5), v3(-3, 2, -13)
		elseif MODE == "backs" then
			to, from = at * v3(-10, 0.9, -0.5), v3(4, 3, 13)
		end
		table.insert(shots, { from = to + from, to = to, fov = 32 })
	end
end
return { shots = shots }
