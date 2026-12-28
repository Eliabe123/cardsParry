--!strict
-- Julga Parry, Esquiva, Esquiva Perfeita e Armadilha. Função pura: cliente e servidor usam o mesmo arquivo.
export type Windows = { ParryWindowMs: number, DodgeWindowMs: number, LateGraceMs: number, TriesPerHit: number }
export type Action = "Parry" | "Dodge" | "TrapTrigger"
export type Telegraph = "Standard" | "SpecialTrap"
export type Result = "Hit" | "Dodge" | "PerfectDodge" | "Parry" | "TrapSuccess"
export type Hit = { ImpactMs: number, Telegraph: Telegraph }
export type Press = { AtMs: number, Action: Action }
local J = {}

function J.judgePress(hit: Hit, press: Press, w: Windows, allowDodge: boolean): Result | "TooEarly"
	local early = hit.ImpactMs - press.AtMs
	if early ~= early then return "Hit" end
	local window = if press.Action == "Parry" then w.ParryWindowMs else w.DodgeWindowMs
	if early > window then return "TooEarly" end
	if early < -w.LateGraceMs then return "Hit" end
	if press.Action == "TrapTrigger" then return if hit.Telegraph == "SpecialTrap" then "TrapSuccess" else "Hit" end
	if press.Action == "Parry" then return if hit.Telegraph == "SpecialTrap" then "Hit" else "Parry" end
	if not allowDodge then return "Hit" end
	return if early <= w.ParryWindowMs then "PerfectDodge" else "Dodge"
end

function J.judgeCombo(hits: { Hit }, presses: { Press }, w: Windows, allowDodge: boolean): { Result }
	local results: { Result } = {}
	local opensAt = 0
	for _, hit in hits do
		local closesAt = hit.ImpactMs + w.LateGraceMs
		local answer: Result = "Hit"
		local tries = 0
		for _, press in presses do
			if press.AtMs > opensAt and press.AtMs <= closesAt then
				local r = J.judgePress(hit, press, w, allowDodge)
				if r ~= "TooEarly" then answer = r break end
				tries += 1
				if tries >= w.TriesPerHit then break end
			end
		end
		table.insert(results, answer)
		opensAt = closesAt + 250 -- toque atrasado (até 250 ms depois do golpe) não é tentativa no próximo
	end
	return results
end

-- apertou por perto deste golpe? Quem tentou a Esquiva e errou leva menos (até 200 ms depois do golpe ainda conta como tentativa)
J.TriedLateMs = 200
function J.tried(presses: { Press }, impactMs: number, action: Action): boolean
	for _, p in presses do
		if p.Action == action and p.AtMs >= impactMs - 500 and p.AtMs <= impactMs + J.TriedLateMs then return true end
	end
	return false
end

function J.earnsCounter(results: { Result }): boolean
	for _, r in results do if r ~= "Parry" and r ~= "TrapSuccess" then return false end end
	return #results > 0
end

return table.freeze(J)
