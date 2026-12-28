--!nocheck
-- Obra G5: a descida do Poço na tela (WellController, WellDoors, a arena e a luta que não fecha), com lutas de verdade e as mensagens do contrato:
-- do 1º ao 6º andar com tudo no meio, patamar, portas, acontecimentos, corda, queda, sair no meio e mensagem por cima de mensagem.
-- uso: lune run G5_descida_tela [pasta ou -] [cenas|descida|cruza]   (com a pasta, grava as cenas em página; TELA=1334x750 e so=pt|en escolhem quais)
local process = require("@lune/process")
local A = require("./D_apoio")
for _, x in { "Lib/PixelFx", "Lib/ArenaScene" } do table.insert(A.Real, x) end
local X, W, K, Tela = A.X, A.W, A.K, A.Tela
local V3 = require("@lune/roblox").Vector3
local mundo = require("./G3_mundo3d")
local out, only = process.args[1], process.args[2]
if out == "-" then out = nil end
local ok, bad = 0, 0
local d, me, b, tag, Well, Combat, Scene
local seen, heard = {}, {}
local function check(name, cond, info) if cond then ok += 1 else bad += 1 print("FALHOU  " .. tostring(tag) .. " " .. name .. (if info ~= nil then "  |  " .. tostring(info) else "")) end return cond end
local function run(s) W.run(function() return false end, s) end
local function untilOk(fn, secs) if fn() then return true end W.run(fn, secs) return fn() and true or false end
local function errs(where) for _, e in A.errors(d) do bad += 1 print("ERRO  " .. tag .. " " .. where .. "  " .. e) end table.clear(K.errors) table.clear(d.warns) end
local shots = 0
local function foto(name) if out and tag:find(process.env.TELA or "666x374", 1, true) and tag:find(process.env.so or "pt", 1, true) then shots += 1 Tela.layout(d) A.save(d, ("%s/%02d_%s_%s.html"):format(out, shots, name, (tag:gsub(" ", "_"))), mundo(Tela, d)) end end
local function peek() return Well.peek() end
local function P() return Combat.peek() end
local function acts(what) local l = {} for _, e in d.log do if e.kind == "fire" and e[1] == "WellAct" and (not what or e[2].what == what) then table.insert(l, e[2]) end end return l end
local function shown(o) return o and Tela.shown(o) or nil end
local function said(txt) Tela.layout(d) for _, l in d.pg:GetDescendants() do if (l.ClassName == "TextLabel" or l.ClassName == "TextButton") and type(l.Text) == "string" and l.Text:find(txt, 1, true) and shown(l) then return true end end return false end
local function noAr(txt) for _, l in d.ws:GetDescendants() do if l.ClassName == "TextLabel" and l.Text == txt then return true end end return false end
local function named(n) for _, x in d.pg:GetDescendants() do if x.Name == n and Tela.rect[x] and shown(x) then return x end end return nil end
local function G(n) return d.pg:FindFirstChild(n) end

-- ===== nada por cima de nada: as peças grandes de cada momento, duas a duas =====
local function pieces()
	Tela.layout(d)
	local l = {}
	local function add(n, o) local r = shown(o) if r then table.insert(l, { n = n, r = r }) end end
	local e = P().els
	if e and e.you and e.root and e.root.Visible then
		add("vida", e.you)
		for _, c in e.party:GetChildren() do if c.ClassName == "Frame" then add("amigo", c) end end
		add("inimigo", e.top) add("turno", e.tl) add("faixa", e.root:FindFirstChild("WellBand"))
		if e.actions.Visible then for _, k in { "b_attack", "b_cards", "b_seal", "b_flask", "b_aim", "b_tactic", "b_overdrive" } do add(k, e[k]) end end
		local tw = e.root:FindFirstChild("Twist") add("plaquinha", tw)
	end
	for _, n in { "WellRoom", "WellClear", "WellLand", "WellEvent", "WellPick", "WellOver", "WellAsk" } do
		local g = G(n)
		if not g then continue end
		for _, c in g:GetDescendants() do
			if c.Name == "Leaving" or c.Name == "Foi" then continue end
			if c.Name == "Porta" or c.Name == "Subir" or c.Name == "Metade" or c.Name == "Pergunta" or c.Name == "Guardiao" or (c.Name == "Relogio" and c.Parent == g) or c.Name == "Lugar" or c.Name == "Placa"
				or c.Name == "Acontece" or c.Name == "Ganhou" or (c.Name == "Bolo" and c.Parent == g) or c.Name:find("^Q%d") or c.Name == "Fim" or c.Name == "Aviso" then add(c.Name, c) end
		end
	end
	local ks = G("Keepsakes") if ks then for _, c in ks:GetDescendants() do if c.ClassName == "TextButton" and c.Active then add("carta", c) end end end
	return l
