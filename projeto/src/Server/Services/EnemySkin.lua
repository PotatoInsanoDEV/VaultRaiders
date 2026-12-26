-- Dresses the procedural enemy rigs with Creator Store characters. The rig keeps
-- its joints (so all animations still work) and its weapon; the block body is hidden.

local AssetVault = require(script.Parent.AssetVault)

local EnemySkin = {}

local function detail(base, head, className, size, offset, color, material)
	local part = Instance.new(className)
	part.Name = "Detail"
	part.Size = size
	part.Color = color
	part.Material = material
	part.CanCollide = false
	part.CanQuery = false
	part.Massless = true
	part.CFrame = head.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Part0 = base
	weld.Part1 = part
	weld.C0 = base.CFrame:ToObjectSpace(part.CFrame)
	weld.Parent = part
	part.Parent = head.Parent
end

-- The classic goblin head is plain, so add glowing eyes and pointed ears.
local function goblinFace(base, head)
	if not head then
		return
	end
	local smile = head:FindFirstChildOfClass("Decal")
	if smile then
		smile:Destroy()
	end
	local h = head.Size.Y
	for _, side in ipairs({ -1, 1 }) do
		detail(base, head, "Part", Vector3.new(h * 0.26, h * 0.13, h * 0.1),
			CFrame.new(side * h * 0.22, h * 0.08, -h * 0.68) * CFrame.Angles(0, 0, side * 0.35),
			Color3.fromRGB(255, 214, 60), Enum.Material.Neon)
		detail(base, head, "WedgePart", Vector3.new(h * 0.18, h * 0.85, h * 0.45),
			CFrame.new(side * h * 0.9, h * 0.15, 0) * CFrame.Angles(0, 0, -side * 1.2),
			Color3.fromRGB(96, 140, 62), Enum.Material.SmoothPlastic)
	end
end

local function warlordFace(base, head)
	if not head then
		return
	end
	local smile = head:FindFirstChildOfClass("Decal")
	if smile then
		smile:Destroy()
	end
	local h = head.Size.Y
	for _, side in ipairs({ -1, 1 }) do
		detail(base, head, "Part", Vector3.new(h * 0.3, h * 0.12, h * 0.1),
			CFrame.new(side * h * 0.22, h * 0.05, -h * 0.68) * CFrame.Angles(0, 0, side * 0.4),
			Color3.fromRGB(255, 55, 30), Enum.Material.Neon)
		detail(base, head, "WedgePart", Vector3.new(h * 0.22, h * 0.9, h * 0.4),
			CFrame.new(side * h * 0.55, h * 0.75, 0) * CFrame.Angles(0, 0, -side * 0.6),
			Color3.fromRGB(235, 220, 190), Enum.Material.SmoothPlastic)
	end
end

local SKINS = {
	Grunt = { asset = "Goblin", height = 5.6, bar = 6.6, head = Color3.fromRGB(96, 140, 62), face = goblinFace,
		keep = { "Handle", "ClubHead", "Spike" } },
	Raider = { asset = "Skeleton", height = 6.6, bar = 7.6,
		keep = { "Grip", "Guard", "Blade", "BladeTip", "Edge" } },
	Shaman = { asset = "Korblox Deathspeaker", height = 6.6, bar = 8.2, tint = Vector3.new(1.3, 0.6, 1.6),
		keep = { "Staff", "Prong", "Orb", "Rune", "HandFlame" } },
	Boss_Warlord = { asset = "Korblox General", height = 13, bar = 15.5, tint = Vector3.new(1.8, 0.5, 0.45), face = warlordFace,
		keep = { "Haft", "Pommel", "AxeHub", "AxeBlade", "AxeCrescent", "AxeEdge", "AxeSpike" } },
}

-- Load at startup so the models leave the world before anyone plays.
for _, spec in pairs(SKINS) do
	spec.model = AssetVault.take(spec.asset)
end

-- Some models name every piece "Part": tell them apart by where they sit.
local function namePieces(source)
	if source:FindFirstChild("Torso", true) or source:FindFirstChild("UpperTorso", true) then
		return
	end
	local parts = {}
	for _, part in ipairs(source:GetDescendants()) do
		if part:IsA("BasePart") then
			table.insert(parts, part)
		end
	end
	if #parts ~= 6 then
		warn("[EnemySkin] Formato desconhecido: " .. source.Name)
		return
	end
	table.sort(parts, function(a, b)
		return a.Position.Y > b.Position.Y
	end)
	local head = parts[1]
	local upper = { parts[2], parts[3], parts[4] }
	local right = head.CFrame.RightVector
	local function side(part)
		return (part.Position - head.Position):Dot(right)
	end
	table.sort(upper, function(a, b)
		return side(a) < side(b)
	end)
	local legs = { parts[5], parts[6] }
	table.sort(legs, function(a, b)
		return side(a) < side(b)
	end)
	head.Name = "Head"
	upper[1].Name, upper[2].Name, upper[3].Name = "Left Arm", "Torso", "Right Arm"
	legs[1].Name, legs[2].Name = "Left Leg", "Right Leg"
