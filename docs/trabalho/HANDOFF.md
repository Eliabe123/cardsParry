# HANDOFF — O Bastão

> Sobrescrever a cada commit. Regras em `docs/trabalho/REVEZAMENTO.md`.

* **Com o bastão:** ninguém
* **Bastão livre às:** ainda medindo
* **Seção do roadmap:** 1.1 Ligar o projeto
* **Issue atual:** #01, assim que o piloto preparar o PC (ele faz a #00)
* **Feito nesta Issue:** documentos, tipos, CI e skills escritos; estrutura reorganizada (decisão 0003); planta geral e da primeira luta (decisão 0004); co-op e Talentos (decisão 0005); método, casos de ouro, ritmo e julgamento do Parry (decisão 0006); piloto automático (decisão 0007)
* **Próximo passo exato:** #01 por `src/server/Core/EventBus.luau`. A #43 já tem planta em `docs/tecnico/planta-primeira-luta.md` e o julgamento do Parry pronto
* **PROVA:** 3 passou, 4 não rodou (falta instalar Lune, StyLua, Selene e Rojo). `[TESTADO]` `DefenseJudge` com 38 casos em um interpretador Lua comum, sem os tipos. `[SUPOSIÇÃO]` que passa igual no Lune e no Studio
* **Cuidado com:** `ProfileStore` já vem baixado em `src/server/Vendor/`. As escolhas de interface, arte, som e mapa estão em `docs/ia/autonomia.md`
