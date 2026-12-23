# HANDOFF — O Bastão

> Sobrescrever a cada commit. Regras em `docs/trabalho/REVEZAMENTO.md`.

* **Com o bastão:** ninguém
* **Bastão livre às:** ainda medindo
* **Seção do roadmap:** 1.1 Ligar o projeto
* **Issue atual:** #01, assim que o piloto preparar o PC (ele faz a #00)
* **Feito nesta Issue:** documentos, tipos, CI e skills escritos; estrutura reorganizada (decisão 0003); planta geral e da primeira luta (decisão 0004); co-op e Talentos (decisão 0005); método, casos de ouro, ritmo e julgamento do Parry (decisão 0006); piloto automático (decisão 0007)
* **Próximo passo exato:** #01 por `src/server/Core/EventBus.luau`. A #43 já tem planta em `docs/tecnico/planta-primeira-luta.md` e o julgamento do Parry pronto
* **PROVA:** 7 passou. `[TESTADO]` `python3 scripts/verificar.py` terminou com código 0 usando Lune 0.8.9, StyLua 2.0.2, Selene 0.27.1 e Rojo 7.4.4 já instalados.
* **Cuidado com:** `ProfileStore` já vem baixado em `src/server/Vendor/`. As escolhas de interface, arte, som e mapa estão em `docs/ia/autonomia.md`

## Prova antes de começar

* `[TESTADO]` Com o PATH original da sessão, os quatro atalhos do Rokit devolvem `home directory not found`. Os executáveis instalados funcionaram quando suas pastas em `.rokit/tool-storage` entraram no começo do PATH da sessão. Lune, formatação, linter e montagem passaram na mesma execução.
* `[LI]` O Studio aberto em `cardsParry` mostrou a base e o ponto de entrada do mapa. `ReplicatedStorage.Shared` estava ausente. **NÃO RODOU no Studio** por falta de sincronização com o Rojo.
* A prova local foi concluída. O aceite completo da #00 (clone limpo no Studio e PR com erro de tipo reprovado pelo CI) não foi executado neste pedido.

Para repetir a prova nesta máquina se os atalhos do Rokit devolverem o mesmo erro, rode o bloco abaixo em uma sessão do PowerShell na raiz do projeto.

```powershell
$pastaDasFerramentas = Join-Path $env:USERPROFILE '.rokit/tool-storage'
$versoesDaProva = @(
    'lune-org/lune/0.8.9'
    'johnnymorganz/stylua/2.0.2'
    'kampfkarren/selene/0.27.1'
    'rojo-rbx/rojo/7.4.4'
)
$pastasDaProva = $versoesDaProva | ForEach-Object { Join-Path $pastaDasFerramentas $_ }
$env:PATH = ($pastasDaProva -join ';') + ';' + $env:PATH
python3 scripts/verificar.py
```
