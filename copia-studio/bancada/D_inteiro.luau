--!nocheck
-- Obra D contra o SERVIDOR INTEIRO de verdade: a pessoa toca nas telas e quem responde é o Main com todos os plugins (servidor.luau).
-- Precisa dos serviços da obra C (SlotService): roda depois de juntar os ramos, ou com SIM=<pasta já junta>. uso: lune run D_inteiro [nome]
local fs = require("@lune/fs")
local process = require("@lune/process")
local root = process.env.SIM or ".."
if not fs.isFile(root .. "/ServerScriptService/Server/Plugins/SlotService.luau") then print("D_inteiro: pulado, falta a obra C nesta pasta") return end
local A = require("./D_apoio")
local M = require("./servidor")
local V3 = require("@lune/roblox").Vector3
local CF = require("@lune/roblox").CFrame
local only = process.args[1]
local pass, fail, uid = 0, 0, 7000
local function ok(v, msg) if not v then error(msg, 2) end end
local function eq(a, b, msg) if a ~= b then error(msg .. " (veio " .. tostring(a) .. ", esperado " .. tostring(b) .. ")", 2) end end

-- um aparelho de verdade ligado a um servidor de verdade; os dois relógios andam juntos, de 0,1 em 0,1 s
local function world(o)
	o = o or {}
	local s = M.server("R" .. uid, {}) s.start() M.runFor(2)
	local Data = s.Registry().DataService
	uid += 1
	local d = A.new({ intro = true, players = { { level = 1, deck = { "brasinha" }, tutorialDone = false } } })
	-- o servidor de mentira sai da conversa
	local hear = d.me.hear
	d.me.hear = function() end
	d.me.UserId, d.me.DisplayName = uid, "Nina"
	rawset(d.ws, "GetServerTimeNow", function() return 1766600000 + M.clock end) -- a mesma hora do servidor simulado
	table.clear(d.G.handlers)
	local x = { s = s, d = d, Data = Data, sent = {}, got = {} }
	local pl = s.join(uid, { name = "Nina", pos = V3.new(0, 3, 12) })
	x.pl = pl
	setmetatable(d.G.handlers, { __index = function(_, n) return function(_, data) table.insert(x.sent, { n = n, d = data }) s.fire(pl, n, data) end end })
	pl.hear = function(n, data) table.insert(x.got, { n = n, d = data }) hear(n, data) end
	local seen, last = {}, nil
	function x.wait(secs)
		for _ = 1, math.max(1, math.round(secs / 0.1)) do
			M.runFor(0.1)
			A.W.run(function() return false end, 0.1)
			-- atributos que o servidor grava chegam ao aparelho
			local at = rawget(pl, "__a")
			for k, v in at do if d.me.attrs[k] ~= v then d.me:SetAttribute(k, v) end seen[k] = true end
			for k in seen do if at[k] == nil and d.me.attrs[k] ~= nil then d.me:SetAttribute(k, nil) seen[k] = nil end end
			-- posição: quem mexeu por último manda
			local sr, cr = pl.Character:FindFirstChild("HumanoidRootPart"), d.root(d.me)
			if last and (sr.Position - last).Magnitude > 0.01 then cr.CFrame = CF.new(sr.Position) else sr.Position = cr.CFrame.Position end
			last = sr.Position
		end
	end
	function x.slot() return Data.slot(pl) end
	function x.tap(p) return A.tap(d, p) end
	function x.text(gui) local t = {} for _, g in d.pg:GetChildren() do if g.Name == gui then for _, q in g:GetDescendants() do if q.Text and q.Text ~= "" then
		local v, a = true, q while a and a ~= g do if a.Visible == false or a.Name == "Leaving" then v = false end a = a.Parent end
		if v then table.insert(t, q.Text) end
	end end end end return table.concat(t, "\n") end
	function x.has(gui, p) if not x.text(gui):find(p) then error("não apareceu: " .. p .. "\n--- na tela:\n" .. x.text(gui), 2) end end
	function x.box() for _, g in d.pg:GetChildren() do for _, q in g:GetDescendants() do if q.ClassName == "TextBox" then return q end end end return nil end
	function x.fire() d.go(d.me, d.WorldCfg.Fires.village.pos + V3.new(4, 3, 0)) x.wait(0.2) end
	function x.create(name)
		x.wait(8) x.tap("^Pular") x.wait(1.5) x.tap("^Já sei") x.wait(5) x.has("Intro", "Quem é você")
		x.box().Text = name x.tap("^Pronto") x.wait(1.5)
	end
	return x
