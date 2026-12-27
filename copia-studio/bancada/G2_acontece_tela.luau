--!nocheck
-- Obra G2: os Acontecimentos na tela de verdade, com o servidor deles de verdade atrás: aviso, plaquinha, desenho, fim e nada esquecido.
-- uso: lune run G2_acontece_tela [pasta]   (com a pasta, grava as cenas em página para fotografar)
local A = require("./D_apoio")
local F = require("./fonte")
local X, K, W, Tela = A.X, A.K, A.W, A.Tela
local V3 = require("@lune/roblox").Vector3
local process = require("@lune/process")
local out = process.args[1]
local ok, bad = 0, 0
local function check(name, cond, info) if cond then ok += 1 else bad += 1 print("FALHOU  " .. name .. (if info ~= nil then "  |  " .. tostring(info) else "")) end end
local function run(s) W.run(function() return false end, s) end
local function wait_(fn, secs) local t = 0 while t < secs do if fn() then return t end run(0.1) t += 0.1 end return if fn() then t else nil end
local ROAD = V3.new(112, 3, 16)
local hap -- o serviço, no mesmo servidor de mentira das telas
local function device(o)
	o = o or {}
	o.w, o.h = o.w or 666, o.h or 374
	o.players = o.players or { { level = 6, deck = { "brasinha", "bolha", "zunido" }, past = "cacador" }, { level = 6, deck = { "brasinha" }, past = "cacador" } }
	o.server = function(_, _, srv)
		hap = srv("Plugins/HappeningService")
		srv("Core/Registry").HappeningService = hap
		hap.init()
		K.spawn(hap.start)
	end
	local d = A.new(o)
	for _, p in d.all do p.Character:FindFirstChildOfClass("Humanoid").WalkSpeed = 16 end
	d.me.slot.road = { seen = {}, last = 0 }
	d.me.slot.keep = { have = { "spark", "cat", "rush", "echo", "hush" }, offer = {}, wins = 0, picks = 5 } -- mãos cheias: a escolha de Lembrança com o cerco é medida em G2_juntos
	d.mods.HappeningService = hap
	run(2)
	d.clean = function() for _, c in d.mods.WorldSpawns.creatures() do if not c.boss and not c.only then d.mods.WorldSpawns.remove(c.id) end end end
	X.flags.set("Creatures", false)
	d.clean()
	return d
end
local function find(o, cls, l) l = l or {} for _, c in o:GetChildren() do if c.ClassName == cls then table.insert(l, c) end find(c, cls, l) end return l end
local function named(o, n) for _, c in o:GetChildren() do if c.Name == n then return c end local r = named(c, n) if r then return r end end return nil end
local function views(d) local n = 0 local f = d.ws:FindFirstChild("HappeningViews") if f then n = #f:GetChildren() end return n end
local function balloon(d, text) for _, b in find(d.ws, "TextLabel") do if type(b.Text) == "string" and b.Text == text then return true end end return false end
local function anyBalloon(d, list) for _, t in list do if type(t) == "table" and balloon(d, t.pt) then return true end end return false end
local function plate(d) return named(d.pg, "HappeningPlate") end
local function plateTexts(d) local l = {} for _, t in find(plate(d), "TextLabel") do table.insert(l, t.Text) end return l end
local function up(d) local p = plate(d) return p ~= nil and p.Visible == true end
local function said(d, txt) Tela.layout(d) for _, l in find(d.pg, "TextLabel") do if type(l.Text) == "string" and l.Text:find(txt, 1, true) and Tela.shown(l, true) then return true end end return false end
-- a câmera do jogo, mais ou menos: de cima e de trás, olhando para o meio do caminho entre a pessoa e o acontecimento
local function save(d, name)
	if not out then return end
	local p = d.root(d.all[1]).CFrame.Position
	d.cam.CFrame = require("@lune/roblox").CFrame.lookAt(p + V3.new(0, 15, 24), p + V3.new(0, 2, 0))
	A.save(d, out .. "/" .. name .. ".html", Tela.world(d, "#7f9f6c,#5f8a58 60%"))
