# Modelos e Tokens

Qual modelo usar, com quanto esforço, e como gastar o limite da semana sem queimar nem desperdiçar.

> **Modo piloto:** o `scripts/piloto.py` faz tudo isto sozinho e roda direto até 90%, sem seguir a linha diária. Esta página serve para o modo manual e para a tabela de Issues, que o piloto lê.

## Resposta curta
1. **Nem queimar em 3 dias, nem economizar sempre.** Seguir uma linha: `python3 scripts/sessao.py ritmo` diz quem joga, em qual modo e quanto gastar hoje.
2. **O alvo é 90% usado na hora de renovar.** Buscar 99% corta a tarefa no meio e deixa código quebrado.
3. **O risco da tarefa escolhe o modelo.** O ritmo só sobe ou desce 1 nível.
4. **Quem renova antes joga antes**, porque o saldo dela vence primeiro.
5. **Limite usado não é meta de trabalho.** Sobrou e não há o que fazer de útil? Deixar vencer.

## Por que não queimar em 3 dias
`python3 scripts/ritmo_sim.py` compara os jeitos. As suposições estão no topo do arquivo.

| 6 janelas de PC por dia | Limite usado | Trabalho útil por semana | Dias sem IA |
| :--- | :--- | :--- | :--- |
| Queimar em 3 dias | 100% | 15,4 janelas | **3,5** |
| 2 janelas por dia, fixo | 83% | 13,4 | 0 |
| Seguir a linha | 99% | 16,2 | 0 |

* A diferença de produção é pequena. O que pesa é **ficar metade da semana sem ninguém para consertar um bug**, e construir muito em cima de algo que você ainda não jogou.
* Com só 2 janelas de PC por dia, nenhum jeito gasta tudo. O gargalo passa a ser o PC ligado, não o plano.
* **Queimar vale em 2 casos:** quando a renovação está a menos de 1 dia, e em trabalho da Fila B, que não precisa de você.

## Agora: promoção de fim de ano do Claude
Página oficial, consulta em 2026-12-22: https://support.claude.com/en/articles/19096155-holiday-2026-usage-promotion

| O quê | Até quando, no horário de Brasília |
| :--- | :--- |
| Uso conta pela metade, no Pro também | 03/01/2027, 21h |
| **1 reset grátis**, que zera a janela de 5h e a semana | **25/12/2026, 4h59** |

O reset vale para plano iniciado antes de 21/12. Fica em **Configurações → Uso**, e some se não for usado.

| Quando | O que fazer |
| :--- | :--- |
| **22/12** | O dono faz a Issue #00. Ver em Configurações → Uso quanto da semana já foi |
| **22 a 24/12** | Claude joga primeiro: #01, #43 e Fila B, sem medo de gastar |
| **24/12 à noite** | Apertar o reset. Antes disso só se a semana passar de 85% |
| **25/12 a 03/01, 21h** | Segundo tanque, ainda em dobro: ajustar a #43, depois #04 e #06 |
| **Depois** | Ritmo normal, com o `sessao.py ritmo` mandando |

* Gastar em dobro **não** libera pular o Portão. Se faltar teste seu, puxar da Fila B.
* No Codex não encontrei promoção parecida em página oficial.

## Os 4 níveis
Consulta em 2026-12-22. Nome de modelo muda rápido: se o seletor mostrar outro mais novo, vale a **função**, não o nome.

| Nível | Quando | Claude Code (Pro) | Codex (Plus) |
| :--- | :--- | :--- | :--- |
| **N1 Leve** | Texto, dado de carta, renomear, resumir | Sonnet 5.6 · `low` ou `medium` | GPT-6 Luna · `high` |
| **N2 Normal** | A maior parte: tela, mecânica com planta pronta | Opus 5.6 · `medium` | GPT-6.2 Sol · `medium` |
| **N3 Crítico** | Save, rede, compra, máquina da luta, planta difícil | Opus 5.6 · `high` | GPT-6.3 Astra · `low`, subir para `medium` |
| **N4 Travou** | Só depois de 2 tentativas falhas, para **uma** pergunta | Opus 5.6 · `xhigh` | GPT-6.3 Astra · `high` |

