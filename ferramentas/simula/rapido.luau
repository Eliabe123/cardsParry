--!nocheck
-- Primeira conferência: o simulador roda? Bate com o que foi medido no Studio?
local L = require("./luta")
local G = L.new(require("@lune/process").env.SIM or "C:/cardsParry/copia-studio")
math.randomseed(7)
local t0 = os.clock()
local N = 200
for _, bossId in { "comum", "boss1", "boss2", "boss3" } do
	for _, pf in L.Ordem do
		local win, turns, secs, low = 0, 0, 0, 0
		local lv = if bossId == "comum" then 1 else G.Enemies.Bosses[bossId].level
		for i = 1, N do
			local p = G.player({ level = lv })
			local spec = if bossId == "comum" then { kind = "mob", species = "brasinha", level = 1 } else { kind = "boss", bossId = bossId, level = lv }
			local r = G.fight({ p }, spec, L.Perfis[pf], L.Planos.esperto)
			if r.win then win += 1 if r.minFrac < 0.25 then low += 1 end end
			turns += r.turns secs += r.secs
		end
		print(("%-6s %-10s vitórias %3d%%  turnos %4.1f  tempo %4.0f s  por pouco %3d%%"):format(bossId, pf, win / N * 100, turns / N, secs / N, low / N * 100))
	end
end
print(("%.1f s de máquina; avisos %d %s"):format(os.clock() - t0, L and require("./mundo").warnings or 0, tostring(require("./mundo").lastWarning)))
