--!strict
-- Regras do Roblox para sorte paga (PolicyService). Enquanto não se sabe, e quando a consulta falha, a pessoa conta como restrita.
local PolicyService = game:GetService("PolicyService")
local Players = game:GetService("Players")
local S = {}
local cache: { [Player]: boolean } = {}
-- Espera a resposta do Roblox na 1ª vez (use na compra e ao entrar, nunca no meio de uma luta)
function S.paidRandomRestricted(pl: Player): boolean
	if cache[pl] ~= nil then return cache[pl] end
	local ok, info = pcall(function() return PolicyService:GetPolicyInfoForPlayerAsync(pl) end)
	if ok and info and type((info :: any).ArePaidRandomItemsRestricted) == "boolean" then
		if pl.Parent then cache[pl] = (info :: any).ArePaidRandomItemsRestricted end
		return (info :: any).ArePaidRandomItemsRestricted
	end
	return true -- não guarda o erro: a próxima consulta pergunta de novo
end
-- Sem esperar: só libera quem já teve resposta "pode". É o que a luta usa.
function S.restrictedNow(pl: Player): boolean return cache[pl] ~= false end
function S.start() Players.PlayerRemoving:Connect(function(p) cache[p] = nil end) end
return S
