--!strict
-- Todos os números de balanceamento. [REGRA] = docs do jogo, [INICIAL] = ajustar em playtest.
local B = {
	Net = { MaxRequests = 8, WindowSeconds = 1 },
	Combat = {
		MaxAP = 9, StartingAP = 3, TurnStartAP = 1, BasicAttackAP = 2, FirstStrikeAP = 2,
		FreeAimCost = 1, FreeAimMaxShots = 3, FreeAimRepeatMultiplier = 0.7,
		ParryAPGain = 1, PerfectDodgesPerAP = 2, PerfectDodgePosture = 5, ParryPosture = 8,
		OverdriveMax = 100, OverdrivePerParry = 6, OverdrivePerQTE = 10,
		FailedDodgeDamageMultiplier = 0.6, QTEMultiplier = 1.25, BreakDamageMultiplier = 1.5,
		DefenseConstant = 100, StatGrowthPerLevel = 0.04, IdleTurnSeconds = 60,
		BreakTurns = 1, CounterPowerPerParry = 30, WeaknessPosture = 18, AimPosture = 10,
		TutorialHP = 0.64, HeatFrom = 20, HeatStep = 0.05, HeatMax = 1, FlaskCharges = 2, FlaskHealFraction = 0.35, TrainerBaseHP = 220, TrainerBaseATK = 60, TrainerDEF = 20, CardATKScale = 3, CardHPScale = 2, CardDEFScale = 2, MarkDamage = 1.10, BoonDamage = 1.30, SparkDamage = 1.10, SupportStrike = 70, GritHP = 0.20, GritMax = 5, MendHeal = 0.20, WallShield = 0.16, VanguardShareOfHit = 0.5, ReactionMultiplier = 1.35, ReactionPosture = 15, QTEWindowMs = 220, QTEDurationMs = 1600, SwapAP = 0, TrapCost = 2, OverdrivePower = 2.4, PostureRegenFraction = 0.05, StyleXPBonus = 0.08,
	},
	-- passivas de classe: valem para qualquer carta do deck, uma vez por classe [INICIAL]
	Passives = { ThickSkin = 0.94, ParryStreakStep = 0.04, ParryStreakMax = 5, ElementalFocus = 1.10, WarmthHeal = 0.03 },
	Defense = {
		Presets = {
			Standard = { ParryWindowMs = 150, DodgeWindowMs = 220, TriesPerHit = 1 },
			Assisted = { ParryWindowMs = 350, DodgeWindowMs = 450, TriesPerHit = 2 },
		},
		LateGraceMs = 30, MinTelegraphMs = 500, MinHitSpacingMs = 500,
		NetworkGraceMs = 400, PatternLeadMs = 600, FutureToleranceMs = 50,
	},
	Enemies = {
		CommonMob = { HP = 1650, Posture = 90, HitDamage = 30, MinHits = 1, MaxHits = 3, Feint = 0, GrowHP = 0.045, GrowHit = 0.07 },
		Boss1 = { HP = 10500, Posture = 300, HitDamage = 18, MinHits = 2, MaxHits = 4, Feint = 0 },
		Boss2 = { HP = 11500, Posture = 300, HitDamage = 48, MinHits = 3, MaxHits = 5, Feint = 0.10 },
		Boss3 = { HP = 14000, Posture = 300, HitDamage = 55, MinHits = 4, MaxHits = 6, Feint = 0.12 },
	},
	Capture = {
		ChanceInBreak = { Common = 0.80, Rare = 0.50, Epic = 0.30 },
		OutsideBreakMultiplier = 1 / 3, FirstCaptureGuaranteed = true,
		StartingSeals = 10, ShinyChance = 0.01, TrackedSpeciesWeight = 5,
	},
	Progression = { MaxLevel = 20, LevelsPerTalent = 2, TalentChoices = 3, XPBase = 125, XPGrowth = 1.22 },
	Coop = {
		MaxPlayers = 4, HPPerExtraPlayer = 0.8, PosturePerExtraPlayer = 0.8, ChooseSeconds = 20,
		MissedTurnsToAway = 2, JoinUntilTurn = 1, RevivesPerPlayer = 1, ReviveHPFraction = 0.4,
		GroupCounterBonusPerExtra = 0.15, LastBreathAP = 1,
		BondBonus = { [1] = 0, [2] = 0.10, [3] = 0.15, [4] = 0.20 },
		MinActedFraction = 0.5, QuickMessageCooldownSeconds = 2, ReferralSeals = 5,
	},
	-- Sequência: cada vitória seguida no mapa deixa as criaturas mais bravas e o prêmio maior. Perder ou descansar na fogueira zera
	Streak = { FromLevel = 3, Hit = 0.12, XP = 0.01, Gold = 0.02, Max = 20 },
	Elite = { SpawnChance = 1 / 8, GoldMultiplier = 2, BonusSeals = 1, HP = 1.35, Hit = 1.25, XP = 1.5, FuryStep = 0.15, ThirstHeal = 0.04 },
	Deck = { Size = 6, StartingCost = 12, MaxCost = 24, StrongBond = 1.5 },
	ParryAudit = { MinSamples = 60, SuspiciousStdDevMs = 6 },
	HonorDuel = { Enabled = false }, LootDeck = { Enabled = false },
	SyncRate = {
		Min = 50, Max = 100, BranchA = 70, BranchB = 85, Apex = 95, StarterCard = 75,
		MaxAffinityBonus = 10, MaxFusionBonus = 10, FusionBonusPerCopy = 1, MaxWithBonus = 99,
		RollWeights = {
			{ Min = 50, Max = 69, Weight = 550 }, { Min = 70, Max = 84, Weight = 300 },
			{ Min = 85, Max = 94, Weight = 120 }, { Min = 95, Max = 99, Weight = 27 },
			{ Min = 100, Max = 100, Weight = 3 },
		},
	},
	Elements = {
		AdvantageMultiplier = 1.25, DisadvantageMultiplier = 0.80,
		StrongAgainst = { Water = "Fire", Fire = "Wind", Wind = "Earth", Earth = "Lightning", Lightning = "Water" },
	},
	Style = { Ranks = { "D", "C", "B", "A", "S", "SS" }, Steps = { 0, 40, 110, 210, 340, 500 }, ParryPoints = 14, PerfectPoints = 18, CounterPoints = 30, HitPenalty = 30, HitLoss = 0.2, CommonGain = 2.2, XPBonusPerRank = 0.08 },
	Economy = { XPPerMob = 38, StartingGold = 100, GoldPerMob = 25, GoldPerBoss = 200, Prices = { seal = 40, oil = 60, sling = 250, bow = 250, relic = 180 }, MealMinutes = 30, FlaskRefillPrice = 0, TalentSwapPrice = 150 },
	Inventory = { MaxCards = 120, MaxMaterials = 99 },
	World = { MaxElites = 3, MobRespawnSeconds = 25, DayLengthSeconds = 600, NpcActiveRadius = 160 },
	Monetization = { PaidSummonEnabled = false, DoubleDrop = { Enabled = false, ChanceMultiplier = 2, MaxChance = 0.5 }, DoubleGains = { Enabled = false, Multiplier = 2 } },
}
return table.freeze(B)
