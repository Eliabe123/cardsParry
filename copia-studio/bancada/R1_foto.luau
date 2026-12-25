--!nocheck
-- Fotos dos estados difíceis da luta: escudo com muitas etiquetas, golpe especial, QTE, caído, grupo de 4, resultado cheio.
-- uso: FOTO=R1_foto bash A_foto.sh <pasta> [cena] [w] [h]; EN=1 em inglês, TS=1.3 letra maior
local process = require("@lune/process")
local A = require("./D_apoio")
local out, only = process.args[1], process.args[2]
if only == "-" then only = nil end
local WW, HH = tonumber(process.args[3]) or 667, tonumber(process.args[4]) or 375
local EN, TS = process.env.EN == "1", tonumber(process.env.TS or "1")
local W = A.W
local function wait(fn, secs) return W.run(fn or function() return false end, secs) end
local n, bad = 0, 0
local function foto(d, name)
	n += 1
	A.Tela.layout(d) wait(nil, 0.35)
	A.save(d, ("%s/%02d_%s.html"):format(out, n, name))
	print("== " .. name)
	for _, e in A.Tela.audit(d) do print("  " .. e) end
	for _, e in A.errors(d) do bad += 1 print("  ERRO " .. e) end
	table.clear(A.K.errors) table.clear(d.warns)
end
local function quer(name) return not only or name:find(only) ~= nil end
local function peek(d) return d.mod.CombatController.peek() end
local function press(d, a) d.press(a) wait(nil, 0.35) end
local NOMES = { "Lia", "MariaClara2015", "Bernardo Silva", "xX_Dragao_Xx" }
local function novo(ps, seed)
	math.randomseed(seed or 4)
	local players = {}
	for i, p in ps or { {} } do players[i] = { level = p.level or 8, deck = p.deck or { "brasinha", "zunido", "bolha", "gotinha" }, past = "cacador", tutorialDone = true, focus = p.focus, sync = p.sync } end
	local d = A.new({ players = players, w = WW, h = HH, touch = WW < 900 })
	for i, p in d.all do p.DisplayName = NOMES[i] p.slot.tutorialDone = true p.slot.firstCaptureDone = true if EN then p.account.settings.language = "en" end p.account.settings.textScale = TS d.G.Data.push(p) end
	wait(nil, 3)
	return d
end
local function luta(d, spec, ps)
	local b = d.G.C.begin(ps or d.all, spec)
	assert(b, "não começou")
	wait(function() return peek(d).mode == "player" end, 30)
	wait(nil, if spec.kind == "boss" then 12 else 0.6)
	return b
end
local at = A.X.K and nil
if quer("escudo") then
	local d = novo() d.me.slot.stats.streak = 12
	local b = luta(d, { kind = "mob", species = "ventania", level = 8, elite = "Armored" })
	local p = b.byUser[d.me.UserId] p.ap, p.boon, p.shield = 9, 2, 88
	p.deck[p.vi].instinct = true p.grit = 5 b.domain = { element = "Earth", turns = 2 }
	press(d, "Aim") press(d, "Aim") foto(d, "escudo_etiquetas")
	press(d, "Tactic") foto(d, "escudo_tatica")
	d.G.C.leave(d.me)
end
if quer("especial") then
	local d = novo({ { deck = { "zunido", "tocaia", "bolha" } } })
	local b = luta(d, { kind = "boss", bossId = "boss2", level = 9 })
	b.byUser[d.me.UserId].trapIdx = 2
	b.enemy.def.phases[1].combos, b.enemy.def.phases[1].first = { 6 }, nil
	press(d, "Attack")
	wait(function() return peek(d).mode == "defense" end, 10) wait(nil, 0.95)
	foto(d, "especial_com_armadilha")
	b.enemy.def.phases[1].combos = { 1, 4, 5 }
	wait(function() return b.phase == "player" end, 20)
	b.byUser[d.me.UserId].ap = 6
	press(d, "Cards") press(d, "Slot1") wait(nil, 0.4) foto(d, "especial_qte")
	d.G.C.leave(d.me)
end
if quer("quarteto") then
	local d = novo({ {}, { deck = { "gotinha" } }, { deck = { "pluma" } }, { deck = { "bolha" } } })
	local b = luta(d, { kind = "boss", bossId = "boss3", level = 14 })
	foto(d, "quarteto_turno")
	local o = b.byUser[d.all[3].UserId]
	o.hp = 1 for i = 2, 4 do d.G.handlers.CombatAction(d.all[i], { action = "Wait", battleId = b.id }) end
	b.byUser[d.me.UserId].hp = 9999 b.byUser[d.me.UserId].maxHp = 9999
	press(d, "Attack")
	wait(function() return b.turn == 2 end, 30) wait(nil, 0.6)
	foto(d, "quarteto_amigo_caiu")
	press(d, "Tactic") foto(d, "quarteto_levantar")
	press(d, "Cancel")
	d.G.handlers.CombatAction(d.all[2], { action = "Domain", battleId = b.id }) b.byUser[d.all[2].UserId].ap = 9
	press(d, "Attack")
	for _, i in { 2, 4 } do d.G.handlers.CombatAction(d.all[i], { action = "Wait", battleId = b.id }) end
	b.byUser[d.me.UserId].hp = 1
	wait(function() return b.turn == 3 end, 30) wait(nil, 1.0)
	foto(d, "quarteto_eu_cai")
	wait(nil, 2.4) foto(d, "quarteto_eu_cai_depois")
end
if quer("final") then
	local d = novo({ { level = 5 } }, 9)
	local r = {
		{ "muito", { win = true, result = "Victory", boss = true, bossId = "boss2", species = "tocaia", rank = "SS", rewards = { eligible = true, xp = 1240, gold = 1480, seals = 4, rank = "SS", levelUps = 2, level = 10, drop = "tocaia", rare = { kind = "relic", id = d.G.Gear.RelicOrder[1] }, materials = { element = "Earth", n = 6 }, learned = d.G.Gear.RelicOrder[2], pouchSafe = true, oilLeft = 0 } } },
		{ "dia", { win = true, result = "Victory", boss = true, daily = true, bossId = "boss1", species = "forjao", rank = "A", rewards = { eligible = true, xp = 90, gold = 25, seals = 0, rank = "A", levelUps = 1, level = 10, materials = { element = "Fire", n = 1 }, learned = d.G.Gear.RelicOrder[2], prize = { gold = 300, seals = 3 }, oilLeft = 2 } } },
		{ "perdeu", { win = false, result = "Defeat", boss = true, bossId = "boss3", species = "ventania", rank = "D", retry = true, why = { { k = "weak", a = "Earth", b = "Wind", c = "Fire" } }, rewards = { grit = 3, pouchRisk = 27, streakLost = 14 } } },
		{ "pouco", { win = true, result = "Victory", species = "gotinha", rank = "D", rewards = { eligible = false, xp = 0, gold = 0, rank = "D" } } },
	}
	local Result = d.req(d.top.Lib.ResultPanel)
	for _, x in r do
		local g = A.K.inst("ScreenGui") g.Name = "Final" g.Parent = d.pg
		d.UI.scaleToFit(g, 820, 400)
		Result.show(g, x[2], { state = { enemy = { hp = 30, maxHp = 100 } }, slot = d.me.slot, retry = if x[2].retry then function() end else nil, close = function() end })
		wait(nil, 4) foto(d, "final_" .. x[1]) g:Destroy()
	end
end
print("fotos: " .. n .. ", erros: " .. bad)
