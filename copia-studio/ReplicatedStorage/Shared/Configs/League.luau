--!strict
-- A Liga do Vale: nove treinadores com time próprio, o rival Caio em quatro atos, a Campeã Alzira e a Volta de Ouro. Só dados.
-- Quem lê: Logic/LeagueRules (contas), Plugins/LeagueService (luta e prêmio), Core/Twists (duelo), Controllers/LeagueFolk e Lib/TwistActs (telas).
local L = {}
export type T = { pt: string, en: string }
local function t(pt: string, en: string): T return { pt = pt, en = en } end
local function app(outfit: number, hair: number, hairColor: number, skin: number, prop: string): any
	return { body = 1, hair = hair, outfit = outfit, skin = skin, hairColor = hairColor, prop = prop }
end

-- manias: a mesma forma das regras de Logic/DailyRules (a luta só lê os campos), com ids próprios
L.Manias = {
	mare = { id = "liga_mare", name = t("Maré", "Tide"), desc = t("Reações batem mais forte, golpe sem elemento bate menos.", "Reactions hit harder, plain hits hit softer."), reaction = 1.3, plain = 0.85 },
	casca = { id = "liga_casca", name = t("Casca", "Shell"), desc = t("Todo bicho dele entra com escudo.", "Every one of their critters walks in shielded."), shield = 0.15 },
	compasso = { id = "liga_compasso", name = t("Compasso", "Beat"), desc = t("Um golpe a mais em cada combo.", "One extra hit in every combo."), extraHits = 1 },
	furia = { id = "liga_furia", name = t("Fúria", "Fury"), desc = t("Os golpes dos dois lados doem mais.", "Hits on both sides hurt more."), enemyHit = 1.2, playerHit = 1.2 },
	semfrasco = { id = "liga_semfrasco", name = t("Sem Frasco", "No Flask"), desc = t("Ninguém bebe. Os golpes doem menos.", "Nobody drinks. Hits hurt a bit less."), noFlask = true, enemyHit = 0.8 },
	reflexo = { id = "liga_reflexo", name = t("Reflexo", "Reflex"), desc = t("Golpe básico não dá AP. Parry dá mais.", "Basic hits give no AP. Parries give more."), basicAP = 0, parryAP = 1 },
	casca2 = { id = "liga_casca2", name = t("Casca Grossa", "Thick Shell"), desc = t("Escudo maior neste bicho.", "A thicker shield on this one."), shield = 0.2 },
} :: { [string]: any }

-- ===== Brasões: três treinadores cada. flames = chamas do Lume que abrem; min/max = nível do time =====
L.BadgeOrder = { "brasa", "nome", "voz" }
L.Badges = {
	brasa = { name = t("Brasão da Brasa", "Ember Badge"), flames = 0, min = 3, max = 8, color = Color3.fromRGB(240, 120, 60), prize = { gold = 120, seals = 2, xp = 150, materials = 6 } },
	nome = { name = t("Brasão do Nome", "Name Badge"), flames = 1, min = 7, max = 13, color = Color3.fromRGB(110, 190, 90), prize = { gold = 200, seals = 3, xp = 320, materials = 10 } },
	voz = { name = t("Brasão da Voz", "Voice Badge"), flames = 2, min = 11, max = 18, color = Color3.fromRGB(110, 180, 250), prize = { gold = 320, seals = 4, xp = 480, materials = 15 } },
} :: { [string]: any }

