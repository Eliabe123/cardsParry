--!nocheck
-- 3 jogadores: o 3º, de fora do grupo, pede para entrar na 1ª rodada; Domínio vale para todos; aviso rápido com espera;
-- o líder sai do jogo no meio da defesa, a liderança passa e a luta termina com prêmio para quem ficou; depois, um assiste o outro.
return function(js)
	local R = require(game.ServerScriptService.Server.Core.Registry)
	local D, C, PS, WS, BS = R.DataService, R.CombatService, R.PartyService, R.WorldSpawns, R.BattleSocial
	local p1, p2, p3 = js[1], js[2], js[3]
	for _, p in js do if not D.waitFor(p, 30) then return false, "sem perfil" end end
	for _, p in js do
		local t = os.clock()
		while (not (p.Character and p.Character:FindFirstChild("HumanoidRootPart")) or p:GetAttribute("InBattle")) and os.clock() - t < 25 do task.wait(0.3) end
		D.slot(p).trainer.level = 5
		p:SetAttribute("DevBot", "parry") p:SetAttribute("DevBotP", 0.95) p:SetAttribute("DevBotQTE", true)
	end
	local fire = game:GetService("CollectionService"):GetTagged("Fogueira")[1]
	local base = fire.Position + Vector3.new(14, 4, 14)
	for i, p in js do p.Character:PivotTo(CFrame.new(base + Vector3.new(4 * i, 0, 0))) end
	task.wait(1.5)
	if not PS.invite(p1, p2) or not PS.accept(p2) then return false, "grupo nao formou" end
	local c = WS.spawnNow("pluma", base + Vector3.new(4, 0, 6), 2)
	if not WS.startEncounter(PS.group(p1), c.id, true) then return false, "luta nao comecou" end
	local b = C.battleOf(p1)
	if not b then return false, "p1 fora da luta" end
	local function espera(f, s) local t = os.clock() while not f() and os.clock() - t < s do task.wait(0.1) end return f() end
	if not espera(function() return b.phase == "player" end, 20) then return false, "1o turno nao abriu" end
	-- entrar no meio da 1ª rodada
	if not BS.ask(p3, b.id) then return false, "pedido para entrar recusado" end
	task.wait(3) -- tempo de fotografar o cartão do pedido
	if not BS.reply(p1, p3.UserId, true) then return false, "resposta do dono nao valeu" end
	if #b.participants ~= 3 then return false, "participantes = " .. #b.participants end
	b.enemy.maxHp *= 6 b.enemy.hp = b.enemy.maxHp
	-- aviso rápido: um passa, o segundo espera
	if not BS.say(p2, 1) then return false, "aviso rapido nao saiu" end
	if BS.say(p2, 2) then return false, "aviso rapido sem espera" end
	local q = {}
	for i, p in js do q[i] = b.byUser[p.UserId] end
	task.wait(1)
	-- Domínio
	q[1].ap = 9
	C.act(p1, { action = "Domain", battleId = b.id })
	if not b.domain then return false, "Dominio nao abriu" end
	local dom = b.domain.element
	task.wait(3)
	C.act(p2, { action = "Basic", battleId = b.id })
	C.act(p3, { action = "Basic", battleId = b.id })
	if not espera(function() return b.phase == "enemy" end, 20) then return false, "defesa nao comecou" end
	task.wait(0.3)
	p1:Kick("lider saiu na defesa (teste)")
	if not espera(function() return PS.leader(p2) == p2 end, 10) then return false, "p2 nao ficou lider do grupo" end
	if not espera(function() return C.leader(b) ~= p1 end, 10) then return false, "a luta ainda acha que o lider e quem saiu" end
	local antes = {}
	for _, p in { p2, p3 } do local s = D.slot(p) antes[p] = { wins = s.stats.wins, gold = s.gold } end
	b.enemy.hp = math.min(b.enemy.hp, math.floor(b.enemy.maxHp * 0.1))
	local t0 = os.clock()
	while not b.done and os.clock() - t0 < 200 do
		if b.phase == "player" then for i = 2, 3 do if not q[i].mainDone and not q[i].downed and not q[i].qte then C.act(js[i], { action = "Basic", battleId = b.id }) end end end
		task.wait(0.4)
	end
	if not b.done then return false, ("luta travou: turno %d fase %s"):format(b.turn, tostring(b.phase)) end
	task.wait(2)
	local txt = ("Dominio de %s para 3; lider saiu na defesa; acabou no turno %d"):format(tostring(dom), b.turn)
	for _, p in { p2, p3 } do
		local s = D.slot(p)
		local w, g = s.stats.wins - antes[p].wins, s.gold - antes[p].gold
		txt ..= (" | %s vitorias +%d ouro +%d"):format(p.Name, w, g)
		if w ~= 1 or g <= 0 then return false, "premio errado: " .. txt end
	end
	-- assistir: p3 luta, p2 olha depois da 1ª rodada
	if not espera(function() return not p2:GetAttribute("InBattle") and not p3:GetAttribute("InBattle") end, 20) then return false, "presos na luta: " .. txt end
	task.wait(4)
	for i, p in { p2, p3 } do p.Character:PivotTo(CFrame.new(base + Vector3.new(4 * i, 0, 0))) end
	task.wait(1)
	local c2 = WS.spawnNow("gotinha", base + Vector3.new(8, 0, 5), 1)
	if not WS.startEncounter({ p3 }, c2.id, true) then return false, "2a luta nao comecou: " .. txt end
	local b2 = C.battleOf(p3)
	b2.enemy.maxHp *= 4 b2.enemy.hp = b2.enemy.maxHp
	local q3 = b2.byUser[p3.UserId]
	t0 = os.clock()
	while b2.turn < 2 and os.clock() - t0 < 60 do
		if b2.phase == "player" and not q3.mainDone then C.act(p3, { action = "Basic", battleId = b2.id }) end
		task.wait(0.3)
	end
	if not BS.watch(p2, b2.id) or not b2.watchers[p2] then return false, "nao conseguiu assistir: " .. txt end
	task.wait(6)
	b2.enemy.hp = 1
	t0 = os.clock()
	while not b2.done and os.clock() - t0 < 60 do
		if b2.phase == "player" and not q3.mainDone and not q3.qte then C.act(p3, { action = "Basic", battleId = b2.id }) end
		task.wait(0.3)
	end
	task.wait(3)
	if not b2.done then return false, "2a luta travou: " .. txt end
	if C.watched(p2) then return false, "quem assistia ficou preso: " .. txt end
	return true, txt .. " | assistiu e voltou ao mapa"
end
