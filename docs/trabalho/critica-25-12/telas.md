# Crítico: telas

## Notas
* **Tela da interface entendida em 3 segundos por quem não lê português, com o polegar: 7** Aba com ícone, escolhido em dourado e botão grande funcionam. Título, criação, Memória do Dia, álbum, loja e resultado têm um botão principal claro. A conversa com morador e a decisão do contrato são só frases em botões iguais. E o botão mais chamativo do Menu (Descansar) não funciona longe da fogueira. FALTA: Ícone e botão principal na conversa e na votação; o botão Descansar dizer a verdade sobre a distância; o NOVO! uma vez só por novidade; Focus trancado e barra de XP legíveis.
* **Transição entre telas: toda troca tem movimento de 0,15 a 0,35 s e som: 5.5** Estão certos: prêmio (0,25 a 0,35 s), dado (0,20 e 0,25 s), votação saindo, aba do Menu (0,16 s) e saída da luta (cortina que fecha em 0,16 s e abre em 0,26 s). São corte seco: todas as páginas do título, criação para passado, passado para o mapa e o painel do mapa. O Menu e a conversa já surgem inteiros no 1º quadro e só andam 14 e 24 px. FALTA: Tirar os cortes do título, da criação e do painel do mapa, e fazer Menu, conversa, votação e convite virem de fora da tela.
* **Esta tela parece feita para este jogo?: 7.5** Álbum com silhuetas, carta de verdade no detalhe, aventuras com o boneco e a carta, passado, fogo na medalha S e carta virando são do jogo. Banca, Grupo, Opções e Descanso são a mesma lista de linhas roxas e serviriam em qualquer jogo. FALTA: A Dona Brasa na Banca e, se couber, a fogueira viva no Descanso.
* **O que dá para tirar sem ninguém sentir falta?: 7** Os textos já são curtos. Sobra o NOVO! repetido na aba, na página, na seção e na linha para a mesma coisa. Sobra também a caixa de texto no alto da Banca, que só existe porque os botões não mostram que estão longe. FALTA: Tirar o NOVO! da aba e da página, deixando só um ponto, e trocar o aviso da Banca pelo estado do botão.

## Defeitos

### telas-1. O título inteiro troca de página em corte seco (P)
Linha: Transição entre telas: toda troca tem movimento de 0,15 a 0,35 s e som
Errado: JOGAR, Visual, Créditos e Voltar: no quadro seguinte ao toque a tela antiga sumiu e a nova está inteira, parada, no lugar final. Só o fundo de Qual aventura? escurece em 0,25 s; Visual e Créditos não têm nem isso. O som é o do botão. Voltar não tem som de fechar. É a primeira troca de tela que o jogador vê.
Prova: Filmei quadro a quadro na bancada: tiras titulo_jogar, jogar_volta e visual2 (q0 a q4). Do q1 (0,017 s) ao q4, cartões e botões não se movem. Código: Controllers/IntroController.luau:205-214 (back e open só trocam Visible) e Lib/TitlePages.luau:52-58.
Conserto: Em back(), antes do laço que destrói os filhos de sub: `UI.leave(sub, 16) Sfx.play("close")`. Em open(), antes de esconder: `UI.leave(menu, -14) UI.leave(logo.frame, -14) Sfx.play("page")`. Em page() de TitlePages, com task.defer: cada filho direto de f começa 16 px abaixo e sobe com UI.tween em 0,2 s, menos os cartões do passado, que já sobem. Fazer o mesmo com os filhos de sub em Visual e Créditos.
Arquivos: StarterPlayer/StarterPlayerScripts/Controllers/IntroController.luau, StarterPlayer/StarterPlayerScripts/Lib/TitlePages.luau
Risco: Baixo. UI.leave usa uma cópia sem função, então não atrasa o toque. Conferir que title("adventures"), que abre com a cortina preta, não toca o som duas vezes.