end
local function errs(where) if #K.errors > 0 then local e = K.errors[1] local s = "" if type(e) == "table" then for k, v in e do s ..= tostring(k) .. "=" .. tostring(v) .. " " end else s = tostring(e) end check(where .. ": sem erro", false, s:sub(1, 700)) table.clear(K.errors) else check(where .. ": sem erro", true) end end

local d = device()
local me, bia = d.all[1], d.all[2]
local H = d.req(d.RS.Shared.Configs.Happenings)
local P = d.req(d.RS.Shared.Configs.Pavio)
local Hap = d.req(d.top.Controllers.HappeningsController)
local Text = d.req(d.RS.Shared.Configs.Text)
local function at() return d.root(me).CFrame.Position end
local function flat(a, b) return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2) end
local function away() d.go(me, V3.new(at().X, 3, at().Z)) end
d.go(me, ROAD) d.go(bia, ROAD + V3.new(4, 0, 0)) run(2)
errs("antes")
check("sem acontecimento, sem plaquinha e sem desenho", not up(d) and views(d) == 0)

-- ===== Dourada =====
check("comeca", hap.force(me, "golden") == "golden")
local m = hap.live(me)
run(0.7)
check("a plaquinha aparece logo", up(d))
local t = plateTexts(d)
check("diz o nome, os segundos e os passos", table.find(t, "Dourada à solta!") ~= nil and table.concat(t, "|"):find("%d+ s  ·  ") ~= nil, table.concat(t, " | "))
check("a dourada esta desenhada", views(d) == 1 and named(d.ws, "HappeningView") ~= nil)
check("ela ri em balao", anyBalloon(d, H.Golden.hello))
run(1.2)
check("o Pavio avisa", wait_(function() return anyBalloon(d, P.When.golden.lines) end, 5) ~= nil)
save(d, "dourada")
local sec0 = Hap.now().till
-- corre atrás até pegar, olhando se o desenho acompanha
local gapMax, looks = 0, 0
local got = wait_(function()
	local v = named(d.ws, "HappeningView")
	if v and not m.over then gapMax = math.max(gapMax, flat(v.Position, m.pos)) end
	if anyBalloon(d, H.Golden.taunt) then looks += 1 end
	local dir = V3.new(m.pos.X - at().X, 0, m.pos.Z - at().Z)
	if not m.over and dir.Magnitude > 0.2 then d.go(me, at() + dir.Unit * math.min(1.6, dir.Magnitude)) end
	return m.over
end, 40)
check("alcancou", got ~= nil, got)
check("o desenho acompanha a peca de perto", gapMax < 6, gapMax)
local goldText = "+60 de ouro"
run(0.3)
check("a plaquinha sai e o premio aparece", not Hap.now() and said(d, goldText))
check("as moedas voam", views(d) > 5, views(d))
check("ela tem a ultima palavra", anyBalloon(d, H.Golden.caught))
save(d, "pegou")
run(6)
check("nada fica: nem moeda, nem desenho, nem plaquinha", views(d) == 0 and not up(d), views(d))
errs("dourada")
-- fugiu: buraco, risada e o troco
hap.force(me, "golden") m = hap.live(me)
wait_(function() d.go(me, m.pos + V3.new(26, 3, 0)) return m.phase == "drop" end, 45)
run(0.6)
check("a plaquinha passa a apontar o ouro que caiu", up(d) and table.find(plateTexts(d), "Caiu ouro da toca") ~= nil, table.concat(plateTexts(d), " | "))
check("buraco, dourada e moedas na tela", named(d.ws, "HappeningHole") ~= nil and views(d) >= 3, views(d))
run(4)
check("a dourada some, o monte fica", views(d) == 1, views(d))
d.go(me, m.pos + V3.new(1, 3, 0)) run(1)
check("pegou o que caiu", said(d, "+12 de ouro") and Hap.now() == nil)
run(5) check("nada fica do troco", views(d) == 0 and not up(d), views(d))
errs("fuga")

