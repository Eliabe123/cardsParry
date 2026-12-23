--!nocheck
-- 2 jogadores, nível 3 e nível 20, robôs que defendem: vencem o Boss 1 juntos? Os dois contribuem? Prêmio uma vez só.
return function(js)
	local R = require(game.ServerScriptService.Server.Core.Registry)
	local RS = game:GetService("ReplicatedStorage")
	local Enemies = require(RS.Shared.Configs.Enemies)
	local D = R.DataService
	local p1, p2 = js[1], js[2]
	for _, p in js do if not D.waitFor(p, 30) then return false, "sem perfil" end end
	D.slot(p1).trainer.level = 3
	D.slot(p2).trainer.level = 20
	for _, p in js do
		local t = os.clock()
		while not (p.Character and p.Character:FindFirstChild("HumanoidRootPart")) and os.clock() - t < 20 do task.wait(0.3) end
		local t2 = os.clock()
		while p:GetAttribute("InBattle") and os.clock() - t2 < 15 do task.wait(0.5) end
		p:SetAttribute("DevBot", "parry")
	end
	local PS, C = R.PartyService, R.CombatService
	local fire = game:GetService("CollectionService"):GetTagged("Fogueira")[1]
	local base = (if fire:IsA("BasePart") then fire.Position else fire:GetPivot().Position) + Vector3.new(0, 4, 0)
	p1.Character:PivotTo(CFrame.new(base)) p2.Character:PivotTo(CFrame.new(base + Vector3.new(4, 0, 0)))
	task.wait(1)
	if not PS.invite(p1, p2) or not PS.accept(p2) then return false, "grupo nao formou" end
	local before = {}
	for _, p in js do local s = D.slot(p) before[p] = { wins = s.stats.wins, gold = s.gold, boss = s.stats.bossWins[Enemies.BossOrder[1]] or 0 } end
	local b = C.begin(js, { kind = "boss", bossId = Enemies.BossOrder[1], level = Enemies.Bosses[Enemies.BossOrder[1]].level })
	if not b then return false, "Boss 1 nao comecou" end
	local q1, q2 = b.byUser[p1.UserId], b.byUser[p2.UserId]
	local t0 = os.clock()
	while not b.done and os.clock() - t0 < 480 do
		if b.phase == "player" then
			for i, p in js do
				local q = b.byUser[p.UserId]
				if q and not q.mainDone and not q.downed and not q.qte then
					local v = q.deck[q.vi]
					local act = "Basic"
					if q.ap >= 2 and v then act = "Tech" end
					C.act(p, { action = act, idx = 1, battleId = b.id })
					if not q.mainDone and not q.qte then C.act(p, { action = "Basic", battleId = b.id }) end
				end
			end
		end
		task.wait(0.4)
	end
	if not b.done then return false, ("Boss 1 nao acabou em 480 s (vida %d/%d, turno %d)"):format(b.enemy.hp, b.enemy.maxHp, b.turn) end
	task.wait(1)
	local d1, d2 = q1.damageDealt, q2.damageDealt
	local total = math.max(1, d1 + d2)
	local win = b.enemy.hp <= 0
	local linhas = {}
	for _, p in js do
		local s = D.slot(p)
		table.insert(linhas, ("%s nivel %d: vitorias +%d, ouro +%d"):format(p.Name, s.trainer.level, s.stats.wins - before[p].wins, s.gold - before[p].gold))
	end
	local txt = ("%s | dano: n3=%d (%d%%) n20=%d (%d%%) | turnos %d"):format(table.concat(linhas, " | "), d1, math.floor(d1 / total * 100), d2, math.floor(d2 / total * 100), b.turn)
	if not win then return false, "Boss 1 nao caiu: " .. txt end
	if d1 / total < 0.15 or d2 / total < 0.15 then return false, "um dos dois quase nao contribuiu: " .. txt end
	for _, p in js do if D.slot(p).stats.wins - before[p].wins ~= 1 then return false, "premio nao foi uma vez so: " .. txt end end
	return true, txt
end
