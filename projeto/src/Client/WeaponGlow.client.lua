-- Puts the aura of the weapon (WeaponAura) on every hero in the world and lets it flare up
-- with each blow and skill. HeroDresser raises "LookVersion" when it has built a new body
-- and weapon; the old aura goes away with the old body.

local Players = game:GetService("Players")
local WeaponAura = require(script.Parent:WaitForChild("WeaponAura"))

local localPlayer = Players.LocalPlayer

local function dress(character)
	local version = character:GetAttribute("LookVersion")
	local look = character:FindFirstChild("HeroLook")
	local weapon = look and look:FindFirstChild("ClassWeapon")
	if not version or not weapon then
		return
	end
	-- the server only shows ids that exist, but the first moments may have none
	local class, id = character:GetAttribute("Class"), character:GetAttribute("Weapon") or "RustySword"
	local ok, problem = pcall(WeaponAura.wear, weapon, class, id, { live = true, mine = character == localPlayer.Character })
	if not ok then
		warn("[WeaponGlow] " .. tostring(problem))
	end
end

-- Seconds and strength of the flare: a blow is short, a skill is long.
local function flare(character)
	local look = character:FindFirstChild("HeroLook")
	local aura = look and WeaponAura.of(look:FindFirstChild("ClassWeapon"))
	if aura then
		local blow = string.find(character:GetAttribute("Action") or "", "^Attack") ~= nil
		aura:swing(blow and 0.6 or 1.3, blow and 1 or 1.7)
	end
end

local function watch(character)
	character:GetAttributeChangedSignal("LookVersion"):Connect(function()
		dress(character)
	end)
	character:GetAttributeChangedSignal("ActionSeq"):Connect(function()
		flare(character)
	end)
	dress(character)
end

local function watchPlayer(player)
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end
end

Players.PlayerAdded:Connect(watchPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	watchPlayer(player)
end
