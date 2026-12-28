--!nocheck
-- Obra N3: a tela sabe onde a pessoa está, tem um botão principal só, e as placas e setas novas dizem a verdade.
-- uso: lune run N3_lugar
local process = require("@lune/process")
local A = require("./D_apoio")
local rb = require("@lune/roblox")
local V3, rgb = rb.Vector3.new, rb.Color3.fromRGB
local K = A.K
local ok, bad = 0, 0
local function is(c, m, info) if c then ok += 1 else bad += 1 print("  FALHOU: " .. m .. (info ~= nil and ("  |  " .. tostring(info)) or "")) end return c end
local PERTO, LONGE, BANCA = { 0, 3, 32 }, { 0, 3, -60 }, { 24, 3, -8 }
local GOLD = nil
local function open(o)
	local d = A.new({ players = o.players or { { level = o.level or 8, deck = { "brasinha", "bolha", "zunido" }, past = "cacador" } } })
	d.me.slot.gold = 5000
	d.UI = d.req(d.top.Lib.UI)
	GOLD = d.UI.T.main
	if o.s then o.s(d.me.slot, d.me, d) end
	d.go(d.me, V3(table.unpack(o.at or PERTO)))
	d.G.Data.push(d.me)
	A.wait(3)
	return d
end
local function tab(d, id) d.mod.HubController.openTab(id) A.wait(0.6) end
local function live(x) while x do if x.Name == "Leaving" or x.Visible == false then return false end x = x.Parent end return true end
local function all(d, gui, f) local out = {} for _, x in d.pg:FindFirstChild(gui):GetDescendants() do if live(x) and f(x) then table.insert(out, x) end end return out end
local function mains(d, gui) return all(d, gui, function(x) return x.ClassName == "TextButton" and x.BackgroundColor3 == GOLD and x.Active ~= false end) end
local function on(d, pat) local b = d.findBtn(pat) return b ~= nil and b.Active ~= false and b.Interactable ~= false end
local function said(d, gui, pat) return #all(d, gui, function(x) return (x.ClassName == "TextLabel" or x.ClassName == "TextButton") and x.Text:find(pat) ~= nil end) > 0 end

