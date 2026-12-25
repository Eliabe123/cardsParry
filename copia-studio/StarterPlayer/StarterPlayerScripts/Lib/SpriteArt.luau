--!strict
-- Desenho das 20 cartas por código: cada espécie tem silhueta própria (Régua: "reconhece cada carta só pela sombra").
-- Módulo puro (sem API do Roblox): devolve linhas de caracteres e a paleta em números, para dar para testar fora do Studio.
-- Luz vem de cima e da esquerda. Cada material tem 4 tons. ph = 1|2 é a fase secundária (chama, asa, cauda).
local A = {}

-- material m (1..5), tom t (1 claro .. 4 escuro) -> caractere
local CH = { { "a", "b", "c", "d" }, { "e", "f", "g", "h" }, { "i", "j", "l", "m" }, { "n", "p", "q", "r" }, { "s", "t", "u", "v" } }

-- ox, oy: folga à esquerda e em cima. Os desenhos de golpe dos Chefes cabem numa folha maior sem mudar as contas (BossSprites)
export type Ctx = { n: number, ox: number, oy: number, m: { { number } }, t: { { number } }, s: { { string } } }
local function new(n: number, ox: number?, oy: number?): Ctx
	local m: { { number } }, t: { { number } }, s: { { string } } = {}, {}, {}
	for y = 1, n do
		m[y], t[y], s[y] = table.create(n, 0), table.create(n, 0), table.create(n, "")
	end
	return { n = n, ox = ox or 0, oy = oy or 0, m = m, t = t, s = s }
end
local function put(c: Ctx, x: number, y: number, mat: number, tone: number)
	x, y = math.floor(x + c.ox + 0.5), math.floor(y + c.oy + 0.5)
	if x >= 2 and x <= c.n - 1 and y >= 2 and y <= c.n then c.m[y][x] = mat c.t[y][x] = tone c.s[y][x] = "" end
end
-- pixel especial (olho, brilho): caractere direto
local function sp(c: Ctx, x: number, y: number, ch: string)
	x, y = math.floor(x + c.ox + 0.5), math.floor(y + c.oy + 0.5)
	if x >= 1 and x <= c.n and y >= 1 and y <= c.n then c.s[y][x] = ch if c.m[y][x] == 0 then c.m[y][x] = 9 end end
end
local function toneOf(v: number): number
	if v > 0.5 then return 1 elseif v > -0.28 then return 2 elseif v > -0.72 then return 3 end
	return 4
end
-- elipse com volume; edge = separa do que já está atrás com um fio escuro
local function ell(c: Ctx, cx: number, cy: number, rx: number, ry: number, mat: number, edge: boolean?)
	if edge then
		for y = 1, c.n do for x = 1, c.n do
			local nx, ny = (x - c.ox - cx) / (rx + 0.9), (y - c.oy - cy) / (ry + 0.9)
			if nx * nx + ny * ny <= 1 and c.m[y][x] ~= 0 then c.t[y][x] = 4 c.s[y][x] = "" end
		end end
	end
	for y = math.floor(cy - ry), math.ceil(cy + ry) do for x = math.floor(cx - rx), math.ceil(cx + rx) do
		local nx, ny = (x - cx) / rx, (y - cy) / ry
		if nx * nx + ny * ny <= 1 then put(c, x, y, mat, toneOf(-nx * 0.55 - ny * 0.85)) end
	end end
