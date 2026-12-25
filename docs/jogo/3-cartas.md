# 3. Cartas e Treinador

## Deck
* **6 cartas**, no máximo 1 de cada espécie.
* **Custo:** Comum 1–2, Rara 3, Épica 4, Mítica e Secreta 6–7. O limite começa em 12 e chega a 24 com o nível do Treinador.
* **Sinergia:** 2 ou 3 espécies diferentes do mesmo elemento ou classe dão bônus.

## As 20 cartas do lançamento
| Raridade | Quantas | Custo | De onde vêm |
| :--- | :--- | :--- | :--- |
| Comum | 8 | 1–2 | 7 no mapa (a inicial é uma delas) e 1 de amizade |
| Rara | 6 | 3 | 5 no mapa e 1 de amizade |
| Épica | 4 | 4 | 1 no mapa, sob condição (noite ou tempestade), e 3 de contratos |
| Mítica | 2 | 6 | Drop do 2º e do 3º Boss |

* Cada elemento tem 4 cartas de 4 classes diferentes, e cada classe tem 4 cartas. Assim, a sinergia de 3 sempre é possível.
* **A carta inicial também vive no mapa.** Sem isso, ninguém conseguiria cópias para fundir nela.
* **Rastro:** no Álbum, o jogador escolhe 1 espécie para seguir, e ela aparece bem mais vezes.

## Elementos
* **Ciclo:** Água > Fogo > Vento > Terra > Raio > Água.
* **Luz e Sombra** são fortes uma contra a outra. **Vazio** é neutro e apaga efeitos.
* Carta evoluída pode ter 2 elementos.
* Cada elemento tem um **Domínio**: a carta da frente muda a arena por 3 turnos (`2-combate.md`). Libera no nível 4.

## Classes
| No lançamento | Papel |
| :--- | :--- |
| **Tanque** | Segura dano e protege |
| **Duelista** | Cresce com Parries seguidos |
| **Mago** | Dano elemental e reações |
| **Suporte** | Cura e bônus |
| **Armadilheiro** | Armadilhas mais fortes e baratas |

**Depois:** Lutador, Atirador, Assassino, Ceifador (cresce quando alguém cai), Berserker, Invocador, Amaldiçoador, Dominador e Mímico.

## SyncRate
O servidor sorteia o Sync **de nascença**, que nunca muda:

| Faixa | Chance | Libera na Árvore de Focus |
| :--- | :--- | :--- |
| 50–69 | 55% | Raiz |
| 70–84 | 30% | Ramo A |
| 85–94 | 12% | Ramo B |
| 95–99 | 2,7% | Ápice |
| 100 | 0,3% | Ápice, aura e assinatura dourada |

* **Bônus de Sync:** até `+10` por uso em luta e até `+10` fundindo cópias da espécie, `+1` por cópia. O máximo com bônus é 99: **100 só de nascença**.
* A **carta inicial nasce com 75**. Quem ficar com ela pode chegar ao Ápice.

## Árvore de Focus
* Os pontos **não dão para a árvore toda**. Sync alto abre mais opções, não todas juntas.
* O **Ápice pede o Ramo A ou o B**. Na carta de exemplo, com 9 pontos: Raiz + A + B, Raiz + A + Ápice, ou Raiz + B + Ápice.
* Especializações do mesmo grupo se excluem. Os pontos podem ser redistribuídos na fogueira.

## Técnicas
* **No lançamento:** cada carta tem 2 técnicas fixas, com nome só dela, e 1 armadilha ou passiva. Custo, força e tipo vêm da classe.
* **No primeiro update:** 1 técnica **exclusiva e fixa**, 2 **trocáveis** e 1 armadilha ou passiva.
* Elemento e classe definem o que ela aprende. A troca é na fogueira.

## Como conseguir cartas
1. **Captura no mapa**, melhor durante o Break.
2. **Drop** de Bosses e contratos.
3. **Amizade** com NPCs.
4. **Depois do lançamento:** roleta, forja, evolução e Deck de Saque.

Fundir cópias para subir o Sync já existe no lançamento. Sem isso, carta repetida não serviria para nada.

Toda carta nasce no servidor com `UUID` próprio. Carta capturada vai direto para a coleção.

