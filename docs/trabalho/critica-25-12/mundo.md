# Crítico: mundo

## Notas
* **NPC reage ao que você fez, tem rotina e uma mania que se lembra: 5.5** A mania existe no texto (Mara com duas varas, Tito com o caderno, Dona Brasa com a sopa e a espada sem dono) e eles lembram o final do contrato e o passado. Mas a fala de chegada é a mesma para sempre e, no mapa, ninguém pesca, escreve, bate ferro nem senta. FALTA: Fala de chegada que muda com derrota, Chefe vencido, chuva, noite, nível e carta da frente (30 falas prontas em frases.md), e a mania desenhada no lugar onde cada um fica.
* **Texto curto, com personalidade, sem frase que serviria em qualquer jogo: 7.5** Pistas, cenas de amizade, 1 e 20 no dado e encontros na estrada são muito bons nas duas línguas. O que derruba são os textos mais repetidos: boas-vindas, objetivo, botões de contrato, falha no dado e os 10 nomes de técnica para 20 cartas. FALTA: Trocar as frases genéricas do bloco 1, dar nome próprio às 40 técnicas, pôr uma linha por criatura no Álbum e acertar a voz da Mara e da Dona Brasa no português.
* **Boss: cada fase muda o ritmo do Parry, a música e a arena, e ensina antes de cobrar: 6** A cena de virada é ótima e as arenas dos Chefes 1 e 3 mudam de verdade. Mas a pausa entre golpes quase não muda (Chefe 2: 750, 754 e 753 ms; Chefe 3: 700, 700 e 694 ms), a toca parece igual nas três fases e nada mostra o golpe novo antes de ele machucar. FALTA: Um desenho de ritmo por fase, um primeiro combo de demonstração em cada fase com golpe novo, aviso escrito do golpe segurado e da finta, e a toca se fechando.
* **Música muda com a luta: calma, tensão, vida baixa, virada, vitória: 7.5** Calma por lugar, covil, luta, vida baixa (abafa e bate o coração), vitória e derrota existem, e o Estilo soma camadas. Mas a música do Chefe dá a volta em 19 segundos, é a mesma melodia para os três, a fase só sobe um tom, e a virada não tem som próprio. FALTA: Uma parte nova por fase (partitura pronta) e um momento musical quando a pessoa sai da vida baixa. Nota dada pela leitura da partitura e do código, sem ouvir.

## Defeitos

