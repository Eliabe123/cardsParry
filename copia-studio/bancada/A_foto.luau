--!nocheck
-- Fotografa a tela da luta (HUD, submenus, defesa, resultado, aula, cartões) com o servidor inteiro. uso: lune run A_foto <pasta> [cena] [w] [h]
local process = require("@lune/process")
local A = require("./D_apoio")
local out, only = process.args[1], process.args[2]
if only == "-" then only = nil end
local WW, HH = tonumber(process.args[3]) or 667, tonumber(process.args[4]) or 375
local W = A.W
local function wait(fn, secs) return W.run(fn or function() return false end, secs) end
local n, bad = 0, 0
local function foto(d, name)
	n += 1
	A.Tela.layout(d) wait(nil, 0.35) -- quem se encaixa pelo tamanho dos outros precisa de uma volta a mais
	A.save(d, ("%s/%02d_%s.html"):format(out, n, name))
	print("== " .. name)
	for _, e in A.Tela.audit(d) do print("  " .. e) end
	for _, e in A.errors(d) do bad += 1 print("  ERRO " .. e) end
	table.clear(A.K.errors) table.clear(d.warns)
end
local function quer(name) return not only or name:find(only) ~= nil end
local function press(d, a) d.press(a) wait(nil, 0.35) end
local function novo(o)
	o = o or {}
	math.randomseed(o.seed or 4)
	local d = A.new({ players = o.players or { { level = o.level or 8, deck = o.deck or { "brasinha", "zunido", "bolha", "gotinha" }, past = "cacador", tutorialDone = true } }, w = WW, h = HH, touch = WW < 900 })
	for _, p in d.all do p.slot.tutorialDone = true p.slot.firstCaptureDone = true if (o.en or process.env.EN == "1") then p.account.settings.language = "en" end if o.ts or process.env.TS then p.account.settings.textScale = o.ts or tonumber(process.env.TS) end d.G.Data.push(p) end
	wait(nil, 3)
	return d
end
local function luta(d, spec, ps)
	local b = d.G.C.begin(ps or { d.me }, spec)
	assert(b, "não começou")
	wait(function() return d.mod.CombatController.peek().mode == "player" end, 30)
	wait(nil, if spec.kind == "boss" then 12 else 0.6) -- a cena de entrada do Chefe
	return b
end
local function agePor(d, b, ate, limite)
	-- joga sozinho até a condição
	local t = W.clock
	while not ate() and not b.done and W.clock - t < (limite or 200) do
		local pk = d.mod.CombatController.peek()
		if pk.mode == "qte" then d.press("Confirm") elseif pk.mode == "player" and pk.state and not pk.state.you.mainDone then d.press("Attack") end
		wait(ate, 0.8)
	end
end
if quer("luta") then
	local d = novo()
	local b = luta(d, { kind = "mob", species = "pedraio", level = 8, elite = "Shielded" })
	foto(d, "luta_turno1_elite")
	press(d, "Cards") foto(d, "luta_cartas")
	press(d, "Cancel") press(d, "Tactic") foto(d, "luta_tatica")
	press(d, "Cancel") press(d, "Aim") press(d, "Aim") foto(d, "luta_mirou")
	d.press("Attack")
	wait(function() return d.mod.CombatController.peek().mode == "defense" end, 10) wait(nil, 0.5)
	foto(d, "luta_defesa")
	wait(function() return d.mod.CombatController.peek().mode == "player" end, 20)
	b.enemy.hp = 1 b.enemy.shield = 0
	d.press("Attack") wait(function() return b.done end, 6) wait(nil, 5.5)
	foto(d, "luta_vitoria")
end
if quer("cheio") then
	-- baralho cheio: a lista da Tática passa de 6
	local d = novo({ level = 12, deck = { "brasinha", "zunido", "bolha", "gotinha", "pedraio", "pluma" } })
	local b = luta(d, { kind = "boss", bossId = "boss2", level = 9 })
	press(d, "Tactic") foto(d, "cheio_tatica")
	press(d, "Cancel") press(d, "Cards") foto(d, "cheio_cartas")
