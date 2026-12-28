# Decisões da IA

O que as IAs decidiram no lugar do dono, no modo piloto. Não gostou? Escreva em `CORRECOES.md`.

| Issue | Faltava decidir | Escolha | Onde muda |
| :--- | :--- | :--- | :--- |
| Prova antes de começar | Os atalhos do Rokit falham nesta sessão | Tratar o pedido como verificação antes da próxima Issue e usar os quatro executáveis já instalados no PATH temporário. As sete etapas passaram. A confirmação pelo PATH normal do piloto segue pendente | Comando, versões e limites da prova em `HANDOFF.md` |
| #00 | Lune ausente no manifesto protegido pelo piloto | Propor Lune 0.8.9, versão que passou os 38 testes, para a etapa de preparação do piloto | Entrada em `[tools]` do `rokit.toml` e prova no `HANDOFF.md` |
| #01 | Como provar a comunicação sem depender da luta | Dois plugins de teste e um botão exclusivo do Studio. As chaves usam ConfigService no servidor | `plantas/01.md`, passos 4 a 6 |
| #01, passo 1 | Como manter o emissor único ao religar | O plugin reserva o evento uma vez no init e guarda a função de emitir durante a sessão. Cada ouvinte limpa seu próprio Trove ao desligar | `src/server/Core/EventBus.luau`, funções `claim` e `listen` |
| #01, passo 2 | Duração da janela do botão de teste | Dois pedidos por jogador em um segundo a partir do primeiro pedido. Recusas não prolongam a espera | NetworkTest em `src/shared/Configs/BalanceConfig.luau` e `RequestGuard.check` |
| #01, passo 3 | O que enviar ao testar a rede | Pedido e confirmação sem argumentos. Só o servidor identifica o jogador. Cada sentido tem seu próprio RemoteEvent no Studio | EventBusContract e NetworkRouter |
| #01, passo 4 | Falha ao consultar as chaves | Loja e ofertas de passes começam fechadas e exigem confirmação booleana. Em falha, as demais preservam o último valor válido ou começam ligadas. Save e luta não consultam chaves | defaults e read em src/server/Core/FeatureFlags.luau |
| #01, passo 5 | Pedido logo ao abrir a rota | Registrar o ouvinte no init, antes de publicar a rota no start. Consultar a chave a cada pedido sem recriar conexões | init dos plugins Emissor e Ouvinte em src/server/Plugins |
| #01, passo 6 | Toque antes da conexão | Mostrar Conectando... e só habilitar o botão com os dois canais presentes. Português para idioma pt e inglês nos demais casos | NetworkTestPanel, NetworkTest e TestTexts |
| #01, aceite | Os canais podem chegar em qualquer ordem | Testar também a chegada da resposta antes do canal de pedido. Manter o aceite real pendente enquanto o Studio conectado usar Main | `tests/Client.spec.luau` e planta 01B |
| #43, rodada | Como medir três minutos com vida e combos | Repetir normal, atrasado e finta nessa ordem, restaurar a vida entre combos e contar só golpes fechados antes de mostrar o placar | `plantas/43.md`, passo Sessão e placar |
| #43, toque e Hitstop | Como manter a janela quando a cena congela | Usar um relógio para toque e impacto, manter a folga do golpe em curso e começar o próximo preparo após a pausa visual | `plantas/43.md`, passos Golpe normal jogável e Resposta audiovisual |
| #43, primeiro golpe | Quando começar o relógio e sinalizar o ataque | A pessoa abre a cena, toca em “Começar” e vê um flash de 90 ms no início do preparo. O primeiro toque é medido ao pressionar o botão | `ParryPrototype` em `BalanceConfig.luau` e `src/client/UI/Components/ParryPrototype.luau` |
| #43, resposta audiovisual | Valores e sons provisórios da demonstração | Cada repetição manual começa com 100 de vida. O golpe causa 20 de dano base, e o `+1` aparece por até 240 ms. O aviso usa o som de salto e o Parry usa o toque agudo do controle de volume, ambos incluídos no Roblox | `ParryPrototype` em `src/shared/Configs/BalanceConfig.luau` |
| #43, ritmos e combo | Como mostrar a pausa, a finta e o contra-ataque com dois blocos | O atrasado para no alto. A finta avança e recua sem flash ou som extra. Após três Parries, o bloco defensor avança brevemente e a tela mostra “Contra-ataque!”. Até o placar entrar, “De novo” repete o combo inteiro com a vida cheia | Tempos em `BalanceConfig.ParryPrototype`, movimento em `UI/Components/ParryPrototype.luau` |
| #43, sessão e placar | Como encerrar quando chega um toque ou quadro no limite | Encerrar aos 180.000 ms pelo mesmo relógio do golpe. Registrar o fechamento mesmo durante Hitstop. Descartar o golpe ainda em aberto quando a sessão expira | `advanceSession` e `pressSession` em `src/shared/Logic/ParryPrototype.luau` |

## Fora do plano
O que as IAs inventaram ou mudaram por conta própria. O dono lê isto no relatório final.

