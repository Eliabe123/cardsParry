--!nocheck
-- Obra D: as cenas que viram foto e passam pela conferência de tamanho e texto.
-- s(slot, pl) ajusta o save antes de a tela abrir; tab/page = onde o Menu abre; depois = o que tocar; ts = tamanho da letra; en = inglês
local K2 = require("@lune/roblox").Vector2.new
local V3 = require("@lune/roblox").Vector3.new
local BANCA, LONGE = { 24, 3, -8 }, { 0, 3, -60 }
local function hub(o)
	return function(A)
		-- o jogo de mentira não tem raiz: sem isto a chama de pixel se apaga sozinha na foto
		A.X.K.onNew(function(x)
			local under = x.IsDescendantOf
			rawset(x, "IsDescendantOf", function(_, a) if type(a) == "table" and rawget(a, "GetService") then return true end return under(x, a) end)
		end)
		local d = A.new({ players = { o.pl or { level = 8, deck = { "brasinha", "bolha", "zunido" }, past = "cacador" }, table.unpack(o.others or {}) }, w = o.w, h = o.h, more = function(G, D) if o.more then o.more(A, G, D) end end })
		local me = d.me
		if o.s then o.s(me.slot, me, d) end
		if o.ts then me.account.settings.textScale = o.ts end
		if o.en then me.account.settings.language = "en" end
		d.G.Data.push(me)
		if o.at then d.go(me, V3(table.unpack(o.at))) end
		if o.hora then d.RS:SetAttribute("Clock", o.hora) end
		A.wait(3)
		d.mod.HubController.openTab(o.tab)
		A.wait(0.4)
		if o.page then A.tap(d, o.page) A.wait(0.3) end
		if o.depois then o.depois(A, d) end
		A.wait(1.2)
		return d
	end
end
local function rico(s)
	s.gold = 640
	s.materials = { Fire = 5, Water = 2, Lightning = 7, Wind = 0, Earth = 12 }
	s.pouch = { Fire = 2, Wind = 1 }
	s.trainer.talents = { "banquete", "laco_forte" }
	s.trainer.relics = { "brasa" }
	for _, id in { "brasa", "perola", "apito" } do s.flags["relic_" .. id] = true end
	s.trainer.relicUse = { brasa = 15, perola = 6 }
	for _, id in { "brasinha", "bolha", "zunido", "fagulha", "gotinha", "pedraio", "pluma", "maresia" } do s.album.seen[id] = true s.album.captured[id] = 2 end
	s.album.seen.geodo = true
	s.album.weakness.brasinha = true
	s.look = { title = "colecionador" }
end
local function dono(s, pl) rico(s) pl.account.cosmetics = { colecionador = true, manto = true, dourada = true, danca = true } s.look.frame = "dourada" for _, c in s.cards do if c.species == "brasinha" then c.sync = 100 elseif c.species == "bolha" then c.shiny = true end end end
-- abertura e título: o aparelho começa do zero, como quem acabou de entrar
local function abre(o)
	return function(A)
		local d = A.new({ intro = true, players = { o.pl or { level = 8, deck = { "brasinha", "bolha", "zunido" }, past = "cacador" } }, w = o.w, h = o.h })
		if o.s then o.s(d.me.slot, d.me, d) end
		if o.ts then d.me.account.settings.textScale = o.ts end
		if o.en then d.me.account.settings.language = "en" end
		A.wait(o.t or 4)
		if o.depois then o.depois(A, d) end
		A.wait(1.2)
		return d
	end
end
local function varias(s, pl)
	rico(s)
	s.name = "Ventania"
	s.stats.bossWins = { boss1 = 1 }
	s.friendship = { mara = { points = 3, claimed = 1, lastTalk = 0 } }
	pl.account.slots.slot2 = { id = "slot2", name = "MariaClara2015xx", trainer = { level = 14, past = "ferreiro", appearance = { body = 1, hair = 2, outfit = 3, skin = 3, hairColor = 4 } }, stats = { bossWins = { boss1 = 1, boss2 = 1 } }, cards = { x = { species = "geodo", shiny = true } }, vanguard = "x", tutorialDone = true }
end
-- a roda do grupo com n pessoas: a 1ª é quem joga, a 3ª está em luta
local function roda(n)
	return function(A, d)
		local nomes, m = { "robo", "MariaClara2015xx", "Theo", "Bia" }, {}
		for i = 1, n do m[i] = { name = nomes[i], userId = d.all[i].UserId, leader = i == 1, level = 4 + i * 2, inBattle = i == 3 } end
		d.me.hear("PartyState", { members = m, leader = m[1].userId })
	end
