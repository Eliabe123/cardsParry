--!strict
-- Obras do Lume: as 8 construções que a vila levanta de novo, o preço de cada estágio, o que cada um dá e quem comenta.
-- Regras em Logic/WorkRules, pedidos em Plugins/WorkService, desenho em Lib/WorksArt e telas em Controllers/WorksController.
local V = Vector3.new
local rgb = Color3.fromRGB
local W = {}
export type T = { pt: string, en: string }
export type Stage = { gain: T, who: T, line: T }
export type Building = { name: T, short: T, pos: Vector3, size: Vector3, elements: { string }, tint: Color3, stages: { Stage } }

-- A conta do ritmo: ~20 lutas/h e ~1,4 material por luta (Elite 2, Chefe 5, baús e estrada) = ~28 materiais/h.
-- A vila inteira são 8 x (3+5+8) = 128 materiais (~4,6 h misturada ao resto) e 8 x 430 = 3440 de ouro.
-- O 1º estágio são 3 materiais e 60 de ouro: dá para pagar antes do minuto 20, qualquer que seja o elemento que caiu.
W.Stages = { { gold = 60, mats = 3 }, { gold = 130, mats = 5 }, { gold = 240, mats = 8 } }
-- o quadro das obras, na praça entre o Lume e a fogueira, de frente para o sul (o lado da câmera)
W.Board = { pos = V(-4, 0, 10), reach = 14 }
W.Reach = 15 -- distância (de lado) para construir ou usar um prédio
W.Statue = V(-11, 0, 15)
W.Draw = 120 -- só se desenha o que está a esta distância
-- o que cada estágio vale, em número (os textos de gain contam a mesma coisa)
W.Num = {
	oilCost = 2, oilFights = 4, upgrade = 0.85, -- forja
	meal = 10, bread = 40, mealMult = 2, -- cozinha (bread = preço do Pão de Brasa)
	basket = 4, basketGold = 100, basketSeals = 2, flask = 1, -- cais
	xp = 6, overdrive = 25, eliteSeals = 1, -- arena
	tip = 5, seal = 30, talent = 75, relic = 0.75, -- casa da Íris
	bond = 1, -- ninho (afinidade a mais por vitória)
	feastMins = 30, feastMins3 = 60, bellSeals = 3, -- sino
	posture = 1.1, early = 25, -- salão
}
-- quantos degraus da vila inteira abrem festa e título (Plugins/WorkService)
W.Marks = { { n = 8, title = "o_pedreiro" }, { n = 16, party = true }, { n = 24, title = "o_fundador", statue = true } } :: { { n: number, title: string?, party: boolean?, statue: boolean? } }

local BRASA: T, MARA: T, TITO: T = { pt = "Dona Brasa", en = "Dona Brasa" }, { pt = "Mara", en = "Mara" }, { pt = "Tito", en = "Tito" }
local IRIS: T, BENTO: T = { pt = "Bilhete da Íris", en = "Note from Iris" }, { pt = "Bilhete do Seu Bento", en = "Note from Old Bento" }
local function s(gainPt: string, gainEn: string, who: T, pt: string, en: string): Stage return { gain = { pt = gainPt, en = gainEn }, who = who, line = { pt = pt, en = en } } end

