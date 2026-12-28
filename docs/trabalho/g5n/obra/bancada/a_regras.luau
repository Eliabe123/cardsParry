--!nocheck
-- Regras da luta jogadas de verdade no CombatService (Focus, Elites, óleo, regra do dia, prêmio, bolsa, entrar, assistir, sair).
local process = require("@lune/process")
local L = require("./luta")
local root = process.env.SIM or ".."
local G = L.new(root)
local W, C, H = G.W, G.C, G.handlers
local W = require("./mundo")
local ok, bad = 0, {}
local function check(name, cond, extra) if cond then ok += 1 else table.insert(bad, name .. (if extra ~= nil then "  -> " .. tostring(extra) else "")) end end
local Registry = G.W.req(G.W.node("ServerScriptService", "ServerScriptService", nil).Server.Core.Registry)
local Bus = G.W.req(G.W.node("ServerScriptService", "ServerScriptService", nil).Server.Core.EventBus)

-- jogador que só anota o que ouve
local function who(o)
	local p = G.player(o)
	p.log, p.state, p.seed, p.qte, p.over = {}, nil, nil, nil, nil
	p.Destroying = nil
	p.hear = function(n, d)
		table.insert(p.log, { n = n, d = d })
		if n == "CombatStateUpdated" then p.state = d elseif n == "CombatEnemyPatternSeed" then p.seed = d elseif n == "CombatQTESeed" then p.qte = d elseif n == "CombatEnded" then p.over = d end
	end
	function p.fx(ty) local n, last = 0, nil for _, e in p.log do if e.n == "CombatJuiceFeedback" and e.d.type == ty then n += 1 last = e.d end end return n, last end
	return p
