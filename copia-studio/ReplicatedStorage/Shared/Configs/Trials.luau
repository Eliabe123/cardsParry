--!strict
-- Provas do Bento: 24 quebra-cabeças de luta com time emprestado, três estrelas cada (vencer, vencer depressa, cumprir a condição). Só dados.
-- Quem lê: Logic/TrialRules (contas), Plugins/TrialService (luta e prêmio), Core/Twists (duelo), Controllers/TrialController e Lib/TwistActs (telas).
local M = {}
export type T = { pt: string, en: string }
local function t(pt: string, en: string): T return { pt = pt, en = en } end

local function rule(id: string, pt: string, en: string, fields: any): any
	local out = table.clone(fields)
	out.id, out.name, out.desc = "prova_" .. id, t(pt, en), t(pt, en)
	return out
end
local PARRY = rule("parry", "Golpe básico não dá AP. Parry dá mais.", "Basic hits give no AP. Parries give more.", { basicAP = 0, parryAP = 1 })
local DRY = rule("seco", "Sem Frasco.", "No Flask.", { noFlask = true })
local WALL = rule("parede", "Ele bate um golpe a mais por combo.", "It lands one extra hit per combo.", { extraHits = 1 })
local TIDE = rule("mare", "Maré Alta: Reação bate mais, golpe sem elemento bate menos.", "High Tide: Reactions hit harder, plain hits softer.", { reaction = 1.3, plain = 0.85 })
local GLASS = rule("vidro", "Copo de Vidro: os dois lados batem mais.", "Glass Cup: both sides hit harder.", { enemyHit = 1.25, playerHit = 1.25 })
local SHELL = rule("casca", "Ele entra com escudo.", "It walks in shielded.", { shield = 0.3 })
local EMPTY = rule("vazio", "Bolsos vazios: golpe básico não dá AP.", "Empty pockets: basic hits give no AP.", { basicAP = 0 })
local LAST = rule("bento", "Sem Frasco e um golpe a mais.", "No Flask and one extra hit.", { noFlask = true, extraHits = 1 })

-- níveis e criaturas dos três andares. team = o time emprestado; foes = quem vem, na ordem ({espécie, poder de Elite})
M.Tiers = { { level = 5, name = t("Primeiras Provas", "First Trials") }, { level = 9, name = t("Provas de Ofício", "Journeyman Trials") }, { level = 14, name = t("Provas de Mestre", "Master Trials") } }
export type Trial = { id: string, n: number, tier: number, level: number, name: T, team: { string }, foes: { { species: string, elite: string? } }, rule: any?, turns: number, extra: { kind: string, n: number }, hp: number, tip: T, oil: string? }
M.List = {} :: { Trial }
M.ById = {} :: { [string]: Trial }
local function add(pt: string, en: string, team: string, foes: string, r: any, turns: number, kind: string, n: number, hp: number, tipPt: string, tipEn: string)
	local i = #M.List + 1
	local tier = (i - 1) // 8 + 1
	local list = {}
	for _, f in string.split(foes, ",") do
		local s = string.split(f, ":")
		table.insert(list, { species = s[1], elite = s[2] })
	end
	local trial: Trial = { id = ("p%02d"):format(i), n = i, tier = tier, level = M.Tiers[tier].level, name = t(pt, en), team = string.split(team, ","), foes = list, rule = r, turns = turns, extra = { kind = kind, n = n }, hp = hp, tip = t(tipPt, tipEn) }
	M.List[i] = trial
	M.ById[trial.id] = trial
