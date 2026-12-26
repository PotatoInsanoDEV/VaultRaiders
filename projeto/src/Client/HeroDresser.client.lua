-- Dresses every player's character with the mesh hero body and weapon. The server
-- only hides the avatar and publishes attributes (Class, Skin, Weapon); runtime
-- meshes do not replicate, so each client builds what it sees.

local Players = game:GetService("Players")
local Heroes = script.Parent:WaitForChild("Heroes")
local Body = require(Heroes:WaitForChild("Body"))
local Arsenal = require(Heroes:WaitForChild("Arsenal"))

local WATCHED = { "Class", "Skin", "Weapon" }
local orders = setmetatable({}, { __mode = "k" }) -- [character] = number of the latest dressing

local function clear(character)
	local old = character:FindFirstChild("HeroLook")
	if old then
		old:Destroy()
	end
end

-- Mesh creation can be switched off for an experience: show the plain avatar then.
local function showAvatar(character)
	for _, object in ipairs(character:GetDescendants()) do
		if object:IsA("BasePart") and object.Name ~= "HumanoidRootPart" then
			object.Transparency = 0
		end
	end
end

local function dress(character)
	local class = character:GetAttribute("Class")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not Body.Height[class] or not humanoid or not root then
		return
	end
	local order = (orders[character] or 0) + 1
	orders[character] = order
	local skin, weapon = character:GetAttribute("Skin"), character:GetAttribute("Weapon")
	local feet = CFrame.new(0, -(humanoid.HipHeight + root.Size.Y / 2), 0)
	local ok, look = pcall(Body.create, class, CFrame.new(0, -500, 0), skin)
	if not ok then
		warn("[HeroDresser] corpo: " .. tostring(look))
		showAvatar(character)
		return
	end
	local armed, arms = pcall(Arsenal.create, look, class, weapon)
	if not armed then
		warn("[HeroDresser] arma: " .. tostring(arms))
	end
	-- the meshes may have taken a while: he may have left or changed clothes again
	if not character.Parent or not root.Parent or orders[character] ~= order then
		look:Destroy()
		return
	end
	clear(character)
	look:PivotTo(root.CFrame * feet)
	local joint = Instance.new("Weld")
	joint.Part0, joint.Part1, joint.C0 = root, look.Base, feet
	joint.Parent = look.Base
	look.Parent = character
	Body.outline(look)
	character:SetAttribute("LookVersion", (character:GetAttribute("LookVersion") or 0) + 1) -- local signal for SkinAura
end

local function watch(character)
	local queued = false
	local function refresh()
		if queued then
			return
		end
		queued = true
		task.delay(0.15, function() -- several attributes change together
			queued = false
			if character.Parent then
				dress(character)
			end
		end)
	end
	for _, name in ipairs(WATCHED) do
		character:GetAttributeChangedSignal(name):Connect(refresh)
	end
	character:WaitForChild("Humanoid", 20)
	character:WaitForChild("HumanoidRootPart", 20)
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
