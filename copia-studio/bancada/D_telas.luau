--!nocheck
-- Obra D: as telas funcionando de ponta a ponta, com toques de verdade e um servidor que às vezes não responde. uso: lune run D_telas [parte do nome]
local process = require("@lune/process")
local A = require("./D_apoio")
local only = process.args[1]
local pass, fail = 0, 0
local T = {}
local function test(name, fn) table.insert(T, { name = name, fn = fn }) end
local function ok(v, msg) if not v then error(msg, 2) end end
local function eq(a, b, msg) if a ~= b then error(msg .. " (veio " .. tostring(a) .. ", esperado " .. tostring(b) .. ")", 2) end end
-- pedidos que chegaram com este nome
local function sent(n) local r = {} for _, c in A.calls do if c.n == n then table.insert(r, c.d) end end return r end
local function texts(d, gui) local t = {} for _, g in d.pg:GetChildren() do if g.Name == gui then for _, x in g:GetDescendants() do if x.Text and x.Text ~= "" and x.ClassName ~= "UIStroke" then
	local v, q = true, x while q and q ~= g do if q.Visible == false or q.Name == "Leaving" then v = false end q = q.Parent end
	if v then table.insert(t, x.Text) end
end end end end return table.concat(t, "\n") end
local function has(d, gui, pat, msg) if not texts(d, gui):find(pat) then error((msg or "não apareceu") .. ": " .. pat .. "\n--- na tela:\n" .. texts(d, gui), 2) end end
local function hasnt(d, gui, pat, msg) if texts(d, gui):find(pat) then error((msg or "apareceu") .. ": " .. pat, 2) end end
local function hub(o) o = o or {} local d = A.new(o) if o.s then o.s(d.me.slot, d.me) d.G.Data.push(d.me) end A.wait(2) return d end
local function rail(d) local r = {} for _, b in d.buttons(function(b) return b.Name:sub(1, 4) == "Tab_" end) do table.insert(r, b) end return r end
local function tab(d, id) for _, b in rail(d) do if b.Name == "Tab_" .. id then return b end end return nil end
local function badge(b) local x = b and b:FindFirstChild("Badge") return x ~= nil and x.Visible ~= false end
local function box(d) for _, g in d.pg:GetChildren() do for _, x in g:GetDescendants() do if x.ClassName == "TextBox" then return x end end end return nil end

