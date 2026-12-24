--!strict
-- Contratos, NPCs e amizade. Dados puros: textos em pt e en.
local S = {}
S.Npcs = {
	mara = { name = "Mara", app = { body = 2, hair = 3, outfit = 2, skin = 2, hairColor = 3, prop = "hat" },
		greet = { pt = "A lagoa anda estranha. Os peixes sumiram e sobrou só... um eco.", en = "The pond is strange. The fish vanished and only an echo remains." },
		rewards = { { relic = "perola" }, { gold = 150, card = "anzol" }, { relic = "lente" } } },
	tito = { name = "Tito", app = { body = 1, hair = 2, outfit = 4, skin = 3, hairColor = 1, prop = "hood" },
		greet = { pt = "Ei! Você ouve? O vento está repetindo uma voz que ninguém lembra.", en = "Hey! Hear that? The wind keeps repeating a voice nobody remembers." },
		rewards = { { relic = "apito" }, { seals = 5, card = "rajada" }, { gold = 200 } } },
	brasa = { name = "Dona Brasa", app = { body = 3, hair = 1, outfit = 1, skin = 4, hairColor = 5, prop = "apron" },
		greet = { pt = "Forjo o que o fogo ainda lembra. Algo nas ruínas está esfriando.", en = "I forge what the fire still remembers. Something in the ruins is going cold." },
		rewards = { { relic = "selo" }, { gold = 250 }, { relic = "brasa" } } },
}
S.FriendLevels = { 2, 5, 9 } -- pontos para o nível 1, 2 e 3

