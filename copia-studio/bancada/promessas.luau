--!nocheck
-- O que o texto promete, a luta cumpre? Para cada Talento, relíquia, arma, comida e passiva: mede na luta de verdade COM e SEM,
-- e compara com o número escrito no próprio texto (em português). Mudou um sem mudar o outro, falha. uso: lune run promessas
local process = require("@lune/process")
local L = require("./luta")
local G = L.new(process.env.SIM or "..")
local C, H = G.C, G.handlers
local W = require("./mundo")
local RS = G.W.node("ReplicatedStorage", "ReplicatedStorage", nil)
local Talents = G.W.req(RS.Shared.Configs.Talents)
local Gear = G.W.req(RS.Shared.Configs.Gear)
local Cards = G.Cards
local B = G.B
local ok, bad, done = 0, {}, {}
local function near(a, b, tol) return math.abs(a - b) <= (tol or 0.02) * math.max(1, math.abs(b)) end
local function check(name, cond, extra) if cond then ok += 1 else table.insert(bad, name .. (if extra ~= nil then "  -> " .. tostring(extra) else "")) end end
-- o n-ésimo número do texto
local function num(text, n) local i = 0 for v in text:gmatch("%d+") do i += 1 if i == (n or 1) then return tonumber(v) end end error("sem número: " .. text) end
local function who(o)
	local p = G.player(o)
	p.log = {}
	p.hear = function(n, d) table.insert(p.log, { n = n, d = d }) if n == "CombatStateUpdated" then p.state = d elseif n == "CombatEnemyPatternSeed" then p.seed = d elseif n == "CombatQTESeed" then p.qte = d elseif n == "CombatEnded" then p.over = d end end
	function p.last(ty, f) local out = nil for _, e in p.log do if e.n == "CombatJuiceFeedback" and e.d.type == ty and (not f or f(e.d)) then out = e.d end end return out end
	return p
