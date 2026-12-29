--!nocheck
-- Obra N1: leitura da luta com o servidor e a tela inteiros. A aula que acende um botão de cada vez, o Selo que não acaba com ela, o Chefe
-- inteiro entre o painel e os botões em 6 tamanhos de tela, a mensagem do golpe da vez, o Frasco que chama e o "Menos clarão".
local process = require("@lune/process")
local V3 = require("@lune/roblox").Vector3
local A = require("./D_apoio")
table.insert(A.Real, "Lib/PixelFx") -- o aviso de golpe é o de verdade
local W, K = A.W, A.K
local ok, bad = 0, {}
local d_atual
local function check(name, cond, extra) if cond then ok += 1 else table.insert(bad, name .. (if extra ~= nil then "  -> " .. tostring(extra) else "")) end end
local function wait(fn, secs) return W.run(fn or function() return false end, secs) end
local function peek(d) return d.mod.CombatController.peek() end
local function novo(o)
	o = o or {}
	math.randomseed(o.seed or 4)
	local d = A.new({ players = { { level = o.level or 8, deck = o.deck or { "brasinha", "zunido", "gotinha" }, past = "cacador", tutorialDone = true } }, w = o.w, h = o.h, touch = o.touch })
	for k, v in o.settings or {} do d.me.account.settings[k] = v end
	d.G.Data.push(d.me)
	wait(nil, 2)
	return d
end
-- espera a próxima vez da pessoa (o estado novo leva um instante para chegar)
local function vez(d) wait(nil, 0.8) return wait(function() return peek(d).mode == "player" and peek(d).state and not peek(d).state.you.mainDone end, 40) end
local function luta(d, spec)
	local spotOf, walk, b = K.arena(d.G), d.spotOf, nil
	d.spotOf = function(id) return b and spotOf(b)(id) or walk(id) end
	b = d.G.C.begin({ d.me }, spec)
	vez(d)
	return b
end
local function erros(name) for _, e in A.errors(d_atual) do table.insert(bad, name .. " ERRO " .. e) end table.clear(K.errors) end
local BOTOES = { "attack", "cards", "aim", "tactic", "flask", "seal", "overdrive" }
local function acesos(d) local t = {} for _, n in BOTOES do local b = peek(d).els["b_" .. n] if b.Visible then table.insert(t, n) end end return table.concat(t, " ") end