print("== um botão principal por tela, perto e longe; e todo dourado funciona onde a pessoa está")
for _, w in { { "perto", PERTO }, { "longe", LONGE }, { "banca", BANCA } } do
	local d = open({ at = w[2], s = function(s) s.trainer.talents = { "banquete" } s.materials = { Fire = 5 } end })
	for _, p in { { "camp" }, { "camp", "^Cozinha" }, { "daily" }, { "cards" }, { "cards", "^Brasinha" }, { "cards", "^Focus" }, { "trainer" }, { "trainer", "^Itens" }, { "shop" }, { "album" }, { "party" } } do
		tab(d, p[1])
		if p[2] == "^Focus" then if not d.findBtn("^Focus") then A.tap(d, "^Brasinha") A.wait(0.4) end end
		if p[2] and d.findBtn(p[2]) then A.tap(d, p[2]) A.wait(0.5) end
		local m = mains(d, "Hub")
		is(#m <= 1, w[1] .. ", " .. table.concat(p, " ") .. ": um principal só", #m)
		if m[1] then
			local s = m[1].Size
			is(s.Y.Offset >= 48 or p[1] == "cards", "o principal é maior que os 44 dos outros", s)
			local way = said(d, "Hub", "^Ver o caminho$")
			if w[1] == "longe" and p[1] ~= "party" and not d.findBtn("^Ver$") then is(way, "longe, o principal é o caminho: " .. table.concat(p, " "), d.textOf(m[1])) end
		end
	end
	is(#A.errors(d) == 0, "sem erro", A.errors(d)[1])
end

print("== o que acende aqui, o servidor aceita: banca")
do
	local d = open({ at = BANCA })
	local both, lit, sold = 0, 0, 0
	for _, x in { 0, 8, 14, 19, 24, 32, 41, 43, 44, 60 } do
		for _, z in { -34, -30, -14, 0, 4, 6, 20 } do
			d.go(d.me, V3(x, 3, z))
			tab(d, "shop")
			local b = d.findBtn("^40$")
			local want = b and b.Active ~= false and b.Interactable ~= false
			local g = d.me.slot.gold
			d.me.slot.gold = 5000 g = 5000
			if want then lit += 1 A.tap(d, "^40$") A.wait(0.3) if d.me.slot.gold < g then sold += 1 end end
			both += 1
		end
	end
	is(lit > 5 and lit < both, "acende perto e apaga longe", lit .. " de " .. both)
	is(sold == lit, "todo botão aceso vendeu", sold .. " de " .. lit)
end

print("== Ver o caminho: fecha o Menu, a seta leva e some quando chega")
do
	local d = open({ at = LONGE })
	tab(d, "camp")
	is(not on(d, "^Descansar$"), "sem Descansar longe da fogueira")
	A.tap(d, "^Ver o caminho")
	A.wait(1)
	is(not d.me.attrs.MenuOpen, "o Menu fechou")
	is(said(d, "WorldHud", "Siga a seta para descansar"), "a seta diz para onde")
	d.go(d.me, V3(0, 3, 30)) A.wait(1.5)
	is(d.lp:GetAttribute("Way") == nil and not said(d, "WorldHud", "Siga a seta para descansar"), "chegou: volta o objetivo de sempre")
	d.go(d.me, V3(table.unpack(LONGE))) A.wait(0.5)
	tab(d, "shop") A.tap(d, "^Ver o caminho") A.wait(1)
	is(said(d, "WorldHud", "até a banca"), "a banca também tem caminho")
	-- longe da fogueira o botão Menu abre nas Cartas; perto, volta à fogueira
	d.go(d.me, V3(table.unpack(LONGE))) A.wait(0.3)
	d.lp:SetAttribute("Way", nil)
	local Hub = d.mod.HubController
	Hub.openTab("camp") A.wait(0.4) Hub.toggle(false) A.wait(0.5) Hub.toggle(true) A.wait(0.6)
	is(not said(d, "Hub", "^Ver o caminho$") and d.findBtn("^Brasinha"), "longe, o Menu abre nas Cartas")
	Hub.toggle(false) A.wait(0.4) d.go(d.me, V3(table.unpack(PERTO))) A.wait(0.3) Hub.toggle(true) A.wait(0.6)
	is(on(d, "^Descansar$"), "perto, abre no Descanso")
	-- andar com o Menu aberto acende e apaga
	d.go(d.me, V3(table.unpack(LONGE))) A.wait(1.2)
	is(not on(d, "^Descansar$") and on(d, "^Ver o caminho"), "afastou com o Menu aberto: o botão muda")
end

print("== a Dona Brasa atende: a fala muda com o que acontece")
do
	local d = open({ at = LONGE })
	local seen, n = {}, 0
	local function hear(what)
		tab(d, "shop")
		local paper
		for _, l in all(d, "Hub", function(x) return x.ClassName == "TextLabel" end) do if l.TextColor3 == rgb(52, 32, 34) then paper = l.Text end end
		is(paper and not paper:find("—"), "ela fala: " .. what, paper)
		if paper and not seen[paper] then seen[paper] = true n += 1 end
	end
	hear("longe de dia") d.RS:SetAttribute("Clock", 20) hear("longe de noite") d.RS:SetAttribute("Clock", 12)
	d.go(d.me, V3(table.unpack(BANCA))) A.wait(0.3)
	hear("na banca") A.tap(d, "^40$") A.wait(0.6) hear("vendeu")
	is(n >= 4, "quatro momentos, quatro falas", n)
	local e = open({ at = BANCA, s = function(s) s.gold = 5 end })
	d = e hear("sem ouro")
	is(n >= 5, "bolsa vazia tem fala própria", n)
end

print("== avisos do Menu: ponto na aba, palavra só na linha")
do
	local d = open({ s = function(s) for _, id in { "brasa", "perola" } do s.flags["relic_" .. id] = true end s.trainer.relicUse = { brasa = 15 } end })
	tab(d, "trainer") if d.findBtn("^Itens") then A.tap(d, "^Itens") A.wait(0.5) end
	local dots, words = 0, 0
	for _, x in all(d, "Hub", function(x) return x.Name == "Badge" end) do if x.ClassName == "Frame" and x.Size.X.Offset == 10 then dots += 1 else words += 1 end end
	is(dots >= 1, "há ponto na aba", dots) is(words <= 2, "a palavra NOVO! não se repete", words)
end

print("== conversa: desenho em cada escolha, dado numa peça, rosto com a pose da fala")
do
	local d = open({})
	local v = { speaker = "Mara", title = "x", text = "y", npc = "mara", pose = "look", options = { { id = "accept", label = "Eu vou\nAceitar contrato" }, { id = "end_talk", label = "Conversar...  ·  d20: 12 ou mais\nNinguém ganha ouro.\nTalentos ajudam" }, { id = "close", label = "Sair" } } }
	local Vote = d.req(d.top.Controllers.StoryVote)
	local UI = d.UI
	for _, o in v.options do
		local b = UI.button(d.pg:FindFirstChild("Hub"), "", function() end, { Name = "Prova", Size = rb.UDim2.fromOffset(400, 64) })
		local h = Vote.face(b, o)
		local grid = false for _, x in b:GetDescendants() do if (x.ClassName == "Frame" or x.ClassName == "ImageLabel") and x.Name ~= "Die" and x.Size.X.Offset >= 20 and x.Size.X.Offset <= 30 then grid = true end end
		is(h >= 44, "cabe o dedo: " .. o.id, h) is(grid, "tem desenho: " .. o.id)
		is((b.BackgroundColor3 == GOLD) == (o.id == "accept"), "dourado só no aceitar: " .. o.id)
		if o.id == "end_talk" then
			local t = {} for _, x in b:GetDescendants() do if x.ClassName == "TextLabel" then table.insert(t, x.Text) end end
			is(t[1] == "Conversar..." and table.find(t, "12+") ~= nil, "o número do dado saiu da frase", table.concat(t, " | "))
		end
		b:Destroy()
	end
end

print("== a seta da Memória do Dia e a placa NOVA")
do
	local d = open({ s = function(s) s.album.captured = { brasinha = 1, bolha = 1, zunido = 1 } end })
	local H = d.mod.WorldHud
	local s = d.me.slot
	local Story = d.req(d.RS.Shared.Configs.Story)
	for _, c in Story.Order do s.contracts[c] = { state = "done", clues = {}, ending = "talk" } end
	for npc in Story.Npcs do s.friendship[npc] = { points = 9, claimed = 3, lastTalk = 0 } end
	s.stats.bossWins = { boss1 = 1, boss2 = 1 } s.lume = 2
	-- G4: os passos da Jornada, os acontecimentos e os cartazes vêm antes dela
	local Steps = d.req(d.RS.Shared.Configs.Steps) s.steps = {} for _, id in Steps.Order do s.steps[id] = Steps.ById[id].total end
	s.wanted = {} for _, id in d.req(d.RS.Shared.Configs.Wanted).Order do s.wanted[id] = true end
	d.req(d.RS.Shared.Configs.Flags).set("Happenings", false)
	local Daily = d.req(d.RS.Shared.Logic.DailyRules)
	s.trainer.level = math.clamp(Daily.today(math.floor(os.time() / 86400)).level - 2, 8, 12) -- falta nível para o próximo Chefe, e a regra de hoje cabe (o nível dela muda com o dia)
	s.daily = s.daily or {}
	s.daily.lastClaim = 0
	local a, b, g, why = H.goal(s, V3(0, 3, 30))
	is(a == "Memória do Dia" and b and b:find("^Falta") and why and why:find("Regra nova hoje"), "a Memória do Dia entra na seta quando ainda paga", tostring(a) .. " / " .. tostring(b)) is(g ~= nil, "e tem lugar")
	s.daily.lastClaim = math.floor(os.time() / 86400)
	a, b, g, why = H.goal(s, V3(0, 3, 30))
	is(a ~= "Memória do Dia" and not (why and why:find("Regra nova hoje")), "prêmio já ganho hoje: a seta muda de assunto", b)
	is(type(Daily.today) == "function", "regra do dia existe")
	-- placa
	local function plates() local new, old = 0, 0 for _, x in d.ws:GetDescendants() do if x.ClassName == "TextLabel" and x.Text:find("Nv") then if x.Text:find("NOVA") then new += 1 else old += 1 end end end return new, old end
	A.wait(2)
	is(select(1, plates()) == 0, "com 3 espécies ninguém é NOVA")
	s.album.captured.gotinha = 1 d.G.Data.push(d.me) A.wait(2)
	local n1, o1 = plates()
	is(n1 > 0, "com 4 espécies a que falta ganha NOVA", n1 .. " novas, " .. o1 .. " comuns")
	for id in d.req(d.RS.Shared.Configs.Cards).Species do s.album.captured[id] = 1 end d.G.Data.push(d.me) A.wait(2)
	local n2, o2 = plates()
	is(n2 == 0, "tem todas: nenhuma placa NOVA", n2)
	is(o2 >= n1 + o1 - 2, "e as placas continuam lá", o2)
	is(#A.errors(d) == 0, "sem erro", A.errors(d)[1])
end

print("== caderno do Tito: só para quem já tem a carta")
do
	local d = open({ s = function(s) s.album.seen.brasinha = true s.album.captured.brasinha = 1 s.album.seen.geodo = true end })
	local C = d.req(d.RS.Shared.Configs.Cards)
	local had = C.Notes
	pcall(function() C.Notes = { brasinha = { pt = "Nota de prova", en = "Test note" }, geodo = { pt = "Nota de prova", en = "Test note" } } end)
	tab(d, "album") A.tap(d, "^Brasinha") A.wait(0.4)
	is(said(d, "Hub", "Nota de prova"), "quem tem, lê")
	tab(d, "cards") tab(d, "album") A.tap(d, "^Geod") A.wait(0.4)
	is(not said(d, "Hub", "Nota de prova"), "quem só viu, não lê")
	pcall(function() C.Notes = had end)
end
print(("N3_lugar: %d ok, %d falhas"):format(ok, bad))
if bad > 0 then process.exit(1) end
