# Crítico: luta

## Notas
* **Quadros de cada animação: 7.5** O Treinador tem de 6 a 12 quadros por ação, com antecipação, golpe e volta de verdade, e o corpo muda de pose. As criaturas e os Chefes usam um desenho só, que inclina, estica e troca o olho. Nas folhas, o ataque do Forjão tem as garras e a boca paradas. FALTA: Os três Chefes precisam de um desenho próprio de preparo e de golpe (garras no alto, boca aberta).
* **Estados do personagem: 8** São 16 estados, com cansaço, medo, tontura, susto e vitória, todos legíveis. A queda é a exceção: o Treinador fica de lado, com a cabeça no ar e apoiado em um pé. A carta aliada não reage à derrota. FALTA: Queda deitada no chão e carta triste na derrota.
* **Silhueta: 8.5** Montei a sombra das 20 espécies: 17 se reconhecem na hora. Os Chefes são os mais fortes do jogo. FALTA: A sombra do Geodo é uma bola com um calombo, porque os três cristais se juntam. Bolha e Redemunho também são manchas. Falta abrir vãos entre os cristais do Geodo.
* **Parry: 8** Tem parada de tempo, anel, faíscas, empurrão de câmera, carta que avança e inimigo que recua. A foto 61 da pasta de 1 segundo é a melhor do jogo. No combo do Chefe, o corpo branco, o aviso escondido e o texto velho atrapalham o golpe seguinte. FALTA: Consertar o clarão no Chefe, o texto que fica do golpe anterior e o painel em cima do aviso.
* **Cenário parado (5 coisas se mexendo): 7** Comparei fotos vizinhas com a câmera quase parada. Na arena de vento mexem copas, partículas, fogo e runas. Na de fogo (fotos 1189 a 1191) só 7,4% da tela muda: a chama do braseiro, as fagulhas e os próprios personagens. Ruína, cristal e caverna não têm nenhuma peça animada. FALTA: Duas coisas vivas por elemento atrás da plataforma nas arenas de fogo, raio e terra, e um horizonte diferente em cada uma.
* **Leitura da luta em 3 segundos: 7** Quem é quem, de quem é a vez e onde tocar se entende rápido, com botões grandes e lados fixos. Falham as letras no meio da tela: vermelho fino sobre vermelho, número branco em corpo branco, números das barras quase da cor da barra e faixa da carta em cima dos heróis. FALTA: Contraste nas mensagens e números, e nada em cima de quem está agindo.
* **Esta tela parece feita para este jogo?: 8.5** Sim. O losango de carta aceso no chão, os efeitos em quadradinhos, os covis dos Chefes e a arena que vira a casa da carta no Domínio são próprios. Nas lutas comuns, a composição e as montanhas são iguais nos cinco elementos e só muda a cor. FALTA: Um horizonte próprio por elemento.
* **O que dá para tirar?: 7.5** A tela é enxuta, mas sobra a linha de botões do controle, repetida em toda defesa, pequena e atravessada pelo inimigo. Também sobra a mensagem do golpe anterior. FALTA: Levar a tecla para dentro do botão e tirar a linha do meio da tela.

## Defeitos

### luta-1. No ataque do Chefe, o painel e a mensagem cobrem o rosto dele e a parte de cima do aviso de golpe (P)
Linha: Parry / leitura da luta em 3 segundos
Errado: Na defesa a câmera chega mais perto e o Chefe avança para o centro. Os olhos dele vão para trás do painel de vida, e 'PARRY! +1 AP' fica escrito em azul-claro sobre o corpo. O contorno que diz o tipo do golpe (roda, quadrado ou losango) perde o lado de cima atrás do painel, justo na luta em que mais importa.
Prova: voltafotos2, fotos 62, 69, 70, 72 e 84 (Tocaia); voltafotos, foto 580. CombatController.luau: FOCUS.defense, perto da linha 240, e Fx.tell(..., enemySize * 1.7) em warnHit, perto da linha 1062.
Conserto: Criar FOCUS.defenseBoss = Vector3.new(0.4, 1.6, -3), que afasta a câmera e põe o Chefe mais embaixo, e usar no lugar de FOCUS.defense quando view.enemyBoss. No aviso, trocar 1.7 por 1.35 para Chefe. Conferir em foto com os 3 Chefes: a cabeça e o topo do aviso ficam abaixo do painel quando ele está na frente da carta.
Arquivos: StarterPlayer/StarterPlayerScripts/Controllers/CombatController.luau
Risco: Tela baixa de celular: o Treinador fica um pouco menor durante a defesa. Os números são ponto de partida e pedem foto.

