--!strict
-- A Jornada: o que a pessoa quer em cada momento do jogo. Um capítulo por Chefe, uma chama por capítulo.
-- O Lume é o lampião no meio da vila. Apagou, e o vale começou a esquecer: as casas, os nomes, as vozes.
-- Passo novo é só dados. kind = "contract" (contrato de um morador) | "step" (passo próprio, Configs/Steps) | "boss" | "lume" (levar a chama para casa).
-- As contas (onde a pessoa está, o que falta) ficam em Logic/JourneyRules. Desenho completo: docs/trabalho/graca/DESENHO.md
local J = {}
type T = { pt: string, en: string }
export type Flame = { id: string, boss: string, name: T, colors: { Color3 }, back: T, scene: { T } }
export type Step = { id: string, kind: string, contract: string?, step: string?, boss: string? }
export type Chapter = { id: string, name: T, why: T, steps: { Step } }

J.Pos = Vector3.new(0, 0, -5) -- no meio da praça, atrás da fogueira
J.Square = Vector3.new(0, 0, 14) -- para onde as casas olham
J.Near = 18 -- distância para acender um braço (o botão aparece 3 antes: Controllers/LumeController)

local rgb = Color3.fromRGB
-- na ordem dos Chefes. colors = de fora para dentro, para o fogo em pixel; back = o que voltou; scene = o narrador ao acender
J.Flames = {
	{ id = "martelo", boss = "boss1", name = { pt = "Chama do Martelo", en = "Hammer Flame" }, colors = { rgb(226, 74, 34), rgb(255, 154, 48), rgb(255, 236, 150) },
		back = { pt = "A casa vermelha tem cor de novo. Dona Cida e Seu Bento voltaram.", en = "The red house has its color back. Old Cida and Old Bento are home." },
		scene = {
			{ pt = "A chama pula da sua mão para o Lume. Ela conhecia o caminho.", en = "The flame leaps from your hand to the Lume. It knew the way." },
			{ pt = "Uma casa inteira se lembra de que é vermelha.", en = "A whole house remembers that it is red." },
		} },
	{ id = "nomes", boss = "boss2", name = { pt = "Chama dos Nomes", en = "Flame of Names" }, colors = { rgb(58, 132, 62), rgb(150, 196, 74), rgb(250, 238, 150) },
		back = { pt = "As placas têm todas as letras. Nilo, Íris e Rufo voltaram.", en = "The signs have all their letters. Nilo, Iris and Rufo are home." },
		scene = {
			{ pt = "As letras voltam para as placas, uma por uma, como quem chega atrasado.", en = "The letters return to the signs one by one, like latecomers." },
			{ pt = "Alguém na rua diz o próprio nome em voz alta, só para ouvir.", en = "Somebody in the street says their own name out loud, just to hear it." },
		} },
	{ id = "voz", boss = "boss3", name = { pt = "Chama da Voz", en = "Flame of the Voice" }, colors = { rgb(64, 128, 214), rgb(126, 206, 250), rgb(240, 252, 255) },
		back = { pt = "O Lume está aceso. Todo mundo voltou.", en = "The Lume is lit. Everyone is home." },
		scene = {
			{ pt = "O vento para. A voz que ele procurava sai de você.", en = "The wind stops. The voice it was looking for comes out of you." },
			{ pt = "O Lume acende, e a luz corre pela praça como criança atrasada para o jantar.", en = "The Lume lights up, and the light runs across the square like a child late for dinner." },
		} },
} :: { Flame }

J.Chapters = {
	{ id = "fogo", name = { pt = "O Fogo", en = "The Fire" }, why = { pt = "Sem fogo, a vila esquece as casas", en = "With no fire, the village forgets its houses" }, steps = {
		{ id = "lagoa", kind = "contract", contract = "lagoa" },
		{ id = "fuga", kind = "step", step = "fuga" },
		{ id = "socorro", kind = "step", step = "socorro" },
		{ id = "chefe1", kind = "boss", boss = "boss1" },
		{ id = "chama1", kind = "lume" },
	} },
	{ id = "nomes", name = { pt = "Os Nomes", en = "The Names" }, why = { pt = "Sem nomes, ninguém acha ninguém", en = "With no names, nobody finds anybody" }, steps = {
		{ id = "vento", kind = "contract", contract = "vento" },
		{ id = "ruina", kind = "contract", contract = "ruina" },
		{ id = "mapa", kind = "step", step = "mapa" },
		{ id = "arvore", kind = "step", step = "arvore" },
		{ id = "pedras", kind = "step", step = "pedras" },
		{ id = "chefe2", kind = "boss", boss = "boss2" },
		{ id = "chama2", kind = "lume" },
	} },
	{ id = "voz", name = { pt = "A Voz", en = "The Voice" }, why = { pt = "O pico chama alguém. Falta saber quem", en = "The peak is calling someone. But whom?" }, steps = {
		{ id = "ninho", kind = "step", step = "ninho" },
		{ id = "corrida", kind = "step", step = "corrida" },
		{ id = "vento", kind = "step", step = "vento" },
		{ id = "bau", kind = "step", step = "bau" },
		{ id = "melodia", kind = "step", step = "melodia" },
		{ id = "chefe3", kind = "boss", boss = "boss3" },
		{ id = "chama3", kind = "lume" },
	} },
} :: { Chapter }
J.End = { name = { pt = "O Lume aceso", en = "The Lit Lume" }, why = { pt = "Todo mundo voltou. Inclusive você", en = "Everyone is home. You too" } }

