--!nocheck
-- Apoio da prova K1: monta a luta de verdade (CombatService, Core/Twists, TrialService, LeagueService) e um robô perfeito que joga as Provas.
local L = require("./luta")
local W = require("./mundo")
local process = require("@lune/process")
local A = {}
local ROOT = process.env.SIM or ".."
local G = L.new(ROOT, function(w) w.over["ServerScriptService/Server/Map/Ground"] = { near = function(p) return p end } end)
local function at(p) local n = nil for s in p:gmatch("[^/]+") do n = if n then n[s] else G.W.node(s, s, nil) end return n end
A.G, A.W, A.at = G, W, at
local Registry = G.W.req(at("ServerScriptService/Server/Core/Registry"))
Registry.CombatService = G.C
A.T = G.W.req(at("ServerScriptService/Server/Plugins/TrialService"))
A.S = G.W.req(at("ServerScriptService/Server/Plugins/LeagueService"))
Registry.TrialService, Registry.LeagueService = A.T, A.S
A.C = G.W.req(at("ReplicatedStorage/Shared/Configs/Trials"))
A.TR = G.W.req(at("ReplicatedStorage/Shared/Logic/TrialRules"))
A.League = G.W.req(at("ReplicatedStorage/Shared/Configs/League"))
A.LR = G.W.req(at("ReplicatedStorage/Shared/Logic/LeagueRules"))

-- uma pessoa parada no lugar pedido
function A.player(o, pos)
	local pl = G.player(o)
	pl.slot.tutorialDone = true
	A.stand(pl, pos or A.C.Pos)
	return pl
end
function A.stand(pl, pos)
	pl.Character = { FindFirstChild = function() return { Position = pos } end }
end

-- ===== o robô perfeito =====
local function cards(s, pred)
	for i, c in s.you.deck do if not c.fallen and not c.front and pred(c) then return i end end
	return nil
end
local function best(s, react)
	local b
	for _, t in s.you.techs do
		if t.power > 0 and t.kind ~= "heal" and t.kind ~= "buff" and t.ap <= s.you.ap and (not b or (react and t.kind == "react") or t.power > b.power) then b = t end
	end
	return b
end
local function heal(s)
	for _, t in s.you.techs do if t.kind == "heal" and t.ap <= s.you.ap then return t end end
	return nil
end
-- devolve a ação desta vez, ou nil = espera a vez passar
function A.plan(q, s, m)
	local k, n, you = q.extra.kind, q.extra.n, s.you
	local Cards = G.Cards
	local front for _, c in you.deck do if c.front then front = c end end
	local function swap(i) return { action = "Swap", idx = i } end
	if k == "swaps" and not m.swapped then
		local i = cards(s, function() return true end)
		if i then m.swapped = true return swap(i) end
	end
	if k == "noElement" and front and Cards.Species[front.species].element == s.enemy.element then
		local i = cards(s, function(c) return Cards.Species[c.species].element ~= s.enemy.element end)
		if i then return swap(i) end
	end
	-- troca para uma carta que bate de verdade, se a da frente só cura
	if front and Cards.Species[front.species].class == "Support" then
		local i = cards(s, function(c) return Cards.Species[c.species].class ~= "Support" and (k ~= "noElement" or Cards.Species[c.species].element ~= s.enemy.element) end)
		if i and you.hp / you.maxHp > 0.6 then return swap(i) end
	end
	if k == "domain" and not m.domain and you.ap >= G.B.Domain.AP then m.domain = true return { action = "Domain" } end
	if you.hp / you.maxHp < 0.45 then
		if you.flask > 0 and not you.flaskUsed and k ~= "noFlask" then return { action = "Flask" } end
		local h = heal(s) if h then return { action = "Tech", idx = h.idx } end
	end
	-- o que a condição pede ainda falta: não mata antes da hora (só defende, que é de graça)
	if k == "parries" and m.parries < n and s.enemy.hp / s.enemy.maxHp < 0.6 then return nil end
	if k == "breaks" and m.breaks < n then
		if s.enemy.broken then return nil end
		if you.ap >= 1 and you.aimShots < 3 then return { action = "Aim" } end
	end
	if k == "reactions" and m.reactions < n then
		if not s.enemy.status or s.enemy.status == "Mark" and not q.oil then
			if you.ap >= 3 and you.aimShots < 3 then return { action = "Aim" } end
		else
			local t = best(s, true) if t then return { action = "Tech", idx = t.idx } end
		end
		if you.ap < 6 and k ~= "noBasic" then return { action = "Basic" } end
		return nil
	end
	if you.overdrive >= you.overdriveMax and #you.techs > 0 then return { action = "Overdrive" } end
	local t = best(s)
	if t and (k ~= "noElement" or t.element ~= s.enemy.element) then return { action = "Tech", idx = t.idx } end
	if k == "noBasic" then
		if you.ap >= 1 and you.aimShots < 3 then return { action = "Aim" } end
		return nil
	end
	if s.enemy.shield > 0 and you.ap >= 1 and you.aimShots < 3 then return { action = "Aim" } end
	return { action = "Basic" }
