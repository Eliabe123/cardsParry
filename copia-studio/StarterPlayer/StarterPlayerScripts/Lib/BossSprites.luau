--!strict
-- Corpo próprio dos três Chefes no preparo e no golpe: garras no alto, boca aberta, corpo que se arma.
-- A folha é maior que a do corpo parado (braço no alto não cabe em 32), com o pé no mesmo lugar e o mesmo tamanho de pixel.
-- lift = começo do gesto (vai e volta) · aim = armado, segurando · fire = o golpe · kneel = Postura quebrada, entregue. Contas nas coordenadas do desenho parado.
local Art = require(script.Parent.SpriteArt)
local P = Art.pen
local put, sp, ell, poly, line, eyes = P.put, P.sp, P.ell, P.poly, P.line, P.eyes
local B = {}
type Ctx = Art.Ctx

-- ===== Tocaia: sai da terra com as garras no alto e fecha a bocarra em cima de quem está na frente =====
-- pata de cavar: palma em brasa e três garras grossas em leque. ux, uy = para onde as garras apontam
local function paw(c: Ctx, x: number, y: number, ux: number, uy: number, size: number)
	ell(c, x, y, 4 * size, 3.7 * size, 1, true)
	ell(c, x + ux * 0.6, y + uy * 0.6 + 0.4, 2.1 * size, 1.7 * size, 3)
	for i = -1, 1 do
		local ax, ay = ux - uy * i * 0.34, uy + ux * i * 0.34
		local bx, by = x + ax * 2.2 * size - uy * i * 2, y + ay * 2.2 * size + ux * i * 2
		local tx, ty = bx + ax * 6.4 * size, by + ay * 6.4 * size
		poly(c, { bx - uy * 1.3, by + ux * 1.3, bx + uy * 1.3, by - ux * 1.3, tx + uy * 0.5, ty - ux * 0.5, tx - uy * 0.5, ty + ux * 0.5 }, 2, true, if i == 0 then 1 else 2)
	end
end
-- braço grosso, do ombro à pata
local function arm(c: Ctx, x1: number, y1: number, x2: number, y2: number)
	local dx, dy = x2 - x1, y2 - y1
	local d = math.sqrt(dx * dx + dy * dy)
	local nx, ny = -dy / d, dx / d
	poly(c, { x1 + nx * 3, y1 + ny * 3, x2 + nx * 2.4, y2 + ny * 2.4, x2 - nx * 2.4, y2 - ny * 2.4, x1 - nx * 3, y1 - ny * 3 }, 1, true)
end
-- a cabeça e a boca. y = quanto subiu; gape = abertura; wide = quanto o corpo alarga
local function moleBody(c: Ctx, e: string, y: number, gape: number, ph: number, wide: number)
	for _, q in { { 6, 13, 0.6, 7, 10, 9 }, { 9, 10, 7, 1, 14, 7 }, { 13.4, 8, 16.2, 0, 19, 8 }, { 18.4, 7, 25.4, 1, 23.4, 10 }, { 22.4, 9, 31.8, 7, 26.4, 13 } } do
		local k = 1 + wide * 0.09
		poly(c, { 16 + (q[1] - 16) * k, q[2] - y, 16 + (q[3] - 16) * k, q[4] - y + wide, 16 + (q[5] - 16) * k, q[6] - y }, 2)
	end
	ell(c, 16, 17 - y, 11.4 + wide, 11, 1, true)
	poly(c, { 6 - wide, 29, 7 - wide, 22, 25 + wide, 22, 26 + wide, 29 }, 1, false, 3) -- o corpo que estava debaixo da terra
	local top, low = 16 - y - wide * 0.8, 28 - y + gape
	poly(c, { 5.4 - wide, top, 26.8 + wide, top, 26 + wide, low - 3, 23 + wide, low, 9 - wide, low, 6 - wide, low - 3 }, 4, true, 4)
	-- garganta: anel de brasa com o escuro no meio, e a língua
	local mid = (top + low) / 2 + 1.4
	local rx, ry = 6.6 + wide, (low - top) * 0.3
	for yy = -9, 9 do for xx = -12, 12 do
		local d = (xx / rx) ^ 2 + (yy / ry) ^ 2
		if d <= 1 then put(c, 16 + xx, mid + yy, if d > 0.4 then 3 else 4, if d > 0.4 then (if yy < 0 then 2 else 1) else 4) end
	end end
	ell(c, 16, low - 2.4, 4 + wide * 0.6, 1.8, 3)
	local s = if ph == 2 then 1 else 0
	for _, q in { { 13, 0 }, { 18, 1 }, { 15, 2 } } do sp(c, q[1], mid + q[2] - 1 - s, "O") end
	local n = 5
	for i = 0, n - 1 do local x = 6.2 - wide + i * (16.4 + wide * 2) / (n - 1) poly(c, { x, top, x + 3.8, top, x + 1.9, top + 5.4 + wide * 0.5 }, 2, false, 1) end
	for i = 0, 3 do local x = 8 - wide + i * (12.8 + wide * 2) / 3 poly(c, { x, low + 0.4, x + 1.7, low - 5, x + 3.4, low + 0.4 }, 2, false, 2) end
	ell(c, 16, 14 - y - wide, 2.8, 1.8, 3, true)
	eyes(c, 9 - math.floor(wide / 2), math.floor(8.6 - y - wide * 0.6), 12 + math.floor(wide / 2) * 2, e, true)
