-- Dresses every hero with the art of the equipped skin, see SkinLook.
-- HeroDresser raises the attribute "LookVersion" whenever it has built a new body;
-- everything welded to the body goes away with the old one.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Remotes"))
local SkinLook = require(script.Parent:WaitForChild("SkinLook"))
local Wings = require(script.Parent:WaitForChild("Skins"):WaitForChild("Wings"))

local v3 = Vector3.new
local FAR = 90 -- beyond this only what is welded to the hero stays
local localPlayer = Players.LocalPlayer

local folder = Instance.new("Folder")
folder.Name = "SkinLocal"
folder.Parent = workspace

local looks = {} -- [character] = what surrounds it, see SkinLook.wear

---------------------------------------------------------------- building
local function remove(character)
	if looks[character] then
		SkinLook.remove(looks[character])
		looks[character] = nil
	end
end

local function build(character)
	remove(character)
	local id, class = character:GetAttribute("Skin"), character:GetAttribute("Class")
	local body = character:FindFirstChild("HeroLook")
	if not id or not body then
		return
	end
	local version = character:GetAttribute("LookVersion")
	local look = SkinLook.wear(body, class, id, {
		share = character == localPlayer.Character and 1 or 0.6,
		parent = folder,
		stillThere = function()
			return body.Parent == character and character:IsDescendantOf(workspace) and character:GetAttribute("LookVersion") == version
		end,
	})
	if look then
		look.character = character
		looks[character] = look
	end
end

local function watch(character)
	local function refresh()
		if not character:GetAttribute("LookVersion") then
			return
		end
		local ok, problem = pcall(build, character)
		if not ok then
			warn("[SkinAura] " .. tostring(problem))
		end
	end
	character:GetAttributeChangedSignal("LookVersion"):Connect(refresh)
	character:GetAttributeChangedSignal("ActionSeq"):Connect(function()
		if looks[character] then
			looks[character].acted = os.clock()
		end
	end)
	character.AncestryChanged:Connect(function()
		if not character:IsDescendantOf(workspace) then
			remove(character)
		end
	end)
	refresh()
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

---------------------------------------------------------------- moving
local parts, frames = {}, {}
local nextCheck = 0
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	local check = now >= nextCheck
	nextCheck = check and now + 0.25 or nextCheck
	for _, look in pairs(looks) do
		if check then
			local near = (look.base.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < FAR
			SkinLook.settle(look, near, look.character:GetAttribute("Awakened") ~= nil)
		end
		if look.near then
			SkinLook.surround(look, now, parts, frames)
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(parts)
		table.clear(frames)
	end
end)

RunService.Stepped:Connect(function(_, dt)
	for _, look in pairs(looks) do
		local root = look.character:FindFirstChild("HumanoidRootPart")
		if look.wings and look.near and root then
			local velocity = root.AssemblyLinearVelocity
			local fold = math.clamp(v3(velocity.X, 0, velocity.Z).Magnitude / 16, 0, 1) * 0.8
			if look.acted and os.clock() - look.acted < 1.2 then -- out of the way of the fight
				fold = math.max(fold, 0.6)
			end
			Wings.beat(look.wings, dt, fold)
		end
	end
end)

Remotes.Get("PlayVFX").OnClientEvent:Connect(function(kind, _, _, _, character)
	if kind ~= "Attack" and character and looks[character] then
		SkinLook.flourish(looks[character])
	end
end)
