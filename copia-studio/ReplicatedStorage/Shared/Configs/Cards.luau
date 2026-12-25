--!strict
-- As 20 cartas do lançamento: 5 elementos × 4 classes diferentes; cada classe tem 4 cartas.
-- Nomes, textos e ids ficam só aqui. Criaturas do mapa e cartas capturáveis são a mesma coisa.
export type Tech = { id: string, name: { pt: string, en: string }, ap: number, power: number, kind: string, qte: boolean }
export type Species = {
	id: string, name: { pt: string, en: string }, element: string, class: string, rarity: string,
	cost: number, hp: number, atk: number, def: number, techs: { Tech }, passive: string?, trap: string?,
	source: string, condition: string?, color: Color3, size: number, favorite: string?,
	field: string?, -- ajuda no mapa quando está no deck: "speed" | "radar" | "gather"
}

local rarityCost = { Common = 1, Rare = 3, Epic = 4, Mythic = 6 }
local rarityMult = { Common = 1, Rare = 1.25, Epic = 1.55, Mythic = 2.0 }
local classMod = {
	Tank = { 1.3, 0.8, 1.4 }, Duelist = { 1.0, 1.2, 0.9 }, Mage = { 0.85, 1.3, 0.8 },
	Support = { 1.0, 0.8, 1.0 }, Trapper = { 0.95, 1.0, 1.0 },
}
local elementColor: { [string]: Color3 } = {
	Fire = Color3.fromRGB(240, 110, 60), Water = Color3.fromRGB(70, 150, 235), Lightning = Color3.fromRGB(245, 215, 70),
	Wind = Color3.fromRGB(150, 225, 190), Earth = Color3.fromRGB(150, 110, 70),
}
-- Técnicas por classe (2 por carta): id, AP, força e tipo. kind: damage | heal | buff | shield | react
local classTechs: { [string]: { { any } } } = {
	Tank = { { "wall", 2, 70, "shield" }, { "charge", 3, 115, "damage" } },
	Duelist = { { "slash", 2, 100, "damage" }, { "flurry", 3, 150, "damage" } },
	Mage = { { "bolt", 2, 110, "damage" }, { "burst", 4, 190, "react" } },
	Support = { { "mend", 2, 0, "heal" }, { "boon", 2, 0, "buff" } },
	Trapper = { { "snare", 2, 95, "damage" }, { "pop", 3, 135, "damage" } },
}
-- O nome das duas técnicas de cada carta: { 1ª pt, 1ª en, 2ª pt, 2ª en }. O nome diz quem bateu; id, AP, força e tipo vêm da classe.
local techNames: { [string]: { string } } = {
	brasinha = { "Rabo de Fogo", "Fire Tail", "Dois Botes", "Twin Pounce" },
	fagulha = { "Pingo de Cera", "Wax Drip", "Chapéu em Chamas", "Hat Ablaze" },
	forjao = { "Porta de Fornalha", "Furnace Door", "Bigorna Solta", "Loose Anvil" },
	lume = { "Luz de Cabeceira", "Night Light", "Pavio Novo", "Fresh Wick" },
	gotinha = { "Florete d'Água", "Water Rapier", "Pingo Duplo", "Double Drip" },
	maresia = { "Sal no Olho", "Salt in the Eye", "Onda Comprida", "Long Wave" },
	bolha = { "Bolha de Colo", "Cuddle Bubble", "Riso Solto", "Giggle Fit" },
	anzol = { "Isca Falsa", "Fake Bait", "Puxão", "Big Tug" },
	zunido = { "Fio de Ferrão", "Stinger Wire", "Zum!", "Bzzt!" },
	pedraio = { "Para-raios", "Lightning Rod", "Pedra que Corre", "Rolling Bolt" },
	chispa = { "Choque de Meia", "Sock Shock", "Cinco Pontas", "Five Points" },
	pilha = { "Aperto de Mão", "Handshake", "Carga Extra", "Extra Charge" },
	pluma = { "Pena Afiada", "Sharp Quill", "Bica e Volta", "Peck and Back" },
	rajada = { "Brisa Mansa", "Soft Breeze", "Vento nas Costas", "Wind at Your Back" },
	redemunho = { "Olho do Funil", "Funnel's Eye", "Devolve Tudo", "Spit It Back" },
	ventania = { "Juba de Nuvem", "Cloud Mane", "Galhada", "Antler Charge" },
	cascalho = { "Casco Fechado", "Shut Shell", "Ladeira Abaixo", "Downhill" },
	raiz = { "Espinho no Pé", "Thorny Step", "Raiz Dupla", "Twin Root" },
	geodo = { "Caco de Cristal", "Crystal Shard", "Racha ao Meio", "Crack Open" },
	tocaia = { "Chão Falso", "False Floor", "Bocada", "One Big Bite" },
}
-- Caderno do Tito: uma linha por criatura, no Álbum, depois da 1ª captura
local notes: { [string]: { pt: string, en: string } } = {
	brasinha = { pt = "Dorme enrolada no próprio rabo. Já queimou três tapetes.", en = "Sleeps curled in its own tail. Three rugs burned so far." },
	fagulha = { pt = "O chapéu derrete quando ela mente. Derrete muito.", en = "Its hat melts when it lies. It melts a lot." },
	forjao = { pt = "Ronca igual martelo. Dona Brasa diz que é música.", en = "Snores like a hammer. Dona Brasa calls it music." },
	lume = { pt = "Tem medo do escuro. Por isso nunca apaga.", en = "Afraid of the dark. That's why it never goes out." },
	gotinha = { pt = "Duela com poça. Perde às vezes.", en = "Duels puddles. Sometimes loses." },
	maresia = { pt = "Se você cheirar sal, ela já passou.", en = "If you smell salt, it already went by." },
	bolha = { pt = "Dizem que solta bolha quando está feliz. Fiz careta a tarde toda. Nada.", en = "They say it blows bubbles when it's happy. I made faces all afternoon. Nothing." },
	anzol = { pt = "Pesca a si mesmo quando está com tédio.", en = "Fishes for itself when it's bored." },
	zunido = { pt = "Sabe zunir meu nome. O da minha mãe não.", en = "Can hum my name. Not my mom's, though." },
	pedraio = { pt = "Levou um raio e gostou. Agora espera outro.", en = "Got hit by lightning and liked it. Now it waits for more." },
	chispa = { pt = "Penteei uma vez. Meu pente dá choque até hoje.", en = "Combed it once. My comb still gives shocks." },
	pilha = { pt = "Aperta a mão de todo mundo. Não aperte.", en = "Shakes everyone's hand. Don't." },
	pluma = { pt = "Cumprimenta antes do duelo. Depois não tem dó.", en = "Bows before a duel. Then shows no mercy." },
	rajada = { pt = "Dormia no chapéu do meu avô. Ainda procura o chapéu.", en = "Used to sleep in Grandpa's hat. Still looks for the hat." },
	redemunho = { pt = "Engoliu meu lápis. Devolveu apontado.", en = "Swallowed my pencil. Gave it back sharpened." },
	ventania = { pt = "Quando ela passa, a página vira sozinha.", en = "When it goes by, the page turns by itself." },
	cascalho = { pt = "Apostei corrida. Empatamos. Eu parei para lanchar.", en = "We raced. We tied. I stopped for a snack." },
	raiz = { pt = "Se puxar, grita. Se não puxar, também.", en = "Pull it and it screams. Don't pull it, same." },
	geodo = { pt = "Só se abre à noite. Eu também só conto segredo à noite.", en = "Only opens up at night. I only tell secrets at night too." },
	tocaia = { pt = "Desenhei de longe. Bem de longe. De casa.", en = "Drew it from far away. Very far. From home." },
}
local passives: { [string]: string } = {
	Tank = "ThickSkin", Duelist = "ParryStreak", Mage = "ElementalFocus", Support = "Warmth", Trapper = "CheapTraps",
}

