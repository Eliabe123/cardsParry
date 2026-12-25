# Crítica mundo, 3ª rodada (código de `.obra/critica3_codigo`)

Provas: `mundo-1.jpg` (passeio, 11h47 a 11h49), `moradores-chuva-e-2h.jpg` e `morro-e-placa.jpg` (14h49 a 14h51), `primeira-vez-2.jpg` e leitura do código. Atalhos: `Controllers/` = StarterPlayer/StarterPlayerScripts/Controllers; `Map/` = ServerScriptService/Server/Map.

## Notas
| Linha | Nota | Prova | O que falta para o 9 |
| :-- | :-- | :-- | :-- |
| Morador reage, tem rotina e mania | 9 | Na chuva: Dona Brasa sentada com a caneca ao lado da forja (144953), Tito curvado sobre o caderno (145049), Mara sentada de olho fechado (114806). Às 2h, cada uma na porta de casa (145006, 145012). Trovão assusta quem está em pé (StoryController, `Bolt`). 10 falas de chegada por morador. | Nada que eu consiga provar. |
| Texto curto, com personalidade, nas duas línguas | 9 | Li todas as falas dos 3 moradores e dos 8 da estrada, quase todos os contratos e o caderno. "Antes disso, você é lenha", "Pilha: aperta a mão de todo mundo. Não aperte", "Eram só pedras. Boas pedras." O inglês é escrito, não traduzido ao pé da letra. | Sobra pequena: defeitos 5 e 6. |
| Luz: 4 horários e 3 climas | 8 | Dia (114738), tarde dourada (145102), brasa (114828), noite (114838): cada hora se reconhece. Neblina e poças na chuva (144924). Raio e trovão no código. | A chuva não tem gota visível (defeito 1). |
| 5 coisas se mexendo em cada região | 8,5 | Pelo código, todas passam de 5: por exemplo, na Toca há pó, raízes, olhos, capim e nuvens. Vaga-lumes na Campina (114841). Cata-ventos em posições diferentes em 114907, 114910 e 114912. | Na chuva, o que mais devia se mexer não aparece. Na Toca de noite, o escuro esconde o resto. |
| O mapa guia, cada região tem cara própria | 8 | Ruínas com portal aceso (114845), árvore-avó (114855), Campina com moinho, balanço e lampião. Placa legível de dia, de tarde e de noite (145057, 145102, 145106). | Defeitos 2, 3 e 4. |
| Som do ambiente | 8 | Só pelo código: vento dos dois lados, chuva, água, fogueira, grilo, assobio, cata-ventos, martelo e trovão com atraso de 1 a 3 s. | Falta gravação do mapa: `som-volta3.txt` só mede avisos de luta e volume geral. |
| Esta tela parece feita para este jogo | 8,5 | Vila de noite, ferreira com a caneca na chuva, "O Chefe que espere". | A subida do pico em 114907 ainda é metade gramado florido. |
| O que dá para tirar | 8,5 | As três sobras antigas saíram. | Tirar as duas da lista no fim. |

## Defeitos antigos
| Defeito | Hoje | Prova |
| :-- | :-- | :-- |
| mundo2-1 tempestade sem raio | sumiu no código | `WeatherController`: clarão de 0,08 s, trovão 1 a 3 s depois, mais fraco se mais longe; chuva de lado. Nenhuma foto de tempestade. |
| mundo2-2 subida do pico verde | melhorou | `World.biome` ganhou o segundo círculo; há neve no chão, árvore seca, trilha de pedra e neve que sobe. No começo da subida ainda há gramado com flor (114907). |
| mundo2-3 placas somem de noite | sumiu | 145106. Em `mundo-1.jpg` (114814) o poste ainda cortava "Campina"; no código a tábua já abraça o poste, e 145057 confirma. |
| mundo2-4 martelo mudo, Tito escrevendo na chuva | sumiu | `hammer()` e a tabela `WET` em StoryController; 144953 e 145049. O som não ouvi. |
| mundo2-5 Campina escura | sumiu | Lampião em 114831, vaga-lumes em 114841. Brilho médio do chão 62, contra 37 da Toca. |
| mundo2-6 textos que se contradizem | sumiu | "Tem um calor aqui que não é da forja"; "não posso subir de noite"; "Parry, só no último instante"; "High Stormcrown". Os 4 nomes do Focus mudaram. |
| mundo2-7 Mara contente falando da voz | sumiu | `say(ct.intro)`, `say(ct.search)`, `say(ct.hunt)`; `pose = "look"` em lagoa.intro e ruina.intro. Sem foto dessa conversa. |
| mundo2-8 lagoa sem respingo, nome misturado | sumiu | `WetGround`: respingo, anel e som dentro da margem. Faixa a 0,12; em 114817 a Pluma está sem nome enquanto a faixa aparece. |

## Defeitos novos

**1. A chuva não tem chuva (média).** Em nenhuma das fotos de chuva dá para ver gota: 144953, 144957, 145049, 145053, 114806. Era chuva mesmo, porque a caneca da Dona Brasa e a pose do Tito só existem nesse clima. O que se vê é neblina. Causa: `Controllers/WeatherController.luau`, em `C.start`: a gota é um ponto de 0,15, sem direção, com 45% de transparência, a 70 por segundo. **Conserto:** `rain.Orientation = Enum.ParticleOrientation.VelocityParallel`, `rain.Size = NumberSequence.new(0.7)`, `rain.Squash = NumberSequence.new(2.5)` e `rain.Transparency = NumberSequence.new(0.3)`. A gota vira risco e a tempestade passa a mostrar que cai de lado. A quantidade não muda. Conferir em foto e ajustar só o Size.

