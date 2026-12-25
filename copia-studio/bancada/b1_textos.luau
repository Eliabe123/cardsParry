--!nocheck
-- Obra B1: todo texto da história cabe onde vai aparecer, nas duas línguas, medido com a fonte de verdade.
local M = require("./servidor")
local F = require("./fonte")
local A = M.server("A", { studio = false })
A.start() M.runFor(2)
local Story = A.req("ReplicatedStorage/Shared/Configs/Story")
local Dice = A.req("ReplicatedStorage/Shared/Logic/Dice")
local MED, BOLD, MERRI = F.load("Montserrat-Medium.ttf"), F.load("Montserrat-Bold.ttf"), F.load("Merriweather-Regular.ttf")
local bad, n, worst, apertado = 0, 0, {}, {}
-- quantas linhas o texto ocupa numa caixa desta largura (quebra por palavra, como o Roblox)
local function lines(font, text, size, width)
	local count = 0
	for _, para in text:split("\n") do
		local x, l = 0, 1
		for i, word in para:split(" ") do
			local w = F.em(font, word) * size
			local sp = if i > 1 then F.em(font, " ") * size else 0
			if x > 0 and x + sp + w > width then l += 1 x = w else x += sp + w end
		end
		count += l
	end
	return count
end
local function fits(where, font, text, size, width, max)
	n += 1
	local l = lines(font, text, size, width)
	local full = F.em(font, text) * size / (width * max)
	worst[where] = math.max(worst[where] or 0, full)
	if max == 1 and full > 0.77 then table.insert(apertado, ("%3.0f%% %s: %s"):format(full * 100, where, text)) end
	if l > max then bad += 1 print(("  NAO CABE (%s: %d linhas de %d): %s"):format(where, l, max, text)) end
end
local TEXT, OPT = 416, 402
local function both(fn) for _, lang in { "pt", "en" } do fn(lang) end end
local function talk(t, max) both(function(lang) fits("fala", MED, t[lang], 15, TEXT, max or 2) end) end
local function narr(t) both(function(lang) fits("narrador", MERRI, t[lang], 16, 560, 2) end) end
local function scene(l, npc) both(function(lang) if npc then fits("cena, morador", MED, l[lang], 17, 446, 3) else fits("cena, narrador", MERRI, l[lang], 17, 536, 3) end end) end
local function head(t, extra) both(function(lang) fits("opcao", BOLD, t[lang] .. (extra or ""), 14, OPT, 1) end) end
local function sub(t) both(function(lang) fits("preco", MED, t[lang], 12, OPT, 1) end) end
for id, npc in Story.Npcs do
	local soon = npc.soonLevel or { pt = "(Volte no nível %d.)", en = "(Come back at level %d.)" }
	local function arrives(t) both(function() talk({ pt = t.pt .. "\n" .. soon.pt:format(5), en = t.en .. "\n" .. soon.en:format(5) }, 4) end) end
	arrives(npc.greet)
	for _, l in npc.hello do talk(l) arrives(l) end
	talk(npc.known) talk(npc.off.contracts) talk(npc.off.friendship)
	for _, c in npc.chat do talk(c) end
	for _, q in npc.quests do
		talk(q.ask, 3) talk(q.wait, 3) head(q.offer)
		if q.soonLevel then talk({ pt = q.soonLevel.pt:format(12), en = q.soonLevel.en:format(12) }, 3) end
		if q.soon then talk(q.soon, 3) end
		if q.got then narr(q.got) end
		sub(q.task) narr({ pt = q.task.pt .. ": feito. Conte para " .. npc.name .. ".", en = q.task.en .. ": done. Go tell " .. npc.name .. "." })
		for _, l in q.scene do scene(l, l.who == "npc") for _, b in l.by or {} do scene(b, l.who == "npc") end end
		scene(q.give, true) if q.again then scene({ pt = q.again.pt:format(180), en = q.again.en:format(180) }, true) end
		both(function(lang) fits("titulo da cena", MERRI, q.title[lang], 17, 380, 1) end)
	end
