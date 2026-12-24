--[[
HANDOFF (reescrito em 23/12/2026; a versão antiga está no git, commit ed0f2e0)

ONDE ESTÁ TUDO
 Jogo: este Studio (place cardsParry). Cópia dos scripts: C:\cardsParry\copia-studio, git na branch auto. C:\cardsParry\src é antigo: NÃO ligar o Rojo.
 Arte: tudo é desenhado por código em ReplicatedStorage.Shared (Pixel, SpriteGen) e StarterPlayerScripts.Lib. Fontes dos desenhos: C:\cardsParry\arte\sprites.
 Copiar para o disco: módulo Exportador, f(N,"delta") para cada parte, depois ferramentas/commit_delta.sh, depois f(0,"marca").
 Simulador de lutas (sem Studio): C:\cardsParry\ferramentas\simula, roda o CombatService de verdade com robôs.
 Provas que dá para repetir em Play: ServerScriptService.Server.Tests.Scenarios, pelo atributo DevRun do ReplicatedStorage.
   chefe (FxBoss) começa a luta como o jogador; joga (FxP, FxThink) joga até o fim em tempo real; fx_lose, fx_break, fx_od, fx_status, fx_hp, nivel (FxLevel), rich.
   regras_vivas confere 9 regras com o jogo ligado; maratona (FxMin) deixa o robô jogando sozinho e escreve em FxMaratona.
 Som: partituras em StarterPlayerScripts.Lib.Songs, tocadas por Controllers.Music (afinação medida com AudioAnalyzer); som do lugar em Controllers.Ambience.
 Ícone e capas: C:\cardsParry\arte\divulgacao.
 Testes de unidade: rodar no SERVIDOR durante o Play. No modo Edit o require guarda módulo velho e dá resultado errado.

COMEÇO DOS 14 DIAS DE DESIGN: 23/12/2026 (plano em docs/trabalho/DESIGN-14-DIAS.md).

PRONTO E VISTO EM PLAY
 Luta inteira (turno, Mira, técnica com QTE, defesa, Break, captura, Overdrive, 3 fases por Chefe), 20 cartas, 3 Chefes com covil próprio, mapa em blocos, 3 moradores,
 contratos com finais que mudam o mapa, fogueira, talentos, relíquias, Focus, fusão, Álbum, Elites, Memória do Dia, grupo de 1 a 4, abertura, primeira luta com professor,
 português e inglês, controle, celular simulado. Garra e revanche na hora contra Chefe.

FALTA (ordem)
 0. NÃO DEIXAR O STUDIO MINIMIZADO em teste longo. Minimizado, ele monta as telas, não mostra e guarda tudo: 1 hora de robô (24/12, 0h34) levou a memória a 33 GB.
    Não é o jogo: no modo Edit, 120 quadros vazios fazem o mesmo (+154 MB/min). Ao abrir a janela caiu para 7 GB na hora. Atrás das outras janelas pode; minimizado não.
 1. Repetir a 1 hora de robô (maratona, FxMin 62) com a janela aberta, medindo Stats:GetMemoryUsageMbForTag(Internal). A primeira deu 78 lutas, 0 erros, 0 presas, 60 fps.
 1b. Rodar o cenário de grupo primeiro_turno e o cenário volta (robô do perfil zerado ao último Chefe; escrito, nunca rodado).
 2. Volta final 3 vezes, do zero ao último Chefe, com os 3 robôs. 1 hora de robô ligada.
 3. Fechar o plano de design linha por linha da RÉGUA, com prova.
 4. Nota da outra IA. O CODEX nunca apareceu; depois de 3 dias sem ele (26/12), o CLAUDE revisa em sessão nova e anota.

NÃO DÁ PARA PROVAR AQUI
 Save no DataStore de verdade (o Studio não tem acesso liberado), celular de verdade, ouvido humano para o som, gente de verdade achando divertido.
]]
return true
