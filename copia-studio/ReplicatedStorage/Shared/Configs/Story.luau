--!strict
-- Contratos, NPCs e amizade. Dados puros: textos em pt e en.
local S = {}
-- chat: conversas soltas; "at" = quantos pontos de amizade ele precisa ter com você para contar aquilo.
-- hello: a fala de chegada quando não há contrato para tratar. Muda com o que aconteceu (Logic/StoryRules.hello); element = a carta da frente dela.
-- soonLevel: o contrato dele ainda pede nível. pose, em qualquer fala = o gesto do rosto na conversa.
-- off: a fala educada quando a chave daquela parte do jogo está desligada.
-- quests: uma missão por nível de amizade (as contas ficam em Logic/FriendRules).
--   level = nível do Treinador; after = contrato que vem antes. Os últimos pedidos ficam nos níveis 9, 11 e 12, entre o 2º e o 3º Chefe.
--   offer = o que a pessoa pergunta, no botão; ask = o pedido, que responde a ela; task = o resumo na tela; wait = ainda falta; soon = ainda não dá para pedir (soonLevel = quando o que falta é o nível); got = aviso na hora em que cumpre;
--   scene = a cena curta de quando você conta; give = a fala que entrega o presente; again = a mesma fala se a relíquia já era sua (%d de ouro).
-- Em cada fala de cena: who = "npc" (sem who, é o narrador); cam = "both" | "npc" | "me" | "spot"; by = a fala mudada pelo final do contrato dele.
S.Npcs = {
	mara = { name = "Mara", app = { body = 2, hair = 3, outfit = 2, skin = 2, hairColor = 3, prop = "hat" },
		greet = { pt = "A lagoa anda estranha. Os peixes sumiram e sobrou só... um eco.", en = "The pond is strange. The fish vanished and only an echo remains." },
		known = { pt = "Você segura a vara do jeito certo. Quem te ensinou?", en = "You hold the rod the right way. Who taught you?" },
		hello = {
			lost = { pt = "Luta perdida, né? Senta. Peixe grande escapa duas vezes e depois cansa.", en = "Lost one, huh? Sit. A big fish slips away twice, then it tires." },
			boss1 = { pt = "A água esquentou na hora em que o Forjão caiu. Foi você, né?", en = "The water warmed the moment the Forgehorn fell. That was you, right?" },
			boss2 = { pt = "Você saiu da toca. Lembrou do caminho. Quase ninguém lembra.", en = "You left the burrow. You remembered the way. Hardly anyone does." },
			boss3 = { pose = "look", pt = "O vento parou e a lagoa virou espelho. Vi as duas varas. Vi você.", en = "The wind stopped and the pond became a mirror. I saw both rods. I saw you." },
			lv10 = { pt = "Quando você chegou, seu passo espantava até sapo. Agora nem a água nota.", en = "When you got here, your steps scared even the frogs. Now the water doesn't notice." },
			storm = { pt = "Trovão espanta peixe. Eu não sou peixe. Fico.", en = "Thunder scares fish. I'm not a fish. I'm staying." },
			rain = { pt = "Chuva na lagoa é conversa. Escuta um pouco que dá para entender.", en = "Rain on the pond is talk. Listen a while and it makes sense." },
			front = { element = "Water", pt = "Essa aí olha para a lagoa do jeito que eu olho. Deixa ela molhar o pé?", en = "That one looks at the pond the way I do. Let it dip its toes?" },
			home = { pt = "Não dormi. A água parou de fazer barulho, e eu reparo nessas coisas.", en = "Couldn't sleep. The water went quiet, and I notice these things." },
			fire = { pt = "De noite eu sento aqui. O lugar do lado está guardado.", en = "At night I sit here. The spot beside me is saved." },
		},
		off = {
			contracts = { pt = "Hoje a água está quieta demais para falar disso. Volta outro dia?", en = "The water is too quiet today to talk about that. Another day?" },
			friendship = { pt = "Hoje eu só queria ouvir a água um pouco. Outro dia eu te conto.", en = "Today I just want to listen to the water. I'll tell you another day." },
		},
		chat = {
			{ pt = "Pescar é esperar. Esperar é lembrar de quem ainda não chegou.", en = "Fishing is waiting. Waiting is remembering who hasn't come yet." },
			{ pt = "Meu pai dizia que a lagoa tem memória. Eu ria dele. Não rio mais.", en = "My father said the pond has a memory. I laughed at him. Not anymore." },
			{ at = 2, pt = "Você tem cara de quem já esteve aqui antes. Estranho, né?", en = "You look like someone who has been here before. Strange, right?" },
			{ at = 9, pt = "Sua vara fica ao lado da minha agora. A do meu pai eu levei para casa. Era hora.", en = "Your rod stands next to mine now. I took my father's home. It was time." },
		},
		rewards = { { relic = "perola" }, { gold = 150, card = "anzol" }, { relic = "lente" } },
		quests = {
			{ need = { kind = "bring", element = "Water" },
				task = { pt = "Leve uma carta de Água no deck até a Mara", en = "Bring a Water card in your deck to Mara" },
				offer = { pt = "Sente falta dos peixes?", en = "Miss the fish?" },
				ask = { pt = "Faz tempo que não vejo um peixe de perto. Traz uma carta de Água no seu deck? Aqui na lagoa tem Gotinha. Só quero olhar.", en = "It's been a while since I saw a fish up close. Bring a Water card in your deck? There are Droplets here in the pond. I just want to look." },
				wait = { pt = "Sem carta de Água ainda? As Gotinhas moram aqui. Eu espero. Sou boa nisso.", en = "No Water card yet? Droplets live right here. I'll wait. I'm good at that." },
				title = { pt = "A outra vara", en = "The Other Rod" },
				scene = {
					{ cam = "both", pt = "A carta escapa da sua mão e dá uma volta em Mara, bem devagar.", en = "The card slips from your hand and circles Mara, very slowly." },
					{ who = "npc", cam = "npc", pt = "Faz três anos que eu trago duas varas. Todo dia. Uma é do meu pai.", en = "For three years I've been bringing two rods. Every day. One is my father's." },
					{ who = "npc", cam = "both", pose = "look", pt = "Hoje você segura a outra.", en = "Today, you hold the other one." },
				},
				give = { pt = "Fica com a Pérola da Maré. Estava no bolso do casaco dele.", en = "Keep the Tide Pearl. It was in his coat pocket." },
				again = { pt = "Eu ia te dar a Pérola da Maré, mas você já tem a sua. Leva %d de ouro, o dinheiro da isca.", en = "I was going to give you the Tide Pearl, but you have your own. Take %d gold, the bait money." } },
			{ need = { kind = "cook", id = "tea" }, level = 3,
				task = { pt = "Leve um Chá da fogueira para a Mara, ainda quente", en = "Bring Mara some campfire Tea while it is hot" },
				offer = { pt = "Você fica aqui a noite toda?", en = "You stay here all night?" },
				ask = { pt = "Passo a noite no cais e as mãos gelam. Faz um Chá na fogueira e vem aqui antes que esfrie?", en = "I spend my nights on the dock and my hands freeze. Make Tea at a campfire and come before it cools?" },
				wait = { pt = "Cadê o chá? Eu trouxe as canecas. As duas.", en = "Where's the tea? I brought the mugs. Both of them." },
				soon = { pt = "Quando você souber cozinhar na fogueira, eu te peço uma coisa. Nada difícil. Só quente.", en = "Once you can cook at a campfire, I'll ask you for something. Nothing hard. Just warm." },
				title = { pt = "Duas canecas", en = "Two Mugs" },
				spot = { pos = Vector3.new(-42, 2.5, 48), dist = 20 },
				scene = {
					{ who = "npc", cam = "both", pt = "Ficou doce demais. Perfeito.", en = "You made it too sweet. Perfect." },
					{ cam = "spot", pt = "O vapor desenha um rosto sobre a água. Dura o tempo de um gole.", en = "The steam draws a face above the water. It lasts one sip." },
					{ who = "npc", cam = "npc", pose = "look", pt = "Você viu também? Então eu não estou imaginando. Ou é contagioso.", en = "You saw it too? Then I'm not imagining things. Or it's contagious." },
				},
				give = { pt = "O Anzol vinha quando meu pai assobiava. Leva ele, e 150 de ouro. Amigo não paga o próprio chá.", en = "Hookfin came whenever my father whistled. Take it, and 150 gold. Friends don't pay for their own tea." } },
			{ need = { kind = "capture", species = "bolha" }, after = "lagoa", level = 11,
				task = { pt = "Capture uma Bolha e mostre para a Mara", en = "Capture a Bubbly and show it to Mara" },
				offer = { pt = "Me conta mais do seu pai?", en = "Tell me more about your father?" },
				ask = { pt = "Meu pai jurava que tem uma criatura que solta bolha quando está feliz. Captura uma Bolha? Quero saber se é verdade.", en = "My father swore there's a creature that blows bubbles when it's happy. Capture a Bubbly? I want to know if it's true." },
				wait = { pt = "Nada da Bolha? Ela gosta da lagoa. Tenta fazer cara de paisagem.", en = "No Bubbly yet? It likes the pond. Try to look like scenery." },
				soon = { pt = "Primeiro a lagoa. Depois eu te conto o resto da história.", en = "The pond first. Then I'll tell you the rest of the story." },
				soonLevel = { pt = "O bilhete do cais tem mais uma linha. Ainda não tive coragem. Volta no nível %d e a gente lê.", en = "That note on the dock has one more line. I haven't dared yet. Come back at level %d and we'll read it." },
				title = { pt = "A letra no bilhete", en = "The Handwriting" },
				spot = { pos = Vector3.new(-42, 2, 39), dist = 15 },
				scene = {
					{ cam = "both", pt = "A Bolha olha para Mara. Solta uma bolha. Depois outra.", en = "Bubbly looks at Mara. It blows a bubble. Then another." },
					{ who = "npc", cam = "npc", pt = "Ele não inventou. Viu? Ele não inventou.", en = "He didn't make it up. See? He didn't make it up.", by = {
						fight = { pt = "Ele não inventou. E a lagoa ainda sabe ser feliz. Achei que tinha desaprendido.", en = "He didn't make it up. And the pond can still be happy. I thought it had forgotten how." },
						capture = { pt = "Ele não inventou! Mostra para a Maresia que anda com você. As duas iam se dar bem.", en = "He didn't make it up! Show it to the Brinewisp that travels with you. They'd get along." },
						talk = { pt = "Ele não inventou! E o Eco que você soltou nada com elas agora. Escuta só.", en = "He didn't make it up! And the Echo you set free swims with them now. Just listen." },
					} },
					{ who = "npc", cam = "spot", pt = "O bilhete do cais é a letra dele. Tem outra linha embaixo: 'Quem vier vai parecer que já esteve aqui.'", en = "The note on the dock is his handwriting. There's one more line: 'Whoever comes will seem to have been here before.'" },
				},
				give = { pt = "A Lente do Rastreador era dele. Agora procura por nós dois.", en = "The Tracker's Lens was his. Now search for the both of us." },
				again = { pt = "A Lente do Rastreador era dele, mas você já tem a sua. Leva %d de ouro e continua procurando.", en = "The Tracker's Lens was his, but you have your own. Take %d gold and keep searching." } },
		} },
	tito = { name = "Tito", app = { body = 1, hair = 2, outfit = 4, skin = 3, hairColor = 1, prop = "hood" },
		greet = { pt = "Ei! Você ouve? O vento está repetindo uma voz que ninguém lembra.", en = "Hey! Hear that? The wind keeps repeating a voice nobody remembers." },
		known = { pt = "Você escuta igual caçador! Me ensina?", en = "You listen like a hunter! Teach me?" },
		soonLevel = { pt = "O resto eu só conto para nível %d. Regra do caderno!", en = "I only tell the rest to level %d and up. Notebook rule!" },
		hello = {
			lost = { pt = "Perdeu? Eu não anotei. Juro! Vai de novo que essa eu anoto.", en = "You lost? I didn't write it down. Promise! Go again and I'll write that one." },
			boss1 = { pose = "victory", pt = "VOCÊ DERRUBOU O FORJÃO? Faz o barulho! O barulho dele caindo!", en = "YOU BEAT THE FORGEHORN? Do the noise! The noise it made falling!" },
			boss2 = { pt = "Você entrou na toca E SAIU? Página inteira. Só sua.", en = "You went in the burrow AND CAME OUT? Full page. All yours." },
			boss3 = { pose = "victory", pt = "O vento falou o SEU nome! Bem alto! Todo mundo ouviu!", en = "The wind said YOUR name! Out loud! Everybody heard!" },
			lv10 = { pt = "Nível DEZ? Eu conheço gente importante!", en = "Level TEN? I know important people!" },
			storm = { pose = "fear", pt = "Contei o trovão: três segundos! Quer dizer que está... perto. Ai.", en = "I counted the thunder: three seconds! That means it's... close. Uh-oh." },
			rain = { pt = "O caderno está embaixo da camisa. Eu molho, ele não!", en = "My notebook's under my shirt. I get wet, it doesn't!" },
			front = { element = "Wind", pt = "Ela mexe até sem vento! Já anotei. Duas vezes.", en = "It moves even with no wind! Wrote it down. Twice." },
			home = { pt = "Shhh! Eu estou dormindo. Se perguntarem, eu estou dormindo!", en = "Shhh! I'm asleep. If anyone asks, I'm asleep!" },
			fire = { pt = "Só posso ficar até o fogo baixar. Então não deixa ele baixar!", en = "I can stay until the fire burns low. So don't let it!" },
		},
		off = {
			contracts = { pt = "Hoje não pode mistério. Minha mãe que falou. Amanhã pode!", en = "No mysteries today. My mom said so. Tomorrow's fine!" },
			friendship = { pt = "Agora não dá, estou de castigo. Não pergunta por quê.", en = "Can't right now, I'm grounded. Don't ask why." },
		},
		chat = {
			{ pt = "Aposto que eu corro mais que uma Rajada. Tá... quase.", en = "I bet I can outrun a Gustwing. Okay... almost." },
			{ pt = "Eu anoto o nome de todo mundo da vila. Vai que alguém esquece.", en = "I write down everyone's name. In case somebody forgets." },
			{ at = 2, pt = "Quando eu crescer, vou ser Treinador. Com uma carta em cada bolso!", en = "When I grow up, I'll be a Trainer. With a card in every pocket!" },
			{ at = 9, pt = "Parei de anotar o seu nome. Esse eu já sei de cor.", en = "I stopped writing your name down. That one I know by heart." },
		},
		rewards = { { relic = "apito" }, { seals = 5, card = "rajada" }, { gold = 200 } },
		quests = {
			{ need = { kind = "parry", n = 6 },
				task = { pt = "Acerte 6 Parries e conte tudo para o Tito", en = "Land 6 Parries and tell Tito all about it" },
				offer = { pt = "O que você está aprontando?", en = "What are you up to?" },
				ask = { pt = "Me ensina o Parry? Você acerta 6 por aí e depois me conta. Com os barulhos!", en = "Teach me the Parry? You land 6 out there and then tell me. With the noises!" },
				wait = { pt = "Já foram os 6? Eu estou treinando com a colher de pau.", en = "Did you land all 6 yet? I'm practicing with a wooden spoon." },
				title = { pt = "Colher de pau", en = "Wooden Spoon" },
				scene = {
					{ cam = "both", pt = "Você conta tudo. Tito repete cada defesa com uma colher de pau.", en = "You tell him everything. Tito copies every block with a wooden spoon." },
					{ who = "npc", cam = "npc", pose = "parry", pt = "TCHIN! TCHIN! Ai. Essa foi na testa.", en = "CLANG! CLANG! Ow. That one got my forehead." },
					{ who = "npc", cam = "both", pt = "Anotei tudo no caderno. O que está escrito ninguém esquece. Né?", en = "I wrote it all in my notebook. If it's written down, nobody forgets it. Right?" },
				},
				give = { pt = "Toma o Apito do Vento! Se você se perder, apita. Eu vou correndo.", en = "Take the Wind Whistle! If you get lost, blow it. I'll come running." },
				again = { pt = "Você já tem um Apito do Vento? Então toma %d de ouro, do meu cofrinho. Investe bem!", en = "You already have a Wind Whistle? Then take %d gold from my piggy bank. Invest wisely!" } },
			{ need = { kind = "visit", pos = Vector3.new(60, 5, 48), radius = 15, night = true },
				task = { pt = "Suba o Morro do Vento de noite e escute", en = "Climb Windy Hill at night and listen" },
				offer = { pt = "O que o vento fala de noite?", en = "What does the wind say at night?" },
				ask = { pt = "De noite o vento fala lá em cima, perto do moinho. Eu não posso subir de noite. Escuta por mim?", en = "At night the wind talks up there, by the mill. I'm not allowed up there at night. Listen for me?" },
				wait = { pt = "Tem que ser de noite, tá? E lá em cima! De dia o vento tem vergonha.", en = "It has to be at night, okay? And up top! By day the wind gets shy." },
				got = { pt = "O vento passa pelo moinho e diz um nome, baixinho. Tito vai querer saber qual.", en = "The wind slips past the mill and whispers a name. Tito will want to know which." },
				title = { pt = "O nome no vento", en = "Name in the Wind" },
				scene = {
					{ who = "npc", cam = "both", pt = "E aí? O que ele disse? Fala devagar que eu escrevo.", en = "So? What did it say? Slowly, I'm writing." },
					{ cam = "npc", pt = "Você repete o nome. O lápis de Tito para no meio.", en = "You repeat the name. Tito's pencil stops halfway." },
					{ who = "npc", cam = "npc", pose = "sad", pt = "É o meu avô. Aqui ninguém lembra dele. Só eu. E agora você.", en = "That's my grandpa. Nobody here remembers him. Just me. And now you." },
				},
				give = { pt = "A Rajada dormia no chapéu dele. Vai com ela! E leva 5 Selos, que eu achei no morro.", en = "Gustwing used to sleep in his hat. Take it with you! And 5 Seals I found on the hill." } },
			{ need = { kind = "elite", n = 2 }, after = "vento", level = 9,
				task = { pt = "Vença 2 Elites para o caderno do Tito", en = "Beat 2 Elites for Tito's notebook" },
				offer = { pt = "Posso ver o caderno?", en = "Can I see the notebook?" },
				ask = { pt = "Quero desenhar as mais bravas no caderno! Vence 2 Elites e me conta a cor da aura?", en = "I want to draw the fiercest ones! Beat 2 Elites and tell me the color of their aura?" },
				wait = { pt = "Só vale Elite, hein! As de aura colorida. As outras eu já desenhei.", en = "Only Elites count! The ones with a colored aura. I already drew the rest." },
				soon = { pt = "Primeiro me ajuda com a voz do vento! Depois eu te mostro uma coisa do caderno.", en = "Help me with the wind's voice first! Then I'll show you something in my notebook." },
				soonLevel = { pt = "Quero desenhar as Elites! Mas elas são bravas MESMO. Volta no nível %d, tá? Já guardei a folha.", en = "I want to draw the Elites! But they're REALLY fierce. Come back at level %d, okay? I saved the page." },
				title = { pt = "A página velha", en = "The Old Page" },
				scene = {
					{ cam = "both", pt = "Tito abre o caderno para desenhar. Uma página velha se solta.", en = "Tito opens the notebook to draw. An old page falls out.", by = {
						capture = { pt = "Tito desenha as Elites e, do lado, o Zunido. Uma página velha se solta.", en = "Tito draws the Elites and, next to them, the Buzzfang. An old page falls out." },
						talk = { pt = "O sino toca lá fora. Tito abre o caderno e uma página velha se solta.", en = "The bell rings outside. Tito opens the notebook and an old page falls out." },
					} },
					{ who = "npc", cam = "npc", pose = "look", pt = "Ué. É o seu nome. Com a minha letra.", en = "Huh. That's your name. In my handwriting." },
					{ who = "npc", cam = "both", pose = "fear", pt = "Mas essa folha é do ano passado. E eu te conheci este mês.", en = "But this page is from last year. And I met you this month." },
				},
				give = { pt = "Leva 200 de ouro do meu cofrinho. E vê se volta, tá? Não quero te anotar outra vez.", en = "Take 200 gold from my piggy bank. And come back, okay? I don't want to write you down again." } },
		} },
	brasa = { name = "Dona Brasa", app = { body = 3, hair = 1, outfit = 1, skin = 4, hairColor = 5, prop = "apron" },
		greet = { pt = "Forjo o que o fogo ainda lembra. Algo nas ruínas está esfriando.", en = "I forge what the fire still remembers. Something in the ruins is going cold." },
		known = { pt = "Mão de ferreiro. Reconheço de longe.", en = "A smith's hand. I know one from afar." },
		soonLevel = { pt = "Volta no nível %d. Antes disso, você é lenha.", en = "Come back at level %d. Before that, you're kindling." },
		hello = {
			lost = { pt = "Entortou. Ferro que entorta volta pro fogo. Vai.", en = "You bent. Bent iron goes back in the fire. Go." },
			boss1 = { pt = "O velho Forjão descansou. Trinta anos ouvindo ele bater. Vou estranhar.", en = "The old Forgehorn's at rest. Thirty years hearing it pound. I'll miss the racket." },
			boss2 = { pt = "Tem terra da toca na sua bota. Limpa. Depois me conta.", en = "There's burrow dirt on your boots. Wipe them. Then tell me." },
			boss3 = { pt = "O vento parou. A forja puxa melhor. Isso no meu olho é fumaça.", en = "The wind's down. The forge draws better. That's smoke in my eye." },
			lv10 = { pt = "Dez níveis e a bota ainda desamarrada. Amarra.", en = "Ten levels and your boot's still untied. Tie it." },
			storm = { pt = "Esse trovão bate fora do ritmo. Amador.", en = "That thunder's off the beat. Amateur." },
			rain = { pt = "Chuva e forja não se dão. Eu fico do lado da forja.", en = "Rain and forges don't get along. I side with the forge." },
			front = { element = "Fire", pt = "Chama boa, essa sua. A minha ficou com ciúme.", en = "Good flame you've got there. Mine's jealous." },
			home = { pt = "Essa hora e eu pensando numa espada. Vai dormir você.", en = "This late, and I'm up thinking about a sword. You go sleep." },
			fire = { pt = "Sobrou sopa. Sobra todo dia. Não pergunta. Come.", en = "There's soup left. There's always soup left. Don't ask. Eat." },
		},
		off = {
			contracts = { pt = "Isso fica para depois. Hoje a forja está em conserto.", en = "That can wait. The forge is under repair today." },
			friendship = { pt = "Ocupada. Outro dia.", en = "Busy. Another day." },
		},
		chat = {
			{ pt = "Ferro bom é ferro que errou e voltou pro fogo.", en = "Good iron is iron that failed and went back to the fire." },
			{ pt = "Já forjei uma espada para alguém. Esqueci quem. Isso dói mais que queimadura.", en = "I once forged a sword for someone. I forgot who. That hurts more than a burn." },
			{ at = 2, pt = "Senta. Fogo é para dividir.", en = "Sit. Fire is for sharing." },
			{ at = 9, pt = "Fiz sopa demais. De novo. Senta.", en = "Made too much soup. Again. Sit." },
		},
		rewards = { { relic = "selo" }, { gold = 250 }, { relic = "brasa" } },
		quests = {
			{ need = { kind = "win", element = "Fire", n = 3 },
				task = { pt = "Vença 3 criaturas de Fogo", en = "Beat 3 Fire creatures" },
				offer = { pt = "A forja está bem?", en = "Is the forge all right?" },
				ask = { pt = "A forja anda com sono. Vence 3 criaturas de Fogo e volta com o cheiro na roupa. Ela acorda.", en = "The forge is drowsy. Beat 3 Fire creatures and come back smelling of smoke. That wakes it." },
				wait = { pt = "Não sinto cheiro de fumaça. Volta lá.", en = "I don't smell smoke. Go back." },
				title = { pt = "Cheiro de fumaça", en = "The Smell of Smoke" },
				spot = { pos = Vector3.new(16, 3, -19), dist = 17 },
				scene = {
					{ cam = "spot", pt = "Você chega perto da forja. A chama se vira para olhar.", en = "You step close to the forge. The flame turns to look." },
					{ who = "npc", cam = "npc", pt = "Hm. Gostou de você. Ela não gosta de ninguém.", en = "Hm. It likes you. It doesn't like anybody." },
					{ who = "npc", cam = "both", pt = "Trinta anos de forja e ninguém perguntou se eu cansei. Você também não. Mas veio.", en = "Thirty years at the forge and nobody asked if I was tired. You didn't either. But you came." },
				},
				give = { pt = "Selo de Ferro. Usa no peito. Sem choro.", en = "Iron Seal. Wear it on your chest. No crying." },
				again = { pt = "Já tem um Selo de Ferro? Então %d de ouro. Não devolve, que eu não aceito.", en = "Already have an Iron Seal? Then %d gold. Don't return it. I won't take it." } },
			{ need = { kind = "bring", species = "forjao" },
				task = { pt = "Leve um Forjão no deck até a Dona Brasa", en = "Bring a Forgehorn in your deck to Dona Brasa" },
				offer = { pt = "Tem alguém mais teimoso que você?", en = "Is anyone more stubborn than you?" },
				ask = { pt = "Dizem que o Forjão só respeita gente teimosa. Traz um no deck. Quero ver quem pisca primeiro.", en = "They say Forgehorn only respects stubborn folk. Bring one in your deck. Let's see who blinks first." },
				wait = { pt = "Cadê o Forjão? Mora nas ruínas. Grande, quente, mal-humorado. Igual a mim.", en = "Where's the Forgehorn? Lives in the ruins. Big, hot, grumpy. Like me." },
				title = { pt = "Teimosia", en = "Stubborn" },
				scene = {
					{ cam = "both", pt = "O Forjão encara Dona Brasa. Dona Brasa encara o Forjão. Ninguém pisca.", en = "Forgehorn stares at Dona Brasa. Dona Brasa stares at Forgehorn. Nobody blinks." },
					{ who = "npc", cam = "npc", pt = "Empate.", en = "A tie." },
					{ who = "npc", cam = "npc", pose = "sad", pt = "Tive alguém com essa cara de teima. Acho que tive. É o 'acho' que me tira o sono.", en = "I had someone with that stubborn face. I think I did. It's the 'I think' that keeps me awake." },
				},
				give = { pt = "250 de ouro. Compra ferro bom. E dá água para ele.", en = "250 gold. Buy good iron. And give him some water." } },
			{ need = { kind = "weapon", n = 2 }, after = "ruina", level = 12,
				task = { pt = "Melhore uma arma até o nível 2 na banca", en = "Upgrade a weapon to level 2 at the stall" },
				offer = { pt = "O que falta na minha arma?", en = "What's my weapon missing?" },
				ask = { pt = "Mão boa merece arma boa. Deixa a sua no nível 2. Na minha banca, que é a que presta.", en = "Good hands deserve a good weapon. Get yours to level 2. At my stall, the only one worth using." },
				wait = { pt = "Nível 2 na arma. Na banca, no martelo. No papo não sobe.", en = "Level 2 on that weapon. At the stall, with a hammer. Talk won't raise it." },
				soon = { pt = "Resolve a forja das ruínas. Depois a gente fala da sua mão.", en = "Settle the ruins' forge first. Then we'll talk about your hands." },
				soonLevel = { pt = "Mão ainda treme. Nível %d. Aí a gente fala de aço.", en = "Your hand still shakes. Level %d. Then we talk steel." },
				title = { pt = "A espada sem dono", en = "The Sword With No Owner" },
				scene = {
					{ who = "npc", cam = "both", pt = "Segura esta aqui. Fiz faz tempo, nem sei para quem.", en = "Hold this one. I made it long ago. Don't know for whom.", by = {
						fight = { pt = "Achei isto junto da armadura. Segura. Fiz faz tempo, nem sei para quem.", en = "Found this by the armor. Hold it. I made it long ago. Don't know for whom." },
						capture = { pt = "O Guardião olhou para isto a noite toda. Segura. Fiz faz tempo, nem sei para quem.", en = "The Guardian stared at this all night. Hold it. I made it long ago. Don't know for whom." },
					} },
					{ cam = "me", pt = "O cabo encaixa na sua mão como se tivesse sido medido nela.", en = "The grip fits your hand as if it had been measured on it." },
					{ who = "npc", cam = "npc", pose = "look", pt = "... Então era você. Demorou.", en = "... So it was you. Took you long enough." },
				},
				give = { pt = "Leva a Brasa de Bolso. A espada fica. Assim você tem por que voltar.", en = "Take the Pocket Ember. The sword stays. That way you have a reason to come back." },
				again = { pt = "Já tem a Brasa de Bolso? Então %d de ouro. A espada fica. Assim você volta.", en = "Already have the Pocket Ember? Then %d gold. The sword stays. That way you come back." } },
		} },
}
S.FriendLevels = { 2, 4, 7 } -- pontos que quem chegou ao nível 1, 2 e 3 já tem, no mínimo (quem sobe o nível é a missão)

