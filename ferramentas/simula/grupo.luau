--!nocheck
-- Chefes em grupo de 1 a 4: vitória, tempo e quantos terminam de pé. uso: lune run grupo <lutas>
local process = require("@lune/process")
local L = require("./luta")
local T = require("./tipico")
local G = L.new(process.env.SIM or "C:/cardsParry/copia-studio")
math.randomseed(4)
local N = tonumber(process.args[1]) or 100
for _, id in G.Enemies.BossOrder do
	local boss = G.Enemies.Bosses[id]
	for _, mix in { { "medio" }, { "medio", "medio" }, { "medio", "medio", "medio" }, { "medio", "medio", "medio", "medio" }, { "experiente", "iniciante" }, { "iniciante", "iniciante", "iniciante" } } do
		local hab, plan = {}, {}
		for i, pf in mix do hab[i] = L.Perfis[pf] plan[i] = L.Planos.misto end
		local r = T.mede(G, L, N, function()
			local ps = {}
			for i in mix do ps[i] = T.player(G, math.max(boss.needLevel, boss.level + math.random(-1, 1)), boss.element) end
			return ps
		end, { kind = "boss", bossId = id, level = boss.level }, hab, plan, 3000)
		print(("%s %d %-34s vence %3.0f%%  %3.0f s (%3.0f a %3.0f)  %4.1f turnos  faltou %2.0f%%"):format(id, #mix, table.concat(mix, "+"), r.win, if r.win > 0 then r.secsWin else r.secs, r.p10, r.p90, r.turns, r.left))
	end
end
