--!nocheck
-- Obra C: grupo, Memoria do Dia (regra, placar, premio), Album, codigos, indicacao, metricas e loja com servidores de verdade. uso: lune run c_grupo [parte]
math.randomseed(14)
local T = require("./c_teste")("c_grupo")
local M, test, eq = T.M, T.test, T.eq
local V3 = require("@lune/roblox").Vector3
local EPOCH = 1766600000
local function now() return EPOCH + math.floor(M.clock) + (M.skip or 0) end
local function party(s, a, b) s.fire(a, "PartyInvite", { userId = b.UserId }) M.runFor(0.5) s.fire(b, "PartyAccept", true) M.runFor(4) end
-- troca a luta de verdade por uma que termina quando o teste manda
local function fakeFight(s)
	local C = s.R.CombatService
	local f = {}
	C.begin = function(g, spec)
		f.group, f.spec = g, spec
		for _, p in g do if p:GetAttribute("InBattle") then return nil end end
		for _, p in g do p:SetAttribute("InBattle", "luta") end
		return { id = "luta" }
	end
	function f.finish(result, turns, eligible)
		local el = eligible or {}
		if not eligible then for _, p in f.group do el[p.UserId] = true end end
		for _, p in f.group do p:SetAttribute("InBattle", nil) end
		M.spawn(s, function() f.spec.onEnd(result, { turn = turns, eligible = el }) end)
		M.runFor(1)
	end
	return f
end

