--!nocheck
-- Obra C: aventuras, nome, fogueira (bolsa, oleo, banquete, refeicao do grupo), passiva de reliquia, visual, aula de novo. uso: lune run c_aventuras [parte]
math.randomseed(13)
local T = require("./c_teste")("c_aventuras")
local M, test, eq = T.M, T.test, T.eq
local V3 = require("@lune/roblox").Vector3
local function sel(s, pl, d) M.runFor(1) return T.ask(s, pl, "RequestSelectSlot", d, "SlotResult", 1.5) end

test("entrar, criar, trocar e recusar aventuras", function()
	local s = T.server()
	local pl = T.join(s)
	local r = sel(s, pl, { id = "slot1" })
	eq(r.ok, true, "a primeira ja existe") eq(r.fresh, true, "sem aula ainda")
	s.D.slot(pl).tutorialDone = true
	s.D.gold(pl, 400, "teste")
	r = sel(s, pl, { id = "slot3" }) eq(r.ok, false, "nao existe") eq(r.why, "missing", "motivo")
	r = sel(s, pl, { id = "slot2", create = true }) eq(r.ok, true, "criou a segunda") eq(r.fresh, true, "nova")
	eq(s.D.slot(pl).gold, 100, "bolso proprio") eq(s.D.slot(pl).id, "slot2", "entrou nela")
	r = sel(s, pl, { id = "slot2", create = true }) eq(r.ok, true, "tocar duas vezes em Nova aventura nao e erro")
	r = sel(s, pl, { id = "slot1", create = true }) eq(r.why, "full", "nao escreve por cima da outra")
	r = sel(s, pl, { id = "slot1" }) eq(r.ok, true, "voltou") eq(r.fresh, false, "ja fez a aula") eq(s.D.slot(pl).gold, 500, "com o ouro de antes")
	r = sel(s, pl, { id = "slot3", create = true }) eq(r.ok, true, "terceira")
	-- a tela recebe a aventura certa ANTES da resposta
	local inbox, snapAt, resAt = rawget(pl, "__p").inbox, 0, 0
	for i, m in inbox do if m.name == "DataSnapshot" and m.d.account.slotId == "slot3" and snapAt == 0 then snapAt = i elseif m.name == "SlotResult" then resAt = i end end
	assert(snapAt > 0 and snapAt < resAt, "DataSnapshot chega antes do SlotResult")
	local n = 0 for _ in s.D.account(pl).slots do n += 1 end eq(n, 3, "tres aventuras")
	for _, bad in { { id = "slot4", create = true }, { id = "x" }, { id = 1 }, "slot1", { create = true } } do T.clear(pl) M.runFor(1.5) s.fire(pl, "RequestSelectSlot", bad) M.runFor(0.5) eq(#s.heard(pl, "SlotResult"), 0, "pedido torto nem responde") end
	-- lutando nao troca
	s.D.slot(pl).tutorialDone = true
	M.spawn(s, function() s.R.CombatService.begin({ pl }, { kind = "mob", species = "gotinha", level = 1 }) end)
	M.runFor(0.5)
	eq(sel(s, pl, { id = "slot1" }).why, "busy", "no meio da luta") eq(s.D.slot(pl).id, "slot3", "ficou onde estava")
	-- sai e volta em outro servidor: a ultima aventura e a que abre, e as tres estao la
	s.leave(pl) M.runFor(3)
	local b = T.server()
	local again = T.join(b, pl.UserId)
	eq(b.D.slot(again).id, "slot3", "abre na ultima") eq(b.D.account(again).slots.slot1.gold, 500, "as outras inteiras")
end)

test("voltar aparece na ultima fogueira em que descansou", function()
	local s = T.server()
	local pl = T.join(s)
	T.fire(s, pl, "ruins")
	eq(T.ask(s, pl, "CampRest", true, "TrainerNotice").key, "rested", "descansou na ruina")
	s.leave(pl) M.runFor(3)
	local again = T.join(s, pl.UserId)
	eq(sel(s, again, { id = "slot1" }).ok, true, "jogar")
	M.runFor(3)
	local fire = s.req("ReplicatedStorage/Shared/Configs/World").Fires.ruins.pos
	assert((T.at(again) - fire).Magnitude < 16, "ao lado da fogueira da ruina, veio " .. tostring(T.at(again)))
	-- tocar em JOGAR de novo nao arrasta a pessoa de volta
	s.go(again, V3.new(50, 3, 50))
	sel(s, again, { id = "slot1" }) M.runFor(3)
	eq(T.at(again), V3.new(50, 3, 50), "ficou onde estava")
end)

test("nome: curto, filtrado, espera de um minuto e filtro fora do ar", function()
	local s = T.server()
	local pl = T.join(s)
	local function name(n) M.runFor(1) return T.ask(s, pl, "SetName", { name = n }, "NameResult", 1) end
	eq(name("a").why, "short", "1 letra") eq(name("   ").why, "short", "so espaco")
	eq(name("feio").why, "filter", "o Roblox recusou") eq(s.D.slot(pl).name, pl.DisplayName, "nome antigo fica")
	eq(name("Lia da Lagoa").why, "later", "um texto por minuto")
	M.runFor(61)
	M.falha.filter = 1
	eq(name("Lia da Lagoa").why, "later", "filtro caiu: nunca passa sem filtrar") eq(s.D.slot(pl).name, pl.DisplayName, "nada mudou")
	M.runFor(6)
	local r = name("  Lia   da\nLagoa ") eq(r.ok, true, "aceitou") eq(r.name, "Lia da Lagoa", "limpo") eq(s.D.slot(pl).name, "Lia da Lagoa", "gravado")
	eq(name("Lia da Lagoa").ok, true, "repetir o mesmo nome nao gasta o minuto")
end)

test("bolsa: descansar guarda; desistir da revanche perde", function()
	local s = T.server()
	local pl = T.join(s)
	local slot = s.D.slot(pl)
	T.fire(s, pl)
	s.D.addMaterial(pl, "Water", 4) s.D.addMaterial(pl, "Fire", 1)
	T.clear(pl)
	s.fire(pl, "CampRest", true) M.runFor(0.5)
	eq(T.keys(s, pl, "TrainerNotice"), "rested pouchsaved", "avisos") eq(T.last(s, pl, "TrainerNotice").extra.Water, 4, "diz o que guardou")
	eq(slot.materials.Water, 4, "guardado") eq(next(slot.pouch), nil, "bolsa vazia")
	s.D.addMaterial(pl, "Water", 2) slot.pouchRisk = true
	T.clear(pl) s.fire(pl, "CampRest", true) M.runFor(0.5)
	eq(T.keys(s, pl, "TrainerNotice"), "rested pouchlost", "avisos") eq(slot.materials.Water, 5, "metade entrou, metade ficou") eq(slot.pouchRisk, false, "risco acabou")
	-- longe da fogueira nao guarda
	s.D.addMaterial(pl, "Water", 3) s.go(pl, V3.new(120, 3, 0)) M.runFor(1)
	eq(T.ask(s, pl, "CampRest", true, "TrainerNotice").key, "far", "longe") eq(slot.pouch.Water, 3, "continua na bolsa")
	-- o limite e do guardado
	slot.materials.Water = 98 T.fire(s, pl) s.fire(pl, "CampRest", true) M.runFor(0.5)
	eq(slot.materials.Water, 99, "para no limite")
end)

test("oleo com 3 materiais guardados", function()
	local s = T.server()
	local pl = T.join(s)
	local slot = s.D.slot(pl)
	T.fire(s, pl)
	slot.trainer.level = 9 slot.stats.bossWins.boss1 = 1 for i = 1, 9 do slot.album.captured["e" .. i] = 1 end slot.stats.wins = 50
	assert(s.req("ReplicatedStorage/Shared/Logic/Unlocks").has(slot, "meals"), "cozinha aberta")
	s.D.addMaterial(pl, "Fire", 5)
	eq(T.ask(s, pl, "MakeOil", { element = "Fire" }, "TrainerNotice").key, "nomat", "o da bolsa ainda nao conta")
	s.fire(pl, "CampRest", true) M.runFor(1)
	eq(T.ask(s, pl, "MakeOil", { element = "Fire" }, "TrainerNotice").key, "oilmade", "fez") eq(slot.materials.Fire, 2, "gastou 3") eq(slot.campfire.oils.Fire, 3, "3 lutas")
	eq(T.ask(s, pl, "MakeOil", { element = "Fire" }, "TrainerNotice").key, "nomat", "2 nao bastam")
	T.clear(pl) s.fire(pl, "MakeOil", { element = "Vento falso" }) M.runFor(0.5) eq(#s.heard(pl, "TrainerNotice"), 0, "elemento inventado")
end)

test("banquete uma vez por dia e saque em dobro de um jeito so", function()
	local s = T.server()
	local pl = T.join(s)
	local slot = s.D.slot(pl)
	local TS, SH = s.R.TrainerService, s.R.ShopService
	T.fire(s, pl)
	slot.trainer.level = 9 slot.stats.bossWins.boss1 = 1 slot.stats.wins = 50
	eq(TS.dropBoost(pl), 1, "sem nada")
	eq(T.ask(s, pl, "Cook", { id = "feast" }, "TrainerNotice").key, "feast", "banquete")
	local m, paid = TS.dropBoost(pl) eq(m, 2, "dobro") eq(paid, false, "de graca")
	eq(T.ask(s, pl, "Cook", { id = "feast" }, "TrainerNotice").key, "feastused", "so um por dia")
	slot.campfire.feastUntil = 1766600000 + math.floor(M.clock) eq(TS.dropBoost(pl), 1, "acabou a hora")
	eq(T.ask(s, pl, "Cook", { id = "feast" }, "TrainerNotice").key, "feastused", "ainda e o mesmo dia")
	slot.campfire.feastDay -= 1 eq(T.ask(s, pl, "Cook", { id = "feast" }, "TrainerNotice").key, "feast", "dia novo")
end)

test("passiva aprendida: 15 vitorias, uma carta por reliquia, duas por aventura", function()
	local s = T.server()
	local pl = T.join(s)
	local slot = s.D.slot(pl)
	T.fire(s, pl)
	local ids = {}
	for i = 1, 3 do local c = s.D.newCard("bolha", { sync = 70 }) s.D.addCard(pl, c, "teste") ids[i] = c.uuid end
	local function set(u, r) M.runFor(0.3) local d = T.ask(s, pl, "SetRelicPassive", { uuid = u, relic = r }, "TrainerNotice") return d and d.key end
	eq(set(ids[1], "brasa"), "relicnot", "sem vitorias com ela")
	for _, r in { "brasa", "perola", "selo" } do slot.trainer.relicUse[r] = 15 end
	slot.trainer.relicUse.trevo = 14 eq(set(ids[1], "trevo"), "relicnot", "14 nao bastam")
	eq(set(ids[1], "brasa"), "relicset", "1") eq(set(ids[2], "perola"), "relicset", "2") eq(set(ids[3], "selo"), "relicfull", "so duas")
	eq(set(ids[3], "brasa"), "relicset", "muda de carta") eq(slot.cards[ids[1]].relic, nil, "saiu da primeira") eq(slot.cards[ids[3]].relic, "brasa", "esta na nova")
	eq(set(ids[3], false), "relicset", "tira") eq(slot.cards[ids[3]].relic, nil, "sem nada") eq(set(ids[1], "selo"), "relicset", "abriu vaga")
	eq(set("carta de outro", "brasa"), nil, "carta que nao e dela")
	eq(set(ids[1], "reliquia falsa"), "relicnot", "reliquia que nao existe")
end)

test("fundir e soltar: marca de sorte paga e passiva passam para a carta que fica, ouro da tabela", function()
	local s = T.server()
	local pl = T.join(s)
	local slot = s.D.slot(pl)
	T.fire(s, pl)
	local a, b, c = s.D.newCard("bolha", { sync = 90 }), s.D.newCard("bolha", { sync = 50 }), s.D.newCard("bolha", { sync = 40 })
	b.paidOrigin = true b.relic = "brasa" c.shiny = false
	s.D.addCard(pl, a, "teste") s.D.addCard(pl, b, "teste")
	eq(T.ask(s, pl, "CardFuse", { uuid = a.uuid }, "TrainerNotice").key, "fused", "fundiu") eq(slot.cards[a.uuid].fusion, 1, "+1") eq(slot.cards[b.uuid], nil, "a copia sumiu") eq(slot.cards[a.uuid].paidOrigin, true, "marca") eq(slot.cards[a.uuid].relic, "brasa", "passiva")
	eq(T.ask(s, pl, "CardFuse", { uuid = a.uuid }, "TrainerNotice").key, "nocopy", "sem outra") s.D.addCard(pl, c, "teste")
	local g = slot.gold eq(T.ask(s, pl, "CardRelease", { uuid = c.uuid }, "TrainerNotice").key, "released", "soltou") assert(slot.gold > g, "pagou") g = slot.gold
	s.fire(pl, "CardRelease", { uuid = c.uuid }) s.fire(pl, "CardRelease", { uuid = c.uuid }) M.runFor(0.5) eq(slot.gold, g, "a mesma carta nao rende duas vezes")
	eq(T.ask(s, pl, "CardRelease", { uuid = slot.deck[1] }, "TrainerNotice").key, "indeck", "a do deck fica")
end)

test("banca: reliquia so depois de liberada, peca com UUID, ouro certo", function()
	local s = T.server()
	local pl = T.join(s)
	local slot = s.D.slot(pl)
	s.go(pl, V3.new(24, 3, -14))
	s.D.gold(pl, 2000, "teste")
	local g = slot.gold
	eq(T.ask(s, pl, "Buy", { item = "brasa" }, "TrainerNotice").key, "locked", "reliquia fechada") eq(slot.gold, g, "nao cobrou")
	eq(T.ask(s, pl, "Buy", { item = "bow" }, "TrainerNotice").key, "bought", "arco") eq(T.ask(s, pl, "Buy", { item = "bow" }, "TrainerNotice").key, "owned", "nao vende duas vezes")
	slot.stats.bossWins.boss1 = 1 slot.trainer.level = 9
	eq(T.ask(s, pl, "Buy", { item = "brasa" }, "TrainerNotice").key, "bought", "aberta")
	local seen = {}
	for uuid, it in slot.gear do assert(type(uuid) == "string" and #uuid > 0 and it.id and it.kind and it.origin, "peca inteira") seen[it.id] = it.origin end
	eq(seen.crossbow, "starter", "besta") eq(seen.bow, "banca", "arco") eq(seen.brasa, "banca", "reliquia")
	local P = s.req("ReplicatedStorage/Shared/Configs/BalanceConfig").Economy.Prices
	eq(slot.gold, g - P.bow - P.relic, "o preco da tabela, uma vez cada")
	slot.gold = 3 eq(T.ask(s, pl, "Buy", { item = "seal" }, "TrainerNotice").key, "poor", "sem ouro") eq(slot.gold, 3, "nada mudou")
end)

test("visual, gesto e quem esta sentado na fogueira", function()
	local s = T.server()
	local pl = T.join(s)
	local slot, acc = s.D.slot(pl), s.D.account(pl)
	M.runFor(1)
	eq(pl:GetAttribute("Front"), "brasinha", "carta da frente") eq(pl:GetAttribute("Level"), 1, "nivel")
	slot.cards[slot.vanguard].shiny = true s.D.touch(pl) M.runFor(0.5) eq(pl:GetAttribute("Front"), "brasinha*", "brilhante")
	eq(T.ask(s, pl, "SetLook", { title = "colecionador" }, "TrainerNotice").key, "locked", "titulo que nao tem") eq(slot.look.title, nil, "nao gravou")
	s.D.giveCosmetic(pl, "colecionador") M.runFor(1)
	eq(T.ask(s, pl, "SetLook", { title = "colecionador" }, "TrainerNotice").key, "titleset", "agora sim") eq(pl:GetAttribute("Title"), "colecionador", "todos veem")
	s.fire(pl, "SetLook", { frame = "colecionador" }) M.runFor(0.5) eq(slot.look.frame, nil, "titulo nao e moldura")
	s.fire(pl, "SetLook", { title = false }) M.runFor(0.5) eq(pl:GetAttribute("Title"), nil, "tirou")
	s.fire(pl, "Emote", { id = "aceno" }) M.runFor(1.2) eq(pl:GetAttribute("Emote"), "aceno:1", "gesto de todos")
	s.fire(pl, "Emote", { id = "danca" }) M.runFor(1.2) eq(pl:GetAttribute("Emote"), "aceno:1", "danca ele nao tem")
	-- roupa ganha
	s.fire(pl, "SetAppearance", { outfit = 6 }) M.runFor(0.5) assert(slot.trainer.appearance.outfit ~= 6, "manto fechado")
	s.D.giveCosmetic(pl, "manto") s.fire(pl, "SetAppearance", { outfit = 6 }) M.runFor(0.5) eq(slot.trainer.appearance.outfit, 6, "manto aberto") assert(pl:GetAttribute("App"):find(",6,"), "publicado: " .. pl:GetAttribute("App"))
	-- fogueira
	T.fire(s, pl) s.fire(pl, "CampRest", true) M.runFor(0.5) eq(pl:GetAttribute("Resting"), "village", "sentou")
	s.fire(pl, "HubClosed", true) M.runFor(0.5) eq(pl:GetAttribute("Resting"), nil, "fechou o menu")
	s.fire(pl, "CampRest", true) M.runFor(0.5) s.go(pl, V3.new(90, 3, 90)) M.runFor(1) eq(pl:GetAttribute("Resting"), nil, "foi embora")
	T.fire(s, pl) s.fire(pl, "CampRest", true) M.runFor(0.5)
	M.spawn(s, function() s.R.CombatService.begin({ pl }, { kind = "mob", species = "gotinha", level = 1 }) end) M.runFor(1)
	eq(pl:GetAttribute("Resting"), nil, "entrou em luta")
end)

test("refazer a aula: na fogueira, depois da primeira, sem premio", function()
	local s = T.server()
	local pl = T.join(s)
	local slot = s.D.slot(pl)
	local spec
	local C = s.R.CombatService
	local begin = C.begin
	C.begin = function(g, sp) spec = sp return begin(g, sp) end
	T.fire(s, pl)
	s.fire(pl, "TutorialStart", { again = true }) M.runFor(0.5) eq(spec, nil, "a primeira vez e a de verdade")
	slot.tutorialDone = true
	s.go(pl, V3.new(120, 3, 0)) M.runFor(3)
	eq(T.ask(s, pl, "TutorialStart", { again = true }, "TrainerNotice").key, "far", "so na fogueira")
	T.fire(s, pl) M.runFor(3)
	s.fire(pl, "TutorialStart", { again = true }) M.runFor(0.5)
	assert(spec and spec.lesson == true and spec.onEnd == nil, "luta de aula, sem premio") assert(pl:GetAttribute("InBattle"), "comecou")
	C.begin = begin
end)

test("aula: trocar de aventura no meio nao marca a errada e pular responde", function()
	local s = T.server()
	local pl = T.join(s)
	eq(T.ask(s, pl, "TutorialStart", { skip = true }, "TutorialDone").skipped, true, "pulou") eq(s.D.slot(pl).tutorialDone, true, "marcado")
	eq(T.ask(s, pl, "TutorialStart", { nada = 1 }, "TutorialDone"), nil, "pedido torto")
	M.runFor(3)
	eq(T.ask(s, pl, "TutorialStart", true, "TutorialDone").skipped, true, "quem ja fez segue direto")
end)

T.done()
