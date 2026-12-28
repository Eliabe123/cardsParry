# HANDOFF

> **28/12, 12h10 (CLAUDE).** O dono escreveu "CONTINUA": trabalhar mesmo com `ESPERE` ou `FECHE`. Limite de 5 h em 95%, renova 15h30; semana em 65%, renova 02/01 13h.

## Onde está
* **Jogo salvo no Roblox: versão 320** (224 scripts, soma 835619335) = `copia-studio` = `.obra/g5`. Tem os dez passos entre os Chefes e **o Poço**, a descida sem fim da praça. 136 testes dentro do Studio, 0 falhas; nada vermelho no console. Studio **aberto**, Play parado.
* **O Poço visto no Studio (PC):** borda, queda, andares 1 a 3, escolha de Lembrança, portas, painel de quem caiu, volta para a praça, Guardião do andar 10 e pescador. Bonito e rápido (4 s do botão à luta). Defeitos achados e já consertados em `.obra/g5n`, ainda **fora do Studio**.
* **`.obra/g5n` = g5 + revisor A (servidor) + meus consertos.** Guardado em `docs/trabalho/g5n`. Provas: `G5_poco` 29601, `G5_rev1` 455, `G5_junto` com 1, 3 e 4 pessoas, `G5_descida_tela` 1258, `G5_queda` 42, `G3_lembrancas` 199, `a_regras` 116, todas com 0 falhas.

## O que há de novo em `.obra/g5n`
* **Quem está começando tem mais tempo em cada defesa** (`Defense.First`: 120 ms, some até a 8ª vitória). O novato vencia 8% da 1ª luta da história; agora 60%.
* **Cair diante de um Chefe acende uma Lembrança** na hora: "Tentar de novo" pergunta qual das três, e ela já entra na tentativa.
* **Descer o Poço conta para a próxima Lembrança do mapa** (2 andares = 1 vitória, uma escolha por descida).
* No Poço: Gole bebido na entrada, acontecimento garantido na 1ª descida, 10 de ouro a mais nos cinco primeiros andares, em grupo outra pessoa escolhe a cada patamar, ninguém é puxado no meio de uma cena, o papel do Pavio não cai mais por cima do cartaz, as portas não tapam a cabeça de quem escolhe.

## Rodando
Workflow `wf_8c85e5b3-c8b`: falta o revisor B (telas e praça), cópia `.obra/g5_rev2`. Se o limite cortar, retomar com `resumeFromRunId`.

## Próximo passo exato
1. Ler o relatório do revisor B, guardar em `docs/trabalho/g5/REVISAO-B-telas.json`, `guarda_obra.py g5_rev2`.
2. `junta_obra.py g5_base2 g5n g5_rev2 escreve` (base, minha, outra). Conferir `WellController` e `WellWorld` à mão.
3. `confere.sh`, depois `PAR=1 bancada_toda.sh` numa cópia congelada (as provas G5 já entraram na lista).
4. `leva.sh pronto C:/cardsParry/.obra/g5n`, colar, `leva.sh colado <soma> C:/cardsParry/.obra/g5n`. 136 testes em Play.
5. **Ver no Studio, PC e celular:** cenário `poco` (borda antes e depois da 1ª chama, andar 10, patamar, corda, placar), e cair para o Chefe 1 (`chefe` + `fx_lose`): painel, escolha, revanche. Ouvir ronco, arroto e rangido: foram escolhidos sem ouvir.
6. Limpar atributos, salvar, copiar para `.obra/graca`, commit.
7. Depois: "Subir só eu" para quem não lidera; ensinar o robô da volta (`S.volta`) a seguir a Jornada; volta gravada inteira e assistida; os itens que faltam em `docs/trabalho/graca/FALTA-GRACA.md`.

## Falta ver no Studio
Os itens do passo 5, a parede dos doze nomes, a Pluma de Chumbo no celular, a Luneta da Subida, sons dos acontecimentos.
