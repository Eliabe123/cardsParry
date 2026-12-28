# HANDOFF: onde parou (28/12/2026, 0h, CLAUDE)

> Sobrescrever a cada parada. As versões antigas estão no git. Regras do revezamento em `REVEZAMENTO.md`.

**PRIMEIRO DE TUDO:** o dono achou o jogo xoxo, vazio e sem objetivo (25/12, 23h). O plano está em `PLANO-GRACA.md`, o desenho em `graca/DESENHO.md`, e passa na frente do resto.

**O jogo.** No Studio a versão **salva é a 298**: 208 scripts, soma geral 852376109, igual a `copia-studio` e a `.obra/graca`. Tem a G1 inteira (o Lume, o Pavio, a Jornada, o final), a G3a (Lembranças), a G2 (24 achados e quatro acontecimentos) e a **G3b inteira**: os oito Procurados com regra própria, a tela das oito lutas, o mural da vila, os cartazes no mapa, os doze nomes.

**"Golpe que dói na hora"**, em todas as lutas: o número, a pose e a barra acontecem no impacto de cada golpe, e quem fica sem vida cai naquele golpe (visto no Studio no PC, 27/12 23h59). O servidor manda a conta junto com o combo (`hurt`, `graze`, `hold`) e continua decidindo; prova em `bancada/G4_golpe.luau` (78 casos). O Enter aperta o botão principal do painel do fim.

**Os dois defeitos da 295 foram consertados na 298:** erro a cada quadro ao sair de uma luta no meio do combo e entrar em outra; quem assistia a uma luta ficava preso no lugar.

**Provas da 298:** 136 testes de unidade no Play; bancada completa (72 de 72 antes do golpe na hora; depois, com o código de agora, os 67 itens da lista: 42 às 22h e 25 à meia-noite, 0 problemas); sem erro vermelho no Play.

**Falta VER no Studio:** a janela do mural com os carimbos (cenário `mural`, FxFlames 0 a 3, FxDone); os oito parados no mapa (cenário `procurado_mapa`, FxWanted; a Brasinha pode estar flutuando acima da pedra); a asa dos doze nomes; tudo isso e as oito lutas no celular.

**G4, regras e servidor PRONTOS, só no disco** (27/12, 21h57): `.obra/g4_regras`, guardado em `g4_regras/obra`. Os dez passos novos da Jornada, com `G4_passos` (245 conferências) e as provas vizinhas sem falha. Projeto em `graca/G4-PASSOS.md`; **contrato para a tela, desvios e o que falta em `g4/REGRAS.json`** (ler antes de fazer a tela). Nada foi visto no Studio.
* **Antes de juntar, consertar:** quem defende só 35% dos golpes vence 11% da fila (árvore) e 3% do baú, e os dois são obrigatórios antes do Chefe: iniciante ficaria preso. Decisão: cada derrota no mesmo passo deixa a criatura dele com 15% menos vida, até a metade (contar em memória e no save do passo), com fala do Pavio; medir de novo com 35%, 60% e 85% de defesa.
* Tirar Dona Cida da estrada e do cerco enquanto ela está no muro, e o Nilo enquanto está na árvore.

**Próximo passo, nesta ordem**
1. **G4.** Os dois consertos acima em `.obra/g4_regras`; depois juntar: `junta_obra.py C:/cardsParry/.obra/prova_g3d C:/cardsParry/.obra/graca C:/cardsParry/.obra/g4_regras escreve` (a base é `prova_g3d`; a `graca` tem dois consertos a mais, já no Studio). Então soltar dois construtores ao mesmo tempo, cada um na sua cópia: a **tela** (painel, `H.goal` sem "Treino", argolas, pedras, conversa do vento, três regras de luta em `TwistView`/`TwistActs`) e o **mundo** (tochas, papéis, pedras, cataventos, Nilo, Dona Cida, câmera do Forjão). Depois, um revisor forte.
2. Medir "lutas comuns entre Chefes" para os três perfis; se passar de 10, o primeiro número a mexer é o XP dos Procurados (hoje pagam como luta comum).
3. Ver no Studio o que falta acima, PC e celular; salvar; commit.
4. G5: Fenda. Depois: robôs anotando novidade por minuto (nunca mais de 3 min sem uma), críticos, testes de grupo, última volta, papéis do Studio, revisão em sessão nova, assinatura.

**Coisas pequenas vistas e ainda não feitas**
* Duas criaturas soltas da mesma espécie param uma em cima da outra e os nomes se misturam.
* Falta ver: Luneta da Subida, baús da noite e da chuva, som dos acontecimentos, Opções com "Pavio calado".
* Plaquinha do acontecimento com o painel do grupo aberto: não medido.
* Em grupo, o golpe que acerta um amigo ainda aparece só no fim do combo (o seu já é na hora).

**Cuidado.** Nos testes o atributo `NoIntro` fica ligado em Edit: apagar antes de salvar. Nunca rodar `espelha.py` antes de colar: usar `leva.sh` e o ajudante `ferramentas/cola_curta.workflow.js`. Juntar obras feitas em paralelo só com `junta_obra.py`. `confere.sh` agora avisa quando o Selene morre por falta de memória (antes parecia "sem erro"). Com o dono jogando: prioridade baixa nos programas, uma prova por vez, e a janela do Studio fica como ele deixou.
