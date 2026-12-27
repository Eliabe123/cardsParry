--!strict
-- Acontecimentos: o vale se mexe sozinho. De tempos em tempos algo acontece perto de quem anda pelo mapa, e some se ninguém ligar.
-- Aqui ficam os tempos, as distâncias (em passos), os prêmios e todos os textos. Quando e qual: Logic/HappeningRules.
-- Quem põe no mapa e paga é o servidor (Plugins/HappeningService); quem desenha é Controllers/HappeningsController.
type T = { pt: string, en: string }
export type Give = { gold: number?, seals: number?, mat: string?, n: number? }
export type Folk = { help: T, thanks: T, alone: T, again: T, home: T, give: Give }
local H = {
	First = { 40, 60 }, -- segundos de mapa livre até o primeiro
	Gap = { 120, 170 }, -- do fim de um até o começo do outro (o encontro na estrada também conta)
	RoadEvery = 2, -- acontecimentos entre duas pessoas da estrada
	RoadGrace = 25, -- nada coube no lugar por tanto tempo: a estrada pode passar na frente
	Retry = 4, -- sem lugar bom, tenta de novo depois de tanto
	Lost = 45, -- quem acabou de perder uma luta tem este sossego
	BossAway = 45, -- distância de qualquer Chefe, para a pessoa e para o lugar
	FireAway = 14, -- ninguém briga em cima da fogueira
	Tries = 26, -- lugares sorteados por tentativa
	Bye = 14, -- segundos que a cena de despedida fica no mapa (fora de luta)
	ByeMax = 60, -- e no máximo isto, mesmo com a pessoa parada no resultado
	Draw = 120, -- além disso a tela não desenha
}
H.Order = { "golden", "siege", "brawl", "star" }
H.Opening = { "golden", "star" } -- o primeiro de cada visita é um destes: entende-se em três segundos

-- ===== Dourada: passa rindo e foge =====
H.Golden = {
	Side = 20, Ahead = 10, -- nasce ao lado, a tantos passos, e cruza na frente da pessoa
	Hello = 1.5, Pass = 1.9, -- fica parada rindo; depois cruza a frente
	Scare = 9.5, Dash = 24, DashFor = 1.1, -- chegaram perto antes da hora: larga a graça. A corrida sempre começa com uma disparada
	Seconds = 25,
	Catch = 5,
	Pace = 0.93, Slow = 12, Fast = 16, -- parte da velocidade da pessoa, entre estes limites
	Tired = 0.78, TireIn = 20, -- e vai cansando: a tantos segundos de corrida só sobra esta parte do passo
	Zig = 32, ZigEvery = 1.5, -- graus para cada lado e segundos de um vai e volta
	LookFrom = 17, LookFor = 0.6, LookEvery = 3.2, -- com folga, para e olha para trás
	Wait = 27, -- ninguém veio atrás: a esta distância ela para e fica provocando
	DodgeFrom = 8, DodgeFor = 0.55, DodgeTurn = 72, DodgePace = 1.2, DodgeEvery = 2.6, Dodges = 2, -- quase pega: um drible, e só dois por corrida
	Forget = 95,
	give = { gold = 60, seals = 1 } :: Give,
	drop = { gold = 12 } :: Give, DropSeconds = 18, DropNear = 5, -- o que cai quando ela some no buraco
	Small = 0.5, -- vale qualquer uma da região até tanto maior do que a menor
}
-- ===== Cerco: alguém da estrada e uma criatura =====
H.Siege = { Near = 34, Far = 58, Apart = 5.5, Seconds = 75, Forget = 130, Cry = 6 } -- Cry = segundos entre um grito e outro
-- ===== Briga: duas criaturas =====
H.Brawl = { Near = 34, Far = 58, Apart = 6.5, Seconds = 45, Forget = 130, Hp = 0.5, Every = 1.35, Hug = 2.6, Stroll = 3 } -- Hug = fazem as pazes; Stroll = saem andando juntas
-- ===== Estrela: cai longe e esfria =====
H.Star = { Near = 60, Far = 80, Fall = 1.7, Seconds = 40, Forget = 170, Reach = 10, gifts = { "seal", "mat" }, seal = { seals = 1 } :: Give, mats = 3, Cooling = 8 } -- Cooling = nos últimos segundos o facho afina

