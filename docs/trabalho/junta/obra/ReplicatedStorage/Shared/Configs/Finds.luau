--!strict
-- Os Achados: 24 coisas escondidas no vale (10 baús, 12 nomes perdidos, 2 lunetas). Lugares, prêmios e todos os textos.
-- Cada pessoa acha os seus (slot.finds[id] = true). As contas estão em Logic/FindRules; quem paga é o FindService; quem desenha é o FindsController.
-- Mudou um lugar? Rode bancada/G2_achados_mapa: ele monta o mapa e diz se dá para chegar lá.
local F = {}
export type T = { pt: string, en: string }
export type Prize = { gold: number?, seals: number?, mat: string?, n: number?, relic: boolean? }
export type Guard = { species: string, level: number, top: number, at: Vector3 }
export type Find = {
	id: string, kind: string, region: string, pos: Vector3, yaw: number,
	lock: string?, -- só baú: nil = aberto a todos, "guard", "night", "rain", "Water" ou "Fire" (a carta que o fecho pede na frente do deck)
	name: T, text: T, prize: Prize?, guard: Guard?,
	views: { { pos: Vector3, dist: number, yaw: number } }?, -- só luneta: por onde o olhar passeia
}
local V = Vector3.new

-- ===== Números =====
F.Near = 10 -- passos: distância do botão
F.Reach = 16 -- o servidor aceita até aqui (folga para a rede)
F.Draw = 110 -- a tela desenha a esta distância, e apaga um pouco depois
F.Glint = 3 -- segundos entre dois brilhos de quem ainda tem o que dar
F.Apart = 11 -- nenhuma árvore ou pedra solta nasce a esta distância de um achado
F.Sniff = 40 -- faro do Pavio
F.SniffTalk = 45 -- segundos entre duas falas do faro
F.Spy = { secs = 6, beams = 20, reach = 130 } -- luneta: cena, fachos e até onde ela mostra
F.LastReach = 40 -- perto do Lume, com os doze nomes: a cena toca
-- Criatura que dorme ao lado do baú: ronca, para de roncar (aviso), espia. Quem anda enquanto ela espia, acorda
F.Nap = {
	snore = { 2.6, 4 }, warn = 0.5, peek = { 1.2, 1.6 },
	slack = 0.4, -- começo da espiada que não conta: o tempo do aviso chegar ao aparelho e da pessoa parar
	moved = 1.3, -- passos andados que ela percebe
	near = 16, tiptoe = 4.6, -- perto dela a pessoa anda na ponta dos pés (passos por segundo)
	touch = 5, reach = 9, -- o botão deste baú só aparece bem perto: correr até ele numa roncada só não dá
	wake = 0.8, -- segundos entre o susto e o começo da luta
	spawn = 85, leave = 115, -- a criatura só existe com a pessoa por perto
	rest = 3, -- depois de uma luta, o tempo de se situar
}

F.Regions = {
	{ id = "vila", name = { pt = "Vila do Lume", en = "Ember Village" } }, { id = "lagoa", name = { pt = "Lagoa do Eco", en = "Echo Pond" } },
	{ id = "morro", name = { pt = "Morro do Vento", en = "Windy Hill" } }, { id = "campina", name = { pt = "Campina Clara", en = "Bright Meadow" } },
	{ id = "ruinas", name = { pt = "Ruínas da Forja", en = "Forge Ruins" } }, { id = "mata", name = { pt = "Mata Funda", en = "Deepwood" } },
	{ id = "pico", name = { pt = "Pico da Tormenta", en = "Stormpeak" } },
} :: { { id: string, name: T } }

