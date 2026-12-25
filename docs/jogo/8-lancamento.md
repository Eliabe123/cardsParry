# 8. Lançamento

## Conteúdo [INICIAL]
| Item | Quantidade |
| :--- | :--- |
| Cartas | 20: 5 elementos × 4 |
| Elementos | Fogo, Água, Raio, Vento e Terra |
| Classes | Tanque, Duelista, Mago, Suporte e Armadilheiro, 4 cartas de cada |
| Bosses | 3, com ritmos bem diferentes |
| Região | 1, pequena e densa, com 1 vila |
| Contratos | 3 muito bons |
| NPCs com amizade | 3, com 3 níveis cada (9 cenas) |
| Nível máximo | 20, com 10 escolhas de Talento |
| Co-op | 1 a 4 jogadores em lutas e contratos |
| Elites | 6 modificadores sobre as 13 criaturas do mapa |
| Jogadores por servidor | 20, com vagas guardadas para amigos |

**Inimigo e carta usam a mesma animação:** a criatura do mapa é a carta que se captura. Os 3 Bosses são versões grandes de cartas que já existem. Luz, Sombra, Vazio e outras classes viram motivo de update.

## Conta da arte
| Parte | Quadros |
| :--- | :--- |
| 20 cartas × 16 | 320 |
| Treinador em camadas: 1 corpo, 2 cabelos, 2 roupas e 2 armas × 16 | 112 |
| 8 NPCs × 6 | 48 |
| **Total** | **480**, mais 28 retratos |

16 quadros: parado 4, andar 4, atacar 4, Parry 2, dano 2. Cor de cabelo, roupa e Shiny é troca de paleta, sem quadro novo. O tamanho original, com 20 quadros e mais peças, passaria de 700.

## Primeiros 7 minutos
| Tempo | O que acontece |
| :--- | :--- |
| 0:00–0:20 | Abertura na fogueira, uma frase do Narrador. O jogo carrega por trás |
| 0:20–1:30 | Algo ataca o acampamento. Luta com 1 golpe por vez: aprender a Esquiva |
| 1:30–3:00 | Segundo inimigo: Parry, AP, primeira técnica e **primeiro Contra-Ataque** |
| 3:00–4:30 | O inimigo quebra: **primeira captura**, sempre com sucesso, e a revelação do Sync |
| 4:30–6:00 | Fogueira: nome, visual, passado e a carta inicial |
| 6:00–7:00 | O mundo se abre. Um pedido de ajuda mostra o primeiro contrato |

## Ordem de descoberta
| Quando | O que aparece |
| :--- | :--- |
| 7–25 min | Vila, comerciante, elementos, 1º Talento e Álbum (nível 2 ou 3 espécies), **chamar amigos**, **primeiro contrato** |
| 25–60 min | Cozinha da fogueira e as 2 primeiras Elites (nível 3; as outras nos níveis 5, 7, 9 e 11), Domínio (nível 4), 1º Boss |
| 1–3 h | Árvore de Focus e fusão de cópias (nível 5), Relíquias (nível 6), Memória do Dia (nível 6 ou depois do 1º Boss), amizade |
| 2–6 h | 2º Boss (pede nível 6) |
| 3–10 h | 3º Boss (pede nível 10), Épica do mapa, cartas acima de 95 |
| Updates | Técnicas trocáveis, Pactos, Abismo, trade, PvP e o resto |

O menu só mostra o que já foi liberado. A regra de cada item fica em `Shared/Logic/Unlocks.luau`. Novidade: ponto na aba e na página, a palavra NOVO! só na linha ou na carta. Cada tela tem no máximo um botão dourado. Toda troca de tela tem movimento de 0,15 a 0,35 s e som (teste: `bancada/N3_trocas.luau`).

**Tempo medido com robôs** (25/12/2026, simulador com o código de luta de verdade). Robô não lê, não conversa e não se perde: uma pessoa leva mais.

| Robô | 1º Boss | 2º Boss | 3º Boss | Nível 20 |
| :--- | :--- | :--- | :--- | :--- |
| Médio | 0,7 h | 1,3 h | 2,5 h | 7 h |
| Iniciante | 0,9 h | 2,1 h (3 tentativas) | 4,7 h (7 tentativas) | 11,3 h |

## Metas
| Fase | Meta |
| :--- | :--- |
| Portão de Diversão | 5 a 10 pessoas de fora jogam no celular e querem repetir |
| Portão em Grupo | 3 grupos de amigos jogam e pedem mais uma |
| Teste fechado | 15% voltam no dia seguinte |
| Lançamento | 200 a 500 jogando ao mesmo tempo |

São estimativas para comparar, não promessa.

## Decisões abertas do dono
1. **Arte final:** quem faz os 480 quadros? Até lá, arte provisória feita por código (`docs/ia/autonomia.md`).
2. **Nome** final do jogo. Por enquanto, `cardsParry`.