### mundo-1. O morador diz sempre a mesma frase quando você chega (M)
Linha: NPC reage ao que você fez, tem rotina e uma mania que se lembra
Errado: Depois do contrato, a Mara abre toda conversa do resto do jogo com a mesma linha ("Ontem de noite a água riu. Eu juro!"). O mesmo vale para o Tito e a Dona Brasa. Ninguém comenta que você perdeu, venceu um Chefe, chegou na chuva, chegou de madrugada, subiu de nível ou traz uma carta de Fogo na frente. A primeira linha é a mais lida e a que menos muda.
Prova: StoryService.luau:120 usa n.greet e :160 usa e.after, sem olhar mais nada. Uma busca por Weather, Clock e bossWins no código das conversas não acha uso nas falas. Night só serve à missão do moinho, em Story/Friend.tick. As conversas soltas são 4 por pessoa, em rodízio (Friend.luau, talks % #list).
Conserto: Em Configs/Story, criar Npcs[x].hello com as 10 falas por morador do bloco 2 de frases.md. Em Logic/StoryRules, criar R.hello(npc, ctx, last), que devolve a primeira fala que serve e não foi a última. ctx leva: perdeu a última luta de Chefe (stats.bossLosses maior que 0), bossWins, Weather, routine(clock), elemento da carta da frente e nível. No view(), a fala entra só quando não há contrato para aceitar, decidir ou caçar. A linha "after" aparece uma vez antes. Guardar a última fala e os Chefes já comentados em friendship[npc] e declarar os campos em PlayerSchema:173.
Arquivos: C:/cardsParry/.obra/critica/ReplicatedStorage/Shared/Configs/Story.luau, C:/cardsParry/.obra/critica/ReplicatedStorage/Shared/Logic/StoryRules.luau, C:/cardsParry/.obra/critica/ServerScriptService/Server/Plugins/StoryService.luau, C:/cardsParry/.obra/critica/ReplicatedStorage/Shared/Logic/PlayerSchema.luau, C:/cardsParry/.obra/achados/critica/mundo/frases.md
Risco: Baixo. Mexe no save só com campos opcionais. Cuidado para não cobrir a fala que oferece contrato.

### mundo-2. A mania só existe no texto: no mapa os três ficam parados respirando (M)
Linha: NPC reage ao que você fez, tem rotina e uma mania que se lembra
Errado: A Mara diz que traz duas varas todo dia, mas não há vara nenhuma no cais. A câmera da cena "Duas canecas" aponta para lá e não há canecas. O Tito não escreve, a Dona Brasa não bate ferro e, na fogueira, os três ficam em pé. De longe não dá para dizer o que cada um faz da vida.
Prova: WorldLife.luau:93 grava o atributo "Doing" (trabalho, fogueira, casa) com o comentário "as telas leem", mas nenhuma tela lê: a busca por "Doing" só acha essa linha. StoryController.animateNpcs só usa idle, walk, look e talk. Village.luau:195 a 226 monta cais, barco, juncos e pistas, sem varas. A busca por vara, caneca, caderno e panela no mapa não acha nada.
Conserto: 1) Em animateNpcs, ler Doing. "fire" usa an:setBase("sit"), gesto que já existe em WorldPoses. "work" toca o gesto próprio a cada 4 a 7 s quando ninguém conversa. 2) Em WorldPoses, três gestos com desenhos que já existem: fish (aim parado, puxão, volta), write (kneel com inclinação curta) e forge (aim, fire, volta, com faísca). 3) Em Village.luau, duas varas de blocos fincadas em (-44, 1.7, 43) e (-41, 1.7, 43), linha na água e dois blocos de caneca. Na forja, uma panela com fumaça.
Arquivos: C:/cardsParry/.obra/critica/StarterPlayer/StarterPlayerScripts/Controllers/StoryController.luau, C:/cardsParry/.obra/critica/StarterPlayer/StarterPlayerScripts/Lib/WorldPoses.luau, C:/cardsParry/.obra/critica/ServerScriptService/Server/Map/Village.luau
Risco: Baixo. Ao começar a conversa ou a andar, a base precisa voltar para idle, senão ele anda sentado.

### mundo-3. A fase nova do Chefe não muda o ritmo do Parry (P)
Linha: Boss: cada fase muda o ritmo do Parry, a música e a arena, e ensina antes de cobrar
Errado: A fala diz "Agora é no ritmo do martelo!" ou "Olho do furacão!", mas o dedo continua no mesmo compasso. Só o combo fica um golpe mais comprido. As fases também repetem combos da anterior: no Chefe 1, um em cada três combos da fase 2 é da fase 1.
Prova: Média calculada em Enemies.luau, fases 1, 2 e 3. Chefe 2: pausa de 750, 754 e 753 ms. Chefe 3: 700, 700 e 694 ms. Chefe 1: 880, 800 e 718 ms, só 10% no tempo real entre impactos, porque cada golpe soma 650 ms de preparo (Pattern.build). Golpes por combo: Chefe 2 com 3,3, 3,7 e 4,3; Chefe 3 com 4,3, 5,0 e 5,7.
Conserto: Trocar os dados como no bloco 6 de frases.md. Chefe 1: pausa longa, golpe segurado, martelo a 500 ms. Chefe 2: fintas, passo duplo (dois colados, 1,5 s de silêncio, dois colados), bote que acelera. Chefe 3: vento que finge, rajada de três, e o olho (um golpe, 2 s de silêncio, cinco colados). Cada fase usa só os combos dela. Os tamanhos respeitam Combat_spec (2 a 4, 3 a 5, 4 a 6 golpes).
Arquivos: C:/cardsParry/.obra/critica/ReplicatedStorage/Shared/Configs/Enemies.luau, C:/cardsParry/.obra/achados/critica/mundo/frases.md
Risco: Médio: muda a dificuldade. Rodar 100 lutas por perfil nos três Chefes e a prova de olhos fechados (Luta_spec) antes de aceitar.

