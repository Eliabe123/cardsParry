# Visão 360

O projeto inteiro em uma página: o que cada área precisa responder, onde está a resposta e o que falta. Rever no fim de cada seção do roadmap (prompt 9 em `docs/ia/prompts.md`).

**Situação:** 🟢 definido e com prova · 🟡 definido só no papel · 🔴 falta decidir ou fazer

## As áreas
| Área | Pergunta que ela responde | Onde está | Situação | Próximo passo |
| :--- | :--- | :--- | :--- | :--- |
| **Visão** | Por que alguém joga isto e não outro? | `docs/jogo/1-visao.md` | 🟡 | Provar no Portão |
| **Luta** | Repetir a luta é gostoso? | `docs/jogo/2-combate.md` | 🟡 | #43 com 5 pessoas |
| **Regras em código** | A conta está certa? | `tests/casos/` | 🟢 Parry · 🟡 resto | Fila B |
| **Cartas e build** | Existem 3 builds boas diferentes? | `docs/jogo/3-cartas.md` | 🟡 | #03 e #09 |
| **Mundo e história** | O jogador quer saber o que vem depois? | `docs/jogo/4-mundo.md` | 🟡 lore aceita | #34 |
| **Co-op** | Chamar amigo deixa melhor? | `docs/jogo/9-coop.md` | 🟡 medido em simulação | #45 |
| **Economia** | Moeda entra e sai? | `docs/jogo/7-economia.md` | 🟡 | Medir Gold por hora na #11 |
| **Dinheiro** | Alguém paga sem se sentir obrigado? | `docs/jogo/7-economia.md` | 🟡 | #20 |
| **Arquitetura** | Dá para crescer sem quebrar? | `docs/tecnico/arquitetura.md` | 🟡 | #01 |
| **Save** | Ninguém perde nada? | `docs/tecnico/arquitetura.md` | 🟡 | #02, com revisão da outra IA |
| **Trapaça** | O que acontece se o cliente mentir? | `docs/tecnico/arquitetura.md` | 🟡 | Porta 6 em toda Issue crítica |
| **Desempenho** | Roda em celular simples? | `docs/tecnico/qualidade-de-produto.md` | 🟡 metas iniciais | Medir na #04 |
| **Acessibilidade e idioma** | Quem tem dificuldade consegue jogar? | `docs/tecnico/qualidade-de-produto.md` | 🟡 | Opções na #05 |
| **Arte** | Reconhece o jogo em uma imagem? | `docs/tecnico/arte.md` | 🟡 provisória por código · 🔴 final sem responsável | Decisão do dono |
| **Som** | Dá para jogar de olhos fechados? | `docs/tecnico/arte.md` | 🟡 sons do próprio Roblox | #43 |
| **Teste com pessoas** | O que elas fazem, não o que dizem? | skill `playtest` | 🟡 | Achar 5 pessoas para a #43 |
| **Regras e privacidade** | Pode publicar? É seguro para menor de idade? | `docs/tecnico/qualidade-de-produto.md` | 🟡 | Conferir a política antes da #20 e da #40 |
| **Divulgação** | Como os primeiros 200 chegam? | `docs/tecnico/metricas-e-operacao.md` | 🔴 | Gravar o Contra-Ataque assim que divertir |
| **Métricas** | Onde as pessoas desistem? | `docs/tecnico/metricas-e-operacao.md` | 🟡 | Eventos na #40 |
| **Operação** | E se quebrar no sábado à noite? | `docs/tecnico/metricas-e-operacao.md` | 🟡 | Chaves de desligar na #01 |
| **IAs** | Estão rápidas **e** certas? | `docs/ia/metodo.md` | 🟢 método · 🟡 medição | 3 sessões medidas |
| **Tokens** | O limite está virando jogo? | `docs/ia/modelos-e-tokens.md` | 🟡 | `sessao.py ritmo` |

## Quem faz o quê
| Trabalho | Dono | IA da vez | A outra IA | Pessoas de fora |
| :--- | :--- | :--- | :--- | :--- |
| Dizer se diverte e se está bonito | **Decide** | Prepara opções | — | Mostram |
| Regra do jogo | **Decide** | Propõe e mede | — | — |
| Código e testes | — | **Faz** | Revisa o que é crítico | — |
| Dinheiro, publicação, conta | **Faz** | Prepara o passo a passo | — | — |
| Achar bug | Joga | Testa | Ataca | Jogam |

## Riscos, do pior para o menor
| # | Risco | Chance | Estrago | Primeiro sinal | O que já fazemos |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | A luta não diverte, e só se descobre no fim (modo piloto) | Média | Fatal | Na #43, ninguém pede de novo | Protótipo antes de tudo |
| 2 | Arte não sai | **Alta** | Grande | Chegar na 1.6 sem artista | Conta de 480 quadros, paleta no lugar de desenho |
| 3 | O jogo cresce demais | **Alta** | Grande | Issue nova sem outra sair | Regra da troca |
| 4 | Dono sem tempo para jogar os testes | Média | Grande | 3 Issues esperando aprovação | Fila B e roteiro de 5 minutos |
| 5 | Perda de save | Baixa | Fatal | Um relato já basta | Revisão dupla, migração testada |
| 6 | Trapaça estraga prêmio e placar | Média | Médio | Precisão desumana | Servidor decide, limite por tempo |
| 7 | IA diz que está pronto sem estar | Média | Médio | Dono acha bug que o teste não viu | `PROVA`, etiquetas, sabotagem |
| 8 | Regra do Roblox muda | Média | Médio | Aviso no fórum de criadores | `ComplianceService` desliga sozinho |
| 9 | Limite ou modelo das IAs muda | Alta | Pequeno | Modelo some do seletor | Tabela por função, não por nome |
| 10 | Celular simples não aguenta | Média | Grande | Abaixo de 30 quadros na #04 | Metas medidas desde a #04 |

## Decisões que só o dono pode tomar
1. **Quem faz a arte final?** Até lá, arte provisória feita por código.
2. Se a luta diverte. É a primeira coisa a testar quando o piloto terminar.
3. Nome final. Por enquanto, `cardsParry`.

## Ritual
| Quando | Dono | IAs |
| :--- | :--- | :--- |
| Modo piloto | Abrir o `INICIAR` e voltar no fim | Tudo, até 90% da semana |
| Modo manual, todo dia | `sessao.py ritmo`, prompt 1, 5 minutos jogando | Passos com `PROVA` |
| Toda semana | Olhar esta página e cortar uma coisa | `sessao.py previsao`, `LICOES.md` |
| Fim de seção | Jogar com o roteiro e aprovar | Auditoria (prompt 9) |
