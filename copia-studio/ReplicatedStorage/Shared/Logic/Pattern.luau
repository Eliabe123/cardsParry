--!strict
-- Monta o AttackPatternSeed: linha do tempo de um combo. Cada golpe tem aviso (cue), impacto, e pode ter finta ou atraso.
local B = require(script.Parent.Parent.Configs.BalanceConfig)
local P = {}
export type HitDef = { gap: number, kind: string, delay: number?, fake: number?, power: number? } -- power = quantas vezes o dano de um golpe comum
export type SeedHit = { CueMs: number, ImpactMs: number, Telegraph: "Standard" | "SpecialTrap", Kind: string, FakeAtMs: number?, FakeLenMs: number?, Power: number? }
export type Seed = { hits: { SeedHit }, durationMs: number }

local TELEGRAPH = 650 -- preparo de cada golpe (>= MinTelegraphMs)
P.TELEGRAPH = TELEGRAPH

-- O jeito de bater de cada classe. text = o que o Álbum conta depois da 1ª captura. gap = pausa entre golpes (ms),
-- delayed e feint = chance de golpe atrasado e de finta, steady = a pausa não muda no combo, turn = a 2ª metade acelera
P.Rhythms = {
	Tank = { gap = { 850, 1100 }, delayed = 0.18, feint = 0, text = { pt = "Pesado: pausas longas, e um golpe que chega tarde.", en = "Heavy: long pauses, and one hit that lands late." } },
	Duelist = { gap = { 500, 650 }, delayed = 0.05, feint = 0, text = { pt = "Ligeiro: golpes colados, um atrás do outro.", en = "Quick: hits back to back." } },
	Mage = { gap = { 600, 950 }, delayed = 0.05, feint = 0.16, text = { pt = "Manhoso: às vezes finge antes de bater.", en = "Tricky: sometimes fakes before striking." } },
	Support = { gap = { 650, 850 }, delayed = 0, feint = 0, steady = true, text = { pt = "Firme: sempre no mesmo compasso.", en = "Steady: always on the same beat." } },
	Trapper = { gap = { 850, 1050 }, delayed = 0.10, feint = 0, turn = 0.6, text = { pt = "Quebrado: muda o compasso no meio do combo.", en = "Broken: changes tempo mid-combo." } },
} :: { [string]: { gap: { number }, delayed: number, feint: number, steady: boolean?, turn: number?, text: { pt: string, en: string } } }

