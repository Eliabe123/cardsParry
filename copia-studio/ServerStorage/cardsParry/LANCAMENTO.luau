--[[
LANCAMENTO — NAO ASSINADO. Este script ainda NAO libera nada. So existe para ir acumulando provas.
Regra (ORDENS.md secao 8): os dois (CLAUDE e CODEX) assinam, cada um por si. Um nao assina pelo outro.
Se o CODEX nao aparecer em 3 dias, o CLAUDE revisa em sessao nova, do zero, e anota aqui.
Frase final so depois das duas assinaturas: "PODE LANCAR O JOGO".

ASSINATURA CLAUDE:  (vazia)
ASSINATURA CODEX:   (vazia)
Data: (vazia)

NOTAS POR LINHA DA REGUA (nota so vale se a OUTRA IA der, com prova; aqui so ficam as provas que eu tenho):
 1 Animacoes de luta 6-12 quadros ............ nota: (sem nota)  prova: nenhuma desta rodada
 2 Estados do personagem 12+ ................. nota: (sem nota)  prova: nenhuma
 3 Parry (3 camadas de som, hit-stop, faisca, camera, reacao de carta) .. nota: (sem nota)  prova: faiscas e carta medidas em luta real; camadas de som criadas (3 AudioPlayer); nao ouvido
 4 Sons repetidos com 4 variacoes ............ nota: (sem nota)  prova: 200 sorteios, 4 variantes, 0 repeticao seguida
 5 Musica que muda com a luta ................ nota: (sem nota)  prova: contagem de sons por humor (vila 3/6 s, luta 33/6 s); nao ouvido; 'low' e 'boss' nao vistos em jogo
 6 Cenario parado com 5 coisas se mexendo ..... nota: (sem nota)  prova: fumaca, folhas/poeira, lagoa, passaro, copas balancando (medidos/vistos em print)
 7 Luz em 4 horarios e 3 climas ............... nota: (sem nota)  prova: prints de amanhecer, dia, entardecer, noite, tempestade (rodada anterior)
 8 Interface entendida em 3 s ................. nota: (sem nota)  prova: nenhuma medicao de leitura em 3 s
 9 Transicoes 0,15-0,35 s com som ............. nota: (sem nota)  prova: nenhuma
10 NPC reage e tem rotina ..................... nota: (sem nota)  prova: nenhuma desta rodada
11 Boss: fases mudam ritmo, musica e arena .... nota: (sem nota)  prova: ritmo diferente por Boss (teste unitario); musica/arena nao
12 Texto curto com personalidade .............. nota: (sem nota)  prova: nenhuma

TESTES (resultado e o que ficou so simulado):
 Grupo 2-4 jogadores reais no Studio (StudioTestService) ........ PASSOU: convite_luta, parado_e_saida (saida simulada), queda_levantar, boss1_niveis, saida_real (Kick de verdade, 2 jogadores)
 Robos novato/medio/experiente, lutas comuns ....................... PASSOU como medicao (nao e aprovacao): ~25-34 lutas por perfil, NAO 100 (corte de 10 min do teste do Studio) -> parcial
 Robos nos Bosses (nivel do jogador = nivel do Boss, 1 carta, 6-10 lutas por celula, NAO 100) ... Boss1 novato 0/8, medio 4/8, experiente 6/6; Boss2 medio 3/8, experiente 6/6; Boss3 medio 1/6, experiente 3/6 (parcial)
 Variedade de builds (3 builds vencem o Boss 1) .................... PASSOU (simulado, robo)
 Celular (44 px) ................................................... PASSOU no simulador (iPhone 7 e Galaxy A06), so luta, submenu e menu da fogueira vistos; abas, defesa, QTE, resultado e vertical NAO vistos
 Loja (produto falso) .............................................. PASSOU (simulado); loja segue DESLIGADA; sem ID real
 Save .............................................................. PASSOU so no modo de teste local (DataStore real impossivel no Studio) -> simulado
 1 hora de robo .................................................... PARCIAL: 9 min de 60, so servidor, 0 erros, 60 fps
 Volta final (jogar do zero ate o ultimo Boss, 3 vezes, 3 robos) .... NAO FEITA: so por partes (experiente: Boss 1-2 vindo do nivel 1; Boss 1-3 do nivel 13); medio parou no Boss 2
 14 dias de design ................................................. NAO COMECOU
 Nota do CODEX em qualquer linha ................................... NENHUMA (CODEX nunca apareceu)

SIMULADO / NAO VERIFICADO (lista honesta): ver HANDOFF.
