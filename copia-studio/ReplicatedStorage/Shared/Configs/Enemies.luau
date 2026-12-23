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
		},
		phases = { { below = 1.0, combos = { 1, 2 } }, { below = 0.5, combos = { 2, 3 }, line = { pt = "A fornalha acordou!", en = "The furnace woke up!" } } },
	},
	boss2 = {
		id = "boss2", species = "tocaia", name = { pt = "Tocaia Rastejante", en = "Creeping Burrowmaw" }, tier = "Boss2", level = 9, needLevel = 6, needBoss = "boss1", scale = 2.2,
		element = "Earth", rewards = { gold = 340, xp = 520, seal = 4 }, drop = "tocaia",
		combos = {
			{ { gap = 800, kind = "Normal" }, { gap = 900, kind = "Delayed", delay = 380 }, { gap = 800, kind = "Normal", fake = 450 } },
			{ { gap = 700, kind = "Normal" }, { gap = 700, kind = "Normal", fake = 500 }, { gap = 900, kind = "Delayed", delay = 420 }, { gap = 800, kind = "Normal" } },
			{ { gap = 800, kind = "Normal" }, { gap = 900, kind = "Special" }, { gap = 700, kind = "Normal" }, { gap = 800, kind = "Delayed", delay = 400 }, { gap = 700, kind = "Normal", fake = 400 } },
		},
		phases = { { below = 1.0, combos = { 1, 2 } }, { below = 0.6, combos = { 2, 3 }, line = { pt = "O chão está com fome.", en = "The ground is hungry." } } },
	},
	boss3 = {
		id = "boss3", species = "ventania", name = { pt = "Ventania Coroada", en = "Crowned Storm" }, tier = "Boss3", level = 14, needLevel = 10, needBoss = "boss2", scale = 2.0,
		element = "Wind", rewards = { gold = 520, xp = 980, seal = 5 }, drop = "ventania",
		combos = {
			{ { gap = 700, kind = "Normal" }, { gap = 600, kind = "Normal", fake = 420 }, { gap = 800, kind = "Delayed", delay = 450 }, { gap = 700, kind = "Normal" } },
			{ { gap = 700, kind = "Normal", fake = 450 }, { gap = 700, kind = "Delayed", delay = 400 }, { gap = 600, kind = "Normal" }, { gap = 900, kind = "Special" }, { gap = 700, kind = "Normal", fake = 400 } },
			{ { gap = 600, kind = "Normal" }, { gap = 700, kind = "Normal", fake = 380 }, { gap = 700, kind = "Delayed", delay = 430 }, { gap = 600, kind = "Normal" }, { gap = 800, kind = "Delayed", delay = 380 }, { gap = 900, kind = "Special" } },
		},
		phases = { { below = 1.0, combos = { 1, 2 } }, { below = 0.66, combos = { 2, 3 }, line = { pt = "Segure o chapéu!", en = "Hold on to your hat!" } }, { below = 0.33, combos = { 3 }, line = { pt = "Olho do furacão!", en = "Eye of the storm!" } } },
	},
}
E.BossOrder = { "boss1", "boss2", "boss3" }
-- Quem pode enfrentar cada Boss. Devolve ok e o motivo ("level" ou "previous").
function E.canFace(bossId: string, level: number, bossWins: { [string]: number }): (boolean, string?)
	local def = E.Bosses[bossId]
	if not def then return false, "unknown" end
	if level < def.needLevel then return false, "level" end
	if def.needBoss and (bossWins[def.needBoss] or 0) < 1 then return false, "previous" end
	return true, nil
end
-- Os 6 modificadores de Elite
E.Elites = {
	Armored = { pt = "Blindada", en = "Armored" }, Swift = { pt = "Veloz", en = "Swift" },
	Thirsty = { pt = "Sedenta", en = "Thirsty" }, Reflective = { pt = "Refletora", en = "Reflective" },
	Furious = { pt = "Furiosa", en = "Furious" }, Treacherous = { pt = "Traiçoeira", en = "Treacherous" },
}
E.EliteOrder = { "Armored", "Swift", "Thirsty", "Reflective", "Furious", "Treacherous" }
return E