end
local function untilPlayer(p, turn) W.run(function() return p.over ~= nil or p.state ~= nil and p.state.phase == "player" and (not turn or p.state.turn >= turn) and not p.state.you.qte end, 200) end
local function act(p, a, x) x = x or {} x.action = a x.battleId = p.state.id W.clock += 1.1 H.CombatAction(p, x) end
-- responde o combo que veio: tudo com Parry, tudo com Esquiva, ou nada. list = { { jogador, "Parry" | "Dodge" | nil } }
local function defendAll(list)
	local p1 = list[1][1]
	W.run(function() return p1.over ~= nil or p1.seed ~= nil end, 60)
	if p1.over or not p1.seed then return end
	local t, last = W.clock, p1.seed.hits[#p1.seed.hits].ImpactMs
	W.run(function() return W.clock - t >= (last + 30) / 1000 end, (last + 30) / 1000)
	W.clock = math.max(W.clock, t + (last + 30) / 1000)
	for _, e in list do
		local p, how = e[1], e[2]
		local s = p.seed
		p.seed = nil
		if s then
			local pr = {}
			if how then for _, h in s.hits do table.insert(pr, { AtMs = h.ImpactMs - 60, Action = how }) end end
			H.CombatDefenseReport(p, { nonce = s.nonce, turn = s.turn, battleId = s.battleId, presses = pr })
		end
	end
end
local function defend(p, how) defendAll({ { p, how } }) end
local function answerQTE(p, good) local q = p.qte p.qte = nil W.clock += (if good then q.targetMs else q.durationMs - 5) / 1000 H.CombatQTEReport(p, { nonce = q.nonce, atMs = if good then q.targetMs else 5 }) end
local function begin(ps, spec) W.reset() for _, p in ps do p.log, p.state, p.seed, p.qte, p.over = {}, nil, nil, nil, nil end local b = C.begin(ps, spec) assert(b, "não começou") untilPlayer(ps[1]) return b end
local function stop(ps) for _, p in ps do if C.battleOf(p) then C.leave(p) end end end

-- ===== Elite só com dados =====
do
	local Enemies = G.Enemies
	Enemies.Elites.Gelida = { pt = "Gélida", en = "Frosty", color = Color3, shield = 0.5, extraHits = 2, tip = { pt = "-", en = "-" } }
	local a = who({ level = 5 })
	local b = begin({ a }, { kind = "mob", species = "gotinha", level = 5, elite = "Gelida" })
	check("Elite nova: escudo dos dados", math.abs(b.enemy.shield / b.enemy.maxHp - 0.5) < 0.01, b.enemy.shield / b.enemy.maxHp)
	act(a, "Wait")
	W.run(function() return a.seed ~= nil end, 10)
	check("Elite nova: 2 golpes a mais", #a.seed.hits >= G.B.Enemies.CommonMob.MinHits + 2, #a.seed.hits)
	stop({ a })
	Enemies.Elites.Gelida = nil
	for id, el in Enemies.Elites do
		local p = who({ level = 5 })
		local bb = begin({ p }, { kind = "mob", species = "gotinha", level = 5, elite = id })
		check(id .. ": só tem escudo quem tem o campo", (bb.enemy.shield > 0) == (el.shield ~= nil))
		stop({ p })
	end
end
-- ===== Focus: duas cópias diferentes lutam diferente =====
local function withFocus(sync, focus, species, extra)
	local o = { level = 10, sync = sync, deck = { species or "brasinha", "gotinha" } }
	for k, v in extra or {} do o[k] = v end
	local p = who(o)
	for _, c in p.slot.cards do if c.species == (species or "brasinha") then c.focus = focus p.slot.vanguard = c.uuid end end
	return p
end
do
	local plain = withFocus(77, { root = "a", A = "a" })
	local strong = withFocus(98, { root = "b", A = "b" })
	begin({ plain }, { kind = "mob", species = "pedregulho" and "gotinha", level = 10 })
	local c1 = plain.state.you.techs[1].ap
	stop({ plain })
	begin({ strong }, { kind = "mob", species = "gotinha", level = 10 })
	local c2 = strong.state.you.techs[1].ap
	check("Mão Pesada: 1ª técnica 1 AP mais barata", c2 == math.max(1, c1 - 1), c1 .. " / " .. c2)
	local po = strong.state.enemy.posture
	while strong.state.you.ap < c2 do act(strong, "Basic") defend(strong, "Dodge") untilPlayer(strong) po = strong.state.enemy.posture end
	act(strong, "Tech", { idx = 1 })
	if strong.qte then answerQTE(strong, true) end
	W.run(function() return strong.state.you.mainDone or strong.over ~= nil or strong.state.phase ~= "player" end, 10)
	check("Mão Pesada: gasto na 1ª vez", strong.over ~= nil or strong.state.you.techs[1].ap == c1, strong.over or strong.state.you.techs[1].ap)
	stop({ strong })
end
do -- Coração Firme segura uma vez, até o fim do combo
	local p = withFocus(90, { root = "a", B = "a" })
	local b = begin({ p }, { kind = "boss", bossId = "boss2", level = 9 })
	local me = b.byUser[p.UserId]
	me.hp = 3
	act(p, "Wait")
	defend(p, nil)
	untilPlayer(p, 2)
	check("Coração Firme: segurou com 1", p.over == nil and me.hp == 1, me.hp)
	check("Coração Firme: avisou uma vez", p.fx("heart") == 1, (p.fx("heart")))
	act(p, "Wait") defend(p, nil)
	W.run(function() return p.over ~= nil end, 30)
	check("Coração Firme: só uma vez por luta", p.over ~= nil and p.over.win == false)
	stop({ p })
end
do -- Instinto: combo inteiro aparado, a próxima técnica bate 25% mais
	local p = withFocus(90, { root = "b", B = "b" })
	local b = begin({ p }, { kind = "boss", bossId = "boss1", level = 5 })
	act(p, "Basic") defend(p, "Parry") untilPlayer(p, 2)
	check("Instinto aceso depois do combo inteiro", p.state.you.instinct == true)
	act(p, "Tech", { idx = 1 })
	if p.qte then answerQTE(p, false) end
	W.run(function() return p.fx("attack") >= 2 end, 5)
	check("Instinto gasto na técnica", b.byUser[p.UserId].deck[b.byUser[p.UserId].vi].instinct == false)
	stop({ p })
end
do -- Fôlego Longo cura ao entrar, uma vez
	local p = withFocus(77, { root = "a", A = "a" }, "gotinha", { deck = { "brasinha", "gotinha" } })
	local s = p.slot
	for u, c in s.cards do if c.species == "brasinha" then s.vanguard = u end end
	table.insert(s.trainer.talents, "rodizio")
	local b = begin({ p }, { kind = "mob", species = "gotinha", level = 10 })
	local me = b.byUser[p.UserId]
	me.hp = math.floor(me.maxHp * 0.5)
	local h0 = me.hp
	local gi for i, c in me.deck do if c.species == "gotinha" then gi = i end end
	act(p, "Swap", { idx = gi })
	check("Fôlego Longo: cura 10% ao entrar", me.hp - h0 == math.floor(me.maxHp * 0.1), me.hp - h0)
	act(p, "Swap", { idx = 3 - gi }) defend(p, "Dodge") untilPlayer(p, 2)
	local h1 = me.hp
	act(p, "Swap", { idx = gi })
	check("Fôlego Longo: só uma vez", me.hp == h1, me.hp - h1)
	stop({ p })
end
do -- Ápice: nome próprio, segundo golpe ou escudo
	for _, pick in { "a", "b" } do
		local p = withFocus(98, { root = "b", A = "b", apex = pick })
		local b = begin({ p }, { kind = "boss", bossId = "boss1", level = 5 })
		local me = b.byUser[p.UserId]
		me.overdrive = 100
		act(p, "Overdrive")
		local n, ev = p.fx("overdrive")
		local class = G.Cards.Species.brasinha.class
		check("Ápice " .. pick .. ": nome próprio", n == 1 and ev.name ~= nil and ev.name.pt == G.Focus.ApexNames[class][pick].pt, ev and ev.name and ev.name.pt)
		local hits = 0
		for _, e in p.log do if e.n == "CombatJuiceFeedback" and e.d.type == "damage" and e.d.target == "enemy" then hits += 1 end end
		if pick == "b" then check("Ápice da Fúria: dois golpes", hits == 2, hits) else check("Ápice da Muralha: escudo", me.shield == math.floor(me.maxHp * 0.25) and hits == 1, me.shield) end
		stop({ p })
	end
	local p = withFocus(98, { root = "b", A = "b" })
	local b = begin({ p }, { kind = "boss", bossId = "boss1", level = 5 })
	b.byUser[p.UserId].overdrive = 100
	act(p, "Overdrive")
	local _, ev = p.fx("overdrive")
	check("Sync 98 sem escolher o Ápice: Overdrive básico", ev.name == nil)
	stop({ p })
end
-- ===== Mira com óleo =====
do
	local function shot(oils)
		local p = who({ level = 5 })
		p.slot.campfire.oils = oils
		local b = begin({ p }, { kind = "boss", bossId = "boss1", level = 5 })
		act(p, "Aim")
		local _, ev = p.fx("damage")
		local out = { dmg = ev.amount, adv = ev.advantage, po = b.enemy.maxPosture - b.enemy.posture, weak = p.slot.album.weakness.forjao, st = b.enemy.status.element }
		stop({ p })
		return out
	end
	local none, water, wind, both = shot({}), shot({ Water = 3 }), shot({ Wind = 3 }), shot({ Wind = 3, Water = 3 })
	check("óleo certo: vantagem", water.adv == true and water.dmg > none.dmg * 1.2, water.dmg .. " x " .. none.dmg)
	check("óleo certo: muito mais Postura", water.po >= none.po * 2, water.po .. " x " .. none.po)
	check("óleo certo: Álbum aprende a fraqueza", water.weak == true and none.weak ~= true)
	check("óleo fraco: menos dano", wind.dmg < none.dmg, wind.dmg)
	check("dois óleos: sai o certo", both.st == "Water", both.st)
	check("sem óleo: Marcado", none.st == "Mark")
end
-- ===== regra do dia =====
do
	local Rules = G.W.req(G.W.node("ReplicatedStorage", "ReplicatedStorage", nil).Shared.Logic.DailyRules)
	local function run(id, f)
		local p = who({ level = 10 })
		p.slot.campfire.flask = 2
		local b = begin({ p }, { kind = "boss", bossId = "boss1", level = 10, daily = true, rule = Rules.byId(id), comboSeed = 7 })
		check("regra " .. id .. ": a tela sabe", p.state.rule == id)
		f(p, b, b.byUser[p.UserId])
		stop({ p })
	end
	run("semfrasco", function(p, b, me)
		me.hp = 50 act(p, "Flask")
		check("sem Frasco: não cura", me.hp == 50 and p.state.you.flask == 0)
		b.enemy.hp = 1 act(p, "Basic")
		check("sem Frasco: o Frasco da bolsa continua cheio", p.over ~= nil and p.slot.campfire.flask == 2, p.slot.campfire.flask)
	end)
	run("casca", function(_, b) check("casca: escudo de 25%", math.abs(b.enemy.shield / b.enemy.maxHp - 0.25) < 0.01) end)
	run("reflexo", function(p, b, me)
		local ap = me.ap act(p, "Basic") check("reflexo: atacar não dá AP", me.ap == ap, me.ap - ap)
		local n0 = me.ap W.run(function() return p.seed ~= nil end, 5) local hits = #p.seed.hits
		defend(p, "Parry") check("reflexo: cada Parry dá 2", me.ap == math.min(9, n0 + hits * 2 + 1), me.ap .. " de " .. n0 .. " com " .. hits)
	end)
	run("compasso", function(p) act(p, "Wait") W.run(function() return p.seed ~= nil end, 5) check("compasso: um golpe a mais", #p.seed.hits >= 3, #p.seed.hits) end)
	local function seq()
		local out = {}
		run("furia", function(p, b, me)
			for _ = 1, 4 do me.hp = me.maxHp act(p, "Wait") W.run(function() return p.seed ~= nil end, 5) table.insert(out, #p.seed.hits .. ":" .. p.seed.hits[#p.seed.hits].ImpactMs) defend(p, "Dodge") untilPlayer(p, b.turn + 1) end
		end)
		return table.concat(out, " ")
	end
	local s1, s2 = seq(), seq()
	check("mesmos combos para todos no mesmo dia", s1 == s2, s1 .. " | " .. s2)
end
-- ===== Domínio: a carta da frente muda a arena =====
do
	local D, std = G.B.Domain, G.B.Defense.Presets.Standard
	local boss = { kind = "boss", bossId = "boss1", level = 5 }
	G.B.Defense.First.Ms = 0 -- aqui se mede o Domínio: sem a folga de quem está começando
	local function open(species, level) local a = who({ level = level or 8, deck = { species, "gotinha" } }) return a, begin({ a }, boss) end
	-- dá um turno inteiro: age, defende (ou não) e volta a vez
	local function turn(a, b, action, how) local t = b.turn a.seed = nil act(a, action) defend(a, how) untilPlayer(a, t + 1) end
	local function hits(a, from) local list = {} for i = from, #a.log do local e = a.log[i] if e.n == "CombatJuiceFeedback" and e.d.type == "damage" and e.d.target == a.UserId then table.insert(list, e.d.amount) end end return list end
	do
		local a, b = open("brasinha", 3)
		local ap = a.state.you.ap
		check("Domínio: trancado no nível 3", a.state.you.domain == false)
		act(a, "Domain")
		check("Domínio: pedido antes da hora não gasta nada", b.domain == nil and b.byUser[a.UserId].ap == ap and b.phase == "player")
		stop({ a })
	end
	do -- cada fase mostra a novidade uma vez, machucando metade, antes de cobrar
		local a = who({ level = 8 })
		local b = begin({ a }, { kind = "boss", bossId = "boss2", level = 9 })
		local me, e = b.byUser[a.UserId], b.enemy
		local function took() -- apanha do ataque inteiro; devolve quantos golpes e quanto doeu cada um
			me.hp, me.shield, a.seed = me.maxHp, 0, nil
			local from, t = #a.log + 1, b.turn
			act(a, "Wait") W.run(function() return a.seed ~= nil end, 10)
			local n = #a.seed.hits
			defend(a, nil) untilPlayer(a, t + 1)
			return n, hits(a, from)[1]
		end
		for st, ph in e.def.phases do
			if st > 1 then e.hp = math.floor(e.maxHp * ph.below) end
			local n1, d1 = took() local n2, d2 = took()
			check(("mostra da fase %d: combo curto, com meio dano"):format(st), n1 == #ph.first and math.abs(d1 / d2 - G.B.Combat.FirstLook) < 0.02, ("%d golpes de %s, depois %d de %s"):format(n1, tostring(d1), n2, tostring(d2)))
			check(("mostra da fase %d: uma vez só"):format(st), n2 > #ph.first, n2)
		end
		stop({ a })
	end
	do -- o Chefe muda de fase: a cena só passa com a rodada fechada, uma vez por fase, e o golpe dele espera
		local a, a2 = who({ level = 8, deck = { "brasinha" } }), who({ level = 8, deck = { "gotinha" } })
		local b = begin({ a, a2 }, { kind = "boss", bossId = "boss1", level = 5 })
		local e = b.enemy
		check("fase: começa na 1 e sem cena", (a.state.enemy.stage or 1) == 1 and a.fx("stage") == 0)
		e.hp = math.floor(e.maxHp * 0.66) + 1
		act(a, "Basic")
		check("fase: enquanto o amigo escolhe, não tem cena", a.state.enemy.stage == 2 and a.fx("stage") == 0 and b.phase == "player")
		local at = W.clock
		act(a2, "Basic")
		local n, ev = a.fx("stage")
		check("fase: rodada fechada, a cena passa para os dois", n == 1 and ev.n == 2 and a2.fx("stage") == 1 and b.phase == "player")
		at = W.clock
		W.run(function() return b.phase == "enemy" end, 10)
		local want = ev.after + G.B.Combat.StageScene
		check("fase: o golpe espera a cena", b.phase == "enemy" and math.abs(W.clock - at - want) < 0.15, W.clock - at)
		-- o contra-ataque vira a fase 3: a cena abre o turno, e ninguém perde tempo de escolher
		e.hp = math.floor(e.maxHp * 0.33) + 1
		defendAll({ { a, "Parry" }, { a2, "Parry" } }) untilPlayer(a, 2)
		n, ev = a.fx("stage")
		if e.hp / e.maxHp <= 0.33 then
			check("fase: virou no contra-ataque, a cena abre o turno com tempo a mais", n == 2 and ev.n == 3 and a.state.timeLeft > G.B.Coop.ChooseSeconds, a.state.timeLeft)
		else check("fase: o contra-ataque devia ter passado da marca", false, e.hp / e.maxHp) end
		act(a, "Basic") act(a2, "Basic")
		check("fase: não repete a cena", a.fx("stage") == 2)
		stop({ a, a2 })
	end
	do
		local a, b = open("brasinha")
		check("Domínio: liberado no nível 4 ou mais", a.state.you.domain == true and a.state.domain == nil)
		local me, hp = b.byUser[a.UserId], b.enemy.hp
		me.ap = D.AP - 1 act(a, "Domain")
		check("Domínio: sem AP não abre", b.domain == nil and b.phase == "player")
		me.ap = D.AP + 1 a.seed = nil act(a, "Domain")
		local n, ev = a.fx("domain")
		check("Domínio: gasta o preço e bate", me.ap == 1 and b.enemy.hp < hp, me.ap)
		check("Domínio: o golpe dele espera a arena mudar", b.phase == "player" and me.mainDone == true)
		local at = W.clock
		W.run(function() return b.phase == "enemy" end, 10)
		check("Domínio: depois da cena, o turno passa", b.phase == "enemy" and math.abs(W.clock - at - D.Scene) < 0.15, W.clock - at)
		check("Domínio: a tela recebe carta, elemento e turnos", n == 1 and ev.element == "Fire" and ev.species == "brasinha" and a.state.domain.element == "Fire" and a.state.domain.turns == D.Turns)
		defend(a, "Dodge") untilPlayer(a, 2)
		check("Domínio: a rodada em que abriu não conta", a.state.domain.turns == D.Turns, a.state.domain.turns)
		me.ap = 9 act(a, "Domain")
		check("Domínio: o mesmo de pé não gasta à toa", me.ap == 9 and b.phase == "player")
		local seen = {}
		for _ = 1, D.Turns do turn(a, b, "Basic", "Dodge") table.insert(seen, if a.state.domain then a.state.domain.turns else 0) end
		check("Domínio: conta 2, 1 e fecha", table.concat(seen, ",") == "2,1,0", table.concat(seen, ","))
		check("Domínio: avisa que fechou", (a.fx("domainEnd")) == 1)
		-- o mesmo golpe, com e sem a Forja
		me.streak = 0 local h0 = b.enemy.hp act(a, "Basic") local plain = h0 - b.enemy.hp
		defend(a, "Dodge") untilPlayer(a, b.turn + 1)
		b.domain = { element = "Fire", turns = 2 } me.streak = 0 h0 = b.enemy.hp act(a, "Basic") local hot = h0 - b.enemy.hp
		check("Domínio do Fogo: golpe 20% mais forte", math.abs(hot / plain - D.Fire) < 0.02, hot / plain)
		stop({ a })
	end
	do
		local a, b = open("cascalho")
		b.domain = { element = "Earth", turns = 9 } b.enemy.hit = 60 b.byUser[a.UserId].hp = 9999
		local at = #a.log + 1 turn(a, b, "Wait", nil) local with = hits(a, at)[1]
		b.domain = nil b.byUser[a.UserId].hp = 9999
		at = #a.log + 1 turn(a, b, "Wait", nil) local without = hits(a, at)[1]
		check("Domínio da Terra: golpe 30% mais fraco", with and without and math.abs(with / without - D.Earth) < 0.04, tostring(with) .. " / " .. tostring(without))
		stop({ a })
	end
	do
		local a, b = open("gotinha")
		local me = b.byUser[a.UserId]
		b.domain = { element = "Water", turns = 9 } me.hp = math.floor(me.maxHp * 0.5)
		local before = me.hp turn(a, b, "Wait", "Dodge")
		check("Domínio da Água: devolve vida no começo do turno", me.hp - before == math.floor(me.maxHp * D.Water), me.hp - before)
		-- outra carta na frente troca a arena
		me.ap = 9 act(a, "Domain")
		check("Domínio: o mesmo com mais de um turno não reabre", b.domain.turns > 1 and me.ap == 9)
		stop({ a })
	end
	do
		local a, b = open("pluma")
		b.domain = { element = "Wind", turns = 9 }
		a.seed = nil act(a, "Wait") W.run(function() return a.seed ~= nil end, 20)
		check("Domínio do Vento: a janela maior vai para a tela", a.seed.windows.ParryWindowMs == std.ParryWindowMs + D.Wind and a.seed.windows.DodgeWindowMs == std.DodgeWindowMs + D.Wind)
		-- aperta fora da janela comum e dentro da nova: o servidor aceita
		local s, pr = a.seed, {} a.seed = nil
		for _, h in s.hits do table.insert(pr, { AtMs = h.ImpactMs - std.ParryWindowMs - math.floor(D.Wind / 2), Action = "Parry" }) end
		local last = s.hits[#s.hits].ImpactMs W.clock += (last + 30) / 1000
		H.CombatDefenseReport(a, { nonce = s.nonce, turn = s.turn, battleId = s.battleId, presses = pr })
		untilPlayer(a, 2)
		local r for _, e in a.log do if e.n == "CombatDefenseResult" then r = e.d.results end end
		local all = r ~= nil for _, x in r or {} do if x ~= "Parry" then all = false end end
		check("Domínio do Vento: o Parry um pouco antes vale", all, r and table.concat(r, ","))
		stop({ a })
	end
	do
		local a, b = open("zunido")
		b.domain = { element = "Lightning", turns = 9 }
		a.seed = nil act(a, "Wait") W.run(function() return a.seed ~= nil end, 20)
		local count, hp = #a.seed.hits, b.enemy.hp
		defend(a, "Dodge") untilPlayer(a, 2)
		local n, ev = a.fx("bolt")
		check("Domínio do Raio: um raio por golpe defendido", n == 1 and ev.n == count and b.enemy.hp < hp, tostring(ev and ev.n) .. " de " .. count)
		turn(a, b, "Wait", nil)
		check("Domínio do Raio: golpe levado não chama raio", (a.fx("bolt")) == 1)
		stop({ a })
	end
	do
		local a, c = who({ level = 8, deck = { "brasinha" } }), who({ level = 8, deck = { "gotinha" } })
		local b = begin({ a, c }, boss)
		b.byUser[a.UserId].ap = 9 b.byUser[c.UserId].ap = 9
		act(a, "Domain")
		check("Domínio em grupo: todos veem", c.state.domain ~= nil and c.state.domain.element == "Fire" and b.phase == "player")
		act(c, "Domain")
		check("Domínio em grupo: o novo apaga o antigo", b.domain.element == "Water" and b.domain.turns == D.Turns)
		stop({ a, c })
	end
end

-- ===== prêmio, bolsa e eventos =====
do
	local seen = {}
	Bus.on("CombatEnded", function(pl, _, res, rank) table.insert(seen, { pl = pl, res = res, rank = rank }) end)
	local ups = {}
	Bus.on("LevelUp", function(pl, lv, n) table.insert(ups, { pl = pl, lv = lv, n = n }) end)
	local p = who({ level = 1, relics = { "perola" } })
	local function win(spec) local b = begin({ p }, spec) b.enemy.hp = 1 act(p, "Basic") W.run(function() return p.over ~= nil end, 10) return p.over end
	local function lose(spec) local b = begin({ p }, spec) b.byUser[p.UserId].hp = 1 act(p, "Wait") defend(p, nil) W.run(function() return p.over ~= nil end, 30) return p.over end
	local mob = { kind = "mob", species = "gotinha", level = 2 }
	local r = win(mob).rewards
	check("material fixo do elemento", r.materials.element == "Water" and r.materials.n == 1 and p.slot.pouch.Water == 1)
	check("evento de fim com posição do Rank", seen[#seen].res == "Victory" and type(seen[#seen].rank) == "number")
	check("vitória conta para a relíquia", p.slot.trainer.relicUse.perola == 1)
	p.slot.trainer.xp = G.CM.xpForLevel(1) - 1
	p.slot.trainer.level = 1
	win(mob)
	check("subir de nível avisa", #ups >= 1 and ups[#ups].lv == 2)
	p.slot.pouch = { Water = 4, Fire = 1 }
	local d = lose(mob)
	check("derrota põe a bolsa em risco", p.slot.pouchRisk == true and d.rewards.pouchRisk == 5, d.rewards.pouchRisk)
	check("derrota não gasta a bolsa na hora", p.slot.pouch.Water == 4)
	r = win(mob).rewards
	check("vencer a revanche salva a bolsa", p.slot.pouchRisk == false and r.pouchSafe == true and p.slot.pouch.Water == 5, p.slot.pouch.Water)
	lose(mob)
	begin({ p }, { kind = "mob", species = "brasinha", level = 2 })
	local lost for _, e in p.log do if e.n == "TrainerNotice" and e.d.key == "pouchlost" then lost = e.d.extra end end
	check("outra luta: metade da bolsa ficou para trás", lost == 4 and p.slot.pouch.Water == 2 and p.slot.pouch.Fire == nil and p.slot.pouchRisk == false, tostring(lost) .. " " .. tostring(p.slot.pouch.Water))
	stop({ p })
	-- Tentar de novo no Chefe: a bolsa espera
	p.slot.pouch = { Wind = 2 }
	lose({ kind = "boss", bossId = "boss1", level = 5, retry = true })
	check("Chefe: oferece a revanche", p.over.retry == true)
	begin({ p }, { kind = "boss", bossId = "boss1", level = 5, retry = true })
	check("revanche: a bolsa continua lá", p.slot.pouch.Wind == 2 and p.slot.pouchRisk == true)
	stop({ p })
	p.slot.pouchRisk = false
	-- aula de novo: nada
	local g0, m0 = p.slot.gold, p.slot.stats.wins
	-- aula: dois inimigos; o primeiro espera a pessoa se defender uma vez
	local lb = begin({ p }, { kind = "mob", species = "pluma", level = 1, lesson = true })
	check("aula: começa com o 1º inimigo", p.state.wave == 1 and p.state.enemy.species == G.B.Lesson.First)
	lb.enemy.hp = 1 act(p, "Basic")
	check("aula: ele não cai antes da 1ª defesa", p.over == nil and lb.enemy.hp == 1 and lb.wave == 1, lb.enemy.hp)
	W.run(function() return p.seed ~= nil end, 5)
	check("aula: um golpe por vez", #p.seed.hits == 1, #p.seed.hits)
	defend(p, "Dodge") untilPlayer(p, 2)
	act(p, "Basic")
	W.run(function() return p.state.wave == 2 and p.state.phase == "player" end, 10)
	check("aula: entra o 2º, com a vida cheia", p.state.wave == 2 and p.state.enemy.species == G.B.Lesson.Second and p.state.enemy.hp == p.state.enemy.maxHp, p.state.enemy.species)
	check("aula: a tela soube da troca", p.fx("foeDown") == 1 and p.fx("nextFoe") == 1)
	lb.enemy.hp = 1 lb.enemy.broken = true
	local seals = p.slot.seals
	act(p, "Seal")
	W.run(function() return p.over ~= nil end, 10)
	local lr = p.over
	check("aula de novo: o Selo é de treino", lr.win == true and p.slot.seals == seals and lr.rewards.captured == nil, seals .. " " .. p.slot.seals)
	check("aula de novo: sem prêmio nenhum", lr.lesson == true and p.slot.gold == g0 and p.slot.stats.wins == m0 and lr.rewards.xp == 0 and p.slot.pouch.Water == nil)
	-- Memória do Dia perdida não põe nada em risco
	lose({ kind = "boss", bossId = "boss1", level = 8, daily = true })
	check("Memória do Dia: sem risco", p.slot.pouchRisk == false and p.slot.pouch.Wind == 2)
	-- 15 vitórias ensinam a passiva, e a carta que a carrega liga o efeito
	p.slot.trainer.relicUse.perola = 14
	r = win(mob).rewards
	check("15ª vitória: aprendeu", r.learned == "perola", r.learned)
	p.slot.trainer.relics = {}
	for _, c in p.slot.cards do c.relic = "perola" end
	local b = begin({ p }, mob)
	check("passiva presa na carta vale na luta", b.byUser[p.UserId].sources.perola == true)
	stop({ p })
	-- prêmio raro: na conta certa e nunca com captura
	local n, cards, relics = 4000, 0, 0
	local q = who({ level = 5 })
	local tier = G.B.Drops
	for _ = 1, n do
		q.slot.cards = {} q.slot.deck = {} q.slot.vanguard = nil
		local c = G.Data.newCard("brasinha", { sync = 75 }) G.Data.addCard(q, c)
		q.slot.flags = {}
		local bb = begin({ q }, { kind = "mob", species = "gotinha", level = 1, elite = "Swift" })
		bb.enemy.hp = 1 act(q, "Basic")
		local w = q.over.rewards.rare
		if w and w.kind == "card" then cards += 1 elseif w then relics += 1 end
	end
	check("prêmio raro da Elite na conta certa", math.abs(cards / n - tier.elite.card) < 0.018 and math.abs(relics / n - tier.elite.relic * (1 - tier.elite.card)) < 0.016, cards / n .. " " .. relics / n)
end
-- ===== grupo: Último Fôlego, entrar, assistir, sair =====
do
	local a, b2, c = who({ level = 8 }), who({ level = 8 }), who({ level = 8 })
	local b = begin({ a, b2, c }, { kind = "boss", bossId = "boss1", level = 5 })
	local A, Bp, Cc = b.byUser[a.UserId], b.byUser[b2.UserId], b.byUser[c.UserId]
	Cc.hp = 1 A.ap, Bp.ap = 5, 2
	act(a, "Wait") act(b2, "Wait") act(c, "Wait")
	defendAll({ { a, "Dodge" }, { b2, "Dodge" }, { c } })
	W.run(function() return a.state.turn == 2 and a.state.phase == "player" end, 30)
	check("caiu", Cc.downed == true)
	c.qte = nil
	W.run(function() return c.qte ~= nil end, 3)
	check("quem caiu recebe o toque", c.qte ~= nil and c.qte.lastBreath == true)
	A.ap, Bp.ap = 5, 2
	answerQTE(c, true)
	check("Último Fôlego: +1 AP a quem tem menos", Bp.ap == 3 and A.ap == 5, A.ap .. " " .. Bp.ap)
	check("Último Fôlego: um por rodada", c.qte == nil and Cc.breath == nil)
	C.leave(a)
	check("quem sai fica anotado", a.slot.activeBattle.status == "PlayerLeft")
	stop({ b2, c })
	-- entrar
	local d, e = who({ level = 8 }), who({ level = 8 })
	b = begin({ d }, { kind = "boss", bossId = "boss1", level = 5 })
	check("dá para entrar na 1ª rodada", C.canJoin(b) == true)
	act(d, "Wait")
	W.run(function() return d.seed ~= nil end, 5)
	check("entrou no meio do golpe", C.join(e, b) == true)
	local E = b.byUser[e.UserId]
	defend(d, "Dodge")
	W.run(function() return e.state and e.state.turn == 2 end, 20)
	check("o golpe que já vinha não pega quem chegou", E.hp == E.maxHp, E.hp .. "/" .. E.maxHp)
	check("depois da 1ª rodada não entra mais", C.canJoin(b) == false)
	-- assistir
	local f = who({ level = 1 })
	check("assistir", C.watch(f, b) == true and f.state ~= nil and f.state.me == d.UserId)
	act(d, "Basic") act(e, "Basic")
	W.run(function() return f.seed ~= nil end, 10)
	check("quem assiste vê o golpe, sem poder responder", f.seed ~= nil and f.seed.nonce == "" and f.seed.canTrap == false)
	local before = #f.log
	H.CombatAction(f, { action = "Basic", battleId = b.id })
	check("quem assiste não age", b.byUser[f.UserId] == nil and #f.log == before)
	C.leave(d)
	defend(e, "Dodge") untilPlayer(e, 3)
	check("saiu quem começou: a vista passa para o amigo", f.state.me == e.UserId, f.state.me)
	b.enemy.hp = 1 act(e, "Basic")
	check("fim da luta avisa quem assiste", f.over ~= nil and f.over.watch == true and C.watched(f) == nil)
	check("prêmio de quem entrou depois", e.over.rewards.eligible == true)
end
-- ===== quem está começando (Defense.First) =====
do
	local F, std, help = G.B.Defense.First, G.B.Defense.Presets.Standard, G.B.Defense.Presets.Assisted
	F.Ms = 120
	local function win(wins, assisted)
		local a = who({ level = 1, deck = { "brasinha" } })
		a.slot.stats.wins, a.account.settings.assisted = wins, assisted == true
		C.begin({ a }, { kind = "mob", species = "pluma", level = 1 })
		W.run(function() return a.state ~= nil and a.state.phase == "player" end, 20)
		a.seed = nil act(a, "Wait") W.run(function() return a.seed ~= nil end, 20)
		local w = a.seed.windows
		C.leave(a)
		return w
	end
	local w = win(0) check("1ª luta da vida: a folga inteira no Parry e na Esquiva", w.ParryWindowMs == std.ParryWindowMs + F.Ms and w.DodgeWindowMs == std.DodgeWindowMs + F.Ms and w.TriesPerHit == std.TriesPerHit)
	w = win(F.Wins // 2) check("no meio do caminho, metade", w.ParryWindowMs == std.ParryWindowMs + F.Ms // 2)
	w = win(F.Wins) check("na vitória " .. F.Wins .. " acabou", w.ParryWindowMs == std.ParryWindowMs)
	w = win(5000) check("e nunca fica menor que a comum", w.ParryWindowMs == std.ParryWindowMs)
	w = win(0, true) check("com o tempo assistido não soma", w.ParryWindowMs == help.ParryWindowMs)
end
for _, m in bad do print("FALHOU  " .. m) end
print(("regras da luta: %d ok, %d falhas"):format(ok, #bad))
if #bad > 0 then process.exit(1) end
