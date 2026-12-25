--!strict
-- Regras das telas (Logic/MenuRules), avisos (Lib/Notices) e visual: o que aparece, o que é novo, quanto falta e em que língua.
local RS = game:GetService("ReplicatedStorage")
local Logic, Configs = RS.Shared.Logic, RS.Shared.Configs
local B = require(Configs.BalanceConfig)
local Cards = require(Configs.Cards)
local Cosmetics = require(Configs.Cosmetics)
local Looks = require(Configs.Looks)
local Text = require(Configs.Text)
local Unlocks = require(Logic.Unlocks)
local Menu = require(Logic.MenuRules)
local Schema = require(Logic.PlayerSchema)
local Lib = (game:GetService("StarterPlayer") :: any).StarterPlayerScripts.Lib
local Notices = require(Lib.Notices) :: any
local T: { [string]: () -> () } = {}
local function eq(a: any, b: any, msg: string) if a ~= b then error(msg .. " (veio " .. tostring(a) .. ", esperado " .. tostring(b) .. ")", 2) end end
local function all(_: string): boolean return true end
local function without(...: string): (string) -> boolean local off = { ... } return function(k) return table.find(off, k) == nil end end
local function slot(level: number): any
	local s: any = Schema.newSlot("slot1", "Ana", 0)
	s.trainer.level = level
	return s
end

T.menu_abre_aos_poucos = function()
	eq(table.concat(Menu.tabs(slot(1), all), ","), "camp,cards,shop,party,options", "nível 1")
	eq(table.concat(Menu.tabs(slot(2), all), ","), "camp,cards,trainer,shop,album,party,options", "nível 2")
	for k in Menu.Home do if not Unlocks.Items[k] then error(k .. " mora no Menu e não é uma descoberta") end end
	-- descoberta que não é do Menu (golpe novo da luta) não pode derrubar o Menu nem acender o NOVO!
	table.insert(Unlocks.Order, "so_da_luta")
	Unlocks.Items.so_da_luta = { name = { pt = "X", en = "X" }, tip = { pt = "X", en = "X" } }
	local ok, news = pcall(Menu.news, slot(9), all)
	local fresh = Menu.opened({}, slot(9), all)
	table.remove(Unlocks.Order)
	Unlocks.Items.so_da_luta = nil :: any
	eq(ok, true, "descoberta sem lugar no Menu")
	eq(table.find(news, "so_da_luta"), nil, "sem NOVO! no Menu")
	eq(table.find(fresh, "so_da_luta") ~= nil, true, "mas ganha o aviso")
	for k, h in Menu.Home do
		local ok = false
		for _, t in Menu.Tabs do if t.id == h.tab then ok = true end end
		if not ok then error(k .. " aponta para aba que não existe") end
	end
end
T.chave_desligada_esconde_a_aba_e_a_novidade = function()
	eq(table.find(Menu.tabs(slot(9), without("Album")), "album"), nil, "Álbum desligado")
	eq(table.find(Menu.tabs(slot(9), without("Party")), "party"), nil, "Grupo desligado")
	local news = Menu.news(slot(9), without("Album", "DailyMemory"))
	eq(table.find(news, "album"), nil, "novidade de aba desligada")
	eq(table.find(news, "elites"), nil, "Elites moram no Álbum")
	eq(table.find(news, "daily"), nil, "Memória do Dia desligada")
	-- Cartas e Opções nunca somem: sem elas a pessoa fica sem saída
	local none = Menu.tabs(slot(9), function() return false end)
	eq(table.concat(none, ","), "cards,options", "tudo desligado")
	eq(Menu.settle(none, "camp"), "cards", "aba pedida que não existe")
	eq(Menu.settle(none, "options"), "options", "aba pedida que existe")
end
T.novidade_some_depois_de_vista = function()
	local s = slot(3)
	eq(table.concat(Menu.news(s, all), ","), "trainer,album,meals,elites", "tudo que abriu no nível 3")
	eq(table.concat(Menu.news(s, all, { trainer = true, meals = true }), ","), "album,elites", "vistas nesta sessão")
	s.novelty.album = true
	eq(table.concat(Menu.news(s, all, { trainer = true, meals = true }), ","), "elites", "vista em outra sessão")
