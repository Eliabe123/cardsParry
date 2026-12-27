--!nocheck
-- Obra G3: as Lembranças na tela de verdade. A escolha que abre sozinha, a tira na beira direita, a coluna na luta, o painel do resultado, e nada
-- cortado nem um por cima do outro em 5 tamanhos de tela. Com uma pasta, grava as páginas para fotografar (G3_foto.sh).
-- uso: lune run G3_tela [pasta de saída]
local process = require("@lune/process")
local V3 = require("@lune/roblox").Vector3
local A = require("./D_apoio")
local W, K, Tela = A.W, A.K, A.Tela
local out = process.args[1]
local ok, bad = 0, 0
local function check(name, cond, info) if cond then ok += 1 else bad += 1 print("FALHOU  " .. name .. "  |  " .. tostring(info)) end end
local function run(s) W.run(function() return false end, s) end
local d, me, slot
local function push() d.G.Data.push(me) run(0.4) end
local function novo(o)
	o = o or {}
	math.randomseed(o.seed or 3)
	d = A.new({ players = { { level = o.level or 8, deck = { "brasinha", "zunido", "gotinha" }, past = "cacador" } }, w = o.w, h = o.h, touch = o.touch })
	me = d.me slot = me.slot
	slot.keep.have = table.clone(o.have or {}) slot.keep.offer = table.clone(o.offer or {}) slot.keep.picks = o.picks or 0 slot.keep.wins = o.wins or 0
	push() run(o.wait or 1)
end
local function win() local g = d.pg:FindFirstChild("Keepsakes") return g end
local function side() local g = d.pg:FindFirstChild("KeepsakeSide") return g and g:FindFirstChild("Keepsakes") end
local function plates() local n = 0 for _, c in side():GetChildren() do if c.Name == "Plate" then n += 1 end end return n end
local function cards() local t = {} for _, b in win():GetDescendants() do if b.ClassName == "TextButton" then table.insert(t, b) end end return t end
local function erros(name) for _, e in A.errors(d) do bad += 1 print("ERRO  " .. name .. "  " .. e) end table.clear(K.errors) table.clear(d.warns) end
local function audit(name) for _, e in Tela.audit(d) do bad += 1 print("TELA  " .. name .. "  " .. e) end end
local n = 0
local function save(name, back) if out then n += 1 A.save(d, ("%s/%02d_%s.html"):format(out, n, name), back) end end