end
local novo = { level = 1, deck = { "brasinha" }, tutorialDone = false }
local list = {
	-- no mapa: o objetivo com o pedido mais comprido (a altura do texto, que o Roblox mede, vem escrita aqui)
	{ name = "mapa_pedido", run = function(A)
		local d = A.new({ players = { { level = 5, deck = { "brasinha" }, past = "cacador" } } })
		d.me.slot.tutorialDone = true for _, c in { "lagoa", "vento", "ruina" } do d.me.slot.contracts[c] = { state = "done", clues = {}, ending = "talk" } end d.me.slot.stats.bossWins = { boss1 = 1 }
		d.me.slot.friendship.mara = { points = 4, claimed = 1, lastTalk = 0, quest = { n = 0 } }
		d.G.Data.push(d.me)
		A.wait(26)
		for _, l in d.pg:FindFirstChild("WorldHud"):GetDescendants() do if l.ClassName == "TextLabel" and l.Text:find("Chá") then l.TextBounds = K2(152, 30) end end
		A.wait(2)
		return d
	end },
	{ name = "titulo", run = abre({ s = varias }) },
	{ name = "titulo_en", run = abre({ s = varias, en = true, ts = 1.3 }) },
	{ name = "aventuras", run = abre({ s = varias, depois = function(A, d) A.tap(d, "^JOGAR") end }) },
	{ name = "aventuras_ts", run = abre({ s = varias, ts = 1.3, en = true, depois = function(A, d) A.tap(d, "^PLAY") end }) },
	{ name = "visual", run = abre({ s = varias, depois = function(A, d) A.tap(d, "^Visual") end }) },
	{ name = "aula", run = abre({ pl = novo, t = 5, depois = function(A, d) A.tap(d, "^Pular") A.wait(1) end }) },
	{ name = "criacao", run = abre({ pl = novo, t = 5, depois = function(A, d) A.tap(d, "^Pular") A.wait(1) A.tap(d, "^Já sei") A.wait(5) end }) },
	{ name = "criacao_ts", run = abre({ pl = novo, t = 5, en = true, ts = 1.3, depois = function(A, d) A.tap(d, "^Skip") A.wait(1) A.tap(d, "^I know") A.wait(5) end }) },
	{ name = "passado", run = abre({ pl = novo, t = 5, depois = function(A, d) A.tap(d, "^Pular") A.wait(1) A.tap(d, "^Já sei") A.wait(5) A.tap(d, "^Pronto") A.wait(1) end }) },
	{ name = "passado_ts", run = abre({ pl = novo, t = 5, ts = 1.3, depois = function(A, d) A.tap(d, "^Pular") A.wait(1) A.tap(d, "^Já sei") A.wait(5) A.tap(d, "^Pronto") A.wait(1) end }) },
	{ name = "camp", run = hub({ tab = "camp", s = rico }) },
	{ name = "camp_novato", run = hub({ tab = "camp", pl = { level = 1, deck = { "brasinha" }, past = "cacador" } }) },
	{ name = "camp_risco", run = hub({ tab = "camp", s = function(s) rico(s) s.pouchRisk = true end }) },
	{ name = "cozinha", run = hub({ tab = "camp", page = "^Cozinha", s = rico }) },
	{ name = "cozinha_ts", run = hub({ tab = "camp", page = "^Cozinha", s = rico, ts = 1.3 }) },
	{ name = "dia", run = hub({ tab = "daily", s = rico }) },
	{ name = "dia_ts", run = hub({ tab = "daily", s = rico, ts = 1.3 }) },
	{ name = "dia_en", run = hub({ tab = "daily", s = rico, en = true }) },
	{ name = "cards", run = hub({ tab = "cards", s = dono }) },
	{ name = "carta", run = hub({ tab = "cards", s = dono, depois = function(A, d) A.tap(d, "^Brasinha") end }) },
	{ name = "carta_ts", run = hub({ tab = "cards", s = dono, ts = 1.3, depois = function(A, d) A.tap(d, "^Bolha") end }) },
	{ name = "focus", run = hub({ tab = "cards", s = dono, depois = function(A, d) A.tap(d, "^Brasinha") A.wait(0.3) A.tap(d, "^Focus") end }) },
	{ name = "focus_ts", run = hub({ tab = "cards", s = dono, ts = 1.3, en = true, depois = function(A, d) A.tap(d, "^Bubb") A.wait(0.3) A.tap(d, "^Focus") end }) },
	{ name = "treinador", run = hub({ tab = "trainer", s = rico }) },
	{ name = "itens", run = hub({ tab = "trainer", page = "^Itens", s = rico }) },
	{ name = "estilo", run = hub({ tab = "trainer", page = "^Visual", s = dono }) },
	{ name = "estilo_ts", run = hub({ tab = "trainer", page = "^Visual", s = dono, ts = 1.3 }) },
	{ name = "banca", run = hub({ tab = "shop", s = rico }) },
	{ name = "album", run = hub({ tab = "album", s = rico }) },
	{ name = "especie", run = hub({ tab = "album", s = rico, depois = function(A, d) A.tap(d, "^Brasinha") end }) },
	{ name = "especie_ts", run = hub({ tab = "album", s = rico, ts = 1.3, en = true, depois = function(A, d) A.tap(d, "^Geode") end }) },
	{ name = "elites", run = hub({ tab = "album", page = "^Elites", s = rico }) },
	{ name = "elites_ts", run = hub({ tab = "album", page = "^Elites", s = rico, ts = 1.3 }) },
	{ name = "metas", run = hub({ tab = "album", page = "^Metas", s = rico }) },
	{ name = "grupo", run = hub({ tab = "party", s = rico, others = { { level = 5 }, { level = 12 } } }) },
	{ name = "opcoes", run = hub({ tab = "options", s = rico }) },
	{ name = "opcoes_ts", run = hub({ tab = "options", s = rico, ts = 1.3 }) },
}
local function desce(y) return function(A, d) for _, x in d.pg.Hub:GetDescendants() do if x.ClassName == "ScrollingFrame" then x.CanvasPosition = K2(0, y) end end end end
local function muitas(s, pl) dono(s, pl) local i = 0 for _, id in { "brasinha", "gotinha", "fagulha", "pluma", "maresia", "zunido", "pedraio", "geodo", "raiz" } do for n = 1, 4 do i += 1 s.cards["x" .. i] = { uuid = "x" .. i, species = id, sync = 50 + (i * 7) % 51, affinity = 0, fusion = 0, shiny = i % 11 == 0, origin = "teste", relic = if i == 5 then "brasa" else nil } end end end
-- loja de Robux ligada, com as chances na forma em que o ShopService manda
local function loja(y: number, en: boolean?)
	return hub({ tab = "shop", s = rico, en = en, depois = function(A, d)
		local r = { base = { 0.046, 0.05016, 0.054, 0.0582, 0.0621, 0.066 }, double = { 0.084, 0.0906, 0.0969, 0.1029, 0.1086, 0.114 } }
		local info = { items = { { key = "loot2x", id = 5, name = { pt = "Saque 2x", en = "2x Loot" }, desc = { pt = "Dobra a chance do prêmio raro das vitórias. O Banquete do Caçador faz o mesmo de graça, 1 hora por dia; os dois não somam.", en = "Doubles the rare prize chance on victories. The Hunter's Feast does the same for free, 1 hour a day; they don't stack." }, owned = false } }, rates = { { tier = "elite", kind = "card", base = { 0.08, 0.088, 0.096, 0.104, 0.112, 0.12 }, double = { 0.16, 0.176, 0.192, 0.208, 0.224, 0.24 } }, { tier = "elite", kind = "relic", base = r.base, double = r.double }, { tier = "elite", kind = "none", base = { 0.874, 0.86184, 0.85, 0.8378, 0.8259, 0.814 }, double = { 0.756, 0.7334, 0.7111, 0.6891, 0.6674, 0.646 } } } }
		A.on("ShopOpen", function(pl) pl.hear("ShopInfo", info) end)
		A.X.flags.set("Shop", true) A.wait(0.8) desce(y)(A, d)
	end })
