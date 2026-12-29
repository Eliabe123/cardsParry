--!strict
-- Os dez passos próprios da Jornada (docs/trabalho/graca/G4-PASSOS.md): lugares, números, prêmios e textos. Nada de conta aqui.
-- Ordem e capítulo: Configs/Journey (kind = "step"). Contas: Logic/StepRules. Servidor: Plugins/StepService. Lutas: Server/Core/Twists.
-- total = partes que ficam no save (slot.steps[id]). kind = como se faz:
--   torch (chegar perto de cada lugar) · paper (encostar em cada um; alguns fogem) · fight (luta) · tune (repetir a sequência pisando)
--   race (argolas contra o relógio) · ask (três respostas)
-- Mudou um lugar? Rode, na pasta bancada: lune run onde nome,x,z
local S = {}
export type T = { pt: string, en: string }
export type Give = { xp: number?, gold: number?, seals: number? }
export type Foe = { species: string, level: number, top: number?, elite: string?, hp: number?, twist: string?, at: Vector3, touch: number, crowd: { { species: string, at: Vector3 } }?, sub: T }
export type Tune = { center: Vector3, stones: { Vector3 }, rounds: { number }, fixed: { number }? }
export type Option = { label: T, attr: string?, d20: number?, good: T, bad: T?, give: Give? }
export type Def = {
	id: string, chapter: number, kind: string, total: number, level: number, title: T, line: T, why: T, give: Give, gift: boolean?,
	places: { Vector3 }, hops: { [number]: Vector3 }?, near: number, foe: Foe?, tune: Tune?, rings: { Vector3 }?, options: { Option }?, hat: Vector3?,
	vane: number?, note: number?, who: { pos: Vector3, id: string }?, say: { [string]: { T } },
}
local V = Vector3.new
local function t(pt: string, en: string): T return { pt = pt, en = en } end

-- ===== números de todos =====
S.Tick = 0.1 -- segundos entre uma conferida e outra
S.Part = 0.8 -- entre uma parte e a próxima do mesmo passo
S.Rest = 3.5 -- entre o fim de um passo e o começo do próximo: a cena do fim cabe aqui
S.Party = 60 -- passos: quem do grupo está no mesmo passo e até aqui anda junto
S.HapAway = 40 -- nenhum acontecimento começa mais perto do que isto do lugar da vez
S.Spawn, S.Leave = 105, 135 -- a criatura do passo existe com a pessoa por perto
S.Prompt = 11 -- botão de lutar
S.Arm = 8 -- depois de uma luta, corrida ou pergunta, encostar só vale de novo após se afastar isto
S.Run = 45 -- passos por segundo: mais do que isto entre dois pontos não foi andando
S.Wait, S.WaitWalk = 120, 12 -- "tela aberta" segura o passo por até tantos segundos; andar mais do que tantos passos solta antes
S.Full = { gold = 60 } -- as mãos já estão cheias de Lembranças: o prêmio vira ouro
S.Hop = 1.6 -- segundos do voo do papel
-- A criatura do passo também cansa: cada derrota no mesmo passo tira "step" da vida com que ela começa a próxima, até "floor" do valor do passo.
-- Fugir e abandonar não contam; terminar o passo zera (slot.tired, Logic/StepRules). Medido em ferramentas/simula/passos.luau.
-- say = o Pavio avisa, na ordem: 1ª, 2ª e da 3ª derrota em diante
S.Mercy = { step = 0.15, floor = 0.5, say = {
	t("O bicho também cansou. Eu contei.", "The critter's tired too. I counted."),
	t("Ele está fingindo que não cansou. Finge mal.", "It's pretending it's not tired. Badly."),
	t("Mais uma dessas e ele pede água. Eu não levo.", "One more like that and it'll ask for water. Not from me."),
} }
S.TiredMax = math.ceil((1 - S.Mercy.floor) / S.Mercy.step - 1e-6) -- cansou tantas vezes: daí em diante não muda mais
S.Tune = {
	touch = 3.5, -- encostou no meio: começa
	stone = 2.5, leave = 24, -- raio de cada pedra; afastou mais do que leave do meio: a rodada espera
	lead = 0.8, gap = 0.55, slow = 0.8, slowAfter = 2, -- a 1ª nota sai em lead; cada nota dura gap; com slowAfter erros na rodada, slow
	idle = 12, bad = 1.4, next = 1.6, -- sem pisar: mostra de novo; pausa depois do erro; pausa entre rodadas
	quick = 0.12, -- dois passos mais juntos do que isto não são de gente
}
S.Race = { touch = 3.5, go = 9, lead = 1, secs = 20, more = 5, most = 60, ring = 6, leave = 110 }
S.Ask = { touch = 5.5, near = 16, read = 0.4, die = 3.2, hat = 5, leave = 60 }
-- a melodia do jogo: as pedras de melodia, na ordem. Cada catavento devolve a sua (vane 1 a 5)
S.Melody = { 1, 3, 2, 4, 1 }

