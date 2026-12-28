--!strict
-- O Poço da praça: uma descida sem fim, uma escolha por andar (docs/trabalho/graca/G5-POCO.md). Só dados e textos; as contas moram em Logic/WellRules.
-- Servidor: Plugins/WellService. Telas: Controllers/WellController (lá dentro) e Controllers/WellWorld (na vila).
local W = {}
export type T = { pt: string, en: string }
export type Door = { kind: string, species: string?, element: string?, level: number?, elite: string?, twist: string?, boss: string?, prize: string?, event: string? }
export type Pot = { gold: number, seals: number, mats: { [string]: number } }
local function t(pt: string, en: string): T return { pt = pt, en = en } end

-- ===== lugar e tempos =====
W.Pos = Vector3.new(9, 0, 3) -- o meio do poço (Server/Map/Village)
W.Flames = 1 -- chamas acesas no Lume para ele abrir
W.Near = 8.5 -- botão
W.Party = 40 -- quem do grupo está até aqui desce junto
W.Ready = 6 -- segundos para alguém do grupo dizer "agora não"
W.Fall = 1.6 -- a queda da praça até a água
W.Rest = 1 -- do último golpe até as portas
W.Dive = 1.3 -- de um andar para o outro
W.Choose, W.Pick, W.Decide = 20, 20, 20 -- portas, Lembrança e acontecimento. Acabou o tempo: a primeira opção, nunca a corda
W.Told = 2 -- para ler o que aconteceu num andar sem luta, antes das portas
W.Flask = 2 -- cargas do Frasco para a descida inteira (o da fogueira não é gasto)
W.Lift = 0.3 -- quem caiu no andar levanta com isto no próximo, se o grupo venceu

-- ===== a força de quem espera no andar n (WellRules.foe) =====
-- vida e golpe são multiplicados por base + step * (n - 1), mais deep a cada andar depois do deepFrom, até most. O nível é o da pessoa mais fraca do grupo, mais 1 a cada "every" andares
W.Foe = { hp = { base = 0.9, step = 0.05, deep = 0.2, most = 5 }, hit = { base = 1.8, step = 0.05, deep = 0.3, most = 4.5 }, deepFrom = 10, soft = { 0.4, 0.7, 0.85 }, crowd = 0.5, every = 3, top = 30 } -- soft = golpe dos primeiros andares (quem pula pela primeira vez não cai no 1º); crowd = golpe a mais por pessoa além da primeira (em grupo um levanta o outro)
W.WildFrom = 4 -- o andar n sorteia entre as WildFrom + n primeiras de W.Wild
W.Elite = { from = 3, chance = 0.12, prize = { keep = 0.6, seal = 1, sip = 0 }, level = 1 } -- prêmio melhor, inimigo pior: a chance de ser Elite em cada porta. Lembrança e Selo sem Elite: "level" níveis a mais
W.Wild = { "gotinha", "pluma", "brasinha", "zunido", "pilha", "bolha", "fagulha", "maresia", "cascalho", "raiz", "geodo", "pedraio", "forjao" } -- entram na ordem: o andar n sorteia entre os 4 + n primeiros
-- ===== Guardiões =====
W.Guard = {
	every = 5, order = { "brasao", "gemeas", "dorminhoco", "chumbo", "espelho", "escuro", "voce" }, -- regras de Configs/Wanted, sem repetir até passar por todas
	first = 4, -- de quantas regras sai o 1º Guardião; a cada um, entra mais uma na roda
	hp = 0.8, hit = 0.3, -- por cima da curva do andar e dos números do cartaz (Wanted.Num)
	bossHit = { boss1 = 4, boss2 = 1, boss3 = 1 }, -- vezes o golpe do Chefe (o do 1º é tão leve que o eco dele batia 5 vezes menos que a criatura comum do andar de cima)
	bossFrom = 25, bossHp = 0.5, -- daqui em diante, eco de um Chefe com parte da vida
	heal = 0.5, seals = 2, flask = 1, -- o patamar
}
-- ===== o que se ganha =====
W.Gold = { base = 14, step = 1.2, elite = 2, guard = 2, first = 5, extra = 10 } -- por andar: base + step * n; os "first" primeiros andares pagam "extra" a mais, para o bolo dar medo cedo
W.XP = 0.4 -- do que a mesma criatura daria no mapa: entra na hora e não se perde
W.Mat = 2 -- um material a cada tantos andares, do elemento de quem caiu
W.Keep = 0.5 -- a parte do bolo que sobra para quem cai
W.PerWin = 2 -- andares vencidos que valem uma vitória no mapa para a próxima Lembrança (KeepsakeService.deep). Uma escolha por descida, no máximo

