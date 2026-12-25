--!nocheck
-- Revisão R4: cenas que faltavam no D_cenas (mapa, conversa, votação, dado, filme, listas cheias e vazias). Quem fotografa é o R4_foto.
local V3 = require("@lune/roblox").Vector3.new
local list = {}
local function cena(name, o, fn) table.insert(list, { name = name, run = function(A)
	local d = A.new({ intro = o.intro, players = { o.pl or { level = 6, deck = { "brasinha", "bolha", "zunido" }, past = "cacador" }, table.unpack(o.others or {}) } })
	local me = d.me
	d.near = function(id) for _, p in d.CS:GetTagged("NpcSpot") do if p:GetAttribute("NpcId") == id then d.go(me, p.Position + V3(4, 2, 0)) A.wait(0.6) return p end end end
	d.talk = function(id) local p = d.near(id) d.trigger(p:FindFirstChildOfClass("ProximityPrompt")) A.wait(3.2) end
	if o.s then o.s(me.slot, me, d) end
	d.G.Data.push(me)
	A.wait(o.t or 3)
	for _, c in d.mods.WorldSpawns.creatures() do c.aggro = false end
	if fn then fn(A, d, me) end
	return d
end }) end
local novo = { level = 1, deck = { "brasinha" }, past = "cacador" }
local function pronto(cid) return function(s) s.contracts[cid] = { state = "ready", clues = { ["1"] = true, ["2"] = true, ["3"] = true } } end end
cena("hud_novo", { pl = novo })
cena("hud_zona", { pl = novo }, function(A, d, me) d.go(me, V3(-60, 3, 90)) A.wait(1.8) end)
cena("hud_pista", { s = function(s) s.contracts.lagoa = { state = "active", clues = { ["1"] = true } } s.gold = 12640 s.seals = 128 end }, function(A, d, me) d.go(me, V3(-20, 3, 40)) A.wait(4.5) end)
cena("hud_espera", { pl = { level = 3, deck = { "brasinha" }, past = "cacador" }, s = function(s) for _, c in { "lagoa", "vento", "ruina" } do s.contracts[c] = { state = "done", clues = {}, ending = "talk", doneAt = os.time(), lateShown = true } end end })
cena("hud_fim", { pl = { level = 20, deck = { "brasinha" }, past = "cacador" }, s = function(s) s.stats.bossWins = { boss1 = 3, boss2 = 1, boss3 = 1 } s.gold = 99999 for _, c in { "lagoa", "vento", "ruina" } do s.contracts[c] = { state = "done", clues = {}, ending = "talk", doneAt = os.time(), lateShown = true } end end })
cena("aviso", { pl = novo }, function(A, d, me) me.hear("TrainerNotice", { key = "calmed" }) me.hear("TrainerNotice", { key = "pouchsaved", extra = { Fire = 12, Water = 3, Lightning = 9, Wind = 4, Earth = 11 } }) me.hear("PartyNotice", { key = "expired", name = "MariaClara2015xx" }) A.wait(0.6) end)
cena("convite", {}, function(A, d, me) me.hear("PartyInvited", { from = "MariaClara2015xx", userId = 7, seconds = 60 }) A.wait(0.6) end)
cena("narrador", { pl = novo }, function(A, d, me) me.hear("Narrator", { text = "Pegadas molhadas, leves no calcanhar. Você conhece esse passo: é de quem não quer espantar o peixe.", title = "Pista 1/3  ·  achada por MariaClara2015xx" }) A.wait(1) end)
cena("conversa", { pl = novo }, function(A, d) d.talk("mara") end)
cena("decide", { s = pronto("lagoa") }, function(A, d) d.talk("mara") end)
cena("decide_brasa", { s = pronto("ruina") }, function(A, d) d.talk("brasa") end)
cena("voto", { s = pronto("lagoa"), others = { { level = 6 } } }, function(A, d, me)
	me.hear("StoryVoteState", { contract = "lagoa", title = "O Eco da Lagoa", options = { { id = "end_fight", label = "Enfrentar o Eco\nMara fica abalada, mas a lagoa fica segura.", n = 1 }, { id = "end_capture", label = "Capturar com um Selo\nExige um Selo e a lagoa fica sem seu espírito.", n = 0 }, { id = "end_talk", label = "Conversar e libertar  ·  d20: 12 ou mais\nNinguém ganha ouro. Mas Mara nunca esquece.", n = 1 } }, left = 11, total = 4, mine = nil, voted = 2 })
	A.wait(0.8)
end)
cena("dado", {}, function(A, d, me) me.hear("D20Roll", { roll = 15, need = 12, ok = true, who = nil }) A.wait(2.6) end)
cena("presente", {}, function(A, d, me) me.hear("CardGift", { species = "chispa", sync = 82, from = "O Eco da Lagoa" }) A.wait(6) end)
cena("filme", { intro = true, pl = { level = 1, deck = { "brasinha" }, tutorialDone = false }, t = 4 })
cena("filme2", { intro = true, pl = { level = 1, deck = { "brasinha" }, tutorialDone = false }, t = 11.5 })
cena("filme3", { intro = true, pl = { level = 1, deck = { "brasinha" }, tutorialDone = false }, t = 14.6 })
cena("creditos", { intro = true, t = 4 }, function(A, d) A.tap(d, "^Créditos") A.wait(0.6) end)
local function menu(name, tab, o, depois) cena(name, o, function(A, d, me) d.mod.HubController.openTab(tab) A.wait(0.8) if depois then depois(A, d, me) A.wait(0.8) end end) end
menu("talento", "trainer", { s = function(s) s.trainer.talentRolls = { "mao_amiga", "marcar_alvo", "corrente" } end })
menu("mestre", "trainer", { pl = { level = 20, deck = { "brasinha" }, past = "ferreiro" }, s = function(s, pl) s.name = "MariaClara2015xx" s.gold = 1234567 s.seals = 1250 s.trainer.talents = { "mao_amiga", "marcar_alvo", "corrente", "inspirar", "sincronia", "faisca", "muralha", "rodizio", "banquete", "calma" } s.look = { title = "colecionador" } pl.account.cosmetics = { colecionador = true } for k in { trainer = 1, album = 1, meals = 1, elites = 1, domain = 1, fusion = 1, focus = 1, relics = 1, daily = 1, learn = 1 } do s.novelty[k] = true end end })
menu("itens_vazio", "trainer", { pl = { level = 6, deck = { "brasinha" }, past = "ferreiro" } }, function(A, d) A.tap(d, "^Itens") end)
menu("banca_pobre", "shop", { pl = novo, s = function(s) s.gold = 10 end })
menu("album_cheio", "album", { s = function(s) for id in { brasinha = 1, fagulha = 1, forjao = 1, chispa = 1, gotinha = 1, maresia = 1, bolha = 1, anzol = 1, zunido = 1, pedraio = 1, pilha = 1, rajada = 1, pluma = 1, ventania = 1, cascalho = 1, raiz = 1, geodo = 1 } do s.album.seen[id] = true s.album.captured[id] = 1 end end })
menu("album_nada", "album", { pl = { level = 2, deck = { "brasinha" }, past = "cacador" } }, function(A, d) A.tap(d, "^%?%?%?") end)
menu("grupo_so", "party", {})
menu("cartas_novo", "cards", { pl = novo })
menu("dia_novo", "daily", { pl = { level = 6, deck = { "brasinha" }, past = "cacador" } }, function(A, d, me) me.hear("DailyInfo", { bossId = "boss3", boss = { pt = "Ventania Coroada", en = "High Stormcrown" }, species = "ventania", level = 14, rule = { id = "x", name = { pt = "Casca Dura", en = "Hard Shell" }, desc = { pt = "Ele começa com um escudo de 25% da vida.", en = "It starts with a shield worth 25% of its health." } }, claimed = false, best = nil, size = 4, board = {}, prize = { gold = 300, seals = 3 }, endsIn = 400 }) end)
return list
