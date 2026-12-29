--!strict
-- Sorteio do que o inimigo avisa (Configs/Intents). Só conta, sem API do Roblox: CombatService joga com ela e a prova confere.
local I = require(script.Parent.Parent.Configs.Intents)
local R = {}
-- next = turno da próxima manha; last = a última, que não se repete em seguida
export type Plan = { next: number, last: string? }
type Rng = { NextInteger: (any, number, number) -> number }

function R.start(rng: any): Plan return { next = 1 + (rng :: Rng):NextInteger(I.First[1], I.First[2]), last = nil } end

-- o que ele faz neste turno. interrupted = a anterior foi cortada: esta é ATACAR, para ninguém ficar preso sem vez.
-- hpFrac = vida dele (curar de vida cheia não é ameaça); first = força a 1ª manha da luta
function R.pick(plan: Plan, turn: number, rng: any, interrupted: boolean?, hpFrac: number, first: string?): string
	if interrupted then plan.next = math.max(plan.next, turn + 2) return "attack" end
	if turn < plan.next then return "attack" end
	local pool, total = {} :: { string }, 0
	for _, id in I.Order do
		local d = I.List[id]
		if id ~= plan.last and not (d.below and hpFrac > d.below) then table.insert(pool, id) total += d.weight or 1 end
	end
	local id = pool[#pool]
	if first and not plan.last then id = first
	else
		local n = (rng :: Rng):NextInteger(1, total)
		for _, p in pool do n -= I.List[p].weight or 1 if n <= 0 then id = p break end end
	end
	plan.last = id
	plan.next = turn + (rng :: Rng):NextInteger(I.Every[1], I.Every[2])
	return id
end

-- Postura que precisa sair neste turno para cortar (nil = esta não se corta)
function R.need(id: string, maxPosture: number): number?
	local d = I.List[id]
	return if d and d.need then math.ceil(maxPosture * d.need) else nil
end
return R
