--!nocheck
-- Obra G5: o Poço no servidor de verdade (WellService + CombatService + Arena + save): descida inteira sozinho e em 3, toda saída em toda hora, pedido falso,
-- save velho e estragado, chave desligada, placar sem acesso, e o bolo nunca pago duas vezes nem perdido.
-- uso: lune run G5_poco [semente] [descidas ao acaso]
local M = require("./servidor")
local rb = require("@lune/roblox")
local process = require("@lune/process")
local V3, CF = rb.Vector3, rb.CFrame
math.randomseed(tonumber(process.args[1]) or 11)
local fails, checks = 0, 0
local function check(name, ok, info) checks += 1 if not ok then fails += 1 print("FALHOU  " .. name .. (info ~= nil and ("  |  " .. tostring(info)) or "")) end end
local uid = 1000
local BOOK = "ReplicatedStorage/Shared/"
local function world(name, attrs, o)
	attrs = attrs or {}
	if attrs.Flag_Creatures == nil then attrs.Flag_Creatures = false end -- criatura solta puxaria a pessoa para outra luta
	if attrs.Flag_Renown == nil then attrs.Flag_Renown = false end -- as marcas da patente pagam ouro (provas delas em K1_patente): aqui o ouro é só o do poço
	o = o or {}
	local s = M.server(name, { studio = o.real ~= true, attrs = attrs, reverse = o.reverse })
	s.start() M.runFor(3)
	s.R = s.Registry() s.rs = s.node("ReplicatedStorage", "ReplicatedStorage", nil)
	s.D, s.Well, s.Combat = s.R.DataService, s.R.WellService, s.R.CombatService
	if o.real then s.D.useBackend = nil end
	s.W, s.WR = s.req(BOOK .. "Configs/Well"), s.req(BOOK .. "Logic/WellRules")
	return s
end
local EDGE = V3.new(9, 3, 11)
local function put(p, v) local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart") if r then r.Position = v r.CFrame = CF.new(v) end end
local function where(p) return p.Character:FindFirstChild("HumanoidRootPart").CFrame.Position end
local function root(p) return p.Character:FindFirstChild("HumanoidRootPart") end
local function person(s, o)
	o = o or {}
	uid += 1
	local p = s.join(o.uid or uid, { name = o.name })
	M.runFor(o.wait or 3)
	local slot = s.D.slot(p)
	if not o.fresh then slot.tutorialDone, slot.trainer.past, slot.trainer.level, slot.lume, slot.stats.bossWins.boss1 = true, "cacador", o.level or 6, 1, 1 end
	put(p, o.pos or EDGE)
	return p, slot