-- ===== Grupo =====
test("convite de longe: resposta para os dois e quem aceita aparece na fogueira do lider", function()
	local s = T.server()
	local a, b = T.join(s, nil, { name = "Ana" }), T.join(s, nil, { name = "Beto" })
	T.fire(s, a, "ruins") s.go(b, V3.new(180, 3, 10))
	s.fire(a, "PartyInvite", { userId = b.UserId }) M.runFor(0.5)
	eq(T.keys(s, a, "PartyNotice"), "sent", "quem chamou ve que saiu") eq(T.last(s, a, "PartyNotice").name, "Beto", "para quem")
	local inv = T.last(s, b, "PartyInvited") eq(inv.from, "Ana", "quem chama") eq(inv.userId, a.UserId, "conta") eq(inv.seconds, 60, "prazo")
	s.fire(b, "PartyAccept", true) M.runFor(4)
	eq(T.keys(s, a, "PartyNotice"), "sent joined", "avisa o lider") eq(T.last(s, b, "PartyNotice").key, "joined", "e quem entrou")
	local W = s.req("ReplicatedStorage/Shared/Configs/World")
	assert((T.at(b) - W.Fires.ruins.pos).Magnitude < 16, "apareceu na fogueira: " .. tostring(T.at(b)))
	local st = T.last(s, b, "PartyState")
	eq(#st.members, 2, "dois") eq(st.leader, a.UserId, "lider") eq(st.members[1].level, 1, "nivel") eq(st.members[1].leader, true, "marca do lider") eq(st.members[2].inBattle, false, "fora de luta")
	eq(a:GetAttribute("PartyId"), b:GetAttribute("PartyId"), "mesmo grupo") eq(#s.R.PartyService.group(a), 2, "lutam juntos") eq(s.R.PartyService.sizeOf(b), 2, "tamanho")
	-- o painel do grupo acompanha nivel e luta
	T.clear(a) b:SetAttribute("InBattle", "x") b:SetAttribute("Level", 7) M.runFor(0.5)
	eq(#s.heard(a, "PartyState"), 1, "uma atualizacao so") eq(T.last(s, a, "PartyState").members[2].inBattle, true, "lutando") eq(#s.R.PartyService.group(a), 1, "quem luta nao entra em outra") eq(#s.R.PartyService.nearParty(a, 40), 2, "mas esta perto")
	b:SetAttribute("InBattle", nil)
	-- longe nao entra na luta
	s.go(b, V3.new(180, 3, 10)) eq(#s.R.PartyService.group(a), 1, "longe") eq(#s.R.PartyService.nearParty(a, 40), 1, "longe")
end)

test("quem aceita lutando vai para a fogueira quando a luta acaba; lider lutando manda para a ultima fogueira dele", function()
	local s = T.server()
	local a, b = T.join(s), T.join(s)
	local W = s.req("ReplicatedStorage/Shared/Configs/World")
	T.fire(s, a, "ruins") s.fire(a, "CampRest", true) M.runFor(0.5)
	s.fire(a, "PartyInvite", { userId = b.UserId }) M.runFor(0.3)
	s.go(b, V3.new(180, 3, 10)) b:SetAttribute("InBattle", "x")
	s.go(a, V3.new(100, 3, 60)) a:SetAttribute("InBattle", "y")
	s.fire(b, "PartyAccept", true) M.runFor(4)
	eq(T.at(b), V3.new(180, 3, 10), "a luta nao e interrompida")
	b:SetAttribute("InBattle", nil) M.runFor(5)
	assert((T.at(b) - W.Fires.ruins.pos).Magnitude < 16, "depois vai para a fogueira do lider")
end)

test("recusas do convite, recusa da pessoa, convite vencido, sair e tirar", function()
	local s = T.server()
	local a, b, c = T.join(s, nil, { name = "Ana" }), T.join(s, nil, { name = "Beto" }), T.join(s, nil, { name = "Caio" })
	s.fire(a, "PartyInvite", { userId = b.UserId }) M.runFor(1)
	eq(T.ask(s, c, "PartyInvite", { userId = b.UserId }, "PartyNotice").key, "busy", "um convite por vez")
	s.fire(b, "PartyDecline", true) M.runFor(0.5) eq(T.last(s, a, "PartyNotice").key, "declined", "soube que nao") eq(T.last(s, a, "PartyNotice").name, "Beto", "quem")
	eq(T.ask(s, a, "PartyInvite", { userId = b.UserId }, "PartyNotice").key, "busy", "sem insistir")
	s.fire(c, "PartyInvite", { userId = b.UserId }) M.runFor(62)
	eq(T.last(s, c, "PartyNotice").key, "expired", "venceu sem resposta")
	eq(T.ask(s, b, "PartyAccept", true, "PartyNotice").key, "expired", "tarde demais") eq(s.R.PartyService.sizeOf(b), 1, "nao entrou")
	party(s, a, b) party(s, a, c)
	eq(s.R.PartyService.sizeOf(a), 3, "tres") eq(T.ask(s, b, "PartyInvite", { userId = c.UserId }, "PartyNotice").key, "notLeader", "so o lider chama")
	eq(T.ask(s, b, "PartyRemove", { userId = c.UserId }, "PartyNotice").key, "notLeader", "so o lider tira") eq(s.R.PartyService.sizeOf(a), 3, "ficou")
	c:SetAttribute("InBattle", "x") M.runFor(1) eq(T.ask(s, a, "PartyRemove", { userId = c.UserId }, "PartyNotice").key, "busy", "no meio da luta nao") c:SetAttribute("InBattle", nil) M.runFor(1)
	T.clear(b) s.fire(a, "PartyRemove", { userId = c.UserId }) M.runFor(0.5)
	eq(T.last(s, c, "PartyNotice").key, "removed", "avisa quem saiu") eq(#T.last(s, c, "PartyState").members, 0, "painel vazio") eq(c:GetAttribute("PartyId"), nil, "sem marca") eq(T.last(s, b, "PartyNotice").key, "left", "os outros sabem")
	-- lider sai do jogo: quem sobra fica sozinho e livre
	s.leave(a) M.runFor(1) eq(s.R.PartyService.sizeOf(b), 1, "sozinho") eq(b:GetAttribute("PartyId"), nil, "livre") party(s, b, c) eq(s.R.PartyService.sizeOf(b), 2, "e pode chamar")
	for _, bad in { { userId = "x" }, { userId = 0 / 0 }, { userId = 1.5 }, {}, true, { userId = b.UserId } } do T.clear(b) M.runFor(1) s.fire(b, "PartyInvite", bad) s.fire(b, "PartyRemove", bad) M.runFor(0.3) eq(#s.heard(b, "PartyNotice"), 0, "pedido torto") end
end)

test("refeicao vale para o grupo na fogueira e so um paga", function()
	local s = T.server()
	local a, b, c = T.join(s), T.join(s), T.join(s)
	party(s, a, b) party(s, a, c)
	for _, p in { a, b, c } do s.D.slot(p).trainer.level = 6 end
	T.fire(s, a) T.fire(s, b) s.go(c, V3.new(150, 3, 0))
	local ga, gb = s.D.slot(a).gold, s.D.slot(b).gold
	T.clear(b)
	eq(T.ask(s, a, "Cook", { id = "stew" }, "TrainerNotice").key, "cooked", "cozinhou")
	eq(s.D.slot(b).campfire.meal.id, "stew", "o amigo comeu") eq(T.last(s, b, "TrainerNotice").key, "cooked", "e soube") eq(s.D.slot(c).campfire.meal, nil, "quem esta longe nao")
	eq(s.D.slot(a).gold, ga - 30, "um paga") eq(s.D.slot(b).gold, gb, "o outro nao")
	M.runFor(1) eq(T.ask(s, b, "Cook", { id = "tea" }, "TrainerNotice").key, "cooked", "o amigo faz cha") eq(s.D.slot(a).campfire.meal.id, "stew", "o ensopado de quem ja comeu fica") eq(s.D.slot(b).campfire.meal.id, "tea", "o dele muda")
	-- sozinho continua igual
	s.fire(a, "PartyLeave", true) M.runFor(1) eq(T.ask(s, a, "Cook", { id = "stew" }, "TrainerNotice").key, "cooked", "sozinho")
end)

-- ===== Memoria do Dia =====
test("regra do dia, trava, longe, premio uma vez e marca", function()
	local s = T.server()
	local a = T.join(s, nil, { name = "Ana" })
	local slot = s.D.slot(a)
	local f = fakeFight(s)
	local Rules = s.req("ReplicatedStorage/Shared/Logic/DailyRules")
	T.fire(s, a)
	local d = T.ask(s, a, "DailyStart", { info = true }, "DailyInfo", 2)
	local day = now() // 86400
	local t = Rules.today(day)
	eq(d.bossId, t.boss, "o Chefe do dia") eq(d.rule.id, t.rule.id, "a regra do dia") assert(d.rule.name.pt ~= "" and d.rule.desc.en ~= "" and d.boss.en ~= "", "duas linguas") eq(d.level, t.level, "nivel")
	eq(d.locked, "level", "trancada") eq(d.claimed, false, "nao pegou") eq(d.size, 1, "sozinho") eq(d.prize.gold, 300, "premio") eq(d.prize.seals, 3, "premio") eq(d.boardAll, true, "placar geral") assert(d.endsIn > 0 and d.endsIn <= 86400, "quanto falta")
	M.runFor(2) eq(T.ask(s, a, "DailyStart", true, "TrainerNotice").key, "dailylocked", "ainda nao") eq(f.spec, nil, "nem comecou")
	slot.trainer.level = 6
	s.go(a, V3.new(150, 3, 0)) M.runFor(2) eq(T.ask(s, a, "DailyStart", true, "TrainerNotice").key, "far", "longe")
	T.fire(s, a) M.runFor(2) s.fire(a, "DailyStart", true) M.runFor(0.5)
	eq(f.spec.rule.id, t.rule.id, "a luta recebe a regra") eq(f.spec.comboSeed, t.seed, "e a semente do dia") eq(f.spec.daily, true, "diaria") eq(f.spec.prizeFor[a.UserId].gold, 300, "premio na tela do fim")
	local g, se = slot.gold, slot.seals
	f.finish("Defeat", 20) eq(slot.gold, g, "perder nao paga") eq(next(slot.daily.scores), nil, "nem marca")
	M.runFor(2) s.fire(a, "DailyStart", true) M.runFor(0.5) f.finish("Victory", 12)
	eq(slot.gold, g + 300, "ouro") eq(slot.seals, se + 3, "selos") eq(slot.daily.scores[day .. "_1"], 12, "marca")
	M.runFor(2) s.fire(a, "DailyStart", true) M.runFor(0.5) eq(f.spec.prizeFor[a.UserId], nil, "hoje ja pegou") f.finish("Victory", 9)
	eq(slot.gold, g + 300, "sem segundo premio") eq(slot.daily.scores[day .. "_1"], 9, "marca melhor") M.runFor(2)
	s.fire(a, "DailyStart", true) M.runFor(0.5) f.finish("Victory", 30) eq(slot.daily.scores[day .. "_1"], 9, "a pior nao apaga")
	d = T.ask(s, a, "DailyStart", { info = true }, "DailyInfo", 2)
	eq(d.claimed, true, "ja pegou") eq(d.best, 9, "sua marca") eq(d.locked, nil, "aberta") eq(d.board[1].name, "Ana", "no placar") eq(d.board[1].turns, 9, "com 9")
	-- quem nao jogou metade nao ganha
	slot.daily.lastClaim = nil M.runFor(2) s.fire(a, "DailyStart", true) M.runFor(0.5) g = slot.gold f.finish("Victory", 3, {}) eq(slot.gold, g, "so olhou") eq(slot.daily.scores[day .. "_1"], 9, "sem marca")
end)

test("placar e o mesmo em todos os servidores, separado por tamanho de grupo, com poucos pedidos", function()
	M.ordered = {}
	local s, z = T.server(), T.server()
	local a, b, c = T.join(s, nil, { name = "Ana" }), T.join(s, nil, { name = "Beto" }), T.join(z, nil, { name = "Caio" })
	for _, x in { { s, a }, { s, b }, { z, c } } do x[1].D.slot(x[2]).trainer.level = 6 T.fire(x[1], x[2]) end
	local fs, fz = fakeFight(s), fakeFight(z)
	s.fire(a, "DailyStart", true) M.runFor(0.5) fs.finish("Victory", 8)
	z.fire(c, "DailyStart", true) M.runFor(0.5) fz.finish("Victory", 6)
	party(s, a, b) s.fire(a, "DailyStart", true) M.runFor(0.5) eq(#fs.group, 2, "dois") fs.finish("Victory", 4)
	M.runFor(65)
	local d = T.ask(z, c, "DailyStart", { info = true }, "DailyInfo", 3)
	eq(#d.board, 2, "sozinhos dos dois servidores") eq(d.board[1].name, "Caio", "6 turnos") eq(d.board[2].name, "P" .. a.UserId, "nome de quem esta em outro servidor") eq(d.board[2].turns, 8, "8 turnos") eq(d.boardAll, true, "geral")
	d = T.ask(s, a, "DailyStart", { info = true }, "DailyInfo", 3) eq(d.size, 2, "em dupla") eq(#d.board, 2, "placar de dupla: os dois") eq(d.board[1].turns, 4, "4 turnos") eq(d.best, 4, "marca de dupla")
	-- 60 pessoas abrindo a tela sem parar nao viram 60 leituras
	local r0 = M.orderedReads
	for _ = 1, 25 do z.fire(c, "DailyStart", { info = true }) M.runFor(1.1) end
	assert(M.orderedReads - r0 <= 1, "leituras: " .. M.orderedReads - r0)
end)

test("placar fora do ar: mostra o deste servidor, avisa, e a marca chega depois", function()
	M.ordered = {}
	local s = T.server()
	local a = T.join(s, nil, { name = "Ana" })
	s.D.slot(a).trainer.level = 6 T.fire(s, a)
	local f = fakeFight(s)
	M.falha.ordered = 1000
	s.fire(a, "DailyStart", true) M.runFor(0.5) f.finish("Victory", 7) M.runFor(30)
	local d = T.ask(s, a, "DailyStart", { info = true }, "DailyInfo", 3)
	eq(d.boardAll, false, "avisa que e so daqui") eq(d.board[1].turns, 7, "marca deste servidor") eq(d.claimed, true, "o premio nao depende do placar")
	M.falha.ordered = 0 M.runFor(65)
	T.ask(s, a, "DailyStart", { info = true }, "DailyInfo", 3) M.runFor(65)
	d = T.ask(s, a, "DailyStart", { info = true }, "DailyInfo", 3) eq(d.boardAll, true, "voltou") eq(M.ordered.cardsParry_Dia_1["u_" .. a.UserId] % 1000, 7, "a marca foi mandada de novo")
end)

test("vira o dia com o servidor aberto: aviso, placar vazio, premio de novo, e a luta comecada ontem conta para ontem", function()
	M.skip = 86400 - now() % 86400 - 40 -- faltam 40 s para a meia-noite
	M.ordered = {}
	local s = T.server()
	local a = T.join(s, nil, { name = "Ana" })
	local slot = s.D.slot(a) slot.trainer.level = 6 T.fire(s, a)
	local f, heard = fakeFight(s), {}
	s.req("ServerScriptService/Server/Core/EventBus").on("DayChanged", function(d) table.insert(heard, d) end)
	local day = now() // 86400
	slot.daily.scores[(day - 5) .. "_1"] = 3
	s.fire(a, "DailyStart", true) M.runFor(60)
	eq(now() // 86400, day + 1, "virou o dia no meio da luta") eq(#heard, 1, "um aviso") eq(heard[1], day + 1, "do dia novo")
	f.finish("Victory", 5)
	eq(slot.daily.lastClaim, day, "vale o dia do comeco") eq(slot.daily.scores[day .. "_1"], 5, "marca de ontem") eq(slot.daily.scores[(day - 5) .. "_1"], nil, "marcas velhas saem do save")
	M.runFor(65)
	local d = T.ask(s, a, "DailyStart", { info = true }, "DailyInfo", 3) eq(#d.board, 0, "placar de hoje vazio") eq(d.best, nil, "sem marca hoje") eq(d.claimed, false, "premio de novo")
	local t = s.req("ReplicatedStorage/Shared/Logic/DailyRules").today(day + 1) eq(d.rule.id, t.rule.id, "a regra de hoje")
	local g = slot.gold M.runFor(2) s.fire(a, "DailyStart", true) M.runFor(0.5) f.finish("Victory", 7) eq(slot.gold, g + 300, "dia novo, premio novo")
	d = T.ask(s, a, "DailyStart", { info = true }, "DailyInfo", 3) eq(d.board[1].turns, 7, "marca de hoje, mesmo pior que a de ontem")
	M.runFor(5) eq(M.ordered.cardsParry_Dia_1["u_" .. a.UserId], (day + 1) * 1000 + 7, "uma linha por conta, a de hoje")
end)

-- ===== Album =====
test("metas do Album pagam uma vez, ate para quem ja tinha as especies", function()
	local s = T.server()
	local a = T.join(s)
	local slot, acc = s.D.slot(a), s.D.account(a)
	local order = s.req("ReplicatedStorage/Shared/Configs/Cards").Order
	local function has(n) for i = 1, n do slot.album.captured[order[i]] = 1 slot.album.seen[order[i]] = true end s.D.touch(a) M.runFor(1.5) end
	local se = slot.seals
	has(4) eq(slot.seals, se, "4 ainda nao")
	T.clear(a) has(5) eq(slot.seals, se + 5, "5 selos") local n = T.last(s, a, "TrainerNotice") eq(n.key, "goal", "aviso") eq(n.extra, 5, "qual meta")
	s.D.touch(a) M.runFor(1) eq(slot.seals, se + 5, "uma vez so")
	a:SetAttribute("InBattle", "x") T.clear(a) has(20)
	for _, id in { "colecionador", "manto", "dourada" } do eq(acc.cosmetics[id], true, id) end eq(#s.heard(a, "TrainerNotice"), 0, "no meio da luta o aviso espera")
	a:SetAttribute("InBattle", nil) M.runFor(2) eq(#s.heard(a, "TrainerNotice"), 3, "tres avisos depois")
	slot.album.captured.inventada = 1 eq(s.R.AlbumService.count(slot), 20, "especie que nao existe nao conta")
	-- outra aventura tem as suas metas
	s.fire(a, "RequestSelectSlot", { id = "slot2", create = true }) M.runFor(1.5) eq(next(s.D.slot(a).album.goals), nil, "zero na aventura nova")
end)

test("rastrear especie vista e marcar o que ja viu no menu", function()
	local s = T.server()
	local a = T.join(s)
	local slot = s.D.slot(a)
	eq(T.ask(s, a, "TrackSpecies", { id = "bolha" }, "TrainerNotice").key, "locked", "nunca viu") slot.album.seen.bolha = true
	local n = T.ask(s, a, "TrackSpecies", { id = "bolha" }, "TrainerNotice") eq(n.key, "tracked", "segue") eq(n.extra, "bolha", "qual") eq(slot.album.tracked, "bolha", "gravado")
	eq(T.ask(s, a, "TrackSpecies", { id = false }, "TrainerNotice").key, "untracked", "parou") eq(slot.album.tracked, nil, "limpo")
	s.fire(a, "MarkSeen", { key = "trainer" }) M.runFor(0.3) eq(slot.novelty.trainer, nil, "fechado nao marca")
	slot.trainer.level = 2 s.fire(a, "MarkSeen", { key = "trainer" }) M.runFor(0.3) eq(slot.novelty.trainer, true, "visto")
	s.fire(a, "MarkSeen", { key = "lixo_inventado" }) M.runFor(0.3) eq(slot.novelty.lixo_inventado, nil, "chave inventada nao entra no save")
end)

-- ===== Codigos =====
test("codigo: uma vez por conta, prazo, palpite demais e chave", function()
	local s = T.server()
	local a = T.join(s)
	local CS = s.R.CodeService
	CS.Codes.VELHO = { seals = 9, ends = now() - 5 }
	local function code(c) M.runFor(1.1) return T.ask(s, a, "RedeemCode", { code = c }, "CodeResult") end
	local se = s.D.slot(a).seals
	eq(code("nao existe").why, "none", "nao existe") eq(code("VELHO").why, "late", "passou do prazo")
	local r = code(" faisca-50 ") eq(r.ok, true, "maiuscula, espaco e traco tanto faz") eq(r.seals, 5, "premio") eq(r.cosmetic, "pioneiro", "visual") eq(s.D.slot(a).seals, se + 5, "recebeu") eq(s.D.account(a).cosmetics.pioneiro, true, "titulo")
	eq(code("FAISCA50").why, "used", "uma vez") s.fire(a, "RequestSelectSlot", { id = "slot2", create = true }) M.runFor(1.5) eq(code("FAISCA50").why, "used", "vale a conta, nao a aventura")
	-- o que ele usou fica depois de sair
	s.leave(a) M.runFor(2) local again = T.join(s, a.UserId) M.runFor(1.1) eq(T.ask(s, again, "RedeemCode", { code = "FAISCA50" }, "CodeResult").why, "used", "gravado")
	-- adivinhar em serie para de funcionar
	a = again for i = 1, 10 do code("chute" .. i) end CS.Codes.NOVO = { seals = 1 } eq(code("NOVO").why, "none", "depois de 8 erros espera") M.runFor(301) eq(code("NOVO").ok, true, "5 minutos depois pode")
end)

-- ===== Indicacao =====
local function finish(s, pl) s.D.slot(pl).contracts.lagoa = { state = "done" } s.D.touch(pl) M.runFor(3) end
test("indicacao: quem trouxe ganha no mesmo servidor, em outro e fora do jogo", function()
	local s, z = T.server(), T.server()
	local host = T.join(s, nil, { name = "Ana" })
	T.fire(s, host, "ruins")
	local W = s.req("ReplicatedStorage/Shared/Configs/World")
	-- mesmo servidor: nasce ao lado de quem chamou
	local f1 = T.join(s, nil, { ref = host.UserId }) s.R.WorldSpawns.calm(f1, 600) s.R.WorldSpawns.calm(host, 600) M.runFor(4) -- sem criatura por perto: lutando, o aviso espera a luta acabar
	assert((T.at(f1) - W.Fires.ruins.pos).Magnitude < 16, "ao lado do amigo") T.ask(s, f1, "RequestSelectSlot", { id = "slot1" }, "SlotResult", 3) assert((T.at(f1) - W.Fires.ruins.pos).Magnitude < 16, "tocar em JOGAR nao tira de perto do amigo") M.runFor(22) eq(s.D.account(f1).referrals.by, host.UserId, "ligado")
	local hs, fs = s.D.slot(host).seals, s.D.slot(f1).seals
	T.clear(f1) finish(s, f1) eq(s.D.slot(f1).seals, fs + 5, "o amigo ganha na hora") assert(T.last(s, f1, "WorldNotice").text.en:find("Seals"), "aviso proprio") eq(s.D.account(f1).cosmetics.danca, true, "e o gesto")
	M.runFor(60) eq(s.D.slot(host).seals, hs + 5, "quem chamou tambem") local c = s.D.account(host).cosmetics eq(c.guia, true, "titulo") eq(c.danca, true, "gesto") eq(T.last(s, host, "TrainerNotice").key, "referral", "aviso") eq(T.last(s, host, "TrainerNotice").extra.n, 1, "quantos")
	finish(s, f1) M.runFor(60) eq(s.D.slot(host).seals, hs + 5, "uma vez")
	-- outro servidor
	local f2 = T.join(z, nil, { ref = host.UserId }) M.runFor(2) finish(z, f2) M.runFor(60) eq(s.D.slot(host).seals, hs + 10, "de outro servidor")
	-- fora do jogo: o premio espera
	s.leave(host) M.runFor(3) local f3 = T.join(z, nil, { ref = host.UserId }) M.runFor(2) finish(z, f3) M.runFor(5)
	local back = T.join(z, host.UserId) M.runFor(3) eq(z.D.slot(back).seals, hs + 15, "ao voltar")
end)
test("indicacao: convite para si mesmo, conta antiga, quem nunca jogou e limite de 10", function()
	local s = T.server()
	local host = T.join(s) local id = host.UserId
	local me = T.join(s, nil, {}) s.leave(me) M.runFor(3) me = T.join(s, me.UserId, { ref = id }) M.runFor(2) eq(s.D.account(me).referrals.by, nil, "conta que ja jogava")
	local x = T.id() local self = T.join(s, x, { ref = x }) M.runFor(2) eq(s.D.account(self).referrals.by, nil, "a si mesmo")
	local ghost = T.join(s, nil, { ref = 999999 }) M.runFor(3) eq(s.D.account(ghost).referrals.by, nil, "quem nunca jogou")
	local se = s.D.slot(host).seals
	for i = 1, 12 do local f = T.join(s, nil, { ref = id }) M.runFor(1) finish(s, f) s.leave(f) M.runFor(1) end
	M.runFor(60) eq(s.D.slot(host).seals, se + 50, "10 amigos, 5 selos cada, e so")
end)

-- ===== Metricas =====
test("metricas: funil uma vez, ouro somado, luta por Chefe, e servico fora do ar nao derruba nada", function()
	table.clear(M.analytics)
	local s = T.server()
	local a, b = T.join(s), T.join(s)
	local slot = s.D.slot(a)
	M.runFor(2)
	local function events(what, name) local l = {} for _, e in M.analytics do if e.uid == a.UserId and e.what == what and (name == nil or e.a[1] == name) then table.insert(l, e) end end return l end
	local f = events("funil") eq(#f, 1, "entrou") eq(f[1].a[1], 1, "passo 1") eq(f[1].a[2], "Entrou", "com nome")
	slot.stats.parries = 1 slot.firstCaptureDone = true slot.tutorialDone = true s.D.touch(a) M.runFor(1) eq(#events("funil"), 4, "ate abrir o mundo") s.D.touch(a) M.runFor(1) eq(#events("funil"), 4, "uma vez cada")
	for i = 1, 30 do s.D.gold(a, 7, "luta") end s.D.gold(a, -60, "selo") M.runFor(62)
	local g = events("ouro") eq(#g, 2, "30 ganhos viram 1 evento, mais o gasto") for _, e in g do if e.a[1]:find("Source") then eq(e.a[3], 210, "soma") eq(e.a[6], "luta", "origem") else eq(e.a[3], 60, "gasto") eq(e.a[5], "Shop", "tipo") end eq(e.a[4], slot.gold, "saldo") end
	assert(s.D.account(a).analytics.playSeconds >= 50 and slot.stats.playSeconds >= 50, "tempo de jogo")
	-- luta de Chefe em dupla
	local C = s.R.CombatService
	party(s, a, b) s.go(a, V3.new(0, 3, 20)) s.go(b, V3.new(2, 3, 20))
	M.spawn(s, function() C.begin(s.R.PartyService.group(a), { kind = "boss", bossId = "boss1", level = 3 }) end) M.runFor(4)
	local bt = C.battleOf(a) assert(bt, "lutando") bt.byUser[a.UserId].stats.parries = 6 bt.byUser[a.UserId].stats.hitsTaken = 2 for _, p in bt.participants do p.hp = 1 end
	local t = 0 while C.battleOf(a) and t < 200 do M.runFor(1) t += 1 for _, p in { a, b } do local x = C.battleOf(p) if x then s.fire(p, "CombatAction", { battleId = x.id, action = "Basic" }) end end end
	assert(not C.battleOf(a), "acabou") M.runFor(1)
	local p, tr, sec = events("evento", "ParryCerto")[1], events("evento", "ParryTentado")[1], events("evento", "ChefeSegundos")[1]
	assert(p and p.a[2] >= 6, "Parry certo") eq(p.a[3].CustomField01, "boss1", "por Chefe") eq(p.a[3].CustomField03, "2", "em dupla") assert(tr.a[2] >= p.a[2], "tentados") assert(sec.a[2] > 0, "tempo") eq(#events("funil"), 4, "o passo 8 espera os do meio") eq(#events("evento", "Marco"), 5, "mas fica marcado")
	-- servico caido
	M.falha.analytics = 1000 slot.contracts.lagoa = { state = "done" } s.D.gold(a, 50, "contrato") M.runFor(65) assert(s.D.slot(a), "segue o jogo") eq(slot.gold >= 50, true, "ouro certo") M.falha.analytics = 0
	-- com a chave desligada nada sai
	s.req("ReplicatedStorage/Shared/Configs/Flags").set("Metrics", false) local n = #M.analytics s.D.gold(a, 50, "contrato") M.runFor(65) eq(#M.analytics, n, "desligada")
end)
test("metricas: 40 pessoas agitadas ficam dentro do limite do Roblox", function()
	table.clear(M.analytics)
	local s = T.server()
	local l = {} for _ = 1, 40 do table.insert(l, T.join(s)) end
	M.runFor(65) local n0 = #M.analytics
	for _ = 1, 60 do for _, p in l do s.D.gold(p, 5, "luta") s.D.gold(p, -1, "selo") s.D.gold(p, 2, "contrato") s.D.gold(p, -1, "comida") end M.runFor(1) end
	assert(#M.analytics - n0 <= 40 * 20, "eventos em 1 minuto: " .. (#M.analytics - n0))
end)

-- ===== Loja =====
test("passes: so valem com numero, com as duas chaves e com efeito de verdade", function()
	local owned, restricted, asked = {}, true, {}
	local s = T.server({ services = { PolicyService = { GetPolicyInfoForPlayerAsync = function() return { ArePaidRandomItemsRestricted = restricted } end } } })
	local MPS = s.game:GetService("MarketplaceService")
	local pp = rawget(MPS, "__p") pp.UserOwnsGamePassAsync = function(_, uid, id) if pp.down then pp.down -= 1 if pp.down == 0 then pp.down = nil end error("fora do ar") end return owned[uid .. "_" .. id] == true end pp.PromptGamePassPurchase = function(_, pl, id) table.insert(asked, id) end
	local a = T.join(s)
	local SH, F, TS = s.R.ShopService, s.req("ReplicatedStorage/Shared/Configs/Flags"), s.R.TrainerService
	for i, p in SH.Passes do p.id = 100 + i owned[a.UserId .. "_" .. p.id] = true end
	M.runFor(1) eq(SH.gainsMult(a), 1, "chaves desligadas") eq(a:GetAttribute("ExtraCards"), nil, "nada")
	F.set("Shop", true) for _, p in SH.Passes do F.set(p.flag, true) end M.runFor(2)
	eq(SH.gainsMult(a), 2, "Ganhos 2x") eq(a:GetAttribute("ExtraCards"), 80, "Mochila+") eq(s.D.maxCards(a), 200, "limite maior") eq(s.D.owns(a, "patrono"), true, "titulo do VIP") eq(s.D.account(a).cosmetics.patrono, nil, "emprestado, nao gravado")
	eq(SH.lootMult(a), 1, "sorte paga restrita no pais dele") eq(TS.dropBoost(a), 1, "nem no sorteio")
	local d = T.ask(s, a, "ShopOpen", true, "ShopInfo") eq(#d.items, 3, "e nem aparece") eq(d.rates, nil, "sem tabela de chance") eq(d.items[1].owned, true, "ja tem")
	-- pais que permite
	restricted = false local b = T.join(s) M.runFor(2)
	eq(SH.lootMult(b), 1, "nao comprou") d = T.ask(s, b, "ShopOpen", true, "ShopInfo") eq(#d.items, 4, "os quatro") assert(#d.rates > 0, "com as chances em numero")
	for _, r in d.rates do for rank, x in r.base do assert(r.kind == "none" or r.double[rank] >= x, "dobro nunca piora") end end
	M.runFor(2) s.fire(b, "ShopBuy", { key = "loot2x" }) M.runFor(0.5) eq(asked[1], 101, "abre a janela do Roblox") s.fire(b, "ShopBuy", { key = "nada" }) M.runFor(2) eq(#asked, 1, "passe inventado")
	MPS.PromptGamePassPurchaseFinished:Fire(b, 101, false) M.runFor(0.5) eq(SH.lootMult(b), 1, "desistiu") MPS.PromptGamePassPurchaseFinished:Fire(b, 101, true) M.runFor(3) eq(SH.lootMult(b), 1, "aviso de compra sem o Roblox confirmar nao vale")
	owned[b.UserId .. "_101"] = true M.runFor(20)
	local m, paid = TS.dropBoost(b) eq(m, 2, "comprou: vale na hora") eq(paid, true, "marcado como pago")
	s.D.slot(b).campfire.feastUntil = now() + 600 m, paid = TS.dropBoost(b) eq(m, 2, "nunca soma") eq(paid, false, "o gratis conta primeiro")
	-- desligar no meio do jogo tira o efeito e nada quebra
	F.set("Shop", false) M.runFor(1) eq(SH.gainsMult(a), 1, "desligou") eq(a:GetAttribute("ExtraCards"), nil, "volta") eq(s.D.maxCards(a), 120, "limite normal") eq(s.D.owns(a, "patrono"), false, "sem titulo")
	-- teste gratis que acabou: o Roblox nao avisa, a pergunta repetida descobre
	F.set("Shop", true) M.runFor(2) eq(SH.gainsMult(a), 2, "voltou") owned[a.UserId .. "_102"] = nil M.runFor(305) eq(SH.gainsMult(a), 1, "acabou o teste do passe")
	-- o Roblox falhou na consulta: tenta de novo
	 pp.down = 2 local c = T.id() owned[c .. "_102"] = true local pc = T.join(s, c) M.runFor(12) eq(SH.gainsMult(pc), 2, "quem pagou recebe mesmo com a consulta falhando")
end)


-- ===== Gente saindo no meio =====
test("sair no meio de cada espera nao deixa erro, premio perdido nem grupo fantasma", function()
	local s = T.server()
	local W = s.req("ReplicatedStorage/Shared/Configs/World")
	local host = T.join(s) M.runFor(12)
	-- no meio do filtro do nome
	local a = T.join(s) s.fire(a, "SetName", { name = "Lia" }) s.leave(a) M.runFor(2)
	-- logo depois de aceitar um convite de longe (o servidor ia levar a pessoa)
	local b = T.join(s) s.go(b, V3.new(180, 3, 0)) s.fire(host, "PartyInvite", { userId = b.UserId }) M.runFor(0.3) b:SetAttribute("InBattle", "x") s.fire(b, "PartyAccept", true) M.runFor(0.3) eq(s.R.PartyService.sizeOf(host), 2, "entrou")
	s.leave(b) M.runFor(3) eq(s.R.PartyService.sizeOf(host), 1, "o grupo acaba quando ele sai") eq(#T.last(s, host, "PartyState").members, 0, "e a tela sabe")
	-- com convite no ar, dos dois lados
	local c, d = T.join(s), T.join(s) s.fire(c, "PartyInvite", { userId = d.UserId }) M.runFor(0.3) s.leave(c) M.runFor(1) s.fire(d, "PartyAccept", true) M.runFor(1) eq(s.R.PartyService.sizeOf(d), 1, "ninguem entra em grupo de quem saiu")
	s.fire(host, "PartyInvite", { userId = d.UserId }) M.runFor(0.3) s.leave(d) M.runFor(65)
	-- o amigo termina o contrato e sai no mesmo instante: os dois ainda recebem
	local f = T.join(s, nil, { ref = host.UserId }) M.runFor(2) local hs = s.D.slot(host).seals
	s.D.slot(f).contracts.lagoa = { state = "done" } s.D.touch(f) M.runFor(0.2) s.leave(f) M.runFor(60)
	local back = T.join(s, f.UserId) M.runFor(60) eq(s.D.account(back).referrals.paid, true, "o amigo recebe ao voltar") eq(s.D.slot(host).seals, hs + 5, "quem chamou recebe uma vez")
	-- vitoria da Memoria do Dia com um do grupo ja fora
	local e = T.join(s) party(s, host, e) for _, p in { host, e } do s.D.slot(p).trainer.level = 6 T.fire(s, p) end
	local fight = fakeFight(s) M.runFor(2) s.fire(host, "DailyStart", true) M.runFor(0.5) eq(#fight.group, 2, "dupla") local g = s.D.slot(host).gold s.leave(e) M.runFor(2) fight.finish("Victory", 6) eq(s.D.slot(host).gold, g + 300, "quem ficou recebe") eq(s.D.slot(host).daily.scores[(now() // 86400) .. "_2"], 6, "marca de dupla, como comecou")
	-- trocar de aventura e sair em seguida
	s.fire(host, "RequestSelectSlot", { id = "slot2", create = true }) s.leave(host) M.runFor(3) eq(T.rec(host.UserId).data.lastSlot, "slot2", "gravou a troca") assert(T.rec(host.UserId).data.slots.slot2.deck[1], "com a carta inicial") eq(T.rec(host.UserId).lock, nil, "solta")
end)

T.done()
