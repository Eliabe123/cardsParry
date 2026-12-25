--!strict
-- Gestos do mapa: sentar na fogueira, acenar, dançar, dormir, beber água, e o trabalho dos três moradores.
-- Mesmo formato de SpritePoses (x para a frente, y para baixo; w e h esticam a partir do pé; r inclina). Se a arte ganhar um gesto com o
-- mesmo nome em SpritePoses, vale o de lá.
local Gen = require(script.Parent.SpriteGen)
type Key = { v: string?, e: string?, p: number?, x: number?, y: number?, w: number?, h: number?, r: number? }
local P: { [string]: { fps: number, loop: boolean, keys: { Key } } } = {
	-- sentado, olhando o fogo: respira devagar e pisca de vez em quando
	sit = { fps = 5, loop = true, keys = {
		{ v = "sit" }, { v = "sit", h = 1.01 }, { v = "sit", p = 2, h = 1.025, w = 0.99 }, { v = "sit", p = 2, h = 1.03, w = 0.99 }, { v = "sit", p = 2, h = 1.03, w = 0.99, r = 1 }, { v = "sit", p = 2, e = "blink", h = 1.02, r = 1 },
		{ v = "sit", p = 2, h = 1.01 }, { v = "sit", e = "happy", h = 0.995 }, { v = "sit", e = "happy", h = 0.985, w = 1.01 }, { v = "sit", h = 0.985, w = 1.01, r = -1 },
	} },
	-- morador na fogueira: segura a caneca, sopra, dá um gole de olho fechado e gosta
	rest = { fps = 5, loop = true, keys = {
		{ v = "mug" }, { v = "mug", h = 1.01 }, { v = "mug", p = 2, h = 1.025, w = 0.99 }, { v = "mug", p = 2, h = 1.03, w = 0.99 }, { v = "mug", h = 1.02 }, { v = "mug", h = 1 }, { v = "mug", p = 2, h = 0.99, w = 1.01 }, { v = "mug", p = 2, e = "blink", h = 0.985, w = 1.01 },
		{ v = "mug", h = 1 }, { v = "mug", h = 1.02 }, { v = "mug", p = 2, h = 1.03, w = 0.99 }, { v = "mug", p = 2, h = 1.02 }, { v = "mug", e = "blink", h = 1.01, r = -3 }, { v = "mug", e = "blink", h = 1.01, r = -7 }, { v = "mug", e = "blink", p = 2, h = 1.01, r = -8 }, { v = "mug", e = "blink", p = 2, h = 1, r = -4 },
		{ v = "mug", e = "happy", h = 0.98, w = 1.01 }, { v = "mug", e = "happy", h = 1 }, { v = "mug", e = "happy", p = 2, h = 1.02 }, { v = "mug", e = "happy", p = 2, h = 1.01 },
	} },
	-- de madrugada, na porta de casa: cochila sentado, cabeceia e acorda um instante
	doze = { fps = 4, loop = true, keys = {
		{ v = "sit", e = "blink", h = 0.98, r = 2 }, { v = "sit", e = "blink", h = 1, r = 2 }, { v = "sit", e = "blink", h = 1.02, r = 3 }, { v = "sit", e = "blink", h = 1.02, r = 4 }, { v = "sit", e = "blink", h = 1, r = 5 }, { v = "sit", e = "blink", h = 0.98, r = 7 }, { v = "sit", e = "blink", h = 0.96, r = 10 }, { v = "sit", h = 1.02, r = 0 },
		{ v = "sit", e = "blink", h = 1.01, r = 0 }, { v = "sit", e = "blink", h = 0.99, r = 1 },
	} },
	-- ===== o trabalho de cada morador =====
	-- Mara: espera, a linha treme, puxa, o peixinho aparece, solta de volta
	fish = { fps = 6, loop = true, keys = {
		{ v = "fish" }, { v = "fish" }, { v = "fish", h = 1.01 }, { v = "fish", h = 1.02 }, { v = "fish", h = 1.02 }, { v = "fish", h = 1.01 }, { v = "fish" }, { v = "fish", h = 0.99 }, { v = "fish", e = "blink", h = 0.99 }, { v = "fish" }, { v = "fish", h = 1.01 }, { v = "fish", h = 1.02 }, { v = "fish", h = 1.02 }, { v = "fish", h = 1.01 },
		{ v = "fish", h = 0.99, r = 2 }, { v = "fish", p = 2, h = 0.98, r = 4 }, { v = "fish", h = 0.98, r = 3 }, { v = "fish", p = 2, h = 0.95, w = 1.03, r = 5 }, { v = "pull", e = "angry", h = 0.93, w = 1.04, r = -4 }, { v = "pull", e = "angry", p = 2, h = 1.04, w = 0.98, r = -9 },
		{ v = "pull", e = "happy", h = 1.03, w = 0.99, r = -6 }, { v = "pull", e = "happy", p = 2, h = 1, r = -5 }, { v = "pull", e = "happy", h = 1.01, r = -5 }, { v = "pull", e = "happy", p = 2, h = 1, r = -4 }, { v = "fish", h = 0.96, w = 1.02, r = 3 }, { v = "fish", h = 1.01 },
	} },
	-- Tito: escreve, para, pensa olhando para cima, tem uma ideia e escreve depressa
	write = { fps = 7, loop = true, keys = {
		{ v = "write" }, { v = "write", p = 2 }, { v = "write2" }, { v = "write2", p = 2 }, { v = "write", r = 1 }, { v = "write", p = 2, r = 1 }, { v = "write2", r = 1 }, { v = "write2", p = 2, r = 1 },
		{ v = "write2", h = 1.02, r = -3 }, { v = "write2", h = 1.03, r = -5 }, { v = "write2", h = 1.03, r = -5 }, { v = "write2", e = "blink", h = 1.03, r = -5 }, { v = "write2", h = 1.03, r = -5 }, { v = "write2", h = 1.02, r = -5 }, { v = "write2", e = "happy", y = -0.8, h = 1.05, w = 0.98, r = -2 }, { v = "write2", e = "happy", h = 0.97, w = 1.02, r = 2 },
		{ v = "write", e = "happy", p = 2, r = 3 }, { v = "write2", e = "happy", r = 3 }, { v = "write", e = "happy", p = 2, r = 3 }, { v = "write2", e = "happy", p = 2, r = 3 }, { v = "write", r = 2 }, { v = "write", p = 2, r = 1 },
	} },
	-- Dona Brasa: três marteladas com peso, olha a peça e recomeça
	forge = { fps = 9, loop = true, keys = {
		{ v = "forge", h = 1.02 }, { v = "forge", h = 1.05, w = 0.98, r = -5 }, { v = "forge", h = 1.05, w = 0.98, r = -7 }, { v = "strike", e = "angry", h = 0.92, w = 1.05, r = 6 }, { v = "strike", e = "angry", p = 2, h = 0.95, w = 1.03, r = 5 }, { v = "strike", p = 2, h = 0.98, r = 3 },
		{ v = "forge", h = 1.02 }, { v = "forge", h = 1.05, w = 0.98, r = -7 }, { v = "strike", e = "angry", h = 0.92, w = 1.05, r = 6 }, { v = "strike", e = "angry", p = 2, h = 0.95, w = 1.03, r = 5 }, { v = "strike", p = 2, h = 0.98, r = 3 },
		{ v = "forge", h = 1.02 }, { v = "forge", h = 1.07, w = 0.97, r = -9 }, { v = "strike", e = "angry", h = 0.89, w = 1.08, r = 7 }, { v = "strike", e = "angry", p = 2, h = 0.93, w = 1.05, r = 6 }, { v = "strike", p = 2, h = 0.98, r = 4 },
		{ v = "strike", h = 1, r = 5 }, { v = "strike", h = 1, r = 6 }, { v = "strike", e = "blink", h = 1, r = 6 }, { v = "strike", h = 1.01, r = 6 }, { v = "strike", h = 1.01, r = 5 }, { v = "forge", e = "happy", h = 1.01 }, { v = "forge", e = "happy", h = 1.02 }, { v = "forge", h = 1.01 }, { v = "forge", h = 1 },
	} },
	-- ===== o que cada um faz na chuva =====
	-- Mara escuta a lagoa: olho fechado, balança devagar e sorri quando entende
	listen = { fps = 4, loop = true, keys = {
		{ v = "sit", e = "blink", h = 1, r = 2 }, { v = "sit", e = "blink", h = 1.01, r = 3 }, { v = "sit", e = "blink", h = 1.02, r = 4 }, { v = "sit", e = "blink", h = 1.02, r = 3 }, { v = "sit", e = "blink", h = 1.01, r = 0 }, { v = "sit", e = "blink", h = 1, r = -2 },
		{ v = "sit", e = "blink", h = 0.99, r = -1 }, { v = "sit", h = 1.01, r = 0 }, { v = "sit", e = "happy", p = 2, h = 1.03, r = 1 }, { v = "sit", e = "happy", p = 2, h = 1.02, r = 1 }, { v = "sit", e = "happy", h = 1, r = 1 },
	} },
	-- Tito guarda o caderno: curvado por cima dele, treme de frio, espia o céu e se fecha de novo
	hide = { fps = 8, loop = true, keys = {
		{ v = "sit", h = 0.92, w = 1.02, r = 12 }, { v = "sit", h = 0.92, w = 1.02, r = 13 }, { v = "sit", e = "blink", h = 0.9, w = 1.03, r = 14 }, { v = "sit", e = "blink", x = 0.4, h = 0.9, w = 1.03, r = 14 }, { v = "sit", e = "blink", h = 0.9, w = 1.03, r = 14 }, { v = "sit", e = "blink", x = 0.4, h = 0.9, w = 1.03, r = 14 },
		{ v = "sit", h = 0.94, r = 10 }, { v = "sit", h = 1, r = 2 }, { v = "sit", h = 1.04, w = 0.98, r = -6 }, { v = "sit", p = 2, h = 1.05, w = 0.98, r = -7 }, { v = "sit", p = 2, h = 1.05, w = 0.98, r = -7 }, { v = "sit", e = "scared", h = 1.02, r = -4 },
		{ v = "sit", e = "scared", h = 0.94, w = 1.02, r = 8 }, { v = "sit", e = "blink", h = 0.9, w = 1.03, r = 13 }, { v = "sit", e = "blink", h = 0.91, w = 1.02, r = 13 }, { v = "sit", h = 0.92, w = 1.02, r = 12 },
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
