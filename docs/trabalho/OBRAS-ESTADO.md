# Estado das obras paralelas (24/12/2026, 11:20)

O jogo no Studio é a versão 208 (`copia-studio`, commit `07235e7`). Nada das obras foi para o Studio ainda.

| Obra | Pasta e ramo | Situação |
| :--- | :--- | :--- |
| A – luta | `.obra/A` | Servidor e tela prontos e gravados. Provas: `testes` 77, `a_regras` 77, `a_tela` 24, `a_social` 12, `liga`, `lixo`, `vigia` (só o erro da HubController 487, que é da D) |
| B1 – história | `.obra/B1` | Servidor gravado; falta a tela |
| B2 – mundo | `.obra/B2` | Quase tudo gravado |
| C – dados | `.obra/C` | 1º item gravado, 35 arquivos mexidos sem gravar |
| D – telas | `.obra/D` | Base gravada; falta o resto da lista |

## Próximo passo
1. Se os construtores pararam no limite, retomar o workflow (`resumeFromRunId`) ou terminar à mão a lista de cada obra em `CONTRATO-OBRAS.md`.
2. Juntar A, C, B1, B2 e D em `.obra/fundacao`, rodar todas as bancadas, corrigir.
3. Levar ao Studio com `ferramentas/leva_ao_studio.py` (falta: pasta de origem por parâmetro, criar script novo, apagar, ignorar `bancada/`), comparar com `soma_geral`, rodar os testes no Studio, olhar no PC e no celular, salvar e copiar para `copia-studio`.

## Pedidos da obra A para as outras, na hora de juntar
* `CutsceneController` (B1): começar os dois avisos com `if d.daily then return end` (achado 8 das telas). `CombatStarted` já manda `daily`.
* `CombatEnded` manda `daily`, `lesson`, `retry`, `rewards.pouchSafe`, `rewards.streakLost`.
* `TutorialService` (C): para pular no meio da aula, `Registry.CombatService.quit(player)`.
* `WorldSpawns` (B2): criatura que persegue ignora quem está assistindo (`Registry.CombatService.watched(player)`).
* `DataService` (C): dar um jeito de o `CombatService` gravar antes da saída (`beforeRelease`), em vez de depender da ordem dos `PlayerRemoving`.
* Bolsa: perder custa metade (`Logic/Pouch.lose`), não tudo. Vale também no descanso (C).
* `bancada/telas.luau`: a lista de serviços ganhou `BattleSocial`.
