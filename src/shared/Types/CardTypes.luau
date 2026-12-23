--!strict
--[[
	Contratos oficiais de Cartas, SyncRate e Árvore de Focus.
	Regra: Todo código de combate, captura, gacha, fusão e trade deve usar estes tipos.
]]

export type ElementType =
	"Fire"
	| "Water"
	| "Lightning"
	| "Wind"
	| "Earth"
	| "Light"
	| "Shadow"
	| "Void"

export type CardClass =
	"Tank"
	| "Melee"
	| "Mage"
	| "Ranger"
	| "Assassin"
	| "Support"
	| "Trapper"
	| "Duelist"
	| "Reaper"

export type CardRarity = "Common" | "Rare" | "Epic" | "Mythic" | "Secret"

export type OriginSeal =
	"Standard"
	| "AbyssForged" -- Conquistada no modo Abismo (prestígio + contador global próprio)
	| "TournamentChampion"

export type FocusTier =
	"Root" -- 50% a 100%
	| "BranchA" -- Requer SyncRate >= 70
	| "BranchB" -- Requer SyncRate >= 85
	| "Apex" -- Requer SyncRate >= 95 (Overdrive / Transformação exclusiva)

export type FocusNodeConfig = {
	NodeId: string,
	Title: string,
	Description: string,
	Tier: FocusTier,
	MinSyncRate: number,
	Prerequisites: { string },
	PrerequisiteMode: "All" | "Any", -- "Any": basta um dos pré-requisitos
	ExclusiveGroup: string?, -- Só um nó por grupo pode estar ativo na mesma carta
	FocusPointCost: number,
	EffectType: "StatBonus"
		| "SkillUnlock"
		| "ParryBonus"
		| "QTEBonus"
		| "OverdriveUnlock"
		| "FieldUtility",
	EffectData: { [string]: any },
}

export type CardSkillConfig = {
	SkillId: string,
	Name: string,
	APCost: number,
	Power: number,
	BreakPower: number,
	Element: ElementType,
	IsTrap: boolean,
	IsDomain: boolean,
	HasQTE: boolean,
	Description: string,
}

export type CardVisualConfig = {
	SpriteSheetId: string,
	PortraitId: string,
	ShinySpriteSheetId: string?,
	FrameSize: Vector2,
	DefaultFPS: number,
}

-- Definição estática orientada a dados (fica em src/shared/Configs/Cards/)
export type CardConfig = {
	CardId: string,
	DisplayName: string, -- Nome original/adaptado para segurança de IP no Roblox
	ArchetypeTag: string,
	Rarity: CardRarity,
	DeckCost: number, -- Impede decks com 6 Secretas
	Element: ElementType,
	Class: CardClass,
	BaseStats: {
		MaxHP: number,
		Attack: number,
		Defense: number,
		Speed: number,
	},
	FieldUtilityId: string?, -- Passiva de exploração estilo Palworld
	BaseSkills: { CardSkillConfig },
	FocusTree: { FocusNodeConfig },
	MaxFocusPoints: number, -- Menor que a soma da árvore: obriga a escolher uma build
	EvolvesTo: string?,
	Visuals: CardVisualConfig,
}

-- Instância única pertencente a um jogador (salva no DataStore)
export type CardInstance = {
	UUID: string, -- Obrigatório desde o Dia 1 (anti-dupe & Trading)
	CardId: string,
	Level: number,
	XP: number,
	SyncAffinityBonus: number, -- 0 a 10, por uso em luta
	SyncFusionBonus: number, -- 0 a 10, por fundir cópias
	SyncRate: number, -- De nascença, nunca muda: 50 a 100 (determina galhos acessíveis na Árvore de Focus)
	IsShiny: boolean,
	OriginSeal: OriginSeal,
	FocusPointsAvailable: number,
	UnlockedFocusNodes: { [string]: boolean },
	IsShattered: boolean, -- Usado no modo opcional Alma Fraturada (Nuzlocke)
	IsCracked: boolean, -- Restaurada uma vez; se cair assim, vira Pó de Eco
	SilencedUntil: number?, -- Perdeu Duelo de Honra: sem uso até este horário
	PaidOrigin: boolean, -- Veio de roleta paga, do passe Saque 2x ou de fusão com uma dessas. Restringe trade
	IsTradeLocked: boolean, -- Cópia do Deck de Saque: nunca pode ser trocada nem vendida
	LockedByTradeId: string?, -- Travada: não pode ser usada, fundida, movida nem trocada
	Affinity: number,
	ObtainedAt: number,
}

return {}
