-- Keeps the camera out of the buildings of the city. Their solids are invisible under the
-- art, and the default camera only stops at parts it can see.
--
--   Sight.reach(head, eye) -> 0..1      share of the way from the head to the eye that is free
--   Sight.step(dt)                      every frame, after the default camera

local Sight = {}

local v3 = Vector3.new

local WALLS = { "Houses", "Citadel", "Market" }
local PAD = 2.6 -- roofs and sills stand out from the solids
local WIDE = 1.3 -- the camera sees past corners on both sides
local NEAREST = 0.22

local params

local function ready()
	if params then
		return true
	end
	local plain = workspace:FindFirstChild("City") and workspace.City:FindFirstChild("Plain")
	local list = {}
	for _, name in ipairs(WALLS) do
		table.insert(list, plain and plain:FindFirstChild(name))
	end
	if #list < #WALLS then
		return false
	end
	params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = list
	return true
end

function Sight.reach(head, eye)
	local way = (eye - head) * v3(1, 0.5, 1) -- lower than the eye: roofs count as well as walls
	local side = way:Cross(Vector3.yAxis)
	if side.Magnitude < 0.5 or not ready() then
		return 1
	end
	side = side.Unit * WIDE
	local free, beyond = way.Magnitude, way + way.Unit * PAD
	for i = -1, 1 do
		local hit = workspace:Raycast(head, beyond + side * i, params)
		if hit then
			free = math.min(free, hit.Distance - PAD)
		end
	end
	return math.clamp(free / way.Magnitude, NEAREST, 1)
end

local share = 1
function Sight.step(dt)
	local camera = workspace.CurrentCamera
	if camera.CameraType ~= Enum.CameraType.Custom then
		return
	end
	local head, eye = camera.Focus.Position, camera.CFrame.Position
	-- in at once, out again slowly
	share = math.min(Sight.reach(head, eye), share + (1 - share) * (1 - math.exp(-dt * 5)) + 0.002)
	if share < 1 then
		camera.CFrame = camera.CFrame.Rotation + head:Lerp(eye, share)
	end
end

return Sight
