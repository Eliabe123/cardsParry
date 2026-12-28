--!nocheck
-- Obra G3: os Procurados. Os textos e números (Configs/Wanted) e a regra de cada cartaz (Core/Twists) numa luta de verdade (CombatService).
-- uso: lune run G3_procurados
local L = require("./luta")
local W = require("./mundo")
local process = require("@lune/process")
local ROOT = process.env.SIM or ".."
local G = L.new(ROOT)
local C, H, B = G.C, G.handlers, G.B
local top = function(n) return G.W.node(n, n, nil) end
local Wanted = G.W.req(top("ReplicatedStorage").Shared.Configs.Wanted)
local Twists = G.W.req(top("ServerScriptService").Server.Core.Twists)
local Pattern = G.W.req(top("ReplicatedStorage").Shared.Logic.Pattern)
local N = Wanted.Num
local fails, checks = 0, 0
local function check(name, ok, info) checks += 1 if not ok then fails += 1 print("FALHOU  " .. name .. "  |  " .. tostring(info)) end end
local function near(a, b, tol) return math.abs(a - b) <= (tol or 0.02) end

-- ===== 1. os dados =====
check("oito cartazes, na ordem das chamas", #Wanted.Order == 8 and (function() local f = 0 for _, id in Wanted.Order do local w = Wanted.Posters[id] if w.flame < f then return false end f = w.flame end return f == 3 end)())
local titles = {}
for _, id in Wanted.Order do
	local w = Wanted.Posters[id]
	for _, f in { "name", "crime", "rule", "where" } do for _, lang in { "pt", "en" } do
		local max = ({ name = 24, crime = 64, rule = 64, where = 56 })[f]
		check(("%s.%s.%s cabe"):format(id, f, lang), type(w[f][lang]) == "string" and #w[f][lang] > 0 and utf8.len(w[f][lang]) <= max, utf8.len(w[f][lang]))
	end end
	check(id .. ": espécie, prêmio, título, números e regra", G.Cards.Species[w.species] ~= nil and w.prize.gold > 0 and w.prize.seals > 0 and not titles[w.title] and N[id] ~= nil and Twists.Rules[id] ~= nil and w.level <= w.top)
	check(id .. ": a noite só no escuro", (w.night == true) == (id == "escuro"))
	titles[w.title] = true
end
check("a frase diz os números de verdade", Wanted.Posters.gemeas.rule.pt:find(tostring(N.gemeas.rise)) and Wanted.Posters.atrasado.rule.pt:find(tostring(N.atrasado.turns)) and Wanted.Posters.atrasado.rule.en:find(tostring(N.atrasado.turns)))

-- ===== a luta tocada à mão =====
-- o.id = cartaz; o.n = pessoas; o.def(golpe, retrato do golpe, turno, i) ou "Parry"/"Dodge"; o.act(turno, s, b, i) = lista de ações; o.stop = turno em que para
local function play(o)
	W.reset()
	math.randomseed(o.seed or 11)
	local t = { ev = {}, snaps = {}, seeds = {}, pls = {}, overs = {} }
	for i = 1, o.n or 1 do
		local pl = G.player({ level = o.level or 8, deck = o.deck or { "raiz", "bolha" }, sync = 75, talents = {}, oil = o.oil })
		pl.slot.keep.have, pl.slot.keep.picks = table.clone(o.keeps or {}), 1
		t.pls[i] = pl
		local acted = 0
		pl.hear = function(n, d)
			if n == "CombatJuiceFeedback" then
				if i == 1 then d._turn = t.b and t.b.turn table.insert(t.ev, d) end
			elseif n == "CombatEnded" then t.overs[i] = d if i == 1 then t.ended = d end
			elseif n == "CombatStarted" then t.info = d
			elseif n == "CombatStateUpdated" then
				if i == 1 then table.insert(t.snaps, d) t.snap = d end
				if d.phase == "player" and not d.you.mainDone and not d.you.downed and acted ~= d.turn and not (o.stop and d.turn >= o.stop) then
					acted = d.turn
					if o.onTurn and i == 1 then o.onTurn(d, t.b, t.b.byUser[pl.UserId]) end
					W.delay(0.45 + i * 0.05, function()
						if t.ended then return end
						for k, a in (o.act and o.act(d.turn, d, t.b, i)) or { { action = "Basic" } } do W.delay((k - 1) * 0.2, function() a.battleId = d.id H.CombatAction(pl, a) end) end
					end)
				end
			elseif n == "CombatQTESeed" then W.delay(d.targetMs / 1000 + 0.03, function() if not t.ended then H.CombatQTEReport(pl, { nonce = d.nonce, atMs = d.targetMs }) end end)
			elseif n == "CombatEnemyPatternSeed" and d.nonce ~= "" then
				if i == 1 then d._t = W.clock table.insert(t.seeds, d) end
				local pr, last = {}, 0
				for _, h in d.hits do
					last = h.ImpactMs
					local a = if type(o.def) == "function" then o.def(h, d, d.turn, i) else o.def
					if a then table.insert(pr, { AtMs = h.ImpactMs - (if a == "Dodge" then 150 else 60), Action = a }) end
				end
				W.delay((last + 60) / 1000, function() if not t.ended then H.CombatDefenseReport(pl, { nonce = d.nonce, turn = d.turn, battleId = d.battleId, presses = pr }) end end)
			end
		end
	end
	local w = o.id and Wanted.Posters[o.id]
	local spec = o.spec or { kind = "mob", species = if w then w.species else "geodo", level = o.foeLevel or 7 }
	spec.twist = o.id
	t.b = C.begin(t.pls, spec)
	t.e0 = { hp = t.b.enemy.maxHp, hit = t.b.enemy.hit }
	if o.setup then o.setup(t.b, t.b.participants[1]) end
	t.r = W.run(function() return t.ended ~= nil or (o.stop and t.b.turn >= o.stop and t.b.phase == "player") end, o.secs or 1500)
	t.p = t.b.participants[1]
	function t.tw(what) local out = {} for _, e in t.ev do if e.type == "twist" and e.what == what then table.insert(out, e) end end return out end
	function t.fx(ty) local out = {} for _, e in t.ev do if e.type == ty then table.insert(out, e) end end return out end
	function t.hits(kind) local out = {} for _, e in t.ev do if e.type == "damage" and e.target == "enemy" and (not kind or e.kind == kind) and e.amount > 0 then table.insert(out, e) end end return out end
	function t.hurt() local out = {} for _, e in t.ev do if e.type == "damage" and e.target == t.pls[1].UserId then table.insert(out, e) end end return out end
	-- o primeiro retrato da vez da pessoa naquele turno
	function t.at(turn) for _, s in t.snaps do if s.turn == turn and s.phase == "player" then return s end end return nil end
	function t.close() for _, pl in t.pls do if C.battleOf(pl) then C.leave(pl) end end W.run(function() return t.b.done end, 5) end
	return t
end
local function big(b) local e = b.enemy e.maxHp, e.hp, e.maxPosture, e.posture = 900000, 900000, 90000, 90000 end
local function tough(b) for _, p in b.participants do p.maxHp, p.hp = 900000, 900000 for _, c in p.deck do c.maxHp, c.hp = 900000, 900000 end end end
local function both(b) big(b) tough(b) end
local plain = play({ stop = 1, spec = { kind = "mob", species = "geodo", level = 7 } }) plain.close()

-- ===== 2. o que vale para todos =====
for _, id in Wanted.Order do
	local w = Wanted.Posters[id]
	local r = play({ id = id, stop = 2, setup = both, act = function(turn) return { { action = "Seal" }, { action = "Basic" } } end })
	local seals = r.pls[1].slot.seals
	check(id .. ": vida e golpe do cartaz", near(r.e0.hp / plain.e0.hp, N[id].hp) and near(r.e0.hit / plain.e0.hit, N[id].hit), r.e0.hp / plain.e0.hp)
	check(id .. ": nome do cartaz na luta", r.info.enemy.name.pt == w.name.pt and r.snap.enemy.name.pt == w.name.pt)
	check(id .. ": o retrato e o começo dizem qual é", r.snap.twist and r.snap.twist.id == id and r.info.twist and r.info.twist.id == id)
	check(id .. ": Selo fechado, e o motivo volta para quem tentou", r.snap.sealOk == false and seals == B.Capture.StartingSeals and #r.fx("sealNo") == 1 and r.fx("sealNo")[1].why == "wanted" and r.fx("sealNo")[1].userId == r.pls[1].UserId and #r.fx("seal") == 0, seals)
	check(id .. ": o Selo recusado não gasta a vez", #r.hits("basic") >= 1)
	r.close()
	-- com Sequência alta ela não fica mais brava; no susto ela não ataca primeiro
	local s = play({ id = id, stop = 1, spec = { kind = "mob", species = w.species, level = 7, ambush = true }, setup = function(b) both(b) end })
	check(id .. ": sem emboscada", #s.seeds == 0 and s.b.turn == 1, #s.seeds) s.close()
	-- vencer paga como luta comum
	local v = play({ id = id, setup = function(b) for _, e in Twists.run("foes", b) or { b.enemy } do e.hp = 1 end end, def = "Parry" })
	check(id .. ": vencer é vitória, com prêmio", v.ended and v.ended.result == "Victory" and v.ended.win == true and v.ended.rewards.gold > 0 and v.ended.rewards.xp > 0, v.ended and v.ended.result)
	local d = play({ id = id, keeps = { "spark", "cat" }, setup = function(b, p) big(b) p.hp = 1 b.enemy.hit = 99999 for _, e in Twists.run("foes", b) or {} do e.hit = 99999 e.hp = 900000 end end })
	if id ~= "atrasado" then check(id .. ": perder é derrota", d.ended and d.ended.result == "Defeat" and #d.pls[1].slot.keep.have == 1, d.ended and d.ended.result) end
end
do
	local r = play({ id = "nada", stop = 2 })
	check("cartaz que não existe é luta comum", r.snap.twist == nil and r.snap.sealOk == true and r.e0.hp == plain.e0.hp) r.close()
	local s = play({ stop = 2 })
	check("luta comum não tem retrato de regra", s.snap.twist == nil and s.info.twist == nil) s.close()
	local hot = G.player({ level = 8, deck = { "raiz" } }) hot.slot.stats.streak = 20
	W.reset()
	local b = C.begin({ hot }, { kind = "mob", species = "brasinha", level = 7, twist = "brasao" })
	check("a Sequência não deixa o cartaz mais bravo", b.streak == 0 and near(b.enemy.hit / plain.e0.hit, N.brasao.hit), b.enemy.hit / plain.e0.hit) C.leave(hot)
end

-- ===== 3. Brasinha, o Terrível =====
do
	local fracs = { 0.61, 0.59, 0.26, 0.24 } -- a vida antes de cada golpe
	local r = play({ id = "brasao", stop = 5, setup = both, def = "Dodge", onTurn = function(s, b) b.enemy.hp = math.floor(b.enemy.maxHp * fracs[s.turn]) end })
	local f = r.tw("form")
	check("brasao: 2ª forma abaixo de 60%, 3ª abaixo de 25%, uma vez cada", #f == 2 and f[1].n == 2 and f[1]._turn == 2 and f[2].n == 3 and f[2]._turn == 4, #f)
	check("brasao: a forma vai no retrato", r.at(1).twist.form == 1 and r.at(3).twist.form == 2 and r.snap.twist.form == 3)
	check("brasao: tropeça, e a Postura quebra na hora", #r.fx("break") == 1 and r.fx("break")[1]._turn == 4 and #r.fx("enemyStunned") == 1 and r.snap.enemy.broken == true, #r.fx("break"))
	r.close()
	local function hurt(form) local x = play({ id = "brasao", stop = 2, setup = function(b) both(b) b.tw.form = form if form == 2 then b.enemy.hp = 500000 end end }) local a = x.hurt()[1].amount x.close() return a end
	check("brasao: na 2ª forma bate 1,15", near(hurt(2) / hurt(1), N.brasao.rage), hurt(2) / hurt(1))
	-- pulou direto da 1ª para a 3ª
	local j = play({ id = "brasao", stop = 2, setup = both, onTurn = function(_, b) b.enemy.hp = 9000 end })
	check("brasao: golpe enorme pula direto para a 3ª", #j.tw("form") == 1 and j.tw("form")[1].n == 3 and j.snap.enemy.broken) j.close()
	local k = play({ id = "brasao", setup = function(b) b.enemy.hp = 1 end })
	local last = k.tw("form")
	check("brasao: forma final é cair", k.ended.win and last[#last].n == 4)
	-- a pose segura a rodada
	local t0 = nil
	local w = play({ id = "brasao", stop = 2, setup = both, def = "Dodge", onTurn = function(_, b) t0 = W.clock b.enemy.hp = math.floor(b.enemy.maxHp * 0.5) end })
	check("brasao: o golpe dele espera a pose", w.seeds[1]._t - t0 >= N.brasao.scene and #w.tw("form") == 1) w.close()
end

-- ===== 4. Pinga e Ping =====
do
	local r = play({ id = "gemeas", stop = 5, setup = function(b) tough(b) end, def = "Dodge", onTurn = function(_, b) for _, e in b.tw.pair do e.maxHp, e.hp, e.maxPosture, e.posture = 900000, 900000, 90000, 90000 end end })
	local function on(turn) local t = r.at(turn).twist.twins return if t[1].on then 1 elseif t[2].on then 2 else 0 end
	check("gemeas: trocam a cada rodada", on(1) == 1 and on(2) == 2 and on(3) == 1 and on(4) == 2 and #r.tw("swap") == 4, on(1) .. on(2) .. on(3) .. on(4))
	check("gemeas: a vida das duas no retrato", (function() local t = r.at(3).twist.twins return #t == 2 and t[1].hp == 900000 and t[2].hp < 900000 and t[2].hp > 0 and t[1].rise == nil end)())
	r.close()
	-- derruba a primeira no turno 1; a outra tem vida de sobra
	local fell = play({ id = "gemeas", stop = 5, def = "Dodge", setup = function(b) tough(b) b.enemy.hp = 1 local z = b.tw.pair[2] z.maxHp, z.hp, z.maxPosture, z.posture = 900000, 900000, 90000, 90000 end })
	local function rise(turn) return fell.at(turn).twist.twins[1].rise end
	check("gemeas: caiu uma, a outra entra e a luta continua", not fell.ended and #fell.fx("foeDown") == 1 and #fell.fx("nextFoe") == 1 and fell.at(2).twist.twins[2].on == true and fell.at(2).phase == "player")
	check("gemeas: 2 rodadas contadas no retrato", rise(2) == 2 and rise(3) == 1 and rise(4) == nil, tostring(rise(2)) .. tostring(rise(3)) .. tostring(rise(4)))
	local up = fell.at(4).twist.twins[1]
	check("gemeas: levanta com metade da vida", #fell.tw("rise") == 1 and fell.tw("rise")[1].n == 1 and near(up.hp / up.maxHp, N.gemeas.back, 0.01), up.hp / up.maxHp)
	check("gemeas: quem está no chão não troca de lugar", #fell.tw("swap") == 1 and fell.tw("swap")[1]._turn == 5)
	fell.close()
	local two = play({ id = "gemeas", def = "Dodge", setup = function(b) tough(b) b.enemy.hp = 1 b.tw.pair[2].hp = 1 end })
	check("gemeas: as duas no chão é vitória", two.ended.win == true and two.b.turn == 2 and #two.tw("rise") == 0, two.b.turn)
	-- a segunda queda levanta com menos
	local z = play({ id = "gemeas", stop = 8, def = "Dodge", setup = function(b) tough(b) b.enemy.hp = 1 local y = b.tw.pair[2] y.maxHp, y.hp, y.maxPosture, y.posture = 900000, 900000, 90000, 90000 end, onTurn = function(s, b) if s.turn == 5 then b.tw.pair[1].hp = 1 end end })
	local rs = z.tw("rise")
	check("gemeas: na 2ª vez levanta com um quarto", #rs == 2 and near(z.at(8).twist.twins[1].hp / z.at(8).twist.twins[1].maxHp, N.gemeas.back ^ 2, 0.01), #rs) z.close()
	-- a Postura quebrada segura a troca
	local q = play({ id = "gemeas", stop = 3, def = "Dodge", setup = function(b) both(b) b.tw.pair[2].hp = 900000 b.enemy.posture = 1 end })
	check("gemeas: com a Postura quebrada ela fica", q.at(2).enemy.broken and q.at(2).twist.twins[1].on == true and q.at(3).twist.twins[1].on == false) q.close()
end

-- ===== 5. Pedraio Soneca =====
do
	local r = play({ id = "dorminhoco", stop = 10, setup = both, def = "Dodge" })
	local got, atk = "", {}
	for i = 1, 9 do local t = r.at(i).twist got ..= (if t.asleep then "z" else "A") .. t.left end
	check("dorminhoco: dorme 3, acorda 3, dorme 2, acorda", got == "z3z2z1A3A2A1z2z1A3", got)
	for _, s in r.seeds do atk[s.turn] = true end
	check("dorminhoco: dormindo não ataca", not atk[1] and not atk[2] and not atk[3] and atk[4] and atk[5] and atk[6] and not atk[7] and not atk[8] and atk[9], #r.seeds)
	check("dorminhoco: avisa quando acorda e quando dorme", #r.tw("wake") == 2 and r.tw("wake")[1]._turn == 4 and #r.tw("sleep") == 1 and #r.tw("snore") == 5, #r.tw("snore"))
	r.close()
	local q = play({ id = "dorminhoco", stop = 5, def = "Dodge", setup = function(b) both(b) b.enemy.posture = 1 end })
	check("dorminhoco: a Postura quebrada para o relógio dele", q.at(2).twist.left == 3 and q.at(4).twist.asleep and q.at(4).twist.left == 1, q.at(2).twist.left .. " " .. q.at(4).twist.left) q.close()
end

-- ===== 6. Zunido Atrasado =====
do
	local r = play({ id = "atrasado", n = 2, keeps = { "spark", "cat" }, oil = "Fire", setup = function(b) both(b) b.participants[2].hp = 1 b.participants[1].flask = 0 end, def = function(_, _, _, i) return if i == 1 then "Dodge" else nil end,
		onTurn = function(s, _, p) p.ap = 9 end, act = function(turn, _, _, i) return if turn == 1 and i == 1 then { { action = "Aim" }, { action = "Basic" } } else nil end })
	for _, pl in r.pls do pl.slot.stats.streak = pl.slot.stats.streak or 0 end
	local left = "" for i = 1, 6 do left ..= r.at(i).twist.left end
	check("atrasado: conta para baixo", left == "654321", left)
	check("atrasado: vai embora depois do 6º turno, sem atacar", r.ended and r.ended.result == "Escaped" and r.ended.win == false and r.b.turn == 6 and #r.tw("leave") == 1 and r.seeds[#r.seeds].turn == 5, r.ended and r.ended.result)
	local rw, sl = r.ended.rewards, r.pls[1].slot
	check("fugiu: sem prêmio e sem perder nada", not rw.gold and not rw.xp and not rw.keep and not rw.streakLost and not rw.pouchRisk and not rw.oilLeft and sl.gold == B.Economy.StartingGold and #sl.keep.have == 2 and sl.stats.wins == 0, rw.gold)
	check("fugiu: o Frasco volta ao que era", sl.campfire.flask == r.b.participants[1].flaskStart and sl.activeBattle == nil)
	check("fugiu: quem caiu levanta", #r.fx("down") == 1 and #r.fx("revive") == 1 and r.b.participants[2].downed == false and r.b.participants[2].hp >= 1, #r.fx("down"))
	check("fugiu: todos saem da luta", r.pls[1].attrs.InBattle == nil and r.pls[2].attrs.InBattle == nil and r.overs[2].result == "Escaped" and C.battleOf(r.pls[1]) == nil)
	-- a Sequência e a bolsa
	local pl = G.player({ level = 8, deck = { "raiz" } }) pl.slot.stats.streak = 4 pl.slot.pouch.Fire = 6
	W.reset() local over pl.hear = function(n, d) if n == "CombatEnded" then over = d elseif n == "CombatStateUpdated" and d.phase == "player" and not d.you.mainDone then W.delay(0.5, function() H.CombatAction(pl, { action = "Basic", battleId = d.id }) end) end end
	local b = C.begin({ pl }, { kind = "mob", species = "zunido", level = 7, twist = "atrasado" }) both(b)
	W.run(function() return over ~= nil end, 600)
	check("fugiu: a Sequência e a bolsa ficam", over and over.result == "Escaped" and pl.slot.stats.streak == 4 and pl.slot.pouch.Fire == 6 and not pl.slot.pouchRisk, pl.slot.stats.streak)
	local w = play({ id = "atrasado", setup = both, def = "Dodge", onTurn = function(s, b2) if s.turn == 6 then b2.enemy.hp = 1 end end })
	check("atrasado: cair no 6º turno ainda vale", w.ended.win == true, w.ended.result)
end

-- ===== 7. Fagulha Apaga-Luz =====
do
	local function run(def) return play({ id = "escuro", deck = { "cascalho", "bolha" }, stop = 4, setup = both, def = def }) end
	local r = run(function(_, _, turn) return if turn == 1 then "Parry" else "Dodge" end)
	check("escuro: começa apagada, o Parry acende, e apaga no fim da vez seguinte", r.at(1).twist.lit == false and r.at(2).twist.lit == true and r.at(3).twist.lit == false and #r.tw("lit") == 1 and #r.tw("dark") == 1)
	local h = r.hits("basic")
	check("escuro: 0,8 no escuro e 1,3 aceso", near(h[2].amount / h[1].amount, N.escuro.lit / N.escuro.dark, 0.03) and near(h[3].amount, h[1].amount, 1), h[2].amount / h[1].amount) r.close()
	local e = run("Dodge") check("escuro: Esquiva não acende", #e.tw("lit") == 0 and e.at(3).twist.lit == false) e.close()
	local base = play({ stop = 2, deck = { "cascalho", "bolha" }, setup = both, spec = { kind = "mob", species = "fagulha", level = 7 }, def = "Dodge" })
	check("escuro: o escuro tira mesmo 20%", near(h[1].amount / base.hits("basic")[1].amount, N.escuro.dark, 0.02), h[1].amount / base.hits("basic")[1].amount) base.close()
end

-- ===== 8. Pluma de Chumbo =====
do
	local r = play({ id = "chumbo", stop = 4, def = "Parry", setup = function(b) tough(b) b.enemy.maxHp, b.enemy.hp = 900000, 900000 end })
	local one, warn = true, math.huge
	for _, s in r.seeds do one = one and #s.hits == 1 warn = math.min(warn, s.hits[1].ImpactMs - s.hits[1].CueMs) end
	check("chumbo: um golpe só, com aviso bem mais longo", one and warn >= 650 * 1.8 and warn >= B.Defense.MinTelegraphMs, warn)
	check("chumbo: o aviso tem som próprio e o já! na mesma hora de sempre", (function() local c = Pattern.cues(r.seeds[1].hits) return c[1].name == "hold" and c[2].name == "go" and r.seeds[1].hits[1].ImpactMs - c[2].at == Pattern.GO_MS end)())
	check("chumbo: as janelas são as de sempre", r.seeds[1].windows.ParryWindowMs == B.Defense.Presets.Standard.ParryWindowMs + B.Defense.First.Ms, r.seeds[1].windows.ParryWindowMs) -- esta pessoa ainda não venceu nenhuma luta: tem a folga de quem começa
	check("chumbo: cada Parry tira metade da Postura, dois quebram", r.tw("crack")[1].amount == B.Enemies.CommonMob.Posture * N.chumbo.crack and #r.fx("break") == 1 and #r.tw("crack") == 2, #r.tw("crack")) r.close()
	local d = play({ id = "chumbo", stop = 3, def = "Dodge", setup = both }) check("chumbo: Esquiva não racha", #d.tw("crack") == 0 and #d.hurt() == 0) d.close()
end

-- ===== 9. Geodo Espelhado =====
do
	local r = play({ id = "espelho", stop = 4, deck = { "brasinha", "gotinha" }, setup = both, def = "Dodge", act = function(turn) return if turn == 2 then { { action = "Swap", idx = 2 } } else { { action = "Basic" } } end })
	check("espelho: vira o elemento do golpe que levou", r.at(1).twist.element == "Earth" and r.at(2).twist.element == "Fire" and r.at(2).enemy.element == "Fire" and r.snap.twist.element == "Water", r.snap.twist.element)
	check("espelho: a fraqueza de agora aparece sempre", r.at(2).enemy.weakKnown == true and r.at(2).enemy.weak == "Water" and r.at(1).enemy.weak ~= nil)
	local m = r.tw("mirror") check("espelho: avisa a troca", #m == 2 and m[1].element == "Fire" and m[2].element == "Water", #m)
	local h = r.hits("basic") check("espelho: o próximo elemento certo tem vantagem", h[2].advantage == true and h[2].element == "Water")
	check("espelho: não ensina a fraqueza errada ao Álbum", r.pls[1].slot.album.weakness.geodo == nil) r.close()
end

-- ===== 10. Você? =====
do
	local seen = {}
	local function copy(acts, o) o = o or {}
		local r = play({ id = "voce", stop = 2, deck = { "brasinha", "gotinha" }, setup = function(b, p) both(b) p.ap = 9 p.overdrive = o.od or 0 p.hp = 800000 if o.foe then b.enemy.hp = o.foe end end, act = function() return acts end })
		local s = r.seeds[1] local kinds = {} for _, h in s.hits do table.insert(kinds, h.Kind) end
		local before for _, x in r.snaps do if x.phase == "enemy" then before = x break end end
		r.close() return table.concat(kinds, " "), before.twist, r
	end
	local k, t = copy({ { action = "Basic" } })
	check("voce: ataque = 2 golpes", k == "Normal Normal" and t.copy == "basic", k)
	k, t = copy({ { action = "Tech", idx = 1 } })
	check("voce: técnica = 3, com um especial", k == "Normal Normal Special" and t.copy == "tech", k)
	k, t = copy({ { action = "Aim" }, { action = "Basic" } })
	check("voce: Mira = segura um golpe", k == "Normal Delayed" and t.copy == "aim", k)
	k, t = copy({ { action = "Overdrive" } }, { od = B.Combat.OverdriveMax })
	check("voce: Overdrive = 5 golpes", k == "Normal Normal Normal Normal Normal" and t.copy == "overdrive", k)
	local r
	k, t, r = copy({ { action = "Flask" }, { action = "Basic" } }, { foe = 300000 })
	check("voce: Frasco = cura 10% e bate 1", k == "Normal" and t.copy == "flask" and #r.tw("heal") == 1 and r.tw("heal")[1].amount == math.floor(900000 * N.voce.heal), k)
	check("voce: usa a cara e o elemento de quem luta", t.face == r.pls[1].UserId and t.element == "Fire" and r.info.enemy.species == "brasinha")
	local s = play({ id = "voce", stop = 3, deck = { "brasinha", "gotinha" }, setup = both, def = "Dodge", act = function(turn) return if turn == 1 then { { action = "Swap", idx = 2 } } else nil end })
	check("voce: trocou de carta, ela troca de elemento", s.at(2).twist.element == "Water") s.close()
	-- em grupo: quem agiu por último
	local g = play({ id = "voce", n = 2, stop = 2, setup = function(b) both(b) b.participants[2].ap = 9 end, def = "Dodge", act = function(_, _, _, i) return if i == 2 then { { action = "Tech", idx = 1 } } else nil end })
	check("voce em grupo: copia quem agiu por último", g.at(2).twist.face == g.pls[2].UserId and #g.seeds[1].hits == 3, #g.seeds[1].hits) g.close()
end

-- ===== 11. grupo =====
do
	local r = play({ id = "gemeas", n = 3, stop = 2, def = "Dodge" })
	check("grupo: a vida das duas cresce com o grupo", near(r.b.tw.pair[1].maxHp / (plain.e0.hp * N.gemeas.hp), 1 + 2 * B.Coop.HPPerExtraPlayer) and near(r.b.tw.pair[2].maxHp, r.b.tw.pair[1].maxHp, 0.1))
	C.leave(r.pls[3])
	check("grupo: saiu um, as duas encolhem", near(r.b.tw.pair[1].maxHp / (plain.e0.hp * N.gemeas.hp), 1 + B.Coop.HPPerExtraPlayer) and near(r.b.tw.pair[2].maxHp, r.b.tw.pair[1].maxHp, 1), r.b.tw.pair[2].maxHp) r.close()
	-- a gêmea e a pessoa caem no mesmo golpe (contra-ataque de um, queda do outro): ninguém fica preso
	local x = play({ id = "gemeas", keeps = { "spark" }, def = "Parry", setup = function(b) for _, e in b.tw.pair do e.hp = 900000 e.maxHp = 900000 end end, onTurn = function(_, b) W.delay(1.2, function() if b.phase == "enemy" then b.enemy.hp = 1 b.participants[1].hp = 0 b.participants[1].downed = true end end) end, secs = 200 })
	check("a gêmea cai com todos no chão: é derrota, sem prender", x.ended ~= nil and x.ended.result == "Defeat", x.r)
	local c = play({ id = "chumbo", n = 2, stop = 2, def = "Parry", setup = function(b) tough(b) b.enemy.maxHp, b.enemy.hp = 900000, 900000 end })
	check("grupo: chumbo racha por pessoa", #c.tw("crack") == 2 and c.tw("crack")[1].amount == B.Enemies.CommonMob.Posture * N.chumbo.crack, #c.tw("crack")) c.close()
end

-- ===== 12. gancho com erro não trava a luta =====
do
	local names = { "start", "turn", "acted", "hit", "parry", "over", "skip", "combo", "dealt", "taken", "down", "foes", "info" }
	local bad = 0
	for _, id in Wanted.Order do
		local kept = Twists.Rules[id]
		local broken = {}
		for _, h in names do broken[h] = function() error("quebrado de propósito") end end
		Twists.Rules[id] = broken
		local r = play({ id = id, def = "Dodge", secs = 3000 })
		if not r.ended or not r.ended.win then bad += 1 print("presa", id, r.b.phase, r.b.turn) end
		Twists.Rules[id] = kept
	end
	check("com todos os ganchos quebrados, a luta vai até o fim", bad == 0, bad)
end

-- ===== 13. ao acaso: nada preso, nada fora do limite =====
do
	local bad, res = 0, {}
	for k = 1, 240 do
		local id = Wanted.Order[k % 8 + 1]
		local r = play({ seed = k * 17, id = id, n = k % 4 + 1, keeps = if k % 3 == 0 then G.Keep.Order else {}, deck = { "brasinha", "bolha", "pluma" }, secs = 2500,
			def = function() return ({ "Parry", "Dodge", "Parry", false })[math.random(1, 4)] end,
			act = function(_, s) local m = math.random(1, 8)
				if m == 1 then return { { action = "Swap", idx = math.random(1, 3) }, { action = "Basic" } } elseif m <= 3 and #s.you.techs > 0 then return { { action = "Tech", idx = math.random(1, #s.you.techs) }, { action = "Basic" } }
				elseif m == 4 then return { { action = "Aim" }, { action = "Flask" }, { action = "Basic" } } elseif m == 5 then return { { action = "Overdrive" }, { action = "Domain" }, { action = "Basic" } } elseif m == 6 then return { { action = "Seal" }, { action = "Wait" } } end
				return { { action = "Basic" } } end,
			onTurn = function(s, b, p) local e = b.enemy if p.hp < 0 or p.hp > p.maxHp or e.hp <= 0 or e.hp > e.maxHp or e.hp % 1 ~= 0 or e.posture < 0 or e.posture > e.maxPosture or not s.twist then bad += 1 print("fora", id, e.hp, e.maxHp, e.posture) end end })
		if not r.ended then bad += 1 print("presa", id, r.b.phase, r.b.turn, r.r) else res[r.ended.result] = (res[r.ended.result] or 0) + 1 end
	end
	local l = {} for a, n in res do table.insert(l, a .. " " .. n) end table.sort(l)
	check("240 lutas ao acaso, de 1 a 4 pessoas: nada preso", bad == 0, bad)
	print("ao acaso: " .. table.concat(l, ", "))
end

-- ===== 14. o cenário, no servidor inteiro (Core/Twists carrega com os outros) =====
do
	local M = require("./servidor")
	local s = M.server("procurados", { studio = true, attrs = { Flag_Happenings = false } })
	s.start() M.runFor(3)
	local pl = s.join(1, {}) M.runFor(6)
	local reg = s.req("ServerScriptService/Server/Core/Registry")
	local S = s.req("ServerScriptService/Server/Tests/Scenarios")
	local RSx = s.node("ReplicatedStorage", "ReplicatedStorage", nil)
	check("o carregador acha as regras", type(reg.Twists) == "table")
	for _, id in Wanted.Order do
		RSx:SetAttribute("FxWanted", id)
		local out = S.procurado(reg, pl)
		local b = reg.CombatService.battleOf(pl)
		check("cenário " .. id, type(out) == "table" and out.cartaz == id and b ~= nil and b.tw ~= nil and b.tw.id == id, type(out) == "table" and out.cartaz or out)
		M.runFor(2)
		check("cenário " .. id .. ": a vez da pessoa chega", b ~= nil and b.phase == "player" and b.turn == 1, b and b.phase)
		if b then reg.CombatService.leave(pl) end M.runFor(1)
	end
	RSx:SetAttribute("FxWanted", "nada") check("cenário com id errado avisa", tostring(S.procurado(reg, pl)):find("brasao") ~= nil)
end
print(("G3_procurados: %d provas, %d falhas"):format(checks, fails))
process.exit(if fails > 0 then 1 else 0)
