--!nocheck
-- K1: o objetivo de vida. Patente, marcas, Provas, Recados, fila da fogueira e as telas, no servidor e no cliente de verdade.
-- uso: lune run K1_patente   (PARTE=contas | servidor | telas roda só um pedaço)
math.randomseed(7)
local process = require("@lune/process")
local part = process.env.PARTE
local fails, checks = 0, 0
local function check(name, ok, info) checks += 1 if not ok then fails += 1 print("FALHOU  " .. name .. (info ~= nil and ("  |  " .. tostring(info)) or "")) end end

local T = require("./c_teste")("K1_patente")
local M = T.M

-- ===== 1 e 2. contas e servidor =====
local function world()
	local s = T.server({ studio = true, attrs = { Flag_Creatures = false, Flag_Happenings = false } })
	s.C = s.req("ReplicatedStorage/Shared/Configs/Renown")
	s.RR = s.req("ReplicatedStorage/Shared/Logic/RenownRules")
	s.NR = s.req("ReplicatedStorage/Shared/Logic/NoteRules")
	s.Schema = s.req("ReplicatedStorage/Shared/Logic/PlayerSchema")
	s.Flags = s.req("ReplicatedStorage/Shared/Configs/Flags")
	s.rs = s.node("ReplicatedStorage", "ReplicatedStorage", nil)
	return s
end
local function join(s, past)
	local pl = T.join(s)
	local slot = s.D.slot(pl)
	slot.tutorialDone, slot.trainer.past, slot.trainer.level = true, "cacador", past and past.level or 6
	s.D.push(pl) M.runFor(1)
	return pl, slot
end
local function heard(s, pl, kind) local out = {} for _, m in s.heard(pl, "Renown") do if not kind or m.d.s == kind then table.insert(out, m.d) end end return out end
local function push(s, pl) s.D.push(pl) M.runFor(1) end
-- leva a luta da pessoa ao fim
local function fight(s, pl, how)
	local C = s.R.CombatService
	local b = C.battleOf(pl)
	if not b then return nil end
	local q = b.byUser[pl.UserId]
	local t = 0
	while not b.done and t < 300 do
		if how == "win" then
			local e = b.enemy
			e.hp, e.shield = math.min(e.hp, 1), 0
		else
			q.hp = 1 for _, c in q.deck do c.hp = 1 end
			b.enemy.hp = b.enemy.maxHp
		end
		if b.phase == "player" and not q.mainDone then C.act(pl, { action = "Basic", battleId = b.id }) end
		M.runFor(0.5) t += 0.5
	end
	M.runFor(2)
	return b
end
local function atFire(s, pl) T.fire(s, pl) M.runFor(0.2) end
local function away(s, pl) s.go(pl, require("@lune/roblox").Vector3.new(200, 3, 200)) end
local function trial(s, pl) M.runFor(2.1) s.fire(pl, "RankTrial", true) M.runFor(1.5) return s.R.CombatService.battleOf(pl) end
-- enche o save até passar de "need" de Renome, sem mexer em patente
local function enough(s, slot, need)
	slot.renown.extra += math.max(0, need - s.RR.total(slot))
end