-- Cada contrato: investigar (pistas) → preparar (conversa) → decidir (3 finais) → consequência.
-- Contrato novo é só dados: uma entrada aqui e o id em S.Order. O morador oferece o primeiro que ainda não acabou.
-- target = a criatura da caçada. Em escada: a primeira é comum (é a primeira luta sem professor), a Elite estreia na segunda.
-- hook = o título no painel de quem ainda não falou com o morador; yes = o que a pessoa responde ao aceitar; enough = o narrador na última pista;
-- failed = o dado falhou e vem a luta. Sem eles valem as frases gerais (Narrator).
-- attr = atributo do d20 (os Talentos dele somam). past, numa pista ou na fala "ready" = a mesma linha contada por quem tem aquele passado.
-- go = o que o narrador diz a quem acabou de aceitar: onde procurar (sem ela, Narrator.accept).
-- nat1 e nat20 = a cena de quem tira 1 ou 20 (seals = Selos a mais no 20). mark = onde fica a marca no mapa, para contrato sem marca própria.
-- laterAt = a consequência tardia: longe dali, "after" segundos depois. A fala é a "later" do final escolhido ou, sem ela, a do contrato.
S.Contracts = {
	lagoa = {
		npc = "mara", level = 1, attr = "esp", card = "chispa", target = { species = "maresia", level = 1 }, site = Vector3.new(-48, 0, 52),
		title = { pt = "O Eco da Lagoa", en = "The Pond's Echo" },
		hook = { pt = "A lagoa está chamando", en = "The pond is calling" },
		yes = { pt = "Vou ouvir essa voz", en = "I'll listen to that voice" },
		enough = { pt = "Três pistas, uma sede só. Mara espera a sua palavra.", en = "Three clues, one thirst. Mara is waiting for your word." },
		failed = { pt = "A água não acreditou em você. O Eco subiu.", en = "The water didn't believe you. The Echo rose." },
		intro = { pose = "look", pt = "Tem algo no fundo da lagoa. De noite me chama, e a voz parece a minha. Descobre o que é?", en = "Something lives in the pond. At night it calls me, and the voice sounds like mine. Find out what it is?" },
		go = { pt = "Três pistas: na margem, nas redes e no cais. A seta mostra a mais perto.", en = "Three clues: the shore, the nets and the dock. The arrow points to the nearest." },
		search = { pt = "Achou alguma coisa? Olha na margem, nas redes e no cais.", en = "Found anything? Check the shore, the nets and the dock." },
		ready = { pose = "look", pt = "Então era isso o tempo todo... E agora? Eu confio em você.", en = "So that was it all along... What now? I trust you.", past = {
			pescador = { pt = "Quem pesca sabe a hora de soltar o peixe. E agora? Eu confio em você.", en = "A fisher knows when to let the fish go. What now? I trust you." },
			cacador = { pt = "Você seguiu o rastro direitinho. Me diz: quem caça também solta? Eu confio em você.", en = "You followed the trail so well. Tell me, do hunters ever let go? I trust you." },
			ferreiro = { pt = "Você olha para ela como quem olha ferro torto. Tem conserto? Eu confio em você.", en = "You look at her like bent iron. Can it be mended? I trust you." },
		} },
		hunt = { pose = "look", pt = "Ela está perto da água. Vai com calma, por favor.", en = "She is near the water. Go gently, please." },
		clues = {
			{ pos = Vector3.new(-30, 1, 46), text = { pt = "Pegadas molhadas saem da água e voltam. Quem veio não tinha pressa.", en = "Wet footprints leave the water and return. Whoever came was in no hurry.", past = {
				pescador = { pt = "Pegadas molhadas, leves no calcanhar. Você conhece esse passo: é de quem não quer espantar o peixe.", en = "Wet footprints, light on the heel. You know that step: someone trying not to scare the fish." },
				cacador = { pt = "Pegadas molhadas, uma bem perto da outra. Não é passo de quem caça. É passo de quem tem saudade.", en = "Wet footprints, close together. That's not how a hunter walks. That's how you walk when you miss someone." },
			} } },
			{ pos = Vector3.new(-62, 1, 66), text = { pt = "Uma rede rasgada por dentro. O que estava preso saiu sozinho.", en = "A net torn from the inside. What was caught freed itself.", past = {
				ferreiro = { pt = "Uma rede rasgada por dentro. Os nós cederam um a um. Isso não foi raiva: foi paciência.", en = "A net torn from the inside. The knots gave one by one. That wasn't anger. It was patience." },
			} } },
			{ pos = Vector3.new(-42, 1, 38), text = { pt = "No cais, um bilhete: 'Ela só tem sede. Não deixem ninguém fazer mal.'", en = "On the dock, a note: 'She is only thirsty. Don't let anyone hurt her.'" } },
		},
		endings = {
			fight = { label = { pt = "Enfrentar o Eco", en = "Face the Echo" }, cost = { pt = "Mara fica abalada, mas a lagoa fica segura.", en = "Mara is shaken, but the pond is safe." }, hunt = true, rewards = { gold = 160 }, friend = 1, flag = "lagoa_fought", done = { pt = "A lagoa ficou quieta. Mara acendeu uma lamparina e pôs flores na água.", en = "The pond went quiet. Mara lit a lantern and set flowers on the water." }, after = { pose = "sad", pt = "A lagoa está segura. Mesmo assim, deixo uma lamparina no cais. Vai que ela volta...", en = "The pond is safe. I still leave a lantern on the dock. In case she returns..." },
				later = { pt = "A água do poço amanheceu salgada. Mara diz que é a lagoa chorando. Ninguém teve coragem de rir.", en = "The well water turned salty this morning. Mara says the pond is crying. Nobody dared to laugh." } },
			capture = { label = { pt = "Capturar com um Selo", en = "Capture with a Seal" }, cost = { pt = "Exige um Selo e a lagoa fica sem seu espírito.", en = "Costs a Seal and the pond loses its spirit." }, hunt = true, capture = true, rewards = { gold = 80, seals = 2 }, friend = 2, flag = "lagoa_captured", done = { pt = "A água ficou parada. Mara acendeu uma lamparina para o lugar vazio.", en = "The water went still. Mara lit a lantern for the empty place." }, after = { pose = "look", pt = "Ela está com você, né? Não deixa ela passar sede.", en = "She is with you now, right? Don't let her go thirsty." },
				later = { pt = "Toda noite alguém deixa um copo d'água na beira do poço. De manhã ele está sempre vazio.", en = "Every night someone leaves a cup of water by the well. By morning it's always empty." } },
			talk = { label = { pt = "Conversar e libertar", en = "Talk and set it free" }, cost = { pt = "Ninguém ganha ouro. Mas Mara nunca esquece.", en = "Nobody gets gold. But Mara never forgets." }, d20 = 12, rewards = { seals = 3 }, friend = 3, flag = "lagoa_freed", done = { pt = "O Eco mergulhou rindo. Agora nada perto do cais, à luz de uma lamparina.", en = "The Echo dove away laughing. Now it swims by the dock, under a lantern's light." }, failTo = "fight", after = { pose = "victory", pt = "Ontem de noite a água riu. Eu juro! Obrigada por lembrar dela.", en = "Last night the water laughed. I swear! Thank you for remembering her." } },
		},
		laterAt = { pos = Vector3.new(9, 0, 3), radius = 15, after = 600 },
		later = { pt = "O balde do poço sobe sozinho, cheio até a borda. Lá no fundo, alguém ri.", en = "The well bucket rises on its own, full to the brim. Down below, someone laughs." },
		nat20 = { seals = 2, title = { pt = "A lagoa responde", en = "The Pond Answers" }, scene = {
			{ cam = "spot", pt = "Um 20. A lagoa inteira prende a respiração. Então, lá do fundo: 'Mara?'", en = "A 20. The whole pond holds its breath. Then, from the deep: 'Mara?'" },
			{ who = "npc", cam = "npc", pose = "look", pt = "Ela sabe o meu nome. O tempo todo, ela sabia o meu nome.", en = "She knows my name. All this time, she knew my name." },
		} },
		nat1 = { title = { pt = "O soluço", en = "The Hiccup" }, scene = {
			{ cam = "both", pt = "Um 1. Você respira fundo, abre a boca e solta um soluço.", en = "A 1. You take a deep breath, open your mouth and let out a hiccup." },
			{ who = "npc", cam = "npc", pt = "Você acabou de soluçar para um espírito?", en = "Did you just hiccup at a spirit?" },
			{ cam = "spot", pt = "A água ferve. O espírito não achou graça.", en = "The water boils. The spirit is not amused." },
		} },
	},
	vento = {
		npc = "tito", level = 3, attr = "ref", card = "redemunho", target = { species = "zunido", level = 2, elite = "Swift" }, site = Vector3.new(70, 0, 20),
		title = { pt = "A Voz do Vento", en = "The Wind's Voice" },
		hook = { pt = "O vento disse um nome", en = "The wind said a name" },
		yes = { pt = "Eu acredito em você", en = "I believe you" },
		enough = { pt = "Pena, garra e sino: alguém ficou esperando. Conte ao Tito.", en = "Feather, claw and bell: someone was left waiting. Tell Tito." },
		failed = { pt = "O sino desafinou. O vento reparou.", en = "The bell rang off-key. The wind noticed." },
		intro = { pt = "O vento fica repetindo um nome lá no morro! Ninguém acredita em mim. Você acredita, né?", en = "The wind keeps repeating a name up on the hill! Nobody believes me. You do, right?" },
		go = { pt = "Três pistas no Morro do Vento: uma pena, umas garras e um sino.", en = "Three clues on Windy Hill: a feather, some claw marks and a bell." },
		search = { pt = "Já olhou no morro? Procura pena, garra, sino... essas coisas de mistério!", en = "Did you check the hill? Look for feathers, claws, bells... mystery stuff!" },
		ready = { pose = "look", pt = "Caramba. Ele só queria companhia. E agora, o que a gente faz?", en = "Whoa. It just wanted company. So what do we do now?", past = {
			cacador = { pt = "Ele só queria companhia! Você, que entende de bicho, me diz: o que a gente faz?", en = "It just wanted company! You know about creatures, so tell me: what do we do?" },
			pescador = { pt = "Ele esperou o sino todo dia! Você, que sabe esperar, me diz: o que a gente faz?", en = "It waited for the bell every day! You know about waiting, so tell me: what do we do?" },
			ferreiro = { pt = "Você conserta sino? E amigo triste, você conserta? O que a gente faz?", en = "Can you fix a bell? What about a sad friend, can you fix that? What do we do?" },
		} },
		hunt = { pt = "Ele está no morro! Corre! Quer dizer... corre com cuidado!", en = "It's on the hill! Run! I mean... run carefully!" },
		clues = {
			{ pos = Vector3.new(58, 4, 40), text = { pt = "Uma pena azul presa numa pedra. Ela brilha quando o vento sopra do leste.", en = "A blue feather stuck on a rock. It glows when the wind blows from the east.", past = {
				pescador = { pt = "Uma pena azul que brilha com vento leste. Na lagoa, vento leste quer dizer que alguém está voltando.", en = "A blue feather that glows in the east wind. At the pond, an east wind means someone is coming back." },
			} } },
			{ pos = Vector3.new(80, 1, 10), text = { pt = "Marcas de garras no chão, em círculo. Algo dá voltas, sem sair do lugar.", en = "Claw marks in a circle. Something paces without leaving.", past = {
				cacador = { pt = "Garras em círculo, sempre com o mesmo pé na frente. Isso não é ataque. É guarda.", en = "Claw marks in a circle, always the same foot first. That's no attack. That's standing guard." },
			} } },
			{ pos = Vector3.new(68, 1, 28), text = { pt = "Um sino quebrado. Alguém o tocava para chamar uma criatura todos os dias.", en = "A broken bell. Someone rang it each day to call a creature.", past = {
				ferreiro = { pt = "Um sino quebrado. Liga boa, mão boa. Rachou de tanto tocar, não de cair.", en = "A broken bell. Good alloy, good hand. It cracked from ringing, not from falling." },
			} } },
		},
		endings = {
			fight = { label = { pt = "Acabar com o barulho", en = "End the noise" }, cost = { pt = "O morro fica em silêncio. Tito também.", en = "The hill goes quiet. So does Tito." }, hunt = true, rewards = { gold = 200 }, friend = 1, flag = "vento_fought", done = { pt = "O vento se calou. Ao pé do sino quebrado, Tito deixou flores.", en = "The wind fell silent. By the broken bell, Tito left flowers." }, after = { pose = "sad", pt = "Ficou quieto demais. Eu nunca reclamei do barulho, sabia?", en = "It's too quiet. I never complained about the noise, you know?" },
				later = { pt = "Na Campina, as folhas caem em linha reta. O vento não passa mais por aqui.", en = "In the meadow, the leaves fall in a straight line. The wind doesn't come by anymore." } },
			capture = { label = { pt = "Capturar o Zunido", en = "Capture the Buzzfang" }, cost = { pt = "Tito perde o amigo, mas você ganha um aliado.", en = "Tito loses a friend, but you gain an ally." }, hunt = true, capture = true, rewards = { gold = 100, seals = 2 }, friend = 2, flag = "vento_captured", done = { pt = "Tito pendurou o sino de volta, com uma pena azul, para o amigo achar o caminho.", en = "Tito hung the bell again, with a blue feather, so his friend can find the way." }, after = { pt = "Ele ainda zune o meu nome? Fala que eu mandei oi!", en = "Does it still hum my name? Tell it I said hi!" },
				later = { pt = "Penas azuis ao pé do balanço da Campina. Alguém veio até aqui esperar a vez.", en = "Blue feathers under the swing in the meadow. Someone came all this way to wait for a turn." } },
			talk = { label = { pt = "Tocar o sino de novo", en = "Ring the bell again" }, cost = { pt = "Exige sorte: o vento pode não escutar.", en = "Needs luck: the wind may not listen." }, d20 = 14, rewards = { gold = 120, seals = 3 }, friend = 3, flag = "vento_bell", done = { pt = "O sino voltou ao lugar. Toda vez que ele toca, o vento responde.", en = "The bell is back in place. Every time it rings, the wind answers." }, failTo = "fight", after = { pose = "victory", pt = "Escuta! O sino toca e ele responde! Todo dia!", en = "Listen! The bell rings and it answers! Every day!" } },
		},
		laterAt = { pos = Vector3.new(4, 0, 119), radius = 22, after = 600 },
		later = { pt = "Na Campina, o balanço vai e vem sozinho. O vento aprendeu a brincar.", en = "In the meadow, the swing moves on its own. The wind has learned how to play." },
		nat20 = { seals = 2, title = { pt = "Duas vezes", en = "Twice" }, scene = {
			{ cam = "spot", pt = "Um 20. O sino toca antes de você encostar nele. Lá de cima, alguma coisa responde.", en = "A 20. The bell rings before you touch it. From up above, something answers." },
			{ who = "npc", cam = "npc", pose = "victory", pt = "Ele respondeu! Ninguém vai acreditar! Vou anotar DUAS vezes!", en = "It answered! Nobody's going to believe me! I'm writing it down TWICE!" },
		} },
		nat1 = { title = { pt = "O pé", en = "The Foot" }, scene = {
			{ cam = "spot", pt = "Um 1. O sino cai. No seu pé.", en = "A 1. The bell falls. On your foot." },
			{ who = "npc", cam = "npc", pose = "hurt", pt = "AAAI! Doeu até em mim!", en = "OWWW! That even hurt ME!" },
			{ cam = "both", pt = "O barulho rola morro abaixo. Lá em cima, alguém perde a paciência.", en = "The noise rolls down the hill. Up above, someone loses their patience." },
		} },
	},
	ruina = {
		npc = "brasa", level = 5, attr = "mae", card = "lume", target = { species = "forjao", level = 5, elite = "Armored" }, site = Vector3.new(-30, 0, -115),
		title = { pt = "A Forja Fria", en = "The Cold Forge" },
		hook = { pt = "A forja apagou", en = "The forge went out" },
		yes = { pt = "Já vou. Com casaco", en = "On my way. With a coat" },
		enough = { pt = "Cinza, papel e metal: ele ainda está de guarda. Diga à Dona Brasa.", en = "Ash, paper and metal: it's still on guard. Tell Dona Brasa." },
		failed = { pt = "Nome errado. A armadura se levantou.", en = "Wrong name. The armor stood up." },
		intro = { pose = "look", pt = "A forja das ruínas apagou. Séculos acesa, e apagou. Vai lá e me diz por quê. Leva um casaco.", en = "The ruins' forge went out. Centuries alight, and it went out. Go and tell me why. Take a coat." },
		go = { pt = "Três pistas nas Ruínas da Forja: cinza, papel e metal.", en = "Three clues in the Forge Ruins: ash, paper and metal." },
		search = { pt = "E a forja? Cinza, papel e metal não mentem. Olha direito.", en = "And the forge? Ash, paper and metal don't lie. Look closely." },
		ready = { pose = "look", pt = "Hm. Um guardião sem ninguém para lembrar dele. Decide você. Eu aceito.", en = "Hm. A guardian with nobody to remember it. You decide. I'll accept it.", past = {
			ferreiro = { pt = "Colega de ofício. Você sabe o que é guardar um fogo sem companhia. Decide. Eu aceito.", en = "You know the trade. You know what it is to tend a fire alone. Decide. I'll accept it." },
			cacador = { pt = "Quem caça derruba ou poupa. Eu só bato ferro. Decide você. Eu aceito.", en = "Hunters strike or spare. I just hit iron. You decide. I'll accept it." },
			pescador = { pt = "Hm. Você sabe esperar. Ele esperou séculos. Decide você. Eu aceito.", en = "Hm. You know how to wait. It waited centuries. You decide. I'll accept it." },
		} },
		hunt = { pt = "Ele está de pé nas ruínas. Bate firme. Com respeito.", en = "It stands in the ruins. Hit hard. With respect." },
		clues = {
			{ pos = Vector3.new(-18, 1, -120), text = { pt = "Cinzas frias e um martelo ainda morno. Alguém trabalhava aqui há pouco.", en = "Cold ashes and a hammer still warm. Someone worked here recently.", past = {
				ferreiro = { pt = "Cinzas frias, martelo morno. O cabo está gasto de um lado só: a mesma mão, por séculos.", en = "Cold ashes, warm hammer. The handle is worn on one side: the same hand, for centuries." },
			} } },
			{ pos = Vector3.new(-44, 1, -100), text = { pt = "Um diário queimado: 'O fogo só obedece a quem lembra o nome dele.'", en = "A burnt diary: 'Fire only obeys those who remember its name.'", past = {
				pescador = { pt = "Um diário queimado: 'O fogo só obedece a quem lembra o nome dele.' A tinta escorreu. Água salgada.", en = "A burnt diary: 'Fire only obeys those who remember its name.' The ink ran. Salt water." },
			} } },
			{ pos = Vector3.new(-30, 1, -135), text = { pt = "Uma armadura vazia, sentada junto à bigorna, ainda guardando o lugar.", en = "An empty suit of armor sits by the anvil, still keeping its place.", past = {
				cacador = { pt = "Uma armadura vazia junto à bigorna. Nenhum rastro de saída. Não se perdeu: pararam de procurar.", en = "An empty suit of armor by the anvil. No tracks leading out. It isn't lost. People stopped looking." },
			} } },
		},
		endings = {
			fight = { label = { pt = "Derrotar o Guardião", en = "Defeat the Guardian" }, cost = { pt = "A forja reacende, mas a armadura se desfaz.", en = "The forge relights, but the armor falls apart." }, hunt = true, rewards = { gold = 300 }, friend = 1, flag = "ruina_fought", done = { pt = "A armadura se desfez e o fogo voltou. Alguém anda deixando lenha.", en = "The armor fell apart and the fire returned. Someone keeps leaving firewood." }, after = { pose = "sad", pt = "A forja voltou a arder. Guardei um pedaço da armadura. Por respeito.", en = "The forge burns again. I kept a piece of the armor. Out of respect." },
				later = { pt = "Um pedaço da armadura está pendurado na forja da vila, polido todo dia. Dona Brasa não comenta.", en = "A piece of the armor hangs at the village forge, polished every day. Dona Brasa won't discuss it." } },
			capture = { label = { pt = "Capturar o Guardião", en = "Capture the Guardian" }, cost = { pt = "Ele passa a servir você. A forja continua fria.", en = "It serves you now. The forge stays cold." }, hunt = true, capture = true, rewards = { gold = 150, seals = 3 }, friend = 2, flag = "ruina_captured", done = { pt = "A forja continua fria. Ao lado da bigorna, uma vela guarda o lugar do Guardião.", en = "The forge stays cold. By the anvil, a candle keeps the Guardian's place." }, after = { pt = "Forja fria, guardião passeando com você. Cuida dele. Metal também sente.", en = "Cold forge, guardian out for a walk with you. Take care of it. Metal feels too." },
				later = { pt = "Na forja da vila há um banco a mais, virado para a porta. Dona Brasa diz que é para a visita.", en = "There's one more stool at the village forge, facing the door. Dona Brasa says it's for guests." } },
			talk = { label = { pt = "Dizer o nome do fogo", en = "Speak the fire's name" }, cost = { pt = "Exige lembrar. Quem falha precisa lutar.", en = "Requires remembering. Failure means a fight." }, d20 = 15, rewards = { gold = 200, seals = 4 }, friend = 3, flag = "ruina_named", done = { pt = "O fogo ouviu o próprio nome e se ergueu mais alto do que nunca.", en = "The fire heard its own name and rose higher than ever." }, failTo = "fight", after = { pose = "look", pt = "Você lembrou o nome do fogo. Nem eu lembrava mais. A forja é sua casa agora.", en = "You remembered the fire's name. Even I had forgotten. The forge is your home now." } },
		},
		laterAt = { pos = Vector3.new(17, 0, -14), radius = 13, after = 600 },
		later = { pt = "Na forja da vila, a chama se inclina quando você passa. Fogo tem boa memória.", en = "At the village forge, the flame bows as you pass. Fire has a good memory." },
		nat20 = { seals = 2, title = { pt = "O nome do fogo", en = "The Fire's Name" }, scene = {
			{ cam = "both", pt = "Um 20. O nome sai da sua boca antes de você se lembrar dele.", en = "A 20. The name leaves your mouth before you remember it." },
			{ who = "npc", cam = "npc", pose = "look", pt = "Esse nome... fui eu que dei. Onde foi que você ouviu?", en = "That name... I gave it. Where did you hear it?" },
			{ cam = "spot", pt = "Longe dali, uma forja apagada se acende sozinha.", en = "Far away, a cold forge lights itself." },
		} },
		nat1 = { title = { pt = "Fogueirinha", en = "Little Campfire" }, scene = {
			{ cam = "me", pt = "Um 1. Você estufa o peito e grita com toda a certeza: 'FOGUEIRINHA!'", en = "A 1. You puff out your chest and shout with total confidence: 'LITTLE CAMPFIRE!'" },
			{ who = "npc", cam = "npc", pt = "... Fogueirinha.", en = "... Little Campfire." },
			{ cam = "spot", pt = "Nas ruínas, a armadura se levanta. Ofendida.", en = "In the ruins, the armor stands up. Offended." },
		} },
	},
}
S.Order = { "lagoa", "vento", "ruina" }
S.Cutscenes = {
	boss1 = { { pt = "Tem um calor aqui que não é da forja.", en = "There is a heat here that isn't the forge's." }, { pt = "O Forjão Ancião bate o martelo. Ninguém mais escuta.", en = "The Elder Forgehorn still hammers. No one else listens." } },
	boss2 = { { pt = "A toca é funda. Quem entra raramente se lembra de sair.", en = "The burrow is deep. Few who enter remember leaving." }, { pt = "Ela dorme em cima dos nomes. Por isso ninguém acha.", en = "It sleeps on top of the names. That's why nobody finds them." } },
	boss3 = { { pt = "No pico, até a neve cai para cima.", en = "On the peak, even the snow falls upward." }, { pt = "A Ventania ainda procura a voz que a chamava.", en = "The Stormcrown still searches for the voice that called it." } },
	turn = { { pt = "O Forjão cai. Em seus olhos, por um instante, você se vê.", en = "The Forgehorn falls. In its eyes, for a moment, you see yourself." }, { pt = "Um Treinador sem memória. Um Eco que alguém invocou.", en = "A Trainer with no memory. An Echo someone summoned." }, { pt = "Talvez por isso eles confiem em você.", en = "Maybe that is why they trust you." } },
}
S.Credits = { { pt = "cardsParry", en = "cardsParry" }, { pt = "Design, código e arte procedural: Claude (Anthropic)", en = "Design, code and procedural art: Claude (Anthropic)" }, { pt = "Direção do projeto: o dono do jogo", en = "Project direction: the game's owner" }, { pt = "Obrigado por lembrar deles.", en = "Thank you for remembering them." } }

