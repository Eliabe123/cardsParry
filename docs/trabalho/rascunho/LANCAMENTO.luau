--[[
LANCAMENTO: NÃO ASSINADO. Este script ainda não libera nada. Ele só junta provas.
Regra (ORDENS, seção 8): CLAUDE e CODEX assinam, cada um por si. Um não assina pelo outro.
Se o CODEX não aparecer em 3 dias (até 26/12/2026), o CLAUDE revisa em sessão nova, do zero, e anota aqui.

ASSINATURA CLAUDE: (vazia)
ASSINATURA CODEX:  (vazia)

LINHAS DA RÉGUA. Nota só vale se a OUTRA IA der, com prova. A coluna "crítico" é de um CLAUDE em sessão separada, que não fez a obra: serve de aviso, não de nota final.
  1 Animações 6 a 12 quadros ...... 16 animações por código, 6 a 12 quadros cada; os 3 Chefes com desenho próprio de preparo, golpe e queda. Crítico: @N1@
  2 Estados do personagem 12+ ..... 13 poses e 8 rostos; vistos em luta: parado, cansado, medo, tonto, caído, vitória, ataque, Parry. Crítico: @N2@
  3 Parry ......................... faísca, pausa, empurrão de câmera, inimigo e carta reagem: visto em vídeo. Som em 3 camadas: conferido no código, NÃO ouvido. Crítico: @N3@
  4 Sons com 4 variações .......... sorteio de 200 sem repetição seguida. NÃO ouvido
  5 Música muda com a luta ........ temas próprios por lugar, por luta e por Chefe, com parte nova em cada fase; conferências automáticas (nota certa, volume, volta). NÃO ouvida por gente. Crítico: @N5@
  6 5 coisas se mexendo ........... no mapa: fumaça, folhas, água, bichos, moradores, fogo. Nas arenas: horizonte próprio de cada elemento. Visto no jogo. Crítico: @N6@
  7 4 horários x 3 climas ......... os 12 casos fotografados na vila em 25/12; em 2 deles o clima do jogo mudou sozinho no meio da foto. Crítico: @N7@
  8 Interface em 3 s .............. 62 telas em 4 tamanhos, 2 idiomas e letra maior, com detector de texto cortado e botão fora da tela. Nenhuma pessoa mediu os 3 s. Crítico: @N8@
  9 Transições com som ............ toda troca entre 0,15 e 0,35 s, com som (N3_trocas, 39 conferências). No vídeo do jogo o Menu abre em 0,20 s e fecha em 0,16 s. Crítico: @N9@
 10 Morador reage e tem rotina .... cada um com a sua mania, visto em Play de dia e de noite. Crítico: @N10@
 11 Fases do Chefe ................ ritmo, música e arena mudam nas 3 fases dos 3 Chefes; o golpe novo aparece antes com meio dano. Vista no jogo nos 3. Crítico: @N11@
 12 Texto curto com personalidade . todo texto tem os 2 idiomas e cabe na tela (teste automático). Crítico: @N12@

TESTES (código de 25/12/2026)
 Unidade no Studio ............... 136 passaram, 0 falharam (no servidor, em Play, 25/12)
 Bancada, fora do Studio ......... 53 roteiros, 0 falhas: luta, telas, história, grupo, save, loja, música, controle, 12 pessoas por 2 horas, 3 servidores com DataStore falhando
 Regras com o jogo ligado ........ 9 de 9 (cenário regras_vivas, 24/12)
 Robô ligado sem parar ........... a volta final, abaixo: 4 horas seguidas, 0 erros, 60 quadros por segundo, memória estável perto de 1950 MB
 Rede ruim ....................... Chefe 1 com a tecla de verdade e o simulador de rede do Studio: sem atraso 79% de Parry, 211 ms 75%, 625 ms 80%, 903 ms 73%, 3G com perda 75%. A rede não tira Parry; o resto é o erro do próprio robô
 Clarões ......................... medidos em vídeo do jogo: no máximo 3 por segundo; com "Menos clarão", no máximo 2 e bem fracos
 Celular ......................... ✅ (simulado) iPhone 7 do Studio: Chefes 1 e 3 e as telas. Aparelho de verdade: não
 Grupo com janelas de verdade .... os 8 roteiros de CenariosDeGrupo passaram em 24/12, com 2 a 4 pessoas: entrar no meio, sair, cair e levantar, revanche, níveis diferentes, votar, assistir
 Robôs, 100 lutas ou mais por conta ✅ (simulado, com o código de luta de verdade)
     Criatura comum: novato vence 99%, os outros 100%; 84 s o novato, 70 s o iniciante, 42 s o médio, 31 s o experiente
     Chefes, na primeira tentativa de uma aventura inteira: médio 100, 89 e 71%; iniciante 95, 14 e 0% (vence depois de 3 e 7 tentativas)
     Só atacar e defender: médio 64, 0 e 0%. Só Esquiva: 100, 96 e 76%, e leva quase o dobro do tempo: aceito de propósito, ver DECISOES
     Grupo no Chefe 3: 1 a 4 médios 23, 61, 73 e 87%; experiente com iniciante 100%
     Jornada do médio: Chefe 1 em 0,67 h, Chefe 2 em 1,3 h, Chefe 3 em 2,5 h, nível 20 em 7,1 h. Iniciante: 0,9, 2,1 e 4,7 h, nível 20 em 11,3 h
 Save ............................ grava, volta, falha e tenta de novo, recusa outra sessão, sobrevive a campo estragado: PASSOU no modo de teste. DataStore de verdade: ✅ (simulado)
 Loja ............................ produto falso PASSOU (simulado). Continua DESLIGADA, sem produto de verdade
 Volta final, 3 vezes, 3 robôs
     Fora do Studio, em 24 e 25/12 ✅ (simulado): 45 voltas do perfil zerado ao último Chefe, com servidor e tela de verdade no relógio falso: 0 erros, ninguém preso
       Experiente: 47 a 52 min, 0 ou 1 derrota. Médio: 60 a 69 min, 0 a 3 derrotas. Iniciante: 111 a 147 min, 4 a 12 derrotas, Chefe 2 em 2 a 5 tentativas, Chefe 3 em 3 a 7
       Novato (acerta 1 Parry em 4): Chefe 1 em 1 a 4 tentativas; Chefe 2 em 9 a 14; o Chefe 3 não cai em 4 horas
     No Studio, em tempo real
       1ª, 24 e 25/12, código da versão 231: os 3 robôs venceram os 3 Chefes, 254 lutas, 0 erros, 60 quadros por segundo no fim
         Iniciante 128 min, 99 lutas, 10 derrotas. Médio 62 min, 82 lutas, 1 derrota. Experiente 49 min, 73 lutas, 0 derrotas
       2ª, 25/12, código da versão 245: @VOLTA2@
       3ª, código final: @VOLTA3@
     O robô médio escolhe sempre o melhor baralho contra o Chefe; gente de verdade nem sempre. Com baralho comum ele vence o Chefe 3 em 28%, e a meta das Regras é 2 em 5. Olhar isto primeiro com gente de verdade
 14 dias de design ............... começou em 23/12/2026; andamento em docs/trabalho/DESIGN-14-DIAS.md

SÓ SE PROVA DEPOIS DE PUBLICAR (guia em docs/trabalho/OPERACAO.md)
 DataStore de verdade, teleporte entre servidores, convite de amigo, produto da loja, celular de verdade, som no ouvido de gente, gente achando divertido.
]]
return false
