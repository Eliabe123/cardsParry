--!nocheck
-- Obra G4: os dez passos próprios da Jornada. As contas (StepRules, JourneyRules, save), as três regras de luta (Core/Twists) numa luta de
-- verdade, e o serviço no servidor de verdade: cada passo do começo ao fim, com 1 pessoa e com 2, saindo no meio, perdendo, com pedido falso.
-- uso: lune run G4_passos
local M = require("./servidor")
local L = require("./luta")
local W = require("./mundo")
local rb = require("@lune/roblox")
local V3, CF = rb.Vector3, rb.CFrame
local fails, checks = 0, 0
local function check(name, ok, info) checks += 1 if not ok then fails += 1 print("FALHOU  " .. name .. (info ~= nil and ("  |  " .. tostring(info)) or "")) end end
local function near_(a, b, tol) return math.abs(a - b) <= (tol or 0.02) end

-- ==================================================================== 1. as três regras, na luta de verdade
do
	local G = L.new(require("@lune/process").env.SIM or "..")
	local C, H, B = G.C, G.handlers, G.B
	local top = function(n) return G.W.node(n, n, nil) end
	local Steps = G.W.req(top("ReplicatedStorage").Shared.Configs.Steps)
	local Twists = G.W.req(top("ServerScriptService").Server.Core.Twists)
	local Pattern = G.W.req(top("ReplicatedStorage").Shared.Logic.Pattern)
	local N = Steps.Fights
	-- o.def = resposta a cada golpe; o.act(turno) = ações; o.each(retrato, luta) no começo de cada vez; o.stop = turno em que para
	local function play(o)
		W.reset()
		math.randomseed(o.seed or 11)
		local t = { ev = {}, snaps = {}, seeds = {}, pls = {}, overs = {} }
		for i = 1, o.n or 1 do
			local pl = G.player({ level = o.level or 8, deck = { "raiz", "bolha" }, sync = 75, talents = {} })
			t.pls[i] = pl
			local acted = 0
			pl.hear = function(n, d)
				if n == "CombatJuiceFeedback" then if i == 1 then d._t = W.clock d._turn = t.b and t.b.turn table.insert(t.ev, d) end
				elseif n == "CombatEnded" then t.overs[i] = d if i == 1 then t.ended = d end
				elseif n == "CombatStateUpdated" then
					if i == 1 then d._t = W.clock table.insert(t.snaps, d) t.snap = d end
					if d.phase == "player" and not d.you.mainDone and not d.you.downed and acted ~= d.turn and not (o.stop and d.turn >= o.stop) then
						acted = d.turn
						if o.each and i == 1 then o.each(d, t.b, t.b.byUser[pl.UserId]) end
						W.delay(0.45 + i * 0.05, function()
							if t.ended then return end
							for k, a in (o.act and o.act(d.turn, t.b, i)) or { { action = "Basic" } } do W.delay((k - 1) * 0.2, function() a.battleId = d.id H.CombatAction(pl, a) end) end
						end)
					end
				elseif n == "CombatEnemyPatternSeed" and d.nonce ~= "" then
					if i == 1 then table.insert(t.seeds, d) end
					local pr, last = {}, 0
					for _, h in d.hits do
						last = h.ImpactMs
						if o.def then table.insert(pr, { AtMs = h.ImpactMs - (if o.def == "Dodge" then 150 else 60), Action = o.def }) end
					end
					W.delay((last + 60) / 1000, function() if not t.ended then H.CombatDefenseReport(pl, { nonce = d.nonce, turn = d.turn, battleId = d.battleId, presses = pr }) end end)
				end
			end
		end
		t.b = C.begin(t.pls, { kind = "mob", species = o.species or "geodo", level = o.foe or 7, twist = o.id, comboSeed = o.combo, foeHp = o.hp })
		t.e0 = { hp = t.b.enemy.maxHp, hit = t.b.enemy.hit }
		if o.setup then o.setup(t.b, t.b.participants[1]) end
		W.run(function() return t.ended ~= nil or (o.stop and t.b.turn >= o.stop and t.b.phase == "player") end, 900)
		function t.tw(what) local out = {} for _, e in t.ev do if e.type == "twist" and e.what == what then table.insert(out, e) end end return out end
		function t.fx(ty) local out = {} for _, e in t.ev do if e.type == ty then table.insert(out, e) end end return out end
		function t.hurt() local n = 0 for _, e in t.ev do if e.type == "damage" and e.target == t.pls[1].UserId then n += e.amount end end return n end
		function t.at(turn) for _, s in t.snaps do if s.turn == turn and s.phase == "player" then return s end end return nil end
		function t.close() for _, pl in t.pls do if C.battleOf(pl) then C.leave(pl) end end W.run(function() return t.b.done end, 5) end
		return t
	end
	local function big(b) local e = b.enemy e.maxHp, e.hp, e.maxPosture, e.posture = 900000, 900000, 90000, 90000 end
	local function tough(b) for _, p in b.participants do p.maxHp, p.hp = 900000, 900000 for _, c in p.deck do c.maxHp, c.hp = 900000, 900000 end end end
	local function both(b) big(b) tough(b) end

	-- === chá ===
	local plain = play({ species = "fagulha", foe = 4, stop = 1 }) plain.close()
	local cha = play({ id = "cha", species = "fagulha", foe = 4, stop = 9, setup = both })
	check("chá: 0,9 de vida, golpe comum", near_(cha.e0.hp / plain.e0.hp, N.cha.hp) and near_(cha.e0.hit / plain.e0.hit, 1), cha.e0.hp / plain.e0.hp)
	local tea = cha.tw("tea")
	check("chá nas rodadas 2, 4 e 6, e só nelas", #tea == 3 and tea[1]._turn == 2 and tea[2]._turn == 4 and tea[3]._turn == 6 and tea[1].n == 1 and tea[3].n == 3, #tea)
	check("tira 15 de Postura e avisa quanto", tea[1] and tea[1].amount == 15, tea[1] and tea[1].amount)
	local hurts = {}
	for _, s in cha.seeds do hurts[s.turn] = s.hurt end
	check("o próximo golpe dela sai 40% mais fraco", hurts[1] and near_(hurts[2] / hurts[1], 0.6, 0.05) and near_(hurts[3] / hurts[1], 1, 0.01) and near_(hurts[4] / hurts[1], 0.6, 0.05) and near_(hurts[7] / hurts[1], 1, 0.01), ("%s %s %s"):format(hurts[1], hurts[2], hurts[3]))
	check("o retrato diz quando vem o próximo", cha.at(1).twist.id == "cha" and cha.at(1).twist.next == 1 and cha.at(2).twist.weak == true and cha.at(3).twist.weak == false and cha.at(7).twist.next == nil)
	cha.close()
	local parry = play({ id = "cha", species = "fagulha", foe = 4, stop = 3, setup = both, def = "Parry" })
	local sugar = parry.tw("sugar")
	check("cada Parry leva açúcar: mais 30", #sugar >= 1 and sugar[1].amount == 30 and sugar[1].userId == parry.pls[1].UserId, #sugar)
	parry.close()
	local broke = play({ id = "cha", species = "fagulha", foe = 4, stop = 4, setup = function(b) both(b) end, each = function(s, b) if s.turn == 1 then b.enemy.posture, b.enemy.maxPosture = 20, 100 end end, act = function(turn) return { { action = "Basic" } } end })
	check("chá na Postura baixa não passa de zero", (function() for _, s in broke.snaps do if s.enemy.posture < 0 then return false end end return true end)()) broke.close()
	local last = play({ id = "cha", species = "fagulha", foe = 4, stop = 6, def = "Parry", setup = function(b) tough(b) end, each = function(_, b) b.enemy.hp = 12 end, act = function() return { { action = "Wait" } } end })
	check("o açúcar pode acabar a luta, e a vitória vale", last.ended and last.ended.result == "Victory", last.ended and last.ended.result) last.close()
	local teaWin = play({ id = "cha", species = "fagulha", foe = 4, def = "Parry", level = 4 })
	check("chá: luta inteira, prêmio de luta comum", teaWin.ended and teaWin.ended.win and teaWin.ended.rewards.xp > 0 and teaWin.ended.rewards.gold > 0, teaWin.ended and teaWin.ended.result)
	local two = play({ id = "cha", species = "fagulha", foe = 4, n = 2, stop = 5, setup = both, def = "Parry" })
	check("chá em dupla: um chá por rodada, açúcar de quem fez o Parry", #two.tw("tea") == 2 and (function() local who = {} for _, e in two.tw("sugar") do who[e.userId] = true end return who[two.pls[1].UserId] and who[two.pls[2].UserId] end)()) two.close()
	local cap = play({ id = "cha", species = "fagulha", foe = 4, setup = function(b) b.enemy.broken, b.enemy.breakSkips = true, 3 end, act = function() return { { action = "Seal" } } end })
	check("chá: o Selo funciona como na luta comum", cap.snap.sealOk == true and cap.ended and cap.ended.win == true, cap.ended and cap.ended.result) cap.close()

	-- === fila ===
	local cas = play({ species = "cascalho", foe = 6, stop = 1 }) cas.close()
	local line = play({ id = "fila", species = "cascalho", foe = 6, stop = 2, setup = tough })
	local ln = line.b.tw.line
	check("fila: cascalho, raiz e geodo", #ln == 3 and ln[1].species == "cascalho" and ln[2].species == "raiz" and ln[3].species == "geodo")
	check("fila: 0,45, 0,5 e 0,6 da vida comum", near_(ln[1].maxHp / cas.e0.hp, 0.45) and near_(ln[2].maxHp / cas.e0.hp, 0.5) and near_(ln[3].maxHp / cas.e0.hp, 0.6), ln[1].maxHp / cas.e0.hp)
	line.close()
	local worn = play({ id = "fila", species = "cascalho", foe = 6, stop = 2, setup = tough, hp = 0.7, act = function() return { { action = "Wait" } } end })
	check("fila cansada: as três começam com 70% da vida do passo, com o mesmo tamanho de barra", (function() for i, e in worn.b.tw.line do if e.maxHp ~= ln[i].maxHp or not near_(e.hp / e.maxHp, 0.7) then return false end end return true end)(), worn.b.tw.line[2].hp / worn.b.tw.line[2].maxHp) worn.close()
	local worn2 = play({ id = "cha", species = "fagulha", foe = 4, stop = 1, hp = 0.55 })
	check("chá cansado: 0,9 da vida, e dela 55%", near_(worn2.b.enemy.hp / worn2.b.enemy.maxHp, 0.55) and near_(worn2.b.enemy.maxHp / plain.e0.hp, N.cha.hp)) worn2.close()
	local marks = {}
	local f = play({ id = "fila", species = "cascalho", foe = 6, setup = function(b, p) p.maxHp, p.hp = 5000, 3210 p.overdrive = 40 end,
		each = function(s, b, p)
			local at = b.tw.at
			marks[at] = marks[at] or { hp = p.hp, od = p.overdrive, posture = b.enemy.posture, max = b.enemy.maxPosture, broken = b.enemy.broken, sp = b.enemy.species, seal = s.sealOk, left = s.twist.left, t = s._t }
			b.enemy.hp = 1
			if at == 1 then b.enemy.posture = b.enemy.maxPosture * 0.5 end
			if at == 2 then b.enemy.posture, b.enemy.broken, b.enemy.breakSkips = 0, true, 1 end
		end })
	check("fila: as três caem numa luta só", f.ended and f.ended.result == "Victory" and marks[1].sp == "cascalho" and marks[2].sp == "raiz" and marks[3].sp == "geodo", f.ended and f.ended.result)
	check("fila: a vida da pessoa e o Overdrive continuam", marks[1].hp == 3210 and marks[2].hp >= 3210 and marks[3].hp >= marks[2].hp and marks[3].hp < 5000 and marks[2].od >= marks[1].od and marks[3].od >= marks[2].od, marks[2].hp)
	check("fila: a Postura gasta passa para a próxima", marks[2].posture < marks[2].max * 0.55 and marks[2].posture > 0 and not marks[2].broken, marks[2].posture .. "/" .. marks[2].max)
	check("fila: quebrada não passa: a próxima chega inteira", marks[3].posture == marks[3].max and not marks[3].broken, marks[3].posture)
	local foes = f.tw("foe")
	check("fila: avisa cada chegada e quantas faltam", #foes == 3 and foes[1].left == 3 and foes[2].left == 2 and foes[3].left == 1 and foes[2].at == 2)
	local downs, arrive = f.fx("foeDown"), {}
	for i, d in downs do for _, s in f.snaps do if s.phase == "player" and s._t > d._t then arrive[i] = s._t - d._t break end end end
	check("fila: 1,2 s entre uma e outra", #downs == 2 and near_(arrive[1], 1.2, 0.06) and near_(arrive[2], 1.2, 0.06), arrive[1])
	check("fila: Selo só na última", marks[1].seal == false and marks[2].seal == false and marks[3].seal == true)
	local no = play({ id = "fila", species = "cascalho", foe = 6, stop = 2, setup = both, act = function() return { { action = "Seal" }, { action = "Basic" } } end })
	check("fila: Selo cedo é recusado, com o motivo, e não gasta nada", #no.fx("sealNo") == 1 and no.fx("sealNo")[1].why == "step" and no.pls[1].slot.seals == B.Capture.StartingSeals) no.close()
	local duo = play({ id = "fila", species = "cascalho", foe = 6, n = 2, setup = function(b) for _, e in b.tw.line do e.hp = 1 end end, def = "Dodge" })
	check("fila em dupla: acaba, e os dois recebem", duo.ended and duo.ended.win and duo.overs[2] and duo.overs[2].win) duo.close()
	local dead = play({ id = "fila", species = "cascalho", foe = 6, setup = function(b, p) for _, e in b.tw.line do e.hp, e.maxHp, e.hit = 90000, 90000, 99999 end p.hp = 1 end })
	check("fila: dá para perder", dead.ended and dead.ended.result == "Defeat", dead.ended and dead.ended.result)

	-- === pressa ===
	local slow, fast = {}, {}
	for k = 1, 12 do
		local o = { species = "zunido", foe = 9, stop = 4, setup = both, seed = k, combo = k * 7 }
		local a = play(o) a.close()
		o.id = "pressa"
		local z = play(o)
		for i, s in a.seeds do
			local y = z.seeds[i]
			if not y or #y.hits ~= #s.hits then continue end
			table.insert(slow, s) table.insert(fast, y)
			local prev
			for _, h in y.hits do
				if h.ImpactMs - h.CueMs < B.Defense.MinTelegraphMs then check("pressa: aviso curto demais", false, h.ImpactMs - h.CueMs) end
				if prev and h.ImpactMs - prev < B.Defense.MinHitSpacingMs then check("pressa: golpes colados", false, h.ImpactMs - prev) end
				prev = h.ImpactMs
			end
		end
		z.close()
	end
	local ta, tb, ha, hb = 0, 0, 0, 0
	for i, s in slow do
		ta += s.hits[#s.hits].ImpactMs - s.hits[1].CueMs tb += fast[i].hits[#fast[i].hits].ImpactMs - fast[i].hits[1].CueMs
		ha += s.hurt hb += fast[i].hurt
	end
	check("pressa: os mesmos golpes, uns 25% mais rápidos", #slow >= 20 and tb / ta < 0.80 and tb / ta > 0.72, ("%d %.3f"):format(#slow, tb / ta))
	check("pressa: doem 25% menos", near_(hb / ha, 0.75, 0.02), hb / ha)
	local pw = play({ id = "pressa", species = "zunido", foe = 9, level = 10, def = "Parry" })
	check("pressa: avisa a cada ataque e dá para vencer", #pw.tw("rush") >= 1 and pw.ended and pw.ended.win, pw.ended and pw.ended.result)
	check("nenhum gancho falhou calado", (W.warnings or 0) == 0 or not tostring(W.lastWarning):find("Twists"), W.lastWarning)
	check("os dados das regras existem", Twists.Rules.cha and Twists.Rules.fila and Twists.Rules.pressa and Pattern.TELEGRAPH == 650)
end

-- ==================================================================== 2. o servidor
math.randomseed(5)
local worlds = 80
local St, R, J, JR, Schema
local function world(name, attrs)
	attrs = attrs or {}
	if attrs.Flag_Happenings == nil then attrs.Flag_Happenings = false end
	attrs.Flag_Creatures, attrs.Flag_Road, attrs.Flag_Wanted = attrs.Wild == true, attrs.Road == true, false
	attrs.Road, attrs.Wild = nil, nil
	local s = M.server(name, { studio = true, attrs = attrs })
	s.start() M.runFor(3)
	s.R = s.Registry() s.rs = s.node("ReplicatedStorage", "ReplicatedStorage", nil)
	St, R = s.req("ReplicatedStorage/Shared/Configs/Steps"), s.req("ReplicatedStorage/Shared/Logic/StepRules")
	J, JR, Schema = s.req("ReplicatedStorage/Shared/Configs/Journey"), s.req("ReplicatedStorage/Shared/Logic/JourneyRules"), s.req("ReplicatedStorage/Shared/Logic/PlayerSchema")
	worlds += 1
	local base, join = worlds * 100, s.join
	-- at = passo em que ela está: tudo o que vem antes fica pronto
	s.join = function(i, at, po)
		local p = join(base + i, { pos = V3.new(0, 3, 30) })
		M.runFor(2)
		s.set(p, at, po)
		return p, s.R.DataService.slot(p)
	end
	s.set = function(p, at, po)
		po = po or {}
		local slot = s.R.DataService.slot(p)
		if po.fresh then return end
		slot.tutorialDone, slot.trainer.past = true, po.past or "cacador"
		slot.trainer.level, slot.trainer.xp = po.level or 12, 0
		slot.steps = {}
		local ch = at and St.ById[at].chapter or po.chapter or 1
		slot.lume = ch - 1
		for b = 1, 3 do slot.stats.bossWins["boss" .. b] = if b < ch then 1 else nil end
		for c = 1, ch do for _, x in J.Chapters[c].steps do
			if at and x.step == at then break end
			if x.step and (c < ch or at) then slot.steps[x.step] = St.ById[x.step].total elseif x.contract and (c < ch or at) then slot.contracts[x.contract] = { state = "done", clues = {}, choices = {} } end
		end end
	end
	return s
end
local function hrp(p) return p.Character:FindFirstChild("HumanoidRootPart") end
local function put(p, v) local r = hrp(p) r.Position = V3.new(v.X, 3, v.Z) r.CFrame = CF.new(r.Position) end
local function far(v, d) return V3.new(v.X, 3, v.Z + (d or 30)) end
-- anda de verdade, de 0,1 em 0,1 s
local function walk(p, v, speed)
	local n = 0
	while n < 600 do
		n += 1
		local a = hrp(p).Position
		local d = V3.new(v.X - a.X, 0, v.Z - a.Z)
		local s = (speed or 20) * 0.1
		if d.Magnitude <= s then put(p, v) M.runFor(0.1) return end
		put(p, a + d.Unit * s) M.runFor(0.1)
	end
end
local function msgs(s, p, what, id) local l = {} for _, m in s.heard(p, "Step") do if (not what or m.d.what == what) and (not id or m.d.id == id) then table.insert(l, m.d) end end return l end
local function last(s, p, what) local l = msgs(s, p, what) return l[#l] end
local function wait_(fn, secs) local t = 0 while t < secs do if fn() then return true end M.runFor(0.1) t += 0.1 end return fn() end
local function wealth(slot) return slot.gold + slot.seals * 1000 end
local function xpOf(slot, s) local CM = s.req("ReplicatedStorage/Shared/Logic/CombatMath") local n = slot.trainer.xp for i = 1, slot.trainer.level - 1 do n += CM.xpForLevel(i) end return n end
local function pieces(s) local n = 0 for _, c in s.R.WorldSpawns.creatures() do if c.step then n += 1 end end return n end
local function ask(s, p, m) s.fire(p, "StepAct", m) M.runFor(0.4) end
local function friends(s, a, b) local P = s.R.PartyService P.invite(a, b) M.runFor(0.3) P.accept(b) M.runFor(0.5) end
local function cur(s, p) return JR.now(s.R.DataService.slot(p)) end
-- acaba a luta já, pela porta das outras
local function battle(s, p, how)
	local C = s.R.CombatService
	local b = C.battleOf(p)
	if not b then return nil end
	if how == "flee" then C.leave(p) M.runFor(3) return b end
	local t = 0
	while not b.done and t < 300 do
		for _, q in b.participants do
			if how == "win" then b.enemy.hp = math.min(b.enemy.hp, 1) b.enemy.shield = 0 q.hp = math.max(q.hp, 500)
			else q.hp = 1 for _, c in q.deck do c.hp = 1 end b.enemy.hp = b.enemy.maxHp end
			if b.phase == "player" and not q.mainDone and not q.downed then C.act(q.player, { action = "Basic", battleId = b.id }) end
		end
		M.runFor(0.5) t += 0.5
	end
	M.runFor(1.5)
	return b
end
local OUT = V3.new(0, 3, 30)
-- pisa na sequência que o servidor mostrou. wrong = erra a k-ésima
local function stomp(s, p, id, wrong)
	local t = St.ById[id].tune
	local seen = last(s, p, "show")
	if not wait_(function() return last(s, p, "play") ~= nil and s.R.StepService.live(p).act and s.R.StepService.live(p).act.phase == "play" end, 12) then return false end
	seen = last(s, p, "show")
	for k, i in seen.seq do
		local go = i
		if wrong == k then go = i % #t.stones + 1 if go == seen.seq[k - 1] then go = go % #t.stones + 1 end end
		local st = s.R.StepService.live(p).act
		if not st then return false end
		if not (st.k > k) then
			-- vai pelo meio, para não pisar em outra no caminho
			local c, v = t.center, t.stones[go]
			if id == "pedras" then walk(p, c) end
			walk(p, v) M.runFor(0.1)
		end
		if wrong == k then return true end
	end
	M.runFor(0.2)
	return true
end

-- ===== contas, textos e save =====
do
	local s = world("contas")
	check("dez passos, todos na Jornada, cada um no seu capítulo", (function()
		local n = 0
		for c, ch in J.Chapters do for _, x in ch.steps do if x.kind == "step" then n += 1 local d = St.ById[x.step] if not d or d.chapter ~= c then return false end end end end
		return n == 10 and #St.Order == 10
	end)())
	local function order(c) local l = {} for _, x in J.Chapters[c].steps do table.insert(l, x.id) end return table.concat(l, " ") end
	check("a ordem do projeto", order(1) == "lagoa fuga socorro chefe1 chama1" and order(2) == "vento ruina mapa arvore pedras chefe2 chama2" and order(3) == "ninho corrida vento bau melodia chefe3 chama3", order(3))
	local bad = nil
	local function texts(v, where)
		if type(v) ~= "table" then return end
		if v.pt ~= nil or v.en ~= nil then
			if type(v.pt) ~= "string" or type(v.en) ~= "string" or #v.pt == 0 or #v.en == 0 then bad = where end
			if v.pt:lower():find("trein") or v.en:lower():find("train") then bad = where .. " (palavra proibida)" end
			return
		end
		for k, x in v do if type(x) == "table" then texts(x, where .. "." .. tostring(k)) end end
	end
	for id, d in St.ById do texts(d, id) end texts(St.Fights, "Fights")
	check("todo texto em pt e en, sem a palavra proibida", bad == nil, bad)
	for id, d in St.ById do
		check(id .. ": título curto, lugares e total batem", utf8.len(d.title.pt) <= 26 and utf8.len(d.line.pt) <= 40 and utf8.len(d.why.pt) <= 60 and #d.places == (if d.kind == "torch" or d.kind == "paper" or d.kind == "tune" then d.total else 1) and d.give.xp > 0)
		if d.foe and d.foe.twist then check(id .. ": a regra existe", St.Fights[d.foe.twist] ~= nil) end
	end
	check("XP do projeto", St.ById.fuga.give.xp == 60 and St.ById.socorro.give.xp == 120 and St.ById.mapa.give.xp == 180 and St.ById.pedras.give.xp == 180 and St.ById.melodia.give.xp == 300)
	check("cinco cataventos, cada um com a sua nota", (function() local v = {} for _, d in St.ById do if d.vane then v[d.vane] = d.note end end return #v == 5 and table.concat(v) == table.concat(St.Melody) end)())
	-- JourneyRules
	local function slot(o) return { tutorialDone = true, trainer = { past = "x", level = 9, talents = {} }, lume = o.lume or 0, stats = { bossWins = o.wins or {} }, contracts = o.c or {}, steps = o.steps } end
	local done = { state = "done" }
	local one = slot({ c = { lagoa = done } })
	check("depois do contrato, a fuga", JR.now(one).kind == "step" and JR.now(one).part == "fuga" and R.current(one) == "fuga", JR.now(one).id)
	one.steps = { fuga = 4 } check("quatro tochas: ainda é a fuga", R.current(one) == "fuga" and R.panel(one, "fuga").line.pt == "Tochas acesas 4/5")
	one.steps = { fuga = 5 } check("cinco: o socorro", R.current(one) == "socorro")
	one.steps = { fuga = 5, socorro = 1 } check("e depois o Chefe", JR.now(one).id == "chefe1" and R.current(one) == nil)
	check("Chefe vencido antes: o passo não prende", JR.now(slot({ c = { lagoa = done }, wins = { boss1 = 1 } })).id == "chama1")
	check("já no capítulo 3 sem nenhum passo no save: segue do 3", R.current(slot({ lume = 2, wins = { boss1 = 1, boss2 = 1 } })) == "ninho")
	check("as três chamas: acabou, passo nenhum volta", JR.now(slot({ lume = 3, wins = { boss1 = 1, boss2 = 1, boss3 = 1 } })) == nil)
	for _, junk in { 0 / 0, -3, 1 / 0, "5", true, {} } do local x = slot({ c = { lagoa = done }, steps = { fuga = junk } }) local n = R.count(x, "fuga") check("número estragado não quebra: " .. tostring(junk), n >= 0 and n <= 5 and n % 1 == 0) end
	check("steps de outro tipo não quebra", R.count({ steps = 7 }, "fuga") == 0 and R.count(nil, "fuga") == 0 and R.done(one, "nada") == true)
	s.rs:SetAttribute("Flag_Steps", false)
	check("chave desligada: contam como feitos", JR.now(slot({ c = { lagoa = done } })).id == "chefe1" and JR.now(slot({ lume = 2, wins = { boss1 = 1, boss2 = 1 } })).id == "chefe3")
	s.rs:SetAttribute("Flag_Steps", nil)
	check("a chave mora na mesma lista das outras", s.req("ReplicatedStorage/Shared/Configs/Flags").Defaults.Steps == true)
	check("na aula, ou sem Passado: nada", R.current({ tutorialDone = false, trainer = { past = "x" }, stats = { bossWins = {} }, contracts = { lagoa = done } }) == nil and (function() local x = slot({ c = { lagoa = done } }) x.trainer.past = "" return R.current(x) == nil end)())
	-- save
	local d = Schema.newAccount(1) d.slots.a = Schema.newSlot("a", "x", 1)
	check("aventura nova nasce com steps vazio", type(d.slots.a.steps) == "table" and next(d.slots.a.steps) == nil)
	d.slots.a.steps = { fuga = 3.7, socorro = 99, mapa = -2, arvore = 0 / 0, pedras = "2", nada = 1, [4] = 1 }
	Schema.fillDefaults(d)
	local x = d.slots.a.steps
	check("save estragado: conserta e joga fora o que não conhece", x.fuga == 3 and x.socorro == 1 and x.mapa == 0 and x.arvore == nil and x.pedras == nil and x.nada == nil and x[4] == nil)
	d.slots.a.steps = nil Schema.fillDefaults(d) check("save velho ganha o campo", type(d.slots.a.steps) == "table")
	d.slots.a.steps = 5 Schema.fillDefaults(d) check("campo de outro tipo vira tabela", type(d.slots.a.steps) == "table")
	-- a criatura que cansa: contas, falas e save
	check("cansa 15% por derrota, até a metade", St.TiredMax == 4 and R.mercy(0) == 1 and near_(R.mercy(1), 0.85, 1e-6) and near_(R.mercy(3), 0.55, 1e-6) and R.mercy(4) == 0.5 and R.mercy(99) == 0.5)
	check("três falas do Pavio, pt e en, curtas", #St.Mercy.say == 3 and (function() for _, x in St.Mercy.say do if #x.pt < 8 or #x.en < 8 or utf8.len(x.pt) > 60 or utf8.len(x.en) > 60 or x.pt == x.en then return false end end return true end)())
	for _, junk in { 0 / 0, -3, "2", true, {} } do check("cansaço estragado conta zero: " .. tostring(junk), R.tired({ tired = { bau = junk } }, "bau") == 0) end
	check("e número absurdo para no teto", R.tired({ tired = { bau = 1 / 0 } }, "bau") == 4 and R.tired({ tired = 7 }, "bau") == 0 and R.tired(nil, "bau") == 0)
	check("aventura nova nasce com tired vazio", type(Schema.newSlot("b", "x", 1).tired) == "table" and next(Schema.newSlot("b", "x", 1).tired) == nil)
	d.slots.a.steps, d.slots.a.tired = { arvore = 1 }, { socorro = 2.9, bau = 1e300, ninho = -1, arvore = 3, fuga = 2, nada = 1, [3] = 1 }
	Schema.fillDefaults(d)
	x = d.slots.a.tired
	check("save estragado: inteiro, com teto, só luta de passo que ainda falta", x.socorro == 2 and x.bau == 4 and x.ninho == nil and x.arvore == nil and x.fuga == nil and x.nada == nil and x[3] == nil, tostring(x.socorro) .. " " .. tostring(x.bau))
	d.slots.a.tired = { socorro = 0 / 0, bau = "3", ninho = {} } Schema.fillDefaults(d) check("nada que não seja número fica", next(d.slots.a.tired) == nil)
	d.slots.a.tired = nil Schema.fillDefaults(d) check("save velho sem o campo: ganha vazio", type(d.slots.a.tired) == "table" and next(d.slots.a.tired) == nil and d.slots.a.steps.arvore == 1)
	d.slots.a.tired = "x" Schema.fillDefaults(d) check("tired de outro tipo vira tabela", type(d.slots.a.tired) == "table")
	-- ninguém em dois lugares
	local Road = s.req("ReplicatedStorage/Shared/Configs/Road")
	local function free(o) local t = {} for _, id in R.folk(slot(o), Road.Order) do t[id] = true end return t end
	local a1 = free({ c = { lagoa = done } })
	check("Dona Cida no muro e Nilo na árvore: os dois fora da estrada, os outros seis não", not a1.cida and not a1.nilo and #R.folk(slot({ c = { lagoa = done } }), Road.Order) == #Road.Order - 2)
	local a2 = free({ steps = { fuga = 5, socorro = 1 } }) check("socorro feito: Dona Cida livre, Nilo ainda não", a2.cida and not a2.nilo)
	local a3 = free({ lume = 1, wins = { boss1 = 1 }, steps = { arvore = 1 } }) check("árvore feita: Nilo livre", a3.nilo and a3.cida)
	local a4 = free({ wins = { boss1 = 1 } }) check("Chefe vencido antes do passo: ela não está mais no muro", a4.cida and not a4.nilo)
	check("na vila só depois de sair do muro ou da árvore", (function()
		for lume = 0, 3 do for won = lume, 3 do for _, st in { {}, { socorro = 1 }, { socorro = 1, arvore = 1 } } do
			local w = {} for b = 1, won do w["boss" .. b] = 1 end
			local o = slot({ lume = lume, wins = w, steps = st })
			for id, f in J.Folk do if JR.lit(o) >= f.flame and R.held(o, id) then return false end end
		end end end
		return true
	end)())
	s.rs:SetAttribute("Flag_Steps", false) check("chave desligada: ninguém preso", #R.folk(slot({}), Road.Order) == #Road.Order) s.rs:SetAttribute("Flag_Steps", nil)
	-- sequência, corrida
	local ok = true
	for _ = 1, 300 do local avoid = math.random(1, 4) local q = R.tune(5, 4, function(n) return math.random(1, n) end, avoid) if #q ~= 5 or q[1] == avoid then ok = false end for i = 2, 5 do if q[i] == q[i - 1] or q[i] < 1 or q[i] > 4 then ok = false end end end
	check("a sequência nunca repete a pedra de antes, nem começa onde a pessoa está", ok)
	check("juiz da sequência", R.press({ 1, 3 }, 1, 1) == "good" and R.press({ 1, 3 }, 2, 3) == "end" and R.press({ 1, 3 }, 2, 1) == "bad" and R.gap(1) == 0.55 and R.gap(2) == 0.8)
	check("cada erro dá 5 s a mais, com teto", R.secs(0) == 20 and R.secs(2) == 30 and R.secs(1e9) == 60)
	check("argola atravessada entre duas conferidas conta", R.through(V3.new(-20, 0, 0), V3.new(20, 0, 0), V3.new(0, 0, 3)) and not R.through(V3.new(-20, 0, 0), V3.new(20, 0, 0), V3.new(0, 0, 9)))
	check("teleporte não conta", R.fair(V3.new(0, 0, 0), V3.new(100, 0, 0), 0.1) == false and R.fair(V3.new(0, 0, 0), V3.new(30, 0, 0), 1.5))
	check("nenhum erro no servidor", #M.log == 0, M.log[1])
end

-- ===== 1. fuga =====
do
	local s = world("fuga")
	local d = St.ById.fuga
	local ana, sa = s.join(1, "fuga")
	local novo = s.join(9, nil, { fresh = true })
	M.runFor(1)
	check("fuga: começa sozinha, uma vez só", #msgs(s, ana, "start") == 1 and last(s, ana, "start").id == "fuga" and last(s, ana, "start").fresh == true and last(s, ana, "start").total == 5)
	check("quem está na aula não recebe nada", #s.heard(novo, "Step") == 0 and s.R.StepService.place(novo) == nil)
	put(ana, d.places[2]) M.runFor(2)
	check("tocha fora da ordem não acende", R.count(sa, "fuga") == 0 and #msgs(s, ana, "touch") == 0)
	local x0 = xpOf(sa, s)
	for i = 1, 2 do walk(ana, V3.new(d.places[i].X + 7, 0, d.places[i].Z), 60) M.runFor(1) end
	check("chegou perto: acende, e fica no save", sa.steps.fuga == 2 and #msgs(s, ana, "touch") == 2 and last(s, ana, "touch").i == 2 and last(s, ana, "touch").n == 2, sa.steps.fuga)
	ana:SetAttribute("InBattle", "x") put(ana, d.places[3]) M.runFor(2)
	check("em luta o passo espera", sa.steps.fuga == 2) ana:SetAttribute("InBattle", nil)
	put(ana, OUT) M.runFor(1)
	-- sai do servidor e volta
	local uid = ana.UserId
	s.leave(ana) M.runFor(3)
	check("saiu: nada guardado por ela", s.R.StepService.live(ana) == nil)
	worlds += 0
	local ana2 = nil
	do local base = worlds * 100 ana2 = s.join(uid - base, nil, { fresh = true }) end
	M.runFor(3) sa = s.R.DataService.slot(ana2) ana = ana2
	check("voltou: a tocha da vez espera", sa.steps.fuga == 2 and last(s, ana, "start") and last(s, ana, "start").n == 2 and last(s, ana, "start").fresh == false, sa.steps.fuga)
	for i = 3, 5 do put(ana, d.places[i]) M.runFor(1) end
	local dn = last(s, ana, "done")
	check("a quinta acaba o passo e paga 60 de XP", dn and dn.xp == 60 and sa.steps.fuga == 5 and xpOf(sa, s) - x0 == 60, xpOf(sa, s) - x0)
	check("a última tocha também avisa, antes do fim", last(s, ana, "touch").i == 5)
	check("o próximo só chega depois da cena", #msgs(s, ana, "start", "socorro") == 0) M.runFor(4)
	check("e chega: o socorro", #msgs(s, ana, "start", "socorro") == 1 and cur(s, ana).part == "socorro")
	local w = xpOf(sa, s) for i = 1, 5 do put(ana, d.places[i]) M.runFor(1) end
	check("passar de novo nas tochas não paga", xpOf(sa, s) == w and #msgs(s, ana, "done") == 1)
	check("nenhum erro no servidor", #M.log == 0, M.log[1])
	-- em dupla
	local bia, sb = s.join(2, "fuga") local caio, sc = s.join(3, "fuga") local dora, sd = s.join(4, "mapa")
	friends(s, bia, caio) friends(s, bia, dora) M.runFor(1)
	put(bia, d.places[1]) put(caio, far(d.places[1], 40)) put(dora, d.places[1]) M.runFor(1)
	check("grupo no mesmo passo, a até 60: acende para os dois", sb.steps.fuga == 1 and sc.steps.fuga == 1 and #msgs(s, dora, "touch") == 0, tostring(sc.steps.fuga))
	put(caio, far(d.places[2], 90)) put(bia, d.places[2]) M.runFor(1)
	check("longe demais: cada um com o seu", sb.steps.fuga == 2 and sc.steps.fuga == 1)
	for i = 2, 5 do put(caio, d.places[i]) put(bia, OUT) M.runFor(1) end
	check("o amigo termina sozinho; ela não perde nem ganha", sc.steps.fuga == 5 and sb.steps.fuga == 2)
end

-- ===== 2. socorro, e o que vale para toda luta de passo =====
do
	local s = world("socorro")
	local SS, C, at = s.R.StepService, s.R.CombatService, St.ById.socorro.foe.at
	local ana, sa = s.join(1, "socorro", { level = 5 })
	M.runFor(1) put(ana, far(at, 60)) M.runFor(1)
	local c = SS.live(ana).foe
	check("socorro: a Fagulha nasce, só dela, no nível 4 e com a regra do chá", c and c.species == "fagulha" and c.twist == "cha" and c.only and c.part:GetAttribute("Owner") == ana.UserId and c.part:GetAttribute("Step") == "socorro" and pieces(s) == 1)
	check("parada no lugar", (function() M.runFor(6) return (c.part.Position - at).Magnitude < 4 end)())
	put(ana, far(at, 200)) M.runFor(1.5) check("longe: sai do mapa", pieces(s) == 0)
	put(ana, far(at, 12)) M.runFor(1.5) put(ana, far(at, 3)) M.runFor(1)
	local b = C.battleOf(ana)
	check("encostou: a luta começa", b and b.tw and b.tw.id == "cha" and b.enemy.level == 4, b and b.enemy.level)
	local g0 = wealth(sa)
	battle(s, ana, "lose")
	check("e a criatura cansou uma vez: vai no recado, no save e na peça", last(s, ana, "lost") and last(s, ana, "lost").tired == 1 and sa.tired.socorro == 1 and SS.live(ana).foe.part:GetAttribute("Tired") == 1 and near_(SS.live(ana).foe.foeHp, 0.85))
	check("perdeu: avisa e não paga", last(s, ana, "lost") and last(s, ana, "lost").how == "Defeat" and sa.steps.socorro == 0 and #msgs(s, ana, "done") == 0)
	M.runFor(3) check("parada ao lado, ela não ataca de novo sozinha", ana:GetAttribute("InBattle") == nil and pieces(s) == 1)
	s.fire(ana, "BossRetry", true) M.runFor(1.5)
	check("Tentar de novo na hora", C.battleOf(ana) and C.battleOf(ana).tw.id == "cha")
	b = C.battleOf(ana) check("e ela já começa com 85% da vida", b and near_(b.enemy.hp / b.enemy.maxHp, 0.85), b and b.enemy.hp / b.enemy.maxHp)
	battle(s, ana, "lose") put(ana, far(at, 5)) M.runFor(1)
	ask(s, ana, { id = "socorro", what = "go" }) M.runFor(1)
	check("ou apertar o botão de novo", C.battleOf(ana) ~= nil)
	local xp0 = xpOf(sa, s)
	b = battle(s, ana, "win")
	local dn = last(s, ana, "done")
	check("terminou o passo: o cansaço some do save", sa.tired.socorro == nil and next(sa.tired) == nil)
	check("venceu: passo pronto e 120 de XP além da luta", sa.steps.socorro == 1 and dn and dn.xp == 120 and dn.gift == true and xpOf(sa, s) - xp0 >= 120, xpOf(sa, s) - xp0)
	check("a peça sai do mapa e a vez é do Chefe", pieces(s) == 0 and cur(s, ana).id == "chefe1", pieces(s))
	-- a Lembrança: a 1ª vitória já abre uma; a do passo espera a mesa
	check("Lembrança para escolher", #sa.keep.offer == 3)
	local n0 = #msgs(s, ana, "gift")
	if n0 == 0 then s.fire(ana, "KeepsakePick", sa.keep.offer[1]) M.runFor(2) end
	check("a do passo vem logo depois da que estava na mesa", #msgs(s, ana, "gift") == 1 and #sa.keep.offer == 3 and not sa.flags.step_gift_socorro, #msgs(s, ana, "gift"))
	s.fire(ana, "KeepsakePick", sa.keep.offer[1]) M.runFor(3)
	check("e só uma", #sa.keep.offer == 0 and #sa.keep.have == 2 and #msgs(s, ana, "gift") == 1, #sa.keep.have)
	-- mãos cheias: vira ouro
	s.set(ana, "socorro") SS.reset(ana) sa.keep.have = table.clone(s.req("ReplicatedStorage/Shared/Configs/Keepsakes").Order) while #sa.keep.have > 5 do table.remove(sa.keep.have) end sa.keep.offer = {}
	M.runFor(1) put(ana, far(at, 12)) M.runFor(1.5) put(ana, far(at, 3)) M.runFor(1) battle(s, ana, "win") M.runFor(1)
	check("mãos cheias: a Lembrança vira ouro", last(s, ana, "gift").gold == 60 and #sa.keep.have == 5 and not sa.flags.step_gift_socorro)
	-- fugir
	s.set(ana, "socorro") SS.reset(ana) M.runFor(1) put(ana, far(at, 12)) M.runFor(1.5) put(ana, far(at, 3)) M.runFor(1)
	battle(s, ana, "flee") check("fugiu: continua esperando", sa.steps.socorro == 0 and cur(s, ana).part == "socorro")
	check("fugir não cansa ninguém", R.tired(sa, "socorro") == 0 and (last(s, ana, "lost").how == "Defeat" or last(s, ana, "lost").tired == 0), last(s, ana, "lost").how)
	put(ana, far(at, 30)) M.runFor(1.5) check("e dá para voltar", pieces(s) >= 1)
	-- capturar não quebra o passo
	put(ana, far(at, 12)) M.runFor(1) put(ana, far(at, 3)) M.runFor(1)
	b = C.battleOf(ana)
	if b then b.enemy.broken, b.enemy.breakSkips = true, 9 sa.seals = 50 for _ = 1, 30 do if b.done then break end if b.phase == "player" then C.act(ana, { action = "Seal", battleId = b.id }) end M.runFor(1.5) end end
	M.runFor(1.5)
	check("capturou: o passo vale", b and b.done and sa.steps.socorro == 1 and last(s, ana, "done").id == "socorro")
	check("nenhum erro no servidor", #M.log == 0, M.log[1])
	-- em dupla, e um terceiro de outro passo que só ajuda
	local bia, sb = s.join(2, "socorro") local caio, sc = s.join(3, "socorro") local dora, sd = s.join(4, "mapa")
	friends(s, bia, caio) friends(s, bia, dora) M.runFor(1)
	put(bia, far(at, 14)) put(caio, far(at, 20)) put(dora, far(at, 22)) M.runFor(2)
	put(bia, far(at, 3)) M.runFor(1)
	b = C.battleOf(bia)
	check("o grupo entra junto", b and #b.participants == 3, b and #b.participants)
	battle(s, bia, "lose") M.runFor(1)
	check("grupo perdeu: cansa para os dois do passo; para quem só ajudou, nada", sb.tired.socorro == 1 and sc.tired.socorro == 1 and next(sd.tired) == nil and #msgs(s, dora, "lost") == 0 and last(s, caio, "lost").tired == 1)
	put(bia, far(at, 14)) put(caio, far(at, 20)) put(dora, far(at, 22)) M.runFor(2) put(bia, far(at, 3)) M.runFor(1)
	b = C.battleOf(bia) check("e na próxima ela já começa cansada, com o grupo", b and #b.participants == 3 and near_(b.enemy.hp / b.enemy.maxHp, 0.85), b and b.enemy.hp / b.enemy.maxHp)
	local xb, xc, xd = xpOf(sb, s), xpOf(sc, s), xpOf(sd, s)
	battle(s, bia, "win") M.runFor(1)
	check("quem está no passo ganha o passo; quem ajudou, só a luta", sb.steps.socorro == 1 and sc.steps.socorro == 1 and sd.steps.socorro == 1 and #msgs(s, bia, "done") == 1 and #msgs(s, caio, "done") == 1 and #msgs(s, dora, "done") == 0 and xpOf(sd, s) > xd and xpOf(sb, s) - xb >= 120, #msgs(s, dora, "done"))
	M.runFor(2) check("a cópia do amigo também sai do mapa", pieces(s) == 0, pieces(s))
	-- estranho não mexe
	local eva = s.join(5, "socorro") put(eva, far(at, 14)) M.runFor(1.5)
	local rui = s.join(6, "mapa") put(rui, far(at, 6)) SS.live(eva).foe.prompt.Triggered:Fire(rui) M.runFor(1)
	check("quem não é dono nem do grupo: nada", rui:GetAttribute("InBattle") == nil)
	-- sai do jogo no meio da luta
	put(eva, far(at, 3)) M.runFor(1) check("luta aberta", C.battleOf(eva) ~= nil) s.leave(eva) M.runFor(4)
	check("saiu no meio da luta: nada sobra", pieces(s) == 0 and SS.live(eva) == nil, pieces(s))
	check("nenhum erro no servidor (2)", #M.log == 0, M.log[1])
end

-- ===== 2b. a cena do passo é só dela: criatura do mapa não passeia ali, nem na festa depois da luta =====
do
	local s = world("cena", { Wild = true })
	local SS, WS, at = s.R.StepService, s.R.WorldSpawns, St.ById.socorro.foe.at
	local ana, sa = s.join(1, "socorro", { level = 5 })
	M.runFor(1) put(ana, far(at, 40)) M.runFor(6)
	local wild = {}
	for _, c in WS.creatures() do if not c.step and not c.boss and not c.ownerId then c.aggro = false table.insert(wild, c) end end
	local function gap(c) return V3.new(c.part.Position.X - at.X, 0, c.part.Position.Z - at.Z).Magnitude end
	check("há criaturas soltas no mapa", #wild >= 3, #wild)
	local c = wild[1]
	c.part.Position = V3.new(at.X + 4, c.part.Position.Y, at.Z + 2)
	M.runFor(8)
	check("antes da luta: a que estava na cena dá licença", gap(c) > 13, gap(c))
	put(ana, far(at, 12)) M.runFor(1.5) put(ana, far(at, 3)) M.runFor(1)
	-- entraram enquanto a pessoa lutava longe dali: uma na cena, outra entre a cena e a câmera, outra colada na câmera
	local free = {} for _, x in WS.creatures() do if not x.step and not x.boss and not x.ownerId and not x.engaged and x.part.Parent then x.aggro = false table.insert(free, x) end end
	for i, to in { V3.new(-3, 0, 5), V3.new(1, 0, 19), V3.new(6, 0, 27) } do free[i].part.Position = V3.new(at.X + to.X, free[i].part.Position.Y, at.Z + to.Z) end
	-- a mais perto da cena (dz = 0) ou da faixa da câmera, entre as que existem agora: bicho que o mapa recolheu não conta
	local function near(dz) local m = math.huge for _, x in WS.creatures() do if not x.step and not x.boss and not x.ownerId and x.part.Parent then m = math.min(m, V3.new(x.part.Position.X - at.X, 0, x.part.Position.Z - at.Z - dz).Magnitude) end end return m end
	check("há três onde não deviam estar", near(0) < 7 and near(14) < 7 and near(28) < 7)
	battle(s, ana, "win")
	check("venceu", sa.steps.socorro == 1 and ana:GetAttribute("InBattle") == nil)
	put(ana, far(at, 3)) M.runFor(6)
	check("voltou da luta: a cena está livre para a festa", near(0) > 13, near(0))
	check("e a câmera também", near(14) > 13 and near(28) > 13, math.min(near(14), near(28)))
	local least, fought = math.huge, false
	for _ = 1, 80 do
		for _, x in wild do if x.part.Parent then x.target, x.waitUntil, x.aggro = V3.new(at.X, x.part.Position.Y, at.Z), 0, true least = math.min(least, gap(x)) end end
		M.runFor(0.5)
		fought = fought or ana:GetAttribute("InBattle") ~= nil
	end
	check("40 s de festa: ninguém entra na cena nem ataca", least > 11 and not fought, least)
	M.runFor(60)
	check("depois o lugar volta a ser de todos", #SS.scenes(ana) == 0, #SS.scenes(ana))
	check("nenhum erro no servidor", #M.log == 0, M.log[1])
end

-- ===== 3. mapa =====
do
	local s = world("mapa")
	local d = St.ById.mapa
	local ana, sa = s.join(1, "mapa") M.runFor(1)
	put(ana, d.places[1]) M.runFor(1.2)
	check("mapa: pegou o 1º encostando", sa.steps.mapa == 1 and last(s, ana, "touch").i == 1)
	put(ana, d.places[2]) M.runFor(0.3)
	local h = last(s, ana, "hop")
	check("o 2º foge, uma vez, uns 12 passos", h and h.i == 2 and math.abs((h.to - h.from).Magnitude - 12) < 1 and sa.steps.mapa == 1, h and (h.to - h.from).Magnitude)
	put(ana, d.hops[2]) M.runFor(0.6) check("voando ninguém pega", sa.steps.mapa == 1)
	M.runFor(1.6) check("pousou: agora sim", sa.steps.mapa == 2 and #msgs(s, ana, "hop") == 1)
	check("o lugar da vez acompanha o papel", (s.R.StepService.place(ana) - d.places[3]).Magnitude < 1)
	put(ana, d.places[3]) M.runFor(1.2) put(ana, OUT) M.runFor(1)
	put(ana, d.places[4]) M.runFor(0.3) check("o 4º também foge", #msgs(s, ana, "hop") == 2 and (s.R.StepService.place(ana) - d.hops[4]).Magnitude < 1)
	put(ana, d.places[4]) M.runFor(3) check("onde ele estava não há mais nada", sa.steps.mapa == 3)
	put(ana, d.hops[4]) M.runFor(1.2) local x0 = xpOf(sa, s) put(ana, d.places[5]) M.runFor(2.4)
	check("o último também foge", #msgs(s, ana, "hop") == 3 and sa.steps.mapa == 4) put(ana, d.hops[5]) M.runFor(1.2)
	check("cinco pedaços: 180 de XP e a vez é da árvore", sa.steps.mapa == 5 and xpOf(sa, s) - x0 == 180 and cur(s, ana).part == "arvore", xpOf(sa, s) - x0)
	local bia, sb = s.join(2, "mapa") local caio, sc = s.join(3, "mapa") friends(s, bia, caio) M.runFor(1)
	for i = 1, 5 do put(caio, far(d.places[i], 20)) put(bia, d.places[i]) M.runFor(1) if d.hops[i] then put(bia, d.hops[i]) M.runFor(2.4) end end
	check("em dupla: os dois completam, o papel foge uma vez só para cada", sb.steps.mapa == 5 and sc.steps.mapa == 5 and #msgs(s, caio, "hop") == 3 and #msgs(s, caio, "done") == 1, tostring(sc.steps.mapa))
	check("nenhum erro no servidor", #M.log == 0, M.log[1])
end

-- ===== 4. árvore, 6. ninho e 9. baú =====
do
	local s = world("lutas")
	local SS, C = s.R.StepService, s.R.CombatService
	local ana, sa = s.join(1, "arvore", { level = 9 })
	local at = St.ById.arvore.foe.at
	M.runFor(1) put(ana, far(at, 14)) M.runFor(1.5)
	check("árvore: três embaixo, e só a da frente abre a luta", pieces(s) == 3 and #SS.live(ana).crowd == 2 and SS.live(ana).crowd[1].prompt.Enabled == false and SS.live(ana).crowd[1].part:GetAttribute("StepExtra") == 2, pieces(s))
	put(ana, far(at, 2.5)) M.runFor(1)
	local b = C.battleOf(ana)
	check("a luta é a fila, no nível da pessoa", b and b.tw.id == "fila" and b.enemy.level == 8, b and b.enemy.level)
	battle(s, ana, "lose") check("a fila cansou uma vez", sa.tired.arvore == 1 and last(s, ana, "lost").tired == 1)
	check("perdeu: as três continuam lá", pieces(s) == 3 and last(s, ana, "lost").id == "arvore", pieces(s))
	put(ana, far(at, 12)) M.runFor(1) put(ana, far(at, 2.5)) M.runFor(1)
	b = C.battleOf(ana) check("e as três voltam com 85%", b and (function() for _, e in b.tw.line do if not near_(e.hp / e.maxHp, 0.85) then return false end end return true end)())
	b = battle(s, ana, "win")
	check("venceu as três: passo pronto, mapa limpo", b and b.tw.at == 3 and sa.steps.arvore == 1 and pieces(s) == 0 and last(s, ana, "done").xp == 180 and last(s, ana, "done").gift == true, pieces(s))
	-- ninho
	s.set(ana, "ninho") M.runFor(5) at = St.ById.ninho.foe.at put(ana, far(at, 12)) M.runFor(1.5) put(ana, far(at, 2)) M.runFor(1)
	b = C.battleOf(ana) check("ninho: a pressa", b and b.tw.id == "pressa" and b.enemy.species == "zunido")
	battle(s, ana, "win")
	local dn = last(s, ana, "done")
	check("catavento 1 gira e devolve a nota", sa.steps.ninho == 1 and dn.vane == 1 and dn.note == St.Melody[1] and dn.xp == 300 and R.vanes(sa)[1] == true and R.vanes(sa)[2] == false)
	-- baú
	s.set(ana, "bau") M.runFor(5) at = St.ById.bau.foe.at put(ana, far(at, 12)) M.runFor(1.5) put(ana, far(at, 2)) M.runFor(1)
	b = C.battleOf(ana) check("baú: um Elite Veloz, luta comum com revanche", b and b.enemy.elite == "Swift" and b.tw == nil and b.spec.retry == true and near_(b.enemy.hp / b.enemy.maxHp, St.ById.bau.foe.hp))
	local g0, s0 = sa.gold, sa.seals
	-- seis derrotas: cansa quatro vezes e para na metade; sair do mapa e voltar não apaga
	local seen = {}
	for k = 1, 6 do
		battle(s, ana, "lose") seen[k] = last(s, ana, "lost").tired
		if k == 3 then put(ana, far(at, 200)) M.runFor(2) check("longe, a criatura sai do mapa", pieces(s) == 0) end
		put(ana, far(at, 12)) M.runFor(2) put(ana, far(at, 2)) M.runFor(1)
		b = C.battleOf(ana)
		check("baú: vida certa depois da derrota " .. k, b and near_(b.enemy.hp / b.enemy.maxHp, St.ById.bau.foe.hp * R.mercy(k)), b and b.enemy.hp / b.enemy.maxHp)
	end
	check("o recado conta até o teto", table.concat(seen, " ") == "1 2 3 4 4 4" and sa.tired.bau == 4, table.concat(seen, " "))
	battle(s, ana, "win")
	dn = last(s, ana, "done")
	check("o baú abre: ouro, 2 Selos e Lembrança", sa.steps.bau == 1 and dn.gold == 150 and dn.seals == 2 and dn.gift and sa.gold - g0 >= 150 and sa.seals - s0 >= 2, sa.gold - g0)
	-- dupla no baú (luta sem regra: o grupo ainda ajuda)
	local bia, sb = s.join(2, "bau") friends(s, ana, bia) M.runFor(1) put(bia, far(at, 12)) put(ana, far(at, 16)) M.runFor(1.5) put(bia, far(at, 2)) M.runFor(1)
	b = C.battleOf(bia) check("no baú o grupo entra junto", b and #b.participants == 2, b and #b.participants)
	battle(s, bia, "win") check("quem já fez não ganha de novo", sb.steps.bau == 1 and #msgs(s, ana, "done", "bau") == 1)
	-- trocar de aventura no meio da luta não deixa criatura solta
	check("nenhuma peça sobrou", pieces(s) == 0, pieces(s))
	check("nenhum erro no servidor", #M.log == 0, M.log[1])
end

-- ===== 5. pedras e 10. melodia =====
do
	local s = world("pedras")
	local SS, d = s.R.StepService, St.ById.pedras
	local t = d.tune
	local ana, sa = s.join(1, "pedras") M.runFor(1)
	put(ana, t.stones[1]) M.runFor(2) check("pedras: sem passar pelo meio não começa", SS.live(ana).act == nil)
	walk(ana, t.center) M.runFor(0.3)
	local sh = last(s, ana, "show")
	check("encostou no meio: mostra 3", sh and #sh.seq == 3 and sh.round == 1 and sh.gap == 0.55 and s.R.WorldSpawns.isSafe(ana), sh and #sh.seq)
	put(ana, t.stones[sh.seq[1]]) M.runFor(0.3)
	check("pisar enquanto ela mostra não conta", #msgs(s, ana, "good") == 0 and #msgs(s, ana, "bad") == 0)
	put(ana, t.center) stomp(s, ana, "pedras", 2)
	check("errou: suspira, e a rodada não anda", #msgs(s, ana, "bad") == 1 and last(s, ana, "bad").misses == 1 and sa.steps.pedras == 0)
	M.runFor(1.6) local again = last(s, ana, "show")
	check("mostra a mesma, de novo", table.concat(again.seq) == table.concat(sh.seq) and again.why == "again" and again.gap == 0.55)
	put(ana, t.center) stomp(s, ana, "pedras", 1) M.runFor(1.6)
	check("dois erros: mais devagar", last(s, ana, "show").gap == 0.8, last(s, ana, "show").gap)
	put(ana, t.center) local shows = #msgs(s, ana, "show") M.runFor(17)
	check("12 s sem pisar: mostra de novo, sem contar erro", #msgs(s, ana, "show") == shows + 1 and last(s, ana, "show").why == "idle" and #msgs(s, ana, "bad") == 2, #msgs(s, ana, "show") - shows)
	stomp(s, ana, "pedras")
	check("acertou as 3: rodada feita e no save", sa.steps.pedras == 1 and last(s, ana, "touch").n == 1, sa.steps.pedras)
	M.runFor(2) check("a 2ª tem 4 e volta ao ritmo normal", #last(s, ana, "show").seq == 4 and last(s, ana, "show").gap == 0.55 and last(s, ana, "show").round == 2)
	check("e não começa na pedra em que ela está", last(s, ana, "show").seq[1] ~= sh.seq[3])
	put(ana, far(t.center, 60)) M.runFor(1) check("saiu de perto: para", last(s, ana, "off") and last(s, ana, "off").why == "far" and SS.live(ana).act == nil)
	walk(ana, t.center, 60) M.runFor(0.3) check("voltou: recomeça a rodada 2", last(s, ana, "show").round == 2 and #last(s, ana, "show").seq == 4 and sa.steps.pedras == 1)
	stomp(s, ana, "pedras") M.runFor(2) check("a 3ª tem 5", #last(s, ana, "show").seq == 5)
	local x0 = xpOf(sa, s) stomp(s, ana, "pedras")
	check("terminou: 180 de XP e a vez é do Chefe", sa.steps.pedras == 3 and xpOf(sa, s) - x0 == 180 and cur(s, ana).id == "chefe2" and SS.live(ana).act == nil, tostring(sa.steps.pedras))
	-- dupla: a mesma roda, cada um pisa um pouco
	local bia, sb = s.join(2, "pedras") local caio, sc = s.join(3, "pedras") friends(s, bia, caio) M.runFor(1)
	put(caio, far(t.center, 15)) put(bia, t.center) M.runFor(0.3)
	check("dupla: os dois veem a mesma sequência", SS.live(bia).act ~= nil and SS.live(bia).act == SS.live(caio).act and table.concat(last(s, bia, "show").seq) == table.concat(last(s, caio, "show").seq))
	wait_(function() return SS.live(bia).act.phase == "play" end, 8)
	local seq = last(s, bia, "show").seq
	put(bia, t.stones[seq[1]]) M.runFor(0.3) put(bia, t.center) M.runFor(0.2) put(caio, t.stones[seq[2]]) M.runFor(0.3) put(bia, t.stones[seq[3]]) M.runFor(0.3)
	check("pisada de qualquer um vale para os dois", sb.steps.pedras == 1 and sc.steps.pedras == 1, tostring(sc.steps.pedras))
	s.leave(caio) M.runFor(2) check("um saiu: o outro continua", SS.live(bia).act ~= nil and #last(s, bia, "show").seq == 4)
	bia:SetAttribute("InBattle", "x") M.runFor(0.3) check("entrou em luta: a roda para", SS.live(bia).act == nil and last(s, bia, "off").why == "busy") bia:SetAttribute("InBattle", nil)
	-- tela aberta
	put(bia, far(t.center, 8)) M.runFor(0.5) ask(s, bia, { id = "pedras", what = "wait", on = true }) put(bia, t.center) M.runFor(1)
	check("tela aberta: o passo espera", SS.live(bia).act == nil and SS.live(bia).wait ~= nil)
	ask(s, bia, { id = "pedras", what = "wait", on = false }) M.runFor(0.3) check("fechou: segue", SS.live(bia).act ~= nil)
	ask(s, bia, { id = "pedras", what = "wait", on = true }) check("abrir no meio também para a roda", SS.live(bia).act == nil)
	put(bia, far(t.center, 40)) M.runFor(0.5) check("andou: a espera esquecida cai sozinha", SS.live(bia).wait == nil)
	-- melodia
	local eva, se = s.join(4, "melodia") M.runFor(1) local mt = St.ById.melodia.tune
	for i = 1, #St.Melody - 1 do
		local a, b = mt.stones[St.Melody[i]], mt.stones[St.Melody[i + 1]]
		for k, c in mt.stones do
			if c == a or c == b then continue end
			local ab, ac = b - a, c - a
			local u = math.clamp(ac:Dot(ab) / ab:Dot(ab), 0, 1)
			check("melodia: indo da " .. St.Melody[i] .. " para a " .. St.Melody[i + 1] .. ", a " .. k .. " fica longe do caminho", (ac - ab * u).Magnitude >= St.Tune.stone + 2, (ac - ab * u).Magnitude)
		end
	end
	walk(eva, mt.center, 80) M.runFor(0.3)
	check("melodia: começa pelas três primeiras", table.concat(last(s, eva, "show").seq) == table.concat(St.Melody, "", 1, 3), last(s, eva, "show") and table.concat(last(s, eva, "show").seq))
	stomp(s, eva, "melodia", 3) M.runFor(1.6) check("errou uma nota: canta de novo a mesma", last(s, eva, "show").why == "again" and table.concat(last(s, eva, "show").seq) == table.concat(St.Melody, "", 1, 3))
	put(eva, mt.center) stomp(s, eva, "melodia") M.runFor(2)
	check("depois as cinco, sempre as mesmas", se.steps.melodia == 1 and table.concat(last(s, eva, "show").seq) == table.concat(St.Melody), table.concat(last(s, eva, "show").seq))
	put(eva, mt.center) stomp(s, eva, "melodia")
	check("tocou de volta: 300 de XP, catavento 5, e a vez é do Chefe", se.steps.melodia == 2 and last(s, eva, "done").vane == 5 and cur(s, eva).id == "chefe3" and #R.vanes(se) == 5, tostring(se.steps.melodia))
	check("nenhum erro no servidor", #M.log == 0, M.log[1])
end

-- ===== 7. corrida =====
do
	local s = world("corrida")
	local SS, d = s.R.StepService, St.ById.corrida
	local ana, sa = s.join(1, "corrida") M.runFor(1)
	walk(ana, d.places[1], 90) M.runFor(0.2)
	local r = last(s, ana, "race")
	check("corrida: encostou, abriu", r and r.secs == 20 and r.of == 3 and r.tries == 0)
	put(ana, d.rings[3]) M.runFor(0.3) check("argola fora da ordem não conta", #msgs(s, ana, "good") == 0)
	put(ana, d.places[1]) M.runFor(22)
	local l = last(s, ana, "late")
	check("passou o tempo: o vento espera, e dá 5 s a mais", l and l.tries == 1 and l.secs == 25 and sa.steps.corrida == 0 and SS.live(ana).act == nil)
	M.runFor(3) check("parada na largada não recomeça sozinha", SS.live(ana).act == nil and #msgs(s, ana, "race") == 1)
	ask(s, ana, { id = "corrida", what = "go" }) check("mas pedir recomeça na hora", #msgs(s, ana, "race") == 2 and last(s, ana, "race").secs == 25)
	walk(ana, d.rings[1], 22) check("primeira argola", last(s, ana, "good") and last(s, ana, "good").k == 1)
	walk(ana, d.rings[2], 22) check("segunda", last(s, ana, "good").k == 2)
	local x0 = xpOf(sa, s) walk(ana, d.rings[3], 22)
	check("terceira: 300 de XP e catavento 2", last(s, ana, "good").k == 3 and sa.steps.corrida == 1 and last(s, ana, "done").vane == 2 and xpOf(sa, s) - x0 == 300, tostring(sa.steps.corrida))
	-- depressa demais
	local bia, sb = s.join(2, "corrida") M.runFor(1) put(bia, d.places[1]) M.runFor(0.2)
	for i = 1, 3 do put(bia, d.rings[i]) M.runFor(0.1) end
	check("teleporte de argola em argola não vale", sb.steps.corrida == 0 and #msgs(s, bia, "done") == 0)
	bia:SetAttribute("InBattle", "x") M.runFor(0.3) check("caiu numa luta: a corrida some sem castigo", SS.live(bia).act == nil and SS.live(bia).tries == 0) bia:SetAttribute("InBattle", nil)
	-- dupla
	local caio, sc = s.join(3, "corrida") friends(s, bia, caio) put(bia, far(d.places[1], 12)) put(caio, far(d.places[1], 14)) M.runFor(0.5) put(bia, d.places[1]) M.runFor(0.3)
	check("dupla: a mesma corrida", SS.live(caio).act ~= nil and SS.live(caio).act == SS.live(bia).act)
	walk(bia, d.rings[1], 22) walk(bia, d.rings[2], 22) walk(caio, d.rings[3], 40)
	check("cada um passa numa, os dois chegam", sb.steps.corrida == 1 and sc.steps.corrida == 1, tostring(sc.steps.corrida))
	check("nenhum erro no servidor", #M.log == 0, M.log[1])
end

-- ===== 8. vento =====
do
	local s = world("vento")
	local SS, d = s.R.StepService, St.ById.vento
	local at = V3.new(d.places[1].X, 3, d.places[1].Z + 4)
	local ana, sa = s.join(1, "vento") M.runFor(1)
	put(ana, at) M.runFor(0.3) check("vento: chegou perto, ele pergunta", #msgs(s, ana, "ask") == 1)
	ask(s, ana, { id = "vento", what = "close" }) M.runFor(2) check("fechou: não insiste", #msgs(s, ana, "ask") == 1 and SS.live(ana).act == nil and last(s, ana, "off").why == "close")
	ask(s, ana, { id = "vento", what = "answer", i = 3 }) check("responder sem pergunta: nada", sa.steps.vento == 0)
	put(ana, far(at, 14)) M.runFor(0.5) put(ana, at) M.runFor(0.2)
	s.fire(ana, "StepAct", { id = "vento", what = "answer", i = 3 }) M.runFor(0.1) check("resposta antes de dar para ler: nada", sa.steps.vento == 0)
	M.runFor(0.6) ask(s, ana, { id = "vento", what = "answer", i = 7 }) check("opção que não existe: nada", sa.steps.vento == 0 and SS.live(ana).act.phase == "ask")
	local g0 = wealth(sa) ask(s, ana, { id = "vento", what = "answer", i = 3 })
	check("escutar sempre dá certo, prêmio menor", sa.steps.vento == 1 and last(s, ana, "done").gold == 40 and last(s, ana, "done").how == "answer" and wealth(sa) - g0 == 40, wealth(sa) - g0)
	-- o dado, dos dois lados
	local won, lost = false, false
	for k = 1, 60 do
		if won and lost then break end
		s.set(ana, "vento") SS.reset(ana) put(ana, far(at, 14)) M.runFor(1.2) put(ana, at) M.runFor(0.8)
		g0 = wealth(sa) local x0 = xpOf(sa, s)
		s.fire(ana, "StepAct", { id = "vento", what = "answer", i = 1 + k % 2 }) M.runFor(0.3)
		local r = last(s, ana, "roll")
		if not r or r.i ~= 1 + k % 2 then check("rolou o dado", false, k) break end
		check("dado honesto", r.roll >= 1 and r.roll <= 20 and r.ok == (r.roll == 20 or (r.roll ~= 1 and r.roll >= r.need)))
		s.fire(ana, "StepAct", { id = "vento", what = "answer", i = 3 }) M.runFor(0.3)
		check("com o dado no ar não dá para trocar", sa.steps.vento == 0)
		M.runFor(3.2)
		if r.ok then won = true check("acertou: 120 de ouro e 1 Selo", sa.steps.vento == 1 and wealth(sa) - g0 == 1120 and xpOf(sa, s) - x0 == 300, wealth(sa) - g0)
		else
			lost = true
			local h = last(s, ana, "hat")
			check("errou: o chapéu voa uns 15 passos", h and math.abs((h.pos - d.places[1]).Magnitude - 15) < 1 and sa.steps.vento == 0)
			walk(ana, h.pos) M.runFor(0.3)
			check("pegou o chapéu: o passo vale, prêmio menor", sa.steps.vento == 1 and last(s, ana, "done").how == "hat" and wealth(sa) - g0 == 40, wealth(sa) - g0)
		end
	end
	check("saíram os dois lados do dado", won and lost)
	s.rs:SetAttribute("Flag_D20", false) s.set(ana, "vento", { past = "pescador" }) SS.reset(ana) put(ana, far(at, 14)) M.runFor(1.2) put(ana, at) M.runFor(0.8)
	ask(s, ana, { id = "vento", what = "answer", i = 2 }) check("dado desligado: vale o que a pessoa sabe", sa.steps.vento == 1) s.rs:SetAttribute("Flag_D20", nil)
	-- sai no meio da pergunta
	s.set(ana, "vento") SS.reset(ana) put(ana, far(at, 14)) M.runFor(1.2) put(ana, at) M.runFor(0.8) put(ana, OUT) M.runFor(0.5)
	check("foi embora: a pergunta some e volta depois", SS.live(ana).act == nil) put(ana, at) M.runFor(0.5) check("voltou: pergunta de novo", SS.live(ana).act ~= nil)
	-- dupla
	local bia, sb = s.join(2, "vento") friends(s, ana, bia) put(bia, far(at, 20)) M.runFor(1.5) ask(s, ana, { id = "vento", what = "answer", i = 3 })
	check("dupla: um responde, os dois passam", sa.steps.vento == 1 and sb.steps.vento == 1 and last(s, bia, "done").gold == 40)
	check("nenhum erro no servidor", #M.log == 0, M.log[1])
end

-- ===== pedidos falsos, chave, aventura, Chefe, acontecimento, cenário =====
do
	local s = world("abuso")
	local SS = s.R.StepService
	local ana, sa = s.join(1, "mapa") M.runFor(1)
	local w0, x0 = wealth(sa), xpOf(sa, s)
	for _, bad in { 7, "mapa", true, {}, { id = 3, what = "go" }, { id = "nada", what = "go" }, { id = "mapa" }, { id = "mapa", what = "done" }, { id = "mapa", what = {} }, { id = "mapa", what = "answer", i = 0 / 0 }, { id = "mapa", what = "answer", i = 1 / 0 },
		{ id = "mapa", what = "answer", i = -1 }, { id = "mapa", what = "answer", i = 1.5 }, { id = "mapa", what = "answer", i = "1" }, { id = "mapa", what = "wait", on = 3 }, { id = "melodia", what = "go" }, { id = "corrida", what = "go" }, { id = "vento", what = "answer", i = 3 }, { id = "mapa", what = "go" } } do
		s.fire(ana, "StepAct", bad) M.runFor(1)
	end
	check("pedido falso, fora de ordem ou de outro passo: nada", wealth(sa) == w0 and xpOf(sa, s) == x0 and sa.steps.mapa == 0 and sa.steps.vento == nil and SS.live(ana).act == nil and SS.live(ana).wait == nil)
	for _ = 1, 200 do s.fire(ana, "StepAct", { id = "mapa", what = "wait", on = true }) end M.runFor(0.5)
	check("enxurrada de pedidos não quebra", #M.log == 0) ask(s, ana, { id = "mapa", what = "wait", on = false }) M.runFor(3)
	s.set(ana, "corrida") M.runFor(5) put(ana, OUT) M.runFor(0.5) ask(s, ana, { id = "corrida", what = "go" }) check("começar de longe: nada", SS.live(ana).act == nil)
	s.set(ana, "ninho") M.runFor(5) ask(s, ana, { id = "ninho", what = "go" }) check("lutar de longe: nada", ana:GetAttribute("InBattle") == nil)
	-- save estragado com o jogo no ar
	s.set(ana, "mapa") sa.steps = nil M.runFor(5) check("sem o campo na memória: começa do zero", type(sa.steps) == "table" and SS.live(ana).id == "mapa", tostring(SS.live(ana).id))
	sa.steps.mapa = 1e300 M.runFor(1.5) check("número absurdo vira pronto, sem laço e sem prêmio", #msgs(s, ana, "done", "mapa") == 0 and SS.live(ana).id == "arvore", tostring(SS.live(ana).id))
	-- sem o campo do cansaço na memória, no meio do jogo
	s.set(ana, "ninho") SS.reset(ana) sa.tired = nil
	local nest = St.ById.ninho.foe.at
	M.runFor(1) put(ana, far(nest, 12)) M.runFor(1.5) put(ana, far(nest, 2)) M.runFor(1) battle(s, ana, "lose")
	check("sem o campo na memória: a derrota conta e nada quebra", type(sa.tired) == "table" and sa.tired.ninho == 1 and last(s, ana, "lost").tired == 1)
	put(ana, OUT) M.runFor(2) sa.tired = {}
	-- chave desligada
	s.set(ana, "mapa") SS.reset(ana) M.runFor(1) check("ligada: existe", SS.live(ana).id == "mapa" and SS.place(ana) ~= nil)
	local n0 = #msgs(s, ana)
	s.rs:SetAttribute("Flag_Steps", false) M.runFor(1)
	check("desligou: some, avisa, e a vez é do Chefe", SS.live(ana).id == nil and SS.place(ana) == nil and last(s, ana).what == "off" and cur(s, ana).id == "chefe2")
	n0 = #msgs(s, ana) put(ana, St.ById.mapa.places[1]) M.runFor(2) ask(s, ana, { id = "mapa", what = "go" }) check("e nada anda", #msgs(s, ana) == n0 and (sa.steps.mapa or 0) == 0)
	s.rs:SetAttribute("Flag_Steps", nil) M.runFor(2) check("ligou de novo: volta de onde estava", SS.live(ana).id == "mapa" and last(s, ana).what ~= "off")
	-- Chefe vencido antes do passo
	sa.stats.bossWins.boss2 = 1 M.runFor(1) check("Chefe vencido antes: o passo sai da frente", SS.live(ana).id == nil and cur(s, ana).id == "chama2" and SS.place(ana) == nil)
	-- trocar de aventura no meio
	s.set(ana, "ninho") put(ana, far(St.ById.ninho.foe.at, 20)) M.runFor(5) check("o Zunido está no mapa", pieces(s) == 1, pieces(s))
	local D = s.R.DataService
	D.createSlot(ana, "outra", "Outra") D.selectSlot(ana, "outra") M.runFor(2)
	check("trocou de aventura: tudo limpo, e a nova está na aula", pieces(s) == 0 and SS.live(ana).id == nil, pieces(s))
	-- cenário
	local Sc = s.req("ServerScriptService/Server/Tests/Scenarios")
	rawset(ana.Character, "PivotTo", function(_, cf) put(ana, cf.Position) end)
	s.rs:SetAttribute("FxStepTired", 2)
	for _, id in St.Order do
		s.rs:SetAttribute("FxStep", id) s.rs:SetAttribute("FxStepN", if id == "fuga" then 3 else 0)
		local r = Sc.passo(s.R, ana) M.runFor(1.2)
		local sl = D.slot(ana)
		if St.ById[id].foe then check("cenário com cansaço: " .. id, sl.tired[id] == 2) else check("cenário sem luta: nada cansado " .. id, next(sl.tired) == nil) end
		local p = SS.place(ana)
		check("cenário passo: " .. id, SS.live(ana).id == id and p and math.abs(V3.new(p.X - hrp(ana).Position.X, 0, p.Z - hrp(ana).Position.Z).Magnitude - 12) < 5 and sl.trainer.level == St.ById[id].level and (id ~= "fuga" or sl.steps.fuga == 3), tostring(r))
	end
	s.rs:SetAttribute("FxStep", "nada") check("cenário com nome errado diz quais há", tostring(Sc.passo(s.R, ana)):find("fuga") ~= nil)
	check("nenhum erro no servidor", #M.log == 0, M.log[1])
	-- vigia: quem saiu não deixa nada
	s.leave(ana) M.runFor(3) check("ninguém no servidor: nada guardado, nada no mapa", SS.live(ana) == nil and pieces(s) == 0)
end
do
	local s = world("acontece", { Flag_Happenings = true })
	local HS, SS = s.R.HappeningService, s.R.StepService
	local ana, sa = s.join(1, "corrida") M.runFor(1)
	local at = St.ById.corrida.places[1]
	local began, close = 0, 0
	local function try(dist)
		began, close = 0, 0
		for k = 1, 14 do
			HS.state(ana).free, HS.state(ana).due = 999, 1
			put(ana, V3.new(at.X + dist, 3, at.Z)) M.runFor(3.5)
			HS.state(ana).free, HS.state(ana).due = 999, 1 M.runFor(3)
			local m = HS.live(ana)
			if m then
				began += 1
				if m.kind ~= "golden" and (V3.new(m.pos.X, 0, m.pos.Z) - V3.new(at.X, 0, at.Z)).Magnitude < 40 then close += 1 end
				put(ana, V3.new(200, 3, -200)) M.runFor(3) M.runFor(20)
			end
		end
	end
	try(20) check("a menos de 40 passos do lugar da vez nenhum acontecimento começa", began == 0, began)
	try(48) check("de longe começam, mas nunca em cima do passo", began > 0 and close == 0, began .. " / " .. close)
	s.rs:SetAttribute("Flag_Steps", false) try(20) check("sem passo da vez, tudo como antes", began > 0, began)
	check("nenhum erro no servidor", #M.log == 0, M.log[1])
	check("nenhum aviso do serviço de passos", (function() for _, w in s.warns do if w:find("StepService") or w:find("Twists") then return false end end return true end)())
end

-- ===== Dona Cida e Nilo: no muro e na árvore, ou na estrada, nunca nos dois =====
do
	local s = world("dois_lugares", { Road = true }) -- sem os acontecimentos, a estrada não espera a vez
	local RS_, HS = s.R.RoadService, s.R.HappeningService
	local Road = s.req("ReplicatedStorage/Shared/Configs/Road")
	local spot = Road.Spots[4]
	-- quem aparece na estrada, n vezes. ans = responde cada um
	local function road(p, slot, n, ans)
		local met = {}
		for _ = 1, n do
			local m = nil
			for _ = 1, 260 do
				put(p, V3.new(spot.X - 38, 3, spot.Z - 4)) M.runFor(2)
				m = RS_.live(p)
				if m then break end
			end
			if not m then break end
			table.insert(met, m.id)
			if ans then put(p, m.pos + V3.new(3, 0, 0)) M.runFor(0.4) s.fire(p, "RoadAnswer", { npc = m.id, opt = Road.Meets[m.id].choices[1].id }) M.runFor(12)
			else put(p, V3.new(-200, 3, 150)) M.runFor(8) end
		end
		return met
	end
	local ana, sa = s.join(1, "fuga") M.runFor(1)
	local met = road(ana, sa, 8, true)
	local function has(l, id) return table.find(l, id) ~= nil end
	check("a estrada continua cheia: oito encontros", #met == 8, #met)
	check("e nenhum é Dona Cida ou Nilo", not has(met, "cida") and not has(met, "nilo"), table.concat(met, " "))
	local first = {} for i = 1, 6 do first[met[i] or i] = true end
	check("ninguém se repete até os seis passarem, nem vem duas vezes seguidas", (function() local n = 0 for _ in first do n += 1 end return n == 6 end)() and met[7] ~= met[6] and met[8] ~= met[7], table.concat(met, " "))
	s.set(ana, "arvore") s.R.StepService.reset(ana) M.runFor(1) sa.road.seen = {}
	for _, id in Road.Order do if id ~= "cida" and id ~= "nilo" then sa.road.seen[id] = true end end
	met = road(ana, sa, 1, false) check("fez o socorro: a próxima é Dona Cida, que faltava", met[1] == "cida", met[1])
	-- a chave liga com ela já na estrada: vai embora
	s.rs:SetAttribute("Flag_Steps", false) s.set(ana, "fuga")
	for _, id in Road.Order do sa.road.seen[id] = id ~= "nilo" end
	put(ana, V3.new(-200, 3, 150)) M.runFor(6) check("chave desligada: o Nilo pode estar na estrada", (function()
		for _ = 1, 260 do put(ana, V3.new(spot.X - 38, 3, spot.Z - 4)) M.runFor(2) if RS_.live(ana) then break end end
		return RS_.live(ana) and RS_.live(ana).id == "nilo"
	end)(), RS_.live(ana) and RS_.live(ana).id)
	s.rs:SetAttribute("Flag_Steps", nil) M.runFor(3) check("ligou: ele sai da estrada, porque está na árvore", RS_.live(ana) == nil)
	check("nenhum erro (estrada)", #M.log == 0, M.log[1])
	-- cerco: o Nilo e a Cida eram os primeiros da fila de quem nunca foi visto
	local function siege(p, slot, n)
		local who = {}
		for _ = 1, n do
			put(p, V3.new(110, 3, 16)) M.runFor(0.5)
			local k = HS.force(p, "siege")
			local m = HS.live(p)
			if k == "siege" and m then who[m.who] = (who[m.who] or 0) + 1 who.n = (who.n or 0) + 1 end
			put(p, V3.new(-200, 3, 150)) M.runFor(3)
		end
		return who
	end
	s.set(ana, "fuga") s.R.StepService.reset(ana) sa.road.seen, sa.flags = {}, {}
	for _, id in Road.Order do if id ~= "cida" and id ~= "nilo" then sa.road.seen[id] = true sa.flags["saved_" .. id] = true end end
	local who = siege(ana, sa, 24)
	check("cerco com todos os outros já salvos: ainda acontece, e nunca com os dois", (who.n or 0) >= 20 and not who.cida and not who.nilo, tostring(who.n))
	s.rs:SetAttribute("Flag_Steps", false)
	who = siege(ana, sa, 6) check("chave desligada: como antes, os dois podem", (who.cida or 0) + (who.nilo or 0) == (who.n or 0) and (who.n or 0) >= 4, tostring(who.n))
	s.rs:SetAttribute("Flag_Steps", nil)
	check("nenhum erro no servidor", #M.log == 0, M.log[1])
end

-- ===== revisão: os passos trabalhando juntos =====
do
	local s = world("revisao")
	local SS, C = s.R.StepService, s.R.CombatService
	-- o botão de uma das duas que só esperam: é a luta das três, nunca uma luta avulsa que não termina o passo
	local ana, sa = s.join(1, "arvore", { level = 9 })
	local at = St.ById.arvore.foe.at
	M.runFor(1) put(ana, far(at, 14)) M.runFor(1.5)
	put(ana, St.ById.arvore.foe.crowd[1].at + V3.new(-1, 0, 2)) M.runFor(0.3)
	check("ainda não começou sozinha", C.battleOf(ana) == nil)
	SS.live(ana).crowd[1].prompt.Triggered:Fire(ana) M.runFor(1)
	local b = C.battleOf(ana)
	check("apertou a de trás: começa a fila inteira", b and b.tw and b.tw.id == "fila" and b.enemy.species == "cascalho", b and b.enemy.species)
	battle(s, ana, "win") M.runFor(1)
	check("e a vitória termina o passo", sa.steps.arvore == 1, sa.steps.arvore)
	-- "Resetar" no meio da pergunta e com o chapéu no ar: o corpo some por um instante
	local d = St.ById.vento
	local function blink() local ch = ana.Character ana.Character = nil M.runFor(0.6) ana.Character = ch end
	s.set(ana, "vento") SS.reset(ana) put(ana, far(d.places[1], 14)) M.runFor(1.5) put(ana, d.places[1]) M.runFor(0.8)
	check("o vento perguntou", SS.live(ana).act ~= nil)
	blink() put(ana, far(d.places[1], 30)) M.runFor(0.5)
	check("sem corpo: a pergunta larga a pessoa e a tela é avisada", SS.live(ana).act == nil and last(s, ana, "off") ~= nil and last(s, ana, "off").why == "far")
	local n = #msgs(s, ana, "ask") put(ana, d.places[1]) M.runFor(0.8)
	check("voltou ao catavento: ele pergunta de novo", #msgs(s, ana, "ask") == n + 1 and SS.live(ana).act ~= nil)
	-- o grupo andou por outro caminho no meio da rodada: a tela dela fica sabendo
	local bia = s.join(2, "pedras") local t = St.ById.pedras.tune
	put(bia, far(t.center, 15)) M.runFor(0.5) put(bia, t.center) M.runFor(0.5)
	check("a roda abriu", SS.live(bia).act ~= nil)
	SS.live(bia).n = 1 M.runFor(0.3)
	check("saiu da roda com aviso", last(s, bia, "off") ~= nil and last(s, bia, "off").why == "far")
	check("nenhum erro no servidor", #M.log == 0, M.log[1])
end

-- ===== os lugares, no mapa montado de verdade =====
do
	local A = require("./G2_apoio")
	for _, burn in { 0, 7 } do
		local o = A.new(burn)
		for id, d in St.ById do
			local list = table.clone(d.places)
			for _, p in d.hops or {} do table.insert(list, p) end
			for _, p in d.rings or {} do table.insert(list, p) end
			if d.tune then for _, p in d.tune.stones do table.insert(list, p) end end
			if d.foe then for _, x in d.foe.crowd or {} do table.insert(list, x.at) end end
			if d.who and id == "socorro" then local h = o.stand(d.who.pos.X, d.who.pos.Z, 1) if not (h and h > 3) then check("a Dona Cida tem o muro debaixo dela", false, h) end end
			if d.hat then table.insert(list, d.hat) end
			for i, p in list do
				if not o.reach(p.X, p.Z, 4) then check(id .. ": dá para chegar no lugar " .. i, false, tostring(p)) end
				local h = o.stand(p.X, p.Z, 1)
				if not (id == "vento" and i == 1) and not (h and h < 1.3) then check(id .. ": chão livre no lugar " .. i, false, tostring(p) .. " " .. tostring(h)) end -- o lugar da pergunta é o próprio catavento
			end
			check(id .. ": lugares conferidos no mapa", #list >= 1)
		end
	end
end

print(("G4_passos: %d conferidos, %d falhas"):format(checks, fails))
if fails > 0 then require("@lune/process").exit(1) end
