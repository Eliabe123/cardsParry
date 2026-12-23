--!strict
-- Monta o AttackPatternSeed: linha do tempo de um combo. Cada golpe tem aviso (cue), impacto, e pode ter finta ou atraso.
local B = require(script.Parent.Parent.Configs.BalanceConfig)
local P = {}
export type HitDef = { gap: number, kind: string, delay: number?, fake: number? }
export type SeedHit = { CueMs: number, ImpactMs: number, Telegraph: "Standard" | "SpecialTrap", Kind: string, FakeAtMs: number?, FakeLenMs: number? }
export type Seed = { hits: { SeedHit }, durationMs: number }

local TELEGRAPH = 650 -- preparo de cada golpe (>= MinTelegraphMs)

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
		table.insert(hits, { CueMs = cue, ImpactMs = impact, Telegraph = if h.kind == "Special" then "SpecialTrap" else "Standard", Kind = h.kind, FakeAtMs = fakeAt, FakeLenMs = fakeLen })
		prevImpact = impact
	end
	local last = hits[#hits]
	return { hits = hits, durationMs = last.ImpactMs + B.Defense.LateGraceMs + 250 }
end

-- Combo de mob comum gerado por sorteio. mods: swift (+1 golpe), treacherous (mais atrasos e fintas)
function P.generateMob(rng: Random, tier: { MinHits: number, MaxHits: number, Feint: number }, mods: { swift: boolean?, treacherous: boolean? }?): { HitDef }
	local m = mods or {}
	local n = rng:NextInteger(tier.MinHits, tier.MaxHits)
	if m.swift then n += 1 end
	local out: { HitDef } = {}
	local delayedChance = if m.treacherous then 0.35 else 0.1
	local feintChance = tier.Feint + (if m.treacherous then 0.3 else 0)
	for i = 1, n do
		local gap = rng:NextInteger(B.Defense.MinHitSpacingMs, 1000)
		local kind = "Normal"
		local delay, fake
		local roll = rng:NextNumber()
		if i > 1 and roll < delayedChance then kind = "Delayed" delay = rng:NextInteger(300, 450)
		elseif i > 1 and rng:NextNumber() < feintChance then fake = rng:NextInteger(350, 480) end
		table.insert(out, { gap = gap, kind = kind, delay = delay, fake = fake })
	end
	return out
end

-- Valida o relatório de defesa. Devolve ok, motivo.
export type Report = { nonce: string, turn: number, presses: { { AtMs: number, Action: string } } }
function P.validateReport(seed: Seed, expectedNonce: string, expectedTurn: number, report: any, elapsedMs: number, used: boolean, allowTrap: boolean): (boolean, string)
	if type(report) ~= "table" then return false, "formato" end
	if used then return false, "repetido" end
	if report.nonce ~= expectedNonce then return false, "nonce" end
	if report.turn ~= expectedTurn then return false, "turno" end
	local last = seed.hits[#seed.hits].ImpactMs
	if elapsedMs < last - B.Defense.FutureToleranceMs then return false, "futuro" end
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
