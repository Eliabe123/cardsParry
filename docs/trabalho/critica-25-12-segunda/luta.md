# Crítica luta, 2ª rodada (25/12/2026, código f52ffdf)

## Notas
| Linha | Nota | Por quê | Falta para o 9 |
| :-- | :-- | :-- | :-- |
| Quadros de cada animação | 8,5 | Os Chefes têm preparo, golpe e volta com corpo inteiro e peso. O Treinador já tinha de 6 a 12 quadros. | As criaturas comuns ainda atacam só inclinando o mesmo desenho. O golpe do Chefe precisa parar antes de tapar a carta (defeito 4). |
| Estados do personagem | 8,5 | Cansaço, medo, tontura, vitória, queda deitada e tristeza. O Chefe quebrado desaba de verdade (foto 362). | Encostar o Treinador caído no chão: SpritePoses, pose down, somar 2 no y dos 4 últimos quadros. E mostrar a carta triste em foto. |
| Silhueta | 8,5 | Nas fotos, Pedraio, Cascalho, Pluma, Gotinha e os três Chefes se separam em menos de 1 segundo. | Não refiz a sombra das 20 cartas. Geodo, Bolha e Redemunho novos só foram conferidos por quem os fez. |
| Parry | 8,5 | Três camadas de som, parada de 70 ms, anel e faísca no ponto do contato, câmera, inimigo que recua tonto e carta que avança (fotos 122, 185 e 588). O prêmio é ótimo; o aviso que vem antes é o ponto fraco. | O aviso branco some no corpo do Chefe (defeito 1) e, com 'Menos clarão', o 'já!' fica fraco (defeito 5). |
| Cenário parado: 5 coisas se mexendo (5 arenas e 3 dos Chefes) | 9 | Em cada arena contei 5 ou mais: chamas dos braseiros, faíscas no ar, personagens respirando e as peças próprias, como vulcão e fumaça, farol, barco e baleia, raio e ilhas, moinho, nuvem e pássaro, morcego e areia. Covis: lava, pedras e brasas; olhos, costelas e poeira; rajadas, folhas e bandeiras. | Nada para a nota. O fogo é o mais quieto: 2,9% a 5,3% da tela muda entre fotos vizinhas. |
| Leitura da luta em 3 segundos (PC e celular) | 8 | Lados fixos, dois botões grandes e barras legíveis. No celular a mensagem se lê bem. | No PC a mensagem da vez é menor que a dica dela (defeito 2). O aviso branco se perde (1). O botão diz AGORA! antes da hora (3). |
| Chefe: cada fase muda ritmo, música e arena, e ensina antes de cobrar | 8,5 | As quatro coisas acontecem, com fala boa ('Silêncio. É o olho do furacão.') e uma morte bonita, com rachaduras, luz e 'descansa'. | Dar cara ao silêncio do combo (defeito 6) e limpar os números que boiam na cena da fase (defeito 7). Alguém precisa jogar com o dedo e ouvir. |
| Música muda com a luta | 8,5 | Pelo código há calma, luta (duas), Chefe em três partes, vida baixa abafada com coração, virada, vitória, derrota e camadas por Estilo. É mais do que a régua pede. | Ninguém ouviu ainda. Sem uma pessoa ouvindo as três fases e a virada, não dou 9. |
| Dá para jogar sem som? E sem cor? | 8 | Cada golpe tem forma própria (roda, quadrado, losango), o aviso se fecha e há texto. Sem som e sem cor ainda resta a forma e o clarão no corpo. | O momento da resposta precisa de um sinal de forma que não dependa do clarão nem da cor (defeito 5). |
| Esta tela parece feita para este jogo? | 9 | Losango de carta aceso no chão, arena que vira a casa da carta no Domínio, toca que é uma boca se fechando, golpes em quadradinhos. Nenhuma dessas telas serviria em outro jogo. | Nada para a nota. |
| O que dá para tirar? | 8,5 | A linha de teclas saiu e o meio da tela está livre. | Tirar os números e nomes de técnica que ficam durante a cena de fase, e o 'PARRY! +1 AP' parado por até 2 s no silêncio do Chefe. |