end
local function dirt(c: Ctx, wide: number)
	ell(c, 6 - wide, 31, 5, 2.4, 5, true) ell(c, 16, 31.4, 8, 2.6, 5, true) ell(c, 26 + wide, 31, 5, 2.4, 5, true)
end
local function clods(c: Ctx, list: { { number } }) for _, q in list do put(c, q[1], q[2], 5, 1) put(c, q[1] + 1, q[2], 5, 2) put(c, q[1], q[2] + 1, 5, 3) put(c, q[1] + 1, q[2] + 1, 5, 3) end end
local mole = Art.Species.tocaia
mole.big = 58
mole.acts = {
	lift = function(c, e, ph)
		arm(c, 7, 19, 0, 17) arm(c, 25, 19, 32, 17)
		moleBody(c, e, 1, 0, ph, 0)
		paw(c, -0.6, 15.6, -0.5, -0.87, 0.95) paw(c, 32.6, 15.6, 0.5, -0.87, 0.95)
		dirt(c, 1)
		clods(c, { { -3, 23 }, { 34, 24 } })
	end,
	aim = function(c, e, ph)
		local s = if ph == 2 then 1 else 0
		arm(c, 7, 17, -1.4, 7) arm(c, 25, 17, 33.4, 7)
		moleBody(c, e, 3, 1, ph, 0)
		paw(c, -2, 5 - s, -0.12, -1, 1.1) paw(c, 34, 5 - s, 0.12, -1, 1.1)
		dirt(c, 2)
		-- terra que ainda escorre das garras
		clods(c, { { -5, 13 + s * 3 }, { 0, 17 + s * 2 }, { 36, 14 + s * 3 }, { 31, 20 + s } })
	end,
	fire = function(c, e, ph)
		local s = if ph == 2 then 1 else 0
		moleBody(c, e, -1, 1.6, ph, 3)
		dirt(c, 3)
		-- as duas garras cravadas no chão, na frente
		arm(c, 3, 19, 1, 24) arm(c, 28, 18, 33, 23)
		paw(c, 0.4, 24, -0.3, 0.95, 1.05) paw(c, 34, 23, 0.45, 0.89, 1.2)
		clods(c, { { 37, 13 - s * 3 }, { 31, 9 - s * 2 }, { 38, 19 - s * 2 }, { -5, 15 - s * 3 }, { 1, 11 - s * 2 } })
	end,
}

mole.acts.kneel = function(c, e, ph)
	local s = if ph == 2 then 1 else 0
	-- desabou: focinho no chão, língua de fora, garras viradas para cima
	arm(c, 5, 24, -1, 28) arm(c, 27, 24, 33, 28)
	moleBody(c, e, -4, -4, ph, 1)
	poly(c, { 14, 25, 20, 25, 23 + s, 30, 21, 32, 17, 31 }, 3, true)
	paw(c, -2, 28.6, -0.95, -0.3, 0.8) paw(c, 34, 28.6, 0.95, -0.3, 0.8)
	dirt(c, 0)
end

