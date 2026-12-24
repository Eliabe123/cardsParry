--!strict
-- Regras do Roblox para sorte paga. Erro na consulta conta como restrito.
local PolicyService = game:GetService("PolicyService")
local S = {}
local cache: { [Player]: boolean } = {}
function S.paidRandomRestricted(pl: Player): boolean
	if cache[pl] ~= nil then return cache[pl] end
	local ok, info = pcall(function() return PolicyService:GetPolicyInfoForPlayerAsync(pl) end)
	local restricted = true
	if ok and info and type(info.ArePaidRandomItemsRestricted) == "boolean" then restricted = info.ArePaidRandomItemsRestricted end
	cache[pl] = restricted
	return restricted
end
game:GetService("Players").PlayerRemoving:Connect(function(p) cache[p] = nil end)
return S
