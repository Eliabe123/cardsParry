# G5: O Poço (o "só mais uma")

Era "a Fenda" no `DESENHO.md`, seção 9. Mudou de nome e de lugar: `docs/jogo` já usa "Fenda" para outra coisa, e a vila **já tem um poço** no meio da praça, que a pessoa vê desde o primeiro minuto e não serve para nada.

**A frase:** o poço da vila não tem fundo. Quanto mais fundo, mais ele paga. Caiu lá dentro, metade fica com ele.
**O que a pessoa quer em cada minuto:** a próxima porta, a próxima Lembrança, mais um andar que ontem, passar o amigo.
**Regra de ouro:** cada andar tem **uma escolha de verdade** e a pergunta "subo ou desço mais um?".

## 1. O poço na vila
* Antes da 1ª chama: chegou perto, ele **ronca**. Botão "Escutar": a pessoa grita "Oi!" e ele responde *"oi... oi... quem é?"*. Pavio: *"Eu NÃO vou aí. Água e eu já conversamos."* (liga com a Lembrança Eco: "Gritaram no poço há cem anos. Ainda responde.")
* Com a 1ª chama acesa: luz subindo de dentro, com a cor da última chama; bolhas de luz com letras soltas. Botão **Pular no poço** / "Seu fundo: 7".
* Plaquinha de madeira ao lado: **QUEM FOI MAIS FUNDO**, com os cinco melhores da semana e a sua linha.
* **Pular:** um pulo, a câmera cai junto por 1,5 s entre anéis de luz e lembranças passando para cima (um sapato, uma pipa, um pato de procurado), e a pessoa pousa com poeira na arena do poço. Um toque pula a queda.

## 2. Uma descida é uma luta só, que não acaba
Tecnicamente: **uma** luta com regra `poco` em `Core/Twists` e um inimigo atrás do outro (como a `fila`). Vida, AP, Overdrive, Postura quebrada e cartas caídas continuam de um andar para o outro.
* **Arena própria:** fundo de poço redondo, com o círculo de céu lá em cima, que **encolhe** a cada andar. A cor muda a cada 5: pedra azul com água (1 a 5), raiz e musgo (6 a 10), brasa (11 a 15), estrelas onde não devia haver estrelas (16 em diante).
* Caiu o inimigo: 1 s, e **duas portas** sobem do chão (três a partir do andar 10). A luta espera a escolha.
* Entrou na porta: 1,2 s de descida (o cenário sobe, o número do andar bate na tela com o nome dele) e o próximo pula para dentro.

### As portas
Cada porta mostra, sem precisar ler: a silhueta e o elemento de quem espera, o nível, a marca se for Elite, e **o prêmio**.
| Prêmio | O que faz |
|---|---|
| **Lembrança** | escolher 1 de 3, só desta descida. Aqui não há limite de quantas |
| **Gole** | todos recuperam 35% da vida; quem caiu levanta com metade |
| **Bolso fundo** | este andar paga o dobro no bolo |
| **Selo** | 1 Selo no bolo |
| **Faísca** | 3 AP e Overdrive pela metade |

Prêmio melhor vem com inimigo pior: Lembrança e Selo trazem Elite ou nível maior; Gole traz um comum. Nunca as duas portas iguais, nunca duas vezes seguidas o mesmo par. No andar 1 a porta já é Lembrança: a graça começa no primeiro minuto.

### A corda
Em toda escolha há uma terceira coisa, sempre no mesmo lugar: **a corda**, com o bolo escrito nela: *"Subir com 340"*. Subiu: leva **tudo**. Caiu lá dentro: leva **metade**. É a pergunta que faz a pessoa rir de nervoso; o servidor decide tudo, e nada disso se compra.

### A cada 5 andares, um Guardião e uma regra nova
* Andares 5, 10, 15 e 20: uma das regras dos Procurados (`Wanted`: brasao, gemeas, dorminhoco, chumbo, espelho, escuro, voce), sem repetir até passar todas. De 25 em diante, eco de um Chefe com metade da vida.
* Venceu: **patamar**. 50% da vida volta, 2 Selos no bolo, e o poço anuncia a regra dos próximos cinco andares (as de `Logic/DailyRules`, já feitas): placa grande, com desenho: *"Do 6 ao 10: Compasso Rápido"*.

### Andares que não são luta (1 em cada 6, nunca dois seguidos, nunca antes do 3)
Curtos, 10 s, com uma decisão e uma piada:
1. **O baú que ronca.** Abrir ou deixar dormir. Abrir: meio a meio entre uma Lembrança e uma Elite que paga dobrado. *"Baú não ronca. Baú NÃO ronca."*
2. **Alguém pescando.** Uma pessoa da estrada, sentada, pescando para baixo: *"Está mordendo? Ainda não. Faz uns três andares."* Dá um Gole ou conta o que tem nas próximas duas portas.
3. **Troca justa.** Uma pedra com mão: dá duas Lembranças sorteadas por uma sua, que ela escolhe. *"Ela aperta a sua mão. Forte."*

## 3. O nome dos andares
Bate na tela na chegada. Lista em Configs, uma linha cada, com sorteio sem repetir: *"Onde foram parar as meias"*, *"O andar do eco (eco, eco)"*, *"Aqui embaixo é segunda-feira"*, *"Alguém pintou esta parede. De costas"*, *"Cuidado: teto baixo"* (o teto é altíssimo), *"Quase lá. (Mentira.)"*. O 13 é sempre *"Andar 12, de novo"*.
**Pavio não desce.** Ele grita lá de cima, cada vez mais baixinho (letra menor): 2 *"TUDO BEM AÍ?"* · 4 *"estou segurando a corda!"* · 6 *"tem alguém me ouvindo?"* · 8 *"..."* · 10 cai um papel: *"NÃO CONSIGO ESCREVER. NÃO TENHO MÃO."* · subiu: *"Você voltou! Eu sabia. Eu contei até nove. Depois inventei."*

