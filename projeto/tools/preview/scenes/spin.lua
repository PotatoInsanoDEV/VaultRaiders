-- for gui.mjs: --mode "Wheel <prize 1-8>" or "Gacha <skin id>"; the reveal starts when the scene returns.
-- "Wheel touch 6" touches a prize on the reel, "Gacha see <skin id>" a skin on offer.
-- "Wheel" / "Gacha" alone show the panel. Use --time 0.4,1.2,... to look at the reveal.
local screen, prize, touched = table.unpack(string.split(MODE or "Gacha", " "))
if touched then
	prize = nil
end
character(CLASS, CFrame.new(), {})
DATA.Replies = {
	GetSpinState = { Gold = 18450, FreeIn = prize and 1500 or 0, Owned = { CopperSpark = true, TideCaller = true, SlateMist = true } },
	RequestSpin = { Ok = true, Index = tonumber(prize), Duration = 5 },
	RequestSummon = { Ok = true, SkinId = prize, Refund = prize == "CopperSpark" and 90 or 0 },
}
client("Spin")
game:GetService("ProximityPromptService").PromptTriggered:fire({ Name = screen == "Wheel" and "SpinWheelPrompt" or "GachaPrompt" })
task.wait(screen == "Gacha" and not prize and 40 or 9)
if touched then
	local ItemData, SpinData = module("ItemData"), module("SpinData")
	local wanted = screen == "Gacha" and ItemData.Skins[touched].DisplayName or string.upper(SpinData.Wheel[tonumber(touched)].Label)
	for _, object in ipairs(game:GetService("Players").LocalPlayer.PlayerGui.SpinUI:GetDescendants()) do
		if object:IsA("TextLabel") and string.upper(object.Text) == string.upper(wanted) then
			local card = object.Parent:IsA("TextButton") and object.Parent or object.Parent:FindFirstChildOfClass("TextButton")
			if card then
				card.Activated:fire()
				break
			end
		end
	end
	task.wait(6)
end
if prize == "refused" then
	DATA.Replies.RequestSummon = { Ok = false, Message = "Ouro insuficiente." }
	DATA.Replies.RequestSpin = DATA.Replies.RequestSummon
end
if prize then
	for _, object in ipairs(game:GetService("Players").LocalPlayer.PlayerGui.SpinUI:GetDescendants()) do
		if object:IsA("TextLabel") and (string.find(object.Text, "^GIRAR") or string.find(object.Text, "^INVOCAR")) then
			object.Parent.Activated:fire()
		end
	end
end
return {}
