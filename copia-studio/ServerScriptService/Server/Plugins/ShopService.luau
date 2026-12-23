--!strict
-- #20 Loja e Passes. NASCE DESLIGADA (Flag "Shop" = false) e SEM nenhum produto: o dono cadastra os IDs em Config e liga a flag.
-- Regras: Ganhos 2x dobra só XP e Gold FIXOS (nunca sorte). Saque 2x só para quem o Roblox libera para sorte paga. Nada de reviver, selo ou SyncRate à venda.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Compliance = require(script.Parent.ComplianceService)
local Core = script.Parent.Parent.Core
local Data = require(Core.DataService)
local S = { Flag = "Shop" }

-- O DONO PREENCHE: IDs de Game Pass (nunca crie ou compre nada sem ele). 0 = não cadastrado.
S.Config = { gains2xPassId = 0, loot2xPassId = 0, backpackPassId = 0, vipPassId = 0 }
local owns: { [Player]: { [string]: boolean } } = {}

local function checkOwnership(pl: Player)
	owns[pl] = {}
	for key, id in S.Config do
		if id ~= 0 then
			local ok, has = pcall(function() return MarketplaceService:UserOwnsGamePassAsync(pl.UserId, id) end)
			owns[pl][key] = ok and has == true
		end
	end
end

-- Só Studio: simula "o jogador tem este passe" sem comprar nada (teste da loja com produto falso)
function S._setOwnedForTest(pl: Player, key: string, value: boolean)
	assert(game:GetService("RunService"):IsStudio(), "só no Studio")
	owns[pl] = owns[pl] or {}
	owns[pl][key] = value
end

function S.gainsMult(pl: Player): number
	local o = owns[pl]
	return if o and o.gains2xPassId then 2 else 1
end
-- Saque 2x: consulta a política na compra E no uso; erro = restrito.
function S.lootMult(pl: Player): number
	local o = owns[pl]
	if not (o and o.loot2xPassId) then return 1 end
	if Compliance.paidRandomRestricted(pl) then return 1 end
	return 2
end
function S.canSeePaidRandom(pl: Player): boolean return not Compliance.paidRandomRestricted(pl) end
function S.visibleProducts(pl: Player): { string }
	local out = {}
	for key, id in S.Config do
		if id ~= 0 and (key ~= "loot2xPassId" or S.canSeePaidRandom(pl)) then table.insert(out, key) end
	end
	return out
end

function S.start()
	Players.PlayerAdded:Connect(function(pl) task.spawn(checkOwnership, pl) end)
	for _, p in Players:GetPlayers() do task.spawn(checkOwnership, p) end
	Players.PlayerRemoving:Connect(function(pl) owns[pl] = nil end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(pl, id, purchased)
		if purchased then task.spawn(checkOwnership, pl) end
	end)
end
return S
