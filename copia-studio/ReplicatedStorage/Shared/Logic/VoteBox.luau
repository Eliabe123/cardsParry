--!strict
-- A urna de uma votação de contrato: quem votou em quê, a contagem e quem ganhou. Sem tempo e sem serviço do Roblox.
local V = {}
export type Box = { options: { string }, votes: { [any]: string } }

function V.new(options: { string }): Box return { options = table.clone(options), votes = {} } end
-- votar de novo troca o voto; opção que não está na lista não conta
function V.cast(b: Box, who: any, opt: string): boolean
	if not table.find(b.options, opt) then return false end
	b.votes[who] = opt
	return true
end
-- quem saiu, entrou em luta ou foi para longe leva o voto junto
function V.drop(b: Box, who: any) b.votes[who] = nil end
function V.count(b: Box): ({ [string]: number }, number)
	local n: { [string]: number }, all = {}, 0
	for _, o in b.options do n[o] = 0 end
	for _, o in b.votes do n[o] += 1 all += 1 end
	return n, all
end
-- as opções mais votadas, na ordem da pergunta: uma = decidido, duas ou mais = empate, nenhuma = ninguém votou
function V.top(b: Box): { string }
	local n, all = V.count(b)
	local best, out = 0, {}
	if all == 0 then return out end
	for _, o in b.options do best = math.max(best, n[o]) end
	for _, o in b.options do if n[o] == best then table.insert(out, o) end end
	return out
end
return V
