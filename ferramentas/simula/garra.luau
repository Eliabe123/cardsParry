--!nocheck
-- Quanto a Garra (ajuda por derrota contra o mesmo Chefe) muda a chance de vencer. Mede cada Chefe no nível em que a pessoa chega, com 0 a 10 derrotas,
-- e soma quantas tentativas ela precisa em média.
-- uso: lune run garra <lutas por ponto> <perfil> [chave=valor de BalanceConfig.Combat ...]     ex.: lune run garra 200 novato GritHP=0.2 GritATK=0.08
local process = require("@lune/process")
local L = require("./luta")
local T = require("./tipico")
local G = L.new(process.env.SIM or "C:/cardsParry/copia-studio")
local N, pf = tonumber(process.args[1]) or 100, process.args[2] or "novato"
local C = G.B.Combat
if table.isfrozen(C) then C = table.clone(C) end
for i = 3, #process.args do local k, v = process.args[i]:match("^(%w+)=(.+)$") if k then G.B.Combat[k] = tonumber(v) end end
local hab = L.Perfis[pf]
local fraco = pf == "novato" or pf == "iniciante"
local plano = if pf == "novato" then L.Planos.basico else L.Planos.misto or L.Planos.esperto
local AT = { boss1 = 4, boss2 = 8, boss3 = 13 }
for i, id in G.Enemies.BossOrder do
	local bs, wins, line, turns = G.Enemies.Bosses[id], {}, {}, {}
	for g = 0, C.GritMax do
		if not fraco and g > 4 then break end
		math.randomseed(77)
		local w, tn, left = 0, 0, 0
		for _ = 1, N do
			local p = T.player(G, AT[id], bs.element, { assisted = process.env.ASSISTIDO == "1" })
			p.slot.stats.bossLosses[id] = g
			for _ = 1, math.min(i + 1, 4) do local all = G.Keep.Order table.insert(p.slot.keep.have, all[math.random(1, #all)]) end
			p.slot.keep.picks = 1
			local r = G.fight({ p }, { kind = "boss", bossId = id, level = bs.level }, hab, plano)
			if r.win then w += 1 else left += r.enemyLeft end
			tn += r.turns
		end
		wins[g] = w / N
		table.insert(line, ("%d:%3.0f%%"):format(g, w / N * 100))
		table.insert(turns, ("%.0f/%.0f%%"):format(tn / N, left / math.max(1, N - w) * 100))
	end
	-- média de tentativas: a chance da tentativa n é a da Garra n - 1 (para no máximo)
	local alive, mean, five = 1, 0, 0
	for n = 1, 400 do
		mean += alive
		local w = wins[math.min(n - 1, #wins)]
		alive *= 1 - w
		if n == 5 then five = 1 - alive end
	end
	print(("%s %-10s vence com Garra  %s | tentativas em média %.1f, até a 5ª %3.0f%%"):format(id, pf, table.concat(line, " "), mean, five * 100))
	print("      turnos / vida que sobrou do Chefe nas derrotas: " .. table.concat(turns, "  "))
end
