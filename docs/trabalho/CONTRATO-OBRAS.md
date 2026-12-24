# Contrato das obras paralelas (24/12/2026)

Cinco obras completam a Parte 1 do ROADMAP ao mesmo tempo, cada uma na sua pasta. Este papel diz de quem é cada arquivo e como as peças se encaixam. Se algo aqui não fechar, escolha o caminho mais simples, siga e escreva no relatório.

## 1. Como trabalhar
* **Sua pasta:** `C:\cardsParry\.obra\<obra>` (A, B1, B2, C, D). É uma cópia do git com ramo próprio. Edite **só nela**.
* **O Studio não é seu.** Nenhuma ferramenta que mexa no Roblox Studio (`execute_luau`, `multi_edit`, `start_stop_play`, `script_*`, `screen_capture`...). Para documentação do Roblox pode usar `list_roblox_studios`, `http_get`, `get_best_practices` e `get_roblox_skill`, que só leem.
* **Só mexa nos seus arquivos** (seção 2). Precisa de algo no arquivo de outra obra? Faça o seu lado funcionar sem ele (com `if` ou valor padrão) e escreva o pedido no relatório, com a linha exata.
* **Grave no git a cada item pronto**, no seu ramo: `git add -A && git commit -m "<obra>: <o que ficou pronto>"`. Se o limite de uso acabar no meio, o que não foi gravado se perde. Rodapé: `Co-Authored-By: Claude Code <noreply@anthropic.com>`.
* **Prova de cada item:** teste no `Tests/<Obra>_spec.luau` (regra) e na bancada (`bancada/LEIA.md`): `cd <sua pasta>/bancada && ~/.rokit/tool-storage/lune-org/lune/0.11.2/lune.exe run testes`. Quem mexe em tela roda também `luta_uma` e `vigia 1 6`. Quem mexe no servidor roda `liga` e `lixo`.
* **Conferência:** `bash /c/cardsParry/ferramentas/confere.sh C:/cardsParry/.obra/<obra>` tem de dar 0 erro.
* **Nunca escreva que testou o que não rodou.** Diga "só lido" quando for o caso.
* Nada de publicar, gastar, mexer em arquivo pessoal ou em outro projeto, nem copiar código, arte ou modelo de terceiros. Som só do próprio Roblox (`rbxasset://sounds/...`) ou os que o jogo já usa.
* Achados completos dos revisores (leia os do seu número antes de fazer): `C:\cardsParry\.obra\achados\lacunas.txt` (**L1** a **L54**), `mundo.txt` (**M1** a **M22**) e, quando existir, `telas.txt` (**T1**...). Antes de terminar, veja se `telas.txt` já apareceu e conserte o que for dos seus arquivos.
* Regras do jogo: `C:\cardsParry\docs\jogo\*.md`. Régua de qualidade: `C:\cardsParry\docs\trabalho\REGUA.md`. Regra e config discordam no número: vale a config.

### Jeito do código
* `--!strict` na primeira linha, comentário em português simples, uma ideia por linha, sem `print` esquecido, sem `any` só para calar erro.
* O servidor decide dano, prêmio, preço e sorte. Todo Remote passa por `Router.register` com `validate`, `limit` e, se a mecânica tem chave, `flag`. Regra pura vai em `Shared/Logic` (sem serviço do Roblox), com teste.
* Ouro só muda por `Data.gold(pl, delta, "origem")`. Arma e relíquia só por `Data.giveGear`. Visual só por `Data.giveCosmetic`. Material só por `Data.addMaterial`.
* `Core/` nunca importa `Plugins/`. Um serviço fala com outro por `Registry.Nome` (pode ser `nil`) ou por evento (`EventBus`).
* Cliente: `Net.fire`, `Net.on`, `Data.slot()`, `Data.settings()`. Texto sempre em português **e** inglês, curto, com personalidade, sem palavra que o jogador não entenda.
* Tela: `UI.gui` + `UI.scaleToFit`, toque com 44 px ou mais (medido depois da escala, no celular de 667×375), 30% de folga nos botões, transição de 0,15 a 0,35 s com som, aviso sempre com forma e som além da cor, no máximo 3 clarões por segundo. Controle: todo botão precisa ser alcançado por `PadFocus`.
* Celular fraco: nada de laço por quadro novo se der para usar evento; tudo que se conecta tem de se desconectar.