local passiveText: { [string]: { name: { pt: string, en: string }, desc: { pt: string, en: string } } } = {
	ThickSkin = { name = { pt = "Pele Grossa", en = "Thick Skin" }, desc = { pt = "Você recebe 6% menos dano.", en = "You take 6% less damage." } },
	ParryStreak = { name = { pt = "Embalo", en = "Momentum" }, desc = { pt = "Cada Parry seguido: +4% de dano (até +20%). Levar um golpe zera.", en = "Each Parry in a row: +4% damage (up to +20%). Taking a hit resets it." } },
	ElementalFocus = { name = { pt = "Foco Elemental", en = "Elemental Focus" }, desc = { pt = "Reações causam 10% a mais.", en = "Reactions deal 10% more." } },
	Warmth = { name = { pt = "Aconchego", en = "Warmth" }, desc = { pt = "Você recupera 3% da vida a cada turno.", en = "You recover 3% health each turn." } },
	Trap = { name = { pt = "Armadilha", en = "Trap" }, desc = { pt = "Pode ser armada contra golpes especiais de Chefe (1 AP).", en = "Can be set against Boss special hits (1 AP)." } },
}

local raw = {
	-- id, pt, en, elemento, classe, raridade, origem, condição, tamanho
	{ "brasinha", "Brasinha", "Emberling", "Fire", "Duelist", "Common", "map", nil, 2.6 },
	{ "fagulha", "Fagulha", "Sparkmage", "Fire", "Mage", "Rare", "map", nil, 3.0 },
	{ "forjao", "Forjão", "Forgehorn", "Fire", "Tank", "Common", "map", nil, 3.4 },
	{ "lume", "Lume", "Lumen", "Fire", "Support", "Epic", "contract:ruina", nil, 3.0 },
	{ "gotinha", "Gotinha", "Droplet", "Water", "Duelist", "Common", "map", nil, 2.4 },
	{ "maresia", "Maresia", "Brinewisp", "Water", "Mage", "Common", "map", nil, 2.8 },
	{ "bolha", "Bolha", "Bubbly", "Water", "Support", "Rare", "map", nil, 2.8 },
	{ "anzol", "Anzol", "Hookfin", "Water", "Trapper", "Common", "friendship:mara", nil, 2.6 },
	{ "zunido", "Zunido", "Buzzfang", "Lightning", "Trapper", "Rare", "map", nil, 2.8 },
	{ "pedraio", "Pedraio", "Stonebolt", "Lightning", "Tank", "Common", "map", nil, 3.4 },
	{ "chispa", "Chispa", "Zappet", "Lightning", "Mage", "Epic", "contract:lagoa", nil, 3.0 },
	{ "pilha", "Pilha", "Voltling", "Lightning", "Support", "Rare", "map", nil, 2.8 },
	{ "pluma", "Pluma", "Featherkin", "Wind", "Duelist", "Common", "map", nil, 2.6 },
	{ "rajada", "Rajada", "Gustwing", "Wind", "Support", "Rare", "friendship:tito", nil, 3.0 },
	{ "redemunho", "Redemunho", "Whirlnook", "Wind", "Trapper", "Epic", "contract:vento", nil, 3.0 },
	{ "ventania", "Ventania", "Stormcrown", "Wind", "Tank", "Mythic", "boss:3", nil, 4.2 },
	{ "cascalho", "Cascalho", "Pebblet", "Earth", "Tank", "Common", "map", nil, 3.0 },
	{ "raiz", "Raiz", "Rootsnap", "Earth", "Duelist", "Rare", "map", nil, 3.0 },
	{ "geodo", "Geodo", "Geodeling", "Earth", "Mage", "Epic", "map", "night_or_storm", 3.2 },
	{ "tocaia", "Tocaia", "Burrowmaw", "Earth", "Trapper", "Mythic", "boss:2", nil, 4.0 },
}

