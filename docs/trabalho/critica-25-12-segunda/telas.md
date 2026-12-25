# Crítica telas, 2ª rodada (25/12/2026, código f52ffdf)

## Notas
| Linha | Nota | Por quê | Falta para o 9 |
| :-- | :-- | :-- | :-- |
| Tela da interface entendida em 3 segundos por quem não lê português, com o polegar | 8 | Cada tela tem um botão principal, aba com desenho e escolha de conversa com ícone. Falham três telas de decisão: os 3 Talentos são só texto, com três molduras douradas; o passado explica a diferença em frases verdes sobre gente que a pessoa ainda não conhece; as Opções não têm nenhum desenho. | Ícone em cada Talento, rosto do morador nos cartões do passado, Selo aceso na hora de capturar e ícone nas linhas das Opções. |
| Transição entre telas: 0,15 a 0,35 s e som em toda troca | 8 | As 39 trocas do N3_trocas passam. Medi outras 7 que ele não cobre: Talento novo e Aprender trocam em corte seco, sem som de troca. No dado e na carta de presente, a legenda e o título nascem parados. E o mapa pisca entre o resultado da aula e a criação. | Virar a página ao receber os Talentos, tirar a piscada do mapa e pôr essas trocas no teste. |
| Um jogador novo entende o que fazer nos primeiros 10 segundos, sem ler nada? | 8,5 | O filme conta a história por imagem (a cor some, a raposa branca, a carta, a cor volta) e aos 16 s só existe um botão, com seta e moldura. É a parte que mais melhorou. | Repetir essa clareza nos 10 primeiros segundos do mapa: hoje são dois avisos empilhados, NOVO! no Menu e o botão Descansar contra uma seta pequena no canto. |
| Os primeiros 7 minutos têm uma luta, uma captura e uma surpresa? | 8,5 | Têm. O 2º inimigo chega sem aviso, a 1ª captura vem na aula, há a carta virando, o contrato da Mara e o dado. Nos dois diários a 1ª caçada é vencida e há 4 cartas novas nas lutas 2 a 5. | Dar brilho ao momento da captura: o Selo é o menor e mais apagado dos três botões, e a carta nova fala de Ramo A do Focus para quem está no nível 1. |
| Perder dá vontade de tentar de novo, e fica claro por que perdeu? | 7,5 | Tentar de novo existe no Chefe e na caçada, com quanto faltou, Garra e a causa verdadeira. Mas o iniciante perde 4 vezes para o Chefe 2 e, a partir da 2ª derrota, quase sempre lê uma dica sorteada. A linha da bolsa diz ficou lá: 5 com desenho de saco de moedas. | Um motivo que nunca acaba (nível ou arma a melhorar) e a bolsa mostrada com os elementos. |
| Depois de 20 lutas, o que ainda é novidade? | 6,5 | Até a luta 21 quase toda luta traz algo. Depois o iniciante passa as lutas 23 a 31 e o novato as 22 a 30 sem criatura, carta ou Elite nova. A Elite Furiosa abre no nível 7 com aviso, mas não apareceu em nenhuma dessas lutas. | Garantir que a Elite anunciada nasça logo depois do aviso e pôr na seta algo que já existe para os níveis 6 e 7. |
| Esta tela parece feita para este jogo? | 8,5 | Fogueira viva com o Treinador sentado, Banca da Dona Brasa, Álbum de silhuetas, medalha S pegando fogo, dado em pixel e carta virando são só deste jogo. | Opções e Grupo ainda são a mesma lista roxa de qualquer jogo, e os Talentos são uma lista de frases. |
| O que dá para tirar sem ninguém sentir falta? | 7,5 | Os textos estão curtos e o NOVO! não se repete mais. Sobram: a explicação do Focus na carta nova; o aviso do Álbum no 1º segundo de mapa; as duas linhas verdes do passado; Talentos de Espírito ajudam aqui antes de existirem Talentos; e a dica de golpe roxo na tela de carregamento de quem nunca lutou. | Tirar ou adiar essas cinco. |

