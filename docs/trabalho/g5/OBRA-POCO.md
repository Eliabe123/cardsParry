# G5: O Poço. Três construtores ao mesmo tempo

Leia nesta ordem, inteiros, antes da primeira linha de código:
1. `C:/cardsParry/docs/trabalho/graca/BRIEFING.md` (como se trabalha, regras, peças prontas, bancada).
2. `C:/cardsParry/docs/trabalho/graca/G5-POCO.md` (o desenho: o que a pessoa vive).
3. `ReplicatedStorage/Shared/Configs/Well.luau` da sua cópia (números e textos, **já escritos**).
4. Este arquivo: o contrato e de quem é cada coisa. **Onde este arquivo e o desenho discordarem, vale este.**

O dono jogou e disse: *"tá bem xoxo... vazio... sem objetivo e graça"*. O Poço existe para a frase contrária: *"só mais um andar"*. A cada andar a pessoa tem de querer ver a próxima porta e ficar com medo de perder o bolo.

## Como funciona por dentro
Cada andar de luta é **uma luta normal** (`CombatService.begin`), com arena, regras de Procurado, Elite e Lembranças como já são. O que passa de um andar para o outro (vida, AP, Overdrive, Frasco, cartas caídas) vai em `spec.carry`. Quem conduz é o `WellService`: abre a luta, recebe `onEnd`, paga o bolo, manda as portas, abre a próxima. Nunca há painel de resultado entre um andar e outro.

## De quem é cada coisa
| Quem | Cópia | É dono de |
|---|---|---|
| **Regras** | `C:/cardsParry/.obra/g5_regras` | NOVO `Logic/WellRules`, NOVO `Plugins/WellService`, `Plugins/CombatService` (só `carry`, `keeps`, `hpMul`, `hitMul`, `well`), `Plugins/Arena`, `Logic/PlayerSchema`, `Configs/Well`, `Configs/Flags`, `Configs/Cosmetics`, `Tests/Scenarios` (`poco`), NOVO `ferramentas/simula/poco.luau`, NOVO `bancada/G5_poco.luau` |
| **Descida** | `C:/cardsParry/.obra/g5_descida` | NOVO `Controllers/WellController`, NOVO `Lib/WellDoors` (desenho das portas), `Controllers/CombatController` (só segurar o fim da luta do poço, a faixa do andar e a saída), `Lib/ArenaScene` (arena do poço), `Lib/Icons`, NOVO `bancada/G5_descida_tela.luau` |
| **Vila** | `C:/cardsParry/.obra/g5_vila` | NOVO `Controllers/WellWorld`, `Server/Map/Village` (placa e boca do poço), `Controllers/PavioController`, `Configs/Pavio`, `Controllers/WorldHud` (só o objetivo do fim), `Lib/EndCard` (o convite), `Lib/Sfx`, NOVO `bancada/G5_vila.luau` |

Precisa de algo no arquivo de outro? Faça o seu lado funcionar sem ele e peça no relatório, com a linha exata. As cópias serão juntadas trecho a trecho: em arquivo que já existe, **mude o mínimo de linhas**.

## O contrato
### Da tela para o servidor: `WellAct` (tudo conferido lá; pedido fora de hora é ignorado sem erro)
| `what` | Quando vale | O que faz |
|---|---|---|
| `jump` | perto do poço, aberto, fora de luta, cena e conversa | começa a descida com quem é do grupo e está a até `W.Party` |
| `stay` | nos `W.Ready` segundos depois do convite | quem foi convidado fica de fora |
| `door`, `i` | na escolha, só quem lidera | entra na porta `i` |
| `rope` | na escolha, só quem lidera | sobe com o bolo inteiro |
| `hint`, `i` | na escolha, quem não lidera (0 = corda) | a mãozinha da pessoa aparece naquela porta |
| `pick`, `id` | na Lembrança, cada pessoa | fica com aquela |
| `event`, `i` | no acontecimento, só quem lidera | faz a escolha `i` |
| `board` | a qualquer hora, com limite | manda o placar |

