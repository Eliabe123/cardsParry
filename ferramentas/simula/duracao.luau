--!nocheck
-- Quanto dura a luta comum e a de Chefe para um jogador típico de cada nível (tempo, turnos, luta apertada, Break).
-- uso: lune run duracao [lutas por conta]
local process = require("@lune/process")
local L = require("./luta")
local T = require("./tipico")
local G = L.new(process.env.SIM or "C:/cardsParry/copia-studio")
math.randomseed(11)
local N = tonumber(process.args[1]) or 200
local ZONAS = { [1] = { "gotinha", "maresia", "pluma" }, [3] = { "brasinha", "fagulha", "zunido", "pedraio" }, [5] = { "cascalho", "raiz", "geodo" }, [8] = { "cascalho", "raiz", "geodo", "brasinha" }, [12] = { "cascalho", "raiz", "geodo", "zunido" }, [16] = { "cascalho", "raiz", "geodo" }, [20] = { "cascalho", "raiz", "geodo" } }
print("CRIATURA COMUM (1 nível abaixo, como o mapa faz)")
for _, lv in { 1, 3, 5, 8, 12, 16, 20 } do
	for _, pf in { "iniciante", "medio", "experiente" } do
		local sps = ZONAS[lv]
		local r = T.mede(G, L, N, function() return { T.player(G, lv, G.Cards.Species[sps[1]].element) } end,
			function() return { kind = "mob", species = sps[math.random(1, #sps)], level = math.max(1, lv - 1), firstStrike = math.random() < 0.5 } end,
			L.Perfis[pf], L.Planos.misto)
		print(("  nv %2d %-10s vence %3d%%  %4.1f turnos  %3.0f s (de %2.0f a %3.0f)  por pouco %2d%%  Break %3d%%"):format(lv, pf, r.win, r.turns, r.secs, r.p10, r.p90, r.low, r.brk))
	end
end
print("CHEFES")
for _, id in G.Enemies.BossOrder do
	local b = G.Enemies.Bosses[id]
	for _, pf in { "iniciante", "medio", "experiente" } do
		local r = T.mede(G, L, N, function() return { T.player(G, b.level, b.element) } end, { kind = "boss", bossId = id, level = b.level }, L.Perfis[pf], L.Planos.misto)
		print(("  %-6s %-10s vence %3d%%  %4.1f turnos  %3.0f s (de %3.0f a %3.0f)  por pouco %2d%%"):format(id, pf, r.win, r.turnsWin, r.secsWin, r.p10, r.p90, r.low))
	end
end