end
-- polígono; tom pela posição dentro da caixa (claro em cima/esquerda)
local function poly(c: Ctx, pts: { number }, mat: number, edge: boolean?, flat: number?)
	local x0, x1, y0, y1 = 99, -99, 99, -99
	for i = 1, #pts, 2 do
		x0 = math.min(x0, pts[i]) x1 = math.max(x1, pts[i])
		y0 = math.min(y0, pts[i + 1]) y1 = math.max(y1, pts[i + 1])
	end
	local function inside(x: number, y: number): boolean
		local r = false
		local j = #pts - 1
		for i = 1, #pts, 2 do
			local xi, yi, xj, yj = pts[i], pts[i + 1], pts[j], pts[j + 1]
			if (yi > y) ~= (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi then r = not r end
			j = i
		end
		return r
	end
	local cells = {}
	for y = math.floor(y0), math.ceil(y1) do for x = math.floor(x0), math.ceil(x1) do
		if inside(x + 0.01, y + 0.01) then table.insert(cells, { x, y }) end
	end end
	if edge then
		for _, p in cells do for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local x, y = p[1] + d[1] + c.ox, p[2] + d[2] + c.oy
			if x >= 1 and x <= c.n and y >= 1 and y <= c.n and c.m[y][x] ~= 0 then c.t[y][x] = 4 c.s[y][x] = "" end
		end end
	end
	local w, h = math.max(1, x1 - x0), math.max(1, y1 - y0)
	for _, p in cells do
		local nx, ny = (p[1] - x0) / w * 2 - 1, (p[2] - y0) / h * 2 - 1
		put(c, p[1], p[2], mat, flat or toneOf(-nx * 0.5 - ny * 0.7))
	end
end
local function line(c: Ctx, x1: number, y1: number, x2: number, y2: number, mat: number, tone: number, thick: number?)
	local n = math.max(1, math.ceil(math.max(math.abs(x2 - x1), math.abs(y2 - y1))))
	for i = 0, n do
		local x, y = x1 + (x2 - x1) * i / n, y1 + (y2 - y1) * i / n
		put(c, x, y, mat, tone)
		if thick == 2 then put(c, x + 1, y, mat, math.min(4, tone + 1)) end
	end
end

-- Olhos de 2x3 com brilho. x,y = canto de cima do olho esquerdo; gap = distância até o direito.
local function eyes(c: Ctx, x: number, y: number, gap: number, e: string, glow: boolean?)
	local K = if glow then "G" else "K"
	for i, ex in { x, x + gap } do
		if glow then for yy = y - 1, y + 3 do for xx = ex - 1, ex + 2 do
			local xi, yi = math.floor(xx + c.ox + 0.5), math.floor(yy + c.oy + 0.5)
			local corner = (xx == ex - 1 or xx == ex + 2) and (yy == y - 1 or yy == y + 3)
			if not corner and xi >= 1 and xi <= c.n and yi >= 1 and yi <= c.n and c.m[yi][xi] ~= 0 then sp(c, xx, yy, "K") end
		end end end
		if e == "blink" or e == "tired" then
			sp(c, ex, y + 2, K) sp(c, ex + 1, y + 2, K)
			if e == "tired" then sp(c, ex + (if i == 1 then 1 else 0), y + 1, K) end
		elseif e == "happy" then
			sp(c, ex - (if i == 1 then 1 else 0), y + 2, K) sp(c, ex + (if i == 1 then 0 else 1), y + 1, K)
			sp(c, ex + (if i == 1 then 1 else 2), y + 2, K)
		elseif e == "hurt" then
			if i == 1 then sp(c, ex, y, K) sp(c, ex + 1, y + 1, K) sp(c, ex, y + 2, K)
			else sp(c, ex + 1, y, K) sp(c, ex, y + 1, K) sp(c, ex + 1, y + 2, K) end
		elseif e == "dizzy" then
			local x0 = if i == 1 then ex - 1 else ex
			sp(c, x0, y, K) sp(c, x0 + 2, y, K) sp(c, x0 + 1, y + 1, K) sp(c, x0, y + 2, K) sp(c, x0 + 2, y + 2, K)
		elseif e == "sad" then
			-- pálpebra caída para fora, sobrancelha que sobe no meio e uma lágrima
			sp(c, ex, y + 1, K) sp(c, ex + 1, y + 1, K) sp(c, ex, y + 2, K) sp(c, ex + 1, y + 2, K)
			sp(c, ex + (if i == 1 then 1 else 0), y - 1, "K") sp(c, ex + (if i == 1 then 0 else 1), y, "K")
			sp(c, ex + (if i == 1 then 1 else 0), y + 1, "W")
			if i == 1 then sp(c, ex, y + 3, "C") sp(c, ex, y + 4, "C") end
		elseif e == "scared" then
			for dy = 0, 2 do sp(c, ex, y + dy, "W") sp(c, ex + 1, y + dy, "W") end
			sp(c, ex + 1, y + 1, "K")
			sp(c, ex + (if i == 1 then 1 else 0), y - 2, "K") sp(c, ex + (if i == 1 then 0 else 1), y - 1, "K")
		else
			for dy = 0, 2 do sp(c, ex, y + dy, K) sp(c, ex + 1, y + dy, K) end
			sp(c, ex, y, "W")
			if e == "angry" then
				-- sobrancelha inclinada
				sp(c, ex + (if i == 1 then 1 else 0), y, "K") sp(c, ex + (if i == 1 then 0 else 1), y, K)
				sp(c, ex + (if i == 1 then 0 else 1), y - 1, "K") sp(c, ex + (if i == 1 then -1 else 2), y - 2, "K")
				sp(c, ex, y + 1, "W")
			end
		end
	end
end
local function mouth(c: Ctx, x: number, y: number, e: string)
	if e == "angry" or e == "hurt" or e == "scared" or e == "say" then
		sp(c, x, y, "K") sp(c, x + 1, y, "K") sp(c, x, y + 1, "R") sp(c, x + 1, y + 1, "R")
	elseif e == "sad" then sp(c, x - 1, y + 1, "K") sp(c, x, y, "K") sp(c, x + 1, y, "K") sp(c, x + 2, y + 1, "K")
	elseif e == "happy" then sp(c, x - 1, y, "K") sp(c, x, y + 1, "K") sp(c, x + 1, y + 1, "K") sp(c, x + 2, y, "K")
	else sp(c, x, y, "K") sp(c, x + 1, y, "K") end
end
local function flame(c: Ctx, x: number, y: number, h: number, ph: number, mat: number, inner: number)
	local s = if ph == 2 then 1 else -1
	poly(c, { x - h * 0.42, y, x - h * 0.45, y - h * 0.4, x - h * 0.18, y - h * 0.62, x + 0.5 * s, y - h - 0.2, x + h * 0.32, y - h * 0.5, x + h * 0.45, y - h * 0.25, x + h * 0.4, y }, mat)
	if h >= 5 then poly(c, { x - h * 0.2, y, x - h * 0.2, y - h * 0.3, x + 0.4 * s, y - h * 0.55, x + h * 0.25, y - h * 0.2, x + h * 0.2, y }, inner, false, 1) end
end

-- ============ espécies: materiais 1 corpo, 2 segundo, 3 brilho/energia, 4 terceiro ============
-- acts = desenhos de corpo inteiro por pose (só os Chefes têm), numa folha de big x big com o pé no mesmo lugar
type Draw = (Ctx, string, number) -> ()
type Def = { n: number, pal: { { number } }, shiny: { number }?, draw: Draw, big: number?, acts: { [string]: Draw }? }
local D: { [string]: Def } = {}

-- Raposinha de brasa: orelhas pontudas, cauda de chama
D.brasinha = { n = 24, pal = { { 236, 104, 52 }, { 255, 226, 178 }, { 255, 206, 70 }, { 96, 44, 48 } }, draw = function(c, e, ph)
	flame(c, 5.5, 17, 11, ph, 1, 3)
	line(c, 7, 17, 9, 19, 1, 3, 2)
	poly(c, { 8, 23.6, 8, 20, 11, 19, 11, 23.6 }, 4) poly(c, { 15, 23.6, 15, 20, 18, 19, 18, 23.6 }, 4)
	ell(c, 13, 18, 4.6, 3.8, 1) ell(c, 14, 19.4, 2.4, 2.2, 2)
	poly(c, { 8, 10, 7.6, 2, 13, 7 }, 1) poly(c, { 14, 7, 19.6, 2, 19, 10 }, 1)
	poly(c, { 9, 8, 8.8, 4.4, 11.6, 7.2 }, 4, false, 3) poly(c, { 15.8, 7.4, 18.2, 4.4, 18, 8.4 }, 4, false, 3)
	ell(c, 13.5, 11, 6.4, 4.8, 1, true)
	ell(c, 10.6, 13.4, 3, 2, 2) ell(c, 16.6, 13.4, 3, 2, 2)
	eyes(c, 10, 9, 6, e) sp(c, 13, 12, "K") sp(c, 14, 12, "K") mouth(c, 13, 14, e)
end }

-- Vela-maga: chapéu de chama mole e manto, flutua
D.fagulha = { n = 24, pal = { { 172, 52, 74 }, { 255, 232, 196 }, { 255, 176, 48 }, { 92, 34, 78 } }, draw = function(c, e, ph)
	local s = if ph == 2 then 1 else 0
	poly(c, { 9, 13, 5 - s, 22, 8, 20.6, 10, 23.4, 12.4, 21, 15, 23.4, 17, 20.6, 20 + s, 22, 16, 13 }, 1)
	ell(c, 12.5, 12.5, 5, 4.2, 2)
	poly(c, { 4, 11, 7.5, 7, 9.4, 3.6, 14, 1.6, 18, 3.4 + s, 15.6, 4.6, 17.4, 7.4, 21, 11 }, 1, true)
	poly(c, { 4, 11.4, 6.8, 8.6, 18.4, 8.6, 21, 11.4 }, 4)
	ell(c, 18.6, 4.4 + s, 1.6, 1.6, 3)
	eyes(c, 9, 11.4, 6, e) mouth(c, 12, 15, e)
	ell(c, 4.4, 16 - s, 1.7, 1.7, 3) ell(c, 20.4, 15 + s, 1.7, 1.7, 3)
end }

-- Bigorna-touro: chifres largos, fornalha acesa na barriga
D.forjao = { n = 24, pal = { { 98, 86, 104 }, { 214, 204, 190 }, { 255, 142, 40 }, { 150, 62, 44 } }, draw = function(c, e, ph)
	poly(c, { 4, 23.6, 4.4, 18, 9.4, 18, 9.4, 23.6 }, 1) poly(c, { 14.8, 23.6, 14.8, 18, 20, 18, 20.4, 23.6 }, 1)
	ell(c, 12.3, 15, 9.4, 6.4, 1)
	ell(c, 12.3, 17.4, 4, 3, 4, true) ell(c, 12.3, 17.8, 2.8, 2, 3)
	sp(c, 10, 17, "K") sp(c, 12, 16, "K") sp(c, 12, 17, "K") sp(c, 12, 18, "K") sp(c, 12, 19, "K") sp(c, 14, 17, "K") sp(c, 14, 18, "K") sp(c, 10, 18, "K")
	poly(c, { 1.6, 2, 3.6, 2.6, 5.4, 6, 9, 7, 8, 10.4, 3.8, 9, 1.8, 6 }, 2) poly(c, { 22.8, 2, 20.8, 2.6, 19, 6, 15.6, 7, 16.6, 10.4, 20.8, 9, 22.6, 6 }, 2)
	poly(c, { 6.4, 13.4, 6, 7, 9, 5, 15.6, 5, 18.6, 7, 18.2, 13.4 }, 1, true)
	eyes(c, 8, 8, 7, e, true)
	if ph == 2 then sp(c, 11, 3, "Y") sp(c, 14, 2, "O") else sp(c, 12, 2, "Y") sp(c, 13, 4, "O") end
	line(c, 10, 12, 14, 12, 4, 3)
end }

-- Lanterna viva: alça, vidro com chama dentro, perninhas
D.lume = { n = 24, pal = { { 196, 142, 60 }, { 255, 244, 196 }, { 255, 170, 60 }, { 92, 62, 54 } }, draw = function(c, e, ph)
	line(c, 8, 7, 8, 4, 4, 2) line(c, 8, 4, 10, 2, 4, 2) line(c, 10, 2, 14, 2, 4, 1) line(c, 14, 2, 16, 4, 4, 2) line(c, 16, 4, 16, 7, 4, 3)
	line(c, 9, 21, 8, 23, 4, 2, 2) line(c, 15, 21, 15, 23, 4, 2, 2)
	ell(c, 12.2, 13.4, 6.6, 6, 2)
	flame(c, 12.2, 18.4, 5.4, ph, 3, 2)
	poly(c, { 5.6, 8.8, 9, 5.4, 15.6, 5.4, 19, 8.8 }, 1, true) poly(c, { 5.4, 21.4, 6.4, 18.2, 18.2, 18.2, 19.2, 21.4 }, 1, true)
	line(c, 5, 9, 5, 18, 1, 2, 2) line(c, 19, 9, 19, 18, 1, 4)
	eyes(c, 9, 10, 5, e)
	line(c, 4, 13, 2, 15 - ph, 4, 2) line(c, 20, 13, 22, 15 - ph, 4, 2)
end }

-- Gota-espadachim: ponta alta, nadadeira, florete de água
D.gotinha = { n = 24, pal = { { 62, 142, 232 }, { 206, 240, 255 }, { 120, 226, 255 }, { 34, 70, 150 } }, draw = function(c, e, ph)
	local s = if ph == 2 then 1 else 0
	poly(c, { 4.6, 13, 1.6, 10 + s, 2, 17 + s, 6, 17 }, 4)
	poly(c, { 6, 14, 9, 8, 10 + s, 1.6, 13.4, 7, 17.6, 14 }, 1)
	ell(c, 11.6, 15.6, 7, 6.4, 1) ell(c, 12.6, 18.6, 4, 2.8, 2)
	line(c, 7, 12, 8, 10, 2, 1) sp(c, 7, 13, "W")
	poly(c, { 7, 23.6, 8, 21, 11, 21, 11, 23.6 }, 4) poly(c, { 13, 23.6, 13, 21, 16, 21, 17, 23.6 }, 4)
	eyes(c, 9, 12, 5, e) mouth(c, 12, 16, e)
	line(c, 18, 17, 23, 7 + s, 2, 1) line(c, 17, 15, 20, 18, 3, 2) ell(c, 18.4, 17.4, 1.4, 1.4, 1, true)
end }

-- Água-viva maga: cúpula larga e tentáculos
D.maresia = { n = 24, pal = { { 108, 112, 226 }, { 196, 214, 255 }, { 110, 240, 226 }, { 62, 54, 150 } }, draw = function(c, e, ph)
	local s = if ph == 2 then 1 else -1
	for i, x in { 5, 9, 14, 18 } do
		local k = if i % 2 == 0 then s else -s
		line(c, x, 13, x + k, 17, 1, 3, 2) line(c, x + k, 17, x - k, 21, 4, 2, 2) sp(c, x - k, 22, "Q")
	end
	ell(c, 12, 9.4, 10, 7.6, 1)
	poly(c, { 2, 10, 22.6, 10, 21, 14, 18, 12.6, 15, 14.6, 12, 12.8, 9, 14.6, 6, 12.6, 3.4, 14 }, 2, true)
	ell(c, 5, 7, 1.2, 1, 3) ell(c, 11.6, 3, 1.8, 1, 3) ell(c, 19, 6.6, 1, 1, 3)
	eyes(c, 8, 5, 6, e) mouth(c, 11, 10, e)
end }

-- Baiacu-bolha: esfera transparente com nadadeiras e brilho grande
D.bolha = { n = 24, pal = { { 128, 214, 240 }, { 236, 252, 255 }, { 255, 158, 190 }, { 54, 130, 186 } }, draw = function(c, e, ph)
	local s = if ph == 2 then 1 else 0
	poly(c, { 7, 12, 1.4, 7.6 + s, 3, 13.4, 1.4, 19.4 - s, 7, 15.4 }, 3) -- cauda em leque
	-- espinhos em volta: é um baiacu
	for _, q in { { 6.4, 8, 5, 2, 10.4, 5.6 }, { 11.4, 5, 13.4, 0, 15.8, 5 }, { 16.6, 5.4, 22, 2, 20.6, 8.6 }, { 20.6, 10.4, 25, 11, 20.6, 15 }, { 19.6, 16, 23.6, 21.6, 16, 20.4 }, { 7.4, 17, 4.6, 22.6, 11, 20.6 } } do poly(c, q, 4) end
	ell(c, 13.4, 13.4, 8, 7.8, 4) ell(c, 13.4, 13.2, 7, 6.9, 1) ell(c, 14, 17, 4.8, 3, 2)
	ell(c, 9.4, 9, 1.8, 1.2, 2) sp(c, 9, 8, "W") sp(c, 10, 8, "W") sp(c, 7, 11, "W")
	eyes(c, 10, 10.6, 6, e) mouth(c, 13, 15, e) sp(c, 8, 14, "P") sp(c, 9, 14, "P") sp(c, 18, 14, "P") sp(c, 19, 14, "P")
	line(c, 11, 22, 11, 23, 3, 3, 2) line(c, 15, 22, 15, 23, 3, 3, 2)
end }

-- Peixe-isca: bocarra com dentes e lanterninha na ponta da vara
D.anzol = { n = 24, pal = { { 44, 92, 122 }, { 160, 206, 200 }, { 255, 232, 110 }, { 24, 48, 82 } }, draw = function(c, e, ph)
	local s = if ph == 2 then 1 else 0
	poly(c, { 5, 14, 1.4, 8 + s, 1.4, 19 - s }, 4)
	poly(c, { 8, 9, 10, 4, 14, 8 }, 4)
	ell(c, 11.4, 14.6, 8, 7, 1) ell(c, 11, 19, 5.6, 2.8, 2)
	line(c, 13, 7, 15, 3, 4, 2) line(c, 15, 3, 19, 2, 4, 2) line(c, 19, 2, 21, 4 + s, 4, 2) ell(c, 21, 6 + s, 1.6, 1.6, 3)
	poly(c, { 9, 15.4, 20.6, 13, 21.4, 17.4, 16, 20.4, 10, 18.4 }, 4, true, 4)
	for _, x in { 11, 14, 17, 19 } do sp(c, x, 15, "W") end
	for _, x in { 12, 15, 18 } do sp(c, x, 18, "W") end
	eyes(c, 9, 10.4, 6, e, true)
	line(c, 7, 22, 6, 23, 4, 2, 2) line(c, 14, 22, 15, 23, 4, 2, 2)
end }

-- Vespa-armadilha: listras, asas e ferrão que é raio
D.zunido = { n = 24, pal = { { 244, 196, 48 }, { 214, 240, 255 }, { 255, 250, 150 }, { 62, 46, 66 } }, draw = function(c, e, ph)
	if ph == 1 then ell(c, 6.4, 6, 4.8, 3, 2) ell(c, 14, 4.6, 5, 2.6, 2) else ell(c, 5, 10, 4, 2.4, 2) ell(c, 14.4, 7, 4, 3.4, 2) end
	ell(c, 7.6, 15, 5.8, 4.6, 1)
	line(c, 5, 11, 5, 19, 4, 2) line(c, 8, 11, 8, 19, 4, 2, 2)
	poly(c, { 3.4, 16, 1.2, 19, 3.6, 19.4, 2, 23.4, 6.6, 19 }, 3, true)
	ell(c, 16, 12.4, 5.6, 5, 4, true) ell(c, 17, 14, 3.6, 2.4, 1)
	eyes(c, 14, 10, 5, e, true)
	line(c, 14, 7, 12, 4, 4, 2) line(c, 18, 7, 21, 4, 4, 2) sp(c, 12, 3, "Y") sp(c, 21, 3, "Y")
	line(c, 12, 18, 11, 21, 4, 3) line(c, 15, 18, 15, 22, 4, 3) line(c, 18, 17, 20, 20, 4, 3)
end }

-- Golem de pedra partido por raio
D.pedraio = { n = 24, pal = { { 122, 122, 140 }, { 172, 172, 186 }, { 255, 224, 84 }, { 70, 68, 92 } }, draw = function(c, e, ph)
	poly(c, { 6, 23.6, 6, 18, 11, 18, 11, 23.6 }, 4) poly(c, { 14, 23.6, 14, 18, 19, 18, 19, 23.6 }, 4)
	poly(c, { 6, 19, 4.4, 10, 8, 7, 17, 7, 20.4, 10, 19, 19 }, 1)
	poly(c, { 1.4, 19, 1.6, 11, 4, 9, 7, 11, 6.6, 19 }, 2, true) poly(c, { 18, 19, 17.8, 11, 20.8, 9, 23.2, 11, 23.4, 19 }, 1, true)
	poly(c, { 7.4, 9, 8, 3, 11, 1.6, 16, 2.4, 17.6, 9 }, 2, true)
	eyes(c, 9, 4, 5, e, true)
	local b = if ph == 2 then "Y" else "O"
	for _, p in { { 13, 10 }, { 12, 11 }, { 11, 12 }, { 12, 13 }, { 13, 13 }, { 14, 13 }, { 13, 14 }, { 12, 15 }, { 11, 16 }, { 11, 17 } } do sp(c, p[1], p[2], "Y") end
	sp(c, 13, 11, b) sp(c, 12, 12, b) sp(c, 13, 15, b) sp(c, 3, 14, b) sp(c, 4, 15, "Y") sp(c, 21, 13, "Y") sp(c, 20, 14, b)
end }

-- Estrela elétrica: corpo de pontas
D.chispa = { n = 24, pal = { { 255, 214, 60 }, { 255, 250, 206 }, { 140, 236, 255 }, { 96, 52, 140 } }, draw = function(c, e, ph)
	local s = if ph == 2 then 0.9 else 0
	poly(c, { 12.4, 1.4 + s, 15, 7.4, 22.8 - s, 5 + s, 18.6, 11.6, 23.4 - s, 17, 17, 16.6, 17.6, 23.6, 12.4, 19.4, 7, 23.6, 7.8, 16.6, 1.4 + s, 17, 6, 11.6, 2 + s, 5 + s, 9.6, 7.4 }, 1)
	ell(c, 12.4, 12.4, 5.2, 4.8, 4)
	eyes(c, 9, 10.4, 6, e, true)
	if ph == 2 then sp(c, 3, 11, "C") sp(c, 2, 12, "C") sp(c, 21, 20, "C") sp(c, 22, 21, "C") else sp(c, 21, 2, "C") sp(c, 20, 3, "C") sp(c, 3, 20, "C") sp(c, 4, 21, "C") end
end }

-- Pilha com braços: cilindro, polo e medidor de carga
D.pilha = { n = 24, pal = { { 250, 206, 58 }, { 236, 236, 226 }, { 160, 246, 255 }, { 66, 58, 92 } }, draw = function(c, e, ph)
	local s = if ph == 2 then 1 else 0
	poly(c, { 9, 23.6, 9, 20, 11.6, 20, 11.6, 23.6 }, 4) poly(c, { 14, 23.6, 14, 20, 16.6, 20, 16.6, 23.6 }, 4)
	poly(c, { 10, 5, 10, 2, 15, 2, 15, 5 }, 3)
	poly(c, { 6, 21, 6, 6, 7.4, 4.4, 17.6, 4.4, 19, 6, 19, 21 }, 1)
	poly(c, { 6, 9, 6, 6, 7.4, 4.4, 17.6, 4.4, 19, 6, 19, 9 }, 4, true)
	poly(c, { 7.6, 16.4, 7.6, 10, 17.4, 10, 17.4, 16.4 }, 2)
	eyes(c, 9, 11, 6, e) mouth(c, 12, 14, e)
	poly(c, { 7.6, 20, 7.6, 17, 17.4, 17, 17.4, 20 }, 4, false, 3)
	for i = 0, 2 do local on = i <= (if ph == 2 then 2 else 1) sp(c, 9 + i * 3, 18, if on then "Y" else "K") sp(c, 10 + i * 3, 18, if on then "Y" else "K") end
	line(c, 5, 14, 3, 12 - s, 4, 2) line(c, 3, 11 - s, 3, 8 - s, 3, 1) line(c, 2, 8 - s, 2, 5 - s, 3, 2)
	line(c, 20, 14, 22, 12 - s, 4, 2) line(c, 22, 11 - s, 22, 8 - s, 3, 2) line(c, 23, 8 - s, 23, 5 - s, 3, 2)
end }

-- Passarinho esgrimista: topete comprido, bico, asa-lâmina
D.pluma = { n = 24, pal = { { 92, 200, 164 }, { 244, 252, 240 }, { 255, 178, 74 }, { 36, 106, 108 } }, draw = function(c, e, ph)
	local s = if ph == 2 then 1 else 0
	poly(c, { 6, 17, 1.4, 21 - s, 2, 18 - s, 1.2, 15 - s, 7, 13 }, 4)
	line(c, 10, 21, 10, 23, 3, 3) line(c, 14, 21, 14, 23, 3, 3) sp(c, 11, 23, "O") sp(c, 15, 23, "O")
	ell(c, 12, 15.8, 6, 5.8, 1) ell(c, 14, 17.6, 3.6, 3.4, 2)
	poly(c, { 12, 6, 8, 3, 3.4 - s, 1.6, 6, 5, 4, 6.4, 9, 9 }, 4) poly(c, { 12, 6, 11, 2.4, 9, 1.4, 14.4, 5 }, 1)
	ell(c, 14, 9.4, 5, 4.4, 1, true)
	poly(c, { 18, 8.6, 23, 10.6, 18, 12.2 }, 3, true)
	eyes(c, 11, 7.6, 4, e)
	poly(c, { 6, 13, 12, 13.6, 10, 17, 4 - s, 20 - s * 2 }, 4, true)
end }

-- Raia-planadora: asas enormes, cauda com pompom de vento
D.rajada = { n = 24, pal = { { 142, 218, 188 }, { 246, 255, 248 }, { 236, 250, 255 }, { 48, 112, 116 } }, draw = function(c, e, ph)
	local s = if ph == 2 then 3 else 0
	line(c, 12, 16, 11, 20, 4, 2) line(c, 11, 20, 13, 22, 4, 2) ell(c, 14.4, 22, 1.8, 1.6, 3)
	poly(c, { 12, 5, 6, 6, 1.2, 9 + s * 1.4, 4, 11 + s, 6, 15, 9.4, 14, 12, 18 }, 1) poly(c, { 12, 5, 18, 6, 23.6, 9 + s * 1.4, 20.6, 11 + s, 18.4, 15, 15, 14, 12, 18 }, 1)
	poly(c, { 11, 9, 5, 8.6, 3.6, 10 + s, 6.6, 12.4, 11, 12 }, 4, false, 2) poly(c, { 13, 9, 19.6, 8.6, 21, 10 + s, 18, 12.4, 13, 12 }, 4, false, 3)
	ell(c, 12, 10.4, 5, 5.4, 1, true) ell(c, 12, 13, 3.4, 2.8, 2)
	line(c, 9, 5, 7, 2, 4, 2) line(c, 15, 5, 17, 2, 4, 2) sp(c, 7, 1, "Q") sp(c, 17, 1, "Q")
	eyes(c, 9, 8, 5, e) mouth(c, 11, 12, e)
end }

-- Funil de vento com olhos no miolo escuro
D.redemunho = { n = 24, pal = { { 160, 220, 206 }, { 232, 252, 246 }, { 255, 236, 140 }, { 58, 74, 104 } }, draw = function(c, e, ph)
	local s = if ph == 2 then 1 else 0
	-- quatro voltas que se soltam para os lados e o pé torto: de longe é um funil, nunca uma mancha
	poly(c, { 9, 19, 15, 18.6, 12.6, 21, 8 + s, 23.8, 9, 21 }, 4)
	poly(c, { 8.6, 15.6, 17, 14.6, 21.6, 16 + s, 17, 18.6, 11, 19 }, 2, true)
	poly(c, { 17.6, 11, 17, 14, 11, 15.4, 5, 14.4, 0.8, 11 - s, 6.4, 11.4 }, 1, true)
	ell(c, 12.4, 7.6, 9, 4.2, 1, true)
	-- pontas da volta de cima: uma sobe, a outra chicoteia
	poly(c, { 4, 8.6, 1.2, 6, 1.4 + s, 1.8, 4, 4.4, 8, 4.4 }, 2) poly(c, { 17, 4.4, 20, 3.6, 23.8, 5 - s, 22, 8.6, 19, 10 }, 2)
	ell(c, 12.4, 8, 6.8, 3.2, 4)
	eyes(c, 9, 6.4, 6, e, true)
	line(c, 8, 2 + s, 14, 2 + s, 2, 1) line(c, 10, 1 + s, 12, 1 + s, 2, 2)
	line(c, 6, 13, 12, 14, 2, 1) line(c, 13, 17, 17, 16, 1, 2)
	if ph == 2 then sp(c, 2, 16, "Q") sp(c, 3, 15, "Q") sp(c, 21, 20, "Q") else sp(c, 22, 12, "Q") sp(c, 23, 13, "Q") sp(c, 4, 19, "Q") end
end }

-- Cervo-tempestade (Boss 3, mítico): galhada em coroa, juba de nuvem
D.ventania = { n = 32, pal = { { 84, 156, 146 }, { 236, 248, 244 }, { 170, 255, 226 }, { 34, 66, 84 }, { 206, 240, 232 } }, draw = function(c, e, ph)
	local s = if ph == 2 then 1 else 0
	for _, x in { 7, 12, 18, 23 } do poly(c, { x, 31.6, x, 24, x + 3, 24, x + 3, 31.6 }, if x == 7 or x == 23 then 4 else 1) line(c, x, 31, x + 2, 31, 5, 2) end
	poly(c, { 6, 23, 1.6, 17 - s, 2, 22, 1.4, 26 - s, 7, 26 }, 2)
	ell(c, 15.4, 22.6, 10, 5.6, 1)
	ell(c, 9.4, 17 + s * 0.5, 4, 3.6, 2, true) ell(c, 21.6, 17 + s * 0.5, 4, 3.6, 2, true) ell(c, 15.6, 20.4, 6, 4.6, 2, true) ell(c, 12, 19.6, 3.4, 3, 2) ell(c, 19.6, 19.6, 3.4, 3, 2)
	-- galhada
	line(c, 12, 9, 8, 6, 5, 2, 2) line(c, 8, 6, 4, 6, 5, 2) line(c, 4, 6, 2, 3, 5, 1) line(c, 8, 6, 7, 2, 5, 1, 2) line(c, 11, 8, 12, 3, 5, 1)
	line(c, 19, 9, 23, 6, 5, 2, 2) line(c, 24, 6, 28, 6, 5, 3) line(c, 28, 6, 30, 3, 5, 2) line(c, 24, 6, 25, 2, 5, 2, 2) line(c, 20, 8, 19, 3, 5, 2)
	poly(c, { 9, 12, 5.4, 10, 7, 14, 10, 15 }, 1) poly(c, { 22, 12, 26, 10, 24.4, 14, 21, 15 }, 1)
	poly(c, { 10, 9, 21.4, 9, 22, 13.4, 19, 20, 12.4, 20, 9.4, 13.4 }, 1, true) ell(c, 15.7, 18, 3, 2.2, 4)
	poly(c, { 14, 9, 17.6, 9, 16.6, 14, 15, 14 }, 2, false, 1)
	eyes(c, 11, 12, 8, e, true)
	sp(c, 14, 18, "K") sp(c, 17, 18, "K")
	if ph == 2 then sp(c, 2, 2, "C") sp(c, 15, 4, "C") sp(c, 16, 3, "C") else sp(c, 30, 2, "C") sp(c, 15, 3, "C") sp(c, 16, 4, "C") sp(c, 7, 1, "C") end
end }

-- Tartaruga de cascalho: casco de pedras empilhadas
D.cascalho = { n = 24, pal = { { 154, 124, 88 }, { 196, 176, 140 }, { 126, 186, 92 }, { 104, 80, 66 } }, draw = function(c, e, _ph)
	poly(c, { 3, 23.6, 3, 19, 7.4, 19, 7.4, 23.6 }, 2) poly(c, { 12, 23.6, 12, 19, 16.4, 19, 16.4, 23.6 }, 2)
	ell(c, 9.6, 14.6, 8.4, 6.8, 1)
	ell(c, 5.4, 14, 2.8, 2.4, 4, true) ell(c, 10.4, 10.4, 3.4, 2.6, 2, true) ell(c, 12, 15.6, 3, 2.4, 4, true) ell(c, 7.4, 17.8, 2.4, 1.6, 1, true)
	ell(c, 9, 7.6, 3, 1.2, 3) sp(c, 7, 6, "V") sp(c, 11, 6, "V")
	poly(c, { 1.4, 20, 18, 20, 17, 21.6, 2.4, 21.6 }, 4)
	ell(c, 18.4, 14.8, 4.6, 4.4, 2, true)
	eyes(c, 16, 12.6, 4, e) mouth(c, 18, 17, e)
end }

-- Mandrágora espinhosa: folhas no topo, braço de espinho
D.raiz = { n = 24, pal = { { 190, 138, 88 }, { 232, 196, 146 }, { 104, 188, 78 }, { 112, 70, 52 } }, draw = function(c, e, ph)
	local s = if ph == 2 then 1 else 0
	poly(c, { 12, 8, 4 - s, 6, 2, 1.6 + s, 9, 3 }, 3) poly(c, { 12, 8, 20 + s, 6, 22, 1.6 + s, 15, 3 }, 3) poly(c, { 9.6, 7, 12, 1.4, 14.6, 7 }, 3, true)
	poly(c, { 9, 19, 5, 23.6, 8, 23.6, 11.6, 20 }, 4) poly(c, { 12.4, 20, 16, 23.6, 19, 23.6, 15, 19 }, 4)
	ell(c, 12, 13.6, 6.2, 6.8, 1) ell(c, 12, 17, 3.8, 2.8, 2)
	line(c, 7, 9, 9, 9, 1, 4) line(c, 15, 8, 17, 9, 1, 4)
	eyes(c, 9, 11, 5, e) mouth(c, 12, 15, e)
	line(c, 6, 15, 3, 17 + s, 1, 3, 2)
	poly(c, { 17, 13, 20, 11, 23.4, 4 + s, 23, 13, 19.6, 17 }, 4, true) sp(c, 19, 10, "V") sp(c, 21, 15, "V")
end }

-- Geodo aberto: casca de pedra, cristais por dentro
D.geodo = { n = 24, pal = { { 102, 92, 108 }, { 236, 210, 255 }, { 190, 104, 246 }, { 66, 54, 84 } }, draw = function(c, e, ph)
	-- três cristais bem separados, cada um para um lado: o vão entre eles desce até a casca
	poly(c, { 4.6, 15, 1.4, 8.6, 1.8, 4, 5.4, 7.6, 8, 14 }, 3) poly(c, { 10.2, 14, 9.4, 6, 12.4, 0.2, 15.4, 6, 14.6, 14 }, 3) poly(c, { 17.4, 14, 19.4, 10, 23.6, 6.6, 23.2, 10.6, 20.6, 15 }, 3)
	line(c, 11, 5, 11, 11, 2, 1) line(c, 3, 7, 5, 11, 2, 1) line(c, 21, 9, 20, 11, 2, 1)
	poly(c, { 5, 23.6, 5, 20, 10, 20, 10, 23.6 }, 4) poly(c, { 14.6, 23.6, 14.6, 20, 19.6, 20, 19.6, 23.6 }, 4)
	poly(c, { 1.4, 18, 3, 13.4, 6, 15, 8.6, 15, 10.4, 13, 14.4, 13, 16, 15, 19, 14.8, 21.6, 13.4, 23.4, 18, 20.6, 21.6, 16.6, 22, 8, 22, 3.8, 21.6 }, 1, true)
	ell(c, 12.2, 17.8, 5.8, 3.2, 4)
	eyes(c, 8, 16, 7, e, true)
	sp(c, 4, 18, "Q") sp(c, 20, 17, "Q") sp(c, 21, 19, "U")
	if ph == 2 then sp(c, 12, 3, "W") sp(c, 22, 8, "W") sp(c, 7, 3, "U") else sp(c, 2, 6, "W") sp(c, 13, 6, "W") sp(c, 19, 4, "U") end
end }

-- Toupeira-bocarra (Boss 2, mítico): meio enterrada, mandíbula e garras
D.tocaia = { n = 32, pal = { { 112, 78, 72 }, { 238, 222, 190 }, { 255, 122, 74 }, { 58, 38, 50 }, { 150, 116, 78 } }, draw = function(c, e, ph)
	local s = if ph == 2 then 1 else 0
	for _, q in { { 6, 13, 1.6, 6, 10, 9 }, { 9, 10, 8, 2, 14, 7 }, { 13.4, 8, 16.2, 1.4, 19, 8 }, { 18.4, 7, 24.4, 2, 23.4, 10 }, { 22.4, 9, 30.8, 6, 26.4, 13 } } do poly(c, q, 2) end
	ell(c, 16, 17, 11.4, 11, 1, true)
	-- focinho em estrela
	-- boca
	poly(c, { 5.6, 17, 27, 17, 25, 26 + s, 23, 29, 9, 29, 7.4, 26 + s }, 4, true, 4)
	ell(c, 16, 25 + s, 5, 2.4, 3)
	for _, x in { 7, 11, 15, 19, 23 } do poly(c, { x, 17, x + 3.4, 17, x + 1.7, 21.4 }, 2, false, 1) end
	for _, x in { 9, 13, 18, 22 } do poly(c, { x, 27.4 + s, x + 1.6, 23.6 + s, x + 3.2, 27.4 + s }, 2, false, 2) end
	ell(c, 16, 14.6, 2.6, 1.8, 3, true)
	eyes(c, 9, 9.6, 12, e, true)
	-- garras
	ell(c, 4.6, 24 - s, 3.6, 3.4, 1, true) ell(c, 27.6, 24 - s, 3.6, 3.4, 1, true)
	for i = 0, 2 do line(c, 2 + i * 2.4, 26 - s, 2 + i * 2.4, 29 - s, 2, 1) line(c, 25.4 + i * 2.4, 26 - s, 25.4 + i * 2.4, 29 - s, 2, 2) end
	-- monte de terra
	ell(c, 6, 31, 5, 2.4, 5, true) ell(c, 16, 31.4, 7, 2.6, 5, true) ell(c, 26, 31, 5, 2.4, 5, true)
end }

A.Species = D
A.pen = { put = put, sp = sp, ell = ell, poly = poly, line = line, eyes = eyes, flame = flame } -- os pincéis, para BossSprites
D.chispa.shiny = { 96, 208, 255 } D.pilha.shiny = { 96, 230, 170 }

local function finish(c: Ctx): { string }
	local out = {}
	for y = 1, c.n do
		local row = table.create(c.n, ".")
		for x = 1, c.n do
			if c.s[y][x] ~= "" then row[x] = c.s[y][x]
			elseif c.m[y][x] ~= 0 and c.m[y][x] ~= 9 then row[x] = CH[c.m[y][x]][c.t[y][x]]
			else
				for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
					local yy, xx = y + d[2], x + d[1]
					if yy >= 1 and yy <= c.n and xx >= 1 and xx <= c.n and c.m[yy][xx] ~= 0 and c.m[yy][xx] ~= 9 then row[x] = "z" break end
				end
			end
		end
		out[y] = table.concat(row)
	end
	return out
end

local cache: { [string]: { string } } = {}
-- a pose que esta espécie sabe desenhar ("" = só o desenho de sempre)
function A.act(id: string, v: string?): string
	local d = D[id]
	return if v and d and d.acts and d.acts[v] then v else ""
end
function A.creature(id: string, expr: string, ph: number, v: string?): { string }
	local act = A.act(id, v)
	local key = id .. expr .. ph .. act
	local g = cache[key]
	if g then return g end
	local d = D[id] or D.brasinha
	local c: Ctx
	if act ~= "" then
		local big = d.big or d.n -- A.act já garantiu que acts existe
		c = new(big, (big - d.n) / 2, big - d.n)
		local draw = (d.acts :: any)[act]
		draw(c, expr, ph)
	else
		c = new(d.n)
		d.draw(c, expr, ph)
	end
	local made = finish(c)
	cache[key] = made
	return made
end

-- rampa de 4 tons: claro puxa para o quente, escuro para o azul-roxo
function A.ramp(rgb: { number }): { { number } }
	local r, g, b = rgb[1], rgb[2], rgb[3]
	local function mix(k: number, tr: number, tg: number, tb: number): { number }
		return { math.floor(r + (tr - r) * k), math.floor(g + (tg - g) * k), math.floor(b + (tb - b) * k) }
	end
	return { mix(0.38, 255, 250, 220), { r, g, b }, mix(0.36, 56, 26, 84), mix(0.62, 36, 16, 62) }
end
A.Fixed = {
	K = { 28, 18, 38 }, W = { 255, 255, 255 }, R = { 206, 62, 78 }, G = { 255, 240, 150 }, Y = { 255, 240, 130 }, O = { 255, 160, 50 },
	Q = { 170, 255, 236 }, P = { 255, 150, 176 }, C = { 160, 246, 255 }, V = { 132, 214, 92 }, U = { 226, 170, 255 }, N = { 240, 230, 208 }, M = { 190, 172, 160 },
} :: { [string]: { number } }
-- shiny troca o corpo por ouro e o segundo tom por violeta, mantendo a forma
function A.palette(id: string, shiny: boolean?): { [string]: { number } }
	local d = D[id] or D.brasinha
	local p: { [string]: { number } } = {}
	for k, v in A.Fixed do p[k] = v end
	for i, rgb in d.pal do
		local base = rgb
		if shiny then
			if i == 1 then base = d.shiny or { 255, 204, 92 } elseif i == 4 then base = { 128, 74, 190 } end
		end
		for t, v in A.ramp(base) do p[CH[i][t]] = v end
	end
	p.z = { math.floor(d.pal[1][1] * 0.16 + 10), math.floor(d.pal[1][2] * 0.12 + 6), math.floor(d.pal[1][3] * 0.16 + 22) }
	return p
end
-- ============ Treinador e NPCs: 28x28, cabeça grande, braço que muda por pose ============
-- materiais: 1 pele, 2 cabelo, 3 roupa, 4 calça, 5 couro/arma
export type Look = { skin: { number }, hair: { number }, outfit: { number }, style: number, prop: string?, leaves: boolean? }
local TN = 28
local function leg(c: Ctx, x: number, lift: number, fwd: number)
	line(c, x, 21, x + fwd * 0.5, 24 - lift, 4, 2, 2)
	line(c, x + 1, 21, x + 1 + fwd * 0.5, 24 - lift, 4, 3, 2)
	poly(c, { x - 0.6 + fwd, 27.6 - lift, x - 0.6 + fwd, 24.4 - lift, x + 2.6 + fwd, 24.4 - lift, x + 4 + fwd, 25.8 - lift, x + 4 + fwd, 27.6 - lift }, 5)
end
local function crossbow(c: Ctx, x: number, y: number, loaded: boolean)
	line(c, x - 2, y, x + 5, y, 5, 2) line(c, x - 2, y + 1, x + 2, y + 1, 5, 4)
	line(c, x + 3, y - 4, x + 5, y - 2, 5, 1) line(c, x + 5, y - 2, x + 5, y + 2, 5, 2) line(c, x + 3, y + 4, x + 5, y + 2, 5, 3)
	for k = -3, 3 do sp(c, x + (if loaded then math.abs(k) else 3), y + k, "W") end
	if loaded then sp(c, x + 6, y, "Y") sp(c, x + 7, y, "Y") end
end
-- vara de pescar: bend = quanto o peixe puxa a ponta. A linha cai reta da ponta até a água
local function rod(c: Ctx, x: number, y: number, bend: number, down: number)
	line(c, x - 3, y + 3, x + 4, y - 6, 5, 2) line(c, x + 4, y - 6, x + 6, y - 11 + bend, 5, 1) line(c, x + 6, y - 11 + bend, x + 7, y - 11 + bend * 2, 5, 1)
	for yy = y - 10 + bend * 2, down do sp(c, x + 7, yy, "W") end
end
-- v: stand walk1..walk4 aim fire guard cheer cast talk crouch kneel · fall (caído) sit mug (sentado) · fish pull write write2 forge strike (trabalho dos moradores)
function A.trainerGrid(look: Look, v: string, e: string, ph: number): { string }
	local c = new(TN)
	local s = if ph == 2 then 1 else 0
	local sat = v == "sit" or v == "mug" or v == "write" or v == "write2"
	local bob = if sat then 4 elseif v == "kneel" then 3 elseif v == "crouch" then 2 else 0
	-- capa curta atrás (balança com ph)
	if v == "fall" then poly(c, { 9, 15, 7.4, 23, 9, 24, 12, 22 }, 3, false, 4) -- estendida embaixo de quem caiu
	elseif look.leaves then
		-- Manto de Folhas: a capa termina em pontas, como folhas penduradas
		poly(c, { 9, 15 + bob, 3 - s, 20 + bob, 5 - s, 21 + bob, 3 - s, 24 + bob - s, 6, 23.6 + bob, 6.4, 26 + bob, 9, 23.6 + bob, 12, 24 + bob }, 3, false, 4)
	else poly(c, { 9, 15 + bob, 5 - s, 23 + bob - s, 8, 24 + bob, 12, 22 + bob }, 3, false, 4) end
	-- braço de trás
	if v == "cheer" then line(c, 9, 17, 5, 11, 3, 3, 2) ell(c, 5.4, 9.8, 1.2, 1.2, 1)
	elseif v ~= "aim" and v ~= "fire" and v ~= "fall" and v ~= "strike" and v ~= "forge" then line(c, 9, 17 + bob, 7, 20 + bob, 3, 3, 2) ell(c, 7.4, 21 + bob, 1.2, 1.1, 1) end
	-- pernas
	if v == "walk1" then leg(c, 10, 0, -2) leg(c, 14, 1, 2)
	elseif v == "walk2" then leg(c, 11, 2, 0) leg(c, 14, 0, 0)
	elseif v == "walk3" then leg(c, 12, 1, 4) leg(c, 12, 0, -4)
	elseif v == "walk4" then leg(c, 11, 0, 0) leg(c, 14, 2, 0)
	elseif v == "aim" or v == "fire" or v == "guard" or v == "strike" or v == "forge" then leg(c, 9, 0, -1) leg(c, 15, 0, 1)
	elseif v == "kneel" then line(c, 10, 25, 6, 26, 4, 3, 2) line(c, 10, 26, 6, 27, 4, 3, 2) poly(c, { 3, 27.6, 3, 24.4, 6, 24.4, 6, 27.6 }, 5) leg(c, 16, 0, 2)
	elseif v == "fall" then -- uma perna esticada, o joelho da outra no ar
		leg(c, 10, 0, 0) line(c, 15, 21, 19, 22, 4, 2, 2) line(c, 15, 22, 19, 23, 4, 3, 2) line(c, 18, 23, 15, 26, 4, 3, 2) poly(c, { 14, 27.6, 14, 24.8, 17, 24.8, 18.6, 26, 18.6, 27.6 }, 5)
	elseif sat then -- joelho dobrado para a frente, sola no chão
		line(c, 11, 25, 17, 25, 4, 4, 2) line(c, 11, 26, 18, 26, 4, 4, 2) poly(c, { 16, 27.6, 16, 25, 19, 25, 20.6, 26.2, 20.6, 27.6 }, 5)
	else leg(c, 10, 0, 0) leg(c, 14, 0, 0) end
	-- tronco: casaco, cinto, fivela
	poly(c, { 8.6, 23 + bob, 9.4, 15 + bob, 18, 15 + bob, 18.8, 23 + bob }, if look.leaves then 5 else 3, true)
	line(c, 9, 21 + bob, 18, 21 + bob, 5, if look.leaves then 4 else 3) sp(c, 14, 21 + bob, "Y") sp(c, 13, 21 + bob, "Y")
	if look.leaves then
		-- duas fileiras de folhas nos ombros, com a nervura clara
		poly(c, { 7.4, 15 + bob, 20, 15 + bob, 20.4, 19 + bob, 18.6, 18 + bob, 17.4, 20.4 + bob, 15.6, 18 + bob, 14, 20.4 + bob, 12.4, 18 + bob, 10.6, 20.4 + bob, 9, 18 + bob, 7, 19.4 + bob }, 3, true)
		for i, x in { 8, 11, 15, 18 } do
			line(c, x, 16 + bob, x + (if i < 3 then -1 else 1), 19 + bob, 3, 1)
			line(c, x + 1, 17 + bob, x + 1, 18 + bob, 3, 4)
		end
	else line(c, 14, 17 + bob, 14, 20 + bob, 3, 4) end
	if look.prop == "apron" then poly(c, { 10, 24 + bob, 10, 17 + bob, 17.4, 17 + bob, 17.4, 24 + bob }, 5, true)
		for y = 17 + bob, 23 + bob do for x = 10, 17 do sp(c, x, y, if x >= 16 or y >= 23 + bob then "M" else "N") end end
		sp(c, 12, 20 + bob, "M") sp(c, 13, 20 + bob, "M") sp(c, 14, 20 + bob, "M")
	end
	-- cabeça
	local hy = 9 + bob
	ell(c, 13.4, hy, 6.6, 6, 2)
	ell(c, 14.4, hy + 1.6, 5.4, 4.6, 1)
	-- rosto sempre claro: sobe um tom da sombra
	for y = 1, TN do for x = 1, TN do if c.m[y][x] == 1 and y < 17 + bob and x > 8 then c.t[y][x] = math.max(1, c.t[y][x] - 1) end end end
	if look.prop ~= "hood" then ell(c, 8.4, hy + 2, 1.4, 1.6, 1, true) end
	if look.style == 2 then
		poly(c, { 7, hy - 2, 5.4, hy + 7, 9, hy + 7.6, 9.4, hy }, 2)
		poly(c, { 7, hy, 8, hy - 6, 14, hy - 7.6, 20, hy - 4.6, 20.4, hy - 0.4, 16, hy - 2.6, 11, hy - 1 }, 2, true)
	elseif look.style == 3 then
		poly(c, { 7, hy - 1, 5, hy - 6, 9, hy - 5.4, 10, hy - 8, 13, hy - 5.6, 17, hy - 8, 17.4, hy - 5, 21.6, hy - 5, 20, hy - 0.6, 17, hy - 2.4, 13, hy - 0.6, 10, hy - 2 }, 2, true)
	else
		poly(c, { 7, hy + 1, 6.6, hy - 4, 10, hy - 7, 17, hy - 7.2, 20.6, hy - 4, 20.4, hy - 0.4, 18, hy - 2, 16, hy - 0.4, 14, hy - 2.4, 11, hy - 0.4, 9, hy - 1 }, 2, true)
	end
	if look.prop == "hat" then
		poly(c, { 3.6, hy - 2, 6, hy - 4.4, 21, hy - 4.4, 23.6, hy - 2 }, 5, true) poly(c, { 8, hy - 4, 9.4, hy - 7.4, 17.6, hy - 7.4, 19, hy - 4 }, 5, true)
	elseif look.prop == "hood" then
		poly(c, { 5.6, hy + 6, 5.6, hy - 3, 9, hy - 7, 17, hy - 7, 21, hy - 3, 20.4, hy - 0.6, 15, hy - 3, 10, hy - 1, 9, hy + 6 }, 3, true)
	elseif look.prop == "band" then
		line(c, 7, hy - 2, 20, hy - 2, 3, 1) line(c, 7, hy - 1, 20, hy - 1, 3, 3) line(c, 6, hy - 1, 4 - s, hy + 2, 3, 2, 2)
	end
	eyes(c, 12, hy + (if e == "happy" then 0 else 1), 5, e)
	if e == "happy" or e == "angry" or e == "hurt" or e == "scared" or e == "say" then mouth(c, 14, hy + 4, e) else sp(c, 15, hy + 5, "R") end
	sp(c, 11, hy + 4, "P") sp(c, 19, hy + 4, "P")
	if look.prop == "beard" then
		poly(c, { 10, hy + 3.6, 19.6, hy + 3.6, 18, hy + 8, 14, hy + 9.4, 11, hy + 8 }, 2, true) sp(c, 14, hy + 5, "R") sp(c, 15, hy + 5, "R")
	else -- cachecol
		line(c, 10, 15 + bob, 18, 15 + bob, 5, 1) line(c, 10, 16 + bob, 17, 16 + bob, 5, 3)
	end
	-- braço da frente e o que ele segura
	if v == "aim" or v == "fire" then
		line(c, 16, 17, 19, 17, 3, 1, 2) line(c, 16, 18, 19, 18, 3, 3, 2)
		crossbow(c, if v == "fire" then 19 else 20, 16, v == "aim") ell(c, 19.6, 17.6, 1.2, 1.2, 1)
		if v == "fire" and s == 1 then sp(c, 27, 14, "Y") sp(c, 27, 18, "Y") sp(c, 26, 16, "W") sp(c, 27, 16, "Y") end
	elseif v == "guard" then
		line(c, 16, 18, 20, 15, 3, 1, 2)
		for y = 9, 19 do for x = 22, 27 do sp(c, x, y, if y == 9 or y == 19 or x == 22 or x == 27 then "W" else "C") end end
		for _, q in { { 24, 13 }, { 25, 13 }, { 23, 14 }, { 24, 14 }, { 25, 14 }, { 26, 14 }, { 24, 15 }, { 25, 15 } } do sp(c, q[1], q[2], "W") end
		ell(c, 21.4, 15.6, 1.3, 1.3, 1)
	elseif v == "cheer" then line(c, 18, 17, 22, 11, 3, 1, 2) ell(c, 22.6, 9.8, 1.3, 1.3, 1)
	elseif v == "cast" then
		line(c, 17, 17, 21, 13, 3, 1, 2)
		for y = 4, 11 do for x = 21, 26 do sp(c, x, y, if y == 4 or y == 11 or x == 21 or x == 26 then "Y" else "O") end end
		sp(c, 23, 7, "W") sp(c, 24, 7, "W") sp(c, 23, 8, "W") sp(c, 24, 8, "W") ell(c, 22.4, 12.4, 1.3, 1.3, 1)
	elseif v == "fall" then line(c, 17, 17, 20, 18, 3, 1, 2) line(c, 20, 18, 20, 21, 3, 2, 2) ell(c, 20.4, 22, 1.2, 1.2, 1)
	elseif sat then
		-- a outra perna por cima, com o joelho alto
		line(c, 13, 25, 18, 22, 4, 1, 2) line(c, 13, 26, 18, 23, 4, 3, 2) line(c, 19, 23, 21, 26, 4, 2, 2) poly(c, { 20, 27.6, 20, 25, 23, 25, 24.8, 26.2, 24.8, 27.6 }, 5, true)
		if v == "sit" then line(c, 17, 20, 18, 21, 3, 1, 2) ell(c, 19.4, 21.6, 1.2, 1.1, 1)
		elseif v == "mug" then
			line(c, 17, 20, 20, 19, 3, 1, 2) ell(c, 20.6, 19, 1.2, 1.2, 1)
			for y = 16, 20 do for x = 21, 24 do sp(c, x, y, if y == 16 then "O" elseif x == 24 then "M" else "N") end end
			sp(c, 25, 17, "M") sp(c, 26, 18, "M") sp(c, 25, 19, "M")
			sp(c, 22 + s, 14, "W") sp(c, 23 - s, 12, "W") -- fumacinha
		else
			-- caderno aberto no joelho; o lápis anda de um lado ao outro
			for y = 18, 22 do for x = 18, 25 do sp(c, x, y, if y == 22 or x == 25 then "M" elseif x == 22 then "M" else "N") end end
			for i = 0, (if v == "write2" then 2 else 1) do sp(c, 19 + i, 19, "K") sp(c, 23 + i % 2, 19 + i // 2 * 2, "K") sp(c, 19 + i, 21, "K") end
			local px = if v == "write2" then 23 else 20
			line(c, 16, 20, 18, 21, 3, 1, 2)
			sp(c, px, 21 - s, "K") sp(c, px + 1, 20 - s, "Y") sp(c, px + 2, 19 - s, "Y") sp(c, px + 3, 18 - s, "O") ell(c, px + 2.6, 20.6 - s, 1.2, 1.1, 1)
		end
	elseif v == "fish" or v == "pull" then
		line(c, 16, 17, 18, 18, 3, 1, 2) line(c, 16, 18, 18, 19, 3, 3, 2)
		if v == "fish" then rod(c, 20, 17, s, 23) sp(c, 27, 24, "R") sp(c, 26, 25, "Q") sp(c, 25, 25, "Q")
		else -- fisgou: a ponta verga e um peixinho sai da água
			rod(c, 20, 15, 3, 15) for i, q in { { 26, 26 }, { 25, 27 }, { 25, 27 }, { 25, 27 }, { 26, 26 }, { 25, 27 } } do for x = q[1], q[2] do sp(c, x, 15 + i + s, if x == 25 then "Q" else "C") end end sp(c, 25, 17 + s, "K") sp(c, 24, 23, "Q") sp(c, 27, 24, "Q")
		end
		ell(c, 18.6, 18, 1.3, 1.3, 1)
	elseif v == "forge" then -- marreta no alto, atrás da cabeça; a pinça segura o ferro
		line(c, 9, 17, 6, 11, 3, 3, 2) line(c, 7, 11, 4, 5, 5, 2) poly(c, { 1.6, 6, 1.6, 1.6, 8.4, 1.6, 8.4, 6 }, 4, true) line(c, 2, 2, 7, 2, 4, 1) ell(c, 6.4, 10, 1.3, 1.3, 1)
		line(c, 17, 18, 20, 20, 3, 1, 2) line(c, 21, 21, 23, 22, 4, 2) line(c, 23, 23, 27, 23, 3, 2) for x = 23, 26 do sp(c, x, 23, if x < 25 then "O" else "Y") end ell(c, 21, 20.6, 1.2, 1.2, 1)
	elseif v == "strike" then
		line(c, 16, 17, 20, 18, 3, 1, 2) line(c, 16, 18, 20, 19, 3, 3, 2) line(c, 20, 18, 24, 19, 5, 2) poly(c, { 22.6, 22, 22.6, 16.4, 27, 16.4, 27, 22 }, 4, true) line(c, 23, 17, 26, 17, 4, 1) ell(c, 20.6, 18.4, 1.3, 1.3, 1)
		for x = 22, 27 do sp(c, x, 23, if x % 2 == 0 then "Y" else "O") end
		sp(c, 21, 21 - s, "Y") sp(c, 20, 19 - s * 2, "O") sp(c, 27, 14 - s, "Y") sp(c, 24, 13 - s, "O")
	elseif v == "talk" then line(c, 17, 18, 21, 16 - s, 3, 1, 2) ell(c, 22, 15 - s, 1.2, 1.2, 1)
	else
		line(c, 18, 17 + bob, 19, 20 + bob, 3, 2, 2)
		if look.prop == nil or look.prop == "band" then crossbow(c, 20, math.min(23, 22 + bob), false) end
		ell(c, 19.4, 21 + bob, 1.2, 1.1, 1)
	end
	return finish(c)
end
function A.trainerPalette(look: Look): { [string]: { number } }
	local p: { [string]: { number } } = {}
	for k, v in A.Fixed do p[k] = v end
	for i, rgb in { look.skin, look.hair, look.outfit, { 74, 66, 98 }, { 146, 96, 58 } } do
		for t, v in A.ramp(rgb) do p[CH[i][t]] = v end
	end
	p.z = { 30, 20, 40 }
	return p
end

return A