-- ===== portas =====
W.Doors = { count = 2, more = 3, moreFrom = 10, event = 1 / 6, eventFrom = 3 } -- event = chance de uma das portas não ser luta; nunca duas vezes seguidas
W.PrizeOrder = { "keep", "sip", "pocket", "seal", "spark" }
W.Prizes = {
	keep = { weight = 4, icon = "keep", name = t("Lembrança", "Keepsake"), line = t("Escolha 1 de 3", "Pick 1 of 3") },
	sip = { weight = 3, low = 2, full = 0.1, icon = "flask", heal = 0.35, lift = 0.5, name = t("Gole", "Sip"), line = t("+35% de vida", "+35% health") }, -- pesa "low" vezes com alguém abaixo de metade da vida e "full" com todos cheios; lift = com quanto levanta quem caiu
	pocket = { weight = 2, icon = "coin", mult = 2, name = t("Bolso fundo", "Deep pocket"), line = t("Ouro em dobro", "Double gold") },
	seal = { weight = 2, icon = "seal", name = t("Selo", "Seal"), line = t("+1 no bolo", "+1 in the pot") },
	spark = { weight = 2, icon = "overdrive", ap = 3, over = 0.5, name = t("Faísca", "Spark"), line = t("+3 AP e Overdrive", "+3 AP and Overdrive") },
} :: { [string]: any }

-- ===== andares sem luta =====
-- cada escolha: label, o que faz (do) e o que a tela conta depois. off = quando a escolha não vale
W.EventOrder = { "chest", "fisher", "trade" }
W.Events = {
	chest = { title = t("O baú que ronca", "The snoring chest"), door = t("Tem alguém roncando", "Somebody's snoring"),
		text = t("Baú não ronca. Baú NÃO ronca.", "Chests don't snore. Chests do NOT snore."),
		options = {
			{ label = t("Abrir", "Open it"), act = "open", luck = 0.5, good = t("Era só o fundo falso. Tinha uma lembrança dormindo.", "Just a false bottom. A keepsake was napping in there."), bad = t("Não era o baú que roncava.", "It wasn't the chest snoring.") }, -- bad: Elite que paga em dobro
			{ label = t("Dormir também", "Nap too"), act = "heal", amount = 0.2, good = t("Só cinco minutinhos. Foram seis.", "Just five minutes. It was six.") },
		} },
	fisher = { title = t("Alguém pescando", "Somebody fishing"), door = t("Cheiro de peixe", "Smells like fish"),
		text = t("\"Mordendo? Ainda não. Faz uns três andares.\"", "\"Biting? Not yet. It's been about three floors.\""),
		options = {
			{ label = t("Sentar junto", "Sit down"), act = "heal", amount = 0.2, good = t("Ninguém pescou nada. Foi ótimo.", "Nobody caught anything. It was great.") },
			{ label = t("Perguntar o caminho", "Ask the way"), act = "door", good = t("\"Tem uma terceira porta. Ninguém pergunta.\"", "\"There's a third door. Nobody ever asks.\"") }, -- a próxima escolha tem uma porta a mais
		} },
	trade = { title = t("A pedra com mão", "The rock with a hand"), door = t("Uma mão acenando", "A waving hand"),
		text = t("Ela estende a mão. Quer trocar uma lembrança sua por duas dela.", "It holds out its hand. One of your keepsakes for two of its own."),
		options = {
			{ label = t("Trocar", "Trade"), act = "trade", off = "keeps", good = t("Ela aperta a sua mão. Forte.", "It shakes your hand. Hard.") }, -- off: quem não tem nenhuma Lembrança da descida
			{ label = t("Só apertar a mão", "Just shake"), act = "spark", ap = 2, over = 0.25, good = t("Mão quente. Deu até choque.", "Warm hand. Gave you a jolt.") },
		} },
} :: { [string]: any }