end
local GUIS = { WellRoom = true, WellClear = true, WellLand = true, WellEvent = true, WellPick = true, WellOver = true, WellAsk = true, WellFloor = true, WellShout = true, Combat = true, Keepsakes = true }
local function measure(name)
	local l = pieces()
	local v = d.cam.ViewportSize
	for i, a in l do
		if a.r.x < -1 or a.r.y < -1 or a.r.x + a.r.w > v.X + 1 or a.r.y + a.r.h > v.Y + 1 then check(name .. ": cabe na tela", false, a.n) end
		for j = i + 1, #l do
			local c = l[j]
			local w, h = math.min(a.r.x + a.r.w, c.r.x + c.r.w) - math.max(a.r.x, c.r.x), math.min(a.r.y + a.r.h, c.r.y + c.r.h) - math.max(a.r.y, c.r.y)
			-- a mesa das Lembranças tem véu: o que está atrás dela não conta. O nome do andar passa por cima de propósito
			if w > 2 and h > 2 and a.n ~= "vida" and not ((a.n == "carta") ~= (c.n == "carta") and (a.n == "amigo" or c.n == "amigo")) then check(name .. ": um por cima do outro", false, ("%s %d,%d %dx%d x %s %d,%d %dx%d"):format(a.n, a.r.x, a.r.y, a.r.w, a.r.h, c.n, c.r.x, c.r.y, c.r.w, c.r.h))
			elseif w > 2 and h > 2 and a.n == "vida" and c.n ~= "carta" then check(name .. ": cobre a vida", false, c.n) end
		end
	end
	for _, e in Tela.audit(d, GUIS) do check(name .. ": vistoria", false, e) end
	ok += 1
end

-- ===== o aparelho, e um servidor do Poço de mentira em volta das lutas de verdade =====
local floor = { n = 0, guard = false }
local function novo(o)
	math.randomseed(5)
	tag = ("%dx%d %s %.1f"):format(o.w, o.h, o.lang or "pt", o.k or 1)
	local ps = {}
	for i = 1, o.people or 1 do ps[i] = { level = 9, deck = { "gotinha", "bolha", "brasinha" }, past = "cacador", tutorialDone = true } end
	d = A.new({ players = ps, w = o.w, h = o.h, touch = if o.touch == nil then o.w < 900 else o.touch })
	if not rawget(d.ws, "BulkMoveTo") then rawset(d.ws, "BulkMoveTo", function(_, parts, cfs) for i, p in parts do p.CFrame = cfs[i] end end) end
	me = d.me
	for _, p in d.all do
		p.slot.tutorialDone, p.slot.firstCaptureDone, p.slot.seals, p.slot.flasks, p.slot.keep.picks = true, true, 9, 3, 1
		local s = p.account.settings
		s.language, s.textScale = o.lang or "pt", o.k or 1
		for k, v in o.set or {} do s[k] = v end
		d.G.Data.push(p)
	end
	X.flags.set("Happenings", false)
	Well, Combat, Scene = d.mod.WellController, d.mod.CombatController, d.req(d.top.Lib.ArenaScene)
	table.clear(heard)
	table.clear(seen)
	d.Net.on("CombatEnded", function(r) heard.over = r end)
	d.Net.on("CombatEnemyPatternSeed", function(s) if d.guard then for _, x in s.hits do W.delay((x.ImpactMs - 60) / 1000, function() d.press(d.guard) end) end end end)
	-- o que o CombatService da minha cópia ainda não manda: well no começo e no fim
	local plain = me.hear
	me.hear = function(n, m)
		if floor.n > 0 and n == "CombatStarted" then m = table.clone(m) m.well = { n = floor.n, stage = 1, guard = floor.guard } end
		if floor.n > 0 and n == "CombatEnded" then m = table.clone(m) m.well = true m.rewards = { xp = 10, level = 9, levelUps = 0 } end
		plain(n, m)
	end
	Well.onBack(function(how, data) table.insert(seen, { how = how, data = data }) end)
	run(2)
	local Real, HD = d.req(d.top.Lib.SpriteAnimator), d.req(d.top.Controllers.HD2D)
	HD.appearanceOf = function(p) return p.slot.trainer.appearance end
	for _, p in d.all do
		local r = HD.rig(p)
		local bb, an = Real.billboard(r.root, { kind = "trainer", appearance = p.slot.trainer.appearance }, 6.2, 0.1)
		r.root.Parent = d.ws bb.Parent = r.root r.anim = an
	end
	local spots = K.arena(d.G)
	b = nil
	local walk = d.spotOf
	d.spotOf = function(id) return b and spots(b)(id) or walk(id) end