### luta-2. A faixa do Domínio e do Overdrive tapa o Treinador e a carta na hora em que a carta brilha (P)
Linha: Leitura da luta em 3 segundos
Errado: A faixa inclinada ('Chão Firme', 'Céu Carregado', 'OVERDRIVE') entra exatamente sobre o corpo dos dois heróis. Sobram só os pés. Com o robô médio isso acontece em quase toda luta.
Prova: voltafotos2, fotos 23, 24, 95, 104 e 168; voltafotos, fotos 60 e 1220. CombatController.luau, cardStrip e odOut (linhas 1284, 1294 e 1037): Position Y = 0.37, 56% de largura e 90 de altura.
Conserto: Subir a faixa para o canto de cima à esquerda, sobre o quadro de Turno: Y de 0.37 para 0.13 nos três lugares, largura de 0.56 para 0.40, altura de 90 para 72 e quadro do retrato de 70 para 54. Assim ela não encosta no painel do inimigo nem nos rostos. Ligar TextScaled com máximo de 34 no título.
Arquivos: StarterPlayer/StarterPlayerScripts/Controllers/CombatController.luau
Risco: Baixo. A frase do efeito precisa caber em 40% da largura; conferir as cinco em português e inglês.

### luta-3. O Chefe inteiro fica branco em metade da defesa, e a opção 'Menos clarão' não muda isso (P)
Linha: Parry
Errado: Cada golpe clareia o corpo todo duas vezes: no 'já!' e de novo no Parry, com a parada de tempo segurando o branco. Num Chefe que ocupa quase metade da altura da tela isso vira um telão branco, some com o rosto e com os quadradinhos brancos do aviso comum. Quem liga 'Menos clarão' continua vendo tudo branco.
Prova: voltafotos2, fotos 61 a 119: contei o Chefe branco em cerca de 15 das 29 fotos de defesa. SpriteAnimator.flash (linha 157) não consulta a opção; SpriteGen.palette mistura 75% de branco em qualquer tamanho.
Conserto: 1) SpriteAnimator: criar A.calm = false e fazer A.flash sair na hora quando for true; ligar em onStarted, junto de Fx.less, com settings().reducedFlash. 2) seatEnemy: passar big = true no spec do Chefe, e em SpriteGen.palette usar 0.4 em vez de 0.75 quando spec.big. O aviso 'já!' continua no som, na forma que se fecha e na troca de cor do contorno.
Arquivos: StarterPlayer/StarterPlayerScripts/Lib/SpriteAnimator.luau, StarterPlayer/StarterPlayerScripts/Lib/SpriteGen.luau, StarterPlayer/StarterPlayerScripts/Controllers/CombatController.luau
Risco: O 'já!' fica mais discreto no Chefe. Conferir que ainda se percebe com o som desligado.

### luta-4. 'PARRY! +1 AP' e 'Levou o golpe' continuam na tela enquanto o próximo golpe já vem (P)
Linha: Leitura da luta em 3 segundos
Errado: No combo, a mensagem do golpe anterior fica acesa até o fim da defesa. O jogador lê que acertou enquanto o inimigo já prepara o próximo golpe, e 'DEFENDA!' não volta.
Prova: voltafotos2, fotos 39, 62, 70, 72, 82, 84 e 172: aviso novo em volta do inimigo e texto de Parry aceso. CombatController.luau, warnHit (perto da linha 1049): só o golpe especial troca o texto.
Conserto: Em warnHit, no ramo dos avisos, quando name for 'cue' ou 'hold' e não for modo de assistir: say(L('defend'), T.bad). A menor pausa entre golpes é de 500 ms, então ainda dá para ver o acerto.
Arquivos: StarterPlayer/StarterPlayerScripts/Controllers/CombatController.luau
Risco: Muito baixo.

### luta-5. O número do maior golpe some em cima do corpo branco e atrás do anel de quadradinhos (P)
Linha: Leitura da luta em 3 segundos
Errado: O dano nasce no meio do inimigo, em creme, no mesmo instante em que ele fica branco. Na Reação, o anel dourado ainda abre por cima. O golpe mais forte do turno é o que menos se lê.
Prova: voltafotos2, foto 117 ('864' quase invisível no Chefe) e fotos 68 e 80 (número coberto pelo anel). CombatController.luau, onFx 'damage' (linhas 1314 a 1316) e popup (linha 127).
Conserto: No popup de número, pôr um UIStroke de 3 px na cor T.ink e desligar o contorno do texto. No dano do inimigo, usar T.accent (dourado) quando o número for grande e chamar o popup com enemyPos + Vector3.new(0, enemySize * 0.2, 0). Trazer o número 4 studs para a câmera em vez de 2,5, para passar na frente dos efeitos, que chegam 3.
Arquivos: StarterPlayer/StarterPlayerScripts/Controllers/CombatController.luau
Risco: No Chefe, subir demais leva o número para trás do painel. Fazer junto com o conserto da câmera da defesa.

