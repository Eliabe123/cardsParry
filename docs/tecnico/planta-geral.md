# Planta Geral

Como as peças se encaixam e por que a ordem do roadmap é essa.

## Ciclo
**Explorar → lutar → capturar → melhorar a carta → vencer algo mais difícil → abrir mais mundo.** Sozinho ou com até 3 amigos.

## Mapa do lançamento
```mermaid
flowchart TD
  M[Mundo e NPCs] -->|contrato e criaturas| L[Luta]
  L -->|Break| C[Captura]
  L -->|Gold, XP, materiais| F[Fogueira e vila]
  C -->|cartas e cópias| K[Deck e Focus]
  F -->|Selos, Frasco, arma| L
  F -->|editar e fundir| K
  K -->|mais força| L
  L -->|Boss vencido| M
  G[Grupo de 1 a 4] -->|amigos| L
  G -->|voto| M
  L -->|Laço: XP e Gold| G
  S[(Save)] --- K
  S --- F
  S --- M
```

Teste de cada peça: **se ela sumir, algo para de funcionar?** Se não, ela é enfeite ou é update.

## O que cada peça entrega
| Peça | Recebe | Entrega | Issue |
| :--- | :--- | :--- | :--- |
| Luta | Deck, inimigo, toques do jogador | Resultado, Gold, XP, materiais | #06, #07, #08 |
| Captura | Inimigo em Break, Selo | Carta com Sync, página do Álbum | #10, #47 |
| Grupo | Amigos | Luta mais fácil, Contra-Ataque em Grupo, Laço | #45, #46 |
| Fogueira | Materiais | Frasco, comida, troca de deck | #44 |
| Vila | Gold | Selos, ingredientes, melhoria de arma | #11 |
| Deck e Focus | Cartas, cópias, pontos | Força e estilo de luta | #03, #09, #25 |
| Mundo | Boss vencido, escolhas | Contratos, criaturas, NPCs | #34, #28, #33 |
| Save | Tudo acima | Voltar amanhã | #02 |

## Motivo da ordem
1. **Protótipo do Parry (#43) antes de tudo:** é o maior risco e o mais barato de testar.
2. **Luta em grupo (#45) logo depois do Portão:** co-op muda o turno. Deixar para o fim seria refazer a luta.
3. **Fogueira (#44) antes de Focus:** Frasco, deck e Focus dependem dela.
4. **Captura (#10) antes de deck e Focus:** sem carta, não há o que montar.
5. **Fusão simples junto do Focus (#09):** sem ela, carta repetida não serve.
6. **Pactos (#12) junto do Abismo:** antes disso, os Ecos não teriam onde ser gastos.
7. **Técnicas trocáveis (#26) no primeiro update:** o lançamento já tem deck, Focus, Talentos, arma e relíquia para montar build.

## Ritmo esperado (simulação, com suposições)
| Marco | Metade dos jogadores | 9 em cada 10 |
| :--- | :--- | :--- |
| 6 espécies, deck cheio | 0,9 h | 1,3 h |
| Primeira carta 85+ | 0,8 h | 2,6 h |
| Primeira carta 95+ | 4,2 h | 15 h |
| Todas as 13 do mapa, usando o Rastro | 6 h | 13 h |
| 10 cópias da mesma espécie | 11 h | 14 h |

Supõe metade do tempo em luta e cerca de 5 capturas por hora. Medir de novo no teste fechado.

## Furos procurados
| Pergunta | Resposta na planta |
| :--- | :--- |
| Clique duplo | `Sequence` em cada ação: o servidor ignora repetida |
| Sair no meio da luta | `ActiveBattle` no save. Na Jornada, vale como cair |
| Servidor cai | Luta anulada, sem punição. O prêmio só existe depois do save |
| Cliente mente | Ele só manda **pedido** e **horário**. Resultado é do servidor |
| 20 jogadores no mapa | Inimigo reservado, Boss por jogador ou grupo, arena no ponto livre mais próximo |
| Celular fraco | Efeitos reduzidos, e só NPC próximo é simulado |
| Moeda sem uso | Só Gold no lançamento, com 6 saídas |
| Amigo cai, sai ou fica parado | `docs/tecnico/planta-coop.md` |
| PvP depois | A luta já guarda lista de participantes |

## Riscos
| Risco | Como a planta reduz |
| :--- | :--- |
| A luta não divertir | #43 e o Portão vêm antes de save, mundo e arte |
| Arte não ficar pronta | Conta de 480 quadros, inimigo igual à carta, paleta no lugar de desenho novo |
| Tamanho | Lançamento fechado em 28 Issues. Ideia nova só entra trocando por outra do mesmo tamanho |
