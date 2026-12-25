--!strict
-- Obra B1: dado, votação, contrato da vez, consequência tardia e missões de amizade (as regras puras e os textos).
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local Story = require(Shared.Configs.Story)
local Talents = require(Shared.Configs.Talents)
local Cards = require(Shared.Configs.Cards)
local Gear = require(Shared.Configs.Gear)
local Schema = require(Shared.Logic.PlayerSchema)
local Dice = require(Shared.Logic.Dice)
local Box = require(Shared.Logic.VoteBox)
local Rules = require(Shared.Logic.StoryRules)
local Friend = require(Shared.Logic.FriendRules)
local function eq(a: any, b: any, m: string) if a ~= b then error(("%s (veio %s, esperado %s)"):format(m, tostring(a), tostring(b)), 2) end end
local function slotOf(past: string?, talents: { string }?): any
	local s = Schema.newSlot("t", "teste", 0) :: any
	s.trainer.past = past or ""
	s.trainer.talents = talents or {}
	return s
end
local T = {}

-- ===== d20 =====
function T.bonus_soma_passado_e_talentos_do_atributo()
	local ct = Story.Contracts.lagoa
	local mine = Talents.byAttr(ct.attr)
	eq(Dice.bonus(slotOf(), "lagoa").total, 0, "sem passado e sem Talento")
	eq(Dice.bonus(slotOf("pescador"), "lagoa").total, 2, "o passado certo soma 2")
	eq(Dice.bonus(slotOf("cacador"), "lagoa").total, 0, "o passado de outro contrato não soma")
	local b = Dice.bonus(slotOf("pescador", mine), "lagoa")
	eq(b.talents, 4, "os 4 Talentos do atributo") eq(b.total, 6, "passado + 4 Talentos")
	for _, other in Talents.AttrOrder do
		if other ~= ct.attr then eq(Dice.bonus(slotOf(nil, Talents.byAttr(other)), "lagoa").talents, 0, "Talento de " .. other .. " não ajuda aqui") end
	end
	local many = table.clone(mine) for _, id in mine do table.insert(many, id) end
	eq(Dice.bonus(slotOf(nil, many), "lagoa").talents, Dice.MaxTalents, "no máximo 4 contam")
end
function T.alvo_e_resultado_do_dado()
	eq(Dice.need(12, 0), 12, "sem bônus") eq(Dice.need(12, 6), 6, "com 6 de bônus") eq(Dice.need(3, 6), 2, "nunca abaixo de 2")
	eq(Dice.passes(1, 2), false, "1 sempre erra") eq(Dice.passes(20, 20), true, "20 sempre acerta")
	eq(Dice.passes(6, 6), true, "igual ao alvo acerta") eq(Dice.passes(5, 6), false, "um a menos erra")
	eq(Dice.steady(12, 2), true, "sem o dado: 2 + 10 alcança 12") eq(Dice.steady(12, 1), false, "sem o dado: 1 + 10 não alcança 12")
