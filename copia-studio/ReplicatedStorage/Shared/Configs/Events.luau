--!strict
-- Catálogo de eventos internos do servidor. Cada evento tem UM dono (quem faz claim e emite).
return table.freeze({
	PlayerDataLoaded = "PlayerDataLoaded", CardCreated = "CardCreated", CardCaptured = "CardCaptured",
	CombatStarted = "CombatStarted", CombatEnded = "CombatEnded", BossDefeated = "BossDefeated",
	PerfectParryLanded = "PerfectParryLanded", FocusNodeUnlocked = "FocusNodeUnlocked",
	TalentChosen = "TalentChosen", PartyChanged = "PartyChanged", ContractFinished = "ContractFinished",
	LevelUp = "LevelUp", NetworkTest = "NetworkTest", DayChanged = "DayChanged",
})
