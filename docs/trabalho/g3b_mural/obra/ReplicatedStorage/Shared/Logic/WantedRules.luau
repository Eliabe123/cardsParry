--!strict
-- As contas do mural de Procurados: que cartaz já chegou, quem já foi capturado, quem está no mapa agora. Sem nada do Roblox.
-- O save guarda só slot.wanted[id] = true. Os cartazes estão em Configs/Wanted.
local W = require(script.Parent.Parent.Configs.Wanted)
local JR = require(script.Parent.JourneyRules)
local R = {}
export type State = "locked" | "open" | "done"

R.lit = JR.lit
function R.has(slot: any, id: string): boolean return type(slot) == "table" and type(slot.wanted) == "table" and slot.wanted[id] == true end
function R.state(slot: any, id: string): State
	local w = W.Posters[id]
	if not w or JR.lit(slot) < w.flame then return "locked" end
	return if R.has(slot, id) then "done" else "open"
end
-- pode estar no mapa desta pessoa agora?
function R.out(slot: any, id: string, night: boolean): boolean return R.state(slot, id) == "open" and (W.Posters[id].night ~= true or night) end
function R.count(slot: any): number
	local n = 0
	for _, id in W.Order do if R.has(slot, id) then n += 1 end end
	return n
end
-- quantos cartazes chegam com a chama n
function R.arrive(n: number): number
	local c = 0
	for _, id in W.Order do if W.Posters[id].flame == n then c += 1 end end
	return c
end
-- minutos de verdade até anoitecer (a noite do vale começa às 19); 0 = já é noite. day = segundos que um dia inteiro dura
function R.tillNight(clock: number, day: number): number
	if clock >= 19 or clock < 5 then return 0 end
	return math.max(1, math.ceil((19 - clock) / 24 * day / 60))
end
return R
