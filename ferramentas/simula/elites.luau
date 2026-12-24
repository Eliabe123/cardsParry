--!nocheck
-- As 6 Elites: quanto cada uma pesa. uso: lune run elites <lutas> <vida> <golpe> <postura>
local process = require("@lune/process")
local L = require("./luta")
local T = require("./tipico")
local G = L.new(process.env.SIM or "C:/cardsParry/copia-studio")
math.randomseed(9)
local N = tonumber(process.args[1]) or 300
local M = G.B.Enemies.CommonMob
M.HP, M.HitDamage, M.Posture = tonumber(process.args[2]) or M.HP, tonumber(process.args[3]) or M.HitDamage, tonumber(process.args[4]) or M.Posture
local map = G.Cards.mapCreatures()
for _, lv in { 3, 9 } do
	for _, el in { "nenhuma", "Armored", "Swift", "Thirsty", "Reflective", "Furious", "Treacherous" } do
		local out = ("nível %d %-11s"):format(lv, el)
		for _, pf in L.Ordem do
			local cur
			local r = T.mede(G, L, N, function() cur = map[math.random(1, #map)] return { T.player(G, lv, cur.element) } end,
				function() return { kind = "mob", species = cur.id, level = lv, elite = if el ~= "nenhuma" then el else nil } end, L.Perfis[pf], if pf == "novato" then L.Planos.basico else L.Planos.misto)
			out ..= (" | %s %3.0f%% %3.0f s quebra %3.0f%% pouco %2.0f%%"):format(pf:sub(1, 3), r.win, r.secsWin, r.brk, r.low)
		end
		print(out)
	end
end