### mundo-4. O Chefe cobra o golpe novo sem mostrar antes, e o quadrado laranja nunca é explicado (M)
Linha: Boss: cada fase muda o ritmo do Parry, a música e a arena, e ensina antes de cobrar
Errado: No Chefe 1, fase 2, o primeiro golpe segurado pode vir no meio de um combo, já machucando. No Chefe 2, a finta e o golpe segurado podem vir juntos já no primeiro turno. O losango roxo tem aviso escrito. O quadrado laranja (golpe segurado) e a finta não têm nenhum aviso na hora, e nenhuma dica do jogo diz o que é o quadrado laranja.
Prova: CombatService.luau:906 e 907 sorteia qualquer combo da fase, inclusive no primeiro turno dela. CombatController.warnHit (1049 a 1066) só escreve para name == "special". As dicas de ResultPanel (TIPS e WHY), do Loader e da aula (Coach) não citam o golpe segurado, e a busca por "laranja" nos textos não acha nada.
Conserto: Pôr um campo first (lista de golpes, fora de combos) em cada fase que traz golpe novo e, em pickCombo, usá-lo no primeiro ataque daquela fase (código no bloco 6 de frases.md). Nesse primeiro combo, meio dano. Em warnHit, nas duas primeiras vezes da sessão: hold mostra "ELE SEGURA O GOLPE! Quadrado laranja: espere o clarão." / "HOLDING THE HIT! Orange square: wait for the flash.", e unfake mostra "FINTA! Sem clarão, não aperte." / "FEINT! No flash, no press."
Arquivos: C:/cardsParry/.obra/critica/ReplicatedStorage/Shared/Configs/Enemies.luau, C:/cardsParry/.obra/critica/ServerScriptService/Server/Plugins/CombatService.luau, C:/cardsParry/.obra/critica/StarterPlayer/StarterPlayerScripts/Controllers/CombatController.luau
Risco: Baixo. A frase precisa sair da tela antes do impacto e não cobrir o corpo do Chefe. Conferir na Memória do Dia, que usa os mesmos combos para todos.

### mundo-5. Vinte cartas dividem dez nomes de técnica (P)
Linha: Texto curto, com personalidade, sem frase que serviria em qualquer jogo
Errado: A raposa de brasa, a gota espadachim, o passarinho e a mandrágora usam os mesmos "Corte" e "Estocada Dupla". A água-viva solta "Explosão", e o golem e a tartaruga usam "Investida". O nome salta na tela a cada técnica e nunca diz quem bateu. São as palavras mais lidas da luta e serviriam em qualquer jogo.
Prova: Cards.luau, tabela classTechs: 5 classes com 2 nomes cada, copiados no laço para as 20 espécies. Foto 170 (voltafotos): "Estocada Dupla" escrito sobre a Raiz.
Conserto: Pôr em Cards.luau a tabela techNames com os 40 nomes nas duas línguas (bloco 4 de frases.md; ex.: Brasinha com "Rabo de Fogo" e "Dois Botes", Tocaia com "Chão Falso" e "Bocada") e ler dela no laço que monta techs. id, AP, força e tipo não mudam.
Arquivos: C:/cardsParry/.obra/critica/ReplicatedStorage/Shared/Configs/Cards.luau, C:/cardsParry/.obra/achados/critica/mundo/frases.md
Risco: Quase nenhum: o combate usa índice e id. Conferir se nome de até 17 letras cabe no botão em 667 px com letra grande.

