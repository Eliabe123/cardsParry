# Arte, UX e Áudio

Este documento guia tanto a estética **HD-2D** quanto as referências práticas de game design, experiência Mobile/PC e engenharia Roblox para as IAs e a produção de assets.

---

## 1. Bíblia Visual HD-2D no Roblox

### 1.1 O que define o estilo HD-2D
* **Mundo 3D Estilizado + Personagens 2D Pixel Art:** Terrenos, árvores, ruínas, água, fogueiras e estruturas usam geometria 3D limpa (low-poly / blocos estilizados com texturas leves), enquanto Treinadores, criaturas, chefes e efeitos de impacto usam **Pixel Art 2D nítida**.
* **Iluminação Moderna do Roblox como Diferencial:**
  * `Lighting.LightingStyle = Realistic` com `PrioritizeLightingQuality` ligado (substituem o antigo `Technology = Future`). Configurar no Studio, no arquivo do place, e não por script. A opção "efeitos reduzidos" desliga `DepthOfField`, partículas e luzes extras.
  * `Atmosphere` + `BloomEffect` suave (destacando magias, auras de Shinies, brilho de Parry e fogueiras).
  * `DepthOfFieldEffect` sutil (desfoque suave no fundo distante e no primeiro plano durante diálogos e combates — assinatura clássica de *Octopath Traveler*).
  * `ColorCorrectionEffect` dinâmico para **Cartas de Domínio** e eventos de **Eclipse/Fenda** (mudando a paleta da arena em tempo real).

### 1.2 Especificações Técnicas de Pixel Art no Roblox
* **Regra Obrigatória de Nitidez:** Todo `ImageLabel` dentro de `BillboardGui` ou UI de sprite DEVE usar `ResampleMode = Enum.ResampleMode.Pixelated` para evitar que o Roblox borre os pixels.
* **Renderização no Mundo 3D:**
  * O avatar 3D padrão do Roblox do jogador fica oculto (ou convertido apenas em colisor invisível) e substituído por um `BillboardGui` ancorado no `HumanoidRootPart` (com `AlwaysOnTop = false` e sombra projetada no chão via decalque/part circular suave).
  * **Animação via Spritesheet:** Um controlador central (`SpriteAnimator.luau`) alterna `ImageRectOffset` e `ImageRectSize` em FPS controlado (8 a 12 FPS para idle/walk, 12 a 16 FPS para ataques/parry).
  * **Espelhamento Direcional:** Inverte o sprite conforme direção esquerda/direita relativa à câmera.
* **Resoluções Recomendadas (Canvas Base):**
  * Treinador & Cartas Comuns: `48x48 px` ou `64x64 px` por frame.
  * Cartas Evoluídas / Mini-Bosses: `80x80 px` ou `96x96 px`.
  * Bosses / World Bosses: `128x128 px` ou `160x160 px` (passando sensação épica de escala).
  * **Treinador Customizável (`CUSTOM`):** Múltiplos `ImageLabel` empilhados no mesmo `BillboardGui` com `ZIndex` ordenado (`BaseCorpo → Roupa → Cabelo → Capa/Acessório → Arma → Aura`).
* **Estados Mínimos de Animação por Entidade (MVP):**
  1. `Idle` (4 frames)
  2. `Walk` (4–6 frames)
  3. `Attack` (4–6 frames)
  4. `Parry / Guard` (2–3 frames)
  5. `Hurt / Break` (2 frames)
  6. `Overdrive / Cut-in` (1 retrato estilizado de alta nitidez)

---

## 2. UX & Design Cross-Platform (PC + Mobile + Console)

No Roblox, mais de metade da base ativa joga em smartphones. A interface deve nascer **Mobile-First sem parecer feia no PC**:

### 2.1 Ergonomia de Combate
* **Zona dos Polegares (Mobile):** Botões de **Parry** e **Esquiva** ficam grandes, separados e confortáveis no canto inferior direito durante o turno inimigo; o botão de **Ativar Armadilha** pulsa centralizado/lateral apenas quando uma armadilha estiver setada e ativável.
* **Atalhos PC (Teclado + Mouse):**
  * `E` ou `Botão Direito`: Parry
  * `Space` ou `Shift`: Esquiva
  * `Q`: Ativar Armadilha / Reação
  * `F`: Entrar/Sair da Mira Livre (*Free Aim*)
  * `1`–`6`: Selecionar cartas da mão
* **Leitura Rápida de Cartas:** Em combate, mostrar apenas ícone, custo em AP, elemento, resumo curto e ícone de status. Detalhes completos da Árvore de Focus abrem ao segurar/passar o mouse.

### 2.2 Acessibilidade & Clareza de Timing
* **Sinalização Audiovisual Dupla:** Todo ataque inimigo tem (1) antecipação animada do sprite, (2) flash de cor codificada (**Branco/Amarelo** = Parry/Esquiva padrão; **Roxo/Dourado** = Golpe Especial/Janela de Armadilha) e (3) som nítido de aviso antes do impacto.
* **Opções no Menu:** Modo de desempenho reduzido (desliga `DepthOfField`/partículas pesadas em celulares antigos), volume separado de SFX de timing e escala de UI.

---

## 3. Áudio & Checklist de *Juice* (Dopamina)