-- ===== a escolha =====
novo()
check("antes da primeira vitória, a tira não existe", side().Visible == false and win() == nil)
slot.keep.offer = { "spark", "broth", "glass" } slot.keep.wins = 0 push() run(2)
check("com três na mesa, a escolha abre sozinha", win() ~= nil and #cards() == 3)
check("a escolha é dona da tela", me:GetAttribute("Dialog") == true)
audit("escolha") save("escolha")
local b = cards()[2]
local name = "" for _, l in b:GetDescendants() do if l.ClassName == "TextLabel" then name ..= l.Text .. " | " end end
check("a carta diz o nome, o que faz e de quem era", name:find("Barriga Cheia") and name:find("escudo de 15%%") and name:find("Dona Brasa"), name)
d.click(b) d.click(cards()[1]) run(0.4)
check("o segundo toque não vale", #slot.keep.have == 1 and slot.keep.have[1] == "broth", table.concat(slot.keep.have, ","))
run(1.6)
check("escolheu: a tela volta", win() == nil and me:GetAttribute("Dialog") == nil)
run(1)
check("a tira mostra a lembrança e o quadro da próxima", side().Visible and plates() == 2, plates())
audit("tira") save("tira")
erros("escolha")
-- não reabre sozinha
run(6) check("depois de escolher não abre de novo", win() == nil)

-- ===== pelas teclas =====
novo({ offer = { "echo", "relay", "hush" }, touch = false }) run(1.5)
check("teclado: abre", win() ~= nil)
d.press("Slot3") run(2.5)
check("tecla 3 leva a terceira", table.concat(slot.keep.have, ",") == "hush", table.concat(slot.keep.have, ","))
erros("teclas")

-- ===== quem manda na tela é quem já está nela =====
for _, a in { "MenuOpen", "Dialog", "Arena", "Cinema", "Telling" } do
	novo({ wait = 0 }) me:SetAttribute(a, true) slot.keep.offer = { "spark", "cat", "rush" } push() run(3)
	check("não abre por cima de " .. a, win() == nil)
	me:SetAttribute(a, nil) run(2)
	check("abre quando " .. a .. " acaba", win() ~= nil)
end
-- a luta começa por cima: fecha, e volta depois
me:SetAttribute("InBattle", "b1") run(0.5)
check("começou uma luta: a escolha sai da frente e não prende a tela", win() == nil and me:GetAttribute("Dialog") == nil)
me:SetAttribute("InBattle", nil) run(2)
check("acabou a luta: as mesmas três voltam", win() ~= nil and d.textOf(cards()[1]):find("Estalo de Dedo") ~= nil)
erros("quem manda")
-- servidor que não responde: não prende a pessoa, e a escolha volta
do
	local real = d.G.handlers.KeepsakePick
	d.G.handlers.KeepsakePick = function() end
	d.click(cards()[1]) run(1.6)
	check("rede caiu: a janela não prende", win() == nil and me:GetAttribute("Dialog") == nil)
	run(4)
	check("e a escolha volta", win() ~= nil)
	d.G.handlers.KeepsakePick = real
	erros("rede")
end

-- ===== a tira =====
novo({ have = { "spark", "cat", "stub" }, picks = 3, wins = 2 }) run(1)
check("três e o quadro da próxima", plates() == 4, plates())
d.click(side()) run(0.6)
local function said(txt) for _, g in d.pg:GetChildren() do if g.Enabled ~= false then for _, l in g:GetDescendants() do if l.ClassName == "TextLabel" and type(l.Text) == "string" and l.Text:find(txt, 1, true) then return true end end end end return false end
check("tocar na tira conta o que cada uma faz", said("Suas lembranças") and said("Cada Esquiva dá 1 AP.") and said("Falta 1 vitória para a próxima."))
audit("painel da tira") save("painel")
d.click(side()) run(0.6) check("tocar de novo fecha", not said("Suas lembranças"))
slot.keep.have = { "spark", "cat" } push() run(1.5)
check("a perdida some", plates() == 3, plates())
slot.keep.have = { "spark", "cat", "stub", "gale", "hush" } push() run(1.5)
check("cheia: cinco, sem quadro da próxima", plates() == 5, plates())
d.click(side()) run(0.6) check("cheia: manda ao Chefe", said("Leve tudo ao Chefe!")) save("cheia") d.click(side()) run(0.5)
slot.keep.have = {} slot.keep.wins = 0 push() run(3)
check("o Chefe levou todas: fica só o quadro", plates() == 1, plates())
erros("tira")

-- ===== na luta =====
local function luta(spec)
	local spotOf, walk, bt = K.arena(d.G), d.spotOf, nil
	d.spotOf = function(id) return bt and spotOf(bt)(id) or walk(id) end
	bt = d.G.C.begin({ me }, spec)
	-- a cena do Chefe e a cortina terminam antes
	run(0.8) W.run(function() local p, g = d.mod.CombatController.peek(), d.pg:FindFirstChild("Combat") return g and g.Enabled and p.mode == "player" and p.state and not p.state.you.mainDone end, 60) run(1.5)
	return bt
end
for _, tela in { { 667, 375 }, { 812, 375 }, { 1067, 600 }, { 1920, 1080 }, { 1024, 768 } } do
	local tag = tela[1] .. "x" .. tela[2]
	novo({ have = { "spark", "echo", "stub", "glass", "hush" }, picks = 5, w = tela[1], h = tela[2], touch = tela[1] < 900 })
	audit("mapa " .. tag)
	luta({ kind = "boss", bossId = "boss2", level = 9 })
	local els = d.mod.CombatController.peek().els
	local t = 0 for _, c in els.keeps:GetChildren() do if c.ClassName == "Frame" then t += 1 end end
	check(tag .. ": as cinco aparecem na luta", t == 5, t)
	Tela.layout(d)
	local r = Tela.rect[els.keeps]
	check(tag .. ": coluna dentro da tela", r and r.x >= 0 and r.y >= 0 and r.x + r.w <= tela[1] and r.y + r.h <= tela[2] + 0.5, r and (r.x .. " " .. r.y))
	-- nada da luta por cima dela
	for _, nome in { "b_attack", "b_cards", "b_aim", "b_tactic", "b_flask", "b_seal", "b_overdrive" } do
		local q = els[nome] and Tela.rect[els[nome]]
		if q and els[nome].Visible then check(tag .. ": não encosta em " .. nome, q.x >= r.x + r.w or q.x + q.w <= r.x or q.y >= r.y + r.h or q.y + q.h <= r.y) end
	end
	audit("luta " .. tag)
	if tela[1] ~= 812 then save("luta_" .. tag, "#3a4a40") end
	-- cada uma age sem erro, e o nome aparece
	for _, id in d.G.Keep.Order do me.hear("CombatJuiceFeedback", { type = "keep", userId = me.UserId, id = id, n = 2 }) run(0.25) end
	run(0.3) save("agindo_" .. tag, "#3a4a40")
	run(1.2)
	d.G.C.leave(me) run(1)
	erros(tag)
end

-- ===== o resultado =====
for _, c in {
	{ "conta", { wins = 1, picks = 1 }, "Mais 1 vitória: uma lembrança", "Continuar" },
	{ "abriu", { wins = 2, picks = 1 }, "O vale lembrou de algo!", "Escolher" },
	{ "cheia", { have = { "spark", "cat", "rush", "echo", "hush" }, picks = 5 }, "Mãos cheias de lembranças.", "Continuar" },
	{ "chefe", { have = { "spark", "cat" }, picks = 2 }, "Suas 2 lembranças viraram luz: +80 de ouro", "Continuar", { kind = "boss", bossId = "boss1", level = 5, retry = true } },
	{ "perdeu", { have = { "spark", "cat" }, picks = 2 }, "Uma lembrança se apagou: Fôlego de Gato", nil, nil, true },
} do
	novo(c[2])
	local bt = luta(c[5] or { kind = "mob", species = "pluma", level = 4 })
	if c[6] then bt.enemy.hit = 99999 bt.byUser[me.UserId].hp = 1 else bt.enemy.hp = 1 bt.enemy.posture = 1 end
	d.press("Attack")
	W.run(function() return bt.done end, 40) run(9)
	check("resultado, " .. c[1] .. ": diz " .. c[3], said(c[3]))
	if c[4] then check("resultado, " .. c[1] .. ": botão " .. c[4], d.findBtn("^" .. c[4]) ~= nil) end
	audit("resultado " .. c[1]) save("resultado_" .. c[1], "#3a4a40")
	erros("resultado " .. c[1])
	if c[1] == "abriu" then
		d.click(d.findBtn("^Escolher")) run(6)
		check("tocou em Escolher: volta ao mapa e as três chegam", win() ~= nil and #cards() == 3)
		erros("escolher")
	end
end
print(("G3_tela: %d ok, %d falhas"):format(ok, bad))
process.exit(if bad > 0 then 1 else 0)
