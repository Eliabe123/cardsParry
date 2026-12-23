# HANDOFF — O Bastão

> Sobrescrever a cada commit. Regras em `docs/trabalho/REVEZAMENTO.md`.

* **Com o bastão:** ninguém
* **Bastão livre às:** ainda medindo
* **Seção do roadmap:** 1.1 Ligar o projeto
* **Issue atual:** #00, tentativa 1 de 3. A correção permanente do Lune depende da preparação do piloto.
* **Feito nesta Issue:** documentos, tipos, CI e skills escritos; estrutura reorganizada (decisão 0003); planta geral e da primeira luta (decisão 0004); co-op e Talentos (decisão 0005); método, casos de ouro, ritmo e julgamento do Parry (decisão 0006); piloto automático (decisão 0007)
* **Próximo passo exato:** declarar `lune = "lune-org/lune@0.8.9"` em `[tools]` no `rokit.toml` pela preparação do piloto e repetir a prova pelo PATH normal do piloto. Depois, iniciar a #01 por `src/server/Core/EventBus.luau`.
* **PROVA:** 7 passou. `[TESTADO]` `python3 scripts/verificar.py` terminou com código 0 usando os executáveis já instalados de Lune 0.8.9, StyLua 2.0.2, Selene 0.27.1 e Rojo 7.4.4 diretamente no PATH da sessão.
* **Cuidado com:** `ProfileStore` já vem baixado em `src/server/Vendor/`. As escolhas de interface, arte, som e mapa estão em `docs/ia/autonomia.md`

## Depuração da #00

* Erro informado pelo piloto: `lune run tests/rodar` deveria rodar a suíte, mas o atalho informou que o Lune não existe no manifesto.
* H1 `[LI]` Lune ausente no manifesto. Confirmada pela leitura de `[tools]` em `rokit.toml`. Em `scripts/piloto_pc.py`, a preparação só tenta declarar o Lune quando o executável não aparece no PATH. Um atalho existente satisfaz essa condição de presença mesmo sem a declaração.
* H2 `[TESTADO]` Lune 0.8.9 ausente ou quebrado. Descartada ao executar o binário instalado diretamente. Os 38 testes passaram.
* H3 `[TESTADO]` Falha ao localizar a pasta pessoal no ambiente desta sessão. Com o PATH original, os quatro atalhos retornaram `home directory not found`. O erro persistiu ao definir `ROKIT_HOME` na sessão. O piloto relatou um erro diferente ao localizar o Lune no manifesto.
* Causa da falha do piloto `[LI]`: falta a entrada do Lune em `rokit.toml`, e o atalho existente pode deixar a etapa de declaração sem executar. `scripts/piloto.py` lista o manifesto em `PROTEGIDOS` e restaura mudanças feitas pela IA antes da prova.
* Aceite no Studio `[LI]`: o lugar aberto mostrava `Baseplate` e `SpawnLocation`. `ReplicatedStorage.Shared` estava ausente. **NÃO RODOU no Studio** por falta de sincronização com o Rojo. A abertura a partir de um clone limpo segue sem validação.
* Aceite no CI: **NÃO RODOU** a verificação de um PR com erro de tipo proposital.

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