-- ===== o lugar muda a cada 5 andares: nome, cores da arena e das telas =====
W.Stages = {
	{ from = 1, name = t("Onde a água mora", "Where the water lives"), stone = Color3.fromRGB(58, 74, 104), dark = Color3.fromRGB(18, 24, 44), glow = Color3.fromRGB(110, 200, 255) },
	{ from = 6, name = t("Embaixo de todas as raízes", "Beneath every root"), stone = Color3.fromRGB(66, 82, 58), dark = Color3.fromRGB(20, 28, 20), glow = Color3.fromRGB(170, 240, 120) },
	{ from = 11, name = t("Quentinho demais", "A little too cozy"), stone = Color3.fromRGB(104, 62, 52), dark = Color3.fromRGB(38, 16, 16), glow = Color3.fromRGB(255, 150, 70) },
	{ from = 16, name = t("O céu de baixo", "The sky below"), stone = Color3.fromRGB(66, 56, 104), dark = Color3.fromRGB(10, 8, 26), glow = Color3.fromRGB(214, 170, 255) },
}

-- ===== o nome do andar, que bate na tela na chegada =====
W.Fixed = {
	[1] = t("Molhou o sapato", "Wet shoes"),
	[7] = t("Sétimo andar: meias e perfumaria", "Seventh floor: socks and perfume"),
	[13] = t("Andar 12, de novo", "Floor 12, again"),
	[20] = t("Quem cavou isto?", "Who dug this?"),
	[30] = t("Já dá para receber visita", "You could host guests down here"),
} :: { [number]: T }
W.Names = {
	t("Onde foram parar as meias", "Where all the socks went"), t("O andar do eco (eco, eco)", "The echo floor (echo, echo)"),
	t("Aqui embaixo é segunda-feira", "It's Monday down here"), t("Alguém pintou esta parede. De costas", "Somebody painted this wall. Backwards"),
	t("Cuidado: teto baixo", "Mind your head"), t("Quase lá. (Mentira.)", "Almost there. (Not true.)"),
	t("Desejos de 1 moeda", "One-coin wishes"), t("Proibido pescar", "No fishing"),
	t("A goteira mais paciente do vale", "The most patient drip in the vale"), t("Cheira a chuva de ontem", "Smells like yesterday's rain"),
	t("O balde que ninguém achou", "The bucket nobody found"), t("Psiu. Elas estão dormindo", "Shh. They're asleep"),
	t("Perdidos e não achados", "Lost and not found"), t("Aqui a sombra chega antes", "Shadows get here first"),
	t("Uma porta. Só a porta", "A door. Just the door"), t("Quem voltou não contou", "Those who came back won't tell"),
	t("O chão está por aqui, em algum lugar", "The floor is around here somewhere"), t("Música de elevador", "Elevator music"),
	t("Sala de espera", "Waiting room"), t("A água aqui sobe para poder cair", "Water climbs here so it can fall"),
	t("Um pato passou por aqui", "A duck was here"), t("Vista para o nada, com varanda", "View of nothing, balcony included"),
	t("O desejo de outra pessoa", "Somebody else's wish"), t("Nem o Pavio sabe", "Not even Wick knows"),
}

