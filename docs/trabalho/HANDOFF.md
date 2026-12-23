# HANDOFF — O Bastão

> Sobrescrever a cada commit. Regras em `docs/trabalho/REVEZAMENTO.md`.

## #43 — passo 3 de 5, ritmos e combo implementados

[LI] A cena encadeia normal, atrasado com pausa no alto e finta com avanço e recuo. O falso movimento começa aos 500 ms do preparo e o impacto da finta ocorre aos 1.200 ms. A vida passa de um golpe ao outro. Após três Parries, o defensor avança e aparece “Contra-ataque!”. “De novo” reinicia o combo com a vida cheia.

[LI] Próximo passo da [planta](plantas/43.md) é **Sessão e placar**. Cronometrar três minutos desde “Começar”, repetir o combo com vida cheia a cada volta e registrar cada golpe fechado por ritmo. Separar tentativas de cada defesa, Parries, Esquivas (incluindo as Perfeitas) e erros. Ao expirar, descartar o golpe aberto e mostrar o placar. “De novo” inicia uma única sessão limpa, mesmo com toques repetidos.

PROVA: 7 passou

* [TESTADO] Os casos do combo falharam antes da implementação. Depois, `lune run tests/rodar` passou em 180 de 180. Foram conferidos os três horários, os mínimos configuráveis entre impactos e de preparo, a espera pelo Hitstop, o dano acumulado, a tentativa gasta na finta e a Esquiva Perfeita cancelando o contra-ataque.
* [TESTADO] `python3 scripts/verificar.py` passou nas sete etapas com os executáveis locais do Rokit no PATH temporário. `rojo build --output entrega/cardsParry.rbxl` remontou a entrega e `lune run tests/entrega` conferiu as fontes, incluindo a lógica do combo.
* [LI] NÃO RODOU no Studio com um ou dois clientes. O Play aberto contém Main e Controllers.ParryLab na árvore de edição e não recebeu StarterPlayerScripts.Client da entrega. O Play aberto foi preservado. Faltam conferir console, som (inclusive o timbre metálico), captura, leitura das animações com áudio mudo e isolamento entre dois clientes.
* [LI] [DONO] NÃO RODOU o aceite da #43. Faltam cinco pessoas de fora testarem três minutos cada em celulares reais, medir acertos por ritmo e repetição espontânea e declarada, e usar os resultados para ajustar as janelas.

## #01 — passo 6 de 6, aceite no Studio pendente

[LI] Próximo passo da [planta](plantas/01.md) é validar a montagem local no Studio com 1 e 2 jogadores. Abrir entrega/cardsParry.rbxl ou confirmar que o Rojo trouxe Client.UI.NetworkTestPanel e Server.Core.NetworkRouter. Conferir console, tocar em “Testar rede” em um cliente e conferir “Rede confirmada” só nele. Repetir no outro. Verificar também a chave real e passar para revisão da outra IA.

PROVA: 7 passou

* [TESTADO] Passo 6, conferência das dependências. Com o PATH temporário abaixo, 119/119 e `lune run tests/entrega` passou para 17 fontes. Esvaziar Signal ou Trove separadamente na cópia em memória passava antes e agora falha indicando o módulo. [LI] A prova anterior só lia os atalhos do Wally.
* [TESTADO] Diagnóstico do aceite. H1, entrega divergente nas fontes verificadas, descartada. H2, sessão diferente, confirmada em Edit. Existe Server.Core.NetworkRouter, mas StarterPlayerScripts contém Main e Controllers.ParryLab sem Client. H3, outra sessão com a entrega, descartada pela lista do Studio. A causa do encerramento do processo local permanece desconhecida.
* [LI] NÃO RODOU no Studio o aceite da entrega. Próximo passo bloqueado até haver uma sessão com StarterPlayerScripts.Client.UI.NetworkTestPanel. Preservar a sessão atual. Não substituir o Play por mais simulações.
* [TESTADO] Cliente e servidor em simulação no Lune, 119 de 119 testes. Controllers carregam antes da tela. Sem botão fora do Studio. PT e EN e confirmação isolada em dois clientes simulados.
* [TESTADO] Client.spec agora entrega os canais nas duas ordens. Um canal mantém o botão desabilitado e o toque não envia. Com os dois, um toque envia uma vez. Forçar o botão a continuar desabilitado na cópia em memória derrubou o novo teste (118/119). Restaurado e conferido.
* [TESTADO] Nova tentativa em Edit. A sessão conectada contém Main e Shared.NetClient. A entrega passou em `lune run tests/entrega`, mas abrir com `-localPlaceFile` encerrou o novo processo com -529697949 antes de conectar. Só a sessão original permaneceu. NÃO RODOU no Studio o Play da entrega, console, captura ou teste com 1 e 2 jogadores. [LI] Retomar quando o Studio carregar a montagem local. Não repetir a mesma abertura sem mudança no ambiente.
* [TESTADO] Toque antes dos dois canais não envia, fechar durante a conexão cancela a espera e avisos repetidos não duplicam pedidos. Enviar 42 no pedido derrubou dois testes. Linha restaurada.
* [TESTADO] Server.spec e NetworkRouter.spec com sinais e chaves simulados cobrem Emissor e Ouvinte pelo EventBus, desligar e religar sem duplicar, rejeitar identidade extra e saída antes da resposta. FeatureFlags.spec cobre as chaves em simulação.
* [TESTADO] Após `rojo build -o entrega/cardsParry.rbxl`, `lune run tests/entrega` confirmou 15 fontes e as duas entradas habilitadas. Esvaziar Client só na memória fez o teste apontar init.client.luau. Rodar separado de verificar.py, que monta outro arquivo temporário.
* [TESTADO] A sessão conectada ainda tem Main em StarterPlayerScripts no modo de edição. Ao abrir o arquivo local em outro processo, o Studio encerrou duas vezes antes de conectar (código -529697949 na segunda). A leitura pelo Lune passou, os registros de texto das falhas estavam vazios e a causa do encerramento segue desconhecida. Só iniciar e parar o Play na sessão que contém a montagem local.
* [LI] NÃO RODOU no Studio a versão local com 1 ou 2 jogadores. Inicialização sem erros e ConfigService real continuam sem prova. A sessão cardsParry já estava em Play com Main e NetClient em vez da montagem local. Captura mostrou avatar na base. Console indicou DataStore em modo de teste e três falhas de tipo do recurso 203785492. Sessão preservada sem edição.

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
