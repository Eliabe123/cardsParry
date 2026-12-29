# PEDIDO DO DONO (28/12/2026, ~20h40) — ordem de agora

> "gostaria que vc aplicasse as mudanças... que definimos antes... e dps disso focar totalmente em desing..... melhore... quero que vc use de exemplo ELEONS (roblox), palword e DIABLO (só se vc achar legal) ou se vc preferir um falso 3d também pode ser... na visão de diablo.. enfim faça oq for ficar mais bonito blz? oq vc ou outra IA vão conseguir deixar na melhor qualidade (independente do tempo)"

Ordem (registrada pelo CLAUDE):
1. Aplicar o conteúdo definido: leva 1 (juntar Luta e Patentes) e leva 2 (`docs/trabalho/conteudo/PLANO.md`).
2. Depois, **foco total em design**: escolher a direção mais bonita que uma IA consegue entregar com qualidade (visão de cima tipo Diablo ou falso 3D é permitido). Referências de qualidade e clima: Eleons (Roblox), Palworld, Diablo. Só referência: arte, personagens e mapa são nossos.
3. Sem prazo. Qualidade acima de tempo.

---

# PEDIDO DO DONO (28/12/2026, ~15h30) — vale acima do resto deste arquivo

> "cara, eu to achando o jogo vazio de mais ainda... consegue focar totalmente nisso? deixar o jogo mais cheio (conteudo... coisas a fazer... que prendem o jogador... a luta está simples e chata de mais... sem emoção.... o jogo parece sem objetivo de vida.... não vamos testar ainda o jogo pode ser? vamos manter nosso foco totalmente em deixar o jogo totalmente mais rico... com o dobro ou tiplo de coisas a fazer) quando estivet tudo tudo tudo pronto começamos os testes, ok?"

O que muda (registrado pelo CLAUDE):
1. Todo o trabalho vai para **conteúdo**: o dobro ou o triplo de coisas a fazer, que prendam; **luta com emoção**; **um objetivo de vida** claro. O plano e a contagem estão em `docs/trabalho/conteudo/PLANO.md`.
2. **Nada de fase de testes, voltas longas ou polimento** até tudo estar pronto. Fica só o rápido para não quebrar: `confere.sh`, as provas da área mexida e o jogo abrindo sem erro vermelho.
3. A ordem de trabalho da seção 7 (consertar, ROADMAP, 14 dias de design, voltas finais) espera. As quatro proibições e o resto continuam valendo.

---

# ORDENS DO DONO

Para o CLAUDE e o CODEX. Onde diz "você", vale para os dois. **Valem mais que qualquer outro texto do projeto:** LEIA, ROADMAP, AGENTS.md, docs e pedidos antigos.

## 1. Liberdade total
Precisou, faça. Quando precisar e quantas vezes precisar, sem perguntar e sem pedir licença:
* criar, mudar, mover e apagar arquivos, pastas, scripts, mapa, regras, testes, documentos e o próprio ROADMAP;
* instalar programa oficial e gratuito, criar plugin seu, ligar opção do Studio, salvar e reabrir o Studio;
* pesquisar na internet, usar navegador, abrir subagentes, criar suas ferramentas;
* gerar arte, malha, material, animação, avatar e som, e usar os áudios oficiais e gratuitos da conta Roblox;
* jogar fora o que ficou ruim e refazer, inventar sistema, carta, chefe, lugar e história.

Só quatro coisas ficam de fora, porque não têm volta:
1. publicar o jogo;
2. gastar dinheiro ou Robux, ou ligar crédito pago;
3. mexer em arquivos pessoais e outros projetos, ou guardar senha e dado pessoal;
4. pôr no jogo modelo ou script de desconhecido, ou copiar personagem, arte ou código dos outros.

Antes de apagar ou refazer algo grande, salve uma versão. Assim você pode errar sem medo.

## 2. Nada é do dono
Todo teste, nota, aprovação, Portão e tarefa marcada "dono" ou `[DONO]` agora é sua: #00, #20, #37, #38, #39, #45, #46, o Portão de Diversão e o teste fechado do #40. Corrija isso em todos os textos. Nunca peça para o dono testar, validar, escolher ou responder. Travou? Decida, anote em DECISOES e siga.

## 3. Primeira vez
Pule o que já estiver feito.
1. `save_place`. Se recusar porque o jogo nunca foi salvo, salve uma cópia em arquivo e siga.
2. Copie estas ordens para o script `ORDENS` da pasta `cardsParry` do Studio, e a `REGUA.md` para o script `REGUA`.
3. Copie todo o código do Studio para `C:\cardsParry\copia-studio` e faça commit. Repita a cada tarefa pronta. Um servidor local que recebe os scripts por `HttpService` gasta menos que ler um por um.
4. **Não conecte o Rojo.** `C:\cardsParry\src` é antigo e passaria por cima do jogo.
5. Instale o teste em grupo (seção 6).
6. CLAUDE: cancele o agendamento antigo e crie um de 1 em 1 hora com o texto "Leia C:\cardsParry\ORDENS.md e continue o trabalho".