end
local T = {}
local function test(n, f) table.insert(T, { n, f }) end

test("conta nova: filme, criação, passado e save", function()
	local x = world()
	x.create("Ana Clara")
	eq(x.slot().name, "Ana Clara", "nome no save") ok(x.slot().tutorialDone, "a aula ficou marcada")
	x.has("Intro", "Quem você era") x.tap("^Ferreiro") x.wait(1.5)
	ok(x.slot().trainer.past ~= "", "passado no save") eq(x.d.lp:GetAttribute("Dialog"), nil, "livre no mapa") eq(x.d.lp:GetAttribute("Cinema"), nil, "sem cortina")
	x.d.mod.HubController.toggle(true) x.wait(0.6) x.has("Hub", "Descansar")
end)
test("nome recusado pelo filtro e espera de um minuto não prendem", function()
	local x = world()
	x.create("Feioso") x.has("Intro", "não pode") ok(x.slot().name ~= "Feioso", "não gravou")
	x.box().Text = "Beto" x.tap("^Pronto") x.wait(1.5)
	x.has("Intro", "Quem você era", "ninguém fica um minuto parado nesta tela") x.has("Toasts", "daqui a 1 minuto")
	x.tap("^Caçador") x.wait(63) eq(x.slot().name, "Beto", "entrou sozinho um minuto depois") x.has("Toasts", "agora você é Beto")
end)
test("pular o filme e pedir a aula: a luta de verdade abre e a cortina sai", function()
	local x = world()
	x.wait(8) x.tap("^Pular") x.wait(1.5) x.tap("^Aprender") x.wait(3)
	ok(x.pl:GetAttribute("InBattle") ~= nil, "a aula começou no servidor") eq(x.d.lp:GetAttribute("Cinema"), nil, "sem cortina na frente")
	ok(not x.slot().tutorialDone, "ainda não terminou")
end)
test("menu cresce com o nível e o NOVO! some no save", function()
	local x = world() x.create("Ana") x.tap("^Caçador") x.wait(1)
	x.slot().trainer.level = 6 x.Data.push(x.pl) x.wait(2)
	x.has("Toasts", "ABRIU NO MENU")
	x.fire() x.d.mod.HubController.openTab("meals") x.wait(1)
	eq(x.slot().novelty.meals, true, "cozinha vista no save")
	x.tap("^Servir") x.wait(1) x.has("Hub", "Valendo!") ok((x.slot().campfire.feastUntil or 0) > 0, "Banquete no save")
	x.d.mod.HubController.openTab("daily") x.wait(1.5) x.has("Hub", "REGRA DE HOJE") x.has("Hub", "Muda em")
	eq(x.slot().novelty.daily, true, "Memória do Dia vista")
end)
test("óleo, rastro, código, visual e gesto", function()
	local x = world() x.create("Ana") x.tap("^Caçador") x.wait(1)
	local s = x.slot()
	s.trainer.level = 6 s.materials.Fire = 4 s.album.seen.pluma = true x.Data.giveCosmetic(x.pl, "colecionador") x.Data.push(x.pl) x.wait(1)
	x.fire() x.d.mod.HubController.openTab("meals") x.wait(0.6)
	for _, b in x.d.buttons() do if b.Name == "Oil_Fire" then x.d.click(b) end end
	x.wait(1) x.has("Hub", "mais 3 lutas") eq(s.materials.Fire, 1, "gastou 3")
	x.d.mod.HubController.openTab("album") x.wait(0.5) x.tap("^Pluma") x.wait(0.4) x.tap("^Rastrear") x.wait(0.8) eq(s.album.tracked, "pluma", "rastro no save")
	x.d.mod.HubController.openTab("options") x.wait(0.5) x.box().Text = "faisca-50" x.tap("^Usar") x.wait(1) x.has("Hub", "Você ganhou: 5 Selos e Pioneiro")
	x.box().Text = "faisca50" x.tap("^Usar") x.wait(1) x.has("Hub", "já usou")
	x.tap("^Pouco") x.wait(0.8) eq(x.Data.account(x.pl).settings.shake, 0.5, "opção no save")
	x.d.mod.HubController.openTab("trainer") x.wait(0.3) x.tap("^Visual") x.wait(0.5)
	x.tap("^Usar") x.wait(1) eq(s.look.title, "colecionador", "título no save") eq(x.pl:GetAttribute("Title"), "colecionador", "todos veem")
	x.tap("^Fazer") x.wait(0.6) ok(tostring(x.pl:GetAttribute("Emote")):find("aceno") ~= nil, "gesto no mapa")
end)
test("segunda aventura, e volta à primeira", function()
	local x = world() x.create("Ana") x.tap("^Caçador") x.wait(1)
	x.slot().gold = 777 x.Data.push(x.pl) x.wait(3)
	x.d.mod.HubController.openTab("options") x.wait(0.5) x.tap("^Ir$") x.wait(2)
	x.has("Intro", "Qual aventura") x.has("Intro", "Ana")
	x.tap("^Começar") x.wait(2) x.has("Intro", "Já sabe lutar") ok(x.slot().name ~= "Ana", "save trocado") eq(x.slot().gold ~= 777, true, "ouro separado")
	x.tap("^Já sei") x.wait(5) x.has("Intro", "Quem é você")
	x.box().Text = "Bia" x.tap("^Pronto") x.wait(1.5) x.tap("^Pescador") x.wait(3)
	x.d.mod.HubController.openTab("options") x.wait(0.5) x.tap("^Ir$") x.wait(2) x.tap("^Entrar") x.wait(5)
	eq(x.slot().name, "Ana", "voltou para a primeira") eq(x.slot().gold, 777, "com o ouro dela") eq(x.d.lp:GetAttribute("Cinema"), nil, "no mapa")
end)
test("grupo: convite, aceite, placar de membros e saída", function()
	local x = world() x.create("Ana") x.tap("^Caçador") x.wait(1)
	local bia = x.s.join(9001, { name = "Bia", pos = V3.new(4, 3, 12) }) x.wait(3)
	x.s.fire(bia, "PartyInvite", { userId = x.pl.UserId }) x.wait(1) x.has("Hub", "Bia chamou você")
	x.tap("^Aceitar") x.wait(1) x.has("Toasts", "Você entrou no grupo de Bia")
	x.d.mod.HubController.openTab("party") x.wait(0.5) x.has("Hub", "SEU GRUPO 2/4") x.has("Hub", "Bia")
	x.tap("^Sair$") x.wait(1.2) if x.d.findBtn("^Sair mesmo") then x.tap("^Sair mesmo") x.wait(1) end
	eq(x.pl:GetAttribute("PartyId"), nil, "saiu do grupo")
	x.wait(70) x.s.fire(bia, "PartyInvite", { userId = x.pl.UserId }) x.wait(1) x.has("Hub", "Bia chamou você") x.tap("^Recusar") x.wait(0.5)
	ok(not x.text("Hub"):find("Bia chamou"), "recusou")
end)

for _, t in T do
	if only and not t[1]:find(only, 1, true) then continue end
	local errs = #M.log
	local s, e = pcall(t[2])
	local why = if s then nil else tostring(e)
	if s then for _, k in A.K.errors do why = tostring(k.err) .. "\n" .. tostring(k.tb) break end end
	if s and not why and #M.log > errs then why = M.log[#M.log] end
	if why then fail += 1 print("FALHOU " .. t[1] .. ": " .. why) else pass += 1 end
end
print(("telas com o servidor inteiro: %d ok, %d falhas"):format(pass, fail))
if fail > 0 then process.exit(1) end
