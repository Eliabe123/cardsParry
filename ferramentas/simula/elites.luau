--!nocheck
-- As 6 Elites: quanto cada uma pesa. uso: lune run elites <lutas> [vida da Elite] [golpe da Elite]
-- PLANO=misto no ambiente faz o novato usar tudo; sem isso ele só aperta Atacar
local process = require("@lune/process")
local L = require("./luta")
local T = require("./tipico")
local G = L.new(process.env.SIM or "C:/cardsParry/copia-studio")
math.randomseed(9)
local N = tonumber(process.args[1]) or 300
G.B.Elite.HP, G.B.Elite.Hit = tonumber(process.args[2]) or G.B.Elite.HP, tonumber(process.args[3]) or G.B.Elite.Hit
print(("Elite: vida x%.2f golpe x%.2f"):format(G.B.Elite.HP, G.B.Elite.Hit))
local map = G.Cards.mapCreatures()
for _, lv in { 3, 9, 15 } do
	for _, el in { "nenhuma", "Armored", "Swift", "Thirsty", "Reflective", "Furious", "Treacherous" } do
		local out = ("nível %2d %-11s"):format(lv, el)
		for _, pf in L.Ordem do
			local cur
			local r = T.mede(G, L, N, function() cur = map[math.random(1, #map)] return { T.player(G, lv, cur.element) } end,
				function() return { kind = "mob", species = cur.id, level = math.max(1, lv - 1), elite = if el ~= "nenhuma" then el else nil } end, L.Perfis[pf], if pf == "novato" and process.env.PLANO == nil then L.Planos.basico else L.Planos[process.env.PLANO or "misto"])
			out ..= (" | %s %3.0f%% %3.0f s pouco %2.0f%%"):format(pf:sub(1, 3), r.win, r.secsWin, r.low)
		end
		print(out)
	end
end
