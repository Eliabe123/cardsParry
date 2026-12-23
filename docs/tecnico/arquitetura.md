# Arquitetura

* **Regras fixas:** segurança, dados e separação entre módulos. Só mudam com aprovação do dono.
* **Zonas de liberdade:** a IA escolhe e registra em `docs/decisoes/`.

## Caminho de uma ação
`Client` (botão) → `Remote` → `NetworkRouter` (valida e limita) → serviço do `Core` ou `Plugin` → `Logic` (cálculo puro) → perfil em memória → aviso ao `Client`. O save é do `DataService`.

## Quem pode depender de quem
`client` / `server` → `Events` → `Logic` → `Configs` → `Types`. Nunca para cima. `Logic` não usa `game`, `workspace`, `script` nem `Instance`.

**Início:** cada serviço tem `init()` (só prepara) e `start()` (liga eventos). Primeiro todos os `init`, depois todos os `start`.

---

## Regras fixas

### 1. Arquitetura em Camadas Plugáveis (*Core + Plugins*)
* **`src/server/Core/`** contém apenas o esqueleto estável:
  * `DataService` (persistência + session locking)
  * `EventBus` (comunicação interna por eventos)
  * `CombatService` (máquina de estados do combate E33)
  * `PlayerBuildService` (level, Talentos, deck de 6 cartas e validações de custo/sinergia)
  * `NetworkRouter` (Remotes, validação e limite de chamadas)
  * `ModifierRegistry` (modificadores de combate registrados pelos Plugins)
  * `ComplianceService` (única porta para `PolicyService`)
* **`src/server/Plugins/`** contém todas as mecânicas expansíveis como módulos isolados:
  * `FocusTree/`, `Capture/`, `GachaAltar/`, `RiskPactsAndEchoes/`, `CraftAndFusion/`, `GlobalCounter/`, `Profile/`, `TradeHub/`, `WorldSpawns/`, `Campfire/`, `Party/`, `SanctuaryBase/`, `RaidsAndArena/`.
* **Regra de Dependência:**
  * Um **Plugin** pode ler serviços do `Core/` e ouvir/disparar eventos no `EventBus`.
  * O **`Core/` NUNCA importa um Plugin diretamente.** Exemplo: quando um Boss morre, `CombatService` apenas dispara `EventBus:Emit("BossDefeated", payload)`. Plugins como `Profile` e `RiskPactsAndEchoes` escutam esse evento independentemente.
  * **Evento avisa, modificador calcula.** `EventBus` serve para algo que já aconteceu. Quando Focus, Pacto, Relíquia ou Sinergia precisa mudar um número durante a luta, o Plugin registra um `ModifierProvider` (`src/shared/Types/ModifierTypes.luau`). O provedor não pode usar yield, e um erro nele é isolado e registrado, sem derrubar a batalha.

### 2. Separação Rígida de Dados: `AccountData` vs. `SlotData`
Conforme definido em `src/shared/Types/PlayerDataTypes.luau`:
* **`AccountData` (Imutável por Wipe):**
  * `Echoes` (saldo + total histórico)
  * `LegacyUpgrades` (árvore permanente de Ecos)
  * `UnlockedOrigins` & `UnlockedCosmetics`
  * `GlobalVault` (cartas graduadas / cofre seguro da conta)
  * `ProfileStats` (vitórias, bosses, torneios, 3 cartas em destaque)
  * `OwnedPasses` / `TutorialCompleted` / `ProcessedReceipts` / `PendingTrades`
* **`SlotData` (Isolado por Aventura / Modo):**
  * `SlotId`, `GameMode` (`"Jornada" | "AlmaFraturada" | "Abismo"`)
  * `SoulLives` (usado no modo Abismo)
  * `Trainer` (Level, XP, Talentos, Arma equipada, Relíquias, Customização)
  * `CardInventory` (mapa `UUID -> CardInstance`)
  * `ActiveDeck` (array de até 6 `UUID`s + posição/papel)
  * `ActiveRiskPacts`, `Materials`, `CampfireCheckpoint`
