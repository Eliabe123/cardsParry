--!nocheck
-- Obra G1: a Jornada e o Lume. As contas (JourneyRules) e o serviço de verdade (LumeService), com o save de verdade.
-- uso: lune run G1_jornada
local M = require("./servidor")
local V3 = require("@lune/roblox").Vector3
local fails, checks = 0, 0
local function check(name, ok, info) checks += 1 if not ok then fails += 1 print("FALHOU  " .. name .. "  |  " .. tostring(info)) end end

local s = M.server("jornada", { studio = true })
s.start() M.runFor(3)
local J, R = s.req("ReplicatedStorage/Shared/Configs/Journey"), s.req("ReplicatedStorage/Shared/Logic/JourneyRules")
local Story, Enemies = s.req("ReplicatedStorage/Shared/Configs/Story"), s.req("ReplicatedStorage/Shared/Configs/Enemies")

-- ===== 1. os dados se encaixam no resto do jogo =====
check("uma chama por Chefe, na mesma ordem", #J.Flames == #Enemies.BossOrder and #J.Chapters == #J.Flames)
for i, f in J.Flames do
	check("chama " .. i .. " é do Chefe " .. Enemies.BossOrder[i], f.boss == Enemies.BossOrder[i])
	check("chama " .. i .. " tem 3 cores e cena", #f.colors == 3 and #f.scene >= 1)
end
local used = {}
for i, ch in J.Chapters do
	check("capitulo " .. i .. " acaba em Chefe e chama", ch.steps[#ch.steps].kind == "lume" and ch.steps[#ch.steps - 1].kind == "boss" and ch.steps[#ch.steps - 1].boss == J.Flames[i].boss)
	for _, st in ch.steps do if st.kind == "contract" then used[st.contract] = true check("contrato existe: " .. st.contract, Story.Contracts[st.contract] ~= nil) end
		if st.kind == "step" then check("passo existe: " .. st.step, s.req("ReplicatedStorage/Shared/Configs/Steps").ById[st.step] ~= nil) end end
end
for _, id in Story.Order do check("contrato entra na Jornada: " .. id, used[id]) end
-- todo texto existe nos dois idiomas
local function texts(t, where)
	if type(t) ~= "table" then return end
	if t.pt ~= nil or t.en ~= nil then check("texto nos dois idiomas em " .. where, type(t.pt) == "string" and type(t.en) == "string" and #t.pt > 0 and #t.en > 0) return end
	for k, v in t do if type(v) == "table" then texts(v, where .. "." .. tostring(k)) end end
end
texts(J.Flames, "Flames") texts(J.Chapters, "Chapters") texts(J.End, "End") texts(J.Carry, "Carry") texts(J.Houses, "Houses")

-- ===== 2. as contas =====
-- sem "steps": os próprios (Configs/Steps) contam como feitos; a prova deles é G4_passos
local function slot(lume, wins, done, steps)
	local w, c = {}, {}
	if not steps then steps = {} for id, d in s.req("ReplicatedStorage/Shared/Configs/Steps").ById do steps[id] = d.total end end
	for i = 1, wins do w[Enemies.BossOrder[i]] = 1 end
	for _, id in done or {} do c[id] = { state = "done" } end
	return { lume = lume, stats = { bossWins = w }, contracts = c, steps = steps }
end
local function at(x) local n = R.now(x) return if n then n.id else "fim" end
check("comeca pelo contrato da Mara", at(slot(0, 0)) == "lagoa", at(slot(0, 0)))
check("depois dele, o Chefe 1", at(slot(0, 0, { "lagoa" })) == "chefe1")
check("antes dele, os passos proprios: a fuga e o socorro", at(slot(0, 0, { "lagoa" }, {})) == "fuga" and at(slot(0, 0, { "lagoa" }, { fuga = 5 })) == "socorro" and at(slot(0, 0, {}, {})) == "lagoa")
check("nos outros capitulos tambem", at(slot(1, 1, { "lagoa", "vento", "ruina" }, {})) == "mapa" and at(slot(2, 2, Story.Order, {})) == "ninho")
check("Chefe vencido antes: passo nao prende", at(slot(0, 1, { "lagoa" }, {})) == "chama1")
check("venceu: levar a chama", at(slot(0, 1, { "lagoa" })) == "chama1" and R.carrying(slot(0, 1)) == 1)
check("venceu o Chefe sem fazer o contrato: a chama vem primeiro", at(slot(0, 1)) == "chama1")
check("acendeu: capitulo 2", at(slot(1, 1, { "lagoa" })) == "vento" and R.carrying(slot(1, 1)) == nil)
check("capitulo 2 segue a ordem", at(slot(1, 1, { "lagoa", "vento" })) == "ruina" and at(slot(1, 1, { "lagoa", "vento", "ruina" })) == "chefe2")
check("capitulo 3", at(slot(2, 2, Story.Order)) == "chefe3" and at(slot(2, 3, Story.Order)) == "chama3")
check("tres chamas: acabou", at(slot(3, 3)) == "fim" and R.done(slot(3, 3)) and not R.done(slot(2, 3)))
check("save antigo com os 3 Chefes ganha as chamas, uma de cada vez", R.carrying(slot(nil, 3)) == 1 and R.lit(slot(nil, 3)) == 0)
check("chama a mais do que os Chefes deram nao vale", R.lit(slot(3, 1)) == 1 and R.lit(slot(9, 0)) == 0)
for _, bad in { -4, 0 / 0, 1 / 0, "3", true, {} } do local n = R.lit(slot(bad, 2)) check("numero estragado nao quebra: " .. tostring(bad), n >= 0 and n <= 2 and n == n) end
check("Chefe pulado nao conta", R.won({ lume = 0, stats = { bossWins = { boss2 = 1, boss3 = 1 } }, contracts = {} }) == 0)
check("passo e total aparecem certos", R.now(slot(1, 1, { "vento" })).step == 2 and R.now(slot(1, 1)).total == 7)

-- as placas perdem letras, mas da para ler
for _, w in { "VILA DO LUME", "Ruínas da Forja", "Pico da Tormenta", "Mata Funda", "Lagoa do Eco", "Windy Hill" } do
	local f = R.forget(w)
	local n = select(2, f:gsub("_", ""))
	check("placa perde letra e continua legivel: " .. f, n >= 1 and n <= 2 and utf8.len(f) == utf8.len(w) and f:sub(1, 1) == w:sub(1, 1) and R.forget(w) == f, f)
end
check("palavra curta fica inteira", R.forget("do eco da") == "do eco da")

-- ===== 3. o servico, com gente de verdade =====
local p = s.join(1, { pos = V3.new(0, 3, 200) }) M.runFor(2)
local D = s.Registry().DataService
local me = D.slot(p)
check("aventura nova nasce com o Lume apagado", me.lume == 0, me.lume)
local function ask() s.fire(p, "LumeLight", true) M.runFor(2.5) end
local function lits() return #s.heard(p, "LumeLit") end
s.go(p, J.Pos + V3.new(3, 3, 3)) M.runFor(0.5) ask()
check("sem chama nada acende", me.lume == 0 and lits() == 0)
me.stats.bossWins.boss1 = 1
s.go(p, J.Pos + V3.new(60, 3, 0)) M.runFor(0.5) ask()
check("de longe nao acende", me.lume == 0 and lits() == 0)
s.go(p, J.Pos + V3.new(3, 3, 3)) M.runFor(0.5)
p:SetAttribute("InBattle", "x") ask()
check("em luta nao acende", me.lume == 0)
p:SetAttribute("InBattle", nil)
for _, bad in { false, 1, "x", { flame = 3 } } do s.fire(p, "LumeLight", bad) M.runFor(1.2) end
check("pedido estragado nao acende", me.lume == 0)
ask()
check("do lado, com a chama: acende a 1a e avisa a tela", me.lume == 1 and lits() == 1, me.lume)
ask() ask()
check("pedir de novo nao acende outra", me.lume == 1 and lits() == 1, me.lume)
me.stats.bossWins.boss2, me.stats.bossWins.boss3 = 1, 1
ask() check("uma por vez: a 2a", me.lume == 2, me.lume)
ask() check("e a 3a", me.lume == 3 and R.done(me), me.lume)
ask() check("cheio, para em 3", me.lume == 3 and lits() == 3, me.lume)
s.node("ReplicatedStorage", "ReplicatedStorage", nil):SetAttribute("Flag_Lume", false)
me.lume = 2 ask()
check("chave desligada: nada muda", me.lume == 2)

if #M.log > 0 then fails += 1 for i = 1, math.min(3, #M.log) do print("erro em tarefa: " .. tostring(M.log[i])) end end
print(("G1_jornada: %d conferidos, %d falhas"):format(checks, fails))
if fails > 0 then require("@lune/process").exit(1) end
