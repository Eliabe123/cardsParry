--!nocheck
-- Obra G4: os dez passos na tela (StepView) e o painel do objetivo (WorldHud), em 666x374 e 1334x750, pt e en: nada cobre nada, toque de 44,
-- texto que cabe, nada sobra. No fim, o StepService de verdade do outro lado: tochas, pedras, corrida e a pergunta do vento.
-- uso: lune run G4_passos_tela [pasta ou -] [juntos]   (com a pasta, grava as cenas em página para fotografar; juntos = só o que as partes fazem ao mesmo tempo)
local A = require("./D_apoio")
local X, K, W, Tela = A.X, A.K, A.W, A.Tela
local rb = require("@lune/roblox")
local V3 = rb.Vector3
local out, only = require("@lune/process").args[1], require("@lune/process").args[2]
if out == "-" then out = nil end
math.randomseed(5)
local ok, bad = 0, 0
local function check(name, cond, info) if cond then ok += 1 else bad += 1 print("FALHOU  " .. name .. (if info ~= nil then "  |  " .. tostring(info) else "")) end end
local function run(s) W.run(function() return false end, s) end
local function wait_(fn, secs) local t = 0 while t < secs do if fn() then return t end run(0.05) t += 0.05 end return if fn() then t else nil end
local function find(o, cls, l) l = l or {} for _, c in o:GetChildren() do if c.ClassName == cls then table.insert(l, c) end find(c, cls, l) end return l end
local function named(o, n) for _, c in o:GetChildren() do if c.Name == n then return c end local r = named(c, n) if r then return r end end return nil end
local function said(d, txt) Tela.layout(d) for _, cls in { "TextLabel", "TextButton" } do for _, l in find(d.pg, cls) do if type(l.Text) == "string" and l.Text:find(txt, 1, true) and Tela.shown(l) then return true end end end return false end
local function errs(where)
	if #K.errors == 0 then check(where .. ": sem erro", true) return end
	local e, s = K.errors[1], ""
	if type(e) == "table" then for k, v in e do s ..= tostring(k) .. "=" .. tostring(v) .. " " end else s = tostring(e) end
	check(where .. ": sem erro (" .. #K.errors .. ")", false, s:sub(1, 700)) table.clear(K.errors)
end
local function save(d, name) if out then local p = d.root(d.me).CFrame.Position d.cam.CFrame = rb.CFrame.lookAt(p + V3.new(0, 15, 24), p + V3.new(0, 2, 0)) A.save(d, out .. "/" .. name .. ".html", Tela.world(d, "#7f9f6c,#5f8a58 60%")) end end

-- ===== nada por cima de nada =====
local function hits(a, b, slack) return math.min(a.x + a.w, b.x + b.w) - math.max(a.x, b.x) > slack and math.min(a.y + a.h, b.y + b.h) - math.max(a.y, b.y) > slack end
-- o que se vê de cada peça: texto pela largura de verdade
local function ink(o)
	local r = Tela.rect[o]
	if not r or o.Visible == false then return nil end
	if o.ClassName == "TextLabel" then
		if o.Text == "" or (o.TextTransparency or 0) > 0.9 then return nil end
		local n, w = Tela.lines(o.Text, o.TextSize * r.k, o.Font.Name, if o.TextWrapped then r.w else 1e6)
		local h = n * o.TextSize * r.k
		local ax, ay = o.TextXAlignment and o.TextXAlignment.Name or "Center", o.TextYAlignment and o.TextYAlignment.Name or "Center"
		w = math.min(w, r.w)
		return { x = if ax == "Center" then r.x + (r.w - w) / 2 elseif ax == "Right" then r.x + r.w - w else r.x, y = if ay == "Top" then r.y elseif ay == "Bottom" then r.y + r.h - h else r.y + (r.h - h) / 2, w = w, h = h }
	end
	if o.ClassName == "Frame" and o.Name ~= "Px" and o.Name ~= "Hi" and o.Name ~= "Lo" and o.Name ~= "Veil" then return r end
	if o.ClassName == "TextButton" then return r end
	return nil
end
-- os quadros que moram na tela: cada um com o lugar dele
local function blocks(d)
	Tela.layout(d)
	local l = {}
	local function add(n, o) local r = o and Tela.shown(o) if r then table.insert(l, { n = n, r = r }) end end
	local hud = d.pg:FindFirstChild("WorldHud")
	for _, c in hud:GetChildren() do if c.ClassName == "Frame" and c.Name ~= "Leaving" then
		if c.Size.X.Offset == 196 then for _, q in c:GetChildren() do if q.Name ~= "Below" then add("painel", q) else for _, z in q:GetChildren() do add("plaquinha", z) end end end elseif c.Visible then
			-- a faixa do nome some nas pontas: conta o que está escrito nela
			for _, q in c:GetChildren() do if q.ClassName == "TextLabel" then local r = ink(q) if r then table.insert(l, { n = "nome do lugar", r = r }) end end end
		end
	end end
	for _, c in d.pg.Steps:GetChildren() do
		if c.Name == "Start" then table.insert(l, { n = "passo:Start", r = ink(c) or { x = 300, y = 9, w = 1, h = 1 } }) -- só o número, sem o vazio em volta
		elseif c.Name ~= "Fly" and c.Name ~= "Leaving" and c.ClassName ~= "UIScale" then add("passo:" .. c.Name, c) end
	end
	for _, b in d.pg.Hub:GetChildren() do if b.ClassName == "TextButton" then add("Menu", b) end end
	local side = d.pg:FindFirstChild("KeepsakeSide") if side then for _, c in side:GetChildren() do if c.ClassName == "TextButton" then add("Lembrancas", c) end end end
	local t = d.pg:FindFirstChild("Toasts") if t then for _, c in t:GetChildren() do if c.ClassName == "Frame" then add("aviso", c) end end end
	return l
end
local function inside(name, f)
	local list = {}
	local box = Tela.rect[f]
	for _, c in f:GetChildren() do if c.ClassName == "Frame" or c.ClassName == "TextLabel" or c.ClassName == "TextButton" then local r = ink(c) if r then table.insert(list, { o = c, r = r }) end end end
	for i, a in list do
		if a.r.x < box.x - 1 or a.r.y < box.y - 1 or a.r.x + a.r.w > box.x + box.w + 1 or a.r.y + a.r.h > box.y + box.h + 1 then check(name .. ": dentro do quadro", false, a.o.Name .. " " .. tostring(a.o.Text)) end
		for j = i + 1, #list do local b = list[j] if hits(a.r, b.r, 2.5) then check(name .. ": nada por cima", false, ("%s [%s] x %s [%s]"):format(a.o.Name, tostring(a.o.Text), b.o.Name, tostring(b.o.Text))) end end
	end
	ok += 1
end
local function num(r) return (" %d,%d %dx%d"):format(r.x, r.y, r.w, r.h) end
local function measure(d, name)
	local l = blocks(d)
	local v = d.cam.ViewportSize
	for i, a in l do
		if a.r.x < -1 or a.r.y < -1 or a.r.x + a.r.w > v.X + 1 or a.r.y + a.r.h > v.Y + 1 then check(name .. ": cabe na tela", false, a.n) end
		-- os botões de andar e de pular moram nos dois cantos de baixo. Com a letra em 1,3 o painel entra uns 12 px nesse canto; ele não recebe toque
		if a.n:find("^passo") or a.n == "painel" then for _, z in { { x = 0, y = v.Y - 130, w = 150, h = 130 }, { x = v.X - 130, y = v.Y - 130, w = 130, h = 130 } } do if hits(a.r, z, if a.n == "painel" and name:find("^1.3") then 14 else 3) then check(name .. ": canto de andar livre", false, a.n .. num(a.r)) end end end
		for j = i + 1, #l do if hits(a.r, l[j].r, 1) then check(name .. ": um quadro por cima do outro", false, a.n .. num(a.r) .. " x " .. l[j].n .. num(l[j].r)) end end
	end
	for _, e in Tela.audit(d, { Steps = true, StepAsk = true, WorldHud = true }) do check(name .. ": vistoria", false, e) end
	for _, c in d.pg.Steps:GetChildren() do if c.ClassName == "Frame" and c.Name ~= "Fly" and c.Name ~= "Leaving" then inside(name, c) end end
	ok += 1
end

local S, R, H, V, Text, Story
local function device(o)
	o.players = o.players or { { level = 12, deck = { "brasinha", "bolha", "zunido" }, past = "pescador" } }
	local d = A.new(o)
	S, R = d.req(d.RS.Shared.Configs.Steps), d.req(d.RS.Shared.Logic.StepRules)
	Text, Story = d.req(d.RS.Shared.Configs.Text), d.req(d.RS.Shared.Configs.Story)
	H, V = d.mod.WorldHud, d.mod.StepView
	d.me.slot.road = { seen = {}, last = 0 }
	d.me.slot.id = d.me.slot.id or "a"
	d.me.slot.keep = { have = { "spark" }, offer = {}, wins = 0, picks = 1 }
	d.me.account.settings.language = o.lang or "pt"
	for _, f in { "Creatures", "Happenings" } do X.flags.set(f, false) end
	return d
end
local function push(d, s) d.G.Data.push(d.me) run(s or 0.5) end
-- a pessoa está no passo id, com n partes feitas
local function at(d, id, n)
	local s, def = d.me.slot, S.ById[id]
	s.lume, s.stats.bossWins = def.chapter - 1, {}
	for i = 1, def.chapter - 1 do s.stats.bossWins["boss" .. i] = 1 end
	s.contracts = {} for _, c in Story.Order do s.contracts[c] = { state = "done", clues = {}, ending = "talk" } end
	s.steps = {}
	for _, q in S.Order do if q == id then break end s.steps[q] = S.ById[q].total end
	s.steps[id] = n
	check("a vez e de " .. id, R.current(s) == id, R.current(s))
	d.go(d.me, def.places[1] + V3.new(20, 3, 20))
	push(d)
end
local function send(d, id, what, m) m = m or {} m.id, m.what, m.total = id, what, S.ById[id].total m.n = m.n or d.me.slot.steps[id] or 0 d.me.hear("Step", m) end
local function up(d, name) Tela.layout(d) local f = d.pg.Steps:FindFirstChild(name) return f ~= nil and Tela.shown(f) ~= nil and f or nil end
local function empty(d) for _, c in d.pg.Steps:GetChildren() do if c.ClassName ~= "UIScale" then return false, c.Name end end return d.pg:FindFirstChild("StepAsk") == nil and d.pg:FindFirstChild("StepDie") == nil end
local function clean(d, where) run(0.6) local e, n = empty(d) check(where .. ": nada sobrou", e, n) check(where .. ": a tela e da pessoa", d.me:GetAttribute("Dialog") == nil) end
local function acts(d, what) local l = {} for _, e in d.log do if e.kind == "fire" and e[1] == "StepAct" and (not what or e[2].what == what) then table.insert(l, e[2]) end end return l end
local function slots(d) local n, full = 0, 0 for i = 1, 6 do local s = named(d.pg.Steps, "Slot" .. i) if s then n += 1 for _, c in s:GetChildren() do if c.Name == "Icon" then full += 1 break end end end end return n, full end
-- uma cor aparece dentro de uma peça?
local function has(o, color) for _, c in o:GetChildren() do if c.ClassName == "Frame" and (c.BackgroundTransparency or 0) < 1 and c.BackgroundColor3 == color then return true end if has(c, color) then return true end end return false end

for _, size in if only then {} else { { 666, 374 }, { 1334, 750 } } do for _, lang in { "pt", "en" } do
	local en = lang == "en"
	local tag = size[1] .. " " .. lang .. " "
	local d = device({ w = size[1], h = size[2], lang = lang, touch = size[1] < 1000 })
	run(2)
	d.go(d.me, V3.new(-20, 3, -20)) push(d, 6)
	-- ===== o painel em cada passo e em cada parte =====
	for _, id in S.Order do
		local def = S.ById[id]
		for n = 0, def.total - 1 do
			at(d, id, n) run(0.3)
			local name = tag .. id .. " " .. n
			local a, b, g, why, step = H.goal(d.me.slot, d.root(d.me).CFrame.Position)
			check(name .. ": titulo, linha, lugar e porque", a == def.title[lang] and b ~= nil and not b:find("%%") and g == R.place(id, n) and why == def.why[lang] and step == id, tostring(a) .. "/" .. tostring(b))
			check(name .. ": na tela", said(d, a) and said(d, why))
			measure(d, name)
			local p = named(d.pg.WorldHud, "Parts")
			inside(name .. " painel", p.Parent)
			local pics = 0
			for _, c in p:GetChildren() do if c.Name == "Icon" or c.Name == "Piece" or c.Name == "Round" then pics += 1 end end
			if def.vane or def.total > 1 then
				check(name .. ": desenho de cada parte", p.Visible and pics == (if def.vane then 5 else def.total), pics)
				check(name .. ": a da vez pisca", named(p, "Halo") ~= nil)
			else check(name .. ": sem desenho de partes", not p.Visible) end
			if n == math.min(2, def.total - 1) then save(d, ("painel_%s_%d_%s"):format(id, size[1], lang)) end
		end
	end
	errs(tag .. "painel")
	-- cataventos prontos giram; os outros, não
	at(d, "vento", 0) run(0.5)
	local function angles() local l = {} for _, c in named(d.pg.WorldHud, "Parts"):GetChildren() do if c.Name == "Icon" then table.insert(l, c.Rotation) end end return l end
	local r0 = angles() run(0.4) local r1 = angles()
	check(tag .. "os dois prontos giram, os outros nao", r0[1] ~= r1[1] and r0[2] ~= r1[2] and r0[3] == r1[3] and r0[4] == r1[4] and r0[5] == r1[5])
	-- o papel fugiu: a seta vai para onde ele pousou, e volta quando o passo recomeça
	at(d, "mapa", 1)
	local from = V3.new(120, 3, 20)
	send(d, "mapa", "hop", { i = 2, from = S.ById.mapa.places[2], to = S.ById.mapa.hops[2], secs = 1.6 }) run(0.3)
	check(tag .. "papel fugiu: a seta vai atras", select(3, H.goal(d.me.slot, from)) == S.ById.mapa.hops[2])
	d.me.slot.steps.mapa = 2 check(tag .. "o terceiro nao fugiu", select(3, H.goal(d.me.slot, from)) == S.ById.mapa.places[3])
	d.me.slot.steps.mapa = 1 send(d, "mapa", "start", { fresh = false }) run(0.5)
	check(tag .. "voltou ao jogo: o papel esta no lugar dele", select(3, H.goal(d.me.slot, from)) == S.ById.mapa.places[2])
	clean(d, tag .. "voltar no meio do passo nao toca a cena")
	-- ===== passo novo =====
	for _, id in S.Order do
		at(d, id, 0) send(d, id, "start", { fresh = true })
		check(tag .. id .. ": a faixa aparece", wait_(function() return up(d, "NewStep") end, 3) ~= nil) run(0.5)
		check(tag .. id .. ": com nome e porque", said(d, S.ById[id].title[lang]) and said(d, S.ById[id].why[lang]))
		measure(d, tag .. id .. " faixa") save(d, ("faixa_%s_%d_%s"):format(id, size[1], lang))
		check(tag .. id .. ": e curta", wait_(function() return up(d, "NewStep") == nil end, 4) ~= nil)
		clean(d, tag .. id .. " faixa") send(d, id, "off", { why = "gone" }) run(0.2)
	end
	errs(tag .. "faixa")
	-- ===== mapa =====
	at(d, "mapa", 0) send(d, "mapa", "start", { fresh = false }) run(0.3)
	for i = 1, 5 do
		d.me.slot.steps.mapa = math.min(i, 4) send(d, "mapa", "touch", { i = i, n = i }) push(d, 0.1)
		local t0 = W.clock
		check(tag .. "mapa " .. i .. " abre", wait_(function() return up(d, "Chart") end, 1) ~= nil) run(1.6)
		local n = 0 for k = 1, 5 do if named(d.pg.Steps, "Piece" .. k) then n += 1 end end
		check(tag .. "mapa " .. i .. ": os pedacos ate aqui", n == i, n)
		check(tag .. "mapa " .. i .. ": o X so no fim", (named(d.pg.Steps, "Doodle_cross") ~= nil) == (i == 5))
		measure(d, tag .. "mapa " .. i) save(d, ("mapa%d_%d_%s"):format(i, size[1], lang))
		wait_(function() return up(d, "Chart") == nil end, 5)
		check(tag .. "mapa " .. i .. ": some sozinho", W.clock - t0 < (if i == 5 then 4.3 else 3.1) and W.clock - t0 > 2.3, W.clock - t0)
		clean(d, tag .. "mapa " .. i)
	end
	errs(tag .. "mapa")
	-- ===== pedras e melodia =====
	for _, id in { "pedras", "melodia" } do
		at(d, id, 0) send(d, id, "start", { fresh = false }) run(0.2)
		local seq = if id == "melodia" then S.Melody else { 2, 4, 1, 3 }
		send(d, id, "show", { round = 1, seq = seq, lead = 0.8, gap = 0.55, why = "new" }) run(0.5)
		check(tag .. id .. ": Olhe", said(d, if en then "Watch" else "Olhe"))
		measure(d, tag .. id .. " olhe") save(d, ("%s_olhe_%d_%s"):format(id, size[1], lang))
		local n, full = slots(d) check(tag .. id .. ": um lugar por nota, vazio", n == #seq and full == 0, n .. " " .. full)
		-- em nenhum instante da mostra a faixa entrega a resposta
		local leak = false
		for _ = 1, math.ceil((0.8 + #seq * 0.55) / 0.05) do run(0.05) local _, q = slots(d) if q > 0 then leak = true end for _, c in H.NoteColors do if has(named(d.pg.Steps, "Tune"), c) then leak = true end end end
		check(tag .. id .. ": nunca mostra a resposta", not leak)
		send(d, id, "play", { round = 1, of = #seq }) run(0.4)
		check(tag .. id .. ": Sua vez", said(d, if en then "Your turn" else "Sua vez") and not said(d, if en then "Watch" else "Olhe"))
		for k = 1, 2 do send(d, id, "good", { i = seq[k], k = k, of = #seq, by = 1 }) run(0.4) end
		_, full = slots(d) check(tag .. id .. ": duas certas, dois lugares cheios", full == 2, full)
		check(tag .. id .. ": na cor da pedra certa", has(named(d.pg.Steps, "Slot1"), H.NoteColors[seq[1]]) and has(named(d.pg.Steps, "Slot2"), H.NoteColors[seq[2]]))
		measure(d, tag .. id .. " sua vez") save(d, ("%s_vez_%d_%s"):format(id, size[1], lang))
		send(d, id, "bad", { i = 1, misses = 1, by = 1 }) run(0.6)
		_, full = slots(d) check(tag .. id .. ": errou, murcha", full == 0 and said(d, if en then "Again" else "De novo"))
		measure(d, tag .. id .. " errou") save(d, ("%s_errou_%d_%s"):format(id, size[1], lang))
		send(d, id, "show", { round = 1, seq = seq, lead = 0.8, gap = 0.55, why = "again" }) run(0.5)
		check(tag .. id .. ": e volta", said(d, if en then "Watch" else "Olhe"))
		run(3.4) send(d, id, "play", { round = 1, of = #seq }) run(0.1)
		for k, i in seq do send(d, id, "good", { i = i, k = k, of = #seq, by = 1 }) run(0.2) end
		send(d, id, "touch", { i = 1, n = 1, by = 1 }) run(0.6)
		_, full = slots(d) check(tag .. id .. ": completa", full == #seq and said(d, if en then "Yes!" else "Isso!"), full)
		measure(d, tag .. id .. " completa")
		if id == "pedras" then
			send(d, id, "show", { round = 2, seq = { 1, 2, 3, 4, 1 }, lead = 0.8, gap = 0.55, why = "next" }) run(0.5)
			check(tag .. "segunda rodada: cinco lugares", slots(d) == 5)
			send(d, id, "off", { why = "far" }) clean(d, tag .. "pedras, foi embora")
		else
			d.me.slot.steps.melodia = 2
			send(d, id, "done", { n = 2, xp = 300, gold = 0, seals = 0, gift = false, vane = 5, note = 1, level = 12, ups = 0 }) push(d, 0.1)
			check(tag .. "melodia: o cartao vem depois da faixa", wait_(function() return up(d, "StepDone") end, 4) ~= nil and up(d, "Tune") == nil)
			wait_(function() return up(d, "StepDone") == nil end, 6) clean(d, tag .. "melodia, fim")
		end
	end
	errs(tag .. "pedras")
	-- ===== corrida =====
	at(d, "corrida", 0) send(d, "corrida", "start", { fresh = false }) run(0.2)
	send(d, "corrida", "race", { secs = 20, lead = 1, of = 3, tries = 0, by = 1 }) run(0.05)
	local seen, shot = {}, false
	for _ = 1, 40 do
		run(0.05)
		local b = named(d.pg.Steps, "Start")
		if b then seen[b.Text] = W.clock end
		if b and b.Text == "2" and not shot then shot = true run(0.3) measure(d, tag .. "largada") save(d, ("largada_%d_%s"):format(size[1], lang)) end
	end
	check(tag .. "3, 2, 1, VAI", seen["3"] and seen["2"] and seen["1"] and seen[if en then "GO!" else "VAI!"] and seen["3"] < seen["2"] and seen["2"] < seen["1"])
	check(tag .. "e sai da frente", named(d.pg.Steps, "Start") == nil)
	local fill = named(d.pg.Steps, "Fill")
	local w0 = fill.Size.X.Scale run(4) check(tag .. "a barra encurta", fill.Size.X.Scale < w0 - 0.15 and fill.Size.X.Scale > 0.5, fill.Size.X.Scale)
	send(d, "corrida", "good", { i = 1, k = 1, of = 3, by = 1 }) run(0.6)
	check(tag .. "uma argola", has(named(d.pg.Steps, "Ring1"), d.UI.T.accent) and not has(named(d.pg.Steps, "Ring2"), d.UI.T.accent))
	measure(d, tag .. "corrida") save(d, ("corrida_%d_%s"):format(size[1], lang))
	run(9.9)
	check(tag .. "ultimos 5 s: vira blocos", named(d.pg.Steps, "Fill").Visible == false and named(d.pg.Steps, "Block") ~= nil)
	measure(d, tag .. "corrida no fim") save(d, ("corrida_fim_%d_%s"):format(size[1], lang))
	local function left() local n = 0 for _, c in named(d.pg.Steps, "Clock"):GetChildren() do if c.Name == "Block" then n += 1 end end return n end
	local b0 = left() run(2) local b1 = left()
	check(tag .. "um cai por segundo", b0 - b1 == 2, b0 .. " " .. b1)
	send(d, "corrida", "late", { tries = 1, secs = 25 }) run(0.4)
	check(tag .. "nao deu: diz o tempo da proxima", said(d, "25 s")) measure(d, tag .. "corrida, nao deu") save(d, ("corrida_tarde_%d_%s"):format(size[1], lang))
	run(3) clean(d, tag .. "corrida")
	send(d, "corrida", "race", { secs = 25, lead = 1, of = 3, tries = 1, by = 1 }) run(2) check(tag .. "corre de novo", up(d, "Race") ~= nil)
	send(d, "corrida", "off", { why = "far" }) clean(d, tag .. "corrida, foi embora")
	errs(tag .. "corrida")
	-- ===== a pergunta do vento =====
	at(d, "vento", 0) send(d, "vento", "start", { fresh = false }) run(0.3)
	local before = #acts(d, "wait")
	send(d, "vento", "ask") run(0.8)
	check(tag .. "a janela abre e e dona da tela", d.pg:FindFirstChild("StepAsk") ~= nil and d.me:GetAttribute("Dialog") == true)
	local vo = S.ById.vento.options
	check(tag .. "a pergunta e as tres respostas", said(d, S.ById.vento.say.ask[1][lang]) and said(d, vo[1].label[lang]) and said(d, vo[2].label[lang]) and said(d, vo[3].label[lang]))
	-- pescador: +2 em Reflexo, nada em Espírito
	check(tag .. "a chance de cada uma", said(d, if en then "10 in 20 chance" else "Chance de 10 em 20") and said(d, if en then "12 in 20 chance  ·  +2 " else "Chance de 12 em 20  ·  +2 ") and said(d, "11+") and said(d, "9+"), named(d.pg, "Answer2") and named(named(d.pg, "Answer2"), "Odds").Text)
	measure(d, tag .. "pergunta") inside(tag .. "pergunta", named(d.pg, "Ask"))
	for i = 1, 3 do inside(tag .. "resposta " .. i, named(d.pg, "Answer" .. i)) end
	save(d, ("pergunta_%d_%s"):format(size[1], lang))
	check(tag .. "a propria pergunta nao segura o passo", #acts(d, "wait") == before, #acts(d, "wait") - before)
	d.click(named(d.pg, "Answer1")) d.click(named(d.pg, "Answer1")) d.click(named(d.pg, "Answer3")) run(0.2)
	local l = acts(d, "answer") check(tag .. "responde uma vez so", #l == 1 and l[1].i == 1 and l[1].id == "vento", #l)
	send(d, "vento", "roll", { i = 1, roll = 4, need = 11, ok = false, bonus = 0, secs = 3.2 }) run(0.6)
	check(tag .. "o dado rola e a janela sai", d.pg:FindFirstChild("StepAsk") == nil and d.pg:FindFirstChild("StepDie") ~= nil and d.me:GetAttribute("Dialog") == true)
	run(1.4) check(tag .. "o dado para no numero", said(d, "4") and said(d, if en then "Not this time" else "Não foi desta vez")) save(d, ("dado_%d_%s"):format(size[1], lang))
	run(1.2) send(d, "vento", "hat", { i = 1, pos = S.ById.vento.hat })
	check(tag .. "a fala do resultado", wait_(function() return said(d, vo[1].bad[lang]) end, 3) ~= nil) run(0.4)
	measure(d, tag .. "fala") save(d, ("fala_%d_%s"):format(size[1], lang))
	check(tag .. "a seta vai atras do chapeu", select(3, H.goal(d.me.slot, from)) == S.ById.vento.hat)
	run(3) clean(d, tag .. "depois do dado") measure(d, tag .. "painel do chapeu") save(d, ("chapeu_%d_%s"):format(size[1], lang))
	-- fecha sem responder
	send(d, "vento", "off", { why = "far" }) run(0.3) send(d, "vento", "ask") run(0.8)
	d.press("Cancel") run(0.6) check(tag .. "da para fechar", #acts(d, "close") == 1, #acts(d, "close")) clean(d, tag .. "fechou")
	send(d, "vento", "ask") run(0.8) d.press("Slot3") run(0.2) l = acts(d, "answer") check(tag .. "responde pela tecla 3", #l == 2 and l[2].i == 3, #l)
	d.me.slot.steps.vento = 1
	send(d, "vento", "done", { n = 1, how = "answer", i = 3, xp = 300, gold = 40, seals = 0, gift = false, vane = 3, note = 2, level = 13, ups = 1 }) push(d, 0.1)
	check(tag .. "acabou: a janela sai e vem o cartao", wait_(function() return up(d, "StepDone") end, 4) ~= nil and d.pg:FindFirstChild("StepAsk") == nil) run(0.45)
	check(tag .. "com a fala boa, o premio e o nivel", said(d, vo[3].good[lang]) and said(d, "+300 XP") and said(d, "+40") and said(d, if en then "Level 13!" else "Nível 13!"))
	measure(d, tag .. "cartao do vento") save(d, ("cartao_vento_%d_%s"):format(size[1], lang))
	local n3 = named(d.pg.Steps, "Note3") check(tag .. "a nota ainda esta apagada", n3 and not has(n3, H.NoteColors[S.Melody[3]]))
	run(1.2) check(tag .. "e acende no lugar dela", n3 and has(n3, H.NoteColors[S.Melody[3]])) save(d, ("cartao_nota_%d_%s"):format(size[1], lang))
	run(4) clean(d, tag .. "cartao do vento")
	errs(tag .. "vento")
	-- ===== o cartao de cada passo, esperando o filme =====
	for _, id in S.Order do
		local def = S.ById[id]
		at(d, id, def.total - 1) send(d, id, "start", { fresh = false }) run(0.2)
		d.me.slot.steps[id] = def.total
		send(d, id, "done", { n = def.total, xp = def.give.xp, gold = def.give.gold or 0, seals = def.give.seals or 0, gift = def.gift == true, vane = def.vane, note = def.note, level = 12, ups = 0 })
		run(0.1) d.me:SetAttribute("Cinema", true) push(d, 2)
		check(tag .. id .. ": o cartao espera o filme", up(d, "StepDone") == nil)
		d.me:SetAttribute("Cinema", nil)
		check(tag .. id .. ": e vem depois", wait_(function() return up(d, "StepDone") end, 2) ~= nil) run(0.4)
		check(tag .. id .. ": diz o premio", said(d, ("+%d XP"):format(def.give.xp)))
		measure(d, tag .. id .. " cartao") save(d, ("cartao_%s_%d_%s"):format(id, size[1], lang))
		local t0 = W.clock wait_(function() return up(d, "StepDone") == nil end, 5) check(tag .. id .. ": curto", W.clock - t0 < 3.6, W.clock - t0)
		clean(d, tag .. id .. " cartao")
	end
	errs(tag .. "cartao")
	-- com um aviso rápido na tela, a faixa desce
	at(d, "pedras", 0) send(d, "pedras", "start", { fresh = false }) run(0.2)
	send(d, "pedras", "show", { round = 1, seq = { 1, 2, 3 }, lead = 0.8, gap = 0.55, why = "new" }) run(0.5)
	d.UI.toast("Um aviso qualquer que chegou no meio da rodada, comprido o bastante", nil, 4) run(1) measure(d, tag .. "aviso por cima")
	send(d, "pedras", "off", { why = "gone" }) run(4)
	clean(d, tag .. "tudo")
	errs(tag .. "fim")
end end

-- ===== o que interrompe =====
if not only then
	local d = device({ w = 666, h = 374 })
	run(8)
	at(d, "pedras", 0) send(d, "pedras", "start", { fresh = false }) run(0.6)
	local n0 = #acts(d, "wait")
	-- conversa abre e fecha: um aviso de cada, sem repetir
	d.me:SetAttribute("Dialog", true) run(3) local l = acts(d, "wait")
	check("tela aberta: avisa uma vez", #l == n0 + 1 and l[#l].on == true and l[#l].id == "pedras", #l - n0)
	d.me:SetAttribute("Dialog", nil) d.me:SetAttribute("Telling", true) run(0.1) d.me:SetAttribute("Telling", nil) d.me:SetAttribute("Cinema", true) run(0.1) d.me:SetAttribute("Cinema", nil) run(2)
	l = acts(d, "wait") check("uma tela puxou outra: um aviso so no fim", #l == n0 + 2 and l[#l].on == false, #l - n0)
	for _, a in { "MenuOpen", "Telling", "Cinema" } do
		d.me:SetAttribute(a, true) run(0.7) l = acts(d, "wait") check(a .. " tambem avisa", #l > 0 and l[#l].on == true)
		d.me:SetAttribute(a, nil) run(0.8) l = acts(d, "wait") check(a .. " fechou", #l > 0 and l[#l].on == false)
	end
	-- piscando sem parar: dentro do limite de 6 pedidos a cada 2 s
	n0 = #acts(d, "wait") for i = 1, 40 do d.me:SetAttribute("Dialog", if i % 2 == 1 then true else nil) run(0.05) end check("piscando, poucos pedidos", #acts(d, "wait") - n0 <= 5, #acts(d, "wait") - n0) run(1)
	l = acts(d, "wait") check("e termina solto", l[#l].on == false)
	-- a conversa que vira luta: o "fechou" sai depois dela
	d.me:SetAttribute("Dialog", true) run(0.7) d.me:SetAttribute("InBattle", "x") run(0.2) d.me:SetAttribute("Dialog", nil) n0 = #acts(d, "wait") run(2) check("na luta ninguem escuta: nao manda", #acts(d, "wait") == n0)
	d.me:SetAttribute("InBattle", nil) run(1) l = acts(d, "wait") check("acabou a luta: solta", l[#l].on == false)
	-- luta, conversa, menu e cena por cima: a faixa sai na hora
	for _, a in { "InBattle", "Dialog", "MenuOpen", "Cinema" } do
		send(d, "pedras", "show", { round = 1, seq = { 1, 2, 3 }, lead = 0.8, gap = 0.55, why = "new" }) run(0.6) check("faixa antes de " .. a, up(d, "Tune") ~= nil)
		d.me:SetAttribute(a, if a == "InBattle" then "x" else true) run(0.05) check(a .. " por cima: a faixa sai na hora", (empty(d)))
		send(d, "pedras", "show", { round = 1, seq = { 1, 2, 3 }, lead = 0.8, gap = 0.55, why = "new" }) run(0.4) check(a .. ": nada aparece por cima", (empty(d)))
		d.me:SetAttribute(a, nil) run(1)
	end
	-- a janela da pergunta e a luta
	at(d, "vento", 0) send(d, "vento", "start", { fresh = false }) run(0.2) send(d, "vento", "ask") run(0.6)
	d.me:SetAttribute("InBattle", "x") run(0.2) check("luta por cima da pergunta: fecha", d.pg:FindFirstChild("StepAsk") == nil and d.me:GetAttribute("Dialog") == nil) d.me:SetAttribute("InBattle", nil) run(0.5)
	send(d, "vento", "ask") run(0.6) send(d, "vento", "roll", { i = 1, roll = 15, need = 11, ok = true, bonus = 0, secs = 3.2 }) run(0.5) send(d, "vento", "off", { why = "gone" }) clean(d, "o dado parou no meio")
	-- luta perdida
	at(d, "bau", 0) send(d, "bau", "start", { fresh = true }) run(1.2) check("faixa do bau", up(d, "NewStep") ~= nil) d.me:SetAttribute("InBattle", "x") run(0.1) check("a luta tira a faixa", (empty(d))) d.me:SetAttribute("InBattle", nil) send(d, "bau", "lost", { how = "Defeat" }) clean(d, "luta perdida")
	-- vencer: o cartão espera o painel da luta (Arena)
	d.me.slot.steps.bau = 1 d.me:SetAttribute("Arena", true) send(d, "bau", "done", { n = 1, xp = 300, gold = 150, seals = 2, gift = true, vane = 4, note = 4, level = 12, ups = 0 }) push(d, 9)
	check("com o painel da luta aberto, espera", (empty(d))) check("e a janela de Lembranca tambem", d.pg:FindFirstChild("Keepsakes") == nil)
	d.me:SetAttribute("Arena", nil) check("fechou: o cartao vem", wait_(function() return up(d, "StepDone") end, 2) ~= nil) run(0.5) save(d, "cartao_bau")
	check("enquanto a festa do mapa dura, a Lembranca espera", (d.me:GetAttribute("HapEnd") or 0) > W.clock)
	wait_(function() return up(d, "StepDone") == nil end, 5) wait_(function() return d.me:GetAttribute("StepParty") == nil end, 16) run(0.4) check("e a vez passa para a Lembranca", (d.me:GetAttribute("HapEnd") or 0) <= W.clock)
	-- a barra e a bolsa esperam o prêmio pousar
	at(d, "socorro", 0) send(d, "socorro", "start", { fresh = false }) d.me.slot.gold = 100 push(d, 1)
	local function bag() for _, x in find(d.pg.WorldHud, "TextLabel") do if x.Text == "100" or x.Text == "250" then return x.Text end end return nil end
	check("bolsa antes", bag() == "100", bag())
	d.me.slot.steps.socorro = 1 send(d, "socorro", "done", { n = 1, xp = 120, gold = 150, seals = 0, gift = false, level = 12, ups = 0 }) run(0.1) d.me.slot.gold = 250 push(d, 0.4)
	check("o ouro ainda esta voando", bag() == "100", bag()) run(1.8) check("pousou: a bolsa sobe", bag() == "250", bag())
	run(3) clean(d, "voo")
	-- trocar de aventura no meio
	at(d, "pedras", 0) send(d, "pedras", "start", { fresh = false }) run(4) send(d, "pedras", "show", { round = 1, seq = { 1, 2, 3 }, lead = 0.8, gap = 0.55, why = "new" }) run(0.5)
	check("faixa na tela", up(d, "Tune") ~= nil) d.me.slot.id = "outra" d.me.slot.steps = {} for _, q in S.Order do d.me.slot.steps[q] = S.ById[q].total end push(d, 0.8) clean(d, "trocou de aventura")
	n0 = #acts(d) d.me:SetAttribute("Dialog", true) run(1) d.me:SetAttribute("Dialog", nil) run(1) check("sem passo da vez, nada para avisar", #acts(d) == n0)
	-- chave desligada
	at(d, "corrida", 0) X.flags.set("Steps", false) local a, _, _, _, step = H.goal(d.me.slot, V3.new(0, 3, 0)) check("chave desligada: o painel segue sem os passos", step == nil and a ~= S.ById.corrida.title.pt, a) push(d, 1) check("sem desenho de partes", named(d.pg.WorldHud, "Parts").Visible == false) X.flags.set("Steps", true)
	-- Menos efeitos
	d.me.account.settings.lowFx = true at(d, "mapa", 4) send(d, "mapa", "start", { fresh = true }) run(1.5) check("Menos efeitos: a faixa vem", up(d, "NewStep") ~= nil) run(4)
	send(d, "mapa", "touch", { i = 5, n = 5 }) run(2) check("e o mapa nao treme", named(d.pg.Steps, "Sheet") ~= nil and (named(d.pg.Steps, "Sheet").Rotation or 0) == 0) run(5) d.me.account.settings.lowFx = false push(d)
	-- lixo na rede
	for _, m in { "x", { id = "nada", what = "start" }, { id = "pedras" }, { id = "pedras", what = "show" }, { id = "pedras", what = "good" }, { id = "vento", what = "roll" }, { id = "corrida", what = "good", k = 9 }, { id = "mapa", what = "touch" }, { id = "vento", what = "hat" } } do d.me.hear("Step", m) end run(4)
	clean(d, "mensagem estragada") errs("interrupcoes")
	-- o rabisco: linhas do mesmo tamanho
	for n, g in V.Doodle do for _, r in g do check("rabisco " .. n, #r == #g[1], r) end end
end

-- ===== o que o painel diz quando falta nível =====
if not only then
	local d = device({ w = 666, h = 374 })
	run(8)
	local s = d.me.slot
	local WC, FC, WCfg = d.req(d.RS.Shared.Configs.Wanted), d.req(d.RS.Shared.Configs.Finds), d.WorldCfg
	at(d, "melodia", 0) s.steps.melodia = 2 s.trainer.level = 12
	s.friendship = {} for npc in Story.Npcs do s.friendship[npc] = { points = 9, claimed = 3, lastTalk = 0 } end
	s.wanted = {} s.finds = {} s.daily = s.daily or {} s.daily.lastClaim = 0
	local here = V3.new(60, 3, 30) d.go(d.me, here) push(d, 1)
	local FOR = "Falta 1 nível para a Ventania"
	local function goal() local a, b, g, n = H.goal(s, here) return a, b, g, n end
	local function good(name, title, why, what)
		local a, b, g, n = goal()
		check(name, a and a:find(title, 1, true) ~= nil and b == (what or FOR) and g ~= nil, tostring(a) .. " / " .. tostring(b))
		if why then check(name .. ": o que fazer la", n and n:find(why, 1, true) ~= nil, n) end
		return a, b, g, n
	end
	-- 1. acontecimento vivo perto
	X.flags.set("Happenings", true)
	d.me.hear("Happening", { s = "on", id = "z", kind = "star", pos = here + V3.new(30, 0, 0), secs = 60, fall = 1 }) run(2)
	good("1. acontecimento", "Caiu uma estrela") run(1) measure(d, "falta nivel, acontecimento") save(d, "falta_acontecimento")
	check("longe demais, nao", select(1, H.goal(s, V3.new(-200, 3, -200))) ~= "Caiu uma estrela")
	d.me.hear("Happening", { s = "off" }) run(1) X.flags.set("Happenings", false)
	-- 2. favor pronto
	s.friendship.mara = { points = 0, claimed = 0, lastTalk = 0, quest = { n = 99, at = os.time() } }
	good("2. favor pronto", Story.Npcs.mara.quests[1].title.pt, "Conte para Mara")
	-- 3. cartaz
	s.friendship.mara = { points = 9, claimed = 3, lastTalk = 0 }
	local a, _, g, n = good("3. cartaz", "")
	local id for q, w in WC.Posters do if g == w.pos then id = q end end
	check("e um cartaz aberto, com o caminho dele", id ~= nil and WC.Posters[id].where.pt == n, a)
	check("de dia, o da noite nao", id ~= "escuro") push(d, 1) measure(d, "falta nivel, cartaz") save(d, "falta_cartaz")
	if id then s.wanted[id] = true check("capturado: outro cartaz", select(3, goal()) ~= g) end
	s.trainer.level = 1 g = select(3, goal()) check("cartaz forte demais nao entra no nivel 1", g ~= WC.Posters.escuro.pos and g ~= WC.Posters.chumbo.pos) s.trainer.level = 12
	for _, q in WC.Order do s.wanted[q] = true end
	-- 4. favor em andamento, depois quem tem pedido novo
	s.friendship.mara = { points = 0, claimed = 0, lastTalk = 0, quest = { n = 0, at = os.time() } }
	good("4. favor em andamento", Story.Npcs.mara.quests[1].title.pt)
	s.friendship.mara = nil good("4b. pedido novo", "Mara tem um pedido")
	s.friendship.mara = { points = 9, claimed = 3, lastTalk = 0 }
	-- 5. Memória do Dia
	good("5. Memoria do Dia", "Memória do Dia", "Regra nova hoje") push(d, 1) measure(d, "falta nivel, memoria") save(d, "falta_memoria")
	s.daily.lastClaim = math.floor(os.time() / 86400)
	-- 6. achado: só o que ela já viu
	s.id = "novo" H.look(s, V3.new(900, 0, 900))
	a = goal() local secret = false for _, f in FC.List do if a == f.name.pt then secret = true end end check("achado que ninguem viu: segredo", not secret, a)
	H.look(s, FC.ById.horta.pos + V3.new(5, 0, 0))
	good("6. achado ja visto", "Baú da ", "fechado", "Tem algo escondido por aqui")
	for _, f in FC.List do s.finds[f.id] = true end
	-- 7. a área
	local b a, b, g, n = goal()
	local place = false for _, z in WCfg.Zones do if z.name.pt == a then place = true end end
	check("7. so entao o poco, com o nivel que falta", a == "O poço ainda ronca" and b == "Falta 1 nível para a Ventania" and n ~= nil, tostring(a) .. " / " .. tostring(b)) push(d, 1) measure(d, "falta nivel, poco") save(d, "falta_poco")
	d.X.flags.set("Well", false) b = nil a, b, g, n = goal()
	for _, z in WCfg.Zones do if z.name.pt == a then place = true end end
	check("7b. com o poco desligado, o lugar", place and b == "A Ventania espera você no nível 13" and n == nil, tostring(a) .. " / " .. tostring(b)) push(d, 1) measure(d, "falta nivel, area") save(d, "falta_area")
	d.X.flags.set("Well", true)
	-- todos os níveis, chefes e línguas: nunca manda treinar
	local worst = nil
	for _, lang in { "pt", "en" } do Text.lang = lang for boss = 0, 2 do for level = 1, 13 do
		s.trainer.level, s.lume, s.stats.bossWins = level, boss, {} for i = 1, boss do s.stats.bossWins["boss" .. i] = 1 end
		a, b, g, n = goal()
		local all = (tostring(a) .. " " .. tostring(b) .. " " .. (n or "")):lower()
		if not a or not b or a == "" or b == "" or all:find("trein[oea]") or all:find("train") or all:find("can wait") or all:find("que espere") then worst = all end
		check("faz sentido " .. lang .. boss .. " " .. level, b ~= nil and not b:find("%-%d") and not b:find(" 0 "), b)
	end end end Text.lang = "pt"
	check("ninguem manda treinar", worst == nil, worst)
	errs("falta nivel")
end

-- ===== com o servidor de verdade =====
if not only then
	local svc
	local d = device({ w = 666, h = 374, server = function(_, _, srv) svc = srv("Plugins/StepService") srv("Core/Registry").StepService = svc svc.init() K.spawn(svc.start) end })
	local heard = {}
	local plain = d.me.hear
	d.me.hear = function(n, m) if n == "Step" then table.insert(heard, m) end plain(n, m) end
	local function got(what) for i = #heard, 1, -1 do if heard[i].what == what then return heard[i] end end return nil end
	d.go(d.me, V3.new(0, 3, 30)) run(8)
	at(d, "fuga", nil) d.go(d.me, V3.new(0, 3, -10)) push(d, 0.5)
	check("servidor: comeca com a cena", wait_(function() return got("start") ~= nil and up(d, "NewStep") end, 8) ~= nil and got("start").fresh == true)
	run(5)
	for i, p in S.ById.fuga.places do d.go(d.me, p + V3.new(2, 3, 2)) check("tocha " .. i, wait_(function() local t = got("touch") return t and t.i == i end, 4) ~= nil) run(0.4) end
	check("fim: cartao com 60 de XP", wait_(function() return up(d, "StepDone") end, 5) ~= nil and said(d, "+60 XP")) run(4)
	check("e o passo seguinte se apresenta", got("start").id == "socorro" and wait_(function() return up(d, "NewStep") end, 4) ~= nil) run(4) clean(d, "fuga de verdade")
	-- pedras: a pessoa pisa na ordem que viu
	table.clear(heard) at(d, "pedras", 0) d.go(d.me, V3.new(330, 3, 130)) push(d, 1)
	check("pedras comecam", wait_(function() return got("start") end, 8) ~= nil) d.go(d.me, S.ById.pedras.tune.center + V3.new(0, 3, 0))
	check("Olhe", wait_(function() return said(d, "Olhe") end, 4) ~= nil)
	-- no meio da mostra, um menu: o servidor espera e recomeça
	d.me:SetAttribute("MenuOpen", true) check("menu aberto: a rodada para", wait_(function() local o = got("off") return o and o.why == "busy" end, 3) ~= nil) check("e a faixa some", (empty(d)))
	d.me:SetAttribute("MenuOpen", nil) check("fechou: comeca de novo", wait_(function() return up(d, "Tune") end, 5) ~= nil)
	for r = 1, 3 do
		check("rodada " .. r .. ": sua vez", wait_(function() local p = got("play") return p and p.round == r end, 8) ~= nil)
		for _, i in got("show").seq do d.go(d.me, S.ById.pedras.tune.center + V3.new(0, 3, 0)) run(0.35) d.go(d.me, S.ById.pedras.tune.stones[i] + V3.new(0, 3, 0)) run(0.35) end
	end
	check("tres rodadas: acabou", wait_(function() return got("done") end, 3) ~= nil) check("cartao", wait_(function() return up(d, "StepDone") end, 4) ~= nil and said(d, "+180 XP")) run(5) clean(d, "pedras de verdade")
	-- corrida perdida e ganha
	table.clear(heard) at(d, "corrida", 0) d.go(d.me, V3.new(-133, 3, -205)) push(d, 1) wait_(function() return got("start") end, 8)
	d.go(d.me, S.ById.corrida.places[1] + V3.new(0, 3, 0)) check("largada", wait_(function() return up(d, "Race") end, 3) ~= nil)
	check("20 s depois, tarde", wait_(function() return got("late") end, 24) ~= nil) run(0.3) check("diz 25 s", said(d, "25 s")) run(3) clean(d, "tarde de verdade")
	d.go(d.me, V3.new(-133, 3, -205)) run(1) d.go(d.me, S.ById.corrida.places[1] + V3.new(0, 3, 0)) wait_(function() return up(d, "Race") end, 3) run(1.5)
	for i, p in S.ById.corrida.rings do run(1) d.go(d.me, p + V3.new(0, 3, 0)) check("argola " .. i, wait_(function() local q = got("good") return q and q.k == i end, 3) ~= nil) end
	check("chegou", wait_(function() return up(d, "StepDone") end, 4) ~= nil) run(9) clean(d, "corrida de verdade")
	-- o vento, até o fim
	table.clear(heard) at(d, "vento", 0) d.go(d.me, S.ById.vento.places[1] + V3.new(14, 3, 14)) push(d, 1) wait_(function() return got("start") end, 8)
	d.go(d.me, S.ById.vento.places[1] + V3.new(2, 3, 2)) check("pergunta", wait_(function() return d.pg:FindFirstChild("StepAsk") end, 4) ~= nil) run(1)
	d.click(named(d.pg, "Close")) run(1) check("fechou: o servidor soube", got("off") ~= nil and got("off").why == "close") check("fechou: diz como abrir de novo", said(d, "O vento espera. Chame quando quiser.")) run(3) clean(d, "pergunta fechada")
	d.go(d.me, S.ById.vento.places[1] + V3.new(14, 3, 14)) run(1) d.go(d.me, S.ById.vento.places[1] + V3.new(2, 3, 2)) check("ele pergunta de novo", wait_(function() return d.pg:FindFirstChild("StepAsk") end, 4) ~= nil) run(1)
	d.click(named(d.pg, "Answer1")) check("o dado do servidor rola aqui", wait_(function() return d.pg:FindFirstChild("StepDie") end, 2) ~= nil)
	local ro = got("roll") wait_(function() return got("hat") or got("done") end, 6)
	if ro and not ro.ok then check("errou: chapeu", got("hat") ~= nil) run(1) d.go(d.me, S.ById.vento.hat + V3.new(1, 3, 1)) end
	check("vento: cartao", wait_(function() return up(d, "StepDone") end, 6) ~= nil) run(9) clean(d, "vento de verdade")
	local refused = 0 for _, r in X.L.refused do if r.n == "StepAct" then refused += 1 end end check("nenhum pedido recusado", refused == 0, refused)
	errs("servidor de verdade")
end

-- ===== as partes ao mesmo tempo =====
do
	local d = device({ w = 666, h = 374 })
	run(8)
	-- balões do mapa, na ordem em que aparecem
	local spoke, had = {}, {}
	local function hear_()
		for _, x in d.ws:GetDescendants() do
			if x.ClassName == "BillboardGui" and x.Name == "Balloon" and not had[x] then had[x] = true for _, l in find(x, "TextLabel") do if l.Text ~= "" then table.insert(spoke, { t = l.Text, at = W.clock }) end end end
		end
	end
	local function live(s, each) local t = 0 while t < s do run(0.1) t += 0.1 hear_() if each then each() end end end
	local function when(txt) for _, x in spoke do if x.t == txt then return x.at end end return nil end
	-- o vento: a pergunta está na janela; o balão dela não pode sair depois da resposta, nem a mesma frase em dois lugares
	local D = S.ById.vento
	at(d, "vento", 0) d.go(d.me, D.places[1] + V3.new(3, 3, 3)) send(d, "vento", "start", { fresh = false }) live(1)
	send(d, "vento", "ask") live(1.5) d.click(named(d.pg, "Answer2")) live(0.3)
	local reply = W.clock
	send(d, "vento", "roll", { i = 2, roll = 3, need = 9, ok = false, bonus = 2, secs = 3.2 }) live(3.2)
	send(d, "vento", "hat", { i = 2, pos = D.hat })
	local up2d = false
	live(12, function() if said(d, D.options[2].bad.pt) then up2d = true end end)
	check("juntos: o vento não pergunta depois da resposta", (when(D.say.ask[1].pt) or 0) < reply, when(D.say.ask[1].pt))
	check("juntos: a frase do resultado aparece", up2d or when(D.options[2].bad.pt) ~= nil)
	check("juntos: e num lugar só", not (up2d and when(D.options[2].bad.pt) ~= nil))
	check("juntos: a conversa do chapéu sai inteira", when(D.say.hat[1].pt) and when(D.say.hat[2].pt) and when(D.say.hat[3].pt))
	d.me.slot.steps.vento = 1 send(d, "vento", "done", { n = 1, how = "answer", i = 2, xp = 300, gold = 120, seals = 1, gift = false, vane = 3, note = 2, level = 13, ups = 1 }) push(d, 0)
	local card = false
	live(9, function() if up(d, "StepDone") and said(d, D.options[2].good.pt) then card = true end end)
	check("juntos: a fala boa num lugar só", card and when(D.options[2].good.pt) == nil, tostring(card) .. " " .. tostring(when(D.options[2].good.pt)))
	errs("juntos, vento")
	-- a última tocha com o nome de um lugar na tela: o filme espera o nome, e o cartão não pode ser cortado pelo filme
	for _, naming in { 0, 1.2, 2, 3 } do
		at(d, "fuga", 4) d.go(d.me, S.ById.fuga.places[5] + V3.new(3, 3, 3)) send(d, "fuga", "start", { fresh = false }) live(3)
		d.me:SetAttribute("Naming", if naming > 0 then true else nil)
		send(d, "fuga", "touch", { i = 5, n = 5, by = 1 }) d.me.slot.steps.fuga = 5
		send(d, "fuga", "done", { n = 5, xp = 60, gold = 0, seals = 0, gift = false, level = 3, ups = 0 }) push(d, 0)
		local seen, film, t0 = 0, false, W.clock
		for _ = 1, 160 do run(0.1) if W.clock - t0 > naming then d.me:SetAttribute("Naming", nil) end if d.me:GetAttribute("Cinema") then film = true end if up(d, "StepDone") then seen += 0.1 else seen = if seen > 1.9 then seen else 0 end end
		check("juntos: o filme passou, nome por " .. naming .. " s", film)
		check("juntos: e o cartão ficou o tempo dele, nome por " .. naming .. " s", seen > 1.9, seen)
	end
	errs("juntos, fuga")
	-- painel da luta aberto por meio minuto: ao fechar, primeiro o cartão, depois a escolha da Lembrança
	at(d, "bau", 0) send(d, "bau", "start", { fresh = false }) run(1)
	d.me:SetAttribute("Arena", true) d.me.slot.steps.bau = 1
	send(d, "bau", "done", { n = 1, xp = 300, gold = 150, seals = 2, gift = true, vane = 4, note = 4, level = 12, ups = 0 })
	d.me.slot.keep.offer = { "spark", "hush", "cat" } push(d, 30)
	d.me:SetAttribute("Arena", nil)
	local first, both, cards = nil, false, 0
	for _ = 1, 100 do run(0.1) local a, b = up(d, "StepDone") ~= nil, d.pg:FindFirstChild("Keepsakes") ~= nil if a then cards += 0.1 end if a and b then both = true end first = first or (a and "cartao") or (b and "lembranca") or nil end
	check("juntos: o cartão vem antes da Lembrança", first == "cartao" and not both and cards > 2, tostring(first) .. " " .. cards)
	check("juntos: e ela vem depois", d.pg:FindFirstChild("Keepsakes") ~= nil)
	-- a festa no mapa dura mais que o cartão: a escolha só abre quando ela acaba
	d.me.slot.keep.offer = {} push(d, 0.1) d.me:SetAttribute("Dialog", nil) if d.pg:FindFirstChild("Keepsakes") then d.pg.Keepsakes:Destroy() end run(2)
	at(d, "arvore", 0) send(d, "arvore", "start", { fresh = false }) run(1)
	d.me:SetAttribute("Arena", true) d.me.slot.steps.arvore = 1
	send(d, "arvore", "done", { n = 1, xp = 180, gold = 0, seals = 0, gift = true, level = 8, ups = 0 })
	d.me.slot.keep.offer = { "spark", "hush", "cat" } push(d, 6)
	d.me:SetAttribute("Arena", nil) run(6)
	check("juntos: com a festa no mapa, a escolha espera", d.me:GetAttribute("StepParty") == true and d.pg:FindFirstChild("Keepsakes") == nil and up(d, "StepDone") == nil, d.me:GetAttribute("StepParty"))
	check("juntos: e a festa tem fim", wait_(function() return d.me:GetAttribute("StepParty") == nil end, 14) ~= nil)
	check("juntos: acabou a festa, ela vem", wait_(function() return d.pg:FindFirstChild("Keepsakes") end, 4) ~= nil)
	d.me.slot.keep.offer = {} push(d, 0.1) d.me:SetAttribute("Dialog", nil) run(2)
	-- a Lembrança da vitória: o painel disse "Escolher", então ela vem na hora; depois o cartão, e só então a que o passo ficou devendo
	d.me.slot.flags.step_gift_socorro = true
	at(d, "socorro", 0) send(d, "socorro", "start", { fresh = false }) run(1)
	d.me:SetAttribute("Arena", true) d.me.slot.steps.socorro = 1
	send(d, "socorro", "done", { n = 1, xp = 120, gold = 0, seals = 0, gift = true, level = 3, ups = 0 })
	d.me.slot.keep.offer = { "spark", "hush", "cat" } push(d, 6)
	d.me:SetAttribute("Arena", nil)
	first, both = nil, false
	for _ = 1, 60 do run(0.1) local a, b = up(d, "StepDone") ~= nil, d.pg:FindFirstChild("Keepsakes") ~= nil if a and b then both = true end first = first or (a and "cartao") or (b and "lembranca") or nil end
	check("vitória comum: a escolha prometida vem primeiro", first == "lembranca" and not both, first)
	-- escolhe de verdade, tocando na primeira carta; o servidor responde com a que o passo ficou devendo
	d.click(find(d.pg.Keepsakes, "TextButton")[1]) run(0.2)
	d.me.slot.keep.offer = { "cat", "hush", "spark" } d.me.slot.flags.step_gift_socorro = nil push(d, 0.1)
	check("vitória comum: escolheu, a janela fecha", wait_(function() return d.pg:FindFirstChild("Keepsakes") == nil end, 2.5) ~= nil)
	first, both = nil, false
	for _ = 1, 90 do run(0.1) local a, b = up(d, "StepDone") ~= nil, d.pg:FindFirstChild("Keepsakes") ~= nil if a and b then both = true end first = first or (a and "cartao") or (b and "lembranca") or nil end
	check("vitória comum: escolhida, o cartão vem antes da outra", first == "cartao" and not both, first)
	check("vitória comum: e a do passo fecha a fila, depois da festa", wait_(function() return d.pg:FindFirstChild("Keepsakes") end, 20) ~= nil)
	d.me.slot.keep.offer = {} push(d, 0.1) d.me:SetAttribute("Dialog", nil) if d.pg:FindFirstChild("Keepsakes") then d.pg.Keepsakes:Destroy() end run(1)
	errs("juntos, lembranca")
end
-- letra grande no celular: cada tela dos passos, pt e en
for _, lang in { "pt", "en" } do
	local d = device({ w = 666, h = 374, lang = lang })
	d.me.account.settings.textScale = 1.3
	local tag = "1.3 " .. lang .. " "
	run(2) d.go(d.me, V3.new(-20, 3, -20)) push(d, 6)
	for _, id in S.Order do
		local def = S.ById[id]
		at(d, id, def.total - 1) run(0.3) measure(d, tag .. id .. " painel") inside(tag .. id .. " painel", named(d.pg.WorldHud, "Parts").Parent) save(d, "g_painel_" .. id .. "_" .. lang)
		send(d, id, "start", { fresh = true }) wait_(function() return up(d, "NewStep") end, 3) run(0.5) measure(d, tag .. id .. " faixa") save(d, "g_faixa_" .. id .. "_" .. lang) run(4)
		d.me.slot.steps[id] = def.total
		d.me:SetAttribute("Naming", true)
		local opt = def.options and def.options[2]
		send(d, id, "done", { n = def.total, xp = def.give.xp, gold = 150, seals = 2, gift = def.gift == true, vane = def.vane, note = def.note, how = opt and "answer", i = opt and 2, level = 12, ups = 1 }) push(d, 0.1)
		wait_(function() return up(d, "StepDone") end, 2) run(0.5) measure(d, tag .. id .. " cartao") save(d, "g_cartao_" .. id .. "_" .. lang)
		d.me:SetAttribute("Naming", nil) run(5) clean(d, tag .. id)
	end
	-- a festa do baú ainda está no mapa: o painel e o nome do capítulo só voltam depois dela
	at(d, "pedras", 0) wait_(function() return d.me:GetAttribute("StepParty") == nil end, 20) run(4)
	send(d, "pedras", "start", { fresh = false }) run(0.2)
	for _, w in { { "show", { round = 1, seq = { 1, 2, 3, 4, 1 }, lead = 0.8, gap = 0.55, why = "new" } }, { "play", { round = 1, of = 5 } }, { "good", { i = 1, k = 1, of = 5 } }, { "bad", { i = 1, misses = 1 } } } do send(d, "pedras", w[1], w[2]) run(0.5) measure(d, tag .. "pedras " .. w[1]) save(d, "g_pedras_" .. w[1] .. "_" .. lang) end
	send(d, "pedras", "off", { why = "gone" }) run(0.5)
	at(d, "corrida", 0) send(d, "corrida", "start", { fresh = false }) run(0.2)
	send(d, "corrida", "race", { secs = 20, lead = 1, of = 3, tries = 0, by = 1 }) run(0.5) measure(d, tag .. "largada")
	send(d, "corrida", "late", { tries = 1, secs = 25 }) run(0.4) measure(d, tag .. "tarde") save(d, "g_tarde_" .. lang) run(3)
	at(d, "vento", 0) send(d, "vento", "start", { fresh = false }) run(0.2) send(d, "vento", "ask") run(0.8)
	measure(d, tag .. "pergunta") inside(tag .. "pergunta", named(d.pg, "Ask")) for i = 1, 3 do inside(tag .. "resposta " .. i, named(d.pg, "Answer" .. i)) end save(d, "g_pergunta_" .. lang)
	for i = 1, 3 do local r = Tela.rect[named(d.pg, "Answer" .. i)] check(tag .. "toque de 44", r and r.h >= 44, r and r.h) end
	local rx = Tela.rect[named(d.pg, "Close")] check(tag .. "fechar de 44", rx and rx.w >= 44 and rx.h >= 44, rx and rx.w)
	send(d, "vento", "off", { why = "close" }) run(0.6) measure(d, tag .. "fechada") run(3)
	errs(tag)
end
print(("G4_passos_tela: %d conferidos, %d falhas"):format(ok, bad))
if bad > 0 then require("@lune/process").exit(1) end
