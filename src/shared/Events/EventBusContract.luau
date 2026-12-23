--!strict
--[[
	Catálogo oficial de eventos internos (Server EventBus) e nomes de RemoteEvents.
	REGRA: cada evento tem UM dono, que é o único que emite. Qualquer um pode escutar.
	Core nunca importa Plugin. Para mudar um cálculo, use ModifierTypes, não evento.
]]

local EventBusContract = {
	-- Eventos internos do servidor
	ServerEvents = {
		NetworkTestRequested = "NetworkTestRequested", -- (player: Player) somente no Studio
		PlayerDataLoaded = "PlayerDataLoaded", -- (player: Player, accountData: AccountData)
		PlayerSlotChanged = "PlayerSlotChanged", -- (player: Player, slotId: string)
		CardCreated = "CardCreated", -- (player: Player, cardInstance: CardInstance, source: string)
		CardDestroyed = "CardDestroyed", -- (player: Player, cardInstance: CardInstance, reason: "Fusion" | "Shattered" | "Wipe")
		CardCaptured = "CardCaptured", -- (player: Player, cardInstance: CardInstance, enemyId: string)
		CombatStarted = "CombatStarted", -- (player: Player, battleId: string, enemyId: string)
		CombatEnded = "CombatEnded", -- (player: Player, battleId: string, result: "Victory" | "Defeat", styleRank: string)
		BossDefeated = "BossDefeated", -- (player: Player, bossId: string, activePacts: { string }, styleRank: string)
		PerfectParryLanded = "PerfectParryLanded", -- (player: Player, battleId: string, isFullCombo: boolean)
		SoulLifeLost = "SoulLifeLost", -- (player: Player, slotId: string, livesLeft: number, cause: string)
		OblivionEscaped = "OblivionEscaped", -- (player: Player, slotId: string)
		SlotWiped = "SlotWiped", -- (player: Player, slotId: string, echoesEarned: number)
		FocusNodeUnlocked = "FocusNodeUnlocked", -- (player: Player, cardUUID: string, nodeId: string)
		PartyChanged = "PartyChanged", -- (partyId: string, memberUserIds: { number })
		TalentChosen = "TalentChosen", -- (player: Player, slotId: string, talentId: string)
		TradeCompleted = "TradeCompleted", -- (playerA: Player, playerB: Player, auditId: string)
	},

	-- Nomes Oficiais de RemoteEvents (ReplicatedStorage.Remotes)
	Remotes = {
		-- Somente no Studio, sem argumentos em ambos os sentidos.
		RequestNetworkTest = "RequestNetworkTest", -- cliente → servidor
		NetworkTestConfirmed = "NetworkTestConfirmed", -- servidor → cliente

		-- Entrada & Menu
		RequestSelectSlot = "RequestSelectSlot",
		RequestCreateSlot = "RequestCreateSlot",
		RequestSkipTutorial = "RequestSkipTutorial",
		RequestSaveCustomization = "RequestSaveCustomization",

		-- Deck & Focus
		RequestUpdateDeck = "RequestUpdateDeck",
		RequestUnlockFocusNode = "RequestUnlockFocusNode",
		RequestChooseTalent = "RequestChooseTalent",

		-- Combate Estilo Expedition 33
		CombatStateUpdated = "CombatStateUpdated",
		CombatPlayerAction = "CombatPlayerAction",
		CombatEnemyPatternSeed = "CombatEnemyPatternSeed",
		CombatDefenseReport = "CombatDefenseReport",
		CombatQTEReport = "CombatQTEReport",
		CombatJuiceFeedback = "CombatJuiceFeedback",

		-- Grupo (1 a 4)
		PartyRequest = "PartyRequest", -- convidar, aceitar, pedir para entrar, sair
		PartyStateUpdated = "PartyStateUpdated",
		PartyQuickMessage = "PartyQuickMessage", -- só o número da frase pronta, nunca texto livre
		PartyVote = "PartyVote",

		-- Mundo & Captura
		RequestStartEncounter = "RequestStartEncounter",
		RequestThrowSealCard = "RequestThrowSealCard",
	},
}

return table.freeze(EventBusContract)