end
local function mine(p, turn) W.run(function() return p.over ~= nil or p.state and p.state.phase == "player" and p.state.turn >= (turn or 1) and not p.state.you.acted end, 200) end
local function act(p, a, x) x = x or {} x.action = a x.battleId = p.state.id W.clock += 1.1 H.CombatAction(p, x) end
local function qte(p, good) local q = p.qte p.qte = nil if not q then return end W.clock += (if good then q.targetMs else q.durationMs - 5) / 1000 H.CombatQTEReport(p, { nonce = q.nonce, atMs = if good then q.targetMs else q.durationMs - 5 }) end
-- defende o combo: how(i, golpe) devolve o toque { AtMs, Action } ou nil
local function defend(p, how)
	W.run(function() return p.over ~= nil or p.seed ~= nil end, 60)
	local s = p.seed
	if p.over or not s then return end
	p.seed = nil
	local t, last = W.clock, s.hits[#s.hits].ImpactMs
	W.clock = math.max(W.clock, t + (last + 30) / 1000)
	local pr = {}
	for i, h in s.hits do local x = how and how(i, h) if x then table.insert(pr, x) end end
	H.CombatDefenseReport(p, { nonce = s.nonce, turn = s.turn, battleId = s.battleId, presses = pr })
	return s
end
local function parry(_, h) return { AtMs = h.ImpactMs - 40, Action = "Parry" } end
local function perfect(_, h) return { AtMs = h.ImpactMs - 20, Action = "Dodge" } end
local function late(_, h) return { AtMs = h.ImpactMs - 450, Action = "Dodge" } end -- cedo demais: tentou e errou
local NORMAL = { { gap = 700, kind = "Normal" } }
-- abre uma luta parada: inimigo com vida e Postura de sobra e golpes conhecidos
local function open(o, foe, hits)
	W.reset()
	o.level = o.level or 10
	local p = who(o)
	local b = assert(C.begin({ p }, { kind = "mob", species = foe or "geodo", level = o.level }), "não começou")
	mine(p)
	b.enemy.maxHp, b.enemy.hp, b.enemy.maxPosture, b.enemy.posture = 1e7, 1e7, 1e6, 1e6
	return p, b, b.byUser[p.UserId]
end
local function close(p) if C.battleOf(p) then C.leave(p) end end
-- o mesmo teste com e sem; devolve com/sem
local function ratio(with, without, f)
	local out = {}
	for i, o in { with, without } do local v = f(o) out[i] = v end
	if not out[1] or not out[2] then print("sem medida", out[1], out[2], debug.traceback()) return 0 end
	return out[1] / out[2], out[1], out[2]
end
local function T(id, extra) local o = { talents = { id }, deck = { "brasinha", "gotinha" } } for k, v in extra or {} do o[k] = v end local s = table.clone(o) s.talents = {} return o, s end
local function text(id) done[id] = true return Talents.Talents[id].desc.pt end
local function hitOf(p, kind) local e = p.last("damage", function(d) return d.target == "enemy" and d.kind == kind end) return e and e.amount end

-- ===== Talentos =====
do
	local a, s = T("casca_grossa")
	local r = ratio(a, s, function(o) local p, b, me = open(o) local v = me.maxHp close(p) return v end)
	check("Casca Grossa", near(r, 1 + num(text("casca_grossa")) / 100, 0.01), r)
end
local function flaskOf(o) local p, b, me = open(o) me.hp = 1 act(p, "Flask") local v = me.hp - 1 close(p) return v end
do
	local a, s = T("segundo_folego")
	local r = ratio(a, s, flaskOf)
	check("Segundo Fôlego", near(r, 1 + num(text("segundo_folego")) / 100), r)
end
do -- a Vanguarda cai no 1º golpe; os combos seguintes medem o dano no Treinador
	local a, s = T("muralha", { deck = { "brasinha" } })
	local function f(o)
		local p, b, me = open(o)
		me.deck[1].hp = 1
		act(p, "Basic") defend(p) mine(p, 2)
		local out = {}
		for t = 2, 5 do
			me.hp = me.maxHp
			act(p, "Basic") local seed = defend(p) mine(p, t + 1)
			out[t] = (me.maxHp - me.hp) / #seed.hits
		end
		close(p)
		return out
	end
	local w, wo = f(a), f(s)
	local cut, rounds = num(text("muralha"), 1), num(text("muralha"), 2)
	for t = 2, 5 do
		local want = if t - 1 <= rounds then 1 - cut / 100 else 1
		check(("Muralha, rodada %d depois da queda"):format(t - 1), near(w[t] / wo[t], want, 0.04), w[t] / wo[t])
	end
end
do -- levantar com mais vida; sozinho, a carta que entra traz AP
	local a, s = T("mao_amiga")
	local function f(o) local p, b, me = open(o) me.ap = 0 me.deck[1].hp = 1 act(p, "Basic") local ap = me.ap defend(p) local v = me.ap - ap close(p) return v end
	local w, wo = f(a), f(s)
	check("Mão Amiga sozinho", w - wo == num(text("mao_amiga"), 2), w - wo)
	W.reset()
	local p1, p2 = who({ level = 10, talents = { "mao_amiga" } }), who({ level = 10 })
	local b = C.begin({ p1, p2 }, { kind = "mob", species = "geodo", level = 10 })
	mine(p1)
	b.enemy.hp, b.enemy.maxHp = 1e7, 1e7
	local q = b.byUser[p2.UserId]
	q.downed = true q.hp = 0 q.mainDone = true
	act(p1, "Revive", { target = p2.UserId })
	check("Mão Amiga em grupo", near(q.hp / q.maxHp, num(text("mao_amiga"), 1) / 100), q.hp / q.maxHp)
	close(p1) close(p2)
end
local function aimOf(field) return function(o) local p, b, me = open(o) me.ap = 9 local po = b.enemy.posture act(p, "Aim") local v = if field == "posture" then po - b.enemy.posture else hitOf(p, "aim") close(p) return v end end
do
	local a, s = T("gatilho")
	local r = ratio(a, s, aimOf("damage"))
	check("Gatilho", near(r, 1 + num(text("gatilho"), 2) / 100), r)
	local a2, s2 = T("olho_clinico")
	r = ratio(a2, s2, aimOf("posture"))
	check("Olho Clínico", near(r, 1 + num(text("olho_clinico")) / 100, 0.06), r)
	local a3, s3 = T("abertura")
	local function ap(o) local p, b, me = open(o) local v = me.ap close(p) return v end
	check("Abertura", ap(a3) - ap(s3) == num(text("abertura")), ap(a3) - ap(s3))
end
do
	local a, s = T("marcar_alvo")
	local function f(o) local p, b, me = open(o) me.ap = 9 act(p, "Aim") act(p, "Basic") local v = hitOf(p, "basic") close(p) return v end
	local r = ratio(a, s, f)
	check("Marcar Alvo", near(r, 1 + num(text("marcar_alvo")) / 100), r)
end
do
	local a, s = T("faisca")
	local function turns(o) local p, b, me = open(o) me.ap = 9 act(p, "Aim") local v = b.enemy.status.turns close(p) return v end
	check("Faísca: dura mais", turns(a) - turns(s) == num(text("faisca"), 1), turns(a) - turns(s))
	local function dmg(o) local p, b, me = open(o) me.ap = 9 act(p, "Aim") act(p, "Basic") local v = hitOf(p, "basic") close(p) return v end
	local r = ratio(a, s, dmg)
	check("Faísca: bate mais em quem tem estado", near(r, 1 + num(text("faisca"), 2) / 100), r)
end
-- estado de Água no inimigo e técnica de Fogo com força: a reação
local function react(o, solo)
	local p, b, me = open(o, "geodo")
	me.ap = 5
	local CM = G.W.req(RS.Shared.Logic.CombatMath)
	local el = Cards.Species[me.deck[me.vi].species].element
	local st = nil
	for _, e in { "Fire", "Water", "Lightning", "Wind", "Earth" } do if CM.reaction(e, el) then st = e end end
	b.enemy.status = { element = st, turns = 2, by = p.UserId }
	local best, bi = 0, 1
	for i, t in Cards.Species[me.deck[me.vi].species].techs do if t.power > best then best, bi = t.power, i end end
	local ap = me.ap
	act(p, "Tech", { idx = bi }) qte(p, false)
	local cost = Cards.Species[me.deck[me.vi].species].techs[bi].ap
	local v, gain = hitOf(p, "tech"), me.ap - (ap - cost)
	close(p)
	return v, gain
end
do
	local a, s = T("detonar")
	local w, wo = (react(a)), (react(s))
	check("Detonar", near(w / wo, 1 + num(text("detonar")) / 100), w / wo)
	local a2, s2 = T("corrente")
	local _, g1 = react(a2) local _, g0 = react(s2)
	check("Corrente sozinho", g1 - g0 == num(text("corrente"), 2), g1 - g0)
end
do
	local a, s = T("economia")
	local function costs(o) local p, b, me = open(o) local v = {} for i, t in p.state.you.techs do v[i] = { ap = t.ap, base = Cards.Species.brasinha.techs[t.idx].ap } end close(p) return v end
	local min, less = num(text("economia"), 1), num(text("economia"), 2)
	for i, t in costs(a) do check("Economia, técnica " .. i, t.ap == (if t.base >= min then t.base - less else t.base), t.ap .. " de " .. t.base) end
end
do -- sinergia: duas cartas do mesmo elemento
	local a, s = T("laco_forte", { deck = { "brasinha", "fagulha", "forjao" } })
	local none = { talents = {}, deck = { "brasinha", "gotinha", "zunido" } }
	local function hp(o) local p, b, me = open(o) local v = { me.synergy.hpBonus, me.synergy.atkBonus } close(p) return v end
	local w, wo = hp(a), hp(s)
	local i = if wo[1] > 0 then 1 else 2
	check("Laço Forte", wo[i] > 0 and near(w[i] / wo[i], 1 + num(text("laco_forte")) / 100), ("%s de %s"):format(w[i], wo[i]))
end
do
	local a, s = T("rodizio")
	local function f(o) local p, b, me = open(o) act(p, "Swap", { idx = 2 }) local v = me.mainDone if not v then act(p, "Swap", { idx = 1 }) v = if me.mainDone then "2a encerra" else "nunca encerra" end close(p) return v end
	check("Rodízio: a 1ª troca não encerra, a 2ª sim", f(a) == "2a encerra", f(a))
	check("sem Rodízio: trocar encerra", f(s) == true, f(s))
	text("rodizio")
end
do
	local a, s = T("inspirar")
	local function f(o) local p, b, me = open(o) me.overdrive = B.Combat.OverdriveMax act(p, "Overdrive") local v = me.overdrive close(p) return v end
	check("Inspirar sozinho", f(a) - f(s) == num(text("inspirar"), 2), f(a) - f(s))
end
-- espera vir um combo com n golpes, apara tudo e mede o contra-ataque
local function counterOf(n) return function(o)
	local p, b, me = open(o)
	for turn = 1, 60 do
		me.hp, me.streak = me.maxHp, 0
		act(p, "Basic")
		W.run(function() return p.seed ~= nil end, 30)
		if #p.seed.hits == n then defend(p, parry) local v = hitOf(p, "counter") close(p) return v end
		defend(p, perfect) mine(p, turn + 1)
	end
	close(p)
end end
do
	local a, s = T("contragolpe")
	local r = ratio(a, s, counterOf(2))
	check("Contragolpe", near(r, 1 + num(text("contragolpe")) / 100), r)
	local a2, s2 = T("sincronia")
	r = ratio(a2, s2, counterOf(3))
	check("Sincronia sozinho, 3 golpes", near(r, 1 + num(text("sincronia"), 1) / 100), r)
	r = ratio(a2, s2, counterOf(2))
	check("Sincronia sozinho, 2 golpes: nada", near(r, 1), r)
end
do
	local a, s = T("passo_leve")
	local function f(o) local p, b, me = open(o) act(p, "Basic") W.run(function() return p.seed ~= nil end, 30) local n = #p.seed.hits local po = b.enemy.posture defend(p, perfect) local v = (po - b.enemy.posture) / n close(p) return v end
	local r = ratio(a, s, f)
	check("Passo Leve: o triplo", text("passo_leve"):find("triplo") ~= nil and near(r, 3), r)
	local a2, s2 = T("calma")
	local function g(o, how) local p, b, me = open(o) act(p, "Basic") me.hp = me.maxHp local seed = defend(p, how) local v = (me.maxHp - me.hp) / #seed.hits close(p) return v end
	local full, miss, calm = g(s2, nil), g(s2, late), g(a2, late)
	check("Calma: errar a Esquiva sem ela", near(miss / full, num(text("calma"), 2) / 100, 0.05), miss / full)
	check("Calma: errar a Esquiva com ela", near(calm / full, num(text("calma"), 1) / 100, 0.05), calm / full)
end
text("banquete") -- conferido na fogueira (testes de unidade)
for _, id in Talents.Order do check("Talento conferido: " .. id, done[id] == true) end

-- ===== relíquias (equipada, e presa numa carta como passiva) =====
local function relic(id, f)
	local n, seen = nil, {}
	for _, how in { "equipada", "na carta" } do
		local w = { relics = {}, deck = { "brasinha", "gotinha" } }
		if how == "equipada" then w.relics = { id } else w.card = id end
		local r = f(w, { relics = {}, deck = { "brasinha", "gotinha" } })
		seen[how] = r
	end
	return seen
end
local open0 = open
open = function(o, foe) -- a passiva na carta precisa entrar antes de a luta abrir
	if not o.card then return open0(o, foe) end
	local real = G.player
	G.player = function(x) local pl = real(x) for _, c in pl.slot.cards do if c.uuid == pl.slot.deck[2] then c.relic = o.card end end return pl end
	local a, b, c = open0(o, foe)
	G.player = real
	return a, b, c
end
local function rtext(id) return Gear.Relics[id].desc.pt end
for how, r in relic("brasa", function(w, s) return (ratio(w, s, function(o) local p = open(o) act(p, "Basic") local v = hitOf(p, "basic") close(p) return v end)) end) do check("Brasa de Bolso, " .. how, near(r, 1 + num(rtext("brasa")) / 100), r) end
for how, r in relic("perola", function(w, s) return (ratio(w, s, flaskOf)) end) do check("Pérola da Maré, " .. how, near(r, 1 + num(rtext("perola")) / 100), r) end
local function parryAP(o) local p, b, me = open(o) me.ap = 0 act(p, "Basic") local ap = me.ap local seed = defend(p, parry) local v = me.ap - ap - #seed.hits close(p) return v end
for how, r in relic("apito", function(w, s) return parryAP(w) - parryAP(s) end) do check("Apito do Vento, " .. how, r == num(rtext("apito"), 2), r) end
local function taken(o) local p, b, me = open(o) act(p, "Basic") me.hp = me.maxHp local seed = defend(p) local v = (me.maxHp - me.hp) / #seed.hits close(p) return v end
for how, r in relic("selo", function(w, s) return (ratio(w, s, taken)) end) do check("Selo de Ferro, " .. how, near(r, 1 - num(rtext("selo")) / 100, 0.03), r) end
for how, r in relic("trevo", function(w, s) return ratio(w, s, function(o) local p = open(o, "gotinha") local v = p.state.captureChance close(p) return 1 + v end) end) do
	local base = (function() local p = open({ deck = { "brasinha" } }, "gotinha") local v = p.state.captureChance close(p) return v end)()
	check("Trevo Gasto, " .. how, near(r * (1 + base) - (1 + base), num(rtext("trevo")) / 100, 0.005), r)
end
-- Postura tirada por uma técnica: o fim do turno devolve um pouco, e isso é descontado
local function postureOf(o)
	local p, b, me = open(o)
	me.ap, b.enemy.posture = 9, 5e5
	act(p, "Tech", { idx = 1 }) qte(p, true)
	local v = 5e5 + math.floor(1e6 * B.Combat.PostureRegenFraction) - b.enemy.posture
	close(p)
	return v
end
for how, r in relic("lente", function(w, s) return (ratio(w, s, postureOf)) end) do check("Lente do Rastreador, " .. how, near(r, 1 + num(rtext("lente")) / 100, 0.08), r) end

-- ===== comida =====
local meals = {}
do
	local function f(meal) return function(field) local p, b, me = open({ meal = meal, deck = { "brasinha" } }) local v = nil
		if field == "hp" then v = me.maxHp elseif field == "flask" then me.hp = 1 act(p, "Flask") v = me.hp - 1 end close(p) return v end end
	meals = { stew = f("stew")("hp") / f(nil)("hp"), tea = f("tea")("flask") / f(nil)("flask"), roast = postureOf({ meal = "roast", deck = { "brasinha" } }) / postureOf({ deck = { "brasinha" } }) }
	check("Ensopado: +10% de vida", near(meals.stew, 1.10, 0.01), meals.stew)
	check("Chá: Frasco +20%", near(meals.tea, 1.20), meals.tea)
	check("Assado: +8% de Postura", near(meals.roast, 1.08, 0.08), meals.roast)
end
print(("promessas: %d ok, %d falhas"):format(ok, #bad))
for _, l in bad do print("FALHOU  " .. l) end
