--!strict
-- As contas dos passos próprios da Jornada (Configs/Steps), sem nada do Roblox além de Vector3: servem ao servidor, à tela e à bancada.
-- slot.steps[id] = quantas partes já foram feitas; pronto quando chega ao total.
local S = require(script.Parent.Parent.Configs.Steps)
local JR = require(script.Parent.JourneyRules)
local R = {}
export type Panel = { title: S.T, line: S.T, why: S.T, n: number, total: number }

R.count = JR.parts
function R.done(slot: any, id: string): boolean local d = S.ById[id] return d == nil or JR.parts(slot, id) >= d.total end
-- o passo próprio da vez desta pessoa, ou nil (a vez é de um contrato, do Chefe ou da chama; ou ela ainda está na aula)
function R.current(slot: any): string?
	if type(slot) ~= "table" or slot.tutorialDone ~= true or type(slot.trainer) ~= "table" or (slot.trainer.past or "") == "" then return nil end
	local now = JR.now(slot)
	return if now and now.kind == "step" and now.part and S.ById[now.part] then now.part else nil
end
-- para onde a seta aponta: o lugar da parte da vez. hopped = o papel já fugiu
function R.place(id: string, n: number, hopped: boolean?): Vector3?
	local d = S.ById[id]
	if not d then return nil end
	local i = math.clamp(n + 1, 1, #d.places)
	return if hopped and d.hops and d.hops[i] then d.hops[i] else d.places[i]
end
-- o que o painel do objetivo mostra
function R.panel(slot: any, id: string): Panel?
	local d = S.ById[id]
	if not d then return nil end
	local n = JR.parts(slot, id)
	local shown = if d.kind == "tune" then math.min(n + 1, d.total) else n -- rodada em que está; nas outras, quantas já fez
	local function fill(s: string): string return if s:find("%%d") then s:format(shown, d.total) else s end
	return { title = d.title, line = { pt = fill(d.line.pt), en = fill(d.line.en) }, why = d.why, n = n, total = d.total }
end
-- quais dos cinco cataventos já giram
function R.vanes(slot: any): { boolean }
	local out: { boolean } = {}
	for _, id in S.Order do local d = S.ById[id] if d.vane then out[d.vane] = R.done(slot, id) end end
	return out
end

-- ===== sequência das pedras =====
-- n notas entre "stones" pedras, sem repetir a de antes; avoid = a pedra em que alguém já está. rnd(k) devolve um inteiro de 1 a k
function R.tune(n: number, stones: number, rnd: (number) -> number, avoid: number?): { number }
	local out: { number } = {}
	local last = avoid
	for _ = 1, n do
		local k = rnd(if last then stones - 1 else stones)
		if last and k >= last then k += 1 end
		table.insert(out, k)
		last = k
	end
	return out
end
function R.round(t: S.Tune, round: number, rnd: (number) -> number, avoid: number?): { number }
	return if t.fixed then table.clone(t.fixed) else R.tune(t.rounds[math.clamp(round, 1, #t.rounds)], #t.stones, rnd, avoid)
end
-- pisou na pedra i quando era a vez da k-ésima
function R.press(seq: { number }, k: number, i: number): "good" | "end" | "bad"
	if seq[k] ~= i then return "bad" end
	return if k >= #seq then "end" else "good"
end
function R.gap(misses: number): number return if misses >= S.Tune.slowAfter then S.Tune.slow else S.Tune.gap end
function R.stone(t: S.Tune, x: number, z: number): number?
	for i, p in t.stones do if (p.X - x) ^ 2 + (p.Z - z) ^ 2 <= S.Tune.stone ^ 2 then return i end end
	return nil
end

-- ===== corrida =====
-- cada vez que o vento esperou dá mais tempo na próxima
function R.secs(tries: number): number return math.min(S.Race.most, S.Race.secs + S.Race.more * math.max(0, tries)) end
-- o caminho de a até b passou por dentro da argola? (entre duas conferidas a pessoa anda vários passos)
function R.through(a: Vector3, b: Vector3, ring: Vector3): boolean
	local dx, dz = b.X - a.X, b.Z - a.Z
	local len = dx * dx + dz * dz
	local k = if len > 0 then math.clamp(((ring.X - a.X) * dx + (ring.Z - a.Z) * dz) / len, 0, 1) else 0
	return (a.X + dx * k - ring.X) ^ 2 + (a.Z + dz * k - ring.Z) ^ 2 <= S.Race.ring ^ 2
end
-- dava para ter andado isto nesse tempo?
function R.fair(from: Vector3, to: Vector3, secs: number): boolean
	local d = math.sqrt((from.X - to.X) ^ 2 + (from.Z - to.Z) ^ 2) - S.Race.ring * 2
	return d <= S.Run * math.max(0, secs)
end
return R