## Defeitos antigos
| Defeito | Hoje | Prova |
| :-- | :-- | :-- |
| telas-1 | sumiu | N3_trocas: título para JOGAR, Visual, Créditos e de volta medem 0,23 s, todas com som. O que ele mede deu 39 ok, 0 falhas. |
| telas-2 | em parte | Criação para passado mede 0,30 s e passado para mapa 0,20 s, sem piscada (fotos 1025 a 1052). Nasceu outra piscada antes: entre o resultado da aula e a criação, o mapa inteiro aparece por 1 a 2 s e some (fotos 1007, 1008 e 1009). |
| telas-3 | sumiu | N3_trocas: Menu abre em 0,23 s, conversa em 0,22, votação em 0,23 e convite em 0,20, vindos de fora da tela e com som. |
| telas-4 | sumiu | Foto real tela_banca_longe: os preços ficam apagados e o único botão aceso é Ver o caminho. N3_lugar: 104 ok, 0 falhas. |
| telas-5 | sumiu | Foto real tela_conversa: só o aceitar é dourado, com desenho de certo, coração e porta. Nas cenas decide e voto há espada, selo, coração e a peça 12+. |
| telas-6 | sumiu | Fotos tela_treinador e tela_album: aba e página têm só um ponto dourado. A palavra NOVO! fica na linha (cena itens, Pocket Ember). |
| telas-7 | sumiu | N3_trocas: o painel do mapa sai em 0,17 s e volta em 0,22 s com o Menu e 0,23 s com a conversa. Depois da conversa ele só começa a voltar em 0,47 s, o que é aceitável. |
| telas-8 | sumiu | Foto real tela_banca_longe: Dona Brasa atrás do balcão, com toldo e fala própria. |
| telas-9 | sumiu | N3_levanta: 19 ok, 0 falhas. CampCircle.luau linhas 108, 109 e 139 têm passo ouvido e movimento. Não vi em foto. |
| telas-10 | sumiu | Cena focus em 667x375, em inglês: Long Breath e Heavy Hand trancados se leem inteiros, sem véu, com cadeado na linha de cima. |
| telas-12 | sumiu | Cena convite em 667x375: a plaquinha começa à direita do painel do objetivo e não o cobre. |
| comeco-1 | sumiu | Folhas filme e aula: o Selo não existe na tela com a Gotinha e só entra no QUEBROU!. No servidor, sealReady (CombatService, linha 100) barra o Selo na 1ª onda. |
| comeco-2 | sumiu | lutas_novato e lutas_iniciante: a luta 1 é uma Maresia nível 1 comum, vencida em 84 s e 82 s. O robô do Studio também venceu (fotos volta2, 1 a 33). A 1ª derrota do novato é o Chefe 1, na luta 14, e a do iniciante é o Chefe 2, na luta 32. |
| comeco-3 | em parte | A causa verdadeira existe agora (Elite, Sequência, golpe segurado, Frasco). Mas a derrota 33 do iniciante veio sem motivo nenhum e, nas derrotas 38 e 39, o golpe segurado se repetiu: nesses casos a tela volta a sortear uma dica geral. |
| comeco-4 | sumiu | WorldSpawns.luau linha 290: a caçada com dono tem retry. ResultPanel mostra Frasco vazio: descanse na fogueira, é de graça. Conferi só no código, porque nenhum robô perdeu uma caçada. |
| comeco-5 | sumiu | Nos dois diários: Veloz no nível 3, Blindada e Sedenta no 5, nenhuma Elite antes do nível 3. |
| comeco-6 | em parte | Os últimos pedidos agora esperam os níveis 9, 11 e 12. O buraco mudou de lugar: nada novo nas lutas 23 a 31 do iniciante (níveis 6 e 7, 8 min) e 22 a 30 do novato. |
| comeco-7 | em parte | WorldHud, linha 136: a Memória do Dia já entra na seta. Mas ela é sorteada do nível 8 ao 12 e só aparece até 2 níveis acima da pessoa: no nível 6, em 1 dia de cada 5; no 7, em 2 de cada 5. |
| comeco-8 | sumiu | CombatController: o Frasco fica dourado com vida abaixo de 40% e tem prioridade sobre o Overdrive. N1_luta: 100 ok, 0 falhas. |
| comeco-9 | sumiu | Folha filme, 15,98 s: na tela só há vida, inimigo, o balão Ataque! Ele perde vida. e o botão Atacar. Os outros entram um a um. |
| comeco-10 | sumiu | WorldController.luau linha 67: NOVA vem antes do nome quando a espécie falta no Álbum, e N3_lugar confere isso. Não vi em foto real. |

