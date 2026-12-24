# 7. Economia e Loja

## Moedas
| Moeda | Como se obtém | Para que serve |
| :--- | :--- | :--- |
| **Gold** | Jogando | Loja, forja e mercado. **Nunca paga roleta nem vira `SummonShards`** |
| **SummonShards** | Só jogando. Nenhum passe acelera | Roleta grátis para todos |
| **Ecos** (update 2.2) | Risco e metas | Árvore de Legado |
| **Marcas de Caça** | PvP | Técnicas, auras e títulos |
| **PremiumShards** | Robux | Roleta acelerada, **desligada** |

### O Gold no lançamento
| Entra | Sai |
| :--- | :--- |
| Luta, contrato, Elite, Memória do Dia | Cartas de Selo, ingredientes, óleo, melhorar arma, refazer Focus e trocar Talentos |

Quem vende é o comerciante da vila. O jogador começa com 10 Selos. **Meta:** um jogador ativo gasta pelo menos metade do que ganha, senão o Ganhos 2x não vale nada e o mercado futuro nasce inflacionado.

**Óleo de elemento:** feito na fogueira com 3 materiais do elemento, ou comprado pronto na banca. A arma passa a aplicar aquele elemento por 3 lutas.

**Melhorar a arma:** com a Dona Brasa, até +5. Cada nível dá `+5%` no dano do Treinador e na Postura dos tiros, e vale só para aquela arma. Custa 120, 280, 600, 1.100 e 1.800. É para onde vai o ouro de quem joga muito.

Pó de Eco é material, não moeda. Cada moeda só aparece na tela quando o jogador chega ao sistema dela.

## Loja do lançamento
| Produto | O que faz | Quem pode comprar |
| :--- | :--- | :--- |
| **Saque 2x** | Dobra a **chance** de drop raro no PvE | Só quem o Roblox libera para item aleatório pago |
| **Ganhos 2x** | Dobra XP e Gold **fixos** | Todos |
| **Mochila+** | Mais decks salvos, inventário e Cofre | Todos |
| **VIP** | Visual: capa, moldura, cor do nome, emotes, fogueira própria | Todos |
| **Cosméticos** | Roupas, auras e montarias visuais, vistos antes | Todos |
| **Servidor privado** | Jogar só com amigos | Todos |

**Depois:** passe de temporada só visual, com prêmios em ordem fixa e conhecida.

### Prêmio raro de cada vitória [INICIAL]
| Inimigo | Carta da espécie | Relíquia |
| :--- | :--- | :--- |
| Criatura comum | 3% | — |
| Elite | 8% | 5% |
| Boss | (tem drop próprio) | 10% |

Rank alto aumenta até uma vez e meia. A ficha da espécie no Álbum mostra a chance já com o bônus. Relíquia repetida vira 90 de ouro.

**Materiais** não são sorte: comum dá 1, Elite 2, Boss 5, sempre do elemento do inimigo. Ficam na bolsa até descansar na fogueira. Três do mesmo elemento viram um óleo.

**Sequência:** cada vitória seguida no mapa, do nível 3 em diante, deixa as criaturas mais fortes e o prêmio maior. Descansar ou perder zera.

### Saque 2x
* **Vale em** mobs, Bosses e contratos, na Jornada e na Alma Fraturada, para cartas, armas, relíquias e materiais raros.
* **Em grupo**, só muda o sorteio de quem comprou.
* **Não mexe em** PvP, Deck de Saque, SyncRate, Shiny, captura, roleta, numeradas e Abismo.
* Nenhuma chance passa de 50% por causa dele. Passe, Pacto, modo e Rank juntos não passam de 3x.
* **Caminho grátis:** o **Banquete do Caçador**, na fogueira, dá o mesmo 2x por 1 hora, uma vez por dia. Não soma com o passe.

### Ganhos 2x
* XP do Treinador, XP das cartas e Gold de luta e contrato. Nada sorteado, nada de PvP nem Abismo. Não acelera SummonShards, Ecos, afinidade nem Marcas.
* **Antes de lançar:** confirmar com o Roblox que recompensa fixa dobrada não conta como item aleatório pago.

### Nunca se vende
Reviver, proteção contra wipe, Ecos, selos, Marcas, SyncRate, nova rolagem de d20, bônus em PvP e chance no Deck de Saque.

## Regras do Roblox para sorte paga
Valem para o Saque 2x, a roleta acelerada e qualquer item pago que mexa em chance:
1. Consultar `ArePaidRandomItemsRestricted` na compra **e** no uso. Erro na consulta conta como restrito. No Brasil, menores de 18 são restritos.
2. O jogador restrito **não vê** o produto e tem caminho grátis para o mesmo resultado.
3. Todas as chances aparecem em número **antes** da compra e mudam na tela com o bônus ativo. A tela usa a mesma tabela do sorteio, e todo inimigo com drop raro mostra a dele.
4. O que veio de sorte paga leva `PaidOrigin`. Com chance `p`, sorteio menor que `p` é drop normal; entre `p` e `2p`, é do passe. Fusão herda a marca.
5. Item com `PaidOrigin` só troca de dono se `IsPaidItemTradingAllowed` liberar **os dois** jogadores.

As regras mudam. Conferir a página oficial antes de ligar qualquer um.

## Contador Global
* **Existentes** = criadas − destruídas. Aparece na carta.
* **Já obtidas** = total histórico. Aparece no Codex.

## Perfil e Codex
* **Perfil público:** visual, título, vitórias, Bosses, maior Rank, marcos do Abismo e 3 cartas em destaque.
* **Álbum (lançamento):** espécies, fraquezas, ritmo dos golpes e Rastro. **Metas:** 5 espécies dão 5 Selos; 10, um título; 15, um cosmético; 20, uma moldura.
* **Códigos de brinde:** só Selos e cosméticos, 1 vez por conta.
* **Codex (update 2.1):** o Álbum completo, com metas. Elas passam a dar Ecos no update 2.2.

## Trade e mercado (depois do lançamento)
* **Trade** direto, com dupla confirmação, por `UUID`. O Abismo não participa.
* **Mercado** em Gold: anúncio, leilão, histórico de preço e taxa que retira moeda do jogo.
* Vender por dinheiro real fora do Roblox é proibido.
