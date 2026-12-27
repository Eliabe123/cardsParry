# HANDOFF: onde parou (27/12/2026, 5h50, CLAUDE)

> Sobrescrever a cada parada. As versões antigas estão no git. Regras do revezamento em `REVEZAMENTO.md`.

**PRIMEIRO DE TUDO:** o dono achou o jogo xoxo, vazio e sem objetivo (25/12, 23h). O plano está em `PLANO-GRACA.md`, o desenho em `graca/DESENHO.md`, e passa na frente do resto.

**O jogo.** No Studio a versão **salva é a 285**: 197 scripts, soma geral 708202838, igual a `copia-studio`. Tem a G1 inteira (o Lume, o Pavio, a Jornada, o final), a **G3a** (Lembranças: escolher 1 de 3 poderes), a **G2** (24 achados e os quatro acontecimentos) e o conserto do save que prendia o servidor. 136 testes de unidade passaram nesta soma. Visto no PC e no celular (iPhone 7): escolha de Lembrança, fileira na luta, baú, cartão, Dourada, estrela, cerco e briga. Nada pela metade.

**A cópia de trabalho** é `.obra/graca`, guardada em `graca/obra`. Está **à frente do Studio** em duas coisas, só no disco:
* **G3b, regras de servidor dos oito Procurados** (`Configs/Wanted`, `Core/Twists`, `CombatService`, cenário `procurado` com `FxWanted`): 222 provas, 0 falhas; lutas comuns idênticas às de antes; o médio vence de 56% a 85% na 1ª vez. O contrato do que a tela recebe, as medidas e as decisões estão em `g3b/REGRAS.json`. **A tela ainda não conhece `twist`, `sealNo` nem `Escaped`: não levar ao Studio antes de fazer a tela.**
* Nome de criatura com tamanho máximo (WorldController): não vira letreiro perto da câmera.

Para refazer: `cp -r copia-studio .obra/graca && cp -r docs/trabalho/graca/obra/. .obra/graca/`.

**O Studio está FECHADO de propósito** (27/12, 6h: o PC ficou sem memória; tudo salvo na 285, fechou sozinho, sem força). Para voltar: abrir o Roblox Studio, `list_roblox_studios` para o id novo, `open_place` com place_id 84751620382818 e universe_id 10793191830. As ferramentas de foto e som pedem o número do processo. `fotos_studio.ps1 <processo> <pasta> <segundos ENTRE fotos> <quantas> [largura]`. Fechar sempre que a espera for longa: aberto ele segura perto de 3 GB, e depois de dias de teste, 7.

**A revisão da junção** (revisor forte, sessão separada) achou oito defeitos que só existiam com as três partes juntas; todos consertados e com prova: `G2_juntos` e `G2_juntos_tela`. **Bancada inteira repetida depois dos consertos, já com as regras dos Procurados (27/12, 6h): 69 itens, 0 com problema** (`.obra/bancada_g3b.txt` e `bancada_g3b_resto.txt`; em duas partes porque o PC ficou sem memória no meio).

**Próximo passo, nesta ordem**
1. **G3b, segunda metade.** (a) Tela da luta: tratar `s.twist`, os eventos `twist` e `sealNo` e o resultado `Escaped` em `CombatController` (cada cartaz com a sua cara: formas do Brasinha, as duas barras das gêmeas, "Zzz" e contagem, relógio do Atrasado, arena escura que acende, golpe pesado, cor do espelho, "Você?" com a aparência da pessoa). (b) `WantedService` (nasce no mapa, prêmio, título, volta em 1 minuto, só para quem tem a chama), mural do Bento, `WantedController`, 8 títulos em `Cosmetics`, `wanted` no save, chave em `Flags`. Depois juntar, bancada inteira, Studio, celular.
2. G4: passos novos entre os Chefes, fim do "Treino" em `H.goal` (WorldHud), XP por passo da Jornada, no máximo 10 lutas comuns entre Chefes; medir no simulador e com os robôs. G5: Fenda.
3. Volta dos robôs anotando novidade por minuto (nunca mais de 3 min sem uma), críticos, testes de grupo, última volta, papéis do Studio, revisão em sessão nova, assinatura.

**Coisas pequenas vistas e ainda não feitas**
* Duas criaturas soltas da mesma espécie param uma em cima da outra e os nomes se misturam.
* Ver ainda no Studio: as duas lunetas, a cena dos doze nomes, a criatura que dorme (tempo da espiada com rede real), som dos acontecimentos, Opções com "Pavio calado".
* Plaquinha do acontecimento com o painel do grupo aberto: não medido.

**Cuidado.** Nos testes o atributo `NoIntro` fica ligado em Edit: apagar antes de salvar. Nunca rodar `espelha.py` antes de colar: usar `leva.sh` e o ajudante `ferramentas/cola_curta.workflow.js` (colar o texto dele em Workflow). Juntar obras feitas em paralelo: `junta_obra.py` e `resolve.py`. A ferramenta de foto do Studio mexe na câmera: em luta, os bonecos saem borrados na foto (não é defeito do jogo).
