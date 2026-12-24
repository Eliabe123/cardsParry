--!nocheck
-- Abre uma luta de grupo contra o Chefe 1 e joga por 75 s, só para fotografar a tela de cada pessoa. O 2º cai no meio.
return function(js)
	local R = require(game.ServerScriptService.Server.Core.Registry)
	local D, C, PS = R.DataService, R.CombatService, R.PartyService
	local especies = { "brasinha", "gotinha", "pedraio", "pluma" }
	for i, p in js do
		if not D.waitFor(p, 30) then return false, "sem perfil" end
		local t = os.clock()
		while not (p.Character and p.Character:FindFirstChild("HumanoidRootPart")) and os.clock() - t < 20 do task.wait(0.3) end
		local t2 = os.clock()
		while p:GetAttribute("InBattle") and os.clock() - t2 < 15 do task.wait(0.5) end
		local slot = D.slot(p)
		slot.trainer.level = 5
		if i > 1 then
			local c = D.newCard(especies[i], { origin = "teste" })
			D.addCard(p, c, "teste", true)
			slot.deck = { c.uuid } slot.vanguard = c.uuid
		end
		p:SetAttribute("DevBot", "parry")
	end
	for i = 2, #js do PS.invite(js[1], js[i]) PS.accept(js[i]) end
	local b = C.begin(js, { kind = "boss", bossId = "boss1", level = 5 })
	if not b then return false, "nao comecou" end
	local t0 = os.clock()
	while not b.done and os.clock() - t0 < 75 do
		if b.phase == "player" then
			for i, p in js do
				local q = b.byUser[p.UserId]
				if i == 2 and os.clock() - t0 > 45 and not q.downed then q.hp = 1 p:SetAttribute("DevBot", nil) end
				if not q.mainDone and not q.downed and not q.qte and (i ~= 3 or os.clock() % 6 > 4) then C.act(p, { action = "Basic", battleId = b.id }) end
			end
		end
		task.wait(0.5)
	end
	return true, "turno " .. b.turn
end