### mundo-6. A toca do Chefe 2 é a mesma do começo ao fim (M)
Linha: Boss: cada fase muda o ritmo do Parry, a música e a arena, e ensina antes de cobrar
Errado: Na forja, a boca abre e o céu vira fogo. No pico, a tempestade chega. Na toca, as costelas, o chão, os cogumelos e a cor são iguais nas três fases. Só surgem uns pares de olhos amarelos pequenos no alto e umas pedras. É o Chefe em que o robô iniciante mais demorou, então é a arena que mais se vê.
Prova: Fotos 104 (fase 1), 142 (fase 2) e 170 (fase 3), lado a lado em mundo/fases2.jpg, contra 3274, 3287 e 3295 (forja) e 1780, 1848 e 1904 (pico). BossArena.luau, make.tocaia: o laço de cada quadro só mexe nos olhos e nas pedrinhas.
Conserto: Em make.tocaia, guardar as costelas, os dentes do teto e os cogumelos em listas e mover por fase, com a mesma suavização da forja (open). Fase 2: as costelas inclinam 12 graus para dentro, os dentes do teto descem 5 studs e os cogumelos caem para metade da luz. Fase 3: as costelas inclinam 24 graus, os dentes descem 10, os cogumelos apagam e um brilho vermelho de garganta acende no fundo (z -90). O jogador percebe que está dentro da boca, e a fala "O chão está com fome" passa a ser verdade.
Arquivos: C:/cardsParry/.obra/critica/StarterPlayer/StarterPlayerScripts/Lib/BossArena.luau
Risco: Médio: são cerca de 48 blocos de costela. Mover só durante os 2 s da virada, não o tempo todo, para o celular. O fundo não pode clarear a ponto de esconder o aviso do golpe.

### mundo-7. A música do Chefe dá a volta em 19 segundos e é a mesma nos três (M)
Linha: Música muda com a luta: calma, tensão, vida baixa, virada, vitória
Errado: Uma luta de Chefe dura de 3 a 8 minutos e o tema tem 12 compassos: a mesma melodia passa de 10 a 25 vezes. Os três Chefes tocam essa melodia, só com tom, passo e baixo diferentes. A fase nova sobe um tom, acelera 6% e soma um tambor, sem nenhuma parte nova. E sair da vida baixa não tem som próprio: o abafado só some.
Prova: Songs.luau: S.boss tem 12 compassos de 8 colcheias a 0,195 s, 18,7 s por volta (Chefe 2: 21 s; Chefe 3: 17 s). Music.luau:play usa up = key + (stage - 1) * 2, songNow devolve sempre Songs.boss, e setLife só liga e desliga "low".
Conserto: Pôr em Songs as partes S.boss2 e S.boss3 já escritas no bloco 7 de frases.md (16 compassos, todos somando 8, sobre o mesmo motivo). songNow alterna a parte da fase com o tema, o que leva a volta a uns 31 s, e setStage zera at para a parte entrar junto com o rugido. Virada: quando a vida passa de volta dos 30%, 4 compassos com a oitava de cima e o prato cheio.
Arquivos: C:/cardsParry/.obra/critica/StarterPlayer/StarterPlayerScripts/Lib/Songs.luau, C:/cardsParry/.obra/critica/StarterPlayer/StarterPlayerScripts/Controllers/Music.luau, C:/cardsParry/.obra/achados/critica/mundo/frases.md
Risco: Baixo. Rodar bancada/musica. As partes novas foram conferidas só na conta dos compassos: alguém precisa ouvir.