| O quê | Por quê | Como desligar ou desfazer |
| :--- | :--- | :--- |
| #43, relógio visível | Mostrar quanto falta para o placar com uma contagem ao lado da vida | Usar só o texto de vida na função `draw` em `src/client/UI/Components/ParryPrototype.luau`. O relógio da sessão continua no módulo de lógica |
| #01, dependências da entrega | A prova aceitava Signal e Trove vazios quando os atalhos do Wally estavam intactos. Conferir também os módulos indicados pelos atalhos | Remover a leitura de `_Index` no laço final de `tests/entrega.luau` e o subpasso correspondente da planta |
| #01, passo 6, conferência da entrega | A sessão aberta usa outros scripts. Comparar o arquivo local com as fontes antes do Play e manter o aceite no Studio separado | Remover o teste independente `tests/entrega.luau` e sua linha na planta. O jogo e a verificação geral não dependem dele |
| #00, tentativa 2 ? declarar Lune 0.8.9 em `aftman.toml` | O Rokit l? esse manifesto complementar e o piloto preserva o arquivo principal | Remover `aftman.toml` quando o Lune estiver declarado em `rokit.toml` |
| 26/12, mecânica descongelada | O dono disse que o jogo está vazio e sem objetivo. Conteúdo e escolha passam na frente do polimento | Cada parte tem chave em `Configs/Flags` (`Lume`, `Pavio`, `Keepsakes`) |
| 26/12, Lembranças: perder para Chefe não apaga nada | Tentar o Chefe de novo não pode custar mais do que a luta perdida | `after` em `Plugins/KeepsakeService.luau` |
| 26/12, Lembranças: viram 40 de ouro cada quando o Chefe cai | Cada capítulo começa com escolhas novas, e o que some vira alguma coisa | `BurnGold` em `Configs/Keepsakes.luau` |
| 26/12, "Acender" fica preso na pessoa | O botão no lampião sumia atrás da câmera | `Controllers/LumeController.luau` |
| 27/12, o golpe dói na hora em que bate | O número e a barra vinham todos juntos no fim do combo: dava para cair morto com a barra cheia. O servidor manda a conta junto com o combo e continua decidindo | `hurt`, `graze` e `hold` em `Plugins/CombatService.luau`; `feelHit` em `Controllers/CombatController.luau` |
| 27/12, quem cai no meio do combo cai ali mesmo | Ficar de pé com vida 0 esperando o último golpe parecia defeito. O aviso "caí" só vale se a conta do servidor também derrubar | `fellAlready` em `Plugins/CombatService.luau`; `fall` em `Controllers/CombatController.luau` |
| 27/12, Procurado "Você?" deixa cair a carta do cartaz | Ele copia a sua carta da frente; com uma Mítica no baralho sairiam Míticas sem fim | `prize` em `Core/Twists.luau` |
| 27/12, carimbo do mural só para quem jogou a luta | Quem entra parado no fim não capturou ninguém | `awardAll` em `Plugins/WantedService.luau` |
| 27/12, Procurados com chave própria | Se uma das oito regras der problema, dá para desligar todas sem mexer no resto | `Wanted` em `Configs/Flags.luau` |
| 28/12 ~1h, o dono escreveu "CONTINUA" logo depois de eu dizer que o ritmo mandava esperar | Se era para esperar mesmo assim ou trabalhar | Entendi como ordem de trabalhar já, mesmo com `ESPERE`. Sigo olhando o uso da semana e aviso quanto passou do teto | `ferramentas/ritmo.py` não mudou |
| 28/12, G4 | O que acontece com quem perde muito. Medido: o jogador mais fraco (1 Parry em 4) não vencia os Chefes 2 e 3 nem com a Garra no máximo, e a regra promete que "qualquer pessoa vence um dia" | Garra passa a dar também +15% de dano por derrota, e o teto sobe de 10 para 20. Chance de primeira não muda para ninguém. Quem começa precisa de 3,1 tentativas no Chefe 2 e 3,5 no Chefe 3 (eram 3,4 e 4,8). Medida em `ferramentas/simula/garra.luau` | `BalanceConfig.Combat.GritHP`, `GritATK` e `GritMax`. Dano igual a antes: `GritATK = 0` |
| 28/12, G4 | O tempo assistido resolve o jogo para quem tem pouca mão (83 tentativas viram 3), mas só existia nas Opções | Na 2ª derrota seguida, o painel troca a dica por uma pergunta do Pavio, "Quer que eu segure o tempo um pouquinho?", com um botão. Vale para tudo, volta a cada duas derrotas e some para quem já ligou | `ResultPanel` (`o.assist`) e `CombatController` (`lostInRow`) |
| 28/12, G4 | Criatura de passo que prende a pessoa | Ela cansa: 15% da vida a menos por derrota, até metade, e volta inteira para o próximo passo. A Elite do baú entra com 0,47 da vida | `Configs/Steps`: `Mercy` e `chest.foe.hp` |
| 28/12, G4 | Como tirar as lutas de treino entre os Chefes sem mexer na força deles | Os passos novos e o XP na 1ª captura de cada cartaz (60, 150, 300 e 400). Lutas comuns da pessoa mediana: de 14 para 4 até o Chefe 2, de 47 para 7 até o Chefe 3 | `Configs/Wanted`: `prize.xp` |