W.Order = { "forja", "cozinha", "cais", "arena", "iris", "ninho", "sino", "salao" }
-- size = o chão que o prédio ocupa (x, altura, z); os lugares foram medidos no mapa montado (bancada/K1_obras)
W.Buildings = {
	forja = { name = { pt = "Forja da Dona Brasa", en = "Dona Brasa's Forge" }, short = { pt = "Forja", en = "Forge" }, pos = V(35, 0, -2), size = V(8, 9, 7), elements = { "Fire" }, tint = rgb(232, 118, 70), stages = {
		s("Óleo custa 2 materiais, não 3", "Oils cost 2 materials, not 3", BRASA, "Forno de pé! Agora o óleo sai com menos choro e menos pedra.", "The furnace stands! Oil now takes less rock and less crying."),
		s("Cada óleo dura 4 lutas", "Every oil lasts 4 fights", BRASA, "Chaminé nova. Óleo de fogo lento dura mais. Que nem fofoca.", "New chimney. Slow-cooked oil lasts longer. Like gossip."),
		s("Melhorar a arma na banca: 15% mais barato", "Weapon upgrades cost 15% less", BRASA, "Bigorna grande! Eu erro menos martelada. Você paga menos.", "Big anvil! I miss less. You pay less."),
	} },
	cozinha = { name = { pt = "Cozinha da Praça", en = "Plaza Kitchen" }, short = { pt = "Cozinha", en = "Kitchen" }, pos = V(-14, 0, 34), size = V(6, 8, 6), elements = { "Fire", "Water" }, tint = rgb(240, 172, 90), stages = {
		s("Comida 10 de ouro mais barata", "Meals cost 10 less gold", MARA, "Panela grande, preço pequeno. Matemática de sopa.", "Big pot, small price. Soup math."),
		s("Prato novo: Pão de Brasa (+1 AP no começo)", "New dish: Ember Bread (+1 AP at the start)", MARA, "Saiu pão! Quem come já entra na luta com pressa.", "Bread's out! Eat it and you start fights in a hurry."),
		s("Toda refeição dura o dobro", "Every meal lasts twice as long", TITO, "Cabe um menino dentro do forno. Eu testei. Não deixa.", "A kid fits in the oven. I checked. Don't let me."),
	} },
	cais = { name = { pt = "Cais da Mara", en = "Mara's Dock" }, short = { pt = "Cais", en = "Dock" }, pos = V(-50, 0, 25), size = V(8, 7, 5), elements = { "Water" }, tint = rgb(92, 170, 214), stages = {
		s("Cesta da Mara: material de presente, 1 vez por dia", "Mara's basket: free materials once a day", MARA, "Cais de volta! Deixo uma cesta por dia. Esqueceu? Peixe não guarda mágoa.", "The dock's back! A basket a day. Forgot it? Fish hold no grudges."),
		s("+1 gole no Frasco", "+1 Flask sip", MARA, "Água boa da lagoa, direto no seu Frasco. Coube mais um gole.", "Good pond water, straight into your Flask. One more sip fits."),
		s("O barco volta: a cesta traz 2 Selos e 100 de ouro", "The boat returns: basket adds 2 Seals and 100 gold", MARA, "Meu barco! Volta cheio todo dia. Não pergunte de onde.", "My boat! Comes back full every day. Don't ask from where."),
	} },
	arena = { name = { pt = "Arena da Liga", en = "League Arena" }, short = { pt = "Arena", en = "Arena" }, pos = V(54, 0, 8), size = V(8, 7, 7), elements = { "Earth" }, tint = rgb(196, 152, 100), stages = {
		s("+6 de XP por vitória no mapa", "+6 XP per win out on the map", TITO, "Um boneco de treino! Bati nele. Ele nem ligou. Treina você.", "A training dummy! I hit it. It didn't care. Your turn."),
		s("Lutas começam com 25 de Overdrive", "Fights start with 25 Overdrive", TITO, "Tambor da arena! Quem ouve entra na luta já quente.", "Arena drum! Hear it and you walk in warmed up."),
		s("Seu time no muro; Elite vencida dá +1 Selo", "Your team on the wall; beaten Elites give +1 Seal", TITO, "Pintei o seu time no muro! Ficou igual. Quase. O da frente eu caprichei.", "Painted your team on the wall! Nailed it. Almost."),
	} },
	iris = { name = { pt = "Casa da Íris", en = "Iris's Post House" }, short = { pt = "Correio", en = "Post" }, pos = V(-37, 0, 19), size = V(7, 9, 5), elements = { "Wind" }, tint = rgb(150, 214, 190), stages = {
		s("+5 de ouro de gorjeta por vitória no mapa", "+5 tip gold per win out on the map", IRIS, "Contei a sua vitória pela vila toda. Deram gorjeta.", "I told the whole village about your win. They tipped."),
		s("Selo na banca por 30, não 40", "Seals at the stall for 30, not 40", IRIS, "Selo no atacado! Carregar é comigo. Desconto é com você.", "Seals in bulk! I do the carrying. You get the discount."),
		s("Trocar Talento pela metade; relíquia 25% mais barata", "Half-price Talent swaps; relics 25% off", IRIS, "Correio aéreo aberto. Talento vai e volta pela metade do preço.", "Air mail is open. Talents go back and forth at half price."),
	} },
	ninho = { name = { pt = "Ninho das Cartas", en = "Card Nest" }, short = { pt = "Ninho", en = "Nest" }, pos = V(16, 0, 21), size = V(6, 6, 6), elements = { "Wind", "Earth" }, tint = rgb(214, 186, 112), stages = {
		s("Suas cartas fora do deck passeiam no ninho", "Your benched cards wander the nest", TITO, "Olha! O banco saiu para esticar as pernas. Quem tem perna.", "Look! The bench came out to stretch its legs. If it has legs."),
		s("A carta da frente ganha Sync em dobro", "Your front card gains Sync twice as fast", MARA, "Ninho quentinho. A da frente está se achando.", "Cozy nest. Your front card is getting ideas."),
		s("A carta da frente anda atrás de você", "Your front card follows you around", TITO, "Agora não larga mais. Nem para dormir.", "Now it'll never let go. Not even to sleep."),
	} },
	sino = { name = { pt = "Sino da Vila", en = "Village Bell" }, short = { pt = "Sino", en = "Bell" }, pos = V(-13, 0, -19), size = V(5, 14, 5), elements = { "Lightning" }, tint = rgb(244, 210, 92), stages = {
		s("O sino avisa quando tem Elite por perto", "The bell warns you of nearby Elites", BRASA, "Sino no lugar! Ele avisa bicho grande. E almoço. Principalmente almoço.", "The bell's up! Warns of big critters. And lunch. Mostly lunch."),
		s("Toque o sino: Banquete extra de 30 min, 1 vez por dia", "Ring it: a 30 min bonus Feast, once a day", TITO, "Toca! Toca! A vila acha que é festa. Agora é.", "Ring it! The village thinks it's a party. Now it is."),
		s("O toque dá 3 Selos e o Banquete dura 1 hora", "Ringing gives 3 Seals and a 1 hour Feast", BRASA, "Sino de ouro! Toca tão bonito que cai Selo do telhado.", "Golden bell! So pretty that Seals fall off the roof."),
	} },
	salao = { name = { pt = "Salão das Provas", en = "Hall of Trials" }, short = { pt = "Salão", en = "Hall" }, pos = V(5, 0, -19), size = V(9, 9, 5), elements = { "Lightning", "Earth" }, tint = rgb(170, 148, 220), stages = {
		s("A fraqueza de quem você já viu aparece na luta", "Weakness of anything you've seen shows in battle", BENTO, "Anotei a fraqueza de todo bicho que você encarou. Letra caprichada.", "I wrote down the weakness of everything you faced. Neat letters."),
		s("+10% de Postura nos seus golpes", "+10% Posture damage", BENTO, "Aula de postura. Começa endireitando as costas.", "Posture class. Step one: sit up straight."),
		s("Janela de defesa 25 ms maior", "25 ms wider defense window", BENTO, "Vinte e cinco milésimos. Parece pouco. Anotei que é muito.", "Twenty-five thousandths. Sounds small. I noted it's a lot."),
	} },
} :: { [string]: Building }

-- quem chama para a primeira obra (o Seu Bento, se já voltou para casa; senão a Dona Brasa)
W.Intro = { line = { pt = "A vila não se lembra sozinha. Me ajuda a levantar?", en = "The village won't remember itself. Help me raise it?" }, bento = { pt = "Seu Bento", en = "Old Bento" }, brasa = BRASA }
W.Otto = { who = { pt = "Otto", en = "Otto" }, line = { pt = "Este capítulo eu não precisei aumentar.", en = "This chapter I didn't have to embellish." } }
W.Party = { pt = "FESTA! A vila inteira veio ver o que você levantou.", en = "PARTY! The whole village came to see what you raised." }
W.Plaque = { pt = "%s. O vale não esquece.", en = "%s. The valley won't forget." }
return W
