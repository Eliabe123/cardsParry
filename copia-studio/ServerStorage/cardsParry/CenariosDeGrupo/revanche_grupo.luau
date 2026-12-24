--!nocheck
-- 2 jogadores perdem juntos para o Chefe 1, voltam juntos pela revanche na hora e vencem.
-- Confere: derrota contada 1 vez, Frasco devolvido, Garra na vida, os dois na mesma luta, e a Garra some na vitória.
return function(js)
	local R = require(game.ServerScriptService.Server.Core.Registry)
	local D, C, PS, WS = R.DataService, R.CombatService, R.PartyService, R.WorldSpawns
	local p1, p2 = js[1], js[2]
	for _, p in js do if not D.waitFor(p, 30) then return false, "sem perfil" end end
	for _, p in js do
		local t = os.clock()
		while not (p.Character and p.Character:FindFirstChild("HumanoidRootPart")) and os.clock() - t < 20 do task.wait(0.3) end
		local t2 = os.clock()
		while p:GetAttribute("InBattle") and os.clock() - t2 < 15 do task.wait(0.5) end
		D.slot(p).trainer.level = 5
	end
	if not PS.invite(p1, p2) or not PS.accept(p2) then return false, "grupo nao formou" end
	local boss
	for _, c in WS.creatures() do if c.boss == "boss1" then boss = c end end
	if not boss then return false, "sem Chefe 1 no mapa" end
	local frasco = D.slot(p1).campfire.flask
	if not WS.startEncounter({ p1, p2 }, boss.id, false) then return false, "luta nao comecou" end
	local b = C.battleOf(p1)
	local cheia = b.byUser[p1.UserId].maxHp
	local function espera(f, s) local t = os.clock() while not f() and os.clock() - t < s do task.wait(0.1) end return f() end
	if not espera(function() return b.phase == "player" end, 20) then return false, "turno nao chegou" end
	b.byUser[p1.UserId].hp = 10
	C.act(p1, { action = "Flask", battleId = b.id })
	local gasto = b.byUser[p1.UserId].flask
	for _, p in js do local q = b.byUser[p.UserId] q.hp = 1 for _, c in q.deck do c.hp = 1 end C.act(p, { action = "Basic", battleId = b.id }) end
	local t0 = os.clock()
	while not b.done and os.clock() - t0 < 120 do
		if b.phase == "player" then for _, p in js do local q = b.byUser[p.UserId] q.hp = math.min(q.hp, 1) if not q.mainDone and not q.downed then C.act(p, { action = "Basic", battleId = b.id }) end end end
		task.wait(0.3)
	end
	if not b.done then return false, "derrota nao veio" end
	if not espera(function() return not p1:GetAttribute("InBattle") and not p2:GetAttribute("InBattle") end, 10) then return false, "continuam presos na luta" end
	for _, p in js do if D.slot(p).stats.bossLosses.boss1 ~= 1 then return false, "derrota contada " .. tostring(D.slot(p).stats.bossLosses.boss1) .. " vezes" end end
	if gasto ~= frasco - 1 then return false, "o Frasco nao gastou na luta" end
	if D.slot(p1).campfire.flask ~= frasco then return false, "o Frasco nao voltou" end
	if not WS.retry(p1) then return false, "revanche recusada" end
	local b2 = C.battleOf(p1)
	if b2 == nil or b2 == b or C.battleOf(p2) ~= b2 then return false, "nao voltaram juntos" end
	if WS.retry(p2) then return false, "revanche repetida no meio da luta" end
	local nova = b2.byUser[p1.UserId].maxHp
	if nova <= cheia then return false, ("Garra nao aumentou a vida: %d e %d"):format(cheia, nova) end
	b2.enemy.hp = 1
	t0 = os.clock()
	while not b2.done and os.clock() - t0 < 60 do
		if b2.phase == "player" then for _, p in js do if not b2.byUser[p.UserId].mainDone then C.act(p, { action = "Basic", battleId = b2.id }) end end end
		task.wait(0.3)
	end
	if not b2.done or b2.enemy.hp > 0 then return false, "nao venceram" end
	task.wait(1)
	local sobra = D.slot(p1).stats.bossLosses.boss1
	if sobra ~= nil and sobra ~= 0 then return false, "a Garra nao sumiu na vitoria" end
	if WS.retry(p1) then return false, "revanche depois de vencer" end
	return true, ("vida %d -> %d com Garra, Frasco %d de volta, os dois na mesma luta, Garra zerada"):format(cheia, nova, frasco)
end