-- ===== Os baús =====
-- text = o que mais havia dentro. A conta da estrada: 25 de ouro, ou 1 Selo, ou 2 materiais por encontro
local chests: { Find } = {
	{ id = "praca", kind = "chest", region = "vila", pos = V(-15, 0.62, 6), yaw = 20, prize = { gold = 50 }, name = { pt = "Baú da Praça", en = "Square Chest" },
		text = { pt = "Três moedas, um botão e um bilhete: \"não é aqui\".", en = "Three coins, a button and a note: \"not here\"." } },
	{ id = "horta", kind = "chest", region = "vila", pos = V(15, 0.62, 37), yaw = -15, prize = { seals = 2 }, name = { pt = "Baú da Horta", en = "Garden Chest" },
		text = { pt = "Os Selos estavam dentro de uma meia. A outra meia é outro mistério.", en = "The Seals were inside a sock. The other sock is another mystery." } },
	{ id = "forja", kind = "chest", region = "ruinas", lock = "guard", pos = V(10, 0.46, -120), yaw = 10, prize = { gold = 80, mat = "Fire", n = 4 }, name = { pt = "Baú do Sono Pesado", en = "Heavy Sleeper's Chest" },
		guard = { species = "forjao", level = 2, top = 14, at = V(-4.6, 0, 1.2) },
		text = { pt = "E um travesseiro de pedra. Reserva. Bem usado.", en = "And a stone pillow. A spare one. Well used." } },
	{ id = "raizes_sono", kind = "chest", region = "mata", lock = "guard", pos = V(206, 0.46, -14), yaw = -10, prize = { seals = 3, mat = "Earth", n = 3 }, name = { pt = "Baú da Soneca", en = "Nap Chest" },
		guard = { species = "raiz", level = 3, top = 20, at = V(4.6, 0, 1.2) },
		text = { pt = "E um relógio parado, com um bilhete: \"só mais cinco minutinhos\".", en = "And a stopped clock with a note: \"just five more minutes\"." } },
	{ id = "neve", kind = "chest", region = "pico", lock = "guard", pos = V(-238, 0.46, -222), yaw = 15, prize = { relic = true }, name = { pt = "Baú do Cobertor", en = "Blanket Chest" },
		guard = { species = "pilha", level = 8, top = 22, at = V(-4.6, 0, 1.2) },
		text = { pt = "Estava enrolada num cobertor. Ainda quentinho. De quem?", en = "It was wrapped in a blanket. Still warm. Whose?" } },
	{ id = "luar", kind = "chest", region = "campina", lock = "night", pos = V(84, 0.46, 128), yaw = -12, prize = { seals = 3 }, name = { pt = "Baú Coruja", en = "Night Owl Chest" },
		text = { pt = "E uma lata de luar. Vazia. Alguém bebeu tudo.", en = "And a can of moonlight. Empty. Somebody drank it all." } },
	{ id = "pijama", kind = "chest", region = "mata", lock = "night", pos = V(304, 0.46, 150), yaw = -20, prize = { gold = 120 }, name = { pt = "Baú de Pijama", en = "Pajama Chest" },
		text = { pt = "E um pijama listrado. O baú pede que ninguém comente.", en = "And a striped pajama. The chest asks you not to tell anyone." } },
	{ id = "sapo", kind = "chest", region = "lagoa", lock = "rain", pos = V(-61, 0.85, 29), yaw = 0, prize = { relic = true }, name = { pt = "Baú-Sapo", en = "Frog Chest" },
		text = { pt = "E três moscas. Ele insistiu que você levasse.", en = "And three flies. He insisted you take them." } },
	{ id = "brasa", kind = "chest", region = "ruinas", lock = "Water", pos = V(-72, 0.46, -86), yaw = 25, prize = { gold = 60, mat = "Fire", n = 5 }, name = { pt = "Baú Esquentado", en = "Hot-Headed Chest" },
		text = { pt = "E um balde furado. Isso explica muita coisa.", en = "And a bucket with a hole. That explains a lot." } },
	{ id = "cipo", kind = "chest", region = "mata", lock = "Fire", pos = V(146, 0.46, -26), yaw = -8, prize = { gold = 60, mat = "Earth", n = 5 }, name = { pt = "Baú Enraizado", en = "Rooted Chest" },
		text = { pt = "E uma muda com um bilhete: \"desculpa o abraço\".", en = "And a sapling with a note: \"sorry about the hug\"." } },
}