## Defeitos de agora
### telas2-1. Na hora da primeira captura, o Selo é o botão mais apagado da tela (P)
* **Linha:** Primeiros 7 minutos: uma luta, uma captura e uma surpresa / Tela entendida em 3 segundos
* **Errado:** No QUEBROU! o balão manda usar o Selo, mas ele é o menor dos três botões, roxo escuro e sem moldura. Atacar (vermelho) e Cartas (azul) são maiores, coloridos e ficam logo abaixo. Em todos os outros passos da aula o botão certo ganha moldura dourada; neste, o mais importante, só há uma setinha em cima.
* **Prova:** Fotos reais 956 a 983 (telas/s1.jpg e telas/zoom.jpg). Coach.luau, linha 162: a moldura (low) só vale para b_cards e b_attack. CombatController.luau, linhas 976 e 977: o Selo nunca recebe UI.gold.
* **Conserto:** Em CombatController, lessonButtons, depois do laço que mostra os botões: if on.seal then UI.main(els.b_seal) els.b_seal.Text = L("seal") end (sai o 100% (10), que a aula não explica). No Coach, trocar 'if low then' por 'if low or target == e.b_seal then' para a mesma moldura pulsar no Selo. A seta continua, porque arrow.Visible depende de low.
* **Arquivos:** StarterPlayer/StarterPlayerScripts/Controllers/CombatController.luau, StarterPlayer/StarterPlayerScripts/Controllers/Coach.luau
* **Risco:** Baixo. Só vale com s.teach. Conferir N1_luta e R1_aula, e que Atacar não fique dourado ao mesmo tempo.

### telas2-2. Entre o resultado da aula e Quem é você?, o mapa aparece inteiro e some (P)
* **Linha:** Transição entre telas
* **Errado:** A pessoa toca em Continuar, a cortina abre no mapa com painel, objetivo, Menu com NOVO! e botão Descansar. Um ou dois segundos depois tudo escurece e entra a criação. Quem começou a andar ou foi tocar em algo perde o toque. É o primeiro olhar para o mundo, e ele é interrompido sem motivo.
* **Prova:** Fotos reais 1007 (07:06:40), 1008 (07:06:41) e 1009 (07:06:42), em telas/s3.jpg. Na bancada R4_sete, o painel entra em 74,1 s e a criação em 74,8 s. N3_trocas não mede essa troca.
* **Conserto:** IntroController.luau, askPast: trocar a espera 'repeat task.wait(0.2) until ...' por task.wait() e, logo depois dela, se s.trainer.past == "" e não onStage, fazer lp:SetAttribute("Dialog", true) antes do task.wait(0.7), que baixa para 0.3. Com Dialog ligado, painel, Menu e botões do mundo já não aparecem, e a página entra enquanto a cortina abre. Na saída antecipada (return), devolver Dialog a nil. Pôr a troca no N3_trocas.
* **Arquivos:** StarterPlayer/StarterPlayerScripts/Controllers/IntroController.luau
* **Risco:** Baixo a médio. Conferir quem é puxado para uma luta nesse meio segundo (hide já trata) e que Dialog nunca fica preso.

