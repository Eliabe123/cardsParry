--!nocheck
-- Sequência de vitórias no mapa: muita gente lutando em fila, com a sequência subindo e zerando de verdade.
-- uso: SIM=C:/cardsParry/.lab lune run sequencia <lutas por conta> "golpe por vitória,máximo" "..."
local process = require("@lune/process")
local L = require("./luta")
local T = require("./tipico")
local G = L.new(process.env.SIM or "C:/cardsParry/copia-studio")
local N = tonumber(process.args[1]) or 300
local ZONAS = { [3] = { "brasinha", "fagulha", "zunido", "pedraio" }, [5] = { "cascalho", "raiz", "geodo" }, [8] = { "cascalho", "raiz", "geodo", "brasinha" }, [12] = { "cascalho", "raiz", "geodo", "zunido" }, [16] = { "cascalho", "raiz", "geodo" }, [20] = { "cascalho", "raiz", "geodo" } }
for i = 2, #process.args do
	local v = string.split(process.args[i], ",")
	G.B.Streak.Hit, G.B.Streak.Max = tonumber(v[1]), tonumber(v[2])
	print(("golpe +%.0f%% por vitória, até %d"):format(G.B.Streak.Hit * 100, G.B.Streak.Max))
	math.randomseed(17)
	for _, pf in L.Ordem do
		local a, b, c, d = "", "", "", ""
		for _, lv in { 3, 5, 8, 12, 16, 20 } do
			local s, wins, low, secs, sum = 0, 0, 0, 0, 0
			for _ = 1, N do
				local sp = ZONAS[lv][math.random(1, #ZONAS[lv])]
				local p = T.player(G, lv, G.Cards.Species[sp].element)
				p.slot.stats.streak = s
				sum += s
				local r = G.fight({ p }, { kind = "mob", species = sp, level = math.max(1, lv - 1), firstStrike = math.random() < 0.5, elite = if math.random() < 1 / 8 then G.Enemies.EliteOrder[math.random(1, 6)] else nil }, { L.Perfis[pf] }, { L.Planos.misto })
				secs += r.secs
				if r.win then wins += 1 s = math.min(G.B.Streak.Max, s + 1) if r.minFrac < 0.35 then low += 1 end else s = 0 end
			end
			a ..= ("%5d"):format(secs / N + 0.5) b ..= ("%5d"):format(wins / N * 100 + 0.5) c ..= ("%5d"):format(low / math.max(1, wins) * 100 + 0.5) d ..= ("%5.1f"):format(sum / N)
		end
		print(("  %-10s segundos%s | vence%s | por pouco%s | sequência média%s"):format(pf, a, b, c, d))
	end
end
print("  (colunas: nível 3, 5, 8, 12, 16, 20)")
