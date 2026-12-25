--!strict
-- #20 Loja e passes. NASCE DESLIGADA e SEM produto: o dono cadastra o passe no Roblox, põe o número em "id" e liga as DUAS chaves
-- (Shop e a do passe). Um passe só aparece e só vale com as três coisas. Passo a passo em OPERACAO.md.
-- Regras (docs/jogo/7-economia.md): Ganhos 2x dobra só XP e Gold FIXOS. Saque 2x só para quem o Roblox libera para sorte paga, na compra E no uso.
-- Nada de reviver, selo, SyncRate ou rolagem à venda. Não há produto que se compra mais de uma vez, então não há ProcessReceipt:
-- quem dono de passe é o Roblox diz a cada entrada, e nada precisa ser entregue nem pode ser entregue duas vezes.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Core = script.Parent.Parent.Core
local Router = require(Core.NetworkRouter)
local Data = require(Core.DataService)
local Flags = require(RS.Shared.Configs.Flags)
local B = require(RS.Shared.Configs.BalanceConfig)
local Drops = require(RS.Shared.Logic.Drops)
local Compliance = require(script.Parent.ComplianceService)
local S = {}

export type Pass = { key: string, id: number, flag: string, random: boolean?, name: { pt: string, en: string }, desc: { pt: string, en: string } }
-- O DONO PREENCHE os números (id). 0 = não cadastrado.
S.Passes = {
	{ key = "loot2x", id = 0, flag = "ShopLoot2x", random = true, name = { pt = "Saque 2x", en = "2x Loot" }, desc = { pt = "Dobra a chance do prêmio raro das vitórias. O Banquete do Caçador faz o mesmo de graça, 1 hora por dia; os dois não somam.", en = "Doubles the rare prize chance on victories. The Hunter's Feast does the same for free, 1 hour a day; they don't stack." } },
	{ key = "gains2x", id = 0, flag = "ShopGains2x", name = { pt = "Ganhos 2x", en = "2x Gains" }, desc = { pt = "Dobra a XP e o Ouro de lutas e contratos. Não muda nenhum sorteio.", en = "Doubles XP and Gold from fights and contracts. Changes no odds." } },
	{ key = "backpack", id = 0, flag = "ShopBackpack", name = { pt = "Mochila+", en = "Backpack+" }, desc = { pt = ("Mais %d cartas na coleção."):format(B.Passes.BackpackCards), en = ("%d more cards in your collection."):format(B.Passes.BackpackCards) } },
	{ key = "vip", id = 0, flag = "ShopVip", name = { pt = "VIP", en = "VIP" }, desc = { pt = "Título Patrono e Moldura do Patrono. Só visual.", en = "Patron title and Patron Frame. Looks only." } },
} :: { Pass }
local byKey: { [string]: Pass } = {}
for _, p in S.Passes do byKey[p.key] = p end
local RECHECK = 300
local owns: { [Player]: { [string]: boolean } } = {}

local function live(p: Pass): boolean return p.id ~= 0 and Flags.isOn("Shop") and Flags.isOn(p.flag) end
-- a pessoa tem o passe E ele está valendo agora
function S.has(pl: Player, key: string): boolean
	local p, o = byKey[key], owns[pl]
	return p ~= nil and o ~= nil and o[key] == true and live(p)
end
-- efeitos que ficam no jogador: o cliente lê os atributos, o servidor é o único que escreve
local function apply(pl: Player)
	if not pl.Parent then return end
	local vip: boolean? = if S.has(pl, "vip") then true else nil
	local extra: number? = if S.has(pl, "backpack") then B.Passes.BackpackCards else nil
	if pl:GetAttribute("Pass_vip") ~= vip or pl:GetAttribute("ExtraCards") ~= extra then
		pl:SetAttribute("Pass_vip", vip)
		pl:SetAttribute("ExtraCards", extra)
		Data.push(pl)
	end
end
-- Pergunta ao Roblox quais passes a pessoa tem. Só dos que estão valendo; se a consulta falhar, tenta de novo (quem pagou não pode ficar sem).
-- bought: passe cuja janela acabou de dizer "comprou". O aviso da janela não basta: insiste até o Roblox confirmar que a pessoa é dona.
local function checkOwnership(pl: Player, bought: string?)
	owns[pl] = owns[pl] or {}
	for _, p in S.Passes do
		if live(p) and (bought == nil or bought == p.key) then
			for attempt = 1, if bought then 8 else 4 do
				local ok, has = pcall(function() return MarketplaceService:UserOwnsGamePassAsync(pl.UserId, p.id) end)
				if not owns[pl] then return end -- saiu enquanto esperava
				if ok and (has or not bought) then owns[pl][p.key] = has == true break end
				task.wait(attempt * 2)
			end
			-- já deixa respondido se a pessoa pode usar sorte paga: a luta não pode parar para perguntar
			if p.random and owns[pl] and owns[pl][p.key] then Compliance.paidRandomRestricted(pl) end
		end
	end
	if owns[pl] then apply(pl) end