-- ===== Plaquinha =====
H.Plate = {
	golden = { icon = "coin", name = { pt = "Dourada à solta!", en = "Golden runaway!" } },
	drop = { icon = "coin", name = { pt = "Caiu ouro da toca", en = "She dropped gold" } },
	siege = { icon = "talk", name = { pt = "Socorro: %s", en = "Help: %s" } },
	brawl = { icon = "attack", name = { pt = "Briga de bicho", en = "Critter brawl" } },
	star = { icon = "star", name = { pt = "Caiu uma estrela", en = "A star fell" } },
} :: { [string]: { icon: string, name: T } }
H.Steps = { pt = "%d s  ·  %d passos", en = "%d s  ·  %d steps" } :: T
H.Here = { pt = "%d s  ·  é aqui!", en = "%d s  ·  right here!" } :: T

-- ===== Botões do mapa =====
H.Ask = {
	help = { pt = "Ajudar", en = "Help" }, helpSub = { pt = "%s  ·  contra %s", en = "%s  ·  against %s" },
	fight = { pt = "Enfrentar", en = "Take on" }, fightSub = { pt = "%s  ·  cansada: metade da vida", en = "%s  ·  tired: half health" },
	take = { pt = "Pegar", en = "Take" }, takeSub = { pt = "Estrela  ·  ainda está quente", en = "Star  ·  still warm" },
} :: { [string]: T }
H.Gift = {
	gold = { pt = "+%d de ouro", en = "+%d gold" }, seals = { pt = "+%d Carta de Selo", en = "+%d Seal Card" }, mat = { pt = "+%d materiais de %s", en = "+%d %s materials" },
} :: { [string]: T }

-- ===== Falas =====
H.Golden.hello = {
	{ pt = "Hihihi! Não me pega!", en = "Hee hee! Can't catch me!" }, { pt = "Olha eu! Olha eu! Tchau!", en = "Look at me! Look! Bye!" }, { pt = "Vale ouro quem me alcançar!", en = "Gold to whoever catches me!" },
} :: { T }
H.Golden.taunt = {
	{ pt = "Cansou?", en = "Tired?" }, { pt = "Quase! Mentira.", en = "So close! Not really." }, { pt = "Eu espero. Hihi!", en = "I'll wait. Hee hee!" }, { pt = "É pesado ser de ouro!", en = "Being gold is heavy!" }, { pt = "Vem! Não, não vem!", en = "Come on! No, don't!" },
} :: { T }
H.Golden.caught = {
	{ pt = "Tá bom, tá bom! Leva!", en = "Okay, okay! Take it!" }, { pt = "Ai, cócegas! Toma, toma!", en = "Ha, that tickles! Here, here!" }, { pt = "Você corre, hein? Mereceu.", en = "You can run! You earned it." },
} :: { T }
H.Golden.fled = { { pt = "Hihihi! Fica com o troco!", en = "Hee hee! Keep the change!" }, { pt = "Tchau, perninha!", en = "Bye, slowpoke!" } } :: { T }
H.Brawl.shout = {
	{ { pt = "Foi você que começou!", en = "You started it!" }, { pt = "Foi VOCÊ!", en = "YOU did!" } },
	{ { pt = "Essa sombra é minha!", en = "This is my shade!" }, { pt = "Sombra não tem dono!", en = "Nobody owns shade!" } },
	{ { pt = "Você pisou no meu pé!", en = "You stepped on my foot!" }, { pt = "Você nem tem pé!", en = "You don't even have feet!" } },
	{ { pt = "Retira o que disse!", en = "Take that back!" }, { pt = "Eu só disse oi!", en = "I only said hi!" } },
} :: { { T } }
H.Brawl.hug = {
	{ { pt = "Por que a gente brigava?", en = "Why were we fighting?" }, { pt = "Esqueci. Vamos comer?", en = "I forgot. Lunch?" } },
	{ { pt = "Desculpa.", en = "Sorry." }, { pt = "Desculpa também. Amigas?", en = "Sorry too. Friends?" } },
	{ { pt = "Você bate bem.", en = "You hit well." }, { pt = "Você cai bem.", en = "You fall well." } },
} :: { { T } }
H.Brawl.relief = { -- depois da luta, sobre quem escapou
	{ pt = "%s fugiu de fininho. Ainda está correndo.", en = "%s slipped away. Still running." },
	{ pt = "%s mandou um abraço. De longe.", en = "%s sends a hug. From far away." },
	{ pt = "%s disse que ia ganhar de qualquer jeito.", en = "%s says it was winning anyway." },
} :: { T }
H.Star.took = {
	{ pt = "Ainda está morna. Tem cheiro de aniversário.", en = "Still warm. It smells like a birthday." },
	{ pt = "Caiu do céu. Literalmente. Ninguém vai acreditar.", en = "It fell from the sky. Literally. No one will believe you." },
	{ pt = "Fez um pedido? Ela também fez: um bolso. O seu.", en = "Made a wish? So did she: a pocket. Yours." },
	{ pt = "Atravessou o céu inteiro para tropeçar aqui.", en = "It crossed the whole sky just to trip right here." },
	{ pt = "Ela piscou. Você piscou de volta. Combinado.", en = "It winked. You winked back. Deal." },
	{ pt = "Queimou o dedo. Valeu a pena. Queimou de novo.", en = "Burned a finger. Worth it. Burned it again." },
} :: { T }
H.Star.cold = { pt = "Esfriou. Agora é uma pedra com história.", en = "It went cold. Now it's a rock with a story." } :: T
H.Golden.dropped = { pt = "O troco da Dourada.", en = "The runaway's change." } :: T

