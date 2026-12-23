--!nocheck
-- Tempo longo: robô experiente (joga como gente) luta sem parar por ~540 s. Mede memória do servidor, quadros por segundo e erros no console.
return function(js)
	local R = require(game.ServerScriptService.Server.Core.Registry)
	local Stats = game:GetService("Stats")
	local LogService = game:GetService("LogService")
	local RS = game:GetService("ReplicatedStorage")
	local D, C = R.DataService, R.CombatService
	local p = js[1]
	if not D.waitFor(p, 30) then return false, "sem perfil" end
	local t = os.clock()
	while not (p.Character and p.Character:FindFirstChild("HumanoidRootPart")) and os.clock() - t < 20 do task.wait(0.3) end
	local t2 = os.clock()
	while p:GetAttribute("InBattle") and os.clock() - t2 < 15 do task.wait(0.5) end
	p:SetAttribute("DevBot", "parry") p:SetAttribute("DevBotP", 0.95)
	local errors = 0
	local conn = LogService.MessageOut:Connect(function(msg, ty) if ty == Enum.MessageType.MessageError then errors += 1 end end)
	local frames = 0
	local hb = game:GetService("RunService").Heartbeat:Connect(function() frames += 1 end)
	local samples, fights, wins = {}, 0, 0
	local start = os.clock()
	local lastSample, lastFrames = start, 0
	local mem0 = Stats:GetTotalMemoryUsageMb()
	while os.clock() - start < 540 do
		local b = C.begin({ p }, { kind = "wild", species = "brasinha", level = 1 })
		if not b then task.wait(1) continue end
		local q = b.byUser[p.UserId]
		local t0 = os.clock()
		while not b.done and os.clock() - t0 < 120 do
			if b.phase == "player" and q and not q.mainDone and not q.downed and not q.qte then
				if q.hp / q.maxHp < 0.5 and q.flask > 0 and not q.flaskUsed then C.act(p, { action = "Flask", battleId = b.id }) end
				local v = q.deck[q.vi]
				if not q.mainDone and not q.qte then C.act(p, { action = if q.ap >= 2 and v then "Tech" else "Basic", idx = 1, battleId = b.id }) end
				if not q.mainDone and not q.qte then C.act(p, { action = "Basic", battleId = b.id }) end
			end
			if os.clock() - lastSample >= 60 then
				local n = os.clock()
				table.insert(samples, ("%.0fMB/%.0ffps"):format(Stats:GetTotalMemoryUsageMb(), (frames - lastFrames) / (n - lastSample)))
				lastSample, lastFrames = n, frames
			end
			task.wait(0.4)
		end
		fights += 1
		if b.enemy.hp <= 0 then wins += 1 end
		task.wait(1.5)
	end
	conn:Disconnect() hb:Disconnect()
	p:SetAttribute("DevBotP", nil)
	local mem1 = Stats:GetTotalMemoryUsageMb()
	return errors == 0, ("%d lutas (%d vitorias) em 9 min | memoria %.0f -> %.0f MB | por minuto: %s | erros no console: %d"):format(fights, wins, mem0, mem1, table.concat(samples, " "), errors)
end