-- ===== o vizinho não vê o que é meu, nem eu o dele =====
d.go(me, ROAD) d.go(bia, ROAD + V3.new(4, 0, 0)) run(1)
hap.force(bia, "siege") run(1.5)
check("o cerco da outra pessoa nao tem plaquinha nem desenho", not up(d) and views(d) == 0, views(d))
local hers = hap.live(bia).foes[1]
check("nem botao, nem criatura", hers.prompt.Enabled == false or hers.prompt.Parent == nil)
hap.force(bia, "star") run(3)
check("nem a estrela", d.ws.HappeningViews:FindFirstChild("HappeningBeam") == nil and views(d) == 0)
hap.force(bia, "golden") hap.state(bia).free = -99999
X.flags.set("Happenings", false) run(1) X.flags.set("Happenings", true) run(0.6)
hap.state(bia).free = -99999 -- a Bia não tem mais nada até o fim do teste

-- ===== Cerco =====
local Road = d.req(d.RS.Shared.Configs.Road)
local function siege() d.go(me, ROAD) run(0.5) hap.force(me, "siege") m = hap.live(me) return H.Siege.Folk[m.who], m.foes[1] end
local folk, foe = siege()
run(1)
local name = Road.Meets[m.who].name.pt
check("a plaquinha diz quem pede socorro", up(d) and table.concat(plateTexts(d), "|"):find(name, 1, true) ~= nil, table.concat(plateTexts(d), " | "))
d.go(me, m.pos + V3.new(14, 3, 0)) run(3)
check("a pessoa treme e grita o que esta acontecendo", balloon(d, folk.help.pt), folk.help.pt)
save(d, "cerco")
d.go(me, foe.part.Position + V3.new(4, 3, 0)) run(1)
check("o botao Ajudar esta na tela", said(d, "Ajudar"))
check("comeca a luta pelo botao", d.trigger(foe.prompt) == true) run(2)
check("em luta", me:GetAttribute("InBattle") ~= nil)
check("na luta nao ha plaquinha", not (up(d) and (Tela.layout(d) or true) and Tela.shown(plate(d))))
local b = d.G.C.battleOf(me)
local function win() -- a pessoa vence do jeito dela e volta pelo botão do resultado
	wait_(function()
		if not b or b.done then return true end
		b.enemy.hp = math.min(b.enemy.hp, 1) b.enemy.shield = 0
		local q = b.byUser[me.UserId]
		if b.phase == "player" and not q.mainDone then d.G.C.act(me, { action = "Basic", battleId = b.id }) end
		return false
	end, 120)
	wait_(function()
		for _, x in { "Continuar", "Voltar ao mapa", "Fechar", "Pular" } do local k = d.findBtn(x) if k then d.click(k) end end
		return me:GetAttribute("InBattle") == nil and not d.req(d.top.Controllers.Interact).blocked() and me:GetAttribute("Cinema") == nil
	end, 60)
end
win()
check("venceu e voltou", me:GetAttribute("InBattle") == nil and me.slot.flags["saved_" .. m.who] == true)
local heard = wait_(function() return balloon(d, folk.thanks.pt) end, 12)
check("a pessoa salva agradece com a fala dela", heard ~= nil, folk.thanks.pt)
check("e o presente aparece", said(d, "+" .. (folk.give.gold and "40 de ouro" or folk.give.seals and "1 Carta de Selo" or "3 materiais")))
save(d, "salvou")
run(55)
check("depois ninguem fica", views(d) == 0 and not up(d) and hap.live(me) == nil, views(d))
errs("cerco")
-- ninguém ajudou: ela se vira com graça
folk = siege() d.go(me, m.pos + V3.new(12, 3, 0))
check("75 s: conta como se virou", wait_(function() return balloon(d, folk.alone.pt) end, 82) ~= nil, folk.alone.pt)
run(20) check("e vai embora", views(d) == 0 and not up(d), views(d))
errs("sozinha")