-- ===== Os nomes perdidos =====
local names: { Find } = {
	{ id = "joca", kind = "name", region = "vila", pos = V(3, 0.46, -49), yaw = 0, name = { pt = "Joca", en = "Joca" }, text = { pt = "Dizia que ia só ali e voltava.", en = "Always said: \"just over there and back\"." } },
	{ id = "dalva", kind = "name", region = "vila", pos = V(-54, 0.46, 1), yaw = 20, name = { pt = "Dalva", en = "Dalva" }, text = { pt = "Acordava antes do galo. O galo nunca perdoou.", en = "Woke up before the rooster. The rooster never forgave it." } },
	{ id = "nando", kind = "name", region = "vila", pos = V(57, 0.46, -1), yaw = -20, name = { pt = "Nando", en = "Nando" }, text = { pt = "Perdeu a mesma botina onze vezes. Achou doze.", en = "Lost the same boot eleven times. Found it twelve." } },
	{ id = "quim", kind = "name", region = "lagoa", pos = V(-80, 0.46, 55), yaw = 30, name = { pt = "Quim", en = "Quim" }, text = { pt = "Pescava o dia todo e devolvia tudo. Gostava era da conversa.", en = "Fished all day and threw it all back. Came for the chat." } },
	{ id = "zefa", kind = "name", region = "lagoa", pos = V(-50, 0.46, 82), yaw = 0, name = { pt = "Zefa", en = "Zefa" }, text = { pt = "Contava as estrelas e faltava uma. Era a do bolso.", en = "Counted the stars and one was missing. It was in her pocket." } },
	{ id = "tonho", kind = "name", region = "morro", pos = V(60, 0.46, 78), yaw = 0, name = { pt = "Tonho", en = "Tonho" }, text = { pt = "Subiu o Morro para brigar com o vento. Voltaram amigos.", en = "Climbed the Hill to fight the wind. They came back friends." } },
	{ id = "gil", kind = "name", region = "morro", pos = V(90, 0.46, 46), yaw = -15, name = { pt = "Gil", en = "Gil" }, text = { pt = "Fez uma pipa tão boa que ela foi embora sem ele.", en = "Made a kite so good that it left without him." } },
	{ id = "bia", kind = "name", region = "campina", pos = V(30, 0.46, 162), yaw = 0, name = { pt = "Bia", en = "Bia" }, text = { pt = "Plantou um botão para nascer camisa. Nasceu flor. Usou assim mesmo.", en = "Planted a button to grow a shirt. Grew a flower. Wore it anyway." } },
	{ id = "filo", kind = "name", region = "campina", pos = V(-28, 0.46, 124), yaw = 20, name = { pt = "Filó", en = "Filó" }, text = { pt = "Fazia sopa para dez e morava só. Nunca sobrou sopa.", en = "Made soup for ten and lived alone. There was never any left." } },
	{ id = "gaspar", kind = "name", region = "ruinas", pos = V(-67, 0.46, -190), yaw = 25, name = { pt = "Gaspar", en = "Gaspar" }, text = { pt = "Batia no ferro e pedia desculpa. O ferro caprichava.", en = "Hit the iron and apologized. The iron did its best for him." } },
	{ id = "ondina", kind = "name", region = "mata", pos = V(122, 0.46, 48), yaw = -10, name = { pt = "Ondina", en = "Ondina" }, text = { pt = "Cantava torto de propósito, para a mata entrar no coro.", en = "Sang off-key on purpose, so the woods would join in." } },
	{ id = "lurdes", kind = "name", region = "pico", pos = V(-116, 0.46, -256), yaw = 20, name = { pt = "Lurdes", en = "Lurdes" }, text = { pt = "Subia com dois casacos. Um era de quem esquecesse.", en = "Climbed with two coats. One was for whoever forgot theirs." } },
}

-- ===== Os lugares altos =====
local scopes: { Find } = {
	{ id = "luneta_morro", kind = "scope", region = "morro", pos = V(64, 5.2, 44), yaw = 241, prize = { gold = 40 }, name = { pt = "Luneta do Morro", en = "Hill Spyglass" },
		text = { pt = "Daqui a vila cabe na palma da mão. Cuidado para não fechar.", en = "From here the village fits in your palm. Careful not to close it." },
		views = { { pos = V(0, 6, 8), dist = 62, yaw = 0.5 }, { pos = V(-48, 4, 52), dist = 60, yaw = 0.2 }, { pos = V(60, 8, 50), dist = 70, yaw = -0.4 } } },
	{ id = "luneta_pico", kind = "scope", region = "pico", pos = V(-184, 0.46, -262), yaw = 34, prize = { seals = 1 }, name = { pt = "Luneta da Subida", en = "Climber's Spyglass" },
		text = { pt = "Lá embaixo, uma luzinha pequena. É a vila deixando acesa para você.", en = "Way down there, one small light. The village left it on for you." },
		views = { { pos = V(-150, 6, -240), dist = 64, yaw = -0.5 }, { pos = V(-290, 14, -270), dist = 84, yaw = 0.4 }, { pos = V(-184, 6, -262), dist = 70, yaw = 0 } } },
}

F.List = {} :: { Find }
F.ById = {} :: { [string]: Find }
F.Names = {} :: { Find }
for _, list in { chests, names, scopes } do for _, f in list do table.insert(F.List, f) F.ById[f.id] = f if f.kind == "name" then table.insert(F.Names, f) end end end

-- ===== Marcos dos nomes =====
-- say = fala do Pavio (Configs/Pavio)
F.Marks = {
	{ at = 4, prize = { seals = 2 }, say = "names4" }, { at = 8, prize = { seals = 4 }, say = "names8" }, { at = 12, prize = {}, say = "names12" },
} :: { { at: number, prize: Prize, say: string } }
F.Title = "lembra" -- Configs/Cosmetics: "Quem Lembra"
F.RelicPick = { "trevo", "lente", "apito", "perola", "selo", "brasa" } -- baú de relíquia: a primeira que a pessoa ainda não tem
F.Last = "ultimo" -- slot.finds[F.Last]: a cena dos doze nomes já tocou e o título já é dela