### mundo-8. Frases de qualquer jogo nos momentos que todo mundo vê (M)
Linha: Texto curto, com personalidade, sem frase que serviria em qualquer jogo
Errado: A primeira frase depois do filme é "Bem-vindo à Vila do Lume! Siga a seta: alguém precisa de você." O filme fecha com "Você é um Treinador. Proteja-os." O objetivo diz "Precisam de você" e "Fique mais forte". Os botões dizem "Aceitar contrato" e "Posso ajudar em algo?". Errar o dado diz "Falhou. Outro caminho se abre: a luta." nos três contratos, e "Volte no nível 3" vem entre parênteses, fora da voz do morador.
Prova: IntroController.luau:149 e 416; WorldHud.luau:101, 117 e 121; StoryService.luau:36, 133 e 138; Story/Friend.luau:36; Story.Narrator.ready; Gear.Weapons.*.desc; nomes do Focus em Logic/Focus.luau:12 e 22 a 26 ("Cataclismo", "Hino de Guerra", "Guarda de Mil Lâminas"). A janela da conversa foi vista na bancada (R4_foto, cena conversa).
Conserto: Usar a tabela do bloco 1 de frases.md, com antes e depois nas duas línguas. Exemplos: "Vila do Lume. Siga a seta: a Mara trouxe duas varas hoje."; "Você é Treinador. Lembre deles."; botão do Tito "Eu acredito em você"; falha da forja "Nome errado. A armadura se levantou." Os campos hook, yes, enough e failed vão em cada contrato, e offer e soonLevel em cada morador, com o texto de hoje como reserva.
Arquivos: C:/cardsParry/.obra/critica/ReplicatedStorage/Shared/Configs/Story.luau, C:/cardsParry/.obra/critica/ServerScriptService/Server/Plugins/StoryService.luau, C:/cardsParry/.obra/critica/ServerScriptService/Server/Story/Friend.luau, C:/cardsParry/.obra/critica/StarterPlayer/StarterPlayerScripts/Controllers/IntroController.luau, C:/cardsParry/.obra/critica/StarterPlayer/StarterPlayerScripts/Controllers/WorldHud.luau, C:/cardsParry/.obra/critica/ReplicatedStorage/Shared/Configs/Gear.luau, C:/cardsParry/.obra/critica/ReplicatedStorage/Shared/Logic/Focus.luau, C:/cardsParry/.obra/achados/critica/mundo/frases.md
Risco: Baixo. O botão de contrato precisa manter "Aceitar contrato" na segunda linha pequena, para ninguém ficar sem saber o que aceita.

### mundo-9. O Álbum não conta nada sobre quem são as 20 criaturas (P)
Linha: Texto curto, com personalidade, sem frase que serviria em qualquer jogo
Errado: Num jogo sobre lembrar dos esquecidos, a página da criatura mostra fraqueza, ritmo, onde achar e chance de prêmio. No campo "SUA HISTÓRIA" está "Você já registrou 3 vezes". Não há uma linha que faça gostar da carta. Capturar não ensina nada sobre ela.
Prova: MenuAlbum.luau, função detail (linhas 47 a 81). Cards.luau não tem nenhum campo de descrição por espécie.
Conserto: Pôr Cards.Notes com as 20 linhas do bloco 5 de frases.md, escritas como o caderno do Tito (ex.: Redemunho "Engoliu meu lápis. Devolveu apontado."). Em detail, depois do ritmo e só com got > 0: K.fact(l, "star", L("CADERNO DO TITO", "TITO'S NOTEBOOK"), nm(Cards.Notes[id])). A mania dele passa a acompanhar o jogo inteiro.
Arquivos: C:/cardsParry/.obra/critica/ReplicatedStorage/Shared/Configs/Cards.luau, C:/cardsParry/.obra/critica/StarterPlayer/StarterPlayerScripts/Lib/MenuAlbum.luau, C:/cardsParry/.obra/achados/critica/mundo/frases.md
Risco: Nenhum na regra. A lista já rola, então cabe mais uma linha.

### mundo-10. A história da forja se contradiz (P)
Linha: Texto curto, com personalidade, sem frase que serviria em qualquer jogo
Errado: A Dona Brasa manda você às ruínas porque a forja "apagou. Séculos acesa, e apagou". Ali perto, a apresentação do primeiro Chefe diz "Nas ruínas, um calor que não passa há séculos". O jogador lê as duas na mesma hora do jogo. Além disso, a imagem "prende a respiração" aparece duas vezes: na lagoa (20 no dado) e na chegada ao pico.
Prova: Story.luau, Contracts.ruina.intro (nível 5) e Cutscenes.boss1[1] (Chefe de nível 5, na Clareira das Ruínas). Contracts.lagoa.nat20.scene[1] e Cutscenes.boss3[1].
Conserto: boss1[1]: "A forja apagou. O calor não: mudou de lugar." / "The forge went out. The heat did not: it moved." Assim as duas falas se explicam. boss2[2]: "Ela dorme em cima dos nomes. Por isso ninguém acha." / "It sleeps on top of the names. That's why nobody finds them." boss3[1]: "No pico, até a neve cai para cima." / "On the peak, even the snow falls upward."
Arquivos: C:/cardsParry/.obra/critica/ReplicatedStorage/Shared/Configs/Story.luau
Risco: Nenhum. Vale para qualquer final do contrato da ruína.