end

-- joga uma luta já montada por start(); plan(s, m) decide. Devolve o resultado, a luta e o que a pessoa ouviu
function A.run(pl, start, plan, limit, noParry)
	W.reset()
	local H = G.handlers
	local out = { ev = {}, seeds = 0 }
	local m = { parries = 0, breaks = 0, reactions = 0 }
	local acted, ended = 0, false
	pl.hear = function(n, d)
		if n == "CombatJuiceFeedback" then
			table.insert(out.ev, d)
			if d.type == "break" then m.breaks += 1 elseif d.type == "reaction" then m.reactions += 1 end
		elseif n == "CombatStarted" then out.info = d
		elseif n == "CombatEnded" then ended = true out.over = d
		elseif n == "CombatStateUpdated" then
			out.state = d
			if d.phase == "player" and not d.you.mainDone and not d.you.downed and not d.you.qte and acted ~= d.turn then
				acted = d.turn
				W.delay(0.5, function()
					if ended or out.state.phase ~= "player" then return end
					local a = plan(out.state, m)
					if a then a.battleId = out.state.id H.CombatAction(pl, a) end
				end)
			end
		elseif n == "CombatQTESeed" then W.delay(d.targetMs / 1000 + 0.03, function() if not ended then H.CombatQTEReport(pl, { nonce = d.nonce, atMs = d.targetMs }) end end)
		elseif n == "CombatEnemyPatternSeed" and d.nonce ~= "" then
			local presses, last = {}, 0
			for _, h in d.hits do
				last = h.ImpactMs
				if noParry then continue end
				local act = if h.Telegraph == "SpecialTrap" then (if d.canTrap then "TrapTrigger" else "Dodge") else "Parry"
				if act == "Parry" then m.parries += 1 end
				table.insert(presses, { AtMs = h.ImpactMs - 60, Action = act })
			end
			W.delay((last + 60) / 1000, function() if not ended then H.CombatDefenseReport(pl, { nonce = d.nonce, turn = d.turn, battleId = d.battleId, presses = presses }) end end)
		end
	end
	local t0 = W.clock
	local b = start()
	if not b then return nil end
	out.r = W.run(function() return ended end, limit or 1500)
	if not ended then G.C.leave(pl) end
	out.b, out.secs, out.turns, out.mem = b, W.clock - t0, b.turn, m
	return out
end

-- uma prova com o robô: a pessoa parada no posto, com as anteriores já vencidas
function A.trial(q, seed, plan)
	math.randomseed(seed or q.n * 7)
	local pl = A.player({ level = 20, deck = { "brasinha" } }, A.C.Pos)
	for i = 1, q.n - 1 do pl.slot.trials[A.C.List[i].id] = 1 end
	local out = A.run(pl, function() return A.T.begin(pl, q.id) end, plan or function(s, m) return A.plan(q, s, m) end)
	out.pl = pl
	return out
end
return A
