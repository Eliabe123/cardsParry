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

## Andamento (24/12/2026, 22h30)
Nenhuma linha tem nota: a nota é da outra IA. Aqui está só o que existe, como foi conferido e o que falta.

| Dia | Existe e foi conferido | Falta |
| :-- | :-- | :-- |
| 1 | Faísca, pausa, empurrão de câmera, reação do inimigo e da carta: vistos em vídeo. Os sons carregam e têm volume, medido com `AudioAnalyzer` | Ouvido humano |
| 2 | Break e Overdrive vistos em vídeo. Clarões contados na bancada, no Chefe 3 com Parry perfeito: no máximo 3 por segundo, agora com trava (`R1_tela`) | Ver o tremor do Overdrive |
| 3 | Treinador e criaturas novos, 16 animações por código, 13 poses, 8 rostos. Quadro a quadro em `docs/trabalho/provas/estados_*.png` | — |
| 4 | Todo efeito sorteia entre 4 variações sem repetir a última | Ouvido humano |
| 5 | Um tema para cada lugar, segunda música de luta, cada Chefe com o seu tom, tema da derrota. 3027 conferências automáticas sem falha (`musica`) | Medir as músicas novas com `AudioAnalyzer`. Ouvido humano |
| 6 | Fumaça, folhas, água, bichos e moradores vistos em print. Vento, chuva, água, fogueira e grilo têm som | Ouvido humano |
| 7 | Noite nova: fogo e lampiões acendem o caminho. Vento mexe primeiro no que está perto | Os 12 casos lado a lado |
| 8 | 62 telas em 667x375, 844x390, 1024x768 e PC, nos 2 idiomas e com letra maior, por detector: nada cortado nem fora da tela (`R4_foto`) | Tela de grupo no celular, no jogo |
| 9 | Menu abre, fecha e troca de aba em 0,16 a 0,18 s, com som. Medido em vídeo | Resultado, cena, dado e prêmio |
| 10 | Rotina de dia e de noite, conversa no lugar certo à noite, moradores fora da roda da fogueira | — |
| 11 | Cada virada de fase tem cena própria: a câmera vai para perto, ele ruge, fala, e a arena muda. Vista em vídeo nos Chefes 1 e 3 | Chefe 2 |
| 12 | Todo texto nos 2 idiomas, cabe na tela, um nome só para cada coisa. Lido por inteiro por um revisor | — |
| 13 | 3 ícones e 3 capas refeitos com a arte nova. Abertura vista de novo no código final | As cenas de amizade |
| 14 | Volta com os 3 robôs rodando desde 22h20 de 24/12 | As outras duas |