## Defeitos antigos
| Defeito | Hoje | Prova |
| :-- | :-- | :-- |
| luta-1 | em parte | A mensagem saiu do corpo do Chefe e os olhos ficam livres nos três (fotos 101, 157, 292, 508). No Chefe 3 a galhada ainda entra atrás do painel na hora do golpe: fotos 484 e 564 no PC, 3799, 3803 e 3823 no iPhone 7. O teste N1_luta passa (100 ok), mas mede a caixa do sprite parado, não o desenho novo de preparo, que sai dela. |
| luta-2 | sumiu | Fotos 540, 3313, 3723 e 3795: a faixa 'Forja Acesa' entra no alto, à esquerda, em cima do quadro de Turno. Os rostos do Treinador e da carta ficam livres. |
| luta-3 | sumiu | Nas 25 fotos seguidas da defesa da Tocaia (300 a 324) nenhuma tem o corpo todo branco. O clarão do 'já!' (foto 87) deixa o rosto legível. 'Menos clarão' desliga o branco (CombatController 1969, SpriteAnimator 163), mas isso criou o defeito 5 desta lista. |
| luta-4 | sumiu | Fotos 310 a 313: 'PARRY! +1 AP' vira 'DEFENDA!' assim que o aviso novo aparece (warnHit, linha 1237). Só sobra a mensagem velha nos silêncios longos (defeito 6). |
| luta-5 | sumiu | Fotos 129 ('256'), 316 ('624'), 369 ('444') e 3815 ('528'): dourado com contorno escuro, lido até em cima da pelagem clara. |
| luta-6 | em parte | 'Forjão Ancião descansa' e 'Tocaia Rastejante descansa' se leem bem na faixa escura (fotos 220 e 436), e o vermelho agora é claro. Mas no PC 'DEFENDA!' e 'Levou o golpe' são menores que a linha pequena de dica (fotos 101, 323 e 508): ver defeito 2. |
| luta-7 | em parte | tela_derrota: agora ele está deitado e se entende como derrota. O corpo ainda boia: o ponto mais baixo é uma mecha do cabelo, e entre as costas e a sombra sobra uma faixa de chão de uns 2 pixels do desenho. A carta triste não apareceu em nenhuma foto que vi: nessa ela também tinha caído (evento cardFell toca 'down' e a pose fica presa). |
| luta-8 | sumiu | Fotos 87 e 3727: o quadrado e a bolinha do controle ficam dentro dos botões PARRY e ESQUIVA; no teclado, 'Espaço' e 'Shift' (folha aula). A linha no meio da tela não existe mais. |
| luta-9 | em parte | Os nomes de técnica saem inteiros ('Dois Botes', 'Rabo de Fogo'). Mas o '356' sai cortado pelo alto da tela (foto 185) e o '-56' pela borda esquerda na cena de fase (foto 572). Não achei nenhum 'REAÇÃO!' nas fotos que vi. |
| luta-10 | sumiu | Foto 564: '290198 / 487170' e 'Postura 35' com contorno cheio, lidos em cima do vermelho e do laranja. Também lidos no iPhone 7. |
| luta-11 | sumiu | Folha arenas: vulcão cuspindo, farol girando com baleia, agulhas com raio, moinhos com nuvens, mesetas com morcegos. Os cinco horizontes são diferentes. Entre fotos vizinhas muda de 2,9% (fogo) a 13% (terra) da tela, sem contar troca de luz e raio. |
| luta-12 | sumiu | Forjão empina com os braços no alto e cai de quatro (87 e 108). Tocaia ergue as garras, abre a boca e desaba (292 e 348). Ventania baixa a galhada e investe (508). São desenhos de corpo inteiro, com peso. |
| telas-11 | sumiu | tela_vitoria: 'Nv 1' e '53 / 125' ficam numa linha acima da barra de XP. UI.bar (linhas 241 a 243) usa contorno cheio, que vale para o Sync. Não vi foto do cartão com Sync 100%. |
| mundo-3 | sumiu | Enemies.luau: cada fase só usa combos dela. Chefe 1 passa de pausas de 900 a 1200 ms para quatro golpes a 500 ms. Chefe 2 ganha dois colados, 1,5 s de silêncio e dois colados. Chefe 3 ganha 2 s de silêncio e quatro colados. O dedo muda de verdade. |
| mundo-4 | sumiu | CombatService 917 e 950: o primeiro ataque da fase é uma mostra curta com metade do dano. Fotos 101 e 3803 mostram 'SEGUROU! Quadrado laranja: espere o clarão.', e a 3823 mostra 'FINTA! Sem clarão, não aperte.'. Só a fase 1 do Chefe 3 não tem mostra. |
| mundo-6 | sumiu | Folha chefe2: na fase 1 as costelas estão abertas e os cogumelos acesos (250). Na 2 aparecem olhos amarelos e pedras no ar (299 a 341). Na 3 as costelas fecham, os cogumelos apagam e a garganta vermelha abre no fundo (355 a 428). |
| mundo-7 | sumiu | Songs.boss2 e boss3 existem e têm melodia própria. Music.setStage zera a partitura e songNow reveza a parte da fase com o tema. A virada são 4 compassos com a oitava de cima. Teste musica: 7285 conferidos, 0 falhas. Li e testei; não ouvi. |
| comeco-8 | sumiu | CombatController 974 e 975: com menos de 40% da vida o Frasco fica dourado, e a linha 'O Frasco cura e não gasta o turno.' aparece (1084). Conferido no código; nenhuma foto que vi tem vida baixa no turno do jogador. |