* **Trocar:** `/model` e `/effort` no Claude Code. No Codex, `/model` ou `codex -m gpt-6.2-sol`.
* **Economia boa no Claude:** `/model opusplan` planeja com Opus e programa com Sonnet. Ideal para N2 quando o modo está ECONÔMICO.
* **Por que esses começos:** a Anthropic indica `medium` como ponto de partida e `high` quando a verificação importa ou há casos de borda. A OpenAI indica começar o Astra no esforço baixo e o Luna no alto.
* **Não usar no dia a dia:** `max` e `ultra` (a OpenAI diz que a maioria das tarefas não precisa), times de agentes (cerca de 7 vezes mais tokens no modo de plano, segundo a Anthropic).
* **Cuidado com o Fable no Pro:** ele gasta **créditos pagos**, não o limite do plano. Com `claude -p`, cobra sem perguntar.

## O ritmo muda o nível
| Modo | Quando aparece | O que muda |
| :--- | :--- | :--- |
| **PADRÃO** | Perto da linha | Tabela acima |
| **ECONÔMICO** | 12 pontos acima da linha | N2 desce para `opusplan` ou Sol `low`. **N3 não desce** |
| **FORTE** | 8 pontos abaixo da linha | N2 vira N3 no trabalho difícil. Puxar Fila B |
| **FECHAR** | Semana em 90% | Terminar o passo, salvar, passar o bastão |

**Linha ideal:** 90% × parte da semana que já passou. No 3º dia e meio, 45%.

## Dentro de uma janela de 5 horas
| Parte | O que fazer | Nível |
| :--- | :--- | :--- |
| Começo | Planta e a parte mais difícil | O da Issue, ou 1 acima |
| Meio | Construir passo a passo, 1 conversa por passo | O da Issue |
| Últimos 10% | Checklist da reta final (`docs/trabalho/REVEZAMENTO.md`) | N1 |

A janela começa na primeira mensagem. Mandar a primeira **quando sentar para trabalhar**, não antes.

## Quantas janelas por dia
Depende de quanto o PC fica ligado. Os planos não publicam quantas janelas cabem na semana: o script mede e passa a dizer.

| Seu dia | Sugestão |
| :--- | :--- |
| Só à noite (3 a 4 h) | 1 IA por noite. Alternar pela renovação. Domingo: jogar o que ficou pronto |
| Manhã e noite | A que renova antes de manhã, a outra à noite |
| PC ligado o dia todo | Até 3 janelas da Fila A. O resto, Fila B |

**Rodar sem você por perto:** o Claude Code consegue esperar a renovação e continuar sozinho (versão 2.1.234 ou mais nova). Usar só com planta aprovada, na branch `dev`, em Fila B ou N1 e N2. Nunca em save, compra ou publicação.

## Fila A e Fila B
**Fila A** é o roadmap: precisa de você jogar e aprovar. **Fila B** é trabalho útil que não depende de gosto, para quando você não pode testar ou o limite está sobrando.

| # | Fila B, nesta ordem | Por que não vira lixo |
| :--- | :--- | :--- |
| B1 | Dano e elementos em `Logic/`, contra `tests/casos/dano.json` e `elementos.json` | A conta não muda se a luta mudar de cara |
| B2 | Escala do grupo, contra `grupo.json` | Regra já medida |
| B3 | Validador de deck, contra `deck.json` | Regra fechada |
| B4 | SyncRate e galhos, contra `sync.json` | Regra fechada |
| B5 | Chance de captura, contra `captura.json` | Regra fechada |
| B6 | Mais casos de ouro: Talentos, Elites, Laço, custo por nível | Só regra e número |
| B7 | Migração de save com perfil falso antigo | Vai existir de qualquer jeito |
| B8 | Revisão de código da outra IA (`revisao-de-codigo`) | Acha erro cedo |
| B9 | Dados das 20 cartas, sem arte | Texto e número em `Configs/` |

