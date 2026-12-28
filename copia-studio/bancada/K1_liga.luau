--!nocheck
-- Obra C1/C6: a Liga do Vale e as Provas do Bento, com o CombatService, a regra de duelo e os dois serviços de verdade.
-- uso: lune run K1_liga            (tudo)
--      lune run K1_liga provas 3 5 (só o robô nas provas 3 a 5, para calibrar)
--      lune run K1_liga telas      (as telas de verdade: aparecem, cabem em 666x374 e somem)
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Vector2 = roblox.Vector2

-- ===== as telas, de verdade, em 666x374 (mundo à parte: lune run K1_liga telas) =====
if process.args[1] == "telas" then
	local D = require("./D_apoio")
	local W, K, Tela = D.W, D.K, D.Tela
	local ok, bad = 0, 0
	local function check(name, cond, info) if cond then ok += 1 else bad += 1 print("FALHOU  " .. name .. "  |  " .. tostring(info)) end end
	local function wait(secs, fn) return W.run(fn or function() return false end, secs) end
	local d = D.new({ players = { { level = 9, deck = { "gotinha", "bolha", "brasinha", "pluma", "cascalho" }, past = "cacador", tutorialDone = true } }, w = 666, h = 374, touch = true, plugins = { "LeagueService", "TrialService" } })
	if not rawget(d.ws, "BulkMoveTo") then rawset(d.ws, "BulkMoveTo", function(_, parts, cfs) for i, p in parts do p.CFrame = cfs[i] end end) end
	local me = d.me
	me.slot.tutorialDone, me.slot.firstCaptureDone, me.slot.seals, me.slot.name = true, true, 9, "Kim"
	d.G.Data.push(me)
	local over
	d.Net.on("CombatEnded", function(r) over = r end)
	local function at(n) local x = nil for s in n:gmatch("[^/]+") do x = if x then x[s] else d.G.W.node(s, s, nil) end return d.G.W.req(x) end
	local League = at("ReplicatedStorage/Shared/Configs/League")
	local Trials = at("ReplicatedStorage/Shared/Configs/Trials")
	local function gui(name) local g = d.pg:FindFirstChild(name) return if g and g.Enabled ~= false then g else nil end
	local function deep(g, inner) for _, x in g:GetDescendants() do if x.Name == inner then return x end end return nil end
	local function find(name, inner) local g = gui(name) return g and deep(g, inner) end
	local function audit(label, name)
		Tela.layout(d)
		for _, e in Tela.audit(d, { [name] = true }) do bad += 1 print("TELA  " .. label .. "  " .. e) end
	end
	local function part(name) for _, x in d.ws:GetDescendants() do if x.Name == name and x.ClassName == "Part" then return x end end return nil end
	local function prompt(p) return p and p:FindFirstChildOfClass("ProximityPrompt") end
	-- acaba a luta sem jogar: cada bicho da fila com 1 de vida
	local function win()
		over = nil
		local C = d.G.C
		for _ = 1, 40 do
			local b = C.battleOf(me)
			if not b then break end
			wait(40, function() return b.phase == "player" or not C.battleOf(me) end)
			if not C.battleOf(me) then break end
			b.enemy.hp, b.enemy.shield = 1, 0
			d.G.handlers.CombatAction(me, { battleId = b.id, action = "Basic" })
			wait(1.5)
		end
		wait(40, function() return over ~= nil end)
		wait(8)
		for _ = 1, 10 do if gui("LeagueAfter") then break end local x = d.findBtn("^Continuar") or d.findBtn("^Escolher") or (d.lp:GetAttribute("Dialog") and d.choice()) if x then d.click(x) wait(2) end end
		wait(3)
	end
	wait(3)
	-- a Liga
	local who = League.Rivals.pipo
	local npc = part("Liga_pipo")
	check("o rival está no mundo", npc and prompt(npc), npc)
	d.go(me, who.pos + roblox.Vector3.new(0, 3, 5))
	wait(6)
	check("a plaquinha do rival aparece de perto", d.ws:FindFirstChild("LeagueView", true) ~= nil)
	check("o aviso de falar aparece", prompt(npc) and d.trigger(prompt(npc)))
	wait(2)
	check("abre a ficha do rival", gui("LeagueCard") and find("LeagueCard", "Speech") and find("LeagueCard", "Fight"), d.pg:FindFirstChild("LeagueCard"))
	check("a ficha marca Dialog", me.attrs.Dialog == true or d.lp:GetAttribute("Dialog") == true)
	audit("ficha do rival", "LeagueCard")
	d.click(find("LeagueCard", "Leave")) wait(1.5)
	check("Sair fecha a ficha", not gui("LeagueCard"))
	d.mod.LeagueFolk.open("rosa") wait(1.5)
	check("trancado mostra o motivo, sem botão de luta", find("LeagueCard", "Locked") and not find("LeagueCard", "Fight"))
	audit("trancado", "LeagueCard")
	d.mod.LeagueFolk.shut() wait(1)
	d.mod.LeagueFolk.open("pipo") wait(1.5)
	d.click(find("LeagueCard", "Fight")) wait(4)
	check("Lutar começa o duelo e a ficha some", d.G.C.battleOf(me) ~= nil and not gui("LeagueCard"))
	win()
	check("a vitória chegou", over and over.win == true, over and over.result)
	check("depois da luta vem a cerimônia", find("LeagueAfter", "Line") and find("LeagueAfter", "Ok"), d.pg:FindFirstChild("LeagueAfter"))
	audit("depois da luta", "LeagueAfter")
	local okb = find("LeagueAfter", "Ok")
	if okb then d.click(okb) wait(1.5) end
	check("Ok fecha a cerimônia", not gui("LeagueAfter"))
	-- a cerimônia com tudo: brasão e título, e a derrota com revanche
	d.mod.LeagueFolk.after({ kind = "league", fid = "gervasio", npc = "gervasio", won = true, golden = false, prize = League.Badges.brasa.prize, badge = "brasa", titles = { "liga_lembrou" } }) wait(4)
	check("brasão e título aparecem", find("LeagueAfter", "GotBadge") and find("LeagueAfter", "NewTitle"))
	audit("brasão", "LeagueAfter")
	d.mod.LeagueFolk.shut() wait(1)
	d.mod.LeagueFolk.after({ kind = "league", fid = "pipo", npc = "pipo", won = false, golden = false, titles = {} }) wait(3)
	check("na derrota há revanche", find("LeagueAfter", "Again") and find("LeagueAfter", "Ok"))
	audit("derrota", "LeagueAfter")
	d.mod.LeagueFolk.shut() wait(1)
	-- as Provas
	local post = part("PostoDoBento")
	check("o posto está no mundo", post and prompt(post))
	d.go(me, Trials.Pos + roblox.Vector3.new(0, 3, 5))
	wait(2)
	check("o quadro do Bento aparece", d.ws:FindFirstChild("PostoDoBento", true) ~= nil)
	check("o aviso do posto aparece", prompt(post) and d.trigger(prompt(post)))
	wait(2)
	check("abre as Provas com oito casas", gui("Trials") and find("Trials", "Cell1") and find("Trials", "Cell8") and find("Trials", "Start"))
	audit("provas", "Trials")
	d.click(find("Trials", "Cell4")) wait(0.6)
	check("prova trancada diz por quê", find("Trials", "Locked") and not find("Trials", "Start"))
	d.click(find("Trials", "Tab2")) wait(0.6)
	check("o 2º andar tem da 9 à 16", find("Trials", "Cell9") and find("Trials", "Cell16") and not find("Trials", "Cell1"))
	audit("2o andar", "Trials")
	d.click(find("Trials", "Close")) wait(1.5)
	check("X fecha as Provas", not gui("Trials"))
	for i, q in Trials.List do
		d.mod.TrialController.open(i) wait(1)
		d.mod.TrialController.shut() wait(0.4)
	end
	d.mod.TrialController.open(1) wait(1.5)
	d.click(find("Trials", "Start")) wait(4)
	check("Começar entra na prova e a janela some", d.G.C.battleOf(me) ~= nil and not gui("Trials"))
	over = nil
	local C = d.G.C
	for _ = 1, 40 do
		local b = C.battleOf(me)
		if not b then break end
		wait(40, function() return b.phase == "player" or not C.battleOf(me) end)
		if not C.battleOf(me) then break end
		b.enemy.hp, b.enemy.shield = 1, 0
		d.G.handlers.CombatAction(me, { battleId = b.id, action = "Basic" })
		wait(1.5)
	end
	wait(40, function() return over ~= nil end)
	wait(9)
	local function inside(name) for _, g in d.pg:GetChildren() do local x = deep(g, name) if x then return x end end return nil end
	check("o resultado mostra estrelas e condições", inside("Star3") and inside("Cond3") and inside("Again") and inside("Next"), over and over.result)
	Tela.layout(d)
	for _, e in Tela.audit(d) do bad += 1 print("TELA  resultado da prova  " .. e) end
	local nxt = inside("Next")
	if nxt then d.click(nxt) wait(5) end
	check("Próxima começa a prova 2", d.G.C.battleOf(me) ~= nil and d.G.C.battleOf(me).tw.id == "p02")
	for _, e in D.errors(d) do bad += 1 print("ERRO  " .. e) end
	print(("K1 telas: %d de %d"):format(ok, ok + bad))
	process.exit(if bad > 0 then 1 else 0)
