--!nocheck
-- Itens da revisão de código (docs/trabalho/REVISAO-CODIGO.md) que ainda não tinham teste: 8, 10, 14, 21 e 25. uso: lune run revisao
local process = require("@lune/process")
local G = require("./luta").new(process.env.SIM or "..")
local W = require("./mundo")
local C, H, B = G.C, G.handlers, G.B
local RS = G.W.node("ReplicatedStorage", "ReplicatedStorage", nil)
local ok, bad = 0, {}
local function check(name, cond, extra) if cond then ok += 1 else table.insert(bad, name .. (if extra ~= nil then "  -> " .. tostring(extra) else "")) end end
local function who(o)
	local p = G.player(o)
	p.hear = function(n, d) if n == "CombatStateUpdated" then p.state = d elseif n == "CombatEnemyPatternSeed" then p.seed = d elseif n == "CombatQTESeed" then p.qte = d elseif n == "CombatEnded" then p.over = d end end
	return p
end
local function mine(p, turn) W.run(function() return p.over ~= nil or p.state and p.state.phase == "player" and p.state.turn >= (turn or 1) end, 200) end
local function act(p, a, x) x = x or {} x.action = a x.battleId = p.state.id W.clock += 1.1 H.CombatAction(p, x) end
local function defend(p, off)
	W.run(function() return p.over ~= nil or p.seed ~= nil end, 60)
	local s = p.seed
	if p.over or not s then return 0 end
	p.seed = nil
	local t = W.clock
	W.clock = math.max(W.clock, t + (s.hits[#s.hits].ImpactMs + 30) / 1000)
	local pr = {}
	for i, h in s.hits do table.insert(pr, { AtMs = h.ImpactMs - 40 + (if off then off(i) else 0), Action = "Parry" }) end
	H.CombatDefenseReport(p, { nonce = s.nonce, turn = s.turn, battleId = s.battleId, presses = pr })
	return #s.hits
end
local function begin(ps, spec) W.reset() for _, p in ps do p.state, p.seed, p.qte, p.over = nil, nil, nil, nil end local b = assert(C.begin(ps, spec)) mine(ps[1]) return b end
local function stop(ps) for _, p in ps do if C.battleOf(p) then C.leave(p) end end end

do -- 8: o toque da técnica chega depois que o relógio fechou o turno
	local a, z = who({ level = 8 }), who({ level = 8 })
	local b = begin({ a, z }, { kind = "mob", species = "geodo", level = 8 })
	b.enemy.maxHp, b.enemy.hp = 1e6, 1e6
	local me = b.byUser[a.UserId]
	me.ap = 9
	act(z, "Basic")
	-- espera quase o fim do tempo e abre uma técnica com toque
	W.clock = b.deadlineAt - 0.5
	local idx = nil
	for i, t in G.Cards.Species[me.deck[me.vi].species].techs do if t.qte and not idx then idx = i end end
	H.CombatAction(a, { action = "Tech", idx = idx, battleId = b.id })
	local q = a.qte
	check("8: a técnica com toque abriu", q ~= nil and me.qte ~= nil)
	W.run(function() return b.phase ~= "player" end, 10)
	local turn, hp, phase = b.turn, b.enemy.hp, b.phase
	check("8: o tempo acabou e a defesa começou", phase == "enemy", phase)
	if q then H.CombatQTEReport(a, { nonce = q.nonce, atMs = q.targetMs }) end
	check("8: o toque atrasado não bate de novo nem reinicia o golpe", b.enemy.hp == hp and b.phase == phase and b.turn == turn)
	stop({ a, z })
end
do -- 10: dupla que vence no 1º turno
	local a, z = who({ level = 8 }), who({ level = 8 })
	local b = begin({ a, z }, { kind = "mob", species = "gotinha", level = 3 })
	b.enemy.hp = 2
	act(a, "Basic")
	W.run(function() return b.done end, 5)
	local r = a.over and a.over.rewards
	check("10: quem bateu recebe, mesmo no 1º turno", r ~= nil and (r.xp or 0) > 0, r and r.xp)
	stop({ a, z })
end
do -- 14: toda carta tem de onde vir
	local World = G.W.req(RS.Shared.Configs.World)
	local Story = G.W.req(RS.Shared.Configs.Story)
	local Enemies = G.W.req(RS.Shared.Configs.Enemies)
	local from = {}
	local function walk(t, seen)
		if type(t) ~= "table" or seen[t] then return end
		seen[t] = true
		for k, v in t do
			if (k == "card" or k == "drop") and type(v) == "string" then from[v] = "prêmio" end
			walk(v, seen)
		end
	end
	walk(Story, {}) walk(Enemies.Bosses, {})
	local function area(t, seen) -- species, night, storm = { espécie = peso }
		if type(t) ~= "table" or seen[t] then return end
		seen[t] = true
		for k, v in t do if (k == "species" or k == "night" or k == "storm") and type(v) == "table" then for id, w in v do if type(id) == "string" and w > 0 then from[id] = from[id] or "mapa" end end else area(v, seen) end end
	end
	area(World, {})
	from[G.Cards.Starter] = from[G.Cards.Starter] or "inicial"
	local n = 0
	for id, sp in G.Cards.Species do n += 1 check("14: de onde vem " .. id, from[id] ~= nil) end
	check("14: são 20 cartas", n == 20, n)
end
do -- 21: a Refletora nunca derruba
	local Enemies = G.W.req(RS.Shared.Configs.Enemies)
	local id = nil
	for k, el in Enemies.Elites do if el.reflect then id = k end end
	local a = who({ level = 8, deck = { "gotinha" } })
	local b = begin({ a }, { kind = "mob", species = "maresia", level = 8, elite = id })
	local me = b.byUser[a.UserId]
	me.hp = 1
	act(a, "Basic")
	check("21: o reflexo para em 1 de vida", me.hp == 1 and not me.downed, me.hp)
	stop({ a })
end
do -- 25: a conta de precisão junta várias lutas da mesma pessoa; gente de verdade não é marcada
	local function play(jitter)
		local a = who({ level = 14 })
		local n, fights = 0, 0
		while n < B.ParryAudit.MinSamples + 6 and fights < 60 do
			fights += 1
			local b = begin({ a }, { kind = "mob", species = "geodo", level = 14 })
			b.enemy.maxHp, b.enemy.hp = 1e6, 1e6
			for t = 1, 6 do act(a, "Basic") n += defend(a, jitter) mine(a, t + 1) end
			b.enemy.hp = 1 act(a, "Basic") W.run(function() return b.done end, 10)
			stop({ a })
		end
		return a:GetAttribute("ParryAuditFlag") == true, n, fights
	end
	local flag, n, fights = play(nil)
	check("25: precisão de máquina é marcada, somando lutas", flag and fights > 1, ("%s com %d golpes em %d lutas"):format(tostring(flag), n, fights))
	local rng = Random and Random.new(3)
	local human = play(function() return (if rng then rng:NextInteger(-22, 22) else math.random(-22, 22)) end)
	check("25: gente de verdade não é marcada", human == false)
end
print(("revisao: %d ok, %d falhas"):format(ok, #bad))
for _, l in bad do print("FALHOU  " .. l) end