-- ===== Forjão: empina, mostra a fornalha inteira e desce os dois cascos em brasa =====
local ANVIL_BARS = { 9, 12, 15 }
local function furnace(c: Ctx, x: number, y: number, rx: number, ry: number, ph: number)
	ell(c, x, y, rx + 1.4, ry + 1.4, 4, true) ell(c, x, y + 0.3, rx, ry, 3)
	ell(c, x, y + 1, rx * 0.6, ry * 0.55, 3) for yy = -1, 1 do for xx = -1, 1 do sp(c, x + xx, y + 1 + yy, "Y") end end
	for _, b in ANVIL_BARS do if math.abs(b - 12) <= rx then for yy = math.ceil(-ry * 0.8), math.floor(ry * 0.8) do sp(c, x + b - 12, y + yy, "K") end end end
	-- labareda que escapa por cima da boca
	sp(c, x - 2, y - ry - 1 - (if ph == 2 then 1 else 0), "O") sp(c, x + 1, y - ry - 1 - (if ph == 2 then 0 else 1), "Y") sp(c, x + 3, y - ry - 1, "O")
end
local function bullHead(c: Ctx, x: number, y: number, e: string, low: boolean?)
	if low then -- chifres apontados para a frente
		poly(c, { x + 3, y - 3, x + 6, y - 7, x + 14, y - 8.6, x + 10, y - 4.6, x + 7, y + 0.6 }, 2, true) poly(c, { x - 6, y - 1.6, x - 7, y - 6, x - 3, y - 9, x + 3, y - 10, x - 1.4, y - 6.4, x - 1.6, y - 3 }, 2, true)
	else
		poly(c, { x - 10.8, y - 7, x - 8.6, y - 6.4, x - 7, y - 3, x - 3.4, y - 2, x - 4.4, y + 1.4, x - 8.6, y, x - 10.6, y - 3 }, 2, true) poly(c, { x + 10.4, y - 7, x + 8.4, y - 6.4, x + 6.6, y - 3, x + 3.2, y - 2, x + 4.2, y + 1.4, x + 8.4, y, x + 10.2, y - 3 }, 2, true)
	end
	poly(c, { x - 6, y + 4.4, x - 6.4, y - 2, x - 3.4, y - 4, x + 3.2, y - 4, x + 6.2, y - 2, x + 5.8, y + 4.4 }, 1, true)
	eyes(c, x - 4, y - 1, 7, e, true)
	line(c, x - 2, y + 3, x + 2, y + 3, 4, 3)
end
-- casco de bigorna: ferro com a sola em brasa
local function hoof(c: Ctx, x: number, y: number, up: boolean)
	poly(c, { x - 3.6, y - 2.6, x + 3.6, y - 2.6, x + 3, y + 2.6, x - 3, y + 2.6 }, 1, true)
	line(c, x - 3, y + (if up then -3 else 3), x + 2, y + (if up then -3 else 3), 3, 1) line(c, x - 3, y + (if up then -2 else 2), x + 2, y + (if up then -2 else 2), 3, 2)