### telas2-3. No primeiro segundo livre no mapa, quatro chamadas disputam com a seta (P)
* **Linha:** Um jogador novo entende o que fazer nos primeiros 10 segundos?
* **Errado:** Ao chegar na vila aparecem juntos: o aviso Siga a seta: a Mara trouxe duas varas hoje, o aviso ABRIU NO MENU: Álbum. Fraquezas, ritmos e metas de cada espécie, o NOVO! amarelo no Menu e um Descansar grande. A seta que importa é um quadradinho no canto, e a Mara não está à vista. A pessoa ainda não sabe quem é Mara nem o que é ritmo.
* **Prova:** Foto real 1052 (telas/zoom.jpg, faixa do meio). Unlocks.luau, linha 23: o Álbum abre com 2 espécies capturadas, e a pessoa sai da aula com exatamente 2 (Brasinha e Pluma).
* **Conserto:** Em Unlocks.luau, trocar count(s.album.captured) >= 2 por >= 3: o Álbum passa a abrir na próxima captura (luta 2 nos dois diários) ou no nível 2, e o NOVO! some da chegada. Em IntroController.luau, linha 154, trocar a frase por 'Siga a seta: a Mara, da lagoa, precisa de você.' / 'Follow the arrow: Mara, by the pond, needs you.'
* **Arquivos:** ReplicatedStorage/Shared/Logic/Unlocks.luau, StarterPlayer/StarterPlayerScripts/Controllers/IntroController.luau
* **Risco:** Baixo. Quem hoje está no nível 1 com 2 espécies perde a aba por uma captura. Rodar Fundacao_spec, D_telas e R4_sete.

### telas2-4. A carta nova explica com palavras de um sistema que só abre no nível 5 (P)
* **Linha:** O que dá para tirar? / Tela entendida em 3 segundos
* **Errado:** No momento mais bonito do começo, a única frase é Laço forte! Ela aprende os Ramos A e B do Focus. A pessoa está no nível 1 ou 2, o Focus não existe no Menu dela e nada explica Ramo. Além disso, o botão Continuar dessa tela é cinza, enquanto em todo o resto o principal é dourado.
* **Prova:** Fotos reais volta2 53 e 73 (07:42:53 e 07:43:44, em telas/s2.jpg), nas primeiras capturas do robô, e a cena presente em inglês. CardReveal.luau: a tabela line (linha 84) e o UI.button final, sem UI.main.
* **Conserto:** Em CardReveal, receber info.focus (Unlocks.has(slot, "focus")) nas duas chamadas (CombatController.revealCard e StoryController.openGift). Sem Focus, usar frases de laço: 'Ela já confia em você.', 'Laço forte! Essa carta é boa de verdade.', 'Laço raro! Guarde bem esta.' / 'It already trusts you.', 'Strong bond! This one is a keeper.', 'Rare bond! Take care of this one.' Com Focus aberto, ficam as de hoje. Passar o botão Continuar por UI.main e marcar PadFirst.
* **Arquivos:** StarterPlayer/StarterPlayerScripts/Lib/CardReveal.luau, StarterPlayer/StarterPlayerScripts/Controllers/CombatController.luau, StarterPlayer/StarterPlayerScripts/Controllers/StoryController.luau
* **Risco:** Baixo: só texto e cor. Conferir a largura das frases em 667x375.

### telas2-5. Subir de nível é uma linha de letra 14 embaixo do prêmio (P)
* **Linha:** Depois de 20 lutas, o que ainda é novidade? / Esta tela parece feita para este jogo?
* **Errado:** No resultado, a maior notícia do jogo aparece como um Nível 3! azul pequeno, entre o +2 de raio e o botão. É menor que XP e Ouro, e o título continua Vitória!, igual a qualquer luta. Quem toca rápido em Continuar nem vê que subiu.
* **Prova:** Foto real volta2 176 (07:48:09), ampliada em telas/z2.jpg. ResultPanel.luau: news() devolve a linha e P.show a desenha com say(n[1], n[2], 14, i == 1).
* **Conserto:** Em P.show, com win e rw.levelUps maior que 0, desenhar logo depois da medalha, antes da barra: box("star", two("NÍVEL %d!", "LEVEL %d!"):format(rw.level), T.accent, 40), com letra 20 em T.fontPixel (novo parâmetro opcional em box), e um pulo de UIScale de 1,3 a 1 em 0,25 s junto do som perfect que já toca. Em news(), tirar o Nível e deixar só Tem Talento novo para escolher, quando houver.
* **Arquivos:** StarterPlayer/StarterPlayerScripts/Lib/ResultPanel.luau
* **Risco:** Baixo. O painel cresce uns 25 px: conferir com três novidades em 375 px de altura (ele já encolhe até 0,86).

