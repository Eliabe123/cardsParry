--!nocheck
-- Obra C1, a luta com emoção: servidor e telas de verdade. O Supremo (cena, uma vez só, guardado de uma luta para a outra), o golpe final,
-- a etiqueta do inimigo e o "Interrompido", o Por um Fio, as duas chaves desligadas, save estragado e nada sobrando na tela depois.
local A = require("./D_apoio")
table.insert(A.Real, "Lib/PixelFx")
table.insert(A.Real, "Lib/Supreme")
local W, K = A.W, A.K
local ok, bad = 0, {}
local d_atual
local function check(name, cond, extra) if cond then ok += 1 else table.insert(bad, name .. (if extra ~= nil then "  -> " .. tostring(extra) else "")) end end
-- W.run devolve "ok", "tempo" ou "vazio": aqui só vale se a condição aconteceu
local function wait(fn, secs) return W.run(fn or function() return false end, secs) == "ok" end
local function peek(d) return d.mod.CombatController.peek() end
local function novo(o)
	o = o or {}
	math.randomseed(o.seed or 4)
	local d = A.new({ players = { { level = o.level or 8, deck = o.deck or { "brasinha", "zunido", "gotinha" }, past = "cacador", tutorialDone = true } } })
	d.me.slot.stats.wins = o.wins or 5
	d.me.slot.stats.surge = o.surge or 0
	d.G.Data.push(d.me)
	wait(nil, 2)
	d_atual = d
	return d
end
local function vez(d) wait(nil, 0.8) return wait(function() return peek(d).mode == "player" and peek(d).state and not peek(d).state.you.mainDone end, 40) end
local function luta(d, spec)
	local spotOf, walk, b = K.arena(d.G), d.spotOf, nil
	d.spotOf = function(id) return b and spotOf(b)(id) or walk(id) end
	b = d.G.C.begin({ d.me }, spec)
	vez(d)
	return b
end
local function erros(name) for _, e in A.errors(d_atual) do table.insert(bad, name .. " ERRO " .. e) end table.clear(K.errors) end
local function gui(d) local r = peek(d).els.root return r and r.Parent end
local function na(d, nome) local g = gui(d) return g and g:FindFirstChild(nome) end
local function textos(o, out)
	out = out or {}
	if not o then return out end
	for _, c in o:GetChildren() do
		if (c.ClassName == "TextLabel" or c.ClassName == "TextButton") and c.Text ~= "" then table.insert(out, c.Text) end
		textos(c, out)
	end
	return out
end
local function diz(o, pedaco) for _, t in textos(o) do if t:find(pedaco, 1, true) then return true end end return false end
local function ouviu(d, tipo) local n = 0 for _, e in d.log do if e.kind == "hear" and e[1] == "CombatJuiceFeedback" and e[2] and e[2].type == tipo then n += 1 end end return n end
local function sobrou(d)
	local out = {}
	for _, n in { "Supremo", "Cine", "Final", "Aperto" } do if na(d, n) then table.insert(out, n) end end
	return table.concat(out, " ")
end
local bicho = { kind = "mob", species = "brasinha", level = 3 }