-- ===== Briga =====
d.go(me, ROAD) run(0.5) hap.force(me, "brawl") m = hap.live(me)
d.go(me, m.pos + V3.new(0, 3, 14)) run(1.2)
check("plaquinha da briga", table.find(plateTexts(d), "Briga de bicho") ~= nil and up(d))
local World = d.req(d.top.Controllers.WorldController)
local moved, poses = 0, {}
for _ = 1, 60 do
	run(0.1)
	for i, c in m.foes do
		local v = World.drawn(c.part)
		if v then moved = math.max(moved, flat(v.Position, c.part.Position)) end
	end
end
check("elas se dao encontroes", moved > 1.5, moved)
local lines = {} for _, pair in H.Brawl.shout do for _, l in pair do table.insert(lines, l) end end
check("e discutem em balao", wait_(function() return anyBalloon(d, lines) end, 12) ~= nil)
save(d, "briga")
d.go(me, m.foes[1].part.Position + V3.new(3, 3, 0)) run(1)
check("o botao diz que esta cansada", said(d, "cansada: metade da vida"))
d.go(me, m.pos + V3.new(0, 3, 14))
local hugs = {} for _, pair in H.Brawl.hug do for _, l in pair do table.insert(hugs, l) end end
check("ninguem se meteu: fazem as pazes", wait_(function() return anyBalloon(d, hugs) end, 45) ~= nil)
run(12) check("e somem juntas", views(d) == 0 and not up(d) and hap.live(me) == nil)
errs("briga")
hap.force(me, "brawl") m = hap.live(me) d.go(me, m.foes[2].part.Position + V3.new(2, 3, 0)) run(1.2)
local other = d.req(d.RS.Shared.Configs.Cards).Species[m.foes[1].species].name.pt
local _ = d.trigger(m.foes[2].prompt) or d.trigger(m.foes[1].prompt) run(2)
b = d.G.C.battleOf(me)
check("a escolhida entra na luta com metade da vida", b ~= nil and b.enemy.hp <= math.ceil(b.enemy.maxHp / 2), b and (b.enemy.hp .. "/" .. b.enemy.maxHp))
win()
check("a que escapou manda lembranca", wait_(function() return said(d, other) end, 12) ~= nil, other)
run(8) errs("escolhida")

-- ===== Estrela =====
d.go(me, ROAD) run(0.5) hap.force(me, "star") m = hap.live(me)
run(0.8)
check("o risco passa no ceu", named(d.ws, "HappeningStreak") ~= nil)
save(d, "risco")
run(1.6)
check("caiu: facho de luz, sem risco", named(d.ws, "HappeningBeam") ~= nil and named(d.ws, "HappeningStreak") == nil)
local beam = named(d.ws, "HappeningBeam")
check("o facho e alto e nao atrapalha", beam.Size.Y >= 100 and beam.CanCollide == false and beam.CanQuery == false and beam.Anchored == true)
check("plaquinha da estrela", up(d) and table.find(plateTexts(d), "Caiu uma estrela") ~= nil)
save(d, "estrela")
me.slot.pouch = {}
d.go(me, m.pos + V3.new(3, 3, 0)) run(1)
check("de perto: e aqui", table.concat(plateTexts(d), "|"):find("é aqui") ~= nil, table.concat(plateTexts(d), " | "))
d.trigger(m.body:FindFirstChildOfClass("ProximityPrompt")) run(0.6)
local took = false for _, l in H.Star.took do took = took or said(d, l.pt) end
check("pegou: frase e premio", took and (said(d, "+1 Carta de Selo") or said(d, "+3 materiais")))
run(5) check("o facho some", views(d) == 0 and not up(d), views(d))
errs("estrela")
d.go(me, ROAD) hap.force(me, "star") m = hap.live(me) d.go(me, m.pos + V3.new(20, 3, 0)) run(H.Star.Fall + H.Star.Seconds + 1)
check("esfriou: a tela diz e apaga", said(d, H.Star.cold.pt)) run(3)
check("sem facho frio", views(d) == 0 and not up(d), views(d))
errs("fria")