end
local bull = Art.Species.forjao
bull.big = 42
bull.acts = {
	lift = function(c, e, ph)
		poly(c, { 4, 23.6, 4.4, 19, 9.4, 19, 9.4, 23.6 }, 1) poly(c, { 14.8, 23.6, 14.8, 19, 20, 19, 20.4, 23.6 }, 1)
		ell(c, 12.3, 14.4, 9, 6.8, 1)
		furnace(c, 12, 17, 3.2, 2.4, ph)
		bullHead(c, 12.4, 8, e)
		line(c, 4, 13, 0, 13, 1, 2, 2) line(c, 4, 14, 0, 14, 1, 3, 2) line(c, 20, 13, 24, 13, 1, 3, 2) line(c, 20, 14, 24, 14, 1, 4, 2)
		hoof(c, -1, 14, false) hoof(c, 25.4, 14, false)
	end,
	aim = function(c, e, ph)
		local s = if ph == 2 then 1 else 0
		-- em pé nas duas de trás
		poly(c, { 5, 23.6, 5.6, 18, 10.4, 18, 10, 23.6 }, 1) poly(c, { 14.6, 23.6, 14.2, 18, 19, 18, 19.6, 23.6 }, 1)
		ell(c, 12.3, 12.6, 8.4, 8, 1)
		furnace(c, 12, 15, 4.6, 3.6, ph)
		bullHead(c, 12.4, 4.6, e)
		-- patas da frente no alto, dos lados dos chifres
		poly(c, { 6, 11, 0.6, 3, -5.4, 3, -5, 7, 2, 14, 5, 15 }, 1, true) poly(c, { 18.8, 11, 24, 3, 30.4, 3, 30, 7, 22.6, 14, 20, 15 }, 1, true)
		hoof(c, -3, 1.4 - s, true) hoof(c, 27.4, 1.4 - s, true)
		for _, q in { { -5, -3 }, { -1, -5 }, { 26, -4 }, { 30, -3 } } do sp(c, q[1], q[2] - s, if (q[1] + s) % 2 == 0 then "Y" else "O") end
	end,
	fire = function(c, e, ph)
		local s = if ph == 2 then 1 else 0
		-- as de trás empurram, o corpo vem baixo e a fornalha cospe
		poly(c, { -3, 23.6, -2, 16, 4, 16, 2.4, 23.6 }, 1, false, 4) poly(c, { 4, 23.6, 5, 17, 10, 17, 9, 23.6 }, 1, true, 3)
		ell(c, 7, 11.6, 9.4, 7.4, 1, true)
		furnace(c, 6, 15.4, 3.6, 2.8, ph)
		poly(c, { 11, 12, 17, 11, 20.4, 17, 19, 21, 14, 20 }, 1, true) poly(c, { 17, 11, 21, 10, 28, 16, 28, 20, 22, 19 }, 1, true)
		hoof(c, 17.4, 21, false) hoof(c, 26.4, 21, false)
		bullHead(c, 17, 10, e, true)
		-- faísca que salta do chão
		for _, q in { { 11, 20, "O" }, { 22, 17, "Y" }, { 31, 19, "Y" }, { 32, 15, "O" }, { 29, 14, "Y" }, { 22, 23, "Y" } } do sp(c, q[1] :: number, (q[2] :: number) - s * 2, q[3] :: string) end
	end,
}

bull.acts.kneel = function(c, e, ph)
	local s = if ph == 2 then 1 else 0
	-- sentado, patas largadas, a fornalha apagou e só fumega
	line(c, 4, 14, -1, 20, 1, 3, 2) line(c, 5, 15, 0, 21, 1, 4, 2) line(c, 20, 14, 25, 20, 1, 3, 2) line(c, 19, 15, 24, 21, 1, 4, 2)
	ell(c, 12.3, 16.4, 9.6, 7, 1)
	poly(c, { 3, 23.6, 3, 20, 9, 19.4, 10, 23.6 }, 1, true) poly(c, { 14.4, 23.6, 15.4, 19.4, 21.6, 20, 21.6, 23.6 }, 1, true)
	ell(c, 12, 17.6, 4, 3, 4, true) for yy = -1, 2 do for xx = -2, 2 do sp(c, 12 + xx, 17 + yy, "K") end end
	sp(c, 11, 18, "O") sp(c, 13 + s, 19, "O")
	hoof(c, -1.6, 21.6, false) hoof(c, 26, 21.6, false)
	bullHead(c, 12.4 + s, 9.4, e)
	for _, q in { { 9, 2 }, { 15, 0 }, { 11, -3 } } do put(c, q[1] + s, q[2] - s, 2, 3) put(c, q[1] + 1 + s, q[2] - s, 2, 2) put(c, q[1] + s, q[2] - 1 - s, 2, 2) end
end

-- ===== Ventania: empina com a galhada carregada e investe de cabeça baixa =====
-- galhada: x, y = testa; open = quanto abre; k = para baixo (1) ou para cima (-1)
local function antlers(c: Ctx, x: number, y: number, open: number, k: number, hot: boolean)
	for _, d in { -1, 1 } do
		local function l(x1: number, y1: number, x2: number, y2: number, tone: number, thick: number?) line(c, x + d * x1, y + y1 * k, x + d * x2, y + y2 * k, 5, tone, thick) end
		l(3, 0, 7 + open, 3, 2, 2) l(7 + open, 3, 12 + open, 3, if d < 0 then 2 else 3, 2) l(12 + open, 3, 15 + open, 7, 1) l(7 + open, 3, 8 + open, 9, 1, 2) l(4, 1, 4 + open * 0.5, 7, 1) l(12 + open, 3, 12 + open, 8, 2)
		if hot then for _, q in { { 15 + open, 8 }, { 8 + open, 10 }, { 12 + open, 9 }, { 4 + open * 0.5, 8 } } do sp(c, x + d * q[1], y + q[2] * k, "C") sp(c, x + d * q[1] + 1, y + q[2] * k, "W") end end
	end
