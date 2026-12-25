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

-- ===== A fala de chegada =====
-- O morador comenta o que mudou desde a última conversa. Duas famílias, nesta ordem:
-- 1) o que aconteceu com a pessoa, uma vez cada: derrota para Chefe, Chefe vencido (o mais novo cala os antigos), nível 10;
-- 2) como está o mundo agora: tempestade, chuva, carta da frente, madrugada em casa, noite na fogueira.
-- Devolve a chave da fala em Story.Npcs[...].hello, ou nil: aí vale a de sempre (o fim do contrato dele ou o cumprimento).
-- ctx = { losses, bosses = quantos Chefes já caíram, level, weather, doing, element }; f = friendship[npc], só lida.
export type HelloCtx = { losses: number, bosses: number, level: number, weather: string?, doing: string?, element: string? }
R.HelloOrder = { "lost", "boss3", "boss2", "boss1", "lv10", "storm", "rain", "front", "home", "fire" }
function R.hello(npc: string, ctx: HelloCtx, f: any): string?
	local lines = (Story.Npcs :: any)[npc].hello
	if not lines then return nil end
	local said = f.said or {}
	local fits: { [string]: boolean } = {
		lost = ctx.losses > (f.losses or 0),
		boss3 = ctx.bosses >= 3 and not said.boss3, boss2 = ctx.bosses == 2 and not said.boss2, boss1 = ctx.bosses == 1 and not said.boss1,
		lv10 = ctx.level >= 10 and ctx.level <= 12 and not said.lv10,
		storm = ctx.weather == "Storm", rain = ctx.weather == "Rain",
		front = lines.front ~= nil and ctx.element == lines.front.element,
		home = ctx.doing == "home", fire = ctx.doing == "fire",
	}
	for _, k in R.HelloOrder do if fits[k] and lines[k] and f.hello ~= k then return k end end
	return nil
end
-- anota o que foi dito, para não repetir. key nil = a fala de sempre
function R.helloSaid(f: any, key: string?, ctx: HelloCtx)
	f.hello = key
	if key == "lost" or ctx.losses < (f.losses or 0) then f.losses = ctx.losses end -- venceu o Chefe: a conta dele zera
	if key and (key:sub(1, 4) == "boss" or key == "lv10") then
		f.said = f.said or {}
		f.said[key] = true
	end
end
return R
