--!strict
-- Regras de contrato que o servidor e as telas leem do mesmo jeito.
local Story = require(script.Parent.Parent.Configs.Story)
local R = {}
R.LateSeconds = 600 -- sem outro número no contrato, a consequência tardia espera um dia do jogo

-- O contrato da vez de um morador: o primeiro que ainda não acabou. Com todos prontos, o último (para lembrar dele).
function R.pick(slot: any, npc: string): string?
	local last: string? = nil
	for _, id in Story.Order do
		if (Story.Contracts :: any)[id].npc == npc then
			last = id
			local st = slot.contracts[id]
			if not st or st.state ~= "done" then return id end
		end
	end
	return last
end

-- Onde a consequência tardia aparece. Contrato só com dados e sem lugar próprio usa a fogueira da vila.
function R.latePlace(cid: string): { pos: Vector3, radius: number, after: number }
	local at = (Story.Contracts :: any)[cid].laterAt
	return {
		pos = at and at.pos or Vector3.new(0, 0, 26),
		radius = at and at.radius or 16,
		after = at and at.after or R.LateSeconds,
	}
end
-- já passou o tempo e a pessoa ainda não viu?
function R.lateReady(cid: string, st: any, now: number): boolean
	if not st or st.state ~= "done" or st.lateShown or type(st.doneAt) ~= "number" then return false end
	return now - st.doneAt >= R.latePlace(cid).after
end
-- a fala tardia: cada final tem a sua; sem ela, a do contrato
function R.lateText(cid: string, ending: string?): any
	local ct = (Story.Contracts :: any)[cid]
	local e = ct.endings[ending or ""]
	return e and e.later or ct.later
end
-- a mesma pista (ou fala) contada por quem tem aquele passado
function R.byPast(line: any, past: string?): any
	local own = line.past and past and line.past[past]
	return own or line
end
return R