Acabou a Fila B? **Parar.** Mexer no que funciona só para gastar limite cria bug.

## Tamanho e nível de cada Issue do lançamento
**P** = 1 ponto, **M** = 2, **G** = 4. O `sessao.py previsao` usa esta tabela para dizer quanto falta, depois de 3 Issues prontas. Antes disso, qualquer prazo seria chute.

| Issue | Tam. | Risco | Nível | Precisa de você? |
| :--- | :--- | :--- | :--- | :--- |
| #00 | P | Normal | N1 | **Sim, é sua** |
| #01 | M | Crítico | N3 | Não |
| #43 | M | Normal | N2 | **Jogar** |
| #04 | M | Normal | N2 | Olhar no celular |
| #06 | G | Crítico | N3 | Jogar no fim |
| #07 | G | Crítico | N3 | **Jogar** |
| #08 | M | Normal | N2 | **Jogar: Portão** |
| #45 | G | Crítico | N3 | **Jogar com amigos** |
| #02 | G | Crítico | N3 | Sair e voltar |
| #44 | M | Normal | N2 | Olhar |
| #10 | M | Normal | N2 | Jogar |
| #47 | M | Normal | N2 | Olhar |
| #03 | P | Normal | N2 | Não |
| #25 | P | Leve | N1 | Não |
| #09 | M | Normal | N2 | Jogar |
| #11 | G | Normal | N2 | Jogar |
| #34 | G | Normal | N2 | **Ler e jogar** |
| #28 | M | Normal | N2 | Ler |
| #35 | P | Normal | N2 | Olhar |
| #33 | G | Normal | N2 | **Andar pelo mundo** |
| #05 | M | Normal | N2 | Olhar |
| #46 | G | Crítico | N3 | **Jogar com amigos** |
| #42 | P | Normal | N2 | Não |
| #20 | M | Crítico | N3 | **Aprovar a loja** |
| #37 | P | Normal | N1 | **É sua** |
| #38 | G | Normal | N2 | **Aprovar cada item** |
| #39 | M | Normal | N2 | **Aprovar cada item** |
| #40 | M | Crítico | N3 | **Aprovar o lançamento** |

## Gastar menos sem perder qualidade
1. **`/clear` a cada passo.** A conversa inteira é reenviada em cada mensagem. É o maior desperdício.
2. **Planta antes.** Refazer custa mais que pensar.
3. **Pedido exato**, com arquivo e critério. "Melhora o projeto" faz a IA ler tudo.
4. **`AGENTS.md` curto.** Ele entra em toda conversa. O resto fica em skill e documento.
5. **Não voltar depois de horas na mesma conversa.** O que estava em cache venceu, e tudo é lido de novo. Começar outra.
6. **Interromper cedo.** Foi para o lado errado? Parar na hora, e voltar com `/rewind` no Claude Code.
7. **Ver para onde foi:** `/usage` no Claude Code, **Settings → Usage** no ChatGPT.
8. O chat comum da mesma conta gasta do **mesmo** limite, nos dois planos.

## O que não fazer
* Criar conta extra ou dividir conta para ter mais limite. Pode ferir os termos e custar as contas.
* Deixar rodando a noite toda em tarefa vaga. Acorda com o limite gasto e código para desfazer.
* Trocar de modelo no meio de um passo por impaciência.

## Fontes (consulta em 2026-12-22)
* Claude Code, modelos e esforço: https://code.claude.com/docs/en/model-config
* Claude Code, uso de tokens: https://code.claude.com/docs/en/costs
* Codex, modelos: https://learn.chatgpt.com/docs/models
* ChatGPT, limites do Plus: https://help.openai.com/en/articles/20001625-understanding-chatgpt-and-codex-shared-usage-limits

Limite e modelo mudam. Rever esta página a cada seção do roadmap.
