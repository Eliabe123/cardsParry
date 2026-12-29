# HANDOFF

> **28/12, 22h55 (CLAUDE). PARADO a pedido do dono.** Jogo salvo (versão 346, 251 scripts, soma 177575878). Agendamento de hora em hora cancelado.

## Feito na passada de design
Chão de terreno liso; 8 modelos 3D no mapa (`ReplicatedStorage.Props`); 20 criaturas 3D novas com partes animadas (`ReplicatedStorage.DuelArt`, antigas em `ServerStorage.ArteAntiga`); fogo de partículas; passo 23 e boneco atualizado a cada quadro. **Os modelos 3D moram no place do Roblox, não no git.**

## Se o dono mandar continuar
Ainda de caixas: monumento da praça, barraca, baú, cercas, moitas, placas, tocos dos moradores, arena dos chefes (blocos e tochas de pixel), moradores e treinador, interface com cara de pixel. Depois: animação (andar, golpe) e a leva 2 de conteúdo (`conteudo/PLANO.md`).

---

> **28/12, 21h50 (CLAUDE).** Leva 1 inteira no jogo (**versão 336**, 251 scripts, soma 248980889), junto com o 3D que o Codex fez no Studio (commit 2bf227a guarda como estava). Aberto em Play: sem erro vermelho.

## Próximo passo exato
1. Leva 2 de conteúdo (`docs/trabalho/conteudo/PLANO.md`), itens 5 a 8.
2. Depois, **só design** (topo do `ORDENS.md`). O dono reprovou o 3D do Codex em 28/12: feio, pixelado, sem vida nem movimento, longe de Eleons/Palworld, câmera devia ser a do Diablo. Partir disso: olhar o jogo, comparar com jogos reais e refazer personagens, texturas, animação, efeitos e câmera.
3. Pendências anotadas: nomes novos das criaturas já nas falas, títulos e chefes (no jogo, soma 19921621); `N1_luta` 1 falha (painel de resultado em celular pequeno); `R1_tela` revanche (já falhava antes); `G4_passos_tela` espera o painel antigo (agora mostra a Liga); avisos de imagem que não carrega; telas novas nunca olhadas no Studio.

## Como enviar ao Studio
`python ferramentas/servidor_ponte.py` (porta 80, só local) em segundo plano; `leva.sh pronto`; no execute_luau (Edit) buscar `http://localhost/curtaN.luau` e rodar com `loadstring`; `leva.sh colado <soma>`. `localhost` já está liberado na lista HTTP do Studio (ligar `HttpService.HttpEnabled` e devolver como estava).
**Antes de enviar, compare o Studio com `copia-studio`**: o Codex também edita direto lá.

---

> **28/12, 17h35 (CLAUDE).** O dono pediu foco total em conteúdo (topo do `ORDENS.md`). Sem fase de testes. Modelo dele: Sonnet 5.6. Limite de 5 h em 99%, renova 20h30; semana em 79%, renova 02/01.

## Onde está
* Jogo salvo no Roblox: **versão 325** = `copia-studio` = `.obra/c1` (241 scripts, soma 967570434): Poço + **Obras do Lume** + **Liga do Vale e Provas do Bento**. Abre sem erro, 136 testes no Studio. Telas novas ainda não olhadas no Studio.
* **Luta** (`.obra/obra_c1_luta`) e **Patentes** (`.obra/obra_c1_patente`): os construtores (workflow `wf_999e130d-ff9`) não tinham entregado quando o limite acabou. O trabalho está nas cópias.

## Próximo passo exato (depois das 20h30)
1. Ver se os dois relatórios chegaram. Se não, um agente para cada cópia: "a sua cópia já tem trabalho pela metade: leia o que há, termine, prove e relate" (contrato em `docs/trabalho/conteudo/CONTRATO.md`).
2. Juntar em `.obra/c1`, um por vez: `cd .obra && junta_obra.py c1_base c1 obra_c1_luta escreve`, depois `obra_c1_patente`. Brigas: costumam ser listas que os dois aumentaram (ficar com as duas).
3. Pedidos dos construtores que já entregaram: no `WorldHud` (depois de juntar Patentes) usar `WorkRules.next(s)`, `LeagueRules.next(slot)` e os brasões (`RELATORIO-obras.json`, `RELATORIO-liga.json`); no `CombatService.C.join`, depois de `rescaleEnemy(b)`: `if emitStarted then emitStarted(player, b.id, b.enemy.species) end` (conferir que ninguém conta como luta nova); Luta não pode sobrescrever o Supremo inicial da Arena II nem os 25 ms do Salão III.
4. `confere.sh`, `K1_*`, `testes`, `promessas`, `a_regras`; colar (`leva.sh pronto`, colar, `leva.sh colado`), abrir em Play, limpar atributos, salvar, commit.
5. Leva 2 (`docs/trabalho/conteudo/PLANO.md`).
