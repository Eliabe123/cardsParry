--!strict
-- Geografia do mundo: pontos importantes e zonas de criaturas. Tudo em um lugar só para ajustar fácil.
local W = {}
W.Fires = {
	village = { pos = Vector3.new(0, 0, 26), name = { pt = "Fogueira da Vila", en = "Village Campfire" } },
	ruins = { pos = Vector3.new(-30, 0, -150), name = { pt = "Fogueira das Ruínas", en = "Ruins Campfire" } },
	deep = { pos = Vector3.new(250, 0, 70), name = { pt = "Fogueira da Mata Funda", en = "Deepwood Campfire" } },
}
W.Bosses = {
	boss1 = { pos = Vector3.new(-35, 0, -215), name = { pt = "Clareira das Ruínas", en = "Ruins Clearing" } },
	boss2 = { pos = Vector3.new(335, 0, 115), name = { pt = "Toca Funda", en = "Deep Burrow" } },
	boss3 = { pos = Vector3.new(-290, 0, -270), name = { pt = "Pico da Tormenta", en = "Stormpeak" } },
}
W.Npcs = {
	mara = { pos = Vector3.new(-40, 0, 34), name = "Mara", role = { pt = "Pescadora", en = "Fisher" } },
	tito = { pos = Vector3.new(52, 0, 46), name = "Tito", role = { pt = "Menino do Vento", en = "Wind Boy" } },
	brasa = { pos = Vector3.new(24, 0, -8), name = "Dona Brasa", role = { pt = "Ferreira e Comerciante", en = "Smith & Merchant" } },
}
-- Zonas de criaturas. Elemento do habitat bate com as criaturas de cada zona. "top" = até que nível a área acompanha o jogador.
W.Zones = {
	{ id = "ruins_fire", name = { pt = "Ruínas da Forja", en = "Forge Ruins" }, center = Vector3.new(-30, 0, -115), radius = 70, level = { 2, 4 }, top = 14, cap = 4, species = { brasinha = 5, fagulha = 2, forjao = 3 } },
	{ id = "pond", name = { pt = "Lagoa do Eco", en = "Echo Pond" }, center = Vector3.new(-60, 0, 60), radius = 55, level = { 1, 3 }, top = 10, cap = 4, species = { gotinha = 5, maresia = 3, bolha = 2 } },
	{ id = "hill", name = { pt = "Morro do Vento", en = "Windy Hill" }, center = Vector3.new(70, 0, 20), radius = 55, level = { 2, 4 }, top = 14, cap = 4, species = { zunido = 2, pedraio = 4, pilha = 2 } },
	{ id = "meadow", name = { pt = "Campina Clara", en = "Bright Meadow" }, center = Vector3.new(30, 0, 120), radius = 70, level = { 1, 3 }, top = 10, cap = 3, species = { pluma = 6 } },
	{ id = "forest", name = { pt = "Mata Funda", en = "Deepwood" }, center = Vector3.new(170, 0, 20), radius = 90, level = { 3, 6 }, top = 20, cap = 5, species = { cascalho = 4, raiz = 2, geodo = 2 } },
}
W.Village = { center = Vector3.new(0, 0, 8), radius = 46, name = { pt = "Vila do Lume", en = "Ember Village" } }
W.Region = { min = Vector3.new(-340, 0, -320), max = Vector3.new(400, 0, 260) }
-- Trilhas (linha quebrada) e regiões do chão. O servidor pinta por aqui e o cliente planta por aqui, então os dois sempre concordam.
W.Pond = { center = Vector3.new(-48, 0, 52), radius = 22 }
W.Hill = { center = Vector3.new(60, 0, 50), radius = 17, height = 5.2 }
W.Paths = {
	{ width = 8, pts = { { -14, -28 }, { -22, -52 }, { -30, -84 }, { -25, -114 }, { -30, -150 }, { -35, -192 } } },
	{ width = 8, pts = { { 32, 16 }, { 72, 21 }, { 112, 16 }, { 152, 26 }, { 200, 20 }, { 236, 36 }, { 250, 70 }, { 292, 94 }, { 335, 112 } } },
	{ width = 7, pts = { { 8, 40 }, { 14, 66 }, { 26, 92 }, { 30, 120 } } },
	{ width = 6, pts = { { -26, 24 }, { -42, 31 } } },
	{ width = 7, pts = { { -35, -192 }, { -92, -206 }, { -150, -226 }, { -215, -240 }, { -286, -268 } } },
	{ width = 5, pts = { { 58, 20 }, { 60, 31 } } },
}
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
local function near(x: number, z: number, cx: number, cz: number): number return math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2) end
-- região de um ponto; "wob" borra a fronteira
function W.biome(x: number, z: number, wob: number?): string
	local n = wob or 0
	if near(x, z, -48, 52) < 25 + n * 0.2 then return "pond" end
	if near(x, z, 60, 50) < 20 then return "hill" end
	if near(x, z, 0, 8) < 38 + n * 0.2 then return "village" end
	if near(x, z, -290, -270) < 74 + n then return "peak" end
	if near(x, z, 335, 115) < 58 + n then return "burrow" end
	if near(x, z, -33, -205) < 74 + n or near(x, z, -30, -125) < 52 + n then return "ruins" end
	if near(x, z, 32, 128) < 72 + n then return "meadow" end
	if near(x, z, 205, 30) < 122 + n then return "forest" end
	return "grass"
end
return W