end
T.aviso_so_do_que_acabou_de_abrir = function()
	local fresh, now = Menu.opened(nil, slot(5), all)
	eq(#fresh, 0, "o primeiro retrato não avisa nada")
	fresh, now = Menu.opened(now, slot(5), all)
	eq(#fresh, 0, "nada mudou")
	fresh = Menu.opened(now, slot(6), all)
	eq(table.concat(fresh, ","), "relics,daily", "nível 6")
end
T.relogio_do_banquete_e_da_comida = function()
	eq(Menu.clock(30, "pt"), "menos de 1 min", "segundos")
	eq(Menu.clock(30, "en"), "under 1 min", "segundos em inglês")
	eq(Menu.clock(12 * 60, "pt"), "12 min", "minutos")
	eq(Menu.clock(5 * 3600 + 720, "pt"), "5 h 12 min", "horas")
	eq(Menu.clock(7200, "pt"), "2 h", "hora cheia")
	local now = 20000 * 86400 + 3600
	local s = slot(5)
	eq((Menu.feast(s, now)), "ready", "nunca serviu")
	s.campfire.feastDay, s.campfire.feastUntil = now // 86400, now + 600
	local st, left = Menu.feast(s, now)
	eq(st, "on", "valendo") eq(left, 600, "quanto falta")
	st, left = Menu.feast(s, now + 700)
	eq(st, "used", "já foi hoje") eq(left, 86400 - 3600 - 700, "até o próximo dia")
	eq((Menu.feast(s, now + 86400)), "ready", "no dia seguinte")
	-- virou o dia com o Banquete ainda valendo: primeiro acaba o de agora
	s.campfire.feastDay, s.campfire.feastUntil = 20000, 20001 * 86400 + 100
	eq((Menu.feast(s, 20001 * 86400 + 50)), "on", "atravessa a meia-noite")
	eq(Menu.mealLeft(s, now), 0, "sem comida")
	s.campfire.meal = { id = "stew", untilTime = now + 90 }
	eq(Menu.mealLeft(s, now), 90, "comida valendo")
end
T.metas_do_album = function()
	local s = slot(5)
	local g = Menu.goals(s)
	eq(#g, #(B.Album.Goals :: any), "todas as metas")
	eq(g[1].done, false, "nada registrado")
	local n = 0
	for _, id in Cards.Order do if n < g[1].n then n += 1 s.album.captured[id] = 1 end end
	g = Menu.goals(s)
	eq(g[1].done, true, "primeira meta") eq(g[1].paid, false, "ainda não paga") eq(g[2].have, g[1].n, "progresso da segunda")
	s.album.goals[tostring(g[1].n)] = true
	eq(Menu.goals(s)[1].paid, true, "paga")
	for _, x in g do if not x.seals and not (x.cosmetic and Cosmetics.Items[x.cosmetic]) then error("meta de " .. x.n .. " sem prêmio que exista") end end
	eq(g[#g].n, #Cards.Order, "a última meta é o Álbum inteiro")
end
T.toda_especie_do_mapa_tem_lugar = function()
	for _, id in Cards.Order do
		if Cards.Species[id].source == "map" and #Menu.places(id) == 0 then error(id .. " é do mapa e não aparece em área nenhuma") end
	end
end
T.passiva_aprendida_e_quem_carrega = function()
	local s = slot(8)
	local n, done = Menu.learn(s, "brasa")
	eq(n, 0, "sem uso") eq(done, false, "sem uso")
	s.trainer.relicUse.brasa = B.Relics.LearnWins + 5
	n, done = Menu.learn(s, "brasa")
	eq(n, B.Relics.LearnWins, "não passa do total") eq(done, true, "aprendida")
	s.cards.a = { uuid = "a", species = "brasinha", relic = "brasa" }
	s.cards.b = { uuid = "b", species = "bolha", relic = "trevo" }
	s.deck = { "a" }
	eq(Menu.carrying(s) >= 1, true, "carta do deck que carrega")
end
T.tres_aventuras_e_a_de_agora = function()
	local acc: any = { slots = { slot2 = { name = "Bia", level = 3 } }, lastSlot = "slot2" }
	local list = Menu.adventures(acc)
	eq(#list, 3, "sempre três vagas") eq(list[1].info, nil, "vaga livre") eq((list[2].info :: any).name, "Bia", "no lugar dela")
	eq(Menu.current(acc), "slot2", "última usada")
	acc.slotId = "slot1"
	eq(Menu.current(acc), "slot1", "a que está valendo manda")
	eq(#Menu.adventures(nil), 3, "save ainda não chegou")
	eq(Menu.adventures({ slots = { antiga = { name = "X" } } })[1].id, "antiga", "vaga com nome antigo não some")
end
T.nome_da_aventura = function()
	eq(Menu.name("  Ana   Clara "), "Ana Clara", "espaços")
	eq(utf8.len(Menu.name("ãéíõúãéíõúãéíõúãéíõú")), 16, "16 letras, e acento conta como uma")
	eq(Menu.name("   "), "", "só espaço")
	eq(Menu.name("\n\tAna"), "Ana", "quebra de linha")
end
T.avisos_nas_duas_linguas = function()
	-- todas as chaves combinadas com o servidor (contrato, seção 4)
	local keys = { "far", "rested", "calmed", "locked", "poor", "cooked", "owned", "bought", "upgraded", "maxweapon", "notalent", "talent", "pending", "swapping", "baddeck", "focus", "badfocus", "fused", "released", "nocopy", "fusemax", "indeck", "unique",
		"feast", "feastused", "oilmade", "nomat", "relicset", "relicfull", "relicnot", "pouchsaved", "pouchlost", "tracked", "untracked", "goal", "dailylocked", "titleset", "referral" }
	local s = slot(5)
	local was = Text.lang
	local ok, why = pcall(function()
		for _, k in keys do
			Text.lang = "pt"
			local pt = Notices.trainer(k, if k == "goal" then 10 elseif k == "pouchsaved" then { Fire = 3, Water = 0 } else nil, s)
			Text.lang = "en"
			local en = Notices.trainer(k, nil, s)
			if not pt or not en then error("sem texto: " .. k) end
			if pt.text == en.text then error("sem tradução: " .. k) end
			if pt.text:find("%%") or en.text:find("%%") then error("sobrou marca de número: " .. k) end
		end
		for _, k in { "sent", "busy", "hasParty", "notLeader", "full", "removed", "declined", "joined", "left", "expired", "off", "welcome" } do
			local n = Notices.party(k, "Zé 100%s")
			if not n then error("sem texto de grupo: " .. k) end
		end
		eq(Notices.party("sent", "Zé 100%").text, "Invite sent to Zé 100%.", "nome com sinal de porcento")
		eq(Notices.party("sent", nil) ~= nil, true, "sem nome")
		eq(Notices.trainer("inventada", nil, s), nil, "chave que não existe")
		Text.lang = "pt"
		eq(Notices.trainer("pouchsaved", { Fire = 3, Water = 0 }, s).text, "Bolsa guardada: 3 Fogo.", "bolsa")
		eq(Notices.trainer("cooked", "stew", s).text:find(tostring(B.Economy.MealMinutes)) ~= nil, true, "minutos da comida")
		table.insert(s.trainer.talents, "banquete")
		eq(Notices.trainer("cooked", "stew", s).text:find(tostring(B.Economy.MealMinutes * 2)) ~= nil, true, "Talento dobra a comida")
		local text, good = Notices.code({ ok = true, seals = 5, cosmetic = "pioneiro" })
		eq(good, true, "código bom") eq(text, "Funcionou! Você ganhou: 5 Selos e Pioneiro.", "o que veio")
		for _, k in { "none", "used", "late", "off" } do eq(select(2, Notices.code({ ok = false, why = k })), false, "código " .. k) end
		eq((Notices.code({ ok = false })), (Notices.code({ ok = false, why = "none" })), "sem motivo")
	end)
	Text.lang = was
	if not ok then error(why) end
end
T.maiusculas_com_acento = function()
	eq(Text.upper("Bênção da Floração"), "BÊNÇÃO DA FLORAÇÃO", "com acento")
	eq(Text.upper("já é 9 × 3"), "JÁ É 9 × 3", "número e sinal não mudam")
	eq(Text.upper(""), "", "vazio")
end
T.roupa_do_album_so_para_quem_ganhou = function()
	local dona = { cosmetics = { manto = true } }
	eq(Looks.max("outfit", nil), Looks.Max.outfit, "sem conta")
	eq(Looks.max("outfit", dona), Looks.Max.outfit + 1, "com o manto")
	eq(Looks.max("hair", dona), Looks.Max.hair, "o resto não muda")
	eq(Looks.clean("outfit", 6), nil, "pedido forjado sem conta")
	eq(Looks.clean("outfit", 6, { cosmetics = {} }), nil, "pedido forjado")
	eq(Looks.clean("outfit", 6, dona), 6, "dona do manto")
	eq((Cosmetics.Items.manto :: any).outfit, Looks.Max.outfit + 1, "o número bate com o visual")
end
return T
