--!strict
local DefenseJudge = require("../src/shared/Logic/DefenseJudge")
local apoio = require("./apoio")

-- Iguais a BalanceConfig.Defense. scripts/referencia.py acusa se a configuração mudar.
local WINDOWS = {
	ParryWindowMs = 150,
	DodgeWindowMs = 220,
	LateGraceMs = 30,
	TriesPerHit = 1,
}

return function()
	for _, caso in apoio.casos("defesa_toque") do
		local veio = DefenseJudge.judgePress(caso.hit, caso.press, WINDOWS, caso.allowDodge)
		apoio.igual(veio, caso.esperado, caso.nome)
	end
	for _, caso in apoio.casos("defesa_combo") do
		local veio = DefenseJudge.judgeCombo(caso.hits, caso.presses, WINDOWS, true)
		apoio.igual(veio, caso.esperado, caso.nome)
		apoio.igual(DefenseJudge.earnsCounter(veio), caso.contraAtaque, caso.nome .. " (contra)")
	end
	apoio.igual(DefenseJudge.earnsCounter({}), false, "Combo vazio não dá contra-ataque")

	local nan = 0 / 0
	apoio.igual(
		DefenseJudge.judgePress(
			{ ImpactMs = 1000, Telegraph = "Standard" },
			{ AtMs = nan, Action = "Parry" },
			WINDOWS,
			true
		),
		"Hit",
		"Horário inválido (NaN)"
	)
end