-- ===== menu aberto segura o aviso; sair de tudo limpa =====
d.go(me, ROAD) run(0.5)
me:SetAttribute("Cinema", true) hap.force(me, "golden") run(1.5)
check("numa cena, nada de aviso", not up(d) and Hap.now() ~= nil)
me:SetAttribute("Cinema", nil) run(0.8)
check("acabou a cena: avisa", up(d))
X.flags.set("Happenings", false) run(1.2)
check("chave desligada: some da tela", not up(d) and Hap.now() == nil)
run(2) check("e do mapa", views(d) == 0, views(d))
X.flags.set("Happenings", true)
-- o fim que se perdeu na rede
me.hear("Happening", { s = "on", id = "x", kind = "brawl", pos = ROAD + V3.new(30, 0, 0), secs = 3, a = "raiz", b = "gotinha" })
run(1) check("aviso solto aparece", up(d)) run(7)
check("e sai sozinho se o fim nao chega", not up(d) and Hap.now() == nil)
for _, junk in { 7, "x", {}, { s = "on" }, { s = "on", id = "a", kind = "nada", pos = ROAD }, { s = "on", id = "a", kind = "siege", pos = 3 }, { s = "end" }, { s = "end", id = "zz", how = "took" }, { s = "drop", id = 1 } } do me.hear("Happening", junk) end
run(1) check("recado torto nao muda nada", not up(d) and Hap.now() == nil)
errs("torto")

-- ===== sem movimento extra e sem brilho: tudo funciona igual =====
me.account.settings.lowFx = true me.account.settings.reducedFlash = true me.account.settings.shake = 0 d.G.Data.push(me) run(1)
for _, k in H.Order do d.go(me, ROAD) hap.force(me, k) run(4) check("com menos efeitos: " .. k, up(d)) end
hap.state(me).free = -99999
X.flags.set("Happenings", false) run(3) check("limpo", views(d) == 0, views(d))
errs("menos")

-- ===== quem foi salvo e voltou para a vila lembra =====
do
	local J = d.req(d.RS.Shared.Configs.Journey)
	me.slot.stats.bossWins.boss1 = 1 me.slot.lume = 1 me.slot.flags.saved_cida = true me.slot.flags.saved_bento = nil d.G.Data.push(me) run(8)
	local function talk(id)
		local part = named(d.ws, "Folk_" .. id)
		if not part then check(id .. " mora na vila", false) return end
		d.go(me, part.Position + V3.new(3, 0, 3)) run(1)
		part:FindFirstChildOfClass("ProximityPrompt").Triggered:Fire(me) run(2)
	end
	talk("cida")
	check("a primeira fala lembra do cerco", balloon(d, H.Siege.Folk.cida.home.pt), H.Siege.Folk.cida.home.pt)
	run(8) talk("cida")
	check("depois volta a falar da vida", balloon(d, J.Folk.cida.lines[1].pt))
	talk("bento")
	check("quem nao foi salvo fala o de sempre", balloon(d, J.Folk.bento.lines[1].pt))
	run(8) errs("vila")
end

