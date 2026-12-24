--!strict
-- Contratos, NPCs e amizade. Dados puros: textos em pt e en.
local S = {}
S.Npcs = {
	mara = { name = "Mara", app = { body = 2, hair = 3, outfit = 2, skin = 2, hairColor = 3, prop = "hat" },
		greet = { pt = "A lagoa anda estranha. Os peixes sumiram e sobrou só... um eco.", en = "The pond is strange. The fish vanished and only an echo remains." },
		known = { pt = "Você segura a vara do jeito certo. Quem te ensinou?", en = "You hold the rod the right way. Who taught you?" },
		chat = {
			{ pt = "Pescar é esperar. Esperar é lembrar de quem ainda não chegou.", en = "Fishing is waiting. Waiting is remembering who hasn't come yet." },
			{ pt = "Meu pai dizia que a lagoa tem memória. Eu ria dele. Não rio mais.", en = "My father said the pond has a memory. I laughed at him. Not anymore." },
			{ pt = "Você tem cara de quem já esteve aqui antes. Estranho, né?", en = "You look like someone who has been here before. Strange, right?" },
		},
		rewards = { { relic = "perola" }, { gold = 150, card = "anzol" }, { relic = "lente" } } },
	tito = { name = "Tito", app = { body = 1, hair = 2, outfit = 4, skin = 3, hairColor = 1, prop = "hood" },
		greet = { pt = "Ei! Você ouve? O vento está repetindo uma voz que ninguém lembra.", en = "Hey! Hear that? The wind keeps repeating a voice nobody remembers." },
		known = { pt = "Você escuta igual caçador! Me ensina?", en = "You listen like a hunter! Teach me?" },
		chat = {
			{ pt = "Aposto que eu corro mais que uma Rajada. Tá... quase.", en = "I bet I can outrun a Gale. Okay... almost." },
			{ pt = "Eu anoto o nome de todo mundo da vila. Vai que alguém esquece.", en = "I write down everyone's name. In case somebody forgets." },
			{ pt = "Quando eu crescer, vou ser Treinador. Você me ensina o Parry?", en = "When I grow up, I'll be a Trainer. Will you teach me the Parry?" },
		},
		rewards = { { relic = "apito" }, { seals = 5, card = "rajada" }, { gold = 200 } } },
	brasa = { name = "Dona Brasa", app = { body = 3, hair = 1, outfit = 1, skin = 4, hairColor = 5, prop = "apron" },
		greet = { pt = "Forjo o que o fogo ainda lembra. Algo nas ruínas está esfriando.", en = "I forge what the fire still remembers. Something in the ruins is going cold." },
		known = { pt = "Mão de ferreiro. Reconheço de longe.", en = "A smith's hand. I know one from afar." },
		chat = {
			{ pt = "Ferro bom é ferro que errou e voltou pro fogo.", en = "Good iron is iron that failed and went back to the fire." },
			{ pt = "Já forjei uma espada para alguém. Esqueci quem. Isso dói mais que queimadura.", en = "I once forged a sword for someone. I forgot who. That hurts more than a burn." },
			{ pt = "Senta. Fogo é para dividir.", en = "Sit. Fire is for sharing." },
		},
		rewards = { { relic = "selo" }, { gold = 250 }, { relic = "brasa" } } },
}
S.FriendLevels = { 2, 5, 9 } -- pontos para o nível 1, 2 e 3

