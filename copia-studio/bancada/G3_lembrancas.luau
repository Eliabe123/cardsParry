--!nocheck
-- Obra G3: as Lembranças. Os dados, as contas (KeepsakeRules), o save e cada um dos doze poderes numa luta de verdade (CombatService).
-- uso: lune run G3_lembrancas
local L = require("./luta")
local W = require("./mundo")
local fs = require("@lune/fs")
local process = require("@lune/process")
local ROOT = process.env.SIM or ".."
local G = L.new(ROOT)
local C, H, B = G.C, G.handlers, G.B
local K, R, S = G.Keep, G.KeepRules, G.Schema
local fails, checks = 0, 0
local function check(name, ok, info) checks += 1 if not ok then fails += 1 print("FALHOU  " .. name .. "  |  " .. tostring(info)) end end
local function near(a, b, tol) return math.abs(a - b) <= (tol or 1.5) end

-- ===== 1. os dados =====
check("doze lembranças", #K.Order == 12, #K.Order)
local icons = fs.readFile(ROOT .. "/StarterPlayer/StarterPlayerScripts/Lib/Icons.luau")
for _, id in K.Order do
	local k = K.Items[id]
	for _, f in { "name", "desc", "mem" } do check(id .. "." .. f .. " nos dois idiomas", type(k[f].pt) == "string" and type(k[f].en) == "string" and #k[f].pt > 0 and #k[f].en > 0) end
	for _, lang in { "pt", "en" } do
		check(id .. ": nome cabe na carta (" .. lang .. ")", utf8.len(k.name[lang]) <= 18, k.name[lang])
		check(id .. ": o que faz cabe em 3 linhas (" .. lang .. ")", utf8.len(k.desc[lang]) <= 66, utf8.len(k.desc[lang]))
		check(id .. ": a história cabe em 2 linhas (" .. lang .. ")", utf8.len(k.mem[lang]) <= 56, utf8.len(k.mem[lang]))
	end
	local rows = icons:match("\t" .. k.icon .. " = (%b{})")
	local n, bad = 0, nil
	if rows then for r in rows:gmatch('"([^"]*)"') do n += 1 if #r ~= 12 or r:find("[^%.kwlgGyorRbcnNptTsme]") then bad = r end end end
	check(id .. ": desenho de 12 por 12", rows ~= nil and n == 12 and bad == nil, tostring(n) .. " " .. tostring(bad))
end
-- os números que a frase promete são os da conta
local N = K.Num
check("a frase diz os números de verdade", K.Items.broth.desc.pt:find(math.floor(N.broth * 100 + 0.5) .. "%%") and K.Items.glass.desc.pt:find(math.floor((N.glass - 1) * 100 + 0.5) .. "%%")
	and K.Items.glass.desc.pt:find(math.floor((N.crack - 1) * 100 + 0.5) .. "%%") and K.Items.gale.desc.pt:find(math.floor((N.gale - 1) * 100 + 0.5) .. "%%") and N.rush == 3 and N.hunter == 2 and N.hush == 2)

-- ===== 2. as contas =====
local rnd = function(n) return math.random(1, n) end
math.randomseed(5)
local st = R.fresh()
check("a 1ª vitória já abre a primeira escolha", R.need(st) == 1 and R.win(st, rnd) and #st.offer == 3)
check("com a escolha na mesa, vencer não sorteia de novo", (function() local a = table.concat(st.offer) return R.win(st, rnd) == false and table.concat(st.offer) == a end)())
check("o que não está na mesa não se leva", R.pick(st, "x") == false and (function() for _, id in K.Order do if not table.find(st.offer, id) then return R.pick(st, id) == false end end end)())
local first = st.offer[2]
check("escolheu", R.pick(st, first) and st.have[1] == first and #st.offer == 0 and st.picks == 1)
check("depois da primeira, de três em três", R.need(st) == 3 and not R.win(st, rnd) and not R.win(st, rnd) and R.win(st, rnd) and #st.offer == 3)
local rep = 0
for _ = 1, 400 do
	local have = {}
	for i = 1, math.random(0, 11) do have[i] = K.Order[i] end
	local o, set = R.roll(have, rnd), {}
	for _, id in o do if set[id] or table.find(have, id) then rep += 1 end set[id] = true end
	if #o ~= math.min(3, 12 - #have) then rep += 1 end
end
check("três diferentes, nunca uma que a pessoa já tem", rep == 0, rep)
local all = {}
for _ = 1, 600 do for _, id in R.roll({}, rnd) do all[id] = (all[id] or 0) + 1 end end
for _, id in K.Order do check("todas saem: " .. id, (all[id] or 0) > 90, all[id]) end
while not R.full(st) do if #st.offer == 0 then st.offer = R.roll(st.have, rnd) end R.pick(st, st.offer[1]) end
check("cheia com cinco, e para de sortear", #st.have == 5 and not R.win(st, rnd) and not R.offer(st, rnd) and st.wins == 0)
local last = st.have[5]
check("perder leva só a última", R.lose(st) == last and #st.have == 4)
check("o Chefe leva todas e a conta recomeça", R.burn(st) == 4 and #st.have == 0 and st.wins == 0 and R.need(st) == 3)
check("perder sem nada não quebra", R.lose(st) == nil and R.burn(st) == 0)

-- ===== 3. o save =====
local acc = S.newAccount(0)
local fresh = S.newSlot("s", "a", 0)
check("aventura nova nasce sem lembranças", type(fresh.keep) == "table" and #fresh.keep.have == 0 and fresh.keep.picks == 0)
local function heal(bad)
	local a = S.newAccount(0)
	local x = S.newSlot("s", "a", 0) x.keep = bad
	a.slots.s = x a.lastSlot = "s"
	S.migrate(a) S.fillDefaults(a)
	return a.slots.s.keep
end
local function sound(k) if type(k) ~= "table" or type(k.have) ~= "table" or type(k.offer) ~= "table" or type(k.wins) ~= "number" or type(k.picks) ~= "number" or k.wins ~= k.wins then return false end for _, l in { k.have, k.offer } do for i, id in l do if type(i) ~= "number" or not K.Items[id] then return false end end end return #k.have <= K.Max end
for i, bad in { nil :: any, "x", 7, {}, { have = "x" }, { have = { "spark", "nada", 3 }, offer = { "cat", {} }, wins = "a", picks = -3 }, { have = { "spark", "spark", "cat", "rush", "broth", "glass", "echo" }, offer = {}, wins = 0 / 0, picks = 1 / 0 } } do
	local k = heal(bad)
	check("save estragado " .. i .. " volta a servir", sound(k), type(k) == "table" and (tostring(#(type(k.have) == "table" and k.have or {})) .. " wins " .. tostring(k.wins) .. " picks " .. tostring(k.picks)) or tostring(k))
end

-- ===== 4. cada poder na luta =====
-- uma luta tocada à mão: def = o que a pessoa faz em cada golpe; act(turno, b, p, s) = a ação da vez (ou nada, para Atacar)
local function play(o)
	W.reset()
	math.randomseed(o.seed or 11)
	local pl = G.player({ level = o.level or 8, deck = o.deck or { "brasinha", "bolha" }, sync = 75 })
	pl.slot.keep.have = table.clone(o.keeps or {})
	pl.slot.keep.picks = o.picks or 1
	local ev, ended, snap = {}, nil, nil
	local t = { pl = pl, ev = ev }
	local acted = -1
	pl.hear = function(n, d)
		if n == "CombatJuiceFeedback" then ev[#ev + 1] = d if t.b then d._turn = t.b.turn end
		elseif n == "CombatEnded" then ended = d t.ended = d
		elseif n == "CombatStateUpdated" then
			snap = d t.snap = d
			if d.phase == "player" and not d.you.mainDone and acted ~= d.turn and not (o.stop and d.turn >= o.stop) then
				acted = d.turn
				if o.onTurn then o.onTurn(d, t.b, t.b.byUser[pl.UserId]) end
				W.delay(0.3, function()
					if ended then return end
					local list = o.act and o.act(d.turn, d, t.b) or { { action = "Basic" } }
					for _, a in list do a.battleId = d.id H.CombatAction(pl, a) end
				end)
			end
		elseif n == "CombatQTESeed" then W.delay(d.targetMs / 1000 + 0.03, function() if not ended then H.CombatQTEReport(pl, { nonce = d.nonce, atMs = d.targetMs }) end end)
		elseif n == "CombatEnemyPatternSeed" then
			local pr, lastAt = {}, 0
			for _, h in d.hits do
				lastAt = h.ImpactMs
				local a = if type(o.def) == "function" then o.def(h, d) else o.def
				if a then table.insert(pr, { AtMs = h.ImpactMs - (if a == "Dodge" then 150 else 60), Action = a }) end
			end
			W.delay((lastAt + 60) / 1000, function() if not ended then H.CombatDefenseReport(pl, { nonce = d.nonce, turn = d.turn, battleId = d.battleId, presses = pr }) end end)
		end
	end
	local spec = o.spec or { kind = "mob", species = o.foe or "pedregulho", level = o.foeLevel or 8 }
	t.b = C.begin({ pl }, spec)
	if o.setup then o.setup(t.b, t.b.byUser[pl.UserId]) end
	W.run(function() return ended ~= nil or (o.stop and t.b.turn >= o.stop and t.b.phase == "player") end, o.secs or 900)
	t.p = t.b.byUser[pl.UserId]
	function t.count(id) local n = 0 for _, e in ev do if e.type == "keep" and e.id == id then n += 1 end end return n end
	function t.hits(kind) local r = {} for _, e in ev do if e.type == "damage" and e.target == "enemy" and e.kind == kind then table.insert(r, e) end end return r end
	function t.hurt() local r = {} for _, e in ev do if e.type == "damage" and e.target == pl.UserId then table.insert(r, e) end end return r end
	function t.close() if not t.b.done then C.leave(pl) W.run(function() return t.b.done end, 5) end end
	return t
end
local mob = nil
for _, id in G.Cards.Order do if G.Cards.Species[id].element == "Earth" then mob = id break end end
mob = mob or G.Cards.Order[1]
local function big(b) b.enemy.maxHp = 90000 b.enemy.hp = 90000 b.enemy.maxPosture = 90000 b.enemy.posture = 90000 end

-- Estalo de Dedo
do
	local a = play({ keeps = { "spark" }, foe = mob, def = "Parry", stop = 3, setup = big })
	local h = a.hits("spark")
	check("Estalo: cada defesa com Parry solta faísca que machuca", a.count("spark") >= 1 and #h == a.count("spark") and h[1].amount > 0, #h)
	local z = play({ foe = mob, def = "Parry", stop = 3, setup = big })
	check("sem ela não há faísca", #z.hits("spark") == 0 and z.count("spark") == 0)
	local d = play({ keeps = { "spark" }, foe = mob, def = "Dodge", stop = 3, setup = big })
	check("Estalo: Esquiva não solta", #d.hits("spark") == 0)
	a.close() z.close() d.close()
end
-- Fôlego de Gato
do
	local function ap(keeps) local seen = {} local r = play({ keeps = keeps, foe = mob, def = "Dodge", stop = 2, setup = big, act = function() return { { action = "Basic" } } end }) local n = r.p.ap local d = r.p.stats.dodges or 0 r.close() return n, d, r end
	local a, da, ra = ap({ "cat" })
	local z = ap({})
	check("Gato: 1 AP por Esquiva", da > 0 and a == math.min(B.Combat.MaxAP, z + da) and ra.count("cat") == 1, ("%d com, %d sem, %d esquivas"):format(a, z, da))
end
-- Pressa e Copo de Vidro
do
	local z = play({ foe = mob, def = "Dodge", stop = 4, setup = big })
	local a = play({ keeps = { "rush" }, foe = mob, def = "Dodge", stop = 4, setup = big })
	local hz, ha = z.hits("basic"), a.hits("basic")
	check("Pressa: só o primeiro golpe triplica", near(ha[1].amount, hz[1].amount * N.rush, 3) and near(ha[2].amount, hz[2].amount, 1) and a.count("rush") == 1, ("%d/%d  %d/%d"):format(ha[1].amount, hz[1].amount, ha[2].amount, hz[2].amount))
	local s = play({ keeps = { "rush" }, foe = mob, def = "Dodge", stop = 3, setup = function(b) big(b) b.enemy.shield = 5000 b.enemy.shieldMax = 5000 end })
	check("Pressa: golpe parado no escudo não a gasta", s.count("rush") == 0 and s.p.rushed ~= true)
	local g = play({ keeps = { "glass" }, foe = mob, stop = 3, setup = big })
	local n = play({ foe = mob, stop = 3, setup = big })
	local out, inn = g.hits("basic")[1].amount / n.hits("basic")[1].amount, g.hurt()[1].amount / n.hurt()[1].amount
	check("Vidro: causa 35% a mais", near(out, N.glass, 0.03), out)
	check("Vidro: leva 20% a mais", near(inn, N.crack, 0.06), inn)
	for _, x in { z, a, s, g, n } do x.close() end
end
-- Pedra no Sapato
do
	local function stunned(keeps)
		local r = play({ keeps = keeps, foe = mob, def = "Dodge", stop = 6, setup = function(b) b.enemy.maxHp = 90000 b.enemy.hp = 90000 b.enemy.posture = 1 end })
		local n, over = 0, false
		for _, e in r.ev do if e.type == "breakEnd" then over = true elseif e.type == "enemyStunned" and not over then n += 1 end end
		r.close() return n, r
	end
	local a, ra = stunned({ "pebble" })
	local z = stunned({})
	check("Pedra: o Break dura um turno a mais", a == z + 1 and ra.count("pebble") >= 1, a .. " contra " .. z)
end
-- Barriga Cheia
do
	local a = play({ keeps = { "broth" }, foe = mob, stop = 2, def = "Dodge", setup = big })
	local want = math.floor(a.p.maxHp * N.broth)
	check("Barriga: começa com escudo de 15%", a.p.shield == want and a.count("broth") == 1, a.p.shield .. " de " .. want)
	a.close()
end
-- Eco
do
	local first, second, third, seen = nil, nil, nil, nil
	local a = play({ keeps = { "echo" }, foe = mob, def = "Dodge", stop = 5, setup = function(b, p) big(b) p.ap = 9 end,
		onTurn = function(s, b, p) p.ap = 9 local t = s.you.techs[1] if s.turn == 1 then first = t.ap elseif s.turn == 2 then second = t.ap seen = t.echo elseif s.turn == 4 then third = t.ap end end,
		act = function(turn, s) if turn == 3 then return { { action = "Basic" } } end return { { action = "Tech", idx = 1 } } end })
	check("Eco: a mesma técnica no turno seguinte custa 1 a menos", second == math.max(1, first - 1) and seen == true, first .. " -> " .. second)
	check("Eco: um turno sem ela e o preço volta", third == first, third)
	check("Eco: avisa quando age", a.count("echo") == (if first > 1 then 1 else a.count("echo")), a.count("echo"))
	a.close()
	-- o preço cobrado é o que apareceu
	local before, after
	local c = play({ keeps = { "echo" }, foe = mob, def = "Dodge", stop = 3, setup = function(b, p) big(b) p.ap = 9 end, act = function(turn, s, b)
		if turn == 2 then before = s.you.ap after = s.you.techs[1].ap end
		return { { action = "Tech", idx = 1 } }
	end, onTurn = function(s, b, p) if s.turn == 2 then W.delay(0.35, function() before = before - p.ap end) end end })
	check("Eco: cobra o que mostra", before == after, tostring(before) .. " cobrado, " .. tostring(after) .. " no botão")
	c.close()
end
-- Troca-Troca
do
	local a = play({ keeps = { "relay" }, foe = mob, def = "Dodge", stop = 2, setup = big, act = function(turn) return if turn == 1 then { { action = "Swap", idx = 2 } } else nil end })
	check("Troca-Troca: quem entra já bate", a.count("relay") == 1 and #a.hits("basic") == 1 and a.hits("basic")[1].amount > 0, #a.hits("basic"))
	a.close()
	local z = play({ foe = mob, def = "Dodge", stop = 2, setup = big, act = function(turn) return if turn == 1 then { { action = "Swap", idx = 2 } } else nil end })
	check("sem ela a troca não bate", #z.hits("basic") == 0) z.close()
	-- a troca que mata acaba a luta, sem travar
	local k = play({ keeps = { "relay" }, foe = mob, setup = function(b) b.enemy.hp = 1 end, act = function() return { { action = "Swap", idx = 2 } } end, secs = 60 })
	check("Troca-Troca: matar na troca vence a luta", k.ended ~= nil and k.ended.win == true, k.b.phase)
end
-- Teimosia
do
	local a = play({ keeps = { "stub" }, foe = mob, stop = 3, setup = function(b, p) big(b) b.enemy.hit = 99999 end })
	check("Teimosia: fica de pé com 1", a.count("stub") == 1 and a.p.stubAt ~= nil and not a.p.gone, a.count("stub"))
	local alive = a.ended == nil or a.b.turn >= 2
	check("Teimosia: a segunda vez derruba", alive and (function() W.run(function() return a.ended ~= nil end, 200) return a.ended ~= nil and a.ended.win == false end)(), a.b.turn)
	a.close()
end
-- Vento a Favor (Reação)
do
	local v = G.Trainer
	local Mods = G.W.req(G.W.node("ServerScriptService", "ServerScriptService", nil).Server.Core.ModifierRegistry)
	local with, without = Mods.apply("reactionMult", { k_gale = true }, {}, 2), Mods.apply("reactionMult", {}, {}, 2)
	check("Vento: Reação 30% mais forte", near(with / without, N.gale, 0.001), with / without)
	local a = play({ keeps = { "gale" }, deck = { "gotinha", "brasinha" }, foe = mob, def = "Dodge", stop = 6, setup = big,
		onTurn = function(s, b, p) p.ap = 9 b.enemy.status = { element = "Fire", turns = 3 } end, act = function(_, s) local i = 1 for _, t in s.you.techs do if t.power > 0 then i = t.idx break end end return { { action = "Tech", idx = i } } end })
	local reac = 0 for _, e in a.ev do if e.type == "reaction" then reac += 1 end end
	check("Vento: aparece quando a Reação acontece", reac > 0 and a.count("gale") == reac, a.count("gale") .. " de " .. reac)
	a.close()
end
-- Caçador de Aura
do
	local function pay(keeps, elite) local r = play({ keeps = keeps, spec = { kind = "mob", species = mob, level = 8, elite = elite }, setup = function(b) b.enemy.hp = 1 b.enemy.shield = 0 end, secs = 120, seed = 3 }) return r.ended.rewards, r end
	local el = G.Enemies.EliteOrder[1]
	local a, z = pay({ "hunter" }, el), pay({}, el)
	check("Caçador: Elite paga em dobro", a.gold == z.gold * 2 and a.xp >= z.xp * 2 - 1 and a.seals == z.seals * 2 and a.materials.n == z.materials.n * 2 and a.hunted == true, ("ouro %d/%d xp %d/%d selos %d/%d"):format(a.gold, z.gold, a.xp, z.xp, a.seals, z.seals))
	local c, d = pay({ "hunter" }, nil), pay({}, nil)
	check("Caçador: criatura comum paga igual", c.gold == d.gold and c.xp == d.xp and not c.hunted, c.gold .. " " .. d.gold)
end
-- Silêncio
do
	local a = play({ keeps = { "hush" }, foe = mob, def = "Parry", stop = 3, setup = big })
	local hz = a.hits("parry")
	local marks = 0 for _, e in a.ev do if e.type == "keep" and e.id == "hush" and e.n then marks += 1 end end
	check("Silêncio: turno sem técnica prepara, o Parry gasta", a.count("hush") >= 2 and marks >= 1, a.count("hush") .. " " .. marks)
	a.close()
	local z = play({ foe = mob, def = "Parry", stop = 2, setup = big })
	local b = play({ keeps = { "hush" }, foe = mob, def = "Parry", stop = 2, setup = big })
	local parries = z.p.stats.parries
	check("Silêncio: o Parry preparado dá o dobro de AP e Overdrive", b.p.stats.parries == parries and b.p.overdrive - z.p.overdrive == B.Combat.OverdrivePerParry, ("%d parries, overdrive %d e %d"):format(parries, b.p.overdrive, z.p.overdrive))
	z.close() b.close()
	local t = play({ keeps = { "hush" }, foe = mob, def = "Parry", stop = 2, setup = function(b2, p) big(b2) p.ap = 9 end, act = function() return { { action = "Tech", idx = 1 } } end })
	check("Silêncio: usou técnica, não prepara", t.count("hush") == 0, t.count("hush")) t.close()
end

-- ===== 5. onde elas não entram =====
for _, x in { { "aula", { kind = "mob", species = "gotinha", level = 1, lesson = true } }, { "primeira aula", { kind = "mob", species = "pluma", level = 1, tutorial = true } }, { "Memória do Dia", { kind = "boss", bossId = "boss1", level = 8, daily = true, prizeFor = {} } } } do
	local r = play({ keeps = { "spark", "broth", "glass" }, spec = x[2], stop = 2, def = "Parry" })
	check(x[1] .. ": sem Lembranças", #r.p.keeps == 0 and r.p.shield == 0 and not r.p.sources.k_glass and #r.snap.you.keeps == 0, #r.p.keeps)
	r.close()
	check(x[1] .. ": sair não apaga nada", #r.pl.slot.keep.have == 3, #r.pl.slot.keep.have)
end

-- ===== 6. o fim da luta =====
local function finish(o) -- o.win; devolve o prêmio e o jogador
	local r = play({ keeps = o.keeps, picks = o.picks, spec = o.spec or { kind = "mob", species = mob, level = 8 }, secs = 400, seed = o.seed, setup = function(b, p) if o.win then b.enemy.hp = 1 else p.hp = 1 p.shield = 0 b.enemy.hit = 9999 b.enemy.maxHp = 90000 b.enemy.hp = 90000 end if o.setup then o.setup(b, p) end end })
	return r.ended and r.ended.rewards or {}, r.pl, r
end
do
	local rw, pl = finish({ win = true, picks = 0 })
	check("a 1ª vitória no mapa abre a escolha", rw.keep and rw.keep.ready and #pl.slot.keep.offer == 3)
	rw, pl = finish({ win = true, picks = 1 })
	check("a conta aparece no resultado", rw.keep and rw.keep.wins == 1 and rw.keep.need == 3, rw.keep and rw.keep.wins)
	rw, pl = finish({ win = false, keeps = { "spark", "cat" } })
	check("perder no mapa apaga a última, e o painel diz qual", rw.keep and rw.keep.lost == "cat" and #pl.slot.keep.have == 1 and pl.slot.keep.have[1] == "spark", rw.keep and rw.keep.lost)
	rw, pl = finish({ win = false, keeps = { "spark", "cat" }, spec = { kind = "boss", bossId = "boss1", level = 5, retry = true } })
	check("perder para o Chefe não apaga nada, e põe uma escolha na mesa", rw.keep and rw.keep.ready and #pl.slot.keep.have == 2 and #pl.slot.keep.offer == 3, #pl.slot.keep.have)
	local BOSS = { kind = "boss", bossId = "boss1", level = 5, retry = true }
	local all = {} for i = 1, K.Max do all[i] = K.Order[i] end
	rw, pl = finish({ win = false, keeps = all, spec = BOSS })
	check("mãos cheias: cair para o Chefe não oferece nada", rw.keep == nil and #pl.slot.keep.have == K.Max and #pl.slot.keep.offer == 0, #pl.slot.keep.offer)
	rw, pl = finish({ win = false, keeps = { "spark" }, spec = BOSS, setup = function(_, p) p.player.slot.keep.offer = { "cat", "echo", "hush" } end })
	check("já havia uma na mesa: continua a mesma, sem sortear de novo", rw.keep and rw.keep.ready and table.concat(pl.slot.keep.offer, " ") == "cat echo hush", table.concat(pl.slot.keep.offer, " "))
	rw, pl = finish({ win = false, keeps = { "spark" }, spec = BOSS, setup = function(_, p) p.couldFace = false end })
	check("caiu ajudando um amigo: não ganha escolha", rw.keep == nil and #pl.slot.keep.offer == 0, #pl.slot.keep.offer)
	rw, pl = finish({ win = false, keeps = { "spark" }, spec = BOSS, setup = function(_, p) p.player.slot.stats.bossLosses.boss1 = K.Falls end })
	check("depois de K.Falls derrotas para o mesmo Chefe, para de oferecer", rw.keep == nil and #pl.slot.keep.offer == 0, #pl.slot.keep.offer)
	rw, pl = finish({ win = true, keeps = { "spark", "cat", "echo" }, spec = { kind = "boss", bossId = "boss1", level = 5, retry = true }, setup = function(b) b.enemy.hp = 1 end })
	check("o Chefe caiu: viram luz e pagam ouro", rw.keep and rw.keep.burned == 3 and rw.keep.gold == 3 * K.BurnGold and #pl.slot.keep.have == 0, rw.keep and rw.keep.burned)
	-- quem só veio ajudar não gasta
	rw, pl = finish({ win = true, keeps = { "spark", "cat" }, spec = { kind = "boss", bossId = "boss3", level = 14, retry = true }, setup = function(b, p) b.enemy.hp = 1 p.couldFace = false end })
	check("ajudou um amigo num Chefe que não era dele: guarda as suas", rw.keep == nil and #pl.slot.keep.have == 2, #pl.slot.keep.have)
	-- fugiu
	local r = play({ keeps = { "spark" }, foe = mob, stop = 2, setup = big, def = "Dodge" }) r.close()
	check("a internet caiu no meio: não apaga nada", #r.pl.slot.keep.have == 1)
end

-- ===== 7. o pedido =====
do
	local pl = G.player({ level = 5, deck = { "brasinha" } })
	local got = {}
	pl.hear = function(n, d) if n == "KeepsakeGot" then table.insert(got, d.id) end end
	pl.slot.keep.offer = { "spark", "cat", "rush" }
	for _, bad in { "echo", "x", 3, true, { "spark" }, "" } do H.KeepsakePick(pl, bad) end
	check("pedido forjado não dá nada", #pl.slot.keep.have == 0 and #got == 0)
	W.reset() pl.attrs.InBattle = "b1" H.KeepsakePick(pl, "spark")
	check("no meio da luta não escolhe", #pl.slot.keep.have == 0)
	pl.attrs.InBattle = nil W.reset()
	H.KeepsakePick(pl, "cat") H.KeepsakePick(pl, "spark") H.KeepsakePick(pl, "cat")
	check("um pedido, uma lembrança", table.concat(pl.slot.keep.have, ",") == "cat" and #got == 1, table.concat(pl.slot.keep.have, ","))
	check("presente do mapa", G.Keeps.gift(pl) == true and #pl.slot.keep.offer == 3 and G.Keeps.gift(pl) == false)
end

-- ===== 8. todas juntas, mil turnos: nada sai do limite =====
do
	local bad = 0
	for k = 1, 60 do
		local r = play({ seed = k * 31, keeps = K.Order, spec = if k % 3 == 0 then { kind = "boss", bossId = G.Enemies.BossOrder[k % 3 + 1], level = 8, retry = true } else { kind = "mob", species = G.Cards.Order[k % #G.Cards.Order + 1], level = 8, elite = if k % 2 == 0 then G.Enemies.EliteOrder[k % #G.Enemies.EliteOrder + 1] else nil },
			def = function() return ({ "Parry", "Dodge", "Parry", false })[math.random(1, 4)] end, secs = 1800,
			act = function(turn, s) local m = math.random(1, 4) if m == 1 then return { { action = "Swap", idx = math.random(1, 2) }, { action = "Basic" } } elseif m == 2 and #s.you.techs > 0 then return { { action = "Tech", idx = math.random(1, #s.you.techs) }, { action = "Basic" } } elseif m == 3 then return { { action = "Aim" }, { action = "Basic" } } end return { { action = "Basic" } } end,
			onTurn = function(s, b, p) if p.ap < 0 or p.ap > B.Combat.MaxAP or p.hp < 0 or p.hp > p.maxHp or p.hp % 1 ~= 0 or p.shield < 0 or b.enemy.hp < 0 or p.overdrive > 100 or b.enemy.posture % 1 ~= 0 then bad += 1 end end })
		if not r.ended then bad += 1 print("presa", k, r.b.phase, r.b.turn) end
	end
	check("doze de uma vez, 60 lutas: nada fora do limite, nada preso", bad == 0, bad)
end
print(("G3_lembrancas: %d provas, %d falhas"):format(checks, fails))
process.exit(if fails > 0 then 1 else 0)
