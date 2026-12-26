local v3 = Vector3.new
local Fx, WS = module("SkillFx"), module("WeaponSkills")
workspace.CurrentCamera.CFrame = CFrame.lookAt(v3(3, 8, 15), v3(0, 3, -20))
for _, id in ipairs({ "RustySword", "IronSword", "SoldierSword", "KnightBlade", "RedcliffSword", "FrostFang", "FlameEdge", "StormCleaver", "VoidReaper", "SolarBrand", "DragonFury", "CelestialEdge" }) do
	local skill = WS.Get("Mage", id)
	Fx.prepare("Mage", id)
	task.wait(4)
	Fx.play("Mage", id, CFrame.new(0, 2.8, 0), v3(0, 2.8, -skill.Range), nil, {}, {})
	local most, at, busy, last = 0, 0, {}, 0
	for step = 1, 90 do
		task.wait(0.05)
		local n = 0
		for _, name in ipairs({ "SkillShapes", "EnergyLocal" }) do
			local f = workspace:FindFirstChild(name)
			for _, p in ipairs(f and f:GetChildren() or {}) do
				if p.Transparency < 1 then n += 1 end
			end
		end
		if n > most then most, at = n, step * 0.05 end
		if n > 0 then last = step * 0.05 end
		if step % 4 == 0 then table.insert(busy, n) end
	end
	local hit = skill.Contact + ((skill.Ticks or 1) - 1) * (skill.Interval or 0)
	print(string.format("COUNT %s %s max %d at %.2f, last hit %.2f, clean at %.2f (+%.2f) | %s", id, skill.Rarity, most, at, hit, last, last - hit, table.concat(busy, " ")))
end
return { shots = { { from = v3(3, 8, 15), to = v3(0, 3, -20), time = 0 } } }
