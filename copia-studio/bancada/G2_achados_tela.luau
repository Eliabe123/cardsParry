--!nocheck
-- Obra G2: os Achados na tela de verdade, contra o FindService de verdade: baú, pedra, luneta, luzes do Lume, faro, bicho dormindo, Menu e chave.
-- uso: lune run G2_achados_tela
local X = require("./telas")
local roblox = require("@lune/roblox")
local W, V3, K = X.W, roblox.Vector3, X.K
local ok, bad = 0, 0
local function check(name, cond, info) if cond then ok += 1 else bad += 1 print("FALHOU  " .. name .. "  |  " .. tostring(info)) end end
local function run(s) W.run(function() return false end, s) end

local d = X.new({ noIntro = true, plugins = { "FindService" }, w = 666, h = 374, players = { { level = 4, deck = { "brasinha" }, past = "cacador" } } })
local me = d.all[1]
local slot = me.slot
slot.finds = slot.finds or {}
local function push() d.G.Data.push(me) end
d.G.Data.giveCosmetic = d.G.Data.giveCosmetic or function(pl, id) pl.account.cosmetics = pl.account.cosmetics or {} pl.account.cosmetics[id] = true return true end
d.G.Data.addMaterial = d.G.Data.addMaterial or function(pl, e, n) pl.slot.pouch[e] = (pl.slot.pouch[e] or 0) + n end
local Shared = d.RS.Shared
local F, J = d.req(Shared.Configs.Finds), d.req(Shared.Configs.Journey)
local PavioCfg = d.req(Shared.Configs.Pavio)
local function safe() if d.mods.WorldSpawns and d.mods.WorldSpawns.calm then d.mods.WorldSpawns.calm(me, 900) end end
local function go(id, off) safe() local f = F.ById[id] d.go(me, V3.new(f.pos.X, 3, f.pos.Z) + (off or V3.new(0, 0, 4))) end
local function box() return d.ws:FindFirstChild("Finds") end
local function piece(id) -- a peça mais perto do lugar do achado
	local f = F.ById[id]
	for _, m in box():GetChildren() do if m.ClassName == "Model" then local r = m:FindFirstChild("Root") if r and math.abs(r.Position.X - f.pos.X) + math.abs(r.Position.Z - f.pos.Z) < 0.1 then return m, r end end end
	return nil
end
local function named(n) local l = {} for _, c in box():GetChildren() do if c.Name == n then table.insert(l, c) end end return l end
local function btn(id) local _, r = piece(id) return r and r:FindFirstChild("Find") end
local function find(o, name, out) out = out or {} for _, c in o:GetChildren() do if c.ClassName == name then table.insert(out, c) end find(c, name, out) end return out end
local function said(txt, where) for _, l in find(where or d.pg, "TextLabel") do if type(l.Text) == "string" and l.Text:find(txt, 1, true) then return l end end return nil end
local function card() local g = d.pg:FindFirstChild("Finds") for _, c in g:GetChildren() do if c.Name == "Card" then return c end end return nil end
local function press(id) local b = btn(id) return b ~= nil and d.trigger(b) end
-- quantas vezes o Pavio (ou o baú) disse uma frase: conta o texto quando nasce
local Balloon = d.req(d.top.Lib.Balloon)
local told = {}
local talk = Balloon.say Balloon.say = function(at, text, o) table.insert(told, text) return talk(at, text, o) end
local function heard(txt) local n = 0 for _, x in told do if x:find(txt, 1, true) then n += 1 end end return n end
local function sniffs() local n = 0 for _, l in PavioCfg.When.sniff.lines do n += heard(l.pt) end return n end

-- ===== 1. nasce perto, some longe =====
safe() d.go(me, V3.new(0, 3, 30)) run(4)
check("perto da vila, os dois baus aparecem", piece("praca") ~= nil and piece("horta") ~= nil)
check("os de longe nao existem", piece("neve") == nil and piece("pijama") == nil)
for _, p in find(box(), "Part") do if p.CanCollide ~= false or p.CanQuery ~= false or p.CanTouch ~= false or p.CastShadow ~= false or p.Anchored ~= true then check("peca so de enfeite", false, p.Name) break end end
local parts = #find(box(), "Part")
check("pouca peca na tela", parts < 420, parts)
local function boxes(id) local m = piece(id) local n = 0 for _, c in m:GetChildren() do if c.ClassName == "Part" then n += 1 end end return n end

