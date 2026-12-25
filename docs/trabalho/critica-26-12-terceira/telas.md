# Crítica telas, 3ª rodada (código 89a885a)

Fotos citadas pela hora HHMMSS. Folhas: `primeira-vez-1/2`, `menu`, `titulo-segunda-vez`, `derrota`, `luta-medio-iniciante`; soltas em `volta3` e `volta3b`.

## Notas
| Linha | Nota | Prova | Falta para o 9 |
| :-- | :-- | :-- | :-- |
| Interface entendida em 3 segundos | 8,5 | Talentos, passado e Opções agora têm desenho (182338, 182345, 124605). Cada tela tem um botão principal. | Engrenagem que parece besouro; avisos que tapam o Menu e a barra do inimigo. |
| Transição 0,15 a 0,35 s com som | 8,5 | `N3_trocas` cobre Talento, Aprender, dado e carta de presente. A chegada à criação já não mostra painel nem Menu (124552, 124554). | O véu escuro sai deslizando e corta a tela numa linha reta (145204). |
| Primeiros 10 segundos | 8,5 | Filme 124000 a 124010, luta 124013, um botão por vez com moldura e seta (124016). | No 1º olhar livre do mapa, o botão grande é Falar com a Dona Brasa, e a seta manda ir à Mara, fora da tela (124618). |
| Primeiros 7 minutos: luta, captura, surpresa | 9 | Luta aos 13 s, "Vem outro aí!" 23 s depois do filme começar, Postura quebrada aos 34 s, carta virando e SS em chamas (124540 a 124552). Depois vêm Mara e o dado. | Nada que eu possa provar. |
| Perder dá vontade de tentar de novo | 8,5 | Motivo verdadeiro, Garra e Tentar de novo (164233, 175623). `DefeatTip` sempre tenta terminar numa ação. | "Faltou só 48%" soa como deboche; quem venceu some atrás do painel. |
| Depois de 20 lutas | 8,5 | Lista abaixo. A estreia da Elite agora é garantida (`WorldSpawns`, linhas 195 a 224). | Os níveis 10 e 13 não abrem nada, e toda vitória repete a mesma frase da Sequência. |
| Parece feita para este jogo | 9 | Fogueira do título, roda do Grupo com lugares vazios, Banca com a Dona Brasa, silhuetas do Álbum, NÍVEL em quadro próprio. | Opções ainda é uma lista comum, mas ninguém reclama disso. |
| O que tirar | 8,5 | As cinco sobras da rodada passada saíram. | A frase da Sequência em duas linhas, a cada vitória. |

## Da luta 20 à 45, o que aparece
Conta por nível; a luta é estimada pelos diários (nível 6 perto da 20, nível 9 a 10 perto da 45).
* **Nível 6:** Relíquias, Memória do Dia (regra nova por dia) e Chefe 2 aceito.
* **Nível 7:** Elite Furiosa, com estreia garantida.
* **Nível 8:** 4º Talento, e a seta passa a mandar para o Chefe 2.
* **Nível 9:** Elite Refletora e último pedido do Tito.
* **Nível 10:** 5º Talento e Chefe 3 aceito. Nada estreia.
* **Sem nível certo:** Geodo de noite ou na tempestade, espécies que trocam com hora e clima, meta do Álbum de 10 espécies, encontros na estrada, a câmera que mostra o que cada decisão mudou, 2ºs pedidos de amizade.
* **Depois:** 11 (Elite Traiçoeira, pedido da Mara), 12 (pedido da Dona Brasa).

## Defeitos antigos
| Defeito | Hoje | Prova |
| :-- | :-- | :-- |
| telas2-1 Selo apagado | sumiu (no código) | `Coach`, linha 163: a moldura vale para `b_seal`. O momento exato não saiu nas folhas. |
| telas2-2 mapa pisca antes da criação | melhorou | `askPast` liga Dialog no mesmo quadro. Em 124552 já não há painel, objetivo nem Menu. Ainda aparece um resto do botão Falar, encolhido. |
| telas2-3 quatro chamadas no 1º segundo | melhorou | Álbum pede 3 espécies e o NOVO! sumiu (124618). Sobra a disputa Dona Brasa contra Mara (defeito 2). |
| telas2-4 carta fala de Ramos do Focus | sumiu | 125710: "Sync é o laço entre vocês". Continuar é laranja. |
| telas2-5 subir de nível é letra 14 | sumiu | 131211 e 154322: quadro dourado NÍVEL. |
| telas2-6 Talentos sem desenho e troca seca | sumiu (no código) | `MenuTrainer`: ícone por atributo e só uma linha principal. `HubController`, `soon`: a página vira. |
| telas2-7 Elite anunciada não vem | sumiu (no código) | `WorldSpawns`: `debut` e `debutHere`. |
| telas2-8 dica sorteada e bolsa como dinheiro | sumiu | 164233 mostra o motivo de nível; `bagBox` desenha os elementos. |

Da rodada de antes ainda estavam "em parte": telas-2 (ver telas2-2), comeco-3, comeco-6 e comeco-7. As causas e as Elites foram resolvidas no código. A Memória do Dia continua entrando na seta só até 2 níveis acima, e isso é regra escrita.