## 2. De quem é cada arquivo
| Obra | Arquivos (servidor em `ServerScriptService/Server`, cliente em `StarterPlayer/StarterPlayerScripts`) |
| :--- | :--- |
| **A – luta** | Plugins: CombatService, Arena. Controllers: CombatController, Coach, ParryLab, Music, novo BattleSpots. Lib: Input, Sfx, Songs, TurnScene, ArenaScene, BossArena, SpriteAnimator, SpriteArt, SpriteGen, SpritePoses, PixelFx, PixelFlame, Die. Configs: BalanceConfig, Cards, Enemies, Talents, novo QuickTalk. Logic: Pattern, DefenseJudge, CombatMath, DeckValidator, SyncRate, Elements, Focus, Drops, DailyRules, CardOps. Tests: Combat_spec, Deck_spec, Scenarios, RunAll, novo Luta_spec |
| **B1 – história** | Plugins: StoryService. Controllers: StoryController, Consequences, CutsceneController. Configs: Story. Logic: novos (voto, d20). Tests: novo Historia_spec |
| **B2 – mundo** | Plugins: WorldSpawns, WorldLife, MapBuilder, novo RoadService. `Map/*`. Controllers: WorldController, WorldHud, WorldCamera, WeatherController, AmbientLife, HD2D, LightMood, Ambience, Signs, Flora, Horizon, Cutaway, Interact. Configs: World, novo Road. Tests: novo Mundo_spec |
| **C – dados e operação** | Core: todos. Main.server. Plugins: TrainerService, ShopService, ComplianceService, DailyService, PartyService, SettingsService, CardService, FocusService, TutorialService, AppearanceService, NetDiagnostics, NetListener, DevTools, DevBridge e os novos (métricas, códigos, indicação, Álbum, chaves). Logic: PlayerSchema, PartyModel, RequestGuard, SettingsRules, Unlocks. Configs: Flags, Events, Gear, Cosmetics. Tests: Core_spec, Party_spec, Regras_spec, Fundacao_spec, novo Dados_spec |
| **D – telas** | Controllers: HubController, IntroController, PadFocus, Z_Boot, TestPanel, DataController, SpriteGallery, novo CallFriend. Lib: UI, CardFace, CardReveal, Icons, Logo, Pixel. Configs: Text, Looks. Main.client, NetClient, `ReplicatedFirst/Loader`. Tests: novo Telas_spec |

`bancada/`: todos podem acrescentar arquivo próprio; mudança nas peças comuns, só em bloco pequeno e separado.
`BalanceConfig`: qualquer obra pode **acrescentar** um bloco novo com o seu nome no fim da tabela; número de luta, prêmio e preço que já existe só a A muda.

## 3. O que a base já traz (ramo `fundacao`)
* **Save v3** (`PlayerSchema`): `slot.gear` (peças com UUID), `materials` (guardado), `pouch` (na bolsa), `pouchRisk`, `look {title, frame}`, `trainer.relicUse[id]` (vitórias), `card.relic`, `album.tracked`, `album.goals`, `campfire.feastDay/feastUntil`, `contracts[id].doneAt/lateShown/outcome`, `road {seen, last}`, `novelty[key]`, `activeBattle`, `stats.streak`. Conta: `cosmetics[id]`, `referrals {by, paid, given, pending}`, `redeemed`, `analytics {playSeconds, steps, parryAudit}`, opções `shake 0|0.5|1`, `textScale 1|1.15|1.3`, `swapSides`, `lowFx` (não existe mais `reducedShake`).
* **DataService:** `gold`, `giveGear`, `giveCosmetic`, `addMaterial`; o `snapshot` manda `account.cosmetics`, `account.slotId` e `account.slots[id] = {name, level, past, bosses, front, shiny, appearance, tutorialDone}`.
* **Router:** campo `flag` na rota (desligada: aviso "Em manutenção").
* **Configs/Flags** (lista nova, `Flags.onChange`), **Configs/Cosmetics** (títulos, molduras, roupa, gestos), **Configs/Events** (`GoldFlow(player, delta, source)`, `SlotChanged(player, slotId)`, `PastChosen(player, past)`, `RareDrop(player, kind, id, paidOrigin)`, `FriendLevel(player, npc, level)`, além dos que já existiam: `CombatStarted(player, battleId, species)`, `CombatEnded(player, battleId, "Victory"|"Defeat"|"Captured", rankIdx)`, `BossDefeated(player, bossId, _, rankIdx)`, `PerfectParryLanded(player, battleId, inBreak)`, `CardCaptured(player, card, species)`, `CardCreated(player, card, source)`, `ContractFinished`, `LevelUp`, `TalentChosen`, `FocusNodeUnlocked`, `PartyChanged`: quem é dono do assunto faz `Bus.claim` e emite).
* **Logic/Drops** (`tier`, `chance(tier, kind, rank, double)`, `roll`): a tela, o sorteio e o teste usam as mesmas contas. **Logic/DailyRules** (`today(day)`, `byId`). **Logic/Unlocks** (`has(slot, key)`, `isNew(slot, key)`, `Order`, `Items`): ordem de descoberta. **Logic/Focus** (`nodes(focus)`, `desc`, `ApexNames`). **Pattern.Rhythms[classe].text** (ritmo no Álbum). `Cards.Species[id].field` + `Cards.FieldText`. `Enemies.Elites[id]` com `color`, `tip` e campos de efeito.
* **Interact:** um `ProximityPrompt` com `Style = Custom` e atributos `Pt`, `En`, `SubPt`, `SubEn`, `Tint` já aparece com a plaquinha do jogo.

