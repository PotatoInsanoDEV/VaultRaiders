-- Editable meshes and images share a small memory budget on the client, and an
-- editable mesh reserves far more than it uses. So they are made one at a time
-- and turned into plain, uneditable content right away.

local AssetService = game:GetService("AssetService")

local Freeze = {}
local busy = false

-- Waits for the turn, then runs make() -> editable object, or nil when there is
-- no memory. Returns its frozen Content. Yields; errors when it cannot be made.
function Freeze.content(make)
	while busy do
		task.wait()
	end
	busy = true
	local ok, result = pcall(function()
		local object = make()
		if not object then
			error("sem memória para malhas e imagens")
		end
		local live = Content.fromObject(object)
		local done, status, frozen = pcall(AssetService.CreateDataModelContentAsync, AssetService, live)
		if done and status == Enum.CreateContentResult.Success then
			object:Destroy()
			return frozen
		end
		warn("[Freeze] " .. tostring(status))
		return live
	end)
	busy = false
	if not ok then
		error(result, 0)
	end
	return result
end

return Freeze
