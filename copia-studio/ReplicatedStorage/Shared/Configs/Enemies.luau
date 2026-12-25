--!strict
-- Inimigos: mobs são as próprias cartas do mapa; Bosses são versões grandes de cartas.
-- Combos dos Bosses escritos à mão. Cada golpe: gap = pausa antes do golpe (ms), kind = Normal | Delayed | Special,
-- delay = atraso extra do impacto em golpe Delayed, fake = finta (falso aviso) antes do golpe real.
export type HitDef = { gap: number, kind: string, delay: number?, fake: number? }
local E = {}
E.Bosses = {
	boss1 = {
		id = "boss1", species = "forjao", name = { pt = "Forjão Ancião", en = "Elder Forgehorn" }, tier = "Boss1", level = 5, needLevel = 1, needBoss = nil, scale = 2.2,
		element = "Fire", rewards = { gold = 200, xp = 220, seal = 3 }, drop = nil,
		combos = {
			{ { gap = 900, kind = "Normal" }, { gap = 900, kind = "Normal" } },
			{ { gap = 800, kind = "Normal" }, { gap = 800, kind = "Normal" }, { gap = 1000, kind = "Normal" } },
			{ { gap = 700, kind = "Normal" }, { gap = 900, kind = "Normal" }, { gap = 700, kind = "Normal" }, { gap = 1100, kind = "Delayed", delay = 350 } },
			{ { gap = 900, kind = "Normal" }, { gap = 600, kind = "Normal" }, { gap = 600, kind = "Normal" } },
			{ { gap = 800, kind = "Normal" }, { gap = 1000, kind = "Delayed", delay = 350 }, { gap = 700, kind = "Normal" } },
			{ { gap = 600, kind = "Normal" }, { gap = 600, kind = "Normal" }, { gap = 600, kind = "Normal" }, { gap = 600, kind = "Normal" } },
		},
		phases = { { below = 1.0, combos = { 1, 2 } }, { below = 0.66, combos = { 2, 4, 5 }, line = { pt = "A fornalha acordou!", en = "The furnace woke up!" } }, { below = 0.33, combos = { 3, 4, 6 }, line = { pt = "Agora é no ritmo do martelo!", en = "Now we go at the hammer's pace!" } } },
	},
	boss2 = {
		id = "boss2", species = "tocaia", name = { pt = "Tocaia Rastejante", en = "Creeping Burrowmaw" }, tier = "Boss2", level = 9, needLevel = 6, needBoss = "boss1", scale = 2.2,
		element = "Earth", rewards = { gold = 340, xp = 520, seal = 4 }, drop = "tocaia",
		combos = {
			{ { gap = 800, kind = "Normal" }, { gap = 900, kind = "Delayed", delay = 380 }, { gap = 800, kind = "Normal", fake = 450 } },
			{ { gap = 700, kind = "Normal" }, { gap = 700, kind = "Normal", fake = 500 }, { gap = 900, kind = "Delayed", delay = 420 }, { gap = 800, kind = "Normal" } },
			{ { gap = 800, kind = "Normal" }, { gap = 900, kind = "Special" }, { gap = 700, kind = "Normal" }, { gap = 800, kind = "Delayed", delay = 400 }, { gap = 700, kind = "Normal", fake = 400 } },
			{ { gap = 900, kind = "Normal", fake = 450 }, { gap = 600, kind = "Normal" }, { gap = 600, kind = "Normal" } },
			{ { gap = 700, kind = "Normal" }, { gap = 700, kind = "Normal" }, { gap = 900, kind = "Delayed", delay = 420 }, { gap = 600, kind = "Normal" } },
			{ { gap = 800, kind = "Special" }, { gap = 700, kind = "Normal" }, { gap = 800, kind = "Normal", fake = 400 } },
			{ { gap = 600, kind = "Normal" }, { gap = 600, kind = "Normal" }, { gap = 900, kind = "Normal", fake = 500 }, { gap = 600, kind = "Normal" }, { gap = 900, kind = "Special" } },
		},
		phases = { { below = 1.0, combos = { 1, 4, 5 } }, { below = 0.66, combos = { 2, 5, 6 }, line = { pt = "O chão está com fome.", en = "The ground is hungry." } }, { below = 0.33, combos = { 3, 6, 7 }, line = { pt = "Ela conhece cada passo seu.", en = "It knows your every step." } } },
	},
	boss3 = {
		id = "boss3", species = "ventania", name = { pt = "Ventania Coroada", en = "Crowned Storm" }, tier = "Boss3", level = 14, needLevel = 10, needBoss = "boss2", scale = 2.0,
		element = "Wind", rewards = { gold = 520, xp = 980, seal = 5 }, drop = "ventania",
		combos = {
			{ { gap = 700, kind = "Normal" }, { gap = 600, kind = "Normal", fake = 420 }, { gap = 800, kind = "Delayed", delay = 450 }, { gap = 700, kind = "Normal" } },
			{ { gap = 700, kind = "Normal", fake = 450 }, { gap = 700, kind = "Delayed", delay = 400 }, { gap = 600, kind = "Normal" }, { gap = 900, kind = "Special" }, { gap = 700, kind = "Normal", fake = 400 } },
			{ { gap = 600, kind = "Normal" }, { gap = 700, kind = "Normal", fake = 380 }, { gap = 700, kind = "Delayed", delay = 430 }, { gap = 600, kind = "Normal" }, { gap = 800, kind = "Delayed", delay = 380 }, { gap = 900, kind = "Special" } },
			{ { gap = 600, kind = "Normal" }, { gap = 600, kind = "Normal" }, { gap = 600, kind = "Normal" }, { gap = 900, kind = "Normal", fake = 420 } },
			{ { gap = 700, kind = "Normal", fake = 400 }, { gap = 600, kind = "Normal" }, { gap = 700, kind = "Normal", fake = 400 }, { gap = 600, kind = "Normal" }, { gap = 800, kind = "Delayed", delay = 450 } },
			{ { gap = 700, kind = "Normal" }, { gap = 900, kind = "Special" }, { gap = 600, kind = "Normal" }, { gap = 600, kind = "Normal" }, { gap = 700, kind = "Normal", fake = 380 } },
			{ { gap = 600, kind = "Normal" }, { gap = 600, kind = "Normal" }, { gap = 600, kind = "Normal" }, { gap = 600, kind = "Normal" }, { gap = 600, kind = "Normal" }, { gap = 1000, kind = "Delayed", delay = 450 } },
		},
		phases = { { below = 1.0, combos = { 1, 4, 2 } }, { below = 0.66, combos = { 2, 5, 6 }, line = { pt = "Segure o chapéu!", en = "Hold on to your hat!" } }, { below = 0.33, combos = { 3, 6, 7 }, line = { pt = "Olho do furacão!", en = "Eye of the storm!" } } },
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
-- reflect = fração devolvida do dano que veio do elemento dela · fury = dano a mais por rodada · tricky = fintas e golpes atrasados
export type EliteDef = { pt: string, en: string, color: Color3, tip: { pt: string, en: string }, shield: number?, extraHits: number?, thirst: number?, reflect: number?, fury: number?, tricky: boolean? }
E.Elites = {
	Armored = { pt = "Blindada", en = "Armored", color = Color3.fromRGB(150, 175, 205), shield = 0.3, tip = { pt = "Tem um escudo. Quebre antes de ferir.", en = "It has a shield. Break it first." } },
	Swift = { pt = "Veloz", en = "Swift", color = Color3.fromRGB(120, 235, 200), extraHits = 1, tip = { pt = "Bate uma vez a mais em cada combo.", en = "Lands one extra hit in every combo." } },
	Thirsty = { pt = "Sedenta", en = "Thirsty", color = Color3.fromRGB(215, 60, 95), thirst = 0.04, tip = { pt = "Cura a cada golpe que você deixa passar.", en = "Heals on every hit you let through." } },
	Reflective = { pt = "Refletora", en = "Reflective", color = Color3.fromRGB(175, 130, 255), reflect = 0.3, tip = { pt = "Devolve parte dos golpes do elemento dela. Troque a carta.", en = "Bounces back part of hits of its own element. Swap cards." } },
	Furious = { pt = "Furiosa", en = "Furious", color = Color3.fromRGB(255, 120, 45), fury = 0.15, tip = { pt = "Fica mais forte a cada rodada. Seja rápido.", en = "Grows stronger every round. Be quick." } },
	Treacherous = { pt = "Traiçoeira", en = "Treacherous", color = Color3.fromRGB(170, 215, 70), tricky = true, tip = { pt = "Finge e atrasa os golpes. Olhe bem.", en = "Feints and delays its hits. Watch closely." } },
} :: { [string]: EliteDef }
E.EliteOrder = { "Armored", "Swift", "Thirsty", "Reflective", "Furious", "Treacherous" }
return E