## 4. Mensagens novas (Remotes)
Quem é dono declara no `init` e registra no `start`. "→S" vai do cliente ao servidor, "→C" do servidor ao cliente.

| Remote | Dono | Dados |
| :--- | :--- | :--- |
| `RequestSelectSlot` →S | C | `{ id = "slot1".."slot3", create = true? }` |
| `SlotResult` →C | C | `{ ok, why = "busy"|"missing"|"full"|nil, id, fresh }` (`fresh` = aventura que ainda não fez a aula) |
| `SetName` →S / `NameResult` →C | C | `{ name }` / `{ ok, why = "short"|"filter"|"later"|nil, name }`. 2 a 16 letras, filtro do Roblox |
| `RedeemCode` →S / `CodeResult` →C | C | `{ code }` / `{ ok, why = "none"|"used"|"late"|"off"|nil, seals, cosmetic }` |
| `TrackSpecies` →S | C | `{ id = especie ou false }` |
| `MarkSeen` →S | C | `{ key }` (chave de `Unlocks.Items`) |
| `SetLook` →S | C | `{ title = id ou false }` e/ou `{ frame = id ou false }` |
| `Emote` →S | C | `{ id }`. O servidor grava `Player:SetAttribute("Emote", "<id>:<n>")`, `n` sobe a cada uso |
| `MakeOil` →S | C | `{ element }`: 3 materiais do elemento, na fogueira |
| `Cook` →S | C | já existe; novo `id = "feast"` |
| `SetRelicPassive` →S | C | `{ uuid = carta, relic = id ou false }` |
| `HubClosed` →S | C | `true` ao fechar o menu |
| `PartyInvite` →S | C | `{ userId }` (qualquer distância no servidor) |
| `PartyRemove` →S | C | `{ userId }` (só o líder, fora de luta) |
| `PartyState` →C | C | `{ members = { { name, userId, leader, level, inBattle } }, leader = userId }` |
| `PartyNotice` →C | C | `{ key, name }`: `sent`, `busy`, `hasParty`, `notLeader`, `full`, `removed`, `declined`, `joined`, `left`, `expired`, `off` |
| `DailyInfo` →C | C | `{ bossId, boss = {pt,en}, species, level, rule = {id,name,desc}, claimed, locked = nil|"level", best = turnos ou nil, size, board = { {name, turns} }, boardAll = bool, prize = {gold, seals}, endsIn }` |
| `TutorialStart` →S | C | `true`, `{ skip = true }` ou `{ again = true }` (refazer, na fogueira, sem prêmio) |
| `TrainerNotice` →C | C | `{ key, extra }`. Chaves novas: `feast`, `feastused`, `oilmade`, `nomat`, `relicset`, `relicfull`, `relicnot`, `pouchsaved` (extra = {elemento = n}), `pouchlost`, `tracked`, `untracked`, `goal` (extra = n), `locked`, `dailylocked`, `titleset`, `referral`. A **D** escreve o texto de todas |
| `StoryVote` →S / `StoryVoteState` →C | B1 | `{ contract, opt }` / `{ contract, title, options = { {id, label, n} }, left, total, mine, done = opt ou nil, tie = bool }` |
| `RoadAnswer` →S | B2 | `{ npc = id do encontro, opt }`. A pergunta vai por `StoryView` com `answer = "RoadAnswer"` |
| `StoryView` →C | B1 (B2 usa) | já existe: `{ npc, name, text, title, note, options = { {id, label} }, friend, points }`. Campos novos: `app` = aparência de quem fala (sem ele, a do NPC), `answer` = Remote que recebe `{ npc, opt }` (sem ele, `StoryChoose`), `pos` = Vector3 de quem fala. Com `friend = nil` não mostra corações |
| `QuickMessage` →S | A | `{ i = 1..6 }` |
| `JoinRequest`, `JoinAnswer` →S; `JoinAsk`, `JoinResult` →C | A | pedir para entrar em uma luta |
| `SpectateStart`, `SpectateStop` →S; `SpectateState` →C | A | assistir |

