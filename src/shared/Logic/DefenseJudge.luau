--!strict
--[[
	Julga a defesa do jogador: Parry, Esquiva, Esquiva Perfeita ou Armadilha.
	Regra: docs/jogo/2-combate.md, "Turno do inimigo". Casos: tests/casos/defesa.json.

	Cliente e servidor usam ESTE arquivo. O cliente chama judgeCombo com os próprios toques, para
	responder na hora. O servidor chama judgePress com o horário recebido, e é o dele que vale.

	Módulo-modelo do projeto: função pura, números vindos de fora e nenhum estado guardado.
]]

export type Windows = {
	ParryWindowMs: number,
	DodgeWindowMs: number,
	LateGraceMs: number,
	TriesPerHit: number, -- Toques que podem ser cedo demais antes de perder o golpe
}

export type Action = "Parry" | "Dodge" | "TrapTrigger"
export type Telegraph = "Standard" | "SpecialTrap"
export type Result = "Hit" | "Dodge" | "PerfectDodge" | "Parry" | "TrapSuccess"

export type Hit = { ImpactMs: number, Telegraph: Telegraph }
export type Press = { AtMs: number, Action: Action }

local DefenseJudge = {}

-- Um toque contra um golpe. "TooEarly" ainda não é resultado: gasta uma tentativa daquele golpe.
function DefenseJudge.judgePress(
	hit: Hit,
	press: Press,
	windows: Windows,
	allowDodge: boolean
): Result | "TooEarly"
	local earlyMs = hit.ImpactMs - press.AtMs -- positivo = antes do impacto
	if earlyMs ~= earlyMs then
		return "Hit" -- NaN: horário inválido
	end

	local windowMs = if press.Action == "Parry"
		then windows.ParryWindowMs
		else windows.DodgeWindowMs
	if earlyMs > windowMs then
		return "TooEarly"
	end
	if earlyMs < -windows.LateGraceMs then
		return "Hit"
	end

	if press.Action == "TrapTrigger" then
		return if hit.Telegraph == "SpecialTrap" then "TrapSuccess" else "Hit"
	end
	if press.Action == "Parry" then
		return if hit.Telegraph == "SpecialTrap" then "Hit" else "Parry"
	end
	if not allowDodge then
		return "Hit"
	end
	return if earlyMs <= windows.ParryWindowMs then "PerfectDodge" else "Dodge"
end

function DefenseJudge.damageTaken(
	result: Result,
	attempt: Action?,
	baseDamage: number,
	failedDodgeMultiplier: number
): number
	if result ~= "Hit" then
		return 0
	end
	return if attempt == "Dodge" then baseDamage * failedDodgeMultiplier else baseDamage
end

-- O combo inteiro, com os toques em ordem de tempo. Golpe sem resposta válida é "Hit".
-- Cada golpe só aceita toques depois que o anterior terminou. Assim, dois toques nervosos no
-- mesmo golpe não estragam o próximo, e apertar sem parar gasta a tentativa de todos.
function DefenseJudge.judgeCombo(
	hits: { Hit },
	presses: { Press },
	windows: Windows,
	allowDodge: boolean
): { Result }
	local results: { Result } = {}
	local opensAtMs = 0 -- início do padrão

	for _, hit in hits do
		local closesAtMs = hit.ImpactMs + windows.LateGraceMs
		local answer: Result = "Hit"
		local tries = 0

		for _, press in presses do
			if press.AtMs > opensAtMs and press.AtMs <= closesAtMs then
				local result = DefenseJudge.judgePress(hit, press, windows, allowDodge)
				if result ~= "TooEarly" then
					answer = result
					break
				end
				tries += 1
				if tries >= windows.TriesPerHit then
					break
				end
			end
		end

		table.insert(results, answer)
		opensAtMs = closesAtMs
	end
	return results
end

-- Contra-Ataque: o combo inteiro respondido com Parry ou Armadilha.
function DefenseJudge.earnsCounter(results: { Result }): boolean
	for _, result in results do
		if result ~= "Parry" and result ~= "TrapSuccess" then
			return false
		end
	end
	return #results > 0
end

return table.freeze(DefenseJudge)