## Defeitos de agora
### 1. Aviso de novidade fica por cima da luta, da cena do Chefe e do Menu (média)
* **Lugar:** `Lib/UI.luau` (`UI.toast`) e `HubController.luau` (`busyChanged`, `H.toggle`).
* **Prova:** 124722 a 124726: os avisos tapam nome, vida e Postura do inimigo e a palavra DEFENDA! no 1º golpe. 130219: aviso em cima da cena do Chefe. 182331: "ABRIU NO MENU" cobre as abas do próprio Menu. A pilha de três só existe porque o nível foi dado de uma vez, mas um aviso só já cobre a barra. O código segura o aviso novo durante a luta, mas não recolhe o que já está na tela.
* **Conserto:** criar `UI.clearToasts()` (`for _, t in table.clone(toasts) do closeToast(t) end`) e chamar em `busyChanged` quando `b` for verdadeiro e em `H.toggle(true)`.

### 2. No primeiro olhar livre, quem está na frente é a pessoa errada (média)
* **Lugar:** `Configs/World.luau`, `W.Npcs`, campo `seat`.
* **Prova:** 124618 a 124634: a seta diz "Fale com Mara, 8 m", para a esquerda, fora da tela. No meio há Dona Brasa colada no Treinador, com o botão Falar grande. Quem não lê toca nela.
* **Conserto:** trocar os dois lugares: `mara.seat = (0, 0, 16.8)` e `brasa.seat = (9.6, 0, 25)`. Quem chega à noite encontra a Mara, com o "!", no lugar do botão grande. Conferir numa foto da chegada à noite.

### 3. Na derrota, o painel esconde quem venceu (média)
* **Lugar:** `CombatController.luau`, linha 1968.
* **Prova:** 145326, 164233 e 175623: do inimigo sobra um pedaço de cabeça ou de pé atrás do painel. O jogo o põe em pose de vitória (linha 1926) e ninguém vê. A câmera foi pensada para a vitória, quando o inimigo já sumiu.
* **Conserto:** se `not win`, usar câmera mais longe e mais à direita. Ponto de partida pela conta da foto: `CFrame.lookAt(at + Vector3.new(22, 3.4, 26.5), at + Vector3.new(20.5, 0.6, 0))`. Conferir com o Chefe 3 e na tela baixa.

### 4. "Faltou só 48% da vida dele" (média)
* **Lugar:** `Lib/ResultPanel.luau`, linha 249.
* **Prova:** 164233, Chefe 2. O "só" vale até 60%. Com 1% (175623) a frase é ótima; com metade da vida, parece gozação.
* **Conserto:** "só" quando `left <= 25`. De 26 a 60: "Você tirou %d%% da vida dele." / "You took %d%% of its health.", com `100 - left`.

### 5. O botão das Opções parece um besouro (pequena)
* **Lugar:** `Lib/Icons.luau`, linha 33, `options`.
* **Prova:** 182338 ampliada: corpo oval, miolo escuro e patas na diagonal. Num jogo de criaturas, lê-se bicho.
* **Conserto:** quatro dentes largos e retos, sem patas: `"....kkkk....", "....kggk....", "..kkggggkk..", "..kggggggk..", "kkggk..kggkk", "kgggk..kgggk", "kgggk..kgGGk", "kkggk..kgGkk", "..kggggGGk..", "..kkgGGGkk..", "....kGGk....", "....kkkk...."`.

### 6. Nas páginas do título, o véu escuro sai deslizando e corta a tela (pequena)
* **Lugar:** `Lib/UI.luau`, `UI.leave`, usado por `TitlePages`.
* **Prova:** 145204: metade da tela clara, metade escura, com uma linha reta de cima a baixo. Na entrada o véu escurece parado; na saída ele viaja junto com a página.
* **Conserto:** em `UI.leave`, se o clone tiver um filho `Hold`, mover só esse `Hold` por `away` e deixar o `CanvasGroup` parado, apenas apagando.

### 7. A frase da Sequência se repete em toda vitória e deixa "maior" sozinho na 2ª linha (pequena)
* **Lugar:** `Lib/ResultPanel.luau`, linha 117.
* **Prova:** 130833, 131211, 153814 e 154322: a mesma quebra em todas.
* **Conserto:** a frase inteira só na Sequência de 2. Depois, "Sequência de %d" / "Streak of %d", em uma linha.

## O que dá para tirar
* A explicação da Sequência depois da 1ª vez (defeito 7).
* O aviso que já está na tela quando a luta ou o Menu abre (defeito 1).

## O que não consegui ver
1. Som: não ouvi. Só li onde ele é chamado.
2. O momento do Selo na aula: as folhas pulam de 124034 a 124540. Não sei se foi espera de quem testava.
3. Talentos na mesa, dado, votação, cozinha servida, bolsa em risco e estreia da Elite: só no código. Não rodei a bancada.
4. O diário luta por luta desta volta: a lista de novidades é por nível, com a luta estimada.
5. Celular de verdade, polegar, letra maior, inglês em foto e controle.
6. Se uma pessoa quer mesmo tentar de novo ou entende a história: só gente prova.
7. Bonecos borrados nas fotos de resultado não contaram: o HANDOFF diz que é da ferramenta de foto.
