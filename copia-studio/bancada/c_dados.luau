--!nocheck
-- Obra C: o save com varios servidores, quedas de rede e gente saindo no meio. uso: lune run c_dados [parte do nome]
math.randomseed(11)
local T = require("./c_teste")("c_dados")
local M, test, eq = T.M, T.test, T.eq

test("fechar o servidor espera a saida que ainda esta tentando gravar", function()
	local s = T.server()
	local pl = T.join(s)
	s.D.gold(pl, 500, "teste")
	M.store.failNext = 3 -- as 3 primeiras tentativas caem
	local id = pl.UserId
	s.leave(pl)
	M.runFor(0.4)
	local took
	s.shutdown(function(t) took = t end)
	M.runFor(31)
	assert(took and took > 3 and took < 28, "esperou a gravacao: " .. tostring(took))
	eq(T.rec(id).data.slots.slot1.gold, 600, "ouro gravado") eq(T.rec(id).lock, nil, "trava solta")
end)

test("fechar com 20 pessoas grava todas", function()
	local s = T.server()
	local ids = {}
	for _ = 1, 20 do local pl = T.join(s) s.D.gold(pl, pl.UserId, "teste") table.insert(ids, pl.UserId) end
	M.store.failNext = 15
	local took
	s.shutdown(function(t) took = t end)
	M.runFor(31)
	assert(took and took < 28, "fechou no prazo: " .. tostring(took))
	for _, id in ids do eq(T.rec(id).data.slots.slot1.gold, 100 + id, "ouro de " .. id) eq(T.rec(id).lock, nil, "trava de " .. id) end
end)

test("quem so conversa por 6 minutos continua dono do save", function()
	local a, b = T.server(), T.server()
	local pl = T.join(a)
	local id = pl.UserId
	local worst = 0
	for _ = 1, 360 do M.runFor(1) worst = math.max(worst, 1766600000 + math.floor(M.clock) - T.rec(id).lock.t) end
	assert(worst <= 52, "a trava ficou " .. worst .. " s sem renovar")
	local twin = b.join(id)
	M.runFor(60)
	assert(twin.kicked, "o segundo aparelho nao entra enquanto o primeiro joga")
	assert(not pl.kicked and a.D.slot(pl), "o primeiro continua")
end)

test("servidor que caiu solta o save em 2 minutos e nada velho volta por cima", function()
	local a, b = T.server(), T.server()
	local pl = T.join(a)
	local id = pl.UserId
	M.runFor(20)
	a.alive = false -- caiu sem avisar
	M.runFor(125)
	local again = T.join(b, id)
	assert(b.D.slot(again), "entrou no outro")
	b.D.gold(again, 50, "teste")
	a.alive = true -- o servidor velho volta da pausa e tenta gravar
	a.D.gold(pl, 9999, "teste")
	M.spawn(a, function() a.D.save(pl, false) end)
	M.runFor(60)
	assert(pl.kicked, "a sessao velha sai do jogo")
	eq(T.rec(id).data.slots.slot1.gold, 150, "vale o progresso novo")
end)

test("conta apagada em outro servidor nao volta", function()
	local a, b = T.server(), T.server()
	local pl = T.join(a)
	local id = pl.UserId
	M.runFor(60)
	assert(T.rec(id), "gravou")
	local ok
	M.spawn(b, function() ok = b.D.eraseUser(id) end)
	M.runFor(5)
	eq(ok, true, "apagou") eq(T.rec(id), nil, "sumiu")
	a.D.gold(pl, 10, "teste")
	M.runFor(60)
	eq(T.rec(id), nil, "a gravacao seguinte nao ressuscita") assert(pl.kicked, "a pessoa sai com o aviso certo")
	assert(pl.kicked:find("apagados"), pl.kicked)
	local again = T.join(b, id)
	eq(b.D.slot(again).gold, 100, "entrar de novo comeca do zero")
end)

test("apagar limpa o perfil de quem convidou e de quem foi convidado, online e offline", function()
	local a, b = T.server(), T.server()
	local boss, friend, other = T.join(a), T.join(b), T.join(a)
	local me = T.id()
	a.D.account(boss).referrals.given[tostring(me)] = true
	b.D.account(friend).referrals.by = me
	a.D.account(other).referrals.by = me
	M.runFor(50)
	a.leave(other) M.runFor(5)
	M.store.data["u_" .. me] = { data = { version = 3, createdAt = 1, slots = {}, referrals = { by = boss.UserId, given = { [tostring(friend.UserId)] = true }, came = { [tostring(other.UserId)] = true }, pending = 0 } } }
	M.ordered["cardsParry_Dia_1"] = M.ordered["cardsParry_Dia_1"] or {}
	M.ordered["cardsParry_Dia_1"]["u_" .. me] = 5
	local ok
	M.spawn(a, function() ok = a.D.eraseUser(me) end)
	M.runFor(5)
	eq(ok, true, "apagou") eq(M.ordered["cardsParry_Dia_1"]["u_" .. me], nil, "placar limpo")
	eq(T.rec(other.UserId).data.referrals.by, nil, "quem esta fora do jogo: limpo na hora")
	M.runFor(110)
	eq(b.D.account(friend).referrals.by, nil, "quem joga em outro servidor: limpo por recado")
	eq(a.D.account(boss).referrals.given[tostring(me)], nil, "quem convidou: limpo") eq(a.D.account(boss).referrals.gone, 1, "o limite de 10 nao recomeca")
	for _, p in { boss, friend, other } do eq(T.rec(p.UserId).mail, nil, "caixa vazia no fim") end
end)

