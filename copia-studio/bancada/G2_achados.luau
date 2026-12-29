--!nocheck
-- Obra G2: os Achados. As contas (FindRules) e o serviço de verdade (FindService), com o save, o mapa vivo e a luta de verdade.
-- uso: lune run G2_achados
local M = require("./servidor")
local V3 = require("@lune/roblox").Vector3
local fails, checks = 0, 0
local function check(name, ok, info) checks += 1 if not ok then fails += 1 print("FALHOU  " .. name .. "  |  " .. tostring(info)) end end

local s = M.server("achados", { studio = true, attrs = { Flag_Happenings = false, Flag_Renown = false } }) -- uma Dourada no meio faria a dorminhoca roncar (G2_acontece); as marcas da patente pagam Selo (K1_patente)
s.start() M.runFor(3)
local F, R = s.req("ReplicatedStorage/Shared/Configs/Finds"), s.req("ReplicatedStorage/Shared/Logic/FindRules")
local J, Cards = s.req("ReplicatedStorage/Shared/Configs/Journey"), s.req("ReplicatedStorage/Shared/Configs/Cards")
local Gear, Cosmetics = s.req("ReplicatedStorage/Shared/Configs/Gear"), s.req("ReplicatedStorage/Shared/Configs/Cosmetics")
local Pavio, Schema = s.req("ReplicatedStorage/Shared/Configs/Pavio"), s.req("ReplicatedStorage/Shared/Logic/PlayerSchema")
local RSx = s.node("ReplicatedStorage", "ReplicatedStorage", nil)

