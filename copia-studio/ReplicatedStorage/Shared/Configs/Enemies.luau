--!strict
-- Inimigos: mobs são as próprias cartas do mapa; Bosses são versões grandes de cartas.
-- Combos dos Bosses escritos à mão. Cada golpe: gap = pausa antes do golpe (ms), kind = Normal | Delayed | Special,
-- delay = atraso extra do impacto em golpe Delayed, fake = finta (falso aviso) antes do golpe real.
-- Cada fase tem o seu compasso e só usa os combos dela. first = o primeiro combo da fase: mostra a novidade com menos golpes
-- e machuca menos (BalanceConfig, Combat.FirstLook). Quem escolhe é CombatService.pickCombo.
export type HitDef = { gap: number, kind: string, delay: number?, fake: number? }
local E = {}
E.Bosses = {
	boss1 = {
		id = "boss1", species = "forjao", name = { pt = "Ferrabrasa Ancião", en = "Elder Ferrabrasa" }, tier = "Boss1", level = 5, needLevel = 1, needBoss = nil, scale = 2.2,
		element = "Fire", rewards = { gold = 200, xp = 220, seal = 3 }, drop = nil,
		combos = {
			{ { gap = 1000, kind = "Normal" }, { gap = 1000, kind = "Normal" } },
			{ { gap = 900, kind = "Normal" }, { gap = 900, kind = "Normal" }, { gap = 1200, kind = "Normal" } },
			{ { gap = 600, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 1100, kind = "Delayed", delay = 350 } }, -- três marteladas e a que ele segura
			{ { gap = 900, kind = "Normal" }, { gap = 700, kind = "Normal" }, { gap = 1000, kind = "Delayed", delay = 350 } },
			{ { gap = 800, kind = "Normal" }, { gap = 1000, kind = "Delayed", delay = 350 }, { gap = 900, kind = "Normal" } },
			{ { gap = 500, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 500, kind = "Normal" } }, -- martelo sem pausa
		},
		phases = {
			{ below = 1.0, combos = { 1, 2 } },
			{ below = 0.66, combos = { 4, 5 }, first = { { gap = 900, kind = "Normal" }, { gap = 1000, kind = "Delayed", delay = 350 } }, line = { pt = "A fornalha puxa o ar!", en = "The furnace draws a breath!" } },
			{ below = 0.33, combos = { 3, 6 }, first = { { gap = 500, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 500, kind = "Normal" } }, line = { pt = "Agora é no ritmo do martelo!", en = "Now we go at the hammer's pace!" } },
		},
	},
	boss2 = {
		id = "boss2", species = "tocaia", name = { pt = "Gravorn Rastejante", en = "Creeping Gravorn" }, tier = "Boss2", level = 9, needLevel = 6, needBoss = "boss1", scale = 2.2,
		element = "Earth", rewards = { gold = 340, xp = 520, seal = 4 }, drop = "tocaia",
		combos = {
			{ { gap = 800, kind = "Normal" }, { gap = 900, kind = "Delayed", delay = 380 }, { gap = 800, kind = "Normal", fake = 450 } },
			{ { gap = 700, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 1500, kind = "Normal" }, { gap = 500, kind = "Normal" } }, -- passo duplo: dois colados, silêncio, dois colados
			{ { gap = 900, kind = "Normal" }, { gap = 700, kind = "Normal" }, { gap = 550, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 900, kind = "Special" } }, -- bote que acelera
			{ { gap = 900, kind = "Normal", fake = 450 }, { gap = 600, kind = "Normal" }, { gap = 600, kind = "Normal" } },
			{ { gap = 700, kind = "Normal" }, { gap = 700, kind = "Normal" }, { gap = 900, kind = "Delayed", delay = 420 }, { gap = 600, kind = "Normal" } },
			{ { gap = 700, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 1500, kind = "Special" } }, -- dois passos, silêncio e o bote
			{ { gap = 900, kind = "Normal", fake = 450 }, { gap = 500, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 900, kind = "Delayed", delay = 420 }, { gap = 900, kind = "Special" } },
		},
		phases = {
			{ below = 1.0, combos = { 1, 4, 5 }, first = { { gap = 800, kind = "Normal" }, { gap = 900, kind = "Normal", fake = 450 } } },
			{ below = 0.66, combos = { 2, 6 }, first = { { gap = 700, kind = "Normal" }, { gap = 1500, kind = "Special" } }, line = { pt = "O chão está com fome.", en = "The ground is hungry." } },
			{ below = 0.33, combos = { 3, 7 }, first = { { gap = 900, kind = "Normal" }, { gap = 700, kind = "Normal" }, { gap = 550, kind = "Normal" } }, line = { pt = "Ela conhece cada passo seu.", en = "It knows your every step." } },
		},
	},
	boss3 = {
		id = "boss3", species = "ventania", name = { pt = "Aquilão Coroado", en = "High Aquilão" }, tier = "Boss3", level = 14, needLevel = 10, needBoss = "boss2", scale = 2.0,
		element = "Wind", rewards = { gold = 520, xp = 980, seal = 5 }, drop = "ventania",
		combos = {
			{ { gap = 700, kind = "Normal" }, { gap = 600, kind = "Normal", fake = 420 }, { gap = 800, kind = "Delayed", delay = 450 }, { gap = 700, kind = "Normal" } },
			{ { gap = 700, kind = "Normal", fake = 450 }, { gap = 700, kind = "Delayed", delay = 400 }, { gap = 600, kind = "Normal" }, { gap = 900, kind = "Special" }, { gap = 700, kind = "Normal", fake = 400 } },
			{ { gap = 600, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 2000, kind = "Delayed", delay = 430 }, { gap = 900, kind = "Special" } }, -- o olho: silêncio, e a que ele segura
			{ { gap = 600, kind = "Normal" }, { gap = 600, kind = "Normal" }, { gap = 600, kind = "Normal" }, { gap = 900, kind = "Normal", fake = 420 } },
			{ { gap = 600, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 1500, kind = "Normal" }, { gap = 500, kind = "Normal" } }, -- rajada de três, silêncio, dois
			{ { gap = 600, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 1500, kind = "Special" }, { gap = 500, kind = "Normal" } },
			{ { gap = 600, kind = "Normal" }, { gap = 2000, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 500, kind = "Normal" } }, -- um golpe, o olho, e o resto do furacão
		},
		phases = {
			{ below = 1.0, combos = { 1, 4, 2 } },
			{ below = 0.66, combos = { 5, 6 }, first = { { gap = 600, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 500, kind = "Normal" } }, line = { pt = "Segure o chapéu!", en = "Hold on to your hat!" } },
			{ below = 0.33, combos = { 3, 7 }, first = { { gap = 600, kind = "Normal" }, { gap = 2000, kind = "Normal" } }, line = { pt = "Silêncio. É o olho do furacão.", en = "Quiet. This is the eye of the storm." } },
		},
	},
}
E.BossOrder = { "boss1", "boss2", "boss3" }
-- Criatura do mapa acompanha quem chega perto: fica 1 nível abaixo dele, nunca menos que o dela nem mais que o teto da área.
-- Sem teto (criatura de contrato), o nível é fixo.
function E.wildLevel(base: number, top: number?, playerLevel: number): number
	return if top then math.clamp(playerLevel - 1, base, math.max(base, top)) else base
