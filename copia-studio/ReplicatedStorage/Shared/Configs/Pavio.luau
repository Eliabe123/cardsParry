--!strict
-- Pavio, a última faísca do Lume: anda com a pessoa, vai um pouco à frente no caminho certo e comenta o que vê.
-- Fala curta, uma por vez, nunca por cima de conversa, cena ou luta. Fala nova: uma linha no motivo dela.
-- Quando cada motivo acontece está em Controllers/PavioController.
local Well = require(script.Parent.Well)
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
	-- os Acontecimentos (Controllers/HappeningsController)
	golden = { first = true, lines = { { pt = "Aquilo ali é OURO? Com PERNAS? Corre!", en = "Is that GOLD? With LEGS? Run!" }, { pt = "Ela riu de você. Eu vi. Eu ri um pouquinho também.", en = "She laughed at you. I saw it. I laughed a tiny bit too." }, { pt = "Brilha mais do que eu! Pega! PEGA!", en = "She's shinier than me! Get her! GET HER!" } } },
	golden_got = { lines = { { pt = "Pegou! Agora eu posso brilhar em paz.", en = "Got her! Now I can shine in peace." }, { pt = "Você corre muito! Eu também, mas flutuando.", en = "You're so fast! So am I, but floating." } } },
	golden_lost = { first = true, lines = { { pt = "Quem ri daquele jeito sempre volta.", en = "Anyone who laughs like that always comes back." }, { pt = "Foi por pouco. Foi por MUITO pouco. Foi por mim que ela riu?", en = "So close. SO close. Was she laughing at me?" } } },
	siege = { first = true, lines = { { pt = "Ouviu? Tem alguém gritando! Com educação, mas gritando.", en = "Hear that? Someone's screaming! Politely, but still." }, { pt = "Alguém em apuros! Você vai, eu ilumino.", en = "Someone's in trouble! You go, I'll light the way." } } },
	siege_saved = { lines = { { pt = "Você salvou! Eu estava quase salvando também.", en = "You did it! I was just about to do it too." } } },
	brawl = { first = true, lines = { { pt = "Briga! Não olha. Eu olho por você.", en = "A fight! Don't look. I'll look for you." }, { pt = "Duas brigando, e nenhuma é a gente. Que alívio.", en = "Two of them fighting, and neither is us. What a relief." } } },
	brawl_peace = { first = true, lines = { { pt = "Fizeram as pazes. Não estou chorando. É cera.", en = "They made up. I'm not crying. It's wax." } } },
	star = { first = true, lines = { { pt = "Caiu um pedaço do céu! Alguém avisou o céu?", en = "A piece of the sky fell! Did anyone tell the sky?" }, { pt = "Uma prima minha! Vai lá antes que ela apague!", en = "A cousin of mine! Go before she goes out!" } } },
	star_got = { lines = { { pt = "Está quentinha! Posso chamar de prima?", en = "It's so warm! Can I call it cousin?" } } },
	star_cold = { first = true, lines = { { pt = "Apagou. Acontece com os melhores. Comigo, quase.", en = "It went out. Happens to the best. Almost to me." } } },
	-- os Procurados (Controllers/WantedController)
	mural = { first = true, once = true, lines = { { pt = "Procurados! Eu conferi todos. Não sou nenhum. Ufa.", en = "Wanted posters! I checked them all. None is me. Phew." } } },
	wanted_new = { first = true, lines = {
		{ pt = "Chegou cartaz novo no mural! O Seu Bento caprichou no carimbo.", en = "New posters on the board! Old Bento went all out with the stamp." },
		{ pt = "Mais procurados! De onde sai tanta gente sem juízo?", en = "More outlaws! Where do they all come from?" },
	} },
	wanted_got = { first = true, lines = {
		{ pt = "CAPTURADO! Posso bater o próximo carimbo? Eu queimo pouco.", en = "CAPTURED! Can I stamp the next one? I only burn a little." },
		{ pt = "Um papel a menos para o vento levar!", en = "One less poster for the wind to steal!" },
	} },
	-- o Poço (Controllers/WellWorld): as frases moram em Configs/Well
	well_shut = { first = true, lines = { Well.Shut } },
	well_open = { first = true, lines = { Well.Opened } },
	well_rope = { first = true, lines = Well.Back.rope },
	well_fell = { first = true, lines = Well.Back.fell },
	well_best = { first = true, lines = Well.Back.best },
	level = { lines = { { pt = "Você cresceu! Eu também. Olha. Olha direito.", en = "You grew! So did I. Look. Look closer." } } },
	-- a patente (Controllers/RenownController): levantando do fogo com o próximo nome perto
	bye = { first = true, once = true, lines = { { pt = "Antes de ir: falta pouco para aquele nome.", en = "Before you go: that new name is close." } } },
} :: { [string]: { first: boolean?, once: boolean?, lines: { T } } }
return P
