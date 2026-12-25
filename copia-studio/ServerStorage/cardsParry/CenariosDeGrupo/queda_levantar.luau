--!nocheck
-- 4 jogadores: vida do inimigo por grupo, Levantar e Último Fôlego.
return function(js)
	local R = require(game.ServerScriptService.Server.Core.Registry)
	local RS = game:GetService("ReplicatedStorage")
	local B = require(RS.Shared.Configs.BalanceConfig)
	local CM = require(RS.Shared.Logic.CombatMath)
	local D = R.DataService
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
	local PS, WS, C = R.PartyService, R.WorldSpawns, R.CombatService
	for i = 2, 4 do
		if not PS.invite(js[1], js[i]) then return false, "convite " .. i .. " recusado" end
		if not PS.accept(js[i]) then return false, "aceite " .. i .. " recusado" end
	end
	if PS.sizeOf(js[1]) ~= 4 then return false, "grupo != 4" end
	local c = WS.spawnNow("pluma", base + Vector3.new(16, 0, 0), 1)
	if not WS.startEncounter(PS.group(js[1]), c.id, true) then return false, "luta nao comecou" end
	task.wait(2)
	local b = C.battleOf(js[1])
	if not b or #b.participants ~= 4 then return false, "luta sem 4 participantes" end
	local e = b.enemy
	local esperado = math.floor(B.Enemies.CommonMob.HP * CM.levelScale(1) * CM.groupScale(4))
	if e.maxHp ~= esperado then return false, ("vida do inimigo %d, esperado %d"):format(e.maxHp, esperado) end
	local t0 = os.clock()
	while b.phase ~= "player" and os.clock() - t0 < 20 do task.wait(0.2) end
	local q = {}
	for i, p in js do q[i] = b.byUser[p.UserId] p:SetAttribute("DevBotQTE", true) p:SetAttribute("DevBot", "parry") p:SetAttribute("DevBotP", 1) end
	q[1].maxHp = 1000000 q[1].hp = 1000000
	local function derrubar(x) x.downed = true x.hp = 0 x.mainDone = true end
	derrubar(q[2]) derrubar(q[3]) derrubar(q[4])
	local rev0 = q[2].revivesLeft
	C.act(js[1], { action = "Revive", target = js[2].UserId, battleId = b.id })
	if q[2].downed then return false, "Levantar nao levantou" end
	local esperaHp = math.max(1, math.floor(q[2].maxHp * B.Coop.ReviveHPFraction))
	if q[2].hp ~= esperaHp then return false, ("vida ao levantar %d, esperado %d"):format(q[2].hp, esperaHp) end
	if q[2].revivesLeft ~= rev0 - 1 then return false, "limite de Levantar nao baixou" end
	-- o turno vai para o inimigo; antes de voltar, o levantado cai de novo: sobra só 1 de pé
	t0 = os.clock()
	while b.phase == "player" and os.clock() - t0 < 30 do task.wait(0.1) end
	if b.phase == "player" then return false, "turno nao passou para o inimigo" end
	derrubar(q[2])
	local apAntes, turno = q[1].ap, b.turn
	t0 = os.clock()
	while b.turn == turno and not b.done and os.clock() - t0 < 120 do task.wait(0.2) end
	if b.turn == turno then return false, "turno nao virou" end
	-- Último Fôlego: quem caiu acerta um toque na barra e quem tem menos AP ganha 1 (o robô do cliente toca por eles)
	local minimo = math.min(B.Combat.MaxAP, apAntes + B.Combat.TurnStartAP + B.Coop.LastBreathAP)
	t0 = os.clock()
	while q[1].ap < minimo and b.turn == turno + 1 and os.clock() - t0 < 6 do task.wait(0.1) end
	if q[1].ap < minimo then return false, ("AP %d, esperado %d ou mais (antes %d)"):format(q[1].ap, minimo, apAntes) end
	-- termina a luta com o único de pé
	e.hp = math.max(1, math.floor(e.maxHp * 0.02))
	t0 = os.clock()
	while not b.done and os.clock() - t0 < 120 do
		if b.phase == "player" and not q[1].mainDone then C.act(js[1], { action = "Basic", battleId = b.id }) end
		task.wait(0.4)
	end
	if not b.done then return false, "luta nao acabou" end
	return true, ("inimigo %d de vida (grupo de 4); Levantar deixou %d de vida; Ultimo Folego deu AP %d"):format(e.maxHp, esperaHp, q[1].ap)
end