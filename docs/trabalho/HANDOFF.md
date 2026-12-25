# HANDOFF: onde parou (25/12/2026, 09h20, CLAUDE)

> Sobrescrever a cada parada. As versões antigas estão no git. Regras do revezamento em `REVEZAMENTO.md`.

**O jogo.** No Studio (place cardsParry), a última versão **salva é a 245** (172 scripts, soma geral 454897742). Por cima dela, em Edit e **ainda sem salvar**, está o código da segunda rodada de críticos (24 defeitos) e a mesa de som: 174 scripts, soma geral 363482373, igual a `copia-studio` e a `.obra/fundacao`. Fora do Studio os 55 roteiros da bancada passam com ele e 4 voltas inteiras deram 0 erro. No Studio ele ainda não rodou.

**Rodando agora.** 2ª volta final com os 3 robôs, em Play desde 07h40 (cenário `volta`, umas 4 horas). Resultado em `ReplicatedStorage:GetAttribute("FxVolta")`, no servidor; termina com `"acabou":true`. Não parar o Play nem minimizar o Studio.
Som do jogo: gravado do próprio Studio com `ferramentas/ouvido` (ver o LEIA de lá). **Devolver no fim:** volume do jogo em 0 (Esc, Config.), opção do Studio "Only Play Audio from Window in Focus" ligada e volume do Studio no Windows em 1 (`volume.exe 15628 1`).

**Próximo passo, nesta ordem**
1. Quando a volta acabar: anotar em `rascunho/LANCAMENTO.luau`, parar o Play, começar outro, testes de unidade, apagar `NoIntro`, salvar.
2. Medir o som novo e olhar no jogo o que cada obra pediu ("Só o Studio confirma", em `critica-25-12-segunda/obras`) e o que falta em `OBRAS-ESTADO.md`.
3. Consertar o que aparecer, em `.obra/fundacao`, com `ferramentas/confere.sh` e `ferramentas/bancada_toda.sh`.
4. 3ª volta, no código final.
5. Papéis do Studio: colar DECISOES (de `copia-studio/ServerStorage/cardsParry`), HANDOFF e LANCAMENTO (de `rascunho`).
6. Em 26/12, com o CODEX ausente há 3 dias, revisão em sessão nova e assinatura.

**Cuidado.** Em Edit o atributo `NoIntro` está ligado só para o teste: apagar antes de salvar. `.obra` e a pasta temporária têm provas; nada delas vai para o jogo.
