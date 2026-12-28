# Leva 1 do conteúdo: quatro construtores ao mesmo tempo

O dono, 28/12: *"cara, eu to achando o jogo vazio de mais ainda... deixar o jogo mais cheio (conteudo... coisas a fazer... que prendem o jogador... a luta está simples e chata de mais... sem emoção.... o jogo parece sem objetivo de vida....) ... deixar o jogo totalmente mais rico... com o dobro ou tiplo de coisas a fazer"*. **É isso que manda.** Nada de fase de testes agora: faça o conteúdo, com o mínimo de prova para não quebrar.

## Leia, nesta ordem
1. `C:/cardsParry/docs/trabalho/graca/BRIEFING.md` (como se trabalha; o "porquê" dele foi substituído pela frase acima).
2. `C:/cardsParry/docs/trabalho/conteudo/PROJETOS.json`: três projetos (`[0]` luta, `[1]` coisas a fazer, `[2]` objetivo de vida). **As suas propostas** são as que o seu pedido cita (L2 = `[0].projeto.propostas[1]`, C1 = `[1].projeto.propostas[0]`, O1 = `[2].projeto.propostas[0]`). Leia-as inteiras: são o desenho. Onde o desenho e o código discordarem, vale o bom senso; onde o desenho e este contrato discordarem, vale este.
3. Este arquivo.

## Regras
* Trabalhe **só na sua cópia** (`C:/cardsParry/.obra/<sua>`). Nada de Roblox Studio, git, internet, instalar programa nem subagentes.
* Servidor decide dano, prêmio e preço. Textos `{pt=,en=}`. O herói não tem gênero. Toque de 44. Sem clarão acima de 3/s. Nada de dinheiro real, sorte paga, perda de sequência ou castigo por não entrar.
* O save só cresce: campo novo em `PlayerSchema.newSlot` e limpo em `tidySlot`; save antigo tem de abrir.
* Cada mecânica com chave em `Configs/Flags.luau` (ligada). Desligada = como antes.
* Criaturas, nomes e falas originais. Arte feita de Parts por código, no estilo do mapa.
* Um número de balanceamento que mude fica no Config com comentário do porquê.

## Provas (rápidas)
```
bash /c/cardsParry/ferramentas/confere.sh C:/cardsParry/.obra/<sua>      # 0 erros, sempre
bash /c/cardsParry/ferramentas/prova.sh C:/cardsParry/.obra/<sua> <teste> [args]   # um por vez no PC inteiro (tem fila)
```
Escreva **uma** prova sua (`bancada/K1_<área>.luau`): caminho feliz, pedir duas vezes, pedir no meio da luta, dado estragado, chave desligada, save antigo, e as telas aparecendo e sumindo (`bancada/telas.luau` / `D_apoio.luau`). Rode as vizinhas que já existem e tocam no que você mudou (ex.: `testes`, `promessas`, `a_regras`). **Nunca escreva que passou o que não rodou.** Acrescente um cenário em `Server/Tests/Scenarios.luau` que deixa a pessoa a um passo da sua novidade.

## De quem é cada coisa
| Quem | Cópia | Propostas | É dono de |
|---|---|---|---|
| **Luta** | `obra_c1_luta` | L1, L2, L3, L6, L10 | `CombatService`, `CombatController`, `Logic/Pattern`, `BalanceConfig`, `Configs/Cards` (só nomes do Supremo), NOVOS `Configs/Intents`, `Logic/IntentRules`, `Lib/Supreme`; `Lib/ArenaScene`, `Lib/PixelFx`, `Lib/Sfx`, `Controllers/Coach` |
| **Liga** | `obra_c1_liga` | C1, C6 | NOVOS `Configs/League`, `Configs/Trials`, `Logic/LeagueRules`, `Logic/TrialRules`, `Plugins/LeagueService`, `Plugins/TrialService`, controladores e telas novos deles; `Core/Twists` (só `duelo`); `CombatService` (só `duel`, `loan`, elite opcional e o prêmio disso: o mínimo de linhas) |
| **Patentes** | `obra_c1_patente` | O1, O2, O5 (mais a ideia de C5 de sempre ter serviço aberto), O7 | NOVOS `Configs/Renown`, `Logic/RenownRules`, `Logic/NoteRules`, `Plugins/RenownService`, telas do Meu Caminho e dos Recados; **`Controllers/WorldHud`** (só você mexe no painel do objetivo), `Controllers/WantedController` (só os recados no mural), `Controllers/TitleController`, `Lib/EndCard`; `CombatService` (só o resumo como 5º argumento de `emitEnded`); `Core/Twists` (só as provas de patente) |
| **Obras** | `obra_c1_obras` | C3, O6 | NOVOS `Configs/Works`, `Logic/WorkRules`, `Plugins/WorkService`, `Controllers/WorksController`; `Server/Map/Village` (o mínimo), `TrainerService` (só os descontos e a refeição nova) |