-- Cada contrato: investigar (pistas) → preparar (conversa) → decidir (3 finais) → consequência.
S.Contracts = {
	lagoa = {
		npc = "mara", level = 1, card = "chispa", target = { species = "maresia", level = 3, elite = "Thirsty" }, site = Vector3.new(-48, 0, 52),
		title = { pt = "O Eco da Lagoa", en = "The Pond's Echo" },
		intro = { pt = "Tem algo no fundo da lagoa. De noite ele chama, e a voz parece a minha. Descobre o que é?", en = "Something lives in the pond. At night it calls, and the voice sounds like mine. Find out what it is?" },
		search = { pt = "Achou alguma coisa? Olhe na margem, nas redes e no cais.", en = "Found anything? Check the shore, the nets and the dock." },
		ready = { pt = "Então era isso o tempo todo... E agora? Eu confio em você.", en = "So that was it all along... What now? I trust you." },
		hunt = { pt = "Ela está perto da água. Vá com calma, por favor.", en = "She is near the water. Go gently, please." },
		clues = {
			{ pos = Vector3.new(-30, 1, 46), text = { pt = "Pegadas molhadas saem da água e voltam. Quem veio não tinha pressa.", en = "Wet footprints leave the water and return. Whoever came was in no hurry." } },
			{ pos = Vector3.new(-62, 1, 66), text = { pt = "Uma rede rasgada por dentro. O que estava preso saiu sozinho.", en = "A net torn from the inside. What was caught freed itself." } },
			{ pos = Vector3.new(-42, 1, 38), text = { pt = "No cais, um bilhete: 'Ela só tem sede. Não deixem ninguém fazer mal.'", en = "On the dock, a note: 'She is only thirsty. Don't let anyone hurt her.'" } },
		},
		endings = {
			fight = { label = { pt = "Enfrentar o Eco", en = "Face the Echo" }, cost = { pt = "Mara fica abalada, mas a lagoa fica segura.", en = "Mara is shaken, but the pond is safe." }, hunt = true, rewards = { gold = 160 }, friend = 1, flag = "lagoa_fought", done = { pt = "A lagoa ficou quieta. Mara acendeu uma lamparina e pôs flores na água.", en = "The pond went quiet. Mara lit a lantern and set flowers on the water." }, after = { pt = "A lagoa está segura. Mesmo assim, deixo uma lamparina no cais. Vai que ela volta...", en = "The pond is safe. I still leave a lantern on the dock. In case she returns..." } },
			capture = { label = { pt = "Capturar com um Selo", en = "Capture with a Seal" }, cost = { pt = "Exige um Selo e a lagoa fica sem seu espírito.", en = "Costs a Seal and the pond loses its spirit." }, hunt = true, capture = true, rewards = { gold = 80, seals = 2 }, friend = 2, flag = "lagoa_captured", done = { pt = "A água ficou parada. Mara acendeu uma lamparina para o lugar vazio.", en = "The water went still. Mara lit a lantern for the empty place." }, after = { pt = "Ela está com você, né? Não deixe ela passar sede.", en = "She is with you now, right? Don't let her go thirsty." } },
			talk = { label = { pt = "Conversar e libertar", en = "Talk and set it free" }, cost = { pt = "Ninguém ganha ouro. Mas Mara nunca esquece.", en = "Nobody gets gold. But Mara never forgets." }, d20 = 12, rewards = { seals = 3 }, friend = 3, flag = "lagoa_freed", done = { pt = "O Eco mergulhou rindo. Agora ele nada perto do cais, à luz de uma lamparina.", en = "The Echo dove away laughing. Now it swims by the dock, under a lantern's light." }, failTo = "fight", after = { pt = "Ontem de noite a água riu. Eu juro! Obrigada por lembrar dela.", en = "Last night the water laughed. I swear! Thank you for remembering her." } },
		},
		later = { pt = "Mara agora deixa uma lamparina acesa no cais todas as noites.", en = "Mara now leaves a lantern lit on the dock every night." },
	},
	vento = {
		npc = "tito", level = 3, card = "redemunho", target = { species = "zunido", level = 4, elite = "Swift" }, site = Vector3.new(70, 0, 20),
		title = { pt = "A Voz do Vento", en = "The Wind's Voice" },
		intro = { pt = "O vento fica repetindo um nome lá no morro! Ninguém acredita em mim. Você acredita, né?", en = "The wind keeps repeating a name up on the hill! Nobody believes me. You do, right?" },
		search = { pt = "Já olhou no morro? Procura pena, garra, sino... essas coisas de mistério!", en = "Did you check the hill? Look for feathers, claws, bells... mystery stuff!" },
		ready = { pt = "Caramba. Ele só queria companhia. E agora, o que a gente faz?", en = "Whoa. It just wanted company. So what do we do now?" },
		hunt = { pt = "Ele está no morro! Corre! Quer dizer... corre com cuidado!", en = "It's on the hill! Run! I mean... run carefully!" },
		clues = {
			{ pos = Vector3.new(58, 4, 40), text = { pt = "Uma pena azul presa numa pedra. Ela brilha quando o vento sopra do leste.", en = "A blue feather stuck on a rock. It glows when the wind blows from the east." } },
			{ pos = Vector3.new(80, 1, 10), text = { pt = "Marcas de garras no chão, em círculo. Algo dá voltas, sem sair do lugar.", en = "Claw marks in a circle. Something paces without leaving." } },
			{ pos = Vector3.new(68, 1, 28), text = { pt = "Um sino quebrado. Alguém o tocava para chamar uma criatura todos os dias.", en = "A broken bell. Someone rang it each day to call a creature." } },
		},
		endings = {
			fight = { label = { pt = "Acabar com o barulho", en = "End the noise" }, cost = { pt = "O morro fica em silêncio. Tito também.", en = "The hill goes quiet. So does Tito." }, hunt = true, rewards = { gold = 200 }, friend = 1, flag = "vento_fought", done = { pt = "O vento se calou. Ao pé do sino quebrado, Tito deixou flores.", en = "The wind fell silent. By the broken bell, Tito left flowers." }, after = { pt = "Ficou quieto demais. Eu nunca reclamei do barulho, sabia?", en = "It's too quiet. I never complained about the noise, you know?" } },
			capture = { label = { pt = "Capturar o Zunido", en = "Capture the Zunido" }, cost = { pt = "Tito perde o amigo, mas você ganha um aliado.", en = "Tito loses a friend, but you gain an ally." }, hunt = true, capture = true, rewards = { gold = 100, seals = 2 }, friend = 2, flag = "vento_captured", done = { pt = "Tito pendurou o sino de volta, com uma pena azul, para o amigo achar o caminho.", en = "Tito hung the bell again, with a blue feather, so his friend can find the way." }, after = { pt = "Ele ainda zune o meu nome? Fala que eu mandei oi!", en = "Does it still hum my name? Tell it I said hi!" } },
			talk = { label = { pt = "Tocar o sino de novo", en = "Ring the bell again" }, cost = { pt = "Exige sorte: o vento pode não escutar.", en = "Needs luck: the wind may not listen." }, d20 = 14, rewards = { gold = 120, seals = 3 }, friend = 3, flag = "vento_bell", done = { pt = "O sino voltou ao lugar. Toda vez que ele toca, o vento responde.", en = "The bell is back in place. Every time it rings, the wind answers." }, failTo = "fight", after = { pt = "Escuta! O sino toca e ele responde! Todo dia!", en = "Listen! The bell rings and it answers! Every day!" } },
		},
		later = { pt = "O sino agora toca sozinho ao anoitecer, e o vento responde.", en = "The bell now rings by itself at dusk, and the wind answers." },
	},
	ruina = {
		npc = "brasa", level = 5, card = "lume", target = { species = "forjao", level = 5, elite = "Armored" }, site = Vector3.new(-30, 0, -115),
		title = { pt = "A Forja Fria", en = "The Cold Forge" },
		intro = { pt = "A forja das ruínas apagou. Séculos acesa, e apagou. Vá lá e me diga por quê. Leve um casaco.", en = "The ruins' forge went out. Centuries alight, and it went out. Go and tell me why. Take a coat." },
		search = { pt = "E a forja? Cinza, papel e metal não mentem. Olhe direito.", en = "And the forge? Ash, paper and metal don't lie. Look closely." },
		ready = { pt = "Hm. Um guardião sem ninguém para lembrar dele. Decida você. Eu aceito.", en = "Hm. A guardian with nobody to remember it. You decide. I'll accept it." },
		hunt = { pt = "Ele está de pé nas ruínas. Bata firme, ou fale firme.", en = "It stands in the ruins. Hit hard, or speak hard." },
		clues = {
			{ pos = Vector3.new(-18, 1, -120), text = { pt = "Cinzas frias e um martelo ainda morno. Alguém trabalhava aqui há pouco.", en = "Cold ashes and a hammer still warm. Someone worked here recently." } },
			{ pos = Vector3.new(-44, 1, -100), text = { pt = "Um diário queimado: 'O fogo só obedece a quem lembra o nome dele.'", en = "A burnt diary: 'Fire only obeys those who remember its name.'" } },
			{ pos = Vector3.new(-30, 1, -135), text = { pt = "Uma armadura vazia, sentada junto à bigorna, ainda guardando o lugar.", en = "An empty suit of armor sits by the anvil, still keeping its place." } },
		},
		endings = {
			fight = { label = { pt = "Derrotar o Guardião", en = "Defeat the Guardian" }, cost = { pt = "A forja reacende, mas a armadura se desfaz.", en = "The forge relights, but the armor falls apart." }, hunt = true, rewards = { gold = 300 }, friend = 1, flag = "ruina_fought", done = { pt = "A armadura se desfez e o fogo voltou. Alguém anda deixando lenha.", en = "The armor fell apart and the fire returned. Someone keeps leaving firewood." }, after = { pt = "A forja voltou a arder. Guardei um pedaço da armadura. Por respeito.", en = "The forge burns again. I kept a piece of the armor. Out of respect." } },
			capture = { label = { pt = "Capturar o Guardião", en = "Capture the Guardian" }, cost = { pt = "Ele passa a servir você. A forja continua fria.", en = "It serves you now. The forge stays cold." }, hunt = true, capture = true, rewards = { gold = 150, seals = 3 }, friend = 2, flag = "ruina_captured", done = { pt = "A forja continua fria. Ao lado da bigorna, uma vela guarda o lugar do Guardião.", en = "The forge stays cold. By the anvil, a candle keeps the Guardian's place." }, after = { pt = "Forja fria, guardião passeando com você. Cuide dele. Metal também sente.", en = "Cold forge, guardian out for a walk with you. Take care of it. Metal feels too." } },
			talk = { label = { pt = "Dizer o nome do fogo", en = "Speak the fire's name" }, cost = { pt = "Exige lembrar. Quem falha precisa lutar.", en = "Requires remembering. Failure means a fight." }, d20 = 15, rewards = { gold = 200, seals = 4 }, friend = 3, flag = "ruina_named", done = { pt = "O fogo ouviu o próprio nome e se ergueu mais alto do que nunca.", en = "The fire heard its own name and rose higher than ever." }, failTo = "fight", after = { pt = "Você lembrou o nome do fogo. Nem eu lembrava mais. A forja é sua casa agora.", en = "You remembered the fire's name. Even I had forgotten. The forge is your home now." } },
		},
		later = { pt = "As ruínas têm uma fogueira acesa agora. Alguém anda deixando lenha.", en = "The ruins have a lit fire now. Someone keeps leaving firewood." },
	},
}
S.Order = { "lagoa", "vento", "ruina" }
S.Cutscenes = {
	boss1 = { { pt = "Nas ruínas, uma forja que não esfria há séculos.", en = "In the ruins, a forge that has not cooled in centuries." }, { pt = "O Forjão Ancião guarda o que o fogo ainda lembra.", en = "The Elder Forgehorn guards what the fire still remembers." } },
	boss2 = { { pt = "A toca é funda. Quem entra raramente se lembra de sair.", en = "The burrow is deep. Few who enter remember leaving." }, { pt = "Algo antigo dorme sobre os nomes esquecidos.", en = "Something ancient sleeps atop the forgotten names." } },
	boss3 = { { pt = "No pico, o céu inteiro prende a respiração.", en = "On the peak, the whole sky holds its breath." }, { pt = "A Ventania ainda procura a voz que a chamava.", en = "The Stormcrown still searches for the voice that called it." } },
	turn = { { pt = "O Forjão cai. Em seus olhos, por um instante, você se vê.", en = "The Forgehorn falls. In its eyes, for a moment, you see yourself." }, { pt = "Um Treinador sem memória. Um Eco que alguém invocou.", en = "A Trainer with no memory. An Echo someone summoned." }, { pt = "Talvez por isso eles confiem em você.", en = "Maybe that is why they trust you." } },
}
S.Credits = { { pt = "cardsParry", en = "cardsParry" }, { pt = "Design, código e arte procedural: Claude (Anthropic)", en = "Design, code and procedural art: Claude (Anthropic)" }, { pt = "Direção do projeto: o dono do jogo", en = "Project direction: the game's owner" }, { pt = "Obrigado por lembrar deles.", en = "Thank you for remembering them." } }

