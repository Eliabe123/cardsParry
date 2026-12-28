--!nocheck
-- Revisão da luta: casos de regra que os outros testes não cobriam, no CombatService de verdade.
local process = require("@lune/process")
local L = require("./luta")
local G = L.new(process.env.SIM or "..")
local W = require("./mundo")
local C, H, B = G.C, G.handlers, G.B
local at = G.W.node("ReplicatedStorage", "ReplicatedStorage", nil)
local Rules = G.W.req(at.Shared.Logic.DailyRules)
local ok, bad = 0, {}
local function check(name, cond, extra) if cond then ok += 1 else table.insert(bad, name .. (if extra ~= nil then "  -> " .. tostring(extra) else "")) end end
math.randomseed(11)
local function who(o)
	local p = G.player(o)
	p.hear = function(n, d) if n == "CombatStateUpdated" then p.state = d elseif n == "CombatEnemyPatternSeed" then p.seed = d elseif n == "CombatEnded" then p.over = d elseif n == "TrainerNotice" then p.note = d.key end end
	return p
end
local function run(secs, fn) W.run(fn or function() return false end, secs) end
local function begin(ps, spec) W.reset() for _, p in ps do p.state, p.seed, p.over, p.note = nil, nil, nil, nil end local b = assert(C.begin(ps, spec)) run(20, function() return b.phase == "player" end) return b end
local function lose(ps, spec) local b = begin(ps, spec) for _, p in b.participants do p.hp = 1 end for _, p in ps do H.CombatAction(p, { action = "Wait", battleId = b.id }) end run(60, function() return b.done end) return b end
local function win(ps, spec) local b = begin(ps, spec) b.enemy.hp, b.enemy.shield = 1, 0 for _, p in ps do H.CombatAction(p, { action = "Basic", battleId = b.id }) end run(60, function() return b.done end) return b end

