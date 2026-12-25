# Roadmap: Lançamento e Updates

> Faça **uma Issue por vez**, na ordem deste arquivo. O número da Issue é só o nome dela, não a ordem.
> O motivo da ordem está no mapa de `docs/tecnico/planta-geral.md`.

## Índice

### Parte 1 — Lançamento (28 Issues)
| Seção | Ordem | Só avança quando |
| :--- | :--- | :--- |
| **1.1 Ligar o projeto** | #00 → #01 | O projeto abre no Studio e o CI fica verde |
| **1.2 Provar a luta** | #43 → #04 → #06 → #07 → #08 → Portão → #45 | 5 a 10 pessoas querem repetir sozinhas, e 3 grupos de amigos pedem mais uma |
| **1.3 Fechar o ciclo** | #02 → #44 → #10 → #47 → #03 → #25 → #09 → #11 | Lutar, capturar, melhorar, sair e voltar sem perder nada |
| **1.4 Mundo, RPG e grupo** | #34 → #28 → #35 → #33 → #05 → #46 | Uma pessoa nova joga 1 hora sem ajuda e consegue chamar um amigo |
| **1.5 Prova de qualidade** | #42 → #20 → #37 | Eu (CLAUDE) e o CODEX aprovamos todos os itens da ficha, com prova |
| **1.6 Gráfico e áudio** | #38 → #39 | Cada linha da REGUA.md fecha com nota 9+, dada pela outra IA com prova |
| **1.7 Lançar** | #40 | Teste fechado estável, com métricas ligadas |

### Parte 2 — Updates (21 Issues)
| Seção | Ordem | Objetivo |
| :--- | :--- | :--- |
| **2.1 Build e coleção** | #26 → #17 → #18 → #14 | Dar mais jeitos de jogar e de mostrar as cartas |
| **2.2 Risco** | #12 → #13 → #48 → #27 | Primeiro grande update: Pactos, Ecos, Abismo, wipe e facções |
| **2.3 Criar e trocar** | #15 → #19 → #29 | Economia entre jogadores |
| **2.4 Desafio em grupo** | #21 → #16 → #22 → #24 | Conteúdo difícil para jogar com amigos |
| **2.5 PvP** | #23 → #36 → #41 → #30 | Rivalidade, invasões e duelos |
| **2.6 Economia mundial** | #31 → #32 | Só com muitos jogadores ativos |

**Todo update** termina com a ficha da #37 no que é novo e uma rodada de gráfico e áudio.

**Regra:** nada da Parte 2 começa antes do lançamento. Depois dele, a ordem pode mudar conforme o que os jogadores mais usam e pedem.

---

# PARTE 1 — LANÇAMENTO

## Situação da Parte 1 (25/12/2026, 14h, CLAUDE)

Como ler: **Código** = pronto e dentro do Studio. **Prova automática** = teste que rodou e passou, com o nome dele. **Visto** = olhado no Studio, em imagem ou vídeo. "Simulado" = testado do jeito mais parecido possível, porque o teste de verdade precisa de gente ou do jogo publicado. A nota da REGUA e o "aprovado" são da outra IA, que ainda não apareceu.

