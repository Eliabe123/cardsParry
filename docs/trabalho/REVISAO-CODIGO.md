# Revisão de código do cardsParry (23/12/2026)

## Resumo
1. Só leitura, sem rodar o jogo. Base: `copia-studio` (95 scripts). As linhas são aproximadas, porque a cópia pode estar uma rodada atrasada.
2. São 25 itens: 7 de gravidade alta, 12 média e 6 baixa. Dano, ouro, preço, nível e cartas são decididos no servidor. Não achei remote que aceite esses valores do cliente.
3. O mais urgente: luta em grupo que trava para sempre (1), servidor real que cai no modo "nada é salvo" (2) e prêmio de contrato repetível (3).
4. O que mais atrapalha quem joga normal: contrato que fica preso ao sair (4), NPCs que não respondem à noite (5) e derrota que reabre a luta na hora (6).
5. Vários números não batem com o texto: relíquias aplicadas duas vezes, 5 Talentos diferentes da descrição, óleo e Bênção sem fim, e 5 das 20 cartas impossíveis de conseguir.

Confiança: **certeza** = o código mostra o defeito sozinho. **provável** = depende um pouco do Roblox ou do uso. **suspeita** = precisa testar.

Pastas usadas abaixo: *Plugins* e *Core* = `ServerScriptService/Server/...`; *Controllers* e *Lib* = `StarterPlayer/StarterPlayerScripts/...`; *Configs* e *Logic* = `ReplicatedStorage/Shared/...`.

---

## Situação em 24/12/2026, 22h
Os 25 itens foram consertados. A tabela diz como cada um foi conferido. O texto de cada um, abaixo, conta como era **antes** e serve de memória. As linhas citadas mudaram.

| Item | Como foi conferido |
| :-- | :-- |
| 1, 10, 17 | Janelas de verdade no Studio: `parado_e_saida` (3 pessoas), `primeiro_turno` (2), `saida_real` (2) e `queda_levantar` (4). O 10 também em `bancada/revisao` |
| 2, 7 | `Dados_spec` e `bancada/c_dados`. DataStore de verdade: só simulado |
| 3, 4, 5, 6, 9, 11, 15, 16 | Cenário `regras_vivas` com o jogo ligado: 9 de 9 |
| 8, 14, 21, 25 | `bancada/revisao`: 28 checagens |
| 12, 13 | `bancada/promessas`: 63 números prometidos nos textos de talentos, relíquias e comidas, medidos na luta |
| 18, 22 | Testes de unidade |
| 19, 20 | Visto na tela, em PC e em iPhone 7 simulado |
| 23, 24 | Lido no código. Em 1 hora de robô, partes e memória do Lua não cresceram |

## Segunda revisão, do código juntado (24/12/2026, noite)
Quatro revisores, cada um com uma área e a própria cópia. Cada defeito abaixo ganhou teste na bancada, que falhava antes e passa agora. O que é só de vista está marcado e ainda precisa ser olhado no jogo.

| Área | O que estava errado | Como ficou | Teste |
| :-- | :-- | :-- | :-- |
| Luta | Com internet lenta, o Parry certo virava golpe levado (0 de 23 aceitos com 600 ms de ida e volta) | O servidor espera até 1 s | `R1_tela`, `R1_servidor` |
| Luta | Na aula, a primeira técnica aparecia FRACA, e quem não sabia defender perdia | Gotinha primeiro, Pluma depois. Quem não defende nada agora captura em 94% das aulas (antes, 0%) | `R1_aula` |
| Luta | Vencer a Memória do Dia salvava a bolsa em risco. "Tentar de novo" não servia para quem entrou no meio | Consertados | `R1_regras`, `R1_tela` |
| Luta | Levantar o amigo ficava escondido no fim da Tática | É o primeiro da lista | de vista |
| Mundo | Pedaço de mapa que chegava tarde deixava boneco do Roblox, balanço pela metade e parede invisível | Cada peça é ligada quando chega | `R2_streaming` |
| Mundo | Criatura ou morador na frente da câmera no filme e nas cenas | Some só naquele aparelho e volta | `R2_cena` |
| Mundo | Na fogueira, quem sentava do lado de cá ficava gigante | A câmera enquadra a roda toda | `R2_roda`, `R2_sentado` |
| Mundo | Texto do objetivo cortado em 62 de 86 casos | O painel cresce com o texto | `R2_objetivo` |
| Save | Campo estragado impedia de entrar | Custa só aquele campo. Carta de versão mais nova fica guardada | `R3_saves` |
| Save | Compra e prêmio do amigo esperavam o DataStore | Ninguém espera pela gravação | `R3_lento`, `R3_caos` |
| Loja | A chance mostrada da relíquia era maior que a de verdade | Mostra a de verdade, com a de não vir nada | `R3_chances` |
| Grupo | Convite e pedido repetidos enchiam a tela do outro | Quem ouviu não, espera | `R3_abuso` |
| Telas | B do controle não voltava nas páginas do título | Volta em todas | `R4_controle` |
| Telas | O voto do grupo não dizia a consequência | Segunda linha com o preço de cada escolha | de vista |
| Textos | A mesma coisa com dois nomes, e três Talentos com nome de outra coisa | Um nome só | leitura |

