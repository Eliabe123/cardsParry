--!strict
-- Valida o Deck de 6 cartas: custo por nível, 1 de cada espécie e sinergias de elemento/classe.
local B = require(script.Parent.Parent.Configs.BalanceConfig)
local Cards = require(script.Parent.Parent.Configs.Cards)
local CM = require(script.Parent.CombatMath)
local V = {}
export type Result = { ok: boolean, reason: string?, cost: number, limit: number, synergies: { { kind: string, key: string, count: number, bonus: number } }, atkBonus: number, hpBonus: number }

-- 2 espécies do mesmo elemento ou classe: +6%; 3 ou mais: +14%. Laço Forte aumenta 20%.
local TIER = { [2] = 0.06, [3] = 0.14, [4] = 0.20 }

-- Lista vinda do cliente: só aceita 1..n de textos, sem buracos nem chaves extras. Devolve nil se vier torta.
function V.clean(input: any): { string }?
	if type(input) ~= "table" then return nil end
	local n = 0
	for _ in input do n += 1 if n > B.Deck.Size then return nil end end
	local out: { string } = {}
	for i = 1, n do
		local u = input[i]
		if type(u) ~= "string" or #u > 64 then return nil end
		out[i] = u
	end
	return out
end

function V.validate(deck: { string }, cardsByUuid: { [string]: { species: string } }, trainerLevel: number, bondMult: number?): Result
	local limit = CM.deckCostLimit(trainerLevel)
	local res: Result = { ok = true, reason = nil, cost = 0, limit = limit, synergies = {}, atkBonus = 0, hpBonus = 0 }
	if #deck > B.Deck.Size then res.ok = false res.reason = "Muitas cartas (máximo " .. B.Deck.Size .. ")" return res end
	local seen: { [string]: boolean } = {}
	local seenUuid: { [string]: boolean } = {}
	local byEl: { [string]: number } = {}
	local byCl: { [string]: number } = {}
	for _, uuid in deck do
		local c = cardsByUuid[uuid]
		if not c then res.ok = false res.reason = "Carta que você não tem" return res end
		if seenUuid[uuid] then res.ok = false res.reason = "Carta repetida" return res end
		seenUuid[uuid] = true
		if seen[c.species] then res.ok = false res.reason = "Só uma carta de cada espécie" return res end
		seen[c.species] = true
		local sp = Cards.Species[c.species]
		res.cost += sp.cost
		byEl[sp.element] = (byEl[sp.element] or 0) + 1
		byCl[sp.class] = (byCl[sp.class] or 0) + 1
	end
	if res.cost > limit then res.ok = false res.reason = ("Custo %d passa do limite %d"):format(res.cost, limit) end
	local mult = bondMult or 1
	local function add(kind: string, key: string, n: number)
		if n >= 2 then
			local bonus = (TIER[math.min(n, 4)] :: number) * mult
			table.insert(res.synergies, { kind = kind, key = key, count = n, bonus = bonus })
			res.atkBonus += bonus
			res.hpBonus += bonus * 0.7
		end
	end
	for k, n in byEl do add("element", k, n) end
	for k, n in byCl do add("class", k, n) end
	table.sort(res.synergies, function(a, b) if a.bonus ~= b.bonus then return a.bonus > b.bonus end return a.key < b.key end)
	return res
end
return table.freeze(V)