if not part or part == "contas" then
T.test("os textos e o catálogo", function()
	local s = world()
	local C, RR = s.C, s.RR
	T.eq(#C.Ranks, 8, "oito nomes")
	for i = 3, 8 do check("Prova do nome " .. i, C.Trials[i] ~= nil and C.Trials[i].show ~= nil and s.req("ReplicatedStorage/Shared/Configs/Cards").Species[C.Trials[i].show] ~= nil) end
	for i = 2, 8 do check("os degraus sobem " .. i, C.Ranks[i].need > C.Ranks[i - 1].need) end
	local bad = {}
	local function walk(x, path)
		if type(x) ~= "table" then return end
		if x.pt ~= nil or x.en ~= nil then
			if type(x.pt) ~= "string" or type(x.en) ~= "string" or x.pt == "" or x.en == "" then table.insert(bad, path) end
			-- quem joga não tem gênero
			for _, w in { "bem%-vindo", "pronto", "cansado", "sozinho" } do if type(x.pt) == "string" and x.pt:lower():find("%f[%a]" .. w .. "%f[%A]") then table.insert(bad, path .. " genero: " .. x.pt) end end
			return
		end
		for k, v in x do walk(v, path .. "." .. tostring(k)) end
	end
	walk({ C.Ranks, C.Sources, C.Trials, C.Daily, C.Weekly, C.Jobs, C.Text, C.Look }, "C")
	T.eq(#bad, 0, "texto nos dois idiomas: " .. table.concat(bad, ", "))
	local ids = {}
	for _, list in { C.Daily, C.Weekly, C.Jobs } do for _, d in list do check("recado único " .. d.id, not ids[d.id]) ids[d.id] = true end end
	-- aventura nova: zero Renome (a carta que veio junto não conta)
	local slot = s.Schema.newSlot("s", "a", 0)
	slot.album.captured.brasinha = 1
	T.eq(RR.total(slot), 0, "aventura nova nasce do zero")
	T.eq(RR.rank(slot), 1, "Ninguém")
	T.eq(RR.next(slot).togo, 40, "faltam 40")
	T.eq(RR.reached(0), 0, "nenhuma marca")
	T.eq(RR.reached(1e6), 14, "catorze marcas")
	slot.album.captured.gotinha = 1
	T.eq(RR.total(slot), 12, "espécie nova")
	T.eq(RR.reached(12), 1, "a primeira captura já dá um degrau")
	T.eq(RR.worth(slot, "boss"), 50, "vale o Chefe")
	slot.stats.bossWins = { boss1 = 3 }
	T.eq(RR.total(slot), 62, "Chefe conta uma vez")
	for _, look in RR.look(slot, 3) do check("onde buscar tem texto e valor", look.text.pt ~= "" and look.worth > 0) end
end)

T.test("save antigo e save torto", function()
	local s = world()
	local S = s.Schema
	local function heal(v)
		local a = S.newAccount(0)
		local x = S.newSlot("s", "a", 0) x.renown = v
		a.slots.s = x a.lastSlot = "s"
		S.migrate(a) S.fillDefaults(a)
		return a.slots.s.renown, a.slots.s
	end
	for i, bad in { nil :: any, "x", 7, {}, { rank = 99, step = -3, extra = 0 / 0, notes = "x", jobs = 4 }, { rank = 0, notes = { 7, {}, { id = 3 }, { id = "d_catch", n = "y" } }, big = "x", seen = "sim" }, { best = 1 / 0, day = -1 } } do
		local r, slot = heal(bad)
		local ok = type(r) == "table" and r.rank >= 1 and r.rank <= 8 and r.step >= 0 and r.extra == r.extra and type(r.notes) == "table" and type(r.jobs) == "table" and type(r.seen) == "boolean" and (r.big == nil or type(r.big.id) == "string")
		check("save torto " .. i .. " volta a servir", ok)
		check("e as contas não quebram " .. i, pcall(function() s.RR.total(slot) s.RR.look(slot) s.RR.pending(slot, 0) s.NR.open(slot) s.NR.fight(slot, { win = true }) end))
	end
end)

T.test("o resumo da luta adianta os recados certos", function()
	local s = world()
	local NR, S = s.NR, s.Schema
	local slot = S.newSlot("s", "a", 0)
	slot.renown.rank = 2
	slot.renown.notes = { { id = "d_water", n = 0 }, { id = "d_parry", n = 0 } }
	slot.renown.jobs = { { id = "j_night", n = 2 } }
	local done = NR.fight(slot, { win = true, element = "Water", parries = 5, night = true, hits = 0 })
	T.eq(#done, 1, "o serviço de noite fechou")
	T.eq(done[1].kind, "job", "é serviço")
	check("chegou outro serviço no lugar", slot.renown.jobs[1].id ~= "j_night" and slot.renown.jobs[1].n == 0)
	T.eq(slot.renown.notes[1].n, 1, "água")
	done = NR.fight(slot, { win = false, element = "Water", parries = 9 })
	T.eq(#done, 1, "Parry conta até perdendo")
	T.eq(#slot.renown.notes, 1, "o cumprido sai da lista")
	T.eq(slot.renown.notes[1].n, 1, "derrota não molha ninguém")
	-- três elementos: vinte lutas com um só não fecham a semana
	slot.renown.big = { id = "w_three", n = 0 }
	for _ = 1, 30 do NR.fight(slot, { win = true, element = "Fire" }) end
	check("um elemento só para uma antes do fim", slot.renown.big.n == 19 and not slot.renown.big.done)
	NR.fight(slot, { win = true, element = "Water" })
	check("dois ainda não", not slot.renown.big.done)
	NR.fight(slot, { win = true, element = "Wind" })
	check("três fecham", slot.renown.big.done == true)
end)
end

if not part or part == "servidor" then
T.test("marcas e Um Rosto: paga uma vez só", function()
	local s = world()
	local pl, slot = join(s)
	T.eq(slot.renown.rank, 1, "começa Ninguém")
	local gold, seals = slot.gold, slot.seals
	slot.album.captured.gotinha = 1 push(s, pl)
	T.eq(slot.gold - gold, 30, "marca paga")
	T.eq(slot.seals - seals, 1, "um Selo")
	push(s, pl) push(s, pl)
	T.eq(slot.gold - gold, 30, "não repete")
	slot.stats.bossWins.boss1 = 1 push(s, pl)
	T.eq(slot.renown.rank, 2, "Um Rosto chega sozinho")
	-- 62 de Renome: as duas marcas do 1º degrau (30 cada) + o prêmio do nome (60 de ouro e 2 Selos)
	T.eq(slot.gold - gold, 30 * 2 + 60, "ouro das marcas e do nome")
	T.eq(slot.seals - seals, 2 + 2, "Selos")
	T.eq(pl:GetAttribute("Rank"), 2, "os outros veem a patente")
	check("os Recados abriram", #slot.renown.notes == 3 and #slot.renown.jobs == 3, #slot.renown.notes .. " " .. #slot.renown.jobs)
	check("a tela soube", #heard(s, pl, "up") == 1 and #heard(s, pl, "mark") >= 1)
	local g2 = slot.gold
	T.eq(T.call(s, function() return s.D.reload(pl) end, 3), true, "volta")
	T.eq(s.D.slot(pl).gold, g2, "entrar de novo não paga de novo")
end)

T.test("chave desligada: nada acontece", function()
	local s = world()
	s.rs:SetAttribute("Flag_Renown", false)
	local pl, slot = join(s)
	local gold = slot.gold
	slot.stats.bossWins.boss1 = 1 push(s, pl)
	T.eq(slot.renown.rank, 1, "sem patente")
	T.eq(slot.gold, gold, "sem prêmio")
	T.eq(pl:GetAttribute("Rank"), nil, "sem nome em cima da cabeça")
	atFire(s, pl)
	T.eq(trial(s, pl), nil, "sem Prova")
	s.rs:SetAttribute("Flag_Renown", nil)
	push(s, pl)
	T.eq(slot.renown.rank, 2, "ligada de novo, paga o que ficou")
end)

T.test("a Prova: longe, sem Renome, na luta, perder e vencer", function()
	local s = world()
	local pl, slot = join(s, { level = 8 })
	atFire(s, pl)
	T.eq(trial(s, pl), nil, "sem Renome não há Prova")
	check("diz o porquê", heard(s, pl, "no")[1] and heard(s, pl, "no")[1].why == "noReady")
	enough(s, slot, 120) push(s, pl)
	T.eq(slot.renown.rank, 2, "o 3º nome espera a Prova")
	check("avisou que está pronta", #heard(s, pl, "ready") == 1)
	away(s, pl)
	T.eq(trial(s, pl), nil, "longe do fogo não começa")
	s.fire(pl, "RankTrial", { x = 1 }) M.runFor(2.5)
	T.eq(s.R.CombatService.battleOf(pl), nil, "pedido torto é recusado")
	atFire(s, pl)
	slot.materials.Fire = 4 slot.pouch.Water = 3 slot.stats.streak = 3
	local gold, seals, flask = slot.gold, slot.seals, slot.campfire.flask
	local b = trial(s, pl)
	check("a Prova começou", b ~= nil and b.spec.trial == true and b.enemy.species == "zunido")
	T.eq(s.Registry().CombatService.battleOf(pl) and b.enemy.level, slot.trainer.level, "no nível da pessoa")
	check("com a regra dela", b.tw and b.tw.id == "pressa" and b.tw.step == true)
	T.eq(trial(s, pl), b, "no meio dela não começa outra")
	fight(s, pl, "lose")
	T.eq(slot.gold, gold, "perder não custa ouro")
	T.eq(slot.seals, seals, "nem Selo")
	T.eq(slot.campfire.flask, flask, "nem Frasco")
	T.eq(slot.pouch.Water, 3, "nem bolsa")
	T.eq(slot.pouchRisk, false, "bolsa a salvo")
	T.eq(slot.stats.streak, 3, "nem a Sequência")
	T.eq(slot.renown.tries, 1, "contou a tentativa")
	check("a tela oferece de novo", #heard(s, pl, "lost") == 1)
	-- de novo, de onde estiver
	away(s, pl)
	check("de novo vale sem voltar ao fogo", trial(s, pl) ~= nil)
	gold, seals = slot.gold, slot.seals
	local wins = slot.stats.wins
	fight(s, pl, "win")
	T.eq(slot.renown.rank, 3, "Um Nome")
	T.eq(slot.gold - gold, 100, "100 de ouro, sem saque da luta")
	T.eq(slot.seals - seals, 3, "3 Selos")
	T.eq(slot.stats.wins, wins, "Prova não é vitória de mapa")
	T.eq(s.D.account(pl).cosmetics.r_nome, true, "título")
	T.eq(slot.look.title, "r_nome", "já aparece")
	atFire(s, pl)
	T.eq(trial(s, pl), nil, "a mesma Prova não paga duas vezes")
end)

T.test("as seis Provas começam e terminam", function()
	local s = world()
	local pl, slot = join(s, { level = 12 })
	local C = s.C
	enough(s, slot, 2000) push(s, pl)
	for rank = 3, 8 do
		atFire(s, pl)
		local b = trial(s, pl)
		check("Prova " .. rank .. " começa", b ~= nil)
		if not b then break end
		local t = C.Trials[rank]
		if t.twist then check("regra da " .. rank, b.tw and b.tw.id == t.twist) end
		if t.bossId then check("lembrança da " .. rank, b.enemy.isBoss and b.enemy.bossId == t.bossId) end
		if t.rule then T.eq(b.rule and b.rule.id, t.rule, "regra " .. rank) end
		local boss1, losses = slot.stats.bossWins.boss1 or 0, slot.stats.bossLosses.boss1 or 0
		fight(s, pl, "win")
		T.eq(slot.renown.rank, rank, "nome " .. rank)
		T.eq(slot.stats.bossWins.boss1 or 0, boss1, "não conta como Chefe")
		T.eq(slot.stats.bossLosses.boss1 or 0, losses, "nem derrota")
	end
	check("relíquia do Causo", slot.flags.relic_brasa == true)
	check("moldura da Cantiga", s.D.account(pl).cosmetics.r_cantiga == true)
	local shiny = 0
	for _, c in slot.cards do if c.shiny and c.origin == "patente" then shiny += 1 end end
	T.eq(shiny, 1, "uma carta brilhante no fim")
	T.eq(s.RR.next(slot), nil, "no último nome")
end)

T.test("Recados: uma luta de verdade adianta, paga uma vez e o relógio não engana", function()
	local s = world()
	local pl, slot = join(s, { level = 8 })
	local S = s.R.RenownService
	local day = 20000
	S.now = function() return day * 86400 + 100 end
	enough(s, slot, 40) push(s, pl)
	T.eq(slot.renown.rank, 2, "abertos")
	local r = slot.renown
	T.eq(#r.notes, 3, "três do dia")
	push(s, pl)
	T.eq(#r.notes, 3, "não chega de novo no mesmo dia")
	r.notes = { { id = "d_catch", n = 0 }, { id = "d_parry", n = 7 } }
	r.jobs = { { id = "j_vwater", n = 3 }, { id = "j_bossdry", n = 0 }, { id = "j_deep", n = 0 } }
	local gold, extra = slot.gold, r.extra
	local b = s.R.CombatService.begin({ pl }, { kind = "mob", species = "gotinha", level = 6 })
	check("a luta começou", b ~= nil)
	fight(s, pl, "win")
	local done = heard(s, pl, "done")
	check("o serviço da água fechou e pagou", #done == 1 and done[1].kind == "job", #done)
	T.eq(r.extra - extra, 2, "Renome do serviço")
	check("materiais no guardado", (slot.materials.Water or 0) >= 4)
	check("chegou outro serviço", r.jobs[1].id ~= "j_vwater")
	local seen = #heard(s, pl, "done")
	b = s.R.CombatService.begin({ pl }, { kind = "mob", species = "gotinha", level = 6 })
	fight(s, pl, "win")
	T.eq(#heard(s, pl, "done"), seen, "o mesmo serviço não paga de novo")
	-- aula e Prova não contam
	local n = r.jobs[2].n
	b = s.R.CombatService.begin({ pl }, { kind = "mob", species = "gotinha", level = 6, lesson = true })
	fight(s, pl, "win")
	T.eq(r.jobs[2].n, n, "aula não conta")
	-- trocar é de graça; pedido torto não faz nada
	local before = r.jobs[2].id
	s.fire(pl, "NoteSwap", 2) M.runFor(1)
	check("trocou", r.jobs[2].id ~= before)
	before = r.jobs[1].id
	for _, bad in { 0, 4, 1.5, "1", {}, true } do s.fire(pl, "NoteSwap", bad) M.runFor(0.6) end
	T.eq(r.jobs[1].id, before, "pedido torto recusado")
	-- o dia vira: chegam mais, até o limite; voltando o relógio, nada
	r.notes = { { id = "d_parry", n = 1 } }
	day += 1 push(s, pl)
	T.eq(#r.notes, 4, "três novos")
	day += 5 push(s, pl)
	T.eq(#r.notes, 6, "guarda até seis")
	T.eq(r.notes[1].id, "d_parry", "o antigo não some")
	r.notes = {}
	day -= 3 push(s, pl)
	T.eq(#r.notes, 0, "relógio atrasado não repete")
	-- o da semana chega com Assunto da Praça
	T.eq(r.big, nil, "ainda não")
	r.rank = 4 day += 10 push(s, pl)
	check("o da semana", r.big ~= nil and s.NR.ById[r.big.id] ~= nil)
	r.big = { id = "w_elite", n = 4 }
	gold = slot.gold
	local seals = slot.seals
	b = s.R.CombatService.begin({ pl }, { kind = "mob", species = "gotinha", level = 6, elite = "veloz" })
	fight(s, pl, "win")
	check("o da semana fechou", r.big.done == true)
	check("pagou 200 de ouro e 4 Selos", slot.gold - gold >= 200 and slot.seals - seals >= 4, (slot.gold - gold) .. " " .. (slot.seals - seals))
	check("e uma Lembrança na mesa", #slot.keep.offer > 0 or #slot.keep.have > 0)
	-- chave dos Recados desligada: a luta não mexe
	s.rs:SetAttribute("Flag_Notes", false)
	n = r.jobs[2].n
	local copy = r.jobs[2].id
	b = s.R.CombatService.begin({ pl }, { kind = "mob", species = "gotinha", level = 6 })
	fight(s, pl, "win")
	check("desligado não adianta", r.jobs[2].id == copy and r.jobs[2].n == n)
end)

T.test("o cenário patente deixa a um passo", function()
	local s = world()
	local pl, slot = join(s)
	local Sc = s.req("ServerScriptService/Server/Tests/Scenarios")
	local fx = s.node("ReplicatedStorage", "ReplicatedStorage", nil)
	local function run(to, short)
		fx:SetAttribute("FxRank", to) fx:SetAttribute("FxRankShort", short)
		local out = T.call(s, function() return Sc.patente(s.R, pl) end, 2)
		return s.D.slot(pl), out
	end
	local x, out = run(nil, nil)
	check("Prova pronta por padrão", x.renown.rank == 2 and s.RR.ready(x) == 3, out)
	x = run(3, true)
	check("a um passo", x.renown.rank == 2 and not s.RR.ready(x) and s.RR.next(x).togo == 10, s.RR.next(x).togo)
	x = run(1)
	check("do zero, com o cartão", x.renown.rank == 1 and x.renown.seen == false)
	for to = 4, 8 do x = run(to) check("Prova pronta " .. to, x.renown.rank == to - 1 and s.RR.ready(x) == to, x.renown.rank) end
	check("e dá para lutar", trial(s, pl) ~= nil)
end)

T.test("na fila: a ordem, sem segredo entregue", function()
	local s = world()
	local S = s.Schema
	local slot = S.newSlot("s", "a", 0)
	T.eq(#s.RR.pending(slot, 0), 0, "antes da aula, nada")
	slot.tutorialDone = true
	local q = s.RR.pending(slot, 0)
	T.eq(#q, 1, "aventura nova mostra só o próximo degrau")
	check("e é o degrau", q[1].text.pt:find("40") and q[1].text.pt:find("Um Rosto"), q[1].text.pt)
	slot.renown.rank = 2
	slot.stats.bossWins = { boss1 = 1 }
	slot.renown.extra = 200
	slot.renown.notes = { { id = "d_parry", n = 1 } }
	q = s.RR.pending(slot, 0)
	check("a Prova vem primeiro", q[1].text.pt:find("Prova pronta"), q[1].text.pt)
	check("no máximo três", #q <= 3)
	for _, l in q do check("nada de achado escondido", not l.text.pt:find("Baú") and not l.text.pt:find("Achado"), l.text.pt) end
	-- cabe na fogueira (caixa de 300 no celular) e o cartão do título (170)
	local F = require("./D_tela")
	for _, rank in s.C.Ranks do
		for _, lang in { "pt", "en" } do
			check("o nome cabe no cartão do título: " .. rank.name[lang], F.wide(rank.name[lang], 13, "GothamBold") <= 168, F.wide(rank.name[lang], 13, "GothamBold"))
			for _, f in { s.C.Text.qTogo, s.C.Text.qTrial } do
				local line = f[lang]:gsub("%%d", "999"):gsub("%%s", rank.name[lang])
				local n = F.lines(line, 13, "GothamMedium", 250)
				check("linha da fila em até 2 linhas: " .. line, n <= 2, n)
			end
		end
	end
	-- no painel do mundo o nome tem a linha dele (144) e "falta N" vai dentro da barra
	for i, rank in s.C.Ranks do
		for _, lang in { "pt", "en" } do
			check(("nome inteiro no painel: %s (%s)"):format(rank.name[lang], lang), F.wide(rank.name[lang], 11, "GothamBold") <= 142, F.wide(rank.name[lang], 11, "GothamBold"))
			if i < 8 then check("o que falta cabe na barra", F.wide(s.C.Text.short[lang]:format(s.C.Ranks[i + 1].need - rank.need), 11, "GothamBold") <= 138) end
		end
	end
	for _, d in s.C.Daily do for _, lang in { "pt", "en" } do local n = F.lines(d.text[lang], 13, "GothamMedium", 546) check("recado em até 2 linhas: " .. d.id, n <= 2, n) end end
	for _, d in s.C.Jobs do for _, lang in { "pt", "en" } do local n = F.lines(d.text[lang], 13, "GothamMedium", 480) check("serviço em até 2 linhas: " .. d.id, n <= 2, n) end end
end)
end

-- ===== 3. as telas, com o controle de verdade =====
if not part or part == "telas" then
	local A = require("./D_apoio")
	local X, Tela = A.X, A.Tela
	local V3 = require("@lune/roblox").Vector3
	local function shown(d, txt)
		Tela.layout(d)
		for _, o in d.pg:GetDescendants() do
			if (o.ClassName == "TextLabel" or o.ClassName == "TextButton") and type(o.Text) == "string" and o.Text:find(txt, 1, true) and Tela.shown(o) then return true end
		end
		return false
	end
	local function named(o, n) for _, c in o:GetChildren() do if c.Name == n then return c end local r = named(c, n) if r then return r end end return nil end
	local function audit(d, where, only)
		for _, e in Tela.audit(d, only) do check("vistoria " .. where, false, e) end
	end
	local function run(secs) A.wait(secs) end
	-- FOTO=<pasta> grava as telas em página (o navegador fotografa, como em D_foto.sh)
	local foto = process.env.FOTO
	local function snap(d, name, size) if foto then Tela.layout(d) A.save(d, foto .. "/" .. name .. "_" .. size[1] .. ".html") end end
	for _, size in { { 666, 374, "pt-br" }, { 1334, 750, "en-us" } } do
		local tag = size[1] .. " " .. size[3]
		local svc
		local d = A.new({ w = size[1], h = size[2], players = { { level = 8, deck = { "brasinha", "bolha", "zunido" }, past = "cacador", locale = size[3], ladder = true } },
			server = function(_, _, srv)
				svc = srv("Plugins/RenownService")
				srv("Core/Registry").RenownService = svc
				svc.init()
				K_spawn = require("./telas").K.spawn
				K_spawn(svc.start)
			end })
		local pl = d.me
		pl.account.settings.language = if size[3] == "en-us" then "en" else "pt"
		pl.slot.road = { seen = {}, last = 0 }
		d.G.Data.push(pl)
		local en = size[3] == "en-us"
		run(3)
		check(tag .. ": o cartão da escada aparece", named(d.pg, "Card") ~= nil and shown(d, if en then "FROM NOBODY" else "DE NINGUÉM"))
		audit(d, tag .. " cartão", { RenownCard = true })
		snap(d, "card", size)
		local go = d.findBtn(if en then "^Let's go" else "^Bora")
		check(tag .. ": botão do cartão", go ~= nil)
		if go then d.click(go) end
		run(2)
		check(tag .. ": o cartão fecha e anota", named(d.pg, "Card") == nil and pl.slot.renown.seen == true and pl:GetAttribute("Dialog") == nil)
		-- o painel do mundo: a patente sempre à vista
		check(tag .. ": a patente no painel", shown(d, if en then "Nobody" else "Ninguém") and shown(d, if en then "to go" else "falta"))
		audit(d, tag .. " painel", { WorldHud = true })
		snap(d, "hud", size)
		local open = named(d.pg, "Open")
		check(tag .. ": o painel abre o Meu Caminho", open ~= nil)
		if open then d.click(open) end
		run(1.5)
		local win = named(d.pg, "Window")
		check(tag .. ": Meu Caminho aberto", win ~= nil and pl:GetAttribute("Dialog") == true and shown(d, if en then "My Path" else "Meu Caminho"))
		audit(d, tag .. " caminho", { PathScreen = true })
		snap(d, "path", size)
		local tab = named(d.pg, "Tab_notes")
		if tab then d.click(tab) end
		run(0.6)
		check(tag .. ": Recados trancados antes da hora", shown(d, if en then "open once" else "abrem quando"))
		local close = named(d.pg, "Close")
		if close then d.click(close) end
		run(0.6)
		check(tag .. ": fecha e solta", named(d.pg, "Window") == nil and pl:GetAttribute("Dialog") == nil)
		-- sobe: Um Rosto, com faixa e Recados abertos
		pl.slot.renown.extra = 62
		d.G.Data.push(pl)
		run(2.5)
		check(tag .. ": a faixa do nome novo", shown(d, if en then "A FACE" else "UM ROSTO"))
		audit(d, tag .. " faixa", { RenownBanner = true, WorldHud = true })
		snap(d, "banner", size)
		run(8)
		local o2 = named(d.pg, "Open")
		if o2 then d.click(o2) end
		run(1.2)
		local tab2 = named(d.pg, "Tab_notes")
		if tab2 then d.click(tab2) end
		run(0.8)
		check(tag .. ": os recados do dia e os serviços", named(d.pg, "Daily_1") ~= nil and named(d.pg, "Job_1") ~= nil)
		audit(d, tag .. " recados", { PathScreen = true })
		snap(d, "notes", size)
		local swap = named(d.pg, "Swap")
		check(tag .. ": botão de trocar", swap ~= nil)
		close = named(d.pg, "Close") if close then d.click(close) end run(0.8)
		-- Prova pronta: o objetivo, a tela da Prova e a luta
		pl.slot.renown.extra = 130
		d.G.Data.push(pl)
		run(6)
		check(tag .. ": o objetivo é a Prova", shown(d, if en then "Trial ready" else "Prova pronta"))
		audit(d, tag .. " objetivo com prova", { WorldHud = true })
		snap(d, "goal", size)
		d.root(pl).Position = d.G.W.req(d.G.W.node("ReplicatedStorage", "ReplicatedStorage", nil).Shared.Configs.World).Fires.village.pos + V3.new(3, 3, 0)
		run(0.5)
		o2 = named(d.pg, "Open")
		if o2 then d.click(o2) end
		run(1.2)
		check(tag .. ": a tela da Prova", named(d.pg, "Fight") ~= nil and shown(d, if en then "Trial of the Name" else "Prova do Nome"))
		audit(d, tag .. " prova", { PathScreen = true })
		snap(d, "trial", size)
		local f = named(d.pg, "Fight")
		if f then d.click(f) end
		run(5)
		check(tag .. ": a Prova começou", pl:GetAttribute("InBattle") ~= nil and named(d.pg, "Window") == nil)
		check(tag .. ": sem erro nas telas", #A.errors(d) == 0, table.concat(A.errors(d), "\n"):sub(1, 900))
	end
end

if fails > 0 then T.bad += fails end
print(("K1 verificações: %d, %d falhas"):format(checks, fails))
T.done()
