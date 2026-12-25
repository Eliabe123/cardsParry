--[[
HANDOFF (reescrito em 24/12/2026; as versões antigas estão no git)

ONDE ESTÁ TUDO
 Jogo: este Studio (place cardsParry). Cópia dos scripts: C:\cardsParry\copia-studio, git na branch auto. C:\cardsParry\src é antigo: NÃO ligar o Rojo.
 Trabalho novo se faz em C:\cardsParry\.obra\fundacao (git próprio), testa na bancada, e só então vem para cá. Passo a passo em docs/trabalho/OBRAS-ESTADO.md.
 Arte: tudo é desenhado por código em ReplicatedStorage.Shared (Pixel, SpriteGen) e StarterPlayerScripts.Lib. Fontes dos desenhos: C:\cardsParry\arte\sprites.
 Som: partituras em StarterPlayerScripts.Lib.Songs, tocadas por Controllers.Music; som do lugar em Controllers.Ambience.
 Ícone e capas: C:\cardsParry\arte\divulgacao.

COMO TESTAR
 Bancada (sem Studio): bash ferramentas/bancada_toda.sh <pasta do código>. Roda o servidor e as telas de verdade num relógio falso. Cada teste explica na 2ª linha o que confere.
 Simulador de lutas: ferramentas/simula (rapido, jornada, estrategias, grupo, diario, comum, sequencia).
 Unidade: no SERVIDOR, durante o Play. No modo Edit o require guarda módulo velho e dá resultado errado.
 Em Play, pelo atributo DevRun do ReplicatedStorage: chefe (FxBoss), joga (FxP, FxThink), rich, nivel (FxLevel), regras_vivas, maratona (FxMin), volta (FxVoltaRobos, FxVoltaMin) e os outros de Tests.Scenarios.
 Grupo com janelas de verdade: StudioTestService:ExecuteMultiplayerTestAsync com os roteiros de ServerStorage.cardsParry.CenariosDeGrupo.
 NÃO DEIXAR O STUDIO MINIMIZADO em teste longo: ele monta as telas, não mostra e guarda tudo (+154 MB por minuto). Atrás das outras janelas pode.

COMEÇO DOS 14 DIAS DE DESIGN: 23/12/2026 (plano e andamento em docs/trabalho/DESIGN-14-DIAS.md).

PRONTO
 A Parte 1 do ROADMAP inteira, menos o que é só do dono (tabela no começo de docs/trabalho/ROADMAP.md). As duas revisões de código (docs/trabalho/REVISAO-CODIGO.md).

AGORA (24/12, 22h35)
 Volta final com os 3 robôs rodando em Play desde as 22h20 (cenário volta). Leva umas 3 horas. Resultado em ReplicatedStorage:GetAttribute("FxVolta"), no servidor. Não parar o Play antes.
 O código do Studio é igual ao de copia-studio (soma geral 514838611) e está salvo na versão 231. 133 testes de unidade passam.

FALTA (ordem)
 0. Conferir no jogo a lista do fim de docs/trabalho/OBRAS-ESTADO.md. Já vistos: abertura, primeira luta, virada de fase, Domínio.
 1. Volta final 3 vezes, do zero ao último Chefe, com os 3 robôs, no código final. Mais 1 hora de robô.
 2. Fechar o plano de design linha por linha da RÉGUA, com prova.
 3. Nota da outra IA. O CODEX nunca apareceu; depois de 3 dias sem ele (26/12), o CLAUDE revisa em sessão nova e anota.

NÃO DÁ PARA PROVAR AQUI
 Save no DataStore de verdade (o Studio não tem acesso liberado), celular de verdade, ouvido humano para o som, gente de verdade achando divertido. O que fazer na hora de publicar: docs/trabalho/OPERACAO.md.
]]
return true
