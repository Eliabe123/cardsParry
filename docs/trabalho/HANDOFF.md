# HANDOFF: onde parou (26/12/2026, 14h, CLAUDE)

> Sobrescrever a cada parada. As versões antigas estão no git. Regras do revezamento em `REVEZAMENTO.md`.

**PRIMEIRO DE TUDO:** o dono achou o jogo xoxo, vazio e sem objetivo (25/12, 23h). O plano está em `PLANO-GRACA.md`, o desenho em `graca/DESENHO.md`, e passa na frente do resto.

**O jogo.** No Studio a versão **salva é a 277**: 184 scripts, soma geral 96858365, igual a `copia-studio`. Tem a G1 inteira (o Lume, o Pavio, a Jornada, o final). Nada pela metade. Os 136 testes de unidade passaram na soma 450536856; **falta repetir nesta**.

**Obra no disco, ainda fora do Studio**
| Parte | Onde | Como está |
| :--- | :--- | :--- |
| G3a Lembranças (escolher 1 de 3 poderes) | `.obra/graca`, guardada em `graca/obra` | Escrita. Testes próprios: 195 e 86 provas, 0 falhas. Bancada inteira rodando em `.obra/prova_g3a`, resultado em `.obra/bancada_g3a.txt`. **Nunca vista no Studio** |
| G2 achados do mapa | `.obra/g2_achados`, retrato das 14h em `g2_achados/obra` | Um construtor ainda escrevendo. Sem revisão |
| G2 acontecimentos | `.obra/g2_acontece`, retrato das 14h em `g2_acontece/obra` | Um construtor ainda escrevendo. Sem revisão |

Na bancada, `R2_historia` acusou 6 falhas: o robô do teste não sabia escolher na janela nova e ficava preso nela. Ensinei o robô (em `.obra/graca/bancada`) e rodou de novo: 96 conferidos, 0 falhas. A cópia congelada `prova_g3a` ainda tem o robô velho.

**Próximo passo, nesta ordem**
1. Ler o resto de `.obra/bancada_g3a.txt`. Consertar o que não for robô desatualizado.
2. Lembrança "Pressa": de vale por dois para **vale por três** (`Keepsakes.Num.rush`, textos, `keepScene` e o teste). Hoje só rende +1 ponto contra o Chefe 2. Medir de novo com `simula/lembrancas`.
3. Levar a G3a ao Studio com `ferramentas/leva.sh`, olhar no PC e no celular, 136 testes, salvar, gravar.
4. Quando os dois construtores da G2 acabarem: revisar, juntar um de cada vez (base `copia-studio`), bancada, Studio.
5. G3b, os oito Procurados: desenho fechado em `graca/DESENHO.md`, nenhum código ainda. Depois G4 (passos novos e XP) e G5 (Fenda).
6. Volta dos robôs anotando novidade por minuto, críticos, testes de grupo, última volta, papéis do Studio, revisão em sessão nova, assinatura.

**Cuidado.** Nos testes o atributo `NoIntro` fica ligado em Edit: apagar antes de salvar. Nunca rodar `espelha.py` antes de colar: usar `leva.sh`. A ferramenta de foto do Studio mexe na câmera: em luta, os bonecos saem borrados na foto (não é defeito do jogo).
