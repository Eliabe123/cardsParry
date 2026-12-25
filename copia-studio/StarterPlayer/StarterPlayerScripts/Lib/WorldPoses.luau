--!strict
-- Gestos do mapa: sentar na fogueira, acenar, dançar, dormir e beber água.
-- Mesmo formato de SpritePoses (x para a frente, y para baixo; w e h esticam a partir do pé; r inclina). Se a arte ganhar um gesto com o
-- mesmo nome em SpritePoses, vale o de lá.
local Gen = require(script.Parent.SpriteGen)
type Key = { v: string?, e: string?, p: number?, x: number?, y: number?, w: number?, h: number?, r: number? }
local P: { [string]: { fps: number, loop: boolean, keys: { Key } } } = {
	-- sentado, olhando o fogo: respira devagar e pisca de vez em quando
	sit = { fps = 5, loop = true, keys = {
		{ v = "kneel", h = 0.94, w = 1.02 }, { v = "kneel", h = 0.95, w = 1.02 }, { v = "kneel", p = 2, h = 0.97, w = 1.01 }, { v = "kneel", p = 2, h = 0.98 }, { v = "kneel", p = 2, h = 0.98, r = 1 }, { v = "kneel", p = 2, e = "blink", h = 0.97, r = 1 },
		{ v = "kneel", p = 2, h = 0.96, w = 1.01 }, { v = "kneel", e = "happy", h = 0.94, w = 1.02 }, { v = "kneel", e = "happy", h = 0.93, w = 1.03 }, { v = "kneel", h = 0.93, w = 1.03, r = -1 },
	} },
	-- aceno: agacha, estica o braço e balança três vezes
	wave = { fps = 9, loop = false, keys = {
		{ v = "crouch", e = "happy", h = 0.93, w = 1.04 }, { v = "cheer", e = "happy", y = -1, h = 1.06, w = 0.96 }, { v = "cheer", e = "happy", r = -6 }, { v = "cheer", e = "happy", p = 2, r = 6 }, { v = "cheer", e = "happy", r = -6 }, { v = "cheer", e = "happy", p = 2, r = 6 },
		{ v = "cheer", e = "happy", r = -5 }, { v = "cheer", e = "happy", p = 2, r = 5 }, { v = "cheer", e = "happy", h = 0.98 }, { v = "talk", e = "happy", h = 0.97, w = 1.02 }, { e = "happy", h = 1.01 },
	} },
	-- dança da fogueira: passo para um lado, pulo, passo para o outro, volta inteira duas vezes
	dance = { fps = 9, loop = false, keys = {
		{ v = "crouch", e = "happy", h = 0.9, w = 1.06 }, { v = "walk1", e = "happy", x = -1.6, h = 0.97, r = -9 }, { v = "cheer", e = "happy", x = -2.2, y = -2.4, h = 1.08, w = 0.95, r = -6 }, { v = "crouch", e = "happy", x = -1.2, h = 0.88, w = 1.09 },
		{ v = "walk3", e = "happy", p = 2, x = 1.6, h = 0.97, r = 9 }, { v = "cheer", e = "happy", p = 2, x = 2.2, y = -2.4, h = 1.08, w = 0.95, r = 6 }, { v = "crouch", e = "happy", p = 2, x = 1.2, h = 0.88, w = 1.09 }, { v = "cast", e = "blink", y = -1.4, h = 1.06, w = 0.8 },
		{ v = "cast", e = "blink", p = 2, y = -2, h = 1.08, w = 0.62 }, { v = "cast", e = "happy", y = -1.4, h = 1.06, w = 0.8 }, { v = "crouch", e = "happy", h = 0.9, w = 1.06 }, { v = "walk1", e = "happy", x = -1.6, h = 0.97, r = -9 },
		{ v = "cheer", e = "happy", x = -2.2, y = -2.4, h = 1.08, w = 0.95, r = -6 }, { v = "crouch", e = "happy", x = -1.2, h = 0.88, w = 1.09 }, { v = "walk3", e = "happy", p = 2, x = 1.6, h = 0.97, r = 9 }, { v = "cheer", e = "happy", p = 2, x = 2.2, y = -2.4, h = 1.08, w = 0.95, r = 6 },
		{ v = "crouch", e = "happy", p = 2, h = 0.86, w = 1.1 }, { v = "cheer", e = "happy", y = -4, h = 1.1, w = 0.94 }, { v = "cheer", e = "happy", p = 2, y = -4.6 }, { v = "cheer", e = "happy", h = 0.9, w = 1.08 }, { v = "cheer", e = "happy", h = 1.02 }, { e = "happy", h = 0.98, w = 1.02 },
	} },
	-- criatura dormindo: baixa, de olho fechado, respiração funda
	sleep = { fps = 4, loop = true, keys = {
		{ e = "blink", h = 0.8, w = 1.1 }, { e = "blink", h = 0.82, w = 1.09 }, { e = "blink", h = 0.85, w = 1.07 }, { e = "blink", h = 0.88, w = 1.05 }, { e = "blink", h = 0.88, w = 1.05 }, { e = "blink", h = 0.86, w = 1.06 }, { e = "blink", h = 0.83, w = 1.08 }, { e = "blink", h = 0.8, w = 1.1 },
	} },
	-- criatura bebendo: abaixa a cabeça, dá três goles, levanta e olha em volta
	drink = { fps = 6, loop = true, keys = {
		{ h = 0.97, r = 6 }, { h = 0.9, w = 1.03, r = 15 }, { e = "blink", h = 0.86, w = 1.05, r = 20 }, { e = "blink", h = 0.88, w = 1.04, r = 18 }, { e = "blink", h = 0.86, w = 1.05, r = 20 }, { e = "blink", h = 0.88, w = 1.04, r = 18 },
		{ e = "blink", h = 0.86, w = 1.05, r = 20 }, { e = "blink", h = 0.9, w = 1.03, r = 14 }, { e = "happy", h = 1.03, w = 0.98, r = 2 }, { e = "happy", p = 2, h = 1.04, w = 0.98 }, { p = 2, h = 1.02 }, { h = 1 },
	} },
}
for name, p in P do
	if not Gen.poses[name] then Gen.poses[name] = { fps = p.fps, loop = p.loop, hold = nil, from = nil, frames = #p.keys, keys = p.keys } :: any end
end
return P