end
local function send(s, m) m = m or {} m.s = s me.hear("Well", m) end
local pot = { gold = 0, seals = 0, mats = {} }
local function bolo(g, s) pot = { gold = pot.gold + (g or 0), seals = pot.seals + (s or 0), mats = { Water = 1 } } return pot end
local RULE
local function luta(n, o)
	o = o or {}
	floor.n, floor.guard = n, n % 5 == 0
	me:SetAttribute("InWell", n)
	heard.over = nil
	send("floor", { n = n, name = o.name or { pt = "Onde foram parar as meias", en = "Where all the socks went" }, kind = if floor.guard then "guard" else "fight", rule = RULE, pot = pot, prize = o.prize })
	b = d.G.C.begin(d.all, { kind = "mob", species = o.species or "pluma", level = 6, elite = o.elite, twist = o.twist, retry = true })
	assert(b, "a luta não começou")
	for _, p in b.participants do p.hp, p.maxHp = 9000, 9000 end
end
local function pronto() return untilOk(function() local p = P() return heard.over ~= nil or p.mode == "player" and p.state and not p.state.you.mainDone and b.phase == "player" end, 40) end
local function vence()
	for _ = 1, 6 do if not heard.over then pronto() run(0.3) b.enemy.hp = 1 d.guard = "Parry" d.press("Attack") local t = b.turn untilOk(function() return heard.over ~= nil or b.turn > t end, 40) end end
	d.guard = nil
	check("venceu o andar " .. floor.n, heard.over and heard.over.win == true)
end
local function perde()
	d.guard = nil
	for _ = 1, 8 do if not heard.over then pronto() for _, p in b.participants do p.hp, p.shield = 1, 0 end b.enemy.hit = 99999 d.press("Attack") local t = b.turn untilOk(function() return heard.over ~= nil or b.turn > t end, 40) end end
	check("caiu no andar " .. floor.n, heard.over and not heard.over.win)