-- ===== primeira aula =====
do
	local d = novo({ level = 1, deck = { "brasinha" } }) d_atual = d
	d.me.slot.firstCaptureDone = false d.me.slot.seals = 10
	local b = luta(d, { kind = "mob", species = "pluma", level = 1, firstStrike = true, tutorial = true })
	check("aula, 1º turno: só o Atacar", acesos(d) == "attack", acesos(d))
	check("aula: sem Estilo e Turno", peek(d).els.tl.Visible == false)
	d.press("Seal") d.G.handlers.CombatAction(d.me, { action = "Seal", battleId = b.id }) wait(nil, 0.5)
	check("aula: o Selo no 1º turno não gasta nem prende", not b.done and d.me.slot.seals == 10 and b.captured == nil, d.me.slot.seals)
	d.press("Cards") d.press("Tactic") d.press("Aim") wait(nil, 0.4)
	check("aula: tecla de botão escondido não faz nada", peek(d).menu == "main" and b.phase == "player", peek(d).menu)
	d.Net.on("CombatEnemyPatternSeed", function(s) if s.nonce == "" then return end for _, h in s.hits do W.delay((h.ImpactMs - 70) / 1000, function() d.press(if b.wave == 1 then "Dodge" else "Parry") end) end end)
	for _ = 1, 8 do if b.wave == 2 then break end vez(d) d.press("Attack") wait(function() return b.phase ~= "player" end, 5) wait(function() return b.phase == "player" end, 20) end
	vez(d) wait(nil, 0.3)
	check("aula, 2º inimigo: ainda só o Atacar", b.wave == 2 and acesos(d) == "attack", acesos(d))
	b.enemy.maxHp = 9000 b.enemy.hp = 9000
	d.G.handlers.CombatAction(d.me, { action = "Seal", battleId = b.id }) wait(nil, 0.5)
	check("aula, 2º inimigo inteiro: o Selo ainda não abre", not b.done and d.me.slot.seals == 10)
	d.press("Attack") wait(function() return b.phase ~= "player" end, 5) vez(d) wait(nil, 0.3)
	check("aula: depois do Parry as Cartas estreiam", acesos(d) == "attack cards", acesos(d))
	-- a aula nova: a barra enche, a pessoa solta o Supremo, e só então o Selo abre
	b.byUser[d.me.UserId].hp = 30 b.enemy.broken = true b.enemy.breakSkips = 3
	check("aula: antes do Supremo o Selo não abre, nem quebrado", peek(d).els.b_seal.Visible == false)
	b.byUser[d.me.UserId].overdrive = d.G.B.Combat.OverdriveMax d.press("Attack") vez(d) wait(nil, 0.3)
	check("aula: barra cheia, o Supremo estreia", peek(d).els.b_overdrive.Visible == true and peek(d).els.b_overdrive.Text ~= "Overdrive", acesos(d))
	d.press("Overdrive") wait(function() return b.phase ~= "player" end, 5) vez(d) wait(nil, 0.3)
	check("aula: depois do Supremo, o Selo estreia; vida baixa, o Frasco também", acesos(d) == "attack cards flask seal overdrive", acesos(d))
	d.press("Seal") wait(function() return b.done end, 10)
	check("aula: o Selo prende o 2º", b.captured ~= nil and b.captured[d.me.UserId].species == "pluma")
	erros("aula")
	d = novo({ level = 8 }) d_atual = d
	luta(d, { kind = "mob", species = "pluma", level = 1, lesson = true })
	check("aula refeita na fogueira: nada se esconde", #acesos(d):split(" ") == #BOTOES and peek(d).els.tl.Visible ~= false, acesos(d))
	d.G.C.leave(d.me) erros("aula refeita")
end
-- ===== o Chefe inteiro à vista, com o aviso, em qualquer tela =====
for _, tela in { { 667, 375 }, { 812, 375 }, { 1067, 600 }, { 1280, 720 }, { 1920, 1080 }, { 1024, 768 } } do
	for _, id in { "boss1", "boss2", "boss3" } do
		local d = novo({ level = 14, w = tela[1], h = tela[2], touch = tela[1] < 900 }) d_atual = d
		local b = luta(d, { kind = "boss", bossId = id, level = 9 })
		wait(nil, 10)
		b.byUser[d.me.UserId].hp = 99999
		local part
		for _, x in d.ws:GetDescendants() do if x.ClassName == "BillboardGui" and x.Size.X.Scale > 20 and x.Name ~= "Leaving" and x.Parent.Name ~= "PixelFx" then part = x.Parent end end
		local size = d.G.C.battleOf(d.me).enemy.scale * 5.6
		local seed, t0
		d.Net.on("CombatEnemyPatternSeed", function(s) seed, t0 = s, W.clock end)
		local nome = ("%s em %dx%d"):format(id, tela[1], tela[2])
		local pior, baixo, lado, carta = 1e9, -1e9, 1e9, 1e9
		-- medido no desenho de verdade (Lib/SpriteBox): o preparo sobe e o golpe se estica bem além da caixa parada.
		-- 0.92: a altura em que ele fica armado; o pico do pulo passa disso por um quadro só
		local Bx = d.req(d.top.Lib.SpriteBox)
		local spec = { kind = "creature", species = b.enemy.species }
		local sobe, garra = Bx.measure(spec, "windup").top, Bx.measure(spec, "attack", 4.6 / size).front
		local tapa = 1e9
		local function mede(golpe)
			local e = peek(d).els
			local sc = e.top.Parent.Parent:FindFirstChildOfClass("UIScale").Scale
			local painel, botoes = (6 + e.topH) * sc, tela[2] - 110 * sc
			local c = part.Position + V3.new(0, size * 0.28, 0)
			local alto = d.cam:WorldToViewportPoint(c + V3.new(0, size * (if golpe then sobe * 0.92 - 0.5 else 0.49), 0))
			local pe = d.cam:WorldToViewportPoint(c - V3.new(0, size * 0.49, 0))
			pior, baixo = math.min(pior, alto.Y - painel), math.max(baixo, pe.Y - botoes)
			local eu = d.spotOf(d.me.UserId)
			lado = math.min(lado, d.cam:WorldToViewportPoint(eu - V3.new(3, 0, 0)).X)
			-- a carta (5,5 studs à frente da pessoa, 2,2 de meia largura) não fica atrás do Chefe na hora do bote
			carta = math.min(carta, (part.Position.X - size * 0.42) - (eu.X + 5.5 - 0.6))
		end
		mede()
		d.press("Attack") wait(function() return seed ~= nil end, 10)
		for _, h in seed.hits do
			for _, at in { h.CueMs + 420, h.ImpactMs - 100, h.ImpactMs + 60 } do wait(function() return (W.clock - t0) * 1000 >= at end, 20) mede(at < h.ImpactMs) end -- depois do impacto o corpo já desceu
			tapa = math.min(tapa, part.Position.X - garra * size - (d.spotOf(d.me.UserId).X + 5.5 + 1.7))
		end
		check(nome .. ": no golpe a garra encosta na carta sem tapar ela", tapa > -0.5 and tapa < 5, ("%.1f studs"):format(tapa))
		check(nome .. ": a cabeça e o aviso ficam abaixo do painel", pior >= -1, ("%.0f px"):format(pior))
		check(nome .. ": o pé fica acima dos botões", baixo <= 3, ("%.0f px"):format(baixo))
		check(nome .. ": o Treinador e a carta à vista", lado > 0 and carta > 0, ("%.0f px, %.1f studs"):format(lado, carta))
		d.G.C.leave(d.me) erros(nome)
	end
end
-- ===== em grupo de 4 o Chefe também aparece inteiro, e ninguém sai da tela =====
for _, tela in { { 667, 375 }, { 1920, 1080 } } do
	for _, id in { "boss1", "boss2", "boss3" } do
		math.randomseed(4)
		local ps = {}
		for i = 1, 4 do ps[i] = { level = 14, deck = { "brasinha", "zunido", "gotinha" }, past = "cacador", tutorialDone = true } end
		local d = A.new({ players = ps, w = tela[1], h = tela[2], touch = tela[1] < 900 }) d_atual = d
		wait(nil, 2)
		local spotOf, b = K.arena(d.G), nil
		d.spotOf = function(uid) return b and spotOf(b)(uid) or V3.new(0, 4, 0) end
		b = d.G.C.begin(d.all, { kind = "boss", bossId = id, level = 9 })
		vez(d) wait(nil, 10)
		for _, p in d.all do b.byUser[p.UserId].hp = 99999 end
		local seed, t0
		d.Net.on("CombatEnemyPatternSeed", function(s) if not seed then seed, t0 = s, W.clock end end)
		local size = b.enemy.scale * 5.6
		local e = peek(d).els
		local sc = e.top.Parent.Parent:FindFirstChildOfClass("UIScale").Scale
		local alto, lado = 1e9, 1e9
		local part
		for _, x in d.ws:GetDescendants() do if x.ClassName == "BillboardGui" and x.Size.X.Scale > 20 and x.Name ~= "Leaving" and x.Parent.Name ~= "PixelFx" then part = x.Parent end end
		local function mede()
			local c = part.Position + V3.new(0, size * 0.77, 0)
			alto = math.min(alto, d.cam:WorldToViewportPoint(c).Y - (6 + e.topH) * sc)
			for _, p in d.all do lado = math.min(lado, d.cam:WorldToViewportPoint(d.spotOf(p.UserId) - V3.new(1.8, 0, 0)).X) end
		end
		mede()
		for _, p in d.all do d.G.handlers.CombatAction(p, { action = "Basic", battleId = b.id }) end
		wait(function() return seed ~= nil end, 20)
		if seed then for _, h in seed.hits do for _, at in { h.CueMs + 420, h.ImpactMs - 100, h.ImpactMs + 60 } do wait(function() return (W.clock - t0) * 1000 >= at end, 20) mede() end end end
		local nome = ("grupo de 4, %s em %dx%d"):format(id, tela[1], tela[2])
		check(nome .. ": houve golpe", seed ~= nil)
		check(nome .. ": a cabeça e o aviso ficam abaixo do painel", alto >= -1, ("%.0f px"):format(alto))
		check(nome .. ": os 4 Treinadores à vista", lado >= 0, ("%.0f px"):format(lado))
		for _, p in d.all do d.G.C.leave(p) end erros(nome)
	end
end
-- ===== a mensagem é sempre a do golpe da vez; golpe segurado e finta são ditos duas vezes =====
do
	local d = novo({ level = 9 }) d_atual = d
	local b = luta(d, { kind = "boss", bossId = "boss2", level = 9 })
	local me = b.byUser[d.me.UserId]
	local E = b.enemy.def
	local velhos, fases = E.combos, E.phases
	E.combos, E.phases = { { { gap = 900, kind = "Normal" }, { gap = 700, kind = "Delayed", delay = 400 }, { gap = 800, kind = "Normal", fake = 450 }, { gap = 700, kind = "Normal" } } }, { { below = 1, combos = { 1 } } }
	local seed, t0
	d.Net.on("CombatEnemyPatternSeed", function(s) seed, t0 = s, W.clock end)
	local function em(at) wait(function() return (W.clock - t0) * 1000 >= at end, 20) end
	local function diz() local e = peek(d).els return e.banner.Text, e.hint.Text end
	for volta = 1, 3 do
		me.hp, b.enemy.hp = me.maxHp, b.enemy.maxHp
		vez(d) wait(nil, 0.4) seed = nil d.press("Attack") wait(function() return seed ~= nil end, 10)
		local h = seed.hits
		em(h[1].ImpactMs - 70) d.press("Parry") wait(nil, 0.1)
		check("Parry dito na hora", diz():find("PARRY") ~= nil, diz())
		em(h[2].CueMs + 120)
		local a, sub = diz()
		if volta <= 2 then check("golpe segurado explicado", a == "SEGUROU!" and sub:find("laranja") ~= nil, a) else check("na 3ª vez já não explica: só DEFENDA!", a == "DEFENDA!" and sub == "", a) end
		em(h[2].ImpactMs - 200)
		if volta <= 2 then check("o JÁ! vem com o clarão, e não antes", diz() == "JÁ!", diz()) end
		em(h[3].FakeAtMs + h[3].FakeLenMs + 60)
		if volta <= 2 then check("finta explicada", diz() == "FINTA!", diz()) end
		em(h[4].CueMs + 120)
		check("golpe seguinte: DEFENDA! de novo", diz() == "DEFENDA!", diz())
	end
	E.combos, E.phases = velhos, fases
	-- vida baixa: o Frasco fica dourado e a linha pequena explica, até a pessoa beber uma vez
	vez(d) me.hp = math.floor(me.maxHp * 0.3) d.G.handlers.CombatAction(d.me, { action = "Aim", battleId = b.id }) wait(nil, 0.5)
	local e = peek(d).els
	check("vida baixa: o Frasco chama", e.b_flask:GetAttribute("Gold") == true and e.hint.Text:find("Frasco") ~= nil, e.hint.Text)
	d.press("Flask") wait(nil, 0.8)
	check("bebeu: não gasta o turno, e a dica não volta", b.phase == "player" and me.mainDone == false and d.me.slot.flags.usedFlask == true and e.b_flask:GetAttribute("Gold") == nil and not e.hint.Text:find("Frasco"), e.hint.Text)
	d.G.C.leave(d.me) erros("mensagens")
end
-- ===== "Menos clarão" vale para o corpo do inimigo; sem ela, o Chefe clareia menos que uma criatura pequena =====
do
	local d = novo({ level = 9, settings = { reducedFlash = true } }) d_atual = d
	luta(d, { kind = "mob", species = "pluma", level = 5 })
	local An = d.req(d.top.Lib.SpriteAnimator)
	check("Menos clarão liga na luta", An.calm == true)
	local brancos = 0
	for _, a in An.all() do a:flash(1) if a.flashing then brancos += 1 end end
	check("nenhum corpo fica branco", brancos == 0, brancos)
	d.G.C.leave(d.me)
	local Gen = d.req(d.top.Lib.SpriteGen)
	local function soma(big) local s = 0 for _, c in Gen.palette({ kind = "creature", species = "forjao", big = big }, true) do s += c.R + c.G + c.B end return s end
	local base = 0 for _, c in Gen.palette({ kind = "creature", species = "forjao" }) do base += c.R + c.G + c.B end
	check("no Chefe o clarão existe, e é mais fraco", soma(true) > base + 1 and soma(true) < soma(false), ("%.1f %.1f %.1f"):format(base, soma(true), soma(false)))
	erros("clarão")
end
-- ===== o aviso: contorno escuro em todo ponto, e a forma engrossa no "já!" mesmo com "Menos clarão" =====
do
	local d = novo({ level = 9, settings = { reducedFlash = true } }) d_atual = d
	local Fx = d.req(d.top.Lib.PixelFx)
	for _, kind in { "ring", "hold", "special" } do
		local t = Fx.tell(kind, d.UI.T.text, 10)
		local function sides() local core, rim = 0, 0 for _, x in t.part:FindFirstChildOfClass("BillboardGui"):GetChildren() do if x.ZIndex == 2 then core = math.max(core, x.Size.X.Scale) else rim = math.max(rim, x.Size.X.Scale) end end return core, rim end
		t.set(V3.new(0, 0, 0), 0.5) local a, ra = sides()
		t.set(V3.new(0, 0, 0), 0.5, nil, true) local z = sides()
		check(kind .. ": contorno em volta de cada ponto", ra > a, ra)
		check(kind .. ": engrossa pelo menos metade no já", z >= a * 1.5, z / a)
		t.destroy()
	end
	-- Chefe 3, silêncio de 2 s: a mensagem velha sai, ele chega perto devagar e volta a avisar
	local b = luta(d, { kind = "boss", bossId = "boss3", level = 9 })
	b.byUser[d.me.UserId].hp, b.byUser[d.me.UserId].maxHp = 9999, 9999
	local E = b.enemy.def
	local velhos, fases = E.combos, E.phases
	E.combos, E.phases = { { { gap = 900, kind = "Normal" }, { gap = 2000, kind = "Normal" }, { gap = 700, kind = "Delayed", delay = 400 }, { gap = 800, kind = "Normal", fake = 450 } } }, { { below = 1, combos = { 1 } } }
	local seed, t0
	d.Net.on("CombatEnemyPatternSeed", function(s) seed, t0 = s, W.clock end)
	d.press("Attack") wait(function() return seed ~= nil end, 10)
	local h = seed.hits
	local function em(at) wait(function() return (W.clock - t0) * 1000 >= at end, 20) end
	local function diz() local e = peek(d).els return e.banner.Text, e.hint.Text end
	em(h[1].ImpactMs - 70) d.press("Parry") em(h[1].ImpactMs + 250)
	check("logo depois do Parry a mensagem é a dele", diz():find("PARRY") ~= nil, diz())
	em(h[1].ImpactMs + 700)
	check("silêncio do Chefe: diz que não acabou, sem número", diz() == "Não acabou...", diz())
	em(h[2].CueMs + 100)
	check("o golpe seguinte volta a avisar", diz() == "DEFENDA!", diz())
	em(h[3].CueMs + 120)
	check("Menos clarão: o golpe segurado não promete clarão", select(2, diz()):find("engrossar") ~= nil, select(2, diz()))
	em(h[4].FakeAtMs + h[4].FakeLenMs + 60)
	check("Menos clarão: a finta também não", not select(2, diz()):find("clarão"), select(2, diz()))
	E.combos, E.phases = velhos, fases
	d.G.C.leave(d.me) erros("aviso")
end
-- ===== o botão do ataque só manda apertar no verde; e na cena do Chefe nenhum número boia =====
do
	local d = novo({ level = 8 }) d_atual = d
	luta(d, { kind = "mob", species = "pluma", level = 8 })
	local C = d.mod.CombatController
	d.me.hear("CombatQTESeed", { battleId = C.peek().battleId, nonce = "q", targetMs = 900, windowMs = 220, durationMs = 1600 })
	local btn = peek(d).els.qteBtn
	wait(nil, 0.3) check("risco fora do verde: espere", btn.Text == "Espere o verde", btn.Text)
	wait(nil, 0.55) check("risco no verde: AGORA!", btn.Text == "AGORA!" and btn:GetAttribute("Gold") == true, btn.Text)
	wait(nil, 0.4) check("passou do verde: não manda mais, e diz que passou", btn.Text == "Passou!", btn.Text)
	wait(nil, 1)
	local function soltos() local k = 0 for _, x in d.ws:GetDescendants() do if x.Name == "Popup" then k += 1 end end return k end
	d.me.hear("CombatJuiceFeedback", { type = "damage", target = "enemy", amount = 864, kind = "tech" }) wait(nil, 0.5)
	check("o número do golpe aparece", soltos() == 1, soltos())
	C.cinema(true, true) check("a cena começa sem número na tela", soltos() == 0, soltos())
	d.me.hear("CombatJuiceFeedback", { type = "damage", target = "enemy", amount = 864, kind = "tech" }) wait(nil, 0.5)
	check("e nenhum nasce durante ela", soltos() == 0, soltos())
	C.cinema(false, true) d.me.hear("CombatJuiceFeedback", { type = "damage", target = "enemy", amount = 1, kind = "tech" }) wait(nil, 0.5)
	check("depois da cena os números voltam", soltos() == 1, soltos())
	d.G.C.leave(d.me) erros("botão e cena")
end
-- ===== o que saiu da frente: o aviso de novidade quando a luta abre, e o resto do golpe quando o inimigo avisa =====
do
	local d = novo({ level = 9 }) d_atual = d
	local function avisos() local k = 0 local g = d.pg:FindFirstChild("Toasts") for _, x in if g then g:GetDescendants() else {} do if x.ClassName == "TextLabel" and x.Text == "aviso de teste" then k += 1 end end return k end
	d.UI.toast("aviso de teste", nil, 60) wait(nil, 0.5)
	check("o aviso aparece no mapa", avisos() == 1, avisos())
	local b = luta(d, { kind = "mob", species = "pluma", level = 9 })
	check("a luta abre e o aviso sai", avisos() == 0, avisos())
	-- o desenho guardado já nasce na medida em que aparece: em folha maior, ele surgia pela metade por um instante
	local miudos, folhas = 0, 0
	for _, an in d.req(d.top.Lib.SpriteAnimator).all() do
		if an.spec.species == "pluma" then
			for key, f in an.cache do if key:find("^aim") or key:find("^fire") then folhas += 1 if f.Size.Y.Scale < 1.2 then miudos += 1 end end end
		end
	end
	check("golpe em folha maior: nenhum desenho guardado pela metade", folhas > 0 and miudos == 0, miudos .. " de " .. folhas)
	b.byUser[d.me.UserId].hp, b.byUser[d.me.UserId].maxHp = 9999, 9999
	b.enemy.maxHp = 90000 b.enemy.hp = 90000
	local seed, t0
	d.Net.on("CombatEnemyPatternSeed", function(s) if not seed then seed, t0 = s, W.clock end end)
	d.press("Attack") wait(function() return seed ~= nil end, 10)
	local h = seed.hits
	local function em(at) wait(function() return (W.clock - t0) * 1000 >= at end, 20) end
	em(h[1].CueMs - 450)
	d.me.hear("CombatJuiceFeedback", { type = "damage", target = "enemy", amount = 864, kind = "tech" })
	local function letra() for _, x in d.ws:GetDescendants() do if x.ClassName == "TextLabel" and x.Text == "864" then return x.TextTransparency or 0 end end return nil end
	em(h[1].CueMs - 60) check("antes do aviso o número está inteiro", letra() == 0, letra())
	em(h[1].CueMs + 260) check("no aviso ele já saiu da frente", (letra() or 1) > 0.95, letra())
	d.G.C.leave(d.me) erros("saiu da frente")
end
-- ===== na derrota aparecem os dois: quem caiu e quem venceu, à esquerda do painel =====
do
	for _, tela in { { "computador", 1734, 762 }, { "celular", 844, 390 }, { "celular pequeno", 667, 375 }, { "tablet", 1024, 768 } } do
		for _, spec in { { kind = "mob", species = "pluma", level = 9 }, { kind = "boss", bossId = "boss3", level = 9 } } do
			local d = novo({ level = 9, w = tela[2], h = tela[3], touch = tela[2] < 900 }) d_atual = d
			local b = luta(d, spec)
			local corpo
			for _, x in d.ws:GetDescendants() do if x.ClassName == "BillboardGui" and x.Name == "Sprite" and x.Parent.Name ~= "PixelFx" and x.Parent.Position.X > d.spotOf(d.me.UserId).X + 9 then corpo = x end end
			local eu, ele, size = d.spotOf(d.me.UserId), corpo.Parent.Position, corpo.Size.X.Scale / 2.4
			b.byUser[d.me.UserId].hp = 1
			d.press("Attack") wait(function() return b.done end, 40) wait(nil, 4)
			local painel
			for _, x in d.pg:GetDescendants() do if x.ClassName == "TextLabel" and (x.Text == "Derrota" or x.Text == "DERROTA") then painel = x.Parent end end
			local nome = tela[1] .. ", " .. (spec.species or spec.bossId)
			local sc = painel and painel.Parent:FindFirstChildOfClass("UIScale")
			local beira = tela[2] - 346 * (if sc then sc.Scale else 1)
			local a, z = d.cam:WorldToViewportPoint(eu - V3.new(2.4, 0, 0)), d.cam:WorldToViewportPoint(ele + V3.new(size * 0.42, 0, 0))
			check(nome .. ": quem caiu cabe na tela", painel ~= nil and a.X > 0, math.floor(a.X))
			-- celular pequeno: até 24 px do braço dele atrás do painel; tela quadrada: a câmera fica em quem caiu
			if tela[1] == "tablet" then d.G.C.leave(d.me) erros(nome) continue end
			check(nome .. ": quem venceu fica à esquerda do painel", z.X < beira + 24, ("%d de %d"):format(z.X, beira))
			local topo = d.cam:WorldToViewportPoint(ele + V3.new(0, size * 0.9, 0))
			check(nome .. ": a cabeça dele não sai da tela", topo.Y > -4, math.floor(topo.Y))
			d.G.C.leave(d.me) erros(nome)
		end
	end
end
-- ===== a dica da derrota: a mesma nunca sai duas vezes seguidas enquanto houver outra verdadeira =====
do
	local d = novo({ level = 8 }) d_atual = d
	local Result = d.req(d.top.Lib.ResultPanel)
	local function dica(why, rewards)
		local g = K.inst("ScreenGui") g.Parent = d.pg
		d.UI.scaleToFit(g, 820, 400)
		Result.show(g, { win = false, result = "Defeat", why = why, rewards = rewards or {} }, { state = { enemy = { hp = 30, maxHp = 100 } }, slot = d.me.slot, close = function() end })
		local t = {} for _, x in g:GetDescendants() do if x.ClassName == "TextLabel" then table.insert(t, x.Text) end end
		g:Destroy() return table.concat(t, "|")
	end
	local held, arm, level = { k = "held", n = 4 }, { k = "arm", n = 280 }, { k = "level", n = 9, m = 8 }
	local a, b2, c, e = dica({ held, arm, level }), dica({ held, arm, level }), dica({ held, arm, level }), dica({ arm, level })
	check("1ª derrota: o erro da luta", a:find("quadrado laranja") ~= nil, a)
	check("2ª igual: uma ação de agora", b2:find("Dona Brasa") ~= nil, b2)
	check("3ª: volta o erro", c:find("quadrado laranja") ~= nil, c)
	check("4ª sem erro: a ação que ainda não saiu", e:find("nível 9") ~= nil, e)
	check("só sobrou a mesma: repete a verdade, sem sorteio", dica({ level }):find("nível 9") ~= nil)
	local bolsa = dica({ arm }, { pouchRisk = 5, pouch = { Fire = 2, Wind = 3 } })
	check("a bolsa mostra quanto ficou de cada elemento", bolsa:find("|2|") ~= nil and bolsa:find("|3|") ~= nil and bolsa:find("Ficou lá") ~= nil, bolsa)
	erros("dica")
end
-- ===== números e palavras que saltam juntos: nenhum em cima do outro, do nascer ao sumir =====
do
	local d = novo({ level = 8 }) d_atual = d
	local Ln = d.req(d.top.Lib.Lanes)
	local u = 0.051 -- studs por ponto de uma tela de 400 de altura, na distância da luta
	local function solta(casos, teto)
		local list, vivos, choque = {}, {}, 0
		table.sort(casos, function(a, b) return a.t < b.t end)
		local i = 1
		for k = 0, 40 do
			local agora = k * 0.05
			while casos[i] and casos[i].t <= agora do
				local c = casos[i] i += 1
				local meia, alt = #c.texto * (if c.big then 11 else 7.5) * u, (if c.big then 30 else 22) * u
				-- o teto (pé do painel) empurra para baixo quem nasce alto demais
				local _, pos = Ln.pick(list, agora, function(s) local q = c.pos + s return if teto then V3.new(q.X, math.min(q.Y, teto), q.Z) else q end, meia, alt)
				table.insert(vivos, { t = agora, pos = pos, meia = meia, alt = alt, texto = c.texto })
			end
			for x = 1, #vivos do for y = x + 1, #vivos do
				local a, b = vivos[x], vivos[y]
				local ia, ib = agora - a.t, agora - b.t
				-- os últimos 0,15 s já são quase transparentes
				if ia < 0.9 and ib < 0.9 and math.abs(a.pos.X - b.pos.X) < (a.meia + b.meia) * 0.98 and math.abs(a.pos.Y + Ln.up(ia) - b.pos.Y - Ln.up(ib)) < (a.alt + b.alt) / 2 * 0.98 then choque += 1 end
			end end
		end
		return choque, vivos
	end
	local corpo = V3.new(15, 6, 0)
	local n = solta({ { t = 0, texto = "REACAO!", big = true, pos = corpo + V3.new(0, 3, 0) }, { t = 0.05, texto = "1456", big = true, pos = corpo + V3.new(0, 1, 0) }, { t = 0.3, texto = "183", pos = corpo + V3.new(0, 1, 0) } })
	check("a palavra da reação não cobre o dano", n == 0, n)
	n = solta({ { t = 0, texto = "1456", big = true, pos = corpo + V3.new(0, 1, 0) }, { t = 0.05, texto = "REACAO!", big = true, pos = corpo + V3.new(0, 3, 0) } })
	check("nem quando sai depois dele", n == 0, n)
	n = solta({ { t = 0, texto = "REACAO!", big = true, pos = corpo + V3.new(0, 3, 0) }, { t = 0.05, texto = "1456", big = true, pos = corpo + V3.new(0, 1, 0) } }, 5)
	check("nem com o painel empurrando os dois para baixo", n == 0, n)
	local quatro = {}
	for i = 1, 4 do table.insert(quatro, { t = i * 0.05, texto = tostring(300 + i), pos = corpo + V3.new(0, 1, 0) }) end
	n = solta(quatro)
	check("quatro amigos batendo ao mesmo tempo", n == 0, n)
	local so = { { t = 0, texto = "81", pos = corpo }, { t = 1.2, texto = "82", pos = corpo } }
	local _, v = solta(so)
	check("sozinho fica no lugar dele", v[2].pos.X == corpo.X and v[2].pos.Y == corpo.Y)
	erros("saltam")
end
for _, m in bad do print("FALHOU  " .. m) end
print(("N1 luta: %d ok, %d falhas"):format(ok, #bad))
if #bad > 0 then process.exit(1) end
