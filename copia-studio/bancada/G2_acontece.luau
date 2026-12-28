--!nocheck
-- Obra G2: os Acontecimentos no servidor de verdade: o diretor, os quatro tipos, quem paga, quem não paga e nada esquecido no mapa.
-- uso: lune run G2_acontece [semente]
local M = require("./servidor")
local rb = require("@lune/roblox")
local V3, CF = rb.Vector3, rb.CFrame
math.randomseed(tonumber(require("@lune/process").args[1]) or 11)
local fails, checks = 0, 0
local function check(name, ok, info) checks += 1 if not ok then fails += 1 print("FALHOU  " .. name .. (info ~= nil and ("  |  " .. tostring(info)) or "")) end end
local worlds = 40
local function world(name, attrs)
	attrs = attrs or {}
	if attrs.Flag_Creatures == nil then attrs.Flag_Creatures = false end -- criatura solta puxaria a pessoa para outra luta
	local s = M.server(name, { studio = true, attrs = attrs })
	s.start() M.runFor(3)
	s.R = s.Registry() s.rs = s.node("ReplicatedStorage", "ReplicatedStorage", nil)
	worlds += 1
	local base, join = worlds * 100, s.join
	s.join = function(i, po)
		local p = join(base + i, po)
		M.runFor(3)
		local slot = s.R.DataService.slot(p)
		if not (po and po.fresh) then slot.tutorialDone = true slot.trainer.past = "cacador" slot.trainer.level = 4 end
		return p, slot
	end
	return s