Ficou como está, de propósito: 81 peças do mapa inteiras dentro de outras (1% delas, ninguém vê) e a Fagulha sozinha no baralho vencendo 75% no Chefe 3 (baralho de uma carta não é o jogo normal).

---

## Gravidade alta

### 1. Luta em grupo trava para sempre quando quem está de pé fica "ausente"
- **Onde:** `Plugins/CombatService`, `beginPlayerPhase` (319–329), `activeParticipants` (235) e `handleAction` (541).
- **Caso:** dupla, os dois parados por 2 turnos (40 s). Ambos viram `away`. No turno seguinte, o relógio só percorre `activeParticipants`, que está vazio, e ninguém encerra o turno. Dá no mesmo com A ausente e B caído, ou com A sozinho depois que o amigo saiu.
- **Não tem volta:** `handleAction` recusa tudo de quem está `away`, menos a ação `"Back"`. O cliente nunca envia `"Back"`, e o servidor também não tem código para ela.
- **Resultado:** `InBattle` preso, personagem ancorado, e o Boss fica ocupado no servidor até a pessoa sair do jogo.
- **Confiança:** certeza.
- **Conserto:** qualquer ação válida faz `p.away = false; p.missed = 0`. No relógio, percorrer `aliveParticipants` (ausente também faz o ataque automático). Se ninguém estiver ativo, chamar `endPlayerPhase(b)`.

### 2. Uma falha do DataStore ao ligar deixa o servidor real no modo de teste
- **Onde:** `Core/DataService`, `pickBackend` (84–92).
- **Caso:** no jogo publicado, o único `GetAsync("__probe")` falha por instabilidade. O servidor usa `mock` até fechar. Todos entram com conta zerada, jogam por horas e nada é salvo. Só aparece um `print`.
- **Resultado:** o save antigo não é apagado, mas o jogador vê o progresso zerado e perde tudo o que fez ali.
- **Confiança:** certeza.
- **Conserto:** `mock` só com `RunService:IsStudio()`. Fora do Studio, usar sempre o DataStore real, com novas tentativas. `loadProfile` já expulsa com aviso quando não carrega.

### 3. O final "Conversar" (d20) paga o prêmio várias vezes
- **Onde:** `Plugins/StoryService`, `StoryChoose` (163–180) e `finish` (105–118).
- **Caso:** o estado continua `"ready"` durante os 2,2 s do `task.delay`. Um cliente alterado manda `end_talk` 6 vezes por segundo, cerca de 13 rolagens. Cada sucesso chama `finish`, que não confere se o contrato já acabou. No contrato do Tito, cada um paga 120 de ouro, 3 Selos e 3 de amizade.
- **Também sem trapaça:** reabrir a conversa e clicar de novo antes dos 2,2 s dá outra rolagem. Cada falha cria mais uma criatura, e cada criatura vencida paga o final de novo.
- **Confiança:** certeza.
- **Conserto:** mudar para `st.state = "rolling"` antes do `delay`. Em `finish`, sair se `st.state == "done"`. Ao carregar o save, trocar `"rolling"` por `"ready"`.

