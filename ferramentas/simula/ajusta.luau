--!nocheck
-- Para um Chefe: em cada vida testada, procura o dano por golpe que dá a vitória pedida e mostra todos os perfis.
-- uso: lune run ajusta <lutas> <boss> <perfil da meta> <vitória %> <vida1,vida2,...>
local process = require("@lune/process")
local L = require("./luta")
local T = require("./tipico")
local G = L.new(process.env.SIM or "C:/cardsParry/copia-studio")
require("./proposta")(G)
math.randomseed(5)
local N, id, alvo, meta = tonumber(process.args[1]), process.args[2], process.args[3], tonumber(process.args[4])
local boss = G.Enemies.Bosses[id]
local tier = G.B.Enemies[boss.tier]
local function med(pf, n)
	return T.mede(G, L, n, function() return { T.player(G, math.max(boss.needLevel, boss.level + math.random(-1, 1)), boss.element) } end, { kind = "boss", bossId = id, level = boss.level }, L.Perfis[pf], L.Planos.misto)
end
for hp in process.args[5]:gmatch("%d+") do
	tier.HP = tonumber(hp)
	local lo, hi = 5, 260
	for _ = 1, 8 do
		tier.HitDamage = (lo + hi) / 2
		if med(alvo, N).win > meta then lo = tier.HitDamage else hi = tier.HitDamage end
	end
	tier.HitDamage = math.floor((lo + hi) / 2 + 0.5)
	local line = ("%s vida %d golpe %d:"):format(id, tier.HP, tier.HitDamage)
	for _, pf in L.Ordem do local r = med(pf, N) line ..= ("\n    %-10s %3.0f%%  %3.0f s (%3.0f a %3.0f)  %4.1f turnos  por pouco %3.0f%%  faltou %3.0f%%"):format(pf, r.win, if r.win > 0 then r.secsWin else r.secs, r.p10, r.p90, r.turns, r.low, r.left) end
	print(line)
end
