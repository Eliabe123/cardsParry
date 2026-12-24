--!nocheck
-- "A memória se rasga": depois de certa rodada, Chefe e jogador batem mais forte. Mede vitória e tempo por perfil e por jeito de jogar.
-- uso: SIM=C:/cardsParry/.lab lune run brasa <lutas> "rodada,passo" "..."
local process = require("@lune/process")
local L = require("./luta")
local T = require("./tipico")
local G = L.new(process.env.SIM or "C:/cardsParry/copia-studio")
local N = tonumber(process.args[1]) or 150
local dodge = table.clone(L.Perfis.medio) dodge.style = "dodge"
for i = 2, #process.args do
	local v = string.split(process.args[i], ",")
	G.B.Combat.HeatFrom, G.B.Combat.HeatStep = tonumber(v[1]), tonumber(v[2])
	print(("a partir da rodada %d, +%.0f%% por rodada"):format(G.B.Combat.HeatFrom, G.B.Combat.HeatStep * 100))
	math.randomseed(13)
	for _, id in G.Enemies.BossOrder do
		local b = G.Enemies.Bosses[id]
		local line = "  " .. id
		local function one(nome, hab, plano)
			local r = T.mede(G, L, N, function() return { T.player(G, b.level, b.element) } end, { kind = "boss", bossId = id, level = b.level }, hab, plano)
			line ..= (" | %s %3.0f%% %3.0f s (até %3.0f) %2.0f t"):format(nome, r.win, if r.win > 0 then r.secsWin else r.secs, r.p90, if r.win > 0 then r.turnsWin else r.turns)
		end
		one("ini", L.Perfis.iniciante, L.Planos.misto)
		one("med", L.Perfis.medio, L.Planos.misto)
		one("exp", L.Perfis.experiente, L.Planos.misto)
		one("médio só esquiva", dodge, L.Planos.completo)
		one("médio completo", L.Perfis.medio, L.Planos.completo)
		print(line)
	end
end
