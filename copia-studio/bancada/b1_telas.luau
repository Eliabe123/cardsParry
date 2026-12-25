--!nocheck
-- Obra B1: as telas da história de verdade (conversa, votação, dado, cenas, epílogo, presente) contra o servidor de verdade.
local X = require("./telas")
local K, W, L = X.K, X.W, X.L
local V3 = require("@lune/roblox").Vector3
math.randomseed(4)
local ok, bad = 0, {}

local function is(c, m) if c then ok += 1 else table.insert(bad, m) print("  FALHOU: " .. m) end return c end
local function eq(a, b, m) return is(a == b, ("%s (veio %s, esperado %s)"):format(m, tostring(a), tostring(b))) end
local function run(s) W.run(function() return false end, s) end
-- as marcas do mapa também são as de verdade
local dev = K.device
K.device = function(G, pl, all, o) o.over["Controllers/Consequences"] = nil return dev(G, pl, all, o) end

local function open(o)
	o.noIntro = true
	local d = X.new(o)
	d.St = d.mods.StoryService
	-- nada ataca sozinho: aqui só interessa a história
	local function calm() for _, c in d.mods.WorldSpawns.creatures() do c.aggro = false if c.state == "chase" then c.state = "wander" end end W.delay(0.05, calm) end
	calm()
	d.dice = {}
	d.St.roll = function() return if #d.dice > 0 then table.remove(d.dice, 1) else 11 end
	d.Story = d.G.W.req(d.G.W.node("ReplicatedStorage", "ReplicatedStorage", nil).Shared.Configs.Story)
	d.me = d.all[1]
	K.spawn(d.req(d.top.Controllers.Consequences).start)
	local click = d.click
	d.click = function(b) if not b then table.insert(bad, "botão que não apareceu, linha " .. debug.info(2, "l")) print("  FALHOU: botão que não apareceu, linha " .. debug.info(2, "l")) return end click(b) end

	run(3)
	d.spot = function(id) for _, p in d.CS:GetTagged("NpcSpot") do if p:GetAttribute("NpcId") == id then return p end end end
	d.near = function(pl, id) local p = d.spot(id).Position d.go(pl, V3.new(p.X + 4, 3, p.Z)) run(0.6) end
	d.talk = function(id) d.trigger(d.spot(id):FindFirstChildOfClass("ProximityPrompt")) run(0.8) end
	d.gui = function(n) return d.pg:FindFirstChild(n) end
	d.dlg = function() for _, f in d.gui("Story"):GetChildren() do if f.ClassName == "Frame" and f.Size.X.Offset == 580 then return f end end end
	d.said = function(pat) -- algum texto visível na tela casa com isto?
		for _, g in d.pg:GetChildren() do if g.ClassName == "ScreenGui" and g.Enabled then for _, l in g:GetDescendants() do
			if (l.ClassName == "TextLabel" or l.ClassName == "TextButton") and l.Text:find(pat) then
				local vis, q = true, l while q and q ~= g do if q.Visible == false or q.Name == "Leaving" then vis = false break end q = q.Parent end
				if vis then return true end
			end
		end end end
		return false
	end
	d.free = function() return d.cam.CameraType.Name == "Custom" and d.me.attrs.Dialog == nil and d.PPS.Enabled end
	return d
