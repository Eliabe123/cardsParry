--!strict
--[[
	Todos os números de balanceamento ficam aqui.
	[REGRA] = valor definido em docs/jogo/. [INICIAL] = ponto de partida, ajustar em playtest.
]]

local BalanceConfig = {
	NetworkTest = {
		MaxRequests = 2, -- [REGRA] planta #01, apenas para o botão de teste
		WindowSeconds = 1, -- [INICIAL]
	},
	ParryPrototype = {
		SessionDurationMs = 180000, -- [REGRA] planta #43
		NormalWindupMs = 700, -- [REGRA] planta #43
		DelayedWindupMs = 1100,
		DelayedPauseStartMs = 300, -- [INICIAL] pausa visível com o bloco no alto
		DelayedPauseEndMs = 750,
		FeintWindupMs = 1200,
		FeintAtMs = 500,
		FeintMotionMs = 240, -- [INICIAL] avanço curto seguido de recuo
		CounterMotionMs = 320,
		WarningFlashMs = 90, -- [INICIAL] aviso no início do preparo
		HitstopMs = 65, -- [REGRA] direção de arte
		ParryFeedbackMs = 240,
		MaxHealth = 100,
		HitDamage = 20,
		Audio = {
			-- Arquivos locais incluídos no Roblox.
			Warning = { Asset = "rbxasset://sounds/action_jump.mp3", Volume = 0.35, Speed = 0.85 },
			Parry = { Asset = "rbxasset://sounds/volume_slider.ogg", Volume = 0.6, Speed = 1.5 },
		},
	},
	Combat = {
		MinAP = 0, -- [REGRA]
		MaxAP = 9, -- [REGRA]
		StartingAP = 3, -- [INICIAL] igual à simulação
		OverdriveGaugeMax = 100,
		OverdriveGaugePerParry = 6, -- [INICIAL] simulação
		OverdriveGaugePerQTE = 10, -- [INICIAL] simulação
		FreeAimCost = 1, -- [REGRA]
		ParryAPGain = 1, -- [REGRA]
		BasicAttackAP = 2, -- [INICIAL] igual à simulação
		TurnStartAP = 1, -- [INICIAL] simulação
		FirstStrikeAP = 2, -- [INICIAL]
		FreeAimMaxShots = 3, -- [INICIAL] simulação
		FreeAimRepeatMultiplier = 0.7, -- [INICIAL] simulação
		CounterPowerPerParry = 30, -- [INICIAL] simulação
		FailedDodgeDamageMultiplier = 0.6, -- [INICIAL] simulação
		PerfectDodgePosture = 5, -- [INICIAL] simulação
		PerfectDodgesPerAP = 2, -- [INICIAL] simulação
		QTEMultiplier = 1.25, -- [INICIAL] simulação
		BreakDamageMultiplier = 1.5, -- [INICIAL] simulação
		DefenseConstant = 100, -- [INICIAL] dano = ATK * Potência/100 * 100/(100 + DEF)
		StatGrowthPerLevel = 0.04, -- [INICIAL] vida e ataque, jogador e inimigo
		IdleTurnSeconds = 60, -- [INICIAL] depois disso, ataque básico automático no PvE
		MaxVanguardsNormal = 1, -- [REGRA]
		MaxVanguardsBoss = 1, -- [REGRA] 2 só no update 2.1, jogando sozinho
	},

	Defense = {
		-- Janelas contadas ANTES do impacto. Esquiva dentro da janela do Parry = Esquiva Perfeita.
		-- TriesPerHit: toque cedo demais gasta a tentativa. Sem isso, apertar sem parar acertava 73%.
		TimingPresets = {
			Expedition = { ParryWindowMs = 150, DodgeWindowMs = 220, TriesPerHit = 1 }, -- [INICIAL] padrão
			Assisted = { ParryWindowMs = 350, DodgeWindowMs = 450, TriesPerHit = 2 }, -- [INICIAL] só na Jornada
		},
		LateGraceMs = 30, -- [INICIAL] folga depois do impacto, para tela de toque
		MinTelegraphMs = 500, -- [INICIAL] preparo mínimo de qualquer golpe
		MinHitSpacingMs = 500, -- [INICIAL] menos que isso vira reflexo puro no toque
		NetworkGraceMs = 400, -- [REGRA] atraso máximo do relatório no PvE
		NetworkGracePvPMs = 250, -- [INICIAL]
		PatternLeadMs = 600, -- [INICIAL] antecedência entre enviar o padrão e começar
		FutureToleranceMs = 50, -- [INICIAL] folga de relógio
	},

	-- Valores no nível do jogador. Feint = chance extra de o jogador ler o golpe errado
	Enemies = {
		CommonMob = { HP = 400, Posture = 90, HitDamage = 60, MinHits = 1, MaxHits = 3, Feint = 0 }, -- [INICIAL] simulação
		Boss1 = { HP = 1800, Posture = 300, HitDamage = 95, MinHits = 2, MaxHits = 4, Feint = 0 }, -- [INICIAL] simulação
		Boss2 = {
			HP = 2300,
			Posture = 300,
			HitDamage = 120,
			MinHits = 3,
			MaxHits = 5,
			Feint = 0.10,
		}, -- [INICIAL] simulação
		Boss3 = {
			HP = 2500,
			Posture = 300,
			HitDamage = 140,
			MinHits = 4,
			MaxHits = 6,
			Feint = 0.12,
		}, -- [INICIAL] simulação
	},

	Capture = {
		ChanceInBreak = { Common = 0.80, Rare = 0.50, Epic = 0.30 }, -- [INICIAL] simulação
		OutsideBreakMultiplier = 1 / 3, -- [INICIAL]
		FirstCaptureGuaranteed = true,
		StartingSeals = 10, -- [INICIAL]
		ShinyChance = 0.01, -- [INICIAL]
		TrackedSpeciesWeight = 5, -- [INICIAL] Rastro do Álbum
	},

	Progression = {
		LaunchMaxLevel = 20, -- [INICIAL]
		LevelsPerTalent = 2, -- [INICIAL]
		TalentChoices = 3, -- [REGRA]
	},

	-- docs/jogo/9-coop.md. Números medidos em scripts/coop_sim.py
	Coop = {
		MaxPlayers = 4, -- [REGRA]
		HPPerExtraPlayer = 0.8, -- [INICIAL] simulação
		PosturePerExtraPlayer = 0.8, -- [INICIAL] simulação
		ChooseSeconds = 20, -- [INICIAL]
		MissedTurnsToAway = 2, -- [INICIAL]
		RevivesPerPlayer = 1, -- [INICIAL] simulação
		ReviveHPFraction = 0.4, -- [INICIAL] simulação
		GroupCounterBonusPerExtra = 0.15, -- [INICIAL] simulação
		LastBreathAP = 1, -- [INICIAL] simulação
		-- XP e Gold fixos. Nunca multiplica chance de drop
		BondBonus = { [1] = 0, [2] = 0.10, [3] = 0.15, [4] = 0.20 }, -- [INICIAL] simulação
		MinActedFraction = 0.5, -- [INICIAL]
		JoinUntilTurn = 1, -- [REGRA]
		QuickMessageCooldownSeconds = 2, -- [INICIAL]
		ReferralMaxFriends = 10, -- [INICIAL]
		ReferralSeals = 5, -- [INICIAL]
	},

	Elite = {
		SpawnChance = 1 / 8, -- [INICIAL]
		GoldMultiplier = 2, -- [INICIAL]
		BonusSeals = 1, -- [INICIAL]
	},

	Server = {
		MaxPlayers = 20, -- [INICIAL]
		FriendSlots = 5, -- [INICIAL] configurar também no painel do Roblox
	},

	-- Precisão desumana só MARCA para análise. Nunca pune sozinha.
	ParryAudit = {
		MinSamples = 60, -- [INICIAL]
		SuspiciousStdDevMs = 6, -- [INICIAL]
	},

	Deck = {
		Size = 6, -- [REGRA]
		StartingCost = 12, -- [REGRA]
		MaxCost = 24, -- [REGRA]
	},

	SyncRate = {
		Min = 50, -- [REGRA]
		Max = 100, -- [REGRA]
		BranchA = 70, -- [REGRA]
		BranchB = 85, -- [REGRA]
		Apex = 95, -- [REGRA]
		StarterCard = 75, -- [INICIAL]
		MaxAffinityBonus = 10, -- [INICIAL]
		MaxFusionBonus = 10, -- [INICIAL]
		FusionBonusPerCopy = 1, -- [INICIAL]
		MaxWithBonus = 99, -- [INICIAL] 100 só de nascença
		-- Pesos somam 1000. Dentro da faixa, o sorteio é uniforme.
		RollWeights = {
			{ Min = 50, Max = 69, Weight = 550 },
			{ Min = 70, Max = 84, Weight = 300 },
			{ Min = 85, Max = 94, Weight = 120 },
			{ Min = 95, Max = 99, Weight = 27 },
			{ Min = 100, Max = 100, Weight = 3 },
		},
	},

	Pacts = {
		PactOfTheBlade = { RewardEchoes = 1.40 }, -- [REGRA]
		PactOfScarcity = { RewardDrop = 1.25 }, -- [REGRA]
		PactOfTheHunter = { RewardXP = 1.35, RewardEchoes = 1.35 }, -- [REGRA]
		PactOfOverload = { RewardEchoes = 1.30 }, -- [REGRA]
	},

	Abyss = {
		SoulLives = 3, -- [REGRA]
		UnbankedLootDropFraction = 0.5, -- [INICIAL]
		ExecutionMinLevel = 10, -- [INICIAL]
		SameRivalExecutionCooldownSeconds = 86400, -- [INICIAL]
		OblivionArrivalProtectionSeconds = 60, -- [INICIAL]
		HeirloomSlots = 1, -- [INICIAL]
	},

	FracturedSoul = {
		WinsToHealCrack = 10, -- [INICIAL]
	},

	Elements = {
		AdvantageMultiplier = 1.25, -- [INICIAL]
		DisadvantageMultiplier = 0.80, -- [INICIAL]
		-- Chave vence valor. Void não aparece: é neutro.
		StrongAgainst = {
			Water = "Fire",
			Fire = "Wind",
			Wind = "Earth",
			Earth = "Lightning",
			Lightning = "Water",
			Light = "Shadow",
			Shadow = "Light",
		},
	},

	HonorDuel = {
		Enabled = false, -- Só ligar depois da Issue #30 e da resposta do Roblox
		MinCards = 1, -- [REGRA]
		MaxCards = 3, -- [INICIAL]
		MaxItems = 2, -- [INICIAL]
		DurationChoicesSeconds = { 3600, 86400, 259200, 604800 }, -- [INICIAL]
		TimeLimitSeconds = 300, -- [INICIAL]
		RematchAtFraction = 0.5, -- [INICIAL]
	},

	PvP = {
		NormalizedLevel = 30, -- [INICIAL] Fila, Desafio e Duelo
		MaxLevelGapOpenWorld = 5, -- [INICIAL]
	},

	-- Quem perde nunca perde carta: o vencedor ganha uma cópia (docs/jogo/6-pvp.md)
	LootDeck = {
		Enabled = false, -- Só ligar depois da Issue #41
		MaxCards = 6,
		BaseChance = 0.10, -- [INICIAL]
		ChancePerMiss = 0.05, -- [INICIAL]
		MaxPerDay = 1, -- [INICIAL]
		SameRivalCooldownSeconds = 604800, -- [INICIAL]
	},

	Healing = {
		CampfireFlaskCharges = 2, -- [INICIAL]
	},

	Disconnect = {
		ForgivenessCooldownSeconds = 86400, -- [INICIAL] 1 queda perdoada por dia
	},

	GlobalCounter = {
		FlushIntervalSeconds = 60, -- [REGRA]
		FlushJitterSeconds = 15, -- [INICIAL] espalha os servidores no tempo
	},

	Monetization = {
		-- Roleta paga desligada até ComplianceService existir e ter sido testado.
		PaidSummonEnabled = false,

		-- Item aleatório pago: some para jogador restrito pelo PolicyService (docs/jogo/7-economia.md)
		DoubleDrop = {
			Enabled = false, -- Só ligar depois da Issue #20 aprovada
			ChanceMultiplier = 2,
			MaxChanceFromPass = 0.5, -- [INICIAL]
			FreeBuffSeconds = 3600, -- [INICIAL] Banquete do Caçador
			FreeBuffsPerDay = 1, -- [INICIAL]
		},
		-- Só valores fixos: XP e Gold (docs/jogo/7-economia.md)
		DoubleGains = {
			Enabled = false,
			Multiplier = 2,
		},
		MaxCombinedDropMultiplier = 3, -- [INICIAL] passe + Pactos + modo + Rank
	},
}

return table.freeze(BalanceConfig)
