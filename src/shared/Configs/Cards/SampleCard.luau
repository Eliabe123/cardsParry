--!strict
--[[
	Carta exemplo orientada a dados demonstrando:
	1. Nomenclatura segura para IP no Roblox (arquétipo anime sem violar marcas).
	2. Custo de Deck + Elemento + Classe para builds estratégicas.
	3. Árvore de Focus ramificada controlada pela % de compatibilidade (SyncRate).
]]

local CardTypes = require(script.Parent.Parent.Parent.Types.CardTypes)

local SampleCard: CardTypes.CardConfig = {
	CardId = "card_solar_striker_01",
	DisplayName = "Kaelen, Punho Solar",
	ArchetypeTag = "ShonenMartialArtist",
	Rarity = "Epic",
	DeckCost = 4,
	Element = "Fire",
	Class = "Duelist",
	BaseStats = {
		MaxHP = 420,
		Attack = 78,
		Defense = 45,
		Speed = 62,
	},
	FieldUtilityId = "utility_sprint_flame", -- +12% velocidade de corrida no mapa
	BaseSkills = {
		{
			SkillId = "skill_ember_rush",
			Name = "Sequência Incandescente",
			APCost = 2,
			Power = 110,
			BreakPower = 25,
			Element = "Fire",
			IsTrap = false,
			IsDomain = false,
			HasQTE = true,
			Description = "Combo rápido de 3 golpes. Acertar o QTE aplica Queimadura.",
		},
		{
			SkillId = "trap_solar_counter",
			Name = "Armadilha: Chama Refletora",
			APCost = 3,
			Power = 140,
			BreakPower = 40,
			Element = "Fire",
			IsTrap = true,
			IsDomain = false,
			HasQTE = false,
			Description = "Fica virada para baixo. Ative num golpe especial inimigo para anular e devolver dano de Fogo.",
		},
	},
	FocusTree = {
		{
			NodeId = "root_flame_body",
			Title = "Pulso Ardente",
			Description = "+10% de Ataque base e +10% de dano contra alvos em Queimadura.",
			Tier = "Root",
			MinSyncRate = 50,
			Prerequisites = {},
			PrerequisiteMode = "All",
			FocusPointCost = 1,
			EffectType = "StatBonus",
			EffectData = { AttackPercent = 0.10, BurnBonusDamage = 0.10 },
		},
		{
			NodeId = "branch_a_posture_breaker",
			Title = "Impacto Sísmico (Sync 70%+)",
			Description = "Skills de Fogo causam +35% de dano na barra de Postura (Break) e ampliam a janela de QTE em 15%.",
			Tier = "BranchA",
			MinSyncRate = 70,
			Prerequisites = { "root_flame_body" },
			PrerequisiteMode = "All",
			FocusPointCost = 2,
			EffectType = "QTEBonus",
			EffectData = { BreakMultiplier = 1.35, QTEWindowBonus = 0.15 },
		},
		{
			NodeId = "branch_b_parry_spark",
			Title = "Ressonância de Contra-Golpe (Sync 85%+)",
			Description = "Contra-Ataques após Parry Perfeito disparam uma onda de Fogo extra e geram +15 de Overdrive.",
			Tier = "BranchB",
			MinSyncRate = 85,
			Prerequisites = { "root_flame_body" },
			PrerequisiteMode = "All",
			FocusPointCost = 3,
			EffectType = "ParryBonus",
			EffectData = { ExtraFireWavePower = 65, BonusOverdriveGauge = 15 },
		},
		{
			NodeId = "apex_supernova_overdrive",
			Title = "Ápice: Despertar Supernova (Sync 95%+)",
			Description = "Desbloqueia o Overdrive exclusivo com Domínio Solar (+35% dano de Fogo por 3 turnos e Cut-in especial).",
			Tier = "Apex",
			MinSyncRate = 95,
			Prerequisites = { "branch_a_posture_breaker", "branch_b_parry_spark" },
			PrerequisiteMode = "Any",
			FocusPointCost = 5,
			EffectType = "OverdriveUnlock",
			EffectData = {
				OverdriveSkillId = "od_supernova_eclipse",
				DomainId = "domain_solar_flare",
			},
		},
	},
	-- Árvore completa custa 11. Com 9 pontos: A+B sem Ápice, ou um ramo + Ápice.
	MaxFocusPoints = 9,
	EvolvesTo = "card_solar_emperor_02",
	Visuals = {
		-- IDs placeholder para substituição pelas spritesheets em Pixel Art
		SpriteSheetId = "rbxassetid://0",
		PortraitId = "rbxassetid://0",
		ShinySpriteSheetId = "rbxassetid://0",
		FrameSize = Vector2.new(64, 64),
		DefaultFPS = 10,
	},
}

return table.freeze(SampleCard)
