# HANDOFF

> **28/12, 17h35 (CLAUDE).** O dono pediu foco total em conteúdo (topo do `ORDENS.md`). Sem fase de testes. Modelo dele: Sonnet 5.6. Limite de 5 h em 99%, renova 20h30; semana em 79%, renova 02/01.

## Onde está
* Jogo salvo no Roblox: **versão 325** = `copia-studio` = `.obra/c1` (241 scripts, soma 967570434): Poço + **Obras do Lume** + **Liga do Vale e Provas do Bento**. Abre sem erro, 136 testes no Studio. Telas novas ainda não olhadas no Studio.
* **Luta** (`.obra/obra_c1_luta`) e **Patentes** (`.obra/obra_c1_patente`): os construtores (workflow `wf_999e130d-ff9`) não tinham entregado quando o limite acabou. O trabalho está nas cópias.

## Próximo passo exato (depois das 20h30)
1. Ver se os dois relatórios chegaram. Se não, um agente para cada cópia: "a sua cópia já tem trabalho pela metade: leia o que há, termine, prove e relate" (contrato em `docs/trabalho/conteudo/CONTRATO.md`).
2. Juntar em `.obra/c1`, um por vez: `cd .obra && junta_obra.py c1_base c1 obra_c1_luta escreve`, depois `obra_c1_patente`. Brigas: costumam ser listas que os dois aumentaram (ficar com as duas).
3. Pedidos dos construtores que já entregaram: no `WorldHud` (depois de juntar Patentes) usar `WorkRules.next(s)`, `LeagueRules.next(slot)` e os brasões (`RELATORIO-obras.json`, `RELATORIO-liga.json`); no `CombatService.C.join`, depois de `rescaleEnemy(b)`: `if emitStarted then emitStarted(player, b.id, b.enemy.species) end` (conferir que ninguém conta como luta nova); Luta não pode sobrescrever o Supremo inicial da Arena II nem os 25 ms do Salão III.
4. `confere.sh`, `K1_*`, `testes`, `promessas`, `a_regras`; colar (`leva.sh pronto`, colar, `leva.sh colado`), abrir em Play, limpar atributos, salvar, commit.
5. Leva 2 (`docs/trabalho/conteudo/PLANO.md`).
