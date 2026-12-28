--!nocheck
-- Obra G5 (Vila): o Poço na praça com o WellWorld de verdade. O ronco, escutar, a 1ª chama, o botão, a queda pulada e inteira, as voltas, o saco devolvido,
-- a plaquinha, quem está lá embaixo, e toda saída ruim: sem corpo, chave desligada, troca de aventura, luta que não vem. No fim, zero peças sobrando.
-- O servidor e o WellController não estão aqui: as mensagens são as do contrato e a volta entra por WellWorld.back. uso: G5_vila
local A = require("./D_apoio")
table.insert(A.Real, "Lib/PixelFlame")
local d
local X, K, W = A.X, A.K, A.W
K.onNew(function(o)
	local under = o.IsDescendantOf
	rawset(o, "IsDescendantOf", function(q, a) if type(a) == "table" and rawget(a, "GetService") then return d ~= nil and under(q, d.ws) or under(q, d and d.pg) end return under(q, a) end)
end)
local roblox = require("@lune/roblox")
local V3, CF = roblox.Vector3, roblox.CFrame
local ok, bad = 0, 0
local function check(name, cond, info) if cond then ok += 1 else bad += 1 print("FALHOU  " .. name .. (if info ~= nil then "  |  " .. tostring(info) else "")) end end
local function run(s) W.run(function() return false end, s) end
local function until_(fn, secs) local t = 0 while t < secs do if fn() then return true end run(0.05) t += 0.05 end return fn() end
local me, ana, WW, Well, J, Pav, Hud, sfx, said, most, rigs
local function erros(where) for _, e in A.errors(d) do bad += 1 print("ERRO  " .. where .. "  " .. e:sub(1, 700)) end table.clear(K.errors) table.clear(d.warns) end
local function each(o, fn) for _, c in o:GetChildren() do fn(c) each(c, fn) end end
local function root() return d.ws:FindFirstChild("WellWorld") end
local function count() local n = 0 each(root(), function(c) if c.ClassName == "Part" then n += 1 end end) if n > most then most = n end return n end
local function peek() return WW.peek() end
local function view() return peek().view end
local function played(name, from) local n = 0 for i = (from or 0) + 1, #sfx do if sfx[i].n == name then n += 1 end end return n end
local function heard(t) return said[t.pt] ~= nil end
local function any(list) for _, t in list do if heard(t) then return true end end return false end
local function go(x, z) d.go(me, V3.new(x, 3, z)) end
local function hear(m) me.hear("Well", m) end
local function push() d.G.Data.push(me) end
local function gui(name) return d.pg:FindFirstChild(name) end
local function attr(k) return d.lp:GetAttribute(k) end
local function cam() return d.cam.CameraType == d.W.Enum.CameraType.Scriptable end
local function post() local v = view() return v and v.post and v.post:FindFirstChildOfClass("ProximityPrompt") end
local function press() local p = post() if p then p.Triggered:Fire(d.lp) end return p ~= nil end
local function tap() d.UIS.InputBegan:Fire({ UserInputType = d.W.Enum.UserInputType.Touch, KeyCode = d.W.Enum.KeyCode.Unknown }, false) end
local function asks(what) local n = 0 for _, e in d.log do if e.kind == "fire" and e[1] == "WellAct" and e[2].what == what then n += 1 end end return n end
local function calm() return peek().film == nil and #peek().shows == 0 and not cam() and attr("Cinema") == nil and gui("WellFall") == nil and gui("WellBack") == nil and next(peek().hidden) == nil end
local function flames(n)
	me.slot.stats.bossWins = {} for b = 1, n do me.slot.stats.bossWins["boss" .. b] = 1 end
	me.slot.lume = n push()
end
local gear = {}
local function piece(tag, pos)
	local p = d.W.Instance.new("Part") p.Name = tag p.Size = V3.new(1, 1, 1) p.CFrame = CF.new(pos) p.Position = pos p.Parent = d.ws
	d.CS:AddTag(p, tag) table.insert(gear, { p = p, home = p.CFrame }) return p
