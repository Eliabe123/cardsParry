--!nocheck
-- Obra B1: as nove missões de amizade no servidor de verdade: pedir, cumprir, contar, receber.
local X = require("./b1_apoio")
local M, V3 = X.M, X.V3
math.randomseed(9)
local A = X.server("A")
local RS = A.game:GetService("ReplicatedStorage")
local Bus = A.req("ServerScriptService/Server/Core/EventBus")
local at = {}
for _, id in { "mara", "tito", "brasa" } do local p = X.npc(A, id).Position at[id] = V3.new(p.X + 4, 3, p.Z) end
local ana = X.join(A, 1, "Ana", at.mara)
local s = A.D.slot(ana)
local levels = {}
Bus.on("FriendLevel", function(_, npc, lv) table.insert(levels, npc .. lv) end)
local function f(npc) return s.friendship[npc] end
local function view() return X.last(A, ana, "StoryView") end
-- pede a missão do jeito que a pessoa faz: conversa, "posso ajudar?", "pode deixar"
local function ask(npc)
	A.go(ana, at[npc])
	X.talkTo(A, ana, npc)
	X.choose(A, ana, npc, "friend")
	X.eq(view().text, A.Story.Npcs[npc].quests[(f(npc).claimed or 0) + 1].ask.pt, npc .. ": faz o pedido")
	X.choose(A, ana, npc, "friend_yes")
	X.is(f(npc).quest ~= nil, npc .. ": pedido aceito")
	local n = X.count(A, ana, "StoryScene")
	X.choose(A, ana, npc, "friend")
	X.eq(X.count(A, ana, "StoryScene"), n, npc .. ": ainda não cumpriu") X.eq(view().text, A.Story.Npcs[npc].quests[(f(npc).claimed or 0) + 1].wait.pt, npc .. ": espera")
end
local function tell(npc, lv)
	M.runFor(2)
	X.is(X.last(A, ana, "Narrator").title:find("Pedido"), npc .. lv .. ": o jogo avisa que está pronto")
	A.go(ana, at[npc])
	X.talkTo(A, ana, npc)
	X.eq(X.opt(view(), "friend"), "Contar a novidade", npc .. lv .. ": o botão muda")
	local n = X.count(A, ana, "StoryScene")
	X.choose(A, ana, npc, "friend") X.choose(A, ana, npc, "friend")
	local sc = X.last(A, ana, "StoryScene")
	X.eq(X.count(A, ana, "StoryScene"), n + 1, npc .. lv .. ": uma cena, uma vez") X.eq(sc.level, lv, npc .. lv .. ": a cena do nível") X.eq(f(npc).claimed, lv, npc .. lv .. ": nível guardado")
	return sc
end
local function win(element, elite, species) -- termina uma luta de verdade contra uma criatura desse elemento
	local WS = A.Registry().WorldSpawns
	local c = WS.spawnNow(species, V3.new(200, 0, 40), 1, elite)
	A.go(ana, c.part.Position + V3.new(4, 0, 0))
	return X.fight(A, { ana }, c)
end

print("== conversar não sobe mais o nível")
X.talkTo(A, ana, "mara") X.eq(view().friend, 0, "sem corações no começo")
X.choose(A, ana, "mara", "talk_npc") X.eq(f("mara").points, 1, "a primeira conversa aproxima")
local seen = { [view().text] = true }
for _ = 1, 12 do X.choose(A, ana, "mara", "talk_npc") seen[view().text] = true end
X.eq(f("mara").points, 1, "as outras são só conversa") X.eq(f("mara").claimed, 0, "nem nível, nem presente")
local n = 0 for _ in seen do n += 1 end X.eq(n, 2, "duas conversas agora; as outras pedem mais amizade")
X.choose(A, ana, "mara", "friend_yes") X.is(f("mara").quest, "aceitar direto vale o mesmo que o botão") f("mara").quest = nil

print("== Mara")
s.gold = 0
ask("mara")
local agua = A.D.newCard("gotinha", { origin = "capture" }) A.D.addCard(ana, agua, "teste") if not table.find(s.deck, agua.uuid) then table.insert(s.deck, agua.uuid) end
local sc = tell("mara", 1)
X.is(sc.gift:find("Pérola da Maré"), "a fala diz o presente") X.is(table.find(s.trainer.relics, "perola") or X.is(true, ""), "")
local tem = false for _, g in s.gear do if g.id == "perola" then tem = true end end X.is(tem, "a relíquia chegou")
A.go(ana, at.mara) X.talkTo(A, ana, "mara") X.choose(A, ana, "mara", "friend")
X.eq(view().text, A.Story.Npcs.mara.quests[2].soon.pt, "Treinador novo demais: ela diz por quê, sem número na cara") X.eq(f("mara").quest, nil, "e não aceita ainda")
s.trainer.level = 3
ask("mara")
s.campfire.meal = { id = "tea", untilTime = 1766600000 + math.floor(M.clock) + 60 }
tell("mara", 2) X.eq(s.gold, 150, "150 de ouro") X.eq(X.last(A, ana, "CardGift").species, "anzol", "a carta abre em cena")
s.contracts.lagoa = { state = "done", clues = {}, ending = "capture", doneAt = 0, lateShown = true }
A.D.giveGear(ana, "relic", "lente", "teste") s.gold = 0
A.go(ana, at.mara) X.talkTo(A, ana, "mara") X.choose(A, ana, "mara", "friend")
X.eq(view().text, A.Story.Npcs.mara.quests[3].soonLevel.pt:format(11), "o último pedido dela espera o nível 11, e ela diz")
X.choose(A, ana, "mara", "friend_yes") X.eq(f("mara").quest, nil, "e não dá para furar a fila")
s.trainer.level = 11
ask("mara")
s.trainer.level = 3 -- quem aceitou antes de o nível mudar termina do mesmo jeito
local WS = A.Registry().WorldSpawns
s.firstCaptureDone = false s.seals = 5
local c = WS.spawnNow("bolha", V3.new(200, 0, 40), 1) A.go(ana, c.part.Position + V3.new(4, 0, 0))
X.fight(A, { ana }, c, "seal")
s.gold = 0
sc = tell("mara", 3)
X.eq(s.gold, 180, "relíquia repetida vira 180 de ouro") X.is(sc.gift:find("180") and not sc.gift:find("%%d"), "e a fala diz: " .. sc.gift) X.eq(sc.ending, "capture", "a cena lembra o final do contrato")
X.talkTo(A, ana, "mara") X.eq(X.opt(view(), "friend"), nil, "amizade completa: sobra a conversa") X.is(X.opt(view(), "talk_npc"), "que continua lá") X.eq(view().friend, 3, "três corações")

