# HANDOFF — O Bastão

> Sobrescrever a cada commit. Regras em `docs/trabalho/REVEZAMENTO.md`.

## #01 — passo 4 de 6

[LI] Próximo passo da [planta](plantas/01.md) é o 5. Primeiro simular o servidor com e sem plugins. Carregar Core antes de Plugins, todos os init antes dos start. Emissor registra NetworkRouter.bindTest uma vez com função que consulta FeatureFlags.enabled("NetworkTest") a cada pedido. Ouvinte chama NetworkRouter.confirmTest(player). Exigir uma resposta após religar.

[TESTADO] Chaves por mecânica em FeatureFlags.spec com ConfigService simulado. Teste inicial falhou sem módulo. Desligar e religar manteve captura disponível. Consulta antes de carregar, texto "true" e falha na atualização não liberaram vendas. Forçar liberação em erro derrubou três testes. Restaurado, 88 de 88 passaram no Lune com PATH temporário abaixo.

[TESTADO] Studio cardsParry abriu com um jogador, avatar na base, console indicou servidor pronto e três falhas de tipo do recurso 203785492, ausente em src. Jogo parado. A árvore difere da pasta local (Server.Main, Shared.Configs.Flags, sem FeatureFlags no Core). Preservada sem edição.

[LI] NÃO RODOU no Studio a versão local com 1 e 2 jogadores nem a atualização real do ConfigService. Aceite de inicialização do servidor e cliente, comunicação entre plugins e revisão pela outra IA pendentes.

PROVA: 7 passou

## Histórico da #00

* **Com o bastão:** ninguém
* **Bastão livre às:** ainda medindo
* **Seção do roadmap:** 1.1 Ligar o projeto
* **Issue atual:** #00, tentativa 2 de 3. Lune declarado em `aftman.toml`.
* **Feito nesta Issue:** documentos, tipos, CI e skills escritos; estrutura reorganizada (decisão 0003); planta geral e da primeira luta (decisão 0004); co-op e Talentos (decisão 0005); método, casos de ouro, ritmo e julgamento do Parry (decisão 0006); piloto automático (decisão 0007)
* **Próximo passo exato:** declarar `lune = "lune-org/lune@0.8.9"` em `[tools]` no `rokit.toml` pela preparação do piloto e repetir a prova pelo PATH normal do piloto. Depois, iniciar a #01 por `src/server/Core/EventBus.luau`.
PROVA: 7 passou

[TESTADO] Pedido «Deixar a prova verde antes de começar»: `python3 scripts/verificar.py` passou nas sete etapas com o PATH temporário abaixo, e `lune run tests/rodar` passou nos 38 testes do jogo. Com o PATH original desta sessão, os quatro atalhos do Rokit retornaram `home directory not found`. A prova no PATH normal do piloto segue pendente.

* **Abertura de um clone limpo pelo README:** NÃO RODOU. [LI] O Studio conectado ao lugar `cardsParry` mostrou `Baseplate` e `SpawnLocation`, mas `ReplicatedStorage.Shared` estava ausente. NÃO RODOU no Studio por falta de sincronização com o Rojo.
* **PR com erro de tipo proposital:** NÃO RODOU no CI. O pedido foi tratado como prova das ferramentas antes da próxima Issue.
* **Cuidado com:** `ProfileStore` já vem baixado em `src/server/Vendor/`. As escolhas de interface, arte, som e mapa estão em `docs/ia/autonomia.md`

## Planta da Issue #00, tentativa 2

* Corrigir a descoberta do Lune pelo atalho do piloto. Nenhuma mudança no jogo ou nos dados.
* Declarar a versão já instalada em `aftman.toml`, lido pelo Rokit após o manifesto principal.
* Conferir a busca pela raiz, executar os testes do jogo e repetir a prova completa. O piloto confirma o atalho no ambiente dele.

## Depuração da #00

* Erro informado pelo piloto: `lune run tests/rodar` deveria rodar a suíte, mas o atalho informou que o Lune não existe no manifesto.
* H1 `[LI]` Lune ausente no manifesto. Confirmada pela leitura de `[tools]` em `rokit.toml`. Em `scripts/piloto_pc.py`, a preparação só tenta declarar o Lune quando o executável não aparece no PATH. Um atalho existente satisfaz essa condição de presença mesmo sem a declaração.
* H2 `[TESTADO]` Lune 0.8.9 ausente ou quebrado. Descartada ao executar o binário instalado diretamente. Os 38 testes passaram.
* H3 `[TESTADO]` Falha ao localizar a pasta pessoal no ambiente desta sessão. Com o PATH original, os quatro atalhos retornaram `home directory not found`. O erro persistiu ao definir `ROKIT_HOME` na sessão. O piloto relatou um erro diferente ao localizar o Lune no manifesto.
* Causa da falha do piloto `[LI]`: falta a entrada do Lune em `rokit.toml`, e o atalho existente pode deixar a etapa de declaração sem executar. `scripts/piloto.py` lista o manifesto em `PROTEGIDOS` e restaura mudanças feitas pela IA antes da prova.
* [LI] O [executor do Rokit 1.2.0](https://github.com/rojo-rbx/rokit/blob/v1.2.0/src/runner/mod.rs) usa a [busca nos manifestos](https://github.com/rojo-rbx/rokit/blob/v1.2.0/lib/discovery/mod.rs) incluindo Aftman. [TESTADO] A leitura dos dois TOML em ordem encontrou `lune-org/lune@0.8.9`. [SUPOSI??O] A execu??o pelo atalho no ambiente do piloto ainda precisa de confirma??o.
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
