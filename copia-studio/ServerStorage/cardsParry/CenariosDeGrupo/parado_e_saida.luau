--!nocheck
-- 3 jogadores: p1 age, p2 fica parado, p3 sai no meio. Luta segue; só quem agiu recebe.
return function(js)
	local R = require(game.ServerScriptService.Server.Core.Registry)
	local D = R.DataService
	local p1, p2, p3 = js[1], js[2], js[3]
	for _, p in js do if not D.waitFor(p, 30) then return false, "sem perfil" end end
	for _, p in js do
		local t = os.clock()
		while not (p.Character and p.Character:FindFirstChild("HumanoidRootPart")) and os.clock() - t < 20 do task.wait(0.3) end
	end
	local fire = game:GetService("CollectionService"):GetTagged("Fogueira")[1]
	local base = (if fire:IsA("BasePart") then fire.Position else fire:GetPivot().Position) + Vector3.new(0, 4, 0)
	for i, p in js do p.Character:PivotTo(CFrame.new(base + Vector3.new(3 * i, 0, 0))) end
	task.wait(1)
	for _, p in js do
		local t = os.clock()
		while p:GetAttribute("InBattle") and os.clock() - t < 15 do task.wait(0.5) end
	end
	local PS = R.PartyService
	for _, p in { p2, p3 } do
		if not PS.invite(p1, p) then return false, "convite recusado" end
		if not PS.accept(p) then return false, "aceite recusado" end
	end
	if PS.sizeOf(p1) ~= 3 then return false, "grupo != 3" end
	local before = {}
	for _, p in js do local s = D.slot(p) before[p] = { wins = s.stats.wins, gold = s.gold } end
	local WS, C = R.WorldSpawns, R.CombatService
	local c = WS.spawnNow("pluma", base + Vector3.new(14, 0, 0), 1)
	if not WS.startEncounter(PS.group(p1), c.id, true) then return false, "luta nao comecou" end
	task.wait(2)
	local b = C.battleOf(p1)
	if not b or #b.participants ~= 3 then return false, "luta sem 3 participantes" end
	local saiu = false
	-- o teste mede prêmio, não dificuldade: o jogador que age aguenta a luta e o inimigo tem 4 turnos de vida
	do local q = b.byUser[p1.UserId] q.maxHp = 1000000 q.hp = 1000000 b.enemy.hp = math.floor(b.enemy.maxHp * 0.45) end
	local t0 = os.clock()
	while not b.done and os.clock() - t0 < 300 do
		if b.phase == "player" then
			local pp = b.byUser[p1.UserId]
			if pp and not pp.mainDone and not pp.downed then C.act(p1, { action = "Basic", battleId = b.id }) end
			if b.turn >= 2 and not saiu then
				saiu = true
				p3:SetAttribute("TesteSaiu", true)
				local q = b.byUser[p3.UserId]
				if q then q.gone = true q.downed = true q.mainDone = true end -- mesmo efeito de PlayerRemoving
			end
		end
		task.wait(0.4)
	end
	if not b.done then return false, "luta nao acabou" end
	task.wait(1)
	local r = {}
	for i, p in js do
		local s = D.slot(p)
		r[i] = { wins = s.stats.wins - before[p].wins, gold = s.gold - before[p].gold }
	end
	local dbg = {}
	for _, p in js do local q = b.byUser[p.UserId] table.insert(dbg, p.Name .. ":acted=" .. tostring(q.actedTurns) .. ",gone=" .. tostring(q.gone) .. ",downed=" .. tostring(q.downed)) end
	local txt = ("p1 +%d/%d ouro | parado +%d/%d | saiu +%d/%d | turnos %d [%s]"):format(r[1].wins, r[1].gold, r[2].wins, r[2].gold, r[3].wins, r[3].gold, b.turn, table.concat(dbg, "; "))
	if r[1].wins ~= 1 or r[1].gold <= 0 then return false, "quem agiu nao recebeu: " .. txt end
	if r[2].wins ~= 0 or r[2].gold ~= 0 then return false, "quem ficou parado recebeu: " .. txt end
	return true, txt
end
