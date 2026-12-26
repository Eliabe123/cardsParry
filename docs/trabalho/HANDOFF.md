# HANDOFF: onde parou (26/12/2026, 14h, CLAUDE)

> Sobrescrever a cada parada. As versões antigas estão no git. Regras do revezamento em `REVEZAMENTO.md`.

**PRIMEIRO DE TUDO:** o dono achou o jogo xoxo, vazio e sem objetivo (25/12, 23h). O plano está em `PLANO-GRACA.md`, o desenho em `graca/DESENHO.md`, e passa na frente do resto.

**O jogo.** No Studio a versão **salva é a 277**: 184 scripts, soma geral 96858365, igual a `copia-studio`. Tem a G1 inteira (o Lume, o Pavio, a Jornada, o final). Nada pela metade. Os 136 testes de unidade passaram na soma 450536856; **falta repetir nesta**.

**O Studio está fechado de propósito** (26/12, 18h36). Ele segurava 7,2 GB mesmo sem jogo aberto, depois de quatro dias de testes, e o PC ficou com 1,9 GB livres com o dono jogando. Fechei do jeito normal, com tudo salvo na 277. **Para reabrir:** esperar o dono sair do Roblox (`RobloxPlayerBeta`) ou o ritmo liberar; abrir `%LOCALAPPDATA%\Roblox\Versions\version-f5b76192db064e09\RobloxStudioBeta.exe` (a mais nova instalada; o registro ainda aponta para `version-f4c79f07a7ec40d0`); pegar o id novo com `list_roblox_studios`; `open_place` com place 84751620382818 e universo 10793191830. O número do processo muda: as ferramentas de foto e som pediam 15628. Reiniciar o Studio a cada dois dias de teste.

**Obra no disco, ainda fora do Studio**
| Parte | Onde | Como está |
| :--- | :--- | :--- |
| G3a Lembranças (escolher 1 de 3 poderes) | `.obra/graca`, guardada em `graca/obra` | Escrita. Testes próprios: 195 e 86 provas, 0 falhas. Bancada inteira rodada (60 itens, `.obra/bancada_g3a.txt`): dois acusaram, os dois explicados abaixo. **Nunca vista no Studio** |
| G2 achados do mapa | `.obra/g2_achados`, guardada em `g2_achados/obra` | O construtor terminou às 14h25. Relato dele, com testes e o que ficou sem conferir: `g2_achados/RELATORIO.json`. **Falta eu revisar e juntar**; nunca vista no Studio |
| G2 acontecimentos | `.obra/g2_acontece`, guardada em `g2_acontece/obra` | O construtor terminou às 14h40. Relato dele: `g2_acontece/RELATORIO.json`. **Falta eu revisar e juntar**; nunca vista no Studio |

**Os dois da bancada**
* `R2_historia`, 6 falhas: o robô do teste não sabia escolher na janela nova. Ensinei o robô: 96 conferidos, 0 falhas.
* `R3_saves` não terminou, e era **defeito de verdade, presente na versão 277**: ao entrar, `StoryService` repetia um laço até o número `claimed` da amizade que vem do save. Um valor absurdo prendia o servidor. Agora o laço para na lista de prêmios. Só no disco, em `.obra/graca`. Já não terminava na bancada da G1 (`bancada_g1.txt`) e eu não vi: `bancada_toda.sh` agora marca com `<<<` todo teste que não termina. Falta pôr `R3_saves campo 1 0` na lista dela (a lista inteira leva 1min30; hoje roda só 1 campo de cada 12, e a amostra pode pular o defeito). Só mexer nesse arquivo com nenhuma bancada rodando: mudar no meio quebra a que está aberta.

**Próximo passo, nesta ordem**
1. Lembrança "Pressa": de vale por dois para **vale por três** (`Keepsakes.Num.rush`, textos, `keepScene` e o teste). Hoje só rende +1 ponto contra o Chefe 2. Medir de novo com `simula/lembrancas`.
2. Levar a G3a ao Studio, com o conserto do save, com `ferramentas/leva.sh`, olhar no PC e no celular, 136 testes, salvar, gravar.
3. As duas partes da G2 (construtores já terminaram): ler os relatórios, revisar código e sensação, juntar um de cada vez (base `copia-studio`), bancada, Studio.
4. G3b, os oito Procurados: desenho fechado em `graca/DESENHO.md`, nenhum código ainda. Depois G4 (passos novos e XP) e G5 (Fenda).
5. Volta dos robôs anotando novidade por minuto, críticos, testes de grupo, última volta, papéis do Studio, revisão em sessão nova, assinatura.

**Cuidado.** Nos testes o atributo `NoIntro` fica ligado em Edit: apagar antes de salvar. Nunca rodar `espelha.py` antes de colar: usar `leva.sh`. A ferramenta de foto do Studio mexe na câmera: em luta, os bonecos saem borrados na foto (não é defeito do jogo).