-- ===== 1. os dados =====
local by = {}
for _, f in F.List do by[f.kind] = (by[f.kind] or 0) + 1 by[f.lock or "livre"] = (by[f.lock or "livre"] or 0) + 1 end
check("24 achados: 10 baus, 12 nomes, 2 lunetas", #F.List == 24 and by.chest == 10 and by.name == 12 and by.scope == 2)
check("3 com bicho, 2 de noite, 1 de chuva, 2 de elemento, 2 a vista", by.guard == 3 and by.night == 2 and by.rain == 1 and by.Water == 1 and by.Fire == 1 and by.livre == 2 + 12 + 2, by.livre)
local function texts(t, where)
	if type(t) ~= "table" then return end
	if t.pt ~= nil or t.en ~= nil then check("texto nos dois idiomas em " .. where, type(t.pt) == "string" and type(t.en) == "string" and #t.pt > 0 and #t.en > 0) return end
	for k, v in t do if type(v) == "table" then texts(v, where .. "." .. tostring(k)) end end
end
texts(F, "Finds")
local ids = {}
for _, f in F.List do
	check("id sem repetir: " .. f.id, not ids[f.id] and f.id ~= F.Last) ids[f.id] = true
	check("texto cabe no cartao: " .. f.id, utf8.len(f.text.pt) <= 95 and utf8.len(f.text.en) <= 95, utf8.len(f.text.pt))
	if f.kind == "chest" then check("bau tem premio: " .. f.id, f.prize ~= nil and next(f.prize) ~= nil) end
	if f.lock == "guard" then check("criatura existe: " .. f.id, Cards.Species[f.guard.species] ~= nil) end
	if f.kind == "scope" then check("luneta passeia: " .. f.id, #f.views >= 2) end
	if f.prize and f.prize.mat then check("material existe: " .. f.id, Cards.Species ~= nil and f.prize.n > 0) end
end
for _, id in F.RelicPick do check("reliquia existe: " .. id, Gear.Relics[id] ~= nil) end
check("titulo existe", Cosmetics.Items[F.Title] ~= nil and Cosmetics.Items[F.Title].kind == "title")
for _, m in F.Marks do check("fala do marco " .. m.at, Pavio.When[m.say] ~= nil) end

-- ===== 2. as contas =====
local day, night = { dist = 3 }, { dist = 3, night = true }
check("pode pegar de perto", R.why({ finds = {} }, "praca", day) == nil)
check("save antigo sem o campo conta como nada", R.why({}, "praca", day) == nil and R.count({}) == 0 and R.count(nil) == 0)
for _, bad in { 3, "x", true, { praca = "sim" }, { praca = 1 } } do check("campo estragado nao quebra", R.count({ finds = bad }) == 0 and R.names({ finds = bad }) == 0) end
for _, bad in { 1, {}, true, "nada", "ultimo" } do check("id estranho: none", R.why({ finds = {} }, bad, day) == "none") end
check("sem lugar conhecido: longe", R.why({ finds = {} }, "praca", {}) == "far" and R.why({ finds = {} }, "praca", { dist = 0 / 0 }) == "far")
check("noite e dia", R.why({}, "luar", day) == "night" and R.why({}, "luar", night) == nil)
check("chuva", R.why({}, "sapo", day) == "rain" and R.why({}, "sapo", { dist = 1, rain = true }) == nil)
check("elemento", R.why({}, "brasa", { dist = 1, element = "Fire" }) == "Water" and R.why({}, "brasa", { dist = 1, element = "Water" }) == nil and R.why({}, "cipo", { dist = 1, element = "Fire" }) == nil)
check("mundo parado abre noite e chuva", R.why({}, "luar", { dist = 1, still = true }) == nil and R.why({}, "sapo", { dist = 1, still = true }) == nil)
check("acordada segura o bau", R.why({}, "forja", { dist = 1, awake = true }) == "wake")
check("ja pegou", R.why({ finds = { praca = true } }, "praca", day) == "done" and R.why({ finds = { luneta_morro = true } }, "luneta_morro", day) == "again")
check("nome apagado: primeira e ultima ficam", R.fade("Dalva", 0) == "D___a" and R.fade("Filó", 0) == "F__ó" and R.fade("Dalva", 3) == "Dal_a" and R.fade("Dalva", 5) == "Dalva", R.fade("Filó", 0))
local n0, all0 = R.count({ finds = { praca = true, joca = true, ultimo = true } })
check("a conta ignora a marca do final", n0 == 2 and all0 == 24, n0)
local left = 0 for _, g in R.regions({ finds = { praca = true } }) do left += g.left end
check("por regiao soma o que falta", left == 23, left)
check("faro acha o mais perto e ignora o trancado", R.nearest({}, F.ById.luar.pos, 20, day) == nil and R.nearest({}, F.ById.luar.pos, 20, night).id == "luar")
check("parou nao acorda; correu acorda; folga nao conta; longe nao conta",
	not R.caught(V3.new(3, 0, 0), V3.new(3.5, 0, 0), V3.zero, 1) and R.caught(V3.new(3, 0, 0), V3.new(6, 0, 0), V3.zero, 1) and not R.caught(V3.new(3, 0, 0), V3.new(6, 0, 0), V3.zero, 0.2) and not R.caught(V3.new(30, 0, 0), V3.new(40, 0, 0), V3.zero, 1))

-- ===== 3. o serviço =====
local p = s.join(1, { pos = V3.new(0, 3, 30) }) M.runFor(2)
local reg = s.Registry()
local D, Find, C = reg.DataService, reg.FindService, reg.CombatService
local me = D.slot(p)
me.tutorialDone = true
reg.WorldSpawns.calm(p, 1e6) -- os bichos do mapa nao entram no meio desta prova
check("aventura nova nasce sem achados", type(me.finds) == "table" and next(me.finds) == nil)
local function near(id, off) reg.WorldSpawns.calm(p, 600) local f = F.ById[id] s.go(p, V3.new(f.pos.X, 3, f.pos.Z) + (off or V3.new(0, 0, 4))) M.runFor(0.2) end
local function got() local l = s.heard(p, "FindGot") return #l, l[#l] and l[#l].d end
local function no() local l = s.heard(p, "FindNo") return #l, l[#l] and l[#l].d and l[#l].d.why end
local function ask(id) s.fire(p, "FindOpen", { id = id }) M.runFor(0.5) end

s.go(p, F.ById.praca.pos + V3.new(40, 3, 0)) ask("praca")
check("de longe nao abre", me.finds.praca == nil and select(2, no()) == "far", select(2, no()))
near("praca") p:SetAttribute("InBattle", "x") ask("praca")
check("no meio da luta nao abre", me.finds.praca == nil and select(2, no()) == "battle", select(2, no()))
p:SetAttribute("InBattle", nil)
for _, bad in { "praca", 1, true, {}, { id = 3 }, { id = "nada" }, { id = "ultimo" }, { id = {} } } do s.fire(p, "FindOpen", bad) M.runFor(0.6) end
check("pedido estragado nao abre nada", next(me.finds) == nil and got() == 0)
RSx:SetAttribute("Flag_Finds", false) M.runFor(0.3) ask("praca")
check("chave desligada nao abre", me.finds.praca == nil and got() == 0)
RSx:SetAttribute("Flag_Finds", nil) M.runFor(1)
local gold = me.gold
ask("praca")
local n, d = got()
check("de perto abre, paga e conta", me.finds.praca == true and me.gold == gold + 50 and n == 1 and d.prize.gold == 50 and d.count == 1, tostring(n) .. " " .. me.gold)
ask("praca") s.fire(p, "FindOpen", { id = "praca" }) s.fire(p, "FindOpen", { id = "praca" }) M.runFor(1.5)
check("pedir de novo nao paga de novo", me.gold == gold + 50 and got() == 1 and select(2, no()) == "done", me.gold)
-- dois pedidos no mesmo instante
near("horta") local seals = me.seals
s.fire(p, "FindOpen", { id = "horta" }) s.fire(p, "FindOpen", { id = "horta" }) M.runFor(1.5)
check("dois toques no mesmo instante pagam uma vez", me.seals == seals + 2, me.seals)

-- noite e chuva
RSx:SetAttribute("Night", nil) near("luar") ask("luar")
check("de dia o bau da lua dorme", me.finds.luar == nil and select(2, no()) == "night", select(2, no()))
RSx:SetAttribute("Night", true) ask("luar")
check("de noite abre", me.finds.luar == true)
RSx:SetAttribute("Night", nil)
RSx:SetAttribute("Weather", "Clear") near("sapo") ask("sapo")
check("sem chuva o sapo nao abre", me.finds.sapo == nil and select(2, no()) == "rain", select(2, no()))
RSx:SetAttribute("Weather", "Rain") ask("sapo")
local _, dr = got()
check("na chuva o sapo da uma reliquia nova", me.finds.sapo == true and dr.prize.relic ~= nil and me.flags["relic_" .. dr.prize.relic] == true, dr.prize.relic)
-- quem já tem todas recebe ouro
for _, id in F.RelicPick do me.flags["relic_" .. id] = true end
check("ja tem todas: nao ha qual dar", R.relic(me) == nil)

-- elemento
local function lead(sp) local c = D.newCard(sp, { origin = "teste" }) D.addCard(p, c, "teste", true) if #me.deck >= 5 then table.remove(me.deck) end table.insert(me.deck, c.uuid) me.vanguard = c.uuid end
lead("brasinha") near("brasa") ask("brasa")
check("fecho em brasa pede Agua", me.finds.brasa == nil and select(2, no()) == "Water", select(2, no()))
lead("gotinha") ask("brasa")
local _, de = got()
check("com Agua na frente abre, e diz quem ajudou", me.finds.brasa == true and de.by == "gotinha", de.by)
near("cipo") ask("cipo") check("raiz pede Fogo", me.finds.cipo == nil and select(2, no()) == "Fire")
lead("brasinha") ask("cipo") check("com Fogo abre", me.finds.cipo == true)
me.vanguard = "nao-existe" near("horta") ask("horta") check("carta da frente que sumiu nao quebra", select(2, no()) == "done")
lead("brasinha")

-- ===== 4. a criatura que dorme =====
local function guard() return Find.guards[p] end
near("forja", V3.new(0, 0, 30)) M.runFor(1.5)
local g = guard()
check("a criatura nasce perto do bau, so da pessoa", g ~= nil and g.c.ownerId == 1 and g.c.part:GetAttribute("NapFor") == "forja" and (g.c.part.Position - F.ById.forja.pos).Magnitude < 9, g and g.c.part.Position)
check("sem botao de lutar", g and g.c.prompt.Enabled == false)
local seen, order = {}, {}
for _ = 1, 100 do M.runFor(0.1) local ph = g.c.part:GetAttribute("Nap") if order[#order] ~= ph then table.insert(order, ph) end seen[ph] = (seen[ph] or 0) + 1 end
check("ronca, para, espia, ronca", seen.snore and seen.warn and seen.peek and not seen.wake, table.concat(order, " "))
for i = 2, #order do check("a espiada vem sempre depois do aviso", order[i] ~= "peek" or order[i - 1] == "warn", table.concat(order, " ")) end
-- anda só quando ronca: chega sem acordar
local function phaseIs(x) return g.c.part:GetAttribute("Nap") == x end
local function till(x, max) local t = 0 while not phaseIs(x) and t < (max or 12) do M.runFor(0.05) t += 0.05 end end
local z = 14
s.go(p, F.ById.forja.pos + V3.new(0, 3, z)) M.runFor(0.3)
check("perto dela, ponta dos pes", p:GetAttribute("Sneak") == F.Nap.tiptoe, p:GetAttribute("Sneak"))
local guardT = 0
while z > 4 and guardT < 600 do
	guardT += 1
	if phaseIs("snore") then z -= 0.45 s.go(p, F.ById.forja.pos + V3.new(0, 3, z)) end
	M.runFor(0.1)
end
check("quem anda so na roncada chega sem acordar", z <= 4 and #s.heard(p, "FindWoke") == 0, z)
local bg = me.gold ask("forja")
check("abre com ela dormindo", me.finds.forja == true and me.gold == bg + 80 and C.battleOf(p) == nil)
check("e ela continua dormindo", phaseIs("deep") and p:GetAttribute("Sneak") == nil, g.c.part:GetAttribute("Nap"))
s.go(p, F.ById.forja.pos + V3.new(0, 3, 12)) M.runFor(0.1) for i = 1, 40 do s.go(p, F.ById.forja.pos + V3.new(i % 2 * 6, 3, 8)) M.runFor(0.1) end
check("depois de aberto, correr nao acorda", C.battleOf(p) == nil and #s.heard(p, "FindWoke") == 0)
s.go(p, V3.new(0, 3, 30)) M.runFor(1.5)
check("foi embora: a criatura some", guard() == nil and g.c.part.Parent == nil)

-- quem corre acorda e a luta começa com o golpe dela
near("raizes_sono", V3.new(0, 0, 30)) M.runFor(1.5) g = guard()
check("a do segundo bau nasce", g ~= nil and g.find.id == "raizes_sono")
s.go(p, g.find.pos + V3.new(0, 3, 14)) M.runFor(0.3) till("snore") till("peek") M.runFor(0.6)
s.go(p, g.find.pos + V3.new(0, 3, 9)) M.runFor(0.3)
check("andou na espiada: acorda", #s.heard(p, "FindWoke") == 1 and phaseIs("wake"), g.c.part:GetAttribute("Nap"))
s.go(p, g.find.pos + V3.new(0, 3, 4)) ask("raizes_sono")
check("acordada, o bau nao abre", me.finds.raizes_sono == nil, select(2, no()))
M.runFor(0.6)
local b = C.battleOf(p)
check("a luta comeca", b ~= nil and b.spec.ambush == true)
M.runFor(3)
local seeds = s.heard(p, "CombatEnemyPatternSeed")
check("ela ataca primeiro", #seeds >= 1 and b.phase ~= "player", b.phase)
-- perde: volta a roncar
b.byUser[1].hp = 1
local t = 0 while C.battleOf(p) and t < 90 do if b.phase == "player" then s.fire(p, "CombatAction", { battleId = b.id, action = "Wait" }) end for _, q in b.participants do for _, c in q.team or {} do if c.hp then c.hp = math.min(c.hp, 1) end end if q.hp then q.hp = math.min(q.hp, 1) end end M.runFor(0.5) t += 0.5 end
check("perdeu: a luta acaba", C.battleOf(p) == nil, t)
s.go(p, F.ById.raizes_sono.pos + V3.new(0, 3, 40)) M.runFor(4) g = guard()
check("perdeu: ela dorme de novo e o bau continua la", g ~= nil and not phaseIs("wake") and me.finds.raizes_sono == nil and g.c.prompt.Enabled == false, g and g.c.part:GetAttribute("Nap"))
-- vence: o baú é da pessoa
s.go(p, g.find.pos + V3.new(0, 3, 14)) M.runFor(3.5) till("snore") till("peek") M.runFor(0.6) s.go(p, g.find.pos + V3.new(0, 3, 8)) M.runFor(1.6)
b = C.battleOf(p) check("acorda de novo", b ~= nil)
t = 0 while b and C.battleOf(p) and t < 240 do b.enemy.hp = 1 b.enemy.shield = 0 for _, q in b.participants do if q.hp then q.hp = math.max(q.hp, 30) end end if b.phase == "player" then s.fire(p, "CombatAction", { battleId = b.id, action = "Basic", target = 1 }) end M.runFor(0.5) t += 0.5 end
M.runFor(2)
check("venceu: o bau e dela", #s.heard(p, "FindWon") == 1 and guard() == nil, #s.heard(p, "FindWon"))
M.runFor(3) check("a criatura nao volta", guard() == nil)
s.go(p, F.ById.raizes_sono.pos + V3.new(0, 3, 4)) M.runFor(0.3) ask("raizes_sono")
check("venceu: abre", me.finds.raizes_sono == true)
-- só um por pessoa: outra pessoa tem a dela
local p2 = s.join(2, { pos = F.ById.neve.pos + V3.new(0, 3, 20) }) M.runFor(2) D.slot(p2).tutorialDone = true
s.go(p, F.ById.neve.pos + V3.new(0, 3, 24)) M.runFor(1.5)
check("duas pessoas, duas criaturas", Find.guards[p] ~= nil and Find.guards[p2] ~= nil and Find.guards[p].c ~= Find.guards[p2].c)
local g2 = Find.guards[p2] s.leave(p2) M.runFor(1)
check("quem sai leva a sua", Find.guards[p2] == nil and g2.c.part.Parent == nil)
s.go(p, F.ById.neve.pos + V3.new(0, 3, 24)) M.runFor(0.5) g = guard()
RSx:SetAttribute("Flag_Finds", false) M.runFor(1)
check("chave desligada: a criatura some", guard() == nil and g.c.part.Parent == nil)
RSx:SetAttribute("Flag_Finds", nil) M.runFor(1.5) g = guard()
z = 14 guardT = 0
while z > 4 and guardT < 600 do guardT += 1 if phaseIs("snore") then z -= 0.45 s.go(p, F.ById.neve.pos + V3.new(0, 3, z)) end M.runFor(0.1) end
bg = me.gold ask("neve") local _, dn = got()
check("reliquia que ja tem vira ouro", me.finds.neve == true and dn.prize.relic == nil and dn.prize.gold and me.gold == bg + dn.prize.gold, dn.prize.gold)

-- ===== 5. nomes, marcos e o final =====
for i, f in F.Names do
	near(f.id) M.runFor(0.5) local before = me.seals ask(f.id)
	local _, x = got()
	check("lembrou " .. f.id, x.id == f.id and x.names == i, x.names)
	local m = R.mark(i)
	check("marco em " .. i, (m ~= nil) == (x.mark ~= nil) and me.seals - before == (m and m.prize.seals or 0), me.seals - before)
end
s.go(p, J.Pos + V3.new(90, 3, 0)) M.runFor(0.3) s.fire(p, "FindLast", true) M.runFor(2.5)
check("final de longe nao vale", me.finds.ultimo == nil and #s.heard(p, "FindLit") == 0)
s.go(p, J.Pos + V3.new(10, 3, 0)) M.runFor(0.3)
s.fire(p, "FindLast", { 1 }) M.runFor(2.5) check("final estragado nao vale", me.finds.ultimo == nil)
s.fire(p, "FindLast", true) M.runFor(2.5)
local acc = D.account(p)
check("no Lume, com os doze: cena e titulo", me.finds.ultimo == true and #s.heard(p, "FindLit") == 1 and (acc.cosmetics[F.Title] or (acc.cosmetics.owned or {})[F.Title]) ~= nil)
s.fire(p, "FindLast", true) M.runFor(2.5) check("uma vez so", #s.heard(p, "FindLit") == 1)
-- lunetas
near("luneta_morro") bg = me.gold ask("luneta_morro") M.runFor(1) ask("luneta_morro")
local _, xl = got()
check("luneta paga uma vez e deixa olhar de novo", me.gold == bg + 40 and xl.again == true, me.gold - bg)
near("luneta_pico") ask("luneta_pico") near("pijama") RSx:SetAttribute("Night", true) ask("pijama") RSx:SetAttribute("Night", nil)
local total, all = R.count(me) check("achou tudo", total == all, total)
check("nada mais para farejar", R.nearest(me, F.ById.praca.pos, 999, night) == nil and #R.around(me, F.ById.luneta_morro.pos, 999) == 0)

-- ===== o cenário de teste =====
local Sc = s.req("ServerScriptService/Server/Tests/Scenarios")
local function where() return p.Character:FindFirstChild("HumanoidRootPart").Position end
for _, id in { "praca", "brasa", "cipo", "luneta_pico" } do
	RSx:SetAttribute("FxFind", id) Sc.achados(reg, p) M.runFor(0.2)
	check("cenario leva a 12 passos de " .. id, math.abs(R.flat(where(), F.ById[id].pos) - 12) < 0.1 and me.finds[id] == nil, R.flat(where(), F.ById[id].pos))
	local lock = F.ById[id].lock
	if lock then check("com a carta certa na frente", Cards.Species[me.cards[me.vanguard].species].element == lock) end
end
RSx:SetAttribute("FxFind", "zero") Sc.achados(reg, p) check("cenario zero", R.count(me) == 0)
RSx:SetAttribute("FxFind", "nada") check("cenario com id errado avisa", tostring(Sc.achados(reg, p)):find("desconhecido") ~= nil)
RSx:SetAttribute("FxFind", "all") Sc.achados(reg, p) check("cenario all: falta um nome", R.count(me) == 23 and R.names(me) == 11 and me.finds.ultimo == nil)
for _, f in F.List do me.finds[f.id] = true end me.finds.ultimo = true
-- ===== 6. save =====
s.leave(p) M.runFor(12)
local again = s.join(1, { pos = V3.new(0, 3, 30) }) M.runFor(6)
local me2 = D.slot(again)
check("saiu e voltou: os achados ficaram", me2 ~= nil and R.count(me2) == 24 and me2.finds.ultimo == true, me2 and R.count(me2))
s.leave(again) M.runFor(12)
local function damage(fn) for _, v in M.store.data do local function dig(t, depth) if type(t) ~= "table" or depth > 6 then return end if t.finds ~= nil then fn(t) end for _, c in t do dig(c, depth + 1) end end dig(v, 0) end end
damage(function(t) t.finds = nil end)
again = s.join(1, { pos = V3.new(0, 3, 30) }) M.runFor(6) me2 = D.slot(again)
check("save antigo sem o campo entra e funciona", me2 ~= nil and type(me2.finds) == "table" and R.count(me2) == 0)
s.leave(again) M.runFor(12)
damage(function(t) t.finds = { praca = "sim", joca = 3, horta = true, [1] = true } end)
again = s.join(1, { pos = V3.new(0, 3, 30) }) M.runFor(6) me2 = D.slot(again)
check("save estragado: so vale o que e verdade", me2 ~= nil and R.count(me2) == 1 and me2.finds.praca == nil and me2.finds.joca == nil, me2 and R.count(me2))

if #M.log > 0 then fails += 1 print("erros em tarefa: " .. #M.log) end
print(("G2_achados: %d conferidos, %d falhas"):format(checks, fails))
if fails > 0 then require("@lune/process").exit(1) end