end
--  nome                                  | time                    | quem vem             | regra | turnos | condição         | vida | dica do Bento
add("Água no Fogo", "Water on Fire", "gotinha,maresia", "forjao", nil, 8, "noFlask", 0, 1, "Água apaga. Anotado.", "Water puts it out. Noted.")
add("Só o Parry", "Parry Only", "pluma", "pluma", PARRY, 10, "parries", 8, 1, "Quem apara, tem AP.", "Whoever parries gets AP.")
add("Quebra Antes", "Break First", "cascalho", "raiz", SHELL, 9, "breaks", 1, 0.65, "Escudo não aguenta Quebra.", "No shield survives a Break.")
add("Troca Certa", "Right Swap", "brasinha,gotinha", "forjao,pluma", nil, 9, "swaps", 1, 0.6, "Cada bicho tem o seu remédio.", "Every critter has its remedy.")
add("Sem Gole", "No Sips", "bolha,gotinha", "brasinha", DRY, 8, "noFall", 0, 1, "Abissal segura o que o Frasco não segura.", "Abissal holds what the Flask can't.")
add("Isca", "Bait", "anzol", "gotinha,gotinha", nil, 9, "reactions", 2, 0.6, "Pus óleo de Fogo na besta. Mire, depois puxe.", "Fire oil on your bow. Aim, then tug.")
add("Peso Pesado", "Heavyweight", "forjao", "cascalho", nil, 10, "parries", 6, 1, "Ele bate devagar. Conte.", "It hits slow. Count.")
add("Três de Uma Vez", "Three in a Row", "pluma,rajada", "pluma,pluma,pluma", nil, 12, "noFlask", 0, 0.45, "A Postura passa para o próximo.", "Posture carries to the next one.")
add("Curto-Circuito", "Short Circuit", "pilha,zunido", "maresia,bolha", nil, 10, "reactions", 3, 0.6, "Óleo de Água na besta. Depois o fio.", "Water oil on the bow. Then the wire.")
add("Parede", "The Wall", "cascalho,forjao", "chispa", WALL, 9, "maxHits", 3, 1, "Muralha antes, martelo depois.", "Wall first, hammer later.")
add("Maré Alta", "High Tide", "maresia,bolha", "fagulha,forjao", TIDE, 9, "noBasic", 0, 0.6, "Sem besta. Só as cartas.", "No crossbow. Cards only.")
add("Domínio", "Domain", "fagulha,brasinha", "rajada", nil, 8, "domain", 1, 1.2, "Faça a carta se sentir em casa.", "Make your card feel at home.")
add("Copo de Vidro", "Glass Cup", "chispa", "bolha", GLASS, 6, "maxHits", 0, 1, "Não derrube o copo. Você é o copo.", "Don't drop the glass. You are the glass.")
add("Espelho", "Mirror", "brasinha", "brasinha:Swift", nil, 8, "parries", 8, 1, "Ele é você, só que apressado.", "It's you, only in a hurry.")
add("Sede", "Thirst", "pluma,raiz", "raiz:Thirsty", nil, 10, "noHeal", 0, 1, "Cada golpe que passa é gole dela.", "Every hit that lands is its drink.")
add("Escudo Duplo", "Double Shield", "geodo,pedraio", "cascalho:Armored", nil, 11, "breaks", 2, 1, "Quebrou? Quebre outra vez.", "Broke it? Break it again.")
add("Fúria", "Fury", "gotinha,bolha", "brasinha:Furious", nil, 8, "noFlask", 0, 1, "Ela esquenta. Não dê tempo.", "It heats up. Give it no time.")
add("Reflexo", "Reflect", "pilha,cascalho", "zunido:Reflective", nil, 9, "noElement", 0, 0.55, "O que é dela volta. Use o outro.", "Its own element bounces. Use the other.")
add("Traição", "Treachery", "pluma,anzol", "anzol:Treacherous", nil, 12, "parries", 10, 1.1, "Espere o golpe, não o susto.", "Wait for the hit, not the scare.")
add("Sem AP", "Empty Pockets", "rajada,pluma", "geodo", EMPTY, 12, "parries", 12, 1.3, "Sua carteira é o Parry.", "Your wallet is the Parry.")
add("Os Três", "The Trio", "gotinha,brasinha,pluma", "forjao,raiz,maresia", nil, 14, "noFall", 0, 0.55, "Três contra três. Anoto quem cair.", "Three on three. I log who falls.")
add("Coroa", "Crown", "ventania", "ventania", nil, 10, "breaks", 1, 1, "Vento contra vento. Ganha a paciência.", "Wind on wind. Patience wins.")
add("Sem Volta", "No Way Back", "tocaia,geodo", "forjao,tocaia", DRY, 14, "reactions", 2, 0.6, "Óleo de Raio na besta. Mire, depois cobre.", "Lightning oil on the bow. Aim, then collect.")
add("A Última do Bento", "Bento's Last", "lume,chispa,redemunho", "geodo,chispa,ventania", LAST, 16, "parries", 15, 0.55, "Esta eu nunca passei. Não conte a ninguém.", "I never passed this one. Don't tell anyone.")

-- óleo emprestado: sem ele não há como fazer Reação (Mirar deixa o elemento no alvo e a técnica estoura)
for id, el in { p06 = "Fire", p09 = "Water", p23 = "Lightning" } do M.ById[id].oil = el end

