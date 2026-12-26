-- Small helper so both server and client can fetch Remote instances by name
-- without repeating WaitForChild boilerplate everywhere.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local RemoteNames = require(script.Parent.RemoteNames)

local Remotes = {}
local folder

local function getFolder()
	if folder then
		return folder
	end
	if RunService:IsServer() then
		folder = ReplicatedStorage:FindFirstChild("Remotes")
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = "Remotes"
			folder.Parent = ReplicatedStorage
		end
		for _, eventName in ipairs(RemoteNames.Events) do
			if not folder:FindFirstChild(eventName) then
				local e = Instance.new("RemoteEvent")
				e.Name = eventName
				e.Parent = folder
			end
		end
		for _, fnName in ipairs(RemoteNames.Functions) do
			if not folder:FindFirstChild(fnName) then
				local f = Instance.new("RemoteFunction")
				f.Name = fnName
				f.Parent = folder
			end
		end
	else
		folder = ReplicatedStorage:WaitForChild("Remotes")
	end
	return folder
end

function Remotes.Get(name)
	return getFolder():WaitForChild(name)
end

return Remotes