print("== Tito")
ask("tito")
s.stats.parries = (s.stats.parries or 0) + 6
tell("tito", 1)
ask("tito")
RS:SetAttribute("Night", false) A.go(ana, V3.new(60, 6, 48)) M.runFor(3) X.eq(f("tito").quest.n, 0, "de dia o vento tem vergonha")
A.Lighting.ClockTime = 22 M.runFor(1) RS:SetAttribute("Night", true) M.runFor(3) X.eq(f("tito").quest.n, 1, "de noite, no morro") X.eq(X.last(A, ana, "Narrator").text, A.Story.Npcs.tito.quests[2].got.pt, "e a pessoa ouve o nome")
A.Lighting.ClockTime = 10 RS:SetAttribute("Night", false)
local selos = s.seals tell("tito", 2) -- com a obra C, a quinta espécie do Álbum também dá 5 Selos nesta mesma hora
X.is(s.seals - selos == 5 or s.seals - selos == 10, "5 Selos")
X.talkTo(A, ana, "tito") X.choose(A, ana, "tito", "friend") X.eq(view().text, A.Story.Npcs.tito.quests[3].soon.pt, "o contrato do Tito vem antes")
s.contracts.vento = { state = "done", clues = {}, ending = "talk", doneAt = 0, lateShown = true }
X.choose(A, ana, "tito", "friend") X.eq(view().text, A.Story.Npcs.tito.quests[3].soonLevel.pt:format(9), "depois do contrato, o nível 9")
s.trainer.level = 9
ask("tito")
X.is(win("Fire", "Swift", "brasinha"), "Elite 1") X.eq(f("tito").quest.n, 1, "uma Elite") X.is(X.last(A, ana, "Narrator").text:find("1/2", 1, true), "o jogo mostra quanto falta")
win("Fire", nil, "brasinha") X.eq(f("tito").quest.n, 1, "criatura comum não conta")
win("Fire", "Swift", "brasinha") tell("tito", 3)

print("== Dona Brasa")
ask("brasa")
for _ = 1, 3 do win("Fire", nil, "brasinha") end
tell("brasa", 1)
ask("brasa")
local fj = A.D.newCard("forjao", { origin = "capture" }) A.D.addCard(ana, fj, "teste") if not table.find(s.deck, fj.uuid) then s.deck[#s.deck] = fj.uuid end
s.vanguard = s.deck[1]
tell("brasa", 2)
s.contracts.ruina = { state = "done", clues = {}, ending = "fight", doneAt = 0, lateShown = true }
A.go(ana, at.brasa) s.trainer.level = 11 X.talkTo(A, ana, "brasa") X.choose(A, ana, "brasa", "friend")
X.eq(view().text, A.Story.Npcs.brasa.quests[3].soonLevel.pt:format(12), "o da Dona Brasa espera o nível 12")
s.trainer.level = 12
ask("brasa")
s.trainer.weaponLevels[s.trainer.weapon] = 2
tell("brasa", 3)
X.eq(table.concat(levels, " "), "mara1 mara2 mara3 tito1 tito2 tito3 brasa1 brasa2 brasa3", "FriendLevel saiu nos nove")

print("== chave desligada")
RS:SetAttribute("Flag_Friendship", false)
f("brasa").claimed = 2
X.talkTo(A, ana, "brasa") X.eq(view().friend, nil, "sem corações") X.eq(X.opt(view(), "friend"), nil, "sem pedido")
X.choose(A, ana, "brasa", "friend") X.eq(view().text, A.Story.Npcs.brasa.off.friendship.pt, "pedido forjado: resposta educada")
X.choose(A, ana, "brasa", "talk_npc") X.is(#view().text > 0, "conversar continua")
RS:SetAttribute("Flag_Friendship", nil)
print("== longe ou em luta, nada acontece")
A.go(ana, V3.new(200, 3, 20)) n = X.count(A, ana, "StoryView") X.choose(A, ana, "mara", "talk_npc") X.eq(X.count(A, ana, "StoryView"), n, "longe demais")
X.done("b1_amizade", { A })
