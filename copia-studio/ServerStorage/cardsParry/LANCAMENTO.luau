--[[
LANCAMENTO: NÃO ASSINADO. Este script ainda não libera nada. Ele só junta provas.
Regra (ORDENS, seção 8): CLAUDE e CODEX assinam, cada um por si. Um não assina pelo outro.
Se o CODEX não aparecer em 3 dias (até 26/12/2026), o CLAUDE revisa em sessão nova, do zero, e anota aqui.

ASSINATURA CLAUDE: (vazia)
ASSINATURA CODEX:  (vazia)

LINHAS DA RÉGUA. Nota só vale se a OUTRA IA der, com prova. Nenhuma tem nota ainda. Abaixo, só o que existe e como foi conferido.
  1 Animações 6 a 12 quadros ...... 16 animações por código; 174.451 conferências automáticas fora do Studio, 0 falhas; vistas em vídeo
  2 Estados do personagem 12+ ..... 13 poses e 8 rostos; vistos em luta: parado, cansado, medo, tonto, caído, vitória, ataque, Parry
  3 Parry ......................... faísca, pausa, empurrão de câmera, inimigo e carta reagem: visto em vídeo. Som em 3 camadas: conferido no código, NÃO ouvido
  4 Sons com 4 variações .......... sorteio de 200 sem repetição seguida. NÃO ouvido
  5 Música muda com a luta ........ 4 partituras próprias; afinação medida (erro de 4 centésimos; antes eram 50), sem estouro (pico 0,42). NÃO ouvida por gente
  6 5 coisas se mexendo ........... fumaça, folhas, água, bichos, moradores, fogo: visto em print
  7 4 horários x 3 climas ......... horários vistos; tempestade no mapa novo ainda NÃO vista
  8 Interface em 3 s .............. vista em PC e iPhone 7 simulado. Nenhuma pessoa mediu os 3 s
  9 Transições com som ............ menu e abas: 0,16 a 0,18 s com som, medidas em vídeo. Faltam as outras telas
 10 Morador reage e tem rotina .... visto em Play
 11 Fases do Chefe ................ fala, ritmo e arena mudam: visto em vídeo nos Chefes 1 e 3
 12 Texto curto com personalidade . todo texto tem os 2 idiomas: teste automático

TESTES
 1 hora de robô ................. 78 lutas, 0 erros, 0 presas, 60 fps (24/12). Memória SEM PROVA: o Studio estava minimizado e acumula telas sozinho; falta repetir
 Regras com o jogo ligado ........ 9 de 9 (cenário regras_vivas, 23/12)
 Unidade ......................... 56 passaram, 0 falharam (no servidor, em Play, 23/12)
 Grupo com clientes de verdade ... PASSARAM em 23/12: revanche_grupo (2), boss1_niveis nível 3 e 20 (2), saida_real (2), parado_e_saida (3), queda_levantar (4)
 Tela de grupo ................... vista com 3 e 4 clientes: ninguém tapa ninguém, estado de cada um no canto
 Relógio de verdade .............. Chefe 1, robô médio, só a carta inicial: 183 s e 18 turnos. O simulador dá 176 s e 19 turnos para o mesmo caso
 Robôs, 100 lutas ou mais por conta ✅ (simulado, com o código de luta de verdade; vitória por perfil novato/iniciante/médio/experiente)
     Criatura comum 100/100/100/100%, de 60 s a 21 s
     Chefe 1: 3/90/100/100%    Chefe 2: 0/8/76/100%    Chefe 3: 0/2/40/100% (primeira tentativa; a Garra ajuda nas seguintes)
     Chefe 3 em grupo: 2 médios 52%, 4 médios 77%, experiente com iniciante 99%
     Jornada do médio: Chefe 1 em 0,65 h, Chefe 2 em 1,2 h, Chefe 3 em 2,4 h, nível 20 em 7 h
     Esquivar sempre é o caminho mais seguro (90% no Chefe 3) e leva quase o dobro do tempo: aceito de propósito, ver DECISOES
 Save ............................ grava, volta, falha 2 vezes e tenta de novo, recusa outra sessão: PASSOU no modo de teste. DataStore de verdade: ✅ (simulado)
 Loja ............................ produto falso PASSOU (simulado). Continua DESLIGADA, sem produto de verdade
 1 hora de robô .................. ver HANDOFF (cenário "maratona")
 Volta final, 3 vezes, 3 robôs ... NÃO FEITA
 14 dias de design ............... começou em 23/12/2026
]]
return false