-- Utilidade no mapa: só vale com a carta no deck, e a mesma ajuda não soma duas vezes
local field: { [string]: string } = {
	pluma = "speed", rajada = "speed", zunido = "speed",
	bolha = "radar", geodo = "radar", fagulha = "radar", redemunho = "radar",
	cascalho = "gather", forjao = "gather", pilha = "gather", anzol = "gather",
}
local fieldText: { [string]: { name: { pt: string, en: string }, desc: { pt: string, en: string } } } = {
	speed = { name = { pt = "Pé Ligeiro", en = "Quick Feet" }, desc = { pt = "No deck: você anda 10% mais rápido no mapa.", en = "In the deck: you walk 10% faster on the map." } },
	radar = { name = { pt = "Faro", en = "Keen Nose" }, desc = { pt = "No deck: aponta a pista, a Elite ou a espécie seguida mais perto.", en = "In the deck: points to the nearest clue, Elite or tracked species." } },
	gather = { name = { pt = "Catador", en = "Forager" }, desc = { pt = "No deck: +10% de ouro e +1 material das criaturas do mapa.", en = "In the deck: +10% gold and +1 material from map creatures." } },
}

local Cards: { [string]: Species } = {}
local order: { string } = {}
for _, r in raw do
	local id, pt, en, el, cls, rar, src, cond, size = r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8], r[9]
	local m = classMod[cls]
	local rm = rarityMult[rar]
	local techs = {}
	for k, t in classTechs[cls] do
		local tn = techNames[id]
		table.insert(techs, { id = id .. "_" .. t[1], name = { pt = tn[k * 2 - 1], en = tn[k * 2] }, ap = t[2], power = math.floor(t[3] * (0.9 + rm * 0.1)), kind = t[4], qte = t[4] ~= "heal" and t[4] ~= "buff" })
	end
	Cards[id] = {
		id = id, name = { pt = pt, en = en }, element = el, class = cls, rarity = rar,
		cost = rarityCost[rar] + ((rar == "Common" and (cls == "Tank" or cls == "Mage")) and 1 or 0),
		hp = math.floor(120 * m[1] * rm), atk = math.floor(22 * m[2] * rm), def = math.floor(14 * m[3] * rm),
		techs = techs, passive = if cls ~= "Trapper" then passives[cls] else nil, trap = if cls == "Trapper" then "Mirror_" .. el else nil,
		source = src, condition = cond, color = elementColor[el], size = size, field = field[id],
	}
	table.insert(order, id)
end

local C = { Species = Cards, Order = order, Starter = "brasinha", Elements = elementColor, Passives = passiveText, FieldText = fieldText, Notes = notes }
function C.passiveOf(id: string): any return passiveText[Cards[id].passive or "Trap"] end
function C.get(id: string): Species return Cards[id] end
function C.byElement(el: string): { Species } local o = {} for _, id in order do if Cards[id].element == el then table.insert(o, Cards[id]) end end return o end
function C.byClass(cl: string): { Species } local o = {} for _, id in order do if Cards[id].class == cl then table.insert(o, Cards[id]) end end return o end
-- Criaturas encontráveis soltas no mapa (13 no lançamento)
function C.mapCreatures(): { Species } local o = {} for _, id in order do if Cards[id].source == "map" then table.insert(o, Cards[id]) end end return o end
return C