* **Benefício:** Um Wipe no modo Abismo apenas arquiva/reseta o `SlotData`, soma os Ecos em `AccountData.EchoesBalance` e jamais arrisca apagar VIP, Gamepasses ou conquistas permanentes.
* **Um jogador = um perfil salvo**, com os slots dentro da conta. Assim o Wipe e os Ecos são gravados juntos. Definir limite de cartas por slot e no Cofre: cada chave aceita até 4.194.304 caracteres.
* **Compras:** `ProcessReceipt` só devolve `PurchaseGranted` depois que a entrega e o `PurchaseId` foram salvos no mesmo perfil.
* **Migração:** mudou o formato, sobe `SchemaVersion` e cria um passo de migração com teste.

### 3. `UUID` Obrigatório Desde o Dia 1
* Toda carta, arma especial ou relíquia instanciada nasce com `UUID = HttpService:GenerateGUID(false)`.
* Mesmo que o `TradeHub` só chegue em um update, o `UUID` existe desde o começo para evitar qualquer migração dolorosa de banco de dados ou vulnerabilidade de duplicação (*dupe*).

### 4. Combate *Expedition 33* Sem Lag de Ping (Client Timing + Server Validation)
No Roblox o ping real varia entre `40ms` e `250ms`. Julgar Parry no servidor destrói a jogabilidade.
* **Fluxo obrigatório:**
  1. Ao iniciar o turno inimigo, o **Server** gera um `AttackPatternSeed` (`PatternId`, `StartServerTime` um pouco no futuro, lista `Hits` com `OffsetMs`, `DodgeWindowMs`, `ParryWindowMs` e `LateGraceMs`, e um `TurnNonce` único).
  2. O **Server** envia essa semente ao **Client**. Em grupo, o ritmo é igual para todos, mas cada um recebe as próprias janelas e responde só por si.
  3. O **Client** executa a animação HD-2D, flash visual, som de aviso e julga o aperto de botão localmente com **0ms de atraso**, disparando o Hitstop e som de Parry instantaneamente.
  4. O **Client** envia um relatório por hit (`TurnNonce`, `HitIndex`, `Action`, `InputServerTime`). Ele nunca envia "acertei" nem o delta.
  5. O **Server** calcula o delta (`InputServerTime` − horário do hit) e aceita só se: o `TurnNonce` é o atual, o hit ainda não foi respondido, a ação é permitida (Pacto da Lâmina bloqueia Esquiva, Armadilha exige carta setada), o input não está no futuro e o relatório chegou dentro de `NetworkGraceMs`. Hit sem resposta válida = dano normal. O resultado (`DefenseResult`) sai das janelas: Esquiva dentro da janela do Parry vira `PerfectDodge`. Depois aplica dano, `+1 AP` por Parry sem teto por turno, Contra-Ataque e Break. As janelas vêm do preset do jogador, escolhido pelo Server conforme o modo.
* **Limite honesto:** com julgamento no Client, um cheat ainda consegue informar um horário perfeito, e o servidor não tem como provar. Por isso:
  * o servidor guarda a precisão dos Parries e **marca** contas com regularidade desumana para análise, sem banimento automático;
  * recompensas raras e ranking têm limites por tempo e não dependem só de Parry;
  * PvP usa tolerância menor (`NetworkGracePvPMs`), e conta marcada não pontua no ranking.

### 5. Contador Global de Existentes em Lote (*Batched Updates*)
* **Proibido:** chamar `DataStore:UpdateAsync()` a cada rolagem de gacha ou captura individual.
* **Obrigatório:** o plugin `GlobalCounter` escuta `CardCreated` e `CardDestroyed` e acumula deltas em memória. A cada **60 segundos**, com variação aleatória entre servidores, e no `game:BindToClose`, grava em lote.
* **Uma chave por tipo de carta**, nunca uma chave única para tudo, e só as que mudaram. O limite de escrita por chave vale para todos os servidores somados.
* O delta só sai da memória depois que a gravação deu certo. O número é indicador, não saldo: pequena diferença após queda de servidor é aceitável.

