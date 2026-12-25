--!nocheck
-- Revisao R3: DataStore lento (6 s por gravacao). A resposta ao jogador e o premio dos amigos nao podem esperar por ele. uso: lune run R3_lento
local T = require("./c_teste")("R3_lento")
local M, test, eq = T.M, T.test, T.eq
local V3 = require("@lune/roblox").Vector3
test("Memoria do Dia em dupla: o segundo recebe mesmo saindo logo depois da vitoria", function()
	local s = T.server()
	local a, b = T.join(s, nil, { name = "Ana" }), T.join(s, nil, { name = "Beto" })
	for _, p in { a, b } do s.D.slot(p).trainer.level = 10 s.D.slot(p).tutorialDone = true T.fire(s, p) end
	s.fire(a, "PartyInvite", { userId = b.UserId }) M.runFor(0.5) s.fire(b, "PartyAccept", true) M.runFor(20)
	local g = { s.D.slot(a).gold, s.D.slot(b).gold }
	local spec local real = s.R.CombatService.begin
	s.R.CombatService.begin = function(_, x) spec = x return { id = "x" } end
	s.fire(a, "DailyStart", true) M.runFor(0.5) s.R.CombatService.begin = real
	M.store.latency = 6
	M.spawn(s, function() spec.onEnd("Victory", { turn = 9, eligible = { [a.UserId] = true, [b.UserId] = true } }) end)
	M.runFor(1) M.store.latency = 0.25 s.leave(b) M.runFor(40) -- a gravacao da Ana ainda esta no ar; a do Beto sai rapido
	eq(s.D.slot(a).gold, g[1] + 300, "Ana") eq(T.rec(b.UserId).data.slots.slot1.gold, g[2] + 300, "Beto, que saiu")
end)
test("descansar e comprar respondem na hora", function()
	local s = T.server() local a = T.join(s) s.D.slot(a).tutorialDone = true s.D.slot(a).trainer.level = 10 s.D.slot(a).gold = 900 T.fire(s, a) M.runFor(20)
	M.store.latency = 6
	eq(T.ask(s, a, "CampRest", true, "TrainerNotice", 0.3) ~= nil, true, "aviso do descanso em 0,3 s") M.runFor(20)
	eq((T.ask(s, a, "Cook", { id = "tea" }, "TrainerNotice", 0.3) or {}).key, "cooked", "aviso da comida em 0,3 s") M.runFor(20)
	M.store.latency = 0.25
end)
T.done()
