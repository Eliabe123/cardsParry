--!strict
-- Encontros na estrada: gente de passagem com UMA pergunta. Curto, opcional e sem luta. Ninguém aparece duas vezes até a lista acabar.
-- Encontro novo: escreva um bloco em Meets (e um lugar em Spots, se quiser). Não precisa mexer em código.
-- As duas respostas valem o mesmo tanto, em coisas diferentes: não há resposta errada, só o seu jeito.
-- give: gold = ouro · seals = Cartas de Selo · mat + n = material do elemento, que vai para a bolsa
local Road = {
	FirstSeconds = 60, -- tempo de mapa até alguém aparecer pela primeira vez
	EverySeconds = 210, -- descanso entre um encontro e outro
	MissedSeconds = 75, -- passou direto sem falar: a pessoa vai embora e outra aparece mais tarde
	StaySeconds = 100, -- quanto tempo ela espera por você
	Near = 34, Far = 80, -- a que distância ela aparece: fora da vista, mas no caminho
	Forget = 140, -- se você se afastar tanto assim, ela segue viagem
	Talk = 14, -- distância máxima para responder
}
-- nome de cada elemento nas etiquetas de prêmio
Road.Elements = {
	Fire = { pt = "Fogo", en = "Fire" }, Water = { pt = "Água", en = "Water" }, Lightning = { pt = "Raio", en = "Lightning" }, Wind = { pt = "Vento", en = "Wind" }, Earth = { pt = "Terra", en = "Earth" },
} :: { [string]: { pt: string, en: string } }
export type Give = { gold: number?, seals: number?, mat: string?, n: number? }
type T = { pt: string, en: string }
export type Choice = { id: string, label: T, reply: T, give: Give }
export type Meet = { name: T, trade: T, app: any, ask: T, choices: { Choice } }

