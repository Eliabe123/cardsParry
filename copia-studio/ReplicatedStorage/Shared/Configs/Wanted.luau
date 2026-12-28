--!strict
-- Procurados: as oito lutas do mural do Seu Bento. Aqui ficam os textos e todos os números; as regras estão em Server/Core/Twists.
-- flame = chamas do Lume acesas para o cartaz chegar. level e top = nível dela, que cresce com a pessoa entre os dois (Enemies.wildLevel).
-- night = só aparece de noite. title = título que só este cartaz dá.
-- prize = só na 1ª captura, por cima do prêmio de luta comum. xp = perto do que paga um passo da Jornada do mesmo capítulo: é ele que tira as lutas soltas entre
-- um Chefe e o outro. Medido em ferramentas/simula/jornada.luau (CAPITULOS=agora): do Chefe 2 ao 3, a pessoa mediana fazia 22 lutas comuns sem ele e faz 7 com 300
local W = {}
export type Two = { pt: string, en: string }
export type Poster = { id: string, flame: number, species: string, level: number, top: number, name: Two, crime: Two, rule: Two, where: Two, night: boolean?, prize: { gold: number, seals: number, xp: number }, title: string, pos: Vector3 }
W.Order, W.Posters = {} :: { string }, {} :: { [string]: Poster }
local list: { any } = {
	{ id = "brasao", flame = 0, species = "brasinha", level = 3, top = 14, title = "w_brasao", prize = { gold = 80, seals = 2, xp = 60 },
		name = { pt = "Brasinha, o Terrível", en = "Emberling the Terrible" },
		crime = { pt = "Declarou guerra ao padeiro. Queria o pão queimado.", en = "Declared war on the baker. Wanted the burnt bread." },
		rule = { pt = "Muda de forma quando apanha. A última é um tombo.", en = "Changes form when hurt. The last one is a faceplant." },
		where = { pt = "Ruínas da Forja, posando numa pedra alta.", en = "Forge Ruins, posing on a tall rock." } },
	{ id = "gemeas", flame = 1, species = "gotinha", level = 5, top = 14, title = "w_gemeas", prize = { gold = 110, seals = 2, xp = 150 },
		name = { pt = "Pinga e Ping", en = "Drip and Drop" },
		crime = { pt = "Uma distrai, a outra pinga na sopa.", en = "One distracts you, the other drips in the soup." },
		rule = { pt = "São duas! Derrube uma e corra: ela levanta em 2 rodadas.", en = "There are two! Drop one and hurry: it gets up in 2 rounds." },
		where = { pt = "Beira da Lagoa do Eco. As duas beiras.", en = "Shore of Echo Pond. Both shores." } },
	{ id = "dorminhoco", flame = 1, species = "pedraio", level = 5, top = 14, title = "w_dorminhoco", prize = { gold = 110, seals = 2, xp = 150 },
		name = { pt = "Pedraio Soneca", en = "Snoozing Stonebolt" },
		crime = { pt = "Dormiu na ponte. Ronca em trovão.", en = "Fell asleep on the bridge. Snores thunder." },
		rule = { pt = "Dormindo não ataca. Acordado, bate bem mais forte.", en = "Asleep, it won't attack. Awake, it hits much harder." },
		where = { pt = "Morro do Vento. Siga o ronco.", en = "Windy Hill. Follow the snoring." } },
	{ id = "atrasado", flame = 1, species = "zunido", level = 5, top = 14, title = "w_atrasado", prize = { gold = 110, seals = 2, xp = 150 },
		name = { pt = "Zunido Atrasado", en = "Late Buzzfang" },
		crime = { pt = "Furou a fila do pão. Disse que era rapidinho.", en = "Cut the bread line. Said it would be quick." },
		rule = { pt = "Tem hora marcada: vai embora depois de 6 turnos.", en = "It has an appointment: it leaves after 6 turns." },
		where = { pt = "Morro do Vento, olhando o relógio.", en = "Windy Hill, checking its watch." } },
	{ id = "escuro", flame = 2, species = "fagulha", level = 8, top = 18, night = true, title = "w_escuro", prize = { gold = 150, seals = 3, xp = 300 },
		name = { pt = "Fagulha Apaga-Luz", en = "Lights-Out Sparkmage" },
		crime = { pt = "Apagou os lampiões da vila. Agora tem medo do escuro.", en = "Put out every lamp in town. Now it's afraid of the dark." },
		rule = { pt = "No escuro ela apanha menos. Um Parry acende tudo.", en = "In the dark it takes less damage. One Parry lights it all up." },
		where = { pt = "Ruínas da Forja, só de noite.", en = "Forge Ruins, only at night." } },
	{ id = "chumbo", flame = 2, species = "pluma", level = 8, top = 18, title = "w_chumbo", prize = { gold = 150, seals = 3, xp = 300 },
		name = { pt = "Pluma de Chumbo", en = "Lead Featherkin" },
		crime = { pt = "Sentou no banco da praça. Era uma vez um banco.", en = "Sat on the plaza bench. There used to be a bench." },
		rule = { pt = "Um golpe só, lento e pesado. O Parry nele racha a Postura.", en = "Just one hit, slow and heavy. Parry it to crack its Posture." },
		where = { pt = "Campina Clara, no buraco com formato de pluma.", en = "Bright Meadow, in the feather-shaped hole." } },
	{ id = "espelho", flame = 2, species = "geodo", level = 8, top = 18, title = "w_espelho", prize = { gold = 150, seals = 3, xp = 300 },
		name = { pt = "Geodo Espelhado", en = "Mirror Geodeling" },
		crime = { pt = "Imita todo mundo. O Bento pediu para parar. Ele também.", en = "Copies everybody. Bento told it to stop. So did it." },
		rule = { pt = "Fica com o elemento do último golpe que levou.", en = "It takes the element of the last hit it took." },
		where = { pt = "Mata Funda, entre duas poças bem limpas.", en = "Deepwood, between two very clean puddles." } },
	{ id = "voce", flame = 3, species = "brasinha", level = 11, top = 20, title = "w_voce", prize = { gold = 220, seals = 4, xp = 400 }, -- espécie de verdade: a da carta da frente
		name = { pt = "Você?", en = "You?" },
		crime = { pt = "Comeu fiado na vila inteira. No seu nome.", en = "Ate on credit all over town. In your name." },
		rule = { pt = "Repete o que você acabou de fazer. Escolha bem.", en = "It repeats whatever you just did. Choose wisely." },
		where = { pt = "Perto do Lume, no lugar onde você estava.", en = "Near the Flame, right where you were." } },
}
-- hp = vezes a vida comum; hit = vezes o golpe comum. Medido em ferramentas/simula/procurados.luau: quem joga na média vence de 65% a 85% na 1ª vez.
-- O golpe comum do mapa quase não assusta quem tem o nível certo (com 1,7 vezes todo mundo vencia): por isso os números altos
W.Num = {
	-- second e third: fração da vida em que muda de forma; rage: golpe da 2ª em diante; scene: segundos que a luta espera a pose
	brasao = { hp = 1.6, hit = 4.2, second = 0.60, third = 0.25, rage = 1.15, scene = 1.6 },
	-- rise: rodadas até a caída levantar; back: com quanta vida (na 2ª vez, a metade da metade)
	gemeas = { hp = 0.7, hit = 4.2, rise = 2, back = 0.5 },
	-- first: rodadas do 1º sono; awake: rodadas acordado; nap: os outros sonos
	dorminhoco = { hp = 1.8, hit = 5.5, first = 3, awake = 3, nap = 2 },
	atrasado = { hp = 1, hit = 1, turns = 6 },
	escuro = { hp = 1.6, hit = 4, dark = 0.8, lit = 1.3 },
	-- hold: ms a mais de aviso (o golpe comum avisa em 650); crack: parte da Postura de uma pessoa que cada Parry tira
	chumbo = { hp = 1.6, hit = 5, hold = 650, crack = 0.5 },
	espelho = { hp = 2, hit = 3.4 },
	-- heal: o Frasco dela
	voce = { hp = 1, hit = 3.6, heal = 0.10 },
}
-- Onde cada um espera, no chão do vale (WantedService). Mudou um lugar? Rode bancada/G3_mural: ele monta o mapa e diz se cabe.
local V = Vector3.new
local POS: { [string]: Vector3 } = {
	brasao = V(-44, 0, -118), gemeas = V(-64, 0, 68), dorminhoco = V(82, 0, 72), atrasado = V(90, 0, 0),
	escuro = V(12, 0, -142), chumbo = V(46, 0, 126), espelho = V(170, 0, 44), voce = V(-9, 0, -8),
}
W.Twin = V(-41, 0, 76) -- a outra beira da Lagoa: a gêmea que não é essa
-- perto demais de um deles para nascer árvore, pedra solta ou acontecimento?
function W.close(x: number, z: number, r: number): boolean
	for _, p in POS do if (p.X - x) ^ 2 + (p.Z - z) ^ 2 < r * r then return true end end
	return (W.Twin.X - x) ^ 2 + (W.Twin.Z - z) ^ 2 < r * r
end
for _, w in list do w.pos = POS[w.id] table.insert(W.Order, w.id) W.Posters[w.id] = w end
return W
