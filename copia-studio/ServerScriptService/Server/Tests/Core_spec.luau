--!strict
local Shared = game.ReplicatedStorage.Shared
local Guard = require(Shared.Logic.RequestGuard)
local J = require(Shared.Logic.DefenseJudge)
local Sync = require(Shared.Logic.SyncRate)
local El = require(Shared.Logic.Elements)
local B = require(Shared.Configs.BalanceConfig)
local function eq(a: any, b: any, msg: string?) if a ~= b then error((msg or "") .. " esperado " .. tostring(b) .. " veio " .. tostring(a), 2) end end
local T: { [string]: () -> () } = {}

T.guard_limite = function()
	local lim = { MaxRequests = 2, WindowSeconds = 1 }
	local ok1, w = Guard.check(nil, 10, lim) local ok2, w2 = Guard.check(w, 10.1, lim) local ok3 = Guard.check(w2, 10.2, lim)
	eq(ok1, true) eq(ok2, true) eq(ok3, false, "3a chamada")
	local ok4 = Guard.check(w2, 11.0, lim) eq(ok4, true, "volta depois de 1s")
end
T.guard_horario_invalido = function()
	local lim = { MaxRequests = 2, WindowSeconds = 1 }
	eq((Guard.check(nil, 0/0, lim)), false) eq((Guard.check(nil, -1, lim)), false) eq((Guard.check(nil, math.huge, lim)), false)
end
local W = { ParryWindowMs = 150, DodgeWindowMs = 220, LateGraceMs = 30, TriesPerHit = 1 }
T.parry_na_janela = function()
	eq(J.judgePress({ ImpactMs = 1000, Telegraph = "Standard" }, { AtMs = 900, Action = "Parry" }, W, true), "Parry")
end
T.parry_cedo_demais = function()
	eq(J.judgePress({ ImpactMs = 1000, Telegraph = "Standard" }, { AtMs = 700, Action = "Parry" }, W, true), "TooEarly")
end
T.parry_tarde_demais = function()
	eq(J.judgePress({ ImpactMs = 1000, Telegraph = "Standard" }, { AtMs = 1031, Action = "Parry" }, W, true), "Hit")
end
T.esquiva_perfeita_dentro_da_janela_do_parry = function()
	eq(J.judgePress({ ImpactMs = 1000, Telegraph = "Standard" }, { AtMs = 900, Action = "Dodge" }, W, true), "PerfectDodge")
	eq(J.judgePress({ ImpactMs = 1000, Telegraph = "Standard" }, { AtMs = 800, Action = "Dodge" }, W, true), "Dodge")
end
T.especial_parry_nao_funciona = function()
	local hit = { ImpactMs = 1000, Telegraph = "SpecialTrap" :: "SpecialTrap" }
	eq(J.judgePress(hit, { AtMs = 950, Action = "Parry" }, W, true), "Hit")
	eq(J.judgePress(hit, { AtMs = 800, Action = "Dodge" }, W, true), "Dodge")
	eq(J.judgePress(hit, { AtMs = 950, Action = "TrapTrigger" }, W, true), "TrapSuccess")
end
T.uma_tentativa_por_golpe = function()
	local hits = { { ImpactMs = 1000, Telegraph = "Standard" :: "Standard" }, { ImpactMs = 2000, Telegraph = "Standard" :: "Standard" } }
	-- toque cedo no golpe 1 gasta a tentativa; o toque certo no golpe 1 não vale
	local r = J.judgeCombo(hits, { { AtMs = 600, Action = "Parry" }, { AtMs = 900, Action = "Parry" }, { AtMs = 1900, Action = "Parry" } }, W, true)
	eq(r[1], "Hit") eq(r[2], "Parry")
end
T.contra_ataque_so_com_combo_inteiro = function()
	eq(J.earnsCounter({ "Parry", "Parry", "TrapSuccess" }), true)
	eq(J.earnsCounter({ "Parry", "Dodge", "Parry" }), false)
	eq(J.earnsCounter({}), false)
end
T.sync_faixas = function()
	eq(Sync.tier(60), "Root") eq(Sync.tier(75), "BranchA") eq(Sync.tier(90), "BranchB") eq(Sync.tier(97), "Apex") eq(Sync.tier(100), "ApexGold")
end
T.sync_bonus_nunca_chega_a_100 = function()
	eq(Sync.effective(95, 10, 10), 99) eq(Sync.effective(100, 10, 10), 100) eq(Sync.effective(60, 3, 2), 65)
end
T.sync_distribuicao = function()
	local rng = Random.new(7) local n, hi, ap = 20000, 0, 0
	for _ = 1, n do local s = Sync.roll(rng) if s >= 70 then hi += 1 end if s >= 95 then ap += 1 end end
	local pHi, pAp = hi / n, ap / n
	if math.abs(pHi - 0.45) > 0.02 then error("faixa 70+ fora: " .. pHi) end
	if math.abs(pAp - 0.03) > 0.01 then error("apice fora: " .. pAp) end
end
T.elementos_ciclo_completo = function()
	local cyc = { "Water", "Fire", "Wind", "Earth", "Lightning" }
	for i, a in cyc do
		local d = cyc[i % #cyc + 1]
		eq(El.multiplier(a, d), 1.25, a .. ">" .. d) eq(El.multiplier(d, a), 0.8, d .. "<" .. a)
	end
	for _, a in cyc do eq(El.multiplier(a, a), 1) end
end
T.pesos_do_sync_somam_1000 = function()
	local s = 0 for _, w in B.SyncRate.RollWeights do s += w.Weight end eq(s, 1000)
end
return T