-- ===== a bolsa em risco =====
do
	local boss = { kind = "boss", bossId = "boss1", level = 5, retry = true }
	local day = { kind = "boss", bossId = "boss2", level = 8, daily = true, rule = Rules.Rules[1] }
	local p = who({ level = 10 })
	p.slot.pouch = { Fire = 8 }
	lose({ p }, boss)
	check("perdeu para o Chefe: a bolsa fica em risco", p.slot.pouchRisk == true and p.slot.pouch.Fire == 8)
	check("a derrota diz o que faltou: caiu com o Frasco cheio", p.over.why and p.over.why[1] and p.over.why[1].k == "flask" and p.over.why[1].n == p.slot.campfire.flask, p.over.why and #p.over.why)
	win({ p }, day)
	check("vencer a Memória do Dia não é a revanche: a bolsa continua em risco", p.slot.pouchRisk == true and p.over.rewards.pouchSafe == nil, tostring(p.slot.pouchRisk) .. " " .. tostring(p.over.rewards.pouchSafe))
	W.clock += 2
	begin({ p }, { kind = "mob", species = "gotinha", level = 5 })
	check("outra luta em vez da revanche: metade fica para trás", p.slot.pouch.Fire == 4 and p.note == "pouchlost", p.slot.pouch.Fire)
	C.leave(p)
end
-- ===== quem só veio ajudar não recebe um botão que não funciona =====
do
	local a, h = who({ level = 14 }), who({ level = 2 })
	a.slot.stats.bossWins = { boss1 = 1, boss2 = 1 }
	lose({ a, h }, { kind = "boss", bossId = "boss3", level = 14, retry = true })
	check("Tentar de novo aparece para quem pode enfrentar o Chefe", a.over.retry == true)
	check("e não para quem ainda não tem nível para ele", h.over.retry == false, h.over.retry)
end
-- ===== Domínio =====
do
	local function dom(o, spec) local ps = {} for i, x in o do x.level = x.level or 8 ps[i] = who(x) end local b = begin(ps, spec or { kind = "boss", bossId = "boss1", level = 5 }) for _, p in b.participants do p.ap = 5 end return b, ps end
	B.Defense.First.Ms = 0 -- aqui se mede o Domínio: sem a folga de quem está começando
	local function open(b, p) W.clock += 1 H.CombatAction(p, { action = "Domain", battleId = b.id }) end
	-- quem entra no meio já luta dentro dele
	local b, ps = dom({ { deck = { "pluma", "gotinha" } }, { deck = { "gotinha" } } })
	open(b, ps[1])
	local late, w = who({ level = 6, deck = { "bolha" } }), who({ level = 6 })
	check("entra no meio com o Domínio aberto", C.join(late, b) and late.state.domain ~= nil and late.state.domain.element == "Wind")
	C.watch(w, b)
	check("quem assiste vê o Domínio", w.state.domain ~= nil and w.state.domain.element == "Wind")
	for _, p in { ps[2], late } do W.clock += 1 H.CombatAction(p, { action = "Wait", battleId = b.id }) end
	run(20, function() return late.seed ~= nil end)
	check("o Vento a Favor vale para o grupo todo", late.seed.windows.ParryWindowMs == B.Defense.Presets.Standard.ParryWindowMs + B.Domain.Wind, late.seed.windows.ParryWindowMs)
	-- quem abriu sai: o Domínio continua com o grupo
	C.leave(ps[1])
	check("quem abriu saiu: o Domínio fica", b.domain ~= nil and not b.done)
	C.leave(ps[2]) C.leave(late)
	check("todos saíram: a luta acaba e quem assiste é solto", b.done and C.watched(w) == nil)
	-- conta certa de turnos: 3 rodadas cheias depois da rodada em que abriu
	local b2, p2 = dom({ { deck = { "cascalho" }, level = 20 } })
	b2.enemy.hp, b2.enemy.maxHp = 1e6, 1e6
	open(b2, p2[1])
	local n = 0
	for _ = 1, 6 do
		local t = b2.turn
		run(60, function() return b2.done or b2.phase == "enemy" end)
		if b2.domain then n += 1 end
		run(60, function() return b2.done or b2.phase == "player" and b2.turn > t end)
		b2.byUser[p2[1].UserId].hp = b2.byUser[p2[1].UserId].maxHp
		W.clock += 1 H.CombatAction(p2[1], { action = "Wait", battleId = b2.id })
	end
	check("Domínio protege no turno em que abre e em mais 3", n == 4, n)
	C.leave(p2[1])
	-- a carta que abriu cai: o Domínio é do lugar, não dela
	local b3, p3 = dom({ { deck = { "forjao", "gotinha" } } })
	open(b3, p3[1])
	local q = b3.byUser[p3[1].UserId]
	q.deck[1].hp = 1
	run(60, function() return b3.turn == 2 and b3.phase == "player" end)
	check("a carta caiu e a próxima entrou", q.deck[1].fallen and q.vi == 2)
	check("o Domínio da caída continua", b3.domain ~= nil and b3.domain.element == "Fire" and b3.domain.turns == 3)
	-- e o da nova apaga o antigo
	q.ap = 5 q.hp = q.maxHp
	open(b3, p3[1])
	check("a nova abre a casa dela por cima", b3.domain.element == "Water")
	C.leave(p3[1])
	-- levantado de uma queda dentro da Maré Mansa: a cura não levanta ninguém
	local b4, p4 = dom({ { deck = { "gotinha" } }, { deck = { "pluma" } } })
	local d4 = b4.byUser[p4[2].UserId]
	d4.hp, d4.downed, d4.mainDone = 0, true, true
	open(b4, p4[1])
	run(60, function() return b4.done or b4.turn == 2 end)
	check("a Maré Mansa não cura quem caiu", d4.hp == 0 and d4.downed)
	C.leave(p4[1]) C.leave(p4[2])
end
for _, m in bad do print("FALHOU  " .. m) end
print(("R1 regras: %d ok, %d falhas"):format(ok, #bad))
if #bad > 0 then process.exit(1) end