### 6. Trocas Atômicas e Anti-Dupe
* Toda troca ocorre exclusivamente no servidor após dupla confirmação de ambos os jogadores.
* Usa **Session Locking** (via ProfileStore), verifica propriedade real de cada `UUID` e registra um log estruturado (`TradeAuditLog`) com timestamp, `UserId`s e lista de `UUID`s.
* **Trocar na memória não basta:** são dois perfis salvos em momentos diferentes. A troca usa um diário (`TradeJournal`, uma chave por `TradeId`):
  1. **Preparar:** cada perfil trava seus itens (`LockedByTradeId`) e anota `PendingTrades[TradeId]`. Esperar a confirmação de que **os dois** foram salvos.
  2. **Decidir:** um único `UpdateAsync` no diário grava `Committed` com a cópia completa dos itens, só se a chave estiver vazia. Este é o momento em que a troca passa a valer.
  3. **Aplicar:** cada perfil remove o que deu, recebe o que ganhou e apaga a pendência **no mesmo salvamento**.
  4. **Recuperar:** ao carregar um perfil com pendência, consultar o diário. `Committed` = aplicar. Vazio = gravar `Aborted` pelo mesmo `UpdateAsync` e destravar. Falha de leitura = manter travado e tentar de novo.
  5. O diário só é apagado depois que os dois lados confirmaram a aplicação salva.
* Item travado não pode ser usado, fundido, depositado nem oferecido em outra troca.
* Slots no modo `"Abismo"` são **bloqueados de receber itens por Trade**.

### 7. Dados de Personagens / Animes 100% Orientados a Configuração
* Todo conteúdo de carta (nome, arquétipo, raridade, custo de deck, elemento, classe, IDs de spritesheets e Árvore de Focus) vive em `src/shared/Configs/Cards/`.
* Código de combate, UI e captura lê apenas IDs e propriedades genéricas. Isso permite adicionar dezenas de personagens ou ajustar nomes/visuais por moderação sem mexer na lógica.

### 8. Padrão de Código Luau
* `--!strict` obrigatório em todo módulo `.luau`.
* Formatação automática pelo `stylua.toml` e aprovação limpa no `selene.toml`.
* Toda conexão de evento (`RBXScriptConnection`) e instância temporária no Client/Server deve ser limpa via `Trove` para evitar vazamentos de memória.

### 9. Desconexão em batalha
* **Desconexão em batalha:** ao começar, gravar `ActiveBattle.Status = "InProgress"`. No `PlayerRemoving` durante a luta, mudar para `"PlayerLeft"`. Ao terminar, limpar. Ao carregar: `PlayerLeft` aplica a regra 11.3 do GDD; `InProgress` significa que o servidor caiu e não pune. No `BindToClose`, limpar antes de liberar o perfil.

### 10. Item aleatório pago
* **Item aleatório pago:** tudo passa por um `ComplianceService` único (Core), que consulta `PolicyService` e, em erro, responde "restrito". As chances mostradas na tela saem da mesma tabela usada no sorteio.

### 11. Lógica pura
* **Lógica pura** (dano, deck, Focus, sorteio) fica em `src/shared/Logic/`, sem APIs do Roblox e com semente de aleatoriedade recebida por parâmetro, para ser testada fora do Studio.

### 12. Texto de jogador
* **Texto digitado por jogador** e mostrado a outros passa pelo filtro do `TextService`.

### 13. Quem manda
* **Quem manda:** `docs/jogo/`, arquitetura, CI e scripts só mudam com aprovação do dono do projeto. A IA propõe em `docs/decisoes/`.