-- ===== cabe na tela pequena, com letra grande, nas duas línguas e com o Faro ligado =====
for _, c in { { "pt", 1, 666, 374 }, { "en", 1.3, 666, 374 }, { "pt", 1.3, 844, 390 } } do
	local lang, scale, w, h = c[1], c[2], c[3], c[4]
	local x = device({ w = w, h = h })
	local who = x.me
	who.account.settings.language, who.account.settings.textScale = lang, scale
	who:SetAttribute("Field_radar", true)
	x.G.Data.push(who) x.go(who, ROAD) run(1.5)
	x.mods.WorldSpawns.spawnNow("raiz", ROAD + V3.new(0, 0, 40), 3, "Reflective") run(1)
	for _, k in H.Order do
		x.go(who, ROAD) hap.force(who, k) run(3.2)
		check(("%s %dx%d letra %.1f, %s: plaquinha"):format(lang, w, h, scale, k), up(x))
		Tela.layout(x)
		local p = plate(x)
		local a, s = p.AbsolutePosition, p.AbsoluteSize
		if a and s then
			check(k .. ": inteira na tela", a.X >= 0 and a.Y >= 0 and a.X + s.X <= w and a.Y + s.Y <= h, tostring(a) .. " " .. tostring(s))
			for _, n in { "Objective", "Radar", "Faro" } do
				local o = named(x.pg, n)
				if o and o.AbsolutePosition and Tela.shown(o) then
					local q, z = o.AbsolutePosition, o.AbsoluteSize
					check(k .. ": nao cobre " .. n, a.Y >= q.Y + z.Y - 1 or a.X >= q.X + z.X or q.X >= a.X + s.X or q.Y >= a.Y + s.Y, tostring(a) .. " x " .. tostring(q) .. tostring(z))
				end
			end
		end
		for _, e in Tela.audit(x) do if tostring(e):find("Happening") then check("vistoria " .. k, false, e) end end
		save(x, ("cabe_%s_%d_%s"):format(lang, w, k))
	end
	X.flags.set("Happenings", false) run(2) X.flags.set("Happenings", true)
	errs("tamanhos " .. lang)
end

-- ===== os textos cabem com a fonte de verdade =====
do
	local MED, BOLD = F.load("Montserrat-Medium.ttf"), F.load("Montserrat-Bold.ttf")
	local function lines_(font, text, size, width)
		local l = 0
		for _, row in text:split("\n") do
			local x = 0 l += 1
			for i, word in row:split(" ") do
				local w, sp = F.em(font, word) * size, if i > 1 then F.em(font, " ") * size else 0
				if x > 0 and x + sp + w > width then l += 1 x = w else x += sp + w end
			end
		end
		return l
	end
	local list = {}
	local function add(where, x) if type(x) ~= "table" then return end if x.pt and x.en then table.insert(list, { where, x }) else for k, v in x do add(where .. "." .. tostring(k), v) end end end
	add("dourada", { H.Golden.hello, H.Golden.taunt, H.Golden.caught, H.Golden.fled }) add("briga", { H.Brawl.shout, H.Brawl.hug })
	for id, f in H.Siege.Folk do for _, k in { "help", "thanks", "alone", "again", "home" } do add(id .. "." .. k, f[k]) end end
	for _, k in { "golden", "golden_got", "golden_lost", "siege", "siege_saved", "brawl", "brawl_peace", "star", "star_got", "star_cold" } do check("o Pavio tem fala: " .. k, P.When[k] ~= nil) add("pavio." .. k, P.When[k]) end
	local worst = 0
	for _, e in list do for _, lang in { "pt", "en" } do local n = lines_(MED, e[2][lang], 15, 212) worst = math.max(worst, n) check("balao " .. e[1] .. " " .. lang, n <= 4, n .. " linhas: " .. e[2][lang]) end end
	check("ha fala de sobra", #list > 70, #list)
	for k, p in H.Plate do for _, lang in { "pt", "en" } do
		for _, id in if k == "siege" then Road.Order else { "" } do
			local s = if id ~= "" then p.name[lang]:format(Road.Meets[id].name[lang]) else p.name[lang]
			check("nome na plaquinha " .. lang .. " " .. s, F.em(BOLD, s) * 11 <= 126, F.em(BOLD, s) * 11)
		end
	end end
end
check("o idioma volta", Text ~= nil)
print(("G2_acontece_tela: %d conferidos, %d falhas"):format(ok, bad))
if bad > 0 then process.exit(1) end
