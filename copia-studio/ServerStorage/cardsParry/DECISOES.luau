--[[
DECISOES: o que a IA escolheu no lugar do dono. Não gostou de algo, escreva em CORRECOES. (Notas antigas: git, commit ed0f2e0.)

LUTA
 Lutas mais longas: criatura comum perto de 1 minuto, Chefe de 3 a 8. Antes acabavam em segundos.
 Chefe tem 3 fases (66% e 33% da vida), cada uma com fala, ritmo, música e arena próprios. O primeiro ataque da fase mostra a novidade com metade do dano. (Desligar o meio dano: Combat.FirstLook = 1)
 Preparo, golpe e queda da Postura dos Chefes têm desenho só deles (BossSprites). A toca do Chefe 2 se fecha a cada fase.
 As 17 comuns têm preparo, golpe e "levou o golpe" no próprio desenho (SpriteArt; encaixe em SpriteGen, light). Golpe e "levou" com uma fase só, para a luta não guardar mais desenhos.
 Bote e câmera do inimigo são medidos no desenho (Lib/SpriteBox): a carta nunca é tapada e o Chefe armado cabe abaixo do painel.
 Silêncio de Chefe: a tela diz "Não acabou...", sem dizer quanto falta.
 Chefe 2 bate 53 (era 48) e Chefe 3 bate 70 (era 55), porque a mostra com meio dano deixou os dois mais fáceis.
 Defesa da carta da frente protege o Treinador. Mira sem óleo marca (+10%); Bênção do Suporte dá +30%; o Mago detona a marca.
 Garra: cada derrota para um Chefe dá +20% de vida contra ele, até 10 vezes (eram 5: o robô mais fraco, que acerta 1 Parry em 4, passava 4 horas sem vencer o Chefe 2 em 3 de cada 4 aventuras; com 10, vence em umas 10 tentativas. Quem vence antes da 6ª não sente diferença). Some na vitória. Não vale na Memória do Dia. (Desligar: Combat.GritHP = 0)
 Tentar de novo: botão na tela de derrota do Chefe e da caçada de contrato, com o Frasco como estava no começo. Em grupo, voltam juntos os que perderam juntos e estão livres.
 Estilo em degraus que crescem (40, 110, 210, 340, 500); golpe levado tira 30 pontos e mais 20% do total.
 Chefe muda de fase com uma cena de 2 segundos (câmera nele, rugido, fala). Domínio também tem 1,6 s para a arena mudar. O golpe dele espera nos dois casos.
 Elites entram em escada: Veloz e Sedenta no nível 3, Blindada 5, Furiosa 7, Refletora 9, Traiçoeira 11. (Números: Configs/Enemies, campo from)
 Refletora nunca mata: deixa com 1 de vida. Break também estoura o escudo da Blindada. Elite tem +35% de vida, +25% de dano, +50% de XP.
 Esquivar sempre é seguro e lento; Parry é rápido e arriscado. Fica assim: quem tem dificuldade também vence, só demora mais.
 Em grupo, os dois primeiros ficam lado a lado e os outros dois no vão de trás. A câmera mexe menos para ninguém sair da tela.
 Chefe não tem fila. Ajudante em Chefe trancado ganha 1 Selo, sem carta. Sem dica de captura em Chefe.
 Cada tipo de golpe tem forma, cor e som próprios: normal é roda, atrasado é quadrado, especial é losango roxo de quatro pontas (só Esquiva ou Armadilha).
 Luta de Chefe que passa de 20 rodadas esquenta: a memória se rasga e o dano dele sobe 5% por rodada. Ninguém fica preso numa luta sem fim. (Desligar: Combat.HeatStep = 0)
 Domínio (nível 4, 2 AP): a carta da frente muda a arena por 3 turnos, um efeito por elemento, para o grupo todo. (Números: BalanceConfig.Domain)
 Sequência: cada vitória seguida no mapa, do nível 3 em diante, deixa as criaturas mais bravas e o prêmio maior; perder ou descansar zera. (Desligar: Streak.Hit = 0)
 Quem cai em grupo tem o Último Fôlego: um toque por rodada dá 1 AP a quem tem menos. Quem está de fora pode pedir para entrar na 1ª rodada ou assistir.
 Primeira luta com dois inimigos: a Gotinha cai só com Atacar e ensina a defender; a Pluma ensina técnica forte, Break e captura. Antes era o contrário, e a primeira técnica aparecia FRACA. Os botões aparecem um de cada vez, e o Selo só abre com a Pluma quebrada ou com menos de 45% da vida: antes ele acabava com a aula no 1º turno. (Número: Lesson.SealBelow)
 O servidor espera até 1 segundo pela defesa de quem tem internet ruim. Antes eram 0,4 s, e um Parry certo virava golpe levado. (Número: Combat.NetworkGraceMs)
 No máximo 3 clarões de tela por segundo, com trava. "Menos clarão" também tira o branco do corpo de quem luta. No Chefe o clarão do "já!" é mais fraco, porque ele ocupa muita tela. No "já!" a forma do aviso engrossa: é o sinal de quem joga sem som, sem cor ou com "Menos clarão".
 Contra Chefe a câmera se ajusta à tela para ele caber inteiro entre o painel e os botões, e a mensagem do turno fica à esquerda.
 Golpe segurado e finta são explicados nas duas primeiras vezes da sessão. Depois a tela só diz DEFENDA!.
 Com menos de 40% da vida o Frasco fica dourado e manda no lugar do Overdrive.

CRIATURAS E NÍVEL
 A criatura acompanha o nível de quem chega (1 abaixo) até o teto da área. Em grupo vale o nível mais baixo. Muito mais fraca, foge.
 XP: 125 no primeiro nível, 22% a mais por nível. O 2º e o 3º Chefe chegam antes do que a tabela antiga dizia; a curva ficou e a tabela foi corrigida.
 Área cheia abre mais vagas (até 11). A partir de 25 s a criatura vencida volta. À noite perto de metade das comuns dorme.
 Memória do Dia tem força própria: com os números dos Chefes 2 e 3, iniciante perdia 100% das vezes em dois de cada três dias.
 Na regra Sem Frasco ele bate 20% mais fraco: era a única regra que quase zerava a chance do iniciante. (Número: Logic.DailyRules, enemyHit)
 O objetivo na tela só manda para um Chefe quem está a um nível dele. O Chefe aceita o desafio antes disso.
 Enquanto falta nível, a seta mostra a Memória do Dia se o prêmio de hoje não saiu e ela está até 2 níveis acima: com 3, o iniciante vencia só 13% na pior regra.
 A placa NOVA só aparece com 4 espécies no Álbum: antes disso quase tudo é novo. O Álbum abre com 3 espécies ou nível 2: a aula termina com 2.
 Estreia de Elite: subiu de nível e abriu poder, a próxima criatura a nascer na área é ela, 1 vez por área e servidor. Só ordem de chegada. (WorldSpawns, announce)

CARTAS E TREINADOR
 Três Talentos mudaram de nome, porque o nome já era de outra coisa: Guarda Final (era Muralha), Mesa Farta (Banquete) e Em Coro (Sincronia).
 Talentos e relíquias mais fortes, porque os antigos quase não mudavam a luta. Trocar talento custa 150 de ouro na fogueira. Um óleo por vez.
 Passado do personagem escolhe o atributo da primeira oferta. Fundir e soltar carta: ouro 8, 20, 45 por raridade.
 Carta de contrato vem em qualquer final. Memória do Dia repetida paga como criatura comum.
 Prêmio raro: carta da espécie 3% (Elite 8%), relíquia 5% em Elite e 10% em Chefe; Rank alto e Banquete aumentam; nunca passa de 50% nem de 3 vezes.
 Materiais ficam na bolsa até descansar. Perder para o mapa deixa a bolsa em risco: vencer quem te derrotou salva; desistir perde metade.
 Relíquia usada em 15 vitórias ensina a passiva a uma carta. No máximo 2 cartas com passiva aprendida.
 Melhorar a arma até +5 com a Dona Brasa (5% por nível): sobrava ouro demais no fim.
 Cada conta nasce com cabelo, tinta e roupa próprios, e a pele segue o avatar do Roblox. Dá para trocar no Visual.
 O menu começa pequeno e cresce: cada parte aparece quando a pessoa descobre aquilo (Shared.Logic.Unlocks).

HISTÓRIA
 Em grupo: a escolha de quem fala com o morador já é o voto; 15 s; empate vai para o d20 na tela de todos; sem votos, nada é decidido.
 O dado usa um atributo por contrato, até 4 Talentos, mais 2 do passado. O resultado fica gravado na hora. 20 natural dá 2 Selos.
 Amizade sobe só por missão (9 missões, 9 cenas). A consequência tardia aparece uns 10 minutos depois, uma única vez.
 Encontros na estrada: 8 pessoas, um por vez, sem repetir até acabar a lista; prêmio pequeno sempre mostrado no botão.

MUNDO E TELA
 Mundo em blocos, câmera própria (campo de visão 48), fogo e ícones em pixel. Morador desvia de obstáculo. Tecla F examina pista.
 Moradores: trabalho das 6h às 18h30 (Mara pesca, Tito escreve, Dona Brasa martela), fogueira até 23h (sentados, com caneca), casa no resto (cochilam e acordam quando alguém chega).
 Cada elemento tem um horizonte próprio na luta (ArenaHorizon). O fundo anda em grupo, com BulkMoveTo, e nunca passa na frente da plataforma.
 Cada trilha tem um marco que se vê de longe: ferreiro de pedra, árvore-avó, subida dos cata-ventos com a pedra furada, pipa do espantalho (Map/Landmarks, lugares em World.Marks).
 Lampiões e janelas acendem às 17h20 e na tempestade, antes de escurecer. A noite ficou mais clara, porque sumia gente no escuro. (WorldSense.lamps, LightMood)
 Bandeirinha e folha somem quando tapam o morador que está ao alcance.
 A subida do Pico é do bioma do pico, com neve que cai para cima. Mudar bioma gasta os mesmos sorteios de antes, para o resto do mapa não sair do lugar.
 Raio e trovão só na tempestade, no mapa. "Menos clarão" tira o raio e deixa o trovão.
 Focus: Dente Afiado, Último a Cair, Sem Freio, Rede de Segurança. Em inglês o 3º Chefe é High Stormcrown.
 Aba Grupo: a fogueira com quatro lugares. Passado, Talentos e Opções têm desenho em cada linha, para quem não lê a língua.
 Mochila, lista de jogadores e danças do Roblox ficam escondidas. Sem placa desenhada por cima de tudo: ela não aparece no Roblox.
 Idioma: português para quem usa o Roblox em português, inglês para o resto, com opção de troca. Opções é a engrenagem ao lado do X.
 O nome escolhido na criação é só daquela aventura. Para os outros aparece o nome do Roblox, para ninguém ter dois nomes no grupo e nos convites.
 Na fogueira, fechar o Menu não levanta: levanta quem anda, conversa ou luta.
 Toda troca de tela usa a mesma peça (Lib/UI: enter, leave, show): entra em 0,22 s, sai em 0,18 s, com som, e o toque vale desde o primeiro quadro.
 Longe da fogueira ou da banca o botão principal é Ver o caminho. Os três finais de contrato nunca têm botão dourado: nenhuma escolha é a certa.
 Com a bolsa em risco, Descansar não fica dourado: descansar ali custa metade dela.
 Qualquer final da primeira luta conclui a primeira luta. Pular o filme não pula a aula: pergunta "Aprender a lutar" ou "Já sei jogar".
 JOGAR mostra 3 aventuras. Nome recusado pelo filtro do Roblox não prende ninguém: o jogo segue e dá para trocar depois.

SAVE, GRUPO E CONTA
 O save é do servidor onde a pessoa está: a trava é renovada a cada gravação (cada pessoa, a cada 45 s) e solta na saída. Outro servidor espera em vez de abrir uma cópia velha.
 Na saída, tenta gravar por até 93 s; com o servidor fechando, por 27 s. Recado de um servidor para outro fica guardado dentro do save de quem recebe.
 Campo estragado no save custa só aquele campo. Carta de uma versão mais nova do jogo fica guardada e volta quando o servidor atualizar.
 Nome da aventura só aparece para a dona, com até 16 letras, e passa no filtro do Roblox no máximo 1 vez por minuto.
 Trocar de aventura leva à última fogueira dela. Banquete e prêmio do dia são por aventura; código de presente é por conta. 8 códigos errados: espera de 5 minutos.
 Em grupo, só quem cozinha paga a refeição. Descansar não tem chave de desligar, porque o jogo depende disso.
 Um convite de grupo por vez. Recusou, a mesma pessoa espera 60 s para convidar de novo; sem resposta, 20 s.
 Placar do dia: uma linha por conta em cada tamanho de grupo. Vale o dia em que a luta começou. A lista tem no máximo 60 s de atraso.
 Óleo pede 3 materiais do elemento, já guardados na fogueira.
 Código do teste fechado: FAISCA50, vale até 31/03/2027.

LOJA (desligada: Flags.Shop = false, sem produto de verdade)
 Só passes, sem moeda paga nem caixa surpresa. Saque 2x dobra a chance de prêmio raro, mostra as chances e só aparece onde o Roblox permite. Mochila+: 80 cartas. Ganhos 2x: ouro e XP em dobro, contrato inclusive; não vale para Selo nem carta.
 O Banquete de graça do dia conta antes do 2x pago. Título e moldura do VIP são emprestados: saem se o passe sair.

SOM
 Música e efeitos feitos por código com os sons do próprio Roblox. Cada região tem a sua melodia, e a trilha entra só em momentos marcados. As faixas de terceiros da loja não foram usadas, por ordem do dono.
 Tudo sai por uma mesa só (Lib/Mixer), com limitador: a soma nunca estoura. O aviso de golpe abaixa a música enquanto soa. As vozes se abrem no estéreo e a melodia tem eco no compasso, menos na hora de se defender.
 Aviso de golpe e Parry foram medidos no som gravado do jogo (ferramentas/ouvido): uns 15 a 25 dB acima da música na melhor faixa, 7 ou mais nos piores casos. "Lá vem" tem um timbre que a música não usa.
 Todo arquivo de som fica carregado num banco (Lib/Sfx, SfxBank). Sem ele o Roblox descarregava o arquivo e o som começava 0,3 s depois do pedido: o "já!" do golpe especial chegava tarde.

NÃO FEITO DE PROPÓSITO
 Publicar, gastar dinheiro ou Robux, ligar a loja.
]]
return true