-- Cada contrato: investigar (pistas) → preparar (conversa) → decidir (3 finais) → consequência.
S.Contracts = {
	lagoa = {
		npc = "mara", level = 1, card = "chispa", target = { species = "maresia", level = 3, elite = "Thirsty" }, site = Vector3.new(-48, 0, 52),
		title = { pt = "O Eco da Lagoa", en = "The Pond's Echo" },
		intro = { pt = "Mara pede que você descubra o que mora no fundo da lagoa.", en = "Mara asks you to find out what lives at the bottom of the pond." },
		clues = {
			{ pos = Vector3.new(-30, 1, 46), text = { pt = "Pegadas molhadas saem da água e voltam. Quem veio não tinha pressa.", en = "Wet footprints leave the water and return. Whoever came was in no hurry." } },
			{ pos = Vector3.new(-62, 1, 66), text = { pt = "Uma rede rasgada por dentro. O que estava preso saiu sozinho.", en = "A net torn from the inside. What was caught freed itself." } },
			{ pos = Vector3.new(-42, 1, 38), text = { pt = "No cais, um bilhete: 'Ela só tem sede. Não deixem ninguém fazer mal.'", en = "On the dock, a note: 'She is only thirsty. Don't let anyone hurt her.'" } },
		},
		endings = {
			fight = { label = { pt = "Enfrentar o Eco", en = "Face the Echo" }, cost = { pt = "Mara fica abalada, mas a lagoa fica segura.", en = "Mara is shaken, but the pond is safe." }, hunt = true, rewards = { gold = 160 }, friend = 1, flag = "lagoa_fought" },
			capture = { label = { pt = "Capturar com um Selo", en = "Capture with a Seal" }, cost = { pt = "Exige um Selo e a lagoa fica sem seu espírito.", en = "Costs a Seal and the pond loses its spirit." }, hunt = true, capture = true, rewards = { gold = 80, seals = 2 }, friend = 2, flag = "lagoa_captured" },
			talk = { label = { pt = "Conversar e libertar", en = "Talk and set it free" }, cost = { pt = "Ninguém ganha ouro. Mas Mara nunca esquece.", en = "Nobody gets gold. But Mara never forgets." }, d20 = 12, rewards = { seals = 3 }, friend = 3, flag = "lagoa_freed", failTo = "fight" },
		},
		later = { pt = "Mara agora deixa uma lamparina acesa no cais todas as noites.", en = "Mara now leaves a lantern lit on the dock every night." },
	},
	vento = {
		npc = "tito", level = 3, card = "redemunho", target = { species = "zunido", level = 4, elite = "Swift" }, site = Vector3.new(70, 0, 20),
		title = { pt = "A Voz do Vento", en = "The Wind's Voice" },
		intro = { pt = "Tito jura que o vento repete o nome de alguém. Siga os rastros no morro.", en = "Tito swears the wind repeats someone's name. Follow the traces on the hill." },
		clues = {
			{ pos = Vector3.new(58, 4, 40), text = { pt = "Uma pena azul presa numa pedra. Ela brilha quando o vento sopra do leste.", en = "A blue feather stuck on a rock. It glows when the wind blows from the east." } },
			{ pos = Vector3.new(80, 1, 10), text = { pt = "Marcas de garras no chão, em círculo. Algo dá voltas, sem sair do lugar.", en = "Claw marks in a circle. Something paces without leaving." } },
			{ pos = Vector3.new(64, 1, 28), text = { pt = "Um sino quebrado. Alguém o tocava para chamar uma criatura todos os dias.", en = "A broken bell. Someone rang it each day to call a creature." } },
		},
		endings = {
			fight = { label = { pt = "Acabar com o barulho", en = "End the noise" }, cost = { pt = "O morro fica em silêncio. Tito também.", en = "The hill goes quiet. So does Tito." }, hunt = true, rewards = { gold = 200 }, friend = 1, flag = "vento_fought" },
			capture = { label = { pt = "Capturar o Zunido", en = "Capture the Zunido" }, cost = { pt = "Tito perde o amigo, mas você ganha um aliado.", en = "Tito loses a friend, but you gain an ally." }, hunt = true, capture = true, rewards = { gold = 100, seals = 2 }, friend = 2, flag = "vento_captured" },
			talk = { label = { pt = "Tocar o sino de novo", en = "Ring the bell again" }, cost = { pt = "Exige sorte: o vento pode não escutar.", en = "Needs luck: the wind may not listen." }, d20 = 14, rewards = { gold = 120, seals = 3 }, friend = 3, flag = "vento_bell", failTo = "fight" },
		},
		later = { pt = "O sino agora toca sozinho ao anoitecer, e o vento responde.", en = "The bell now rings by itself at dusk, and the wind answers." },
	},
	ruina = {
		npc = "brasa", level = 5, card = "lume", target = { species = "forjao", level = 5, elite = "Armored" }, site = Vector3.new(-30, 0, -115),
		title = { pt = "A Forja Fria", en = "The Cold Forge" },
		intro = { pt = "Dona Brasa quer saber por que a forja das ruínas apagou depois de séculos.", en = "Dona Brasa wants to know why the ruins' forge went out after centuries." },
		clues = {
			{ pos = Vector3.new(-18, 1, -120), text = { pt = "Cinzas frias e um martelo ainda morno. Alguém trabalhava aqui há pouco.", en = "Cold ashes and a hammer still warm. Someone worked here recently." } },
			{ pos = Vector3.new(-44, 1, -100), text = { pt = "Um diário queimado: 'O fogo só obedece a quem lembra o nome dele.'", en = "A burnt diary: 'Fire only obeys those who remember its name.'" } },
			{ pos = Vector3.new(-30, 1, -135), text = { pt = "Uma armadura vazia, sentada junto à bigorna, ainda guardando o lugar.", en = "An empty suit of armor sits by the anvil, still keeping its place." } },
		},
		endings = {
			fight = { label = { pt = "Derrotar o Guardião", en = "Defeat the Guardian" }, cost = { pt = "A forja reacende, mas a armadura se desfaz.", en = "The forge relights, but the armor falls apart." }, hunt = true, rewards = { gold = 300 }, friend = 1, flag = "ruina_fought" },
			capture = { label = { pt = "Capturar o Guardião", en = "Capture the Guardian" }, cost = { pt = "Ele passa a servir você. A forja continua fria.", en = "It serves you now. The forge stays cold." }, hunt = true, capture = true, rewards = { gold = 150, seals = 3 }, friend = 2, flag = "ruina_captured" },
			talk = { label = { pt = "Dizer o nome do fogo", en = "Speak the fire's name" }, cost = { pt = "Exige lembrar. Quem falha precisa lutar.", en = "Requires remembering. Failure means a fight." }, d20 = 15, rewards = { gold = 200, seals = 4 }, friend = 3, flag = "ruina_named", failTo = "fight" },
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
S.Credits = { "cardsParry", "Design, código e arte procedural: Claude (Anthropic)", "Direção do projeto: o dono do jogo", "Obrigado por lembrar deles." }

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