-- ===== Os nove. team = espécies, na ordem em que entram; hps = vida de cada um (fração de uma criatura do nível); gold = a que entra a mais na Volta de Ouro =====
L.Order = { "pipo", "nanda", "gervasio", "rosa", "fuligem", "marisol", "quase", "zulmira", "toupeira" }
L.Rivals = {
	pipo = { badge = "brasa", name = t("Pipo da Panela", "Pot-Head Pip"), trade = t("Cavaleiro de cozinha", "Kitchen knight"), app = app(4, 1, 2, 2, "hat"), pos = Vector3.new(20, 0, 48),
		team = { "gotinha", "brasinha" }, gold = "cascalho", hps = 0.6,
		intro = t("Minha panela é capacete. Não ria.", "My pot is a helmet. Don't laugh."), next = t("Panela reserva!", "Backup pot!"), parry = t("Aparou?! Isso vale?", "You parried?! Is that allowed?"),
		lose = t("Amassou! A panela e o orgulho.", "Dented! My pot and my pride."), win = t("O capacete funciona!", "The helmet works!") },
	nanda = { badge = "brasa", name = t("Nanda Pé-de-Pato", "Flipper Nan"), trade = t("Nadadora de poça", "Puddle swimmer"), app = app(1, 2, 3, 1, "band"), pos = Vector3.new(-46, 0, 70),
		team = { "gotinha", "maresia" }, gold = "bolha", hps = 0.6, mania = "mare",
		intro = t("Só entro na água de pato. Na briga também.", "I only swim in flippers. I fight in them too."), next = t("Mergulho!", "Cannonball!"), parry = t("Ei! Sem espirrar.", "Hey! No splashing."),
		lose = t("Tropecei no próprio pé. Nos dois.", "Tripped on my own foot. Both of them."), win = t("Quá.", "Quack.") },
	gervasio = { badge = "brasa", name = t("Gervásio Jardineiro", "Gardener Gus"), trade = t("Dono de um canteiro", "Owner of one flowerbed"), app = app(3, 1, 4, 3, "apron"), pos = Vector3.new(36, 0, 96),
		team = { "raiz", "cascalho" }, gold = "pluma", hps = 0.6, mania = "casca",
		intro = t("Pisou no canteiro. Agora é pessoal.", "You stepped on my flowerbed. Now it's personal."), next = t("Essa eu podei hoje.", "Pruned this one today."), parry = t("Cuidado com as mudas!", "Mind the seedlings!"),
		lose = t("Vou replantar a minha dignidade.", "I'll have to replant my dignity."), win = t("Adubo para o seu aprendizado.", "Compost for your learning.") },
	rosa = { badge = "nome", name = t("Rosa Para-Raio", "Lightning-Rod Rosie"), trade = t("Fala sem respirar", "Talks without breathing"), app = app(5, 3, 6, 2, "band"), pos = Vector3.new(92, 0, 28),
		team = { "zunido", "pilha", "chispa" }, gold = "pedraio", hps = 0.55, mania = "compasso",
		intro = t("Falo rápido, bato mais rápido.", "I talk fast. I hit faster."), next = t("Próximo próximo próximo!", "Next next next!"), parry = t("Devagar você é rápido!", "You're fast for someone slow!"),
		lose = t("Caramba. Devagar até que funciona.", "Huh. Slow actually works."), win = t("Piscou, perdeu!", "Blink and you lose!") },
	fuligem = { badge = "nome", name = t("Mestre Fuligem", "Master Soot"), trade = t("Limpador de chaminés", "Chimney sweep"), app = app(5, 1, 1, 4, "hood"), pos = Vector3.new(-18, 0, -78),
		team = { "fagulha", "forjao", "brasinha" }, gold = "lume", hps = 0.55, mania = "furia",
		intro = t("Trinta anos de fuligem. Sai da frente do meu espirro.", "Thirty years of soot. Mind my sneeze."), next = t("Essa saiu da chaminé agora.", "This one's fresh off the chimney."), parry = t("Limpinho, esse Parry.", "That was a clean Parry."),
		lose = t("Limpou o chão comigo. Profissional.", "You swept the floor with me. Professional."), win = t("Atchim. Acabou.", "Achoo. Done.") },
	marisol = { badge = "nome", name = t("Capitã Marisol", "Captain Marisol"), trade = t("Capitã sem barco", "Captain with no ship"), app = app(2, 2, 2, 3, "hat"), pos = Vector3.new(-78, 0, 24),
		team = { "anzol", "bolha", "maresia" }, gold = "gotinha", hps = 0.55, mania = "semfrasco",
		intro = t("Meu barco afundou numa poça. Não pergunte.", "My ship sank in a puddle. Don't ask."), next = t("Segundo convés!", "Second deck!"), parry = t("Isso foi um Parry ou uma onda?", "Was that a Parry or a wave?"),
		lose = t("Abandonar navio! Qual navio?", "Abandon ship! What ship?"), win = t("Andou na minha prancha.", "You walked my plank.") },
	quase = { badge = "voz", name = t("Doutor Quase", "Doctor Almost"), trade = t("Inventor", "Inventor"), app = app(1, 3, 5, 1, "apron"), pos = Vector3.new(118, 0, 6),
		team = { "pilha", "pedraio", "zunido", "chispa" }, gold = "cascalho", hps = 0.5, mania = "reflexo",
		intro = t("Minha máquina de vencer quase funciona.", "My winning machine almost works."), next = t("Versão dois ponto quase!", "Version two point almost!"), parry = t("Isso não estava no projeto.", "That wasn't in the blueprints."),
		lose = t("Quase! Como sempre.", "Almost! As usual."), win = t("Funcionou?! Alguém anote!", "It worked?! Somebody write that down!") },
	zulmira = { badge = "voz", name = t("Vó Zulmira das Pipas", "Granny Zuzu of the Kites"), trade = t("Onze netos, doze pipas", "Eleven grandkids, twelve kites"), app = app(2, 2, 5, 2, "none"), pos = Vector3.new(-100, 0, -196),
		team = { "pluma", "rajada", "redemunho", "pluma" }, gold = "ventania", hps = 0.5, mania = "compasso",
		intro = t("Criei onze netos. Você eu crio em quatro golpes.", "I raised eleven grandkids. I'll raise you in four hits."), next = t("Essa é a caçula.", "This one's the youngest."), parry = t("Olha os modos!", "Mind your manners!"),
		lose = t("Leva um agasalho. Você mereceu.", "Take a sweater. You earned it."), win = t("Volta quando almoçar.", "Come back after lunch.") },
	toupeira = { badge = "voz", name = t("Toupeira Bastião", "Bastion the Mole"), trade = t("Minerador", "Miner"), app = app(4, 1, 1, 4, "beard"), pos = Vector3.new(214, 0, 32),
		team = { "cascalho", "raiz", "geodo", "tocaia" }, gold = "forjao", hps = 0.5, mania = "casca",
		intro = t("Cavo desde antes do chão.", "I've been digging since before there was ground."), next = t("Mais fundo!", "Deeper!"), parry = t("Bateu em pedra, hein.", "Hit bedrock, did you."),
		lose = t("Bateu no fundo do meu fundo.", "You hit the bottom of my bottom."), win = t("Enterrado. Com carinho.", "Buried. Affectionately.") },
} :: { [string]: any }