test("quem sai no meio do primeiro carregamento fica com o idioma certo", function()
	local s = T.server()
	local id = T.id()
	local pl = s.join(id, { locale = "en-us" })
	M.runFor(0.1)
	s.leave(pl)
	M.runFor(5)
	eq(T.rec(id).data.settings.language, "en", "idioma da conta") eq(T.rec(id).lock, nil, "trava solta")
	local again = T.join(s, id, { locale = "en-us" })
	eq(s.D.account(again).settings.language, "en", "continua") assert(s.D.slot(again), "tem aventura")
end)

test("recado chega uma vez so, mesmo com o servidor caindo no meio", function()
	local a, b = T.server(), T.server()
	for _, s in { a, b } do s.D.onMail("prova", function(pl, acc) acc.echoes += 1 return true end) end
	local pl = T.join(a)
	local id = pl.UserId
	M.runFor(15)
	local got
	M.spawn(b, function() b.D.sendMail(id, { id = "r1", k = "prova" }) b.D.sendMail(id, { id = "r1", k = "prova" }) got = true end)
	M.runFor(50)
	eq(got, true, "mandou") eq(a.D.account(pl).echoes, 1, "chegou ao vivo no outro servidor")
	M.runFor(50)
	eq(T.rec(id).mail, nil, "saiu da caixa") eq(T.rec(id).data.echoes, 1, "gravado")
	-- com a pessoa fora
	a.leave(pl) M.runFor(3)
	M.spawn(b, function() b.D.sendMail(id, { id = "r2", k = "prova" }) end)
	M.runFor(3)
	local p2 = T.join(b, id)
	eq(b.D.account(p2).echoes, 2, "chegou ao entrar")
	b.alive = false -- cai antes de gravar: o efeito some, mas o recado continua na caixa
	M.runFor(130)
	local c = T.server()
	c.D.onMail("prova", function(_, acc) acc.echoes += 1 return true end)
	local p3 = T.join(c, id)
	eq(c.D.account(p3).echoes, 2, "nem perdeu nem repetiu")
	M.runFor(100)
	eq(c.D.account(p3).echoes, 2, "continua em 2")
	M.spawn(c, function() local ok, why = c.D.sendMail(999999, { id = "r3", k = "prova" }) assert(not ok and why == "none", "conta que nao existe nao recebe nada") end)
	M.runFor(2)
	eq(T.rec(999999), nil, "nem cria conta")
end)

test("saida com o DataStore fora do ar por 40 s ainda grava", function()
	local s = T.server()
	local pl = T.join(s)
	local id = pl.UserId
	s.D.gold(pl, 77, "teste")
	M.store.failNext = 6
	s.leave(pl)
	M.runFor(90)
	eq(T.rec(id).data.slots.slot1.gold, 177, "ouro gravado")
end)

test("resposta perdida na saida nao vira perda nem aviso", function()
	local s = T.server()
	local R = s.req("ServerScriptService/Server/Core/SaveRecord")
	local r = R.take(nil, "a", 10)
	r = R.write(r, { x = 1 }, "a", true, 11)
	local again, why = R.write(r, { x = 1 }, "a", true, 12)
	eq(again, nil, "nao grava de novo") eq(why, "done", "ja estava gravado")
	local _, w2 = R.write(r, { x = 2 }, "b", false, 12)
	eq(w2, "lock", "outra sessao nao grava sem pegar a trava")
end)

test("ferramentas do dono: ver, voltar e apagar", function()
	local s = T.server({ studio = true })
	M.spawn(s, s.D.useMock, false) M.runFor(1)
	local pl = T.join(s)
	local id = pl.UserId
	s.D.gold(pl, 900, "teste")
	M.runFor(50)
	s.D.gold(pl, -1000, "engano")
	M.runFor(50)
	s.leave(pl) M.runFor(3)
	local A = s.req("ServerScriptService/Server/Core/AccountTools")
	local lista, volta, depois, some
	M.spawn(s, function()
		lista = A.versoes(id)
		local n = 0
		for i, line in lista:split("\n") do if line:find("ouro 1000") then n = i end end
		volta = A.restaurar(id, n)
		depois = M.deep(T.rec(id))
		some = A.apagar(id)
	end)
	M.runFor(30)
	assert(lista:find("maior nível 1"), lista) assert(volta:find("voltou para"), volta)
	eq(depois.data.slots.slot1.gold, 1000, "voltou o ouro") eq(depois.lock, nil, "sem trava")
	assert(some:find("apagada"), some) eq(T.rec(id), nil, "apagou")
	eq(A.apagar("12"), "Use o número da conta (UserId), sem aspas.", "pedido errado explica")
end)

test("20 pessoas pedindo gravacao sem parar ficam dentro do limite do DataStore", function()
	local s = T.server()
	local l = {} for _ = 1, 20 do table.insert(l, T.join(s)) end
	M.runFor(20)
	local w0, t0 = M.store.writes, M.clock
	for _ = 1, 180 do for _, p in l do s.D.gold(p, 1, "teste") M.spawn(s, s.D.save, p, false) end M.runFor(1) end
	local perMin = (M.store.writes - w0) / ((M.clock - t0) / 60)
	assert(perMin <= 60 + 10 * 20, "gravacoes por minuto: " .. perMin) -- limite do Roblox por servidor
	for _, p in l do
		local last = nil
		for _, v in M.versions["u_" .. p.UserId] do if last then assert(last - v.at >= 6, "mesma chave em menos de 6 s: " .. last - v.at) end last = v.at end
	end
	-- e nada do que foi pedido se perde
	M.runFor(12) for _, p in l do eq(T.rec(p.UserId).data.slots.slot1.gold, 280, "ultimo pedido gravado") end
end)

T.done()
