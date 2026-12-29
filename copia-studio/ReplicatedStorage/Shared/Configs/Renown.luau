--!strict
-- Patentes: "De Ninguém a Inesquecível". Os 8 nomes, o que dá Renome, as Provas de cada nome e os Recados do Mural. Só dados e textos.
-- As contas ficam em Logic/RenownRules e Logic/NoteRules; quem paga é Plugins/RenownService; as telas são Lib/PathScreen e Controllers/RenownController.
local R = {}
export type T = { pt: string, en: string }
local function t(pt: string, en: string): T return { pt = pt, en = en } end

-- ===== a escada =====
export type Rank = { need: number, name: T, say: T, give: T, gold: number?, seals: number?, title: string?, frame: string?, relic: boolean?, card: boolean? }
-- need = Renome que abre o degrau. Da 3ª em diante o nome se ganha numa Prova (R.Trials). Nenhum nome tem gênero.
R.Ranks = {
	{ need = 0, name = t("Ninguém", "Nobody"), say = t("O vale ainda não sabe quem você é.", "The valley doesn't know you yet."), give = t("Nada. Ainda.", "Nothing. Yet.") },
	{ need = 40, name = t("Um Rosto", "A Face"), say = t("Já olham duas vezes quando você passa.", "People look twice now."),
		give = t("60 de ouro, 2 Selos e os Recados do Mural", "60 gold, 2 Seals and the Board Notes"), gold = 60, seals = 2 },
	{ need = 120, name = t("Um Nome", "A Name"), say = t("Seu Bento escreveu seu nome. Quase certo.", "Old Bento wrote your name down. Almost right."),
		give = t("100 de ouro, 3 Selos, título e o seu cartaz no mural", "100 gold, 3 Seals, a title and your own poster"), gold = 100, seals = 3, title = "r_nome" },
	{ need = 250, name = t("Assunto da Praça", "Talk of the Square"), say = t("Falam de você na praça. Falam bem. Quase todos.", "The square talks about you. Kindly. Mostly."),
		give = t("150 de ouro, estandarte no mural e o Recado da Semana", "150 gold, a banner on the board and the Weekly Note"), gold = 150 },
	{ need = 420, name = t("Causo de Fogueira", "Campfire Tale"), say = t("Já contam a sua história. Aumentada.", "They're telling your story. Exaggerated."),
		give = t("Uma relíquia que falta (ou 300 de ouro)", "A relic you are missing (or 300 gold)"), relic = true },
	{ need = 650, name = t("Cantiga", "A Song"), say = t("Fizeram música. Rima mal. É sua.", "They wrote a song. Bad rhymes. It's yours."),
		give = t("Moldura Cantiga e 4 Selos", "The Song frame and 4 Seals"), seals = 4, frame = "r_cantiga" },
	{ need = 950, name = t("Lenda do Vale", "Valley Legend"), say = t("Criança brinca de ser você.", "Kids play at being you."),
		give = t("200 de ouro e 6 Selos", "200 gold and 6 Seals"), gold = 200, seals = 6 },
	{ need = 1300, name = t("Inesquecível", "Unforgettable"), say = t("Ninguém esquece. Nem o poço.", "No one forgets. Not even the well."),
		give = t("Estátua na vila, título e uma carta brilhante", "A statue in the village, a title and a shiny card"), title = "r_inesquecivel", card = true },
} :: { Rank }
R.RelicGold = 300 -- quem já tem todas as relíquias
-- as duas marcas curtas entre um nome e outro: em que parte do caminho (a 1ª em 30% faz a aula já render um degrau)
R.MarkAt = { 0.3, 0.65 }
R.Mark = { gold = 30, seals = 1 }

