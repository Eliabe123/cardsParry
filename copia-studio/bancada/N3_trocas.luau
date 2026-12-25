--!nocheck
-- Régua "toda troca de tela tem movimento de 0,15 a 0,35 s e som": abre e fecha cada tela a 60 quadros por segundo e mede quadro a quadro.
-- Reprova corte seco (texto que nasce já parado no lugar, ou some de um quadro para o outro), movimento fora do tempo e troca sem som.
-- uso: lune run N3_trocas [parte do nome]
local process = require("@lune/process")
local A = require("./D_apoio")
local V3 = require("@lune/roblox").Vector3.new
local Tela = A.Tela
local only = process.args[1]
local MIN, MAX = 0.15, 0.351
local good, bad = 0, 0
local FRAME = 1 / 60
-- som de botão ou de fala não conta como som da troca
local QUIET = { click = true, hover = true, talk = true }

-- os textos à vista: palavra, lugar e quanto se enxerga
local function look(d, guis)
	local out = {}
	local v = d.cam.ViewportSize
	Tela.layout(d)
	for _, g in d.pg:GetChildren() do
		if not guis[g.Name] or not g.Enabled then continue end
		-- cut = o recorte de quem rola: o que está fora dele ninguém vê
		local function walk(o, alpha, going, cut)
			if o.AbsoluteSize == nil or not o.Visible then return end
			if o.Name == "Leaving" then going = true end
			if o.ClassName == "CanvasGroup" then alpha *= 1 - (o.GroupTransparency or 0) end
			local r = Tela.rect[o]
			if r and (o.ClassName == "TextLabel" or o.ClassName == "TextButton") and o.Text ~= "" and (o.TextTransparency or 0) < 1 and r.w > 1 and r.h > 1 then
				local w = math.max(0, math.min(cut.x1, r.x + r.w) - math.max(cut.x0, r.x)) * math.max(0, math.min(cut.y1, r.y + r.h) - math.max(cut.y0, r.y)) / (r.w * r.h)
				table.insert(out, { text = o.Text, x = r.x, y = r.y, on = w, a = alpha * (1 - (o.TextTransparency or 0)), going = going })
			end
			if r and (o.ClipsDescendants or o.ClassName == "ScrollingFrame") then cut = { x0 = math.max(cut.x0, r.x), y0 = math.max(cut.y0, r.y), x1 = math.min(cut.x1, r.x + r.w), y1 = math.min(cut.y1, r.y + r.h) } end
			for _, c in o:GetChildren() do walk(c, alpha, going, cut) end
		end
		for _, c in g:GetChildren() do walk(c, 1, false, { x0 = 0, y0 = 0, x1 = v.X, y1 = v.Y }) end
	end
	return out
end
local function nearest(list, e, any)
	local best, bd = nil, math.huge
	for _, q in list do
		if q.text == e.text then local dist = math.sqrt((q.x - e.x) ^ 2 + (q.y - e.y) ^ 2) if dist < bd then best, bd = q, dist end end
	end
	return best, bd