J.Carry = { title = { pt = "Leve a chama para casa", en = "Bring the flame home" }, task = { pt = "Acenda o Lume, na praça da vila", en = "Light the Lume, in the village square" } }
-- a casa cinza que cada chama devolve; name = de quem é, na placa da porta ("?" enquanto ninguém lembra);
-- turn = graus para o lado em que a câmera da cena sai da frente do Lume e do poço
J.Houses = {
	{ flame = 1, pos = Vector3.new(-32, 0, -19), name = { pt = "Cida e Bento", en = "Cida & Bento" }, turn = 0 },
	{ flame = 2, pos = Vector3.new(0, 0, -36), name = { pt = "Nilo, Íris e Rufo", en = "Nilo, Iris & Rufo" }, turn = -28 },
	{ flame = 3, pos = Vector3.new(-14, 0, 56), name = { pt = "Otto, Aurora e Lia", en = "Otto, Aurora & Lia" }, turn = 0 },
}
J.Unknown = "?"
-- quem volta com cada chama e onde fica. Nome, ofício e roupa são os da estrada (Configs/Road); as falas são de quem agora tem casa
J.Folk = {
	cida = { flame = 1, pos = Vector3.new(-21, 0, -9), pitch = 1.1, lines = {
		{ pt = "O chá é por conta da casa. A casa é minha! Eu tenho uma CASA.", en = "Tea's on the house. It's my house! I have a HOUSE." },
		{ pt = "Folha ou brasa? Decide com o nariz.", en = "Leaf or ember? Let your nose decide." },
		{ pt = "Quando estava tudo cinza, nem cheiro ficava. Sente agora.", en = "When it was all gray, not even smells would stay. Smell it now." },
	} },
	bento = { flame = 1, pos = Vector3.new(-29.5, 0, 4.6), pitch = 0.75, lines = {
		{ pt = "Voltei ao posto. O joelho pediu férias. Neguei.", en = "Back at my post. My knee asked for leave. Denied." },
		{ pt = "Parry é igual a porta: se fecha na hora certa.", en = "A Parry is like a door: you shut it at the right time." },
		{ pt = "Vi você passar três vezes. Anotei as três. Força do hábito.", en = "Saw you walk by three times. Logged all three. Old habits." },
		{ pt = "O mural é meu. Os papéis também. A letra feia é da minha mão esquerda.", en = "The board is mine. So are the posters. The bad handwriting is my left hand's." },
	} },
	nilo = { flame = 2, pos = Vector3.new(7, 0, -26), pitch = 1.15, lines = {
		{ pt = "Achei a vila! Só levei cinco dias e você.", en = "I found the village! It only took five days and you." },
		{ pt = "Mapa novo. Desta vez escrevi 'em cima' na parte de cima.", en = "New map. This time I wrote 'up' on the top part." },
		{ pt = "Se eu me perder aqui dentro, não conta para ninguém.", en = "If I get lost in here, don't tell anyone." },
	} },
	iris = { flame = 2, pos = Vector3.new(-5, 0, -25), pitch = 1.25, lines = {
		{ pt = "Agora que todo mundo tem nome, entregar carta ficou fácil.", en = "Now that everyone has a name, delivering mail got easy." },
		{ pt = "A sua carta ainda não chegou. Quem escreve para você escreve devagar.", en = "Your letter isn't here yet. Whoever writes to you writes slowly." },
		{ pt = "Corro melhor com vento contra. É birra.", en = "I run better against the wind. Out of spite." },
	} },
	rufo = { flame = 2, pos = Vector3.new(20, 0, 5), pitch = 0.7, lines = {
		{ pt = "Eu carregava pedra sem saber para onde. Era para cá.", en = "I was hauling rocks without knowing where to. It was here." },
		{ pt = "Precisou levantar alguma coisa, chama. Menos o ânimo da Dona Brasa.", en = "Need something lifted? Call me. Except Dona Brasa's mood." },
		{ pt = "Caixa nova. Pedra velha. Tudo em ordem.", en = "New crate. Old rocks. All in order." },
	} },
	otto = { flame = 3, pos = Vector3.new(-8, 0, 45), pitch = 0.85, lines = {
		{ pt = "Escrevi a sua história. Aumentei um pouco o dragão. Que dragão? Exatamente.", en = "I wrote your story. I made the dragon a bit bigger. What dragon? Exactly." },
		{ pt = "Conta de novo a parte do pico. Devagar.", en = "Tell me the part about the peak again. Slowly." },
		{ pt = "Toda história precisa de um fim. A sua eu deixei aberta.", en = "Every story needs an ending. I left yours open." },
	} },
	aurora = { flame = 3, pos = Vector3.new(-21, 0, 44), pitch = 1.05, lines = {
		{ pt = "Pintei a casa de amarelo. Ela pediu. Casa pede, sim.", en = "I painted the house yellow. It asked me to. Houses do ask." },
		{ pt = "O céu hoje ficou bom. Eu só dei uns retoques.", en = "The sky came out well today. I only touched it up." },
		{ pt = "Não se mexe! Pronto. Pode piscar.", en = "Don't move! Done. You may blink." },
	} },
	lia = { flame = 3, pos = Vector3.new(4, 0, 44), pitch = 1.35, lines = {
		{ pt = "Minha pipa desceu sozinha! Ficou com saudade.", en = "My kite came down on its own! It missed me." },
		{ pt = "O Tito disse que eu corro menos que ele. O Tito mente.", en = "Tito says I'm slower than him. Tito lies." },
		{ pt = "Daqui de cima dá para ver... nada. Eu sou baixinha.", en = "From up here you can see... nothing. I'm short." },
	} },
} :: { [string]: { flame: number, pos: Vector3, pitch: number, lines: { T } } }
J.LettersBack = 2 -- a chama que devolve as letras das placas
return J
