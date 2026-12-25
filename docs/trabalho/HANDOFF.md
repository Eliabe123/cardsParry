# ONDE PAROU (25/12/2026, 03h18)

* Quatro críticos deram nota ao jogo (`docs/trabalho/critica-25-12/`) e quatro obras consertaram: N1 luta, N2 arte, N3 telas, N4 história. Tudo juntado sem conflito em `.obra/fundacao`, ramo `fundacao`, commit `d9c7d40`. Mais os marcos das trilhas, lampiões que acendem antes, noite azul e som dos marcos (meus), que já estão no Studio.
* No Studio (Edit) está o código da soma `174083736` (salvo na versão 237, menos dois números de volume). O código novo está sendo colado, em 19 partes, na pasta de espera `ServerStorage.cardsParryNovo`, que não roda. Partes em `.obra/partes3`.
* **Próximo passo:** 1) se a colagem parou no meio, rodar de novo o workflow `cola-no-studio` com `desde` = a próxima parte; 2) rodar `.obra/partes3/troca.luau` no Studio (Edit); 3) conferir a soma com `python ferramentas/soma_geral.py C:/cardsParry/.obra/fundacao`; 4) espelhar em `copia-studio`, commit, salvar; 5) Play e os testes de unidade; 6) olhar a lista "Conferir no Studio" de `OBRAS-ESTADO.md` e o campo `conferir_no_studio` do resultado do workflow `wf_82c8a950-9cb`; 7) as outras 2 voltas com os 3 robôs e 1 hora de robô; 8) HANDOFF, LANCAMENTO e DECISOES dentro do Studio.
* Bancada inteira no código juntado: `bancada-junta2.txt` no rascunho da sessão (rodando às 03h18).

# ONDE PAROU (24/12/2026, 23h28, CLAUDE: as 5 horas acabaram, renovam 25/12 01:50)
Em Play desde as 22h20, sem parar: a volta final com os 3 robôs. Resultado em `ReplicatedStorage:GetAttribute("FxVolta")`, no servidor. Uma foto da janela do Studio a cada 3 s vai para a pasta temporária `voltafotos` (`ferramentas/fotos_studio.ps1`; folha com `ferramentas/folha_studio.py`).

Pronto em `.obra/fundacao` e ainda **fora do Studio** (vai no próximo envio, depois de parar o Play):
* Filme de abertura: os pés do Eco não ficam mais cortados.
* Garra até 10 derrotas (eram 5). Motivo e medida em DECISOES.

Próximo passo, nesta ordem:
1. Feito em `.obra/fundacao`: a dica da derrota fala do que a pessoa fez (Logic/DefeatTip, 134 testes). Falta ver no Studio, com gente apertando errado de verdade.
2. Ler `FxVolta`, anotar em LANCAMENTO (`@VOLTASTUDIO@`), parar o Play, enviar o código novo, 133 testes no Studio, salvar.
3. A lista do fim de `OBRAS-ESTADO.md`.

# Antes (24/12/2026, 22h35)
O Studio está com todo o código novo (cinco obras, quatro revisões, cena de fase, Domínio), salvo na **versão 231**, igual a `copia-studio` (soma geral 514838611) e a `.obra/fundacao`. 133 testes de unidade passam no Studio, 48 roteiros da bancada passam fora dele.
1. **Rodando em Play desde 22h30:** volta final com os 3 robôs (cenário `volta`), umas 3 horas. Ler `FxVolta` no ReplicatedStorage, no servidor. Não parar o Play antes, nem minimizar o Studio.
2. **Ver no jogo** a lista do fim de `OBRAS-ESTADO.md`. Já vistos no código novo: abertura, primeira luta (Gotinha, depois Pluma), virada de fase dos Chefes 1 e 3, Domínio de Fogo.
3. Papéis do Studio: os rascunhos prontos estão em `docs/trabalho/rascunho` (DECISOES, HANDOFF, LANCAMENTO). Faltam no LANCAMENTO os campos entre arrobas.
4. Mais duas voltas com os 3 robôs, 1 hora de robô, assinaturas.

---

# HANDOFF — O Bastão

## 24/12/2026, 11:20 — CLAUDE fecha a janela de 5 horas (97% usada, renova 15:50)

O jogo no Studio está inteiro e salvo na versão 208 (`copia-studio`, commit `07235e7`). Nada foi mexido nele desde então.
O trabalho novo está em cinco cópias separadas (`.obra/A`, `B1`, `B2`, `C`, `D`) e ainda NÃO está no jogo.
Situação de cada uma, próximo passo e pedidos entre elas: [OBRAS-ESTADO.md](OBRAS-ESTADO.md).
Provas da obra A feitas só na bancada, fora do Studio: `testes` 77, `a_regras` 77, `a_tela` 24, `a_social` 12, todas sem falha. Nenhum desenho novo foi visto numa tela ainda.


> Sobrescrever a cada commit. Regras em `docs/trabalho/REVEZAMENTO.md`.

## #43 — passo 4 de 5, sessão e placar

[LI] A cena repete os três ritmos e restaura a vida a cada combo. Aos três minutos, descarta o golpe aberto, mostra tentativas e resultados por ritmo e oferece “De novo”. O placar inclui Esquivas Perfeitas no total de Esquivas. A contagem regressiva aparece ao lado da vida.

[LI] Próximo passo da [planta](plantas/43.md) é **[DONO] Teste e ajuste**. Em versão autorizada, colher cinco rodadas de três minutos em celulares reais. Registrar os acertos por ritmo e as repetições espontâneas e declaradas. Usar os resultados para ajustar as janelas em `BalanceConfig`, comparar a simulação antes e depois e repetir a prova.

PROVA: 7 passou

* [TESTADO] Os casos de sessão falharam antes da implementação. Depois, `lune run tests/rodar` passou em 205 de 205. Conferiu o limite de três minutos, os golpes e tentativas por ritmo, a contagem durante Hitstop, o descarte do golpe aberto, a vida restaurada e o placar limpo ao repetir.
* [TESTADO] Em simulação local do componente com Trove, toques repetidos em “Começar” e “De novo” deixaram uma conexão de quadro e uma de defesa por botão em cada cena ativa. A simulação também conferiu o placar em português e inglês, o fechamento e a independência entre dois clientes simulados.
* [TESTADO] `python3 scripts/verificar.py` passou nas sete etapas com os executáveis locais do Rokit no PATH temporário. `rojo build --output entrega/cardsParry.rbxl` remontou a entrega e `lune run tests/entrega` conferiu suas fontes.
* [LI] NÃO RODOU no Studio com um ou dois clientes. A sessão em Play foi preservada. A árvore de edição tem Main e Controllers.ParryLab, enquanto a entrega usa StarterPlayerScripts.Client. Faltam conferir console, tela, som e isolamento na montagem local aberta no Studio.
* [LI] [DONO] NÃO RODOU o aceite da #43. Cinco pessoas em celulares reais, acertos por ritmo, repetições e ajuste das janelas seguem pendentes.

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