-- ===== 2. abrir um baú =====
go("praca", V3.new(0, 0, 20)) run(1)
check("de longe o botao nao aparece", btn("praca") ~= nil and not d.shown[btn("praca")])
go("praca") run(1)
local b = btn("praca")
check("botao Abrir com nome", b and b:GetAttribute("Pt") == F.Kinds.chest.pt and b:GetAttribute("SubPt") == F.ById.praca.name.pt and d.shown[b] == true, b and b:GetAttribute("SubPt"))
local gold = slot.gold
check("toque aceito", press("praca")) run(0.5)
check("some o botao durante a cena", btn("praca") == nil)
run(0.8)
check("os premios saltam com o numero", said("+50", box()) ~= nil)
run(1.2)
local c = card()
check("cartao com nome, frase, premio e conta", c and said(F.ById.praca.name.pt, c) and said(F.ById.praca.text.pt, c) and said("+50", c) and said("Achados 1 de 24", c))
check("servidor pagou", slot.gold == gold + 50 and slot.finds.praca == true, slot.gold)
check("um cartao so, dentro da tela", c and c.Size.X.Offset <= 400 and c.Size.Y.Offset <= 190, c and c.Size.Y.Offset)
for _, l in find(c, "TextLabel") do check("letra legivel no cartao: " .. l.Name, l.TextSize >= 11, l.TextSize) end
run(9)
check("cartao some sozinho e nada fica no ar", card() == nil and #named("Prize") == 0 and #named("Flash") == 0, #named("Prize"))
check("bau aberto fica, sem botao", piece("praca") ~= nil and btn("praca") == nil)
-- sair e voltar: já nasce aberto
go("neve") run(2) check("longe, a peca da vila some", piece("praca") == nil)
go("praca") run(2) check("de volta, o bau esta la aberto e sem botao", piece("praca") ~= nil and btn("praca") == nil)

-- ===== 3. trancado =====
d.RS:SetAttribute("Night", false) go("luar") run(1.5)
b = btn("luar") check("bau da lua dorme: o botao avisa", b and b:GetAttribute("SubPt"):find(F.Shut.night.pt, 1, true) ~= nil, b and b:GetAttribute("SubPt"))
press("luar") run(1)
check("ele diz por que", heard("Eu trabalho de noite") == 1, heard("Eu trabalho de noite"))
check("e nada foi pago", slot.finds.luar == nil)
d.RS:SetAttribute("Night", true) run(1)
b = btn("luar") check("anoiteceu: o botao muda", b and b:GetAttribute("SubPt"):find(F.Hint.night.pt, 1, true) ~= nil, b and b:GetAttribute("SubPt"))
run(3) press("luar") run(3) check("de noite abre", slot.finds.luar == true) d.RS:SetAttribute("Night", false)
go("brasa") run(2) press("brasa") run(1.5)
check("fecho em brasa diz o que falta", slot.finds.brasa == nil and heard("Uma carta de Água na frente do deck") == 1)
run(4)
local w = d.G.Data.newCard("gotinha", { origin = "teste" }) d.G.Data.addCard(me, w, "teste", true) if not table.find(slot.deck, w.uuid) then table.insert(slot.deck, w.uuid) end slot.vanguard = w.uuid push() run(1)
b = btn("brasa") check("com Agua na frente o botao diz", b and b:GetAttribute("SubPt"):find("Água", 1, true) ~= nil, b and b:GetAttribute("SubPt"))
press("brasa") run(0.6)
check("a carta da frente aparece ao lado", #named("Helper") == 1) run(3.5)
check("e o bau abre", slot.finds.brasa == true and card() ~= nil) run(9)
check("a ajudante vai embora", #named("Helper") == 0)
for _, id in { "sapo", "cipo", "luneta_pico", "lurdes" } do go(id, V3.new(0, 0, 25)) run(1.5) check("nasce inteiro: " .. id, piece(id) ~= nil and boxes(id) >= 8, piece(id) and boxes(id)) check("poucas pecas: " .. id, boxes(id) <= 42, boxes(id)) end

-- ===== 4. o bicho que dorme =====
go("forja", V3.new(0, 0, 26)) run(3)
local cr for _, x in d.CS:GetTagged("Creature") do if x:GetAttribute("NapFor") == "forja" then cr = x end end
check("ela esta la", cr ~= nil)
local seenWarn, seenPeek, t = false, false, 0
go("forja", V3.new(0, 0, 15))
while t < 16 and cr do run(0.1) t += 0.1 local s = cr:FindFirstChild("NapSign") if s then if said(F.Listen.pt, s) then seenWarn = true elseif said(F.Peek.pt, s) then seenPeek = true end end end
check("placa de aviso e placa de espiada", seenWarn and seenPeek, tostring(seenWarn) .. " " .. tostring(seenPeek))
check("a regra e dita, uma vez", heard("Ande só enquanto ela ronca") == 1, heard("Ande só enquanto ela ronca"))
check("o botao de lutar nao toma o lugar", cr and not (cr:FindFirstChildOfClass("ProximityPrompt") and cr:FindFirstChildOfClass("ProximityPrompt").Enabled))
local z, n = 14, 0
while z > 4 and n < 500 do n += 1 if cr:GetAttribute("Nap") == "snore" then z -= 0.45 go("forja", V3.new(0, 0, z)) end run(0.1) end
run(0.5) check("so bem perto o botao aparece", btn("forja") and d.shown[btn("forja")] == true)
press("forja") run(3) check("abre sem acordar", slot.finds.forja == true and me:GetAttribute("InBattle") == nil) run(9)

-- ===== 5. nome, luzes e final =====
d.go(me, J.Pos + V3.new(0, 3, 20)) run(2)
check("sem nomes, sem luzes no Lume", #named("LumeLight") == 0)
go("joca") run(2)
local function letters(id) local m = piece(id) return find(m, "TextLabel")[1].Text end
check("pedra apagada", letters("joca") == "J__a", letters("joca"))
b = btn("joca") check("o botao nao entrega o nome", b and b:GetAttribute("SubPt") == F.Unknown.pt and b:GetAttribute("Pt") == F.Kinds.name.pt, b and b:GetAttribute("SubPt"))
press("joca") run(0.42) local mid = letters("joca")
run(1.3) check("as letras voltam uma a uma", mid ~= "Joca" and letters("joca") == "Joca", mid)
local flew = #named("NameLight") == 1 run(1) flew = flew or #named("NameLight") == 1
check("a luzinha sai voando", flew) run(3)
check("cartao conta quem era", card() and said(F.ById.joca.text.pt, card()) and said("Nomes lembrados: 1 de 12", card()))
run(8) d.go(me, J.Pos + V3.new(0, 3, 20)) run(2)
check("uma luz por nome em volta do lampiao", #named("LumeLight") == 1, #named("LumeLight"))
for i, f in F.Names do if i < 12 then slot.finds[f.id] = true end end push() run(1.5)
check("onze nomes, onze luzes", #named("LumeLight") == 11, #named("LumeLight"))
for _, p in named("LumeLight") do local r = p.CFrame.Position - (J.Pos + V3.new(0, 10.4, 0)) check("luz perto do lampiao e acima do chao", r.Magnitude < 9 and p.CFrame.Y > 4, tostring(p.CFrame.Position)) end
go("lurdes") run(2) press("lurdes") run(6)
check("aos doze, o cartao manda ao Lume", card() and said(F.Waiting.pt, card())) run(9)
d.go(me, J.Pos + V3.new(0, 3, 24)) run(1.5)
check("a cena comeca", me:GetAttribute("Dialog") == true and slot.finds.ultimo == true, me:GetAttribute("Dialog"))
run(7) local tags = #named("NameTag") t = 0 while tags < 12 and t < 14 do run(0.5) t += 0.5 tags = math.max(tags, #named("NameTag")) end
check("os doze nomes aparecem", tags == 12, tags)
run(40)
check("a cena devolve a tela", me:GetAttribute("Dialog") == nil and #named("NameTag") == 0)
check("as luzes ficam, em coroa", #named("LumeLight") == 12)
local lits = 0 for _, e in d.log do if e.kind == "hear" and e[1] == "FindLit" then lits += 1 end end
run(6) check("a cena toca uma vez", lits == 1, lits)

-- ===== 6. luneta =====
go("luneta_morro") run(2) press("luneta_morro") run(1.5)
check("luneta toma a tela, com a frase", me:GetAttribute("Dialog") == true and said(F.ById.luneta_morro.text.pt) ~= nil) run(8)
local want, marked = 0, {} for _, f in F.List do if not slot.finds[f.id] and (V3.new(f.pos.X, 0, f.pos.Z) - V3.new(64, 0, 44)).Magnitude <= F.Spy.reach then want += 1 end end
for _, p in named("Beam") do marked[p:GetAttribute("For")] = true end
local have = 0 for id in marked do have += 1 check("facho so em quem falta: " .. id, not slot.finds[id]) end
check("devolve a tela e acende os fachos", me:GetAttribute("Dialog") == nil and have == want and want > 0, have .. " de " .. want)
run(22) check("os fachos se apagam", #named("Beam") == 0)
gold = slot.gold check("da para olhar de novo", btn("luneta_morro") ~= nil and press("luneta_morro")) run(12) check("sem pagar de novo", slot.gold == gold and me:GetAttribute("Dialog") == nil)

-- ===== 7. o faro =====
local Pav = d.req(d.top.Controllers.PavioController)
local real, last = Pav.sense, "nada"
Pav.sense = function(at) last = at real(at) end
run(30) local w0 = sniffs()
go("horta", V3.new(0, 0, 20)) run(4)
check("perto do que falta, o Pavio fareja", typeof(last) == "Vector3" and (last - F.ById.horta.pos).Magnitude < 1, last)
for _ = 1, 100 do safe() run(1) end
check("fala, mas no maximo a cada 45 s", sniffs() - w0 >= 1 and sniffs() - w0 <= 3, sniffs() - w0)
me.account.settings.quietGuide = true push() run(1) w0 = sniffs()
for _ = 1, 60 do safe() run(1) end
check("Pavio calado: fareja sem falar", sniffs() == w0 and typeof(last) == "Vector3", sniffs() - w0)
me.account.settings.quietGuide = nil push()
slot.finds.horta = true push() run(2) check("achou: para de farejar", last == nil, last)

-- ===== 8. Menu =====
slot.finds.pijama = nil slot.finds.gil = nil push() run(1)
d.mod.HubController.openTab("album") run(0.6) d.click(d.findBtn("^Metas")) run(0.8)
local hub = d.pg:FindFirstChild("Hub")
local R = d.req(Shared.Logic.FindRules)
local got = R.count(slot)
check("Menu, Metas: a conta e as regioes", hub and said(F.Menu.title.pt .. "  ·  " .. got .. " de 24", hub) and said("Mata Funda: ", hub) and said("Morro do Vento: ", hub), got)
check("com o Menu aberto nao ha cartao", card() == nil)
d.mod.HubController.toggle(false) run(1)
-- todo cartão cabe na tela pequena com a letra maior
me.account.settings.textScale = 1.3 push() safe() d.go(me, V3.new(420, 3, 420)) run(2)
for _, f in F.List do
	if f.kind == "scope" then continue end
	me.hear("FindGot", { id = f.id, prize = f.prize and { gold = f.prize.gold, seals = f.prize.seals, mat = f.prize.mat, n = f.prize.n, relic = f.prize.relic and "brasa" }, count = 24 }) run(0.6)
	c = card()
	local low = 0 for _, l in find(c, "TextLabel") do low = math.max(low, l.Position.Y.Offset + l.Size.Y.Offset) if l.Position.X.Offset + l.Size.X.Offset > 336 then low = 999 end end
	check("cartao cabe com letra grande: " .. f.id, c and c.Size.Y.Offset <= 200 and low <= c.Size.Y.Offset, low .. " em " .. c.Size.Y.Offset)
end
me.account.settings.textScale = 1 push() run(10)
-- ===== 9. luta e chave =====
slot.finds.praca = nil push() go("praca") run(2)
me:SetAttribute("InBattle", "x") run(0.5) press("praca") run(1) check("em luta nao abre", slot.finds.praca == nil) me:SetAttribute("InBattle", nil) run(1)
X.flags.set("Finds", false) run(1)
check("chave desligada: some tudo", #box():GetChildren() == 0, #box():GetChildren())
X.flags.set("Finds", nil) run(1.5) check("chave ligada: volta", piece("praca") ~= nil)
-- ===== 10. acordou: a luta abre com o golpe dela, na tela de luta de verdade =====
slot.finds.raizes_sono = nil push() go("raizes_sono", V3.new(0, 0, 26)) run(3)
cr = nil for _, x in d.CS:GetTagged("Creature") do if x:GetAttribute("NapFor") == "raizes_sono" then cr = x end end
go("raizes_sono", V3.new(0, 0, 14)) run(3.2)
t = 0 while cr and cr:GetAttribute("Nap") == "peek" and t < 12 do run(0.05) t += 0.05 end -- uma espiada já no fim acabava no meio do passo
t = 0 while cr and cr:GetAttribute("Nap") ~= "peek" and t < 12 do run(0.05) t += 0.05 end
run(0.55) go("raizes_sono", V3.new(0, 0, 9)) run(0.45)
check("andou na espiada: placa ACORDOU", cr and cr:FindFirstChild("NapSign") and said(F.Woke.pt, cr) ~= nil, cr and cr:GetAttribute("Nap"))
run(5)
local order = {} for _, e in d.log do if e.kind == "hear" and (e[1] == "CombatStarted" or e[1] == "CombatEnemyPatternSeed") then table.insert(order, e[1]) end end
check("luta aberta e ela ataca primeiro", me:GetAttribute("InBattle") ~= nil and order[#order] == "CombatEnemyPatternSeed", table.concat(order, " "))
check("cartao e fachos fora da luta", card() == nil and #named("Beam") == 0)
run(6)
if #K.errors > 0 then bad += 1 for i = 1, math.min(6, #K.errors) do local e = K.errors[i] local s = if type(e) == "table" then "" else tostring(e) if type(e) == "table" then for k, v in e do s ..= tostring(k) .. "=" .. tostring(v) .. " " end end print("erro: " .. s:sub(1, 400)) end end
for _, x in d.warns do if x:find("Achados") then bad += 1 print("aviso: " .. x) end end
print(("G2_achados_tela: %d conferidos, %d falhas"):format(ok, bad))
if bad > 0 then require("@lune/process").exit(1) end