| Momento | Efeito Visual | Efeito Sonoro (SFX) | Câmera / Tempo |
| :--- | :--- | :--- | :--- |
| **Parry Perfeito** | Faísca dourada em pixel art + flash branco no Treinador | Som metálico estalado + eco agudo | **Hitstop 65ms** + leve zoom in + micro-shake |
| **Contra-Ataque Sincronizado** | Rastro elemental do Treinador + Carta juntos | Crescendo rápido + impacto grave | Câmera desliza lateralmente acompanhando o golpe |
| **QTE Dourado** | Anel estoura em partículas da cor do elemento | Sino cristalino ascendente | Hitstop 45ms + número de dano 1.4x maior |
| **Quebra de Postura (*Break*)** | Barra de postura estilhaça em fragmentos | Vidro/escudo quebrando + grave profundo | Hitstop 80ms + câmera treme + filtro breve |
| **Overdrive / Armadilha** | **Cut-in diagonal em pixel art** na tela | Stinger de anime + baixo saturado | Slow-motion de 0.25s antes do golpe |
| **Rank `S` / `SS`** | Medalha flamejante no canto + aura na arma | Camada extra de guitarra/percussão na trilha | Borda sutil de energia na tela |
| **Revelação de `SyncRate` 95%+** | Raio dourado/arco-íris na carta + confete pixelado | Fanfarra curta + brilho sustentado | Suspense de 1.2s na barra subindo até o número |

---

## 4. Fontes de Pesquisa e Referências de Jogos (O que estudar em cada um)

Use esta matriz quando as IAs precisarem de referência clara de comportamento ou UX:

| Referência | Área de Estudo | O que extrair especificamente para o nosso jogo |
| :--- | :--- | :--- |
| **Octopath Traveler I & II** | Arte HD-2D & Câmera | Iluminação 3D com `DepthOfField`, proporção entre sprites pixel art e cenário 3D, fogueiras e transição limpa de batalha. |
| **Clair Obscur: Expedition 33** | Combate Ativo por Turnos | Economia de AP, Mira Livre (*Free Aim*) antes da ação principal, QTE em skills, Esquiva vs. Parry com Contra-Ataque completo no fim do combo inimigo. |
| **Yu-Gi-Oh! Master Duel** | Cartas & Armadilhas | Feedback dramático de carta virada para baixo ativando no turno do oponente, sensação tátil de jogar cartas da mão e efeitos de Campo/Domínio. |
| **Pokémon (BW2 / Legends: Arceus)** | Captura & Evolução | Sprites dinâmicos em batalha, variedade de tipos elementais, sensação de captura no mundo aberto e progressão de Treinador/Arenas. |
| **Palworld** | Mundo Vivo & Utilidades | Criaturas soltas no bioma com comportamento vivo, Treinador lutando com armas ao lado dos parceiros, captura ligada a enfraquecer o alvo e utilidades de base/campo. |
| **Deepwoken (Roblox)** | Risco, Pactos & Ecos | Sistema de Ecos permanentes na conta após risco/Wipe, modificadores voluntários de dificuldade, tensão autêntica e prestígio de sobrevivência sem P2W. |
| **Persona 5 Royal** | UI Estilizada & Cut-ins | Menus fluidos com movimentação de câmera 3D, cut-ins de ataque estilizados e ritmo veloz de turnos sem lentidão burocrática. |
| **Devil May Cry 5** | Dopamina / Rank de Estilo | Medidor `D → SS` recompensando variedade e execução limpa, escalando a energia da trilha sonora. |
| **Pet Simulator 99 / Anime Vanguards (Roblox)** | Retenção & Economia Roblox | Contador Global de Existentes visível nos cards, variantes Shiny, interface de Perfil ostentável e fluxo seguro de Trade Hub. |

---

## 5. Referências Técnicas Oficiais (Ecossistema Roblox + Luau)

Documentações e padrões técnicos que as IAs devem respeitar como fonte de verdade:
1. **Luau Type Checking (`--!strict`):** https://luau.org/typecheck
2. **Rojo (Filesystem-to-Studio Sync):** https://rojo.space/docs/v7/
3. **Wally (Package Manager):** https://wally.run/
4. **Rokit (Toolchain Manager):** https://github.com/rojo-rbx/rokit
5. **Selene (Luau Linter):** https://kampfkarren.github.io/selene/
6. **StyLua (Code Formatter):** https://github.com/JohnnyMorganz/StyLua
7. **ProfileStore (Session-Locked DataStore):** https://madstudioroblox.github.io/ProfileStore/
8. **Roblox `ResampleMode.Pixelated` (Pixel Art Nítida):** https://create.roblox.com/docs/reference/engine/enums/ResampleMode
9. **Roblox Security & Anti-Exploit (Server Authority):** https://create.roblox.com/docs/scripting/security/security-tactics
10. **Roblox `DataStoreService` & `MemoryStoreService` Limits:** https://create.roblox.com/docs/cloud-services/data-stores

---

## 6. Pipeline de Arte (o maior gargalo do projeto)

Pelos estados mínimos da seção 1.2, cada personagem pede **18 a 21 quadros + 1 retrato**. O treinador multiplica isso por camada do `CUSTOM`.

1. **Arte provisória primeiro.** Toda mecânica é aprovada com silhuetas simples. Ninguém anima carta que ainda pode mudar.
2. **Modelo único de spritesheet:** mesma grade, mesma ordem de estados e mesmo ponto dos pés para todas as cartas do mesmo tamanho.
3. **Shiny é troca de paleta** sobre a mesma animação.
4. **Evolução** só ganha folha nova quando a carta base já está no jogo.
5. Guardar o arquivo editável e registrar em `Configs/` o ID, o autor e a licença de cada asset.
6. **Teste antes de produzir em massa:** 1 sprite em `BillboardGui`, em celular real, conferindo nitidez, `DepthOfField`, luz da cena e 20 sprites na tela.
