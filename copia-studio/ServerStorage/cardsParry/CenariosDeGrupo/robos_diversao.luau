--!nocheck
-- Régua: robôs novato, médio e experiente lutam N vezes cada. Mede vitórias, turnos, tempo e quantas lutas terminam com vida baixa.
-- Parâmetros vêm do atributo RS "RoboN" (lutas por perfil, padrão 5) e "RoboTipo" ("comum" ou "boss").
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
	local N = RS:GetAttribute("RoboN") or 5
	local tipo = RS:GetAttribute("RoboTipo") or "comum"
	local perfis = { { "novato", 0.25 }, { "medio", 0.8 }, { "experiente", 0.95 } }
	local linhas = {}
	local so = RS:GetAttribute("RoboPerfil")
	if tipo == "boss" then local sl = D.slot(p) local bl = Enemies.Bosses[Enemies.BossOrder[RS:GetAttribute("RoboBoss") or 1]].level sl.trainer.level = math.max(sl.trainer.level, bl) end
	for _, pf in perfis do
		if so and pf[1] ~= so then continue end
		local nome, prob = pf[1], pf[2]
		p:SetAttribute("DevBot", "parry")
		p:SetAttribute("DevBotP", prob)
		local win, turns, secs, low, lost = 0, 0, 0, 0, 0
		for i = 1, N do
			local s = D.slot(p)
			local spec = if tipo == "boss" then { kind = "boss", bossId = Enemies.BossOrder[RS:GetAttribute("RoboBoss") or 1], level = Enemies.Bosses[Enemies.BossOrder[RS:GetAttribute("RoboBoss") or 1]].level } else { kind = "wild", species = "brasinha", level = 1 }
			local b = C.begin({ p }, spec)
			if not b then return false, "luta nao comecou ("..nome.." #"..i..")" end
			local q = b.byUser[p.UserId]
			local t0 = os.clock()
			local minFrac = 1
			while not b.done and os.clock() - t0 < 420 do
				if q.maxHp and q.maxHp > 0 then minFrac = math.min(minFrac, q.hp / q.maxHp) end
				if b.phase == "player" and q and not q.mainDone and not q.downed and not q.qte then
					-- joga como gente: Frasco quando a vida cai, Overdrive quando dá, Mirar antes de atacar
					if q.hp / q.maxHp < 0.5 and q.flask > 0 and not q.flaskUsed then C.act(p, { action = "Flask", battleId = b.id }) end
					if not q.mainDone and not q.qte and q.overdrive >= require(RS.Shared.Configs.BalanceConfig).Combat.OverdriveMax then C.act(p, { action = "Overdrive", battleId = b.id }) end
					if not q.mainDone and not q.qte and q.aimShots < 1 and q.ap >= 3 then C.act(p, { action = "Aim", battleId = b.id }) end
					local v = q.deck[q.vi]
					local act = "Basic"
					if q.ap >= 2 and v then act = "Tech" end
					if not q.mainDone and not q.qte then C.act(p, { action = act, idx = 1, battleId = b.id }) end
					if not q.mainDone and not q.qte then C.act(p, { action = "Basic", battleId = b.id }) end
				end
				task.wait(0.4)
			end
			if not b.done then return false, ("luta nao acabou em 420 s ("..nome.." #"..i..")") end
			secs += os.clock() - t0
			turns += b.turn
			if b.enemy.hp <= 0 then win += 1 if minFrac < 0.25 then low += 1 end else lost += 1 end
			task.wait(1.5)
			-- recompõe o jogador para a próxima luta
			p:SetAttribute("InBattle", nil)
			local t3 = os.clock()
			while p:GetAttribute("InBattle") and os.clock() - t3 < 10 do task.wait(0.5) end
		end
		table.insert(linhas, ("%s(p=%.2f): %d/%d vitorias, turnos medios %.1f, tempo medio %.0f s, %d vitorias com vida <25%%"):format(nome, prob, win, N, turns / N, secs / N, low))
	end
	p:SetAttribute("DevBotP", nil)
	return true, tipo.." | "..table.concat(linhas, " | ")
end