| Issue | Código | Prova automática | Visto no Studio | Falta |
| :--- | :--- | :--- | :--- | :--- |
| #00 Ligar o kit | sim, trocado: o jogo mora no Studio e a cópia no git | `confere.sh` e `bancada_toda.sh` fazem o papel do CI | — | nada |
| #01 Base e chaves | sim | `Core_spec`, `Fundacao_spec`, `lixo` | abre sem erro vermelho | nada |
| #43 Parry | sim | `Combat_spec`, `liga`, `vigia` | aula e lutas, 24/12 | gente de verdade (simulado com robôs) |
| #04 Visual HD-2D | sim | `lixo`, fotos `A_foto` | 24/12, de dia, de noite e na chuva | celular de verdade (simulado: iPhone 7 do Studio) |
| #06 Turno do jogador | sim | `Combat_spec`, `Luta_spec`, `a_regras` | 24/12 | nada |
| #07 Turno do inimigo | sim | `a_regras`, `Luta_spec` | 24/12 | nada |
| #08 Break, Domínio, Overdrive | sim | `a_regras`, `regras_vivas` 9 de 9 | 24/12 (Domínio do Fogo no Chefe 1) | nada |
| Portão de Diversão | — | simuladores: ver `CONVERSA.md` e `LANCAMENTO` | — | gente de verdade (simulado com robôs) |
| #45 Luta em grupo | sim | `b1_grupo`, `c_grupo` | janelas de verdade no Studio, 24/12: `primeiro_turno`, `convite_luta`, `saida_real`, `revanche_grupo`, `grupo_novo` (entrar no meio, Domínio, líder sai na defesa, assistir) | 3 grupos de amigos (simulado) |
| #02 Save | sim | `Dados_spec`, `c_dados`, `c_aventuras` | no Studio o save é de mentira | DataStore de verdade, só depois de publicar |
| #44 Fogueira | sim | `c_dados`, `Mundo_spec` | 24/12 | nada |
| #10 Criaturas e captura | sim | `Mundo_spec`, `B2_criaturas` | 24/12 | nada |
| #47 Álbum e Elites | sim | `b1_telas`, `elites` (simulador) | 23/12 | nada |
| #03 Deck | sim | `Deck_spec` | 23/12 | nada |
| #25 Elementos e classes | sim | `Regras_spec` (todos os pares) | — | nada |
| #09 Focus e Sync | sim | `Deck_spec`, `estrategias dominio` | 23/12 | nada |
| #11 Treinador e talentos | sim | `Regras_spec`, `estrategias talentos` | 23/12 | nada |
| #34 Contratos | sim | `Historia_spec`, `b1_contrato` | contrato da lagoa inteiro, 24/12 | nada |
| #28 Amizade | sim | `b1_amizade` | uma cena, 24/12 | ver as outras 8 cenas |
| #35 d20, Passado, Narrador | sim | `Historia_spec`, `b1_contrato` | dado e passado, 24/12 | nada |
| #33 Mundo vivo e cenas | sim | `B2_mundo`, `B2_mapa` | dia, noite, chuva e 6 cenas de Chefe | nada |
| #05 Abertura, título, aula | sim | `D_inteiro`, `D_telas` | primeira vez inteira, 24 e 25/12, com clique de verdade | título (segunda vez) no jogo juntado |
| #46 Formar grupo | sim | `Party_spec`, `c_grupo`, `a_social` | janelas de verdade no Studio, 24/12 | convite de amigo do Roblox, só publicado |
| #42 Memória do Dia | sim | `Regras_spec`, `diario` (simulador) | 23/12 | placar entre servidores, só publicado |
| #20 Loja | sim, desligada por chave | `loja_falsa`, `a_regras` (1 milhão de sorteios) | 23/12, com produto falso | IDs de verdade (gastar está fora do que posso) |
| #37 Prova de qualidade | ficha com números de robô | `robos_diversao`, `variedade_boss1`, `soak`, cenário `volta` | 1 h de robô em 23 e 24/12; duas voltas inteiras com os 3 robôs (504 lutas, 0 erros), 3ª em 25/12 | nota da outra IA |
| #38 Gráfico | sim | fotos lado a lado; clarões medidos em vídeo | duas rodadas de críticos em 25/12 (`critica-25-12`, `critica-25-12-segunda`), ver `DESIGN-14-DIAS.md` | nota da outra IA |
| #39 Áudio | sim, tudo feito por código ou do catálogo oficial | `musica` (7.367 checagens), `ferramentas/ouvido` | gravado do jogo: cada aviso passa por cima da música | ouvido humano |
| #40 Teste fechado | métricas, códigos, guia `OPERACAO.md` | `c_chaves`, `c_dados` | — | publicar (está fora do que posso) |

## 1.1 Ligar o projeto

**Só avança quando:** O projeto abre no Studio e o CI fica verde.

### Issue #00 — Ligar o Kit no Seu PC
* **Objetivo:** `rokit install`, `wally install`, `stylua src tests`, `rojo build` e CI verde no GitHub. Escolher e configurar a checagem de tipos (`luau-lsp`) e o executor de testes (Lune, `rokit add lune-org/lune`) no CI. Conferir que `lune run tests/rodar` passa: os testes do Parry já estão escritos.
* **Critério de Aceite:** um clone limpo abre no Studio seguindo só o README, e um PR com erro de tipo proposital é reprovado.

### Issue #01 — EventBus Interno, NetworkRouter e Loader de Serviços/Plugins
* **Objetivo:** Implementar o carregador de `Core/` e `Plugins/` no Server (`src/server/init.server.luau`), o carregador de Controllers no Client, o `EventBus` tipado (usando `Signal`) e um `NetworkRouter` central com rate-limit básico por jogador.
* **Critério de Aceite:** Server e Client inicializam sem erros no Studio; plugins de exemplo conseguem emitir e escutar eventos sem acoplamento direto.
* **Também precisa:** chaves de desligar por mecânica (`docs/tecnico/metricas-e-operacao.md`).

