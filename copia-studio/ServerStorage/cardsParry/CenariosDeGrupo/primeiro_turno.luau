--!nocheck
-- Grupo que vence no 1º turno: os dois recebem o prêmio, mesmo quem ainda não tinha jogado. (Revisão de código, item 10.)
return function(js)
	local R = require(game.ServerScriptService.Server.Core.Registry)
	local D, C, PS = R.DataService, R.CombatService, R.PartyService
	for _, p in js do if not D.waitFor(p, 30) then return false, "sem perfil" end end
	for _, p in js do
		local t = os.clock()
		while (not (p.Character and p.Character:FindFirstChild("HumanoidRootPart")) or p:GetAttribute("InBattle")) and os.clock() - t < 25 do task.wait(0.3) end
	end
	if not PS.invite(js[1], js[2]) or not PS.accept(js[2]) then return false, "grupo nao formou" end
	local antes = {}
	for i, p in js do local s = D.slot(p) antes[i] = { xp = s.trainer.level * 1e6 + s.trainer.xp, gold = s.gold, wins = s.stats.wins } end
	local b = C.begin(js, { kind = "wild", species = "pluma", level = 1 })
	if not b then return false, "luta nao comecou" end
	local t0 = os.clock()
	while b.phase ~= "player" and os.clock() - t0 < 15 do task.wait(0.1) end
	b.enemy.hp = 1
	C.act(js[1], { action = "Basic", battleId = b.id })
	while not b.done and os.clock() - t0 < 60 do task.wait(0.2) end
	task.wait(1)
	local txt, ok = "turno " .. b.turn, b.done and b.turn == 1
	for i, p in js do
		local s = D.slot(p)
		local xp, gold, wins = s.trainer.level * 1e6 + s.trainer.xp - antes[i].xp, s.gold - antes[i].gold, s.stats.wins - antes[i].wins
		txt ..= (" | %s xp +%d ouro +%d vitorias +%d"):format(p.Name, xp, gold, wins)
		if xp <= 0 or gold <= 0 or wins ~= 1 then ok = false end
	end
	return ok, txt
end