end

local A = require("./K1_apoio")
local G, W, C, League, LR, TR = A.G, A.W, A.C, A.League, A.LR, A.TR
local fails, checks = 0, 0
local function check(name, ok, info) checks += 1 if not ok then fails += 1 print("FALHOU  " .. name .. "  |  " .. tostring(info)) end end
local only = process.args[1] == "provas"
local from, to = tonumber(process.args[2]) or 1, tonumber(process.args[3]) or 24

-- ===== 1. o robô perfeito faz 3 estrelas nas 24: prova que são possíveis =====
for n = from, to do
	local q = C.List[n]
	local o = A.trial(q)
	local ex = o and o.over and o.over.rewards and o.over.rewards.extra or {}
	check(("prova %d (%s): 3 estrelas"):format(n, q.name.pt), ex.stars == 3 and o.pl.slot.trials[q.id] == 3, ("estrelas %s, turnos %s/%d, %s"):format(tostring(ex.stars), tostring(o and o.turns), q.turns, tostring(o and o.over and o.over.result)))
	print(("  prova %2d  %-20s turnos %2d/%2d  %d min %02d s"):format(n, q.name.pt, o.turns, q.turns, o.secs // 60, o.secs % 60))
end
if only then print(("K1 provas: %d de %d"):format(checks - fails, checks)) process.exit(if fails > 0 then 1 else 0) end

-- ===== 2. os dados =====
local Cards = G.Cards
local Cos = G.W.req(A.at("ReplicatedStorage/Shared/Configs/Cosmetics"))
local World = G.W.req(A.at("ReplicatedStorage/Shared/Configs/World"))
local function txt(t) return type(t) == "table" and type(t.pt) == "string" and #t.pt > 0 and type(t.en) == "string" and #t.en > 0 end
check("24 provas, três andares de oito", #C.List == 24 and C.List[8].tier == 1 and C.List[9].tier == 2 and C.List[24].tier == 3)
for _, q in C.List do
	local ok = txt(q.name) and txt(q.tip) and txt(C.Fights[q.id].rule) and txt(TR.extra(q))
	for _, sp in q.team do ok = ok and Cards.Species[sp] ~= nil end
	for _, f in q.foes do ok = ok and Cards.Species[f.species] ~= nil and (not f.elite or G.Enemies.Elites[f.elite] ~= nil) end
	check(q.id .. ": textos, espécies e Elite", ok)
end
for id, f in League.Fights do check(id .. ": falas e regra", txt(f.intro) and txt(f.next) and txt(f.parry) and txt(f.lose) and txt(f.win) and txt(f.rule)) end
local center = World.Village.center
local spots = {}
for _, npc in League.Npcs do
	local who = League.person(npc)
	check(npc .. ": nome, ofício e roupa", txt(who.name) and txt(who.trade) and who.app ~= nil)
	local d = Vector2.new(who.pos.X - center.X, who.pos.Z - center.Z).Magnitude
	if npc ~= "pipo" then check(npc .. ": fora da vila (mais de 55)", d > 55, math.floor(d)) end
	for other, p in spots do check(npc .. " longe de " .. other, (p - who.pos).Magnitude > 15) end
	spots[npc] = who.pos
	for _, sp in (who.team or {}) do check(npc .. ": espécie " .. sp, Cards.Species[sp] ~= nil) end
end
for _, id in { "liga_lembrou", "liga_campeao", "liga_moldura", "liga_ouro", "liga_ouro_moldura", "prova_fria", "prova_dez", "prova_moldura" } do check("visual " .. id, Cos.Items[id] ~= nil and table.find(Cos.Order, id) ~= nil) end

-- ===== 3. a Liga, do começo à Volta de Ouro =====
local DECK = { "brasinha", "gotinha", "pluma", "cascalho", "zunido" }
local free = { extra = { kind = "none", n = 0 } }
local function smart(s, m) return A.plan(free, s, m) end
local function fight(pl, npc, golden, noParry)
	A.stand(pl, League.person(npc).pos)
	math.randomseed(31)
	return A.run(pl, function() return A.S.challenge(pl, npc, golden) end, if noParry then function() return nil end else smart, 2400, noParry)
end
local pl = A.player({ level = 6, deck = DECK }, League.Rivals.pipo.pos)
pl.slot.firstCaptureDone = false
check("Caio só aparece depois da 1ª captura", LR.state(pl.slot, "caio") == nil)
pl.slot.firstCaptureDone = true
check("Caio aberto, Rosa e Campeã trancadas com motivo", LR.state(pl.slot, "caio").open and not LR.state(pl.slot, "rosa").open and txt(LR.state(pl.slot, "rosa").why) and not LR.state(pl.slot, "alzira").open)
check("o painel de objetivo aponta o Caio", LR.next(pl.slot) == League.Caio.pos)

pl.Character = { FindFirstChild = function() return { Position = League.Rivals.pipo.pos + (League.Rivals.pipo.pos * 3) } end }
check("de longe não começa", A.S.challenge(pl, "pipo") == nil and G.C.battleOf(pl) == nil)
check("trancado não começa", (function() A.stand(pl, League.Rivals.rosa.pos) return A.S.challenge(pl, "rosa") == nil end)())
check("quem não existe não começa", A.S.challenge(pl, "ninguem") == nil)
-- pedir no meio da luta
A.stand(pl, League.Rivals.pipo.pos)
W.reset()
local b = A.S.challenge(pl, "pipo")
check("duelo: dois bichos em fila, sem Selo, sem Sequência", b and b.tw.duel and #b.tw.line == 2 and b.streak == 0)
check("pedir de novo no meio da luta: nada", A.S.challenge(pl, "pipo") == nil)
G.C.close(b)
local gold0, seals0 = pl.slot.gold, pl.slot.seals
local o = fight(pl, "pipo")
local ex = o.over.rewards.extra
check("1ª vitória paga o prêmio e marca", o.over.win and ex.prize and ex.prize.gold == 120 and pl.slot.league.beaten.pipo == 1 and pl.slot.gold >= gold0 + 120 and pl.slot.seals >= seals0 + 2, o.over.result)
check("sem prêmio raro em duelo", o.over.rewards.rare == nil)
o = fight(pl, "pipo")
check("revanche paga como luta comum", o.over.win and o.over.rewards.extra.prize == nil and pl.slot.league.beaten.pipo == 2, o.over.rewards.gold)
-- perder não custa bolsa, Sequência nem Frasco
pl.slot.stats.streak, pl.slot.pouch, pl.slot.pouchRisk, pl.slot.campfire.flask = 4, { Fire = 9 }, false, 2
o = fight(pl, "nanda", false, true)
check("derrota: nada perdido", not o.over.win and pl.slot.stats.streak == 4 and pl.slot.pouch.Fire == 9 and pl.slot.pouchRisk == false and pl.slot.campfire.flask == 2 and pl.slot.activeBattle == nil and LR.wins(pl.slot, "nanda") == 0, o.over.result)
fight(pl, "nanda")
o = fight(pl, "gervasio")
check("o terceiro dá o Brasão da Brasa, uma vez", o.over.rewards.extra.badge == "brasa" and pl.slot.league.badges.brasa == true, LR.badges(pl.slot))
o = fight(pl, "gervasio")
check("brasão não se repete", o.over.rewards.extra.badge == nil)
-- Caio: os quatro atos, com o título no terceiro
local Journey = G.W.req(A.at("ReplicatedStorage/Shared/Configs/Journey"))
local function light(s, n) for i, f in Journey.Flames do if i <= n then s.stats.bossWins[f.boss] = 1 end end s.lume = n end
pl.slot.trainer.level = 20
light(pl.slot, 3)
for i = 1, 4 do
	o = fight(pl, "caio")
	check("Caio ato " .. i, o.over.win and pl.slot.league.beaten["caio" .. i] == 1 and o.over.rewards.extra.prize ~= nil, ("%s fid %s prize %s wins %s lume %s act %s"):format(o.over.result, tostring(o.over.rewards.extra.fid), tostring(o.over.rewards.extra.prize), tostring(pl.slot.league.beaten["caio" .. i]), tostring(pl.slot.lume), tostring(LR.caio(pl.slot))))
	if i == 3 then check("Lembrou de Mim", pl.account.cosmetics.liga_lembrou == true) end
end
for _, id in { "rosa", "fuligem", "marisol", "quase", "zulmira", "toupeira" } do
	o = fight(pl, id)
	check(id .. ": o robô vence", o.over.win, o.over.result)
end
check("três brasões", LR.badges(pl.slot) == 3)
-- a Campeã: a mania muda a cada bicho
A.stand(pl, League.Champion.pos)
local seen = {}
o = A.run(pl, function() return A.S.challenge(pl, "alzira") end, function(s, m) seen[s.rule or "nenhuma"] = true return smart(s, m) end, 2400)
local n = 0 for _ in seen do n += 1 end
check("Campeã vencida, título e moldura", o.over.win and pl.slot.league.champion == 1 and pl.account.cosmetics.liga_campeao and pl.account.cosmetics.liga_moldura, o.over.result)
check("a mania dela muda na luta", n >= 3, n)
check("Volta de Ouro abre", LR.state(pl.slot, "pipo").golden)
local f = LR.fight(pl.slot, "pipo", true)
check("Ouro: um bicho a mais, 2 níveis acima, um golpe a mais", #f.team == 3 and f.rule.extraHits == 1 and f.level == 10, f.level)
for _, id in League.Order do
	o = fight(pl, id, true)
	check("Ouro " .. id, o.over.win and pl.slot.league.beaten["ouro_" .. id] == 1, o.over.result)
end
o = fight(pl, "alzira", true)
check("dez na Volta de Ouro: título e moldura", pl.account.cosmetics.liga_ouro and pl.account.cosmetics.liga_ouro_moldura, LR.goldCount(pl.slot))

-- ===== 4. Provas: só estrela nova paga; o save não sente o time emprestado =====
local q = C.List[1]
local p = A.player({ level = 6, deck = { "raiz" } }, C.Pos)
p.slot.campfire.flask, p.slot.stats.streak = 2, 3
local before = { gold = p.slot.gold, wins = p.slot.stats.wins, parries = p.slot.stats.parries, cards = 0 }
for _ in p.slot.cards do before.cards += 1 end
local function play(plan, noParry) A.stand(p, C.Pos) math.randomseed(7) return A.run(p, function() return A.T.begin(p, q.id) end, plan or function(s, m) return A.plan(q, s, m) end, 1500, noParry) end
o = play(function() return nil end, true)
check("perder a prova não custa nem dá nada", not o.over.win and p.slot.gold == before.gold and p.slot.stats.streak == 3 and p.slot.campfire.flask == 2 and p.slot.trials[q.id] == nil and o.over.rewards.extra.stars == 0, o.over.result)
-- beber do Frasco perde a 3ª estrela desta
local drank = false
o = play(function(s, m) if not drank and s.you.flask > 0 and s.you.hp < s.you.maxHp then drank = true return { action = "Flask" } end return A.plan(q, s, m) end)
local first = o.over.rewards.extra
if not drank then o = nil end
check("vitória paga pelas estrelas novas", first.stars >= 2 and first.gold == 40 * first.stars and p.slot.gold == before.gold + first.gold and p.slot.trials[q.id] == first.stars, first.stars)
local mid = p.slot.gold
o = play()
check("completa o que faltava, só a diferença", o.over.rewards.extra.stars == 3 and p.slot.gold == mid + 40 * (3 - first.stars), o.over.rewards.extra.gain)
mid = p.slot.gold
o = play()
check("repetir não paga de novo", o.over.rewards.extra.gain == 0 and p.slot.gold == mid)
local n2 = 0 for _ in p.slot.cards do n2 += 1 end
check("o save não sentiu o empréstimo", p.slot.stats.wins == before.wins and p.slot.stats.parries == before.parries and n2 == before.cards and next(p.slot.album.seen) == nil and p.slot.campfire.flask == 2 and p.slot.activeBattle == nil)
A.stand(p, C.Pos)
check("prova trancada não começa", A.T.begin(p, "p20") == nil)
check("id estranho não começa", A.T.begin(p, "p99") == nil)
W.reset()
b = A.T.begin(p, "p02")
check("pedir no meio da prova: nada", b and A.T.begin(p, "p01") == nil)
check("ninguém entra na prova dos outros", not G.C.canJoin(b))
G.C.close(b)
local nov = A.player({ level = 1, deck = { "brasinha" } }, C.Pos)
check("nível 1 ainda não", A.T.begin(nov, "p01") == nil)
-- os títulos por estrelas
for i = 1, 24 do p.slot.trials[C.List[i].id] = 3 end
p.slot.trials.p24 = 0
local q24 = C.List[24]
A.stand(p, C.Pos)
math.randomseed(q24.n * 7)
o = A.run(p, function() return A.T.begin(p, "p24") end, function(s, m) return A.plan(q24, s, m) end)
check("72 estrelas: Nota Dez, moldura e Selos", p.account.cosmetics.prova_dez and p.account.cosmetics.prova_moldura and p.account.cosmetics.prova_fria and o.over.rewards.extra.seals == 3, TR.total(p.slot))

-- ===== 5. chaves desligadas =====
local Flags = G.W.req(A.at("ReplicatedStorage/Shared/Configs/Flags"))
local was = Flags.isOn
Flags.isOn = function(k) return k ~= "League" and k ~= "Trials" end
A.stand(p, C.Pos)
check("Provas desligadas", A.T.begin(p, "p01") == nil)
A.stand(pl, League.Rivals.pipo.pos)
check("Liga desligada", A.S.challenge(pl, "pipo") == nil)
Flags.isOn = was

-- ===== 6. save antigo e estragado =====
local Schema = G.Schema
local acc = Schema.newAccount(0)
local old = Schema.newSlot("s", "x", 0)
old.league, old.trials = nil, nil
acc.slots.s = old
Schema.fillDefaults(acc)
check("save antigo abre com os campos novos", type(old.league) == "table" and type(old.league.beaten) == "table" and old.league.champion == 0 and type(old.trials) == "table")
old.league = { beaten = { pipo = "dois", nanda = 2.7, [3] = 1 }, badges = "x", champion = -4 }
old.trials = { p01 = 99, p02 = "a", zz = 2, p03 = 1.5 }
Schema.fillDefaults(acc)
check("save estragado perde só o estragado", old.league.beaten.pipo == nil and old.league.beaten.nanda == 2 and old.league.beaten[3] == nil and type(old.league.badges) == "table" and old.league.champion == 0 and old.trials.p01 == 3 and (old.trials.p02 or 0) == 0 and old.trials.zz == nil and old.trials.p03 == 1, G.W.req and table.concat({ tostring(old.league.beaten.pipo), tostring(old.league.beaten.nanda), tostring(old.league.beaten[3]), type(old.league.badges), tostring(old.league.champion), tostring(old.trials.p01), tostring(old.trials.p02), tostring(old.trials.zz), tostring(old.trials.p03) }, " "))
check("contas aguentam lixo", LR.wins({ league = 3 }, "pipo") == 0 and TR.stars({ trials = "x" }, "p01") == 0 and LR.next({}) == nil and TR.open({}, "p01") == false)

-- ===== 7. quanto dura cada duelo (perfis da bancada) =====
local L = require("./luta")
local function timing(npc, level, lit, hab, seed)
	local t = G.player({ level = level, deck = DECK })
	t.slot.tutorialDone = true
	light(t.slot, lit)
	for _, id in League.Order do if id ~= npc then t.slot.league.beaten[id] = 1 end end
	for _, id in League.BadgeOrder do t.slot.league.badges[id] = true end
	if npc == "caio" then for i = 1, lit do t.slot.league.beaten["caio" .. i] = 1 end end
	local fd = LR.fight(t.slot, npc)
	math.randomseed(seed)
	return G.fight({ t }, { kind = "mob", species = fd.team[1].species, level = fd.level, team = fd.team, hps = fd.hps, rule = fd.rule, manias = fd.manias, twist = fd.fid, duel = { id = fd.fid } }, hab, L.Planos.completo, 1500), fd
end
print("  duelo        nivel  medio: vitorias  turnos  tempo | experiente: vitorias  tempo")
local rows = { { "pipo", 4, 0 }, { "nanda", 5, 0 }, { "gervasio", 6, 0 }, { "caio", 5, 0 }, { "rosa", 9, 1 }, { "fuligem", 10, 1 }, { "marisol", 11, 1 }, { "caio", 8, 1 }, { "quase", 13, 2 }, { "zulmira", 14, 2 }, { "toupeira", 15, 2 }, { "caio", 13, 2 }, { "caio", 17, 3 }, { "alzira", 18, 3 } }
for _, r in rows do
	local out = {}
	for _, name in { "medio", "experiente" } do
		local wins, secs, turns = 0, 0, 0
		for s = 1, 8 do
			local res = timing(r[1], r[2], r[3], L.Perfis[name], s * 13)
			if res.win then wins += 1 end
			secs += res.secs turns += res.turns
		end
		out[name] = { wins, secs / 8, turns / 8 }
	end
	print(("  %-10s %5d          %d/8   %5.1f  %d:%02d |          %d/8  %d:%02d"):format(r[1] .. (if r[1] == "caio" then tostring(r[3] + 1) else ""), r[2], out.medio[1], out.medio[3], out.medio[2] // 60, out.medio[2] % 60, out.experiente[1], out.experiente[2] // 60, out.experiente[2] % 60))
end

print(("K1 liga e provas: %d de %d"):format(checks - fails, checks))
process.exit(if fails > 0 then 1 else 0)