### telas-2. Criação, passado e chegada ao mapa: a tela pisca e some (P)
Linha: Transição entre telas: toda troca tem movimento de 0,15 a 0,35 s e som
Errado: Ao tocar em Pronto, a criação some num quadro e o fundo escuro volta a claro antes de escurecer de novo: dá uma piscada do mapa entre as duas telas. Ao escolher o passado, os três cartões e o fundo desaparecem num quadro e a pessoa está no mapa. É o fim da criação, e a escolha não ganha nenhum destaque. A pergunta Já sabe lutar? some do mesmo jeito.
Prova: Tiras criacao_pronto (q0 escuro, q1 claro), passado_fim (q0 com cartões, q1 só o mapa) e aula_ja (q1 vazio). Código: `f:Destroy() done()` em Lib/TitlePages.luau nas funções lesson, create e past.
Conserto: Trocar nos três lugares `f:Destroy()` por `UI.leave(f, -16, 0.25) f:Destroy()`: a tela velha ainda cobre enquanto a nova escurece, e a piscada acaba. Em past, antes disso, UI.gold(b, true) no cartão tocado e task.wait(0.15), com uma trava contra o segundo toque.
Arquivos: StarterPlayer/StarterPlayerScripts/Lib/TitlePages.luau
Risco: Baixo. A cópia leva os bonecos desenhados com ela; num celular fraco pode custar um quadro.

### telas-3. Menu, conversa, votação e convite já aparecem inteiros no primeiro quadro (P)
Linha: Transição entre telas: toda troca tem movimento de 0,15 a 0,35 s e som
Errado: A janela do Menu ocupa quase toda a tela do celular e surge opaca de uma vez, 14 px abaixo do lugar. A conversa surge 24 px abaixo, a votação 18 px e o convite 24 px acima. A duração (0,18 a 0,22 s) e o som estão certos, mas o olho vê um corte com um tremido. Ao fechar, a janela desliza e some: entrada e saída não combinam.
Prova: Tiras menu_abre e conversa: no primeiro quadro em que aparecem (q1 e q3) a janela já cobre tudo. Código: Controllers/HubController.luau:274-275, Controllers/StoryController.luau:252-254, Controllers/StoryVote.luau:43 e 66, Controllers/HubController.luau:324-330.
Conserto: Começar fora da tela e manter o tempo. Menu: `win.Position = at + UDim2.fromOffset(0, WIN_H + 40)` com 0,22 s. Conversa: `dlg.Position = UDim2.new(0.5, 0, 1, h + 8)`. Votação: Position inicial `UDim2.new(0.5, 0, 1, h / 2 + 8)`. Convite: Position inicial `UDim2.new(0.5, -150, 0, -110)`.
Arquivos: StarterPlayer/StarterPlayerScripts/Controllers/HubController.luau, StarterPlayer/StarterPlayerScripts/Controllers/StoryController.luau, StarterPlayer/StarterPlayerScripts/Controllers/StoryVote.luau
Risco: Baixo. O Coach e o foco do controle leem a posição do botão: conferir se esperam a janela parar. Se Resting mudar durante a abertura, o tween de settlePlace assume.

### telas-4. O botão mais chamativo do Menu não funciona longe da fogueira (M)
Linha: Tela da interface entendida em 3 segundos por quem não lê português, com o polegar
Errado: O Menu abre em qualquer lugar do mapa e na primeira vez cai na aba Fogueira, com Descansar em moldura dourada e aceso. Quem está a mais de 16 passos toca e recebe uma faixa vermelha, que ainda cobre o título, o ouro e os Selos. O mesmo acontece com cozinhar, óleo, trocar Talento, mexer no deck e comprar na Banca: tudo parece ligado e tudo nega. A regra só está escrita na Banca, em cinza pequeno.
Prova: Tira longe (q0 a q4): botão dourado e aviso Chegue perto da fogueira ou da banca. Código: Lib/MenuCamp.luau:42 (mark = true, off só enquanto espera) e Server/Plugins/TrainerService.luau:101, 116, 149, 164, 188, 205, 281 e 366 (far).
Conserto: No contexto c do HubController, criar c.near = o corpo está a até 16 passos de algum W.Fires, medido no draw. Em MenuCamp (Descansar, Cozinha, Óleo), MenuTrainer (trocar Talento) e MenuCards (deck): se não c.near, passar off = true e trocar a explicação por Só na fogueira, com o ícone camp. Na Banca, o mesmo com a regra de nearStall (20 passos da banca, ou 14 da Dona Brasa). Longe da fogueira, a aba inicial vira Cartas. O servidor continua conferindo.
Arquivos: StarterPlayer/StarterPlayerScripts/Controllers/HubController.luau, StarterPlayer/StarterPlayerScripts/Lib/MenuCamp.luau, StarterPlayer/StarterPlayerScripts/Lib/MenuCards.luau, StarterPlayer/StarterPlayerScripts/Lib/MenuTrainer.luau, StarterPlayer/StarterPlayerScripts/Lib/MenuMore.luau
Risco: Médio. A distância do cliente pode divergir um pouco da do servidor: usar 15 na tela. Redesenhar quando Resting mudar. Conferir a tela com o Coach e o PadFirst.

