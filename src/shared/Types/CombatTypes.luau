--!strict
--[[
	Contratos do Combate HD-2D inspirado em Clair Obscur: Expedition 33 + Treinador de Cartas.
	O Client julga e mostra o Parry na hora (0ms). O Server recalcula o resultado a partir do
	horário do input e só ele aplica dano, AP e recompensa.
]]

export type CombatPhase =
	"Initializing"
	| "PlayerTurn"
	| "PlayerSkillQTE"
	| "EnemyTurnTelegraph"
	| "EnemyTurnResolving"
	| "CaptureWindow"
	| "Victory"
	| "Defeat"

export type StyleRank = "D" | "C" | "B" | "A" | "S" | "SS"

export type DefensiveActionType = "None" | "Dodge" | "Parry" | "TrapTrigger"

-- Resultado calculado pelo Server
export type DefenseResult = "Hit" | "Dodge" | "PerfectDodge" | "Parry" | "TrapSuccess"

export type TelegraphColor = "Standard" | "SpecialTrap"

export type HitWindowSpec = {
	HitIndex: number,
	OffsetMs: number, -- Tempo exato do impacto a partir do início do padrão
	DodgeWindowMs: number, -- Quanto antes do impacto a Esquiva vale
	ParryWindowMs: number, -- Quanto antes do impacto o Parry vale (menor que a Esquiva)
	LateGraceMs: number, -- Folga curta depois do impacto
	TelegraphType: TelegraphColor,
	TargetUserIds: { number }, -- Quem precisa defender. Em grupo, normalmente todos
	BaseDamage: number,
}

-- Enviado pelo Server ao Client no início do turno inimigo
export type AttackPatternSeed = {
	BattleId: string,
	TurnNonce: string, -- Uso único anti-replay
	EnemyId: string,
	PatternId: string,
	StartServerTime: number, -- Relógio de workspace:GetServerTimeNow(), sempre no futuro
	Hits: { HitWindowSpec },
	AllowDodge: boolean, -- Falso quando PactOfTheBlade está ativo
}

-- Enviado pelo Client ao Server após julgar localmente cada hit
export type ClientDefenseReport = {
	BattleId: string,
	TurnNonce: string,
	HitIndex: number,
	Action: DefensiveActionType,
	InputServerTime: number, -- workspace:GetServerTimeNow() no aperto. O Server calcula o delta
}

export type BreakState = {
	CurrentPosture: number,
	MaxPosture: number,
	IsBroken: boolean,
	BrokenTurnsRemaining: number,
}

-- Um lado humano da luta. É lista desde o começo: co-op e PvP usam a mesma base
export type ParticipantState = {
	UserId: number,
	TrainerHP: number,
	TrainerMaxHP: number,
	CurrentAP: number,
	OverdriveGauge: number, -- 0 a 100
	StyleRank: StyleRank,
	VanguardUUIDs: { string }, -- 1 carta no lançamento. Lista por causa do update 2.1
	CardHP: { [string]: number }, -- UUID -> HP atual
	SetTrapCardUUID: string?, -- Carta virada para baixo
	FlaskCharges: number,
	HasConfirmed: boolean, -- Já fez a ação principal desta rodada
	TurnsActed: number, -- Agiu em menos da metade das rodadas: sem prêmio
	MissedTurns: number, -- Seguidos. 2 = ausente
	IsDown: boolean,
	TimesRevived: number,
	HasLeft: boolean, -- Saiu ou caiu de vez: a parte dele da vida do Boss some
}

export type EnemyState = {
	EnemyId: string,
	HP: number, -- Já com a escala do grupo
	MaxHP: number,
	EliteModifierId: string?,
	Break: BreakState,
	Statuses: { [string]: number }, -- Estado elemental -> turnos restantes
}

export type CombatSnapshot = {
	BattleId: string,
	Phase: CombatPhase,
	TurnNumber: number,
	ActiveUserId: number?, -- Só no PvP. No PvE é nil: o grupo inteiro age junto
	TurnEndsAt: number, -- Relógio do servidor. Depois disso, ataque básico automático
	Participants: { ParticipantState },
	Enemy: EnemyState,
	ActiveDomainId: string?,
}

export type PlayerActionType =
	"FreeAim"
	| "SetTrap"
	| "UseFlask"
	| "BasicAttack"
	| "Skill"
	| "Overdrive"
	| "Swap"
	| "Capture"
	| "Revive" -- Levantar um aliado

-- Pedido do Client. O Server recusa se não for o turno ou se Sequence já foi usada (clique duplo)
export type PlayerActionRequest = {
	BattleId: string,
	TurnNumber: number,
	Sequence: number,
	Action: PlayerActionType,
	CardUUID: string?,
	SkillId: string?,
	TargetUserId: number?, -- Só para Revive
}

-- Resposta do QTE: só o horário. O Server decide se acertou
export type QTEReport = {
	BattleId: string,
	TurnNumber: number,
	Sequence: number,
	InputServerTime: number,
}

return {}