end
local PORTAS = {
	{ kind = "fight", species = "brasinha", element = "Fire", level = 9, prize = "keep" },
	{ kind = "fight", species = "geodo", element = "Earth", level = 11, elite = "Furious", prize = "seal" },
	{ kind = "event", event = "chest" },
}
local function portas(n, list, lead, secs) send("doors", { n = n, doors = list, pot = pot, leader = lead or me.UserId, secs = secs or 20 }) end
local LEFT = { "WellRoom", "WellClear", "WellLand", "WellEvent", "WellPick", "WellOver", "WellAsk", "WellFloor", "WellShout", "WellDive", "Keepsakes" }
local function limpo(where)
	-- as lutas daqui são de mapa e juntam Lembrança para o mapa; as do Poço de verdade não
	me.slot.keep.offer = {} d.G.Data.push(me) run(0.3) if d.mod.KeepsakeController.open() and not peek().now then d.mod.KeepsakeController.shut() end
	local t = {}
	for _, n in LEFT do if G(n) then table.insert(t, n) end end
	local p = peek()
	check(where .. ": nada sobrou na tela", #t == 0, table.concat(t, ","))
	check(where .. ": a fila está vazia", p.now == nil and #p.queue == 0 and p.dive == nil and not p.down and p.over == nil)
	check(where .. ": a arena fechou e a tela é da pessoa", P().active == false and me:GetAttribute("Dialog") == nil and me:GetAttribute("Arena") == nil, tostring(P().active) .. " " .. tostring(me:GetAttribute("Dialog")))
	check(where .. ": sem arena no mundo", Scene.well() == false)
	for _, x in d.ws:GetDescendants() do if x.Name == "StandIn" or x.Name == "Dubles" then check(where .. ": dublê ficou", false, x.Name) break end end
end
local function feito(name) return function(e) bad += 1 print("PAROU  " .. tag .. " " .. name .. "  " .. tostring(e) .. "\n" .. debug.traceback()) end end
local function sai(how, m)
	m = m or {}
	m.how = how
	for k, v in { n = 6, best = 6, record = false, paid = pot, lost = { gold = 0, seals = 0, mats = {} }, xp = 120, firsts = {}, secs = 214 } do if m[k] == nil then m[k] = v end end
	me:SetAttribute("InWell", nil)
	floor.n = 0
	send("over", m)
end
local function toca(name) Tela.layout(d) local o = named(name) if check("o botão " .. name .. " está na tela", o ~= nil) then d.click(o) end return o end
local function toco(o, name) if check("dá para tocar em " .. name, o ~= nil and shown(o) ~= nil) then d.click(o) end end

-- ===== cada tela, medida =====
local function cenas(o)
	novo(o)
	pot = { gold = 0, seals = 0, mats = {} }
	RULE = "casca"
	xpcall(function()
		send("ask", { by = "Bernardo Silva", secs = 6 }) run(0.6) measure("aviso") foto("aviso")
		toca("Ficar") run(0.6)
		check("ficar avisa o servidor", #acts("stay") == 1) check("o aviso saiu", G("WellAsk") == nil)
		send("ask", { by = "Lia", secs = 2 }) run(3) check("o aviso sai sozinho", G("WellAsk") == nil)
		send("jump", { who = { me.UserId }, leader = me.UserId, best = 4 }) run(0.4)
		check("na queda nada meu aparece", #pieces() == 0)
		luta(1, { prize = "keep", name = { pt = "Molhou o sapato", en = "Wet shoes" } })
		run(0.75) check("o número do andar", G("WellFloor") ~= nil and said("1")) measure("andar") foto("andar_1")
		check("arena do poço", Scene.well() == true)
		pronto() run(1) check("o nome saiu", G("WellFloor") == nil) measure("luta com a faixa") foto("luta_faixa")
		check("a faixa diz o andar", named("WellBand") ~= nil)
		local cam = d.cam.CFrame
		vence()
		run(0.35) foto("fim_da_luta")
		check("sem painel de resultado", d.findBtn("^Continuar") == nil and d.findBtn("^Continue") == nil and P().active)
		check("a arena está de pé", Scene.well() == true and Combat.wellHolding())
		run(0.65)
		local hp = P().state.you.hp
		P().state.you.hp = hp * 0.4 Combat.refresh()
		send("clear", { n = 1, pot = bolo(14, 1), got = { gold = 14, seals = 1, mats = { Water = 1 } }, prize = "sip", up = {} })
		run(0.75) measure("bolo") foto("bolo") check("a vida subiu com o Gole", P().state.you.hp > hp * 0.5, P().state.you.hp)
		-- a escolha chega enquanto o bolo ainda está voando
		send("pick", { options = { "rush", "broth", "hunter" }, secs = 20 })
		check("o bolo não foi cortado", peek().now ~= nil and peek().now.s == "clear")
		run(1.5) check("a escolha apareceu depois", G("Keepsakes") ~= nil) measure("lembranca") foto("lembranca")
		send("picked", { who = 77, id = "broth" }) run(0.3) measure("lembranca com amigo") foto("lembranca_amigo")
		d.press("Slot2") run(0.1)
		check("a Lembrança foi pedida", acts("pick")[1] and acts("pick")[1].id == "broth")
		-- as portas chegam com a carta ainda no ar
		portas(1, PORTAS)
		run(0.3) check("a carta escolhida ainda voa", G("Keepsakes") ~= nil)
		run(1.9) check("e aí vêm as portas", G("WellRoom") ~= nil and G("Keepsakes") == nil) measure("tres portas") foto("portas_3")
		check("a câmera desceu para a escolha", (d.cam.CFrame.Position - cam.Position).Magnitude > 1)
		local s1 = peek().now
		local slots = {} for _, x in G("WellRoom"):GetDescendants() do if x.Name == "Porta" then slots[x:GetAttribute("Porta")] = x end end
		slots[2]:SetAttribute("Over", true) run(0.4) foto("porta_entreaberta") slots[2]:SetAttribute("Over", nil)
		send("hint", { who = 77, i = 2 }) send("hint", { who = 78, i = 0 }) run(0.3) measure("maozinhas") foto("maozinhas")
		check("mãozinhas", named("Mao_77") ~= nil and named("Mao_78") ~= nil)
		send("hint", { who = 77, i = 1 }) run(0.2) local many = 0 for _, x in d.pg:GetDescendants() do if x.Name == "Mao_77" then many += 1 end end check("a mão muda de porta, não se repete", many == 1, many)
		run(14.5) measure("relogio apertando") foto("relogio_5s")
		toco(slots[1], "porta 1") run(0.05)
		check("a porta foi pedida", acts("door")[1] and acts("door")[1].i == 1)
		send("go", { i = 1 }) run(0.18) foto("mergulho_1") run(0.4) foto("mergulho_2")
		check("a parede passa", G("WellDive") ~= nil)
		-- portas que não chegam a um andar: a tela não fica tapada
		run(4.5) check("sem resposta, a tela abre sozinha", G("WellDive") == nil and peek().dive == nil)
		-- Guardião
		portas(4, { { kind = "guard", species = "geodo", element = "Earth", level = 12, twist = "espelho" } }) run(1.6) measure("guardiao") foto("guardiao")
		send("go", { i = 1 }) run(1.3)
		for _, tw in { "gemeas", "escuro", "voce", "chumbo", "dorminhoco", "brasao" } do
			send("floor", { n = 4, name = { pt = "x", en = "x" }, kind = "event", pot = pot }) run(1.5)
			portas(4, { { kind = "guard", element = "Light", level = 12, twist = tw } }) run(1.3) measure("guardiao " .. tw) if tw == "gemeas" or tw == "voce" then foto("guardiao_" .. tw) end
		end
		send("floor", { n = 24, name = { pt = "Um pato passou por aqui", en = "A duck was here" }, kind = "event", pot = pot }) run(1.5)
		portas(24, { { kind = "guard", species = "forjao", element = "Fire", level = 22, boss = "boss1" } }) run(1.4) measure("eco de chefe") foto("eco")
		-- patamar
		send("floor", { n = 5, name = { pt = "Sala de espera", en = "Waiting room" }, kind = "event", pot = pot }) run(1.6)
		for _, r in { "semfrasco", "furia", "compasso", "casca", "reflexo", "mare" } do
			send("land", { n = 5, rule = r, heal = 0.5, seals = 2 }) run(1.7) measure("patamar " .. r) if r == "furia" or r == "semfrasco" then foto("patamar_" .. r) end
			toca("Passar") run(0.5) check("um toque passa a placa", G("WellLand") == nil)
		end
		check("o lugar mudou no patamar", d.req(d.top.Lib.WellArena).stage() == 2, d.req(d.top.Lib.WellArena).stage())
		-- os três acontecimentos, cada escolha
		local at = 6
		for _, id in { "chest", "fisher", "trade" } do for i = 1, 2 do
			at += 1
			send("floor", { n = at, name = { pt = "Sétimo andar: meias e perfumaria", en = "Seventh floor: socks and perfume" }, kind = "event", rule = "furia", pot = pot })
			send("event", { id = id, n = at, who = "nilo", off = if id == "trade" and i == 2 then { [1] = true } else nil, secs = 20 })
			run(0.6) check("o nome bate sozinho, sem o quadro", G("WellFloor") ~= nil and G("WellEvent") == nil) if id == "chest" and i == 1 then measure("andar com regra") foto("andar_regra") end
			run(1.4) measure("acontece " .. id .. i) check("acontecimento " .. id, G("WellEvent") ~= nil) if i == 1 then foto("acontece_" .. id) end
			local nAct = #acts("event")
			if id == "trade" and i == 2 then d.press("Slot1") run(0.05) check("a escolha apagada não vale", #acts("event") == nAct) foto("troca_apagada") end
			d.press("Slot" .. i) run(0.05) check("a escolha foi pedida", #acts("event") == nAct + 1 and acts("event")[nAct + 1].i == i)
			send("eventEnd", { id = id, i = i, good = not (id == "chest" and i == 1), got = if id == "trade" and i == 1 then { keeps = { "hunter", "glass" }, lost = "rush" } else nil })
			run(0.6) measure("depois " .. id .. i) foto("depois_" .. id .. i)
			run(2.4) check("o quadro saiu", G("WellEvent") == nil)
		end end
		run(3)
		-- a corda: dois toques, e o céu
		pot = { gold = 1340, seals = 6, mats = { Water = 3, Fire = 2 } }
		portas(9, { PORTAS[1], PORTAS[2] }) run(1.5) measure("duas portas, bolo cheio") foto("portas_2")
		d.press("Aim") run(0.3) check("o primeiro toque só pergunta", #acts("rope") == 0) measure("subir mesmo") foto("subir_mesmo")
		toca("Subir") run(0.05) check("o segundo sobe", #acts("rope") == 1)
		send("go", { rope = true }) run(0.5) foto("sobe_1") run(0.45) foto("sobe_2")
		sai("rope", { n = 9, best = 9, record = true, xp = 1240, firsts = { { at = 3, seals = 1 }, { at = 5, id = "p_pes" }, { at = 9, id = "p_quase" } }, secs = 754 })
		run(1.2) foto("fim_conta") run(2.6) measure("painel da corda") foto("fim_corda")
		check("recorde na tela", named("Recorde") ~= nil)
		toca("Descer") run(0.12) run(1)
		check("a Vila soube, e que é para descer de novo", #seen == 1 and seen[1].how == "rope" and seen[1].data.again == true)
		limpo("corda")
		-- a queda, sem arena (como quem volta tarde): mede o painel com metade perdida
		sai("fell", { n = 12, best = 14, paid = { gold = 670, seals = 3, mats = { Water = 1 } }, lost = { gold = 670, seals = 3, mats = {} }, firsts = { { at = 10, id = "p_quase" } } })
		run(2.5) foto("queda_pinga") run(1.6) measure("painel da queda") foto("fim_queda")
		check("diz quanto ficou", said("670"))
		toca("Voltar") run(1) check("a Vila soube da queda", #seen == 2 and seen[2].how == "fell" and not seen[2].data.again)
		limpo("queda")
	end, feito("cenas"))
	errs("cenas")
end

-- ===== a descida inteira, com lutas de verdade =====
local function descida(o)
	novo(o)
	pot = { gold = 0, seals = 0, mats = {} }
	RULE = "furia"
	xpcall(function()
		send("jump", { who = { me.UserId }, leader = me.UserId, best = 0 }) run(0.5)
		local list = { "keep", "sip", "keep", "spark", nil }
		for n = 1, 6 do
			local t0 = W.clock
			luta(n, { prize = list[n], species = ({ "pluma", "gotinha", "brasinha", "zunido", "geodo", "raiz" })[n], twist = if n == 5 then "chumbo" else nil })
			if n > 1 then check("a arena não piscou no andar " .. n, Scene.well() == true) end
			run(if n == 1 then 0.8 else 0.12) if n == 2 then foto("pula_para_dentro") end run(0.25) if n == 2 then foto("numero_bate") end
			run(1.5) check("a luta do andar " .. n .. " está de pé", P().active and not Combat.wellHolding() and P().mode ~= "result", P().mode)
			if n == 2 then measure("andar 2 em luta") run(1.7) foto("grito_do_pavio") check("o Pavio gritou", G("WellShout") ~= nil) end
			local e = P().view
			check("o inimigo pousou no lugar", n == 5 or untilOk(function() return e.enemyPart and (e.enemyPart.Position - e.enemyHome).Magnitude < 1.2 end, 3), n)
			if n == 5 then untilOk(function() return P().mode == "player" end, 20) run(0.8) measure("guardiao em luta") foto("guardiao_luta") end
			vence()
			local tEnd = W.clock
			run(1)
			me:SetAttribute("InBattle", nil)
			check("sem corpo sumido: alguém em cena por pessoa", (function() for id in P().view.wellPose do if not P().view["stand_" .. id] and not (d.req(d.top.Controllers.HD2D).rig(me)) then return false end end return true end)())
			send("clear", { n = n, pot = bolo(10 + 4 * n), got = { gold = 10 + 4 * n, seals = 0, mats = {} }, prize = list[n], up = {} })
			if list[n] == "keep" then send("pick", { options = { "rush", "broth", "hunter" }, secs = 20 }) untilOk(function() return G("Keepsakes") ~= nil end, 3) run(0.8) d.press("Slot1") run(0.05) send("picked", { who = me.UserId, id = "rush" }) end
			if n == 5 then RULE = "mare" send("land", { n = 5, rule = "mare", heal = 0.5, seals = 2 }) end
			portas(n, if n == 4 then { { kind = "guard", species = "cascalho", element = "Earth", level = 9, twist = "chumbo" } } else { PORTAS[1], PORTAS[2] })
			check("as portas do andar " .. n, untilOk(function() return G("WellRoom") ~= nil end, 7))
			run(1.1)
			if n == 1 then measure("portas de verdade") foto("portas_de_verdade") end
			if n < 6 then
				d.press("Slot1") run(0.05) check("entrou na porta do andar " .. n, #acts("door") == n, #acts("door"))
				local t = W.clock
				send("go", { i = 1 }) run(1.3)
				check("do toque ao próximo em 1,4 s", W.clock - t < 1.4)
			end
		end
		d.press("Aim") run(0.4) d.press("Aim") run(0.05) check("subiu pela corda", #acts("rope") == 1)
		send("go", { rope = true }) run(0.2)
		sai("rope", { n = 6, best = 6, record = true }) run(5) measure("fim da descida") foto("descida_fim")
		d.press("Cancel") run(1.2) limpo("descida")
		-- cair de verdade
		send("jump", { who = { me.UserId }, leader = me.UserId, best = 6 }) run(0.3)
		luta(1) run(1.5) perde() foto("caiu") run(0.9)
		check("a arena espera o painel", Combat.wellHolding())
		sai("fell", { n = 0, best = 6, paid = { gold = 0, seals = 0, mats = {} }, firsts = {} }) run(4) measure("caiu no primeiro") foto("caiu_no_1")
		d.press("Confirm") run(1.2) check("descer de novo", seen[#seen].data.again == true) limpo("queda de verdade")
	end, feito("descida"))
	errs("descida")
end

-- ===== mensagem por cima de mensagem, sair no meio, grupo e quem não lidera =====
local function cruza(o)
	local function caso(name, fn, extra)
		local c = table.clone(o) for k, v in extra or {} do c[k] = v end
		novo(c)
		pot = { gold = 120, seals = 1, mats = {} }
		RULE = nil
		xpcall(function()
			send("jump", { who = { me.UserId }, leader = if c.lead then c.lead else me.UserId, best = 2 })
			luta(2) run(1.2) vence() run(1)
			fn()
		end, feito(name)) errs(name)
	end
	caso("tudo de uma vez", function()
		send("clear", { n = 2, pot = bolo(20), got = { gold = 20 } }) send("pick", { options = { "rush", "broth", "hunter" }, secs = 20 }) send("land", { n = 5, rule = "casca", heal = 0.5, seals = 2 }) portas(5, PORTAS)
		local order = {}
		local t0 = W.clock
		W.run(function() local s = peek().now and peek().now.s if s and order[#order] ~= s then table.insert(order, s) end return s == "doors" end, 14)
		check("nada se perdeu, e na ordem (a Lembrança que o servidor já encerrou não abre)", table.concat(order, ">") == "clear>land>doors", table.concat(order, ">"))
		check("a fila anda", W.clock - t0 < 8, W.clock - t0)
		-- go, andar e luta sem respirar
		send("go", { i = 2 }) luta(3) run(0.8)
		check("a luta começou limpa", G("WellRoom") == nil and G("WellDive") == nil and P().active and not Combat.wellHolding())
		run(2) measure("depois do atropelo")
		-- sai no meio da luta
		for _, p in d.all do d.G.C.leave(p) end run(0.2)
		sai("left", { n = 2, best = 2 }) run(3.5) measure("saiu no meio") foto("saiu_no_meio")
		check("o painel do fim abriu", G("WellOver") ~= nil) toca("Voltar") run(1.4) limpo("saiu no meio")
	end)
	caso("o servidor cala", function()
		me:SetAttribute("InWell", nil) floor.n = 0 run(6) limpo("sem painel, a tela se solta")
	end)
	caso("fim por cima das portas", function()
		portas(2, PORTAS) run(0.2)
		sai("left", { n = 2 }) run(3) check("só o painel ficou", G("WellRoom") == nil and G("WellOver") ~= nil) d.press("Cancel") run(1.4) limpo("fim por cima das portas")
	end)
	caso("outra luta por cima", function()
		portas(2, PORTAS) run(1) floor.n = 0 me:SetAttribute("InWell", nil)
		b = d.G.C.begin(d.all, { kind = "mob", species = "pluma", level = 6, retry = true }) run(2)
		check("a luta comum abriu limpa", P().active and not Combat.wellHolding() and G("WellRoom") == nil and Scene.well() == false and named("WellBand") == nil)
		for _, p in d.all do d.G.C.leave(p) end run(1)
	end)
	caso("pula de novo com o painel aberto", function()
		sai("fell", { n = 2 }) run(3)
		send("jump", { who = { me.UserId }, leader = me.UserId, best = 2 }) run(0.6) check("o painel saiu", G("WellOver") == nil and me:GetAttribute("Dialog") == nil)
		luta(1) run(1.5) check("a nova descida abriu", P().active and Scene.well() == true) for _, p in d.all do d.G.C.leave(p) end sai("left") run(3) d.press("Cancel") run(1.4) limpo("pulou de novo")
	end)
	caso("baú ruim vira luta na hora", function()
		send("floor", { n = 3, name = { pt = "Psiu", en = "Shh" }, kind = "event", pot = pot }) send("event", { id = "chest", n = 3, secs = 20 }) run(2)
		send("eventEnd", { id = "chest", i = 1, good = false }) luta(3, { elite = "Furious" }) run(0.3) check("a frase do baú ainda se lê", said("roncava") or said("snoring")) foto("bau_vira_luta") run(3)
		check("e sai sozinha", G("WellEvent") == nil and P().active) for _, p in d.all do d.G.C.leave(p) end sai("left") run(3) d.press("Cancel") run(1.4) limpo("baú ruim")
	end)
	caso("quem liderava saiu", function()
		portas(2, PORTAS, d.all[2].UserId) run(1.5) d.press("Slot1") run(0.1) check("ainda não escolhe", #acts("door") == 0)
		local g = G("WellRoom")
		send("doors", { n = 2, doors = PORTAS, pot = pot, leader = me.UserId, secs = 12, life = { { userId = me.UserId, hp = 0.5, ap = 7, over = 0, flask = 2 } } }) run(0.3)
		check("as portas não sobem de novo", G("WellRoom") == g and #peek().queue == 0 and said("Qual porta?")) d.press("Slot1") run(0.1) check("agora escolhe", #acts("door") == 1)
		send("go", { i = 1 }) run(1.3) luta(3) run(1.6) check("e segue", P().active and G("WellRoom") == nil)
		for _, p in d.all do d.G.C.leave(p) end sai("left") run(3) d.press("Cancel") run(1.4) limpo("quem liderava saiu")
	end, { people = 2 })
	caso("a vida é a do servidor", function()
		send("doors", { n = 2, doors = PORTAS, pot = pot, leader = me.UserId, secs = 20, life = { { userId = me.UserId, hp = 0.5, ap = 7, over = 0, flask = 1 } } }) run(1)
		local y = P().state.you check("vida, AP e Frasco", y.hp == math.floor(y.maxHp * 0.5 + 0.5) and y.ap == 7 and y.flask == 1, y.hp .. " " .. y.ap)
		sai("left") run(3) d.press("Cancel") run(1.4) limpo("vida")
	end)
	for _, people in { 2, 4 } do
		caso("grupo de " .. people .. ", quem não lidera", function()
			send("clear", { n = 2, pot = bolo(20), got = { gold = 20 }, up = { [tostring(d.all[2].UserId)] = true } }) run(0.5) measure("bolo em grupo")
			portas(2, PORTAS, d.all[2].UserId) run(3) measure("portas em grupo de " .. people)
			send("hint", { who = d.all[2].UserId, i = 2 })
			d.press("Slot3") run(0.1) d.press("Slot2") run(0.3) check("quem não lidera aponta", #acts("door") == 0 and #acts("hint") == 2 and acts("hint")[2].i == 2) measure("apontando") foto("grupo" .. people .. "_apontando")
			d.press("Aim") run(0.2) check("aponta a corda", acts("hint")[3] and acts("hint")[3].i == 0 and #acts("rope") == 0)
			check("a corda pergunta se é só você", said("Subir só eu?") or said("Just me?")) measure("subir só eu") foto("grupo" .. people .. "_subir_so_eu")
			run(3.2) check("e esquece sozinha", said("Subir com") or said("Climb with")) check("nada foi pedido", #acts("solo") == 0)
			d.press("Aim") run(0.3) d.press("Aim") run(0.1) check("no segundo toque sobe só ela", #acts("solo") == 1 and #acts("rope") == 0, #acts("solo"))
			run(2.2)
			local dele = "Mao_" .. tostring(d.all[2].UserId)
			local function mao() for _, o in G("WellRoom"):GetDescendants() do if o.Name == dele then return true end end return false end
			check("a mãozinha do amigo estava na porta", mao())
			send("up", { who = d.all[2].UserId }) run(0.3) check("o amigo subiu: a mãozinha some e o aviso aparece", not mao() and (said("subiu com o bolo") or said("climbed out"))) measure("aviso de quem subiu")
			send("go", { i = 1, auto = true }) run(1.3) luta(3, { prize = "keep" }) run(2.2) pronto() run(0.6) measure("faixa em grupo de " .. people) foto("grupo" .. people .. "_luta")
			for _, p in d.all do d.G.C.leave(p) end sai("left") run(3) d.press("Cancel") run(1.4) limpo("grupo")
		end, { people = people })
	end
	caso("menos efeitos e menos clarão", function()
		send("clear", { n = 2, pot = bolo(20), got = { gold = 20 } }) portas(2, PORTAS) run(3) measure("menos efeitos") foto("menos_efeitos")
		send("go", { i = 1 }) run(1.3) luta(3) run(2.5) for _, p in d.all do d.G.C.leave(p) end sai("left", { record = true }) run(3) d.press("Cancel") run(1.4) limpo("menos efeitos")
	end, { set = { lowFx = true, reducedFlash = true } })
	-- lixo não derruba nada
	novo(o)
	for _, m in { 7, "x", {}, { s = "nada" }, { s = "hint", who = 3, i = 9 }, { s = "picked", who = 3, id = "nada" }, { s = "go", i = 2 }, { s = "eventEnd", id = "chest", i = 2 } } do me.hear("Well", m) run(0.2) end
	run(6) errs("mensagem estranha") limpo("mensagem estranha")
end

for _, tela in { { 666, 374 }, { 1334, 750 } } do
	if out and not process.env.TELA and tela[1] ~= 666 then continue end
	if process.env.TELA and process.env.TELA ~= tela[1] .. "x" .. tela[2] then continue end
	if not only or only == "cenas" then for _, lang in { "pt", "en" } do for _, k in { 1, 1.3 } do if not process.env.so or process.env.so == lang .. " " .. (if k == 1 then "1.0" else "1.3") then cenas({ w = tela[1], h = tela[2], lang = lang, k = k }) end end end end
	if not only or only == "descida" then descida({ w = tela[1], h = tela[2], lang = "pt", k = 1 }) end
	if not only or only == "cruza" then cruza({ w = tela[1], h = tela[2], lang = "pt", k = if tela[1] == 666 then 1.3 else 1 }) end
end
print(("G5_descida_tela: %d ok, %d falhas"):format(ok, bad))
if bad > 0 then process.exit(1) end
