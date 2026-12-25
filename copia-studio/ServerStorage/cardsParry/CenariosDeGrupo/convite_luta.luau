--!nocheck
-- 2 jogadores: convidar, aceitar, lutar juntos, os dois recebem prêmio.
return function(js)
	local R = require(game.ServerScriptService.Server.Core.Registry)
	local D = R.DataService
	local p1, p2 = js[1], js[2]
	for _, p in js do
		if not D.waitFor(p, 30) then return false, "sem perfil de " .. p.Name end
	end
	for _, p in js do
		local t = os.clock()
		while not (p.Character and p.Character:FindFirstChild("HumanoidRootPart")) and os.clock() - t < 20 do task.wait(0.3) end
	end
	local base = Vector3.new(0, 5, 0)
	local fire = game:GetService("CollectionService"):GetTagged("Fogueira")[1]
	if fire then base = (if fire:IsA("BasePart") then fire.Position else fire:GetPivot().Position) + Vector3.new(0, 4, 0) end
	p1.Character:PivotTo(CFrame.new(base))
	p2.Character:PivotTo(CFrame.new(base + Vector3.new(4, 0, 0)))
	task.wait(1)
	for _, p in js do
		local t = os.clock()
		while p:GetAttribute("InBattle") and os.clock() - t < 15 do task.wait(0.5) end
		if p:GetAttribute("InBattle") then return false, p.Name .. " preso em luta antes do teste" end
	end
	local PS = R.PartyService
	if not PS.invite(p1, p2) then return false, "convite recusado" end
	if not PS.accept(p2) then return false, "aceite recusado" end
	if PS.sizeOf(p1) ~= 2 or PS.sizeOf(p2) ~= 2 then return false, "grupo nao ficou com 2" end
	local g = PS.group(p1)
	if #g ~= 2 then return false, "group(p1) = " .. #g end
	local before = {}
	for _, p in js do local s = D.slot(p) before[p] = { wins = s.stats.wins, gold = s.gold } end
	local WS, C = R.WorldSpawns, R.CombatService
	-- os dois se defendem (antes ninguém defendia, e depois do ajuste de força a luta era perdida)
	for _, p in js do p:SetAttribute("DevBot", "parry") p:SetAttribute("DevBotP", 0.8) p:SetAttribute("DevBotQTE", true) end
	local c = WS.spawnNow("pluma", base + Vector3.new(10, 0, 0), 1)
	if not WS.startEncounter(g, c.id, true) then return false, "luta nao comecou" end
	task.wait(2)
	local b = C.battleOf(p1)
	if not b then return false, "p1 fora da luta" end
	if C.battleOf(p2) ~= b then return false, "p2 nao esta na mesma luta" end
	if #b.participants ~= 2 then return false, "participantes = " .. #b.participants end
	local t0 = os.clock()
	while not b.done and os.clock() - t0 < 240 do
		if b.phase == "player" then
			for _, p in js do
				local pp = b.byUser[p.UserId]
				if pp and not pp.mainDone and not pp.downed then C.act(p, { action = "Basic", battleId = b.id }) end
			end
		end
		task.wait(0.4)
	end
	if not b.done then return false, "luta nao acabou em 240 s" end
	task.wait(1)
	local linhas = {}
	for _, p in js do
		local s = D.slot(p)
		local ganhou = s.stats.wins - before[p].wins
		local ouro = s.gold - before[p].gold
		table.insert(linhas, ("%s: vitorias +%d, ouro +%d"):format(p.Name, ganhou, ouro))
		if ganhou ~= 1 or ouro <= 0 then return false, "premio errado: " .. linhas[#linhas] end
	end
	return true, table.concat(linhas, " | ") .. " | turnos " .. b.turn
end