### 14. Duelo de Honra
* **Duelo de Honra:** o resultado é gravado uma vez no diário (`DuelId`, vencedor, itens, `EndsAt`), como no Trade. Cada perfil lê esse registro e aplica só a sua parte. Bloqueio e clone valem enquanto `EndsAt` não passou, pelo relógio do servidor, e a revanche encerra os dois no mesmo registro. Clones ficam em `DuelClones`, **fora** do inventário, para nenhum sistema tratá-los como carta comum.

### 15. Mapa e ambientes
* O Rojo cuida só do código. O mapa vive no arquivo do place, e o código acha as peças por tag (`CollectionService`), nunca por caminho.
* Duas experiências: teste e produção, com DataStores de nome versionado e separado.
* Arquivo com até cerca de 300 linhas e uma responsabilidade.

---

## Zonas de liberdade

Para evitar engenharia engessada demais, as IAs têm **liberdade explícita** para escolher e iterar nas áreas abaixo durante o desenvolvimento:

1. **Framework de UI (`src/client/UI/`):** Podem escolher entre Luau nativo modular (com componentes limpos), **Fusion** ou **Vide** — priorizando legibilidade para manutenção entre os dois agentes e ótima performance em Mobile.
2. **Arquitetura Interna do Combate & AI dos Inimigos:** Como organizar os sub-estados da `CombatStateMachine`, estrutura interna de comportamentos de Bosses/Mobs (Behavior Trees, tabelas de padrões ou State Machines simples).
3. **Sistema de Sprites HD-2D & Câmera:** Como estruturar o pooling de `BillboardGui`, interpolação de câmera cinematográfica (springs, tweens, `RunService.RenderStepped`) e pipeline de *Juice* (Hitstop, Shake, Cut-ins).
4. **Fórmulas Matemáticas de Balanceamento:** Curvas exatas de XP, dano elemental, peso da `% de SyncRate`, fórmulas de conversão de Wipe em Ecos, taxas de captura no Break e pesos de raridade — desde que todas as constantes fiquem isoladas em `src/shared/Configs/BalanceConfig.luau`.
5. **Biblioteca de Persistência:** Podem usar `ProfileStore` (recomendado) ou wrapper próprio de Session Locking, justificando a decisão.
6. **Estrutura de Testes:** Como organizar scripts de validação de lógica pura (ex: simulador de combate sem gráficos para testar balanceamento e validações de deck).

### Regra de Registro de Liberdade (decisões)
Sempre que uma IA tomar uma decisão relevante numa Zona de Liberdade (ex: *"Escolhemos Luau nativo + Spring helper para UI em vez de Roact"*), devem criar um arquivo curto em **`docs/decisoes/XXXX-titulo.md`** explicando o contexto, a escolha e as consequências. Assim ambos os agentes mantêm memória consistente ao longo de meses.

---

## Mapa de pastas

```text
src/
├── shared/
│   ├── Types/          # Contratos de tipos (--!strict) compartilhados Server <-> Client
│   ├── Events/         # Nomes de RemoteEvents e EventBus interno
│   ├── Configs/        # Cartas, Armas, Relíquias, Pactos, Ecos, Balanceamento
│   └── Logic/          # Funções puras (Cálculo de Sinergia, Validador de Deck, Fórmulas)
├── server/
│   ├── init.server.luau
│   ├── Core/           # DataService, EventBus, CombatService, PlayerBuildService, NetworkRouter, ModifierRegistry, ComplianceService
│   ├── Plugins/        # Módulos independentes (1 pasta por camada/feature)
│   └── Vendor/         # Bibliotecas server-side externas (ex: ProfileStore)
└── client/
    ├── init.client.luau
    ├── Controllers/    # CameraController, SpriteAnimator, CombatClient, InputController, AudioJuice
    └── UI/             # TitleDiorama, Customizer, CombatHUD, DeckBuilder, FocusTreeUI, ProfileUI
```