Precisa de algo no arquivo de outro? Faça o seu lado funcionar sem, e peça no relatório com a linha exata. Arquivo que já existe: mude o mínimo de linhas; a junção é trecho a trecho.

## O contrato entre vocês
**No save** (cada um cria só o seu; quem lê trata `nil` como vazio):
* `slot.stats.surge: number` (0..100, Supremo guardado) — Luta.
* `slot.league = { beaten = { [rivalId] = vitórias }, badges = { [brasãoId] = true }, champion = vitórias }` — Liga.
* `slot.trials = { [provaId] = 0..3 }` — Liga.
* `slot.renown = { ... }` — Patentes (desenho em O1).
* `slot.works = { [obraId] = 0..3 }` — Obras.

**Patentes conta, sem precisar de aviso de ninguém:** `stats.bossWins`, `lume`, `steps`, `contracts`, `wanted`, `finds`, `well.best`, `league.beaten`, `league.champion`, `trials` (estrelas), `works` (níveis), álbum.

**Para o painel do objetivo** (só Patentes chama; se o módulo não existir, ignora):
* `Logic/LeagueRules.next(slot) -> (pos: Vector3?, linha: {pt,en}?)` — o próximo rival que vale a pena (Liga escreve).
* `Logic/WorkRules.next(slot) -> (pos: Vector3?, linha: {pt,en}?)` — a obra que já dá para pagar (Obras escreve).

**Efeitos das obras** que dependem de coisa que ainda não existe (pesca, serviços da Íris): não faça. Escolha efeitos que funcionem hoje (óleo, armas, refeição, material, selos, XP, Frasco no início, Supremo inicial via `stats.surge`, rivais no quadro se o módulo existir). `Logic/WorkRules.level(slot, id)` é a porta para os outros perguntarem.

**Custo das obras:** materiais caem 1 por criatura, 2 por Elite, 5 por Chefe. A vila inteira tem de sair em cerca de 4 a 5 horas misturadas com o resto, com o 1º estágio pagável antes do minuto 20. Faça a conta e escreva no relatório; ajuste os custos do desenho se preciso.

**Lugares no mapa** (vila: centro (0,0,8), raio 46; poço (9,0,3); fogueira (0,0,26); casas (-31,0,10), (28.9,0,38.4), (30.1,0,-20.7); Mara (-40,0,34), Tito (52,0,46), Brasa (24,0,-8)):
* **Obras** ficam dentro da vila ou coladas nela (até 62 do centro), sem tapar fogueira, poço, mural, Lume, casas nem caminho.
* **Rivais e Campeã** ficam nas trilhas **fora** da vila (mais de 55 do centro), menos o primeiro, que pode esperar na saída da vila. Confira colisão com o mapa montado fora do Studio (`bancada/G1_mapa.luau` é o exemplo).

**Flags:** Luta `Supreme`, `Intents`; Liga `League`, `Trials`; Patentes `Renown`, `Notes`; Obras `Works`.

## Relatório
Curto e em português: arquivos novos e mudados (e por quê), o que a pessoa vive de novo (com os minutos), o cenário para ver, as provas rodadas e o resultado, o que não deu para conferir, o que pediu aos outros.
