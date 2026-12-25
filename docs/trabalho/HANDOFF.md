# HANDOFF: onde parou (25/12/2026, 07h50, CLAUDE)

> Sobrescrever a cada parada. As versões antigas estão no git. Regras do revezamento em `REVEZAMENTO.md`.

**O jogo.** No Studio (place cardsParry), salvo na **versão 245**, igual a `copia-studio` e a `.obra/fundacao` (172 scripts, soma geral 454897742). 136 testes de unidade passam no Studio e os 53 roteiros da bancada passam fora dele.

**Rodando agora.** 2ª volta final com os 3 robôs, em Play desde 07h40 (cenário `volta`, umas 4 horas). Resultado em `ReplicatedStorage:GetAttribute("FxVolta")`, no servidor; termina com `"acabou":true`. Não parar o Play nem minimizar o Studio.
Segunda rodada de críticos (3 agentes, só no disco): brief e fotos em `.obra/achados/critica2`.

**Próximo passo, nesta ordem**
1. Ler o resultado dos críticos, consertar em `.obra/fundacao` (ou em clones dela), rodar `ferramentas/confere.sh` e `ferramentas/bancada_toda.sh`.
2. Quando a volta acabar: anotar em `rascunho/LANCAMENTO.luau`, parar o Play, levar o código novo (passo a passo em `OBRAS-ESTADO.md`), testes de unidade, salvar.
3. Olhar no jogo o que falta em `OBRAS-ESTADO.md`, "Conferir no Studio".
4. 3ª volta, no código final.
5. Papéis do Studio: colar DECISOES (de `copia-studio/ServerStorage/cardsParry`), HANDOFF e LANCAMENTO (de `rascunho`).
6. Em 26/12, com o CODEX ausente há 3 dias, revisão em sessão nova e assinatura.

**Cuidado.** Em Edit o atributo `NoIntro` está ligado só para o teste: apagar antes de salvar. `.obra` e a pasta temporária têm provas; nada delas vai para o jogo.