-- ===== Textos =====
F.Kinds = {
	chest = { pt = "Abrir", en = "Open" }, name = { pt = "Lembrar", en = "Remember" }, scope = { pt = "Olhar", en = "Look" },
} :: { [string]: T }
F.Unknown = { pt = "um nome apagado", en = "a faded name" }
F.Hint = { -- segunda linha do botão, por fecho
	guard = { pt = "ande só enquanto ela ronca", en = "move only while it snores" }, night = { pt = "acordado, por enquanto", en = "awake, for now" },
	rain = { pt = "de boca aberta", en = "mouth wide open" }, Water = { pt = "o fecho está em brasa", en = "the lock is red-hot" }, Fire = { pt = "a raiz não solta", en = "the roots won't let go" },
} :: { [string]: T }
F.Shut = { -- a mesma linha quando ainda não dá
	night = { pt = "de olho fechado", en = "eyes shut" }, rain = { pt = "de boca fechada", en = "mouth shut" }, Water = F.Hint.Water, Fire = F.Hint.Fire,
} :: { [string]: T }
F.Rule = { pt = "Ande só enquanto ela ronca. Parou o ronco, parou você.", en = "Move only while it snores. Snoring stops, you stop." }
F.Peek = { pt = "NÃO SE MEXA", en = "DON'T MOVE" }
F.Listen = { pt = "PSIU...", en = "SHH..." }
-- por que ainda não dá (FindRules.why)
F.Why = {
	night = { pt = "O baú abre um olho só. \"Eu trabalho de noite.\" E dorme de novo.", en = "The chest opens one eye. \"I work nights.\" Back to sleep." },
	rain = { pt = "O sapo aperta a boca. Só abre quando chove. É uma questão de princípios.", en = "The frog keeps its mouth shut. It only opens in the rain. It's a matter of principle." },
	Water = { pt = "O fecho está pelando! Uma carta de Água na frente do deck resolve.", en = "The lock is burning hot! A Water card at the front of your deck will fix it." },
	Fire = { pt = "As raízes abraçaram o baú. Só soltam com uma carta de Fogo na frente do deck.", en = "Roots are hugging the chest. Only a Fire card at the front of your deck will make them let go." },
	battle = { pt = "Depois da luta. O baú espera.", en = "After the fight. The chest will wait." }, wake = { pt = "Primeiro resolva com quem acordou.", en = "First, deal with whoever woke up." },
	far = { pt = "Chegue mais perto.", en = "Get closer." },
} :: { [string]: T }
F.Woke = { pt = "ACORDOU!", en = "IT WOKE UP!" }
F.Won = { pt = "Agora o baú é seu. Ninguém mais ronca por aqui.", en = "The chest is yours now. Nobody's snoring around here anymore." }
F.Tricked = { pt = "%s usa %s no fecho!", en = "%s uses %s on the lock!" }
F.Count = { pt = "Achados %d de %d", en = "Finds %d of %d" }
F.NameCount = { pt = "Nomes lembrados: %d de %d", en = "Names remembered: %d of %d" }
F.Beams = { pt = "Cada luz é uma coisa que você ainda não achou.", en = "Every light is something you haven't found yet." }
F.NoBeams = { pt = "Nada escondido por perto. Você já achou tudo daqui!", en = "Nothing hidden nearby. You've found it all around here!" }
F.Waiting = { pt = "As doze luzes esperam por você no Lume.", en = "The twelve lights are waiting for you at the Lume." }
F.Scene = {
	title = { pt = "Os Doze Nomes", en = "The Twelve Names" },
	lines = {
		{ pt = "As doze luzes param de girar. Elas estavam só esperando você chegar.", en = "The twelve lights stop spinning. They were only waiting for you to arrive." },
		{ pt = "Uma por uma, elas entram no lampião. Joca foi primeiro. Disse que era só ali.", en = "One by one, they go into the lamp. Joca went first. Said it was just over there." },
		{ pt = "Ninguém aqui vai esquecer de novo. E agora todo mundo sabe o nome de quem lembra.", en = "Nobody here will forget again. And now everyone knows the name of the one who remembers." },
	},
	won = { pt = "TÍTULO NOVO: Quem Lembra", en = "NEW TITLE: The One Who Remembers" },
}
F.Menu = {
	title = { pt = "ACHADOS", en = "FINDS" }, all = { pt = "Você achou tudo. Tudo mesmo.", en = "You found everything. Really everything." },
	left = { pt = "faltam %d", en = "%d left" }, done = { pt = "tudo achado", en = "all found" },
	tip = { pt = "Baús, nomes e lunetas. O Pavio sente quando está perto.", en = "Chests, names and spyglasses. Wick can sense them nearby." },
}

-- perto demais de um achado para nascer árvore, pedra solta ou capim?
function F.close(x: number, z: number, r: number): boolean
	for _, f in F.List do
		local dx, dz = f.pos.X - x, f.pos.Z - z
		if dx * dx + dz * dz < r * r then return true end
	end
	return false
end
return F
