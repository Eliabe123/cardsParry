--!nocheck
-- Em que Estilo cada perfil termina a luta (só vitórias). uso: lune run estilo <lutas>
local process = require("@lune/process")
local L = require("./luta")
local T = require("./tipico")
local G = L.new(process.env.SIM or "C:/cardsParry/copia-studio")
math.randomseed(5)
local N = tonumber(process.args[1]) or 200
local map = G.Cards.mapCreatures()
local RANKS = G.B.Style.Ranks
for _, foe in { "comum", "boss1", "boss2", "boss3" } do
	for _, pf in L.Ordem do
		local n, c = 0, {}
		for _ = 1, N do
			local spec, p
			if foe == "comum" then
				local sp = map[math.random(1, #map)]
				spec = { kind = "mob", species = sp.id, level = 4 } p = T.player(G, 5, sp.element)
			else
				local boss = G.Enemies.Bosses[foe]
				spec = { kind = "boss", bossId = foe, level = boss.level } p = T.player(G, boss.level, boss.element)
			end
			local r = G.fight({ p }, spec, L.Perfis[pf], if pf == "novato" then L.Planos.basico else L.Planos.misto)
			if r.win then n += 1 local k = r.rewards and r.rewards.rank or "?" c[k] = (c[k] or 0) + 1 end
		end
		local s = ("%-6s %-10s %3d vitórias "):format(foe, pf, n)
		for _, k in RANKS do s ..= ("  %s %3.0f%%"):format(k, (c[k] or 0) / math.max(1, n) * 100) end
		print(s)
	end
end