-- ===== as três regras de luta (Server/Core/Twists) =====
S.Fights = {
	-- turns = rodadas em que o chá voa; weak = quanto sobra da força do próximo ataque; sugar = dano a mais em cada Parry
	cha = { hp = 0.9, turns = { 2, 4, 6 }, posture = 15, weak = 0.6, sugar = 30,
		rule = t("Dona Cida joga chá! Parry leva açúcar.", "Old Cida throws tea! Parries get sugar.") },
	-- fall + enter = os 1,2 s entre uma e outra
	fila = { species = { "cascalho", "raiz", "geodo" }, hps = { 0.45, 0.5, 0.6 }, fall = 0.6, enter = 0.6,
		rule = t("Três seguidas, sem parar. A vida é uma só.", "Three in a row, no break. One health bar.") },
	pressa = { speed = 0.75, hurt = 0.75,
		rule = t("Bate mais depressa e dói menos.", "Hits faster, hurts less.") },
} :: { [string]: any }

-- ===== os passos =====
local list: { Def } = {
	{ id = "fuga", chapter = 1, kind = "torch", total = 5, level = 2, near = 9, give = { xp = 60 },
		title = t("Siga o Pavio", "Follow Wick"), line = t("Tochas acesas %d/%d", "Torches lit %d/%d"), why = t("Ele viu uma luz que conhece", "He saw a light he knows"),
		places = { V(-14.4, 0, -46), V(-32.6, 0, -72), V(-22, 0, -99), V(-32, 0, -124), V(-26, 0, -164) },
		say = {
			start = { t("Ei! Aquela luz ali me CONHECE!", "Hey! That light over there KNOWS me!") },
			touch = {
				t("Acendi! Foi sem querer. Mas acendi!", "I lit it! By accident. But I lit it!"),
				t("Cheiro de ferro. Eu gosto de ferro? Acho que eu gosto.", "Smells like iron. Do I like iron? I think I do."),
				t("Aqui era uma rua. Eu iluminava esta rua.", "This used to be a street. I used to light it."),
				t("Escuta o martelo. Ele nunca parou para almoçar.", "Hear that hammer? It never stopped for lunch."),
				t("É ele. Está com a MINHA chama na mão.", "It's him. That's MY flame in his hand."),
			},
		} },
	{ id = "socorro", chapter = 1, kind = "fight", total = 1, level = 3, near = 0, give = { xp = 120 }, gift = true,
		title = t("Socorro nas ruínas", "Help in the ruins"), line = t("Tem alguém em cima do muro", "Someone is up on the wall"), why = t("Ninguém fica para trás", "Nobody gets left behind"),
		places = { V(-43, 0, -136) }, who = { id = "cida", pos = V(-48, 0, -136) },
		foe = { species = "fagulha", level = 4, twist = "cha", at = V(-43, 0, -136), touch = 3.6, sub = t("Ajude Dona Cida", "Help Old Cida") },
		say = {
			start = { t("Xô! Eu tenho chá quente e NÃO tenho medo!", "Shoo! I have hot tea and NO fear!") },
			tea = { t("Dona Cida joga chá!", "Old Cida throws tea!") },
			sugar = { t("TOMA! Com açúcar!", "TAKE THAT! With sugar!") },
			lost = { t("Eu seguro mais um pouco. Tenho mais água.", "I can hold on a bit longer. I have more water.") },
			done = {
				t("Tremeu a xícara, mas não caiu uma gota.", "The cup shook, but not a drop fell."),
				t("Se eu tivesse casa, te dava um bolo. ...Eu TINHA casa?", "If I had a house, I'd give you cake. ...DID I have a house?"),
			},
		} },
	{ id = "mapa", chapter = 2, kind = "paper", total = 5, level = 6, near = 5, give = { xp = 180 },
		title = t("O mapa rasgado", "The torn map"), line = t("Pedaços %d/%d", "Pieces %d/%d"), why = t("Quem desenha tão mal assim está perdido", "Anyone who draws this badly is lost"),
		places = { V(122, 0, 28), V(143, 0, 40), V(150, 0, -14), V(196, 0, 34), V(187, 0, -8) },
		hops = { [2] = V(133, 0, 47), [4] = V(206, 0, 41), [5] = V(194, 0, 14) },
		say = {
			hop = { -- uma por fuga, na ordem
				t("Ei! Volta aqui, papel!", "Hey! Come back here, paper!"),
				t("De novo? Ele está gostando disso.", "Again? It's enjoying this."),
				t("Papel! Eu queimo você! Desculpa. Falei sem pensar.", "Paper! I'll burn you! Sorry. That slipped out."),
			},
			touch = {
				t("Norte é para lá.", "North is that way."),
				t("Aqui tem uma árvore.", "There is a tree here."),
				t("Aqui tem OUTRA árvore.", "There is ANOTHER tree here."),
				t("NÃO pisar.", "Do NOT step here."),
				t("Se você achou isto, estou em cima da árvore grande. SOCORRO.", "If you found this, I'm up the big tree. HELP."),
			},
		} },
	{ id = "arvore", chapter = 2, kind = "fight", total = 1, level = 7, near = 0, give = { xp = 180 }, gift = true,
		title = t("Em cima da árvore", "Up the tree"), line = t("O Nilo está preso lá em cima", "Nilo is stuck up there"), why = t("Três contra um. O um é você", "Three against one. You're the one"),
		places = { V(172, 0, 15.5) }, who = { id = "nilo", pos = V(172, 0, 0) },
		foe = { species = "cascalho", level = 5, top = 16, twist = "fila", at = V(172, 0, 15.5), touch = 3.2, sub = t("Três seguidas", "Three in a row"),
			crowd = { { species = "raiz", at = V(166.5, 0, 16) }, { species = "geodo", at = V(177.5, 0, 16) } } },
		say = {
			foe = {
				t("Pela esquerda! A SUA esquerda! A outra!", "On the left! YOUR left! The other one!"),
				t("Essa aí é nova. Boa sorte!", "That one's new. Good luck!"),
				t("Eu ajudaria, mas estou ocupado não caindo.", "I'd help, but I'm busy not falling."),
			},
			left = { t("Última!", "Last one!"), t("Faltam 2!", "2 left!") }, -- pelo número que falta
			lost = { t("Eu espero. Não é como se eu fosse a algum lugar.", "I'll wait. It's not like I'm going anywhere.") },
			done = { t("Eu não estava perdido. Estava alto.", "I wasn't lost. I was high up.") },
		} },
	{ id = "pedras", chapter = 2, kind = "tune", total = 3, level = 8, near = 0, give = { xp = 180 },
		title = t("Decore a saída", "Memorize the way out"), line = t("Rodada %d de %d", "Round %d of %d"), why = t("Todo mundo entra na Toca. Quase ninguém lembra como sai", "Everyone gets into the Burrow. Few remember the way out"),
		places = { V(305, 0, 99), V(305, 0, 99), V(305, 0, 99) },
		tune = { center = V(305, 0, 99), stones = { V(300, 0, 94), V(310, 0, 94), V(300, 0, 104), V(310, 0, 104) }, rounds = { 3, 4, 5 } }, -- círculo, triângulo, quadrado, losango
		say = { bad = { t("ffff", "ffff") }, done = { t("As raízes se desenrolam. Vem um vento quente lá de dentro.", "The roots uncurl. A warm wind blows from inside.") } } },
	{ id = "ninho", chapter = 3, kind = "fight", total = 1, level = 10, near = 0, give = { xp = 300 }, vane = 1,
		title = t("Tem gente no catavento", "Someone in the pinwheel"), line = t("Um Volkris fez ninho no eixo", "A Volkris nested on the axle"), why = t("O vento ficou rouco", "The wind lost its voice"),
		places = { V(-100, 0, -214.5) },
		foe = { species = "zunido", level = 8, top = 18, twist = "pressa", at = V(-100, 0, -214.5), touch = 2.4, sub = t("Ele tem pressa", "It's in a hurry") },
		say = {
			start = { t("Ele não é mau. Ele é VIZINHO.", "He's not evil. He's a NEIGHBOR.") },
			lost = { t("Ele voltou para o ninho. Batendo a porta.", "He went back to the nest. Slammed the door.") },
			done = { t("Ele leva o ninho embora, resmungando.", "He carries the nest away, grumbling.") },
		} },
	{ id = "corrida", chapter = 3, kind = "race", total = 1, level = 10, near = 0, give = { xp = 300 }, vane = 2,
		title = t("Corra com o vento", "Race the wind"), line = t("Três argolas antes de o vento parar", "Three rings before the wind stops"), why = t("Ele só fala com quem chega junto", "It only talks to those who keep up"),
		places = { V(-133, 0, -222) }, rings = { V(-120, 0, -214), V(-112, 0, -232), V(-146, 0, -236) },
		say = { late = { t("O vento esperou. Por educação.", "The wind waited. Out of politeness.") }, done = { t("Empate técnico. O vento não vai admitir.", "A technical tie. The wind won't admit it.") } } },
	{ id = "vento", chapter = 3, kind = "ask", total = 1, level = 11, near = 0, give = { xp = 300, gold = 40 }, vane = 3,
		title = t("O vento quer saber", "The wind wants to know"), line = t("Responda ao catavento", "Answer the pinwheel"), why = t("Uma pergunta merece resposta", "A question deserves an answer"),
		places = { V(-166, 0, -240) }, hat = V(-181, 0, -238),
		options = {
			{ label = t("Dizer o meu nome", "Say my name"), attr = "esp", d20 = 11, give = { xp = 300, gold = 120, seals = 1 }, good = t("O vento repete o seu nome. Pronunciou certo!", "The wind repeats your name. It even said it right!"), bad = t("O vento entendeu outra coisa.", "The wind heard something else.") },
			{ label = t("Assobiar de volta", "Whistle back"), attr = "ref", d20 = 11, give = { xp = 300, gold = 120, seals = 1 }, good = t("O vento responde na mesma nota. Exibido.", "The wind answers on the same note. Show-off."), bad = t("Saiu mais cuspe do que assobio.", "More spit than whistle.") },
			{ label = t("Ficar quieto e escutar", "Stay quiet and listen"), good = t("Fazia tempo que ninguém deixava ele terminar.", "Nobody had let it finish in a long time.") },
		},
		say = {
			ask = { t("Quem é você?", "Who are you?") },
			hat = { t("O vento levou o seu chapéu!", "The wind took your hat!"), t("Não tenho chapéu.", "I don't have a hat."), t("Agora não tem mesmo.", "Well, not anymore.") },
			got = { t("Você pegou o chapéu que não existe. O vento está rindo.", "You caught the hat that doesn't exist. The wind is laughing.") },
		} },
	{ id = "bau", chapter = 3, kind = "fight", total = 1, level = 11, near = 0, give = { xp = 300, gold = 150, seals = 2 }, gift = true, vane = 4,
		title = t("O baú no eixo", "The chest in the axle"), line = t("Alguém está sentado em cima", "Someone is sitting on it"), why = t("Tem coisa presa no eixo", "Something is stuck in the axle"),
		places = { V(-200, 0, -242.5) },
		-- hp: já começa cansado da subida. Medido em ferramentas/simula/passos.luau com deck fraco e sem Talento: com 0,47, quem defende 60% vence 73 em 100 de 1ª, e quem defende 35%, 86 em 100 até a 5ª (com 0,5 eram 80)
		foe = { species = "pedraio", level = 8, top = 18, elite = "Swift", hp = 0.47, at = V(-200, 0, -242.5), touch = 2.4, sub = t("Está sentado no baú", "It's sitting on the chest") },
		say = { lost = { t("Sentou de novo. Com mais vontade.", "It sat back down. On purpose.") }, done = { t("Ele não estava guardando. Só gostou do banco.", "It wasn't guarding it. It just liked the seat.") } } },
	{ id = "melodia", chapter = 3, kind = "tune", total = 2, level = 12, near = 0, give = { xp = 300 }, vane = 5,
		title = t("A última nota", "The last note"), line = t("Toque de volta o que ele cantar", "Play back what it sings"), why = t("Faltou só a última nota", "Only the last note was missing"),
		places = { V(-233, 0, -250), V(-233, 0, -250) },
		-- nenhum caminho da melodia passa a menos de 5 do meio de outra pedra: com o dedo no celular, ninguém pisa na errada sem querer
		tune = { center = V(-233, 0, -250), stones = { V(-241, 0, -251), V(-238, 0, -243), V(-228, 0, -243), V(-225, 0, -251) }, rounds = { 3, 5 }, fixed = S.Melody },
		say = { bad = { t("ffff", "ffff") }, done = { t("O pico respondeu.", "The peak answered.") } } },
}
S.Order, S.ById = {} :: { string }, {} :: { [string]: Def }
for _, d in list do
	if d.vane then d.note = S.Melody[d.vane] end
	table.insert(S.Order, d.id)
	S.ById[d.id] = d
end

-- perto demais do lugar de um passo para nascer árvore, pedra solta ou capim?
local spots: { Vector3 } = {}
for _, d in list do
	for _, p in d.places do table.insert(spots, p) end
	for _, p in d.hops or {} do table.insert(spots, p) end
	for _, p in d.rings or {} do table.insert(spots, p) end
	if d.tune then for _, p in d.tune.stones do table.insert(spots, p) end end
	if d.foe then for _, c in d.foe.crowd or {} do table.insert(spots, c.at) end end
	if d.who then table.insert(spots, d.who.pos) end
	if d.hat then table.insert(spots, d.hat) end
end
S.Spots = spots
function S.close(x: number, z: number, r: number): boolean
	for _, p in spots do if (p.X - x) ^ 2 + (p.Z - z) ^ 2 < r * r then return true end end
	return false
end
return S