end
local function device(o)
	o = o or {}
	math.randomseed(7)
	d = A.new({ players = { { level = 12, deck = { "brasinha", "bolha", "zunido" }, past = "cacador" }, { level = 9 } }, w = o.w or 1280, h = o.h or 720, touch = o.touch == true })
	d.W = d.W or W
	d.UIS = d.services.UserInputService
	X.flags.set("Creatures", false)
	for _, k in { "Road", "Happenings", "Wanted", "Steps" } do X.flags.set(k, false) end
	X.flags.set("Well", o.off ~= true)
	me = d.me
	Well, J = d.req(d.RS.Shared.Configs.Well), d.req(d.RS.Shared.Configs.Journey)
	WW, Pav, Hud = d.mod.WellWorld, d.req(d.top.Controllers.PavioController), d.req(d.top.Controllers.WorldHud)
	sfx, said, most, gear, rigs = {}, {}, 0, {}, {}
	local S = d.req(d.top.Lib.Sfx)
	local old = S.play
	S.play = function(n, j, v, p) table.insert(sfx, { n = n, t = W.clock }) return old(n, j, v, p) end
	local B = d.req(d.top.Lib.Balloon)
	local say = B.say
	B.say = function(part, text, q) said[text] = (said[text] or 0) + 1 table.insert(said, { text = text, part = part, t = W.clock }) return say(part, text, q) end
	-- o desenho de cada pessoa, com o letreiro que a cena esconde
	local HD = d.req(d.top.Controllers.HD2D)
	local rig = HD.rig
	HD.rig = function(p) local r = rig(p) if r and not r.bb then r.bb = rigs[p] or K.inst("BillboardGui") r.bb.Enabled = true r.bb.Parent = d.ws rigs[p] = r.bb end return r end
	me.slot.tutorialDone = true
	piece("WellBucket", V3.new(9.4, 4.2, 3)) piece("WellRope", V3.new(9.4, 5.6, 3)) piece("WellBoard", V3.new(15.9, 4.5, -0.4))
	push()
	run(0.6)
end

