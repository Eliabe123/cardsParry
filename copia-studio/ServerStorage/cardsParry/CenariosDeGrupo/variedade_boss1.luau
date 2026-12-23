--!nocheck
-- #37 Variedade: pelo menos 3 builds diferentes (arma + carta de classe/elemento diferentes) vencem o mesmo Boss (Boss 1), com robo experiente que joga como gente.
return function(js)
	local R = require(game.ServerScriptService.Server.Core.Registry)
	local RS = game:GetService("ReplicatedStorage")
	local Enemies = require(RS.Shared.Configs.Enemies)
	local D, C = R.DataService, R.CombatService
	local p = js[1]
	if not D.waitFor(p, 30) then return false, "sem perfil" end
	local t = os.clock()
	while not (p.Character and p.Character:FindFirstChild("HumanoidRootPart")) and os.clock() - t < 20 do task.wait(0.3) end
	local t2 = os.clock()
	while p:GetAttribute("InBattle") and os.clock() - t2 < 15 do task.wait(0.5) end
	p:SetAttribute("DevBot", "parry") p:SetAttribute("DevBotP", 0.95)
	local N = RS:GetAttribute("VarN") or 4
	local builds = {
		{ nome = "Arco + Brasinha (Duelista, Fogo)", arma = "bow", especie = "brasinha" },
		{ nome = "Besta + Cascalho (Tanque, Terra)", arma = "crossbow", especie = "cascalho" },
		{ nome = "Funda + Chispa (Mago, Raio)", arma = "sling", especie = "chispa" },
	}
	local nivel = Enemies.Bosses[Enemies.BossOrder[1]].level
	local linhas, vencedores = {}, 0
	for _, bd in builds do
		local slot = D.slot(p)
		slot.trainer.level = math.max(slot.trainer.level, nivel)
		slot.flags["own_" .. bd.arma] = true
		slot.trainer.weapon = bd.arma
		local card = D.newCard(bd.especie, { origin = "teste" })
		D.addCard(p, card, "teste")
		slot.deck = { card.uuid }
		slot.vanguard = card.uuid
		local win, turns = 0, 0
		for i = 1, N do
			local b = C.begin({ p }, { kind = "boss", bossId = Enemies.BossOrder[1], level = nivel })
			if not b then return false, "luta nao comecou: " .. bd.nome end
			local q = b.byUser[p.UserId]
			local t0 = os.clock()
			while not b.done and os.clock() - t0 < 300 do
				if b.phase == "player" and q and not q.mainDone and not q.downed and not q.qte then
					if q.hp / q.maxHp < 0.5 and q.flask > 0 and not q.flaskUsed then C.act(p, { action = "Flask", battleId = b.id }) end
					if not q.mainDone and not q.qte and q.overdrive >= require(RS.Shared.Configs.BalanceConfig).Combat.OverdriveMax then C.act(p, { action = "Overdrive", battleId = b.id }) end
					if not q.mainDone and not q.qte and q.aimShots < 1 and q.ap >= 3 then C.act(p, { action = "Aim", battleId = b.id }) end
					local v = q.deck[q.vi]
					if not q.mainDone and not q.qte then C.act(p, { action = if q.ap >= 2 and v then "Tech" else "Basic", idx = 1, battleId = b.id }) end
					if not q.mainDone and not q.qte then C.act(p, { action = "Basic", battleId = b.id }) end
				end
				task.wait(0.4)
			end
			if not b.done then return false, "luta nao acabou: " .. bd.nome end
			turns += b.turn
			if b.enemy.hp <= 0 then win += 1 end
			task.wait(1.5)
		end
		if win > 0 then vencedores += 1 end
		table.insert(linhas, ("%s: %d/%d vitorias, %.1f turnos"):format(bd.nome, win, N, turns / N))
	end
	p:SetAttribute("DevBotP", nil)
	local txt = table.concat(linhas, " | ")
	if vencedores < 3 then return false, ("so %d builds venceram: %s"):format(vencedores, txt) end
	return true, "3 builds venceram o Boss 1 | " .. txt
end
