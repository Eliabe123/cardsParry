# HANDOFF

> **28/12, 2h50 (CLAUDE).** O dono escreveu "CONTINUA": trabalhar mesmo com `ESPERE`. Limite de 5 h em 92%, renova 5h30; semana em 38%.

## Onde está
* **Jogo salvo no Roblox: versão 300** (208 scripts, soma 852376109) = `copia-studio` = `.obra/graca`. Tem objetivo na tela, achados, acontecimentos, os oito Procurados e o golpe que dói na hora. Studio **fechado**.
* **G4, os dez passos novos entre os Chefes: prontos em `.obra/g4`, ainda fora do Studio.** Junção das quatro cópias feita, 327 arquivos, 0 erro de código.
* Bancada inteira da junção: 77 provas, 7 com problema. Consertadas: `D_telas`, `N2_arte`, `G3_mural_tela`. Com os revisores: `G3_procurados_tela`, `G4_lutas_tela` ("nada sobrou | Why"), `G4_passos` (chão do socorro) e `G4_mundo` (pergunta do vento).
* Novo em `.obra/g4` depois da junção: Garra com dano (`GritATK`), oferta do tempo assistido na 2ª derrota seguida (`G4_ajuda`: 38 ok).

## Rodando
Workflow `wf_dda26e72-f42`: dois revisores, cópias `.obra/g4_rev1` (servidor e mapa) e `.obra/g4_rev2` (telas e lutas). Base da junção: `.obra/g4_base2`.

## Próximo passo exato
1. Ler o relatório dos revisores. Guardar: `guarda_obra.py g4_rev1` e `g4_rev2`.
2. Juntar, um por vez: `junta_obra.py C:/cardsParry/.obra/g4_base2 C:/cardsParry/.obra/g4 C:/cardsParry/.obra/g4_rev1 escreve`, depois `g4_rev2`. `StepWorld` e `G4_mundo` foram mexidos pelos dois: conferir à mão.
3. `confere.sh`, `G4_ajuda`, `G4_lutas_tela`, `G4_passos`, `G4_mundo`, `G4_passos_tela`, `G3_procurados_tela`; depois a bancada inteira numa cópia congelada.
4. Abrir o Studio, `leva.sh pronto C:/cardsParry/.obra/g4`, colar, `leva.sh colado <soma> C:/cardsParry/.obra/g4`. 136 testes em Play. **Ver os dez passos com olho, PC e celular** (cenário `passo`, `FxStep`). Salvar, copiar para `.obra/graca`, commit.
5. **G5, O Poço:** desenho em `graca/G5-POCO.md`, contrato em `g5/OBRA-POCO.md`, dados em `.obra/g5_semente/Well.luau`. Cópias `.obra/g5_regras` e `.obra/g5_base` prontas para o construtor das **Regras**. As da **Descida** e da **Vila** saem depois do passo 2.

## Falta ver no Studio
Os dez passos inteiros, a oferta do Pavio na derrota, a parede dos doze nomes, a Pluma de Chumbo no celular, a Luneta da Subida, sons dos acontecimentos.