### 4. Contrato fica preso se o jogador sair durante a caçada
- **Onde:** `Plugins/StoryService`, `startHunt` (120–136) e `view` (94). Nada recria a criatura.
- **Caso:** escolheu "Enfrentar o Eco" e saiu antes de vencer. O save guarda `state = "hunt"`, mas a criatura só existia na memória daquele servidor. Ao voltar, Mara diz "a criatura espera perto do local", não há nada lá, e o contrato nunca termina.
- **Mesma causa, outros efeitos:** qualquer jogador pode lutar com a criatura do contrato, e o prêmio cai para o dono, que não lutou. Se o dono sair, ela fica no mapa.
- **Confiança:** certeza.
- **Conserto:** ao carregar o perfil (ou ao falar com o NPC), se `state == "hunt"` e não houver criatura viva do dono, chamar `startHunt` de novo. Guardar `ownerUserId` nela, recusar outros jogadores e destruí-la quando o dono sair.

### 5. De noite nenhum NPC funciona
- **Onde:** `Plugins/WorldLife` (41–54), `Plugins/StoryService` `StoryChoose` (151–152) e `Controllers/StoryController` `attachNpc` (50) e o laço (87–97).
- **Caso:** às 19h o servidor leva o ponto invisível da Mara, com o botão de interação, para a fogueira da vila, a uns 41 studs. O servidor e o cliente continuam medindo a distância até a posição fixa de dia. A conversa abre perto da fogueira, some em até 0,5 s, e qualquer escolha é recusada.
- **Sprite:** o desenho do NPC não se move, porque a posição é copiada uma única vez. Fica um boneco sem botão no lugar de dia e um botão sem boneco na fogueira.
- **Tamanho:** a noite dura 10 das 24 horas, cerca de 4 em cada 10 minutos.
- **Confiança:** certeza.
- **Conserto:** medir a distância até o `NpcSpot` atual (tag + `NpcId`) no servidor e no cliente, e fazer o sprite seguir `part.Position`.
- **Junto (provável):** Tito (52, 0, 46) está dentro do morro do `MapBuilder` (centro 60, 50, raio 16, altura 5). O sprite deve ficar enterrado. Colocar o `NpcSpot` em y ≈ 6.

### 6. Perder para criatura agressiva reabre a luta na hora e pode apagar a tela da luta nova
- **Onde:** `Plugins/WorldSpawns`, `spec.onEnd` (150–157) e patrulha (234–242); `Controllers/CombatController`, `onEnded` (605–608) e `onStarted` (613).
- **Caso no servidor:** a criatura que persegue (30% delas) encostou a menos de 4 studs. O jogador perde e volta ao mesmo lugar. Na próxima passada (0,1 s) ela persegue de novo e abre outra luta. Não dá tempo de fugir, e o Frasco não recarrega.
- **Caso no cliente:** o `task.delay(0.8)` da luta antiga só testa `active`, que já é da nova. O painel "Derrota" aparece por cima, e "Continuar" chama `closeAll()`, que apaga os botões da luta em andamento.
- **Confiança:** certeza.
- **Conserto:** dar uns 6 s de proteção depois de qualquer luta, ignorando o jogador em `nearestPlayer`. No cliente, guardar `local id = battleId` e sair do `delay` se mudou.

### 7. Salvar sem freio, e a saída não tenta de novo
- **Onde:** `Core/DataService`, `D.save` (230–237), `PlayerRemoving` (271) e `BindToClose` (281); `Plugins/TrainerService`, `CampRest` (108); `Plugins/FocusService` (36).
- **Caso:** `CampRest` é grátis e grava na hora, até 6 vezes por segundo. `FocusSet` vazio também é grátis e grava até 4 vezes. Uma pessoa pode gastar o limite de DataStore do servidor todo. Quando outra sai nesse momento, o único `D.save(pl, true)` falha, o perfil é descartado, e ela perde o que não foi salvo. A trava ainda fica até 120 s.
- **Também:** `p.dirty = false` é marcado depois da espera do save. O que mudou nesse intervalo só vai para o disco na próxima alteração ou na saída. No `BindToClose` os saves são feitos um por um.
- **Confiança:** falta de limite e de nova tentativa, certeza. Perda para outros jogadores, provável.
- **Conserto:** trocar `Data.save` por `Data.touch` nesses pedidos e guardar um intervalo mínimo por jogador. Na saída, tentar 3 a 5 vezes. Marcar `dirty = false` antes de gravar e voltar a `true` se falhar. Salvar em paralelo no fechamento.

---

## Gravidade média

