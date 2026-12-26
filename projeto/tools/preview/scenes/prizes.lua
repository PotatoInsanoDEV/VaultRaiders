-- for gui.mjs: the 3D prizes of the wheel and the sealed core of the summons
local Kit, HeroArt = module("HudKit"), module("HeroArt")
local gui = Kit.make("ScreenGui", game:GetService("Players").LocalPlayer.PlayerGui, { IgnoreGuiInset = true })
local list = { { "Gold", 40 }, { "Gold", 200 }, { "Gold", 600 }, { "IronShard", 3 }, { "MysticDust", 2 }, { "DragonScale", 1 }, { "VoidCrystal", 1 }, { "Core" } }
local pending = #list
for i, entry in ipairs(list) do
	local cell = Kit.make("Frame", gui, { Position = UDim2.fromScale((i - 1) % 4 / 4, (i - 1) // 4 / 2), Size = UDim2.fromScale(1 / 4, 1 / 2), BackgroundColor3 = Color3.fromRGB(34, 24, 28) })
	local function ready()
		pending -= 1
	end
	if entry[1] == "Core" then
		HeroArt.core(cell, ready)
	else
		HeroArt.prize(cell, entry[1], entry[2], ready)
	end
end
while pending > 0 do
	task.wait(0.1)
end
return {}
