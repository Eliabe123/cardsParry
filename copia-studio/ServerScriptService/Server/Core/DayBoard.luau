--!strict
-- Placar do dia guardado em ordem. Um número por conta e tamanho de grupo: dia * 1000 + turnos.
-- Assim a leitura "do menor para o maior, só entre dia*1000 e dia*1000+999" já é o placar de hoje, a linha de ontem é trocada pela de hoje
-- (nada cresce para sempre) e apagar uma conta é apagar uma chave.
local D = {}
D.MAX_TURNS = 999
function D.range(day: number): (number, number) return day * 1000, day * 1000 + D.MAX_TURNS end
function D.turns(value: number): number return value % 1000 end
-- valor a gravar, ou nil quando a marca que está lá é melhor (ou é de um dia mais novo)
function D.better(old: number?, day: number, turns: number): number?
	local v = day * 1000 + math.clamp(math.floor(turns), 1, D.MAX_TURNS)
	if type(old) == "number" and (old // 1000 > day or old // 1000 == day and old <= v) then return nil end
	return v
end
export type Row = { userId: number, turns: number, name: string? }
-- junta listas: fica a melhor marca de cada conta, do menor número de turnos para o maior
function D.merge(lists: { { Row } }, max: number): { Row }
	local best: { [number]: Row } = {}
	for _, l in lists do
		for _, r in l do
			local b = best[r.userId]
			if not b or r.turns < b.turns then best[r.userId] = { userId = r.userId, turns = r.turns, name = r.name or b and b.name } end
		end
	end
	local out = {}
	for _, r in best do table.insert(out, r) end
	table.sort(out, function(a, b) if a.turns ~= b.turns then return a.turns < b.turns end return a.userId < b.userId end)
	while #out > max do table.remove(out) end
	return out
end
return D
