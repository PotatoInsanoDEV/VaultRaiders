-- Sculpting tools shared by hero bodies and weapons: cones, flat fins,
-- ellipsoids and blocks, handed to `add(piece, cframe, limb)` for assembly.

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sculpt = {}
local v3 = Vector3.new
local PAINTS = { "main", "mainLight", "mainDark", "cloth", "clothDark", "trim", "glow", "hair", "hairLight", "hairDark" }

-- Roblox's classic cone; ellipsoids stand in for it if it cannot be loaded.
local CONE
do
	local ok, result = pcall(function()
		return AssetService:CreateMeshPartAsync(Content.fromUri("rbxassetid://1033714"), { CollisionFidelity = Enum.CollisionFidelity.Box })
	end)
	if ok then
		CONE = result
		local shared = result:Clone() -- the client effects use it too
		shared.Name = "ToonCone"
		shared.Parent = ReplicatedStorage
	else
		warn("[Sculpt] Cone indisponível: " .. tostring(result))
	end
end

function Sculpt.quiet(part)
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	return part
end

function Sculpt.weld(base, piece)
	local joint = Instance.new("Weld")
	joint.Part0 = base
	joint.Part1 = piece
	joint.C0 = base.CFrame:ToObjectSpace(piece.CFrame)
	joint.Parent = piece
end

function Sculpt.angles(x, y, z)
	return CFrame.Angles(math.rad(x or 0), math.rad(y or 0), math.rad(z or 0))
end

function Sculpt.darker(color, amount)
	return color:Lerp(Color3.new(0.05, 0.03, 0.12), amount or 0.3)
end

function Sculpt.lighter(color, amount)
	return color:Lerp(Color3.new(1, 1, 1), amount or 0.2)
end

-- pieces using one of `colors` remember which, so skins can repaint them
function Sculpt.tools(add, scale, colors)
	local s = {}
	local function finish(part, limb, size, cf, color, material)
		Sculpt.quiet(part)
		part.Name = "Armor"
		part.Size = size * scale
		part.Color = color
		part.Material = material or Enum.Material.SmoothPlastic
		for _, paint in ipairs(PAINTS) do
			if color == colors[paint] then
				part:SetAttribute("Paint", paint)
			end
		end
		add(part, cf, limb)
		return part
	end
	function s.block(limb, size, pos, color, material, rot)
		return finish(Instance.new("Part"), limb, size, CFrame.new(pos) * (rot or CFrame.identity), color, material)
	end
	function s.roundAt(limb, size, cf, color, material)
		local part = Instance.new("Part")
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
		return finish(part, limb, size, cf, color, material)
	end
	function s.round(limb, size, pos, color, material, rot)
		return s.roundAt(limb, size, CFrame.new(pos) * (rot or CFrame.identity), color, material)
	end
	-- flat pointed blade lying in the plane whose normal is `normal`
	function s.fin(limb, width, length, thick, from, dir, normal, color, material)
		dir = dir.Unit
		local cf = CFrame.fromMatrix(from + dir * length / 2, dir:Cross(normal).Unit, dir)
		if CONE then
			return finish(CONE:Clone(), limb, v3(width, length, thick), cf, color, material)
		end
		return s.roundAt(limb, v3(width, length * 1.3, thick), cf, color, material)
	end
	-- cone with its base centred on `from` and its tip `length` away along `dir`
	function s.cone(limb, width, length, depth, from, dir, color, material)
		local normal = math.abs(dir.Unit.Z) > 0.9 and Vector3.yAxis or Vector3.zAxis
		return s.fin(limb, width, length, depth, from, dir, normal, color, material)
	end
	return s
end

return Sculpt
