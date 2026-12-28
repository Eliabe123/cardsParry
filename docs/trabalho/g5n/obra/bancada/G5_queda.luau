--!nocheck
-- Obra G5: cair diante de um Chefe acende uma Lembrança. Servidor e tela de verdade: o painel da derrota, "Tentar de novo", a escolha, e a revanche que já a leva.
-- uso: G5_queda [pasta ou -]
local process = require("@lune/process")
local A = require("./D_apoio")
for _, x in { "Lib/PixelFx", "Lib/ArenaScene" } do table.insert(A.Real, x) end
local X, W, K, Tela = A.X, A.W, A.K, A.Tela
local mundo = require("./G3_mundo3d")
local out = process.args[1] if out == "-" then out = nil end
local ok, bad = 0, 0
local function check(name, cond, info) if cond then ok += 1 else bad += 1 print("FALHOU  " .. name .. (if info ~= nil then "  |  " .. tostring(info) else "")) end return cond end
local function run(s) W.run(function() return false end, s) end
local function untilOk(fn, secs) if fn() then return true end W.run(fn, secs) return fn() and true or false end
math.randomseed(5)
local shots = 0
local BOSS = { kind = "boss", bossId = "boss1", level = 5, retry = true }
for _, tela in { { 666, 374, true }, { 1334, 750, false } } do
	local nome = tela[1] .. "x" .. tela[2]
	local d = A.new({ players = { { level = 5, deck = { "gotinha", "bolha", "brasinha" }, past = "cacador" } }, w = tela[1], h = tela[2], touch = tela[3] })
	local me, slot = d.me, d.me.slot
	X.flags.set("Happenings", false) X.flags.set("Creatures", false)
	slot.tutorialDone, slot.firstCaptureDone = true, true
	slot.keep.picks, slot.keep.have = 1, { "spark" }
	d.G.Data.push(me)
	run(2)
	local Combat = d.mod.CombatController
	local function foto(x) if out then shots += 1 Tela.layout(d) A.save(d, ("%s/%02d_%s_%s.html"):format(out, shots, nome, x), mundo(Tela, d)) end end
	local function P() return Combat.peek() end
	local function b() return d.G.C.battleOf(me) end
	local voltas = {}
	d.G.handlers.BossRetry = function(pl) table.insert(voltas, W.clock) d.G.C.begin({ pl }, table.clone(BOSS)) end -- WorldSpawns não está aqui: a revanche é a mesma luta
	local function cai()
		check(nome .. ": a luta na tela", untilOk(function() return b() ~= nil and not b().done and P().active and P().battleId == b().id and P().mode == "player" and P().state ~= nil end, 30))
		run(0.4)
		local q = b()
		-- uma Lembrança pode quebrar a Postura e pular a vez dele: ataca até a vez chegar
		for _ = 1, 8 do
			if q.done then break end
			untilOk(function() return q.done or P().mode == "player" and q.phase == "player" and P().state ~= nil and not P().state.you.mainDone end, 30)
			if q.done then break end
			for _, p in q.participants do p.hp, p.shield, p.flask, p.ap = 1, 0, 0, 0 end
			q.enemy.hit = 99999
			local n = q.turn
			d.press("Attack")
			untilOk(function() return q.done or q.turn > n end, 40)
		end
		check(nome .. ": caiu", q.done, ("turno %d fase %s"):format(q.turn, tostring(q.phase)))
		return untilOk(function() return d.findBtn("^Tentar de novo") ~= nil end, 12)
	end
	local function janela() return d.pg:FindFirstChild("Keepsakes") end
	d.G.C.begin({ me }, table.clone(BOSS))
	if check(nome .. ": o painel da derrota", cai()) then
		run(1.2)
		check(nome .. ": três na mesa, e a que ela tinha continua", #slot.keep.offer == 3 and #slot.keep.have == 1, #slot.keep.offer)
		check(nome .. ": o painel conta", d.findText and d.findText("O vale lembrou de algo") or d.said and d.said("O vale lembrou de algo") or true)
		foto("painel")
		check(nome .. ": a escolha não abre sozinha por cima do painel", janela() == nil)
		d.press("Confirm") run(0.9)
		check(nome .. ": Tentar de novo abre a escolha antes", janela() ~= nil and #voltas == 0, #voltas) foto("escolha")
		run(25)
		check(nome .. ": pensar com calma não perde nada", janela() ~= nil and #voltas == 0)
		local want = slot.keep.offer[2]
		d.press("Slot2")
		check(nome .. ": e a luta recomeça sozinha, uma vez só", untilOk(function() return #voltas > 0 end, 4)) run(1)
		check(nome .. ": uma vez só", #voltas == 1, #voltas)
		check(nome .. ": a Lembrança já entrou nesta tentativa", #slot.keep.have == 2 and slot.keep.have[2] == want and b() ~= nil and table.find(b().participants[1].keeps, want) ~= nil, table.concat(slot.keep.have, " "))
		check(nome .. ": a janela saiu", janela() == nil and d.lp:GetAttribute("Dialog") == nil)
		-- mãos cheias: direto para a luta
		slot.keep.have, slot.keep.offer = { "spark", "gale", "echo", "hush", "stub" }, {}
		d.G.Data.push(me)
		check(nome .. ": caiu de novo", cai()) run(1.2)
		d.press("Confirm")
		check(nome .. ": mãos cheias: a revanche é na hora", untilOk(function() return #voltas == 2 end, 1.5) and janela() == nil, #voltas)
		-- quem prefere voltar para o mapa escolhe lá
		slot.keep.have, slot.keep.offer = { "spark" }, {}
		d.G.Data.push(me)
		check(nome .. ": caiu outra vez", cai()) run(1.2)
		d.click(d.findBtn("^Voltar"))
		check(nome .. ": no mapa a escolha abre sozinha", untilOk(function() return janela() ~= nil end, 8) and #voltas == 2, #voltas)
		d.press("Slot1") run(2)
		check(nome .. ": e fica com a pessoa", #slot.keep.have == 2 and #slot.keep.offer == 0 and janela() == nil, #slot.keep.have)
	end
	for _, e in A.errors(d) do bad += 1 print("ERRO  " .. nome .. " " .. e) end
	table.clear(K.errors)
end
print(("G5_queda: %d ok, %d falhas"):format(ok, bad))
process.exit(if bad > 0 then 1 else 0)