-- ===== o Supremo: barra, botão, cena, uma vez só =====
do
	local d = novo({ surge = 100 })
	local b = luta(d, bicho)
	b.enemy.maxHp, b.enemy.hp = 90000, 90000
	local e = peek(d).els
	check("o Supremo guardado entra cheio na luta", b.byUser[d.me.UserId].overdrive == 100, b.byUser[d.me.UserId].overdrive)
	check("a barra diz SUPREMO PRONTO", diz(e.od.frame, "PRONTO") or diz(e.od.frame, "READY"), table.concat(textos(e.od.frame), "|"))
	check("o botão diz Supremo, não Overdrive", e.b_overdrive.Text == "Supremo" or e.b_overdrive.Text == "Ultimate", e.b_overdrive.Text)
	d.press("Overdrive") d.press("Overdrive")
	d.G.handlers.CombatAction(d.me, { action = "Overdrive", battleId = b.id })
	wait(nil, 0.5)
	check("a cena entra: faixa com o nome e as tarjas", na(d, "Supremo") ~= nil and na(d, "Cine") ~= nil, sobrou(d))
	local nome = na(d, "Supremo") and na(d, "Supremo"):FindFirstChild("Nome")
	check("com o nome do golpe da criatura", nome and #nome.Text > 3, nome and nome.Text)
	-- pedir no meio da cena não faz nada
	d.press("Attack") d.press("Overdrive")
	wait(nil, 3.2)
	check("a cena sai sozinha", sobrou(d) == "", sobrou(d))
	check("um Supremo só, por mais que peçam", b.byUser[d.me.UserId].supremes == 1 and ouviu(d, "overdrive") == 1, b.byUser[d.me.UserId].supremes)
	vez(d)
	check("gasto: a barra zera e o save também", b.byUser[d.me.UserId].overdrive < 100 and d.me.slot.stats.surge == 0, d.me.slot.stats.surge)
	check("a tela volta depois da cena", peek(d).els.root.Visible == true)
	d.G.C.leave(d.me) wait(nil, 3)
	erros("supremo")
end

-- ===== o golpe final =====
do
	local d = novo()
	local b = luta(d, bicho)
	b.enemy.hp = 1
	d.press("Attack")
	local viu = wait(function() return na(d, "Final") ~= nil end, 4)
	check("golpe final: o nome na tela", viu and (na(d, "Final").Text == "GOLPE FINAL!" or na(d, "Final").Text == "FINAL BLOW!"), na(d, "Final") and na(d, "Final").Text)
	wait(function() return b.done end, 15) wait(nil, 6)
	check("golpe final: a vitória vem depois e nada fica sobrando", sobrou(d) == "", sobrou(d))
	check("golpe final: o painel do resultado apareceu", #d.buttons() > 0)
	erros("golpe final")
end

-- ===== o Supremo que derruba: os dois em seguida =====
do
	local d = novo({ surge = 100 })
	local b = luta(d, bicho)
	b.enemy.hp = 40
	d.press("Overdrive")
	check("Supremo que derruba: primeiro a cena", wait(function() return na(d, "Supremo") ~= nil end, 3))
	check("Supremo que derruba: depois o golpe final", wait(function() return na(d, "Final") ~= nil end, 4), sobrou(d))
	wait(function() return b.done end, 15) wait(nil, 7)
	check("Supremo que derruba: nada sobra", sobrou(d) == "", sobrou(d))
	erros("supremo que derruba")
end

-- ===== Chefe: meio segundo parado e a queda dele, sem o golpe final de criatura =====
do
	local d = novo({ level = 12, surge = 100 })
	local b = luta(d, { kind = "boss", bossId = "boss1", level = 5 })
	b.enemy.hp = 1 b.enemy.shield = 0
	d.press("Overdrive")
	local final = wait(function() return na(d, "Final") ~= nil end, 3)
	check("Chefe: não usa o golpe final das criaturas", not final)
	wait(function() return b.done end, 20) wait(nil, 9)
	check("Chefe: nada sobra", sobrou(d) == "", sobrou(d))
	erros("chefe")
end

-- ===== a etiqueta do inimigo e o Interrompido =====
do
	local d = novo({ wins = 8 })
	local b = luta(d, bicho)
	b.enemy.maxHp, b.enemy.hp = 90000, 90000
	local tag = peek(d).els.tag
	check("etiqueta: diz o que ele vai fazer", b.intent ~= nil and tag ~= nil and tag.Visible and #textos(tag) > 0, tostring(b.intent))
	b.intent = "heavy" b.turnPosture = 0
	d.G.handlers.CombatAction(d.me, { action = "Swap", idx = 2, battleId = b.id }) vez(d)
	b.intent = "heavy" b.interrupted = nil
	local need = math.floor(b.enemy.maxPosture * 0.22 + 0.5)
	b.turnPosture = need - 1 b.enemy.posture = b.enemy.maxPosture b.enemy.broken = false
	d.press("Aim")
	wait(function() return b.interrupted == true end, 3) wait(nil, 0.4)
	check("interrompido: o servidor cortou", b.interrupted == true, b.turnPosture)
	check("interrompido: a tela ouviu e a etiqueta saiu", ouviu(d, "interrupted") == 1 and not peek(d).els.tag.Visible, ouviu(d, "interrupted"))
	d.G.C.leave(d.me) wait(nil, 3)
	erros("etiqueta")
end

-- ===== Por um Fio =====
do
	local d = novo({ wins = 8 })
	local b = luta(d, bicho)
	b.enemy.maxHp, b.enemy.hp = 90000, 90000
	local p = b.byUser[d.me.UserId]
	p.hp = math.floor(p.maxHp * 0.32) p.shield = 0
	d.press("Attack")
	local viu = wait(function() return na(d, "Aperto") ~= nil end, 25)
	check("por um fio: a borda escurece", viu, p.hp / p.maxHp)
	check("por um fio: a barra ganha 50", ouviu(d, "thread") == 1, ouviu(d, "thread"))
	vez(d)
	p.hp = p.maxHp
	d.G.handlers.CombatAction(d.me, { action = "Swap", idx = 2, battleId = b.id }) wait(nil, 1.5)
	check("por um fio: saiu do perigo, a borda some", na(d, "Aperto") == nil)
	d.G.C.leave(d.me) wait(nil, 3)
	erros("por um fio")
end

-- ===== o Supremo guardado de uma luta para a outra =====
do
	local d = novo()
	local b = luta(d, bicho)
	b.enemy.hp = 1
	b.byUser[d.me.UserId].overdrive = 57
	d.press("Attack") wait(function() return b.done end, 15) wait(nil, 4)
	local guardado = d.me.slot.stats.surge
	check("fim da luta: a barra fica no save", guardado >= 57, guardado)
	local c = d.G.C.begin({ d.me }, bicho)
	check("próxima luta: começa de onde parou", c and c.byUser[d.me.UserId].overdrive == guardado, c and c.byUser[d.me.UserId].overdrive)
	d.G.C.leave(d.me) wait(nil, 3)
	erros("guardado")
end

-- ===== chaves desligadas: a luta de antes =====
do
	local d = novo({ surge = 100, wins = 8 })
	local rs = d.G.W.node("ReplicatedStorage", "ReplicatedStorage", nil)
	local F = d.G.W.req(rs.Shared.Configs.Flags)
	F.Defaults.Supreme, F.Defaults.Intents = false, false
	local b = luta(d, bicho)
	b.enemy.maxHp, b.enemy.hp = 90000, 90000
	local p = b.byUser[d.me.UserId]
	check("desligado: a barra não vem do save", p.overdrive == 0, p.overdrive)
	check("desligado: sem etiqueta", b.intent == nil and (peek(d).els.tag == nil or not peek(d).els.tag.Visible))
	check("desligado: a barra diz Overdrive", diz(peek(d).els.od.frame, "Overdrive"), table.concat(textos(peek(d).els.od.frame), "|"))
	p.overdrive = 100
	d.press("Aim") wait(nil, 1)
	d.press("Overdrive") wait(nil, 0.4)
	check("desligado: sem cena nova", na(d, "Supremo") == nil and na(d, "Cine") == nil, sobrou(d))
	vez(d)
	b.enemy.hp = 1 d.press("Attack")
	check("desligado: sem golpe final", not wait(function() return na(d, "Final") ~= nil end, 3))
	wait(function() return b.done end, 15) wait(nil, 4)
	F.Defaults.Supreme, F.Defaults.Intents = true, true
	erros("desligado")
end

-- ===== save antigo e dado estragado =====
do
	local d = novo()
	local S = d.G.Schema
	local function arruma(v)
		local acc = S.newAccount(0)
		acc.slots.s = S.newSlot("s", "x", 0)
		acc.slots.s.stats.surge = v
		S.fillDefaults(acc)
		return acc.slots.s.stats.surge
	end
	check("save antigo (sem o campo) abre com 0", arruma(nil) == 0, arruma(nil))
	check("texto no lugar do número vira 0", arruma("muito") == 0, arruma("muito"))
	check("NaN vira 0", arruma(0 / 0) == 0)
	check("negativo vira 0, demais vira 100", arruma(-5) == 0 and arruma(999) == 100, arruma(999))
	check("quebrado fica inteiro", arruma(41.9) == 41, arruma(41.9))
end

print(("K1 luta: %d ok, %d falhas"):format(ok, #bad))
for _, s in bad do print("FALHOU  " .. s) end
if #bad > 0 then require("@lune/process").exit(1) end
