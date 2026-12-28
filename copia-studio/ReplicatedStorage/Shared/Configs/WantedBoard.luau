--!strict
-- O mural de Procurados e quem está nele: lugar do quadro, distâncias, tempos, textos da janela e o que cada um fala no mapa.
-- Quem são, onde esperam e as regras da luta estão em Configs/Wanted. Servidor: WantedService. Telas: WantedController e WantedFolk.
local M = {}
export type T = { pt: string, en: string }
local V = Vector3.new

-- ===== Lugar e números =====
M.Pos = V(-22, 0, 3) -- no lado esquerdo da praça, com o Seu Bento de guarda (Configs/Journey); a frente do quadro olha para o sul (+Z), que é o lado da câmera
M.Reach = 11 -- passos: distância do botão
M.Far = 20 -- o servidor aceita "De novo" até aqui; a janela fecha sozinha depois disto
M.Draw = 95 -- os papéis só existem com a pessoa a esta distância
M.Spawn, M.Leave = 105, 135 -- o Procurado existe com a pessoa por perto
M.Prompt = 11 -- passos: botão Lutar
M.Touch, M.Arm = 3.6, 8 -- encostou, começa; mas só depois de ter estado a mais de Arm passos dele
M.Back = 60 -- segundos até voltar, quando a luta não acabou em captura
M.Retry = 180 -- segundos em que "Tentar de novo" ainda vale (o mesmo prazo do WorldSpawns)

-- ===== Janela =====
M.Title = { pt = "PROCURADOS", en = "WANTED" }
M.Stamp = { pt = "CAPTURADO", en = "CAPTURED" }
M.Head = { pt = "PROCURADO", en = "WANTED" }
M.Count = { pt = "%d de %d", en = "%d of %d" }
M.Next = { pt = "Chega com a próxima chama", en = "Arrives with the next flame" }
M.Later = { pt = "Chega com a chama número %d", en = "Arrives with flame number %d" }
M.LaterSub = { pt = "O Seu Bento ainda está desenhando este. Vai devagar: é a mão esquerda.", en = "Old Bento is still drawing this one. It takes a while: wrong hand." }
M.Find = { pt = "Procurar", en = "Track" }
M.Stop = { pt = "Parar de procurar", en = "Stop tracking" }
M.Again = { pt = "De novo", en = "Again" }
M.AgainSub = { pt = "Já é seu. Agora é revanche, com prêmio de luta comum.", en = "Already yours. This is a rematch, with a regular prize." }
M.Close = { pt = "Fechar", en = "Close" }
M.Prize = { pt = "+%d ouro · +%d Selos · +%d XP", en = "+%d gold · +%d Seals · +%d XP" }
M.PrizeTop = { pt = "+%d ouro · +%d Selos", en = "+%d gold · +%d Seals" } -- quem já está no último nível não ganha XP
M.TitlePrize = { pt = "Título: %s", en = "Title: %s" }
M.NewTitle = { pt = "TÍTULO NOVO: %s", en = "NEW TITLE: %s" }
M.All = { pt = "Capturou todos! O Seu Bento pendurou a pena.", en = "You caught them all! Old Bento retired his quill." }
M.Read = { pt = "Ler", en = "Read" }
M.ReadSub = { pt = "Mural de Procurados", en = "Wanted board" }

-- ===== Mapa e avisos =====
M.Fight = { pt = "Lutar", en = "Fight" }
M.Steps = { pt = "%d passos", en = "%d steps" }
M.Here = { pt = "é aqui!", en = "right here!" }
M.Rest = { pt = "volta em %d s", en = "back in %d s" }
M.Dusk = { pt = "só de noite: faltam %d min", en = "night only: %d min left" }
M.New = { one = { pt = "Chegou 1 cartaz novo no mural da vila!", en = "1 new poster on the village board!" }, many = { pt = "Chegaram %d cartazes novos no mural da vila!", en = "%d new posters on the village board!" } }
M.Gone = { pt = "%s escapou. Volta em 1 minuto.", en = "%s got away. Back in 1 minute." }
M.Fled = { pt = "%s nem correu atrás. Volta em 1 minuto.", en = "%s didn't even chase you. Back in 1 minute." }
M.No = {
	battle = { pt = "Uma luta de cada vez.", en = "One fight at a time." }, far = { pt = "Chegue mais perto do mural.", en = "Get closer to the board." },
	fail = { pt = "Agora não deu. Tente de novo.", en = "That didn't work. Try again." },
} :: { [string]: T }

-- ===== O que cada um fala quando a pessoa chega perto =====
M.Say = {
	brasao = { { pt = "TREMA, mortal! Eu fui expulso da padaria!", en = "TREMBLE, mortal! I was banned from the bakery!" }, { pt = "Esta pedra é o meu trono. Não encosta. Está bamba.", en = "This rock is my throne. Don't touch it. It wobbles." } },
	gemeas = { { pt = "Eu sou a Pinga! Ou a Ping. Depende do dia.", en = "I'm Drip! Or Drop. Depends on the day." }, { pt = "Não fui eu, foi ela!", en = "It wasn't me, it was her!" } },
	twin = { { pt = "Eu não! É a OUTRA! A da outra beira!", en = "Not me! The OTHER one! Across the pond!" }, { pt = "Você está falando com o reflexo. Tchau.", en = "You're talking to a reflection. Bye." } },
	dorminhoco = { { pt = "Só mais... cinco... séculos...", en = "Just five... more... centuries..." }, { pt = "Zzz... fecha a porta... zzz...", en = "Zzz... shut the door... zzz..." } },
	atrasado = { { pt = "Atrasado, atrasado, ATRASADO!", en = "Late, late, LATE!" }, { pt = "Luta? Agora? Tenho seis minutinhos. Seis!", en = "A fight? Now? I have six tiny minutes. Six!" } },
	escuro = { { pt = "Quem acendeu isso?! Ah. Oi.", en = "Who turned that on?! Oh. Hi." }, { pt = "Não é medo. É que o escuro começou.", en = "I'm not scared. The dark started it." } },
	chumbo = { { pt = "Eu sou leve. O chão é que é fraco.", en = "I'm light. The ground is just weak." }, { pt = "Não me chama de pesada. O buraco já me chamou.", en = "Don't call me heavy. The hole already did." } },
	espelho = { { pt = "Você primeiro. Não, você. Não, VOCÊ.", en = "You first. No, you. No, YOU." }, { pt = "Para de me copiar!", en = "Stop copying me!" } },
	voce = { { pt = "Eu cheguei primeiro. Você é que é Você?", en = "I was here first. So YOU are You?" }, { pt = "Que cara é essa? Ah. É a nossa.", en = "What's with that face? Oh. It's ours." } },
} :: { [string]: { T } }
return M