### Atributos do jogador (o servidor grava, todos leem)
| Atributo | Dono | Valor |
| :--- | :--- | :--- |
| `Front` | C | espécie da carta da frente, com `*` no fim se for brilhante (`"bolha*"`). Atualiza ao entrar, trocar deck ou aventura |
| `Resting` | C | id da fogueira enquanto o menu aberto por "Descansar" estiver aberto (fecha com `HubClosed`, ao se afastar 16 passos ou ao entrar em luta) |
| `Title` | C | id do título em uso, ou nil |
| `Emote` | C | `"<id>:<n>"` |
| `Field_speed`, `Field_radar`, `Field_gather` | C | `true` quando há carta com essa ajuda no deck |
| `Level` | C | nível do Treinador |
| `InBattle`, `PartyId` | já existem | |

### Funções entre serviços (`Registry`)
| Função | Dono | Para |
| :--- | :--- | :--- |
| `TrainerService.dropBoost(pl) -> (mult, pago)` | C | A. 2 com Saque 2x (pago = true) ou Banquete (pago = false); nunca soma |
| `ShopService.gainsMult(pl)` | C | A (já existe) |
| `PartyService.group(pl)`, `sizeOf(pl)` | C | todos (já existem) |
| `PartyService.nearParty(pl, raio) -> { Player }` | C | membros do grupo a até `raio` passos, com `pl` |
| `CombatService.begin(players, spec)` | A | `spec` ganha `rule` (de DailyRules), `comboSeed` (número), `lesson = true` (aula de novo: sem XP, ouro, material, captura garantida), `retry = true` (Tentar de novo), `contract = id` |
| `WorldSpawns.spawnNow`, `remove`, `startEncounter` | B2 | B1 (já existem) |
| `StoryService.resume(pl)`, `S.choose` | B1 | testes |

### Bolsa e materiais
Vitória dá material fixo do elemento do inimigo (`B.Materials`) por `Data.addMaterial` (A). Descansar passa `pouch` para `materials` e avisa `pouchsaved` (C). Derrota liga `pouchRisk` (A). Tentar de novo mantém; vencer a revanche desliga (A). Começar outra luta, ou descansar, com `pouchRisk` ligado: a bolsa se perde, com aviso (A na luta, C no descanso).

## 5. O que cada obra entrega
Cada item: o que a pessoa vê, como foi provado, e a linha do teste. Se um item for maior que o previsto, faça a versão pequena que cumpre a promessa e anote.

### A – luta (Claude principal)
L1 (feito) · L2 Focus muda técnica e passiva · L3 e L5 golpe especial e atrasado com forma e som próprios · L7 Elite por dados na luta · L14 pedir para entrar · L15 seis avisos · L16 Último Fôlego com toque · L22 marca no mapa e Assistir · L25 (feito) · L30 música cresce com o Rank · L36 precisão desumana gravada · L38 e L52 brilho de Shiny, Sync 100, S e SS · L42 passiva da relíquia na carta · L49 gritos curtos · L53 atalhos 1 a 6 e C · regra do dia · prêmio raro e bolsa · `activeBattle` · aula com Esquiva · painel da luta escondido até o primeiro estado chegar.