-- ===== o que dá Renome (só coisa feita uma vez; o save já guarda tudo) =====
-- per = Renome por unidade; cap = máximo de unidades
export type Source = { id: string, per: number, cap: number, name: T }
R.Sources = {
	{ id = "boss", per = 50, cap = 3, name = t("Chefes vencidos", "Bosses beaten") },
	{ id = "flame", per = 30, cap = 3, name = t("Chamas acesas", "Flames lit") },
	{ id = "step", per = 15, cap = 10, name = t("Passos da Jornada", "Journey steps") },
	{ id = "contract", per = 20, cap = 3, name = t("Contratos", "Contracts") },
	{ id = "species", per = 12, cap = 19, name = t("Espécies novas", "New species") },
	{ id = "find", per = 5, cap = 24, name = t("Achados", "Finds") },
	{ id = "wanted", per = 25, cap = 8, name = t("Procurados", "Wanted") },
	{ id = "friend", per = 15, cap = 9, name = t("Amizades", "Friendships") },
	{ id = "well", per = 5, cap = 30, name = t("Fundo do Poço", "Well depth") },
	-- as atividades das outras frentes: contam sozinhas quando o save tiver o campo
	{ id = "rival", per = 30, cap = 8, name = t("Rivais vencidos", "Rivals beaten") },
	{ id = "champion", per = 60, cap = 1, name = t("A Campeã", "The Champion") },
	{ id = "trial", per = 10, cap = 15, name = t("Estrelas de Desafio", "Challenge stars") },
	{ id = "work", per = 20, cap = 15, name = t("Obras da vila", "Village works") },
} :: { Source }

-- ===== Provas de Patente: cada nome se ganha lutando, no seu nível, sem ajuda =====
-- twist = regra de Core/Twists (num = os números dela); rule = regra de Logic/DailyRules; bossId = lembrança de um Chefe
export type Trial = { name: T, line: T, rule: string?, twist: string?, num: any?, species: string?, bossId: string?, hpMul: number?, show: string, tag: T }
R.Trials = {
	[3] = { name = t("Prova do Nome", "Trial of the Name"), line = t("Diga seu nome antes que ele termine de zumbir.", "Say your name before it stops buzzing."),
		species = "zunido", show = "zunido", twist = "pressa", hpMul = 2.0, tag = t("Tudo depressa", "Everything fast"),
		num = { speed = 0.75, hurt = 0.75, rule = t("Bate mais depressa e dói menos.", "Hits faster, hurts less.") } },
	[4] = { name = t("Prova da Praça", "Trial of the Square"), line = t("A praça quer ver você aguentar três.", "The square wants to see you last three."),
		species = "cascalho", show = "raiz", twist = "fila", tag = t("Três seguidas, uma vida", "Three in a row, one life"),
		num = { species = { "cascalho", "raiz", "geodo" }, hps = { 0.58, 0.65, 0.78 }, fall = 0.6, enter = 0.6, rule = t("Três seguidas, sem parar. A vida é uma só.", "Three in a row, no break. One health bar.") } },
	[5] = { name = t("Prova do Causo", "Trial of the Tale"), line = t("No causo ele bate mais vezes.", "In the story, he hits more times."),
		bossId = "boss1", show = "forjao", rule = "compasso", tag = t("Um golpe a mais", "One extra hit") },
	[6] = { name = t("Prova da Cantiga", "Trial of the Song"), line = t("Toda cantiga tem eco.", "Every song has an echo."),
		species = "gotinha", show = "gotinha", twist = "gemeas", hpMul = 1.6, tag = t("Duas, e uma levanta a outra", "Two, and each lifts the other"),
		num = { hp = 0.7, hit = 1, rise = 2, back = 0.5, rule = t("São duas: trocam a cada rodada e uma levanta a outra.", "There are two: they swap every turn and lift each other.") } },
	[7] = { name = t("Prova da Lenda", "Trial of the Legend"), line = t("Lenda não ataca à toa. Lenda espera.", "Legends don't swing for nothing. Legends wait."),
		bossId = "boss2", show = "tocaia", rule = "reflexo", tag = t("Só o Parry dá AP", "Only Parry gives AP") },
	[8] = { name = t("Prova do Inesquecível", "Trial of the Unforgettable"), line = t("O vento quer saber se vai lembrar de você.", "The wind wants to know if it will remember you."),
		bossId = "boss3", show = "ventania", rule = "furia", tag = t("Os dois lados +25%", "Both sides +25%") },
} :: { [number]: Trial }
R.TrialRetry = 180 -- segundos em que "de novo" vale sem voltar ao fogo
R.TrialTired = 2 -- derrotas seguidas: o painel volta à história (a Prova continua no Meu Caminho)