-- ===== vozes =====
-- antes da 1ª chama: a pessoa grita, o poço responde
W.Listen = {
	{ me = t("Oi!", "Hello!"), well = t("oi... oi... quem é?", "hello... hello... who is it?") },
	{ me = t("Tem alguém aí?", "Anyone in there?"), well = t("aí... aí... aqui.", "there... there... here.") },
	{ me = t("Você ronca alto, hein?", "You snore loud, huh?"), well = t("hein... hein... desculpa.", "huh... huh... sorry.") },
	{ me = t("Posso descer?", "Can I come down?"), well = t("descer... descer... ainda não.", "down... down... not yet.") },
}
W.Shut = t("Eu NÃO vou aí. Água e eu já conversamos.", "I am NOT going in there. Water and I have talked.") -- Pavio, na 1ª vez que alguém escuta
W.Opened = t("Ouviu? Ele parou de roncar. ELE ACORDOU.", "Hear that? It stopped snoring. IT WOKE UP.") -- Pavio, quando a 1ª chama abre o poço
-- lá de dentro só chega o grito dele, cada vez menor. paper = cai um papel
W.Shouts = {
	[2] = { text = t("TUDO BEM AÍ?", "YOU OK DOWN THERE?") }, [4] = { text = t("ESTOU SEGURANDO A CORDA! Quer dizer, olhando a corda!", "I'M HOLDING THE ROPE! Well, looking at the rope!") },
	[6] = { text = t("tem alguém me ouvindo?", "can anybody hear me?") }, [8] = { text = t("...", "...") },
	[10] = { text = t("NÃO CONSIGO ESCREVER. NÃO TENHO MÃO.", "I CAN'T WRITE. I HAVE NO HANDS."), paper = true },
	[15] = { text = t("Trouxe um lanche para você. Comi o lanche.", "I brought you a snack. I ate the snack."), paper = true },
	[20] = { text = t("oi", "hi") },
	[25] = { text = t("Reguei suas plantas. Foi um erro. Para mim e para elas.", "I watered your plants. It was a mistake. For me and for them."), paper = true },
} :: { [number]: { text: T, paper: boolean? } }
W.Back = {
	rope = { t("Você voltou! Eu sabia. Contei até nove. Depois inventei.", "You're back! I knew it. I counted to nine. Then I made some up."), t("Que cheiro de fundo. É elogio.", "You smell like the bottom. That's a compliment.") },
	fell = { t("Ele CUSPIU você! Que falta de educação.", "It SPAT you out! How rude."), t("Metade ficou com ele. Metade! Ele nem usa ouro!", "It kept half. Half! It doesn't even use gold!") },
	best = { t("Ninguém nunca foi tão fundo comigo olhando daqui!", "Nobody has ever gone that deep with me watching from here!") },
}
W.Refund = t("O poço devolveu o que era seu.", "The well gave back what was yours.") -- o servidor caiu no meio da descida
W.Goal = { title = t("O poço ainda está roncando", "The well is still snoring"), line = t("Seu fundo: %d", "Your deepest: %d"), first = t("Dizem que ele não tem fundo", "They say it has no bottom") }

-- ===== primeira vez em cada fundo (só aparência e Selos). id = Configs/Cosmetics =====
W.Firsts = {
	{ at = 3, seals = 1 }, { at = 5, id = "p_pes" }, { at = 10, id = "p_quase" }, { at = 15, id = "p_moldura" }, { at = 20, id = "p_fundo" }, { at = 30, id = "p_mora" },
} :: { { at: number, seals: number?, id: string? } }
W.Wait = t("O grupo tem 6 segundos para decidir. Respire fundo.", "Your party has 6 seconds to decide. Deep breath.") -- só para quem pulou
W.Board = { size = 5, refresh = 60, title = t("QUEM FOI MAIS FUNDO", "WHO WENT DEEPEST"), week = t("Esta semana", "This week"), here = t("Só neste servidor", "This server only") }
return W