### telas2-6. Escolher Talento: três frases sem desenho, três molduras douradas, troca seca e muda (M)
* **Linha:** Tela entendida em 3 segundos / Transição entre telas
* **Errado:** É a escolha que mais se repete na aventura, uma a cada 2 níveis. Tocar em Ver troca a lista num quadro só, sem movimento nem som de troca. As três opções são texto puro (Gatilho, Marcar Alvo), sem ícone, e as três têm moldura dourada, então nada se destaca. Depois de Aprender, a lista troca de novo em corte seco.
* **Prova:** Medi com o mesmo método do N3_trocas (telas/cod/bancada/trocas2.luau): Ver para três opções, corte de 10 textos, 0,00 s, sem som; Aprender para lista, corte de 5 na entrada e 8 na saída. Foto real tela_talentos e cena talento em inglês.
* **Conserto:** MenuTrainer.luau, linha 42: tirar mark = true e pôr icon = ({ vit = "heart", arm = "crossbow", mae = "overdrive", esp = "cards", ref = "dodge" })[t.attr]; usar o mesmo ícone na linha 50, dos já aprendidos. Em HubController, na função soon, guardar o último #talentRolls e, se ele mudou com a aba Treinador aberta, chamar turn(1, 0) antes de draw(). No mesmo passe, fazer a legenda do dado (Die.luau, cap) e o título da carta de presente (CardReveal, info.title) subirem 16 px com UI.enter em vez de nascerem parados. Pôr as quatro trocas no N3_trocas.
* **Arquivos:** StarterPlayer/StarterPlayerScripts/Lib/MenuTrainer.luau, StarterPlayer/StarterPlayerScripts/Controllers/HubController.luau, StarterPlayer/StarterPlayerScripts/Lib/Die.luau, StarterPlayer/StarterPlayerScripts/Lib/CardReveal.luau
* **Risco:** Baixo. A linha perde uns 42 px para o ícone: conferir Mão Amiga e Em Coro com a letra 1,3. turn() não pode tocar duas vezes quando o servidor manda dois retratos seguidos.

### telas2-7. Lutas 22 a 31 sem nada novo: a Elite anunciada no nível 7 não aparece (P)
* **Linha:** Depois de 20 lutas, o que ainda é novidade?
* **Errado:** Entre o contrato da Dona Brasa e o Chefe 2, a pessoa repete criatura comum por uns 8 minutos. No nível 7 o jogo avisa NOVO: Elite Furiosa, mas ela depende de um sorteio de 1 em 8, dividido por 4 poderes, e não veio. A Memória do Dia também fica fora da seta nesses níveis na maioria dos dias. O aviso promete e o mapa não cumpre.
* **Prova:** lutas_iniciante.txt: lutas 23 a 31 sem criatura, carta ou Elite nova. lutas_novato.txt: lutas 22 a 30 iguais, com elite_Furious aberta na 29. WorldSpawns.luau, linhas 198 a 201 e 399; BalanceConfig, Elite.SpawnChance = 1/8.
* **Conserto:** Em tend(), onde powers cresce, guardar st.debut = o último poder de Enemies.elitesFor(best). Em makeCreature, se zoneState[zone.id].debut existir, a criatura não for Chefe nem forçada, eliteCount couber no limite e o menor nível da área já alcançar o from desse poder: elite = debut, limpar debut e não sortear. Assim a primeira criatura a nascer depois do aviso é a Elite nova, e o Faro já mostra o caminho até ela.
* **Arquivos:** ServerScriptService/Server/Plugins/WorldSpawns.luau
* **Risco:** Médio. Não muda força nem chance geral, só a ordem de chegada. Conferir os testes que contam Elites e que a estreia acontece uma vez por área, não a cada pessoa que entra.