### telas-5. Na conversa, aceitar, ajudar e sair são botões iguais (M)
Linha: Tela da interface entendida em 3 segundos por quem não lê português, com o polegar
Errado: Aceitar contrato, Posso ajudar em algo? e Sair têm a mesma cor, o mesmo tamanho e nenhum ícone. Na decisão final, a escolha mais importante da história, Enfrentar, Capturar e Conversar também são três retângulos iguais, só com texto e com uma segunda linha cinza de 12 px. Quem não lê a língua não sabe qual luta, qual gasta Selo e qual rola o dado. O resto do jogo usa dourado no principal e ícone em tudo.
Prova: Cenas conversa, decide, decide_brasa e voto (folha 06, inglês e português). Código: Controllers/StoryController.luau:181-196 (optionRow) e Controllers/StoryVote.luau:55-64.
Conserto: Em optionRow e em StoryVote, pôr um ícone de 24 px à esquerda conforme o.id: accept = check, end_fight = attack, end_capture = seal, end_talk = heart, close = back (todos já existem em Icons). Texto alinhado à esquerda a partir de 44 px, igual nas duas telas. UI.gold só em accept. Em end_talk, o número do dado (12+) à direita, em T.accent.
Arquivos: StarterPlayer/StarterPlayerScripts/Controllers/StoryController.luau, StarterPlayer/StarterPlayerScripts/Controllers/StoryVote.luau
Risco: Baixo. Não dar dourado a nenhum dos três finais, porque nenhuma escolha é a certa. A linha mais comprida perde uns 30 px: conferir o corte com a letra maior.

### telas-6. O NOVO! aparece até quatro vezes para a mesma coisa (P)
Linha: O que dá para tirar sem ninguém sentir falta?
Errado: Uma relíquia nova acende NOVO! na aba Treinador, na página Itens, no título RELÍQUIAS e na própria linha. No nível 8 sem nada visto são 7 ou 8 etiquetas amarelas na mesma tela, mais fortes que o botão principal. Cada uma cobre a borda da aba e encosta no nome dela.
Prova: Cenas itens, carta, cards e camp (folhas 01 e 02): em itens há NOVO! em 4 abas, na página, na seção e na linha. Código: Controllers/HubController.luau, mark() em rail; Lib/MenuKit.luau:113, 138, 148 e 170.
Conserto: Deixar a palavra só na linha ou carta que é nova. Na aba (rail) e na página (MenuKit:170), trocar K.badge por um quadradinho T.accent de 10 px com contorno T.ink, em UDim2.new(1, -14, 0, 4). Em K.section (148), tirar a etiqueta quando alguma linha embaixo já tem.
Arquivos: StarterPlayer/StarterPlayerScripts/Lib/MenuKit.luau, StarterPlayer/StarterPlayerScripts/Controllers/HubController.luau, StarterPlayer/StarterPlayerScripts/Lib/MenuTrainer.luau
Risco: Baixo. Manter o nome Badge na peça, porque mark() procura por ele. No meu teste nada tinha sido visto, então um jogador comum vê menos etiquetas ao mesmo tempo.

### telas-7. O painel do mapa some e volta num estalo (M)
Linha: Transição entre telas: toda troca tem movimento de 0,15 a 0,35 s e som
Errado: Nível, ouro, objetivo e botão Menu desaparecem em um quadro quando abre conversa ou Menu. Na volta aparecem de repente, até 0,25 s depois de a janela ter ido embora, porque o painel só é conferido 4 vezes por segundo: primeiro surge o Menu, depois o resto. Acontece dezenas de vezes por hora.
Prova: Tira passado_fim: q1 tem só o botão Menu, q2 já tem o painel inteiro. Tira conversa: q2 com painel, q3 sem. Código: Controllers/WorldHud.luau:297 (col.Visible dentro do laço de 0,25 s) e Controllers/HubController.luau:270 e 415.
Conserto: Em WorldHud, uma função showCol(on): se mudou, desliza col da esquerda (X de -215 até o lugar de sempre) em 0,18 s com UI.tween; na saída, faz o contrário e só então põe Visible = false. Chamar também nos sinais Dialog, MenuOpen, InBattle, Arena e Cinema, para não esperar o laço. O botão Menu vem de cima do mesmo jeito.
Arquivos: StarterPlayer/StarterPlayerScripts/Controllers/WorldHud.luau, StarterPlayer/StarterPlayerScripts/Controllers/HubController.luau
Risco: Baixo. Na entrada da luta o painel tem de sumir na hora: a cortina cobre, então ali vale Visible = false sem movimento.