### B1 – história
1. **L13 + M4 grupo:** pista de um vale para todos do grupo com o contrato ativo; decisão por voto (15 s, todos perto e com o contrato pronto votam; maioria decide; empate rola o d20 à vista de todos; quem já fez ajuda e não vota); caçada vencida fecha para todos os presentes que estão nela. Sozinho continua direto, sem voto.
2. **L4 + M12 d20:** um atributo por contrato (`attr`), bônus = passado + nº de Talentos daquele atributo (máx. 4), a mesma função no botão e na rolagem, e o botão mostra de onde vem o bônus.
3. **M17:** resultado do dado gravado na hora (`outcome`); sair e voltar não rola de novo.
4. **L6:** consequência tardia de verdade (`later` em outro lugar, tempo depois, uma vez: `doneAt`, `lateShown`, `laterAt`), e contrato novo do mesmo NPC só com dados (o primeiro não terminado aparece). Teste: criar um contrato só em dados e jogá-lo até o fim.
5. **L39 amizade:** os 3 níveis de cada NPC pedem uma pequena missão em dados (capturar uma espécie, vencer uma Elite, levar uma carta de um elemento, cozinhar...), e cada nível abre uma cena curta (3 ou 4 falas, com câmera). São 9 cenas. Nada de tocar o mesmo botão a cada 10 minutos.
6. **M11:** a fala diz o presente; relíquia repetida vira 180 de ouro.
7. **L51:** 1 e 20 naturais têm cena própria por contrato, e o passado muda uma pista e uma fala em cada um.
8. `StoryView` com `app`, `answer`, `pos` e sem corações (encontros da estrada usam). `D20Roll` declarado no `init`. Ouvir `SlotChanged`: some a criatura da aventura antiga e volta a da nova. Emitir `PastChosen`, `FriendLevel`, `ContractFinished(player, cid, ending)`.
9. Chaves `Contracts`, `Friendship`, `D20` desligam só a sua parte (sem o dado, conversar vira acerto se `bônus + 10 ≥ alvo`), com o NPC dizendo algo educado.

### B2 – mundo
1. **M5 + M8:** a vaga conta só criatura livre, e a volta leva 25 s de verdade; com 20 iniciantes o mapa não esvazia.
2. **M1:** no mesmo ponto, abre a criatura da própria pessoa (ou do grupo dela); a dos outros fica escondida para quem não é do grupo.
3. **L10 + M7:** criatura que persegue puxa o grupo perto. `BossRetry` passa `retry = true`.
4. **M14 + L45:** Geodo garantido de noite e na tempestade; tabelas de espécie por noite e por tempestade em cada área.
5. **L20:** espécie seguida (`album.tracked` de quem está perto) pesa `TrackedSpeciesWeight`.
6. **L7:** cor, nome e dica da Elite na aura, no rótulo e no botão. Chaves `Elites` e `Creatures` de verdade (sem `Creatures`, os Chefes continuam).
7. **M6:** a seta segue o morador onde ele está. **L47:** aviso da área nas duas línguas e com o nível de verdade.
8. **L27 no mapa:** `Field_speed` muda a velocidade (servidor), `Field_radar` mostra seta para pista, Elite ou espécie seguida mais perto.
9. **L54:** poças que nascem e somem com a chuva, pegadas na lama perto da Lagoa, bichos bebendo de manhã e dormindo de noite, morador com casa (três horários).
10. **L43 estrada:** 6 a 8 encontros curtos de uma decisão, em dados, sem repetir até acabar a lista, com prêmio fixo pequeno. NPC desenhado com aparência própria.
11. **L31:** `lowFx` desliga desfoque e corta partículas, luzes e folhas pela metade, na hora.
12. **Fogueira viva:** quem está em `Resting` senta em volta com a carta da frente ao lado (`Front`); título embaixo do nome; gesto (`Emote`) no boneco do mapa.
13. Fogueiras, Chefes e pontos de interesse continuam certos para quem joga sozinho.

