--!nocheck
-- Revisão do Poço no servidor: o que G5_poco não toca. Todo mundo em toda fase (sair quem lidera, fechar, cair), andares fundos com cada regra, todas as Lembranças juntas,
-- conta apagada, semana que vira no meio, quem assiste, convite antigo, save que não grava.
-- uso: lune run G5_rev1 [semente] [parte]
local M = require("./servidor")
local rb = require("@lune/roblox")
local process = require("@lune/process")
local V3, CF = rb.Vector3, rb.CFrame
math.randomseed(tonumber(process.args[1]) or 5)
local only = process.args[2]
local fails, checks = 0, 0
local function check(name, ok, info) checks += 1 if not ok then fails += 1 print("FALHOU  " .. name .. (info ~= nil and ("  |  " .. tostring(info)) or "")) end end
local BOOK = "ReplicatedStorage/Shared/"
local uid = 5000
local function world(name, o)
	o = o or {}
	local s = M.server(name, { studio = true, attrs = { Flag_Creatures = false, Flag_Renown = false }, reverse = o.reverse }) -- Flag_Renown: as marcas pagam ouro (provas em K1_patente)
	s.start() M.runFor(3)
	s.R = s.Registry() s.rs = s.node("ReplicatedStorage", "ReplicatedStorage", nil)
	s.D, s.Well, s.Combat = s.R.DataService, s.R.WellService, s.R.CombatService
	s.W, s.WR, s.K = s.req(BOOK .. "Configs/Well"), s.req(BOOK .. "Logic/WellRules"), s.req(BOOK .. "Configs/Keepsakes")
	return s
end
local EDGE = V3.new(9, 3, 11)
local function root(p) return p.Character and p.Character:FindFirstChild("HumanoidRootPart") end
local function put(p, v) local r = root(p) if r then r.Position = v r.CFrame = CF.new(v) end end
local function person(s, o)
	o = o or {} uid += 1
	local p = s.join(o.uid or uid, { name = o.name }) M.runFor(o.wait or 3)
	local slot = s.D.slot(p)
	if not o.fresh then slot.tutorialDone, slot.trainer.past, slot.trainer.level, slot.lume, slot.stats.bossWins.boss1 = true, "cacador", o.level or 6, 1, 1 end
	put(p, EDGE) return p, slot
end
local function trio(s, n)
	local out = {}
	for i = 1, n or 3 do local p, slot = person(s) out[i] = { p = p, slot = slot } end
	for i = 2, #out do s.fire(out[1].p, "PartyInvite", { userId = out[i].p.UserId }) M.runFor(1.2) s.fire(out[i].p, "PartyAccept", true) M.runFor(2) end
	for i, o in out do put(o.p, EDGE + V3.new(i, 0, 0)) end
	return out