end
local function close(d) is(#K.errors == 0, "sem erro nas telas: " .. (K.errors[1] and (tostring(K.errors[1].err) .. "\n" .. K.errors[1].tb) or "")) is(#d.warns == 0, "sem aviso: " .. tostring(d.warns[1])) eq(#L.refused, 0, "nenhum pedido recusado") end
local function ready(pl, cid) pl.slot.contracts[cid] = { state = "ready", clues = { ["1"] = true, ["2"] = true, ["3"] = true } } end
-- espera a condição, no máximo s segundos; devolve quanto levou
local function wait(fn, s) local t = W.clock W.run(fn, s) return fn(), W.clock - t end

print("== sozinho: conversa, pedido, cena de amizade e presente")
local d = open({ players = { { level = 6, deck = { "brasinha" } } }, touch = true })
d.near(d.me, "mara") d.talk("mara")
is(d.dlg().Visible, "a conversa abriu") is(d.findBtn("Vou ouvir essa voz"), "oferece o contrato") eq(d.me.attrs.Dialog, true, "os avisos do mapa param")
for _, b in d.buttons(function(_, g) return g.Name == "Story" end) do is(b.Size.Y.Offset >= 44, "botão com 44 ou mais: " .. d.textOf(b)) end
is(d.said("Aceitar contrato"), "embaixo, o que o botão faz")
d.click(d.findBtn("Sente falta dos peixes")) run(0.02)
eq(d.findBtn("Vou ouvir essa voz"), nil, "depois do toque os outros botões apagam até a resposta")
run(0.8)
is(d.said("carta de Água"), "ela pede a carta") d.click(d.findBtn("Pode deixar")) run(0.8)
is(d.me.slot.friendship.mara.quest, "pedido aceito")
d.click(d.findBtn("^Sair")) run(1) is(not d.dlg().Visible, "saiu") 
eq(d.spot("mara").Parent ~= nil, true, "")
d.G.Data.addCard(d.me, d.G.Data.newCard("gotinha", { sync = 60 }), "sim") for u, c in d.me.slot.cards do if c.species == "gotinha" and not table.find(d.me.slot.deck, u) then table.insert(d.me.slot.deck, u) end end d.G.Data.push(d.me)
run(8)
is(d.free(), "câmera e avisos livres")
d.talk("mara") d.click(d.findBtn("Contar a novidade")) run(1.2)
is(d.said("A outra vara"), "a cena abriu com o nome dela") is(not d.dlg().Visible, "a janela da conversa saiu") eq(d.cam.CameraType.Name, "Scriptable", "a câmera é da cena") eq(d.me.attrs.Dialog, true, "nada do mapa por cima")
local skip = d.findBtn("^Pular") is(skip and skip.Size.Y.Offset >= 44, "Pular dá para tocar")
wait(function() return d.said("Faz três anos") end, 20) is(d.said("Faz três anos"), "anda sozinha para a segunda fala")
wait(function() return d.said("Pérola da Maré") end, 30) is(d.said("Pérola da Maré"), "a última fala diz o presente")
local done, took = wait(d.free, 30) is(done, "a cena acaba e devolve tudo") print(("   cena sem tocar em nada: mais %.1f s"):format(took))
eq(d.me.slot.friendship.mara.claimed, 1, "nível 1")

print("== pular a cena")
run(1) d.me.slot.friendship.mara.claimed = 0 d.talk("mara") d.click(d.findBtn("Sente falta dos peixes")) run(0.6) d.click(d.findBtn("Pode deixar")) run(0.6)
d.click(d.findBtn("Contar a novidade")) run(1.2) d.click(d.findBtn("^Pular"))
is((wait(d.free, 3)), "Pular solta em menos de 3 s")

print("== o dado: 20 com cena, epílogo e carta, um de cada vez")
ready(d.me, "lagoa") d.G.Data.push(d.me) d.near(d.me, "mara") d.talk("mara")
is(d.said("^12%+$"), "o alvo do dado está no botão, numa peça só dele") is(not d.said("Talentos de"), "sem Talento nenhum, não fala deles")
d.click(d.findBtn("^Voltar") or d.findBtn("^Sair")) run(1.5) d.me.slot.trainer.talents = { "calma" } d.G.Data.push(d.me) run(0.5) d.near(d.me, "mara") d.talk("mara")
is(d.said("Talentos de Espírito"), "com um Talento, diz de onde viria o bônus")
d.dice = { 20 }
d.click(d.findBtn("Conversar e libertar")) run(1.5) is(not d.said("prende a respiração"), "a cena não conta o resultado antes do dado")
wait(function() return d.said("prende a respiração") end, 8) is(d.said("prende a respiração"), "cena do 20") is(not d.said("O Eco mergulhou"), "o fim espera a cena")
wait(function() return d.said("O Eco mergulhou") end, 40) is(d.said("O Eco mergulhou"), "epílogo") is(d.said("%+5 Selos"), "e o que chegou")
wait(function() for _, e in d.log do if e.kind == "sfx" then end end return d.said("O Eco da Lagoa") and d.findBtn("^Continuar") ~= nil end, 30)
is(d.findBtn("^Continuar"), "a carta de presente abre depois") d.click(d.findBtn("^Continuar"))
is((wait(d.free, 5)), "e o mapa volta")
is(d.ws:FindFirstChild("Mark_lagoa"), "a marca ficou no mapa")
is(not d.ws:FindFirstChild("Mark_late_lagoa"), "a consequência tardia ainda não")

print("== consequência tardia")
d.me.slot.contracts.lagoa.doneAt = os.time() - 700
d.go(d.me, V3.new(14, 3, 6)) wait(function() return d.said("balde do poço") end, 8)
is(d.said("balde do poço"), "o narrador conta, no poço") is(d.said("tempos depois"), "com o nome do contrato")
is((wait(d.free, 15)), "e devolve a câmera") is(d.ws:FindFirstChild("Mark_late_lagoa"), "a marca tardia apareceu")
run(5) is(not d.said("balde do poço"), "uma vez só")
close(d)

print("== final longe da marca não prende a câmera (achado 1 das telas)")
d = open({ players = { { level = 6, deck = { "brasinha" } } } })
d.spot("brasa").Position = V3.new(3, 1.5, 32) -- de noite, na fogueira
ready(d.me, "ruina") d.G.Data.push(d.me) d.near(d.me, "brasa") d.dice = { 18 }
d.talk("brasa") d.click(d.findBtn("Dizer o nome do fogo"))
wait(function() return d.findBtn("^Continuar") ~= nil end, 30) is(d.findBtn("^Continuar"), "a carta abriu") d.click(d.findBtn("^Continuar"))
is((wait(d.free, 4)), "câmera e avisos livres")
print("== 1 natural: cena, e depois a caçada")
ready(d.me, "vento") d.G.Data.push(d.me) d.near(d.me, "tito") d.dice = { 1 } d.talk("tito") d.click(d.findBtn("Tocar o sino"))
wait(function() return d.said("No seu pé") end, 10) is(d.said("No seu pé"), "cena do 1")
is((wait(d.free, 40)), "acaba sozinha") eq(d.me.slot.contracts.vento.state, "hunt", "e o contrato vira caçada")
print("== luta no meio da cena")
d.me.slot.friendship.brasa = { points = 2, claimed = 0, lastTalk = 5, quest = { lv = 1, n = 3 } } d.G.Data.push(d.me)
d.near(d.me, "brasa") d.talk("brasa") d.click(d.findBtn("Contar a novidade")) run(1.5) is(d.said("Cheiro de fumaça"), "a cena está no ar")
local c = d.mods.WorldSpawns.spawnNow("brasinha", V3.new(8, 0, 32), 1) d.mods.WorldSpawns.startEncounter({ d.me }, c.id, false) run(2)
is(not d.said("Cheiro de fumaça"), "a luta fecha a cena") eq(d.me.attrs.Dialog, nil, "sem trava") is(d.pg:FindFirstChild("Combat"), "a tela da luta está lá")
close(d)

print("== marcas: cada final deixa a sua, na hora e tempo depois; e o contrato só com dados também")
d = open({ players = { { level = 6, deck = { "brasinha" } } } })
for _, x in { { 4, 7, 0.14, 11 }, { 6.4, 7, 0.14, 11 }, { 5.2, 1.6, 3, 0.3 } } do local p = K.inst("Part") p.Name = "Swing" p.Position = V3.new(x[1], x[2], 122) p.CFrame = require("@lune/roblox").CFrame.new(x[1], x[2], 122) p.Size = V3.new(x[3], x[4], 0.2) p.Parent = d.ws:FindFirstChild("World") end
d.Story.Contracts.novo = { npc = "mara", level = 1, title = { pt = "a", en = "a" }, site = V3.new(20, 0, 60), endings = {}, later = { pt = "a", en = "a" } }
for _, ending in { "fight", "capture", "talk" } do
	for _, cid in { "lagoa", "vento", "ruina", "novo" } do d.me.slot.contracts[cid] = { state = "done", clues = {}, ending = ending, doneAt = os.time(), lateShown = true } end
	d.G.Data.push(d.me)
	for _, at in { V3.new(9, 3, 8), V3.new(4, 3, 119), V3.new(14, 3, -12) } do d.go(d.me, at) d.cam.CFrame = require("@lune/roblox").CFrame.new(at + V3.new(0, 8, 14)) run(3) end
	for _, cid in { "lagoa", "vento", "ruina", "novo" } do for _, k in { "Mark_" .. cid, "Mark_late_" .. cid } do local f = d.ws:FindFirstChild(k) is(f and #f:GetDescendants() > 0 or f and cid == "vento" and ending == "talk", k .. " (" .. ending .. ")") end end
end
local vivos = K.live
d.me.slot.contracts = {} d.G.Data.push(d.me) run(1)
for _, f in d.ws:GetChildren() do if f.Name:find("^Mark_") then is(false, "outra aventura: sobrou " .. f.Name) end end
for _, p in d.ws:FindFirstChild("World"):GetChildren() do if p.Name == "Swing" then is(math.abs(p.CFrame.Position.Z - 122) < 0.01, "o balanço volta ao lugar") end end
d.Story.Contracts.novo = nil
close(d)

print("== em grupo: votação, empate e o mesmo dado para todos")

d = open({ players = { { level = 6, deck = { "brasinha" } }, { level = 6, deck = { "zunido" } } }, touch = true })
local amiga = d.all[2]
local ouviu = {} amiga.hear = function(n, x) ouviu[n] = x if n == "PartyInvited" then W.delay(0.3, function() d.G.handlers.PartyAccept(amiga, true) end) end end
d.near(d.me, "mara") d.near(amiga, "mara")
d.G.handlers.PartyInvite(d.me, { userId = amiga.UserId }) run(2)
ready(d.me, "lagoa") ready(amiga, "lagoa") d.G.Data.push(d.me)
d.G.handlers.StoryChoose(amiga, { npc = "mara", opt = "end_fight" }) run(1)
is(d.said("Decisão do grupo"), "a janela abriu para quem não pediu") is(d.said("1 de 2 votaram"), "diz quantos votaram") eq(d.me.attrs.Dialog, true, "o controle alcança")
local vb = d.buttons(function(_, g) return g.Name == "StoryTop" end) eq(#vb, 3, "três botões") for _, b in vb do is(b.Size.Y.Offset >= 44, "44 ou mais") end
d.dice = { 15 }
d.click(d.findBtn("^Conversar e libertar")) run(0.6) is(d.said("Empate!"), "empate avisado")
wait(function() return d.said("11%-20 Conversar") end, 4) is(d.said("1%-10 Enfrentar o Eco"), "o que cada número decide") is(not d.said("Decisão do grupo"), "a janela saiu da frente do dado")
d.dice = { 16 }
run(3) wait(function() return d.said("Precisa de") end, 6) is(d.said("Precisa de 12 ou mais"), "15 deu conversa: rola o dado do contrato")
wait(function() return d.said("O Eco mergulhou") end, 12) is(d.said("O Eco mergulhou"), "e os dois terminam") eq(amiga.slot.contracts.lagoa.ending, "talk", "a amiga também")
wait(function() return d.findBtn("^Continuar") ~= nil end, 20) d.click(d.findBtn("^Continuar")) is((wait(d.free, 5)), "tudo livre no fim")
print("== votação abandonada fecha sozinha")
ready(d.me, "lagoa") ready(amiga, "lagoa") d.G.Data.push(d.me) d.G.handlers.StoryChoose(amiga, { npc = "mara", opt = "end_fight" }) run(1) is(d.said("Decisão do grupo"), "abriu")
d.go(d.me, V3.new(60, 3, 100)) run(1.5) is(not d.said("Decisão do grupo"), "longe demais: perde a vez e a janela fecha") eq(d.me.attrs.Dialog, nil, "sem trava")
close(d)

print("== encontro da estrada: app, answer e pos")
d = open({ players = { { level = 3, deck = { "brasinha" } } } })
local pedidos = {}
d.G.handlers.RoadAnswer = function(pl, x) table.insert(pedidos, x) if x.opt == "mais" then W.delay(0.1, function() pl.hear("StoryView", { npc = "viajante", name = "Viajante", app = { body = 1, hair = 2, outfit = 3, skin = 1, hairColor = 2 }, text = "Obrigado. A estrada parece menor agora.", options = { { id = "close", label = "Seguir" } }, answer = "RoadAnswer", pos = V3.new(12, 3, 60) }) end) end end
d.go(d.me, V3.new(10, 3, 60)) run(0.5)
local v = { npc = "viajante", name = "Viajante", app = { body = 1, hair = 2, outfit = 3, skin = 1, hairColor = 2 }, text = "Perdi o nome da minha cidade. Você tem um sobrando?", options = { { id = "mais", label = "Dividir o pão\nPerde 10 de ouro" }, { id = "nada", label = "Seguir viagem" }, { id = "close", label = "Sair" } }, answer = "RoadAnswer", pos = V3.new(12, 3, 60) }
d.me.hear("StoryView", v) run(1)
is(d.said("Perdi o nome"), "a conversa abriu") is(not (function() for _, x in d.dlg():GetDescendants() do if x.Name:find("^Icon_heart") then return true end end end)(), "sem corações") eq(d.cam.CameraType.Name, "Scriptable", "a câmera enquadra o lugar dele")
d.click(d.findBtn("Dividir o pão")) run(1) eq(pedidos[1] and pedidos[1].npc .. "/" .. pedidos[1].opt, "viajante/mais", "a resposta vai para o Remote do encontro") is(d.said("A estrada parece menor"), "e a fala seguinte aparece")
d.click(d.findBtn("^Seguir")) run(1) eq(#pedidos, 1, "fechar é só da tela") is(d.free(), "livre")
d.me.hear("StoryView", v) run(1) d.click(d.findBtn("Seguir viagem")) run(3) is(not d.dlg().Visible, "sem resposta, a janela fecha sozinha") is((wait(d.free, 8)), "e solta a câmera")
d.me.hear("StoryView", v) run(1) d.go(d.me, V3.new(40, 3, 60)) run(2) is(not d.dlg().Visible, "andou: fecha") is(d.free(), "livre")
close(d)

print("== a luta do dia não gasta a história (achado 8 das telas)")
d = open({ players = { { level = 8, deck = { "brasinha" } } } })
d.me.hear("CombatStarted", { battleId = "x1", enemy = { species = "forjao", isBoss = true, level = 5, name = { pt = "a", en = "a" }, element = "Fire" } })
d.me.hear("CombatStateUpdated", { id = "x1", daily = true })
run(14) eq(d.me.slot.flags.cut_boss1, nil, "a apresentação continua guardada")
d.me.hear("CombatEnded", { battleId = "x1", boss = true, win = true, daily = true, species = "forjao", rewards = {}, result = "Victory" }) run(6)
eq(d.me.slot.flags.cut_turn, nil, "e a virada também")

print(("b1_telas: %d conferidos, %d falhas"):format(ok, #bad))
if #bad > 0 then require("@lune/process").exit(1) end