-- ===== Recados do Mural =====
-- kind = o que a luta precisa ter (Logic/NoteRules). n = quantas vezes. Só entra no sorteio o que a pessoa já consegue fazer.
export type Note = { id: string, kind: string, n: number, text: T, el: string?, class: string?, min: number?, tier: number? }
local function n(id: string, kind: string, count: number, pt: string, en: string, more: any?): Note
	local q: any = { id = id, kind = kind, n = count, text = t(pt, en) }
	if more then for k, v in more do q[k] = v end end
	return q
end
R.Daily = {
	n("d_water", "winFront", 2, "Molhe alguém: vença 2 lutas com Água na frente.", "Splash someone: win 2 fights leading with Water.", { el = "Water" }),
	n("d_fire", "winFront", 2, "Esquente o clima: vença 2 lutas com Fogo na frente.", "Warm things up: win 2 fights leading with Fire.", { el = "Fire" }),
	n("d_bolt", "winFront", 2, "Dê um susto: vença 2 lutas com Raio na frente.", "Give a jolt: win 2 fights leading with Lightning.", { el = "Lightning" }),
	n("d_wind", "winFront", 2, "Vente por aí: vença 2 lutas com Vento na frente.", "Blow through: win 2 fights leading with Wind.", { el = "Wind" }),
	n("d_earth", "winFront", 2, "Pé no chão: vença 2 lutas com Terra na frente.", "Feet on the ground: win 2 fights leading with Earth.", { el = "Earth" }),
	n("d_catch", "capture", 1, "Capture 1 criatura. O Seu Bento quer desenhar.", "Catch 1 creature. Old Bento wants to draw it."),
	n("d_parry", "parries", 8, "Acerte 8 Parries. Com vontade.", "Land 8 Parries. Mean them."),
	n("d_elite", "elite", 1, "Vença 1 Elite. A de aura metida.", "Beat 1 Elite. The one with the fancy aura."),
	n("d_style", "style", 2, "Vença 2 lutas com Estilo A ou mais.", "Win 2 fights with Style A or better.", { min = 4 }),
	n("d_night", "night", 2, "Vença 2 lutas de noite. Leve luz.", "Win 2 fights at night. Bring a light."),
	n("d_react", "reactions", 3, "Faça 3 Reações. Misture as coisas.", "Trigger 3 Reactions. Mix things up."),
	n("d_break", "breaks", 3, "Quebre a Postura 3 vezes.", "Break Posture 3 times."),
	n("d_dry", "noflask", 2, "Vença 2 lutas sem tocar no Frasco.", "Win 2 fights without touching the Flask."),
	n("d_well", "well", 1, "Desça até o andar 3 do poço. E volte.", "Reach floor 3 of the well. And come back.", { min = 3 }),
} :: { Note }
R.Weekly = {
	n("w_elite", "elite", 5, "A semana das auras: vença 5 Elites.", "Aura week: beat 5 Elites."),
	n("w_catch", "capture", 6, "Álbum gordo: capture 6 criaturas.", "Fat album: catch 6 creatures."),
	n("w_parry", "parries", 60, "Mão de ferro: acerte 60 Parries.", "Iron hand: land 60 Parries."),
	n("w_style", "style", 3, "Vença 3 lutas com Estilo S. Exiba-se.", "Win 3 fights with Style S. Show off.", { min = 5 }),
	n("w_memory", "memory", 2, "Vença a Memória do Dia 2 vezes.", "Win the Daily Memory twice."),
	n("w_three", "three", 20, "Vença 20 lutas com 3 elementos diferentes na frente.", "Win 20 fights leading with 3 different elements."),
} :: { Note }
-- os serviços: sempre há três abertos (um fácil, um médio, um difícil). Cumpriu, chega outro na hora. Trocar é de graça.
R.Jobs = {
	n("j_vwater", "winFoe", 4, "Vença 4 criaturas de Água.", "Beat 4 Water creatures.", { el = "Water", tier = 1 }),
	n("j_vfire", "winFoe", 4, "Vença 4 criaturas de Fogo.", "Beat 4 Fire creatures.", { el = "Fire", tier = 1 }),
	n("j_vbolt", "winFoe", 4, "Vença 4 criaturas de Raio.", "Beat 4 Lightning creatures.", { el = "Lightning", tier = 1 }),
	n("j_vwind", "winFoe", 4, "Vença 4 criaturas de Vento.", "Beat 4 Wind creatures.", { el = "Wind", tier = 1 }),
	n("j_vearth", "winFoe", 4, "Vença 4 criaturas de Terra.", "Beat 4 Earth creatures.", { el = "Earth", tier = 1 }),
	n("j_parry", "parries", 12, "Dê 12 Parries. Sem pressa.", "Land 12 Parries. No rush.", { tier = 1 }),
	n("j_dodge", "perfects", 6, "Faça 6 Esquivas perfeitas.", "Land 6 perfect Dodges.", { tier = 1 }),
	n("j_break", "breaks", 3, "Quebre a Postura 3 vezes.", "Break Posture 3 times.", { tier = 1 }),
	n("j_night", "night", 3, "Vença 3 lutas de noite.", "Win 3 fights at night.", { tier = 1 }),
	n("j_catch", "capture", 2, "Capture 2 criaturas.", "Catch 2 creatures.", { tier = 1 }),
	n("j_tank", "winClass", 3, "Vença 3 com um Tanque na frente.", "Win 3 with a Tank in front.", { class = "Tank", tier = 1 }),
	n("j_duel", "winClass", 3, "Vença 3 com um Duelista na frente.", "Win 3 with a Duelist in front.", { class = "Duelist", tier = 1 }),
	n("j_mage", "winClass", 3, "Vença 3 com um Mago na frente.", "Win 3 with a Mage in front.", { class = "Mage", tier = 1 }),
	n("j_supp", "winClass", 3, "Vença 3 com um Suporte na frente.", "Win 3 with a Support in front.", { class = "Support", tier = 1 }),
	n("j_trap", "winClass", 3, "Vença 3 com um Armadilheiro na frente.", "Win 3 with a Trapper in front.", { class = "Trapper", tier = 1 }),
	n("j_dry", "noflask", 3, "Vença 3 sem usar o Frasco.", "Win 3 without the Flask.", { tier = 2 }),
	n("j_elite", "elite", 1, "Vença uma Elite.", "Beat an Elite.", { tier = 2 }),
	n("j_react", "reactions", 5, "Faça 5 Reações.", "Trigger 5 Reactions.", { tier = 2 }),
	n("j_clean", "nofall", 3, "Vença 3 sem nenhuma carta cair.", "3 wins with no fallen card.", { tier = 2 }),
	n("j_fast", "fast", 2, "Vença 2 lutas em até 4 rodadas.", "Win 2 fights in 4 rounds or less.", { min = 4, tier = 2 }),
	n("j_od", "overdrive", 3, "Use o Overdrive 3 vezes.", "Use Overdrive 3 times.", { tier = 2 }),
	n("j_duelo", "duel", 1, "Vença um rival da Liga.", "Beat a League rival.", { tier = 2 }),
	n("j_hitless", "hitless", 1, "Vença uma luta sem levar golpe.", "Win a fight without being hit.", { tier = 3 }),
	n("j_oneparry", "oneparry", 1, "Dê 8 Parries numa luta só.", "8 Parries in a single fight.", { min = 8, tier = 3 }),
	n("j_common", "common", 2, "Vença 2 só com cartas Comuns.", "Win 2 with Common cards only.", { tier = 3 }),
	n("j_bossdry", "bossdry", 1, "Vença um Chefe sem usar o Frasco.", "Beat a Boss without the Flask.", { tier = 3 }),
	n("j_deep", "well", 1, "Chegue ao andar 8 do poço.", "Reach floor 8 of the well.", { min = 8, tier = 3 }),
} :: { Note }