## Defeitos de agora
### luta2-1. O aviso do golpe comum some no corpo dos Chefes (P)
* **Linha:** Parry / leitura da luta em 3 segundos
* **Errado:** O aviso é uma roda de 18 quadradinhos brancos, pequenos, soltos e sem contorno. Na Ventania ele passa por cima da pelagem e do focinho brancos. Na Tocaia ele se mistura com dentes, garras e espinhos cor de osso. No Forjão parece fagulha. Só dá para ler quando fica azul, já na hora de apertar.
* **Prova:** Fotos 564 (Ventania), 292 e 316 (Tocaia), 129, 157 e 3755 (Forjão). PixelFx.luau, F.tell, linhas 230 a 252: cada ponto começa com 2,6% da caixa, 55% transparente e sem borda. A cor é (236, 240, 255), CombatController 1207.
* **Conserto:** PixelFx.luau, em F.tell: depois de criar cada dot, pôr UIStroke com Color3.fromRGB(12, 9, 20) e Thickness 2. Na linha 248, trocar 0.026 + 0.02 * k por 0.034 + 0.016 * k. Na linha 252, trocar 0.55 por 0.25 e igualar a transparência do UIStroke. Conferir em foto com os 3 Chefes e uma criatura pequena.
* **Arquivos:** StarterPlayer/StarterPlayerScripts/Lib/PixelFx.luau
* **Risco:** Baixo. São até 20 contornos por aviso; no celular simples, com F.less, são 12. Em criatura pequena os pontos maiores podem se encostar no fim: olhar.

### luta2-2. No PC a mensagem da vez é menor que a dica embaixo dela (P)
* **Linha:** Leitura da luta em 3 segundos (PC)
* **Errado:** 'DEFENDA!', 'GOLPE ESPECIAL!', 'Seu turno' e 'Levou o golpe' ficam com o tamanho de celular na tela do computador. A linha 'Parry não segura. Esquive!' é maior que o título. No Chefe a palavra ainda fica no canto, longe dele, e quase não se vê.
* **Prova:** Fotos 508, 101, 323 e 348, e toda a folha arenas ('Seu turno'), contra a folha cel, onde a mesma palavra ocupa o dobro da largura da tela. CombatController 665: MaxTextSize é 27 ou 30 fixo. Pelas fotos, o limite não cresce com o UIScale, que chega a 1,6 no PC; a dica (TextSize 14) cresce.
* **Conserto:** CombatController, placeMsg, linha 665: els.fit.MaxTextSize = math.floor((if boss then 27 else 30) * sc.Scale * UI.textK(els.banner) + 0.5). Fazer o mesmo em callout (linha 706, 46 * escala) e em cardStrip (linha 1469). Conferir 'GOLPE ESPECIAL!' e a versão em inglês em 1920x1080 e 667x375.
* **Arquivos:** StarterPlayer/StarterPlayerScripts/Controllers/CombatController.luau
* **Risco:** Baixo. A palavra comprida precisa caber na faixa de 330: o TextScaled já encolhe se não couber.

