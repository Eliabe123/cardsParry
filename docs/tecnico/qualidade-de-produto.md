# Qualidade de Produto

O que o jogador não elogia, mas faz ele ir embora quando falta. Números `[INICIAL]` são metas de partida: medir na #04 e ajustar aqui.

## Desempenho
| O quê | Meta `[INICIAL]` | Onde medir |
| :--- | :--- | :--- |
| Quadros por segundo no celular simples | 30 na luta, com 4 jogadores | Celular real, não só o emulador |
| No PC | 60 | Studio e cliente |
| Do toque em jogar até a primeira ação | 15 s | Cronômetro, internet de celular |
| Da defesa até som e flash | No mesmo quadro | Gravação de tela |
| Sprites animados na tela | Até 20 | Cena de teste da #04 |
| Perfil salvo de quem jogou 100 h | Menos de 1 MB. O limite do Roblox é 4 MB por chave | Perfil falso na #02 |

**Celular de referência:** escolher **um** aparelho simples e usar sempre o mesmo. Sem isso, "roda bem" não quer dizer nada.

**Se passar da meta, cortar nesta ordem:** partículas dos amigos → sombras → desfoque → sprites distantes → qualidade do cenário. O golpe e o aviso do Parry nunca são cortados.

## Conforto e acessibilidade
| Opção | Por quê |
| :--- | :--- |
| Tremor de tela: desligado, fraco, normal | Enjoo |
| Flash reduzido | Sensibilidade à luz. Nenhum efeito pisca mais de 3 vezes por segundo |
| Aviso do golpe por **forma e som**, além da cor | Daltonismo |
| Tamanho do texto | Tela pequena |
| Botões de Parry e Esquiva trocados de lado | Canhotos |
| Tempo assistido, sem piada nem punição | Reflexo, idade, deficiência |
| Som e música separados | Transporte público |

Toque com pelo menos 44 px e fora da área dos controles do Roblox.

## Idioma
* Português e inglês desde a primeira tela. Todo texto vive em `src/shared/Configs/`, nunca na interface.
* Deixar 30% de espaço sobrando nos botões: texto traduzido cresce.
* A IA traduz, uma pessoa lê os contratos. Piada e emoção não sobrevivem a tradução automática.

## Privacidade e menores de idade
* Guardar só `UserId` e dados do jogo. Nada de nome real, idade, contato ou conversa.
* **Pedido de exclusão:** o Roblox pode pedir para apagar os dados de alguém. Precisa existir uma ferramenta que apaga por `UserId`, **incluindo** onde ele aparece no perfil dos outros: `ReferredBy`, `LootDeckRivals`, `ExecutedBy` e placares. Entra na #02.
* Teste com menor de idade: só com o responsável ciente, e anotar "Jogador 1".
* Texto livre não existe no lançamento: frases prontas e nomes filtrados.
* Oferta sem pressa falsa, sem susto depois de perder e com preço claro.

Conferir as páginas oficiais do Roblox e a LGPD antes da #20 e da #40. Isto não é parecer jurídico.
