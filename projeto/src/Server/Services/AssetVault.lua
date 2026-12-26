-- Creator Store models inserted in Studio live in the place file, not in the project.
-- take() strips any script, converts CharacterMesh pieces and stores the model
-- out of the world in ServerStorage.

local ServerStorage = game:GetService("ServerStorage")

local AssetVault = {}

local R6_NAMES = {
	[Enum.BodyPart.Torso] = "Torso",
	[Enum.BodyPart.LeftArm] = "Left Arm",
	[Enum.BodyPart.RightArm] = "Right Arm",
	[Enum.BodyPart.LeftLeg] = "Left Leg",
	[Enum.BodyPart.RightLeg] = "Right Leg",
}

-- CharacterMesh only shows on R6 rigs, so turn each one into a normal mesh on its part.
local function convert(asset)
	for _, mesh in ipairs(asset:GetDescendants()) do
		if mesh:IsA("CharacterMesh") then
			local part = mesh.Parent:FindFirstChild(R6_NAMES[mesh.BodyPart] or "")
			if part then
				local special = part:FindFirstChildWhichIsA("SpecialMesh") or Instance.new("SpecialMesh")
				local texture = mesh.OverlayTextureId ~= 0 and mesh.OverlayTextureId or mesh.BaseTextureId
				special.MeshType = Enum.MeshType.FileMesh
				special.MeshId = "rbxassetid://" .. mesh.MeshId
				special.TextureId = texture ~= 0 and ("rbxassetid://" .. texture) or ""
				special.Parent = part
				part.Color = Color3.fromRGB(30, 36, 52)
			end
		end
	end
end

function AssetVault.take(name)
	local stored = ServerStorage:FindFirstChild(name)
	if stored and stored:GetAttribute("Ready") then
		return stored
	end
	local asset = workspace:FindFirstChild(name) or stored
	if not asset then
		warn("[AssetVault] Modelo não encontrado: " .. name)
		return nil
	end
	local removed = 0
	for _, object in ipairs(asset:GetDescendants()) do
		if object:IsA("LuaSourceContainer") then
			object:Destroy()
			removed += 1
		end
	end
	print("[AssetVault] " .. name .. ": " .. removed .. " script(s) removido(s)")
	convert(asset)
	asset:SetAttribute("Ready", true)
	asset.Parent = ServerStorage
	return asset
end

return AssetVault