test("novato vê só o que já descobriu", function()
	local d = hub({ players = { { level = 1, deck = { "brasinha" }, past = "cacador" } } })
	d.mod.HubController.toggle(true) A.wait(0.5)
	eq(#rail(d), 5, "abas no nível 1")
	ok(not tab(d, "trainer") and not tab(d, "album"), "Treinador e Álbum escondidos")
	-- pedido de aba escondida cai na primeira, sem erro
	d.mod.HubController.openTab("album") A.wait(0.3)
	has(d, "Hub", "Descansar", "caiu na Fogueira")
	hasnt(d, "Hub", "Cozinha", "cozinha antes da hora")
end)
test("descoberta: aviso na tela, NOVO! no botão, na aba e na página, e some depois de vista", function()
	local d = hub({ players = { { level = 2, deck = { "brasinha" }, past = "cacador" } }, s = function(s) s.novelty = { trainer = true, album = true } end })
	hasnt(d, "Toasts", "ABRIU", "aviso no começo")
	d.me.slot.trainer.level = 3 d.G.Data.push(d.me) A.wait(1)
	has(d, "Toasts", "ABRIU NO MENU: Cozinha da fogueira, Elites", "aviso")
	has(d, "Hub", "NOVO!", "botão Menu")
	A.tap(d, "^Menu") A.wait(0.4)
	ok(badge(tab(d, "camp")), "aba Fogueira com NOVO!")
	ok(badge(tab(d, "album")), "aba Álbum com NOVO!")
	eq(#sent("MarkSeen"), 0, "ainda não olhou")
	A.tap(d, "^Cozinha") A.wait(0.5)
	eq(#sent("MarkSeen"), 1, "olhou uma vez") eq(sent("MarkSeen")[1].key, "meals", "a cozinha")
	ok(not badge(tab(d, "camp")), "aba sem NOVO!")
	has(d, "Hub", "NOVO!", "continua marcado enquanto olha")
	A.tap(d, "^Descanso") A.wait(0.3) A.tap(d, "^Cozinha") A.wait(0.3)
	eq(#sent("MarkSeen"), 1, "não repete o pedido")
	A.tap(d, "^X$") A.wait(0.3)
	eq(#sent("HubClosed"), 1, "avisa que fechou")
end)
test("descoberta durante a luta espera a volta ao mapa", function()
	local d = hub({ players = { { level = 1, deck = { "brasinha" }, past = "cacador" } } })
	d.lp:SetAttribute("InBattle", "x") A.wait(0.1)
	d.me.slot.trainer.level = 2 d.G.Data.push(d.me) A.wait(1)
	hasnt(d, "Toasts", "ABRIU", "no meio da luta")
	d.lp:SetAttribute("InBattle", nil) A.wait(2)
	has(d, "Toasts", "ABRIU NO MENU: Treinador", "depois da luta")
end)
test("pedido sem resposta solta o botão em 4 s", function()
	local d = hub()
	A.mute.Cook = true
	d.mod.HubController.openTab("meals") A.wait(0.4)
	A.tap(d, "^Servir") A.wait(0.3)
	ok(not d.findBtn("^Servir"), "segura o botão")
	A.wait(4.2)
	ok(d.findBtn("^Servir"), "soltou")
	has(d, "Toasts", "demorou", "explica")
	A.mute.Cook = nil
	A.tap(d, "^Servir") A.wait(0.6)
	has(d, "Hub", "Valendo! Faltam", "Banquete valendo com o tempo")
	eq(#sent("Cook"), 2, "um pedido por toque")
end)
test("óleo na hora, relíquia aprendida na carta", function()
	local d = hub({ s = function(s) s.materials = { Fire = 4 } s.flags.relic_brasa = true s.trainer.relicUse = { brasa = 15 } end })
	d.mod.HubController.openTab("meals") A.wait(0.4)
	local oil for _, b in d.buttons() do if b.Name == "Oil_Fire" then oil = b end end
	d.click(oil) A.wait(0.6)
	has(d, "Hub", "mais 3 lutas", "óleo na Mira") eq(d.me.slot.materials.Fire, 1, "gastou 3")
	for _, b in d.buttons() do ok(b.Name ~= "Oil_Fire", "sem material não dá para tocar") end
	d.mod.HubController.openTab("cards") A.wait(0.3)
	A.tap(d, "^Brasinha") A.wait(0.3)
	has(d, "Hub", "PASSIVA APRENDIDA", "seção") A.tap(d, "^Usar") A.wait(0.6)
	eq(#sent("SetRelicPassive"), 1, "pedido") A.tap(d, "^Tirar$") A.wait(0.5)
	eq(sent("SetRelicPassive")[2].relic, false, "tira de volta")
end)
test("código de presente", function()
	local d = hub()
	d.mod.HubController.openTab("options") A.wait(0.4)
	local b = box(d) b.Text = " eco1 " A.tap(d, "^Usar") A.wait(0.5)
	eq(sent("RedeemCode")[1].code, "eco1", "sem espaço") has(d, "Hub", "não existe", "código errado")
	box(d).Text = "ECO" A.tap(d, "^Usar") A.wait(0.5)
	has(d, "Hub", "Você ganhou: 5 Selos", "código certo") eq(box(d).Text, "", "campo limpo")
end)
test("digitar não perde o teclado quando chegam dados", function()
	local d = hub()
	d.mod.HubController.openTab("options") A.wait(0.4)
	local b = box(d) b:CaptureFocus() b.Text = "EC"
	d.G.Data.push(d.me) A.wait(0.8)
	ok(b.Parent ~= nil, "o campo continua o mesmo") b.Text = "ECO" b:ReleaseFocus() A.wait(0.8)
	eq(box(d).Text, "ECO", "o texto fica depois do desenho novo")
end)
test("opções: uma escolha por toque e letra maior em todas as telas", function()
	local d = hub()
	d.mod.HubController.openTab("options") A.wait(0.4)
	A.tap(d, "^Pouco") A.wait(0.5) eq(d.me.account.settings.shake, 0.5, "tremor")
	A.tap(d, "^Maior") A.wait(0.6) eq(d.me.account.settings.textScale, 1.3, "letra")
	local bad = A.Tela.audit(d, { Hub = true }) ok(#bad == 0, "defeito com letra maior: " .. table.concat(bad, "; "))
	A.tap(d, "^English") A.wait(0.6) has(d, "Hub", "Text size", "idioma na hora")
end)
test("grupo: convite, resposta, tirar alguém e formato antigo", function()
	local d = hub({ players = { { level = 8, deck = { "brasinha" }, past = "cacador" }, { level = 5 } } })
	A.on("PartyInvite", function() end)
	d.mod.HubController.openTab("party") A.wait(0.4)
	local row for _, b in d.buttons() do if b.Name == "Go" and b.Parent and texts(d, "Hub"):find("robo2") then row = b end end
	d.click(row) A.wait(0.3)
	has(d, "Hub", "Enviando%.%.%.", "esperando") A.wait(4.2) hasnt(d, "Hub", "Enviando", "não espera para sempre")
	d.me.hear("PartyNotice", { key = "sent", name = "robo2" }) A.wait(0.4) has(d, "Toasts", "Convite enviado para robo2", "resposta")
	d.me.hear("PartyState", { members = { { name = d.lp.DisplayName, userId = d.lp.UserId, leader = true, level = 8 }, { name = "Bia", userId = 77, leader = false, level = 6, inBattle = true } }, leader = d.lp.UserId }) A.wait(0.4)
	has(d, "Hub", "SEU GRUPO 2/4") has(d, "Hub", "em luta")
	A.tap(d, "^Tirar$") A.wait(0.2) eq(#sent("PartyRemove"), 0, "pergunta antes") A.tap(d, "^Tirar mesmo") A.wait(0.5)
	eq(sent("PartyRemove")[1].userId, 77, "tira a pessoa certa")
	-- formato antigo, sem número de conta
	d.me.hear("PartyState", { members = { { name = d.lp.DisplayName, leader = false }, { name = "Caio", leader = true } } }) A.wait(0.4)
	has(d, "Hub", "Caio") ok(not d.findBtn("^Tirar"), "quem não lidera não tira")
	d.me.hear("PartyNotice", { key = "joined", name = "Caio" }) A.wait(0.4) has(d, "Toasts", "Você entrou no grupo de Caio")
	d.me.hear("PartyState", { members = {} }) A.wait(0.3) hasnt(d, "Hub", "SEU GRUPO")
end)
test("convite recebido: na tela, depois na aba, e some quando vence", function()
	local d = hub()
	d.me.hear("PartyInvited", { from = "Lia", userId = 9, seconds = 60 }) A.wait(0.5)
	has(d, "Hub", "Lia chamou você") A.wait(21) hasnt(d, "Hub", "Lia chamou você", "a plaquinha sai da frente")
	d.mod.HubController.openTab("party") A.wait(0.4) has(d, "Hub", "Lia chamou você", "espera na aba Grupo")
	A.wait(40) hasnt(d, "Hub", "Lia chamou você", "venceu")
	d.me.hear("PartyInvited", { from = "Lia", userId = 9, seconds = 60 }) A.wait(0.4) A.tap(d, "^Aceitar") A.wait(0.3)
	hasnt(d, "Hub", "Lia chamou você")
end)
test("chamar chegando perto", function()
	local d = hub({ players = { { level = 8, deck = { "brasinha" }, past = "cacador" }, { level = 5 } } })
	A.on("PartyInvite", function() end)
	local other = d.all[2]
	local function prompt() return d.root(other):FindFirstChild("CallFriend") end
	A.wait(1) ok(prompt(), "a plaquinha existe") ok(prompt().Enabled, "ligada")
	eq(prompt():GetAttribute("Pt"), "Chamar", "verbo")
	d.go(d.all[1], d.root(other).CFrame.Position) A.wait(0.5) ok(d.trigger(prompt()), "dá para usar de perto") A.wait(0.3)
	eq(sent("PartyInvite")[1].userId, other.UserId, "chama a pessoa certa") eq(prompt().Enabled, false, "não repete")
	A.wait(31) eq(prompt().Enabled, true, "volta depois")
	other:SetAttribute("PartyId", 3) A.wait(0.7) eq(prompt().Enabled, false, "já tem grupo")
	other:SetAttribute("PartyId", nil) d.lp:SetAttribute("InBattle", "x") A.wait(0.7) eq(prompt().Enabled, false, "em luta")
end)
test("Memória do Dia: regra, placar, trancada e servidor mudo", function()
	local d = hub()
	d.mod.HubController.openTab("daily") A.wait(0.8)
	has(d, "Hub", "REGRA DE HOJE") has(d, "Hub", "Sua marca: 9 turnos") has(d, "Hub", "Muda em 5 h") has(d, "Hub", "1%. Lia")
	A.mute.DailyStart = true A.tap(d, "^Lutar") A.wait(0.3) has(d, "Hub", "Abrindo") A.wait(4.2) ok(d.findBtn("^Lutar"), "tenta de novo")
	d = hub() A.mute.DailyStart = true
	d.mod.HubController.openTab("daily") A.wait(0.5) has(d, "Hub", "Buscando") A.wait(4.5)
	has(d, "Hub", "não respondeu") A.mute.DailyStart = nil A.tap(d, "^Tentar") A.wait(0.8) has(d, "Hub", "REGRA DE HOJE", "voltou")
	-- formato antigo do servidor
	d = hub({}) A.daily = { boss = { pt = "Forjão", en = "Forgehorn" }, species = "forjao", level = 8, claimed = true, best = { turns = 7 }, board = {} }
	d.mod.HubController.openTab("daily") A.wait(0.8) A.daily = nil has(d, "Hub", "Sua marca: 7 turnos") has(d, "Hub", "Ninguém venceu ainda")
end)
test("álbum: fraqueza e ritmo só depois de descobertos; rastrear e largar", function()
	local d = hub({ s = function(s) s.album.seen.pluma = true end })
	d.mod.HubController.openTab("album") A.wait(0.4)
	A.tap(d, "^Pluma") A.wait(0.3) has(d, "Hub", "FRAQUEZA: %?%?%?") has(d, "Hub", "RITMO DOS GOLPES: %?%?%?") has(d, "Hub", "Campina Clara", "onde achar")
	A.tap(d, "^Rastrear") A.wait(0.6) eq(d.me.slot.album.tracked, "pluma", "segue") A.tap(d, "^Parar") A.wait(0.6) eq(d.me.slot.album.tracked, nil, "larga")
	d.me.slot.album.weakness.pluma = true d.me.slot.album.captured.pluma = 1 d.G.Data.push(d.me) A.wait(0.5)
	hasnt(d, "Hub", "%?%?%?", "descoberto") has(d, "Hub", "Leva 25%% a mais")
end)
test("título, moldura e gesto", function()
	local d = hub({ s = function(s, pl) pl.account.cosmetics = { colecionador = true, dourada = true } end })
	d.mod.HubController.openTab("trainer") A.wait(0.3) A.tap(d, "^Visual") A.wait(0.4)
	A.tap(d, "^Usar") A.wait(0.6) eq(d.me.slot.look.title, "colecionador", "título") has(d, "Hub", "Em uso")
	A.tap(d, "^Usar") A.wait(0.6) eq(d.me.slot.look.frame, "dourada", "moldura") ok(d.req(d.top.Lib.CardFace).myFrame ~= nil, "as cartas já nascem com ela")
	A.tap(d, "^Fazer") A.wait(0.4) eq(sent("Emote")[1].id, "aceno", "gesto") ok(not d.lp:GetAttribute("MenuOpen"), "fecha para todos verem")
end)
test("abertura: pular o filme não pula a aula", function()
	local d = A.new({ intro = true, players = { { level = 1, deck = { "brasinha" }, tutorialDone = false } } })
	local began = 0 A.on("TutorialStart", function(pl, x) if x == true then began += 1 pl:SetAttribute("InBattle", "t") W1 = pl end end)
	A.wait(5) A.tap(d, "^Pular") A.wait(1.2) has(d, "Intro", "Já sabe lutar") eq(#sent("TutorialStart"), 0, "nada decidido ainda")
	A.tap(d, "^Aprender") A.wait(2) eq(began, 1, "aula começou") eq(d.lp:GetAttribute("Cinema"), nil, "cortina saiu")
	d.me.slot.tutorialDone = true d.me:SetAttribute("InBattle", nil) d.G.Data.push(d.me) d.me.hear("TutorialDone", { won = true }) A.wait(3)
	has(d, "Intro", "Quem é você", "criação depois da aula")
end)
test("aula que não abre não prende ninguém", function()
	local d = A.new({ intro = true, players = { { level = 1, deck = { "brasinha" }, tutorialDone = false } } })
	A.on("TutorialStart", function() end)
	A.wait(5) A.tap(d, "^Pular") A.wait(1.2) A.tap(d, "^Aprender") A.wait(10)
	eq(d.lp:GetAttribute("Cinema"), nil, "no mapa") has(d, "Intro", "Quem é você", "segue o jogo")
end)
test("criação: nome curto, nome recusado, nome certo e servidor mudo", function()
	local function chega() local d = A.new({ intro = true, players = { { level = 1, deck = { "brasinha" }, tutorialDone = false } } }) A.wait(5) A.tap(d, "^Pular") A.wait(1.2) A.tap(d, "^Já sei") A.wait(5) has(d, "Intro", "Quem é você") return d end
	local d = chega()
	box(d).Text = "a" A.tap(d, "^Pronto") A.wait(0.3) has(d, "Intro", "Use de 2 a 16") eq(#sent("SetName"), 0, "nem pergunta ao servidor")
	box(d).Text = "feioso" A.tap(d, "^Pronto") A.wait(0.5) has(d, "Intro", "não pode") ok(d.findBtn("^Pronto"), "tenta de novo")
	box(d).Text = "  Ana  Clara " A.tap(d, "^Pronto") A.wait(0.8) eq(d.me.slot.name, "Ana Clara", "nome") has(d, "Intro", "Quem você era")
	A.tap(d, "^Pescador") A.wait(0.8) eq(d.me.slot.trainer.past, "pescador", "passado") eq(d.lp:GetAttribute("Dialog"), nil, "livre")
	d = chega() A.mute.SetName = true box(d).Text = "Beto" A.tap(d, "^Pronto") A.wait(4.6) has(d, "Intro", "Quem você era", "segue sem o nome") has(d, "Toasts", "O nome não foi agora")
end)
local function titulo(o)
	local d = A.new({ intro = true, players = { { level = 8, deck = { "brasinha", "bolha" }, past = "cacador" } } })
	d.me.slot.name = "Ventania"
	if o then o(d) end
	A.wait(5) return d
end
test("aventuras: continuar entra mesmo com o servidor mudo", function()
	local d = titulo() A.mute.RequestSelectSlot = true
	A.tap(d, "^JOGAR") A.wait(0.4) has(d, "Intro", "Ventania") has(d, "Intro", "Nova aventura") has(d, "Intro", "Chefes 0/3")
	A.tap(d, "^Continuar") A.wait(4) eq(d.lp:GetAttribute("Cinema"), nil, "entrou") eq(d.ws:FindFirstChild("TitleScene"), nil, "cena desfeita")
end)
test("aventuras: nova, com o servidor mudo avisa e deixa tentar de novo; depois cria e oferece a aula", function()
	local d = titulo()
	A.mute.RequestSelectSlot = true
	A.tap(d, "^JOGAR") A.wait(0.4) A.tap(d, "^Começar") A.wait(0.5) has(d, "Intro", "Abrindo") A.wait(4)
	has(d, "Intro", "Não deu para trocar") A.mute.RequestSelectSlot = nil
	A.tap(d, "^Começar") A.wait(1.2) has(d, "Intro", "Já sabe lutar", "aventura nova oferece a aula")
	eq(sent("RequestSelectSlot")[2].create, true, "pede para criar") eq(d.me.account.lastSlot, sent("RequestSelectSlot")[2].id, "save trocado")
	A.tap(d, "^Já sei") A.wait(5) has(d, "Intro", "Quem é você")
end)
test("trocar de aventura no meio do jogo", function()
	local d = hub()
	d.mod.HubController.openTab("options") A.wait(0.4) A.tap(d, "^Ir$") A.wait(1.5)
	eq(d.lp:GetAttribute("Cinema"), true, "título") eq(d.lp:GetAttribute("MenuOpen"), nil, "Menu fechado") has(d, "Intro", "Qual aventura")
	eq(d.RS:GetAttribute("Clock"), 21.3, "noite só nesta tela")
	A.tap(d, "^Voltar") A.wait(0.4) A.tap(d, "^JOGAR") A.wait(0.4)
	A.tap(d, "^Continuar") A.wait(4) eq(d.lp:GetAttribute("Cinema"), nil, "voltou ao mapa") ok(d.RS:GetAttribute("Clock") ~= 21.3, "relógio devolvido")
	eq(d.cam.CameraType.Name, "Custom", "câmera da pessoa")
end)
test("luta que puxa a pessoa no título tira o título da frente; sem passado, a pergunta vem depois", function()
	local d = A.new({ intro = true, players = { { level = 8, deck = { "brasinha" } } } })
	d.me.slot.trainer.past = "" d.G.Data.push(d.me)
	A.wait(5) has(d, "Intro", "JOGAR") eq(d.lp:GetAttribute("Cinema"), true, "título")
	d.lp:SetAttribute("InBattle", "x") A.wait(0.5)
	eq(d.lp:GetAttribute("Cinema"), nil, "saiu da frente") eq(d.ws:FindFirstChild("TitleScene"), nil, "cena desfeita") hasnt(d, "Intro", "JOGAR")
	A.wait(3) hasnt(d, "Intro", "Quem é você", "no meio da luta")
	d.lp:SetAttribute("InBattle", nil) A.wait(2) has(d, "Intro", "Quem é você", "depois da luta")
	-- outra luta no meio da criação: a página espera escondida, e a resposta do nome não abre nada por cima
	box(d).Text = "Beto" A.tap(d, "^Pronto") d.lp:SetAttribute("InBattle", "y") A.wait(1)
	hasnt(d, "Intro", "Quem", "escondida na luta") d.lp:SetAttribute("InBattle", nil) A.wait(0.5) has(d, "Intro", "Quem você era", "voltou")
	A.tap(d, "^Pescador") A.wait(0.8) eq(d.me.slot.trainer.past, "pescador", "passado")
end)
test("visual: toques seguidos mudam o desenho na hora e viram um pedido só", function()
	local d = hub()
	d.mod.HubController.openTab("trainer") A.wait(0.3) A.tap(d, "^Visual") A.wait(0.4)
	local was = d.me.slot.trainer.appearance.hair or 1
	local real = d.G.handlers.SetAppearance ok(real, "o servidor atende o visual") A.on("SetAppearance", real)
	for _ = 1, 2 do
		local nx for _, b in d.buttons() do if b.Text == "▶" and not nx then nx = b end end
		ok(nx, "seta") d.click(nx) A.wait(0.1)
	end
	eq(#sent("SetAppearance"), 0, "ainda juntando") A.wait(0.8)
	eq(#sent("SetAppearance"), 1, "um pedido") ok(d.me.slot.trainer.appearance.hair ~= was, "gravou")
	A.wait(3) eq(#A.K.errors, 0, "sem erro")
end)
test("descanso avisa o que se perde", function()
	local d = hub({ s = function(s) s.stats.streak = 4 end })
	d.mod.HubController.openTab("camp") A.wait(0.4) has(d, "Hub", "Sequência de 4 recomeça", "aviso antes do toque")
	d.me.slot.stats.streak = 1 d.G.Data.push(d.me) A.wait(0.4) hasnt(d, "Hub", "recomeça", "sem Sequência, sem aviso")
end)
test("todas as abas e páginas, nas duas línguas e com a letra maior: nada cortado, nada pequeno, nada embaixo do Roblox", function()
	local bad = {}
	for _, lang in { "pt", "en" } do for _, scale in { 1, 1.3 } do
		local d = hub({ s = function(s, pl) pl.account.settings.language = lang pl.account.settings.textScale = scale s.materials = { Fire = 4, Water = 2 } s.flags.relic_brasa = true for _, id in { "pluma", "pedraio", "geodo", "tocaia", "maresia", "anzol" } do s.album.seen[id] = true end end })
		d.mod.HubController.toggle(true) A.wait(0.4)
		local function look(where) for _, x in A.Tela.audit(d, { Hub = true }) do table.insert(bad, lang .. " " .. scale .. " " .. where .. ": " .. x) end end
		for _, b in rail(d) do
			local id = b.Name:sub(5)
			d.mod.HubController.openTab(id) A.wait(0.4) look(id)
			local pages = {} for _, q in d.buttons(function(q) return q.Name:sub(1, 5) == "Page_" end) do table.insert(pages, q.Name) end
			for _, n in pages do for _, q in d.buttons(function(q) return q.Name == n end) do d.click(q) A.wait(0.3) look(id .. "/" .. n) break end end
		end
	end end
	ok(#bad == 0, #bad .. " defeitos:\n" .. table.concat(bad, "\n", 1, math.min(#bad, 25)))
end)
test("conversa que chega com o Menu aberto fecha o Menu", function()
	local d = hub() d.mod.HubController.openTab("cards") A.wait(0.3) eq(d.lp:GetAttribute("MenuOpen"), true, "aberto")
	d.lp:SetAttribute("Dialog", true) A.wait(0.4) eq(d.lp:GetAttribute("MenuOpen"), nil, "fechou")
	d.lp:SetAttribute("Dialog", nil) A.wait(0.4) ok(d.findBtn("^Menu"), "botão Menu de volta")
end)
test("refazer a aula pela fogueira", function()
	local d = hub() A.on("TutorialStart", function(pl) pl:SetAttribute("InBattle", "t") end)
	d.mod.HubController.openTab("camp") A.wait(0.4) A.tap(d, "^Refazer") A.wait(0.5)
	eq(sent("TutorialStart")[1].again, true, "pedido") ok(not d.lp:GetAttribute("MenuOpen"), "Menu fecha sozinho")
end)
test("loja de Robux: passes e chances que o servidor manda, só com a chave ligada", function()
	local d = hub()
	local info = { items = { { key = "loot2x", id = 5, name = { pt = "Saque 2x", en = "2x Loot" }, desc = { pt = "Dobra a chance do prêmio raro.", en = "x" }, owned = false }, { key = "vip", id = 6, name = { pt = "VIP", en = "VIP" }, desc = { pt = "Só visual.", en = "x" }, owned = true } },
		rates = { { tier = "mob", kind = "card", base = { 0.03, 0.033, 0.036, 0.039, 0.042, 0.045 }, double = { 0.06, 0.066, 0.072, 0.078, 0.084, 0.09 } } } }
	local flags = A.X.flags
	A.on("ShopOpen", function(pl) pl.hear("ShopInfo", info) end) A.on("ShopBuy", function() end)
	d.mod.HubController.openTab("shop") A.wait(0.5) eq(#sent("ShopOpen"), 0, "desligada: nem pergunta")
	flags.set("Shop", true) A.wait(0.6)
	has(d, "Hub", "PEÇA A UM ADULTO") has(d, "Hub", "Saque 2x") has(d, "Hub", "C 3,3%%") has(d, "Hub", "SS 9%%", "chance dobrada em número")
	A.tap(d, "^Ver$") A.wait(0.3) eq(sent("ShopBuy")[1].key, "loot2x", "o servidor abre a janela")
	flags.set("Shop", false) A.wait(0.4) hasnt(d, "Hub", "ROBUX", "some na hora")
end)
test("banca sem a chave da loja", function()
	local d = hub() d.mod.HubController.openTab("shop") A.wait(0.4) hasnt(d, "Hub", "ROBUX", "escondida") has(d, "Hub", "Dona Brasa", "a banca de ouro fica")
end)

for _, t in T do
	if only and not t.name:find(only, 1, true) then continue end
	A.daily = nil
	local s, e = pcall(t.fn)
	local errs = if s then nil else tostring(e)
	if s then for _, x in A.K.errors do errs = tostring(x.err) .. "\n" .. tostring(x.tb) break end end
	if errs then fail += 1 print("FALHOU " .. t.name .. ": " .. errs) else pass += 1 end
end
print(("telas: %d ok, %d falhas"):format(pass, fail))
