--!nocheck
-- Criaturas comuns: tempo, vitória, "por pouco" e quantas quebram antes de cair (sem isso ninguém captura bem).
-- uso: lune run bichos <lutas> <vida> <golpe> [postura]
local process = require("@lune/process")
local L = require("./luta")
local T = require("./tipico")
local G = L.new(process.env.SIM or "C:/cardsParry/copia-studio")
math.randomseed(9)
local N = tonumber(process.args[1]) or 300
local M = G.B.Enemies.CommonMob
M.HP, M.HitDamage, M.Posture = tonumber(process.args[2]) or M.HP, tonumber(process.args[3]) or M.HitDamage, tonumber(process.args[4]) or M.Posture
local map = G.Cards.mapCreatures()
print(("vida %d golpe %d postura %d"):format(M.HP, M.HitDamage, M.Posture))
for _, lv in { 1, 3, 6, 12, 18 } do
	local out = ("nível %2d "):format(lv)
	for _, pf in L.Ordem do
		local cur
		local r = T.mede(G, L, N, function() cur = map[math.random(1, #map)] return { if lv == 1 then G.player({ level = 1 }) else T.player(G, lv, cur.element) } end,
			function() return { kind = "mob", species = cur.id, level = math.max(1, lv - math.random(0, 1)), firstStrike = math.random() < 0.5 } end, L.Perfis[pf], if pf == "novato" then L.Planos.basico else L.Planos.misto)
		out ..= (" | %s %3.0f%% %3.0f s %3.1f t quebra %3.0f%% pouco %2.0f%%"):format(pf:sub(1, 3), r.win, r.secsWin, r.turns, r.brk, r.low)
	end
	print(out)
end