-- quem pede socorro. help = grito com a criatura na frente · thanks = salvou · again = salvou de novo · alone = ninguém veio (ou você perdeu)
-- home = a primeira coisa que diz quando já mora na vila e foi você quem salvou
H.Siege.Folk = {
	nilo = { give = { gold = 40, seals = 1 },
		help = { pt = "Ela comeu o meu mapa! Para que lado é socorro?", en = "It ate my map! Which way is help?" },
		thanks = { pt = "Você me achou! Ninguém me acha. Nem eu.", en = "You found me! Nobody finds me. Not even me." },
		again = { pt = "De novo eu! De novo você! O mapa continua suspeito.", en = "Me again! You again! I still blame the map." },
		alone = { pt = "Mostrei o mapa de ponta-cabeça. Ela ficou tonta e foi.", en = "I showed it my map upside down. It got dizzy and left." },
		home = { pt = "Olha quem me achou na estrada! Agora eu tenho endereço.", en = "Look who found me on the road! I have an address now." } },
	cida = { give = { mat = "Fire", n = 3, seals = 1 },
		help = { pt = "Ela quer o meu chá! E nem disse por favor!", en = "It wants my tea! It didn't even say please!" },
		thanks = { pt = "Salvou o chá, meu bem! E eu junto, de brinde.", en = "You saved the tea, dear! And me too, as a bonus." },
		again = { pt = "Outra atrás do meu chá! Estou ficando famosa.", en = "Another one after my tea! I'm getting famous." },
		alone = { pt = "Dei com a chaleira nela.", en = "I whacked it with the kettle." },
		home = { pt = "Você salvou o meu chá na estrada. O pote de hoje é seu.", en = "You saved my tea on the road. Today's pot is yours." } },
	rufo = { give = { mat = "Earth", n = 3, seals = 1 },
		help = { pt = "Ela sentou na minha caixa! Eu carrego pedra, não bicho!", en = "It sat on my crate! I haul rocks, not critters!" },
		thanks = { pt = "Ufa! Seguro montanha. Bicho me olhando, não seguro.", en = "Phew! I can hold a mountain. A critter's stare, I can't." },
		again = { pt = "Ela voltou pela caixa! Deve ser uma caixa muito boa.", en = "It came back for the crate! Must be a great crate." },
		alone = { pt = "Pedi para ela segurar uma pedra. Está segurando até agora.", en = "I asked it to hold a rock. It's still holding it." },
		home = { pt = "Guardei as pedras do dia em que você me salvou. São as boas.", en = "I kept the rocks from the day you saved me. The good ones." } },
	aurora = { give = { mat = "Water", n = 3, seals = 1 },
		help = { pt = "Ela está pisando no meu quadro! No CÉU do meu quadro!", en = "It's standing on my painting! On the SKY of it!" },
		thanks = { pt = "Que entrada! Vou pintar isso. Com mais vento no cabelo.", en = "What an entrance! I'll paint it. With more wind in your hair." },
		again = { pt = "Repete a chegada? Da outra vez a luz estava melhor.", en = "Could you arrive again? The light was better last time." },
		alone = { pt = "Pintei uma porta na pedra. Ela tentou entrar.", en = "I painted a door on a rock. It tried to walk in." },
		home = { pt = "O quadro do resgate ficou pronto! A criatura quer uma cópia.", en = "The rescue painting is done! The critter wants a copy." } },
	bento = { give = { gold = 40, seals = 1 },
		help = { pt = "Quarenta anos de guarda, e cercado por ISTO! Não conta!", en = "Forty years on guard, cornered by THIS! Tell no one!" },
		thanks = { pt = "Relatório: um bicho, um susto, um joelho. Bom trabalho.", en = "Report: one critter, one scare, one knee. Good work." },
		again = { pt = "Eu tinha a situação sob controle. Ela também tinha.", en = "I had it under control. So did the critter." },
		alone = { pt = "Meu joelho estalou. Ela achou que era trovão e correu.", en = "My knee cracked. It thought it was thunder and ran." },
		home = { pt = "Anotei no livro da guarda: você me salvou. Letra caprichada.", en = "Wrote it in the guard's log: you saved me. Best handwriting." } },
	lia = { give = { mat = "Wind", n = 3, seals = 1 },
		help = { pt = "Ela mordeu a minha pipa! Solta! SOLTA!", en = "It bit my kite! Let go! LET GO!" },
		thanks = { pt = "Ela correu mais do que eu! Quase. Escreve aí: quase.", en = "It ran faster than me! Almost. Write that down: almost." },
		again = { pt = "Ela gosta mesmo de pipa. Vou ter que fazer duas.", en = "It really loves kites. I'll have to make two." },
		alone = { pt = "Joguei o novelo. Ela foi buscar. Ainda está indo.", en = "I threw the string. It went to fetch. It's still going." },
		home = { pt = "Contei que você me salvou de nove bichos! Era um. Shh.", en = "I told everyone you saved me from nine! It was one. Shh." } },
	otto = { give = { gold = 40, seals = 1 },
		help = { pt = "\"Era uma fera terrível.\" Ela está lendo! Socorro!", en = "\"It was a terrible beast.\" It's reading this! Help!" },
		thanks = { pt = "Eu ia escrever \"e ele correu\". Agora é \"e alguém parou\".", en = "I was writing \"and he ran\". Now it's \"and someone stopped\"." },
		again = { pt = "Capítulo dois! O público pediu a volta da fera.", en = "Chapter two! The readers wanted the beast back." },
		alone = { pt = "Li um capítulo para ela. Dormiu no segundo parágrafo. Doeu.", en = "I read it a chapter. It slept by paragraph two. That hurt." },
		home = { pt = "O capítulo em que você me salva é o mais pedido. Por mim.", en = "The chapter where you save me is the favorite. Mine." } },
	iris = { give = { mat = "Lightning", n = 3, seals = 1 },
		help = { pt = "Não tem carta para você! Já olhei! DUAS VEZES!", en = "There's no mail for you! I checked! TWICE!" },
		thanks = { pt = "Entrega especial: um obrigada. E isto, sem remetente.", en = "Special delivery: one thank-you. And this, no sender." },
		again = { pt = "Ela mudou de endereço só para me cercar de novo.", en = "It moved houses just to corner me again." },
		alone = { pt = "Escrevi uma carta para ela. Ela chorou e foi embora.", en = "I wrote it a letter. It cried and went home." },
		home = { pt = "Você me salvou na estrada. A sua carta fura a fila.", en = "You saved me on the road. Your letter skips the line." } },
} :: { [string]: Folk }
return H
