--!strict
-- Bolsa de materiais: o que ainda não foi guardado na fogueira. Quem perde e desiste da revanche deixa metade para trás
-- (docs/jogo/5-modos.md: "perde parte do loot não guardado"; 2-combate.md: "só acontece se desistir").
local B = require(script.Parent.Parent.Configs.BalanceConfig)
local P = {}
export type Bag = { [string]: number }
export type Holder = { pouch: Bag, materials: Bag, pouchRisk: boolean }
function P.count(bag: Bag): number
	local n = 0
	for _, v in bag do n += v end
	return n
end
-- Desistiu: perde a metade de cada elemento (arredonda para cima) e o risco acaba. Devolve quantos se perderam
function P.lose(slot: Holder): number
	local lost = 0
	for el, n in table.clone(slot.pouch) do
		local take = math.min(n, math.ceil(n * B.Pouch.Loss))
		lost += take
		slot.pouch[el] = if n > take then n - take else nil :: any
	end
	slot.pouchRisk = false
	return lost
end
-- Descansar: tudo da bolsa vai para o guardado. Devolve o que entrou, por elemento
function P.keep(slot: Holder): Bag
	local kept: Bag = {}
	for el, n in table.clone(slot.pouch) do
		local have = slot.materials[el] or 0
		local fits = math.min(n, B.Inventory.MaxMaterials - have)
		if fits > 0 then slot.materials[el] = have + fits kept[el] = fits end
		slot.pouch[el] = nil :: any
	end
	slot.pouchRisk = false
	return kept
end
return table.freeze(P)
