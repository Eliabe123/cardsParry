# HANDOFF

> **28/12, 15h50 (CLAUDE).** O dono pediu foco total em conteúdo (topo do `ORDENS.md`). Sem fase de testes. Modelo dele agora: Sonnet 5.6. Limite de 5 h renovou 15h30 (renova 20h30); semana em 68%, renova 02/01.

## Onde está
* Jogo salvo no Roblox: **versão 321** = `copia-studio` = `.obra/g5n` (224 scripts, soma 617780598). O Poço completo, com as duas revisões.
* Plano: `docs/trabalho/conteudo/PLANO.md`; contrato: `CONTRATO.md`; projetos: `PROJETOS.json`.
* **Construindo agora** (workflow `wf_999e130d-ff9`): `.obra/obra_c1_luta`, `obra_c1_liga`, `obra_c1_patente`, `obra_c1_obras`. Base para juntar: `.obra/c1_base` (cópia de g5n antes de tudo).

## Próximo passo exato
0. **Se o limite cortar o workflow** (às 16h10 o de 5 h estava em 63%): o trabalho fica nas cópias `obra_c1_*`. Não recriar as cópias. Relançar o mesmo script com cada pedido dizendo "a sua cópia já tem trabalho pela metade: leia o que há, termine e prove", ou terminar à mão.
1. Ler os quatro relatórios (guardar em `docs/trabalho/conteudo/`).
2. Juntar numa cópia nova `.obra/c1` (cp de `c1_base`), um por vez: `cd .obra && junta_obra.py c1_base c1 obra_c1_luta escreve`, depois patente, liga, obras. Conflitos: resolver à mão.
3. `confere.sh`, as provas `K1_*` e as vizinhas; `guarda_obra.py c1`; commit.
4. Colar no Studio (`leva.sh pronto`, colar, `leva.sh colado`), limpar atributos, salvar, commit. Não parar um Play que o dono tenha aberto.
5. Leva 2 (PLANO.md) a partir de `c1`.
6. A pedir nas leva 2 ou no fim: ideias pequenas da 2ª revisão do Poço (`PLANO.md`), título "o poço ainda ronca" (ele já acordou).
