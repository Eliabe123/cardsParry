# 14 dias só de design (ORDENS seção 7, item 3)

**Início:** 23/12/2026. (Anotado também no HANDOFF do Studio.)
**Regra:** cada dia fecha 1 a 2 itens da `REGUA.md`. Método de cada item: 3 linhas sobre o que faz o jogador gravar → 3 versões pequenas → 10 defeitos → conserto com print lado a lado → no máximo 4 rodadas. Nota só vale se a OUTRA IA der, com prova (hoje o CODEX nunca apareceu; se continuar assim, o CLAUDE revisa em sessão nova e anota).
**Mecânica congelada:** só entram arte, som, interface e correção de erro.
**Honestidade:** "feito" só com print, medida ou teste. Nunca "bonito" sem evidência.

| Dia | Item da régua | Entrega mínima com prova |
| :-- | :-- | :-- |
| 1 | Parry: 3 camadas de som, hit-stop, faísca, câmera, reação da carta e do inimigo | prints em sequência (antes/depois) e contagem de sons por Parry |
| 2 | Break e Overdrive (legíveis em 3 s, sem passar de 3 flashes por segundo) | prints do efeito, medida de flashes |
| 3 | Animações de luta com 6 a 12 quadros e estados do personagem (12+) | lista de quadros por animação; print de cada estado |
| 4 | Sons repetidos com 4 variações, nunca igual duas vezes | sorteio de 200 sons sem repetição seguida (já feito para alguns) estendido a todos |
| 5 | Música que muda com a luta (calma, tensão, vida baixa, turno, vitória) | contagem de sons por humor; conferir `boss` e `low` em jogo |
| 6 | Cenário parado com 5 coisas se mexendo (grama, luz, água, bicho, fumaça) + som ambiente (vento, água, pássaro) | medidas de movimento e de som |
| 7 | Luz em 4 horários e 3 climas | prints dos 12 casos |
| 8 | Interface entendida em 3 s (luta, fogueira, treinador, loja, álbum, grupo) | print de cada tela em celular deitado e em PC; nenhum botão abaixo de 44 px |
| 9 | Transições de 0,15 a 0,35 s com som | medida de duração de cada transição |
| 10 | NPC reage e tem rotina | registro de falas/rotina; print |
| 11 | Boss: fases mudam ritmo do Parry, música e arena | prints por fase; teste de ritmo |
| 12 | Textos curtos com personalidade | revisão de todos os textos do jogo |
| 13 | Ícone, miniatura, cutscenes, tela inicial | prints |
| 14 | Volta final: jogar do zero até o último Boss 3 vezes com os 3 robôs + 1 hora de robô + revisão geral | resultado de cada volta; LANCAMENTO preenchido com o que ficou simulado |

Dias podem ser comprimidos quando o ritmo permitir, mas nenhum item pula a prova.

## Andamento (25/12/2026, 14h)
Na madrugada de 25/12 quatro críticos deram nota (`critica-25-12/`) e quatro obras consertaram. A segunda rodada (`critica-25-12-segunda/`) achou 24 defeitos, todos consertados. A terceira julga o código final, depois de 26/12 13h. Aqui está o que existe, como foi conferido e o que falta.

| Dia | Existe e foi conferido | Falta |
| :-- | :-- | :-- |
| 1 | Faísca, pausa, empurrão de câmera, reação do inimigo e da carta: vistos em vídeo. Parry com rede ruim no simulador do Studio, com a tecla de verdade: 0 ms 79%, 211 ms 75%, 625 ms 80%, 903 ms 73%, 3G com perda 75% | Ouvido humano |
| 2 | Clarões medidos em vídeo do jogo (`ferramentas/brilho.py`), Parry perfeito mais Overdrive: no máximo 3 por segundo. Com "Menos clarão": no máximo 2, e bem fracos (sobem 7 a 16 no brilho, contra 23 a 74) | — |
| 3 | 16 animações por código, 13 poses, 8 rostos. Os 3 Chefes e as 17 criaturas comuns têm desenho próprio de preparo, golpe e susto | — |
| 4 | Todo efeito sorteia entre 4 variações sem repetir a última. Gravado do jogo: todo aviso sobe pelo menos 6 dB acima da música, mesmo nos piores 10% | Ouvido humano |
| 5 | Um tema por lugar, música por Chefe com uma parte nova em cada fase, e a virada quando o Frasco salva. O Parry abre espaço na música. Volume -14,7 LUFS, nada estoura | Ouvido humano |
| 6 | Cada elemento tem horizonte e bicho próprios na arena: vulcão, farol e baleia, raios, moinhos, mesas e tartaruga. Vistos no jogo, 27 s cada um. 60 quadros por segundo | Medir as arenas de Água, Fogo e Raio |
| 7 | Os 12 casos (4 horas x 3 climas) fotografados na vila com `ferramentas/studio/luzes.luau`. Em 2 deles o clima do jogo mudou sozinho no meio | — |
| 8 | 62 telas em 4 tamanhos, 2 idiomas e letra maior por detector. Chefes 1 e 3 vistos no iPhone 7 do Studio | Grupo no celular, no jogo |
| 9 | Toda troca tem movimento de 0,15 a 0,35 s e som (`N3_trocas`, 39 conferências). No vídeo do jogo: Menu abre em 0,20 s e fecha em 0,16 s | — |
| 10 | Cada morador tem uma mania que se vê de longe: Mara pesca, Tito escreve no chão, Dona Brasa martela. À noite sentam na fogueira com caneca. A saudação muda com o que você fez | Moradores às 2h |
| 11 | Cada fase dos 3 Chefes muda ritmo, música e arena, e mostra o golpe novo com meio dano antes de cobrar. Vista nos 3 | — |
| 12 | Frases genéricas trocadas nas duas línguas (`critica-25-12/frases.md`). Cada carta tem nome de técnica próprio e uma nota no Álbum | — |
| 13 | 3 ícones e 3 capas com a arte nova. Abertura vista no código final | As cenas de amizade |
| 14 | 1ª volta com os 3 robôs no Studio: 4 horas, 254 lutas, 0 erros. 2ª: 4 horas, 250 lutas, 0 erros. 3ª: 4 horas, 265 lutas, 0 erros | A 4ª, no código assinado |
