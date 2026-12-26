--!strict
-- Pavio, a última faísca do Lume: anda com a pessoa, vai um pouco à frente no caminho certo e comenta o que vê.
-- Fala curta, uma por vez, nunca por cima de conversa, cena ou luta. Fala nova: uma linha no motivo dela.
-- Quando cada motivo acontece está em Controllers/PavioController.
local P = {}
type T = { pt: string, en: string }
P.Name = { pt = "Pavio", en = "Wick" }
P.Gap = 22 -- segundos de silêncio entre duas falas
P.Pitch = 1.7
-- first = passa na frente do silêncio (é importante) · once = uma vez por visita
P.When = {
	arrive = { first = true, once = true, lines = { { pt = "Aquele ali é o Lume. Está apagado. A culpa não é minha. Eu acho.", en = "That's the Lume. It's out. Not my fault. I think." } } },
	gray = { first = true, once = true, lines = { { pt = "Essa casa tinha cor. Tinha cheiro também. Não lembro de quê.", en = "This house used to have a color. A smell too. I forget of what." } } },
	carry = { first = true, lines = {
		{ pt = "Está quente! Corre! Quer dizer, para mim está ótimo.", en = "It's hot! Run! I mean, I feel great." },
		{ pt = "Eu conheço essa chama. Ela roncava do meu lado.", en = "I know this flame. It used to snore next to me." },
		{ pt = "Leva para o Lume. Ele fica na praça. É o alto e triste.", en = "Take it to the Lume. In the square. The tall, sad one." },
	} },
	home1 = { first = true, once = true, lines = { { pt = "Lembrei! Era cheiro de PÃO! A casa era de pão! Quer dizer, tinha pão.", en = "I remember! It smelled of BREAD! The bread house! I mean, a house with bread." } } },
	home2 = { first = true, once = true, lines = { { pt = "Olha, letras! Tem um L no meu nome? Não tem. Tudo bem.", en = "Look, letters! Is there an L in my name? No. That's fine." } } },
	home3 = { first = true, once = true, lines = { { pt = "Está todo mundo aqui. Até você. Principalmente você.", en = "Everyone's here. Even you. Mostly you." } } },
	rain = { lines = { { pt = "Chuva. CHUVA! Me esconde!", en = "Rain. RAIN! Hide me!" }, { pt = "Eu não tenho medo de água. Eu tenho respeito. Muito.", en = "I'm not afraid of water. I respect it. A lot." } } },
	dry = { lines = { { pt = "Parou. Ufa. Perdi três fios de fumaça.", en = "It stopped. Phew. I lost three wisps of smoke." } } },
	storm = { lines = { { pt = "Se um raio me acertar, eu viro raio?", en = "If lightning hits me, do I become lightning?" } } },
	night = { lines = { { pt = "De noite eu apareço mais. Não é medo. É charme.", en = "I stand out at night. It's not fear. It's charm." }, { pt = "Escuro, né? Ainda bem que eu trouxe eu.", en = "Dark, huh? Good thing I brought me." } } },
	ruins_fire = { once = true, lines = { { pt = "Escuta. Tem alguém martelando. Há séculos.", en = "Listen. Someone's hammering. They've been at it for centuries." } } },
	pond = { once = true, lines = { { pt = "Eu espero aqui na margem. Água e eu já conversamos. Não deu certo.", en = "I'll wait here on the shore. Water and I have talked. It didn't work out." } } },
	hill = { once = true, lines = { { pt = "Vento. Fala baixo que ele se empolga.", en = "Wind. Keep your voice down, it gets excited." } } },
	meadow = { once = true, lines = { { pt = "Quanta flor. Não vou encostar em nenhuma. Prometo. Longe.", en = "So many flowers. I won't touch any. Promise. From afar." } } },
	forest = { once = true, lines = { { pt = "Árvore. Mais árvore. Todo mundo aqui me olha feio.", en = "Trees. More trees. Everybody here gives me dirty looks." } } },
	lair = { first = true, lines = { { pt = "Eu fico aqui vigiando. De longe. Bem de longe.", en = "I'll keep watch here. From afar. Very afar." }, { pt = "Ele é grande. Você também é. Por dentro.", en = "It's big. So are you. On the inside." } } },
	win = { lines = { { pt = "Eu sabia! Eu quase sabia.", en = "I knew it! I almost knew it." }, { pt = "Anotei tudo. Mentira, eu não tenho mão.", en = "I wrote it all down. Kidding, I have no hands." }, { pt = "Você viu a cara dele? Eu vi. Eu ilumino.", en = "Did you see its face? I did. I'm the light." } } },
	lose = { first = true, lines = { { pt = "Até o Lume apaga às vezes. Vamos de novo?", en = "Even the Lume goes out sometimes. One more try?" }, { pt = "Perder esquenta. Pode confiar, eu entendo de calor.", en = "Losing warms you up. Trust me, I know heat." } } },
	capture = { lines = { { pt = "Mais um para a turma! Ele ronca?", en = "One more for the gang! Does it snore?" }, { pt = "Prazer! Eu sou o Pavio. Não me sopra.", en = "Nice to meet you! I'm Wick. Please don't blow." } } },
	idle = { lines = { { pt = "Estou só respirando. Eu respiro? Boa pergunta.", en = "I'm just breathing. Do I breathe? Good question." }, { pt = "A gente está esperando alguém? Eu gosto de esperar. Mentira.", en = "Are we waiting for someone? I like waiting. That's a lie." }, { pt = "Vou contar até dez. Um. Dois. ... O que vem depois?", en = "I'll count to ten. One. Two. ... What comes next?" } } },
	sniff = { lines = {
		{ pt = "Espera. Tem coisa boa por aqui. Meu pavio está coçando.", en = "Wait. There's something good around here. My wick is itching." },
		{ pt = "Está quente! E não sou eu. Quer dizer, também sou eu.", en = "You're getting warm! And it isn't me. I mean, it's also me." },
		{ pt = "Alguém escondeu isso com carinho. Procura com carinho também.", en = "Someone hid this with care. Look for it with care too." },
		{ pt = "Para lá! Não, para lá! Isso. Eu apontei com a chama inteira.", en = "That way! No, that way! Yes. I pointed with my whole flame." },
	} },
	guard = { first = true, once = true, lines = { { pt = "Psiu. Ande só enquanto ela ronca. Parou o ronco, parou você.", en = "Shh. Move only while it snores. Snoring stops, you stop." } } },
	names4 = { first = true, lines = { { pt = "Quatro nomes! Eles giram em volta do Lume. Estou tonto só de contar.", en = "Four names! They're spinning around the Lume. I'm dizzy just counting." } } },
	names8 = { first = true, lines = { { pt = "Oito! O Lume ficou menos sozinho. Eu também, sabia?", en = "Eight! The Lume isn't so lonely now. Neither am I, you know." } } },
	names12 = { first = true, lines = { { pt = "Doze. Eu guardei o lugar de cada um. Vamos ao Lume? Eles estão esperando você.", en = "Twelve. I saved a spot for every one. To the Lume? They're waiting for you." } } },
	level = { lines = { { pt = "Você cresceu! Eu também. Olha. Olha direito.", en = "You grew! So did I. Look. Look closer." } } },
} :: { [string]: { first: boolean?, once: boolean?, lines: { T } } }
return P
