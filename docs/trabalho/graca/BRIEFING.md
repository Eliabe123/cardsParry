# Guia de quem constrói uma parte da graça

Para quem vai escrever uma parte nova (G2 em diante) numa cópia em disco. Leia inteiro antes da primeira linha de código. O desenho do que construir está em `DESENHO.md`; aqui está **como**.

## O porquê
O dono jogou e disse: *"tá bem xoxo... vazio... sem objetivo e graça"*. A meta é nunca passar 3 minutos sem novidade na primeira hora.
Cada coisa que você fizer tem de responder: **o que a pessoa quer neste minuto, e o que a surpreende?** Se a resposta for "mais uma tela de texto", refaça.
Vale a `docs/trabalho/REGUA.md`: antecipação, ação e resposta em tudo; som em tudo; forma além da cor; texto curto com voz e humor. Entre mais uma coisa e a mesma coisa melhor, escolha melhor.

## Onde você pode mexer
* **Só na sua cópia** (a pasta que o seu pedido diz). Nunca em `.obra/graca`, `copia-studio`, `src` ou em outra cópia.
* **Nunca use as ferramentas do Roblox Studio** (nada de `mcp__Roblox_Studio__*`). Quem cola no Studio é a sessão principal. O seu teste é a bancada.
* Nada de git, nada de instalar programa, nada de internet.
* Arquivo novo à vontade. Em arquivo que já existe, mude o mínimo e só o que a sua parte pede: outras partes estão sendo escritas ao mesmo tempo e tudo vai ser juntado.

## Como o jogo é montado
Roblox, Luau, mundo 3D em blocos com personagens 2D em pixel (billboard), luta por turnos com Parry. Estrutura:
* `ReplicatedStorage/Shared/Configs/*`: dados e textos. `Shared/Logic/*`: contas puras, sem nada do Roblox (são testadas fora do Studio).
* `ServerScriptService/Server/Core/*` e `Server/Plugins/*`: cada módulo da pasta carrega **sozinho** (`init` e depois `start`, se existirem).
* `StarterPlayer/StarterPlayerScripts/Controllers/*`: idem no cliente (`start`). `Lib/*`: peças de tela.
* O mapa é construído pelo servidor em `Server/Map/*` (peças em `Kit.luau`); chão em `Map/Ground.luau` (`Ground.y`, `Ground.free`, `Ground.near`, `Ground.step`).
* Geografia: `Configs/World.luau`. Pedido e aviso de rede: `Core/NetworkRouter` (`Router.declare`, `Router.register(nome, {limit, flag, validate, handler})`, `Router.send(nome, pl, dados)`), no cliente `Shared/NetClient` (`Net.fire`, `Net.on`).
* Save: `Core/DataService` (`Data.slot(pl)`, `Data.account(pl)`, `Data.gold(pl, n, motivo)`, `Data.addMaterial(pl, elemento, n)`, `Data.touch(pl)`, `Data.push`). Campo novo entra em `Logic/PlayerSchema.luau` no `newSlot` (o `fillDefaults` completa os saves antigos) e em `tidySlot` se for lista. Nada se apaga.
* Chave de cada mecânica: `Configs/Flags.luau`; confira com `Flags.isOn("Nome")` no servidor e no cliente.
* **O melhor modelo para copiar**: `Plugins/RoadService.luau` + `Controllers/RoadFolk.luau` (pessoa que aparece só para um jogador) e `Plugins/LumeService.luau` + `Controllers/LumeController.luau` (coisa que cada um vê do seu jeito).