### luta-6. Mensagens vermelhas e o nome do Chefe vencido somem no fundo (P)
Linha: Leitura da luta em 3 segundos
Errado: 'Levou o golpe' e 'DEFENDA!' são letras finas vermelhas numa faixa quase transparente. Somem na arena rosa da Ventania e na lava do Forjão. Na cena final, 'Forjão Ancião descansa' é letra creme sobre lajotas amarelas, sem faixa: o melhor momento da luta não se lê.
Prova: voltafotos, fotos 1780 e 2098 (Levou o golpe), 3294 (DEFENDA!), 2100 e 3297 (descansa). CombatController.luau, linha 433 (faixa com BackgroundTransparency 0.45) e linha 1645.
Conserto: Faixa: BackgroundTransparency de 0.45 para 0.15. Para esses dois textos, usar um vermelho claro (255, 140, 130) no lugar de T.bad. Em bossFall, pôr atrás do nome a mesma faixa escura que o callout já usa, com 56 de altura e pontas que somem.
Arquivos: StarterPlayer/StarterPlayerScripts/Controllers/CombatController.luau
Risco: Baixo.

### luta-7. Na derrota o Treinador flutua de lado, e a carta fica igual (P)
Linha: Estados do personagem / derrota sem emoção
Errado: A pose de caído é a de joelho girada 90 graus. A perna vira um poste que toca o chão, a cabeça fica no ar e a sombra aparece solta embaixo. Parece que ele está de quatro, não derrotado. Ao lado, a carta olha para a frente como se nada tivesse acontecido.
Prova: voltafotos, fotos 860 e 861; estados_treinador.png, 13ª linha, últimos 3 quadros. SpritePoses.luau, pose down (linhas 75 a 78, v = 'kneel'). CombatController.luau, onEnded: setBase da carta só existe quando win.
Conserto: 1) Em down, trocar v = 'kneel' por v = 'stand' nos quadros 3 a 7: o corpo reto deita encostado no chão. 2) Em onEnded, na derrota, chamar setBase('fear') em cada view['cardAn_' .. id], com 0,2 s de atraso.
Arquivos: StarterPlayer/StarterPlayerScripts/Lib/SpritePoses.luau, StarterPlayer/StarterPlayerScripts/Controllers/CombatController.luau
Risco: A mesma pose vale para o amigo caído em grupo e para os moradores. Refazer a folha de estados e olhar.

### luta-8. A linha 'PARRY: Quadrado  ESQUIVA: Bolinha' é pequena, fica atrás do inimigo e confunde com o aviso quadrado (P)
Linha: O que dá para tirar?
Errado: Com controle, essa linha aparece em toda defesa do jogo, em letra miúda e sem fundo, e o inimigo passa por ela. E 'Quadrado' é também a forma do aviso de golpe atrasado, então a palavra na tela pode ser lida como tipo de golpe.
Prova: voltafotos, fotos 580, 1380 e 1940; voltafotos2, fotos 32, 36 e 80. CombatController.luau, onSeed (say com Input.keyLabel); a etiqueta de tecla nos botões só aparece com m == 'keys'.
Conserto: Mostrar a etiqueta do canto do botão também no controle: l.Visible = m ~= 'touch', com o texto de Input.keyLabel atualizado quando o modo muda. Tirar a dica do say em onSeed depois da 3ª defesa da sessão.
Arquivos: StarterPlayer/StarterPlayerScripts/Controllers/CombatController.luau
Risco: Quem nunca jogou precisa ver a tecla: conferir que a etiqueta no botão se lê a 1 metro da TV.

### luta-9. Nome da técnica cortado na borda e 'REAÇÃO!' cortado pelo painel ou pelo alto da tela (P)
Linha: Leitura da luta em 3 segundos
Errado: O lugar do texto é calculado antes de a câmera correr para o golpe. Quando ela anda, 'Explosão' perde a primeira letra na borda esquerda e 'REAÇÃO!' entra atrás do painel do inimigo ou sai por cima.
Prova: voltafotos2, fotos 68 e 80 ('Explosão' cortado), 117 ('REAÇÃO!' pela metade no alto) e 178 (lê-se 'AÇÃO!'). CombatController.luau, keepOnScreen (linhas 101 a 112).
Conserto: Em keepOnScreen, somar size.X * 0.07 à folga dos lados. Usar o limite de altura de 90 * k também quando o texto cruza a faixa do painel do inimigo (centro els.midX, meia largura els.topW / 2), e não só no canto do Turno.
Arquivos: StarterPlayer/StarterPlayerScripts/Controllers/CombatController.luau
Risco: No Chefe, o texto mais baixo pode cair sobre o rosto por 1 segundo.