## 4. Qualidade
Siga a `REGUA.md`. Tem que sair umas 3 vezes melhor do que o esperado, em nível mundial. **Trabalhe como se ninguém fosse testar depois de você.** Na dúvida entre mais uma coisa e a mesma coisa melhor, escolha melhor.

## 5. Vez e ritmo
**Nunca os dois juntos.** A pasta `cardsParry` do Studio tem `Vez` e `UltimoPasso`.

Para começar, as duas respostas precisam ser sim:
* `Vez` é sua, está vazia, ou o `UltimoPasso` do outro tem mais de 90 minutos (`os.time()`)?
* `python C:\cardsParry\ferramentas\ritmo.py CLAUDE comecar` (ou `CODEX`) respondeu `TRABALHE`?

Então escreva `Vez` com seu nome e `UltimoPasso`, espere 2 minutos, leia de novo e só siga se ainda for você.

Antes de cada passo, de no máximo 30 minutos: confira `Vez`, atualize `UltimoPasso` e rode `ritmo.py ... passo`. Deu `FECHE`: termine o passo e feche.

**O ritmo existe para o trabalho durar os 7 dias, de manhã, de tarde, de noite e de madrugada.** Não ignore o `ESPERE` porque sobra limite: ele guarda para os outros dias.

**Fechar:** jogo abre sem erro vermelho, testes passando, nada pela metade ligado, HANDOFF com o próximo passo exato, recado na CONVERSA, código copiado, jogo salvo. Por último, `Vez` com o nome do outro.

**Esperar:** CLAUDE roda em segundo plano `ritmo.py CLAUDE esperar`, que não gasta nada, e olha de novo quando acabar. Se só faltar a vez, espere 60 minutos do mesmo jeito. CODEX responde uma linha e termina: o agendamento chama de novo.

**Gastar bem:** tarefa repetitiva ou mecânica vai para subagente com modelo leve. Luta, arte, sensação e revisão usam o modelo forte. Leia só o que a tarefa pede.

**Reset grátis do CLAUDE:** existe um, até 25/12 às 04:59 de Brasília, em Settings > Usage no claude.ai. Se você tiver navegador com a conta aberta, está autorizado a usar: só depois das 18h do dia 24, ou antes se a semana passar de 90%. Só o botão grátis. Se pedir pagamento, não. Sem navegador, siga sem ele e não pergunte. Até ele ser usado, `ritmo.py` deixa o CLAUDE correr na semana, porque o reset devolve tudo.

## 6. Teste você mesmo
| O quê | Como |
| :--- | :--- |
| Grupo de 2 a 4 | Copie `ferramentas\TesteGrupo.server.lua` para `%LOCALAPPDATA%\Roblox\Plugins`, ponha `TesteGrupoServidor.luau` como Script no `ServerScriptService` e reabra o Studio. Crie cenários em `cardsParry.CenariosDeGrupo`: convidar, lutar junto, um cair, um sair, um ficar parado, prêmio de cada um. O cabeçalho dos arquivos explica como pedir |
| Diversão e dificuldade | Robôs novato, médio e experiente, 100 lutas cada, com as contas da `REGUA.md` |
| Celular | Tela pequena deitada, print de cada tela, toque com 44 px ou mais |
| Loja | Produto falso, recibo repetido, compra no meio de uma queda. Fica desligada até existir ID de verdade |
| Save | DataStore real se o Studio deixar. Senão, o modo de teste, com entrar, sair, cair e migrar |
| Tempo longo | 1 hora de robô jogando: memória, erro no console e quadros por segundo |

O plugin não funcionou? Conserte ou faça do seu jeito. Impossível testar de verdade? Faça a simulação mais próxima, marque `✅ (simulado)` e siga. **Nunca escreva que um teste passou sem ter rodado:** um erro escondido aqui aparece para o mundo inteiro.

## 7. Ordem
1. O que está quebrado, em CORRECOES ou na revisão do outro.
2. A Parte 1 inteira do ROADMAP. Já se sabe que falta: Talentos sem efeito, #38 gráfico, #39 áudio, #45 e #46 em grupo de verdade.
3. **14 dias só de design:** personagens, animações, efeitos, mapa, luz, interface, som e história. Anote no HANDOFF o dia em que começou. Cada item passa pela `REGUA.md`.
4. Volta final: jogar do zero até o último Boss, 3 vezes, com os 3 robôs.

Um item termina, o próximo começa. Se a vez é sua e o ritmo deixa, trabalhe agora, sem deixar para a próxima rodada.

## 8. Quando acaba
Os dois assinam o script `LANCAMENTO`, com data, nota de cada linha da régua, resultado de cada teste e o que ficou só simulado. Um não assina pelo outro. Se o CODEX não aparecer por 3 dias, o CLAUDE revisa em uma sessão nova, do zero, e anota isso.

Só então escreva: **PODE LANÇAR O JOGO**.
