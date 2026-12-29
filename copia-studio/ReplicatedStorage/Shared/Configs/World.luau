--!strict
-- Geografia do mundo: pontos importantes e zonas de criaturas. Tudo em um lugar só para ajustar fácil.
local W = {}
W.Fires = {
	village = { pos = Vector3.new(0, 0, 26), name = { pt = "Fogueira da Vila", en = "Village Campfire" } },
	ruins = { pos = Vector3.new(-30, 0, -150), name = { pt = "Fogueira das Ruínas", en = "Ruins Campfire" } },
	deep = { pos = Vector3.new(250, 0, 70), name = { pt = "Fogueira da Mata Funda", en = "Deepwood Campfire" } },
}
W.Bosses = {
	boss1 = { pos = Vector3.new(-35, 0, -215), name = { pt = "Clareira das Ruínas", en = "Ruins Clearing" }, sub = { pt = "Chefe  ·  Ainda se ouve um martelo", en = "Boss  ·  You can still hear a hammer" } },
	boss2 = { pos = Vector3.new(335, 0, 115), name = { pt = "Toca Funda", en = "Deep Burrow" }, sub = { pt = "Chefe  ·  Decore a saída", en = "Boss  ·  Memorize the way out" } },
	boss3 = { pos = Vector3.new(-290, 0, -270), name = { pt = "Pico da Tormenta", en = "Stormpeak" }, sub = { pt = "Chefe  ·  Segure o chapéu", en = "Boss  ·  Hold on to your hat" } },
}
-- quem chega à noite pela primeira vez vê a Mara de frente: é com ela que a seta manda falar
-- pos = trabalho (de dia) · seat = lugar em volta da fogueira da vila (começo da noite), fora da roda de quem descansa · home = porta de casa (até o sol nascer)
W.Npcs = {
	mara = { pos = Vector3.new(-40, 0, 34), seat = Vector3.new(0, 0, 16.8), home = Vector3.new(-31, 0, 10), name = "Mara", role = { pt = "Pescadora", en = "Fisher" } },
	tito = { pos = Vector3.new(52, 0, 46), seat = Vector3.new(-9.6, 0, 25), home = Vector3.new(28.9, 0, 38.4), name = "Tito", role = { pt = "Menino do Vento", en = "Wind Boy" } },
	brasa = { pos = Vector3.new(24, 0, -8), seat = Vector3.new(9.6, 0, 25), home = Vector3.new(30.1, 0, -20.7), name = "Dona Brasa", role = { pt = "Ferreira e Comerciante", en = "Smith & Merchant" } },
}
-- Zonas de criaturas. Elemento do habitat bate com as criaturas de cada zona. "top" = até que nível a área acompanha o jogador.
-- species = de dia · night = de noite · storm = na tempestade (vale mais que a noite). O número é o peso no sorteio.
W.Zones = {
	-- de noite as Fagulhas acendem as ruínas; a chuva apaga as pequenas e chama os Forjões
	{ id = "ruins_fire", name = { pt = "Ruínas da Forja", en = "Forge Ruins" }, center = Vector3.new(-30, 0, -115), radius = 70, level = { 2, 4 }, top = 14, cap = 4, species = { brasinha = 5, fagulha = 2, forjao = 3 }, night = { brasinha = 2, fagulha = 5, forjao = 3 }, storm = { brasinha = 1, fagulha = 2, forjao = 7 } },
	-- de noite a Lagoa é das Maresias; na tempestade as Bolhas sobem
	{ id = "pond", name = { pt = "Lagoa do Eco", en = "Echo Pond" }, center = Vector3.new(-60, 0, 60), radius = 55, level = { 1, 3 }, top = 10, cap = 4, species = { gotinha = 5, maresia = 3, bolha = 2 }, night = { gotinha = 2, maresia = 6, bolha = 2 }, storm = { gotinha = 3, maresia = 2, bolha = 5 } },
	-- de noite os Zunidos cantam; na tempestade é a vez das Pilhas
	{ id = "hill", name = { pt = "Morro do Vento", en = "Windy Hill" }, center = Vector3.new(70, 0, 20), radius = 55, level = { 2, 4 }, top = 14, cap = 4, species = { zunido = 2, pedraio = 4, pilha = 2 }, night = { zunido = 5, pedraio = 3, pilha = 2 }, storm = { zunido = 2, pedraio = 2, pilha = 6 } },
	-- de noite o orvalho traz sentinelas de Nácar ao campo; na tempestade o raio procura lugar aberto
	{ id = "meadow", name = { pt = "Campina Clara", en = "Bright Meadow" }, center = Vector3.new(30, 0, 120), radius = 70, level = { 1, 3 }, top = 10, cap = 3, species = { pluma = 6 }, night = { pluma = 4, gotinha = 2 }, storm = { pluma = 3, zunido = 3 } },
	-- o Geodo só sai do chão de noite ou na tempestade, e nessas horas sempre há um
	{ id = "forest", name = { pt = "Mata Funda", en = "Deepwood" }, center = Vector3.new(170, 0, 20), radius = 90, level = { 3, 6 }, top = 20, cap = 5, species = { cascalho = 4, raiz = 2, geodo = 2 }, night = { cascalho = 2, raiz = 2, geodo = 3 }, storm = { cascalho = 2, raiz = 3, geodo = 3 } },
}
W.Village = { center = Vector3.new(0, 0, 8), radius = 46, name = { pt = "Vila do Lume", en = "Ember Village" } }
W.Region = { min = Vector3.new(-340, 0, -320), max = Vector3.new(400, 0, 260) }
-- Trilhas (linha quebrada) e regiões do chão. O servidor pinta por aqui e o cliente planta por aqui, então os dois sempre concordam.
W.Pond = { center = Vector3.new(-48, 0, 52), radius = 22 }
-- distância até o meio da lagoa, com a margem recortada que o mapa pinta: até 20 é água
function W.shore(x: number, z: number): number return math.sqrt((x - W.Pond.center.X) ^ 2 + (z - W.Pond.center.Z) ^ 2) + math.noise(x * 0.09, z * 0.09, 21) * 7 end
W.Hill = { center = Vector3.new(60, 0, 50), radius = 17, height = 5.2 }
W.Paths = {
	{ width = 8, pts = { { -14, -28 }, { -22, -52 }, { -30, -84 }, { -25, -114 }, { -30, -150 }, { -35, -192 } } },
	{ width = 8, pts = { { 32, 16 }, { 72, 21 }, { 112, 16 }, { 152, 26 }, { 200, 20 }, { 236, 36 }, { 250, 70 }, { 292, 94 }, { 335, 112 } } },
	{ width = 7, pts = { { 8, 40 }, { 14, 66 }, { 26, 92 }, { 30, 120 } } },
	{ width = 6, pts = { { -26, 24 }, { -42, 31 } } },
	{ width = 7, pts = { { -35, -192 }, { -92, -206 }, { -150, -226 }, { -215, -240 }, { -286, -268 } } },
	{ width = 5, pts = { { 58, 20 }, { 60, 31 } } },
}
-- Marcos das trilhas (Server/Map/Landmarks): lugar e o espaço que pedem. Nenhuma árvore ou pedra solta nasce em cima.
W.Marks = {
	smith = { pos = Vector3.new(-66, 0, -114), r = 17 },
	tree = { pos = Vector3.new(172, 0, 0), r = 19 },
	rock = { pos = Vector3.new(-152, 0, -254), r = 16 },
	vane1 = { pos = Vector3.new(-100, 0, -219), r = 7 }, vane2 = { pos = Vector3.new(-133, 0, -230), r = 7 }, vane3 = { pos = Vector3.new(-166, 0, -240), r = 7 },
	vane4 = { pos = Vector3.new(-200, 0, -248), r = 7 }, vane5 = { pos = Vector3.new(-233, 0, -259), r = 7 },
}
-- Poças da chuva: nascem uma a uma enquanto chove e somem aos poucos depois. size = largura em passos.
W.Puddles = {
	{ x = -9, z = -7, size = 3.4 }, { x = 12, z = 15, size = 2.8 }, { x = -23, z = 26, size = 3 }, { x = 11, z = 55, size = 2.8 },
	{ x = 38, z = 17, size = 3.4 }, { x = -19, z = -45, size = 3 }, { x = -28, z = -96, size = 3.2 }, { x = 116, z = 17, size = 3.6 },
}
-- Lama em volta da Lagoa, onde ficam pegadas; com o chão molhado as trilhas também viram lama. No pico a neve marca sempre (W.snowy)
W.Mud = { from = 21.5, to = 34 }
-- distância até a trilha mais perto, já descontando a largura (negativo = em cima dela)
function W.pathGap(x: number, z: number): number
	local best = math.huge
	for _, p in W.Paths do
		for i = 1, #p.pts - 1 do
			local a, b = p.pts[i], p.pts[i + 1]
			local dx, dz = b[1] - a[1], b[2] - a[2]
			local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
			local ex, ez = x - a[1] - dx * t, z - a[2] - dz * t
			best = math.min(best, math.sqrt(ex * ex + ez * ez) - p.width / 2)
		end
	end
	return best
