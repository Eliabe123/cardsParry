# Crítica mundo, 2ª rodada (25/12/2026, código f52ffdf)

## Notas
| Linha | Nota | Por quê | Falta para o 9 |
| :-- | :-- | :-- | :-- |
| NPC: reage ao que você fez, tem rotina e uma mania que se lembra | 7,5 | Falas que mudam, trabalho de dia, caneca na fogueira, cochilo em casa. A Mara com as duas varas já se reconhece de longe. | Reagir à chuva com o corpo (o Tito diz que escondeu o caderno e continua escrevendo), o martelo da Dona Brasa fazer som, e o rosto combinar com a fala no começo dos contratos. |
| Texto: curto, com personalidade, sem frase que serviria em qualquer jogo, em português e em inglês | 8,5 | Moradores, estrada, caderno do Tito e nomes das técnicas têm voz própria nas duas línguas. É a melhor linha do meu campo. | As 14 trocas de frases.md: a contradição da forja, 'Apare', o Tito que 'não pode sair de noite' sentado na fogueira de noite, 'Crowned Storm' contra 'Stormcrown', e 4 nomes genéricos do Focus. |
| Luz: 4 horários e 3 climas, cada um com clima emocional próprio | 7 | Manhã laranja, dia claro e vila acesa contra mato azul de noite funcionam bem. Chuva de dia muda o humor (foto 2425). | A tempestade é só uma chuva mais escura: sem raio e sem trovão. E a Campina de noite não tem nenhuma luz própria. |
| Cenário parado: 5 coisas se mexendo em qualquer print, em cada região | 7,5 | Na vila há fogo, fumaça, bandeirinhas, moradores e nuvens; na subida, cata-ventos, pedras e grama; na Campina, pipa, flores e bichos. Contado pelo código e em poucas fotos. | A Campina de noite perde pássaros e quase todas as folhas, e nada entra no lugar. O pico não tem partícula própria. |
| O mapa guia a pessoa e cada região tem cara própria | 7 | Seta com distância, placas, trilha e marcos bons: ferreiro de pedra, árvore-avó com olhos, moinho. | A subida do Pico da Tormenta é um gramado verde com flores, igual a qualquer outro. As placas somem de noite. |
| Som do ambiente (pelo código) | 7 | Vento por clima, chuva, água da lagoa, estalo do fogo, grilo, assobio da pedra furada, cata-ventos e martelo misterioso de noite. A música de cada região traz os pássaros. | Trovão na tempestade, martelo da Dona Brasa e som de pé na água da lagoa. Não ouvi nada; é leitura do código. |
| Esta tela parece feita para este jogo? | 8 | Conversa, banca com a dona falando e a vila de noite são deste jogo. A pose da caneca vende a cena. | A subida do pico e a Campina de noite serviriam em qualquer jogo de blocos. |
| O que dá para tirar? | 8 | Pouca sobra. Sai: a linha 'Desafie o Chefe', a repetição 'espere / espera' no painel, e os nomes das criaturas enquanto o nome do lugar está na tela. | Tirar essas três. |

## Defeitos antigos
| Defeito | Hoje | Prova |
| :-- | :-- | :-- |
| mundo-1 | sumiu | Story.Npcs tem 10 falas de chegada (hello) por morador; StoryRules.hello escolhe pela derrota, Chefe, nível, clima, carta da frente e hora, sem repetir a última. StoryService.hello usa isso na chegada. Conferido só no código: nenhuma foto mostra uma dessas falas. |
| mundo-2 | sumiu | vila10b (fotos 2241 e 2252): Mara com a vara na mão e a outra fincada no cais com as canecas, Tito escrevendo. vila_noite_depois_da_derrota: Mara e Dona Brasa sentadas com a caneca. Sobraram o martelo mudo e o Tito escrevendo na chuva (viraram defeito novo). |
| mundo-5 | sumiu | Cards.luau, techNames: 40 nomes próprios nas duas línguas, lidos no laço que monta techs. 'Aperto de Mão' ficou melhor que o sugerido. |
| mundo-8 | em parte | Abertura, contratos, botões, falha do dado, armas e quase todo o Focus foram trocados (na foto, 'A lagoa está chamando' e 'Vou ouvir essa voz'). Sobraram 'Desafie o Chefe' (WorldHud:132) e, no Focus, 'Ápice da Muralha', 'Ápice da Fúria', 'Teia Protetora' e 'Garra Afiada'. |
| mundo-9 | sumiu | Cards.Notes tem as 20 linhas e MenuAlbum:75 mostra CADERNO DO TITO. A linha da Bolha mudou para não estragar a cena da Mara. |
| mundo-10 | em parte | As três falas foram trocadas. Mas 'A forja apagou' agora contradiz quem já fez a ruína lutando ou conversando: o desfecho diz 'o fogo voltou' ou 'se ergueu mais alto do que nunca', e Consequences.builders.ruina acende fogo lá. Frase nova em frases.md. |
| mundo-11 | sumiu | Story.luau: lagoa.search, lagoa.hunt, ruina.intro, search, ready, hunt e os finais estão no jeito solto ('Vai lá e me diz por quê. Leva um casaco'). O narrador continua formal. |
| mundo-12 | em parte | Os finais, 'ready' e o hello já mandam pose, e a tela usa (StoryController:221). Mas StoryService faz text = L(ct.intro), L(ct.search) e L(ct.hunt), sem pose. Na foto tela_conversa, a primeira conversa do jogo, a Mara acena contente enquanto diz que algo chama de noite com a voz dela. |
| frases.md (15 ao acaso) | sumiu | 15 conferidas: todas entraram. 8 iguais (abertura, fim do filme, boss2, besta, 'Vou ouvir essa voz', 'Nome errado', 'você é lenha', Redemunho), 6 mudadas para melhor (sino, sapo, ciúme da chama, 'Com respeito', Aperto de Mão, Bolha) e 1 que criou contradição (boss1). |