## 4. Números (ponto de partida; medir e mexer um por vez)
* Inimigo comum do andar n: nível da pessoa mais fraca do grupo + `floor((n − 1) / 3)`, vida × (0,55 + 0,05 n), dano × (0,85 + 0,03 n). Elite e Guardião por cima disso.
* **Metas medidas em simulação**, com o deck e o nível de quem acabou o Chefe 1: iniciante cai por volta do andar 4, mediano entre 7 e 9, experiente passa do 15. Uma descida do mediano dura de 8 a 12 minutos. Um andar comum, 35 a 50 s.
* Bolo do andar n: 10 + 4 n de ouro; Elite × 2; Guardião × 3. Teto: por minuto, até 1,3 vez o que o mapa paga ao mesmo nível.
* XP: 40% do comum, na hora, e não se perde. O poço nunca é o melhor jeito de subir de nível: esse é a Jornada.
* Selo de captura não vale lá dentro. Material: um a cada dois andares, no bolo.
* **Primeira vez em cada fundo** (só aparência e Selos): 3, 1 Selo · 5, título "Molhou os Pés" · 10, título "Quase no Fundo" · 15, moldura "Fundo de Poço" · 20, título "Já Viu o Fundo" · 30, título "Mora no Poço".

## 5. Regras, estado, rede
* Chave `Well` em `Flags`. Abre com a 1ª chama (`lume >= 1`).
* `Configs/Well` (dados e textos), `Logic/WellRules` (puras: inimigo do andar, portas, bolo, prêmios, primeiras vezes, semana), `Plugins/WellService` (entra, escolhe, sobe, paga, placar), regra `poco` em `Core/Twists`, e na luta só um gancho novo: `hold(b)` = "espere": `nextFoe` para na fase `wave` até `CombatService.advance(b)`.
* **Servidor decide** portas, prêmio, sorte, bolo, tempo de escolha. O cliente pede `WellAct { what = "jump" | "door" | "pick" | "rope" | "event", i }`, com limite; só vale na hora certa, uma vez, para quem está na descida.
* Escolha tem 20 s, com relógio visível. Acabou: o poço escolhe a primeira porta. (Nunca a corda: ninguém perde a descida por ter ido beber água.)
* **Grupo de 1 a 4:** desce quem é do grupo e está a até 40 passos do poço, com 6 s para dizer "agora não". Quem lidera escolhe a porta e a corda; os outros veem a mão apontando e podem piscar a preferência. Lembrança cada um escolhe a sua. Quem caiu volta no Gole e no patamar.
* Save: `slot.well = { best, runs, week, weekBest, got = { [fundo] = true }, pot }`. O bolo fica gravado a cada andar. Saiu do jogo na escolha: leva tudo. Saiu no meio de uma luta: leva metade. Servidor caiu: na volta, recebe tudo com o recado *"O poço devolveu o que era seu."*
* As Lembranças do mapa esperam lá em cima: as da descida são outras e somem no fim.
* Placar da semana: `OrderedDataStore` por tamanho de grupo, como `Core/DayBoard`, do maior para o menor. Sem acesso, só o deste servidor, e a placa diz isso.
* Não conta para sequência, contrato nem amizade. Conta para o Álbum (visto) e para a métrica.

## 6. O objetivo depois do final
* `WorldHud.H.goal`, acabada a Jornada e sem favor pronto: **O poço ainda está roncando** / "Seu fundo: 7. O da Lia: 9". Antes do final, quando falta nível e não há mais nada na lista: entra logo antes da área.
* Créditos: o convite aponta para o poço, com o Pavio olhando para baixo.

## 7. Quem constrói (três ao mesmo tempo, cópias separadas)
| Quem | Dono de |
|---|---|
| **Regras** | Configs/Well, Logic/WellRules, Plugins/WellService, Core/Twists, CombatService (`hold`/`advance`), PlayerSchema, Flags, Cosmetics, Scenarios, simulação |
| **Descida** (dentro da luta) | Controllers/WellController (portas, corda, bolo, nome do andar, Lembranças, eventos, fim), Lib/ArenaScene (arena do poço), TwistView/TwistActs (`poco`), ResultPanel |
| **Vila** | Controllers/WellWorld (ronco, luz, pulo, queda, volta, placa), Map/Village (placa), PavioController e Configs/Pavio, WorldHud (objetivo), créditos |

## 8. Prova
* `bancada/G5_poco.luau`: descida inteira de 1 e de 3; escolher, subir, cair, sair em cada momento, servidor cair; pedido falso, repetido, fora de hora, de quem só assiste; save velho e estragado; chave desligada; placar sem acesso; bolo nunca paga duas vezes.
* `bancada/G5_poco_tela.luau`: portas, corda, eventos, patamar e fim em 666×374 e 1334×750, pt e en, controle e toque; nada sobrando na volta à vila.
* Simulação: tabela de andar alcançado, minutos e ouro por minuto para os três perfis, com 1 e 3 pessoas.
* No Studio, com olho: uma descida inteira no PC e no celular, e uma de dois jogadores.