### 8. QTE aberto quando o turno acaba dá ação extra e reinicia o ataque do inimigo
- **Onde:** `Plugins/CombatService`, relógio do turno (319–329), `startTech` (470–476), `handleQTE` (556–569) e `PlayerRemoving` (937).
- **Caso:** em grupo, uma técnica com QTE é usada aos 19 s. Aos 20 s, o relógio faz o ataque básico por essa pessoa e começa a fase do inimigo. O QTE chega depois, `resolveTech` causa dano, e `afterMain` chama `endPlayerPhase` no meio da defesa. Todos recebem outro golpe do zero. Acontece igual se a pessoa sair com o QTE aberto.
- **Confiança:** certeza. `p.qte.token` é gravado e nunca conferido.
- **Conserto:** em `handleQTE` e no `delay`, só resolver se `b.phase == "player"`, `q.token == b.phaseToken` e `not p.gone`. Em `endPlayerPhase`, limpar `p.qte` de todos.

### 9. Memória do Dia e carona em grupo furam as travas dos Bosses
- **Onde:** `Plugins/DailyService` (36–66), `Plugins/CombatService` `grant` (784–797) e `Plugins/WorldSpawns` (108–116).
- **Caso:** no dia do Boss 3, um nível 1 abre o desafio na fogueira sem ter vencido os outros. O Boss vem no nível 8 a 10, não 14, mas paga 980 de XP, 520 de ouro, 5 Selos, a carta Mítica e `bossWins`. Pode repetir sem limite; só o bônus de 300 ouro + 3 Selos é diário.
- **Carona:** no mapa, só quem aperta o botão é conferido. A regra (`docs/jogo/9-coop.md`) diz que a carta é só para quem já podia enfrentar o Boss.
- **Também:** o bônus diário vai para todo o grupo, até quem ficou parado e foi recusado em `grant`.
- **Confiança:** certeza.
- **Conserto:** com `b.spec.daily`, não dar XP/ouro de Boss, carta nem `bossWins`. Em `grant`, conferir nível e Boss anterior por pessoa antes da carta e do `bossWins`. No diário, exigir `rewards[userId].eligible`.

### 10. Grupo que vence ou captura no 1º turno não ganha nada
- **Onde:** `Plugins/CombatService`, `afterMain` (283–286), `endPlayerPhase` (255–258) e `grant` (772–775).
- **Caso:** dupla, um deles usa a primeira captura (100%) no turno 1. A luta termina antes de `endPlayerPhase` somar a rodada. `actedTurns = 0`, e 0/1 é menor que 0,5: os dois recebem 0 de XP e ouro e nenhuma vitória. O captor fica só com a carta.
- **Confiança:** certeza. Sozinho não acontece.
- **Conserto:** em `grant`, contar a rodada atual: se `p.mainDone and p.manual` e ela ainda não foi somada, usar `actedTurns + 1`. Marcar `mainDone` antes do `finish` em `doSeal`.

### 11. Bênção e óleos nunca acabam
- **Onde:** `Plugins/CombatService`, `resolveTech` (422 e 445) e `doAim` (360); `Plugins/TrainerService` (157).
- **Bênção:** `o.boon = 2` nunca diminui. Um uso por 2 AP dá +25% nas técnicas de todo o grupo até o fim da luta.
- **Óleo:** a loja diz "3 lutas" e grava 3, mas nada desconta. Um óleo de 60 de ouro vale para sempre.
- **Dois óleos:** o jogo usa o primeiro que o `for` encontrar. O jogador não escolhe, e a compra pode não ter efeito.
- **Confiança:** certeza.
- **Conserto:** em `beginPlayerPhase`, `p.boon = math.max(0, p.boon - 1)`. Em `finish`, descontar 1 do óleo usado na luta e apagar no 0. Deixar um óleo ativo por vez.

### 12. Selo de Ferro, Lente e Funda valem em dobro
- **Onde:** `Plugins/CombatService` (204, 361 e 652) e `Plugins/TrainerService` `registerHooks` (57, 60, 61).
- **Caso:** o Selo de Ferro diz -10%, mas é aplicado direto e pelo gancho: 0,9 × 0,9 = -19%. A Lente dá +21% de Postura, não +10%. A Funda prolonga o estado em 2 turnos (`statusBonus = 1` mais o gancho), não 1.
- **Confiança:** certeza.
- **Conserto:** apagar os `if has(p, "selo")` e `if has(p, "lente")` do CombatService e o gancho `weapon_sling`.