## Regras que não se quebram
1. **O servidor decide** prêmio, dano, o que já foi pego e se pode. Todo pedido confere: tipo do dado, distância, se não está em luta (`pl:GetAttribute("InBattle")`), se já não foi feito. Falhou, não acontece nada. Pedido repetido nunca paga duas vezes.
2. Nada de dinheiro de verdade, nada sorteado por compra.
3. Textos sempre em `{ pt = , en = }`, lidos com `Text.pick`. Frases curtas, com voz. O herói não tem gênero: nunca "bem-vindo", "pronto", "ele/ela" para quem joga.
4. Toque de 44 no mínimo. Letra de 11 para cima. Funciona em 666×374 (celular). Nada de clarão mais de 3 vezes por segundo; respeite `Data.settings().reducedFlash` e `Sense.less()` ("Menos efeitos").
5. Todo aviso tem forma e som, além da cor.
6. Desempenho: 30 quadros no celular. Nada de laço por quadro em coisa longe; confira distância a cada 0,25 s ou mais; desenhe só o que está a menos de uns 120 passos e destrua ao sair. Peças do cliente: `Anchored`, sem colisão, sem `CanQuery`, sem sombra.
7. **Nunca use tabela de chave fraca (`__mode`) com peça do Roblox**: a anotação some com a peça viva. Tabela comum e limpeza à mão.
8. O mundo é carregado aos pedaços (`StreamingEnabled`): a peça do servidor pode sumir e voltar. Use etiquetas (`CollectionService`) com sinal de entrada e saída.
9. Botão no mundo é `ProximityPrompt` com `Style = Custom`, `RequiresLineOfSight = false` e os atributos `Pt`, `En`, `SubPt`, `SubEn`, `Tint` (e `At` se o aviso deve aparecer em outro lugar): quem desenha é `Controllers/Interact.luau`.
10. Quem ocupa a tela marca o atributo certo em `LocalPlayer`: `Cinema` (filme), `Dialog` (cena ou conversa). Antes de aparecer com qualquer coisa, respeite `InBattle`, `Arena`, `Cinema`, `Dialog`, `MenuOpen`, `Telling`, `Naming`.

## Peças prontas do cliente
* `Lib/UI` (`gui`, `frame`, `panel`, `label`, `button`, `px`, `tween`, `toast`, `enter`, `leave`, `show`, `scaleToFit(gui, 820, 400)`), `Lib/Icons` (`put`), `Lib/Sfx` (`play(nome, variação, volume, tom)`; nomes no arquivo), `Lib/PixelFx` (`burst`, `ring`, `slash`, `bolt`, `dust`), `Lib/PixelFlame` (`attach`, `ui`), `Lib/Balloon` (`say(peça, texto, {lift, pitch, color, hold})`), `Lib/SpriteAnimator` (`billboard(peça, {kind="creature", species=} ou {kind="trainer", appearance=}, tamanho, altura)`, `:play("wave")`), `Lib/WorldPoses`.
* `Controllers/CutsceneController.scene{...}` (cena com faixas pretas; exemplo em `LumeController.ceremony`), `Controllers/WorldCamera.show(pos, dist, yaw, star)` e `.back()`.
* `Controllers/PavioController` e `Configs/Pavio.luau`: o companheiro que comenta. Gatilho novo entra na lista do Config.
* `Controllers/WorldHud.luau`: painel do objetivo e avisos do mapa.
* Som novo não dá para gravar daqui: combine os que existem mudando tom e volume.

## Como testar (bancada, fora do Studio)
```
bash /c/cardsParry/ferramentas/confere.sh C:/cardsParry/.obra/<sua cópia>        # sintaxe e nomes; tem de dar 0 erros
cd /c/cardsParry/.obra/<sua cópia>/bancada
~/.rokit/tool-storage/lune-org/lune/0.11.2/lune.exe run <teste>                   # um teste
bash /c/cardsParry/ferramentas/bancada_toda.sh /c/cardsParry/.obra/<sua cópia> <testes...>   # vários, em paralelo
```
* Servidor de mentira: `bancada/servidor.luau` (veja `G1_jornada.luau`, `c_dados.luau`). Telas de mentira: `bancada/telas.luau` (veja `G1_tela.luau`). Mapa de verdade montado fora do Studio: veja `G1_mapa.luau`.
* `telas.luau` só liga os controladores da lista dele: o seu precisa entrar lá.
* Escreva o **seu** teste, com o nome da parte (`G2_...`), cobrindo: o caminho feliz; pedir duas vezes; pedir de longe; pedir no meio da luta; pedir com dado estragado; chave desligada; save antigo sem o campo; e a tela: aparece, reage, some.
* Rode também os que já existem e tocam no que você mudou. Todos têm de passar.
* **Nunca escreva que um teste passou sem ter rodado.**

## Estilo do código
`--!strict`. Cabeçalho de 1 a 4 linhas em português dizendo o que o arquivo faz e quem conversa com ele. Comentário curto só onde o porquê não é óbvio. Linhas compactas, como as dos arquivos vizinhos. Nomes de função e variável em inglês, comentários em português. Números que alguém vai querer mudar ficam no Config, com comentário.

## O que entregar
Os arquivos na sua cópia e um relatório curto: arquivos novos; arquivos mudados e o porquê de cada mudança; como ver no jogo (um cenário novo em `Server/Tests/Scenarios.luau`, com nome, que deixa a pessoa a um passo de cada situação); testes rodados e o resultado deles; o que você **não** conseguiu conferir; dúvidas e decisões que tomou.
