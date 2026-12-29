--!nocheck
-- Mede a aula nas duas ordens de inimigo, com a pessoa seguindo o professor. uso: lune run R1_aula [lutas]
-- A aula promete: todos veem o Supremo antes do Selo, quase todos capturam, ninguém perde e a mediana fica em até 75 s.
local process = require("@lune/process")
local L = require("./luta")
local G = L.new(process.env.SIM or "..")
local N = tonumber(process.args[1]) or 400
local function pct(a, b) return ("%3d%%"):format(a / b * 100 + 0.5) end
local ruim = 0
local function mede(nome, first, second, frac, hab)
	G.B.Lesson.First, G.B.Lesson.FirstHP = first, frac
	math.randomseed(5)
	local cap, win, lost, secs, turns, w1, hits, tech, low, broke, frac0 = 0, 0, 0, {}, 0, 0, 0, 0, 0, 0, 0
	local viu = 0
	for _ = 1, N do
		local p = G.player({ level = 1 })
		p.slot.firstCaptureDone, p.slot.seals = false, 2
		local h = table.clone(hab)
		local start2, used, t1, sup = nil, false, 0, false
		local function plan(s)
			h.style = if s.wave == 1 then "dodge" else "parry"
			if s.wave == 1 then t1 = s.turn return { action = "Basic" } end
			start2 = start2 or s.turn
			-- o professor manda primeiro o Supremo (barra cheia) e depois o Selo, quando o servidor o abre
			if s.you.overdrive >= s.you.overdriveMax then sup = true return { action = "Overdrive" } end
			if s.sealOk and s.you.seals > 0 then return { action = "Seal" } end
			if s.turn > start2 and not used and s.you.ap >= 2 then used = true return { action = "Tech", idx = 1 } end
			return { action = "Basic" }
		end
		local r = G.fight({ p }, { kind = "mob", species = second, level = 1, firstStrike = true, tutorial = true }, h, plan)
		if r.result == "Captured" then cap += 1 elseif r.win then win += 1 else lost += 1 end
		viu += if sup then 1 else 0
		table.insert(secs, r.secs) turns += r.turns w1 += t1 low += r.minFrac tech += if used then 1 else 0 broke += if r.broke then 1 else 0
	end
	table.sort(secs)
	print(("%-28s capturou %s  matou sem capturar %s  perdeu %s  viu o Supremo %s  usou técnica %s  quebrou %s  turnos %.1f (1º: %.1f)  tempo %3d s (90%%: %d)  vida mínima %.0f%%"):format(nome, pct(cap, N), pct(win, N), pct(lost, N), pct(viu, N), pct(tech, N), pct(broke, N), turns / N, w1 / N, secs[N // 2], secs[N * 9 // 10], low / N * 100))
	for _, c in { { viu == N, "nem todos viram o Supremo" }, { cap >= N * 0.99, "captura abaixo de 99%" }, { lost == 0, "houve derrota na aula" }, { secs[N // 2] <= 75, "mediana acima de 75 s" } } do
		if not c[1] then ruim += 1 print("FALHOU  " .. nome .. ": " .. c[2]) end
	end
end
local habs = { { "criança", { think = 3.5, qte = 0.4, parry = 0.35, dodge = 0.55, trick = 1 } }, { "médio", { think = 2.5, qte = 0.7, parry = 0.65, dodge = 0.8, trick = 1 } }, { "não defende", { think = 3, qte = 0, parry = 0, dodge = 0, trick = 1 } } }
for _, h in habs do
	print("== " .. h[1])
	mede("Pluma, Gotinha (0.26)", "pluma", "gotinha", 0.26, h[2])
	for _, f in { 0.26, 0.2, 0.16 } do mede(("Gotinha (%.2f), Pluma"):format(f), "gotinha", "pluma", f, h[2]) end
end
print(("R1 aula: %d falhas"):format(ruim))
if ruim > 0 then process.exit(1) end
