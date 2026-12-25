--!strict
-- Lugar de cada número e palavra que salta na luta: o que sai junto procura um vão livre, em vez de virar um borrão por cima do outro.
local L = {}
export type Text = { at: number, pos: Vector3, half: number, tall: number }
L.LIFE, L.RISE = 1.05, 3.4 -- quanto tempo vive e quantos studs sobe
-- do meio para os lados e para baixo; os últimos ficam nos pés de quem levou
local TRY = { Vector3.new(0, 0, 0), Vector3.new(3.4, -1.2, 0), Vector3.new(-3.4, -1.2, 0), Vector3.new(1.7, -2.8, 0), Vector3.new(-1.7, -2.8, 0), Vector3.new(5.2, -3.2, 0), Vector3.new(-5.2, -3.2, 0), Vector3.new(0, -4.4, 0), Vector3.new(3.4, -4.8, 0), Vector3.new(-3.4, -4.8, 0) }
-- sobe depressa no começo e devagar no fim
function L.up(age: number): number
	local a = math.clamp(age / L.LIFE, 0, 1)
	return L.RISE * (1 - (1 - a) * (1 - a))
end
-- o novo encosta no antigo em algum momento? O antigo já subiu; no fim da subida os dois ficam com a distância de quando nasceram
function L.touch(old: Text, now: number, pos: Vector3, half: number, tall: number): boolean
	if now - old.at >= L.LIFE then return false end
	local high, dy = (old.tall + tall) / 2, pos.Y - old.pos.Y
	return math.abs(pos.X - old.pos.X) < old.half + half and dy > -high and dy - L.up(now - old.at) < high
end
-- place = onde o texto fica de verdade naquele desvio (dentro da tela, na frente do corpo). Sem vão livre, fica o último
function L.pick(list: { Text }, now: number, place: (Vector3) -> Vector3, half: number, tall: number): (Vector3, Vector3)
	for i = #list, 1, -1 do if now - list[i].at >= L.LIFE then table.remove(list, i) end end
	local shift, pos = TRY[1], place(TRY[1])
	for _, try in TRY do
		shift, pos = try, place(try)
		local free = true
		for _, old in list do if L.touch(old, now, pos, half, tall) then free = false break end end
		if free then break end
	end
	table.insert(list, { at = now, pos = pos, half = half, tall = tall })
	return shift, pos
end
return L