end

for _, c in {
	-- onde a pessoa está muda a tela: perto da banca, longe da fogueira
	{ name = "banca_perto", run = hub({ tab = "shop", s = rico, at = BANCA }) },
	{ name = "banca_noite", run = hub({ tab = "shop", s = rico, at = { 60, 3, 0 }, hora = 20 }) },
	{ name = "banca_vendido", run = hub({ tab = "shop", s = rico, at = BANCA, depois = function(A, d) A.tap(d, "^40$") end }) },
	{ name = "banca_ts", run = hub({ tab = "shop", s = rico, at = BANCA, ts = 1.3 }) },
	{ name = "banca_longe_ts", run = hub({ tab = "shop", s = rico, ts = 1.3 }) },
	{ name = "camp_longe", run = hub({ tab = "camp", s = rico, at = LONGE }) },
	{ name = "camp_ts", run = hub({ tab = "camp", s = rico, ts = 1.3 }) },
	{ name = "cozinha_longe", run = hub({ tab = "camp", page = "^Cozinha", s = rico, at = LONGE }) },
	{ name = "dia_longe", run = hub({ tab = "daily", s = rico, at = LONGE }) },
	{ name = "carta_longe", run = hub({ tab = "cards", s = dono, at = LONGE, depois = function(A, d) A.tap(d, "^Bolha") end }) },
	{ name = "focus_longe", run = hub({ tab = "cards", s = dono, at = LONGE, depois = function(A, d) A.tap(d, "^Brasinha") A.wait(0.3) A.tap(d, "^Focus") end }) },
	{ name = "loja_robux", run = loja(1010) },
	{ name = "loja_chances", run = loja(1230, true) },
	{ name = "colecao", run = hub({ tab = "cards", s = muitas }) },
	{ name = "carta_baixo", run = hub({ tab = "cards", s = muitas, depois = function(A, d) A.tap(d, "^Bolha") A.wait(0.3) desce(190)(A, d) end }) },
	{ name = "estilo_meio", run = hub({ tab = "trainer", page = "^Visual", s = dono, depois = desce(100) }) },
	{ name = "estilo_baixo", run = hub({ tab = "trainer", page = "^Visual", s = dono, depois = desce(330) }) },
	{ name = "opcoes_baixo", run = hub({ tab = "options", s = rico, depois = desce(430) }) },
	{ name = "cozinha_baixo", run = hub({ tab = "camp", page = "^Cozinha", s = function(s) rico(s) s.campfire.oils = { Fire = 2 } s.campfire.feastUntil = os.time() + 1500 s.campfire.meal = { id = "roast", untilTime = os.time() + 700 } end, depois = desce(80) }) },
	{ name = "especie_baixo", run = hub({ tab = "album", s = rico, depois = function(A, d) A.tap(d, "^Brasinha") A.wait(0.3) desce(120)(A, d) end }) },
	{ name = "grupo_cheio", run = hub({ tab = "party", s = rico, others = { { level = 5 }, { level = 12 } }, depois = function(A, d) d.me.hear("PartyState", { members = { { name = "robo", userId = d.lp.UserId, leader = true, level = 8 }, { name = "MariaClara2015xx", userId = 5, level = 12, inBattle = true }, { name = "Theo", userId = 6, level = 3 } }, leader = d.lp.UserId }) d.me.hear("PartyInvited", { from = "MariaClara2015xx", userId = 7, seconds = 60 }) end }) },
	{ name = "grupo_2", run = hub({ tab = "party", s = rico, others = { { level = 5 }, { level = 12 } }, depois = roda(2) }) },
	{ name = "grupo_3", run = hub({ tab = "party", s = rico, others = { { level = 5 }, { level = 12 } }, depois = roda(3) }) },
	{ name = "grupo_4", run = hub({ tab = "party", s = rico, others = { { level = 5 }, { level = 12 }, { level = 20 }, { level = 2 } }, depois = roda(4) }) },
	{ name = "grupo_4b", run = hub({ tab = "party", s = rico, ts = 1.3, en = true, others = { { level = 5 }, { level = 12 }, { level = 20 }, { level = 2 } }, depois = roda(4) }) },
	{ name = "grupo_convite", run = hub({ tab = "party", s = rico, others = { { level = 5 }, { level = 12 } }, depois = function(A, d) d.me.hear("PartyInvited", { from = "MariaClara2015xx", userId = 7, seconds = 60 }) end }) },
	{ name = "alto", run = hub({ tab = "cards", s = muitas, w = 844, h = 390 }) },
	{ name = "pequeno", run = hub({ tab = "camp", page = "^Cozinha", s = rico, w = 568, h = 320 }) },
	{ name = "tablet", run = hub({ tab = "album", s = rico, w = 1024, h = 768 }) },
} do table.insert(list, c) end
return list
