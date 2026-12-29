--!strict
-- Todos os números de balanceamento. [REGRA] = docs do jogo, [INICIAL] = ajustar em playtest.
local B = {
	Net = { MaxRequests = 8, WindowSeconds = 1 },
	Combat = {
		MaxAP = 9, StartingAP = 3, TurnStartAP = 1, BasicAttackAP = 2, FirstStrikeAP = 2, AmbushDelay = 2,
		FreeAimCost = 1, FreeAimMaxShots = 3, FreeAimRepeatMultiplier = 0.7,
		ParryAPGain = 1, PerfectDodgesPerAP = 2, PerfectDodgePosture = 5, ParryPosture = 8,
		OverdriveMax = 100, OverdrivePerParry = 6, OverdrivePerQTE = 10,
		FailedDodgeDamageMultiplier = 0.6, QTEMultiplier = 1.25, BreakDamageMultiplier = 1.5,
		DefenseConstant = 100, StatGrowthPerLevel = 0.04, IdleTurnSeconds = 60,
		FirstLook = 0.5, -- dano do combo que mostra a novidade de uma fase do Chefe
		StageScene = 2.1, -- segundos da cena em que o Chefe muda de fase
		BreakTurns = 1, CounterPowerPerParry = 30, WeaknessPosture = 18, AimPosture = 10,
		TutorialHP = 0.64, CalmUntil = 3, HeatFrom = 20, HeatStep = 0.05, HeatMax = 1, FlaskCharges = 2, FlaskHealFraction = 0.35, TrainerBaseHP = 220, TrainerBaseATK = 60, TrainerDEF = 20, CardATKScale = 3, CardHPScale = 2, CardDEFScale = 2, MarkDamage = 1.10, BoonDamage = 1.30, SparkDamage = 1.10, SupportStrike = 70, GritHP = 0.20, GritATK = 0.15, GritMax = 20, MendHeal = 0.20, WallShield = 0.16, VanguardShareOfHit = 0.5, ReactionMultiplier = 1.35, ReactionPosture = 15, QTEWindowMs = 220, QTEDurationMs = 1600, SwapAP = 0, TrapCost = 2, OverdrivePower = 2.4, PostureRegenFraction = 0.05, StyleXPBonus = 0.08,
	},
	-- passivas de classe: valem para qualquer carta do deck, uma vez por classe [INICIAL]
	Passives = { ThickSkin = 0.94, ParryStreakStep = 0.04, ParryStreakMax = 5, ElementalFocus = 1.10, WarmthHeal = 0.03 },
	Defense = {
		Presets = {
			Standard = { ParryWindowMs = 150, DodgeWindowMs = 220, TriesPerHit = 1 },
			Assisted = { ParryWindowMs = 350, DodgeWindowMs = 450, TriesPerHit = 2 },
		},
		First = { Ms = 120, Wins = 8 }, -- quem está começando tem Ms a mais em cada defesa; a folga some sozinha, um pedaço a cada vitória, até a Wins-ésima
		LateGraceMs = 30, MinTelegraphMs = 500, MinHitSpacingMs = 500,
		-- NetworkGraceMs: quanto o servidor espera a resposta depois do golpe. Cobre ida e volta de até 1 s (celular em rede ruim)
		NetworkGraceMs = 1000, PatternLeadMs = 600, FutureToleranceMs = 50,
	},
	-- Domínio: muda a arena por algumas rodadas. Fogo: dano do grupo; Água: vida por turno; Raio: força do raio por golpe defendido; Vento: ms a mais de janela; Terra: dano sofrido. Scene: segundos que o golpe dele espera a arena mudar
	Domain = { AP = 2, Turns = 3, Scene = 1.6, Power = 110, Posture = 10, Fire = 1.20, Water = 0.04, Lightning = 18, Wind = 25, Earth = 0.70 },
	Enemies = {
		Memory = { HP = 10000, Posture = 160, HitDamage = 20 }, -- Chefe da Memória do Dia
		-- LateHit: o golpe base depois das 3 primeiras vitórias (com o Supremo ligado). O desenho pedia 36; com 36 só 10% das lutas de
		-- quem começa passavam abaixo de 30% da vida (alvo 20 a 30%). 46 dá uns 17%, com vitória acima de 90%
		CommonMob = { HP = 1650, Posture = 90, HitDamage = 30, LateHit = 46, MinHits = 1, MaxHits = 3, Feint = 0, GrowHP = 0.045, GrowHit = 0.07 },
		Boss1 = { HP = 10500, Posture = 300, HitDamage = 18, MinHits = 2, MaxHits = 4, Feint = 0 },
		Boss2 = { HP = 11500, Posture = 300, HitDamage = 53, MinHits = 3, MaxHits = 5, Feint = 0.10 },
		Boss3 = { HP = 14000, Posture = 300, HitDamage = 70, MinHits = 4, MaxHits = 6, Feint = 0.12 },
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
		MinActedFraction = 0.5, QuickMessageCooldownSeconds = 2, IntroSeconds = 9, ReferralSeals = 5,
	},
	-- Sequência: cada vitória seguida no mapa deixa as criaturas mais bravas e o prêmio maior. Perder ou descansar na fogueira zera
	Streak = { FromLevel = 3, Hit = 0.12, XP = 0.01, Gold = 0.02, Max = 20 },
	Elite = { SpawnChance = 1 / 8, GoldMultiplier = 2, BonusSeals = 1, HP = 1.35, Hit = 1.25, XP = 1.5 }, -- o que cada Elite muda fica em Configs/Enemies (Elites)
	Deck = { Size = 6, StartingCost = 12, MaxCost = 24, StrongBond = 1.5 },
	-- Prêmio raro de vitória (docs/jogo/7-economia.md): a tela mostra estas mesmas chances. Rank alto ajuda; passe e Banquete dobram; juntos nunca passam de MaxMult nem de MaxChance
	Drops = {
		mob = { card = 0.03 }, elite = { card = 0.08, relic = 0.05 }, boss = { relic = 0.10 },
		RankMult = { 1, 1.1, 1.2, 1.3, 1.4, 1.5 }, MaxMult = 3, MaxChance = 0.5, RepeatGold = 90,
	},
	-- Materiais: caem sempre (nada de sorte) do elemento do inimigo; ficam na bolsa e só descansar guarda
	Materials = { mob = 1, elite = 2, boss = 5, OilCost = 3 },
	Feast = { Minutes = 60 }, -- Banquete do Caçador: 1 vez por dia, grátis, dobra a chance do prêmio raro
	Album = { Goals = { { n = 5, seals = 5 }, { n = 10, title = "colecionador" }, { n = 15, cosmetic = "manto" }, { n = 20, frame = "dourada" } } },
	Referral = { Seals = 5, Max = 10, Emote = "danca" },
	-- O Supremo (flag Supreme). Antes a barra enchia 6 por Parry e zerava a cada luta: nas 10 primeiras ninguém a via cheia.
	-- Agora tudo enche, e o que sobra vai para a próxima luta (slot.stats.surge). Desligada, valem os números de Combat
	-- O desenho pedia 14/12/6/18/10/8/20; medido nos robôs dava 1,5 Supremo por luta comum e 7 contra Chefe (alvo: 1 e 3 a 4)
	Supreme = { Parry = 10, Perfect = 8, Dodge = 3, QTE = 11, Basic = 5, Hit = 4, Break = 12, Power = 2.6,
		VsBoss = 0.55, -- contra Chefe enche menos: a luta dura três vezes mais
		-- vida a mais com o Supremo ligado: a criatura comum (a luta média caía para meio minuto) e o Chefe (ficava mais curto e mais fácil)
		MobHP = 1.2, BossHP = 1.08,
		Scene = 2.3, -- segundos que o servidor segura o golpe do inimigo enquanto a cena passa
		CritMs = 70, Crit = 1.45, -- "NA MOSCA!": o miolo da faixa verde do QTE bate mais que o verde (1,25)
	},
	-- Por um Fio: depois de From vitórias, a 1ª vez na luta com a vida abaixo de Below dá Supremo, e vencer paga XP a mais
	Thread = { From = 3, Below = 0.3, Surge = 50, XP = 1.3 },
	-- Primeira luta: o 1º inimigo ensina a Esquiva (um golpe por vez) e cai em 3 ataques; o 2º ensina Parry, técnica, Break e captura
	Lesson = { First = "gotinha", Second = "pluma", FirstHP = 0.16, FirstHit = 0.6, SecondPosture = 0.6, WaitTurns = 5, FallSeconds = 1.1, EnterSeconds = 1.2, SealBelow = 0.45,
		-- com o Supremo ligado, o 2º inimigo não passa destes pisos (fração da vida): antes do Supremo, no golpe dele, e nos Grace turnos seguintes
		-- (1 de vida: há tempo de ver o Selo dourado). SurgeTurn = turno da 2ª onda em que a barra enche, se nenhuma técnica saiu antes. SealAtTurn = a partir deste turno o Selo abre mesmo sem Supremo
		BeforeSupreme = 0.3, SupremeFloor = 0.15, Grace = 2, SurgeTurn = 4, SealAtTurn = 9, FinishSeconds = 1.6 },
	Pouch = { Loss = 0.5 }, -- parte da bolsa que se perde ao desistir depois de uma derrota
	-- efeitos dos galhos de Focus (Logic/Focus conta os mesmos números no texto)
	Focus = { EnterHeal = 0.10, FirstTechPosture = 10, InstinctDamage = 1.25, WallShield = 0.25, FurySecondHit = 0.5 },
	Relics = { LearnWins = 15, MaxLearned = 2 }, -- vitórias com a relíquia equipada até a passiva poder ir para uma carta
	Field = { Speed = 1.10, Gather = 1.10 }, -- cartas do deck que ajudam no mapa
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
	-- ===== Obra C: save, loja e operação =====
	Daily = { Gold = 300, Seals = 3, BoardSize = 5, RefreshSeconds = 60 }, -- Memória do Dia: prêmio da 1ª vitória; linhas do placar; de quanto em quanto tempo ele é lido
	Passes = { BackpackCards = 80, GainsMultiplier = 2 }, -- Mochila+: cartas a mais na coleção; Ganhos 2x
	-- Mapa vivo (obra B2). CrowdFrom = daí em diante, cada pessoa na área abre mais CrowdStep de vaga, até CrowdMax.
	-- SwapDistance = a esta distância de todo mundo uma criatura pode ser trocada sem ninguém ver.
	Map = { CrowdFrom = 2, CrowdStep = 0.6, CrowdMax = 11, SwapDistance = 75, SleepChance = 0.45, RadarRange = 220 },
}
return table.freeze(B)
