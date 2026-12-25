--!strict
-- Save, contas e regras da loja, do placar, dos códigos e das metas. O que precisa de vários servidores está na bancada (c_*.luau).
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local Core = script.Parent.Parent.Core
local Rec = require(Core.SaveRecord)
local Tools = require(Core.AccountTools)
local Board = require(Core.DayBoard)
local Funnel = require(Core.Funnel)
local FlagSync = require(Core.FlagSync)
local Flags = require(Shared.Configs.Flags)
local Cosmetics = require(Shared.Configs.Cosmetics)
local Settings = require(Shared.Logic.SettingsRules)
local Schema = require(Shared.Logic.PlayerSchema)
local T: { [string]: () -> () } = {}
local function eq(a: any, b: any, m: string) if a ~= b then error(("%s (veio %s, esperado %s)"):format(m, tostring(a), tostring(b)), 2) end end

-- ===== Registro do save =====
function T.trava_so_passa_para_outro_depois_de_2_minutos()
	local r = Rec.take(nil, "a", 100)
	eq(select(2, Rec.take(r, "b", 150)), "locked", "sessão viva")
	assert(Rec.take(r, "a", 150), "a mesma sessão pode repetir o pedido")
	assert(Rec.take(r, "b", 150 + Rec.LOCK_TIMEOUT), "trava velha")
end
function T.gravar_so_com_a_trava_na_mao()
	local r: any = Rec.take(nil, "a", 100)
	local w = Rec.write(r, { ouro = 1 }, "a", false, 110)
	assert(w and w.lock and w.lock.t == 110, "gravar renova a trava")
	eq(select(2, Rec.write(w, { ouro = 9 }, "b", false, 110)), "lock", "outra sessão")
	eq(select(2, Rec.write(nil, { ouro = 9 }, "a", false, 110)), "gone", "conta apagada não volta")
	local out: any = Rec.write(w, { ouro = 2 }, "a", true, 111)
	eq(out.lock, nil, "saída solta a trava")
	eq(select(2, Rec.write(out, { ouro = 3 }, "a", false, 112)), "lock", "depois de soltar não grava mais")
	eq(select(2, Rec.write(out, { ouro = 2 }, "a", true, 112)), "done", "a resposta da saída se perdeu: já estava gravado")