end
local function stagHead(c: Ctx, x: number, y: number, e: string)
	poly(c, { x - 6.6, y + 1, x - 10.4, y - 1, x - 8.6, y + 3, x - 5.6, y + 4 }, 1) poly(c, { x + 6.4, y + 1, x + 10.4, y - 1, x + 8.8, y + 3, x + 5.4, y + 4 }, 1)
	poly(c, { x - 5.6, y - 2, x + 5.8, y - 2, x + 6.4, y + 2.4, x + 3.4, y + 9, x - 3.2, y + 9, x - 6.2, y + 2.4 }, 1, true) ell(c, x + 0.1, y + 7, 3, 2.2, 4)
	poly(c, { x - 1.6, y - 2, x + 2, y - 2, x + 1, y + 3, x - 0.6, y + 3 }, 2, false, 1)
	eyes(c, x - 4.6, y + 1, 8, e, true)
	sp(c, x - 1.6, y + 7, "K") sp(c, x + 1.4, y + 7, "K")
end
local stag = Art.Species.ventania
stag.big = 54
stag.acts = {
	lift = function(c, e, ph)
		local s = if ph == 2 then 1 else 0
		for _, x in { 7, 18, 23 } do poly(c, { x, 31.6, x, 24, x + 3, 24, x + 3, 31.6 }, if x == 18 then 1 else 4) line(c, x, 31, x + 2, 31, 5, 2) end
		poly(c, { 6, 23, 0.6, 16 - s, 1.6, 21, -0.6, 25 - s, 7, 26 }, 2)
		ell(c, 15.4, 22, 10, 5.8, 1)
		-- uma pata erguida
		poly(c, { 11, 24, 15, 24, 13.6, 28, 9, 29.6, 8, 27.4, 11, 26.6 }, 1, true)
		ell(c, 9, 16, 4.2, 3.8, 2, true) ell(c, 22, 16, 4.2, 3.8, 2, true) ell(c, 15.6, 19.4, 6.4, 4.8, 2, true)
		antlers(c, 15.6, 7, 0, -1, false)
		stagHead(c, 15.6, 9, e)
	end,
	aim = function(c, e, ph)
		local s = if ph == 2 then 1 else 0
		-- pernas de trás firmes, corpo em pé
		for _, x in { 10, 18 } do poly(c, { x, 31.6, x - 0.6, 23, x + 4.4, 23, x + 3.6, 31.6 }, if x == 10 then 4 else 1) line(c, x, 31, x + 2, 31, 5, 2) end
		poly(c, { 8, 24, 1, 20 - s, 2.6, 24, -0.4, 28 - s, 9, 28 }, 2)
		ell(c, 15.6, 18.6, 8, 8.6, 1)
		-- patas da frente no ar, dobradas
		poly(c, { 8.6, 17, 4, 15, -0.6, 17.6, 0, 22.4, 3, 22, 3.4, 19, 8.4, 21 }, 1, true) poly(c, { 22.6, 17, 27.4, 13.6, 32, 16, 31.6, 21, 28.6, 20.6, 28, 17.6, 23, 21 }, 1, true)
		line(c, 0, 22, 2, 22, 5, 1) line(c, 29, 21, 31, 21, 5, 1)
		ell(c, 8, 11 + s * 0.5, 5, 4.6, 2, true) ell(c, 23.4, 11 + s * 0.5, 5, 4.6, 2, true) ell(c, 15.6, 15.4, 7.4, 5.6, 2, true) ell(c, 11, 15, 3.4, 3, 2) ell(c, 20.6, 15, 3.4, 3, 2)
		antlers(c, 15.6, 2, 2, -1, true)
		stagHead(c, 15.6, 4, e)
		-- o raio corre de uma ponta à outra
		for i, q in { { 7, -7 }, { 10, -9 }, { 13, -7 }, { 16, -10 }, { 19, -7 }, { 22, -9 }, { 25, -7 } } do if (i + s) % 3 ~= 0 then sp(c, q[1], q[2], "C") sp(c, q[1] + 1, q[2] + (if i % 2 == 0 then 1 else -1), "Q") end end
	end,
	fire = function(c, e, ph)
		local s = if ph == 2 then 1 else 0
		-- pernas abertas, corpo esticado para a frente
		poly(c, { -5, 31.6, -1, 21, 5, 21, 0, 31.6 }, 4) poly(c, { 3, 31.6, 5, 22, 10, 22, 7, 31.6 }, 1, true) line(c, -4, 31, -1, 31, 5, 2) line(c, 3, 31, 6, 31, 5, 2)
		poly(c, { 0, 17, -6, 9 - s, -3.6, 15, -6, 20 - s, 1, 22 }, 2)
		ell(c, 7, 18, 10, 6, 1, true)
		poly(c, { 14, 23, 19, 22, 24, 31.6, 20.4, 31.6 }, 1, true) poly(c, { 8.6, 23, 13, 23, 16, 31.6, 12.4, 31.6 }, 4, true) line(c, 20, 31, 23, 31, 5, 2) line(c, 12, 31, 15, 31, 5, 2)
		ell(c, 9, 12 + s * 0.5, 5.4, 5, 2, true) ell(c, 19, 10.6 + s * 0.5, 5.4, 4.4, 2, true) ell(c, 14, 16, 8, 6.4, 2, true) ell(c, 17, 22, 5, 3, 2)
		-- cabeça baixa, na ponta do corpo; a galhada vai na frente
		stagHead(c, 21, 15, e)
		for i, q in { { 26, 13, 31, 11, 37, 13 }, { 22, 12, 26, 5, 32, 2 } } do
			line(c, q[1], q[2], q[3], q[4], 5, i, 2) line(c, q[3], q[4], q[5], q[6], 5, 1, 2)
			line(c, q[3], q[4], q[3] + 1, q[4] - 5, 5, 2, 2) line(c, q[5] - 2, q[6] - 1, q[5] + 1, q[6] - 5, 5, 1)
			sp(c, q[5] + 2, q[6], "W") sp(c, q[5] + 2, q[6] + 1, "C") sp(c, q[3] + 1, q[4] - 6, "C") sp(c, q[5] + 1, q[6] - 6, "W")
		end
		-- vento cortado
		for _, q in { { -5, 5, 6 }, { 2, 3, 6 }, { -6, 26, 4 } } do line(c, q[1] - s, q[2], q[1] + q[3] - s, q[2], 5, 1) end
	end,
}