### luta2-3. O botão do ataque grita AGORA! desde o começo da barra (P)
* **Linha:** Leitura da luta em 3 segundos / aula
* **Errado:** A barra abre com o risco no começo e o botão já está verde, escrito AGORA!. Quem obedece à palavra erra. Na aula o balão diz 'Aperte quando o risco branco entrar no verde!' e o botão ao lado, também verde, manda apertar já.
* **Prova:** Folha aula, foto 950 (risco longe do verde e AGORA! aceso); fotos 80, 115, 327 e 3271. CombatController 564: texto e cor são fixos, e nada muda no laço da linha 2089 em diante.
* **Conserto:** No laço, dentro de 'if qte then': local hot = math.abs(ms - qte.target) <= qte.window. Quando hot mudar, trocar els.qteBtn.Text entre L('nowQTE') e two('Espere o verde', 'Wait for green'), e a cor de fundo entre (30, 110, 70) e T.panel2. Em onQTE, começar no modo de espera.
* **Arquivos:** StarterPlayer/StarterPlayerScripts/Controllers/CombatController.luau
* **Risco:** Baixo. Quem esperar a palavra aperta um pouco tarde; o risco na barra continua sendo o guia. A janela e o cálculo não mudam.

### luta2-4. O Chefe tapa a carta no instante do golpe (P)
* **Linha:** Quadros de cada animação / Parry
* **Errado:** Com os desenhos novos, mais largos, o corpo do Chefe cobre a Brasinha inteira ou metade dela no impacto. Quem defende some bem na hora em que o jogador mais olha.
* **Prova:** Fotos 108 (Forjão, sobra um pedaço da cauda), 348 (Tocaia, a carta não aparece), 317 e 323 (garras em cima dela). CombatController 2057: o Chefe avança 11,5 studs; o comentário diz que mais que isso tapava a carta, mas a conta é do desenho antigo.
* **Conserto:** Linha 2057: trocar -11.5 por -8.5 para Chefe. contactPos usa a posição do inimigo, então faísca e anel acompanham. Conferir em foto os três golpes: a carta inteira à vista e a garra a menos de 1 corpo dela.
* **Arquivos:** StarterPlayer/StarterPlayerScripts/Controllers/CombatController.luau
* **Risco:** O golpe pode parecer que não alcança. Se parecer, usar -9.5 só na Ventania, que é mais estreita.

### luta2-5. Com 'Menos clarão', o jogo manda esperar um clarão que não existe (P)
* **Linha:** Dá para jogar sem som? E sem cor?
* **Errado:** A opção desliga o branco do corpo, que era o 'já!'. Sobra o som e a troca de branco para azul-claro, que são quase o mesmo brilho. Sem som, ou para quem não vê cor, fica muito fraco. E a tela continua dizendo 'espere o clarão' e 'Sem clarão, não aperte'.
* **Prova:** SpriteAnimator 163 (A.calm sai antes de clarear), CombatController 1969 e os textos em explain, linhas 1215 e 1216. PixelFx 253: ao abrir a janela só a cor muda.
* **Conserto:** 1) PixelFx, em tell.set: quando tone existir, multiplicar d.f.Size por 1.5, para o aviso engrossar na hora certa em qualquer opção. 2) Em explain, com Animator.calm: 'Quadrado laranja: espere ele engrossar.' / 'Orange square: wait until it thickens.' e 'O aviso sumiu: não aperte.' / 'The warning is gone: no press.'.
* **Arquivos:** StarterPlayer/StarterPlayerScripts/Lib/PixelFx.luau, StarterPlayer/StarterPlayerScripts/Controllers/CombatController.luau
* **Risco:** Baixo. Fazer junto com o defeito 1, que mexe no mesmo tamanho, e conferir que os pontos grossos não viram uma bola só.