end
function T.recado_sai_da_caixa_junto_com_o_efeito()
	local r: any = Rec.write(Rec.take(nil, "a", 1), {}, "a", false, 1)
	r = Rec.post(r, { id = "x", k = "k" })
	eq(select(2, Rec.post(r, { id = "x", k = "k" })), "again", "repetido")
	r = Rec.post(r, { id = "y", k = "k" })
	local w: any = Rec.write(r, {}, "a", false, 2, { x = true })
	eq(#w.mail, 1, "o lido saiu") eq(w.mail[1].id, "y", "o não lido ficou")
	for i = 1, Rec.MAX_MAIL do Rec.post(w, { id = "n" .. i, k = "k" }) end
	eq(select(2, Rec.post(w, { id = "mais", k = "k" })), "full", "a caixa tem teto")
	eq(select(2, Rec.post(nil, { id = "z", k = "k" })), "none", "conta que não existe")
end
function T.limpar_outro_perfil_na_hora_ou_por_recado()
	local touched = 0
	local free: any = { data = { n = 1 }, mail = { { id = "ref-7", k = "ref", user = 7 }, { id = "ref-8", k = "ref", user = 8 } } }
	local r: any = Rec.edit(free, { id = "forget-7", k = "forget", user = 7 }, 500, function(d) touched += 1 d.n = 2 end)
	eq(touched, 1, "mudou já") eq(r.data.n, 2, "conta") eq(#r.mail, 1, "recados dela saem também") eq(r.mail[1].user, 8, "os outros ficam")
	local open: any = { data = { n = 1 }, lock = { id = "a", t = 490 } }
	r = Rec.edit(open, { id = "forget-7", k = "forget", user = 7 }, 500, function() touched += 1 end)
	eq(touched, 1, "conta aberta não é mexida por fora") eq(r.mail[1].k, "forget", "fica o recado") eq(r.lock.id, "a", "a trava é a mesma")
end
function T.esquecer_uma_pessoa_na_conta_de_outra()
	local acc: any = Schema.newAccount(0)
	acc.referrals.by = 7 acc.referrals.given["7"] = true acc.referrals.given["8"] = true acc.referrals.came["7"] = true acc.referrals.came["9"] = true
	local ids = Tools.links(acc)
	table.sort(ids)
	eq(table.concat(ids, ","), "7,8,9", "contas ligadas, sem repetir")
	Tools.forget(acc, 7)
	eq(acc.referrals.by, nil, "quem trouxe") eq(acc.referrals.given["7"], nil, "quem foi trazido") eq(acc.referrals.gone, 1, "a conta do limite fica") eq(acc.referrals.given["8"], true, "os outros ficam")
	Tools.forget({}, 7) Tools.forget({ referrals = { by = 7 } }, 7) -- save antigo, sem os campos novos
	eq(#Tools.links({}), 0, "conta vazia")
end

-- ===== Esquema =====
function T.save_antigo_entra_no_formato_novo()
	local d: any = Schema.newAccount(10)
	d.referrals = { by = nil, paid = false, given = {}, pending = 0 }
	d.slots.slot2 = Schema.newSlot("slot2", "Bia", 20)
	local s = d.slots.slot2
	s.campfire.lastFire = 1700000000 s.daily.lastClaim = "19000" s.daily.scores["20000"] = { turns = 4, size = 1 } s.daily.scores["20001_2"] = 7
	s.flags.own_bow = true s.flags.relic_perola = true
	s.gear = { a = { id = "crossbow", kind = "weapon", obtainedAt = 0, origin = "starter" }, b = { id = "bow", kind = "weapon", obtainedAt = 5, origin = "banca" } }
	local n = 0
	local function id(): string n += 1 return "novo" .. n end
	Schema.fillDefaults(d, id) Schema.fillDefaults(d, id)
	eq(s.campfire.lastFire, nil, "hora no lugar da fogueira") eq(s.daily.lastClaim, nil, "dia em texto")
	eq(s.daily.scores["20000"], nil, "marca no formato velho") eq(s.daily.scores["20001_2"], 7, "marca nova")
	eq(n, 1, "só a relíquia sem peça ganhou uma, e uma vez só") eq(s.gear.b.origin, "banca", "a que já existia fica")
	eq(d.referrals.gone, 0, "campo novo da indicação") assert(d.referrals.came, "campo novo da indicação")
end
function T.save_estragado_perde_so_o_campo_estragado()
	local d: any = Schema.newAccount(5)
	local s: any = Schema.newSlot("slot1", "Ana", 5)
	d.slots.slot1 = s
	s.gold = 321 s.trainer = 7 s.contracts = { lagoa = 5, vento = { state = "done", clues = {} } } s.friendship = { mara = 3 }
	local good = { uuid = "a", species = "gotinha", sync = 80 }
	s.cards = { a = good, b = 9, z = { uuid = "z", species = "do_futuro", sync = 90 } } s.deck = { "z", "a", "sumiu" } s.vanguard = "z"
	Schema.fillDefaults(d)
	eq(s.gold, 321, "ouro fica") eq(s.trainer.level, 1, "treinador estragado recomeça") eq(s.contracts.lagoa, nil, "contrato estragado sai") eq(s.contracts.vento.state, "done", "o bom fica")
	eq(s.friendship.mara.points, 3, "amizade dos primeiros saves") eq(s.cards.a, good, "carta boa") eq(s.cards.b, nil, "lixo sai")
	eq(#s.deck, 1, "deck só com carta que existe") eq(s.vanguard, "a", "da frente") eq(s.parked.z.sync, 90, "carta de versão mais nova fica guardada")
	s.parked.z.species = "pluma" Schema.fillDefaults(d) eq(s.cards.z.sync, 90, "e volta quando o jogo conhece a espécie")
end
function T.recado_lido_nao_entra_de_novo()
	local item = { id = "m1", k = "ref", user = 7 }
	local rec = assert(Rec.take({ data = { x = 1 }, mail = { item } }, "s1", 10))
	rec = assert(Rec.write(rec, { x = 2 }, "s1", true, 11, { m1 = true }))
	eq(rec.mail, nil, "saiu da caixa") eq(select(2, Rec.post(rec, item)), "again", "quem mandou sem saber que chegou não entrega outra vez")
end
function T.copia_do_save_nao_divide_tabela()
	local a: any = Schema.newSlot("slot1", "Ana", 1)
	local b = Schema.copy(a)
	b.stats.bossWins.boss1 = 3 b.deck[1] = "x"
	eq(a.stats.bossWins.boss1, nil, "original intacto") eq(#a.deck, 0, "original intacto")
end

-- ===== Nome, chaves e visuais =====
function T.nome_da_aventura()
	eq(Settings.name("Lia"), "Lia", "comum") eq(Settings.name("  Lia   da\nLagoa "), "Lia da Lagoa", "espaço e quebra de linha")
	eq(Settings.name("A"), nil, "1 letra") eq(Settings.name("   "), nil, "só espaço") eq(Settings.name(nil), nil, "nada") eq(Settings.name(12), nil, "número") eq(Settings.name("\255\254ab"), nil, "texto quebrado")
	eq(Settings.name("\226\128\139\226\128\139\226\128\139"), nil, "letras invisíveis") eq(Settings.name("\226\128\139A\226\128\139b"), "Ab", "some só o invisível")
	eq(Settings.name("<b>Zé</b>"), "b Zé /b", "sem marcação") eq(utf8.len(Settings.name(("é"):rep(40)) :: string), 16, "corta por letra, não por byte") eq(Settings.name("Çã"), "Çã", "acento conta 1")
end
function T.chaves_do_painel()
	local panel: { [string]: any } = { Flag_Party = false, Flag_Album = "false", Flag_Shop = 1, Flag_Inventada = true }
	local function get(k: string): any return panel[k] end
	eq(FlagSync.apply(get), 1, "só uma mudou") eq(Flags.isOn("Party"), false, "desligou") eq(Flags.isOn("Album"), true, "texto não vale") eq(Flags.isOn("Shop"), false, "número não vale")
	eq(FlagSync.apply(get), 0, "ler de novo não muda nada")
	Flags.set("Codes", false) -- mudada à mão (teste no Studio): o painel não mexe no que ele não mandou
	panel.Flag_Party = nil
	eq(FlagSync.apply(get), 1, "saiu do painel") eq(Flags.isOn("Party"), true, "valor de fábrica") eq(Flags.isOn("Codes"), false, "a manual fica")
	Flags.set("Codes", nil)
end
function T.visual_de_passe_so_aparece_para_quem_tem()
	local acc: any = { cosmetics = {} }
	for _, id in Cosmetics.visible(acc) do assert(not Cosmetics.Items[id].pass, id) end
	acc.cosmetics.patrono = true
	eq(#Cosmetics.visible(acc), #Cosmetics.Order + 1, "com o passe aparece")
	for _, id in Cosmetics.PassOrder do assert(Cosmetics.Items[id].pass and not table.find(Cosmetics.Order, id), "passe fica fora da lista comum: " .. id) end
end

-- ===== Placar do dia =====
function T.placar_guarda_dia_e_turnos_em_um_numero()
	eq(Board.better(nil, 20000, 7), 20000007, "primeira marca") eq(Board.better(20000007, 20000, 9), nil, "pior não entra") eq(Board.better(20000007, 20000, 7), nil, "igual não grava à toa") eq(Board.better(20000007, 20000, 4), 20000004, "melhor entra")
	eq(Board.better(19999001, 20000, 30), 20000030, "a de ontem dá lugar") eq(Board.better(20001005, 20000, 1), nil, "servidor atrasado não apaga a de hoje")
	eq(Board.better(nil, 20000, 5000), 20000999, "teto") eq(Board.better("lixo" :: any, 20000, 3), 20000003, "valor estranho")
	local lo, hi = Board.range(20000)
	assert(lo <= 20000001 and hi >= 20000999 and hi < 20001001, "a faixa pega só o dia") eq(Board.turns(20000007), 7, "volta aos turnos")
end
function T.placar_junta_o_geral_com_o_deste_servidor()
	local out = Board.merge({ { { userId = 1, turns = 9 }, { userId = 2, turns = 5 } }, { { userId = 1, turns = 6, name = "Ana" }, { userId = 3, turns = 5 } } }, 2)
	eq(#out, 2, "corta") eq(out[1].userId, 2, "empate: sempre a mesma ordem") eq(out[2].userId, 3, "empate")
	eq(Board.merge({ { { userId = 1, turns = 9 } }, { { userId = 1, turns = 6, name = "Ana" } } }, 5)[1].turns, 6, "a melhor de cada um")
	eq(#Board.merge({ {}, {} }, 5), 0, "vazio")
end

-- ===== Funil =====
function T.funil_conta_cada_passo_uma_vez_e_nunca_pula()
	local acc: any = Schema.newAccount(86400 * 100)
	acc.slots.slot1 = Schema.newSlot("slot1", "Ana", 0)
	local s = acc.slots.slot1
	local steps = {}
	local new, send = Funnel.mark(steps, Funnel.reached(acc, 86400 * 100 + 50))
	eq(table.concat(new, ","), "1", "entrou") eq(table.concat(send, ","), "1", "entrou")
	s.firstCaptureDone = true
	new, send = Funnel.mark(steps, Funnel.reached(acc, 86400 * 100 + 50))
	eq(table.concat(new, ","), "3", "capturou sem defender antes") eq(#send, 0, "o funil espera o passo 2: pular daria o 2 por feito")
	s.stats.parries = 1
	new, send = Funnel.mark(steps, Funnel.reached(acc, 86400 * 100 + 50))
	eq(table.concat(send, ","), "2,3", "agora os dois, em ordem")
	new, send = Funnel.mark(steps, Funnel.reached(acc, 86400 * 100 + 50))
	eq(#new + #send, 0, "nunca duas vezes")
	s.tutorialDone = true s.contracts.lagoa = { state = "done" } s.stats.bossWins.boss1 = 1
	new, send = Funnel.mark(steps, Funnel.reached(acc, 86400 * 101))
	eq(table.concat(send, ","), "4,5,6,7", "contrato, Chefe e volta no dia seguinte")
	new, send = Funnel.mark(steps, { [8] = true })
	eq(table.concat(send, ","), "8", "jogou com amigo") eq(#Funnel.Steps, 8, "oito passos")
end
return T