---

## 1.2 Provar a luta

**Só avança quando:** 5 a 10 pessoas querem repetir sozinhas, e 3 grupos de amigos pedem mais uma.

### Issue #43 — Protótipo do Parry
* **Objetivo:** a menor coisa que prova o jogo. Uma cena, dois blocos coloridos, 3 ritmos de golpe (normal, atrasado e com finta), Parry, Esquiva, som, flash e Hitstop. Roda só no aparelho do jogador, sem servidor, save ou arte.
* **Critério de Aceite:** 5 pessoas jogam 3 minutos no celular. Anotar acertos por ritmo e quantas querem repetir. Ajustar as janelas em `BalanceConfig` com esses números.
* **Planta pronta:** `docs/tecnico/planta-primeira-luta.md`.

### Issue #04 — Motor Visual HD-2D (`SpriteAnimator` + Iluminação Base + Avatar Pixel Art)
* **Objetivo:** Criar controlador que oculta o avatar 3D padrão do jogador, monta o `BillboardGui` com `ResampleMode.Pixelated` em camadas (para futura customização), anima spritesheets via `ImageRectOffset`, espelha por direção da câmera e aplica perfil de iluminação HD-2D (`DepthOfField`, `Bloom`, `Atmosphere`).
* **Critério de Aceite:** Jogador anda num mapa de teste 3D como sprite pixel art nítido e animado, rodando liso em PC e emulador Mobile do Studio.
* **Também precisa:** medir as metas do `docs/tecnico/qualidade-de-produto.md` em **um** celular simples de referência.

### Issue #06 — Motor de Combate Core (`CombatService` — Turno do Jogador + AP + Mira + QTE)
* **Objetivo:** Implementar a `CombatStateMachine` server-authoritative para 1 jogador contra 1 inimigo: pool de AP (`0–9`), Mira Livre da Arma do Treinador (`1 AP` para aplicar status/acertar fraqueza), Ataque Básico gerador de AP, Skills de Carta com QTE, Troca Tática (*Tag-In*) e uma reação elemental de exemplo.
* **Critério de Aceite:** Ciclo completo de turno do jogador rodando em arena HD-2D com números de dano e consumo correto de AP.
* **Também precisa:** `ModifierRegistry` no Core e registro de batalha em andamento.
* **Também precisa:** Frasco da Fogueira (`docs/jogo/2-combate.md`).
* **Também precisa:** a luta guarda uma **lista de participantes** (`ParticipantState`), mesmo com 1 jogador. Co-op e PvP usam a mesma base, e mudar depois sairia caro.
* **No protótipo:** 3 cartas fixas e Frasco com 2 cargas, sem fogueira nem save.

### Issue #07 — Turno Inimigo Estilo *Expedition 33* (Parry Client-Side + Validação Server + Armadilhas)
* **Objetivo:** Implementar o contrato `AttackPatternSeed` (Server envia timing/nonce; Client julga Esquiva, Parry Perfeito e Ativação de Carta Armadilha com 0ms de lag; Server valida). Acertar Parry em todos os hits do combo dispara **Contra-Ataque Sincronizado**.
* **Critério de Aceite:** Parry responde instantaneamente no PC e Mobile, gera `+1 AP`, dispara Contra-Ataque no full-parry e o Server recusa relatório repetido, atrasado, do futuro, de outro turno ou com ação proibida. Precisão desumana é registrada para análise.
* **Também precisa:** regras de Parry do `docs/jogo/2-combate.md` (Esquiva Perfeita, fintas, 1 tentativa por golpe, golpe especial). Boss de teste com 3 combos de ritmos diferentes, incluindo um golpe atrasado.

### Issue #08 — Quebra de Postura (*Break*), Domínios, Overdrive e *Juice* (Dopamina)
* **Objetivo:** Adicionar barra de Postura com *Break* (atordoamento + dano bônus), barra de **Overdrive**, e camada completa de *Juice*: Hitstop (50–80ms), Camera Shake/Zoom, Medidor de Estilo (`D → SS`), números pop-up e Cut-in diagonal em pixel art.
* **Critério de Aceite:** Combate contra 1 Boss de teste completo, responsivo e com todos os efeitos ligados. Se é divertido, quem diz é o Portão.
* **Também precisa:** Postura por inimigo. Em teste, mob comum quebra antes de morrer em pelo menos 95% das lutas de quem tenta capturar.
* **Também precisa:** opções de tremor e flash reduzidos.