S.Past = { -- o passado muda falas e pistas, dá bônus no d20 em certos contratos e escolhe o atributo do 1º Talento
	cacador = { pt = "Caçador", en = "Hunter", attr = "arm", bonus = { vento = 2 }, prop = "hood", who = "Tito", line = { pt = "Você sabia escutar o mato.", en = "You knew how to hear the woods." } },
	pescador = { pt = "Pescador", en = "Fisher", attr = "ref", bonus = { lagoa = 2 }, prop = "hat", who = "Mara", line = { pt = "Você sabia esperar.", en = "You knew how to wait." } },
	ferreiro = { pt = "Ferreiro", en = "Smith", attr = "vit", bonus = { ruina = 2 }, prop = "apron", who = "Dona Brasa", line = { pt = "Você sabia consertar.", en = "You knew how to mend." } },
}
S.PastOrder = { "cacador", "pescador", "ferreiro" }
S.Narrator = {
	-- frase de reserva para contrato que não tem cena própria de 1 ou de 20
	nat1 = { pt = "O dado rola e cai na fresta do chão. Um 1. Até o destino ri.", en = "The die rolls into a crack. A 1. Even fate laughs." },
	nat20 = { pt = "O dado brilha no ar. Um 20. As memórias respondem a você.", en = "The die glows midair. A 20. The memories answer you." },
	accept = { pt = "Um novo fio na teia das memórias esquecidas.", en = "A new thread in the web of forgotten memories." },
	ready = { pt = "Você sabe o bastante. Agora é decidir.", en = "You know enough. Now to decide." },
	failed = { pt = "Não deu na conversa. Agora é na luta.", en = "Talking didn't do it. Now it's a fight." },
}
return S