S.Past = { -- o passado muda falas, dá bônus no d20 em certos contratos e escolhe o atributo do 1º Talento
	cacador = { pt = "Caçador", en = "Hunter", attr = "arm", bonus = { vento = 2 }, prop = "hood", who = "Tito", line = { pt = "Você sabia escutar o mato.", en = "You knew how to hear the woods." } },
	pescador = { pt = "Pescador", en = "Fisher", attr = "ref", bonus = { lagoa = 2 }, prop = "hat", who = "Mara", line = { pt = "Você sabia esperar.", en = "You knew how to wait." } },
	ferreiro = { pt = "Ferreiro", en = "Smith", attr = "vit", bonus = { ruina = 2 }, prop = "apron", who = "Dona Brasa", line = { pt = "Você sabia consertar.", en = "You knew how to mend." } },
}
S.PastOrder = { "cacador", "pescador", "ferreiro" }
S.Narrator = {
	nat1 = { pt = "O dado rola e cai na fresta do chão. Um 1. Até o destino ri.", en = "The die rolls into a crack. A 1. Even fate laughs." },
	nat20 = { pt = "O dado brilha no ar. Um 20. As memórias respondem a você.", en = "The die glows midair. A 20. The memories answer you." },
	accept = { pt = "Um novo fio na teia das memórias esquecidas.", en = "A new thread in the web of forgotten memories." },
	clue = { pt = "Algo se encaixa.", en = "Something clicks into place." },
	ready = { pt = "Você sabe o bastante. Agora é decidir.", en = "You know enough. Now to decide." },
}
return S