### Do servidor para a tela: `Well`, sempre com `s`
| `s` | Campos | Quando |
|---|---|---|
| `ask` | `by` (nome), `secs` | alguém do grupo pulou: "Lia vai pular no poço. Você vai junto." com o botão de ficar |
| `jump` | `who = { userId }`, `leader`, `best` | começa a queda. A 1ª luta abre `W.Fall + 0.4` s depois |
| `floor` | `n`, `name = { pt, en }`, `kind = "fight" \| "guard" \| "event"`, `rule?` (id de `DailyRules`), `pot`, `prize?` | chegou no andar. Em luta, vem logo antes de `CombatStarted` |
| `clear` | `n`, `pot`, `got = { gold, seals, mats }`, `prize?`, `up = { [userId] = true }` (quem levantou) | o andar foi vencido, `W.Rest` s depois do golpe |
| `pick` | `options = { id, id, id }`, `secs` | só para quem escolhe; todos respondidos ou tempo acabado, segue |
| `picked` | `who`, `id` | alguém escolheu |
| `land` | `n`, `rule` (a dos próximos cinco), `heal`, `seals` | patamar, depois de um Guardião |
| `doors` | `n` (andar vencido), `doors = { Door }` (tipo em `Configs/Well`), `pot`, `leader`, `secs` | a escolha. Uma só porta quando o próximo é Guardião |
| `hint` | `who`, `i` | a mãozinha de alguém |
| `go` | `i` ou `rope = true`, `auto?` | escolheram: a porta engole a tela por `W.Dive` s |
| `event` | `id`, `n`, `who?` (pessoa de `Road.Meets`), `off = { [i] = true }`, `secs` | andar sem luta |
| `eventEnd` | `id`, `i`, `good`, `got?` (Lembranças novas, vida, etc.) | o que aconteceu; em "baú ruim", segue uma luta |
| `over` | `how = "rope" \| "fell" \| "left"`, `n` (fundo desta vez), `best`, `record`, `paid`, `lost`, `xp`, `firsts = { { at, id?, seals? } }`, `secs` (duração) | fim da descida |
| `refund` | `paid` | ao entrar no jogo, se o servidor tinha caído |
| `board` | `rows = { { name, n } }`, `mine = { n, place? }`, `here` (só deste servidor) | placar da semana |

`CombatStarted` leva `well = { n, stage, guard }`. `CombatEnded` de luta do poço leva `well = true` e só `xp`, `level` e `levelUps` em `rewards`. O atributo `InWell` do jogador é o andar enquanto ele está lá embaixo, para todos verem. `slot.well = { best, runs, week, weekBest, got = { [texto do fundo] = true }, pot?, at? }`.

### Regras que o desenho deixou abertas
* O prêmio da porta é ganho **ao vencer** quem está atrás dela. O 1º andar já vale Lembrança.
* Selo de captura não vale lá dentro; Domínio, Armadilha e Reação valem.
* Frasco: 2 cargas para a descida inteira, mais 1 em cada patamar. O da fogueira não é gasto.
* As Lembranças da descida começam em zero e somem no fim; as do mapa ficam guardadas e não valem lá dentro.
* `gold` do bolo passa pelo passe Ganhos 2x **ao pagar**, como no resto do jogo.
* Guardião 25 em diante: eco de um Chefe (`kind = "boss"`, vida × `bossHp`), sem Garra, sem carta, sem contar como vitória contra ele.
* Quem lidera saiu ou caiu da rede: a liderança passa para o próximo; ninguém perde a descida por causa de outro.

## Quem mostra o quê
| Momento | **Descida** | **Vila** |
|---|---|---|
| Perto do poço, antes e depois de aberto | nada | ronco, luz, "Escutar", "Pular no poço", placa |
| `ask` | o aviso com o botão "Ficar" | nada |
| `jump` | nada até a luta começar | o pulo e a queda inteira, até a cortina |
| `floor` | nome e número do andar, regra, faixa com o bolo | nada |
| `clear`, `pick`, `land`, `doors`, `event` | tudo, por cima da arena, que continua de pé | nada |
| Gritos do Pavio (`W.Shouts`) | letra que cai de cima, cada vez menor; papel que cai balançando | nada |
| `over` | o painel do fim: bolo contando, o que ficou no poço, recorde, prêmio de primeira vez | depois que o painel fecha: sai de balde (`rope`) ou cuspido com água (`fell`), e o Pavio comenta |
| `refund` | nada | o poço solta o saco de ouro na borda |
| Objetivo na tela do mapa | nada | tudo |
A Descida avisa a Vila que o painel fechou por `WellController.onBack(fn(how, data))`.

## O que não pode acontecer
* Prêmio pago duas vezes, ou perdido por queda de servidor. O bolo é gravado a cada andar vencido e zerado **antes** de pagar.
* Pessoa presa: sem controle, invisível, com a câmera presa ou com `InWell` depois de sair. Todo caminho de saída limpa tudo: morrer, sair do jogo, trocar de aventura, desligar a chave no meio.
* Espera sem fim: toda escolha tem relógio no servidor.
* Escolha que não é escolha: duas portas iguais, prêmio inútil (Gole com a vida cheia pesa menos), mesma dupla duas vezes.
* Tela cheia: em 666×374 as portas, a corda e a vida de todos cabem, com toque de 44 e letra 1.3.
* Um andar demorar: do último golpe até o próximo inimigo, no máximo 4 s fora o tempo da escolha.

## Provas, código e relatório
Iguais aos da obra anterior: uma prova por vez no PC inteiro, com `bash /c/cardsParry/ferramentas/prova.sh C:/cardsParry/.obra/<sua cópia> <teste>`; código com `bash /c/cardsParry/ferramentas/confere.sh C:/cardsParry/.obra/<sua cópia>`; nunca `lune` direto nem `bancada_toda.sh`. Não use ferramentas do Roblox Studio nem subagentes. **Nunca escreva que passou o que não rodou.**