-- ===== Caio Fósforo: o rival que vai sendo esquecido. Um ato por chama; aparece depois da 1ª captura =====
L.Caio = {
	name = t("Caio Fósforo", "Matchstick Kai"), trade = t("Seu rival (ele avisou)", "Your rival (so he says)"), app = app(2, 3, 2, 2, "none"), pos = Vector3.new(14, 0, 68),
	acts = {
		{ flames = 0, min = 3, max = 6, team = { "brasinha" }, gold = 150, seals = 1, xp = 80,
			intro = t("Eu vi primeiro! Vi o quê? Tudo!", "I saw it first! Saw what? Everything!"), next = t("Calma, só tenho essa.", "Hold on, I only have the one."), parry = t("Ei, isso eu ia aprender!", "Hey, I was going to learn that!"),
			lose = t("Valendo era a próxima.", "The next one's the real one."), win = t("Eu disse! Eu vi primeiro!", "Told you! I saw it first!") },
		{ flames = 1, min = 6, max = 10, team = { "brasinha", "pluma", "zunido" }, gold = 250, seals = 2, xp = 200, hps = 0.55,
			intro = t("Treinei. Muito. Quase uma tarde inteira.", "I trained. A lot. Almost a whole afternoon."), next = t("Essa eu treinei no almoço.", "Trained this one over lunch."), parry = t("Você também treinou? Trapaça.", "You trained too? Cheating."),
			lose = t("Você não zomba? Estranho. Obrigado.", "You're not mocking me? Weird. Thanks."), win = t("Uma tarde inteira valeu!", "A whole afternoon well spent!") },
		{ flames = 2, min = 10, max = 15, team = { "brasinha", "redemunho", "chispa", "forjao" }, gold = 400, seals = 3, xp = 380, hps = 0.5, names = { t("Ca...", "Ka..."), t("Caio.", "Kai."), t("CAIO!", "KAI!") }, title = "liga_lembrou",
			intro = t("Ei... como é mesmo o meu nome?", "Hey... what's my name again?"), next = t("Ca...", "Ka..."), parry = t("Isso... isso eu lembro.", "That... that I remember."),
			lose = t("Você não deixou eu sumir.", "You didn't let me fade."), win = t("Quem ganhou? Eu? Quem é eu?", "Who won? Me? Who's me?") },
		{ flames = 3, min = 14, max = 20, team = { "brasinha", "ventania", "geodo", "lume", "bolha" }, gold = 600, seals = 4, xp = 600, hps = 0.45,
			intro = t("Sem desculpa hoje. Só você e eu.", "No excuses today. Just you and me."), next = t("Essa é por aquela vez.", "This one's for that time."), parry = t("Boa. Boa mesmo.", "Good one. Really good."),
			lose = t("Amigo. Pode zombar.", "Friend. Go ahead, mock me."), win = t("Sem zombar. Prometo. Quase.", "No mocking. I promise. Almost.") },
	},
}

