--!strict
-- Domínio (docs/jogo/2-combate.md): a carta da frente lembra de casa, e a arena vira aquele lugar por algumas rodadas.
-- Um efeito por elemento, para o grupo todo. Os números ficam em BalanceConfig.Domain; os textos leem de lá.
local B = require(script.Parent.BalanceConfig)
type Two = { pt: string, en: string }
export type Domain = { name: Two, short: Two, text: Two }
local N = B.Domain
local function pct(x: number): number return math.floor(x * 100 + 0.5) end
local function two(pt: string, en: string, n: number?): Two
	return if n then { pt = pt:format(n), en = en:format(n) } else { pt = pt, en = en }
end
return {
	Fire = {
		name = two("Forja Acesa", "Living Forge"),
		short = two("+%d%% de dano", "+%d%% damage", pct(N.Fire - 1)),
		text = two("Os golpes do grupo batem %d%% mais forte.", "The party's hits land %d%% harder.", pct(N.Fire - 1)),
	},
	Water = {
		name = two("Maré Mansa", "Gentle Tide"),
		short = two("cura %d%% por turno", "heals %d%% a turn", pct(N.Water)),
		text = two("Cada turno devolve %d%% da vida.", "Each turn gives back %d%% health.", pct(N.Water)),
	},
	Lightning = {
		name = two("Céu Carregado", "Charged Sky"),
		short = two("defendeu, cai raio", "defend: lightning"),
		text = two("Cada golpe defendido faz cair um raio nele.", "Every hit you defend calls lightning down on it."),
	},
	Wind = {
		name = two("Vento a Favor", "Tailwind"),
		short = two("defesa mais fácil", "easier defense"),
		text = two("Sobra mais tempo para o Parry e a Esquiva.", "More time to Parry and Dodge."),
	},
	Earth = {
		name = two("Chão Firme", "Solid Ground"),
		short = two("sofre %d%% menos", "take %d%% less", pct(1 - N.Earth)),
		text = two("Os golpes dele machucam %d%% menos.", "Its hits hurt %d%% less.", pct(1 - N.Earth)),
	},
} :: { [string]: Domain }
