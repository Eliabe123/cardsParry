--!strict
--[[
	Contrato de modificadores: como Focus, Pactos, Relíquias, Sinergias e Domínios mudam o
	combate sem o Core importar nenhum Plugin.
	EventBus avisa que algo ACONTECEU. Modificador muda um número ENQUANTO ele é calculado.

	O Plugin registra um provedor no ModifierRegistry (Core). O CombatService pergunta ao
	registro e aplica na ordem: Add (soma) -> Multiply (produto) -> limites do BalanceConfig.
]]

export type ModifierStat =
	"DamageDealt"
	| "DamageTaken"
	| "BreakDamage"
	| "QTEWindow"
	| "ParryWindow"
	| "APGain"
	| "StartingAP"
	| "OverdriveGaugeGain"
	| "CaptureChance"
	| "RewardXP"
	| "RewardDrop"
	| "RewardEchoes"

export type ModifierContext = {
	UserId: number,
	BattleId: string,
	SourceCardUUID: string?,
	Element: string?,
	TargetStatuses: { [string]: boolean },
}

export type Modifier = {
	SourceId: string, -- Ex: "focus:branch_a_posture_breaker"
	Stat: ModifierStat,
	Operation: "Add" | "Multiply",
	Value: number,
}

-- Precisa ser rápido e sem yield: roda no meio do cálculo de dano
export type ModifierProvider = (context: ModifierContext) -> { Modifier }

return {}