stag.acts.kneel = function(c, e, ph)
	local s = if ph == 2 then 1 else 0
	-- as pernas cederam: deitada, galhada torta para o lado
	poly(c, { 3, 26, -4, 29, -3, 31.6, 6, 31.6 }, 4) poly(c, { 25, 26, 34, 28, 35, 31.6, 24, 31.6 }, 4) line(c, -3, 31, 0, 31, 5, 2) line(c, 32, 31, 34, 31, 5, 2)
	poly(c, { 4, 26, -2, 22 - s, 0, 27, -4, 29, 5, 30 }, 2)
	ell(c, 16, 26, 12, 6, 1, true)
	poly(c, { 8, 28, 13, 28, 12, 31.6, 4, 31.6 }, 1, true) poly(c, { 19, 28, 24, 28, 29, 31.6, 20, 31.6 }, 1, true)
	ell(c, 9, 21, 4.6, 4, 2, true) ell(c, 23, 21, 4.6, 4, 2, true) ell(c, 16, 24, 7, 4.6, 2, true)
	antlers(c, 16.4 + s, 13, 1, -1, false)
	stagHead(c, 16 + s, 15, e)
end

-- ===== movimento: o gesto está no desenho, então o corpo gira e estica pouco. Mesmos tempos das animações comuns =====
type Key = { v: string?, e: string?, p: number?, x: number?, y: number?, w: number?, h: number?, r: number? }
B.poses = {
	windup = { fps = 14, loop = false, hold = true, from = 5, keys = {
		{ v = "lift", e = "angry", x = -0.6, h = 0.93, w = 1.04 }, { v = "lift", e = "angry", x = -1.2, h = 1.03, w = 0.98, r = -2 }, { v = "aim", e = "angry", x = -1.8, y = -0.8, h = 1.07, w = 0.95, r = -4 }, { v = "aim", e = "angry", x = -2.2, h = 0.96, w = 1.03, r = -4 },
		{ v = "aim", e = "angry", x = -2, h = 0.985, w = 1.01, r = -3 }, { v = "aim", e = "angry", x = -2.4, h = 0.98, w = 1.01, r = -4 }, { v = "aim", e = "angry", x = -2, h = 0.985, w = 1.01, r = -3 },
		{ v = "aim", e = "angry", p = 2, x = -2.4, h = 0.98, w = 1.02, r = -4 }, { v = "aim", e = "angry", p = 2, x = -2, h = 0.99, w = 1.01, r = -3 }, { v = "aim", e = "angry", p = 2, x = -2.4, h = 0.98, w = 1.02, r = -4 },
	} },
	-- o 4º quadro cai no instante do impacto (o bote começa 0,14 s antes)
	attack = { fps = 22, loop = false, keys = {
		{ v = "aim", e = "angry", x = -2.8, h = 0.93, w = 1.05, r = -6 }, { v = "aim", e = "angry", p = 2, x = -1, y = -1.6, h = 1.08, w = 0.95, r = 2 }, { v = "fire", e = "angry", x = 4, y = -1.4, h = 1.04, w = 1.02, r = 5 },
		{ v = "fire", e = "angry", p = 2, x = 4.8, h = 0.86, w = 1.14, r = 2 }, { v = "fire", e = "angry", p = 2, x = 5, h = 0.93, w = 1.08, r = 2 }, { v = "fire", e = "angry", x = 4.8, h = 1, w = 1.01, r = 1 },
		{ v = "fire", e = "angry", x = 3.8, h = 1.01 }, { v = "lift", e = "angry", x = 2.4, y = -0.6, h = 1.03, w = 0.98 }, { x = 0.5, h = 0.97, w = 1.02 },
	} },
	-- grito da virada de fase: arma, segura e desce
	cast = { fps = 15, loop = false, keys = {
		{ v = "lift", e = "angry", h = 0.92, w = 1.05 }, { v = "lift", e = "angry", h = 0.9, w = 1.06 }, { v = "aim", e = "angry", y = -1, h = 1.08, w = 0.95 }, { v = "aim", e = "angry", h = 0.98, w = 1.02 },
		{ v = "aim", e = "angry", h = 1.01 }, { v = "aim", e = "angry", p = 2, h = 1 }, { v = "aim", e = "angry", p = 2, h = 1.02 }, { v = "aim", e = "angry", h = 1 },
		{ v = "aim", e = "angry", h = 1.02 }, { v = "aim", e = "angry", p = 2, h = 0.98, w = 1.01 }, { v = "lift", e = "angry", h = 1.02 }, { h = 0.97, w = 1.02 },
	} },
	-- venceu: ergue tudo, ruge e bate no chão, com calma de quem sabe que ganhou
	victory = { fps = 8, loop = true, keys = {
		{ v = "lift", e = "happy", h = 0.93, w = 1.04 }, { v = "aim", e = "happy", y = -1, h = 1.07, w = 0.96 }, { v = "aim", e = "happy", h = 0.99, w = 1.01 }, { v = "aim", e = "happy", h = 1.01 }, { v = "aim", e = "happy", h = 1.02 }, { v = "aim", e = "happy", h = 1 },
		{ v = "lift", e = "happy", h = 0.97, w = 1.02 }, { v = "lift", e = "happy", h = 0.92, w = 1.06 }, { v = "lift", e = "happy", h = 0.96, w = 1.03 }, { v = "lift", e = "happy", h = 1 },
	} },
	-- Postura quebrada: o corpo já caiu no desenho, então só balança de leve
	stunned = { fps = 9, loop = true, keys = {
		{ v = "kneel", e = "dizzy", x = -0.6, h = 0.98, r = -2 }, { v = "kneel", e = "dizzy", x = -0.3, h = 0.96, w = 1.01, r = -1 }, { v = "kneel", e = "dizzy", h = 0.95, w = 1.02 }, { v = "kneel", e = "dizzy", x = 0.3, h = 0.96, w = 1.01, r = 1 },
		{ v = "kneel", e = "dizzy", p = 2, x = 0.6, h = 0.98, r = 2 }, { v = "kneel", e = "dizzy", p = 2, x = 0.3, h = 1, r = 1 }, { v = "kneel", e = "dizzy", p = 2, h = 1.01, w = 0.99 }, { v = "kneel", e = "dizzy", p = 2, x = -0.3, h = 1, r = -1 },
	} },
} :: { [string]: { fps: number, loop: boolean, hold: boolean?, from: number?, keys: { Key } } }
return B