## Defeitos de agora
### mundo2-1. Tempestade sem raio e sem trovão, e os três moradores comentam o trovão (P)
* **Linha:** Luz: 4 horários e 3 climas, cada um com clima emocional próprio (e som do ambiente)
* **Errado:** A Mara diz 'Trovão espanta peixe', o Tito conta 'três segundos' e a Dona Brasa reclama que ele 'bate fora do ritmo'. No mapa não há nenhum trovão nem clarão. A tempestade parece só uma chuva mais escura.
* **Prova:** Folha doze: a linha da chuva e a da tempestade quase não se distinguem. WeatherController só muda gotas e vento, Ambience só sobe volume. A busca por trovão, thunder e raio só acha a arena de Raio e o som 'rumble', que já existe em Sfx.luau:27.
* **Conserto:** Em WeatherController.start, um laço: com Weather == 'Storm' e sem o atributo Arena, a cada 8 a 15 s um clarão no céu (ColorCorrectionEffect próprio, Brightness 0 a 0,18 em 0,08 s, volta em 0,5 s) e, 1 a 3 s depois, Sfx.play('rumble', 0.1, 0.8, 0.8). O atraso faz a conta do Tito ser verdade. Primeiro raio 2 s depois de a tempestade começar. Com Menos clarão, só o som.
* **Arquivos:** C:/cardsParry/.obra/critica2_codigo/StarterPlayer/StarterPlayerScripts/Controllers/WeatherController.luau
* **Risco:** Baixo. Um clarão por vez, longe do limite de 3 por segundo. Nunca durante luta, porque o som se parece com o rugido do Chefe.

### mundo2-2. A subida do Pico da Tormenta é um gramado verde com flores (M)
* **Linha:** O mapa guia a pessoa e cada região tem cara própria
* **Errado:** A trilha para o último Chefe passa por grama verde viva, com florzinhas, e cinco cata-ventos quase iguais. O cinza do pico só começa no fim e entra com um canto reto. A cena de chegada fala de neve que cai para cima, e não existe neve no mapa.
* **Prova:** marcos2, fotos 517, 520 e 523 (recorte em C:/cardsParry/.obra/achados/critica2/mundo/recortes.jpg). World.biome: 'peak' é um círculo de raio 74 em (-290, -270); de x -107 a -216 a trilha é 'grass'. Busca por neve: só as montanhas do fundo e a arena.
* **Conserto:** Em World.biome, logo depois da linha do 'peak': if near(x, z, -200, -242) < 62 + n then return 'peak' end. Chão, grama e árvores já leem o biome e viram cinza e secos, com um trecho verde de passagem perto das ruínas. Em WeatherController, um emissor preso à câmera: perto de (-290, -270), a menos de 130, 20 flocos brancos por segundo subindo (velocidade 4, vida de 4 s; metade com Menos efeitos). Aí a frase da neve vira verdade.
* **Arquivos:** C:/cardsParry/.obra/critica2_codigo/ReplicatedStorage/Shared/Configs/World.luau, C:/cardsParry/.obra/critica2_codigo/StarterPlayer/StarterPlayerScripts/Controllers/WeatherController.luau
* **Risco:** Médio: mudar o bioma muda o sorteio de árvores do mapa inteiro. Rodar R2_mapa e B2_mapa e olhar a trilha. As fotos são das 02h43; o chão não mudou depois disso.