**2. A Toca Funda de noite é um buraco preto (média).** Em 114901, 67% do chão está quase preto (brilho abaixo de 35 em 255) e a média é 37. Mata: 97. Campina: 62. Ruínas: 57, com 18% de preto. A arte da toca existe (dentes, raízes, ossos) e some, no lugar do 2º Chefe. Os cristais têm luz de alcance 14 só na borda. **Conserto:** em `Map/Wilds.luau`, `M.burrow`, dois braseiros com a função `brazier` que já existe, a 20 passos do centro, nos ângulos 170 e 242, um de cada lado da trilha: `brazier(c, o + Vector3.new(math.cos(math.rad(a)) * 20, 0.6, math.sin(math.rad(a)) * 20), rgb(240, 140, 30))`.

**3. Não há placa onde a trilha do pico se separa (média).** O mapa tem 5 placas: 4 na vila e 1 na mata (`K.sign` em Village 186 a 189 e Wilds 226). "Pico da Tormenta" só aparece na vila. A bifurcação fica em (-35, -192), na porta do 1º Chefe, e ali nada diz que o caminho da esquerda leva ao pico. Quem está sem a seta desse Chefe não tem como saber. **Conserto:** no fim de `M.peak`: `K.sign(root, Vector3.new(-62, 0.4, -191), 75, { "Pico da Tormenta" })`. Fica a uns 4 passos da beira da trilha. A tradução já sai sozinha.

**4. O começo da subida ainda é jardim (pequena).** Em 114907, metade da tela é gramado vivo com flor lilás e árvore verde redonda, ao lado de pedra e neve. **Conserto sem mexer no sorteio do mapa:** em `Controllers/Flora.luau`, `plant`, depois de `local b = W.biome(x, z)`: `if b == "grass" and W.biome(x, z, 24) == "peak" then b = "peak" end`. A flor some e o capim fica cinza e ralo antes da pedra. A neve do ar já usa essa mesma folga de 24.

**5. Os três Chefes são anunciados com a mesma frase (pequena).** "Território de Chefe" (114901; `WorldHud.luau:156`) serve em qualquer jogo, e aparece no momento de maior expectativa do mapa. **Conserto:** campo `sub` em `W.Bosses`, usado ali. boss1: "Chefe · Ainda se ouve um martelo" / "Boss · You can still hear a hammer". boss2: "Chefe · Decore a saída" / "Boss · Memorize the way out". boss3: "Chefe · Segure o chapéu" / "Boss · Hold on to your hat".

**6. "Pele Dura" e "Pele Grossa" são duas coisas diferentes (pequena).** Uma é do Focus (+8% de vida, `Logic/Focus.luau:8`), a outra é a passiva do Tank (6% menos dano, `Configs/Cards.luau:81`). Em inglês também: Tough Skin e Thick Skin. A mesma carta pode ter as duas. **Conserto:** no Focus, "Dorme na Pedra" / "Sleeps on Rocks". No mesmo galho, "Dente Afiado" é o outro nome que serviria em qualquer jogo: "Morde Primeiro" / "Bites First".

**7. A dica da Elite aparece duas vezes, e uma não dá para ler (pequena).** Em 114856, "Finge e atrasa os golpes. Olhe bem!" está em letra cinza por cima do tronco e começa cortada na borda. O botão Lutar já mostra a mesma dica em fundo escuro (`Interact.luau`, `describe`, `el.tip`). **Conserto:** em `WorldController.luau`, não criar `v.tip`; ficam o nome colorido e a aura.

## Frases que serviriam em qualquer jogo
Nas falas dos moradores não achei nenhuma. Fora delas: "Território de Chefe", "Criaturas nível X", "Dente Afiado", "Mão Pesada", "Coração Firme", "Instinto" e a reserva "Um novo fio na teia das memórias esquecidas". "Criaturas nível X" pode ficar: é informação.

## O que dá para tirar
* A dica solta em cima da Elite (defeito 7).
* `Story.Narrator`: `accept`, `nat1`, `nat20` e `ready` nunca aparecem, porque os três contratos têm frase própria. Trocar por uma reserva curta só.

## O que não consegui ver
* O cume do Pico, a Fogueira da Mata, o ferreiro de pedra e a pipa de perto. `mundo-2.jpg` não é passeio: só tem lutas das 12h03 e 12h04.
* Tempestade: clarão, gota de lado e susto dos moradores.
* A neve do ar: o ponto de 114907 fica no começo dela e não distingo floco.
* Morador cochilando ou na fogueira, pessoa da estrada, fala de chegada e consequência do contrato em foto. Mundo em inglês: só pelo texto.
* Em 144957 a Mara está em pé na chuva. Pode ser só a chegada dela ao cais, por isso não acusei.
* Em 114803 um bloco verde cobre a tela: parece o instante depois do teletransporte, antes de a folha sumir. Também não acusei.
* Não ouvi nenhum som. Não medi quadros por segundo dos consertos.