end
local function put(p, v) local r = p.Character:FindFirstChild("HumanoidRootPart") r.Position = v r.CFrame = CF.new(v) end
local function at(p) return p.Character:FindFirstChild("HumanoidRootPart").Position end
local function flat(a, b) return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2) end
local function wealth(slot) local n = slot.gold + slot.seals * 1000 for _, k in slot.pouch do n += k * 100000 end return n end
local function worth(g) return (g.gold or 0) + (g.seals or 0) * 1000 + (g.n or 0) * 100000 end
local function msgs(s, p, kind) local l = {} for _, m in s.heard(p, "Happening") do if not kind or m.d.s == kind then table.insert(l, m.d) end end return l end
local function last(s, p, kind) local l = msgs(s, p, kind) return l[#l] or {} end
-- o que sobrou no mapa: peças dos acontecimentos e criaturas com dono
local function left(s)
	local n = #s.workspace.Happenings:GetChildren()
	for _, c in s.R.WorldSpawns.creatures() do if c.only and not c.twist then n += 1 end end
	return n
end
local ROAD = V3.new(112, 3, 16)
local function wait_(fn, secs, step) local t = 0 while t < secs do if fn() then return t end M.runFor(step or 0.5) t += step or 0.5 end return if fn() then t else nil end
-- leva a luta de alguém ao fim: "win", "lose" ou "flee"
local function fight(s, p, how)
	local C = s.R.CombatService
	local b = C.battleOf(p)
	if not b then return nil end
	if how == "flee" then C.leave(p) M.runFor(3) return b end
	local q = b.byUser[p.UserId]
	wait_(function()
		if b.done then return true end
		if how == "win" then b.enemy.hp = math.min(b.enemy.hp, 1) b.enemy.shield = 0
		else q.hp = 1 for _, c in q.deck do c.hp = 1 end b.enemy.hp = b.enemy.maxHp end
		if b.phase == "player" and not q.mainDone then C.act(p, { action = "Basic", battleId = b.id }) end
		return b.done
	end, 200)
	M.runFor(2)
	return b
end
local function go(p, c) c.prompt.Triggered:Fire(p) M.runFor(1) end

-- ===== as contas do diretor =====
do
	local s = M.server("contas", { studio = true })
	local H, R = s.req("ReplicatedStorage/Shared/Configs/Happenings"), s.req("ReplicatedStorage/Shared/Logic/HappeningRules")
	check("o primeiro vem entre 40 e 60 s", R.new(0).due == 40 and R.new(1).due == 60)
	local st = R.new(0.5)
	R.tick(st, 30, true) R.tick(st, 500, false)
	check("so conta tempo de mapa livre", st.free == 30 and not R.ready(st))
	R.tick(st, 20, true)
	check("chegou a hora", R.ready(st))
	check("a primeira vez e de um acontecimento, nao da estrada", not R.roadMay(st))
	local n, bad = {}, 0
	local prev
	for i = 1, 4000 do
		local k = R.pick(st, math.random(), function() return true end)
		if i == 1 then check("o primeiro e dos que se entendem na hora", table.find(H.Opening, k) ~= nil, k) end
		if k == prev then bad += 1 end
		n[k] = (n[k] or 0) + 1 prev = k
		R.ended(st, k, math.random())
		if st.due < 120 or st.due > 170 or st.free ~= 0 then bad += 1000 end
	end
	check("nunca o mesmo duas vezes seguidas, e o intervalo fica entre 120 e 170 s", bad == 0, bad)
	for _, k in H.Order do check("todos acontecem: " .. k, (n[k] or 0) > 700, n[k]) end
	check("so um cabe, e foi o ultimo: ninguem", R.pick(st, 0.5, function(k) return k == st.last end) == nil)
	st = R.new(0) R.ended(st, "golden", 0) R.tick(st, 121, true)
	check("depois do primeiro, a vez e da estrada", R.roadTurn(st) and R.roadMay(st))
	R.ended(st, "road", 0) R.tick(st, 121, true)
	check("a estrada nao vem de novo logo em seguida", R.ready(st) and not R.roadMay(st))
	check("o ultimo tipo continua valendo depois da estrada", st.last == "golden")
	R.tick(st, H.RoadGrace, true)
	check("nada coube no lugar: a estrada passa na frente", R.roadMay(st))
	-- quem está cercado
	local who = { a = { saved = false, met = true, home = false }, b = { saved = false, met = false, home = true }, c = { saved = true, met = false, home = false }, d = { saved = false, met = false, home = false } }
	local function pick(order, l, r) return R.victim(order, function(id) return who[id] end, l, r or 0) end
	check("primeiro quem a pessoa nunca viu", pick({ "a", "b", "c", "d" }) == "d")
	check("depois quem ela ja viu, e so entao quem ja mora na vila", pick({ "a", "b", "c" }) == "a" and pick({ "b", "c" }) == "b")
	check("nao repete quem foi o ultimo", pick({ "c", "d" }, "d") == "c")
	check("lista de um so ou vazia nao trava", pick({ "c" }, "c", 1) == "c" and pick({}, nil, 1) == nil)
	-- briga
	local el = { x = "Fire", y = "Fire", z = "Water" }
	local function e(id) return el[id] end
	local mixed = true
	for _ = 1, 50 do
		local a, b = R.pair({ "x", "y" }, { "x", "y", "z" }, e, math.random(), math.random())
		if e(a) == e(b) then mixed = false end
	end
	check("elementos diferentes, mesmo que a regiao so tenha um", mixed)
	check("sem par possivel, sem briga", R.pair({ "x" }, { "y" }, e, 0, 0) == nil and R.pair({}, {}, e, 0, 0) == nil)
	local function big(id) return ({ pilha = 2.5, zunido = 2.8, pedraio = 3.6 })[id] end
	check("a dourada e das pequenas da regiao", R.golden({ "pedraio", "pilha", "zunido" }, big, 0) == "pilha" and R.golden({ "pedraio", "pilha", "zunido" }, big, 1) == "zunido" and R.golden({}, big, 0.5) == nil)
	check("a dourada anda um pouco menos do que a pessoa", R.pace(16) < 16 and R.pace(16) > 13 and R.pace(17.6) < 17.6 and R.pace(200) == H.Golden.Fast and R.pace(0) == H.Golden.Slow)
	check("e vai cansando", R.tired(0) == 1 and R.tired(8) < 1 and R.tired(8) > R.tired(16) and R.tired(99) == R.tired(H.Golden.TireIn))
	check("lugar na frente ganha de lugar atras", R.score(60, 40, 80, 1) > R.score(60, 40, 80, 0) and R.score(60, 40, 80, 0) > R.score(60, 40, 80, -1))
	-- textos: oito pessoas, tudo nas duas línguas, e cada fala só dela
	local Road = s.req("ReplicatedStorage/Shared/Configs/Road")
	local seen, wrong = {}, nil
	local function value(g) return (g.gold or 0) / 40 + (g.seals or 0) + (g.n or 0) / 3 end
	for _, id in Road.Order do
		local f = H.Siege.Folk[id]
		for _, k in { "help", "thanks", "alone", "again", "home" } do
			local t = f and f[k]
			if not t or t.pt == "" or t.en == "" or t.pt == t.en or seen[t.pt] or seen[t.en] then wrong = id .. "." .. k else seen[t.pt], seen[t.en] = true, true end
		end
		for _, c in Road.Meets[id].choices do if value(f.give) <= value(c.give) then wrong = id .. ".give" end end
	end
	check("oito pessoas, cada fala so dela, presente melhor que o da estrada", wrong == nil, wrong)
	local P = s.req("ReplicatedStorage/Shared/Configs/Pavio")
	for _, k in H.Order do check("o Pavio avisa: " .. k, P.When[k] ~= nil and P.When[k].first == true) end
end

-- ===== o diretor com gente andando =====
do
	local s = world("diretor", { Flag_Road = false })
	local HS, H = s.R.HappeningService, s.req("ReplicatedStorage/Shared/Configs/Happenings")
	local G, W = s.req("ServerScriptService/Server/Map/Ground"), s.req("ReplicatedStorage/Shared/Configs/World")
	local ana = s.join(1, { name = "Ana" })
	local novo = s.join(2, { fresh = true })
	put(ana, ROAD) put(novo, ROAD)
	local t = wait_(function() return HS.live(ana) ~= nil end, 90)
	check("o primeiro entre 40 e 60 s de mapa", t and t >= 36 and t <= 64, t)
	check("quem esta na aula nao e interrompido, e os outros nao recebem o seu", HS.live(novo) == nil and #msgs(s, novo) == 0 and #msgs(s, ana, "on") == 1)
	-- anda de um lado para o outro por duas horas: conta tipos, intervalos e lugares
	local prev, kinds, same, gapBad, placeBad, orphans, lastEnd = nil, {}, 0, nil, nil, 0, nil
	local seenId, closed = {}, {}
	local spots = { ROAD, V3.new(30, 3, 120), V3.new(-30, 3, -100), V3.new(170, 3, 30), V3.new(-90, 3, 70) }
	for i = 1, 7200 do
		if i % 240 == 0 then put(ana, spots[i // 240 % #spots + 1]) end
		M.runFor(1)
		local m = HS.live(ana)
		if m and not seenId[m.id] then
			seenId[m.id] = true
			kinds[m.kind] = (kinds[m.kind] or 0) + 1
			if m.kind == prev then same += 1 end
			prev = m.kind
			if lastEnd and M.clock - lastEnd < 117 then gapBad = M.clock - lastEnd end
			if G.inVillage(m.pos.X, m.pos.Z) or G.inPond(m.pos.X, m.pos.Z, 3) then placeBad = tostring(m.pos) end
			for _, b in W.Bosses do if flat(b.pos, m.pos) < H.BossAway - 1 or flat(b.pos, at(ana)) < H.BossAway then placeBad = "chefe " .. tostring(m.pos) end end
		end
		if m and m.over and not closed[m.id] then closed[m.id] = true lastEnd = M.clock end
		if not m and left(s) > 0 then orphans += 1 end
	end
	local total = 0 for _, n in kinds do total += n end
	check("em duas horas, um a cada 2 a 4 minutos", total >= 28 and total <= 60, total)
	for _, k in H.Order do check("aconteceu de verdade: " .. k, (kinds[k] or 0) > 2, kinds[k]) end
	check("nunca o mesmo seguido", same == 0, same)
	check("o intervalo conta do fim do anterior", gapBad == nil, gapBad)
	check("lugar bom: fora da vila, da agua e dos Chefes", placeBad == nil, placeBad)
	check("entre um e outro nao sobra nada no mapa", orphans == 0, orphans)
	-- parada na vila e ao lado de um Chefe: nada
	wait_(function() return HS.live(ana) == nil end, 200)
	put(ana, V3.new(0, 3, 20)) M.runFor(400)
	check("dentro da vila nada comeca", HS.live(ana) == nil)
	put(ana, V3.new(-35, 3, -185)) M.runFor(60)
	check("ao lado de um Chefe nada comeca", HS.live(ana) == nil)
	put(ana, ROAD) M.runFor(12)
	check("voltou para o caminho: comeca logo", HS.live(ana) ~= nil, HS.state(ana).free .. " de " .. HS.state(ana).due .. " " .. tostring(last(s, ana, "on").kind) .. " " .. tostring(last(s, ana, "end").how))
	-- descansando e lutando não conta
	local bia = s.join(3) put(bia, ROAD)
	for _, a in { "Resting", "InBattle" } do
		local f0 = HS.state(bia).free
		bia:SetAttribute(a, "x") M.runFor(100)
		check("nao conta o tempo com " .. a, HS.live(bia) == nil and HS.state(bia).free - f0 < 1, HS.state(bia).free)
		bia:SetAttribute(a, nil)
	end
	-- chave desligada
	put(ana, ROAD) HS.force(ana, "brawl")
	check("tem algo no mapa antes de desligar", left(s) > 0)
	s.rs:SetAttribute("Flag_Happenings", false) M.runFor(2)
	check("chave desligada: some tudo na hora, e a tela fica sabendo", HS.live(ana) == nil and left(s) == 0 and last(s, ana).s == "off", left(s))
	M.runFor(200)
	check("e nada mais comeca", HS.live(ana) == nil and HS.live(bia) == nil)
	check("a estrada segue sozinha", HS.roadMay(ana))
	s.rs:SetAttribute("Flag_Happenings", true)
	check("ligou de novo: volta", wait_(function() return HS.live(ana) ~= nil end, 90) ~= nil)
	-- trocou de aventura no meio
	s.leave(bia) s.leave(novo) M.runFor(2)
	HS.force(ana, "siege") M.runFor(1)
	s.R.DataService.selectSlot(ana, "slot1") M.runFor(1)
	check("trocou de aventura: some tudo e o relogio recomeca", HS.live(ana) == nil and left(s) == 0 and last(s, ana).s == "off" and HS.state(ana).free < 2, left(s))
	-- saiu do jogo no meio
	for _, k in H.Order do
		local eva = s.join(10 + #k) put(eva, ROAD) HS.force(eva, k) M.runFor(2)
		s.leave(eva) M.runFor(2)
		check("saiu do jogo no meio (" .. k .. "): nada fica", left(s) == 0, left(s))
	end
	check("sem erro", #M.log == 0, M.log[1])
end

-- ===== a estrada conta junto =====
do
	local s = world("estrada2")
	local HS, RO = s.R.HappeningService, s.R.RoadService
	local p = s.join(1) put(p, ROAD)
	local both, roads, haps, gapBad, lastEnd, was, order = 0, 0, 0, nil, nil, nil, {}
	for _ = 1, 5400 do
		M.runFor(1)
		local m, r = HS.live(p), RO.live(p)
		if m and r then both += 1 end
		local now = if m and not m.over then "h" elseif r then "r" else nil
		if now and not was then
			table.insert(order, now)
			if now == "h" then haps += 1 else roads += 1 end
			if lastEnd and M.clock - lastEnd < 117 then gapBad = now .. (M.clock - lastEnd) end
		elseif was and not now then lastEnd = M.clock end
		was = now
	end
	check("os dois nunca juntos", both == 0, both)
	check("os dois aparecem", roads >= 4 and haps >= 10, roads .. " estrada, " .. haps .. " acontecimentos")
	check("e somados respeitam o intervalo", gapBad == nil, gapBad)
	check("a primeira pessoa da estrada vem logo depois do primeiro acontecimento", order[1] == "h" and order[2] == "r", table.concat(order, " "))
	check("sem erro", #M.log == 0, M.log[1])
end

-- ===== Dourada =====
do
	local s = world("dourada", { Flag_Road = false })
	local HS, H = s.R.HappeningService, s.req("ReplicatedStorage/Shared/Configs/Happenings")
	local p, slot = s.join(1)
	local q, qslot = s.join(2, { fresh = true }) put(q, ROAD + V3.new(3, 0, 0)) -- na aula: não tem acontecimento seu
	-- alguém que corre atrás a 16 passos por segundo. slow = mira onde ela estava há tantos décimos de segundo, como uma pessoa no toque
	local function chase(lag, slow)
		put(p, ROAD)
		HS.force(p, "golden")
		local m = HS.live(p)
		if not m then return nil end
		local t, trail = 0, {}
		while not m.over and m.phase == "on" and t < 40 do
			M.runFor(0.1) t += 0.1
			table.insert(trail, m.pos)
			if t > lag then
				local aim = trail[math.max(1, #trail - (slow or 0))]
				local d = V3.new(aim.X - at(p).X, 0, aim.Z - at(p).Z)
				if d.Magnitude > 0.1 then put(p, at(p) + d.Unit * math.min(d.Magnitude, if slow then 1.52 else 1.6)) end
			end
		end
		return t, m
	end
	local w0 = wealth(slot)
	local t, m = chase(1)
	if m and not m.over then t, m = chase(1) end
	check("correndo atras, alcanca", t and m.over and last(s, p, "end").how == "caught", t)
	check("paga ouro e 1 Selo, uma vez", wealth(slot) - w0 == worth(H.Golden.give), wealth(slot) - w0)
	M.runFor(1)
	check("e nao paga de novo enquanto ela ri", wealth(slot) - w0 == worth(H.Golden.give))
	check("a peca tem dono, especie e avisa que foi pega", m.body:GetAttribute("Owner") == p.UserId and m.body:GetAttribute("Species") ~= nil and m.body:GetAttribute("Caught") == true)
	M.runFor(5)
	check("depois some", HS.live(p) == nil and left(s) == 0)
	for who, slow in { perfeito = 0, pessoa = 4 } do
		local times = {}
		for _ = 1, 80 do local d, x = chase(1.5, if slow > 0 then slow else nil) if x and x.over then table.insert(times, d) end end
		table.sort(times)
		local mid = times[math.max(1, #times // 2)] or 0
		check(who .. ": quem corre atras quase sempre pega", #times >= 64, #times .. " de 80")
		check(who .. ": mas da trabalho", mid > 6 and mid < 22, mid)
		check(who .. ": a corrida nao acorda a criatura do bau", p:GetAttribute("InBattle") == nil and p:GetAttribute("Sneak") == nil, p:GetAttribute("InBattle"))
		print(("   dourada, %s: pega em %d de 80; tempos %.1f / %.1f / %.1f s"):format(who, #times, times[1] or 0, mid, times[#times] or 0))
	end
	-- o vizinho encosta nela: nada
	HS.force(p, "golden") m = HS.live(p)
	put(p, m.pos + V3.new(30, 0, 0))
	local wq = wealth(qslot)
	for _ = 1, 30 do put(q, m.pos) M.runFor(0.1) end
	check("outra pessoa em cima dela nao pega", not m.over and wealth(qslot) == wq)
	-- ninguém correu: foge pelo buraco e o troco fica
	w0 = wealth(slot)
	wait_(function() put(p, m.pos + V3.new(30, 0, 0)) return m.phase == "drop" end, 40)
	check("fugiu: o troco cai no lugar do buraco", m.phase == "drop" and last(s, p, "drop").secs == H.Golden.DropSeconds and m.body:GetAttribute("Kind") == "drop" and not m.over)
	check("ainda nao pagou nada", wealth(slot) == w0)
	put(p, m.pos) M.runFor(1)
	check("passou por cima: um pouco de ouro, uma vez", wealth(slot) - w0 == H.Golden.drop.gold and last(s, p, "end").how == "drop", wealth(slot) - w0)
	M.runFor(5)
	check("nada fica no mapa", left(s) == 0 and HS.live(p) == nil, left(s))
	-- ignorou de vez
	put(p, ROAD) HS.force(p, "golden") w0 = wealth(slot)
	M.runFor(70)
	check("ignorar nao custa nada e tudo some", wealth(slot) >= w0 and left(s) == 0 and HS.live(p) == nil, left(s))
	put(p, ROAD) HS.force(p, "golden") m = HS.live(p) M.runFor(24)
	check("ninguem correu: ela espera por perto, provocando", m.phase == "on" and flat(m.pos, ROAD) < 40 and (m.body:GetAttribute("Look") or 0) >= 4, flat(m.pos, ROAD) .. " " .. tostring(m.body:GetAttribute("Look")))
	-- longe demais
	put(p, ROAD) HS.force(p, "golden") put(p, V3.new(-200, 3, -100)) M.runFor(1)
	check("afastou demais: acaba", HS.live(p) == nil and left(s) == 0 and last(s, p, "end").how == "far")
	put(p, ROAD) HS.force(p, "golden")
	check("ninguem persegue quem corre atras dela", s.R.WorldSpawns.isSafe(p))
	-- caiu numa luta no meio da corrida
	local other = s.R.WorldSpawns.spawnNow("gotinha", at(p), 1)
	s.R.WorldSpawns.startEncounter({ p }, other.id, true) M.runFor(1.2)
	check("caiu em outra luta: ela some", HS.live(p) == nil and left(s) == 0, left(s))
	fight(s, p, "win")
	-- nunca entra na vila, na água nem sai do vale
	local W, G = s.req("ReplicatedStorage/Shared/Configs/World"), s.req("ServerScriptService/Server/Map/Ground")
	local bad = nil
	for _, from in { V3.new(-90, 3, 60), V3.new(70, 3, 20), V3.new(380, 3, 40), V3.new(-60, 3, -40) } do
		put(p, from) HS.force(p, "golden") m = HS.live(p)
		for _ = 1, 280 do
			if not m or m.over then break end
			M.runFor(0.1)
			local d = V3.new(m.pos.X - at(p).X, 0, m.pos.Z - at(p).Z)
			if d.Magnitude > 8 then put(p, at(p) + d.Unit * 1.4) end
			if G.inVillage(m.pos.X, m.pos.Z) or G.inPond(m.pos.X, m.pos.Z, 1) or m.pos.X > W.Region.max.X or m.pos.X < W.Region.min.X then bad = tostring(m.pos) end
		end
	end
	check("ela nao entra na vila, na agua, nem sai do vale", bad == nil, bad)
	check("sem erro", #M.log == 0, M.log[1])
end

-- ===== Cerco =====
do
	local s = world("cerco", { Flag_Road = false })
	local HS, H = s.R.HappeningService, s.req("ReplicatedStorage/Shared/Configs/Happenings")
	local C = s.R.CombatService
	local p, slot = s.join(1)
	local q = s.join(2, { fresh = true })
	local m, c
	local function siege() put(p, ROAD) HS.force(p, "siege") m = HS.live(p) c = m and m.foes[1] end
	local function step() put(p, m.pos + V3.new(2, 0, 0)) go(p, c) end
	slot.road = nil -- save antigo, sem o campo da estrada
	siege()
	check("comeca, mesmo com save antigo", m ~= nil and m.kind == "siege")
	local on = last(s, p, "on")
	check("o aviso diz quem, onde e por quanto tempo", on.who == m.who and on.secs > 70 and on.secs <= 75 and typeof(on.pos) == "Vector3" and H.Siege.Folk[on.who] ~= nil, on.secs)
	check("a pessoa e a criatura estao lado a lado", flat(m.pos, c.part.Position) < 9 and m.body:GetAttribute("Who") == m.who)
	check("o botao e Ajudar, nas duas linguas", c.prompt:GetAttribute("Pt") == "Ajudar" and c.prompt:GetAttribute("En") == "Help" and c.prompt:GetAttribute("SubEn"):find("against") ~= nil, c.prompt:GetAttribute("SubPt"))
	check("a criatura e so dela", c.part:GetAttribute("Owner") == p.UserId and c.part:GetAttribute("Only") == true)
	put(q, m.pos) go(q, c)
	check("outra pessoa nao entra", C.battleOf(q) == nil and not c.engaged)
	put(p, m.pos + V3.new(60, 0, 0)) go(p, c)
	check("de longe nao comeca", C.battleOf(p) == nil and not c.engaged)
	step()
	local b, till = C.battleOf(p), m.till
	check("Ajudar comeca a luta, com a vida inteira e sem revanche", b ~= nil and b.enemy.species == c.species and b.enemy.hp == b.enemy.maxHp and not b.spec.retry)
	M.runFor(6)
	check("no meio da luta o relogio para e o acontecimento espera", HS.live(p) == m and not m.over and m.till > till)
	go(p, c)
	check("pedir de novo no meio da luta nao faz nada", C.battleOf(p) == b)
	local w1, plain = slot.seals, H.Siege.Folk[m.who].give.seals
	fight(s, p, "win")
	local e = last(s, p, "end")
	check("venceu: a pessoa foi salva", e.how == "saved" and e.who == m.who and not e.again, e.how)
	check("fica marcado no save", slot.flags["saved_" .. m.who] == true)
	check("o presente chega uma vez", slot.seals - w1 >= plain and slot.seals - w1 <= plain + 1, slot.seals - w1)
	check("quem foi salvo ainda esta la para agradecer", left(s) == 1, left(s))
	M.runFor(50) -- quem lê o resultado com calma ainda encontra a pessoa salva
	check("depois segue viagem", left(s) == 0 and HS.live(p) == nil, left(s))
	-- perdeu, fugiu, demorou: ninguém paga e nada fica
	for _, how in { "lose", "flee", "late" } do
		siege()
		local id = m.who
		slot.flags["saved_" .. id] = nil
		if how == "late" then
			M.runFor(77)
			check("75 s sem ninguem: ela se vira", last(s, p, "end").how == "alone" and last(s, p, "end").who == id)
		else
			step()
			check(how .. ": entrou na luta", C.battleOf(p) ~= nil)
			local seals = slot.seals
			fight(s, p, how)
			check(how .. ": ela se vira sozinha", last(s, p, "end").how == "lost", last(s, p, "end").how)
			check(how .. ": sem presente", slot.seals <= seals)
		end
		check(how .. ": nao conta como salva", slot.flags["saved_" .. id] ~= true)
		check(how .. ": sem revanche com uma criatura que ja foi", s.R.WorldSpawns.retry(p) == false)
		M.runFor(75)
		check(how .. ": nada no mapa", left(s) == 0 and HS.live(p) == nil, left(s))
	end
	-- perdeu há pouco: sossego
	siege() step() fight(s, p, "lose")
	wait_(function() return HS.live(p) == nil end, 80)
	siege() step() fight(s, p, "lose")
	local t0 = M.clock
	HS.live(p).bye = 0 M.runFor(1)
	HS.state(p).free, HS.state(p).due = 999, 1
	put(p, ROAD)
	local back = wait_(function() return HS.live(p) ~= nil end, 90)
	check("quem acabou de perder tem sossego", back and M.clock - t0 >= H.Lost - 4, M.clock - t0)
	-- entrou em outra luta no meio de um cerco
	siege()
	local other = s.R.WorldSpawns.spawnNow("gotinha", at(p), 1)
	s.R.WorldSpawns.startEncounter({ p }, other.id, true) M.runFor(1.2)
	check("outra luta no meio: o cerco sai do mapa inteiro", HS.live(p) == nil and left(s) == 0 and C.battleOf(p) ~= nil, left(s))
	fight(s, p, "win")
	-- as oito pessoas, sem repetir, primeiro quem ela não conhece
	slot.flags = {} slot.road = { seen = { nilo = true, cida = true }, last = 0 } slot.lume = 0
	slot.steps = { socorro = 1, arvore = 1 } -- Dona Cida já saiu do muro e o Nilo da árvore: antes disso os dois não aparecem (G4_passos)
	local got = {}
	for _ = 1, 8 do siege() table.insert(got, m.who) step() fight(s, p, "win") end
	local uniq, n = {}, 0 for _, id in got do if not uniq[id] then uniq[id] = true n += 1 end end
	check("oito cercos salvam oito pessoas diferentes, e quem ja se conhece fica para o fim", n == 8 and (got[7] == "nilo" or got[7] == "cida") and (got[8] == "nilo" or got[8] == "cida"), table.concat(got, " "))
	siege() step() fight(s, p, "win")
	check("salvar de novo tem outra fala", last(s, p, "end").again == true and m.who ~= got[8])
	-- save estragado
	slot.flags = "x" slot.road = 7
	siege()
	check("save estragado nao impede", m ~= nil)
	step() fight(s, p, "win")
	check("e o conserto grava quem foi salvo", type(slot.flags) == "table" and slot.flags["saved_" .. m.who] == true)
	-- a chave cai no meio da luta: a luta continua e nada fica depois
	slot.road = { seen = {}, last = 0 }
	siege() step()
	s.rs:SetAttribute("Flag_Happenings", false) M.runFor(1)
	check("chave desligada no meio da luta: a luta segue", C.battleOf(p) ~= nil and HS.live(p) == nil)
	fight(s, p, "win")
	check("e no fim nao sobra criatura", left(s) == 0, left(s))
	s.rs:SetAttribute("Flag_Happenings", true) M.runFor(1)
	siege() step()
	s.leave(p) M.runFor(8)
	check("saiu do jogo no meio da luta: nada fica", left(s) == 0, left(s))
	check("sem erro", #M.log == 0, M.log[1])
end

-- ===== Briga =====
do
	local s = world("briga", { Flag_Road = false })
	local HS, H = s.R.HappeningService, s.req("ReplicatedStorage/Shared/Configs/Happenings")
	local C, Cards = s.R.CombatService, s.req("ReplicatedStorage/Shared/Configs/Cards")
	local p = s.join(1)
	local bad = nil
	for i = 1, 25 do
		put(p, ({ ROAD, V3.new(30, 3, 120), V3.new(-90, 3, 70), V3.new(-60, 3, -100) })[i % 4 + 1])
		HS.force(p, "brawl")
		local m = HS.live(p)
		if not m or #m.foes ~= 2 or Cards.Species[m.foes[1].species].element == Cards.Species[m.foes[2].species].element or flat(m.foes[1].part.Position, m.foes[2].part.Position) < 4 then bad = i end
	end
	check("sempre duas, de elementos diferentes, sem uma em cima da outra", bad == nil, bad)
	put(p, ROAD) HS.force(p, "brawl")
	local m = HS.live(p)
	local a, b = m.foes[1], m.foes[2]
	check("o botao de cada uma diz o nome e que esta cansada", a.prompt:GetAttribute("SubPt") == Cards.Species[a.species].name.pt .. "  ·  cansada: metade da vida" and b.prompt:GetAttribute("SubEn") == Cards.Species[b.species].name.en .. "  ·  tired: half health", a.prompt:GetAttribute("SubPt"))
	put(p, b.part.Position + V3.new(1, 0, 0)) go(p, b)
	local f = C.battleOf(p)
	check("a escolhida entra com metade da vida", f and f.enemy.species == b.species and f.enemy.hp == math.max(1, math.floor(f.enemy.maxHp * H.Brawl.Hp)), f and (f.enemy.hp .. "/" .. f.enemy.maxHp))
	M.runFor(3)
	check("a outra foge aliviada", s.R.WorldSpawns.creatures()[a.id] == nil)
	fight(s, p, "win")
	local e = last(s, p, "end")
	check("no fim, noticia de quem escapou", e.how == "chosen" and e.other == a.species and e.won == true)
	M.runFor(4)
	check("nada fica", left(s) == 0 and HS.live(p) == nil, left(s))
	-- ninguém se meteu: fazem as pazes e saem juntas
	put(p, ROAD) HS.force(p, "brawl") m = HS.live(p) a, b = m.foes[1], m.foes[2]
	M.runFor(46)
	check("45 s: fazem as pazes", last(s, p, "end").how == "peace" and a.part:GetAttribute("Peace") == true and not a.leaving)
	local a0, b0 = a.part.Position, b.part.Position
	M.runFor(4.4)
	local da, db = a.part.Position - a0, b.part.Position - b0
	check("e vao embora juntas, para o mesmo lado", da.Magnitude > 3 and db.Magnitude > 3 and da.Unit:Dot(db.Unit) > 0.8, da.Magnitude .. " " .. db.Magnitude)
	M.runFor(8)
	check("somem", left(s) == 0 and HS.live(p) == nil, left(s))
	-- perdeu: nada de revanche, nada no mapa
	put(p, ROAD) HS.force(p, "brawl") m = HS.live(p) put(p, m.foes[1].part.Position) go(p, m.foes[1]) fight(s, p, "lose") M.runFor(6)
	check("perdeu: tudo sai do mapa", left(s) == 0 and last(s, p, "end").won == false, left(s))
	-- foeHp sozinho, sem o acontecimento
	local Sp = s.R.WorldSpawns
	local function start(frac)
		local c = Sp.spawnNow("gotinha", at(p), 3) c.foeHp = frac
		Sp.startEncounter({ p }, c.id, true) M.runFor(1)
		local x = C.battleOf(p)
		local h, full = x.enemy.hp, x.enemy.maxHp
		fight(s, p, "win")
		return h, full
	end
	local h, full = start(nil) check("sem foeHp a vida e a de sempre", h == full, h .. "/" .. full)
	h, full = start(0.25) check("foeHp 0,25", h == math.floor(full * 0.25), h .. "/" .. full)
	h, full = start(9) check("foeHp absurdo nao passa da vida inteira", h == full, h .. "/" .. full)
	h, full = start(-3) check("nem mata a criatura antes da luta", h >= 1 and h < full * 0.1, h)
	check("sem erro", #M.log == 0, M.log[1])
end

-- ===== Estrela =====
do
	local s = world("estrela", { Flag_Road = false })
	local HS, H = s.R.HappeningService, s.req("ReplicatedStorage/Shared/Configs/Happenings")
	local p, slot = s.join(1)
	local q, qslot = s.join(2, { fresh = true })
	local seals, mats = 0, 0
	for i = 1, 30 do
		put(p, ROAD) HS.force(p, "star")
		local m = HS.live(p)
		local pp = m.body:FindFirstChildOfClass("ProximityPrompt")
		if i == 1 then
			check("o aviso diz onde e quando cai", last(s, p, "on").fall == H.Star.Fall and flat(last(s, p, "on").pos, m.pos) < 0.1)
			check("antes de cair nao ha botao", pp.Enabled == false)
			put(p, m.pos) pp.Triggered:Fire(p) M.runFor(0.1)
			check("nem se pega no ar", not m.over)
			put(p, ROAD) M.runFor(H.Star.Fall + 0.2)
			check("caiu: botao", pp.Enabled == true)
			local w, wq = wealth(slot), wealth(qslot)
			pp.Triggered:Fire(p) M.runFor(0.1)
			check("de longe nao pega", not m.over and wealth(slot) == w)
			put(q, m.pos) pp.Triggered:Fire(q) M.runFor(0.1)
			check("a estrela e so dela", not m.over and wealth(qslot) == wq)
		else M.runFor(H.Star.Fall + 0.2) end
		put(p, m.pos + V3.new(2, 0, 0))
		slot.pouch = {} -- a bolsa tem teto
		local w = wealth(slot)
		for _ = 1, 3 do pp.Triggered:Fire(p) end
		M.runFor(0.3)
		local got = wealth(slot) - w
		if got == 1000 then seals += 1 elseif got == 300000 then mats += 1 else check("premio certo, uma vez so", false, got) end
		if last(s, p, "end").how ~= "took" or worth(last(s, p, "end").give) ~= got then check("a tela sabe o que ganhou", false) end
	end
	check("as vezes Selo, as vezes 3 materiais", seals > 5 and mats > 5, seals .. " " .. mats)
	M.runFor(5)
	check("nada fica", left(s) == 0 and HS.live(p) == nil)
	put(p, ROAD) HS.force(p, "star")
	local m = HS.live(p)
	M.runFor(H.Star.Fall + H.Star.Seconds + 1)
	check("demorou: esfria", last(s, p, "end").how == "cold" and m.body:GetAttribute("Cold") == true)
	local w = wealth(slot)
	put(p, m.pos) m.body:FindFirstChildOfClass("ProximityPrompt").Triggered:Fire(p)
	M.runFor(6)
	check("fria nao paga e some", wealth(slot) == w and left(s) == 0, left(s))
	-- 60 a 80 passos quando é o diretor que chama, e para o lado aonde a pessoa vai
	local ahead, n, dist = 0, 0, nil
	for _ = 1, 25 do
		s.rs:SetAttribute("Flag_Happenings", true)
		put(p, V3.new(60, 3, 12)) M.runFor(1)
		for _ = 1, 6 do put(p, at(p) + V3.new(8, 0, 0)) M.runFor(0.6) end
		local st = HS.state(p)
		st.free, st.due, st.last, st.count = 999, 1, nil, 0
		wait_(function() return HS.live(p) ~= nil end, 12)
		local x = HS.live(p)
		if x and x.kind == "star" then
			n += 1
			local d = flat(x.pos, at(p))
			if d < 58 or d > 82 then dist = d end
			if x.pos.X > at(p).X then ahead += 1 end
		end
		s.rs:SetAttribute("Flag_Happenings", false) M.runFor(0.3)
	end
	check("cai a 60 a 80 passos", n > 3 and dist == nil, n .. " " .. tostring(dist))
	check("de preferencia para o lado aonde a pessoa vai", ahead >= n * 0.9, ahead .. " de " .. n)
	check("sem erro", #M.log == 0, M.log[1])
end

-- ===== o cenário de olhar =====
do
	local s = world("cenario", { Flag_Road = false })
	local S = s.req("ServerScriptService/Server/Tests/Scenarios")
	local p = s.join(1, { fresh = true })
	for _, k in { "golden", "siege", "brawl", "star" } do
		s.rs:SetAttribute("FxHappen", k)
		local out
		M.spawn(s, function() out = S.acontece(s.R, p) end) M.runFor(2)
		local m = s.R.HappeningService.live(p)
		check("cenario " .. k, out == k and m ~= nil and m.kind == k and flat(m.pos, at(p)) < 45, tostring(out))
		put(p, V3.new(0, 3, 20)) -- de volta à vila: o cenário tem de tirá-la de lá
		M.runFor(1)
	end
	check("sem erro", #M.log == 0, M.log[1])
end
if #M.log > 0 then fails += 1 for i = 1, math.min(3, #M.log) do print("erro em tarefa: " .. tostring(M.log[i])) end end
print(("G2_acontece: %d conferidos, %d falhas"):format(checks, fails))
if fails > 0 then require("@lune/process").exit(1) end