### Portão de Diversão (depois da #08)
* **Objetivo:** 1 arena, 3 cartas, 1 Boss e arte provisória, testados por pessoas de fora.
* **Critério de Aceite:** anotar quantos repetem a luta sem pedir, onde erram o Parry e o desempenho em celular real. Se a luta não divertir, ajustar aqui, não na próxima Issue.

### Issue #45 — Luta em Grupo (1 a 4) (código pronto; testado por mim com 2 a 4 jogadores reais no Studio: convite, luta junto, queda e levantar, parado, Boss 1 em 2 níveis; saída real de jogador no meio da luta também testada com Kick; faltam só a saída durante a defesa e a saída do líder)
* **Objetivo:** a mesma luta do Portão com 2, 3 e 4 pessoas, sem save nem convite: todos no mesmo servidor de teste. Turno ao mesmo tempo, defesa individual, Contra-Ataque em Grupo, Levantar, Último Fôlego e vida proporcional (`docs/jogo/9-coop.md`).
* **Critério de Aceite:** ninguém espera mais de 20 s para agir. Um cai, um sai e um fica parado, e a luta segue justa. **Portão em Grupo:** 3 grupos de amigos jogam e pedem mais uma.
* **Planta pronta:** `docs/tecnico/planta-coop.md`.

---

## 1.3 Fechar o ciclo

**Só avança quando:** Lutar, capturar, melhorar, sair e voltar sem perder nada.

### Issue #02 — `DataService` com Separação `AccountData` vs. `SlotData` + Session Locking
* **Objetivo:** Integrar persistência com Session Locking (ex: `ProfileStore`), schema versionado seguindo `PlayerDataTypes.luau`, criação automática de primeiro slot, fábrica de `CardInstance` com `UUID` único e mock local para testes offline no Studio.
* **Critério de Aceite:** Jogador entra, recebe conta + slot padrão com 1 carta inicial contendo `UUID` e `SyncRate`, sai e volta mantendo tudo íntegro.
* **Também precisa:** migração testada, armas e relíquias com `UUID`, limite de inventário, `ActiveBattle` e `PendingTrades` presentes desde a primeira versão.
* **Também precisa:** ferramenta que apaga os dados de um `UserId`, inclusive onde ele aparece no perfil dos outros, e restaurar um perfil de teste.

### Issue #44 — Fogueira
* **Objetivo:** ponto de descanso: guarda materiais, recarrega o Frasco, abre deck e Focus e cozinha, com óleo de elemento e o Banquete do Caçador (`docs/jogo/4-mundo.md` e `docs/jogo/7-economia.md`).
* **Critério de Aceite:** usar durante luta é recusado. Sair do jogo na fogueira e voltar mantém tudo.

### Issue #10 — Plugin `WorldSpawns` + Captura no *Break* (Estilo *Palworld* / *Pokémon*)
* **Objetivo:** Spawner de criaturas selvagens HD-2D no mapa (com patrulha leve e variação Dia/Noite), entrada fluida em batalha ao abordar/atacar e ação de **Carta de Selo** com taxa de captura multiplicada quando o alvo está em *Break* + tela de revelação dramática do `SyncRate`. Inclui Shiny.
* **Critério de Aceite:** Jogador encontra mob no mapa, entra em luta, quebra a postura, captura com selo e recebe a carta com `UUID` no inventário.
* **Também precisa:** chance exibida igual à do sorteio, primeira captura garantida e inimigo reservado para quem começou a luta.

### Issue #47 — Álbum e Elites
* **Objetivo:** Álbum (Codex simples, com fraquezas descobertas, metas e Rastro) e os 6 modificadores de Elite (`docs/jogo/2-combate.md`).
* **Critério de Aceite:** Elite nova exige só dados. O jogador percebe qual é o modificador antes de atacar, pela aura e pelo nome.

### Issue #03 — Sistema de Deck de 6 Cartas, Custo de Capacidade e Sinergias (Lógica Pura)
* **Objetivo:** Criar em `src/shared/Logic/DeckValidator.luau` + `PlayerBuildService` a validação server-side do Deck de 6 cartas: limite de Custo por nível do Treinador, cálculo de Sinergias (Elementos e Classes) e bônus de atributos da build do jogador.
* **Critério de Aceite:** Impossível equipar deck acima do Custo permitido; bônus de sinergia calculados deterministicamente no Server e exibidos no Client.

