--!nocheck
-- Um jogador SAI DE VERDADE (Kick) no meio da luta em grupo: a luta continua, o outro vence e recebe o premio, quem saiu nao quebra nada.
return function(js)
	local R = require(game.ServerScriptService.Server.Core.Registry)
	local RS = game:GetService("ReplicatedStorage")
	local D, C, PS = R.DataService, R.CombatService, R.PartyService
	local p1, p2 = js[1], js[2]
	for _, p in js do if not D.waitFor(p, 30) then return false, "sem perfil" end end
	for _, p in js do
		local t = os.clock()
		while not (p.Character and p.Character:FindFirstChild("HumanoidRootPart")) and os.clock() - t < 20 do task.wait(0.3) end
		local t2 = os.clock()
		while p:GetAttribute("InBattle") and os.clock() - t2 < 15 do task.wait(0.5) end
		p:SetAttribute("DevBot", "parry") p:SetAttribute("DevBotP", 0.95)
	end
	local fire = game:GetService("CollectionService"):GetTagged("Fogueira")[1]
	local base = (if fire:IsA("BasePart") then fire.Position else fire:GetPivot().Position) + Vector3.new(0, 4, 0)
	p1.Character:PivotTo(CFrame.new(base)) p2.Character:PivotTo(CFrame.new(base + Vector3.new(4, 0, 0)))
	task.wait(1)
	if not PS.invite(p1, p2) or not PS.accept(p2) then return false, "grupo nao formou" end
	local win0 = D.slot(p1).stats.wins
	local b = C.begin(js, { kind = "wild", species = "brasinha", level = 1 })
	if not b then return false, "luta nao comecou" end
	local q1 = b.byUser[p1.UserId]
	local kicked = false
	local t0 = os.clock()
	local err
	while not b.done and os.clock() - t0 < 180 do
		if not kicked and b.turn >= 1 and b.phase == "player" then
			-- deixa o inimigo forte o bastante para a luta durar mais um turno depois da saída
			b.enemy.hp = math.max(b.enemy.hp, math.floor(b.enemy.maxHp * 0.9))
			p2:Kick("saiu no meio da luta (teste)")
			kicked = true
			task.wait(1)
		end
		if b.phase == "player" and q1 and not q1.mainDone and not q1.downed and not q1.qte then
			C.act(p1, { action = if q1.ap >= 2 and q1.deck[q1.vi] then "Tech" else "Basic", idx = 1, battleId = b.id })
			if not q1.mainDone and not q1.qte then C.act(p1, { action = "Basic", battleId = b.id }) end
		end
		task.wait(0.4)
	end
	if not kicked then return false, "ninguem saiu (luta acabou cedo demais, turno "..b.turn..")" end
	if not b.done then return false, ("luta travou depois da saida (turno %d, vida inimigo %d/%d, fase %s)"):format(b.turn, b.enemy.hp, b.enemy.maxHp, tostring(b.phase)) end
	task.wait(1)
	local venceu = b.enemy.hp <= 0
	local ganhou = D.slot(p1).stats.wins - win0
	local txt = ("saida real no turno %d | luta acabou no turno %d | vencedor restante %s | vitorias de quem ficou +%d | jogador ainda no jogo: %s"):format(1, b.turn, tostring(venceu), ganhou, tostring(p1.Parent ~= nil))
	if not venceu then return false, "quem ficou nao venceu: "..txt end
	if ganhou ~= 1 then return false, "premio de quem ficou nao saiu uma vez so: "..txt end
	return true, txt
end
