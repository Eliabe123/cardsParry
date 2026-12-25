# HANDOFF: onde parou (25/12/2026, 15h, CLAUDE)

> Sobrescrever a cada parada. As versões antigas estão no git. Regras do revezamento em `REVEZAMENTO.md`.

**O jogo.** No Studio (place cardsParry) a última versão **salva é a 258**: 175 scripts, soma geral 766714184, igual a `copia-studio` e a `.obra/fundacao`. Nada pela metade. Com esse código, em 25/12: 136 testes de unidade, 55 roteiros da bancada e os 8 testes de grupo com janelas de verdade, tudo passou.

**Rodando agora.** 3ª volta, em Play desde 14h54: médio e iniciante (cenário `volta`, umas 3 horas). O experiente já terminou a dele antes, sem derrota (47,7 min, 79 lutas). A primeira tentativa parou às 14h00 porque o servidor de edição em equipe do Roblox foi desligado, não por erro do jogo. Resultado em `ReplicatedStorage:GetAttribute("FxVolta")`, no servidor; termina com `"acabou":true`. Não parar o Play nem minimizar o Studio.

**Devolver no fim da volta (som):** volume do jogo em 0 (Menu, Opções, Música e Efeitos em 0, como estava), opção do Studio "Only Play Audio from Window in Focus" ligada e volume do Studio no Windows em 1 (`ferramentas/ouvido/volume.exe 15628 1`).

**Próximo passo, nesta ordem**
1. Quando a volta acabar: anotar em `rascunho/LANCAMENTO.luau` (`@VOLTA3@`, `@MEMORIA@`, `@BANCADA@`), parar o Play, devolver o som, apagar `NoIntro`.
2. Papéis do Studio: colar DECISOES (de `copia-studio/ServerStorage/cardsParry`), HANDOFF e LANCAMENTO (de `rascunho`) e salvar.
3. Depois de 26/12 13h (semana nova): terceira rodada de críticos, pedido pronto em `critica-26-12-terceira/PEDIDO.md`. Consertar o que acharem, em `.obra/fundacao`, com `ferramentas/confere.sh` e `ferramentas/bancada_toda.sh`.
4. 4ª volta, no código que vai ser assinado.
5. Com o CODEX ausente há 3 dias (26/12), revisão do CLAUDE em sessão nova, do zero, anotada no LANCAMENTO, e assinatura.

**Cuidado.** Em Edit o atributo `NoIntro` está ligado só para o teste: apagar antes de salvar. `.obra` e a pasta temporária têm provas; nada delas vai para o jogo. A ferramenta de foto do Studio mexe na câmera: em luta, os bonecos saem borrados na foto (não é defeito do jogo).
