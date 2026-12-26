-- The speech bubble of the townsfolk (gui.mjs), short and long lines.
local Bubble = module("SpeechBubble")
local gui = Instance.new("ScreenGui")
gui.Parent = game:GetService("Players").LocalPlayer.PlayerGui
for i, line in ipairs({ { "CONSELHEIRA ÍRIS", "Bem-vindo à Casa das Guildas." }, { "MESTRE BRASA", "A Placa do Vazio é a minha obra-prima. Leva dez Fragmentos de Ferro." } }) do
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency, holder.Size, holder.Position, holder.Parent = 1, UDim2.fromOffset(330, 98), UDim2.fromOffset(20, i * 110 - 90), gui
	local _, name, text = Bubble.draw(holder)
	name.Text, text.Text = line[1], line[2]
end
task.wait(3)