### 13. Cinco Talentos e o sorteio não fazem o que o texto diz
- **Onde:** `Plugins/TrainerService` `registerHooks` (44–66) e `RerollTalents` (184); `Plugins/CombatService` (401, 442, 620); `Configs/Talents` `roll` (39–43).
- **Calma:** reduz 8% de **todo** dano. O gancho certo, `failedDodgeMult`, existe e ninguém o registra.
- **Passo Leve:** dá 1,4× de Postura, não o dobro.
- **Olho Clínico:** vale em todo tiro, não só no ponto fraco.
- **Corrente:** em dupla não dá AP aos dois. Só existe a parte de quem joga sozinho.
- **Mão Amiga:** sozinho, dá +1 AP em qualquer troca, não só quando uma carta cai.
- **Passado:** `roll` compara `"cacador"` com `"vit"`, `"arm"` etc. Nunca bate, então o passado não influi na 1ª escolha.
- **Sorteio:** `RerollTalents` vende nova rolagem por 80 de ouro. A regra em `3-cartas.md` diz que ela não é vendida.
- **Confiança:** certeza.
- **Conserto:** registrar `calma` em `failedDodgeMult` com valor 0,5 e tirar de `damageTaken`. Passo Leve = 2. Ligar cada passado a um atributo. Ajustar os outros ou mudar o texto. Decidir sobre a rolagem paga.

### 14. Cinco das 20 cartas são impossíveis de conseguir
- **Onde:** `Configs/Cards` (38, 42, 45, 48, 49) e `Configs/Story` (4–14 e 18–67).
- **Caso:** Lume, Chispa e Redemunho vêm dos contratos `ponte`, `eco` e `nome`, que não existem. Anzol e Rajada seriam da amizade com Mara e Tito, mas os prêmios dela são só relíquia, ouro e Selos. O Álbum nunca passa de 15 de 20.
- **Confiança:** certeza.
- **Conserto:** permitir `card = "anzol"` nos prêmios de `Story` e tratar em `give` com `Data.addCard`. Ligar as três épicas aos contratos que existem.

### 15. O botão "Descansar" da fogueira não faz nada
- **Onde:** `Plugins/MapBuilder`, `campfire` (63).
- **Caso:** o `ProximityPrompt` aparece nas 3 fogueiras, mas nenhum script liga o `Triggered`. O jogador aperta, e o Frasco não enche. Só funciona pelo Menu (M), aba Fogueira.
- **Confiança:** certeza nos 95 scripts da cópia.
- **Conserto:** ligar `pp.Triggered` à mesma função do `CampRest`, separada em `S.rest(pl)`.

### 16. Boss atende um grupo por vez no servidor inteiro
- **Onde:** `Plugins/WorldSpawns`, `startEncounter` (143–149) e `makeCreature` (107).
- **Caso:** alguém luta com o Boss 1 por 8 minutos. O botão some para os outros até acabar. Com o defeito 1, fica bloqueado até a pessoa sair. A regra diz "Boss é de cada jogador ou grupo, sem fila".
- **Também aqui:** depois de uma morte, a zona repõe a criatura em até 5 s, e o `delay` de 25 s cria outra sem olhar o limite. A Elite de contrato desconta de `eliteCount` sem ter somado, então o limite de 3 Elites vai afrouxando.
- **Confiança:** certeza.
- **Conserto:** não marcar `engaged` nem desligar o botão quando `c.boss`. Conferir `zoneCount < cap` dentro do `delay`. Em `spawnNow`, ajustar `eliteCount` ao trocar a Elite.

### 17. Sair do grupo prejudica quem fica, e luta abandonada vira "Vitória!"
- **Onde:** `Plugins/CombatService`, `PlayerRemoving` (937–944) e `finish` (840).
- **Vida:** a dupla começa com 1,8× de vida do Boss. Se um sai, quem ficou enfrenta os 1,8× sozinho. A regra diz que quem sai leva a parte dele.
- **Vitória falsa:** A está caído e B sai. O resultado é `"Abandoned"`, e `win = result ~= "Defeat"` dá verdadeiro. A vê "Vitória!" sem prêmio. No Boss 1, ainda toca a cena de vitória, que só passa uma vez.
- **Lista:** quem saiu continua como "caído" e com o botão Levantar, que gasta o turno.
- **Confiança:** certeza.
- **Conserto:** ao sair, refazer `maxHp` e `maxPosture` pelo número de presentes, mantendo a fração. Usar `win = result == "Victory" or result == "Captured"`. Tirar `gone` da lista `others` e do `doRevive`.

