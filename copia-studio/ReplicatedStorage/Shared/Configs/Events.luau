--!strict
-- Catálogo de eventos internos do servidor. Cada evento tem UM dono (quem faz claim e emite).
return table.freeze({
	PlayerDataLoaded = "PlayerDataLoaded", CardCreated = "CardCreated", CardCaptured = "CardCaptured",
	CombatStarted = "CombatStarted", CombatEnded = "CombatEnded", BossDefeated = "BossDefeated",
	PerfectParryLanded = "PerfectParryLanded", FocusNodeUnlocked = "FocusNodeUnlocked",
	TalentChosen = "TalentChosen", PartyChanged = "PartyChanged", ContractFinished = "ContractFinished",
	LevelUp = "LevelUp", NetworkTest = "NetworkTest", DayChanged = "DayChanged",
	GoldFlow = "GoldFlow", -- (player, delta, source) dono: DataService
	SlotChanged = "SlotChanged", -- (player, slotId) dono: DataService. Trocou de aventura
	PastChosen = "PastChosen", -- (player, past) dono: StoryService
	RareDrop = "RareDrop", -- (player, kind, id, paidOrigin) dono: CombatService
	FriendLevel = "FriendLevel", -- (player, npc, level) dono: StoryService
})
