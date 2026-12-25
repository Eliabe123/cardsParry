--!nocheck
-- Revisao R3: formas de atrapalhar outra pessoa pelo servidor. uso: lune run R3_abuso
local T = require("./c_teste")("R3_abuso")
local M, test, eq = T.M, T.test, T.eq
local V3 = require("@lune/roblox").Vector3

test("quem recebeu um nao para entrar na luta nao enche a tela de quem luta", function()
	local s = T.server()
	local a, b = T.join(s, nil, { name = "Ana" }), T.join(s, nil, { name = "Beto" })
	for _, c in s.R.WorldSpawns.creatures() do c.aggro = false end -- senão, por sorteio, uma pegava o Beto no meio do teste
	local id, at
	for i, c in s.R.WorldSpawns.creatures() do if not c.engaged and not c.boss then id, at = i, c.part.Position break end end
	s.go(a, at + V3.new(3, 2, 0)) M.runFor(0.3) s.R.WorldSpawns.creatures()[id].prompt.Triggered:Fire(a) M.runFor(1)
	local bt = s.R.CombatService.battleOf(a) assert(bt, "luta")
	-- a bancada nao leva o corpo para a arena, entao a marca no mapa e posta a mao
	bt.returns = { [a.UserId] = { Position = at } } s.R.BattleSocial.opened(bt)
	s.go(b, at + V3.new(3, 0, 0)) M.runFor(0.5)
	for _ = 1, 10 do
		s.fire(b, "JoinRequest", { battleId = bt.id }) M.runFor(0.2)
		s.fire(a, "JoinAnswer", { userId = b.UserId, ok = false }) M.runFor(0.4)
	end
	eq(#s.heard(a, "JoinAsk"), 1, "pedidos na tela da Ana") eq(T.last(s, b, "JoinResult").why, "no", "Beto sabe que nao") assert(b:GetAttribute("InBattle") ~= bt.id, "nao entrou")
end)
test("convite sem resposta vale como nao agora: a mesma pessoa espera, outra pode convidar", function()
	local s = T.server()
	local a, b, c = T.join(s, nil, { name = "Ana" }), T.join(s, nil, { name = "Beto" }), T.join(s, nil, { name = "Caio" })
	s.fire(b, "PartyInvite", { userId = a.UserId }) M.runFor(62)
	for _ = 1, 5 do s.fire(b, "PartyInvite", { userId = a.UserId }) M.runFor(1) end
	eq(#s.heard(a, "PartyInvited"), 1, "convites do Beto")
	s.fire(c, "PartyInvite", { userId = a.UserId }) M.runFor(1) eq(#s.heard(a, "PartyInvited"), 2, "o do Caio chega")
	s.fire(a, "PartyAccept", true) M.runFor(1) eq(s.R.PartyService.sizeOf(a), 2, "e vale")
	s.fire(a, "PartyLeave", true) M.runFor(20) s.fire(b, "PartyInvite", { userId = a.UserId }) M.runFor(1) eq(#s.heard(a, "PartyInvited"), 3, "pouco depois o Beto pode de novo")
end)
T.done()
