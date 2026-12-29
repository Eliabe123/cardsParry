--!strict
-- As 20 cartas do lançamento: 5 elementos × 4 classes diferentes; cada classe tem 4 cartas.
-- Nomes, textos e ids ficam só aqui. Criaturas do mapa e cartas capturáveis são a mesma coisa.
export type Tech = { id: string, name: { pt: string, en: string }, ap: number, power: number, kind: string, qte: boolean }
export type Species = {
	id: string, name: { pt: string, en: string }, element: string, class: string, rarity: string,
	cost: number, hp: number, atk: number, def: number, techs: { Tech }, passive: string?, trap: string?,
	source: string, condition: string?, color: Color3, size: number, favorite: string?,
	supreme: { pt: string, en: string }, -- nome do Supremo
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
	brasinha = { "Rastro de Cinzas", "Fire Tail", "Presas Gêmeas", "Twin Pounce" },
	fagulha = { "Pingo de Cera", "Wax Drip", "Chapéu em Chamas", "Hat Ablaze" },
	forjao = { "Porta de Fornalha", "Furnace Door", "Bigorna Solta", "Loose Anvil" },
	lume = { "Luz de Cabeceira", "Night Light", "Pavio Novo", "Fresh Wick" },
	gotinha = { "Lâmina da Maré", "Water Rapier", "Estocada Dupla", "Double Drip" },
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
-- O nome do Supremo de cada criatura (Lib/Supreme mostra em letra grande)
local supremes: { [string]: { pt: string, en: string } } = {
	brasinha = { pt = "Cometa de Rabo", en = "Tail Comet" }, fagulha = { pt = "Mil Velas", en = "Thousand Candles" }, forjao = { pt = "Fornalha Aberta", en = "Open Furnace" }, lume = { pt = "Amanhecer de Bolso", en = "Pocket Sunrise" },
	gotinha = { pt = "Cem Estocadas de Chuva", en = "Hundred Rain Thrusts" }, maresia = { pt = "Sete Ondas", en = "Seven Waves" }, bolha = { pt = "Bolha do Tamanho do Céu", en = "Sky-Sized Bubble" }, anzol = { pt = "Pescaria do Fundo", en = "Deep Catch" },
	zunido = { pt = "Enxame de Um", en = "Swarm of One" }, pedraio = { pt = "Pedreira Ligada", en = "Live Quarry" }, chispa = { pt = "Estrela de Estática", en = "Static Star" }, pilha = { pt = "Usina no Peito", en = "Heart Dynamo" },
	pluma = { pt = "Duelo das Mil Penas", en = "Thousand-Quill Duel" }, rajada = { pt = "Asa que Varre o Vale", en = "Valley Sweep" }, redemunho = { pt = "Funil Faminto", en = "Hungry Funnel" }, ventania = { pt = "Coroa da Tormenta", en = "Crown of the Gale" },
	cascalho = { pt = "Avalanche de Casco", en = "Shell Avalanche" }, raiz = { pt = "Bosque que Morde", en = "Biting Grove" }, geodo = { pt = "Noite de Cristal", en = "Crystal Night" }, tocaia = { pt = "Boca do Chão", en = "Mouth of the Ground" },
}
-- Caderno do Tito: uma linha por criatura, no Álbum, depois da 1ª captura
local notes: { [string]: { pt: string, en: string } } = {
	brasinha = { pt = "Fareja calor sob as cinzas. Quando a cauda se acende, a caçada já começou.", en = "It hunts by the heat beneath the ash. By the time its tail flares, it has your scent." },
	fagulha = { pt = "Onde suas penas caem, o ferro volta a arder.", en = "Where its feathers fall, cold iron glows again." },
	forjao = { pt = "O sino da forja ainda toca dentro de seu peito.", en = "The forge bell still tolls inside its chest." },
	lume = { pt = "Na noite em que o vale apagou, esta foi a última luz.", en = "When the valley went dark, this was the last light." },
	gotinha = { pt = "Guarda as passagens submersas. Sua lâmina se forma no instante do golpe.", en = "It guards the drowned passages. Its blade takes shape mid-strike." },
	maresia = { pt = "Deixa uma linha de sal nas portas dos desaparecidos.", en = "It leaves a line of salt at the doors of the missing." },
	bolha = { pt = "Carrega nos ombros a pressão do mar profundo.", en = "The weight of the deep sea rests on its shoulders." },
	anzol = { pt = "A barbatana corta a névoa muito antes de tocar a água.", en = "Its fin cuts the mist long before it breaks the water." },
	zunido = { pt = "O pelo se arrepia. Um segundo depois, o céu se parte.", en = "Its hackles rise. A heartbeat later the sky splits." },
	pedraio = { pt = "A tempestade gravou seus caminhos na pedra.", en = "The storm carved its paths into stone." },
	chispa = { pt = "Faz ninho nas torres que atraem os raios.", en = "It nests atop the towers lightning seeks." },
	pilha = { pt = "Entre os fragmentos da coroa salta um arco de luz.", en = "An arc of light leaps between the shards of its crown." },
	pluma = { pt = "Dobra as asas em saudação antes de cada duelo.", en = "It folds its wings in salute before every duel." },
	rajada = { pt = "Caça contra o vento. A presa só ouve as folhas.", en = "It hunts upwind. Its prey hears only leaves." },
	redemunho = { pt = "Os sinos da aldeia tocam quando ele muda de rumo.", en = "The village bells ring when it changes course." },
	ventania = { pt = "A sombra de suas asas anuncia a mudança de estação.", en = "The shadow of its wings heralds the turning season." },
	cascalho = { pt = "Cada pedra em sua armadura veio de uma muralha caída.", en = "Each stone in its armor came from a fallen rampart." },
	raiz = { pt = "Dos galhos do elmo brotam as folhas de um bosque perdido.", en = "Leaves of a lost forest sprout from its helm." },
	geodo = { pt = "À noite, os cristais repetem palavras que a montanha ouviu.", en = "At night the crystals echo words the mountain heard." },
	tocaia = { pt = "Lê o passo dos viajantes pelas raízes sob a trilha.", en = "It reads footsteps through the roots beneath the trail." },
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
	{ "brasinha", "Varkos", "Varkos", "Fire", "Duelist", "Common", "map", nil, 2.6 },
	{ "fagulha", "Ígnera", "Ígnera", "Fire", "Mage", "Rare", "map", nil, 3.0 },
	{ "forjao", "Ferrabrasa", "Ferrabrasa", "Fire", "Tank", "Common", "map", nil, 3.4 },
	{ "lume", "Solene", "Solene", "Fire", "Support", "Epic", "contract:ruina", nil, 3.0 },
	{ "gotinha", "Nácar", "Nácar", "Water", "Duelist", "Common", "map", nil, 2.4 },
	{ "maresia", "Nerissa", "Nerissa", "Water", "Mage", "Common", "map", nil, 2.8 },
	{ "bolha", "Abissal", "Abissal", "Water", "Support", "Rare", "map", nil, 2.8 },
	{ "anzol", "Mordente", "Mordente", "Water", "Trapper", "Common", "friendship:mara", nil, 2.6 },
	{ "zunido", "Volkris", "Volkris", "Lightning", "Trapper", "Rare", "map", nil, 2.8 },
	{ "pedraio", "Torvann", "Torvann", "Lightning", "Tank", "Common", "map", nil, 3.4 },
	{ "chispa", "Kíria", "Kíria", "Lightning", "Mage", "Epic", "contract:lagoa", nil, 3.0 },
	{ "pilha", "Fulgen", "Fulgen", "Lightning", "Support", "Rare", "map", nil, 2.8 },
	{ "pluma", "Aélis", "Aélis", "Wind", "Duelist", "Common", "map", nil, 2.6 },
	{ "rajada", "Vesper", "Vesper", "Wind", "Support", "Rare", "friendship:tito", nil, 3.0 },
	{ "redemunho", "Cérion", "Cérion", "Wind", "Trapper", "Epic", "contract:vento", nil, 3.0 },
	{ "ventania", "Aquilão", "Aquilão", "Wind", "Tank", "Mythic", "boss:3", nil, 4.2 },
	{ "cascalho", "Basalto", "Basalto", "Earth", "Tank", "Common", "map", nil, 3.0 },
	{ "raiz", "Silvano", "Silvano", "Earth", "Duelist", "Rare", "map", nil, 3.0 },
	{ "geodo", "Quartzo", "Quartzo", "Earth", "Mage", "Epic", "map", "night_or_storm", 3.2 },
	{ "tocaia", "Gravorn", "Gravorn", "Earth", "Trapper", "Mythic", "boss:2", nil, 4.0 },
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
		techs = techs, supreme = supremes[id], passive = if cls ~= "Trapper" then passives[cls] else nil, trap = if cls == "Trapper" then "Mirror_" .. el else nil,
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