### telas2-8. Na 2ª derrota seguida a tela volta a dar dica sorteada, e a bolsa parece dinheiro (M)
* **Linha:** Perder dá vontade de tentar de novo, e fica claro por que perdeu?
* **Errado:** O iniciante perde 4 vezes para o Chefe 2, de 3 a 5 minutos cada. Uma das derrotas veio sem motivo e, em outra, o único motivo era igual ao anterior; nos dois casos a tela sorteia uma dica que serve para qualquer luta. Na derrota comum, a linha Sua bolsa ficou lá: 5 usa o desenho de saco de moedas da Banca. O que está em risco são 5 essências de elemento, mas a pessoa lê 5 de ouro, e o aviso ocupa mais espaço que o motivo.
* **Prova:** lutas_iniciante.txt: derrotas 32 (held), 33 (why vazio), 38 (held, weak) e 39 (só held). ResultPanel.tipFor pula o motivo repetido e cai em TIPS. Foto real tela_derrota.jpg (telas/zoom.jpg). ResultPanel.luau, linha 207: box("shop", ...).
* **Conserto:** Em DefeatTip, sempre acrescentar por último um motivo que leva a uma ação. Se o ouro pagar a próxima melhoria da arma: {k="arm"}, 'Você já tem ouro para melhorar a arma na Dona Brasa.' / 'You can afford a weapon upgrade at Dona Brasa\'s.' Senão, se o inimigo tiver nível maior: {k="level"}, 'Ele é nível 9 e você, 8. Um nível a mais já ajuda.' / 'It\'s level 9, you\'re 8. One more level helps.' Em tipFor, se só restar o motivo repetido, mostrar o repetido em vez de sortear. Na bolsa, trocar o saco e o número por um desenho e quantidade de cada elemento de o.slot.pouch, com 'Vença esta criatura para trazer de volta. Outra luta perde metade.'
* **Arquivos:** ReplicatedStorage/Shared/Logic/DefeatTip.luau, StarterPlayer/StarterPlayerScripts/Lib/ResultPanel.luau, ServerScriptService/Server/Plugins/CombatService.luau
* **Risco:** Baixo: texto e desenho. O teste de DefeatTip que espera lista vazia precisa mudar. Conferir se slot.pouch já chegou à tela quando o painel abre.

## Não conferido
1) Som: não ouvi nada. Conferi só se e quando ele é chamado.
2) Caçada de contrato perdida com Tentar de novo, levantar da fogueira, placa NOVA e Focus trancado: vistos no código e na bancada, não em foto real.
3) Dado, votação, prêmio, cozinha, relíquias e grupo foram julgados pela bancada. O dado não saiu na foto (a cena já tinha acabado); li o código e medi o movimento.
4) Diários com uma semente por robô: novato (semente 7) até a luta 30 e iniciante (semente 3) até a 45. Eles pulam a aula, escolhem criatura ao acaso e não fazem pedidos de amizade nem Memória do Dia. Gente de verdade encontra um pouco mais de novidade nos níveis 6 e 7.
5) Os textos em português nas fotos em inglês (título, criação, conversa, votação, convite) vêm do jeito da bancada. Não contei como defeito.
6) Vistos e deixados fora da lista de oito: a aula ainda manda apertar quando o risco entrar no verde (em cinza não há verde); as Opções não têm ícone em nenhuma linha; na decisão, Talentos de Espírito ajudam aqui aparece antes de existirem Talentos; no passado, as linhas verdes citam moradores que a pessoa não conhece; a tela de carregamento dá dica de golpe roxo a quem nunca lutou.
7) Não testei controle, letra maior (menos uma cena da Banca) nem a volta de quem jogou ontem.
Nenhum conserto foi aplicado. Provas em C:/cardsParry/.obra/achados/critica2/telas/: s1 a s5.jpg, zoom.jpg, z2.jpg, en, en2, en3, trocas.txt e lutas_*.txt. A medição das trocas novas está em cod/bancada/trocas2.luau (rodar com lune run trocas2).
