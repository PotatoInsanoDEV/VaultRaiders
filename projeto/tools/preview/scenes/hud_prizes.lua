-- for gui.mjs: the textures and icons of the prize screens
local Kit = module("HudKit")
local gui = Kit.make("ScreenGui", game:GetService("Players").LocalPlayer.PlayerGui, { IgnoreGuiInset = true })
local back = Kit.make("Frame", gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Kit.Colors.Night })
Kit.picture(back, "rays", { Position = UDim2.fromOffset(660, 0), Size = UDim2.fromOffset(600, 600), ImageColor3 = Kit.Colors.Gold })
for i, id in ipairs({ "IronShard", "MysticDust", "DragonScale", "VoidCrystal" }) do
	local card = Kit.picture(back, "plaque", { Position = UDim2.fromOffset(10 + (i - 1) * 160, 10), Size = UDim2.fromOffset(150, 190), ImageColor3 = ({ Color3.fromRGB(190, 190, 190), Color3.fromRGB(70, 140, 230), Color3.fromRGB(160, 70, 220), Color3.fromRGB(240, 180, 40) })[i] })
	Kit.icon(card, id, "Prize", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(110, 110) })
	Kit.icon(back, id, "Prize", { Position = UDim2.fromOffset(20 + (i - 1) * 60, 220), Size = UDim2.fromOffset(48, 48) })
end
task.wait(8)
return {}