-- ===== A Campeã: três chamas e os três brasões. A mania muda a cada bicho =====
L.Champion = {
	name = t("Alzira, a que Não Esquece", "Alzira, Who Never Forgets"), trade = t("Campeã do Vale", "Champion of the Valley"), app = app(5, 2, 5, 3, "hood"), pos = Vector3.new(30, 0, -66),
	min = 16, max = 20, team = { "rajada", "geodo", "lume", "tocaia", "ventania" }, gold = "forjao", hps = 0.75, manias = { "", "casca2", "reflexo", "compasso", "furia" }, title = "liga_campeao", frame = "liga_moldura",
	prize = { gold = 800, seals = 8, xp = 900, materials = 30 },
	intro = t("Lembro de cada um que caiu aqui. Vou lembrar de você de pé ou no chão?", "I remember everyone who fell here. Will I remember you standing or down?"), next = t("Cada um teve um nome.", "Each one had a name."), parry = t("Esse Parry eu vou guardar.", "I'm keeping that Parry."),
	lose = t("Então é assim que se chama um fim.", "So that's what an ending is called."), win = t("Vou lembrar de você. De pé, da próxima.", "I'll remember you. Standing, next time."),
}

-- ===== Volta de Ouro: depois da Campeã. Um bicho a mais, 2 níveis acima, mania e um golpe a mais =====
L.Golden = { levels = 2, cap = 20, prize = { gold = 250, seals = 3, xp = 0, materials = 8 }, title = "liga_ouro", frame = "liga_ouro_moldura",
	intro = t("Treinei por sua causa.", "I trained because of you."), badge = t("Volta de Ouro", "Golden Lap"), extra = t("Um golpe a mais em cada combo.", "One extra hit in every combo.") }

-- ===== Cada luta (id da regra em Core/Twists). rule = o que a plaquinha diz =====
export type Fight = { npc: string, rule: T, intro: T, next: T, parry: T, lose: T, win: T, names: { T }? }
L.Fights = {} :: { [string]: Fight }
local free = t("Sem Selo: vença o time todo.", "No Seals: beat the whole team.")
for id, r in L.Rivals do L.Fights[id] = { npc = id, rule = if r.mania then L.Manias[r.mania].desc else free, intro = r.intro, next = r.next, parry = r.parry, lose = r.lose, win = r.win } end
for i, a in L.Caio.acts do L.Fights["caio" .. i] = { npc = "caio", rule = free, intro = a.intro, next = a.next, parry = a.parry, lose = a.lose, win = a.win, names = a.names } end
do
	local c = L.Champion
	L.Fights.alzira = { npc = "alzira", rule = t("A mania muda a cada bicho dela.", "Her quirk changes with every critter."), intro = c.intro, next = c.next, parry = c.parry, lose = c.lose, win = c.win }
end
function L.person(npc: string): any return if npc == "caio" then L.Caio elseif npc == "alzira" then L.Champion else L.Rivals[npc] end
L.Npcs = { "caio", "pipo", "nanda", "gervasio", "rosa", "fuligem", "marisol", "quase", "zulmira", "toupeira", "alzira" }

-- ===== Lugar e números =====
L.Reach = 10 -- passos: botão
L.Far = 22 -- o servidor aceita "Lutar" até aqui
L.Draw = 120 -- o boneco só existe com a pessoa a esta distância
L.Retry = 180 -- segundos em que "De novo" vale sem voltar andando

-- ===== Textos das telas =====
L.Text = {
	title = t("LIGA DO VALE", "VALLEY LEAGUE"), verb = t("Desafiar", "Challenge"), fight = t("Lutar", "Fight"), rematch = t("Revanche", "Rematch"), golden = t("Volta de Ouro", "Golden Lap"), close = t("Agora não", "Not now"),
	level = t("Time nível %d", "Team level %d"), team = t("Time dele", "Their team"), prize = t("1ª vitória: %d ouro · %d Selos · %d XP", "1st win: %d gold · %d Seals · %d XP"),
	common = t("Já venceu. Revanche com prêmio de luta comum.", "Already beaten. Rematch pays like a regular fight."),
	lockedFlame = t("Acenda a chama %d do Lume", "Light Lume flame %d"), lockedBadges = t("Traga os três brasões e as três chamas", "Bring all three badges and all three flames"),
	lockedCaio = t("Ele está treinando. Volte com a próxima chama.", "He's training. Come back with the next flame."), lockedCatch = t("Capture sua primeira criatura", "Catch your first critter"),
	lockedTutorial = t("Termine a aula primeiro", "Finish the lesson first"),
	gotBadge = t("BRASÃO CONQUISTADO: %s", "BADGE EARNED: %s"), newTitle = t("TÍTULO NOVO: %s", "NEW TITLE: %s"), newFrame = t("MOLDURA NOVA: %s", "NEW FRAME: %s"),
	won = t("+%d ouro · +%d Selos · +%d materiais", "+%d gold · +%d Seals · +%d materials"),
	no = {
		battle = t("Uma luta de cada vez.", "One fight at a time."), far = t("Chegue mais perto.", "Get closer."), locked = t("Ainda não.", "Not yet."), fail = t("Agora não deu. Tente de novo.", "That didn't work. Try again."),
	} :: { [string]: T },
}
return L
