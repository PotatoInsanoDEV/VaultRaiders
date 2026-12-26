-- Who owns the VIP game pass. Only Roblox's answer counts: a client can neither grant it
-- nor claim a purchase. The player attribute "Vip" is a copy for the clients to read.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VipData = require(ReplicatedStorage.Modules.VipData)

local VipService = {}

VipService.Changed = Instance.new("BindableEvent") -- (player, isVip)

local vip = {} -- [player] = true or false; nil while unknown
local asking = {} -- [player] = number of his latest question
local TRIES = { 0, 2, 5, 15, 40 } -- seconds before each try

local function set(player, value)
	if vip[player] == value then
		return
	end
	local before = vip[player] == true
	vip[player] = value
	player:SetAttribute("Vip", value)
	if before ~= value then
		VipService.Changed:Fire(player, value)
	end
end

-- Yields. Asks until Roblox answers; `bought` also asks again after a "no", because the
-- answer may lag behind a purchase.
local function ask(player, bought)
	if VipData.GamePassId == 0 then
		set(player, false)
		return
	end
	local mine = (asking[player] or 0) + 1
	asking[player] = mine
	for _, delay in ipairs(TRIES) do
		if delay > 0 then
			task.wait(delay)
		end
		if not player.Parent or asking[player] ~= mine then
			return
		end
		local ok, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, VipData.GamePassId)
		end)
		if not player.Parent or asking[player] ~= mine then
			return
		elseif ok and (owns or not bought) then
			set(player, owns == true)
			return
		elseif not ok then
			warn("[VipService] Sem resposta sobre o VIP de " .. player.Name .. ": " .. tostring(owns))
		end
	end
end

function VipService.IsVip(player)
	return vip[player] == true
end

-- Asks Roblox again.
function VipService.Refresh(player)
	task.spawn(ask, player, false)
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	-- a client can fake this event, so it only makes the server ask
	if purchased and passId == VipData.GamePassId and passId ~= 0 and not VipService.IsVip(player) then
		task.spawn(ask, player, true)
	end
end)

Players.PlayerAdded:Connect(VipService.Refresh)
Players.PlayerRemoving:Connect(function(player)
	vip[player], asking[player] = nil, nil
end)
for _, player in ipairs(Players:GetPlayers()) do
	VipService.Refresh(player)
end

return VipService