## Variações
* **Shiny:** outra paleta e aura. Mesma força. Já aparece na captura do lançamento, chance de 1 em 100.
* **Forjada no Abismo:** selo de quem venceu o modo mais difícil.
* **Numerada** (ex: `#07/100`): só em eventos, visual único, **mesma força** da comum.

## Treinador
* **Nível:** até 20 no lançamento. Vida e Ataque sobem sozinhos, e o custo do deck vai de 12 a 24.
* **Talentos:** a cada 2 níveis aparecem 3, e o jogador escolhe 1. São 10 escolhas entre 20 Talentos, então ninguém pega todos.
  * Pelo menos 1 dos 3 é de um atributo que ele já tem. Na primeira escolha, vale o do passado do personagem.
  * O sorteio fica salvo: sair e voltar não muda as opções. Nova rolagem não é vendida.
  * Trocar Talentos é na fogueira, com Gold: devolve a escolha e mostra as mesmas 3 opções daquele nível.
  * **No d20**, o bônus é quantos Talentos ele tem daquele atributo, de 0 a 4.
* **Os 20 Talentos** (os marcados com ◆ ajudam o grupo e também funcionam sozinho):

| Vitalidade | O que faz |
| :--- | :--- |
| Casca Grossa | `+15%` de vida |
| Segundo Fôlego | O Frasco cura 40% a mais |
| Guarda Final | Se a Vanguarda cai, `-40%` de dano recebido por 2 rodadas |
| ◆ Mão Amiga | Quem você levanta volta com 60% da vida. Sozinho: a carta que entra no lugar da caída traz `+2 AP` |

| Poder de Arma | O que faz |
| :--- | :--- |
| Gatilho | O 1º tiro da Mira em cada turno causa 60% a mais |
| Olho Clínico | Tiros da Mira tiram 50% mais Postura |
| Abertura | Toda luta começa com `+2 AP` |
| ◆ Marcar Alvo | Depois da sua Mira, o próximo ataque seu ou de outra pessoa causa 20% a mais |

| Maestria | O que faz |
| :--- | :--- |
| Faísca | Estados duram 1 rodada a mais, e alvo com estado leva `10%` a mais de você |
| Detonar | Reação causa 25% a mais |
| Economia | Técnica de `3 AP` ou mais custa `1 AP` a menos |
| ◆ Corrente | Reação em Dupla dá `+1 AP` aos dois. Sozinho: toda reação dá `+1 AP` |

| Espírito | O que faz |
| :--- | :--- |
| Laço Forte | Bônus de sinergia 50% maior |
| Rodízio | 1 vez por turno, trocar de carta não encerra o turno |
| Mesa Farta | Comida da fogueira dura o dobro e rende mais |
| ◆ Inspirar | Seu Overdrive enche 25 da barra dos aliados. Sozinho: enche 25 da sua |

| Reflexo | O que faz |
| :--- | :--- |
| Contragolpe | Contra-Ataque 35% mais forte |
| Passo Leve | Esquiva Perfeita tira o triplo de Postura |
| Calma | Errar a Esquiva causa 35% do dano, não 60% |
| ◆ Em Coro | Contra-Ataque em Grupo `+25%`. Sozinho: o mesmo contra combos de 3 golpes ou mais |

**Nenhum Talento aumenta a janela do Parry.**

* **Armas:** cada tipo muda a Mira Livre e o ataque básico.
* **Relíquias:** até 2 no corpo. Depois de 15 vitórias com uma delas, a passiva é **aprendida** e pode viver dentro de uma carta. No máximo 2 cartas carregam uma passiva, e a mesma relíquia não conta duas vezes.
* **Utilidade no mapa**, com a carta no deck: **Pé Ligeiro** (anda 10% mais rápido), **Faro** (uma segunda seta aponta a pista, a Elite ou a espécie seguida mais perto) e **Catador** (10% a mais de ouro e 1 material a mais das criaturas do mapa).

## Personagens originais
Inspiração em arquétipos de anime, nunca cópia. **Teste:** sem ler o nome, alguém reconheceria um personagem específico? Se sim, mudar silhueta, cores ou marca. Nomes, textos e ids ficam só em `src/shared/Configs/`.