### luta-10. Números das barras de vida e Postura quase da cor da barra (P)
Linha: Leitura da luta em 3 segundos
Errado: Letra creme de tamanho 11 sobre verde-claro ou laranja. O contraste calculado é cerca de 1,5 para 1 no verde e 1,9 para 1 no laranja. Com a barra cheia, '394 / 394' e 'Postura 300' viram um borrão. Só se lê a parte que cai no preto.
Prova: voltafotos, fotos 1180, 1780 e 3180. Lib/UI.luau, UI.bar, linha 241 (TextStrokeTransparency 0.55).
Conserto: Trocar o contorno do texto por um UIStroke de 1,5 px em T.ink, opaco, e subir a letra para 12 nas barras de 14 ou mais. Tirar o número da Postura quando ela estiver cheia: a barra já diz isso.
Arquivos: StarterPlayer/StarterPlayerScripts/Lib/UI.luau, StarterPlayer/StarterPlayerScripts/Controllers/CombatController.luau
Risco: UI.bar serve a outras telas do jogo. Olhar a ficha e o resultado depois.

### luta-11. Arenas de fogo, raio e terra com cenário imóvel, e o mesmo horizonte nos cinco elementos (M)
Linha: Cenário parado / esta tela parece feita para este jogo?
Errado: Atrás da plataforma, ruínas, cristais e estalagmites não têm nenhuma peça animada. Só árvore e junco balançam. As montanhas do fundo usam a mesma conta em todos os elementos e só mudam de cor, então depois de algumas lutas o fundo parece sempre o mesmo.
Prova: Comparação das fotos 1189 a 1191 (fogo): 7,4% da tela muda, contando os personagens. Fotos 1140, 1700, 2020 e 3180 lado a lado. ArenaScene.luau: PROPS.crystal, ruin e cave sem swing; camada 3 igual para todos os temas.
Conserto: 1) Uma lista 'bob' (sobe e desce em degraus) ao lado de sway: no fogo, 3 colunas de fumaça em cubos atrás das ruínas; no raio, 4 pedras flutuando e um clarão fraco e raro nas montanhas; na terra, 3 morcegos em blocos cruzando o fundo. 2) Na camada 3, largura e altura por tema: fogo com um vulcão aceso no centro, raio com torres finas (largura x 0.5, altura x 1.5), terra com mesas de topo reto (redução de 0.72 para 0.92), água com ilhas baixas.
Arquivos: StarterPlayer/StarterPlayerScripts/Lib/ArenaScene.luau
Risco: Quadros por segundo no celular simples: no máximo 12 peças novas em movimento, desligadas com lowFx.

### luta-12. Os três Chefes atacam só inclinando o desenho inteiro (M)
Linha: Quadros de cada animação
Errado: O corpo do Chefe não muda no golpe. A Tocaia prepara e bate com as garras coladas no chão e a boca igual, e o Forjão não mexe os braços. É o mesmo movimento da Gotinha, só que em tamanho gigante, e ali se vê que é uma figura só sendo girada.
Prova: voltafotos2, fotos 71, 98, 99 e 142; estados_forjao.png, linhas 3 e 4. SpriteArt.luau, D.tocaia, D.forjao e D.ventania: 'e' só chega a eyes(), e 'ph' mexe 1 pixel.
Conserto: No draw dos três Chefes, quando e == 'angry' (o rosto já usado em windup e attack): Tocaia sobe as garras 8 pixels e abre a mandíbula 2; Forjão levanta um braço ao lado do chifre e acende a fornalha da barriga; Ventania baixa a galhada 4 pixels e ergue uma pata. São cerca de 5 linhas em cada um, sem mexer no animador.
Arquivos: StarterPlayer/StarterPlayerScripts/Lib/SpriteArt.luau
Risco: Garra levantada pode sair da grade de 32 ou deixar pixel solto. O desenho novo entra na memória (2 por Chefe, mais a versão branca); warm já prepara windup e attack antes da luta.

## Não conferiu
Não conferi: som e música; quadros por segundo; tempo real das animações (as fotos são de 1 em 1 s no mínimo); arena com 2 a 4 jogadores no jogo de verdade (só vi os painéis na bancada, sem personagens); tela de celular e modo de toque; derrota para Chefe com o botão 'Tentar de novo'; a cena de captura do Selo de perto; 'Menos clarão' ligado no jogo (só li no código). voltafotos2 ainda estava sendo gravada: vi as primeiras 200 fotos, só com a Tocaia como Chefe; o Forjão e a Ventania vi pelas fotos de 3 em 3 s. Os números sugeridos de câmera e de posição não foram testados: são ponto de partida para foto. O '15 de 29 fotos' do Chefe branco foi contado à mão. As folhas que usei estão em C:/cardsParry/.obra/achados/critica/luta/ (sil.png = sombras das 20 espécies; mov.jpg = o que se mexe em cada arena; z4.jpg e z23.jpg = detalhes).