end
local function measure(d, guis, act, secs)
	local before = look(d, guis)
	local t0 = A.W.clock
	act()
	local frames = {}
	for i = 1, math.floor((secs or 0.7) * 60) do A.wait(FRAME) table.insert(frames, { t = A.W.clock - t0, list = look(d, guis) }) end
	local last = frames[#frames].list
	local cutIn, cutOut, moves = {}, {}, {}
	local prev = before
	for _, f in frames do
		local busy = false
		local born, gone, fresh = {}, {}, {}
		for _, e in f.list do
			local p, dist = nearest(prev, e)
			if p then
				e.mv = dist
				if (p.on > 0 or e.on > 0) and (dist > 0.3 or math.abs(p.a - e.a) > 0.01) then busy = true end
			else
				table.insert(fresh, e)
				local _, left = nearest(last, e)
				-- nasceu inteiro à vista e já no lugar
				if e.a >= 0.5 and e.on >= 0.6 and left < 24 then table.insert(born, e) end
			end
		end
		for _, p in prev do if not nearest(f.list, p) and p.a >= 0.5 and p.on >= 0.6 and (p.mv or 0) < 3 then table.insert(gone, p) end end
		-- uma ou duas palavras que mudam no mesmo lugar (contador, "...") não são troca de tela
		local swaps = 0
		for _, n in fresh do for j = #gone, 1, -1 do
			if math.abs(n.x - gone[j].x) < 4 and math.abs(n.y - gone[j].y) < 4 then
				swaps += 1
				if swaps <= 2 then table.remove(gone, j) local i = table.find(born, n) if i then table.remove(born, i) end end
				break
			end
		end end
		for _, e in born do table.insert(cutIn, e.text) busy = true end
		for _, e in gone do table.insert(cutOut, e.text) busy = true end
		if busy then
			local m = moves[#moves]
			if m and f.t - m.b < 0.1 then m.b = f.t else table.insert(moves, { a = f.t, b = f.t }) end
		end
		prev = f.list
	end
	-- a troca é o movimento mais longo do trecho
	local best = nil
	for _, m in moves do if not best or m.b - m.a > best.b - best.a then best = m end end
	local sound = nil
	for _, n in d.log do if best and n.kind == "sfx" and n.t >= t0 - 1e-6 and not QUIET[n[1]] and n.t - t0 <= best.a + 0.05 and not sound then sound = n[1] end end
	return { secs = if best then (if best.b > best.a then best.b - best.a + FRAME else 0) else nil, cutIn = cutIn, cutOut = cutOut, sound = sound, wait = best and best.a }
end

local function short(t) local s = table.concat(t, " | "):gsub("\n", " / ") return if #s > 110 then s:sub(1, 110) .. "..." else s end
-- o: guis que se olham; quiet = o som é de outra peça
local function check(d, name, guis, act, o)
	o = o or {}
	local set = {} for _, g in guis do set[g] = true end
	local m = measure(d, set, act, o.secs)
	local why = {}
	if not m.secs then table.insert(why, "nada mudou na tela") else
		if #m.cutIn > 0 then table.insert(why, ("corte na entrada: %d textos (%s)"):format(#m.cutIn, short(m.cutIn))) end
		if #m.cutOut > 0 then table.insert(why, ("corte na saida: %d textos (%s)"):format(#m.cutOut, short(m.cutOut))) end
		if m.secs < MIN or m.secs > MAX then table.insert(why, ("movimento de %.2f s"):format(m.secs)) end
	end
	if not m.sound and not o.quiet then table.insert(why, "sem som") end
	if #why == 0 then good += 1 else bad += 1 end
	print(("%s %-34s %s s  som %-7s comeca em %.3f s%s"):format(if #why == 0 then "   ok " else "FALHOU", name, if m.secs then ("%.2f"):format(m.secs) else "-", tostring(m.sound), m.wait or -1, if #why > 0 then "\n         " .. table.concat(why, "\n         ") else ""))
end

local function is(name, ok, info) if ok then good += 1 else bad += 1 end print((if ok then "   ok  " else "FALHOU ") .. name .. (if ok or info == nil then "" else "  |  " .. tostring(info))) end
local function save(s) s.gold = 640 for _, id in { "brasinha", "bolha" } do s.album.seen[id] = true s.album.captured[id] = 2 end end
local function device(o)
	o.fps = 60
	local d = A.new(o)
	save(d.me.slot)
	if o.s then o.s(d.me.slot, d.me) end
	d.G.Data.push(d.me)
	A.wait(o.t or 3)
	return d
end
local VET = { level = 8, deck = { "brasinha", "bolha", "zunido" }, past = "cacador" }
local NEW = { level = 1, deck = { "brasinha" }, tutorialDone = false }

local T = {}
local function test(name, fn) table.insert(T, { name = name, fn = fn }) end

test("titulo", function()
	local d = device({ intro = true, players = { VET }, t = 5 })
	local G = { "Intro" }
	for _, p in { "JOGAR", "Visual", "Créditos" } do
		check(d, "titulo -> " .. p, G, function() A.tap(d, "^" .. p) end)
		check(d, p .. " -> titulo (Voltar)", G, function() A.tap(d, "^Voltar") end)
		A.wait(2)
	end
	A.tap(d, "^JOGAR") A.wait(1)
	check(d, "aventuras -> titulo (B)", G, function() d.press("Cancel") end)
	A.wait(2)
	A.tap(d, "^JOGAR") A.wait(1)
	-- "Abrindo..." espera o servidor; a troca começa quando a resposta chega
	check(d, "aventura escolhida -> mapa", G, function() A.tap(d, "^Continuar") end)
end)
test("primeira vez", function()
	local d = device({ intro = true, players = { NEW }, t = 5 })
	local G = { "Intro" }
	check(d, "filme -> ja sabe lutar?", G, function() A.tap(d, "^Pular") end)
	A.wait(1)
	check(d, "ja sabe lutar? -> mapa", G, function() A.tap(d, "^Já sei") end)
	while not d.findBtn("^Pronto") do A.wait(FRAME) end
	A.wait(1)
	check(d, "criacao -> passado", G, function() A.tap(d, "^Pronto") end, { secs = 1.2 })
	A.wait(1)
	-- o cartão escolhido acende por um instante antes de sair
	check(d, "passado -> mapa", G, function() A.tap(d, "^Ferreiro") end)
end)
-- no mapa, com a abertura carregada e sem passado escolhido
local function village()
	local d = device({ intro = true, players = { VET }, t = 5 })
	A.tap(d, "^JOGAR") A.wait(1) A.tap(d, "^Continuar") A.wait(4)
	d.me.slot.trainer.past = "" d.G.Data.push(d.me) A.wait(1)
	return d
end
test("aula acabou", function()
	-- telas2-2: entre o resultado da aula e "Quem é você?" o mapa não acende nada
	for _, pulled in { false, true } do
		local d = village()
		local G = { "Intro", "WorldHud", "Hub" }
		d.lp:SetAttribute("InBattle", "aula") d.lp:SetAttribute("Arena", true) A.wait(1)
		d.me.hear("TutorialDone", {}) A.wait(1)
		local set, lit = { WorldHud = true, Hub = true }, 0
		check(d, "resultado da aula -> criacao" .. (if pulled then " (2a vez)" else ""), G, function() d.lp:SetAttribute("InBattle", nil) d.lp:SetAttribute("Arena", nil) end, { secs = 0.8 })
		for _ = 1, 60 do for _, e in look(d, set) do if e.a > 0.05 and e.on > 0.05 then lit += 1 end end A.wait(FRAME) end
		is("o mapa espera apagado", lit == 0, lit)
		is("Dialog e da criacao", d.lp:GetAttribute("Dialog") == "past", d.lp:GetAttribute("Dialog"))
		if pulled then
			-- puxada para uma luta com a página aberta, e uma tela da história que abriu e fechou por cima
			d.lp:SetAttribute("InBattle", "x") A.wait(0.5) d.lp:SetAttribute("Dialog", nil) A.wait(0.2) d.lp:SetAttribute("InBattle", nil) A.wait(0.5)
			is("depois da luta a pagina ainda segura o mapa", d.lp:GetAttribute("Dialog") == "past")
		end
		A.tap(d, "^Pronto") A.wait(1.2) A.tap(d, "^Ferreiro") A.wait(1)
		is("escolheu: Dialog solto", d.lp:GetAttribute("Dialog") == nil, d.lp:GetAttribute("Dialog"))
	end
	-- o passado chegou por outro caminho no meio da espera: solta e não abre página nenhuma
	local d = village()
	d.me.hear("TutorialDone", {}) A.wait(0.1)
	is("a espera ja segura", d.lp:GetAttribute("Dialog") == "past", d.lp:GetAttribute("Dialog"))
	d.me.slot.trainer.past = "cacador" d.G.Data.push(d.me) A.wait(1)
	is("passado ja escolhido: Dialog solto", d.lp:GetAttribute("Dialog") == nil and not d.findBtn("^Pronto"), d.lp:GetAttribute("Dialog"))
	-- refazer a aula de quem já tem passado não encosta em nada
	d.me.hear("TutorialDone", {}) A.wait(0.05)
	is("aula refeita: nada preso", d.lp:GetAttribute("Dialog") == nil)
end)
test("aventuras -> aula", function()
	local d = device({ intro = true, players = { VET }, t = 5, s = function(_, pl) pl.account.slots.slot2 = nil end })
	A.tap(d, "^JOGAR") A.wait(1)
	check(d, "aventura nova -> ja sabe lutar?", { "Intro" }, function() A.tap(d, "^Começar") end, { secs = 1.2 })
end)
test("menu", function()
	local d = device({ players = { VET } })
	local G, H = { "Hub" }, d.mod.HubController
	check(d, "menu abre", G, function() H.toggle(true) end)
	A.wait(0.5)
	for _, id in { "Cartas", "Treinador", "Banca", "Álbum", "Grupo", "Fogueira" } do check(d, "aba " .. id, G, function() A.tap(d, "^" .. id) end) end
	check(d, "pagina Cozinha", G, function() A.tap(d, "^Cozinha") end)
	A.tap(d, "^Cartas") A.wait(0.5)
	check(d, "abre uma carta", G, function() A.tap(d, "^Bolha") end)
	check(d, "carta -> colecao (Voltar)", G, function() A.tap(d, "^Voltar") end)
	A.tap(d, "^Bolha") A.wait(0.5)
	check(d, "carta -> colecao (B)", G, function() d.press("Cancel") end)
	A.tap(d, "^Álbum") A.wait(0.5)
	check(d, "abre uma especie", G, function() A.tap(d, "^Brasinha") end)
	check(d, "especie -> album (B)", G, function() d.press("Cancel") end)
	H.openTab("daily") A.wait(1) H.openTab("album") A.wait(1) -- a resposta do servidor já chegou
	check(d, "menu aberto pula para outra aba", G, function() H.openTab("daily") end)
	A.wait(0.5)
	check(d, "menu fecha (X)", G, function() A.tap(d, "^X$") end)
	A.wait(0.5)
	check(d, "painel do mapa sai com o Menu", { "WorldHud" }, function() H.toggle(true) end)
	A.wait(0.5)
	check(d, "painel do mapa volta com o Menu", { "WorldHud" }, function() H.toggle(false) end)
end)
test("sair", function()
	local d = device({ players = { VET } })
	d.mod.HubController.openTab("options") A.wait(0.8)
	check(d, "Opcoes -> titulo (Trocar de aventura)", { "Hub" }, function() A.tap(d, "^Ir$") end)
end)
test("convite", function()
	local d = device({ players = { VET } })
	check(d, "convite chega", { "Hub" }, function() d.me.hear("PartyInvited", { from = "Bia", userId = 7, seconds = 60 }) end)
	A.wait(0.5)
	check(d, "convite sai", { "Hub" }, function() A.tap(d, "^Agora não") end)
end)
test("conversa", function()
	local d = device({ players = { { level = 1, deck = { "brasinha" }, past = "cacador" } } })
	local spot
	for _, p in d.CS:GetTagged("NpcSpot") do if p:GetAttribute("NpcId") == "mara" then spot = p d.go(d.me, p.Position + V3(4, 2, 0)) end end
	A.wait(4) -- o nome do lugar aparece e some
	local open = function() d.trigger(spot:FindFirstChildOfClass("ProximityPrompt")) while d.lp:GetAttribute("Dialog") == nil do A.wait(FRAME / 2) end end
	check(d, "conversa abre", { "Story" }, open)
	A.wait(2)
	check(d, "conversa fecha", { "Story" }, function() A.tap(d, "^Sair") end)
	A.wait(1)
	check(d, "painel do mapa sai com a conversa", { "WorldHud" }, open)
	A.wait(2)
	check(d, "painel do mapa volta da conversa", { "WorldHud" }, function() A.tap(d, "^Sair") end)
end)
test("votacao", function()
	local d = device({ players = { VET } })
	local function vote(n) return { contract = "lagoa", title = "O Eco da Lagoa", options = { { id = "end_fight", label = "Enfrentar o Eco\nMara fica abalada.", n = 1 }, { id = "end_talk", label = "Conversar e libertar\nNinguém ganha ouro.", n = 0 } }, left = 11, total = n, voted = 1 } end
	check(d, "votacao abre", { "StoryTop" }, function() d.me.hear("StoryVoteState", vote(4)) end)
	A.wait(0.5)
	check(d, "votacao fecha", { "StoryTop" }, function() d.me.hear("StoryVoteState", vote(0)) end)
end)
-- telas2-6: a escolha que mais se repete vira a página, e o dado e a carta de presente não nascem com a palavra parada
test("talento", function()
	local d = device({ players = { VET } })
	d.mod.HubController.openTab("trainer") A.wait(1)
	local function deal(list, got) return function() d.me.slot.trainer.talentRolls = list if got then table.insert(d.me.slot.trainer.talents, got) end d.G.Data.push(d.me) d.G.Data.push(d.me) end end
	d.G.handlers.OfferTalents = deal({ "gatilho", "calma", "detonar" })
	d.G.handlers.ChooseTalent = deal({}, "gatilho")
	local function pages() local n = 0 for _, x in d.log do if x.kind == "sfx" and x[1] == "page" then n += 1 end end return n end
	local was = pages()
	check(d, "Talento novo: Ver -> tres opcoes", { "Hub" }, function() A.tap(d, "^Ver$") end)
	A.wait(1)
	check(d, "Aprender -> lista", { "Hub" }, function() A.tap(d, "^Aprender") end)
	d.G.Data.push(d.me) A.wait(1)
	is("a pagina vira uma vez so em cada troca", pages() - was == 2, pages() - was)
end)
test("dado", function()
	local d = device({ players = { VET } })
	-- o número do dado rola por 1,5 s de propósito: aqui se mede só a legenda
	d.me.hear("D20Roll", { roll = 15, need = 12, ok = true })
	local first, last, t0, t1 = nil, nil, nil, nil
	for _ = 1, 60 do
		A.wait(FRAME)
		for _, e in look(d, { StoryTop = true }) do if #e.text > 3 and e.text:find("12") then
			if not first then first, t0 = e, A.W.clock end
			if not last or math.abs(e.y - last.y) > 0.1 or math.abs(e.a - last.a) > 0.01 then t1 = A.W.clock end
			last = e
		end end
	end
	is("a legenda do dado nasce apagada e sobe", first and first.a < 0.4 and first.y - last.y > 8 and last.a > 0.95, first and first.a)
	is("em 0,15 a 0,35 s", first and t1 - t0 + FRAME >= MIN and t1 - t0 <= MAX, first and t1 - t0)
	A.wait(4)
end)
test("presente", function()
	local d = device({ players = { VET } })
	check(d, "carta de presente: o titulo sobe", { "Story" }, function() d.me.hear("CardGift", { species = "chispa", sync = 82, from = "O Eco da Lagoa" }) end, { secs = 0.4 })
	while not d.findBtn("^Continuar") do A.wait(FRAME / 2) end
	local go = d.findBtn("^Continuar")
	is("Continuar vem de fora da tela", (Tela.layout(d) or true) and Tela.rect[go].y > 330, Tela.rect[go] and Tela.rect[go].y)
	A.wait(0.6)
	is("Continuar e o botao principal", go:GetAttribute("Gold") == true and go:GetAttribute("PadFirst") == true)
	check(d, "carta de presente sai", { "Story" }, function() A.tap(d, "^Continuar") end)
end)

for _, t in T do
	if only and not t.name:find(only, 1, true) then continue end
	local ok, err = pcall(t.fn)
	if not ok then bad += 1 print("FALHOU " .. t.name .. ": " .. tostring(err)) end
	for _, e in A.K.errors do bad += 1 print("FALHOU erro na tela: " .. tostring(e.err) .. "\n" .. tostring(e.tb)) end
end
print(("trocas de tela: %d ok, %d falhas"):format(good, bad))
if bad > 0 then process.exit(1) end