-- prêmios. renown vai para renown.extra; nos serviços o Renome vale só para os primeiros JobCap do dia (o resto é ouro e material)
R.Pay = {
	daily = { renown = 6, gold = 40, seals = 1, mats = 0 },
	weekly = { renown = 40, gold = 200, seals = 4, mats = 0 },
	jobs = { { renown = 2, gold = 60, seals = 0, mats = 4 }, { renown = 3, gold = 150, seals = 1, mats = 8 }, { renown = 4, gold = 300, seals = 2, mats = 12 } },
}
R.NotesRank = 2 -- os Recados abrem nesta patente
R.WeeklyRank = 4 -- e o da Semana nesta
R.DailyNew, R.DailyMax = 3, 6 -- chegam por dia, e quantos ficam guardados
R.HardFrom = 6 -- nível para o serviço difícil
R.JobCap = 5

-- ===== textos das telas =====
R.Text = {
	promise = t("E faça o vale nunca esquecer você.", "And make the valley never forget you."),
	cardTitle = t("DE NINGUÉM A INESQUECÍVEL", "FROM NOBODY TO UNFORGETTABLE"),
	cardBody = t("Aqui todo mundo acaba esquecido. Você, não. Traga as chamas e faça o seu nome.", "Everyone gets forgotten here. Not you. Bring the flames home and make your name."),
	cardHint = t("Sua patente fica no canto de cima. Toque nela.", "Your rank sits in the top corner. Tap it."),
	go = t("Bora", "Let's go"),
	path = t("Meu Caminho", "My Path"), tabPath = t("Caminho", "Path"), tabNotes = t("Recados", "Notes"),
	togo = t("Faltam %d para %s", "%d to go for %s"),
	short = t("falta %d", "%d to go"),
	ready = t("PROVA PRONTA!", "TRIAL READY!"),
	readyShort = t("PROVA!", "TRIAL!"),
	readyGoal = t("Prova pronta!", "Trial ready!"),
	readyLine = t("%s espera no fogo", "%s awaits at the fire"),
	readyWhy = t("No fogo, toque na sua patente e em Lutar", "At the fire, tap your rank, then Fight"),
	top = t("O vale não esquece", "The valley remembers"),
	gain = t("Ganha: ", "You get: "),
	look = t("ONDE BUSCAR RENOME", "WHERE TO FIND RENOWN"),
	nothing = t("Você já pegou tudo o que o vale tinha. Os Recados continuam.", "You took all the valley had. The Notes go on."),
	go2 = t("Ir", "Go"),
	worth = t("vale +%d Renome", "worth +%d Renown"),
	fight = t("Lutar", "Fight"), showWay = t("Ver o caminho", "Show the way"), again = t("De novo", "Again"), later = t("Depois", "Later"),
	trialFoot = t("No seu nível, sem ajuda. Perder não custa nada.", "At your level, no help. Losing costs nothing."),
	trialWon = t("PROVA VENCIDA!", "TRIAL PASSED!"), trialLost = t("A PROVA CONTINUA DE PÉ", "THE TRIAL STILL STANDS"),
	trialNow = t("Agora o vale chama você de %s.", "Now the valley calls you %s."),
	trialAgain = t("Quer tentar de novo? Sua bolsa e seu Frasco estão como antes.", "Try again? Your pouch and Flask are as they were."),
	step = t("+1 degrau! %d de ouro, %d Selos", "+1 step! %d gold, %d Seals"),
	step1 = t("+1 degrau! %d de ouro, 1 Selo", "+1 step! %d gold, 1 Seal"),
	readyToast = t("Prova pronta: %s. Toque na sua patente.", "Trial ready: %s. Tap your rank."),
	opened = t("Os Recados do Mural abriram!", "The Board Notes are open!"),
	done = t("Recado cumprido! +%d de ouro", "Note done! +%d gold"),
	doneJob = t("Serviço feito! +%d de ouro. Já chegou outro.", "Job done! +%d gold. A new one is up."),
	doneWeek = t("RECADO DA SEMANA! +%d de ouro, +%d Selos", "WEEKLY NOTE! +%d gold, +%d Seals"),
	locked = t("Os Recados abrem quando você virar Um Rosto.", "The Notes open once you become A Face."),
	week = t("DA SEMANA", "THIS WEEK"), weekLocked = t("O Recado da Semana chega com Assunto da Praça.", "The Weekly Note comes with Talk of the Square."),
	weekDone = t("O da semana já é seu. Segunda chega outro.", "This week's is yours. A new one comes Monday."),
	day = t("DO DIA", "TODAY"), dayDone = t("Tudo feito hoje. Amanhã: 3 recados novos.", "All done today. Tomorrow: 3 new notes."),
	jobs = t("SERVIÇOS  ·  sempre tem um esperando", "JOBS  ·  there is always one waiting"),
	keep = t("Sem pressa: recado guardado não some.", "No rush: saved notes don't vanish."),
	swap = t("Trocar", "Swap"),
	renown = t("Renome", "Renown"),
	-- o que ficou na fila (fogueira e título)
	queue = t("NA FILA PARA VOCÊ", "WAITING FOR YOU"),
	qTrial = t("Prova pronta: %s.", "Trial ready: %s."),
	qTogo = t("Faltam %d para %s.", "%d to go for %s."),
	qWeek = t("Recado da semana: %d de %d.", "Weekly note: %d of %d."),
	qDay = t("Recados do dia: %d abertos.", "Today's notes: %d open."),
	qWanted = t("Tem cartaz que só sai de noite.", "One poster only comes out at night."),
	qTomorrow = t("Amanhã: 3 recados novos.", "Tomorrow: 3 new notes."),
	bye = t("Antes de ir: falta pouco para aquele nome.", "Before you go: that new name is close."),
	-- recusas
	noFar = t("A Prova começa perto de uma fogueira.", "The Trial starts near a campfire."),
	noReady = t("Ainda falta Renome para essa Prova.", "You still need more Renown for that Trial."),
	noBusy = t("Termine o que está fazendo primeiro.", "Finish what you are doing first."),
}

-- ===== onde buscar: o que dizer de cada fonte =====
R.Look = {
	boss = t("Vença o próximo Chefe", "Beat the next Boss"), flame = t("Acenda a chama no Lume", "Light the flame on the Lume"),
	step = t("Siga o passo da Jornada", "Follow the Journey step"), contract = t("Cumpra um contrato", "Finish a contract"),
	species = t("Capture uma espécie nova", "Catch a new species"), find = t("Há um segredo aqui perto", "A secret is close by"),
	wanted = t("Capture um Procurado", "Catch a Wanted one"), friend = t("Ajude um amigo", "Help out a friend"),
	well = t("Desça mais fundo no poço", "Go deeper down the well"), rival = t("Desafie um rival", "Challenge a rival"),
	note = t("Cumpra um Recado do mural", "Finish a Board Note"),
}
return R
