--!strict
--[[
	Schema de persistência: AccountData (permanente) e SlotData (por aventura).
	Um jogador = um perfil salvo. Os slots ficam DENTRO da conta para salvar juntos;
	a separação é de regra: o Wipe só pode mexer em Slots[slotId] e somar Ecos.
	REGRA INEGOCIÁVEL: Um Wipe no modo Abismo jamais modifica itens comprados, Ecos ou Cofre Global em AccountData.
]]

local CardTypes = require(script.Parent.CardTypes)

export type GameModeType = "Jornada" | "AlmaFraturada" | "Abismo"

export type RiskPactId =
	"PactOfTheBlade" -- Sem esquiva, apenas Parry
	| "PactOfScarcity" -- Sem itens de cura em combate
	| "PactOfTheHunter" -- Inimigos mais fortes e combo +1 hit
	| "PactOfTheRift" -- Aceita ser invadido fora da Zona Vermelha
	| "PactOfOverload" -- Menos HP inicial, Rank de Estilo sobe mais rápido

export type AttributeId = "Vitality" | "WeaponPower" | "ElementalMastery" | "Spirit" | "Reflex"

export type WeaponInstance = {
	UUID: string,
	WeaponId: string,
	Level: number,
	LockedByTradeId: string?,
	PaidOrigin: boolean, -- Veio do passe Saque 2x
	SilencedUntil: number?,
	ObtainedAt: number,
}

export type RelicInstance = {
	UUID: string,
	RelicId: string,
	LockedByTradeId: string?,
	PaidOrigin: boolean, -- Veio do passe Saque 2x
	SilencedUntil: number?,
	ObtainedAt: number,
}

-- Marca de batalha em andamento, para fechar a brecha de desconectar antes de perder
export type ActiveBattleRecord = {
	BattleId: string,
	StartedAt: number,
	Status: "InProgress" | "PlayerLeft", -- InProgress ao carregar = servidor caiu, sem punição
}

export type PendingTrade = {
	TradeId: string,
	StartedAt: number,
}

-- Clone temporário do Duelo de Honra. Nunca entra no inventário
export type DuelClone = {
	DuelId: string,
	OriginalOwnerId: number,
	Card: CardTypes.CardInstance?,
	ItemId: string?,
	ExpiresAt: number,
}

export type PlayerSettings = {
	TimingPreset: "Expedition" | "Assisted", -- Assisted só vale na Jornada
	ReducedEffects: boolean,
	TimingVolume: number,
	UIScale: number,
}

export type TrainerAppearance = {
	SkinToneHex: string,
	HairId: string,
	HairColorHex: string,
	OutfitId: string,
	CapeId: string?,
	MaskId: string?,
	AuraId: string?,
	VictoryPoseId: string,
}

export type ProfileStats = {
	CombatWins: number,
	BossesDefeated: number,
	TournamentsWon: number,
	HighestStyleRank: string,
	PerfectParriesTotal: number,
	AbyssGraduations: number,
	FeaturedCardUUIDs: { string }, -- Até 3 cartas exibidas no Perfil
}

-- DADOS DA CONTA (Permanentes — imunes a Wipe)
export type AccountData = {
	SchemaVersion: number,
	TutorialCompleted: boolean,
	EchoesBalance: number,
	EchoesLifetime: number,
	LegacyUpgrades: { [string]: number }, -- UpgradeId -> Nível comprado com Ecos
	UnlockedOrigins: { [string]: boolean },
	UnlockedCosmetics: { [string]: boolean },
	GlobalVault: { [string]: CardTypes.CardInstance }, -- UUID -> CardInstance
	CodexDiscovered: { [string]: boolean }, -- CardId -> Descoberto
	Profile: ProfileStats,
	OwnedPasses: { [string]: boolean }, -- Cache; a fonte da verdade é o MarketplaceService
	ProcessedReceipts: { [string]: number }, -- PurchaseId -> horário (compra nunca entrega 2x)
	PremiumShards: number, -- Única moeda aleatória comprável. Nunca vira SummonShards ou Gold
	PityCounters: { [string]: number }, -- BannerId -> tentativas
	AbyssHeirloom: { Weapon: WeaponInstance?, Relic: RelicInstance? }?, -- 1 item; só um dos dois
	PendingTrades: { [string]: PendingTrade }, -- TradeId -> troca a resolver no diário
	DuelClones: { [string]: DuelClone },
	HuntMarks: number,
	LootDeckMisses: number, -- Vitórias seguidas sem saque
	LootDeckLastAt: number,
	LootDeckRivals: { [string]: number }, -- UserId do rival -> horário do último saque
	FreeDropBuffLastAt: number, -- Banquete do Caçador
	DailyMemoryLastDay: string, -- AAAA-MM-DD, relógio do servidor
	ReferredBy: number?, -- Quem convidou. Gravado só na primeira entrada
	ReferralRewardsClaimed: { [string]: boolean }, -- UserId do amigo -> já premiado
	RedeemedCodes: { [string]: boolean },
	LastDisconnectForgivenAt: number,
	Settings: PlayerSettings,
	ActiveSlotId: string?,
	Slots: { [string]: SlotData },
}

-- DADOS DO SLOT (Isolados por modo de jogo)
export type SlotData = {
	SlotId: string,
	CreatedAt: number,
	GameMode: GameModeType,
	OriginId: string,
	BackgroundId: string, -- Passado do personagem
	StoryFlags: { [string]: string }, -- Escolhas e consequências
	NpcFriendship: { [string]: number }, -- NpcId -> nível de 0 a 5
	InvasionProtectedUntil: number,
	Bounty: number, -- Por personagem; congela com o PvP desligado
	LootDeck: { string }, -- UUIDs, até 6. Vazio = desligado
	CampfireFlasks: number,
	SoulLives: number, -- Só Abismo: 3 = Íntegro, 2 = Marcado, 1 = no Esquecimento, 0 = Wipe
	IsInOblivion: boolean, -- Onde o jogador está; salvo para que sair do jogo não seja fuga
	TimesInOblivion: number, -- Ajusta a dificuldade da Provação do Retorno
	EarnedFeats: { [string]: boolean }, -- Feitos desta vida; cada um conta uma vez
	ExecutedBy: { [string]: number }, -- UserId do rival -> horário da última execução
	IsWiped: boolean,
	Trainer: {
		Level: number,
		XP: number,
		MaxDeckCost: number,
		Talents: { [string]: string }, -- Nível da escolha -> TalentId
		TalentOffers: { [string]: { string } }, -- Nível -> as 3 opções sorteadas. Salvo para que sair e voltar não mude
		EquippedWeaponUUID: string,
		EquippedRelicUUIDs: { string }, -- Até 2 relíquias
		Appearance: TrainerAppearance,
	},
	Currencies: {
		Gold: number,
		SummonShards: number, -- Só se ganha jogando
	},
	CardInventory: { [string]: CardTypes.CardInstance }, -- UUID -> CardInstance
	WeaponInventory: { [string]: WeaponInstance }, -- UUID -> WeaponInstance
	RelicInventory: { [string]: RelicInstance }, -- UUID -> RelicInstance
	ActiveDeck: { string }, -- Até 6 UUIDs (índice 1 = Vanguarda padrão)
	Materials: { [string]: number },
	ActiveRiskPacts: { [RiskPactId]: boolean },
	LastCampfireId: string,
	UnbankedLoot: { [string]: number }, -- Loot da expedição ainda não guardado na fogueira
	ActiveBattle: ActiveBattleRecord?,
}

return {}