end

-- Só Studio: simula passe cadastrado e comprado, sem gastar nada
function S._setOwnedForTest(pl: Player, key: string, value: boolean)
	assert(RunService:IsStudio(), "só no Studio")
	owns[pl] = owns[pl] or {}
	owns[pl][key] = value
	if byKey[key].id == 0 then byKey[key].id = -1 end
	apply(pl)
end

function S.gainsMult(pl: Player): number return if S.has(pl, "gains2x") then B.Passes.GainsMultiplier else 1 end
function S.lootMult(pl: Player): number return if S.has(pl, "loot2x") and not Compliance.restrictedNow(pl) then 2 else 1 end

-- O que esta pessoa pode ver na loja. Espera o Roblox na 1ª vez: chamar fora da luta.
function S.visible(pl: Player): { Pass }
	local out = {}
	for _, p in S.Passes do if live(p) and not (p.random and Compliance.paidRandomRestricted(pl)) then table.insert(out, p) end end
	return out
end
-- As chances em número, da mesma conta do sorteio (Drops.chance): sem o dobro e com ele, por Rank (D a SS).
-- É no máximo um prêmio por luta, na ordem de Drops.Kinds: a relíquia só é sorteada quando a carta não caiu, e a chance mostrada já desconta isso.
-- "none" = nenhum prêmio raro. As linhas de um mesmo inimigo somam 100%.
function S.rates(): { { tier: string, kind: string, base: { number }, double: { number } } }
	local out = {}
	for _, tier in { "mob", "elite", "boss" } do
		local none = { tier = tier, kind = "none", base = {}, double = {} }
		for rank in B.Drops.RankMult do none.base[rank], none.double[rank] = 1, 1 end
		for _, kind in Drops.Kinds do
			local base, double = {}, {}
			for rank = 1, #B.Drops.RankMult do
				local one = Drops.chance(tier, kind, rank, 1)
				local _, two = Drops.chance(tier, kind, rank, 2)
				base[rank], double[rank] = none.base[rank] * one, none.double[rank] * two
				none.base[rank] -= base[rank] none.double[rank] -= double[rank]
			end
			if base[1] > 0 then table.insert(out, { tier = tier, kind = kind, base = base, double = double }) end
		end
		table.insert(out, none)
	end
	return out
end

function S.init() for _, n in { "ShopOpen", "ShopInfo", "ShopBuy" } do Router.declare(n) end end
function S.start()
	local function came(pl: Player) owns[pl] = owns[pl] or {} task.spawn(checkOwnership, pl) end
	Players.PlayerAdded:Connect(came)
	for _, p in Players:GetPlayers() do came(p) end
	Players.PlayerRemoving:Connect(function(pl) owns[pl] = nil end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(pl, id, purchased)
		if not purchased or not owns[pl] then return end
		for _, p in S.Passes do if p.id == id and p.id ~= 0 then task.spawn(checkOwnership, pl, p.key) end end
	end)
	-- teste grátis de passe acaba sem aviso: a pergunta se repete com o jogo no ar
	task.spawn(function()
		while true do
			task.wait(RECHECK)
			for pl in owns do task.spawn(checkOwnership, pl) end
		end
	end)
	-- ligar ou desligar uma chave com o jogo no ar: vale na hora para quem já está jogando
	-- as cinco chaves costumam mudar juntas: uma conferida só, um segundo depois. O que é efeito (apply) sai já.
	local waiting = false
	local function resync()
		for pl in owns do apply(pl) end
		if waiting then return end
		waiting = true
		task.delay(1, function()
			waiting = false
			for pl in owns do task.spawn(checkOwnership, pl) end
		end)
	end
	Flags.onChange("Shop", resync)
	for _, p in S.Passes do Flags.onChange(p.flag, resync) end

	Router.register("ShopOpen", { flag = "Shop", limit = { MaxRequests = 2, WindowSeconds = 2 }, validate = function(_, d) return d == true end, handler = function(pl)
		local items = {}
		local random = false
		for _, p in S.visible(pl) do
			random = random or p.random == true
			table.insert(items, { key = p.key, id = p.id, name = p.name, desc = p.desc, owned = S.has(pl, p.key) })
		end
		Router.send("ShopInfo", pl, { items = items, rates = if random then S.rates() else nil })
	end })
	-- a janela de compra é do Roblox; o servidor só abre a de um passe que esta pessoa pode ver
	Router.register("ShopBuy", { flag = "Shop", limit = { MaxRequests = 2, WindowSeconds = 2 }, validate = function(_, d) return type(d) == "table" and type(d.key) == "string" and #d.key <= 20 end, handler = function(pl, d)
		if pl:GetAttribute("InBattle") or S.has(pl, d.key) then return end
		for _, p in S.visible(pl) do if p.key == d.key then MarketplaceService:PromptGamePassPurchase(pl, p.id) end end
	end })
end
return S
