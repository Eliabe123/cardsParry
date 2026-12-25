--!nocheck
-- Revisão da luta: milhares de lutas no servidor de verdade com gente ruim e internet ruim (0 a 600 ms). Mensagem forjada, repetida, velha,
-- fora de ordem; gente que entra, assiste e sai em qualquer hora; todo Chefe, Elite, regra do dia e a aula.
-- Depois de cada passo nada pode estar fora do limite; no fim nada pode ficar preso, sobrar ou pagar duas vezes. uso: R1_servidor [lutas] [semente]
local process = require("@lune/process")
local L = require("./luta")
local G = L.new(process.env.SIM or "..")
local W = require("./mundo")
local C, H, B = G.C, G.handlers, G.B
local N, SEED = tonumber(process.args[1] or "600"), tonumber(process.args[2] or "1")
local at = G.W.node("ReplicatedStorage", "ReplicatedStorage", nil)
local Rules = G.W.req(at.Shared.Logic.DailyRules)
local function pick(t) return t[math.random(1, #t)] end
local bad, seen, order = {}, {}, 0
local info = ""
local function fail(k, x) if not bad[k] then bad[k] = { n = 0, ex = info .. "  " .. tostring(x or "") } end bad[k].n += 1 end
local function int(x) return x == x and x % 1 == 0 end
local function inside(b)
	local e = b.enemy
	if not (e.hp >= 0 and e.hp <= e.maxHp and int(e.hp)) then fail("vida do inimigo fora do limite", e.hp .. "/" .. e.maxHp) end
	if not (e.posture >= 0 and e.posture <= e.maxPosture and int(e.posture)) then fail("Postura fora do limite", e.posture .. "/" .. e.maxPosture) end
	if not (e.shield >= 0 and e.shield <= math.max(e.shieldMax, 0)) then fail("escudo do inimigo fora do limite", e.shield) end
	if b.domain and not (b.domain.turns >= 1 and b.domain.turns <= B.Domain.Turns) then fail("Domínio com turnos errados", b.domain.turns) end
	for _, p in b.participants do
		if not (p.hp >= 0 and p.hp <= p.maxHp and int(p.hp)) then fail("vida fora do limite", p.hp .. "/" .. p.maxHp) end
		if not (p.ap >= 0 and p.ap <= B.Combat.MaxAP and int(p.ap)) then fail("AP fora do limite", p.ap) end
		if not (p.overdrive >= 0 and p.overdrive <= 100) then fail("Overdrive fora do limite", p.overdrive) end
		if not (p.shield >= 0 and p.shield <= p.maxHp and int(p.shield)) then fail("escudo fora do limite", p.shield) end
		if not (p.flask >= 0 and p.flask <= B.Combat.FlaskCharges) then fail("Frasco fora do limite", p.flask) end
		if p.downed ~= (p.hp <= 0) and not p.gone and not b.done then fail("caído com vida ou de pé sem vida", tostring(p.downed) .. " " .. p.hp) end
		for _, c in p.deck do if not (c.hp >= 0 and c.hp <= c.maxHp and int(c.hp)) then fail("vida da carta fora do limite", c.hp) end end
	end
end
local ACTS = { "Basic", "Basic", "Tech", "Tech", "Aim", "Flask", "Swap", "Trap", "Domain", "Domain", "Overdrive", "Seal", "Wait", "Revive" }
local JUNK = { 0, -1, 0.5, 1 / 0, -1 / 0, 0 / 0, 99, 1e300 }
local ELITES = G.Enemies.EliteOrder
local stats = { fim = {}, entrou = 0, assistiu = 0, saiu = 0, dominio = 0, fases = 0 }
local function newPlayer()
	local n = math.random(1, 6)
	local deck = {}
	for i = 1, n do deck[i] = pick(G.Cards.Order) end
	local p = G.player({ level = math.random(1, 20), deck = deck, sync = pick({ 60, 77, 90, 99 }), focus = pick({ "atk", "hp" }), talents = { pick(G.Talents.Order), pick(G.Talents.Order) }, oil = if math.random() < 0.3 then pick({ "Fire", "Water", "Wind" }) else nil })
	p.lat = pick({ 0, 0.05, 0.15, 0.3, 0.6 }) * (0.8 + math.random() * 0.4)
	p.ends, p.starts, p.msgs = 0, 0, {}
	p.slot.campfire.flask = math.random(0, 2)
	p.slot.pouch = { Fire = math.random(0, 3) }
	return p
end
for k = SEED, SEED + N - 1 do
	math.randomseed(k * 7919 + 3)
	W.reset()
	W.warnings = 0
	local size = pick({ 1, 1, 2, 3, 4 })
	local kind = pick({ "mob", "elite", "boss", "boss", "daily", "lesson" })
	if kind == "lesson" then size = 1 end
	local ps = {}
	for i = 1, size do ps[i] = newPlayer() end
	local spec
	if kind == "boss" then spec = { kind = "boss", bossId = pick(G.Enemies.BossOrder), level = math.random(5, 14), retry = true }
	elseif kind == "daily" then local id = pick(G.Enemies.BossOrder) spec = { kind = "boss", bossId = id, level = 8, daily = true, rule = pick(Rules.Rules), comboSeed = k, prizeFor = {} }
	elseif kind == "lesson" then spec = { kind = "mob", species = "gotinha", level = 1, firstStrike = true } spec[pick({ "tutorial", "lesson" })] = true
	else spec = { kind = "mob", species = pick(G.Cards.Order), level = math.random(1, 20), elite = if kind == "elite" then pick(ELITES) else nil, firstStrike = math.random() < 0.5 } end
	info = ("luta %d %s %s"):format(k, kind, spec.bossId or spec.elite or spec.species or "")
	local onEnd = 0
	spec.onEnd = function() onEnd += 1 end
	local extra = { newPlayer(), newPlayer() }
	local all = table.clone(ps) for _, x in extra do table.insert(all, x) end
	local b
	local old = {} -- mensagens antigas para repetir
	local function send(pl, route, msg)
		table.insert(old, { route = route, msg = msg })
		local function go() if not pl.Parent then return end H[route](pl, msg) if b then inside(b) end end
		W.delay(pl.lat, go)
		if math.random() < 0.12 then W.delay(pl.lat + math.random() * 0.8, go) end -- chegou duas vezes
	end
	local lastMove = W.clock
	for _, pl in all do
		local quit = pick({ false, false, false, false, "afk" }) -- largou o aparelho
		pl.hear = function(n, d)
			if n == "CombatEnded" then
				pl.ends += 1 if not d.watch then pl.over = d end
				stats.fim[d.result] = (stats.fim[d.result] or 0) + 1
			elseif n == "CombatStarted" then pl.starts += 1 end
			if quit == "afk" then return end
			W.delay(pl.lat, function()
				if not pl.Parent then return end
				if n == "CombatStateUpdated" and d.phase == "player" and not d.you.mainDone and math.random() < 0.8 then
					W.delay(math.random() ^ 2 * 3, function()
						for _ = 1, pick({ 1, 1, 1, 2 }) do
							local a = pick(ACTS)
							local t = nil
							for _, o in d.others do if o.canRevive then a = "Revive" t = o.userId end end
							send(pl, "CombatAction", { battleId = d.id, action = a, idx = if math.random() < 0.9 then math.random(1, 6) else pick(JUNK), target = t or pick(JUNK) })
						end
					end)
				elseif n == "CombatQTESeed" then
					local ms = pick({ d.targetMs, d.targetMs, d.durationMs + 1, pick(JUNK) })
					W.delay(math.clamp(if ms == ms then ms else 0, 0, 1700) / 1000, function() send(pl, "CombatQTEReport", { nonce = d.nonce, atMs = ms }) end)
				elseif n == "CombatEnemyPatternSeed" and d.nonce ~= "" then
					local pr = {}
					for _, h in d.hits do
						local r = math.random()
						if r < 0.75 then table.insert(pr, { AtMs = h.ImpactMs - math.random(0, 200), Action = if h.Telegraph == "SpecialTrap" and d.canTrap then "TrapTrigger" else pick({ "Parry", "Parry", "Dodge" }) }) end
					end
					if math.random() < 0.08 then pr = pick({ { { AtMs = 0 / 0, Action = "Parry" } }, { { AtMs = 100, Action = "Win" } }, { 1, 2 }, table.create(500, { AtMs = 1, Action = "Dodge" }) }) end
					W.delay((d.durationMs - 200) / 1000, function() send(pl, "CombatDefenseReport", { nonce = d.nonce, turn = d.turn, battleId = d.battleId, presses = pr }) end)
				end
			end)
		end
	end
	local t0 = W.clock
	b = C.begin(ps, spec)
	if not b then fail("não começou", "") continue end
	-- quem mexe na luta de fora
	local function chaos()
		if b.done then return end
		local r = math.random()
		if r < 0.10 and #old > 0 then local o = pick(old) local pl = pick(all) if pl.Parent then H[o.route](pl, o.msg) inside(b) end
		elseif r < 0.14 then local x = pick(extra) if x.Parent and C.join(x, b) then stats.entrou += 1 inside(b) end
		elseif r < 0.18 then local x = pick(extra) if x.Parent and C.watch(x, b) then stats.assistiu += 1 end
		elseif r < 0.20 then C.unwatch(pick(extra))
		elseif r < 0.225 then local x = pick(all) if x.Parent then x.Parent = nil C.leave(x) C.unwatch(x) stats.saiu += 1 inside(b) end
		elseif r < 0.25 and b.enemy.isBoss then b.enemy.hp = math.max(1, math.floor(b.enemy.hp * 0.6)) stats.fases += 1
		elseif r < 0.26 then b.enemy.hp = 1
		elseif r < 0.27 then local p = pick(b.participants) if not p.downed then p.hp = 1 end
		elseif r < 0.28 and spec.lesson then C.quit(ps[1]) end
		if b.domain then stats.dominio += 1 end
		W.delay(math.random() * 1.5, chaos)
	end
	W.delay(0.1, chaos)
	-- luta parada: nada muda por mais tempo que o relógio do turno
	local tk, tkAt = b.phaseToken, W.clock
	while not b.done do
		W.run(function() return b.done or b.phaseToken ~= tk end, 75)
		if b.done then break end
		if b.phaseToken == tk then fail("luta presa", b.phase .. " turno " .. b.turn) break end
		tk = b.phaseToken
		if W.clock - t0 > 5400 then fail("luta sem fim", "turno " .. b.turn) break end
	end
	W.run(function() return false end, 8)
	if not b.done then for _, pl in all do C.leave(pl) end end
	if onEnd ~= 1 then fail("onEnd " .. onEnd .. " vezes", "") end
	if next(C.all()) then fail("luta sobrou na lista", "") end
	for _, pl in all do
		local inFight = b.byUser[pl.UserId] ~= nil
		if pl.Parent then
			if C.battleOf(pl) or pl.attrs.InBattle ~= nil or C.watched(pl) then fail("pessoa ficou presa na luta", tostring(pl.attrs.InBattle)) end
			if inFight and pl.ends ~= 1 and not (pl.starts > 1) then fail("fim avisado " .. pl.ends .. " vezes", pl.starts) end
			if pl.slot.activeBattle ~= nil then fail("luta aberta sobrou no save", "") end
		end
		if pl.slot.campfire.flask < 0 or pl.slot.campfire.flask > 2 then fail("Frasco do save", pl.slot.campfire.flask) end
		for k2, v in pl.slot.campfire.oils do if v <= 0 then fail("óleo", v) end end
		if pl.slot.seals < 0 then fail("Selos negativos", pl.slot.seals) end
	end
	if W.warnings > 0 and not (W.lastWarning or ""):find("relatório recusado") then fail("aviso: " .. tostring(W.lastWarning), "") end
end
local keys = {}
for k in bad do table.insert(keys, k) end
table.sort(keys)
for _, k in keys do print(("FALHOU  %s x%d  -> %s"):format(k, bad[k].n, bad[k].ex)) end
local f = {} for k, v in stats.fim do table.insert(f, k .. " " .. v) end
print(("  fins: %s; entraram %d, assistiram %d, saíram %d, mudanças de fase %d, passos com Domínio %d"):format(table.concat(f, ", "), stats.entrou, stats.assistiu, stats.saiu, stats.fases, stats.dominio))
print(("R1 servidor: %d ok, %d falhas"):format(N, #keys))
if #keys > 0 then process.exit(1) end
