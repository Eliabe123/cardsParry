--!nocheck
-- As primeiras lutas da vida de alguém: nível 1, só a carta do começo. Quantas ganha e quanto duram, por criatura e por perfil.
-- uso: lune run primeira <lutas> [nivel da pessoa] [nivel da criatura] [especies separadas por virgula]
local process = require("@lune/process")
local L = require("./luta")
local G = L.new(process.env.SIM or "C:/cardsParry/copia-studio")
math.randomseed(7)
local N, lv, ml = tonumber(process.args[1]) or 60, tonumber(process.args[2]) or 1, tonumber(process.args[3]) or 1
local list = string.split(process.args[4] or "maresia,gotinha,bolha,pluma,brasinha,fagulha,zunido,pedraio,pilha,forjao", ",")
print(("pessoa nível %d, criatura nível %d, %d lutas cada"):format(lv, ml, N))
for _, pf in { "novato", "iniciante", "medio" } do
	local line = {}
	for _, sp in list do
		local win, secs, hp = 0, 0, 0
		for _ = 1, N do
			local pl = G.player({ level = lv, assisted = process.env.AJUDA == "1", wins = tonumber(process.env.VIT) or 0 })
			local r = G.fight({ pl }, { kind = "mob", species = sp, level = ml, foeHp = tonumber(process.env.VIDA) }, L.Perfis[pf], if pf == "novato" then L.Planos.basico else L.Planos.misto)
			if r.win then win += 1 end
			secs += r.secs
		end
		table.insert(line, ("%s %d%% %.0fs"):format(sp, win / N * 100, secs / N))
	end
	print(("  %-10s %s"):format(pf, table.concat(line, " | ")))
end