### C – dados, loja e operação
1. **M2, M3, M18, M19:** gravar até o fim ao fechar; renovar a trava a cada 50 s; apagar conta de quem está em outro servidor; idioma certo de quem sai no primeiro carregamento.
2. **M9 + L32:** `init` sempre roda; chaves do `ConfigService` mudam com o jogo no ar (`Core/FlagSync`), sem travar nenhuma tela; desligada responde "em manutenção".
3. **L40:** três aventuras (`RequestSelectSlot`, `SlotResult`), nome com filtro. **L35:** peça com UUID em toda porta que dá arma ou relíquia.
4. **L19 + M15 + M16:** regra do dia, placar do dia em `OrderedDataStore` por tamanho de grupo (com limite de pedidos e reserva se falhar), aviso de longe, trava até o 1º Chefe ou nível 6.
5. **L12 + M13 + L17:** convite com resposta, qualquer distância; quem aceita longe aparece na fogueira do líder; `PartyRemove`; refeição para todo o grupo na fogueira.
6. **L28 + L29:** óleo com material, bolsa guardada, Banquete do Caçador, `dropBoost`.
7. **L20 + M20:** metas do Álbum e Rastro. **L33:** códigos (lista só no servidor; um código próprio do teste fechado). **L18:** indicação (`ReferredByPlayerId`), prêmio quando o amigo termina o 1º contrato, limite 10, prêmio esperando quem está fora.
8. **L9:** métricas no serviço do Roblox (8 passos do funil uma vez por pessoa, ouro que entra e sai, tempo de jogo, Parry por Chefe, Talento usado), nunca derrubando o jogo se falhar.
9. **L34:** apagar e restaurar conta usáveis pelo dono no Studio, com limpeza nos perfis dos outros e nos placares, e passo a passo curto em `docs/trabalho/OPERACAO.md` (no seu ramo: escreva em `C:\cardsParry\.obra\C\OPERACAO.md`).
10. **L8 loja (continua DESLIGADA):** cada passe só pode ser ligado se fizer efeito de verdade (Saque 2x pelo `dropBoost`; Ganhos 2x; Mochila+ aumenta o limite de cartas; VIP dá moldura e título). `ProcessReceipt` só se houver produto repetível. Chance igual na tela e no sorteio.
11. **M21 + L21:** refazer a aula. **M22:** ferramentas de teste só no Studio. **L42:** `SetRelicPassive`. Atributos do jogador da seção 4. Venda de relíquia só com `Unlocks.has(slot, "relics")`.
12. Toda mudança de ouro passa por `Data.gold`.

### D – telas
1. **L41 + Unlocks:** o menu só mostra o que já foi descoberto; o que abriu aparece com "Novo!" até a pessoa olhar (`MarkSeen`).
2. **L12:** botão "Chamar amigo" do Roblox (`SocialService`), "Chamar" ao chegar perto de alguém (CallFriend, com a plaquinha do Interact), respostas de `PartyNotice`, tirar alguém do grupo.
3. **L20:** no Álbum, fraqueza e ritmo descobertos, onde achar, chance do prêmio raro (com `Drops.chance`), Rastrear e as 4 metas.
4. **L31 opções:** tremor em 3 níveis, tamanho do texto (aplicado em toda tela por `UI.scaleToFit`), lados trocados, menos efeitos; campo de código (**L33**).
5. **L40:** JOGAR mostra as 3 aventuras (Treinador, nome, nível, Chefes, carta da frente) ou "Nova aventura". Nome na criação.
6. **L50:** tela de título à noite, com a carta da frente e os moradores amigos na fogueira.
7. **L21:** pular o filme não pula a aula; "Refazer a aula" na fogueira.
8. **L19:** Memória do Dia com regra, placar, sua marca, quanto falta e por que está trancada.
9. **L28 + L29 + L42:** materiais, óleo feito na hora, Banquete com o tempo que falta, passiva aprendida que vai para a carta.
10. **L2 + L27 + L48 + L37:** o cartão mostra o efeito de cada galho do Focus, a ajuda no mapa e números iguais aos do servidor (`B.Deck.StrongBond`).
11. **L52 + moldura:** Sync 100 com moldura e assinatura dourada; brilhante com aura; moldura do Álbum em todas as cartas do dono. Título e gestos na aba Treinador.
12. Loja escondida enquanto a chave estiver desligada. Uma tela que espera resposta do servidor nunca trava: se em 4 s nada vier, ela segue.
