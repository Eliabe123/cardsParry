--[[
LANCAMENTO: NÃO ASSINADO. Este script ainda não libera nada. Ele só junta provas.
Regra (ORDENS, seção 8): CLAUDE e CODEX assinam, cada um por si. Um não assina pelo outro.
Se o CODEX não aparecer em 3 dias (até 26/12/2026), o CLAUDE revisa em sessão nova, do zero, e anota aqui.

ASSINATURA CLAUDE: (vazia)
ASSINATURA CODEX:  (vazia)

LINHAS DA RÉGUA. Nota só vale se a OUTRA IA der, com prova. Nenhuma tem nota ainda. Abaixo, só o que existe e como foi conferido.
  1 Animações 6 a 12 quadros ...... 16 animações por código, 6 a 12 quadros cada; quadro a quadro em docs/trabalho/provas; vistas em vídeo
  2 Estados do personagem 12+ ..... 13 poses e 8 rostos; vistos em luta: parado, cansado, medo, tonto, caído, vitória, ataque, Parry
  3 Parry ......................... faísca, pausa, empurrão de câmera, inimigo e carta reagem: visto em vídeo. Som em 3 camadas: conferido no código, NÃO ouvido
  4 Sons com 4 variações .......... sorteio de 200 sem repetição seguida. NÃO ouvido
  5 Música muda com a luta ........ temas próprios por lugar, por luta e por Chefe; 3027 conferências automáticas (nota certa, volume, volta). NÃO ouvida por gente
  6 5 coisas se mexendo ........... fumaça, folhas, água, bichos, moradores, fogo: visto em print
  7 4 horários x 3 climas ......... @CLIMA@
  8 Interface em 3 s .............. 62 telas em 4 tamanhos, 2 idiomas e letra maior, com detector de texto cortado e botão fora da tela. Nenhuma pessoa mediu os 3 s
  9 Transições com som ............ @TRANSICAO@
 10 Morador reage e tem rotina .... visto em Play; todo texto lido por inteiro
 11 Fases do Chefe ................ cena própria em cada virada; fala, ritmo, música e arena mudam: vista em vídeo nos Chefes 1 e 3
 12 Texto curto com personalidade . todo texto tem os 2 idiomas e cabe na tela (teste automático); lido por inteiro por um revisor

TESTES (código de 24/12/2026, noite)
 Unidade no Studio ............... 133 passaram, 0 falharam (no servidor, em Play, 24/12)
 Bancada, fora do Studio ......... 48 roteiros, 0 falhas: luta, telas, história, grupo, save, loja, música, controle, 12 pessoas por 2 horas, 3 servidores com DataStore falhando
 Regras com o jogo ligado ........ 9 de 9 (cenário regras_vivas)
 Robô ligado sem parar ........... 25 min: 28 lutas, 4 Chefes, 0 erros, 0 presas, 60 fps, memória de 1992 a 2019 MB. O teste longo é a volta final, abaixo
 Grupo com janelas de verdade .... os 8 roteiros de CenariosDeGrupo passaram em 24/12, com 2 a 4 pessoas: entrar no meio, sair, cair e levantar, revanche, níveis diferentes, votar, assistir
 Relógio de verdade .............. Chefe 1, robô médio, só a carta inicial: 183 s e 18 turnos. O simulador dá 176 s e 19 turnos para o mesmo caso
 Robôs, 100 lutas ou mais por conta ✅ (simulado, com o código de luta de verdade)
     Criatura comum: vence 100% em todos os perfis; 71 a 88 s o iniciante, 40 a 50 s o médio, 29 a 35 s o experiente
     Chefes, na primeira tentativa de uma aventura inteira: médio 100, 93 e 75%; iniciante 96, 20 e 0% (vence depois de 3 e 7 tentativas)
     Só apertar Atacar, com defesa: médio 64, 0 e 0%; iniciante 14, 0 e 0%
     Grupo no Chefe 3: 1 a 4 médios 34, 54, 73 e 87%; experiente com iniciante 99%
     Jornada do médio: Chefe 1 em 0,67 h, Chefe 2 em 1,3 h, Chefe 3 em 2,5 h, nível 20 em 7,1 h
     Esquivar sempre é o caminho mais seguro (80% no Chefe 3) e leva quase o dobro do tempo: aceito de propósito, ver DECISOES
 Save ............................ grava, volta, falha e tenta de novo, recusa outra sessão, sobrevive a campo estragado: PASSOU no modo de teste. DataStore de verdade: ✅ (simulado)
 Loja ............................ produto falso PASSOU (simulado). Continua DESLIGADA, sem produto de verdade
 Volta final, 3 vezes, 3 robôs ... ✅ (fora do Studio) 33 voltas em 24/12, do perfil zerado ao último Chefe, com servidor e tela de verdade no relógio falso: 0 erros, ninguém preso
     Experiente (11): 47 a 52 min, 0 ou 1 derrota. Médio (11): 60 a 69 min, 0 a 3 derrotas, os 3 Chefes de primeira
     Iniciante (11): 111 a 147 min, 4 a 12 derrotas, Chefe 1 de primeira, Chefe 2 em 2 a 5 tentativas, Chefe 3 em 3 a 7
     Novato (acerta 1 Parry em 4): Chefe 1 em 1 a 4 tentativas; Chefe 2 em 9 a 14, onde antes eram 18 a 26 ou nunca; o Chefe 3 não cai em 4 horas. A Garra foi de 5 para 10 por causa dele
     O robô médio escolhe sempre o melhor baralho contra o Chefe; gente de verdade nem sempre. Na medida das Regras (nível do Chefe, baralho comum) ele vence o Chefe 3 em 40%. Olhar isto primeiro com gente de verdade
     No Studio, em tempo real, 4 horas seguidas em 24 e 25/12 (código da versão 231): os 3 robôs venceram os 3 Chefes, 254 lutas, 0 erros, 60 quadros por segundo no fim
       Iniciante 128 min, 99 lutas, 10 derrotas. Médio 62 min, 82 lutas, 1 derrota. Experiente 49 min, 73 lutas, 0 derrotas
       Faltam as outras duas voltas no código final: @VOLTASTUDIO@
 14 dias de design ............... começou em 23/12/2026; andamento em docs/trabalho/DESIGN-14-DIAS.md
]]
return false
