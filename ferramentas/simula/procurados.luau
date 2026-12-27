--!nocheck
-- Os oito Procurados (Configs/Wanted) contra o jogador típico da chama de cada um: quanto cada perfil vence na 1ª tentativa e em quantos turnos.
-- uso: SIM=C:/cardsParry/.obra/g3b lune run procurados <lutas> [id|todos] [campo=valor ...]
-- campo = um número de W.Num, só nesta medida; pessoas=2 mede em grupo; plano=completo troca o jeito de jogar
local process = require("@lune/process")
local L = require("./luta")
local T = require("./tipico")
local G = L.new(process.env.SIM or "C:/cardsParry/copia-studio")
local W = G.W.req(G.W.node("ReplicatedStorage", "ReplicatedStorage", nil).Shared.Configs.Wanted)
local N, only = tonumber(process.args[1]) or 400, process.args[2] or "todos"
local LV = { [0] = 5, 8, 12, 15 }
local people, plan = 1, "misto"
for i = 3, #process.args do
	local k, v = process.args[i]:match("^(%w+)=([%w%.]+)$")
	if k == "pessoas" then people = tonumber(v) elseif k == "plano" then plan = v elseif k and W.Num[only] then W.Num[only][k] = tonumber(v) end
end
local function median(t) table.sort(t) return t[math.ceil(#t / 2)] or 0 end
print(("%-11s %-3s %-11s %6s %8s %10s %9s %8s"):format("cartaz", "nv", "perfil", "vence", "turnos", "(10%-90%)", "segundos", "fugiu"))
for _, id in W.Order do
	if only ~= "todos" and only ~= id then continue end
	local w = W.Posters[id]
	local lv = LV[w.flame]
	for _, pf in { "medio", "iniciante", "experiente" } do
		math.randomseed(77)
		local win, esc, turns, secs = 0, 0, {}, 0
		for _ = 1, N do
			local ps = {}
			for i = 1, people do ps[i] = T.player(G, lv, G.Cards.Species[w.species].element) end
			local r = G.fight(ps, { kind = "mob", species = w.species, level = G.Enemies.wildLevel(w.level, w.top, lv), twist = id }, L.Perfis[pf], L.Planos[plan])
			if r.win then win += 1 elseif r.result == "Escaped" then esc += 1 elseif r.result ~= "Defeat" then print("  presa: " .. id .. " " .. tostring(r.result)) end
			table.insert(turns, r.turns) secs += r.secs
		end
		local m = median(turns)
		print(("%-11s %-3d %-11s %5.0f%% %8d %10s %8.0fs %7.0f%%"):format(id, lv, pf, win / N * 100, m, ("%d-%d"):format(turns[math.max(1, N // 10)], turns[math.max(1, N * 9 // 10)]), secs / N, esc / N * 100))
	end
end