### Issue #25 — Elementos e Novas Classes
* **Critério de Aceite:** tabela de vantagens só em `BalanceConfig`, com teste de todos os pares. Duelista e Ceifador jogáveis.
* **No lançamento:** só os elementos e classes do `docs/jogo/8-lancamento.md`.

### Issue #09 — Plugin `FocusTree`: `SyncRate` (%) e Desbloqueio Ramificado de Poderes
* **Objetivo:** Implementar o serviço e UI da Árvore de Focus por carta: geração server-side do `SyncRate` (`50%–100%`), desbloqueio de nós por faixa (`Base`, `70%+`, `85%+`, `95–100%`) e integração das passivas/skills desbloqueadas no `CombatService` sem acoplamento rígido.
* **Critério de Aceite:** Duas cópias da mesma carta com `77%` e `98%` exibem e executam habilidades/passivas distintas em combate.
* **Também precisa:** limite de Pontos de Focus, fusão de cópias (`+1` de Sync cada), Ápice por A **ou** B, grupos exclusivos e Overdrive básico para cartas sem Ápice.

### Issue #11 — Treinador: Level, Armas, Relíquias e Utilidades de Campo das Cartas
* **Objetivo:** Progressão de nível do Treinador (aumentando Custo de Deck, vida e ataque), troca de Armas/Relíquias com efeitos reais no combate e passivas de exploração das cartas equipadas (velocidade, radar, bônus de coleta).
* **Critério de Aceite:** Trocar arma e relíquias altera comportamento do *Free Aim* e sinergiza com as cartas do deck.
* **Também precisa:** comerciante da vila, com entradas e saídas de Gold do `docs/jogo/7-economia.md`.
* **Também precisa:** os 20 Talentos do `docs/jogo/3-cartas.md`, registrados no `ModifierRegistry`. As 3 opções ficam salvas: sair e voltar não muda o sorteio.

---

## 1.4 Mundo, RPG e grupo

**Só avança quando:** Uma pessoa nova joga 1 hora sem ajuda e consegue chamar um amigo.

### Issue #34 — Contratos
* **Critério de Aceite:** 3 contratos completos, cada um com pelo menos 2 finais e 1 consequência tardia. Escolhas salvas no slot. Criar um contrato novo exige só dados e textos.
* **Também precisa:** o primeiro contrato começa antes dos 25 minutos de jogo.

### Issue #28 — Amizade com NPCs
* **Critério de Aceite:** 3 NPCs com 3 níveis cada. Sempre existe outro caminho de força igual.

### Issue #35 — d20, Passado e Narrador
* **Critério de Aceite:** rolagem feita no servidor. Nenhuma falha impede concluir o contrato. O bônus vem dos Talentos do atributo.

### Issue #33 — Mundo Vivo, Lore e Cutscenes
* **Também precisa:** ambientação do `docs/jogo/4-mundo.md` numa única região pequena e densa.
* **Critério de Aceite:** NPCs seguem rotina de dia e noite, NPCs distantes não custam desempenho, a abertura pode ser pulada e tudo roda bem em celular real.

### Issue #05 — Tela de Login Diorama + Menu (`PLAY → CUSTOM → CRÉDITOS`) + Tutorial Pulável
* **Objetivo:** Criar o diorama 3D da fogueira (com câmera controlada), tela Splash com pré-carregamento em background, transições suaves de câmera para `PLAY` (seleção de slot/modo), `CUSTOM` (troca de camadas/cores do sprite do Treinador ao vivo) e `CRÉDITOS`, além do modal de Tutorial Pulável sem punição.
* **Critério de Aceite:** na primeira vez, a luta começa em até 30 segundos, sem menu antes. Da segunda em diante, fluxo completo do menu. Pular o tutorial entrega o mesmo kit inicial.
* **Também precisa:** opções de conforto e textos em português e inglês (`docs/tecnico/qualidade-de-produto.md`).

### Issue #46 — Formar Grupo (código pronto; testado por mim: convite e aceite com 2 a 4 jogadores; corrigido o bug do jogador parado que ganhava prêmio)
* **Objetivo:** chamar, convidar, pedir para entrar, painel do grupo, avisos rápidos, prêmio individual com Laço, voto nos contratos, fogueira em grupo e prêmio por amigo novo (`docs/jogo/9-coop.md`).
* **Critério de Aceite:** cada prêmio sai uma vez para cada pessoa, mesmo se alguém cair no fim. Nível 3 e nível 20 vencem o Boss 1 juntos sem um ser inútil. Quem não agiu não recebe.
* **Planta pronta:** `docs/tecnico/planta-coop.md`.

---