end
local function say(s, p, what, more) local d = more or {} d.what = what s.fire(p, "WellAct", d) end
local function msgs(s, p, kind) local l = {} for _, m in s.heard(p, "Well") do if m.d.s == kind then table.insert(l, m.d) end end return l end
local function last(s, p, kind) local l = msgs(s, p, kind) return l[#l] end
local function wait_(fn, secs, step) local t = 0 while t < secs do if fn() then return t end M.runFor(step or 0.25) t += step or 0.25 end return if fn() then t else nil end
local function run(s, p) return s.Well.live(p) end
local function to(s, p, phase, secs) return wait_(function() local r = run(s, p) return r ~= nil and r.phase == phase end, secs or 30, 0.1) end
local function fight(s, p, how, natural)
	local b = s.Combat.battleOf(p) if not b then return nil end
	wait_(function()
		if b.done then return true end
		for _, q in b.participants do
			if q.gone then continue end
			if how == "win" then b.enemy.hp, b.enemy.shield = math.min(b.enemy.hp, 1), 0 if b.tw and b.tw.pair then for _, e in b.tw.pair do e.hp = math.min(e.hp, 1) end end
			elseif how == "lose" then q.hp = 1 q.shield = 0 b.enemy.hp = b.enemy.maxHp b.enemy.hit = 1e5 for _, c in q.deck do c.nodes = {} end q.sources.k_stub = nil end
			if b.phase == "player" and not q.mainDone and not q.downed then s.Combat.act(q.player, { action = "Basic", battleId = b.id }) end
		end
		return b.done
	end, 240)
	return b
end
local function arenas(s) local h = s.R.Arena.hold("conta") local n = h.slot s.R.Arena.release(h) return n end
local function clean(s, name, p)
	check(name .. ": nada preso", p:GetAttribute("InWell") == nil and p:GetAttribute("InBattle") == nil and run(s, p) == nil and s.Combat.battleOf(p) == nil)
	local r = root(p) if r and p.Parent then check(name .. ": solto na borda", r.Anchored ~= true and r.CFrame.Position.Z > -100, tostring(r.CFrame.Position)) end
end
-- põe a descida numa fase, com um bolo conhecido. all = as pessoas; volta os bolos de cada uma
local PHASES = { "fall", "fight", "rest", "pick", "doors", "dive", "event", "told", "end" }
local function bring(s, all, phase)
	local lead = all[1].p
	if #all == 1 then s.Well.force(lead, { from = 3, door = "keep", event = if phase == "event" or phase == "told" then "chest" else nil })
	else say(s, lead, "jump") wait_(function() return run(s, lead) ~= nil end, 10, 0.1) end
	local r = run(s, lead)
	for i, o in all do o.slot.well.pot = { gold = 100 + i, seals = 2, mats = { Fire = 2 } } o.slot.well.at = 3 end
	if phase == "fall" then return r end
	if (phase == "event" or phase == "told") and #all > 1 then
		to(s, lead, "fight", 5) fight(s, lead, "win") to(s, lead, "pick", 5) for _, o in all do say(s, o.p, "pick", { id = last(s, o.p, "pick").options[1] }) end to(s, lead, "doors", 5)
		r.doors[1] = { kind = "event", event = "fisher" } M.runFor(1) say(s, lead, "door", { i = 1 })
	end
	if phase == "event" or phase == "told" then to(s, lead, "event", 5) if phase == "told" then M.runFor(1) say(s, lead, "event", { i = 2 }) end return r end
	to(s, lead, "fight", 5) if phase == "fight" then M.runFor(1.5) return r end
	fight(s, lead, "win") if phase == "rest" then return r end
	to(s, lead, "pick", 5) if phase == "pick" then return r end
	M.runFor(1) for _, o in all do say(s, o.p, "pick", { id = last(s, o.p, "pick").options[1] }) end to(s, lead, "doors", 5) if phase == "doors" then return r end
	M.runFor(1)
	if phase == "dive" then say(s, lead, "door", { i = 1 }) M.runFor(0.2) else say(s, lead, "rope") M.runFor(0.2) end
	return r
end
local function part(n, name, fn) if only and only ~= tostring(n) then return end print("-- " .. n .. ". " .. name) fn() end

part(1, "quem lidera sai, em cada fase, com três", function()
	for _, rev in { false, true } do
		local s = world("lider" .. tostring(rev), { reverse = rev })
		for _, ph in PHASES do
			local all = trio(s)
			local r = bring(s, all, ph)
			check(ph .. ": chegou lá", r.phase == ph, r.phase)
			local g, pot = {}, {}
			for i, o in all do g[i], pot[i] = o.slot.gold, o.slot.well.pot and o.slot.well.pot.gold end
			s.leave(all[1].p) M.runFor(0.3)
			if ph ~= "end" then check(ph .. ": quem saiu levou o dele", all[1].slot.gold - g[1] == (if ph == "fight" then math.ceil(pot[1] / 2) else pot[1]) and all[1].slot.well.pot == nil, all[1].slot.gold - g[1] .. " de " .. pot[1]) end
			-- os outros seguem até a escolha e sobem
			local b = all[2].p
			if ph ~= "end" then
				local got = wait_(function()
					local x = run(s, b) if not x or x.phase == "doors" then return true end
					if x.phase == "fight" then fight(s, b, "win") end return false
				end, 90)
				local x = run(s, b)
				check(ph .. ": os outros seguem", got and x and x.phase == "doors" and #x.crew == 2 and x.crew[1].pl == b, x and x.phase)
				local p2 = all[2].slot.well.pot.gold M.runFor(1) say(s, b, "rope") M.runFor(3)
				check(ph .. ": e sobem com tudo", all[2].slot.gold - g[2] == p2 and all[3].slot.well.pot == nil, all[2].slot.gold - g[2])
			else M.runFor(3) end
			for i = 2, 3 do check(ph .. ": um fim só", #msgs(s, all[i].p, "over") == 1, #msgs(s, all[i].p, "over")) clean(s, ph .. " " .. i, all[i].p) end
			check(ph .. ": arena solta, nenhuma luta", arenas(s) == 1 and next(s.Combat.all()) == nil)
			for i = 2, 3 do s.leave(all[i].p) end M.runFor(1)
		end
		for _, w in s.warns do if w:find("Well") or w:find("Combat") then check("sem aviso", false, w) end end
		s.alive = false
	end
end)

part(2, "o servidor cai ou fecha, em cada fase, com um e com três", function()
	for _, n in { 1, 3 } do for _, how in { "cai", "fecha" } do for _, ph in PHASES do
		local tag = ("%s em %s com %d"):format(how, ph, n)
		local s = world("srv" .. how .. ph .. n)
		local all = if n == 1 then (function() local p, slot = person(s) return { { p = p, slot = slot } } end)() else trio(s)
		for _, o in all do s.D.save(o.p, false) end M.runFor(12)
		local g0 = all[1].slot.gold
		bring(s, all, ph) M.runFor(0) for _, o in all do s.D.save(o.p, false) end
		if how == "cai" then
			if ph ~= "fight" then M.runFor(1) end
			s.alive = false M.runFor(200)
		else s.shutdown() M.runFor(35) end
		local t = world("de volta" .. how .. ph .. n)
		for i, o in all do
			local saved = M.store.data["u_" .. o.p.UserId].data.slots.slot1
			local want = saved.gold + (if saved.well.pot then saved.well.pot.gold else 0)
			local q = t.join(o.p.UserId, {}) M.runFor(9)
			local sl = t.D.slot(q)
			check(tag .. ": inteiro e uma vez, pessoa " .. i, sl.gold == want and sl.well.pot == nil and sl.gold - g0 >= (if saved.well.pot or how == "fecha" then 100 + i else 0), sl.gold .. " x " .. want .. " de " .. g0)
			t.leave(q) M.runFor(2) q = t.join(o.p.UserId, {}) M.runFor(9) check(tag .. ": nada de novo", t.D.slot(q).gold == want)
		end
		t.alive = false
	end end end
end)

part(3, "todos caem no golpe em que ele cai", function()
	local s = world("juntos") local all = trio(s) local r = bring(s, all, "fight")
	local b = s.Combat.battleOf(all[1].p)
	wait_(function() return b.phase == "player" end, 10)
	for _, q in b.participants do q.hp, q.downed, q.mainDone = 0, true, true end
	b.enemy.hp = 0 b.byUser[all[1].p.UserId].downed = false s.Combat.act(all[1].p, { action = "Wait", battleId = b.id }) b.byUser[all[1].p.UserId].mainDone = false
	s.Combat.act(all[1].p, { action = "Wait", battleId = b.id }) b.byUser[all[1].p.UserId].hp = 0 M.runFor(2)
	check("vale como vencido e todos levantam", r.phase == "pick" and r.crew[2].carry.hp >= 0.29 and r.crew[3].carry.hp >= 0.29 and last(s, all[1].p, "clear").up[all[2].p.UserId] == true, r.phase)
	s.alive = false
end)

part(4, "fundo: cada Guardião com cada regra dos cinco andares, e os ecos", function()
	local s = world("fundo") local DR = s.req(BOOK .. "Logic/DailyRules")
	local p, slot = person(s, { level = 28 }) slot.seals = 0
	local function go(n, rule, door)
		s.Well.force(p, { from = n }) local r = run(s, p)
		r.rule = rule to(s, p, "fight", 5)
		if door then -- troca a porta: fecha esta luta e abre a que se quer
			local b = s.Combat.battleOf(p) fight(s, p, "win") wait_(function() local x = run(s, p) if x and x.phase == "pick" then say(s, p, "pick", { id = last(s, p, "pick").options[1] }) end return x.phase == "doors" end, 30)
			r.rule = rule r.n = n - 1 r.doors = { door } M.runFor(1) say(s, p, "door", { i = 1 }) to(s, p, "fight", 5)
		end
		return s.Combat.battleOf(p)
	end
	local bad = 0
	for _, rule in DR.Rules do for _, tw in s.W.Guard.order do
		local d = { kind = "guard", species = "geodo", element = "Earth", level = 15, twist = tw }
		local b = go(15, rule, d)
		local e = b.enemy
		if rule.shield and math.abs(e.shieldMax / e.maxHp - rule.shield) > 0.02 then bad += 1 print("   escudo de " .. tw .. ": " .. string.format("%.2f", e.shieldMax / e.maxHp)) end
		b.enemy.hit = 0.001 M.runFor(20)
		check(tw .. " com " .. rule.id .. " luta", b.done or b.turn >= 1) fight(s, p, "win") M.runFor(3)
		check(tw .. " com " .. rule.id .. " acaba", run(s, p) and run(s, p).phase == "doors", run(s, p) and run(s, p).phase) say(s, p, "rope") M.runFor(3)
	end end
	check("Casca Dura: o escudo do Guardião é o que a placa diz", bad == 0, bad .. " fora")
	local common = 0
	for _, n in { 10, 20, 24, 25, 30, 35, 100, 200 } do
		s.Well.force(p, { from = n }) to(s, p, "fight", 5) local b = s.Combat.battleOf(p)
		check("andar " .. n .. ": números inteiros e finitos", b.enemy.maxHp > 0 and b.enemy.maxHp < 1e7 and b.enemy.level <= 30 and b.enemy.hit < 1e6 and b.enemy.hit == b.enemy.hit, b.enemy.maxHp .. " " .. b.enemy.hit)
		if n == 24 then common = b.enemy.hit elseif b.enemy.isBoss then check("andar " .. n .. ": o eco do Chefe não é um passeio perto da criatura comum", b.enemy.hit > common * 0.35, string.format("%d x %d", b.enemy.hit, common)) end
		print(("   andar %d: nível %d, vida %d, golpe %d%s"):format(n, b.enemy.level, b.enemy.maxHp, b.enemy.hit, if b.enemy.isBoss then " " .. b.enemy.bossId else ""))
		fight(s, p, "win") wait_(function() return run(s, p).phase == "doors" end, 30) say(s, p, "rope") M.runFor(3)
	end
	check("visuais todos, e o resto do save quieto", s.D.account(p).cosmetics.p_mora and (slot.stats.streak or 0) == 0 and slot.activeBattle == nil)
	for _, w in s.warns do check("sem aviso", false, w) end
	s.alive = false
end)

part(5, "todas as Lembranças juntas, contra tudo", function()
	local s = world("lembr") local all = trio(s)
	for _, o in all do o.slot.trainer.level = 12 end
	for round = 1, 4 do
		for i, o in all do put(o.p, EDGE + V3.new(i, 0, 0)) end
		say(s, all[1].p, "jump") wait_(function() return run(s, all[1].p) end, 10)
		local r = run(s, all[1].p) r.n = ({ 4, 9, 14, 24 })[round] r.rule = s.WR.rule(r.mem, function(n) return math.random(1, n) end)
		for _, m in r.crew do m.keeps = table.clone(s.K.Order) end
		to(s, all[1].p, "fight", 5)
		local t0 = M.clock
		wait_(function() local b = s.Combat.battleOf(all[1].p) if not b then return true end
			b.enemy.hit = math.min(b.enemy.hit, 5)
			for _, q in b.participants do if b.phase == "player" and not q.mainDone and not q.downed then local a = ({ "Basic", "Tech", "Swap", "Aim", "Overdrive", "Flask" })[math.random(1, 6)] s.Combat.act(q.player, { action = a, idx = math.random(1, 3), battleId = b.id }) end end
			return M.clock - t0 > 90 end, 100, 0.5)
		if s.Combat.battleOf(all[1].p) then fight(s, all[1].p, "win") end
		wait_(function() local x = run(s, all[1].p) return x == nil or x.phase == "doors" end, 40)
		check("12 Lembranças: ninguém recebe a que já tem", #msgs(s, all[1].p, "pick") == 0)
		if run(s, all[1].p) then say(s, all[1].p, "rope") end M.runFor(4)
	end
	for _, w in s.warns do check("sem aviso", false, w) end
	s.alive = false
end)

part(6, "conta apagada não volta ao placar, aqui e em outro servidor", function()
	for k in M.ordered or {} do M.ordered[k] = nil end
	local s = world("apaga") local p, slot = person(s) local q = person(s)
	s.Well.force(p, { from = 6 }) to(s, p, "fight", 5) fight(s, p, "lose") M.runFor(4)
	say(s, q, "board") M.runFor(2) check("está na placa", #last(s, q, "board").rows == 1)
	s.Well.force(p, { from = 8 }) to(s, p, "fight", 5) -- apagada no meio da descida
	M.spawn(s, function() s.D.eraseUser(p.UserId) end) M.runFor(40)
	say(s, q, "board") M.runFor(2)
	local function lines() local n = 0 for _, t in M.ordered do if t["u_" .. p.UserId] then n += 1 end end return n end
	check("apagada: nem na placa deste servidor, nem no placar", #last(s, q, "board").rows == 0 and lines() == 0, #last(s, q, "board").rows .. " " .. lines())
	-- agora ela está em outro servidor
	p = person(s) s.D.save(p, false) M.runFor(12) s.Well.force(p, { from = 9 }) to(s, p, "fight", 5)
	local t = world("dono") M.spawn(t, function() t.D.eraseUser(p.UserId) end) M.runFor(90)
	check("a gravação seguinte tira a pessoa do jogo", p.kicked ~= nil and run(s, p) == nil)
	check("e a descida dela não escreve no placar de novo", lines() == 0, lines())
	say(s, q, "board") M.runFor(2) check("nem na placa", #last(s, q, "board").rows == 0, #last(s, q, "board").rows)
	s.alive, t.alive = false, false
end)

part(7, "a semana vira no meio; o servidor cai antes de anotar", function()
	for k in M.ordered or {} do M.ordered[k] = nil end
	local s = world("semana") local p, slot = person(s)
	s.Well.force(p, { from = 6 }) to(s, p, "fight", 5)
	M.skip = (M.skip or 0) + 7 * 86400
	fight(s, p, "lose") M.runFor(4) say(s, p, "board") M.runFor(2)
	local b = last(s, p, "board")
	check("virou no meio: a placa e a minha linha dizem o mesmo", #b.rows == 1 and b.rows[1].n == 6 and b.mine.n == 6 and b.mine.place == 1, #b.rows .. " " .. b.mine.n)
	s.Well.force(p, { from = 12 }) to(s, p, "fight", 5) fight(s, p, "win") M.runFor(15) s.alive = false M.runFor(200)
	local t = world("semana2") local q = t.join(p.UserId, {}) M.runFor(15) say(t, q, "board") M.runFor(65) say(t, q, "board") M.runFor(3)
	b = last(t, q, "board")
	check("o servidor caiu: o fundo da semana entra na placa na volta", b.mine.n == 12 and #b.rows == 1 and b.rows[1].n == 12, b.mine.n .. " " .. (b.rows[1] and b.rows[1].n or "-"))
	t.alive = false
end)

part(8, "quem assiste, e o convite aceito antes de um pulo comprido", function()
	local s = world("assiste") local all = trio(s, 2) local f = person(s) put(f, EDGE)
	local b = s.Combat.begin({ f }, { kind = "mob", species = "pluma", level = 3 }) M.runFor(2)
	check("assistindo", s.Combat.watch(all[2].p, b))
	say(s, all[2].p, "jump") M.runFor(0.3) check("quem assiste não pula", run(s, all[2].p) == nil and #msgs(s, all[1].p, "ask") == 0)
	M.runFor(7) if run(s, all[1].p) then s.Well.live(all[1].p) end
	say(s, all[1].p, "jump") M.runFor(0.3)
	check("nem é puxado por quem lidera", s.Combat.watched(all[2].p) == b and #msgs(s, all[2].p, "ask") == 0 and run(s, all[1].p) ~= nil)
	fight(s, f, "win") wait_(function() if run(s, all[1].p).phase == "fight" then fight(s, all[1].p, "win") end return run(s, all[1].p).phase == "doors" end, 60) say(s, all[1].p, "rope") M.runFor(4)
	-- convite aceito lá embaixo: vai ao encontro do líder quando subir, mesmo depois de 6 minutos
	local g = person(s) put(g, V3.new(170, 3, 20)) s.fire(g, "PartyLeave", true)
	local h, hs = person(s) M.runFor(2) s.fire(g, "PartyInvite", { userId = h.UserId }) s.Well.force(h, {}) M.runFor(1) s.fire(h, "PartyAccept", true) M.runFor(1)
	local t0 = M.clock while M.clock - t0 < 330 do if not run(s, h) then break end if run(s, h).phase == "fight" then s.Combat.battleOf(h).enemy.hit = 0.001 end M.runFor(1) end
	check("ainda lá embaixo depois de cinco minutos", run(s, h) ~= nil) wait_(function() local r = run(s, h) if r.phase == "fight" then fight(s, h, "win") end return r.phase == "doors" end, 90) say(s, h, "rope") M.runFor(5)
	check("subiu: foi para perto de quem chamou", (root(h).Position - EDGE).Magnitude > 40, tostring(root(h).Position))
	s.alive = false
end)

part(9, "o save não grava no fim da descida", function()
	local s = world("falha") local p, slot = person(s) s.D.save(p, false) M.runFor(12)
	s.Well.force(p, { from = 3, gold = 90 }) to(s, p, "fight", 5) fight(s, p, "win") M.runFor(14)
	local r = run(s, p) wait_(function() if r.phase == "pick" then say(s, p, "pick", { id = last(s, p, "pick").options[1] }) end return r.phase == "doors" end, 30)
	local pot, gold = slot.well.pot.gold, slot.gold
	M.store.failNext = 3 say(s, p, "rope") M.runFor(4) check("pago na hora", slot.gold == gold + pot)
	s.alive = false M.runFor(200) M.store.failNext = 0
	local t = world("falha2") local q = t.join(p.UserId, {}) M.runFor(12)
	check("caiu sem gravar: o bolo volta uma vez só", t.D.slot(q).gold == gold + pot, t.D.slot(q).gold - gold .. " de " .. pot)
	t.alive = false
end)
check("nenhum erro em tarefa", #M.log == 0, M.log[1])
print(("G5_rev1: %d conferências, %d falhas"):format(checks, fails))
if fails > 0 then process.exit(1) end