end
for _, ct in Story.Contracts do
	talk(ct.intro) talk(ct.search) talk(ct.hunt) talk(ct.ready)
	for _, p in ct.ready.past or {} do talk(p) end
	both(function(lang) fits("nome e situacao", BOLD, ct.title[lang] .. (if lang == "pt" then "   ·   Nenhuma escolha é a certa" else "   ·   No choice is the right one"), 14, 420, 1) end)
	both(function(lang) fits("titulo da votacao", BOLD, (if lang == "pt" then "Decisão do grupo  ·  " else "Party decision  ·  ") .. ct.title[lang], 16, 380, 1) end)
	for _, c in ct.clues do narr(c.text) for _, p in c.text.past or {} do narr(p) end end
	narr(ct.later) narr(ct.enough) narr(ct.failed) head(ct.yes) head(ct.hook)
	local say = { pt = {}, en = {} }
	local i = 0
	for _, k in { "fight", "capture", "talk" } do
		local e = ct.endings[k]
		if not e then continue end
		i += 1
		local r = Dice.ranges(3)[i]
		table.insert(say.pt, ("%d-%d %s"):format(r[1], r[2], e.label.pt)) table.insert(say.en, ("%d-%d %s"):format(r[1], r[2], e.label.en))
		head({ pt = e.label.pt .. (if e.d20 then "  ·  d20: 15 ou mais" else ""), en = e.label.en .. (if e.d20 then "  ·  d20: 15 or more" else "") })
		both(function(lang) fits("opcao da votacao", BOLD, e.label[lang] .. (if e.d20 then (if lang == "pt" then "  ·  d20: 15 ou mais" else "  ·  d20: 15 or more") else ""), 14, 342, 2) end)
		sub(e.cost) narr(e.done) talk(e.after) if e.later then narr(e.later) end
		both(function(lang) fits("titulo do narrador", BOLD, ct.title[lang] .. "  ·  " .. e.label[lang], 13, 560, 1) end)
	end
	both(function(lang) fits("faixas do empate", MED, table.concat(say[lang], "   ·   "), 14, 580, 2) end)
	for _, nat in { "nat1", "nat20" } do for _, l in ct[nat].scene do scene(l, l.who == "npc") end both(function(lang) fits("titulo da cena", MERRI, ct[nat].title[lang], 17, 380, 1) end) end
end
for _, t in Story.Narrator do narr(t) end
-- cartas: o nome da técnica no botão da luta (112 de largura, 2 linhas de letra 12) e o caderno do Tito no Álbum
local Cards = A.req("ReplicatedStorage/Shared/Configs/Cards")
local seen = { pt = {}, en = {} }
for id, sp in Cards.Species do
	both(function(lang)
		for _, t in sp.techs do
			fits("tecnica", BOLD, t.name[lang], 12, 104, 2)
			if seen[lang][t.name[lang]] then bad += 1 print("  NOME REPETIDO: " .. t.name[lang]) end
			seen[lang][t.name[lang]] = true
		end
		if not Cards.Notes[id] then bad += 1 print("  SEM NOTA: " .. id) else fits("caderno", MED, Cards.Notes[id][lang], 13, 300, 2) end
	end)
end
-- a linha do bônus no pior caso
for _, t in { "Seu bônus: +2 Pescador  +4 Maestria", "Your bonus: +2 Fisher  +4 Mastery", "Talentos de Vitalidade ajudam aqui", "+6  ·  MariaEduardaSantos01 fala pelo grupo", "+6  ·  MariaEduardaSantos01 speaks for the group", "Sem dado hoje: vale o que você sabe" } do fits("bonus", MED, t, 12, OPT, 1) end
for _, t in { "Vale a maioria. Empate vai para o dado.", "Majority wins. A tie goes to the die.", "4 de 4 votaram. Dá para trocar o voto.", "4 of 4 voted. You can change your vote." } do fits("votacao", MED, t, 13, 442, 1) end
for _, t in { "Empate! O dado decide", "A tie! The die decides", "20!  Capturar o Guardião", "20!  Defeat the Guardian", "20!  Conversar e libertar", "20!  Talk and set it free", "20!  Capture with a Seal" } do fits("legenda do dado", BOLD, t, 22, 600, 1) end
for _, s in apertado do print("  menos de 30% de folga: " .. s) end
for k, v in worst do print(("  %-20s %3.0f%% da caixa no pior caso"):format(k, v * 100)) end
print(("b1_textos: %d medidos, %d nao cabem"):format(n, bad))
if bad > 0 then require("@lune/process").exit(1) end
