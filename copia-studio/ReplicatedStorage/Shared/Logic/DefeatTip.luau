--!strict
-- A dica da derrota fala do que a pessoa fez nesta luta. Função pura: o servidor manda os motivos em ordem de importância
-- e a tela mostra o primeiro que não apareceu da última vez (Lib/ResultPanel). Sem motivo, a tela sorteia uma dica geral.
-- No fim da lista vem o que dá para fazer agora (M.Action): escolher o Talento, melhorar a arma, subir um nível, juntar o ouro que falta.
local B = require(script.Parent.Parent.Configs.BalanceConfig)
local El = require(script.Parent.Elements)
local M = {}
export type Reason = { k: string, n: number?, m: number?, a: string?, b: string?, c: string?, s: string? }
export type Fight = {
	flask: number, ap: number, parries: number, parryTries: number, -- como a luta acabou, e os Parries que entraram e que foram tentados
	purple: number, fakes: number, -- Parries em losango roxo; golpes levados por apertar na finta
	mine: string?, foe: string?, -- elemento da carta da frente e do inimigo
	dodges: number?, dodgeTries: number?, held: number?, -- Esquivas que entraram e tentadas; golpes segurados (quadrado laranja) que entraram
	elite: string?, streak: number?, -- poder da Elite e Sequência com que a luta começou
	talent: boolean?, gold: number?, armCost: number?, level: number?, foeLevel: number?, -- Talento por escolher; ouro e preço da próxima melhoria da arma (nil = no máximo)
	team: { { species: string, element: string } }?, owned: { [string]: boolean }?, -- outras cartas do baralho; elementos que a pessoa tem na coleção
}
M.Action = { talent = true, arm = true, level = true, save = true } :: { [string]: boolean }
function M.reasons(f: Fight): { Reason }
	local out: { Reason } = {}
	if f.flask > 0 then table.insert(out, { k = "flask", n = f.flask }) end
	if f.elite then table.insert(out, { k = "elite", a = f.elite }) end
	local run = f.streak or 0
	if run >= 4 then table.insert(out, { k = "streak", n = run, m = math.floor(run * B.Streak.Hit * 100 + 0.5) }) end
	if f.purple >= 2 then table.insert(out, { k = "special" }) end
	if f.fakes >= 2 then table.insert(out, { k = "fake", n = f.fakes }) end
	if (f.held or 0) >= 3 then table.insert(out, { k = "held", n = f.held }) end
	if f.parryTries >= 4 and f.parries * 2 < f.parryTries then table.insert(out, { k = "parry", n = f.parries, m = f.parryTries }) end
	local tries = f.dodgeTries or 0
	if tries >= 4 and (f.dodges or 0) * 2 < tries then table.insert(out, { k = "dodge", n = f.dodges or 0, m = tries }) end
	if f.mine and f.foe and El.multiplier(f.foe, f.mine) > 1 then
		-- só manda usar o que a pessoa tem: 1º quem vence o inimigo no baralho, 2º na coleção, 3º quem ao menos não apanha dele. Sem saída, calado
		local bring: string? = nil
		for el, target in B.Elements.StrongAgainst :: any do if target == f.foe then bring = el end end
		local best, even: string? = nil, nil
		for _, c in f.team or {} do
			if c.element == bring then best = best or c.species elseif El.multiplier(f.foe, c.element) <= 1 then even = even or c.species end
		end
		local owns = bring ~= nil and f.owned ~= nil and f.owned[bring] == true
		if best then table.insert(out, { k = "weak", a = f.mine, b = f.foe, s = best })
		elseif owns then table.insert(out, { k = "weak", a = f.mine, b = f.foe, c = bring })
		elseif even then table.insert(out, { k = "weak", a = f.mine, b = f.foe, s = even }) end
	end
	if f.ap >= 5 then table.insert(out, { k = "ap", n = f.ap }) end
	if f.talent then table.insert(out, { k = "talent" }) end
	local gold, cost = f.gold or 0, f.armCost
	if cost and gold >= cost then table.insert(out, { k = "arm", n = cost }) end
	if f.level and f.foeLevel and f.foeLevel > f.level then table.insert(out, { k = "level", n = f.foeLevel, m = f.level }) end
	if cost and gold < cost then table.insert(out, { k = "save", n = cost - gold }) end
	return out
end
return table.freeze(M)