-- cada prova é uma regra de Core/Twists (R.duelo); rule = o que a plaquinha diz
M.Fights = {} :: { [string]: { npc: string, rule: T } }
for _, q in M.List do M.Fights[q.id] = { npc = "bento", rule = if q.rule then q.rule.desc else t("Time emprestado. Sem Selo.", "Borrowed team. No Seals.") } end

-- ===== Prêmio: só estrela nova paga =====
M.Prize = { gold = 40, materials = 3 }
M.EveryStars, M.Seals = 12, 3
M.Titles = { { stars = 36, id = "prova_fria" }, { stars = 72, id = "prova_dez", frame = "prova_moldura" } }
M.MinLevel = 3 -- abre depois das primeiras lutas
M.Open = 3 -- quantas provas à frente da mais alta vencida ficam abertas: ninguém empaca numa só

-- ===== Lugar: o posto do Bento, ao lado do mural =====
M.Pos = Vector3.new(-27, 0, 10)
M.Reach = 10
M.Far = 22
M.Draw = 110
M.Retry = 180
M.App = { body = 1, hair = 3, outfit = 1, skin = 2, hairColor = 5, prop = "beard" } -- o mesmo Seu Bento da estrada (Configs/Road)

M.Extra = {
	noFlask = t("Não beber do Frasco", "Don't drink the Flask"), parries = t("Fazer %d Parries", "Land %d Parries"), breaks = t("Quebrar a Postura %d vez(es)", "Break its Posture %d time(s)"),
	swaps = t("Trocar de carta %d vez(es)", "Swap cards %d time(s)"), noFall = t("Nenhuma carta cair", "No card falls"), reactions = t("Fazer %d Reações", "Trigger %d Reactions"),
	domain = t("Abrir um Domínio", "Open a Domain"), maxHits = t("Levar no máximo %d golpes", "Take at most %d hits"), noHit = t("Não levar nenhum golpe", "Take no hits"),
	noBasic = t("Sem golpe básico", "No basic attack"), noHeal = t("Ela não se curar nenhuma vez", "It never heals"), noElement = t("Nunca usar o elemento dele", "Never use its element"),
} :: { [string]: T }
M.Icons = { noFlask = "flask", parries = "parry", breaks = "overdrive", swaps = "swap", noFall = "heart", reactions = "Lightning", domain = "star", maxHits = "heart", noHit = "heart", noBasic = "attack", noHeal = "heart", noElement = "lock" } :: { [string]: string }
M.Text = {
	title = t("PROVAS DO BENTO", "BENTO'S TRIALS"), verb = t("Ver provas", "See trials"), sub = t("Seu Bento  ·  %d de 72 estrelas", "Old Bento  ·  %d of 72 stars"),
	win = t("Vencer", "Win"), turns = t("Vencer em até %d turnos", "Win within %d turns"), start = t("Começar", "Start"), again = t("Outra vez", "Again"), next = t("Próxima prova", "Next trial"), close = t("Fechar", "Close"),
	locked = t("Passe uma das anteriores.", "Beat an earlier one first."), lockedLevel = t("Volte no nível %d.", "Come back at level %d."), lockedTutorial = t("Termine a aula primeiro", "Finish the lesson first"),
	yours = t("Seu time", "Your team"), theirs = t("Contra", "Against"), stars = t("%d de 72 estrelas", "%d of 72 stars"), level = t("Nível %d", "Level %d"),
	failed = t("Anotei. Tenta de novo.", "Noted. Try again."), passed = { t("Anotado. Com caneta boa.", "Noted. With the good pen."), t("Hm. Dona Brasa vai saber disso.", "Hm. Dona Brasa will hear of this."), t("Três estrelas. Gastei tinta.", "Three stars. There goes my ink.") },
	got = t("+%d ouro · +%d materiais", "+%d gold · +%d materials"), seals = t("+%d Selos", "+%d Seals"), newTitle = t("TÍTULO NOVO: %s", "NEW TITLE: %s"), noNew = t("Nenhuma estrela nova desta vez.", "No new stars this time."),
	no = { battle = t("Uma luta de cada vez.", "One fight at a time."), far = t("Chegue mais perto do Bento.", "Get closer to Bento."), locked = t("Ainda não.", "Not yet."), fail = t("Agora não deu. Tente de novo.", "That didn't work. Try again.") } :: { [string]: T },
}
return M
