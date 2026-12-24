--!nocheck
-- Volta final (simplificada): perfil novo -> lutas comuns subindo de nivel -> Boss 1 -> Boss 2 -> Boss 3. Perfil do robo vem do atributo RS "VoltaP" (0,25 / 0,8 / 0,95).
return function(js)
	local R = require(game.ServerScriptService.Server.Core.Registry)
	local RS = game:GetService("ReplicatedStorage")
	local Enemies = require(RS.Shared.Configs.Enemies)
	local B = require(RS.Shared.Configs.BalanceConfig)
	local D, C = R.DataService, R.CombatService
	local p = js[1]
	if not D.waitFor(p, 30) then return false, "sem perfil" end
	local t = os.clock()
	while not (p.Character and p.Character:FindFirstChild("HumanoidRootPart")) and os.clock() - t < 20 do task.wait(0.3) end
	local t2 = os.clock()
	while p:GetAttribute("InBattle") and os.clock() - t2 < 15 do task.wait(0.5) end
	D.restoreTestProfile(p)
	local nc = RS:GetAttribute("VoltaCartas")
	if nc and nc > 1 then
		local sl = D.slot(p)
		local esp = { "cascalho", "chispa", "gotinha", "pluma" }
		for i = 1, nc - 1 do
			local c = D.newCard(esp[i], { origin = "teste" })
			D.addCard(p, c, "teste")
			if #sl.deck < 6 then table.insert(sl.deck, c.uuid) end
		end
	end
	local nv = RS:GetAttribute("VoltaNivel")
	if nv then D.slot(p).trainer.level = nv end
	local prob = RS:GetAttribute("VoltaP") or 0.95
	p:SetAttribute("DevBot", "parry") p:SetAttribute("DevBotP", prob)
	local start = os.clock()
	local function lutar(spec)
		local b = C.begin({ p }, spec)
		if not b then return nil, "luta nao comecou" end
		local q = b.byUser[p.UserId]
		local t0 = os.clock()
		while not b.done and os.clock() - t0 < 240 do
			if b.phase == "player" and q and not q.mainDone and not q.downed and not q.qte then
				if q.hp / q.maxHp < 0.5 and q.flask > 0 and not q.flaskUsed then C.act(p, { action = "Flask", battleId = b.id }) end
				if not q.mainDone and not q.qte and q.overdrive >= B.Combat.OverdriveMax then C.act(p, { action = "Overdrive", battleId = b.id }) end
				if not q.mainDone and not q.qte and q.aimShots < 1 and q.ap >= 3 then C.act(p, { action = "Aim", battleId = b.id }) end
				local v = q.deck[q.vi]
				if not q.mainDone and not q.qte then C.act(p, { action = if q.ap >= 2 and v then "Tech" else "Basic", idx = 1, battleId = b.id }) end
				if not q.mainDone and not q.qte then C.act(p, { action = "Basic", battleId = b.id }) end
			end
			task.wait(0.4)
		end
		if not b.done then return nil, "luta nao acabou" end
		task.wait(1.2)
		return b.enemy.hp <= 0, b.turn
	end
	local log, comuns, derrotas = {}, 0, 0
	local nomes = { "brasinha", "gotinha", "pluma", "raiz", "chispa", "cascalho" }
	for i, bossId in Enemies.BossOrder do
		local alvo = Enemies.Bosses[bossId].level
		-- sobe de nivel nas lutas comuns (ate 40 por Boss, para nao rodar para sempre)
		local guard = 0
		while D.slot(p).trainer.level < alvo and guard < 40 and os.clock() - start < 520 do
			guard += 1
			local lv = D.slot(p).trainer.level
			local win, info = lutar({ kind = "wild", species = nomes[(comuns % #nomes) + 1], level = lv })
			if win == nil then return false, info end
			comuns += 1
			if not win then derrotas += 1 end
		end
		table.insert(log, ("antes do Boss %d: nivel %d (alvo %d) apos %d lutas comuns (%d derrotas)"):format(i, D.slot(p).trainer.level, alvo, comuns, derrotas))
		if os.clock() - start >= 520 then table.insert(log, "tempo da rodada acabou") break end
		local win, turns = lutar({ kind = "boss", bossId = bossId, level = alvo })
		if win == nil then return false, turns end
		table.insert(log, ("Boss %d: %s em %s turnos"):format(i, if win then "VENCEU" else "perdeu", tostring(turns)))
		if not win then break end
	end
	p:SetAttribute("DevBotP", nil)
	local s = D.slot(p)
	table.insert(log, ("final: nivel %d, ouro %d, vitorias %d, %.0f s"):format(s.trainer.level, s.gold, s.stats.wins, os.clock() - start))
	return true, ("p=%.2f | "):format(prob) .. table.concat(log, " | ")
end