end
local function say(s, p, what, more) local d = more or {} d.what = what s.fire(p, "WellAct", d) end
local function msgs(s, p, kind) local l = {} for _, m in s.heard(p, "Well") do if not kind or m.d.s == kind then table.insert(l, m.d) end end return l end
local function last(s, p, kind) local l = msgs(s, p, kind) return l[#l] end
local function wait_(fn, secs, step) local t = 0 while t < secs do if fn() then return t end M.runFor(step or 0.25) t += step or 0.25 end return if fn() then t else nil end
-- leva a luta de agora ao fim: "win" ou "lose"
local function fight(s, p, how)
	local b = s.Combat.battleOf(p)
	if not b then return nil end
	wait_(function()
		if b.done then return true end
		for _, q in b.participants do
			if q.gone then continue end
			if how == "win" then
				b.enemy.hp, b.enemy.shield = math.min(b.enemy.hp, 1), 0
				if b.tw and b.tw.pair then for _, e in b.tw.pair do e.hp = math.min(e.hp, 1) end end
			else q.hp = 1 for _, c in q.deck do c.hp = 1 end b.enemy.hp = b.enemy.maxHp end
			if b.phase == "player" and not q.mainDone and not q.downed then s.Combat.act(q.player, { action = "Basic", battleId = b.id }) end
		end
		return b.done
	end, 240)
	return b
end
local function run(s, p) return s.Well.live(p) end
local function to(s, p, phase, secs) return wait_(function() local r = run(s, p) return r ~= nil and r.phase == phase end, secs or 30) end
-- anda pela descida até a escolha seguinte (vence a luta, pega a 1ª Lembrança, faz o 1º acontecimento)
local function advance(s, p)
	return wait_(function()
		local r = run(s, p)
		if not r or r.phase == "doors" or r.over then return true end
		if r.phase == "fight" then fight(s, p, "win")
		elseif r.phase == "pick" then for _, m in r.crew do if m.offer then say(s, m.pl, "pick", { id = m.offer[1] }) end end
		elseif r.phase == "event" then for i = 1, 2 do if r.event and not r.event.off[i] then say(s, r.crew[1].pl, "event", { i = i }) end end end
		return false
	end, 120)
end
local function clean(s, name, ...)
	for _, p in { ... } do
		check(name .. ": nada preso", p:GetAttribute("InWell") == nil and p:GetAttribute("InBattle") == nil and run(s, p) == nil and s.Combat.battleOf(p) == nil,
			tostring(p:GetAttribute("InWell")) .. " " .. tostring(p:GetAttribute("InBattle")) .. " " .. tostring(run(s, p)))
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if r and p.Parent then
			local d = r.CFrame.Position - V3.new(9, 0, 3)
			check(name .. ": na borda, solto", r.Anchored ~= true and math.sqrt(d.X ^ 2 + d.Z ^ 2) < 26, tostring(r.CFrame.Position) .. tostring(r.Anchored))
		end
	end
end
local function arenasFree(s)
	-- a próxima arena reservada é sempre a primeira: nenhuma ficou presa
	local h = s.R.Arena.hold("conta") local n = h.slot s.R.Arena.release(h) return n
end
local function wealth(slot) local n = 0 for _, k in slot.pouch do n += k end return { gold = slot.gold, seals = slot.seals, mats = n } end
local function mats(p) local n = 0 for _, k in p.mats do n += k end return n end

-- ===== 1. as contas =====
local s = world("a")
local W, WR = s.W, s.WR
local function porAndar(n) return math.floor(W.Gold.base + W.Gold.step * n) + (if n <= W.Gold.first then W.Gold.extra else 0) end
do
	local function rnd(n) return math.random(1, n) end
	local ctx = { level = 6, low = 1, has = true, room = true, front = "brasinha" }
	local same, equal, twoEvents, early, sips, sipsLow, events, total, elites, commons, deepSeal = 0, 0, 0, 0, 0, 0, 0, 0, { 0, 0 }, { 0, 0 }, 0
	for _ = 1, 400 do
		local mem = WR.memory()
		local before, eventAt = nil, -9
		for n = 2, 24 do
			ctx.low = if n % 3 == 0 then 0.3 else 1
			local list = WR.doors(n, ctx, mem, rnd)
			if n % 5 == 0 then check("Guardião: uma porta só", #list == 1 and list[1].kind == "guard" and list[1].twist ~= nil, #list) continue end
			if n ~= 1 then check("quantas portas", #list == (if n >= 10 then 3 else 2), n .. ":" .. #list) end
			local key, sp, ev = {}, {}, false
			for _, d in list do
				table.insert(key, d.prize or d.event)
				if d.species then if sp[d.species] then equal += 1 end sp[d.species] = true end
				if d.kind == "event" then ev = true if n < 3 then early += 1 end end
				if d.prize == "sip" then if ctx.low < 0.5 then sipsLow += 1 else sips += 1 end if d.elite then deepSeal += 1 end end
				if d.kind == "fight" and n >= 3 then local t = if d.prize == "seal" then elites else commons t[2] += 1 if d.elite then t[1] += 1 end end
				check("porta de luta completa", d.kind ~= "fight" or d.species and d.element and d.level >= 6 and d.prize ~= nil)
			end
			table.sort(key)
			for i = 2, #key do if key[i] == key[i - 1] then equal += 1 end end
			local k = table.concat(key, "+")
			if k == before then same += 1 end
			before = k
			total += 1
			if ev then events += 1 if eventAt == n - 1 then twoEvents += 1 end eventAt = n end
		end
	end
	check("nunca duas portas iguais", equal == 0, equal)
	check("nunca a mesma dupla duas vezes seguidas", same == 0, same)
	check("nunca dois acontecimentos seguidos, nem antes do 3", twoEvents == 0 and early == 0, twoEvents .. " " .. early)
	check("acontecimento perto de 1 em 6", events / total > 0.09 and events / total < 0.19, events / total)
	check("Gole aparece bem mais para quem está mal", sipsLow > sips * 3, sipsLow .. " x " .. sips)
	check("o Selo sempre traz Elite, e o Gole nunca", elites[1] == elites[2] and deepSeal == 0 and commons[1] < commons[2] * 0.5, elites[1] .. "/" .. elites[2])
	-- Guardiões: nenhuma regra repete até passar por todas as da roda; do 25 em diante, Chefe
	local mem, seen, twice = WR.memory(), {}, 0
	for n = 5, 20, 5 do local d = WR.guard(n, ctx, mem, rnd) if seen[d.twist] then twice += 1 end seen[d.twist] = true end
	check("Guardião sem repetir regra", twice == 0, twice)
	check("do 25 em diante, eco de Chefe", WR.guard(25, ctx, mem, rnd).boss == "boss1" and WR.guard(30, ctx, mem, rnd).boss == "boss2" and WR.guard(40, ctx, mem, rnd).boss == "boss1")
	local names, rep = {}, 0
	mem = WR.memory()
	for n = 2, 24 do if not W.Fixed[n] then local t = WR.name(n, mem, rnd) if names[t.pt] then rep += 1 end names[t.pt] = true end end
	check("nome do andar não repete, e o 13 é o 12 de novo", rep == 0 and WR.name(13, mem, rnd).pt == "Andar 12, de novo", rep)
	for n = 25, 200 do assert(WR.name(n, mem, rnd).pt) end
	local rules, r2 = {}, 0 mem = WR.memory()
	for _ = 1, 6 do local r = WR.rule(mem, rnd) if rules[r.id] then r2 += 1 end rules[r.id] = true end
	check("a regra dos cinco andares não repete até passar por todas", r2 == 0 and WR.rule(mem, rnd) ~= nil, r2)
	-- o bolo
	local p = WR.pay(4, { kind = "fight", element = "Fire", prize = "keep" })
	local base = porAndar(4)
	check("bolo do andar comum", p.gold == base and p.seals == 0 and p.mats.Fire == 1, p.gold)
	check("Elite, Bolso fundo, Selo e Caçador", WR.pay(3, { kind = "fight", element = "Fire", prize = "pocket", elite = "Swift" }).gold == porAndar(3) * 4 and WR.pay(4, { kind = "fight", element = "Fire", prize = "seal" }).seals == 1
		and WR.pay(4, { kind = "fight", element = "Fire", elite = "Swift", prize = "keep" }, true).gold == base * 4)
	local g = WR.pay(5, { kind = "guard", element = "Fire" }) check("Guardião paga mais, com dois Selos", g.gold > base and g.seals == 2 and next(g.mats) == nil, g.gold)
	for _ = 1, 300 do
		local pot = { gold = math.random(0, 900), seals = math.random(0, 9), mats = { Fire = math.random(1, 5) } }
		local up, down = WR.split(pot, 0.5)
		if up.gold + down.gold ~= pot.gold or up.seals + down.seals ~= pot.seals or up.mats.Fire + (down.mats.Fire or 0) ~= pot.mats.Fire or up.gold < pot.gold / 2 then check("metade e metade somam o bolo", false) break end
	end
	check("semana vira na segunda", WR.week(4 * 86400) == WR.week(3 * 86400 + 86399) + 1 and WR.week(4 * 86400) == WR.week(10 * 86400 + 86399), WR.week(4 * 86400))
	check("placar guarda a melhor marca da semana", WR.better(nil, 10, 7) == 10007 and WR.better(10007, 10, 7) == nil and WR.better(10007, 10, 6) == nil and WR.better(10007, 11, 1) == 11001 and WR.better(11001, 10, 50) == nil)
	check("prêmios vão do menor para o maior e cabem nos visuais", (function() local C = s.req(BOOK .. "Configs/Cosmetics") for _, f in W.Firsts do if f.id and not (C.Items[f.id] and table.find(C.Order, f.id)) then return false end end return true end)())
end

-- ===== 2. sozinho, do pulo à corda =====
do
	local p, slot = person(s)
	slot.keep.have, slot.keep.picks = { "stub", "cat" }, 2
	slot.campfire.flask = 1
	slot.stats.streak = 5
	local was = wealth(slot)
	local wins = slot.stats.wins
	say(s, p, "jump") M.runFor(0.2)
	check("pulou: a queda começa", last(s, p, "jump") ~= nil and last(s, p, "jump").leader == p.UserId and #last(s, p, "jump").who == 1 and p:GetAttribute("InBattle") ~= nil)
	check("ainda sem luta na queda", s.Combat.battleOf(p) == nil)
	local t0 = M.clock
	to(s, p, "fight", 5)
	check("a 1ª luta abre na hora certa", math.abs(M.clock - t0 - (W.Fall + 0.4 - 0.2)) < 0.3, M.clock - t0)
	local f, st = last(s, p, "floor"), s.heard(p, "CombatStarted")
	check("chegada: andar, nome e luta com a marca do poço", f.n == 1 and f.name.pt == W.Fixed[1].pt and f.kind == "fight" and f.prize == "keep" and st[#st].d.well.n == 1 and st[#st].d.well.stage == 1 and st[#st].d.well.guard == false and p:GetAttribute("InWell") == 1)
	local b = s.Combat.battleOf(p)
	check("as Lembranças do mapa ficam lá em cima", #b.participants[1].keeps == 0 and #slot.keep.have == 2 and b.participants[1].flask == W.Flask)
	check("sem marca no mapa, e o corpo na arena", #s.workspace.BattleSpots:GetChildren() == 0 and root(p).Anchored == true and where(p).Z < -500, tostring(where(p)))
	local seals = slot.seals
	M.runFor(1.5) s.Combat.act(p, { action = "Seal", battleId = b.id }) M.runFor(0.2)
	check("Selo de captura não vale lá dentro", slot.seals == seals and b.captured == nil)
	b.participants[1].hp = math.floor(b.participants[1].maxHp * 0.5)
	s.Combat.act(p, { action = "Flask", battleId = b.id })
	check("bebe do Frasco da descida, não do da fogueira", b.participants[1].flask == W.Flask - 1 and slot.campfire.flask == 1)
	b.participants[1].hp = math.floor(b.participants[1].maxHp * 0.5) b.participants[1].ap = 7 b.participants[1].overdrive = 40
	b.enemy.hit = 0.0001
	local card = b.participants[1].deck[1]
	local lost = card.uuid
	fight(s, p, "win")
	local n0 = #s.heard(p, "CombatEnded") local over = s.heard(p, "CombatEnded")[n0].d
	check("o fim da luta só leva XP", over.well == true and over.rewards.xp > 0 and over.rewards.gold == nil and over.rewards.seals == nil and over.rewards.level ~= nil)
	check("entre um andar e outro ela segue ocupada, na arena", p:GetAttribute("InBattle") ~= nil and where(p).Z < -500 and root(p).Anchored == true)
	check("o bolo já está no save antes da tela saber", slot.well.pot and slot.well.pot.gold == porAndar(1) and slot.well.at == 1 and last(s, p, "clear") == nil)
	M.runFor(W.Rest + 0.3)
	check("andar vencido, Lembrança na mão", last(s, p, "clear").got.gold == slot.well.pot.gold and last(s, p, "clear").prize == "keep" and #last(s, p, "pick").options == 3 and #msgs(s, p, "doors") == 0)
	check("fora da escolha, porta e corda não valem", (function() say(s, p, "door", { i = 1 }) say(s, p, "rope") return run(s, p).phase == "pick" end)())
	say(s, p, "pick", { id = "nada" }) say(s, p, "pick", {}) M.runFor(0.1)
	check("Lembrança que não está na mesa não vale", run(s, p).phase == "pick")
	local id = last(s, p, "pick").options[2]
	M.runFor(1) say(s, p, "pick", { id = id }) say(s, p, "pick", { id = last(s, p, "pick").options[1] }) M.runFor(0.1)
	check("fica com uma só", #run(s, p).crew[1].keeps == 1 and run(s, p).crew[1].keeps[1] == id and last(s, p, "picked").id == id and #slot.keep.have == 2)
	local d = last(s, p, "doors")
	check("as portas chegam com relógio, bolo e quem lidera", d.n == 1 and #d.doors == 2 and d.leader == p.UserId and d.secs > W.Choose - 1 and d.pot.gold == slot.well.pot.gold and #d.life == 1)
	for _, i in { 0, -1, 3, 99 } do say(s, p, "door", { i = i }) end M.runFor(1.2)
	s.fire(p, "WellAct", { what = "door", i = 1.5 }) s.fire(p, "WellAct", { what = "door", i = "1" }) s.fire(p, "WellAct", { what = 5 }) s.fire(p, "WellAct", nil) s.fire(p, "WellAct", { what = "ouro" }) M.runFor(1.2)
	check("porta que não existe e pedido estragado: nada", run(s, p).phase == "doors" and run(s, p).n == 1)
	-- o que passa para o andar 2
	local r = run(s, p)
	r.doors = { { kind = "fight", species = "pluma", element = "Wind", level = 6, prize = "pocket" }, { kind = "fight", species = "zunido", element = "Lightning", level = 6, prize = "sip" } }
	r.crew[1].carry.cards[lost] = 0
	say(s, p, "door", { i = 1 }) say(s, p, "door", { i = 2 }) say(s, p, "rope") M.runFor(0.1)
	check("a primeira escolha vale, as outras não", #msgs(s, p, "go") == 1 and last(s, p, "go").i == 1 and r.phase == "dive")
	local t1 = M.clock to(s, p, "fight", 5)
	check("do adeus à porta até a luta, no máximo 4 s", M.clock - t1 + W.Rest + 1.2 <= 4, M.clock - t1)
	b = s.Combat.battleOf(p)
	local q = b.participants[1]
	check("vida, AP, Overdrive, Frasco e carta caída passam", math.abs(q.hp / q.maxHp - r.crew[1].carry.hp) < 0.02 and q.overdrive >= 40 and q.flask == W.Flask - 1 and q.deck[1].fallen == true and #q.keeps == 1 and q.sources["k_" .. id] == true, q.hp .. " " .. q.overdrive)
	check("a mesma arena", b.arenaSlot == r.hold.slot)
	fight(s, p, "win") M.runFor(W.Rest + 0.2)
	check("Bolso fundo dobra", last(s, p, "clear").got.gold == porAndar(2) * 2 and next(last(s, p, "clear").got.mats) == "Wind", last(s, p, "clear").got.gold)
	-- até o patamar
	for n = 3, 5 do
		check("escolha do andar " .. (n - 1), run(s, p) and run(s, p).phase == "doors" and run(s, p).n == n - 1, run(s, p) and run(s, p).phase)
		if n == 5 then check("só uma porta: o Guardião", #run(s, p).doors == 1 and run(s, p).doors[1].kind == "guard") end
		say(s, p, "door", { i = 1 }) to(s, p, if run(s, p).doors and run(s, p).doors[1].kind == "event" then "event" else "fight", 5) M.runFor(0.3)
		if n == 5 then
			check("chegada do Guardião", last(s, p, "floor").kind == "guard" and st ~= nil and s.heard(p, "CombatStarted")[#s.heard(p, "CombatStarted")].d.well.guard == true)
			run(s, p).crew[1].carry.hp = 0.2
			s.Combat.battleOf(p).participants[1].hp = 40
		end
		advance(s, p)
	end
	local l = last(s, p, "land")
	check("patamar: regra nova, vida e Frasco", l and l.n == 5 and l.rule == run(s, p).rule.id and run(s, p).crew[1].carry.hp >= 0.5 and run(s, p).crew[1].carry.flask >= 1, l and l.rule)
	check("título só no fim", s.D.account(p).cosmetics.p_pes == nil)
	say(s, p, "door", { i = 1 }) wait_(function() return run(s, p).n == 6 end, 4) M.runFor(0.2)
	check("a regra vale do 6 em diante", last(s, p, "floor").rule == l.rule and last(s, p, "floor").n == 6 and last(s, p, "floor").stage == 2)
	if s.Combat.battleOf(p) then check("e está na luta", s.Combat.battleOf(p).rule.id == l.rule) end
	advance(s, p)
	local pot = run(s, p).crew[1].slot.well.pot
	local want = { gold = pot.gold, seals = pot.seals, mats = mats(pot) }
	say(s, p, "rope") say(s, p, "rope") M.runFor(0.1)
	check("a corda pega: pago na hora, uma vez", slot.well.pot == nil and slot.gold == was.gold + want.gold, slot.gold - was.gold .. " de " .. want.gold)
	M.runFor(W.Dive + 0.5)
	local o = last(s, p, "over")
	check("fim: tudo que estava no bolo", o.how == "rope" and o.n == 6 and o.best == 6 and o.record == true and o.paid.gold == want.gold and o.lost.gold == 0 and o.xp > 0 and #msgs(s, p, "over") == 1, o.paid.gold)
	check("primeiras vezes: 3 e 5", #o.firsts == 2 and o.firsts[1].at == 3 and o.firsts[2].id == "p_pes" and s.D.account(p).cosmetics.p_pes == true)
	local now_ = wealth(slot)
	check("ouro, Selos e material conferem", now_.gold == was.gold + want.gold and now_.seals == was.seals + want.seals + 1 and now_.mats == was.mats + want.mats, now_.seals .. " " .. now_.mats)
	check("nada de sequência, vitória nem Frasco da fogueira; as Lembranças do mapa continuam", slot.stats.streak == 5 and slot.stats.wins == wins and slot.campfire.flask == 1 and #slot.keep.have == 2 and slot.activeBattle == nil)
	clean(s, "corda", p)
	check("a arena foi solta", arenasFree(s) == 1, arenasFree(s))
	-- segunda vez: não ganha de novo
	put(p, EDGE) say(s, p, "jump") to(s, p, "fight", 5) advance(s, p) say(s, p, "rope") M.runFor(3)
	check("na 2ª descida nada de primeira vez nem recorde", #last(s, p, "over").firsts == 0 and last(s, p, "over").record == false and slot.well.runs == 2 and slot.well.best == 6)
	check("placar: a minha linha", (function() say(s, p, "board") M.runFor(2) local bd = last(s, p, "board") return bd.mine.n == 6 and bd.mine.place == 1 and bd.rows[1].n == 6 and bd.rows[1].name == p.DisplayName and bd.here == false end)(), last(s, p, "board") and last(s, p, "board").mine.n)
	s.leave(p)
end

-- ===== 3. o relógio, a queda e cada saída =====
do
	local p, slot = person(s)
	say(s, p, "jump") to(s, p, "fight", 5) fight(s, p, "win")
	local t = to(s, p, "pick", 5) t = to(s, p, "doors", W.Pick + 3)
	check("sem escolher Lembrança: fica a primeira", t and t <= W.Pick + 1 and #run(s, p).crew[1].keeps == 1, t)
	t = to(s, p, "dive", W.Choose + 3)
	check("sem escolher porta: a primeira, nunca a corda", t and t <= W.Choose + 1 and last(s, p, "go").i == 1 and last(s, p, "go").auto == true and last(s, p, "go").rope == nil, t)
	advance(s, p)
	local pot, gold, seals, m0 = slot.well.pot, slot.gold, slot.seals, wealth(slot).mats
	local pg, ps_, pm = pot.gold, pot.seals, mats(pot)
	run(s, p).doors[1] = { kind = "fight", species = "pluma", element = "Wind", level = 6, prize = "sip" }
	say(s, p, "door", { i = 1 }) to(s, p, "fight", 5)
	fight(s, p, "lose")
	check("caiu: metade, na hora", slot.well.pot == nil and slot.gold == gold + math.ceil(pg / 2) and slot.seals == seals + math.ceil(ps_ / 2) + 1, slot.gold - gold .. " de " .. pg) -- +1: a primeira vez no andar 3
	M.runFor(W.Rest + 0.5)
	local o = last(s, p, "over")
	check("caiu: o fundo é o andar da queda, e a tela sabe o que ficou", o.how == "fell" and o.n == 3 and o.paid.gold + o.lost.gold == pg and mats(o.paid) + mats(o.lost) == pm and wealth(slot).mats == m0 + mats(o.paid), o.n)
	check("cair no poço não apaga Lembrança do mapa nem arrisca a bolsa", slot.pouchRisk ~= true and #msgs(s, p, "over") == 1)
	clean(s, "queda", p)
	-- pedidos que não valem
	local function no(name, fn) fn() M.runFor(1.2) check(name, run(s, p) == nil and p:GetAttribute("InBattle") == nil) end
	no("de longe", function() put(p, V3.new(40, 3, 3)) say(s, p, "jump") end)
	put(p, EDGE)
	no("antes da 1ª chama", function() slot.lume = 0 say(s, p, "jump") end) slot.lume = 1
	no("antes do fim da aula", function() slot.tutorialDone = false say(s, p, "jump") end) slot.tutorialDone = true
	no("sem corpo", function() local ch = p.Character p.Character = nil say(s, p, "jump") M.runFor(0.1) p.Character = ch end)
	no("fora da descida, os outros pedidos", function() say(s, p, "rope") say(s, p, "door", { i = 1 }) say(s, p, "pick", { id = "cat" }) say(s, p, "event", { i = 1 }) say(s, p, "hint", { i = 1 }) end)
	check("ninguém ganhou nada com isso", slot.gold == gold + math.ceil(pg / 2))
	local b = s.Combat.begin({ p }, { kind = "mob", species = "pluma", level = 3 }) say(s, p, "jump") M.runFor(4)
	check("no meio de outra luta não pula", run(s, p) == nil and #s.workspace.BattleSpots:GetChildren() == 1 and p:GetAttribute("InBattle") == b.id)
	fight(s, p, "win") M.runFor(2)
	check("e a luta do mapa segue igual", p:GetAttribute("InBattle") == nil and #s.workspace.BattleSpots:GetChildren() == 0 and slot.stats.streak >= 1 and slot.gold > gold)
	put(p, EDGE)
	say(s, p, "jump") say(s, p, "jump") M.runFor(0.2)
	check("pular duas vezes é uma descida só", #msgs(s, p, "jump") == 2 and slot.well.runs == 2, slot.well.runs) -- 2: a primeira deste teste e esta
	-- trocar de aventura pelo Menu não dá no meio; se acontecer por outro caminho, o bolo é da aventura que desceu
	to(s, p, "fight", 5) advance(s, p)
	local ok = s.R.SlotService.select(p, "slot2", true)
	check("o Menu não troca de aventura lá embaixo", ok == false and s.D.slot(p) == slot)
	pg, gold = slot.well.pot.gold, slot.gold
	s.D.createSlot(p, "slot2", "outra") s.D.selectSlot(p, "slot2") M.runFor(1)
	check("trocou de aventura na escolha: tudo, na aventura certa", slot.gold == gold + pg and slot.well.pot == nil and s.D.slot(p).gold == s.D.Schema.newSlot("x", "", 0).gold and last(s, p, "over").how == "left", slot.gold - gold)
	clean(s, "troca de aventura", p)
	s.D.selectSlot(p, "slot1") M.runFor(1) put(p, EDGE)
	say(s, p, "jump") to(s, p, "fight", 5) advance(s, p) pg, gold = slot.well.pot.gold, slot.gold
	say(s, p, "door", { i = 1 }) run(s, p).token += 0 to(s, p, "fight", 5)
	if s.Combat.battleOf(p) then
		s.D.selectSlot(p, "slot2") M.runFor(2)
		check("trocou no meio da luta: metade", slot.gold == gold + math.ceil(pg / 2) and slot.well.pot == nil, slot.gold - gold) clean(s, "troca na luta", p)
	end
	s.leave(p) M.runFor(2)
end
-- sair do jogo em cada momento, com o servidor que avisa numa ordem e na outra
for _, rev in { false, true } do
	local s = world("sai" .. tostring(rev), nil, { reverse = rev })
	for _, when in { "fall", "fight", "rest", "pick", "doors", "dive" } do
		local p, slot = person(s)
		s.Well.force(p, { from = 2, gold = 101, door = "keep" })
		if when ~= "fall" then
			to(s, p, "fight", 5)
			if when ~= "fight" then
				fight(s, p, "win")
				if when ~= "rest" then to(s, p, "pick", 5) if when ~= "pick" then advance(s, p) if when == "dive" then say(s, p, "door", { i = 1 }) M.runFor(0.1) end end end
			end
		end
		local r = run(s, p)
		check("saindo em " .. when .. ": chegou lá", r ~= nil and r.phase == when, r and r.phase)
		local pot, gold = slot.well.pot.gold, slot.gold
		s.leave(p) M.runFor(3)
		check(("saiu em %s (%s): %s"):format(when, tostring(rev), if when == "fight" then "metade" else "tudo"), slot.well.pot == nil and slot.gold == gold + (if when == "fight" then math.ceil(pot / 2) else pot), slot.gold - gold .. " de " .. pot)
		check("saiu em " .. when .. ": nada fica", s.Well.live(p) == nil and arenasFree(s) == 1 and next(s.Combat.all()) == nil)
		-- volta: o que foi pago está gravado, e nada é pago de novo
		local again = person(s, { uid = p.UserId, fresh = true, wait = 8 })
		local s2 = s.D.slot(again)
		check("saiu em " .. when .. ": na volta o ouro está lá, uma vez", s2.gold == slot.gold and s2.well.pot == nil and #msgs(s, again, "refund") == 0, s2.gold .. " x " .. slot.gold)
		s.leave(again) M.runFor(1)
	end
	for _, w in s.warns do if w:find("Well") then check("sem aviso", false, w) end end
	s.alive = false
end

-- ===== 4. sem corpo =====
do
	local p, slot = person(s)
	say(s, p, "jump") to(s, p, "fight", 5)
	local function body()
		local ch = s.new("Model", { Name = "corpo" }) ch.Parent = s.workspace
		local r = s.new("Part", { Name = "HumanoidRootPart", Position = V3.new(0, 3, 20) }) r.CFrame = CF.new(0, 3, 20) r.Parent = ch
		p.Character = ch p.CharacterAdded:Fire(ch)
	end
	p.Character = nil M.runFor(1)
	fight(s, p, "win") M.runFor(1.5) check("sem corpo, a escolha anda", run(s, p).phase == "pick")
	body() M.runFor(0.3)
	check("o corpo novo vai para a arena, não para a praça", where(p).Z < -500 and root(p).Anchored == true, tostring(where(p)))
	p.Character = nil advance(s, p) say(s, p, "door", { i = 1 }) M.runFor(3)
	body() M.runFor(0.2) check("e no meio da luta também", where(p).Z < -500)
	p.Character = nil
	run(s, p).crew[1].carry.hp = 1
	if s.Combat.battleOf(p) then fight(s, p, "lose") else advance(s, p) say(s, p, "rope") end
	M.runFor(3)
	check("acabou sem corpo: solta do mesmo jeito", p:GetAttribute("InWell") == nil and p:GetAttribute("InBattle") == nil and run(s, p) == nil and #msgs(s, p, "over") == 1)
	body() M.runFor(0.5) check("corpo novo depois do fim fica na vila", where(p).Z > -100 and root(p).Anchored ~= true)
	put(p, EDGE) say(s, p, "jump") M.runFor(0.2) check("e dá para pular de novo", run(s, p) ~= nil)
	s.leave(p) M.runFor(1)
end

-- ===== 5. três pessoas =====
local function trio(s, names)
	local out = {}
	for i = 1, 3 do local p, slot = person(s, { name = names and names[i], pos = EDGE + V3.new(i, 0, 0) }) out[i] = { p = p, slot = slot } end
	for i = 2, 3 do s.fire(out[1].p, "PartyInvite", { userId = out[i].p.UserId }) M.runFor(1.2) s.fire(out[i].p, "PartyAccept", true) M.runFor(2) end
	for i = 1, 3 do put(out[i].p, EDGE + V3.new(i, 0, 0)) end
	return out[1].p, out[2].p, out[3].p, out
end
do
	local a, b, c, all = trio(s, { "Lia", "Nilo", "Rufo" })
	all[3].slot.trainer.level = 4
	say(s, a, "jump") M.runFor(0.3)
	check("convite para os dois, com nome e tempo", last(s, b, "ask") and last(s, b, "ask").by == "Lia" and last(s, c, "ask").secs == W.Ready and run(s, a) == nil and #msgs(s, a, "ask") == 0)
	say(s, b, "jump") M.runFor(0.2) check("quem foi chamado não abre outra descida", run(s, b) == nil and s.Well.asking(b) == nil)
	M.runFor(W.Ready)
	local r = run(s, a)
	check("descem os três, uma descida só", r and run(s, b) == r and run(s, c) == r and #r.crew == 3 and r.level == 4 and last(s, c, "jump").leader == a.UserId and #last(s, b, "jump").who == 3)
	to(s, a, "fight", 5)
	local bt = s.Combat.battleOf(a)
	check("uma luta com os três, em lugares de grupo", bt == s.Combat.battleOf(c) and #bt.participants == 3 and (where(a) - where(b)).Magnitude > 5)
	-- um cai, o grupo vence: levanta
	local fc = bt.byUser[c.UserId] fc.hp, fc.downed, fc.mainDone = 0, true, true
	fight(s, a, "win") M.runFor(W.Rest + 0.3)
	check("quem caiu levanta no próximo andar", last(s, a, "clear").up[c.UserId] == true and math.abs(r.crew[3].carry.hp - W.Lift) < 0.01, r.crew[3].carry.hp)
	check("cada um com a sua mesa de Lembranças", #msgs(s, a, "pick") == 1 and #msgs(s, b, "pick") == 1 and #msgs(s, c, "pick") == 1)
	say(s, a, "pick", { id = last(s, a, "pick").options[1] }) say(s, b, "pick", { id = last(s, b, "pick").options[3] }) M.runFor(0.2)
	check("espera o último, e todos veem quem escolheu", r.phase == "pick" and #msgs(s, c, "picked") == 2)
	say(s, c, "pick", { id = last(s, c, "pick").options[2] }) M.runFor(0.2)
	check("todos escolheram: portas na hora", r.phase == "doors" and #msgs(s, c, "doors") == 1)
	say(s, b, "door", { i = 2 }) say(s, c, "rope") M.runFor(0.2)
	check("só quem lidera abre porta e puxa a corda", r.phase == "doors")
	M.runFor(1) say(s, b, "hint", { i = 2 }) say(s, c, "hint", { i = 0 }) say(s, c, "hint", { i = 7 }) say(s, c, "hint", { i = -1 }) say(s, a, "hint", { i = 1 }) M.runFor(0.2)
	local h = msgs(s, a, "hint")
	check("a mãozinha dos outros chega, a falsa não", #h == 2 and h[1].who == b.UserId and h[1].i == 2 and h[2].i == 0, #h)
	-- quem lidera sai na escolha: leva tudo; a vez passa
	check("a liderança não usa o pedido de subir sozinho", (function() say(s, a, "solo") M.runFor(0.2) return r.phase == "doors" and #r.crew == 3 and run(s, a) == r end)())
	local pots, gold = all[1].slot.well.pot.gold, all[1].slot.gold
	s.leave(a) M.runFor(0.3)
	check("quem lidera saiu: levou o dele, e a vez é da próxima pessoa", all[1].slot.gold == gold + pots and r.crew[1].pl == b and last(s, c, "doors").leader == b.UserId and #msgs(s, c, "doors") == 2 and last(s, c, "doors").secs < W.Choose)
	say(s, b, "door", { i = 1 }) M.runFor(0.1) check("e ela escolhe", r.phase == "dive")
	advance(s, b)
	-- quem lidera sai no meio da luta: os outros continuam
	r.doors[1] = { kind = "fight", species = "pluma", element = "Wind", level = 5, prize = "spark" }
	say(s, b, "door", { i = 1 }) to(s, b, "fight", 5) M.runFor(1.5)
	pots, gold = all[2].slot.well.pot.gold, all[2].slot.gold
	s.leave(b) M.runFor(0.5)
	check("saiu no meio da luta: metade, e a luta continua para quem ficou", all[2].slot.gold == gold + math.ceil(pots / 2) and s.Combat.battleOf(c) ~= nil and run(s, c) == r and #r.crew == 1)
	fight(s, c, "win") M.runFor(W.Rest + 0.3)
	check("sobrou uma, e ela segue até a corda", r.phase == "doors" and last(s, c, "doors").leader == c.UserId and r.crew[1].carry.ap >= W.Prizes.spark.ap)
	pots, gold = all[3].slot.well.pot.gold, all[3].slot.gold
	say(s, c, "rope") M.runFor(3)
	check("a última leva tudo", all[3].slot.gold == gold + pots and last(s, c, "over").how == "rope")
	clean(s, "grupo", c) check("grupo: arena solta", arenasFree(s) == 1)
	s.leave(c) M.runFor(1)
	-- "Ficar", desistir, ir para longe, e quem ainda não tem a chama
	a, b, c, all = trio(s)
	say(s, a, "jump") M.runFor(0.3) say(s, b, "stay") M.runFor(W.Ready + 0.3)
	check("quem disse que fica, fica", run(s, a) ~= nil and run(s, b) == nil and run(s, c) == run(s, a) and b:GetAttribute("InBattle") == nil)
	fight(s, a, "win") to(s, a, "fight", 5) fight(s, a, "lose") M.runFor(3)
	check("caíram os dois: cada um com o seu fim", last(s, a, "over") ~= nil and last(s, c, "over") ~= nil and last(s, b, "over") == nil) clean(s, "queda em grupo", a, c)
	for _, p in { a, b, c } do put(p, EDGE) end
	say(s, a, "jump") M.runFor(0.3) say(s, b, "stay") say(s, c, "stay") M.runFor(0.3)
	check("todos ficaram: quem pulou vai na hora, sem esperar", run(s, a) ~= nil and #run(s, a).crew == 1)
	advance(s, a) say(s, a, "rope") M.runFor(3) put(a, EDGE)
	say(s, a, "jump") M.runFor(0.3) say(s, a, "stay") M.runFor(W.Ready + 1) check("quem pulou desistiu: ninguém desce", run(s, a) == nil and run(s, b) == nil)
	put(b, V3.new(120, 3, 3)) all[3].slot.lume = 0
	say(s, a, "jump") M.runFor(0.3) check("longe demais ou sem a chama: desce sem eles, na hora", run(s, a) ~= nil and #run(s, a).crew == 1 and run(s, c) == nil)
	s.leave(a) M.runFor(1) all[3].slot.lume = 1 put(b, EDGE) put(c, EDGE)
	-- quem lidera some durante o convite
	s.fire(b, "PartyInvite", { userId = c.UserId }) M.runFor(1.2) s.fire(c, "PartyAccept", true) M.runFor(2) put(b, EDGE) put(c, EDGE)
	say(s, b, "jump") M.runFor(1) s.leave(b) M.runFor(W.Ready + 1) check("quem pulou saiu no convite: nada acontece", run(s, c) == nil and c:GetAttribute("InBattle") == nil)
	-- subir só eu: quem não está escolhendo puxa a corda sozinho, e os outros continuam
	do
		local a, b, c, all = trio(s)
		say(s, a, "jump") M.runFor(0.3) say(s, b, "jump") say(s, c, "jump") to(s, a, "fight", 8)
		local r = run(s, a)
		say(s, b, "solo") M.runFor(0.2) check("subir sozinho no meio da luta não vale", run(s, b) == r and #r.crew == 3)
		advance(s, a)
		check("três nas portas", r.phase == "doors" and #r.crew == 3 and r.n == 1, r.phase .. " " .. #r.crew)
		local pot, gold = all[2].slot.well.pot.gold, all[2].slot.gold
		say(s, b, "solo") say(s, b, "solo") say(s, b, "door", { i = 1 }) say(s, b, "hint", { i = 1 }) M.runFor(0.2)
		check("subiu com o bolo inteiro, uma vez só", all[2].slot.gold == gold + pot and pot > 0 and all[2].slot.well.pot == nil, all[2].slot.gold - gold)
		check("e os outros seguem na mesma escolha", r.phase == "doors" and #r.crew == 2 and r.crew[1].pl == a and #msgs(s, b, "hint") == 0)
		check("quem ficou sabe quem subiu", last(s, a, "up") ~= nil and last(s, a, "up").who == b.UserId and last(s, c, "up") ~= nil and last(s, b, "up") == nil)
		M.runFor(W.Dive + 0.4)
		local o = last(s, b, "over")
		check("o fim dele chega depois da subida", o ~= nil and o.how == "rope" and o.n == 1 and #msgs(s, b, "over") == 1, o and o.how)
		clean(s, "subir só eu", b)
		check("quem ficou não recebeu fim nenhum", last(s, a, "over") == nil and last(s, c, "over") == nil and run(s, c) == r)
		say(s, a, "door", { i = 1 }) M.runFor(0.1) check("e a descida continua", r.phase == "dive")
		advance(s, a)
		-- sair do jogo no meio da subida: nada fica preso e o prêmio já está com a pessoa
		pot, gold = all[3].slot.well.pot.gold, all[3].slot.gold
		say(s, c, "solo") M.runFor(0.1) s.leave(c) M.runFor(W.Dive + 0.5)
		check("saiu do jogo no meio da subida: o bolo já era dele", all[3].slot.gold == gold + pot and #r.crew == 1 and not r.over)
		say(s, a, "rope") M.runFor(3) check("e quem sobrou sobe normal", last(s, a, "over").how == "rope") clean(s, "subir só eu, fim", a)
		check("arena solta depois do sobe e desce", arenasFree(s) == 1)
		s.leave(a) s.leave(b) M.runFor(1)
	end
	-- parado enquanto os outros lutam não ganha
	s.leave(c) M.runFor(1)
end

-- ===== 6. andares sem luta =====
do
	local p, slot = person(s)
	local function start(ev, n) s.Well.force(p, { from = n or 3, gold = 50, event = ev }) to(s, p, "event", 5) M.runFor(0.1) return last(s, p, "event") end
	local function stop() if run(s, p) and run(s, p).phase ~= "doors" then advance(s, p) end say(s, p, "rope") M.runFor(3) clean(s, "acontecimento", p) end
	local good, bad = 0, 0
	for _ = 1, 24 do
		local e = start("chest")
		check("o baú chega com relógio", e.id == "chest" and e.n == 3 and e.secs > W.Decide - 1 and last(s, p, "floor").kind == "event" and s.Combat.battleOf(p) == nil and p:GetAttribute("InWell") == 3)
		say(s, p, "event", { i = 1 }) say(s, p, "event", { i = 2 }) M.runFor(0.1)
		local x = last(s, p, "eventEnd")
		if x.good then good += 1 check("baú bom: uma Lembrança", #x.got.keeps == 1 and #run(s, p).crew[1].keeps == 1) M.runFor(W.Told + 0.2) check("e as portas", run(s, p).phase == "doors")
		else
			bad += 1 M.runFor(W.Told + 0.2)
			local bt = s.Combat.battleOf(p)
			check("baú ruim: Elite no mesmo andar, em dobro", bt ~= nil and bt.enemy.elite ~= nil and last(s, p, "floor").n == 3 and last(s, p, "floor").kind == "fight")
			fight(s, p, "win") M.runFor(W.Rest + 0.2) check("e paga", last(s, p, "clear").got.gold == porAndar(3) * W.Gold.elite * 2, last(s, p, "clear").got.gold)
		end
		stop()
	end
	check("baú: sai dos dois jeitos", good > 4 and bad > 4, good .. " " .. bad)
	start("chest") run(s, p).crew[1].carry.hp = 0.3 say(s, p, "event", { i = 2 }) M.runFor(0.1) check("dormir também: vida", math.abs(run(s, p).crew[1].carry.hp - 0.5) < 0.01 and last(s, p, "eventEnd").got.heal == 0.2) stop()
	local e = start("fisher")
	check("o pescador é alguém da estrada", s.req(BOOK .. "Configs/Road").Meets[e.who] ~= nil, e.who)
	say(s, p, "event", { i = 2 }) M.runFor(W.Told + 0.2)
	check("a dica dele: uma terceira porta", #run(s, p).doors == 1 or #run(s, p).doors == 3, #run(s, p).doors) stop()
	start("fisher", 2) say(s, p, "event", { i = 2 }) M.runFor(W.Told + 0.2) check("terceira porta de verdade", #run(s, p).doors == 3, #run(s, p).doors)
	advance(s, p) say(s, p, "door", { i = 1 }) advance(s, p) check("e só uma vez", #run(s, p).doors <= 2) stop()
	e = start("trade")
	check("sem Lembrança, trocar não vale", e.off[1] == true) say(s, p, "event", { i = 1 }) M.runFor(0.2) check("pedido recusado", run(s, p).phase == "event")
	M.runFor(W.Decide) check("acabou o tempo: a primeira que vale", last(s, p, "eventEnd").i == 2 and run(s, p).crew[1].carry.ap >= 5, run(s, p).crew[1].carry.ap) stop()
	for _ = 1, 10 do
		s.Well.force(p, { from = 3, event = "trade" }) run(s, p).crew[1].keeps = { "cat", "stub" } to(s, p, "event", 5)
		say(s, p, "event", { i = 1 }) M.runFor(0.1)
		local x, k = last(s, p, "eventEnd"), run(s, p).crew[1].keeps
		check("troca justa: uma por duas, todas diferentes", #k == 3 and #x.got.keeps == 2 and not table.find(k, x.got.lost) and k[1] ~= k[2] and k[2] ~= k[3] and k[1] ~= k[3], #k) stop()
	end
	s.Well.force(p, { from = 3, event = "trade" }) run(s, p).crew[1].keeps = table.clone(s.req(BOOK .. "Configs/Keepsakes").Order) to(s, p, "event", 5) say(s, p, "event", { i = 1 }) M.runFor(0.1)
	check("quem já tem todas não perde nenhuma", #run(s, p).crew[1].keeps == 12) stop()
	-- eco de Chefe
	local before = s.D.Schema.copy(slot.stats)
	s.Well.force(p, { from = 25 }) to(s, p, "fight", 5)
	local bt = s.Combat.battleOf(p)
	check("andar 25: eco de um Chefe", bt.enemy.isBoss and bt.enemy.bossId == "boss1" and bt.spec.retry == nil and (bt.participants[1].grit or 0) == 0)
	local cards = 0 for _ in slot.cards do cards += 1 end
	fight(s, p, "win") advance(s, p) local c2 = 0 for _ in slot.cards do c2 += 1 end
	check("sem carta, sem vitória contra o Chefe", c2 == cards and (slot.stats.bossWins.boss1 or 0) == (before.bossWins.boss1 or 0) and slot.stats.wins == before.wins)
	say(s, p, "rope") M.runFor(3) check("25: todas as primeiras vezes até ali", s.D.account(p).cosmetics.p_moldura and s.D.account(p).cosmetics.p_fundo and not s.D.account(p).cosmetics.p_mora)
	s.Well.force(p, { from = 25 }) to(s, p, "fight", 5) fight(s, p, "lose") M.runFor(3)
	check("perder para o eco não dá Garra", (slot.stats.bossLosses.boss1 or 0) == (before.bossLosses.boss1 or 0))
	check("cada regra de Guardião abre e termina", (function()
		for _ = 1, 25 do
			s.Well.force(p, { from = 20 }) to(s, p, "fight", 5)
			local tb = s.Combat.battleOf(p) if not tb or not tb.tw then return false end
			fight(s, p, "win") advance(s, p) if not run(s, p) or run(s, p).phase ~= "doors" then return false end
			say(s, p, "rope") M.runFor(3)
		end return true
	end)())
	s.leave(p) M.runFor(1)
end

-- ===== 7. chave desligada =====
do
	local p, slot = person(s)
	s.rs:SetAttribute("Flag_Well", false) say(s, p, "jump") M.runFor(3) check("chave desligada: não abre", run(s, p) == nil and #s.heard(p, "WorldNotice") >= 1)
	s.rs:SetAttribute("Flag_Well", true)
	for _, when in { "fall", "fight", "pick", "doors", "event" } do
		M.runFor(1) put(p, EDGE)
		s.Well.force(p, { from = 3, gold = 80, door = "keep", event = if when == "event" then "chest" else nil })
		if when == "pick" or when == "doors" then to(s, p, "fight", 5) fight(s, p, "win") to(s, p, "pick", 5) if when == "doors" then advance(s, p) end elseif when ~= "fall" then to(s, p, when, 5) end
		local pot, gold = slot.well.pot.gold, slot.gold
		check("chave em " .. when .. ": chegou lá", run(s, p).phase == when, run(s, p).phase)
		s.rs:SetAttribute("Flag_Well", false) M.runFor(0.5)
		check("desligada em " .. when .. ": sobe com tudo", slot.gold == gold + pot and slot.well.pot == nil and last(s, p, "over").how == "rope", slot.gold - gold) clean(s, "chave em " .. when, p)
		s.rs:SetAttribute("Flag_Well", true)
	end
	-- a luta não abre: ninguém perde
	s.Well.force(p, { from = 2, gold = 70 }) local gold = slot.gold
	local begin = s.Combat.begin s.Combat.begin = function() error("quebrou") end M.runFor(4) s.Combat.begin = begin
	check("a luta não abriu: sobe com tudo", slot.gold == gold + 70 and run(s, p) == nil) clean(s, "luta que não abre", p)
	-- a rede de segurança
	s.Well.force(p, { from = 2, gold = 70 }) gold = slot.gold run(s, p).token += 1 M.runFor(25)
	check("descida parada sobe sozinha", slot.gold == gold + 70 and run(s, p) == nil) clean(s, "parada", p)
	s.leave(p) M.runFor(1)
end

-- ===== 8. servidor que cai, servidor que fecha, dois servidores =====
for _, how in { "cai", "fecha" } do
	local x = world(how .. "1")
	local p, slot = person(x)
	x.Well.force(p, { from = 3, gold = 120, door = "seal" }) to(x, p, "fight", 5) fight(x, p, "win") M.runFor(2)
	advance(x, p)
	x.Well.live(p).doors[1] = { kind = "fight", species = "pluma", element = "Wind", level = 6, prize = "sip" }
	say(x, p, "door", { i = 1 }) to(x, p, "fight", 5) M.runFor(9) -- no meio da luta do 4, com o bolo do 3 já gravado
	local pot, gold, seals = slot.well.pot.gold, slot.gold, slot.seals
	local ps = slot.well.pot.seals
	if how == "cai" then x.alive = false M.runFor(200) else x.shutdown() M.runFor(35) end
	local y = world(how .. "2")
	local q = y.join(p.UserId, {}) M.runFor(12)
	local s2 = y.D.slot(q)
	check(how .. ": na volta o poço devolve tudo", s2 and s2.gold == gold + pot and s2.seals == seals + ps and s2.well.pot == nil and #msgs(y, q, "refund") == 1 and last(y, q, "refund").paid.gold == pot, s2 and (s2.gold - gold) .. " de " .. pot)
	check(how .. ": e não cobra a luta", s2 and s2.stats.streak == slot.stats.streak and s2.pouchRisk ~= true)
	y.leave(q) M.runFor(3)
	q = y.join(p.UserId, {}) M.runFor(12)
	check(how .. ": devolve uma vez só", y.D.slot(q).gold == gold + pot and #msgs(y, q, "refund") == 0)
	check(how .. ": o fundo alcançado ficou", y.D.slot(q).well.best == 4, y.D.slot(q).well.best)
	y.alive = false
end

-- ===== 9. saves =====
do
	local Sc = s.D.Schema
	local function load(well) local d = Sc.newAccount(0) d.slots.slot1 = Sc.newSlot("slot1", "", 0) d.slots.slot1.well = well d = Sc.migrate(d) Sc.fillDefaults(d) return d.slots.slot1.well end
	local w = load(nil) check("save velho ganha o poço zerado", w.best == 0 and w.pot == nil and type(w.got) == "table" and type(w.weekOf) == "table")
	for i, bad in { 5, "x", {}, { best = "9", pot = 7, got = 1 }, { best = 0 / 0, runs = -5, week = 1e300, weekBest = 1e9, got = { [3] = true, ["5"] = "sim", ["10"] = true }, weekOf = { ["1"] = 0 / 0, ["2"] = -4 } },
		{ best = 7.9, pot = { gold = -5, seals = 0 / 0, mats = { Fire = -1, Nada = 9, Water = 2.7 } }, at = "x" }, { pot = {} }, { pot = { gold = 1e18, seals = 1e18, mats = 3 }, at = 1e9 } } do
		local ok, x = pcall(load, bad)
		check("save estragado " .. i, ok and x.best >= 0 and x.best <= 999 and x.best % 1 == 0 and x.weekBest <= x.best and x.runs >= 0 and (x.pot == nil or x.pot.gold >= 0 and x.pot.gold <= 1e6 and x.pot.seals >= 0 and x.pot.seals <= 999 and type(x.pot.mats) == "table") and x.got["5"] == nil, ok and "" or x)
		if i == 5 then check("o que estava certo fica", x.got["10"] == true) elseif i == 6 then check("bolo: só a parte boa fica", x.pot and x.pot.gold == 0 and x.pot.mats.Water == 2 and x.pot.mats.Nada == nil and x.pot.mats.Fire == nil and x.best == 7) end
	end
	local p = person(s) s.D.slot(p).well = Sc.newSlot("a", "", 0).well put(p, EDGE) say(s, p, "jump") M.runFor(0.2) check("save novo desce", run(s, p) ~= nil) s.leave(p) M.runFor(1)
end

-- ===== 10. o placar =====
do
	for k in M.ordered do M.ordered[k] = nil end -- as marcas das provas de cima não contam aqui
	local x = world("placar1")
	local ids = {}
	for i = 1, 7 do
		local p, slot = person(x) ids[i] = p
		x.Well.force(p, { from = 2 + i }) to(x, p, "fight", 5) if x.Combat.battleOf(p) then fight(x, p, "lose") else advance(x, p) say(x, p, "rope") end M.runFor(4)
	end
	M.runFor(70)
	local y = world("placar2") local q = person(y)
	say(y, q, "board") M.runFor(3)
	local d = last(y, q, "board")
	check("outro servidor vê os cinco mais fundos, do maior para o menor", #d.rows == 5 and d.rows[1].n == 9 and d.rows[5].n == 5 and d.here == false and d.mine.n == 0, #d.rows .. " " .. tostring(d.rows[1] and d.rows[1].n))
	-- a semana vira
	M.skip = (M.skip or 0) + 7 * 86400 M.runFor(1)
	say(y, q, "board") M.runFor(3) check("semana nova, placar vazio", #last(y, q, "board").rows == 0, #last(y, q, "board").rows)
	check("e a marca antiga não conta nesta", (function() say(x, ids[1], "board") M.runFor(2) return last(x, ids[1], "board").mine.n == 0 and last(x, ids[1], "board").mine.best == 3 end)())
	-- apagar a conta apaga a linha
	local key, n = "u_" .. ids[2].UserId, 0
	for name, t in M.ordered do if name:find("Poco") and t[key] then n += 1 end end
	local real = x.D.backendName() print("  save usado na prova de apagar: " .. tostring(real))
	if real ~= "mock" then M.spawn(x, function() x.D.eraseUser(ids[2].UserId) end) M.runFor(20) local left = 0 for _, t in M.ordered do if t[key] then left += 1 end end check("conta apagada some do placar", n == 1 and left == 0, n .. " " .. left) end
	-- sem acesso
	M.falha.ordered = 1e9
	local z = world("placar3") local p2, slot2 = person(z)
	say(z, p2, "board") M.runFor(3) check("sem acesso: só deste servidor, e a placa diz", last(z, p2, "board").here == true and #last(z, p2, "board").rows == 0)
	z.Well.force(p2, { from = 4 }) to(z, p2, "fight", 5) if z.Combat.battleOf(p2) then fight(z, p2, "lose") else advance(z, p2) say(z, p2, "rope") end M.runFor(4)
	say(z, p2, "board") M.runFor(3) check("sem acesso: a marca daqui aparece", last(z, p2, "board").rows[1].n == 4 and last(z, p2, "board").here == true and last(z, p2, "board").mine.place == 1)
	M.falha.ordered = 0
	for _ = 1, 200 do say(z, p2, "board") end M.runFor(1) check("pedir sem parar não derruba nada", true)
	x.alive, y.alive, z.alive = false, false, false
end

-- ===== 11. ao acaso =====
do
	local x = world("acaso")
	local ROUNDS = tonumber(process.args[2]) or 60
	local paidWrong, stuck, hist = 0, 0, {}
	local a, b, c, all = trio(x)
	for i = 1, ROUNDS do
		for k, o in all do
			if not o.p.Parent then o.p = x.join(o.p.UserId, {}) M.runFor(4) o.slot = x.D.slot(o.p) end
			put(o.p, EDGE + V3.new(k, 0, 0)) o.g0 = o.slot.gold
		end
		if i % 7 == 0 then for k = 2, 3 do x.fire(all[1].p, "PartyInvite", { userId = all[k].p.UserId }) M.runFor(1.2) x.fire(all[k].p, "PartyAccept", true) M.runFor(1.5) end for k, o in all do put(o.p, EDGE + V3.new(k, 0, 0)) end end
		local lead = all[math.random(1, 3)].p
		say(x, lead, "jump")
		local start, quit = M.clock, math.random() < 0.3 and M.clock + math.random(5, 200)
		wait_(function()
			local any = false
			for _, o in all do
				local p = o.p
				if not p.Parent then continue end
				local r = run(x, p)
				if not r then continue end
				any = true
				if quit and M.clock > quit then quit = nil x.leave(p) return false end
				if r.phase == "fight" then
					if math.random() < 0.1 and M.clock > start + 60 then fight(x, p, if math.random() < 0.5 then "lose" else "win") else fight(x, p, "win") end
				end
				local kinds = { "door", "door", "door", "pick", "event", "hint", "rope", "jump", "stay" }
				local w = kinds[math.random(1, if M.clock > start + 150 then 9 else 6)]
				say(x, p, w, { i = math.random(0, 4), id = r.crew[1] and r.crew[1].offer and r.crew[1].offer[1] })
			end
			return not any and M.clock > start + 8
		end, 900, 0.7)
		M.runFor(4)
		for _, o in all do
			local over = o.p.Parent and last(x, o.p, "over")
			if o.slot.well.pot then paidWrong += 1 end
			if o.slot.gold < o.g0 then paidWrong += 1 end
			if o.p.Parent and (run(x, o.p) or o.p:GetAttribute("InWell") or o.p:GetAttribute("InBattle")) then stuck += 1 end
			if over then hist[over.how] = (hist[over.how] or 0) + 1 end
		end
	end
	check("ao acaso: ninguém preso", stuck == 0, stuck) check("ao acaso: nenhum bolo esquecido", paidWrong == 0, paidWrong)
	check("ao acaso: arenas soltas e nenhuma luta sobrando", arenasFree(x) == 1 and next(x.Combat.all()) == nil, arenasFree(x))
	for _, w in x.warns do if w:find("Well") or w:find("Combat") or w:find("Twists") then check("ao acaso: sem aviso", false, w) end end
	local t = {} for k, n in hist do table.insert(t, k .. " " .. n) end print("  ao acaso: " .. ROUNDS .. " descidas, fins vistos: " .. table.concat(t, ", "))
end
-- ===== 12. o cenário de olhar no Studio =====
do
	local Sc = s.req("ServerScriptService/Server/Tests/Scenarios")
	local p, slot = person(s, { fresh = true, pos = V3.new(200, 3, 200) })
	local function set(t) for _, k in { "FxWell", "FxWellPot", "FxWellDoor", "FxWellEvent", "FxWellLow" } do s.rs:SetAttribute(k, t[k]) end end
	set({}) p.Character.PivotTo = function(_, cf) put(p, cf.Position) end
	local out = Sc.poco(s.R, p) M.runFor(0.3)
	check("cenário: na borda, com a 1ª chama", out == "na borda do poço" and slot.lume == 1 and run(s, p) == nil, out)
	say(s, p, "jump") M.runFor(0.2) check("cenário: dali o pulo já vale", run(s, p) ~= nil) advance(s, p) say(s, p, "rope") M.runFor(3)
	set({ FxWell = 7, FxWellPot = 300, FxWellDoor = "sip", FxWellLow = true }) out = Sc.poco(s.R, p) to(s, p, "fight", 5)
	local q = s.Combat.battleOf(p).participants[1]
	check("cenário: andar 7, bolo, porta e pouca vida", run(s, p).n == 7 and slot.well.pot.gold == 300 and run(s, p).door.prize == "sip" and math.abs(q.hp / q.maxHp - 0.25 - W.Prizes.sip.heal) < 0.02 and run(s, p).rule ~= nil, out)
	check("cenário: não abre em cima de outra", Sc.poco(s.R, p):find("em luta") ~= nil) fight(s, p, "win") advance(s, p) say(s, p, "rope") M.runFor(3)
	set({ FxWell = 4, FxWellEvent = "trade" }) Sc.poco(s.R, p) to(s, p, "event", 5) check("cenário: acontecimento", last(s, p, "event").id == "trade" and last(s, p, "event").n == 4) advance(s, p) say(s, p, "rope") M.runFor(3)
	set({ FxWell = 4, FxWellDoor = "nada" }) check("cenário: prêmio que não existe só avisa", Sc.poco(s.R, p):find("prêmios") ~= nil and run(s, p) == nil)
	set({}) s.leave(p) M.runFor(1)
end
for _, w in s.warns do if w:find("Well") and not w:find("quebrou") and not w:find("parada em fall") then check("sem aviso no registro", false, w) end end
check("nenhum erro em tarefa", #M.log == 0, M.log[1])
print(("G5_poco: %d conferências, %d falhas"):format(checks, fails))
if fails > 0 then process.exit(1) end