### mundo2-3. Placas e portal somem de noite (P)
* **Linha:** O mapa guia a pessoa e cada região tem cara própria
* **Errado:** De noite, as letras marrons escuras ficam sobre madeira escura. 'Pico da Tormenta' e 'VILA DO LUME' não dão para ler do meio da praça, que é onde a pessoa decide o caminho.
* **Prova:** mapa_noite e vila_noite_depois_da_derrota: a placa ao lado da casa azul e os dois portais (ampliados em mundo/recortes.jpg). Kit.luau:193 e 194 e Village.luau, gate: TextColor3 58,36,34 com LightInfluence 0.8.
* **Conserto:** Nas duas funções: TextColor3 = rgb(255, 238, 204), TextStrokeColor3 = rgb(58, 36, 34), TextStrokeTransparency = 0.1 e LightInfluence = 0.25. A letra clara com contorno escuro serve de dia e de noite.
* **Arquivos:** C:/cardsParry/.obra/critica2_codigo/ServerScriptService/Server/Map/Kit.luau, C:/cardsParry/.obra/critica2_codigo/ServerScriptService/Server/Map/Village.luau
* **Risco:** Baixo. Olhar uma placa de dia para confirmar o contorno sobre a madeira clara.

### mundo2-4. Dona Brasa martela sem som, e a chuva não muda o que ninguém faz (P)
* **Linha:** NPC: reage ao que você fez, tem rotina e uma mania que se lembra
* **Errado:** O martelo desce na bigorna em silêncio, ao lado do jogador. Na chuva, o Tito diz 'O caderno está embaixo da camisa' e, fechada a conversa, continua escrevendo nele a céu aberto.
* **Prova:** StoryController.duty só olha Doing, nunca Weather. Nenhum som é tocado no golpe: a busca por metal.mp3 nas telas só acha o 'já!' da luta e o ferreiro de pedra da noite (Ambience:49).
* **Conserto:** Em duty: se id == 'tito' e Weather for Rain ou Storm, devolver 'idle' no lugar de 'write'. Em animateNpcs: com id == 'brasa' e pose 'forge', quando o quadro atual passa a ser um 'strike' vindo de um 'forge', tocar um som metálico baixo (metal.mp3, tom 0,8 com variação de 8%, volume 0,25 caindo até zero a 40 studs, mudo em luta e em cena).
* **Arquivos:** C:/cardsParry/.obra/critica2_codigo/StarterPlayer/StarterPlayerScripts/Controllers/StoryController.luau, C:/cardsParry/.obra/critica2_codigo/StarterPlayer/StarterPlayerScripts/Lib/Sfx.luau
* **Risco:** Baixo. O tom precisa ser mais grave que o 'já!' da luta (1,35), para ninguém confundir com o aviso.

### mundo2-5. A Campina Clara é o lugar mais escuro do mapa de noite (P)
* **Linha:** Luz: 4 horários e 3 climas (e cenário parado)
* **Errado:** A área dos primeiros níveis não tem nenhum lampião depois da vila. De noite a trilha vira um roxo quase igual ao verde escuro. Os pássaros param, as folhas caem de 5 para 1 por segundo e nada entra no lugar.
* **Prova:** m3.jpg, fotos 544 a 625: um minuto no mesmo ponto, a trilha mal se vê. K.lamp só é chamado na vila, no cais, na mata e na subida do pico; nenhum na trilha { 8, 40 } a { 30, 120 }.
* **Conserto:** Em Wilds.meadow: K.lamp(root, Vector3.new(19, 0.4, 72), Vector3.new(14, 0, 72)) e K.lamp(root, Vector3.new(34, 0.4, 104), Vector3.new(28, 0, 104)). Em AmbientLife, um segundo emissor com Rate 4 só de noite, sem chuva, na Campina e na Mata: vaga-lume (pontinho amarelo de 0,25, LightEmission 1, vida de 5 s, some e volta).
* **Arquivos:** C:/cardsParry/.obra/critica2_codigo/ServerScriptService/Server/Map/Wilds.luau, C:/cardsParry/.obra/critica2_codigo/StarterPlayer/StarterPlayerScripts/Controllers/AmbientLife.luau
* **Risco:** Baixo: duas luzes a mais. Conferir se o poste não cai em cima do balanço ou do feno.