### luta2-6. No silêncio do Chefe, a tela parece dizer que o ataque acabou (P)
* **Linha:** Chefe: cada fase muda o ritmo / momentos sem emoção
* **Errado:** As pausas de 1,5 a 2 s são a melhor ideia dos Chefes 2 e 3, mas neles o Chefe volta ao lugar, fica na pose de descanso, e 'PARRY! +1 AP' continua escrito. Não há suspense, e quem relaxa leva o golpe sem entender por quê.
* **Prova:** Fotos 309 e 310, e depois 320 e 321: mais de meio segundo com o Chefe parado de frente e a mensagem do golpe anterior. Enemies.luau, pausas de 1500 e 2000 ms. warnHit só troca a mensagem quando chega o aviso seguinte.
* **Conserto:** No laço da defesa: se o último golpe respondido passou há 450 ms, ainda há golpe no combo e o próximo CueMs está a mais de 500 ms, chamar uma vez say(two('Não acabou...', 'Not over...'), T.dim) e, no Chefe, dar um passo de 1 stud para a frente, com a sombra junto. Não escrever o tempo que falta.
* **Arquivos:** StarterPlayer/StarterPlayerScripts/Controllers/CombatController.luau
* **Risco:** Baixo. Não usar a pose de preparo nem som de aviso, para não parecer finta. Só avisa que vem mais: não mexe em tempo nem em regra.

### luta2-7. Números boiam na cena da fase e saem cortados no alto (P)
* **Linha:** Leitura da luta em 3 segundos / Chefe
* **Errado:** Na virada de fase, a tela de cinema mostra o número e o nome da técnica do turno anterior: '423' na testa do Forjão, 'Dois Botes' solto, '-56' cortado na borda. E no Parry a câmera dá um tranco para perto e corta o número que está no alto.
* **Prova:** Fotos 3751 (423 e Dois Botes), 572 (-56 cortado) e 185 (356 pela metade no alto). C.cinema (linha 2142) desliga só a interface; os números são peças no mundo. keepOnScreen (linha 111) deixa uma folga de 24 no alto e não conta o tranco de 4 graus.
* **Conserto:** 1) Em popup, dar p.Name = 'Popup' e sair no começo da função se view.shot existir. 2) Em C.cinema(true), destruir as peças 'Popup' do workspace. 3) Em keepOnScreen, trocar lid = 24 * k por 40 * k.
* **Arquivos:** StarterPlayer/StarterPlayerScripts/Controllers/CombatController.luau
* **Risco:** Baixo. O último número do turno some junto com o corte da cena, o que já é o esperado. A cena de queda do Chefe também usa view.shot: conferir que não falta número ali.

### luta2-8. A galhada da Ventania entra atrás do painel de vida (P)
* **Linha:** Leitura da luta em 3 segundos (celular)
* **Errado:** O Chefe mais alto do jogo perde a coroa toda vez que arma ou recebe o golpe, no PC e no celular. Com a etiqueta 'Marcado' o corte chega quase na testa.
* **Prova:** Fotos 3799, 3803 e 3823 (iPhone 7), 484 e 564 (PC). CombatController, bossShot: a distância usa size * 1.08 e o centro size * 0.5, contas da caixa parada. Os desenhos de preparo em BossSprites sobem acima dela.
* **Conserto:** Em bossShot, criar local head = if state and state.enemy.bossId == 'boss3' then 1.24 else 1.08. Usar size * head na distância e, no centro, 1.4 + size * (0.5 + (head - 1.08) / 2). Em N1_luta, medir a altura do desenho de windup, não a da caixa.
* **Arquivos:** StarterPlayer/StarterPlayerScripts/Controllers/CombatController.luau
* **Risco:** Médio. O Treinador e a carta ficam uns 10% menores contra esse Chefe no celular. Se ficarem pequenos demais, usar 1.16.

## Não conferido
Som e música com o ouvido: só li o código e rodei o teste das partituras. Quadros por segundo no celular simples. O tempo com o dedo: as fotos vêm do robô, que sempre acerta. 'Menos clarão' ligado no jogo: só no código. Vida baixa na luta (Frasco dourado, música abafada e virada). Luta em grupo. Cena do Selo de perto. A carta triste na derrota, o cartão com Sync 100% e o texto 'REAÇÃO!': não apareceram nas fotos que vi. A silhueta das 20 cartas e os quadros das criaturas comuns: não refiz a conta. As vidas enormes nas fotos (365400) parecem ser do teste, porque Regras diz 10500: não contei como defeito. Os números dos consertos são ponto de partida e pedem foto. As ampliações que usei estão em C:/cardsParry/.obra/achados/critica2/luta/ (z1 a z6).