## 1.5 Prova de qualidade

**Só avança quando:** as duas IAs aprovam todos os itens da ficha, cada um com prova (print, número ou teste).

### Issue #42 — Memória do Dia
* **Objetivo:** reaproveitar os Bosses com ritmo e regra do dia, iguais para todos, e placar diário por tamanho de grupo (`docs/jogo/4-mundo.md`).
* **Critério de Aceite:** todos os servidores mostram o mesmo desafio, a virada do dia usa o relógio do servidor e o prêmio sai uma vez só.

### Issue #20 — Loja e Passes (código pronto e desligado pela chave Shop=false; fica desligada até existir ID de verdade, e criar passe/gastar está fora do que posso fazer; teste com produto falso ainda por fazer)
* **Objetivo:** loja do `docs/jogo/7-economia.md`: Saque 2x, Ganhos 2x, Mochila+, VIP, cosméticos e servidor privado. Inclui o `ComplianceService`.
* **Critério de Aceite:** `ProcessReceipt` nunca entrega duas vezes. Conta restrita não vê o Saque 2x, inclusive quando a consulta falha. As chances na tela são as mesmas do sorteio, com e sem 2x. Nenhum passe muda PvP, Abismo, SyncRate ou Deck de Saque. Em 1 milhão de sorteios simulados, o 2x dobra a chance e marca `PaidOrigin` só no excedente.
* **Antes de ligar:** conferir a política atual do Roblox (tarefa minha, por pesquisa); a loja só liga quando existirem IDs de verdade.

### Issue #37 — Prova de Qualidade
* **Objetivo:** os robôs e os testes de grupo jogam, e a outra IA preenche a ficha com prova. Quem fez o item não dá a própria nota.

| Item | Aprovado quando |
| :--- | :--- |
| Diversão | A maioria quer jogar de novo sem alguém pedir |
| Mecânicas | Jogadores explicam Parry, Focus e captura com as próprias palavras |
| Variedade | Pelo menos 3 builds diferentes vencem o mesmo Boss |
| Conteúdo | Uma pessoa nova joga 3 horas sem repetir por falta do que fazer |
| Ambientação | Alguém para só para olhar, ou comenta do mundo sem ser perguntado |
| Estabilidade | Nenhuma perda de progresso, e roda bem em celular simples |
| PvP | Só na seção 2.5: o lado mais habilidoso vence, e quem perde aceita revanche |

* **Ambientação** aqui mede se o mundo parece vivo, mesmo com arte provisória. A beleza é aprovada na #38.
* **Reprovou:** volta para a Issue do problema. Não segue para o gráfico.

---

## 1.6 Gráfico e áudio

**Só avança quando:** a REGUA.md fecha com nota 9+ em todas as linhas, dada pela outra IA com prova.

Mecânica congelada: nesta fase só entra arte, som e correção de erro.

### Issue #38 — Gráfico
* **Primeiro, uma amostra:** 1 minuto de jogo com qualidade final (1 personagem, 1 Boss, 1 cenário). A outra IA aprova o estilo, com prova, antes de produzir o resto.
* **Ordem:** 1) sprites e animações de luta · 2) efeitos de Parry, Break e Overdrive · 3) iluminação e clima · 4) cenário da primeira região · 5) interface · 6) menu da fogueira · 7) cutscenes · 8) ícone e thumbnail.
* **Como aprovar:** cada item tem imagem ou vídeo de antes e depois. A outra IA responde `aprovado` ou diz **o que incomoda**, com prova.
* **Limite:** nenhuma melhoria pode derrubar o desempenho no celular simples usado na #37.

### Issue #39 — Áudio
* **Ordem:** 1) sons de luta, com o Parry primeiro · 2) ambiente · 3) música de exploração, luta e Boss · 4) música que cresce com o Rank de Estilo · 5) sons de interface · 6) vozes.
* **Vozes:** começar com gritos curtos e falas-chave. Voz completa fica para depois.
* **Direitos:** só material próprio ou com licença registrada. Nunca imitar a voz de pessoa real sem autorização.
* **Teste:** dá para acertar o Parry só pelo som, e também com o som desligado.

---

## 1.7 Lançar

**Só avança quando:** Teste fechado estável, com métricas ligadas.

### Issue #40 — Teste Fechado e Publicação
* **Objetivo:** métricas de retorno no dia seguinte, tempo de sessão e onde as pessoas desistem. Corrigir o que aparecer e publicar. Inclui códigos de brinde e vagas de servidor guardadas para amigos.
* **Critério de Aceite:** 7 dias de teste sem perda de progresso, política do Roblox conferida por mim e aprovação das duas IAs.
* **Também precisa:** funil, publicação, volta de versão e divulgação do `docs/tecnico/metricas-e-operacao.md`.