### mundo2-6. A história da forja se contradiz por outro lado, e outras frases tropeçam (P)
* **Linha:** Texto: curto, com personalidade, sem frase que serviria em qualquer jogo
* **Errado:** Quem reacendeu a forja ouve, na chegada ao Chefe, 'A forja apagou'. O Tito diz 'não posso sair de noite' sentado na fogueira de noite. Seu Bento manda 'Apare', palavra que nenhuma outra tela usa. Em inglês, o 3º Chefe é 'Crowned Storm' no nome e 'Stormcrown' na cena e na carta.
* **Prova:** Story.luau: ruina.endings.fight.done e talk.done contra Cutscenes.boss1[1]; tito.quests[2].ask contra a rotina (fogueira das 18h30 às 23h). Road.luau:76. Enemies.luau:46.
* **Conserto:** Colar as 14 linhas de C:/cardsParry/.obra/achados/critica2/mundo/frases.md (arquivo, chave, antes, depois, nas duas línguas).
* **Arquivos:** C:/cardsParry/.obra/critica2_codigo/ReplicatedStorage/Shared/Configs/Story.luau, C:/cardsParry/.obra/critica2_codigo/ReplicatedStorage/Shared/Configs/Road.luau, C:/cardsParry/.obra/critica2_codigo/ReplicatedStorage/Shared/Configs/Enemies.luau, C:/cardsParry/.obra/critica2_codigo/ReplicatedStorage/Shared/Logic/Focus.luau, C:/cardsParry/.obra/critica2_codigo/StarterPlayer/StarterPlayerScripts/Controllers/WorldHud.luau
* **Risco:** Quase nenhum. Testes que procuram os textos antigos (R2_objetivo, b1_textos) podem precisar da frase nova.

### mundo2-7. Na primeira conversa do jogo a Mara acena contente falando de uma voz que assombra (P)
* **Linha:** NPC: reage ao que você fez (rosto na conversa)
* **Errado:** As falas de começo, de busca e de caçada dos três contratos usam sempre o aceno de boca aberta, porque o servidor ignora a pose nelas. Justamente a primeira conversa ficou com o rosto errado.
* **Prova:** tela_conversa: mão levantada enquanto diz 'De noite ele chama, e a voz parece a minha'. StoryService, view(): text = L(ct.intro, pl), L(ct.search, pl) e L(ct.hunt, pl), sem passar por say(), que é quem leva a pose.
* **Conserto:** Trocar as três linhas por say(ct.intro), say(ct.search) e say(ct.hunt). Em Story.luau, pôr pose = 'look' em lagoa.intro, lagoa.hunt, ruina.intro e lagoa.endings.capture.after.
* **Arquivos:** C:/cardsParry/.obra/critica2_codigo/ServerScriptService/Server/Plugins/StoryService.luau, C:/cardsParry/.obra/critica2_codigo/ReplicatedStorage/Shared/Configs/Story.luau
* **Risco:** Quase nenhum: a pose já existe e já é usada em 'ready'.

### mundo2-8. O jogador anda em cima da lagoa como se fosse chão, e o nome do lugar se mistura com o da criatura (P)
* **Linha:** Esta tela parece feita para este jogo?
* **Errado:** A pessoa pisa na água azul da lagoa sem afundar, sem respingo e sem som, enquanto uma poça de chuva respinga. E, ao entrar numa área, 'Geodo Nv 6' aparece no meio de 'Mata Funda' e 'Criaturas nível 3 a 6'.
* **Prova:** vila10b, foto 2241: o Treinador em pé sobre a faixa de água. Village.pond pinta a água a 0,5, sem parte sólida, com o chão sólido a 0,45; WetGround só respinga em W.Puddles. Nome misturado: marcos2, foto 533 (recorte em mundo/recortes.jpg); a faixa do nome tem 35% de transparência (WorldHud, zone).
* **Conserto:** Em WetGround.start, no laço de quem anda, fora do 'if wet <= 0': a menos de 19 do centro de W.Pond, com altura de chão (não no cais) e andando a mais de 4, usar o mesmo Fx.burst e o mesmo Sfx 'step' da poça. Em WorldHud.banner: BackgroundTransparency de 0.35 para 0.12 no zone.
* **Arquivos:** C:/cardsParry/.obra/critica2_codigo/StarterPlayer/StarterPlayerScripts/Controllers/WetGround.luau, C:/cardsParry/.obra/critica2_codigo/StarterPlayer/StarterPlayerScripts/Controllers/WorldHud.luau
* **Risco:** Baixo. Conferir que no cais não respinga.

## Não conferido
Bandeirinha na frente da Dona Brasa: aparece em vila10 (07h18 a 07h20), mas o conserto entrou no código às 07h31 e não há foto do mapa de dia com ela depois disso; li o código e parece certo. O volta2 não tinha nenhuma foto no mapa até as 07h46 (só lutas), então as regiões fora da vila foram julgadas por fotos das 02h40 às 02h47, com o mesmo código de chão e de marcos. A folha doze é das 02h29, antes da noite mais clara. Fim de tarde (16h às 17h54): os 12 casos fotografaram 18h12, que já é noite no código, então não vi o entardecer. Não vi em foto a Toca Funda, o Pico por dentro, a fogueira da Mata, as pessoas da estrada, as consequências tardias, as cenas de amizade, nem uma fala de chegada nova. Não vi foto em inglês: julguei o inglês só pelo texto. Não ouvi som nem música. Não medi desempenho dos consertos propostos. Rodei na bancada R2_mapa (8274 peças, 0 falhas de peça solta ou escondida), B2_mapa (50 conferidos, 0 falhas) e N2_vivos (45 ok).