### mundo-11. Mara e Dona Brasa trocam de jeito de falar no português (P)
Linha: Texto curto, com personalidade, sem frase que serviria em qualquer jogo
Errado: Nos pedidos de amizade elas falam solto ("Volta lá", "Traz um no deck", "Usa no peito"). Nos contratos, a mesma pessoa fica formal ("Vá lá e me diga por quê. Leve um casaco", "Olhe direito", "Bata firme", "Vá com calma, por favor"). Numa mesma visita parecem duas pessoas. O Tito não tem esse problema.
Prova: Story.luau: ruina.intro, search, ready e hunt contra Npcs.brasa.quests[1].wait ("Volta lá"); lagoa.search e hunt contra Npcs.mara.quests[2].ask ("Faz um Chá... e vem aqui").
Conserto: Trocar as 11 linhas do bloco 3 de frases.md pela forma solta. Ex.: "Vai lá e me diz por quê. Leva um casaco." O narrador continua formal, e isso ajuda a separar as vozes. O inglês não muda.
Arquivos: C:/cardsParry/.obra/critica/ReplicatedStorage/Shared/Configs/Story.luau, C:/cardsParry/.obra/achados/critica/mundo/frases.md
Risco: Nenhum.

### mundo-12. O rosto na conversa acena de boca aberta em toda fala, até nas tristes (P)
Linha: NPC reage ao que você fez, tem rotina e uma mania que se lembra
Errado: O retrato ao lado do texto usa sempre o mesmo gesto, mão levantada e boca aberta. A Mara acena enquanto diz "deixo uma lamparina no cais. Vai que ela volta...", e o Tito acena em "Ficou quieto demais". A escolha pesa no texto e o rosto não sabe disso.
Prova: StoryController.showView chama sempre C.face:play("talk"), sem ler nada da fala. Bancada R4_foto 844x390, cenas conversa, decide e decide_brasa: o mesmo gesto nas três. As cenas de amizade já têm pose por fala; a janela, não.
Conserto: Aceitar pose na fala (em endings.*.after, ready e nas falas hello), mandar em StoryView e tocar C.face:play(v.pose or "talk"). Usar "down" nos finais fight da lagoa e do vento, "look" em ready, "victory" no final talk do vento e "fear" na fala storm do Tito. Todas essas poses já existem.
Arquivos: C:/cardsParry/.obra/critica/StarterPlayer/StarterPlayerScripts/Controllers/StoryController.luau, C:/cardsParry/.obra/critica/ServerScriptService/Server/Plugins/StoryService.luau, C:/cardsParry/.obra/critica/ReplicatedStorage/Shared/Configs/Story.luau
Risco: Baixo. Conferir se a pose "down" cabe no quadro de 124 px sem cortar a cabeça.

## Não conferiu
Não ouvi a música: a nota e o defeito vêm da partitura e do código, e as duas partes novas foram conferidas só na conta dos compassos. Não vi os moradores no mapa em foto do Studio: as folhas que abri são quase todas de luta. \"Parados\" e \"sem varas\" vêm do código das telas e do mapa. Não vi em foto as frases dos encontros na estrada, as consequências tardias, as cenas de 1 e de 20 nem a virada da história; só li os textos. Não medi o efeito dos combos novos na dificuldade: é preciso rodar os robôs antes de aceitar. Não li o texto interno das telas de teste (ParryLab, TestPanel). A pasta voltafotos2 ainda estava gravando e não usei fotos dela. As frases prontas estão em C:/cardsParry/.obra/achados/critica/mundo/frases.md; as folhas de fotos usadas (fases2.jpg, cena.jpg, b1.jpg, b2.jpg, b3.jpg) estão na mesma pasta.