---

# PARTE 2 — UPDATES

## 2.1 Build e coleção

**Objetivo:** Dar mais jeitos de jogar e de mostrar as cartas.

### Issue #26 — Técnicas Trocáveis
* **Critério de Aceite:** técnica incompatível é recusada pelo Server, e a exclusiva nunca sai da carta.
* **Também entra aqui:** Cartas de Domínio, que mudam a arena.
* **Também entra aqui:** 2ª carta em campo contra Boss, para quem joga sozinho.

### Issue #17 — Plugin `GlobalCounter` (Contador Global em Lote) & Codex completo
* **Objetivo:** Contagem global de cópias existentes por espécie/Shiny/Abismo usando acumulador em memória com flush a cada 60s + UI ilustrada do Codex com recompensas de Ecos.
* **Critério de Aceite:** Zero throttling de DataStore mesmo simulando dezenas de obtenções simultâneas.
* **Também precisa:** dois números (existentes e já obtidas), uma chave por tipo de carta e delta preservado se a gravação falhar.

### Issue #18 — Plugin `Profile` (Perfil Completo & 3 Cartas em Destaque)
* **Objetivo:** Painel de Perfil público inspecionável por outros jogadores exibindo vitórias, Bosses, Torneios, selos do Abismo e 3 cartas fixadas com `SyncRate` e Contador Global.

### Issue #14 — Plugin `GachaAltar` (Roletagem)
* **Objetivo:** Altar de invocação com tabelas de peso no servidor e animação rápida, com opção de pular.
* **Critério de Aceite:** Roletagem 100% server-authoritative com proteção contra spam e criação correta de `UUID` + `SyncRate`.
* **Também precisa:** roleta com moeda ganha jogando para todos. A parte paga fica desligada e só liga com chances visíveis, `ComplianceService`, regra de `PaidOrigin` e decisão registrada em DECISOES.

---

## 2.2 Risco

**Objetivo:** Primeiro grande update: Pactos, Ecos, Abismo, wipe e facções.

### Issue #12 — Plugin `RiskPactsAndEchoes`: Pactos e Ecos
* **Objetivo:** Ativar Pactos na fogueira (*Lâmina*, *Escassez*, *Caçador* e *Sobrecarga*). Multiplicadores de XP, Drop, `SyncRate` mínimo e ganho de Ecos ao vencer Bosses com Pactos.
* **Critério de Aceite:** Ativar Pacto da Lâmina realmente bloqueia Esquiva no combate e multiplica recompensas ao vencer.