end
if quer("chefe") then
	local d = novo()
	local b = luta(d, { kind = "boss", bossId = "boss2", level = 9 })
	b.byUser[d.me.UserId].ap = 6 b.byUser[d.me.UserId].overdrive = 100 b.byUser[d.me.UserId].style = 360 b.enemy.status = { element = "Mark", turns = 2, by = d.me.UserId } b.byUser[d.me.UserId].shield = 120
	press(d, "Tactic") foto(d, "chefe_tatica_dominio")
	local btn = d.findBtn("Domínio") if btn then d.click(btn) end
	wait(nil, 0.7) foto(d, "chefe_dominio_abre")
	wait(function() return d.mod.CombatController.peek().mode == "player" and b.turn == 2 end, 40) wait(nil, 0.6)
	b.byUser[d.me.UserId].overdrive = 100 press(d, "Tactic") press(d, "Cancel") foto(d, "chefe_dominio_de_pe")
	b.byUser[d.me.UserId].hp = 1
	d.press("Attack") wait(function() return b.done end, 30) wait(nil, 5.5)
	foto(d, "chefe_derrota")
end
if quer("grupo") then
	local d = novo({ players = { { level = 8, deck = { "brasinha", "zunido", "gotinha" } }, { level = 8, deck = { "gotinha" } }, { level = 7, deck = { "pluma" } }, { level = 9, deck = { "bolha" } } } })
	local b = luta(d, { kind = "boss", bossId = "boss1", level = 5 }, { d.all[1], d.all[2], d.all[3] })
	foto(d, "grupo_turno1")
	d.press("Talk") wait(nil, 0.4) foto(d, "grupo_avisos")
	d.press("Slot1") wait(nil, 0.4)
	d.me.hear("JoinAsk", { battleId = b.id, userId = d.all[4].UserId, name = "Bernardo Silva", level = 9, secs = 12 }) wait(nil, 0.5)
	foto(d, "grupo_pedido")
	b.byUser[d.all[2].UserId].downed = true b.byUser[d.all[2].UserId].hp = 0
	press(d, "Tactic") foto(d, "grupo_levantar")
end
if quer("assiste") then
	local d = novo({ players = { { level = 8 }, { level = 8, deck = { "gotinha" } } } })
	local b = d.G.C.begin({ d.all[2] }, { kind = "boss", bossId = "boss1", level = 5 })
	wait(nil, 14) d.G.C.watch(d.me, b) wait(nil, 14)
	foto(d, "assiste")
end
if quer("aula") then
	local d = novo({ level = 1, deck = { "brasinha" } })
	d.me.slot.firstCaptureDone = false d.me.slot.seals = 2
	local b = luta(d, { kind = "mob", species = "pluma", level = 1, firstStrike = true, tutorial = true })
	wait(nil, 1) foto(d, "aula_ataque")
	d.press("Attack")
	wait(function() return d.mod.CombatController.peek().mode == "defense" end, 10) wait(nil, 0.9)
	foto(d, "aula_defesa")
	-- segundo inimigo: a seta de Cartas, a técnica FORTE e o Break com o Selo
	local peek = d.mod.CombatController.peek
	b.learned = true b.enemy.hp = 1
	wait(function() return b.phase == "player" end, 20) wait(nil, 0.8) d.press("Attack")
	d.Net.on("CombatEnemyPatternSeed", function(x) for _, h in x.hits do W.delay((h.ImpactMs - 70) / 1000, function() d.press("Parry") end) end end)
	wait(function() return b.wave == 2 and b.phase == "player" end, 20) wait(nil, 0.6) d.press("Attack")
	wait(function() return b.phase ~= "player" end, 5) wait(function() return b.phase == "player" and peek().mode == "player" end, 20) wait(nil, 1) foto(d, "aula_seta_cartas")
	press(d, "Cards") foto(d, "aula_tecnica_forte")
	press(d, "Cancel") b.enemy.posture = 1 d.press("Attack")
	wait(function() return peek().state.turn == b.turn and b.enemy.broken and peek().mode == "player" and not peek().state.you.mainDone end, 20) wait(nil, 1) foto(d, "aula_quebrou")
end
print("fotos: " .. n .. ", erros: " .. bad)
