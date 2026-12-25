--!nocheck
-- Memória do Dia: cada regra contra cada Chefe, por perfil. diario <lutas> <nível de quem joga> [regra campo valor ...] (só essa regra, com os números trocados)
local process = require("@lune/process")
local L = require("./luta")
local T = require("./tipico")
local G = L.new(process.env.SIM or "C:/cardsParry/copia-studio")
local Rules = G.W.req(G.W.node("ReplicatedStorage", "ReplicatedStorage", nil).Shared.Logic.DailyRules)
math.randomseed(19)
local N, LV = tonumber(process.args[1] or "40"), tonumber(process.args[2] or "10")
local list = { { id = "(sem regra)" } }
for _, r in Rules.Rules do table.insert(list, r) end
local only = process.args[3]
if only then
	list = {}
	for _, r in Rules.Rules do if r.id == only then table.insert(list, r) for i = 4, #process.args, 2 do (r :: any)[process.args[i]] = tonumber(process.args[i + 1]) end end end
end
print(("%-12s %-10s %s"):format("regra", "perfil", "Chefe 1            Chefe 2            Chefe 3     (vitórias, segundos)"))
for _, r in list do
	for _, pf in { "iniciante", "medio", "experiente" } do
		local line = {}
		for _, boss in G.Enemies.BossOrder do
			local win, secs = 0, 0
			for i = 1, N do
				local p = T.player(G, LV, G.Enemies.Bosses[boss].element) -- com o equipamento que uma pessoa desse nível costuma ter
				local x = G.fight({ p }, { kind = "boss", bossId = boss, level = 10, daily = true, rule = if r.name then r else nil, comboSeed = 100 + i }, L.Perfis[pf], L.Planos.esperto)
				if x.win then win += 1 end
				secs += x.secs
			end
			table.insert(line, ("%3d%% %4.0f s"):format(win / N * 100, secs / N))
		end
		print(("%-12s %-10s %s"):format(r.id, pf, table.concat(line, "        ")))
	end
end