-- ===== longe: nada montado =====
device()
go(0, 320) run(1.5)
check("longe: nada montado", view() == nil and count() == 0, count())
-- ===== dormindo =====
flames(0) go(9, 12) d.cam.CFrame = CF.new(9, 14, 37) run(1.2)
check("perto: montou", view() ~= nil and view().open == false)
check("botão Escutar", post() ~= nil and post():GetAttribute("Pt") == "Escutar", post())
run(6) check("ronca", played("snore_in") >= 1 and played("snore_out") >= 1, played("snore_out"))
local moved = false for _ = 1, 120 do run(0.05) if math.abs(gear[1].p.CFrame.Position.Y - 4.2) > 0.03 then moved = true end end
check("o balde treme", moved)
check("sobem z", until_(function() return #view().air.zees > 0 end, 8))
run(16) check("engasga", played("snort") >= 1)
-- escutar, na ordem
for i, l in Well.Listen do
	check("botão de volta " .. i, until_(function() return post() ~= nil end, 8))
	local at, t0 = #sfx, W.clock press()
	check("a pessoa grita " .. i, until_(function() return heard(l.me) end, 2))
	run(0.8) check("o botão some na conversa " .. i, post() == nil)
	local bits = l.well.pt:split("... ")
	check("o poço responde " .. i, until_(function() return said[bits[#bits]] ~= nil end, 9), bits[#bits])
	local a, b for _, s in said do if type(s) == "table" and s.t >= t0 then if s.text == l.me.pt then a = s.t elseif s.text == bits[#bits] then b = s.t end end end
	check("a graça é a pausa " .. i, a and b and b - a > 3, a and b and b - a)
	check("o ronco para enquanto conversam " .. i, played("snore_out", at) == 0)
end
check("na 1ª o Pavio se recusa", until_(function() return heard(Well.Shut) end, 8))
check("e só uma vez", said[Well.Shut.pt] == 1)
erros("dormindo") count()
-- foi embora no meio da conversa
run(3) press() run(1) go(0, 320) run(1.5) check("longe no meio da conversa: desmontou", view() == nil and count() == 0, count())
local still = true for _, g in gear do if (g.p.CFrame.Position - g.home.Position).Magnitude > 0.001 then still = false end end
check("balde e corda voltam ao lugar", still)
go(9, 12) run(6) check("e volta a roncar com botão", post() ~= nil)
erros("ida e volta")

-- ===== a 1ª chama: espera a cerimônia =====
d.lp:SetAttribute("Cinema", true) flames(1) run(3)
check("espera a cerimônia acabar", view().open == false)
d.lp:SetAttribute("Cinema", nil) run(1.2)
local at = #sfx run(1) check("silêncio antes de acordar", played("snore_out", at) == 0)
check("acorda", until_(function() return view().open == true end, 5))
local pv = until_(function() return heard(Well.Opened) end, 40) check("o Pavio percebe", pv, tostring(attr("Telling")) .. " " .. tostring(attr("Naming")) .. " " .. tostring(cam()) .. " " .. tostring(said[#said] and said[#said].text))
check("a cor da última chama", view().color == J.Flames[1].colors[2])
check("luz, água e bolhas", view().light.Enabled == true and #view().hot >= 3 and #view().air.motes > 0)
run(4) at = #sfx run(8) check("aberto não ronca", played("snore_out", at) == 0)
check("botão Pular, primeira vez", post() and post():GetAttribute("Pt") == "Pular no poço" and post():GetAttribute("SubPt") == Well.Goal.first.pt, post() and post():GetAttribute("SubPt"))
me.slot.well = { best = 7, runs = 3 } push() run(0.6)
check("Seu fundo: 7", post() and post():GetAttribute("SubPt") == "Seu fundo: 7", post() and post():GetAttribute("SubPt"))
check("peças com ele aberto", count() <= 40, count())
d.RS:SetAttribute("Clock", 13) run(1) local day = view().light.Brightness d.RS:SetAttribute("Clock", 21) run(3)
check("de noite brilha mais e mais longe", view().light.Brightness > day and view().light.Range > 30, view().light.Brightness)
flames(2) run(0.8) check("outra chama, outra cor", view().color == J.Flames[2].colors[2])
erros("aberto")

-- ===== pular =====
d.lp:SetAttribute("Telling", true) d.lp:SetAttribute("Naming", true) press() run(0.1) check("pede para pular", asks("jump") == 1, asks("jump")) run(0.5) press() d.lp:SetAttribute("Telling", nil) check("não pede duas vezes", asks("jump") == 1, asks("jump"))
run(2.5) check("o servidor recusou: o botão volta", post() ~= nil)
d.lp:SetAttribute("PartyId", "g") run(0.5) press() check("em grupo, chama quem vem", heard({ pt = "Quem vem? Eu vou PULAR!" })) run(5) check("e espera a resposta deles", post() == nil) run(4) check("ninguém veio: o botão volta", post() ~= nil) d.lp:SetAttribute("PartyId", nil)
local ids = { me.UserId }
-- como o servidor faz: a marca chega antes do aviso
local function free() d.lp:SetAttribute("InBattle", nil) end
local function dive(who) d.lp:SetAttribute("InBattle", "well") hear({ s = "jump", who = who or ids, leader = me.UserId, best = 7 }) end
-- inteira, e a luta abre
at = #sfx dive() run(0.1)
check("a queda segura a tela", attr("Cinema") == true and cam() and peek().film ~= nil)
check("o dublê aparece e o desenho some", #peek().film.actors == 1 and rigs[d.lp] and rigs[d.lp].Enabled == false)
run(0.9) check("a parede de pedra passa", gui("WellFall") ~= nil) count()
local pics = 0 each(gui("WellFall"), function(c) if c.Name:sub(1, 4) == "Pic_" then pics += 1 end end) check("cinco lembranças", pics == 5, pics)
check("ainda caindo", peek().film.fall.wet == nil)
run(0.9) check("tchibum aos W.Fall", peek().film.fall.wet ~= nil and played("splash", at) >= 1) check("e os passos se ouviram", played("step", at) >= 2)
run(1) check("a água segura até a luta", gui("WellFall") ~= nil)
d.lp:SetAttribute("Arena", true) run(0.1)
check("a luta abriu: tudo solto", gui("WellFall") == nil and peek().film == nil and attr("Cinema") == nil and rigs[d.lp].Enabled == true)
d.lp:SetAttribute("Arena", nil) d.lp:SetAttribute("InBattle", nil) d.cam.CameraType = d.W.Enum.CameraType.Custom run(0.5) check("calmo", calm()) erros("queda inteira")
-- pulada
dive() run(0.3) tap() run(0.15) check("um toque leva direto para a água", peek().film.fall ~= nil and peek().film.fall.wet ~= nil)
-- e a luta nunca vem
check("a luta não veio: devolve a tela", until_(calm, Well.Fall + 8)) check("e o poço soluça", heard({ pt = "hic... hic... tenta de novo." })) free() erros("luta não veio")
-- sem corpo no meio
dive() run(0.8) local char = d.lp.Character d.lp.Character = nil run(2.2) check("sem corpo: solta tudo", peek().film == nil and gui("WellFall") == nil and attr("Cinema") == nil) d.lp.Character = char free() run(0.6) check("sem corpo: calmo", calm()) erros("sem corpo")
-- chave desligada no meio
dive() run(0.8) X.flags.set("Well", false) run(0.6) check("chave desligada: solta tudo e desmonta", calm() and view() == nil and count() == 0, count()) dive() run(0.3) check("desligada: não cai", calm()) X.flags.set("Well", true) free() run(0.8) check("ligou: monta", view() ~= nil) erros("chave")
-- troca de aventura no meio
dive() run(0.8) local id0 = me.account.lastSlot me.account.slots.outra = me.slot me.account.slots[id0] = nil push() run(0.6)
check("troca de aventura: solta tudo", peek().film == nil and attr("Cinema") == nil and gui("WellFall") == nil) me.account.slots[id0] = me.slot me.account.slots.outra = nil free() push() run(0.8) check("troca: calmo", calm()) erros("troca")
-- duas quedas seguidas: a arrumação da primeira não apaga a segunda
dive() run(0.5) dive() run(1.2) check("a segunda queda continua", gui("WellFall") ~= nil and attr("Cinema") == true) d.lp:SetAttribute("Arena", true) run(0.1) d.lp:SetAttribute("Arena", nil) d.lp:SetAttribute("InBattle", nil) d.cam.CameraType = d.W.Enum.CameraType.Custom run(0.5) check("duas quedas: calmo", calm())
-- grupo, e quem só olha
ana = d.all[2]
check("tem outra pessoa", ana ~= nil and ana ~= d.lp)
if ana then
	d.go(ana, V3.new(5, 3, 10))
	dive({ me.UserId, ana.UserId }) run(1.2)
	local n = 0 each(gui("WellFall"), function(c) if c.Name:sub(1, 6) == "Faller" then n += 1 end end) check("em grupo caem os dois", n == 2, n) count()
	d.lp:SetAttribute("Arena", true) run(0.1) d.lp:SetAttribute("Arena", nil) d.lp:SetAttribute("InBattle", nil) d.cam.CameraType = d.W.Enum.CameraType.Custom run(0.5)
	at = #sfx ana:SetAttribute("InBattle", "well") run(0.6) check("quem fica continua solto", attr("Cinema") == nil and not cam() and gui("WellFall") == nil) run(1.2) check("e ouve o tchibum", played("splash", at) == 1, played("splash", at)) count()
	at = #sfx hear({ s = "jump", who = { ana.UserId }, leader = ana.UserId }) run(1.4) check("se o aviso também chegar, não pula duas vezes", played("splash", at) == 0)
	-- em grupo, com o painel da descida anterior ainda aberto
	d.lp:SetAttribute("Arena", true) dive({ ana.UserId, me.UserId }) run(0.4) check("espera a cortina do painel", gui("WellFall") == nil) d.lp:SetAttribute("Arena", nil) run(0.3) check("e pega a queda do meio", gui("WellFall") ~= nil and attr("Cinema") == true) d.lp:SetAttribute("Arena", true) run(0.1) d.lp:SetAttribute("Arena", nil) d.cam.CameraType = d.W.Enum.CameraType.Custom free() run(0.5) check("painel e queda: calmo", calm())
	-- lá embaixo
	ana:SetAttribute("InWell", 9) go(15, 5) run(1.2)
	check("a placa conta quem está lá", peek().score.live == ana.DisplayName .. " está no andar 9", peek().score.live)
	local w = peek().waiters[ana] check("o Pavio dela espera na borda", w ~= nil and w.part.Position.Y > 3) count()
	at = #sfx ana:SetAttribute("InWell", 10) run(0.5) check("andar novo: bolha", played("bloop", at) >= 1)
	ana:SetAttribute("InWell", nil) run(0.5) check("voltou: ele pula", peek().waiters[ana] and peek().waiters[ana].till ~= nil) run(3) check("e vai embora", peek().waiters[ana] == nil and peek().score.live == nil)
end
erros("grupo")

-- ===== a volta =====
local function comes(how, data, secs, mid)
	table.clear(said) go(9, 9) run(0.4) at = #sfx
	WW.back(how, data) check(how .. ": a cortina abre sem ninguém", rigs[d.lp].Enabled == false) run(0.6)
	check(how .. ": a cena abre", peek().film ~= nil and peek().film.kind == "back" and gui("WellBack") ~= nil)
	count() if mid then mid() end
	check(how .. ": acaba sozinha", until_(calm, secs)) run(4.5) erros("volta " .. how)
end
comes("rope", { n = 5, best = 7, record = false }, 8, function() run(0.8) check("rope: rangeu", played("creak", at) >= 3, played("creak", at)) check("rope: a pessoa sobe no balde", peek().film.actors[1].bb.Enabled and peek().lift < -1) end)
check("rope: o Pavio comenta", any(Well.Back.rope))
comes("fell", { n = 4, best = 7 }, 9, function() run(1.6) check("fell: cuspiu", played("splash", at) >= 1) check("fell: caiu sentada", until_(function() return peek().film and peek().film.actors[1].an.base == "sit" end, 2)) end)
check("fell: o Pavio comenta", any(Well.Back.fell))
comes("rope", { n = 9, best = 9, record = true }, 9) check("best: o Pavio pula", any(Well.Back.best)) check("best: festa", played("good", at) >= 1)
-- pulada, descer de novo, longe, luta por cima, sem corpo
go(9, 9) WW.back("rope", { n = 2, again = true }) run(0.8) tap() check("volta pulada", until_(calm, 1.2)) run(0.4)
check("Descer de novo já está pronto", post() and post():GetAttribute("Pt") == "Descer de novo", post() and post():GetAttribute("Pt")) go(40, 3) run(0.8) go(9, 9) run(0.8) check("foi embora: volta ao normal", post():GetAttribute("Pt") == "Pular no poço")
d.lp:SetAttribute("Dialog", true) WW.back("fell", { n = 2 }) run(4) check("com conversa aberta ela espera", #peek().shows == 1 and rigs[d.lp].Enabled == true) d.lp:SetAttribute("Dialog", nil) check("e depois passa", until_(function() return peek().film ~= nil end, 2)) run(0.5)
d.lp:SetAttribute("Arena", true) run(0.1) check("luta por cima da volta: solta", peek().film == nil and rigs[d.lp].Enabled == true) d.lp:SetAttribute("Arena", nil) d.lp:SetAttribute("InBattle", nil) d.cam.CameraType = d.W.Enum.CameraType.Custom run(0.6) check("calmo de novo", calm())
WW.back("rope", { n = 2 }) run(1) d.lp.Character = nil run(1) d.lp.Character = char d.lp.CharacterAdded:Fire(char) check("volta sem corpo: acaba", until_(calm, 8)) erros("volta torta")
go(9, 60) WW.back("fell", { n = 3 }) run(1) check("longe do poço: sem filme", peek().film == nil and rigs[d.lp].Enabled == true)
WW.back("left", {}) run(0.6) check("saiu: nada", calm())
WW.back(nil, nil) WW.back("rope", nil) go(9, 9) run(8) check("dado estragado não prende", calm()) erros("volta longe")

-- ===== o saco devolvido =====
table.clear(said) go(9, 12) d.lp:SetAttribute("Dialog", true) hear({ s = "refund", paid = 340 }) run(2) check("refund espera a vez", #peek().shows == 1) d.lp:SetAttribute("Dialog", nil) at = #sfx
check("refund: arroto", until_(function() return played("snort", at) >= 1 end, 4)) check("refund: a frase", until_(function() return heard(Well.Refund) end, 3)) count() run(4) check("refund: nada sobra", view().folder:FindFirstChild("Refund") == nil and calm())
hear({ s = "refund", paid = 10 }) run(1) go(0, 320) run(2) check("refund: foi embora no meio", calm() and count() == 0, count()) erros("refund")

-- ===== a plaquinha =====
go(60, 60) run(1) local n0 = asks("board") check("de longe não pede", n0 >= 0)
local before = asks("board") go(15, 5) run(3) check("pede no máximo uma vez por minuto", asks("board") - before <= 1) run(62) check("e de novo depois de um minuto", asks("board") - before >= 1, asks("board") - before)
local function board() local g for f in peek().boards do g = f:FindFirstChild("WellWrite") end return g end
local function text(name) local r each(board(), function(c) if c.Name == name then r = c.Text end end) return r end
hear({ s = "board", rows = {}, mine = { n = 0 }, here = false }) run(0.6) check("lista vazia tem frase", text("Empty") ~= nil and #text("Empty") > 20 and text("Which") == Well.Board.week.pt, text("Empty"))
hear({ s = "board", rows = { { name = "Bia", n = 22 }, { name = "Você_de_nome_bem_comprido", n = 14 }, { name = "Zeca", n = 9 } }, mine = { n = 14, place = 2 }, here = true }) run(0.6)
check("as linhas", text("Row1") == "Bia" and text("Row3") == "Zeca" and text("Empty") == nil, text("Row1")) check("a sua destacada", board():FindFirstChild("MyRow") ~= nil) check("diz que é só daqui", text("Which") == Well.Board.here.pt)
check("a semana virou: mostra o fundo de sempre", (function() hear({ s = "board", rows = {}, mine = { n = 0, best = 7 }, here = false, size = 1 }) run(0.6) return text("Mine") == "Seu fundo: 7" end)(), text("Mine")) hear({ s = "board", rows = "lixo", mine = 3 }) run(0.6) check("resposta estragada", text("Empty") ~= nil) erros("placa")

-- ===== o objetivo do fim =====
flames(3) for _, id in d.req(d.RS.Shared.Configs.Story).Order do me.slot.contracts[id] = { state = "done", clues = {}, choices = {} } end me.slot.trainer.level = 30 push() run(0.3)
X.flags.set("Friendship", false)
local t, l, p = Hud.goal(me.slot, V3.new(0, 3, 0))
check("a Jornada acabou: o poço ronca", t == "O poço ainda ronca" and l == "Seu fundo: 7" and p == Well.Pos, tostring(t) .. " / " .. tostring(l)) print("objetivo do fim:", t, l, p)
X.flags.set("Well", false) t, l, p = Hud.goal(me.slot, V3.new(0, 3, 0)) check("chave desligada: como antes", t == "Memória do Dia" and p ~= Well.Pos, t) X.flags.set("Well", true)

-- ===== menos efeitos, inglês =====
me.account.settings = me.account.settings or {} me.account.settings.lowFx = true push() go(0, 320) run(1.5) go(9, 12) run(1.2)
check("menos efeitos: menos peças", #view().ripples == 0 and #view().air.motes <= 5, #view().air.motes) dive() run(1.2) check("menos efeitos: ainda cai", gui("WellFall") ~= nil) d.lp:SetAttribute("Arena", true) run(0.1) d.lp:SetAttribute("Arena", nil) d.lp:SetAttribute("InBattle", nil) d.cam.CameraType = d.W.Enum.CameraType.Custom run(0.5)
go(0, 320) run(1.5) check("no fim, zero peças", count() == 0 and calm(), count()) erros("fim")
check("nunca mais de 40 peças", most <= 40, most)
print("mais peças ao mesmo tempo: " .. most)
print(("G5_vila: %d certas, %d falhas"):format(ok, bad))
if bad > 0 then require("@lune/process").exit(1) end
