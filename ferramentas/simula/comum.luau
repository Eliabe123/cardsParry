--!nocheck
-- Procura os números da criatura comum: mede tempo, vitória e aperto para cada proposta.
-- uso: SIM=C:/cardsParry/.lab lune run comum <lutas> "vida,golpe,cresceVida,cresceGolpe" "..."
local process = require("@lune/process")
local L = require("./luta")
local T = require("./tipico")
local G = L.new(process.env.SIM or "C:/cardsParry/copia-studio")
local N = tonumber(process.args[1]) or 200
local ZONAS = { [1] = { "gotinha", "maresia", "pluma" }, [3] = { "brasinha", "fagulha", "zunido", "pedraio" }, [5] = { "cascalho", "raiz", "geodo" }, [8] = { "cascalho", "raiz", "geodo", "brasinha" }, [12] = { "cascalho", "raiz", "geodo", "zunido" }, [16] = { "cascalho", "raiz", "geodo" }, [20] = { "cascalho", "raiz", "geodo" } }
local M = G.B.Enemies.CommonMob
for i = 2, #process.args do
	local v = string.split(process.args[i], ",")
	M.HP, M.HitDamage, M.GrowHP, M.GrowHit = tonumber(v[1]), tonumber(v[2]), tonumber(v[3]), tonumber(v[4])
	print(("vida %d golpe %d, por nível: vida +%.1f%% golpe +%.1f%%"):format(M.HP, M.HitDamage, M.GrowHP * 100, M.GrowHit * 100))
	math.randomseed(11)
	for _, pf in L.Ordem do
		local a, b, c, d = "", "", "", ""
		for _, lv in { 1, 3, 5, 8, 12, 16, 20 } do
			local sps = ZONAS[lv]
			local r = T.mede(G, L, N, function() return { T.player(G, lv, G.Cards.Species[sps[1]].element) } end,
				function() return { kind = "mob", species = sps[math.random(1, #sps)], level = math.max(1, lv - 1), firstStrike = math.random() < 0.5 } end,
				L.Perfis[pf], L.Planos.misto)
			a ..= ("%5d"):format(r.secs + 0.5) b ..= ("%5d"):format(r.win + 0.5) c ..= ("%5d"):format(r.low + 0.5) d ..= ("%5d"):format(r.brk + 0.5)
		end
		print(("  %-10s segundos%s | vence%s | por pouco%s | Break%s"):format(pf, a, b, c, d))
	end
end
print("  (colunas: nível 1, 3, 5, 8, 12, 16, 20)")