### 18. Dá para passar do limite de 6 cartas no deck
- **Onde:** `Plugins/TrainerService`, `SetDeck` (203–214), e `Logic/DeckValidator` (15).
- **Caso:** um cliente alterado manda `deck = { a = uuid1, b = uuid2, ... }`. Com chaves de texto, `#deck` é 0 e passa no limite de tamanho, mas o `for` lê todas. Cabem mais de 6 cartas enquanto o custo couber (12 a 24), com mais sinergia e mais reservas. O formato errado vai para o save.
- **Confiança:** certeza.
- **Conserto:** montar `ids` com `for i = 1, B.Deck.Size`, usando `table.insert` e parando no primeiro que não for texto. Recusar se sobrar chave.

### 19. Opções de acessibilidade, som e idioma existem, mas ninguém consegue mudar
- **Onde:** `Logic/PlayerSchema` (31), `Plugins/CombatService` (115), `Controllers/CombatController` (230, 237, 257) e `Lib/Sfx` (6).
- **Caso:** não há remote nem tela para `settings`. Quem precisa de menos flash, menos tremor ou Parry assistido não tem como ligar. O jogo fica sempre em português. `musicVolume` e `sfxVolume` nunca são lidos, então não há como baixar o som dentro do jogo.
- **Confiança:** certeza.
- **Conserto:** remote `SetSetting` com lista fechada de chaves, tipos e faixas, uma aba no Hub e o volume ligado a `Sfx` e `Music`.

---

## Gravidade baixa

### 20. Conversa com NPC sai da tela, e há botões menores que 44 px
- **Onde:** `Controllers/StoryController`, `showView` (33–48) e `C.start` (63–66); `Controllers/HubController` (245–246); `Controllers/IntroController` (68–72, 75, 85, 101, 120).
- **Caso:** ao decidir um contrato, são 3 opções de 44 px mais "Conversar" e "Sair". Elas precisam de cerca de 200 px, e a área tem 128. As duas últimas caem abaixo da tela. Para fechar, só andando para longe.
- **Abaixo de 44 px:** opções simples do NPC (30), Aceitar/Recusar convite (30), "Pular" (30), setas do visual (34×30), Voltar (34), CUSTOM e CRÉDITOS (40) e escolha do passado (36).
- **Avisos:** todos os `UI.toast` abrem no mesmo lugar, então dois seguidos ficam um sobre o outro. O texto das pistas é longo para a caixa de 300×36 e deve sair cortado (provável).
- **Confiança:** certeza nas medidas do código.
- **Conserto:** `dOpts` como `ScrollingFrame` com altura automática. Mínimo de 44 px dentro de `UI.button`. Empilhar os avisos e deixar a altura automática.

### 21. Elite Refletora deixa o jogador lutando com 0 de vida
- **Onde:** `Plugins/CombatService`, `hitEnemy` (220–223).
- **Caso:** com 10 de vida, atacar com o mesmo elemento da Elite devolve 30% do dano. A vida vai a 0, mas `downParticipant` não é chamado. O jogador segue agindo com 0 e pode vencer ou usar o Frasco.
- **Confiança:** certeza.
- **Conserto:** se `p.hp <= 0` depois do reflexo, chamar `downParticipant` e conferir a derrota. Outra saída é o reflexo parar em 1 de vida. Escolher e escrever na regra.

### 22. Convite de grupo pode criar grupo fantasma e encher a tela
- **Onde:** `Logic/PartyModel`, `accept` (17–32), e `Plugins/PartyService` (47–51 e 59–65).
- **Fantasma:** A convida B e sai do jogo. B aceita em até 60 s. É criado um grupo com A, ausente, como líder. B não pode convidar nem ser convidado até apertar "Sair do grupo".
- **Spam:** aceita 3 convites por segundo para a mesma pessoa. Cada um cria um painel por 30 s, todos empilhados no mesmo lugar.
- **Confiança:** certeza.
- **Conserto:** ao sair, apagar os convites feitos por essa pessoa. Em `accept`, conferir se quem convidou ainda está no jogo e é líder. Não aceitar convite repetido enquanto houver um válido. No cliente, manter só um painel.

