--!strict
-- A dica da derrota fala do que a pessoa fez nesta luta. Função pura: o servidor manda os motivos em ordem de importância
-- e a tela mostra o primeiro que não apareceu da última vez (Lib/ResultPanel). Sem motivo, a tela sorteia uma dica geral.
local B = require(script.Parent.Parent.Configs.BalanceConfig)
local El = require(script.Parent.Elements)
local M = {}
export type Reason = { k: string, n: number?, m: number?, a: string?, b: string?, c: string? }
export type Fight = {
	flask: number, ap: number, parries: number, parryTries: number, -- como a luta acabou, e os Parries que entraram e que foram tentados
	purple: number, fakes: number, -- Parries em losango roxo; golpes levados por apertar na finta
	mine: string?, foe: string?, -- elemento da carta da frente e do inimigo
}
function M.reasons(f: Fight): { Reason }
	local out: { Reason } = {}
	if f.flask > 0 then table.insert(out, { k = "flask", n = f.flask }) end
	if f.purple >= 2 then table.insert(out, { k = "special" }) end
	if f.fakes >= 2 then table.insert(out, { k = "fake", n = f.fakes }) end
	if f.parryTries >= 4 and f.parries * 2 < f.parryTries then table.insert(out, { k = "parry", n = f.parries, m = f.parryTries }) end
	if f.mine and f.foe and El.multiplier(f.foe, f.mine) > 1 then
		local bring: string? = nil
		for el, target in B.Elements.StrongAgainst :: any do if target == f.foe then bring = el end end
		table.insert(out, { k = "weak", a = f.mine, b = f.foe, c = bring })
	end
	if f.ap >= 5 then table.insert(out, { k = "ap", n = f.ap }) end
	return out
end
return table.freeze(M)
