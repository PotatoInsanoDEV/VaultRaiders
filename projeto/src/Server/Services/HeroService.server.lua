-- Hides the player's own avatar, which stays only for physics. The visible hero
-- is built by every client (Client/HeroDresser).

local Players = game:GetService("Players")
local takeAsset = require(script.Parent.AssetVault).take

-- Store armour the heroes no longer wear: only kept out of the world.
for _, unused in ipairs({ "Knight of Redcliff", "Korblox Mage", "RedcliffPaladinHelmet", "Enchanted Knight", "Wren Brightblade" }) do
	takeAsset(unused)
end

local function hide(object)
	if object:IsA("Accessory") then
		task.defer(object.Destroy, object)
	elseif object:IsA("BasePart") or (object:IsA("Decal") and object.Parent and object.Parent.Name == "Head") then
		object.Transparency = 1
	end
end

local function watchCharacter(character)
	character.DescendantAdded:Connect(hide)
	for _, object in ipairs(character:GetDescendants()) do
		hide(object)
	end
end

local function watchPlayer(player)
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		watchCharacter(player.Character)
	end
end

Players.PlayerAdded:Connect(watchPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	watchPlayer(player)
end