### 23. Conexões que se acumulam no cliente e detalhes de tela
- **Onde e caso:**
  - `Lib/UI` `scaleToFit` (108): liga um evento de `ViewportSize` a cada luta (`buildGui`) e nunca desliga. Depois de 40 lutas são 40 ligações, com os `UIScale` antigos presos na memória.
  - `Controllers/HD2D` `attach` (61): liga `App` a cada renascimento, sem desligar o anterior.
  - `Controllers/StoryController` `showView` (39): cria um `UIListLayout` novo a cada conversa. A limpeza só apaga `GuiObject`, e os antigos ficam.
  - `Controllers/CombatController` `onStarted` (612): testa `info.kind` e `info.boss`, mas o servidor manda `info.enemy.isBoss`. A música de Boss nunca toca.
  - `Controllers/WorldController` (74): tirar a criatura da tela durante a luta apaga a sombra. O Boss volta sem sombra depois da primeira.
- **Confiança:** certeza.
- **Conserto:** guardar cada conexão e desligar em `gui.Destroying` ou no `attach` seguinte. Criar o layout uma vez em `C.start`. Usar `info.enemy.isBoss`. Esconder com `bb.Enabled = false` em vez de tirar o `Parent`.

### 24. Sistemas que gastam ou prometem algo e não têm efeito
- **Onde e caso:**
  - **Sync por uso:** `affinity` sobe até 10, mas `SyncRate.effective` só é usada nos testes. A fusão também não existe, então carta repetida não serve para nada.
  - **Passivas das 5 classes** (`Configs/Cards`, 29–31): só `CheapTraps` tem código, e o Armadilheiro é a única classe que não recebe a passiva (linha 71).
  - **Armadilha:** só responde a golpe `Special`, que existe apenas nos Bosses 2 e 3. Nas outras lutas, armar gasta 2 AP à toa.
  - **Inventário cheio (120):** não há como soltar carta. Capturar gasta o Selo e a garantia da primeira captura, e o cliente não mostra o aviso `inventoryFull`.
  - **Focus:** pôr o segundo galho cobra 50 de ouro, porque qualquer Focus já existente conta como troca.
- **Confiança:** certeza.
- **Conserto:** usar `SyncRate.effective` nas regras de Focus. Registrar as passivas em `Mods` e dar `CheapTraps` ao Armadilheiro. Esconder "Armar armadilha" quando não há golpe especial. Conferir o espaço antes de gastar o Selo. Cobrar Focus só quando um galho for tirado ou trocado.

### 25. O alerta de Parry "perfeito demais" quase nunca dispara
- **Onde:** `Plugins/CombatService`, `handleDefense` (752–761) e `finish` (829–833); `Configs/BalanceConfig` `ParryAudit` (44).
- **Caso:** o servidor precisa confiar no tempo de toque que o cliente envia, então um cliente alterado pode acertar tudo. O aviso para isso pede 60 amostras, mas a contagem fica no participante e zera a cada luta. Uma luta de Boss de 9 turnos com 4 golpes dá cerca de 36.
- **Confiança:** certeza.
- **Conserto:** guardar `auditN`, `auditSum` e `auditSq` por jogador na sessão, não por luta. Continuar só marcando, sem punir.

---

## Conferido e sem defeito
- **Loja de Game Pass:** com `Flags.Shop = false`, `ShopService.start` não roda, e ele não cria nenhum remote. O remote `Buy` que continua ativo é o da banca da Dona Brasa, com preço decidido no servidor.
- **Refeições:** as três aplicam o bônus certo, e o Banquete dobra o tempo.
- **Contas:** nível máximo, deck vazio e tabela de XP não dão divisão por zero nem laço sem fim.
- **Entradas dos remotes:** todos passam por limite de chamadas e checagem de tipo. O único furo achado foi o formato do deck (18).
- **Ferramentas de teste:** `DevTools`, `DevBridge`, `TestPanel` e os robôs só funcionam no Studio.
- **Som:** `Sfx` e `Music` destroem cada `AudioPlayer`.

## Não verificado
- Nada foi testado em jogo. O DataStore real, a rede ruim e o visual no celular precisam de teste.
