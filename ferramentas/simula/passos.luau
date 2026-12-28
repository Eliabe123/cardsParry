--!nocheck
-- As quatro lutas dos passos da Jornada (Configs/Steps): quanto vence na 1ª tentativa e até a 5ª, com a criatura cansando a cada derrota (Steps.Mercy).
-- uso: SIM=C:/cardsParry/.obra/g4_regra2 lune run passos <pessoas> [id|todos] [campo=valor ...]
-- a pessoa não tem Talento e defende só a parte dos golpes da coluna "defende" (Parry e Esquiva iguais); joga de um jeito misto, no nível em que o passo chega.
-- deck=raiz,bolha troca o deck típico do nível por estas cartas
-- campo: hp=0.5 (vida da criatura do passo) · hps=0.45,0.5,0.6 (fila) · step=0.15 · floor=0.5 (Mercy) · nivel=11 · talento=1 (com os Talentos do nível) · plano=misto · def=0.35,0.6,0.85
local process = require("@lune/process")
local L = require("./luta")
local T = require("./tipico")
local G = L.new(process.env.SIM or "C:/cardsParry/copia-studio")
local RS = G.W.node("ReplicatedStorage", "ReplicatedStorage", nil)
local S, R = G.W.req(RS.Shared.Configs.Steps), G.W.req(RS.Shared.Logic.StepRules)
local N, only = tonumber(process.args[1]) or 100, process.args[2] or "todos"
local opt = { def = "0.35,0.6,0.85", plano = "misto" }
for i = 3, #process.args do local k, v = process.args[i]:match("^(%w+)=(.+)$") opt[k] = v end
local function nums(s) local out = {} for x in s:gmatch("[%d%.]+") do table.insert(out, tonumber(x)) end return out end
-- só Atacar e o Frasco: a mão mais simples que ainda se cuida
L.Planos.frasco = function(s) if s.you.hp / s.you.maxHp < 0.5 and s.you.flask > 0 and not s.you.flaskUsed then return { action = "Flask" } end return { action = "Basic" } end
if opt.step then S.Mercy.step = tonumber(opt.step) end
if opt.floor then S.Mercy.floor = tonumber(opt.floor) end
if opt.hps then S.Fights.fila.hps = nums(opt.hps) end
S.TiredMax = math.ceil((1 - S.Mercy.floor) / S.Mercy.step - 1e-6)
print(("passos, %d pessoas por linha; cansa %.2f por derrota até %.2f; plano %s, talentos %s"):format(N, S.Mercy.step, S.Mercy.floor, opt.plano, if opt.talento then "sim" else "não"))
print(("%-8s %-3s %-8s %8s | %s"):format("passo", "nv", "defende", "de 1ª", "já venceu até a 2ª, 3ª, 4ª, 5ª"))
for _, id in S.Order do
	local d = S.ById[id]
	if not d.foe or (only ~= "todos" and only ~= id) then continue end
	local lv = tonumber(opt.nivel) or d.level
	local foe = d.foe
	local hp0 = if opt.hp and foe.twist ~= "fila" then tonumber(opt.hp) else foe.hp
	for _, p in nums(opt.def) do
		math.randomseed(41)
		local hab = { parry = p, dodge = p, qte = math.min(0.97, p + 0.05), think = 3.5, trick = 1 }
		local won = { 0, 0, 0, 0, 0 }
		for _ = 1, N do
			local pl = T.player(G, lv, G.Cards.Species[foe.species].element, { talents = if opt.talento then nil else {}, deck = if opt.deck then string.split(opt.deck, ",") else nil })
			for try = 1, 5 do
				pl.slot.campfire.flask = G.B.Combat.FlaskCharges
				local n = math.min(S.TiredMax, try - 1)
				local r = G.fight({ pl }, { kind = "mob", species = foe.species, level = G.Enemies.wildLevel(foe.level, foe.top, lv), elite = foe.elite, twist = foe.twist, retry = true, foeHp = if n > 0 then (hp0 or 1) * R.mercy(n) else hp0 }, hab, L.Planos[opt.plano])
				if r.win then for k = try, 5 do won[k] += 1 end break end
			end
		end
		print(("%-8s %-3d %7.0f%% %7.0f%% | %5.0f%% %5.0f%% %5.0f%% %5.0f%%"):format(id, lv, p * 100, won[1] / N * 100, won[2] / N * 100, won[3] / N * 100, won[4] / N * 100, won[5] / N * 100))
	end
end
if G.V.warnings then print("AVISOS: " .. G.V.warnings .. "  " .. tostring(G.V.lastWarning)) end
