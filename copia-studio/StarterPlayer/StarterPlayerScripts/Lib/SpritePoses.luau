--!strict
-- As animações, iguais para cartas e Treinador. Régua: 6 a 12 quadros, com antecipação, golpe e volta.
-- Cada quadro = um desenho (v pose do corpo do Treinador, e rosto, p fase 1|2 de chama/asa/capa) + transformação do sprite inteiro.
-- Assim há poucos desenhos em memória (leve no celular) e muitos quadros na tela.
-- x para a FRENTE e y para BAIXO, em pixels de uma grade de 24; w,h esticam a partir do pé; r inclina para a frente, em graus, girando no pé.
export type Key = { v: string?, e: string?, p: number?, x: number?, y: number?, w: number?, h: number?, r: number? }
export type Pose = { fps: number, loop: boolean, hold: boolean?, from: number?, keys: { Key } }

local P: { [string]: Pose } = {
	-- respirar: sobe devagar, desce mais rápido
	idle = { fps = 7, loop = true, keys = {
		{ p = 1 }, { p = 1, h = 1.012 }, { p = 1, h = 1.026, w = 0.99 }, { p = 2, h = 1.038, w = 0.985 }, { p = 2, h = 1.042, w = 0.985 },
		{ p = 2, h = 1.03, w = 0.99 }, { p = 2, h = 1.01 }, { p = 1, h = 0.995 }, { p = 1, h = 0.985, w = 1.01 }, { p = 1, h = 0.99, w = 1.008 },
	} },
	-- andar: contato, impulso, passagem, descida, para cada pé
	walk = { fps = 13, loop = true, keys = {
		{ v = "walk1", p = 1, h = 0.95, w = 1.04, r = 3 }, { v = "walk1", p = 1, h = 0.99, r = 3 }, { v = "walk2", p = 2, y = -1, h = 1.07, w = 0.96, r = 2 }, { v = "walk2", p = 2, y = -0.4, h = 1.03, w = 0.98, r = 0 },
		{ v = "walk3", p = 2, h = 0.95, w = 1.04, r = -2 }, { v = "walk3", p = 2, h = 0.99, r = -2 }, { v = "walk4", p = 1, y = -1, h = 1.07, w = 0.96, r = 0 }, { v = "walk4", p = 1, y = -0.4, h = 1.03, w = 0.98, r = 2 },
	} },
	-- aviso do golpe: recua, encolhe e segura tremendo (fica no fim até o golpe sair)
	windup = { fps = 14, loop = false, hold = true, from = 5, keys = {
		{ v = "aim", e = "angry", x = -0.6, h = 0.97 }, { v = "aim", e = "angry", x = -1.6, h = 0.9, w = 1.05, r = -5 }, { v = "aim", e = "angry", p = 2, x = -2.4, h = 0.85, w = 1.09, r = -8 },
		{ v = "aim", e = "angry", p = 2, x = -2.9, h = 0.82, w = 1.12, r = -10 }, { v = "aim", e = "angry", p = 1, x = -2.5, h = 0.83, w = 1.11, r = -9 }, { v = "aim", e = "angry", p = 2, x = -2.9, h = 0.81, w = 1.13, r = -10 },
	} },
	-- golpe: 2 de antecipação, 1 de disparo, 2 segurando o impacto, 4 de volta
	attack = { fps = 22, loop = false, keys = {
		{ v = "aim", e = "angry", x = -3, h = 0.82, w = 1.12, r = -10 }, { v = "aim", e = "angry", p = 2, x = -3.4, h = 0.78, w = 1.15, r = -12 }, { v = "fire", e = "angry", p = 2, x = 4, y = -1.6, h = 0.94, w = 1.14, r = 10 },
		{ v = "fire", e = "angry", p = 2, x = 7, h = 0.9, w = 1.2, r = 13 }, { v = "fire", e = "angry", p = 1, x = 7, h = 0.92, w = 1.16, r = 11 }, { v = "fire", e = "angry", x = 5.4, h = 0.98, w = 1.04, r = 6 },
		{ v = "fire", x = 3.2, y = -0.8, h = 1.04, w = 0.97, r = 2 }, { x = 1.4, h = 1.02, w = 0.99 }, { x = 0.3, h = 0.98, w = 1.02 },
	} },
	-- Parry: avança a carta, sente o tranco, escorrega e se recompõe sorrindo
	parry = { fps = 24, loop = false, keys = {
		{ v = "guard", e = "angry", x = 1.6, h = 1.04, w = 0.97, r = 4 }, { v = "guard", e = "angry", p = 2, x = 2.6, h = 0.94, w = 1.08, r = 6 }, { v = "guard", e = "angry", p = 2, x = -1.2, h = 0.91, w = 1.09, r = -5 },
		{ v = "guard", e = "angry", x = -2.4, h = 0.94, w = 1.05, r = -6 }, { v = "guard", e = "happy", x = -1.6, h = 1.03, w = 0.98, r = -2 }, { v = "guard", e = "happy", p = 2, x = -0.6, h = 1.05, w = 0.97 },
		{ v = "guard", e = "happy", h = 1.02 }, { e = "happy", h = 0.98, w = 1.02 },
	} },
	-- levar golpe: achata, é jogado para trás, volta
	hurt = { fps = 18, loop = false, keys = {
		{ v = "crouch", e = "hurt", x = -2, h = 0.86, w = 1.12, r = -10 }, { v = "crouch", e = "hurt", p = 2, x = -4, y = -1, h = 0.96, r = -14 }, { v = "crouch", e = "hurt", p = 2, x = -4.6, h = 0.92, w = 1.05, r = -10 },
		{ v = "crouch", e = "hurt", x = -4, h = 0.96, r = -6 }, { v = "crouch", e = "hurt", x = -3, h = 1.02, r = -3 }, { x = -1.6, h = 1.03, w = 0.98, r = -1 }, { x = -0.5, h = 0.98, w = 1.02 },
	} },
	-- esquiva: agacha, salta para trás em arco, aterrissa, volta
	dodge = { fps = 20, loop = false, keys = {
		{ v = "crouch", h = 0.86, w = 1.1 }, { v = "walk2", x = -3, y = -3, h = 1.08, w = 0.93, r = -12 }, { v = "walk2", p = 2, x = -6, y = -4.6, h = 1.04, w = 0.96, r = -14 }, { v = "walk2", p = 2, x = -7, y = -2.4, r = -9 },
		{ v = "crouch", x = -7, h = 0.86, w = 1.1, r = -2 }, { v = "crouch", x = -5.4, h = 0.95, w = 1.03, r = 2 }, { v = "walk2", p = 2, x = -2.8, y = -1, h = 1.03, w = 0.98, r = 4 }, { x = -0.6, h = 0.98, w = 1.02 },
	} },
	-- técnica: concentra, ergue a carta, segura brilhando, solta
	cast = { fps = 15, loop = false, keys = {
		{ v = "crouch", e = "blink", h = 0.93, w = 1.04 }, { v = "crouch", e = "blink", p = 2, h = 0.88, w = 1.08 }, { v = "cast", e = "blink", p = 2, y = -1, h = 1.03, w = 0.98 }, { v = "cast", e = "angry", y = -2.4, h = 1.08, w = 0.95 },
		{ v = "cast", e = "angry", p = 2, y = -2.8, h = 1.1, w = 0.94 }, { v = "cast", e = "angry", y = -2.6, h = 1.09, w = 0.94 }, { v = "cast", e = "angry", p = 2, x = 2, y = -1, h = 0.95, w = 1.08, r = 8 },
		{ v = "cast", e = "angry", x = 2, h = 0.92, w = 1.08, r = 6 }, { x = 1, h = 1.02, w = 0.99 }, { h = 0.98, w = 1.02 },
	} },
	-- vitória: pula com os dois braços para cima e quica
	victory = { fps = 13, loop = true, keys = {
		{ v = "cheer", e = "happy", h = 0.87, w = 1.09 }, { v = "cheer", e = "happy", y = -2, h = 1.1, w = 0.93 }, { v = "cheer", e = "happy", p = 2, y = -4.6, h = 1.06, w = 0.96, r = 4 }, { v = "cheer", e = "happy", p = 2, y = -5.4, r = 5 },
		{ v = "cheer", e = "happy", p = 2, y = -4, r = 3 }, { v = "cheer", e = "happy", y = -1.6, h = 1.04, w = 0.97 }, { v = "cheer", e = "happy", h = 0.88, w = 1.1 }, { v = "cheer", e = "happy", h = 0.97, w = 1.03 },
		{ v = "cheer", e = "happy", p = 2, h = 1.02 }, { v = "cheer", e = "happy", p = 2, h = 1.01 }, { v = "cheer", e = "happy" }, { v = "cheer", e = "happy", h = 0.95, w = 1.03 },
	} },
	-- cansaço (pouca vida): respiração funda, corpo caído para a frente
	tired = { fps = 8, loop = true, keys = {
		{ v = "crouch", e = "tired", h = 0.94, w = 1.02, r = 3 }, { v = "crouch", e = "tired", h = 0.965, w = 1.01, r = 2 }, { v = "crouch", e = "tired", p = 2, h = 1, r = 1 }, { v = "crouch", e = "tired", p = 2, h = 1.02, w = 0.99 },
		{ v = "crouch", e = "tired", p = 2, h = 1.01, r = 1 }, { v = "crouch", e = "tired", h = 0.96, w = 1.02, r = 3 }, { v = "crouch", e = "tired", h = 0.92, w = 1.04, r = 4 }, { v = "crouch", e = "tired", h = 0.92, w = 1.04, r = 4 },
	} },
	-- medo: encolhido, tremendo de lado
	fear = { fps = 14, loop = true, keys = {
		{ v = "crouch", e = "scared", x = -1.4, h = 0.92, w = 0.98, r = -3 }, { v = "crouch", e = "scared", x = -0.8, h = 0.92, w = 0.98, r = -3 }, { v = "crouch", e = "scared", p = 2, x = -1.6, h = 0.91, w = 0.98, r = -4 },
		{ v = "crouch", e = "scared", p = 2, x = -0.9, h = 0.91, w = 0.98, r = -3 }, { v = "crouch", e = "scared", x = -1.5, h = 0.93, w = 0.98, r = -4 }, { v = "crouch", e = "scared", x = -0.9, h = 0.93, w = 0.98, r = -3 },
	} },
	-- Postura quebrada: tonto, balança em volta do próprio pé
	stunned = { fps = 9, loop = true, keys = {
		{ v = "kneel", e = "dizzy", x = -1.2, h = 0.93, r = -7 }, { v = "kneel", e = "dizzy", x = -0.6, h = 0.91, w = 1.02, r = -4 }, { v = "kneel", e = "dizzy", p = 2, h = 0.9, w = 1.03 }, { v = "kneel", e = "dizzy", p = 2, x = 0.6, h = 0.91, w = 1.02, r = 4 },
		{ v = "kneel", e = "dizzy", p = 2, x = 1.2, h = 0.93, r = 7 }, { v = "kneel", e = "dizzy", x = 0.6, h = 0.91, w = 1.02, r = 4 }, { v = "kneel", e = "dizzy", h = 0.9, w = 1.03 }, { v = "kneel", e = "dizzy", x = -0.6, h = 0.91, w = 1.02, r = -4 },
	} },
	-- a carta quando o Treinador cai: murcha, enxuga o choro e continua ali do lado
	sad = { fps = 7, loop = true, keys = {
		{ v = "crouch", e = "sad", h = 0.885, w = 1.03, r = 4 }, { v = "crouch", e = "sad", h = 0.875, w = 1.03, r = 6 }, { v = "crouch", e = "sad", h = 0.865, w = 1.04, r = 6 }, { v = "crouch", e = "sad", h = 0.875, w = 1.03, r = 6 },
		{ v = "crouch", e = "sad", h = 0.905, w = 1.01, r = 4 }, { v = "crouch", e = "sad", h = 0.945, w = 0.99, r = 2 }, { v = "crouch", e = "sad", h = 0.905, w = 1.02, r = 4 }, { v = "crouch", e = "sad", h = 0.935, w = 1, r = 2 }, -- soluço
		{ v = "crouch", e = "sad", h = 0.895, w = 1.02, r = 4 }, { v = "crouch", e = "blink", h = 0.885, w = 1.02, r = 4 }, { v = "crouch", e = "blink", h = 0.885, w = 1.03, r = 6 },
	} },
	-- caiu: tomba para trás, quica e fica estendido no chão, de barriga para cima
	down = { fps = 14, loop = false, hold = true, keys = {
		{ v = "crouch", e = "hurt", x = -1, h = 0.94, w = 1.04, r = -8 }, { v = "crouch", e = "hurt", p = 2, x = 1, y = -1.5, r = -24 }, { v = "fall", e = "hurt", x = 5, y = -2.6, r = -52 }, { v = "fall", e = "hurt", x = 8, y = -0.8, r = -78 },
		{ v = "fall", e = "hurt", x = 9, y = 0.4, r = -90, h = 0.97, w = 0.94 }, { v = "fall", e = "blink", x = 9, y = -1.8, r = -83 }, { v = "fall", e = "blink", x = 9, y = -0.4, r = -88 }, { v = "fall", e = "blink", x = 9, y = 0.4, r = -90 },
	} },
	-- conversar
	talk = { fps = 9, loop = true, keys = {
		{ v = "talk", p = 1 }, { v = "talk", e = "say", p = 2, h = 1.03, w = 0.99 }, { v = "talk", p = 2, h = 1.02 }, { v = "talk", e = "say", p = 1, h = 0.98, w = 1.01 },
		{ v = "talk", p = 1, r = 2 }, { v = "talk", e = "say", p = 2, h = 1.03, w = 0.99, r = 2 }, { v = "talk", p = 2, h = 1.01, r = 1 }, { v = "talk", p = 1, h = 0.99 },
	} },
	-- notar alguém: susto pequeno, estica para olhar, pisca e volta
	look = { fps = 12, loop = false, keys = {
		{ e = "blink", h = 0.95, w = 1.03 }, { y = -1.4, h = 1.08, w = 0.95 }, { p = 2, h = 1.05, w = 0.97, r = 5 }, { p = 2, x = 0.6, h = 1.03, w = 0.98, r = 7 },
		{ x = 0.6, h = 1.03, w = 0.98, r = 7 }, { e = "blink", x = 0.6, h = 1.02, w = 0.99, r = 6 }, { p = 2, x = 0.4, h = 1.02, w = 0.99, r = 4 }, { h = 0.99, w = 1.01, r = 1 },
	} },
	-- entrar em cena (carta invocada, criatura que surge)
	appear = { fps = 20, loop = false, keys = {
		{ v = "crouch", e = "blink", y = -9, h = 1.25, w = 0.55 }, { v = "crouch", e = "blink", y = -4, h = 1.2, w = 0.75 }, { v = "crouch", e = "blink", p = 2, h = 0.74, w = 1.22 }, { v = "crouch", p = 2, h = 0.86, w = 1.12 },
		{ v = "cheer", e = "happy", p = 2, y = -2, h = 1.12, w = 0.92 }, { v = "cheer", e = "happy", y = -1, h = 1.05, w = 0.97 }, { e = "happy", h = 0.96, w = 1.04 }, { h = 1.01 },
	} },
}
return P