end
function T.dado_do_empate_e_justo()
	for n = 2, 3 do
		local hits, over = {}, 0
		for roll = 1, 20 do local i = Dice.split(roll, n) if i then hits[i] = (hits[i] or 0) + 1 else over += 1 end end
		for i = 1, n do
			eq(hits[i], 20 // n, "cada opção tem o mesmo pedaço do dado")
			local r = Dice.ranges(n)[i]
			eq(Dice.split(r[1], n), i, "começo da faixa mostrada") eq(Dice.split(r[2], n), i, "fim da faixa mostrada")
		end
		eq(over, 20 % n, "a sobra rola de novo")
	end
end

-- ===== a fala de chegada =====
function T.chegada_cada_fala_na_sua_vez()
	local base = { losses = 0, bosses = 0, level = 5 }
	local function ctx(more: any): any local c = table.clone(base) :: any for k, v in more do c[k] = v end return c end
	local f: any = {}
	eq(Rules.hello("mara", ctx({}), f), nil, "sem novidade vale a de sempre")
	eq(Rules.hello("mara", ctx({ weather = "Rain", doing = "fire", element = "Water" }), f), "rain", "o tempo vem antes da carta e da fogueira")
	eq(Rules.hello("mara", ctx({ weather = "Wind", element = "Water" }), f), "front", "a carta da frente dela")
	eq(Rules.hello("tito", ctx({ element = "Water" }), f), nil, "carta que não é a dele")
	eq(Rules.hello("brasa", ctx({ doing = "home" }), f), "home", "de madrugada") eq(Rules.hello("brasa", ctx({ doing = "work" }), f), nil, "no trabalho")
	local all = ctx({ losses = 2, bosses = 2, level = 10, weather = "Storm" })
	local got = {}
	for _ = 1, 6 do local k = Rules.hello("brasa", all, f) Rules.helloSaid(f, k, all) table.insert(got, k or "-") end
	eq(table.concat(got, " "), "lost boss2 lv10 storm - storm", "cada notícia uma vez; o tempo nunca duas seguidas")
	eq(Rules.hello("brasa", ctx({ losses = 3, bosses = 2, level = 10 }), f), "lost", "perdeu de novo")
	Rules.helloSaid(f, nil, ctx({ losses = 0, bosses = 3 }))
	eq(Rules.hello("brasa", ctx({ losses = 1, bosses = 3, level = 10 }), f), "lost", "venceu, a conta zerou, e a derrota seguinte conta")
end
function T.chegada_todo_morador_tem_todas()
	for id, n in Story.Npcs :: any do
		for _, k in Rules.HelloOrder do local l = n.hello[k] if not l or #l.pt == 0 or #l.en == 0 then error(id .. ": falta a fala " .. k) end end
		for lv, q in n.quests do if not q.offer then error(id .. " " .. lv .. ": falta a pergunta do botão") end end
	end
	for cid, ct in Story.Contracts :: any do for _, k in { "hook", "yes", "enough", "failed" } do if not ct[k] or #ct[k].pt == 0 or #ct[k].en == 0 then error(cid .. ": falta " .. k) end end end
end

-- ===== votação =====
function T.maioria_empate_e_voto_trocado()
	local b = Box.new({ "fight", "capture", "talk" })
	eq(#Box.top(b), 0, "ninguém votou")
	eq(Box.cast(b, "ana", "talk"), true, "voto vale") eq(Box.cast(b, "bia", "voar"), false, "opção que não existe não vale")
	Box.cast(b, "bia", "fight")
	eq(table.concat(Box.top(b), ","), "fight,talk", "um a um empata, na ordem da pergunta")
	Box.cast(b, "caio", "talk")
	eq(table.concat(Box.top(b), ","), "talk", "maioria")
	Box.cast(b, "ana", "fight")
	local n, all = Box.count(b)
	eq(n.fight, 2, "trocar o voto não vota duas vezes") eq(all, 3, "três votos")
	Box.drop(b, "bia") Box.drop(b, "ana")
	eq(table.concat(Box.top(b), ","), "talk", "quem sai leva o voto")
end

-- ===== contratos =====
function T.morador_oferece_o_primeiro_que_nao_acabou()
	local s = slotOf()
	eq(Rules.pick(s, "mara"), "lagoa", "contrato da Mara")
	-- um contrato novo, só com dados
	local all = Story.Contracts :: any
	all.teste_b1 = { npc = "mara", level = 1, endings = {} }
	table.insert(Story.Order, "teste_b1")
	local ok, err = pcall(function()
		eq(Rules.pick(s, "mara"), "lagoa", "o antigo não fica travado pelo novo")
		s.contracts.lagoa = { state = "hunt", clues = {} }
		eq(Rules.pick(s, "mara"), "lagoa", "no meio da caçada continua nele")
		s.contracts.lagoa.state = "done"
		eq(Rules.pick(s, "mara"), "teste_b1", "acabou: vem o próximo")
		s.contracts.teste_b1 = { state = "done", clues = {} }
		eq(Rules.pick(s, "mara"), "teste_b1", "todos prontos: fica o último")
	end)
	all.teste_b1 = nil
	table.remove(Story.Order, table.find(Story.Order, "teste_b1"))
	if not ok then error(err, 0) end
	eq(Rules.pick(s, "tito"), "vento", "contrato do Tito")
end
function T.consequencia_tardia_uma_vez_e_so_depois()
	local place = Rules.latePlace("lagoa")
	local st: any = { state = "hunt", clues = {} }
	eq(Rules.lateReady("lagoa", st, 1e9), false, "antes de acabar")
	st = { state = "done", ending = "talk", doneAt = 1000 }
	eq(Rules.lateReady("lagoa", st, 1000 + place.after - 1), false, "cedo demais")
	eq(Rules.lateReady("lagoa", st, 1000 + place.after), true, "no tempo")
	st.lateShown = true
	eq(Rules.lateReady("lagoa", st, 1e9), false, "uma vez só")
	eq(Rules.lateReady("lagoa", { state = "done" }, 1e9), false, "save antigo sem a hora não dispara do nada")
	for cid, ct in Story.Contracts do
		local at = Rules.latePlace(cid)
		if (at.pos - ct.site).Magnitude < 60 then error(cid .. ": a consequência tardia tem de ser longe do contrato") end
		local said = {}
		for k in ct.endings do
			local t = Rules.lateText(cid, k)
			if said[t.pt] then error(cid .. "/" .. k .. ": mesma consequência de outro final") end
			said[t.pt] = true
		end
	end
end
function T.passado_muda_uma_pista_e_uma_fala_em_cada_contrato()
	for cid, ct in Story.Contracts do
		for _, past in Story.PastOrder do
			local n = 0
			for _, clue in ct.clues do if Rules.byPast(clue.text, past).pt ~= clue.text.pt then n += 1 end end
			eq(n, 1, cid .. ": pistas mudadas por " .. past)
			if Rules.byPast(ct.ready, past).pt == ct.ready.pt then error(cid .. ": a fala não muda para " .. past) end
		end
		eq(Rules.byPast(ct.ready, "").pt, ct.ready.pt, "sem passado, a fala de sempre")
		eq(Rules.byPast(ct.ready, nil).pt, ct.ready.pt, "passado vazio não quebra")
	end
end
function T.cenas_do_1_e_do_20_sao_de_cada_contrato()
	local seen = {}
	for cid, ct in Story.Contracts do
		if not Talents.Attributes[ct.attr] then error(cid .. ": atributo do dado não existe") end
		for _, nat in { "nat1", "nat20" } do
			local sc = (ct :: any)[nat]
			if not sc or #sc.scene < 2 then error(cid .. ": falta a cena " .. nat) end
			for _, l in sc.scene do if seen[l.pt] then error("fala repetida: " .. l.pt) end seen[l.pt] = true end
		end
	end
end

-- ===== amizade =====
local KINDS = { bring = true, cook = true, win = true, elite = true, parry = true, capture = true, visit = true, weapon = true }
function T.nove_missoes_e_nove_cenas()
	local scenes, texts = 0, {}
	for id, n in Story.Npcs do
		eq(#n.quests, #Story.FriendLevels, id .. ": uma missão por nível") eq(#n.rewards, #n.quests, id .. ": um presente por nível")
		for i, q in n.quests :: { any } do
			local at = id .. " " .. i
			if not KINDS[q.need.kind] then error(at .. ": tipo de missão desconhecido") end
			if q.need.species and not Cards.Species[q.need.species] then error(at .. ": espécie que não existe") end
			if (q.level or q.after) and not q.soon then error(at .. ": falta a fala de quando ainda não dá") end
			if q.level and q.after and not (q.soonLevel and q.soonLevel.pt:find("%%d") and q.soonLevel.en:find("%%d")) then error(at .. ": falta a fala que diz o nível") end
			if q.after and not (Story.Contracts :: any)[q.after] then error(at .. ": contrato que não existe") end
			if #q.scene + 1 < 3 or #q.scene + 1 > 4 then error(at .. ": cena curta tem 3 ou 4 falas, com a do presente") end
			for _, l in q.scene do
				if l.cam == "spot" and not q.spot then error(at .. ": câmera sem lugar") end
				if texts[l.pt] then error(at .. ": fala repetida") end
				texts[l.pt] = true
			end
			-- a fala diz o presente
			local r = n.rewards[i]
			local function says(what: string, t: any, lang: string) if not t[lang]:find(what, 1, true) then error(("%s: a fala do presente não diz %q"):format(at, what)) end end
			for _, lang in { "pt", "en" } do
				if r.gold then says(tostring(r.gold), q.give, lang) end
				if r.seals then says(tostring(r.seals), q.give, lang) end
				if r.card then says((Cards.Species[r.card].name :: any)[lang], q.give, lang) end
				if r.relic then
					says((Gear.Relics :: any)[r.relic].name[lang], q.give, lang)
					says("%d", q.again, lang)
				end
			end
			scenes += 1
		end
	end
	eq(scenes, 9, "nove cenas")
end
local function give(s: any, species: string, inDeck: boolean)
	s.cards[species] = { uuid = species, species = species }
	if inDeck then table.insert(s.deck, species) end
end
function T.missao_de_levar_carta_olha_o_deck()
	local s = slotOf()
	eq(Friend.ready(s, "mara", 0), false, "sem aceitar, nada pronto")
	eq(Friend.start(s, "mara"), true, "aceita") eq(Friend.start(s, "mara"), false, "aceitar de novo não recomeça")
	eq(Friend.ready(s, "mara", 0), false, "sem carta")
	give(s, "gotinha", false) eq(Friend.ready(s, "mara", 0), false, "na coleção não basta")
	give(s, "maresia", true) eq(Friend.ready(s, "mara", 0), true, "no deck vale")
	eq(Friend.claim(s, "mara"), 1, "nível 1") eq(Friend.level(s, "mara"), 1, "nível guardado")
	eq(s.friendship.mara.quest, nil, "missão sai da lista")
end
function T.missoes_de_cozinhar_defender_vencer_e_melhorar()
	local s = slotOf()
	s.trainer.level = 3
	s.friendship.mara = { points = 2, claimed = 1, lastTalk = 5 }
	Friend.start(s, "mara")
	s.campfire.meal = { id = "stew", untilTime = 100 } eq(Friend.ready(s, "mara", 50), false, "ensopado não é chá")
	s.campfire.meal = { id = "tea", untilTime = 100 } eq(Friend.ready(s, "mara", 50), true, "chá quente") eq(Friend.ready(s, "mara", 100), false, "o chá esfriou")
	s.stats.parries = 40
	Friend.start(s, "tito")
	eq((Friend.progress(s, "tito", 0)), 0, "só contam os Parries depois do pedido")
	s.stats.parries = 45 eq(Friend.ready(s, "tito", 0), false, "5 de 6")
	s.stats.parries = 60 local have, total = Friend.progress(s, "tito", 0) eq(have, total, "passou de 6 e parou em 6")
	Friend.start(s, "brasa")
	eq(Friend.count(s, "brasa", { kind = "win", element = "Water" }), false, "água não é fogo")
	for i = 1, 3 do eq(Friend.count(s, "brasa", { kind = "win", element = "Fire" }), true, "fogo " .. i) end
	eq(Friend.count(s, "brasa", { kind = "win", element = "Fire" }), false, "a quarta não conta") eq(Friend.ready(s, "brasa", 0), true, "três de Fogo")
	-- nível 3 da Brasa: depois do contrato, arma no nível 2
	s.friendship.brasa = { points = 4, claimed = 2, lastTalk = 5 }
	eq(Friend.blocked(s, "brasa"), "contract", "o contrato vem antes") eq(Friend.start(s, "brasa"), false, "não aceita antes")
	s.contracts.ruina = { state = "done", clues = {} }
	eq(Friend.blocked(s, "brasa"), "level", "depois do contrato, o nível") eq(Friend.start(s, "brasa"), false, "não aceita antes do nível")
	s.trainer.level = 12
	eq(Friend.start(s, "brasa"), true, "agora aceita")
	s.trainer.level = 5 eq(Friend.blocked(s, "brasa"), nil, "pedido já aceito não trava")
	s.trainer.weaponLevels.bow = 1 eq(Friend.ready(s, "brasa", 0), false, "nível 1")
	s.trainer.weaponLevels.bow = 2 eq(Friend.ready(s, "brasa", 0), true, "nível 2 em qualquer arma")
end
function T.missoes_de_capturar_visitar_e_elites()
	local s = slotOf()
	s.trainer.level = 11
	s.contracts.lagoa = { state = "done", clues = {} } s.contracts.vento = { state = "done", clues = {} }
	s.friendship.mara = { points = 6, claimed = 2, lastTalk = 5 }
	eq(Friend.count(s, "mara", { kind = "capture", species = "bolha" }), false, "antes de aceitar não conta")
	Friend.start(s, "mara")
	eq(Friend.count(s, "mara", { kind = "capture", species = "maresia" }), false, "outra espécie")
	eq(Friend.count(s, "mara", { kind = "capture", species = "bolha" }), true, "Bolha") eq(Friend.ready(s, "mara", 0), true, "pronta")
	eq(Friend.claim(s, "mara"), 3, "último nível") eq((Friend.next(s, "mara")), nil, "acabaram as missões") eq(Friend.start(s, "mara"), false, "nada mais a pedir")
	s.friendship.tito = { points = 2, claimed = 1, lastTalk = 5 }
	Friend.start(s, "tito") eq(Friend.count(s, "tito", { kind = "visit" }), true, "subiu o morro") eq(Friend.claim(s, "tito"), 2, "nível 2")
	Friend.start(s, "tito")
	eq(Friend.count(s, "tito", { kind = "win", element = "Fire" }), false, "criatura comum") eq(Friend.count(s, "tito", { kind = "win", element = "Fire", elite = "Swift" }), true, "Elite")
end
function T.pontos_de_quem_subiu_batem_com_os_niveis()
	-- as telas que olham só os pontos têm de ver pelo menos o nível que a pessoa tem
	local s = slotOf()
	s.friendship.mara = { points = 0, claimed = 0, lastTalk = 0 }
	for lv = 1, 3 do
		if lv == 3 then s.friendship.mara.points += 1 end -- a terceira missão só abre depois do contrato, e o pior final vale 1
		Friend.claim(s, "mara")
		if s.friendship.mara.points < Story.FriendLevels[lv] then error("pontos abaixo do nível " .. lv) end
	end
	eq(#Friend.chats(s, "mara") < #Story.Npcs.mara.chat, true, "a última conversa pede um final melhor ou a primeira conversa")
	s.friendship.mara.points = 9 eq(#Friend.chats(s, "mara"), #Story.Npcs.mara.chat, "com 9 pontos, todas")
	s.friendship.brasa = 5 eq(Friend.state(s, "brasa").points, 5, "save muito antigo, só com o número") eq(Friend.level(slotOf(), "brasa"), 0, "sem nada guardado")
end
return T