### telas-8. A Banca não tem ninguém: é a mesma lista das Opções (M)
Linha: Esta tela parece feita para este jogo, ou serviria em qualquer outro?
Errado: Banca, Grupo, Opções e Descanso são a mesma pilha de linhas roxas com ícone à esquerda e botão à direita. A Banca é da Dona Brasa, tem nome e fala própria, mas ela não aparece: o que há é um saco de dinheiro e uma frase cinza. Treinador, Carta, Espécie e Memória do Dia têm uma figura grande à esquerda e se reconhecem de longe.
Prova: Cenas banca, grupo, opcoes e camp_novato (folhas 01 e 03) lado a lado com treinador e dia (folha 02). Código: Lib/MenuMore.luau:58-66.
Conserto: Em M.shop, trocar a primeira linha por uma coluna de 158 px à esquerda, igual à do Treinador: a Dona Brasa animada (Animator com Story.Npcs.brasa.app, pose talk), o nome em T.fontPixel e uma fala curta. A lista de compras fica à direita, em K.list(c.body, "", 166, 0, K.W - 166, K.H).
Arquivos: StarterPlayer/StarterPlayerScripts/Lib/MenuMore.luau
Risco: Baixo a médio. A linha fica com cerca de 350 px: conferir a explicação do óleo em português com a letra maior e a parte da loja paga (desligada), que usa a mesma lista.

### telas-9. Quem levanta da fogueira pula de um lugar para o outro (P)
Linha: Transição entre telas: toda troca tem movimento de 0,15 a 0,35 s e som
Errado: Para sentar, o boneco anda até o lugar (0,2 a 0,7 s). Para levantar, ele e a criatura somem do banco num quadro e reaparecem onde o corpo ficou parado, que pode estar a vários passos dali. Sentar e levantar também não têm som. A câmera desliza 0,4 s, então o pulo aparece bem no meio da tela.
Prova: Lido em Controllers/CampCircle.luau: sit() usa UI.tween (linhas 103-106); rise() (linhas 114-125) faz c.part:Destroy() e rig.bb.Enabled = true no mesmo quadro. O arquivo não tem nenhum Sfx. Não tenho foto disso.
Conserto: Em rise(): se rig.bb.Parent existe e a pessoa não está em luta, an:setBase("idle"), an:play("walk") e UI.tween(c.part, 0.2, { Position = rig.root.Position }); só depois de 0,2 s destruir a peça e ligar rig.bb. Para o jogador local, Sfx.play("step") ao sentar e ao levantar. Em luta, saída ou renascimento, manter o corte de hoje.
Arquivos: StarterPlayer/StarterPlayerScripts/Controllers/CampCircle.luau
Risco: Médio. campers[p] é limpo antes do movimento: se a pessoa sentar de novo em 0,2 s, a peça antiga ainda tem de ser destruída. O teste R2_sentado cobre isso.

### telas-10. No Focus, o que ainda está trancado não dá para ler (P)
Linha: Tela da interface entendida em 3 segundos por quem não lê português, com o polegar
Errado: Os galhos A, B e o Ápice ficam com texto cinza de 11 px atrás de um véu preto. É justamente o que a pessoa quer ler para decidir para onde levar a carta. O contraste calculado é 1,9 para 1, quando o mínimo para texto pequeno é 4,5. Num celular no sol, some.
Prova: Cena focus (folha 02, inglês e português): Long Breath e Heavy Strike quase invisíveis. Código: Lib/MenuCards.luau, focusPage, UI.off(b, true); o véu tem transparência 0,38 (Lib/UI.luau:180-193).
Conserto: Em focusPage, quando houver why e não for espera do servidor: em vez de UI.off, usar b.Active = false, b.AutoButtonColor = false e BackgroundColor3 = T.bg, sem véu. O nome fica em T.dim e a explicação em T.dim com 12 px. O cadeado que já existe na linha de cima continua dizendo que está trancado.
Arquivos: StarterPlayer/StarterPlayerScripts/Lib/MenuCards.luau
Risco: Baixo. Conferir que o foco do controle pula botão com Active = false, como já faz com UI.off.

