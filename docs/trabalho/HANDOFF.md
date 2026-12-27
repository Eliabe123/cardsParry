# HANDOFF: onde parou (27/12/2026, 13h, CLAUDE)

> Sobrescrever a cada parada. As versões antigas estão no git. Regras do revezamento em `REVEZAMENTO.md`.

**PRIMEIRO DE TUDO:** o dono achou o jogo xoxo, vazio e sem objetivo (25/12, 23h). O plano está em `PLANO-GRACA.md`, o desenho em `graca/DESENHO.md`, e passa na frente do resto.

**O jogo.** No Studio a versão **salva é a 285**: 197 scripts, soma geral 708202838, igual a `copia-studio`. Tem a G1 inteira (o Lume, o Pavio, a Jornada, o final), a **G3a** (Lembranças: escolher 1 de 3 poderes), a **G2** (24 achados e os quatro acontecimentos) e o conserto do save que prendia o servidor. 136 testes de unidade passaram nesta soma. Visto no PC e no celular (iPhone 7): escolha de Lembrança, fileira na luta, baú, cartão, Dourada, estrela, cerco e briga. Nada pela metade.

**A cópia de trabalho** é `.obra/graca`, guardada em `graca/obra`. Está **à frente do Studio** em três coisas, só no disco: as regras de servidor dos oito Procurados (222 provas; contrato e medidas em `g3b/REGRAS.json`), o nome de criatura com tamanho máximo, e os doze nomes da cena arrumados em duas alas (antes um tapava o outro).

**Duas partes prontas e ainda NÃO juntadas**, cada uma na sua cópia, feitas ao mesmo tempo a partir de `.obra/prova_g3b`:
* `.obra/g3b_tela` (guardada em `g3b_tela/obra`): a tela das oito lutas (`Lib/TwistView`, `Lib/TwistActs`, ligações em `CombatController`), 558 conferências, 0 falhas, 57 fotos fora do Studio.
* `.obra/g3b_mural` (guardada em `g3b_mural/obra`): mural, lugares no mapa, `WantedService`, prêmios, oito títulos, `WantedController`; 899 e 151 conferências, 0 falhas.
O relatório dos dois, com o que **não** foi conferido, está em `g3b/TELA-E-MURAL.json`. Nada disso foi visto no Studio.

Para refazer a cópia de trabalho: `cp -r copia-studio .obra/graca && cp -r docs/trabalho/graca/obra/. .obra/graca/`.

**O Studio está FECHADO de propósito** (27/12, 13h: espera longa e pouca memória; tudo salvo na 285, fechou sozinho, sem força). Para voltar: abrir o Roblox Studio, `list_roblox_studios` para o id novo, `open_place` com place_id 84751620382818 e universe_id 10793191830. As ferramentas de foto e som pedem o número do processo. `fotos_studio.ps1 <processo> <pasta> <segundos ENTRE fotos> <quantas> [largura]`. Fechar sempre que a espera for longa: aberto ele segura perto de 3 GB, e depois de dias de teste, 7.

**A revisão da junção** (revisor forte, sessão separada) achou oito defeitos que só existiam com as três partes juntas; todos consertados e com prova: `G2_juntos` e `G2_juntos_tela`. **Bancada inteira repetida depois dos consertos, já com as regras dos Procurados (27/12, 6h): 69 itens, 0 com problema** (`.obra/bancada_g3b.txt` e `bancada_g3b_resto.txt`; em duas partes porque o PC ficou sem memória no meio).

**Próximo passo, nesta ordem**
1. **G3b, juntar e levar.** `junta_obra.py C:/cardsParry/.obra/prova_g3b C:/cardsParry/.obra/graca C:/cardsParry/.obra/g3b_tela escreve` e depois o mesmo com `g3b_mural`; `confere.sh`; pôr `G3_procurados_tela`, `G3_mural` e `G3_mural_tela` na lista de `bancada_toda.sh`; revisor forte na junção (na G2 ele achou oito defeitos que só existiam com tudo junto); `leva.sh`; ver no Studio, PC e celular: as oito lutas (`procurado`, `FxWanted`), o mural (`mural`, `FxFlames`) e cada criatura no mapa (`procurado_mapa`). Olhar com cuidado: Brasinha acima da pedra, peso do escuro no celular, som de cada um. `G2_achados_tela` falhou 1 vez em 3 na cópia do mural: descobrir se é o teste ou o jogo.
2. G4: passos novos entre os Chefes, fim do "Treino" em `H.goal` (WorldHud), XP por passo da Jornada, no máximo 10 lutas comuns entre Chefes; medir no simulador e com os robôs. G5: Fenda.
3. Volta dos robôs anotando novidade por minuto (nunca mais de 3 min sem uma), críticos, testes de grupo, última volta, papéis do Studio, revisão em sessão nova, assinatura.

**Coisas pequenas vistas e ainda não feitas**
* Duas criaturas soltas da mesma espécie param uma em cima da outra e os nomes se misturam.
* Já visto no Studio em 27/12: Luneta do Morro, a cena dos doze nomes, a criatura que dorme (com emboscada), a captura da Dourada, o painel de vitória com "Escolher". Falta: Luneta da Subida, baús da noite e da chuva, som dos acontecimentos, Opções com "Pavio calado".
* Plaquinha do acontecimento com o painel do grupo aberto: não medido.

**Cuidado.** Nos testes o atributo `NoIntro` fica ligado em Edit: apagar antes de salvar. Nunca rodar `espelha.py` antes de colar: usar `leva.sh` e o ajudante `ferramentas/cola_curta.workflow.js` (colar o texto dele em Workflow). Juntar obras feitas em paralelo: `junta_obra.py` e `resolve.py`. A ferramenta de foto do Studio mexe na câmera: em luta, os bonecos saem borrados na foto (não é defeito do jogo).