function P.build(combo: { HitDef }): Seed
	local hits: { SeedHit } = {}
	local t = B.Defense.PatternLeadMs
	local prevImpact = 0
	for i, h in combo do
		local cue = if i == 1 then t else prevImpact + h.gap
		local fakeAt, fakeLen
		if h.fake then
			-- aviso falso: o golpe parece começar, recua, e só depois o golpe real começa
			fakeAt = cue
			fakeLen = h.fake
			cue = cue + h.fake + 200
		end
		local impact = cue + TELEGRAPH + (h.delay or 0)
		table.insert(hits, { CueMs = cue, ImpactMs = impact, Telegraph = if h.kind == "Special" then "SpecialTrap" else "Standard", Kind = h.kind, FakeAtMs = fakeAt, FakeLenMs = fakeLen, Power = h.power })
		prevImpact = impact
	end
	local last = hits[#hits]
	return { hits = hits, durationMs = last.ImpactMs + B.Defense.LateGraceMs + 250 }
end

-- Os avisos de um combo, na hora certa. A tela toca e desenha por esta lista, e a prova joga de olhos fechados com ela.
-- Começo do golpe: "cue" comum, "hold" ele está segurando (atrasado), "special" golpe especial. GO_MS antes do impacto vem o "já!":
-- "go" (Parry ou Esquiva) ou "dodge" (especial: Parry não segura). "fake" é a finta, "unfake" quando ela recua: nunca vem "já!" depois dela.
P.GO_MS = 320
export type Cue = { at: number, name: string, hit: number }
function P.cues(hits: { SeedHit }): { Cue }
	local out: { Cue } = {}
	for i, h in hits do
		if h.FakeAtMs and h.FakeLenMs then
			table.insert(out, { at = h.FakeAtMs, name = "fake", hit = i })
			table.insert(out, { at = h.FakeAtMs + h.FakeLenMs, name = "unfake", hit = i })
		end
		local special = h.Telegraph == "SpecialTrap"
		table.insert(out, { at = h.CueMs, name = if special then "special" elseif h.Kind == "Delayed" then "hold" else "cue", hit = i })
		table.insert(out, { at = h.ImpactMs - P.GO_MS, name = if special then "dodge" else "go", hit = i })
	end
	return out
end

-- Combo de criatura do mapa, por sorteio. class dá o ritmo; extraHits e tricky vêm da Elite (Configs/Enemies); calm = criatura
-- dos primeiros níveis, que ainda não finge nem atrasa. Sem class, vale o ritmo de antes (pausa solta, 1 atraso em 10).
export type MobMods = { class: string?, extraHits: number?, tricky: boolean?, calm: boolean? }
function P.generateMob(rng: Random, tier: { MinHits: number, MaxHits: number, Feint: number }, mods: MobMods?): { HitDef }
	local m: MobMods = mods or {}
	local r = P.Rhythms[m.class or ""]
	local lo, hi = B.Defense.MinHitSpacingMs, 1000
	if r then lo, hi = r.gap[1], r.gap[2] end
	local n = rng:NextInteger(tier.MinHits, tier.MaxHits) + (m.extraHits or 0)
	local delayedChance = (if r then r.delayed else 0.1) + (if m.tricky then 0.25 else 0)
	local feintChance = tier.Feint + (if r then r.feint else 0) + (if m.tricky then 0.3 else 0)
	if m.calm and not m.tricky then delayedChance, feintChance = 0, 0 end
	local beat = rng:NextInteger(lo, hi)
	local out: { HitDef } = {}
	for i = 1, n do
		local gap = if r and r.steady then beat else rng:NextInteger(lo, hi)
		if r and r.turn and i > n / 2 + 0.5 then gap = math.max(B.Defense.MinHitSpacingMs, math.floor(gap * r.turn)) end
		local kind = "Normal"
		local delay, fake
		local roll = rng:NextNumber()
		if i > 1 and roll < delayedChance then kind = "Delayed" delay = rng:NextInteger(300, 450)
		elseif i > 1 and rng:NextNumber() < feintChance then fake = rng:NextInteger(350, 480) end
		table.insert(out, { gap = gap, kind = kind, delay = delay, fake = fake })
	end
	return out
end

-- Valida o relatório de defesa. Devolve ok, motivo. early = quem mandou diz que já caiu: pode vir antes do último golpe (quem chama confere a queda)
export type Report = { nonce: string, turn: number, presses: { { AtMs: number, Action: string } } }
function P.validateReport(seed: Seed, expectedNonce: string, expectedTurn: number, report: any, elapsedMs: number, used: boolean, allowTrap: boolean, early: boolean?): (boolean, string)
	if type(report) ~= "table" then return false, "formato" end
	if used then return false, "repetido" end
	if report.nonce ~= expectedNonce then return false, "nonce" end
	if report.turn ~= expectedTurn then return false, "turno" end
	local last = seed.hits[#seed.hits].ImpactMs
	if not early and elapsedMs < last - B.Defense.FutureToleranceMs then return false, "futuro" end
	if elapsedMs > seed.durationMs + B.Defense.NetworkGraceMs then return false, "atrasado" end
	local presses = report.presses
	if type(presses) ~= "table" or #presses > #seed.hits * 4 then return false, "toques" end
	local prev = -math.huge
	for _, p in presses do
		if type(p) ~= "table" or type(p.AtMs) ~= "number" or type(p.Action) ~= "string" then return false, "toque" end
		if p.AtMs ~= p.AtMs or p.AtMs < 0 or p.AtMs > elapsedMs + B.Defense.FutureToleranceMs then return false, "toque no futuro" end
		if p.Action ~= "Parry" and p.Action ~= "Dodge" and p.Action ~= "TrapTrigger" then return false, "ação proibida" end
		if p.Action == "TrapTrigger" and not allowTrap then return false, "armadilha não armada" end
		if p.AtMs < prev then return false, "ordem" end
		prev = p.AtMs
	end
	return true, "ok"
end
return table.freeze(P)