end
function W.muddy(x: number, z: number, wet: boolean): boolean
	local d = math.sqrt((x - W.Pond.center.X) ^ 2 + (z - W.Pond.center.Z) ^ 2)
	return (d > W.Mud.from and d < W.Mud.to) or (wet and d >= W.Mud.to and W.pathGap(x, z) < 0)
end
local function near(x: number, z: number, cx: number, cz: number): number return math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2) end
function W.marked(x: number, z: number): boolean
	for _, q in W.Marks do if near(x, z, q.pos.X, q.pos.Z) < q.r then return true end end
	return false
end
-- região de um ponto; "wob" borra a fronteira
function W.biome(x: number, z: number, wob: number?): string
	local n = wob or 0
	if near(x, z, -48, 52) < 25 + n * 0.2 then return "pond" end
	if near(x, z, 60, 50) < 20 then return "hill" end
	if near(x, z, 0, 8) < 38 + n * 0.2 then return "village" end
	if near(x, z, -290, -270) < 74 + n then return "peak" end
	if near(x, z, -200, -242) < 62 + n then return "peak" end -- a subida já é do pico: cinza, seca e com neve; antes dela sobra um trecho verde, perto das ruínas
	if near(x, z, 335, 115) < 58 + n then return "burrow" end
	if near(x, z, -33, -205) < 74 + n or near(x, z, -30, -125) < 52 + n then return "ruins" end
	if near(x, z, 32, 128) < 72 + n then return "meadow" end
	if near(x, z, 205, 30) < 122 + n then return "forest" end
	return "grass"
end
function W.snowy(x: number, z: number): boolean return W.biome(x, z) == "peak" end
return W