end

local function limbOf(part)
	if part.Parent:IsA("Accoutrement") then
		return "Skull"
	end
	local name = part.Name
	if name == "Head" then
		return "Skull"
	end
	local side = name:find("Left") and "L" or name:find("Right") and "R"
	if side and (name:find("Arm") or name:find("Hand")) then
		return side .. "Arm"
	elseif side and (name:find("Leg") or name:find("Foot")) then
		return side .. "Leg"
	end
	return "Chest"
end

local function copy(source, scale, spec, limb)
	local piece = source:Clone()
	for _, child in ipairs(piece:GetChildren()) do
		if child:IsA("SpecialMesh") then
			-- Only file meshes need it: the built-in head shape already follows the part size.
			if child.MeshType == Enum.MeshType.FileMesh then
				child.Scale *= scale
			end
			child.Offset *= scale
			if spec.tint then
				child.VertexColor = spec.tint
			end
		elseif not (child:IsA("SurfaceAppearance") or child:IsA("Decal")) then
			child:Destroy()
		end
	end
	if limb == "Skull" and spec.head then
		piece.Color = spec.head
	end
	piece.Name = "Skin"
	piece.Size = source.Size * scale
	piece.Anchored = false
	piece.CanCollide = false
	piece.CanTouch = false
	piece.Massless = true
	return piece
end

-- `model` is in rig space: origin on the floor, facing -Z. Returns the health bar height.
function EnemySkin.apply(archetypeName, model)
	local spec = SKINS[archetypeName]
	local source = spec and spec.model
	if source then
		namePieces(source)
	end
	local torso = source and (source:FindFirstChild("Torso", true) or source:FindFirstChild("UpperTorso", true))
	if not torso then
		return nil
	end

	local sources = {}
	local low, high = math.huge, -math.huge
	for _, part in ipairs(source:GetDescendants()) do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.Transparency < 1 then
			table.insert(sources, part)
			if not part.Parent:IsA("Accoutrement") then
				low = math.min(low, part.Position.Y - part.Size.Y / 2)
				high = math.max(high, part.Position.Y + part.Size.Y / 2)
			end
		end
	end
	local scale = spec.height / math.max(high - low, 1)

	-- Hide the block body, keeping the weapon.
	local kept = {}
	for _, name in ipairs(spec.keep) do
		kept[name] = true
	end
	local weapons = {}
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") and part ~= model.PrimaryPart then
			if kept[part.Name] then
				table.insert(weapons, part)
			else
				part.Transparency = 1
				for _, light in ipairs(part:GetChildren()) do
					if light:IsA("Light") then
						light:Destroy()
					end
				end
			end
		end
	end

	local root = CFrame.new(0, (torso.Position.Y - low) * scale, 0)
	local rightArm, headPiece
	for _, part in ipairs(sources) do
		local limb = limbOf(part)
		local base = model:FindFirstChild(limb) or model:FindFirstChild("Chest")
		local relative = torso.CFrame:ToObjectSpace(part.CFrame)
		local piece = copy(part, scale, spec, limb)
		piece.CFrame = root * (relative.Rotation + relative.Position * scale)
		local weld = Instance.new("Weld")
		weld.Part0 = base
		weld.Part1 = piece
		weld.C0 = base.CFrame:ToObjectSpace(piece.CFrame)
		weld.Parent = piece
		piece.Parent = model
		if part.Name == "Head" then
			headPiece = piece
		end
		if limb == "RArm" and (not rightArm or piece.Position.Y < rightArm.Position.Y) then
			rightArm = piece
		end
	end

	if spec.face then
		spec.face(model:FindFirstChild("Skull") or model:FindFirstChild("Chest"), headPiece)
	end

	-- Move the weapon into the new hand.
	local rigArm = model:FindFirstChild("RArm")
	if rightArm and rigArm then
		local rigHand = rigArm.Position - Vector3.new(0, rigArm.Size.Y / 2 - 0.3, 0)
		local newHand = rightArm.Position - Vector3.new(0, rightArm.Size.Y / 2 - 0.3 * scale, 0)
		local shift = newHand - rigHand
		for _, part in ipairs(weapons) do
			local weld = part:FindFirstChildOfClass("Weld")
			if weld and weld.Part0 == rigArm then
				weld.C0 = CFrame.new(shift) * weld.C0
				part.CFrame = part.CFrame + shift
			end
		end
	end
	return spec.bar
end

return EnemySkin