end
-- Fraca demais para a pessoa: corre de medo em vez de atacar
function E.isWeak(level: number, playerLevel: number): boolean return playerLevel - level >= 5 end
-- Quem pode enfrentar cada Boss. Devolve ok e o motivo ("level" ou "previous").
function E.canFace(bossId: string, level: number, bossWins: { [string]: number }): (boolean, string?)
	local def = E.Bosses[bossId]
	if not def then return false, "unknown" end
	if level < def.needLevel then return false, "level" end
	if def.needBoss and (bossWins[def.needBoss] or 0) < 1 then return false, "previous" end
	return true, nil
end
-- Os 6 modificadores de Elite. Elite nova exige só uma linha aqui: a luta, a aura, o rótulo e o botão leem estes campos.
-- shield = escudo (fração da vida) · extraHits = golpes a mais por combo · thirst = cura (fração da vida) a cada golpe que entra
-- from = nível em que ela começa a aparecer no mapa: uma novidade de cada vez, até o último Chefe
-- reflect = fração devolvida do dano que veio do elemento dela · fury = dano a mais por rodada · tricky = fintas e golpes atrasados
export type EliteDef = { pt: string, en: string, color: Color3, from: number, tip: { pt: string, en: string }, shield: number?, extraHits: number?, thirst: number?, reflect: number?, fury: number?, tricky: boolean? }
E.Elites = {
	Armored = { pt = "Blindada", en = "Armored", color = Color3.fromRGB(150, 175, 205), from = 5, shield = 0.3, tip = { pt = "Tem um escudo. Quebre antes de ferir.", en = "It has a shield. Break it first." } },
	Swift = { pt = "Veloz", en = "Swift", color = Color3.fromRGB(120, 235, 200), from = 3, extraHits = 1, tip = { pt = "Bate uma vez a mais em cada combo.", en = "Lands one extra hit in every combo." } },
	Thirsty = { pt = "Sedenta", en = "Thirsty", color = Color3.fromRGB(215, 60, 95), from = 3, thirst = 0.04, tip = { pt = "Cura a cada golpe que você deixa passar.", en = "Heals on every hit you let through." } },
	Reflective = { pt = "Refletora", en = "Reflective", color = Color3.fromRGB(175, 130, 255), from = 9, reflect = 0.3, tip = { pt = "Devolve parte dos golpes do elemento dela. Troque a carta.", en = "Bounces back part of hits of its own element. Swap cards." } },
	Furious = { pt = "Furiosa", en = "Furious", color = Color3.fromRGB(255, 120, 45), from = 7, fury = 0.15, tip = { pt = "Fica mais forte a cada turno. Seja rápido.", en = "Grows stronger every turn. Be quick." } },
	Treacherous = { pt = "Traiçoeira", en = "Treacherous", color = Color3.fromRGB(170, 215, 70), from = 11, tricky = true, tip = { pt = "Finge e atrasa os golpes. Olhe bem.", en = "Feints and delays its hits. Watch closely." } },
} :: { [string]: EliteDef }
E.EliteOrder = { "Swift", "Thirsty", "Armored", "Furious", "Reflective", "Treacherous" } -- na ordem em que aparecem
-- os poderes que já existem para quem tem este nível
function E.elitesFor(level: number): { string }
	local out = {}
	for _, id in E.EliteOrder do if (E.Elites[id].from or 1) <= level then table.insert(out, id) end end
	return out
end
return E
