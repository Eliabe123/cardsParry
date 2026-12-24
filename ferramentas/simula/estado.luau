--!nocheck
-- Estado do equilíbrio: cada perfil contra criatura comum e contra os 3 Chefes, com jogadores típicos.
local process = require("@lune/process")
local L = require("./luta")
local T = require("./tipico")
local G = L.new(require("@lune/process").env.SIM or "C:/cardsParry/copia-studio")
math.randomseed(11)
local N = tonumber(process.args[1]) or 400
local plano = L.Planos[process.args[2] or "esperto"]
print(("Lutas por linha: %d. Plano: %s"):format(N, process.args[2] or "esperto"))
print("inimigo   perfil       vence  turnos  tempo(vitória)  p10-p90      por pouco  vida que faltou")
local rows = { { "comum n2", 2, "mob" }, { "comum n5", 5, "mob" }, { "boss1", 5 }, { "boss2", 9 }, { "boss3", 14 } }
for _, row in rows do
	for _, pf in L.Ordem do
		local boss = G.Enemies.Bosses[row[1]]
		local hab = L.Perfis[pf]
		local map = G.Cards.mapCreatures()
		local cur
		local r = T.mede(G, L, N, function()
			cur = if boss then nil else map[math.random(1, #map)]
			local lv = if boss then math.max(boss.needLevel, row[2] + math.random(-1, 1)) else row[2]
			return { T.player(G, lv, if boss then boss.element else cur.element) }
		end, function() return if boss then { kind = "boss", bossId = row[1], level = boss.level } else { kind = "mob", species = cur.id, level = math.max(1, row[2] + math.random(-1, 0)) } end, hab, plano)
		print(("%-9s %-11s %4.0f%%  %5.1f   %4.0f s         %3.0f-%3.0f s     %3.0f%%       %3.0f%%"):format(row[1], pf, r.win, r.turns, r.secsWin, r.p10, r.p90, r.low, r.left))
	end
end