### telas-11. O texto dentro das barras de XP e de Sync não se lê (P)
Linha: Tela da interface entendida em 3 segundos por quem não lê português, com o polegar
Errado: No resultado, Nv 7 319 / 412 é letra branca de 11 px em cima de azul claro, ainda cortada pelos riscos da barra. No cartão, Sync 100% é branco sobre dourado. O contraste do branco com o azul é 1,45 para 1; só o contorno fraco segura. O número que mostra quanto falta para subir de nível, logo depois da vitória, não se lê.
Prova: voltafotos 57 e 902 (painel de vitória ampliado) e cena carta (Emberling, Sync 100%). Código: Lib/UI.luau:241 (TextSize 11, TextStrokeTransparency 0,55) e Lib/ResultPanel.luau, barra de 16 px.
Conserto: Em UI.bar: TextStrokeTransparency = 0 e TextSize = 12 quando a barra tiver 14 px ou mais. No ResultPanel, deixar a barra sem texto e escrever Nv 7 à esquerda e 319 / 412 à direita, numa linha de 14 px acima dela.
Arquivos: StarterPlayer/StarterPlayerScripts/Lib/UI.luau, StarterPlayer/StarterPlayerScripts/Lib/ResultPanel.luau
Risco: Baixo. A barra de vida da luta usa a mesma função: conferir a cena luta depois. O painel de resultado cresce uns 14 px; checar com 3 linhas de novidade em 375 px de altura.

### telas-12. O convite de grupo cobre o painel do objetivo no celular (P)
Linha: Tela da interface entendida em 3 segundos por quem não lê português, com o polegar
Errado: Em 667x375, a plaquinha do convite abre no meio e fica por cima da ponta do painel: corta o número de Selos e o texto do objetivo (Someone needs yo). Os avisos rápidos já desviam desse painel; o convite não. Ela fica ali até 20 s.
Prova: Cena convite, folha 05. Código: Controllers/HubController.luau, showInvite, Position fixa em UDim2.new(0.5, -150, 0, 60). O desvio que já existe é toastShift() em Lib/UI.luau.
Conserto: Exportar toastShift como UI.shift(gui, largura) e somar o valor ao X do convite, na posição inicial e na final. Ele passa a começar depois de 208 px, como os avisos.
Arquivos: StarterPlayer/StarterPlayerScripts/Lib/UI.luau, StarterPlayer/StarterPlayerScripts/Controllers/HubController.luau
Risco: Baixo. Conferir que a plaquinha não encosta no botão Menu: ela fica em y = 60 e o botão acaba em 52.

## Não conferiu
1) Nenhuma tela do Menu, da conversa, da votação, do dado ou da criação aparece nas fotos do Studio que olhei: o robô fica de luta em luta. Essas telas foram julgadas pela bancada. As fotos do Studio serviram para resultado, derrota e carta nova.
2) A bancada não desenha o apagar de UI.leave (CanvasGroup). A saída do Menu, da conversa e da carta foi conferida só no código: 0,18 s com som de fechar.
3) Não ouvi os sons. Conferi se e quando são chamados, não se combinam.
4) Viagem entre fogueiras não existe neste código: ninguém escolhe outra fogueira no Menu. O que há é trocar de aventura, com cortina de 0,3 s, 0,3 s parado e 0,35 s abrindo, só com o som do botão.
5) Entrada da luta: a cortina já começa fechada (preto no 1º quadro) e abre em 0,26 s com som. Saída: 0,16 + 0,26 s com som. Achei aceitável, mas só li o código; é do crítico da luta.
6) Boneco pulando ao levantar da fogueira: lido no código, sem foto.
7) Os textos em português nas fotos em inglês (título, conversa, votação) vêm do jeito da bancada, que abre em português e troca o idioma com a tela aberta. Não contei como defeito.
8) Não testei com o controle na mão nem com a letra maior. No código, o B do controle dentro de uma carta volta sem movimento e sem som, ao contrário do botão Voltar (HubController, Cancel).
As provas estão em C:/cardsParry/.obra/achados/critica/telas: en e pt (62 telas), tiras (quadro a quadro) e v3.jpg (resultados). O tudo.png de tiras guarda só a segunda leva (longe, menu_fecha, dado2, aula_ja, visual2, cancela). A primeira leva (menu_abre, conversa, titulo_jogar, jogar_volta, criacao_pronto, passado_fim) está nos .html da pasta; para remontar a folha: bash folha.sh menu_abre conversa titulo_jogar jogar_volta criacao_pronto passado_fim.