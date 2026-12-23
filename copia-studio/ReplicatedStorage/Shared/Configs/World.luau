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
-- Zonas de criaturas. Elemento do habitat bate com as criaturas de cada zona.
W.Zones = {
	{ id = "ruins_fire", center = Vector3.new(-30, 0, -115), radius = 70, level = { 2, 4 }, cap = 4, species = { brasinha = 5, fagulha = 2, forjao = 3 } },
	{ id = "pond", center = Vector3.new(-60, 0, 60), radius = 55, level = { 1, 3 }, cap = 4, species = { gotinha = 5, maresia = 3, bolha = 2 } },
	{ id = "hill", center = Vector3.new(70, 0, 20), radius = 55, level = { 2, 4 }, cap = 4, species = { zunido = 2, pedraio = 4, pilha = 2 } },
	{ id = "meadow", center = Vector3.new(30, 0, 120), radius = 70, level = { 1, 3 }, cap = 3, species = { pluma = 6 } },
	{ id = "forest", center = Vector3.new(170, 0, 20), radius = 90, level = { 3, 6 }, cap = 5, species = { cascalho = 4, raiz = 2, geodo = 2 } },
}
W.Region = { min = Vector3.new(-340, 0, -320), max = Vector3.new(400, 0, 260) }
return W
