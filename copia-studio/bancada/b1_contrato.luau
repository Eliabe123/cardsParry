--!nocheck
-- Obra B1: um contrato novo do mesmo morador, só com dados (nenhum código), jogado do convite à consequência tardia.
local X = require("./b1_apoio")
local M, V3 = X.M, X.V3
math.randomseed(3)
local STORY = "ReplicatedStorage/Shared/Configs/Story"
local NOVO = [[
S.Contracts.remo = {
	npc = "mara", level = 1, target = { species = "gotinha", level = 1 }, site = Vector3.new(-56, 0, 40),
	title = { pt = "O Remo Perdido", en = "The Lost Oar" },
	intro = { pt = "Um remo voltou sozinho. Vê de onde ele veio?", en = "An oar came back alone. See where it came from?" },
	search = { pt = "Olha a margem.", en = "Check the shore." }, ready = { pt = "E agora?", en = "What now?" }, hunt = { pt = "Ela levou o remo.", en = "It took the oar." },
	clues = { { pos = Vector3.new(-50, 1, 44), text = { pt = "Um risco na areia.", en = "A line in the sand." } } },
	endings = {
		fight = { label = { pt = "Buscar o remo", en = "Get the oar" }, cost = { pt = "Alguém fica sem brinquedo.", en = "Someone loses a toy." }, hunt = true, rewards = { gold = 50 }, friend = 1, flag = "remo_fought" },
		talk = { label = { pt = "Trocar por outro", en = "Trade for another" }, cost = { pt = "Pode dar errado.", en = "It may go wrong." }, d20 = 8, rewards = { seals = 1 }, friend = 2, flag = "remo_traded" },
	},
	later = { pt = "Dois remos encostados na fogueira.", en = "Two oars leaning by the campfire." },
}
table.insert(S.Order, "remo")
return S]]
local A = X.server("A", { patch = { [STORY] = function(src) local n; src, n = src:gsub("return S%s*$", function() return NOVO end) assert(n == 1) return src end } })
local mara = X.npc(A, "mara").Position
local MARA = V3.new(mara.X + 4, 3, mara.Z)
local ana = X.join(A, 1, "Ana", MARA)
local function st(cid) return A.D.slot(ana).contracts[cid] or { state = "none" } end
X.talkTo(A, ana, "mara")
X.eq(X.last(A, ana, "StoryView").title, "O Eco da Lagoa", "primeiro, o contrato antigo")
A.D.slot(ana).contracts.lagoa = { state = "done", clues = {}, ending = "talk", doneAt = 0, lateShown = true }
X.talkTo(A, ana, "mara")
X.eq(X.last(A, ana, "StoryView").title, "O Remo Perdido", "acabou o antigo: aparece o novo")
X.choose(A, ana, "mara", "accept") X.eq(st("remo").state, "active", "aceito")
X.is(X.clue(A, ana, "remo", 1), "a pista nasceu no mapa") X.eq(st("remo").state, "ready", "uma pista bastava")
X.talkTo(A, ana, "mara")
local v = X.last(A, ana, "StoryView")
X.is(X.opt(v, "end_fight") and X.opt(v, "end_talk") and not X.opt(v, "end_capture"), "só os finais que existem")
X.is(X.opt(v, "end_talk"):find("Sem bônus aqui", 1, true), "sem atributo, o botão diz que não há bônus")
A.dice = { 1 }
X.choose(A, ana, "mara", "end_capture") X.eq(st("remo").state, "ready", "final que não existe não vale")
X.choose(A, ana, "mara", "end_talk") M.runFor(5)
X.eq(X.count(A, ana, "StoryScene"), 0, "sem cena própria") X.is(X.last(A, ana, "Narrator").text:find("Falhou"), "o narrador cuida")
X.eq(st("remo").state, "hunt", "o 1 vira luta")
local h = X.hunted(A, "remo") X.eq(#h, 1, "a criatura do contrato apareceu")
A.D.slot(ana).firstCaptureDone = false
A.go(ana, h[1].part.Position + V3.new(4, 0, 0))
X.fight(A, { ana }, h[1], "seal")
X.eq(st("remo").state, "done", "contrato fechado") X.eq(st("remo").ending, "fight", "capturou, mas este contrato só tem o final da luta")
X.eq(X.last(A, ana, "StoryDone").text, "Dois remos encostados na fogueira.", "sem fala de epílogo, vale a do contrato")
A.go(ana, V3.new(24, 3, -10)) M.runFor(610)
A.go(ana, V3.new(2, 3, 28)) M.runFor(3)
X.eq(X.last(A, ana, "StoryLate") and X.last(A, ana, "StoryLate").id, "remo", "a consequência tardia usa a fogueira da vila")
A.go(ana, MARA) X.talkTo(A, ana, "mara")
X.eq(X.last(A, ana, "StoryView").text, A.Story.Npcs.mara.greet.pt, "sem fala de depois, ela cumprimenta") X.is(X.opt(X.last(A, ana, "StoryView"), "friend"), "e a amizade segue")
X.done("b1_contrato", { A })