### Issue #13 — Modos Opcionais (`Jornada`, `Alma Fraturada`, `Abismo`), Wipe e Árvore de Legado
* **Objetivo:** Regras completas de morte por modo: carta Estilhaçada no modo Nuzlocke; 3 Vidas de Alma + Wipe convertendo progresso do slot em Ecos no modo Abismo (mantendo `AccountData` intacto); selo *"Forjado no Abismo"* e UI da **Árvore de Legado Permanente** (gastar Ecos em bônus de conta, Origens e cosméticos).
* **Critério de Aceite:** Teste de Wipe zera o slot Abismo, credita Ecos na conta e preserva 100% de VIP, Cofre Global e melhorias já compradas.
* **Também precisa:** regras de desconexão e do Cofre (`docs/jogo/5-modos.md`) testadas, inclusive queda de servidor sem punição.
* **Abismo (`docs/jogo/5-modos.md`):** Marca, Esquecimento, Provação do Retorno, Última Fogueira, Feitos e Herança. **Executar/Poupar** entra só com o PvP (#23).
* **Teste obrigatório:** o wipe aplica Ecos, Herança e encerramento do slot no mesmo salvamento. Derrubar o servidor no meio nunca dá Ecos duas vezes nem apaga sem pagar.

### Issue #48 — Facções
* **Critério de Aceite:** 2 facções rivais. Escolher uma bloqueia a outra só naquele slot, e as duas têm força igual.

### Issue #27 — Posição, Correntes e Combos de Dupla
* **Critério de Aceite:** trocar de posição nunca interfere na janela do Parry.
* **Também precisa:** Golpe Marcado, em que um aliado pode cobrir o outro.

---

## 2.3 Criar e trocar

**Objetivo:** Economia entre jogadores.

### Issue #15 — Plugin `CraftAndFusion`: Forja de Cartas/Armas, Fusão e Evolução
* **Objetivo:** Receitas de craft com materiais do mundo, sistema de Fusão de cartas e Evolução de espécies preservando/potencializando progresso na Árvore de Focus.
* **Critério de Aceite:** Materiais e cartas consumidas são removidos atomicamente no servidor antes de gerar o resultado.

### Issue #19 — Plugin `TradeHub` (Trocas Atômicas Anti-Dupe)
* **Objetivo:** Interface de troca com dupla confirmação, trava de inventário, bloqueio para slots Abismo não graduados, transferência atômica por `UUID` e log de auditoria no servidor.
* **Critério de Aceite:** Aprovado em bateria de testes adversariais (desconexão no meio da troca, tentativa de trocar mesmo `UUID` 2x, spam de pacotes).
* **Também precisa:** `TradeJournal` com recuperação. Testar derrubando o servidor em **cada** uma das etapas: nunca pode sobrar carta duplicada ou perdida.

### Issue #29 — Montarias e Travessia
* **Critério de Aceite:** funciona bem no toque e não permite sair do mapa.

---

## 2.4 Desafio em grupo

**Objetivo:** Conteúdo difícil para jogar com amigos.

### Issue #21 — Treinadores Rivais (IA com Deck), Ruínas & Templos
* **Objetivo:** Extensão da IA de combate para controlar um Deck de 6 cartas + Armadilhas, e instâncias de Ruínas/Templos com sequência de lutas + Guardião.

### Issue #16 — Plugin `SanctuaryBase` (Base Pessoal das Cartas Estilo *Palworld*)
* **Objetivo:** Área/instância pessoal onde cartas fora do deck principal realizam tarefas passivas em pixel art (forja de selos, mineração de fragmentos de Focus, treino de XP).
* **Critério de Aceite:** Produção baseada em timestamps do servidor (funciona sem exploits de relógio local).

### Issue #22 — Eventos de Eclipse/Fenda, World Boss & Raids/Trials em Grupo
* **Objetivo:** Eventos globais cronometrados no servidor (mudança visual de céu/mapa, zona de alto risco) e batalhas cooperativas contra World Boss / Raids.

### Issue #24 — Modo História (Diálogos HD-2D & Missões de Mundo)
* **Objetivo:** Módulo leve de diálogos com retratos em pixel art e cadeia de missões guiando o jogador pelas regiões, templos e arenas.

---

## 2.5 PvP

**Objetivo:** Rivalidade, invasões e duelos.

### Issue #23 — Modo PvP, Torneios/Campeonatos & Rankings Sazonais
* **Objetivo:** Combate jogador-vs-jogador usando o motor de turnos (com timers de decisão e validação simétrica) + chaveamento de Torneios alimentando estatísticas do Perfil.
* **Também precisa:** níveis igualados e Legado desligado na Fila, no Desafio e no Duelo (`docs/jogo/6-pvp.md`). Servidor privado não dá prêmio.

### Issue #36 — Entrada no PvP (Desafio, Fila, Emboscada, Invasão e Caçada)
* **Depende de:** #23.
* **Critério de Aceite:** nenhum jogador fora das condições do `docs/jogo/6-pvp.md` é puxado, inclusive durante teleporte ou reconexão.

### Issue #41 — Deck de Saque
* **Depende de:** #23.
* **Critério de Aceite:** regras do `docs/jogo/6-pvp.md`. Nenhum caminho tira carta de quem perdeu. A cópia é recusada em trade e mercado. Limites valem mesmo trocando de servidor, e nenhum passe altera a chance.

### Issue #30 — Duelo de Honra e Bounty
* **Depende de:** #19 (diário entre dois perfis) e #23 (PvP).
* **Critério de Aceite:** nenhum teste, inclusive derrubando o servidor em cada etapa, transfere carta, deixa bloqueio depois do prazo ou clone permanente. Clone é recusado em trade, fusão, mercado e Cofre. Resposta do Roblox sobre o formato registrada em `docs/decisoes/`.

---

## 2.6 Economia mundial

**Objetivo:** Só com muitos jogadores ativos.

### Issue #31 — Mercado Interno
* **Depende de:** #19.
* **Critério de Aceite:** venda usa o diário de trocas, respeita `PaidOrigin` e não duplica após queda.

### Issue #32 — Cartas Numeradas e Torneio Mundial
* **Critério de Aceite:** o número é emitido por operação atômica, e dois servidores nunca geram o mesmo. Entrada do torneio é grátis.