Road.Order = { "nilo", "cida", "rufo", "aurora", "bento", "lia", "otto", "iris" }
Road.Meets = {
	nilo = {
		name = { pt = "Nilo", en = "Nilo" }, trade = { pt = "Viajante perdido", en = "Lost traveler" },
		app = { body = 1, hair = 3, outfit = 3, skin = 1, hairColor = 3 },
		ask = { pt = "Este mapa está de cabeça para baixo ou sou eu? Procuro a vila há cinco dias.", en = "Is this map upside down, or am I? I've been looking for the village for five days." },
		choices = {
			{ id = "apontar", label = { pt = "Apontar o caminho", en = "Point the way" }, give = { gold = 25 },
				reply = { pt = "Para lá! Eu passei por ali quatro vezes. Toma, pelo seu tempo. O meu já foi.", en = "That way! I walked past it four times. Here, for your time. Mine's already gone." } },
			{ id = "virar", label = { pt = "Desvirar o mapa dele", en = "Turn his map around" }, give = { seals = 1 },
				reply = { pt = "Ah. AH. Fica com este Selo e não conta para ninguém.", en = "Oh. OH. Take this Seal and never speak of it." } },
		},
	},
	cida = {
		name = { pt = "Dona Cida", en = "Old Cida" }, trade = { pt = "Vende chá", en = "Sells tea" },
		app = { body = 3, hair = 1, outfit = 2, skin = 3, hairColor = 5, prop = "apron" },
		ask = { pt = "Chá quente! Um é de folha, o outro é de brasa. Prova um e leva o que sobrar do pote.", en = "Hot tea! One's leaf, the other's ember. Try one and keep what's left in the pot." },
		choices = {
			{ id = "folha", label = { pt = "Chá de folha", en = "Leaf tea" }, give = { mat = "Wind", n = 2 },
				reply = { pt = "Boa escolha. Tem gosto de vento depois da chuva.", en = "Good pick. Tastes like wind after the rain." } },
			{ id = "brasa", label = { pt = "Chá de brasa", en = "Ember tea" }, give = { mat = "Fire", n = 2 },
				reply = { pt = "Sopra antes. Sopra mais. Eu avisei.", en = "Blow on it first. Blow harder. I warned you." } },
		},
	},
	rufo = {
		name = { pt = "Rufo", en = "Rufo" }, trade = { pt = "Carregador", en = "Porter" },
		app = { body = 3, hair = 2, outfit = 4, skin = 4, hairColor = 1, prop = "band" },
		ask = { pt = "A caixa rasgou e ainda falta meio vale. Segura uma ponta?", en = "My crate split and I'm only halfway across. Grab one end?" },
		choices = {
			{ id = "segurar", label = { pt = "Segurar a caixa", en = "Hold the crate" }, give = { mat = "Earth", n = 2 },
				reply = { pt = "Isso! Eram só pedras. Boas pedras. Leva umas.", en = "That's it! It was just rocks. Good rocks. Take a few." } },
			{ id = "amarrar", label = { pt = "Dar um nó bem forte", en = "Tie a mean knot" }, give = { gold = 25 },
				reply = { pt = "Nem minha mãe dá um nó desses. E ela é marinheira.", en = "Not even my mother ties knots like that. And she's a sailor." } },
		},
	},
	aurora = {
		name = { pt = "Aurora", en = "Aurora" }, trade = { pt = "Pintora", en = "Painter" },
		app = { body = 2, hair = 2, outfit = 5, skin = 5, hairColor = 6 },
		ask = { pt = "Não se mexe! Preciso de alguém corajoso no meu quadro. Você serve.", en = "Don't move! My painting needs someone brave. You'll do." },
		choices = {
			{ id = "heroi", label = { pt = "Fazer pose de herói", en = "Strike a hero pose" }, give = { gold = 25 },
				reply = { pt = "Perfeito. Vou diminuir um pouco o queixo. Aqui, a parte do modelo.", en = "Perfect. I'll shrink the chin a bit. Here, the model's share." } },
			{ id = "careta", label = { pt = "Fazer careta", en = "Pull a face" }, give = { mat = "Water", n = 2 },
				reply = { pt = "É a coisa mais honesta que já pintei. Leva minha água de lavar pincel, brilha no escuro.", en = "It's the most honest thing I've ever painted. Take my brush water, it glows in the dark." } },
		},
	},
	bento = {
		name = { pt = "Seu Bento", en = "Old Bento" }, trade = { pt = "Guarda aposentado", en = "Retired guard" },
		app = { body = 3, hair = 3, outfit = 1, skin = 2, hairColor = 5, prop = "beard" },
		ask = { pt = "Quarenta anos de guarda e só sobrou o joelho ruim. Quer um conselho ou uma moeda?", en = "Forty years on guard and all I kept is a bad knee. Want some advice or a coin?" },
		choices = {
			{ id = "conselho", label = { pt = "O conselho", en = "The advice" }, give = { seals = 1 },
				reply = { pt = "Apare no último instante. Quem se defende bem quebra a Postura do outro antes de cansar.", en = "Parry at the very last moment. Good defense breaks their Posture before you get tired." } },
			{ id = "moeda", label = { pt = "A moeda", en = "The coin" }, give = { gold = 25 },
				reply = { pt = "Esperto. Conselho não compra pão. Eu tentei.", en = "Smart. Advice won't buy bread. I tried." } },
		},
	},
	lia = {
		name = { pt = "Lia", en = "Lia" }, trade = { pt = "Dona da pipa", en = "Kite owner" },
		app = { body = 2, hair = 1, outfit = 4, skin = 3, hairColor = 2, prop = "hood" },
		ask = { pt = "Minha pipa prendeu no galho mais alto. Você tem carta de vento? Ou braço comprido?", en = "My kite's stuck on the highest branch. Got a wind card? Or long arms?" },
		choices = {
			{ id = "subir", label = { pt = "Subir na árvore", en = "Climb the tree" }, give = { mat = "Wind", n = 2 },
				reply = { pt = "Você desceu mais rápido do que subiu! Fica com a rabiola, eu faço outra.", en = "You came down faster than you went up! Keep the tail, I'll make another." } },
			{ id = "soprar", label = { pt = "Chamar o vento", en = "Call the wind" }, give = { seals = 1 },
				reply = { pt = "Ele veio! O Tito vai morrer de inveja.", en = "It came! Tito's going to be so jealous." } },
		},
	},
	otto = {
		name = { pt = "Otto", en = "Otto" }, trade = { pt = "Junta histórias", en = "Story collector" },
		app = { body = 1, hair = 2, outfit = 2, skin = 4, hairColor = 2, prop = "beard" },
		ask = { pt = "Pago por uma história de luta. Tem que ser verdade. Ou quase.", en = "I'll pay for a fight story. It has to be true. Or nearly." },
		choices = {
			{ id = "vitoria", label = { pt = "Contar uma vitória", en = "Tell a win" }, give = { gold = 25 },
				reply = { pt = "Bonita. Já ouvi sete iguais hoje, mas a sua tinha mais fogo.", en = "Lovely. I've heard seven like it today, but yours had more fire." } },
			{ id = "derrota", label = { pt = "Contar uma derrota", en = "Tell a loss" }, give = { seals = 1 },
				reply = { pt = "Dessas ninguém me conta. Guardo com carinho. Toma um Selo.", en = "Nobody ever tells me those. I'll keep it safe. Have a Seal." } },
		},
	},
	iris = {
		name = { pt = "Íris", en = "Iris" }, trade = { pt = "Mensageira", en = "Courier" },
		app = { body = 2, hair = 3, outfit = 1, skin = 4, hairColor = 1, prop = "hood" },
		ask = { pt = "Uma carta sem endereço, só diz \"para quem parar\". Você parou. Abre ou guarda?", en = "A letter with no address. It just says \"for whoever stops\". You stopped. Open it or keep it?" },
		choices = {
			{ id = "abrir", label = { pt = "Abrir a carta", en = "Open the letter" }, give = { gold = 25 },
				reply = { pt = "Moedas e um bilhete: \"Sabia que alguém ia parar.\" Gosto dessa pessoa.", en = "Coins and a note: \"I knew someone would stop.\" I like this person." } },
			{ id = "guardar", label = { pt = "Guardar fechada", en = "Keep it sealed" }, give = { mat = "Lightning", n = 2 },
				reply = { pt = "Está morna. Tem faísca saindo pela dobra. Boa sorte com isso.", en = "It's warm. There are sparks leaking from the fold. Good luck with that." } },
		},
	},
} :: { [string]: Meet }
-- lugares ao lado das trilhas, longe da vila, dos Chefes e das fogueiras
Road.Spots = {
	Vector3.new(-19, 0, -63), Vector3.new(-34, 0, -94), Vector3.new(-21, 0, -129), Vector3.new(81, 0, 26), Vector3.new(105, 0, 11), Vector3.new(139, 0, 29), Vector3.new(179, 0, 29),
	Vector3.new(220, 0, 23), Vector3.new(272, 0, 90), Vector3.new(26, 0, 79), Vector3.new(23, 0, 107), Vector3.new(-76, 0, -208), Vector3.new(-134, 0, -215), Vector3.new(-188, 0, -240),
}
return Road
