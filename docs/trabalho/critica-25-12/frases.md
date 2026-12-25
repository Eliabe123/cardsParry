# Frases prontas para colar (mundo)

Só textos e dados. Cada bloco diz o arquivo, a chave, o que está hoje e o que entra, nas duas línguas.
Regra usada: mesmo tamanho ou menor, e na voz de quem fala. Mara: calma, água, espera. Tito: criança, caderno, barulho. Dona Brasa: seca, ferro, sopa.

## 1. Frases que serviriam em qualquer jogo

| Arquivo, chave | Hoje (pt / en) | Entra (pt / en) |
| :--- | :--- | :--- |
| `Controllers/IntroController:149` | Bem-vindo à Vila do Lume! Siga a seta: alguém precisa de você. / Welcome to Ember Village! Follow the arrow: someone needs you. | Vila do Lume. Siga a seta: a Mara trouxe duas varas hoje. / Ember Village. Follow the arrow: Mara brought two rods today. |
| `Controllers/IntroController:416` | Você é um Treinador. Proteja-os. / You are a Trainer. Protect them. | Você é Treinador. Lembre deles. / You are a Trainer. Remember them. (fecha com os Créditos: "Obrigado por lembrar deles") |
| `Story.Cutscenes.boss1[1]` | Nas ruínas, um calor que não passa há séculos. / In the ruins, a heat that has not faded in centuries. | A forja apagou. O calor não: mudou de lugar. / The forge went out. The heat did not: it moved. |
| `Story.Cutscenes.boss2[2]` | Algo antigo dorme sobre os nomes esquecidos. / Something ancient sleeps atop the forgotten names. | Ela dorme em cima dos nomes. Por isso ninguém acha. / It sleeps on top of the names. That's why nobody finds them. |
| `Story.Cutscenes.boss3[1]` | No pico, o céu inteiro prende a respiração. / On the peak, the whole sky holds its breath. | No pico, até a neve cai para cima. / On the peak, even the snow falls upward. (a lagoa já "prende a respiração" no 20) |
| `Gear.Weapons.crossbow.desc` | Tiro firme e certeiro. / Steady, accurate shot. | Chuta o ombro. O alvo sofre mais. / Kicks your shoulder. The target has it worse. |
| `Gear.Weapons.sling.desc` | Tiros leves que quebram a Postura e prolongam estados. / Light shots that break Posture and prolong statuses. | Pedrinha chata: gasta a Postura e estica os estados. / Annoying pebbles: wear Posture, stretch statuses. |
| `Gear.Weapons.bow.desc` | Equilibrado, com ataque básico forte. / Balanced, with a strong basic attack. | Bate melhor de perto. O arco, sim. / Hits best up close. Yes, the bow. |
| `WorldHud:101` título | Precisam de você / Someone needs you | `ct.hook` (abaixo) |
| `WorldHud:117` e `121` título | Fique mais forte / Grow stronger | O Chefe não tem pressa / The Boss can wait |
| `StoryService:133` botão | Aceitar contrato / Accept contract | `ct.yes` (abaixo), com "Aceitar contrato" na 2ª linha pequena |
| `Story/Friend:36` botão | Posso ajudar em algo? / Can I help with something? | `npc.offer` (abaixo) |
| `Story.Narrator.ready` | Você sabe o bastante. Agora é decidir. / You know enough. Now to decide. | `ct.enough` (abaixo) |
| `StoryService:36` FAILED | Falhou. Outro caminho se abre: a luta. / It failed. Another path opens: the fight. | `ct.failed` (abaixo) |
| `StoryService:138` | (Volte no nível 3.) / (Come back at level 3.) | `npc.soonLevel` (abaixo) |
| `Focus` 12 | Golpe Forte / Heavy Strike | Mão Pesada / Heavy Hand |
| `Focus` 22 Tank a, b | Bastião Eterno, Terremoto de Aço / Eternal Bastion, Steel Quake | Daqui Não Passa, Bigorna que Cai / Not Past Me, Falling Anvil |
| `Focus` 23 Duelist a, b | Guarda de Mil Lâminas, Dança Final / Thousand-Blade Guard, Last Dance | Nem um Arranhão, Até o Último Passo / Not a Scratch, To the Last Step |
| `Focus` 24 Mage a, b | Véu dos Elementos, Cataclismo / Veil of Elements, Cataclysm | Manto de Cinco Cores, Tudo de Uma Vez / Five-Color Cloak, All at Once |
| `Focus` 25 Support b | Hino de Guerra / War Hymn | Canto de Fogueira / Campfire Song |
| `Focus` 26 Trapper b | Laço Derradeiro / Final Snare | Último Nó / Last Knot |

Campos novos em `Story.Contracts`:

```lua
-- lagoa
hook = { pt = "A lagoa está chamando", en = "The pond is calling" },
yes = { pt = "Vou ouvir essa voz", en = "I'll listen to that voice" },
enough = { pt = "Três pistas, uma sede só. Mara espera a sua palavra.", en = "Three clues, one thirst. Mara awaits your word." },
failed = { pt = "A água não acreditou em você. O Eco subiu.", en = "The water didn't believe you. The Echo rose." },
-- vento
hook = { pt = "O vento disse um nome", en = "The wind said a name" },
yes = { pt = "Eu acredito em você", en = "I believe you" },
enough = { pt = "Pena, garra e sino: alguém ficou esperando. Conte ao Tito.", en = "Feather, claw, bell: someone kept waiting. Tell Tito." },
failed = { pt = "O sino tocou torto. O vento não gostou.", en = "The bell rang wrong. The wind didn't like it." },
-- ruina
hook = { pt = "A forja apagou", en = "The forge went out" },
yes = { pt = "Já vou. Com casaco", en = "On my way. With a coat" },
enough = { pt = "Cinza, papel, metal: ele ainda está de guarda. Diga à Dona Brasa.", en = "Ash, paper, metal: it's still on guard. Tell Dona Brasa." },
failed = { pt = "Nome errado. A armadura se levantou.", en = "Wrong name. The armor stood up." },
```

Campos novos em `Story.Npcs`:

```lua
-- mara
offer = { pt = "Quer companhia?", en = "Want some company?" },
-- tito
offer = { pt = "Que caderno é esse?", en = "What's that notebook?" },
soonLevel = { pt = "Só conto para nível %d. Regra do caderno!", en = "I only tell level %d and up. Notebook rule!" },
-- brasa
offer = { pt = "A forja está bem?", en = "Is the forge all right?" },
soonLevel = { pt = "Volta no nível %d. Antes disso, você é lenha.", en = "Come back at level %d. Before that, you're kindling." },
```

## 2. A fala de chegada muda com o que aconteceu (`Story.Npcs[...].hello`)

Ordem de escolha: `lost`, `boss3`, `boss2`, `boss1`, `storm`, `rain`, `front`, `home`, `fire`, `lv10`. Vale a primeira que serve e que não foi a última dita.

```lua
-- mara
hello = {
	lost = { pt = "Luta perdida, né? Senta. Peixe grande escapa duas vezes e depois cansa.", en = "Lost one, huh? Sit. A big fish slips away twice, then it tires." },
	boss1 = { pt = "A água esquentou na hora em que o Forjão caiu. Foi você, né?", en = "The water warmed the moment the Forgehorn fell. That was you, right?" },
	boss2 = { pt = "Você saiu da toca. Lembrou do caminho. Quase ninguém lembra.", en = "You left the burrow. You remembered the way. Hardly anyone does." },
	boss3 = { pt = "O vento parou e a lagoa virou espelho. Vi as duas varas. Vi você.", en = "The wind stopped and the pond became a mirror. I saw both rods. I saw you." },
	storm = { pt = "Trovão espanta peixe. Eu não sou peixe. Fico.", en = "Thunder scares fish. I'm not a fish. I'm staying." },
	rain = { pt = "Chuva na lagoa é conversa. Escuta um pouco que dá para entender.", en = "Rain on the pond is talk. Listen a while and it makes sense." },
	front = { element = "Water", pt = "Essa aí olha para a lagoa do jeito que eu olho. Deixa ela molhar o pé?", en = "That one looks at the pond the way I do. Let it dip a foot?" },
	home = { pt = "Não dormi. A água parou de fazer barulho, e eu reparo nessas coisas.", en = "Couldn't sleep. The water went quiet, and I notice these things." },
	fire = { pt = "De noite eu sento aqui. O lugar do lado está guardado.", en = "At night I sit here. The spot beside me is taken." },
	lv10 = { pt = "Você chegou aqui sem saber segurar a vara. Olha só agora.", en = "You got here not knowing how to hold a rod. Look at you now." },
},
-- tito
hello = {
	lost = { pt = "Perdeu? Eu não anotei. Juro! Vai de novo que essa eu anoto.", en = "You lost? I didn't write it down. Promise! Go again and I'll write that one." },
	boss1 = { pt = "VOCÊ DERRUBOU O FORJÃO? Faz o barulho! O barulho dele caindo!", en = "YOU BEAT THE FORGEHORN? Do the noise! The noise it made falling!" },
	boss2 = { pt = "Você entrou na toca E SAIU? Página inteira. Só sua.", en = "You went in the burrow AND CAME OUT? Full page. All yours." },
	boss3 = { pt = "O vento falou o SEU nome! Bem alto! Todo mundo ouviu!", en = "The wind said YOUR name! Out loud! Everybody heard!" },
	storm = { pt = "Contei o trovão: três segundos! Quer dizer que está... perto. Ai.", en = "I counted the thunder: three seconds! That means it's... close. Uh-oh." },
	rain = { pt = "O caderno está embaixo da camisa. Eu molho, ele não!", en = "My notebook's under my shirt. I get wet, it doesn't!" },
	front = { element = "Wind", pt = "Ela mexe até sem vento! Já anotei. Duas vezes.", en = "It moves even with no wind! Wrote it down. Twice." },
	home = { pt = "Shhh! Eu estou dormindo. Se perguntarem, eu estou dormindo!", en = "Shhh! I'm asleep. If anyone asks, I'm asleep!" },
	fire = { pt = "Só posso ficar até o fogo baixar. Então não deixa ele baixar!", en = "I can stay until the fire burns low. So don't let it!" },
	lv10 = { pt = "Nível DEZ? Eu conheço gente importante!", en = "Level TEN? I know important people!" },
},
-- brasa
hello = {
	lost = { pt = "Entortou. Ferro que entorta volta pro fogo. Vai.", en = "You bent. Bent iron goes back in the fire. Go." },
	boss1 = { pt = "O velho Forjão descansou. Trinta anos ouvindo ele bater. Vou estranhar.", en = "The old Forgehorn's at rest. Thirty years hearing it pound. I'll miss the racket." },
	boss2 = { pt = "Tem terra da toca na sua bota. Limpa. Depois me conta.", en = "There's burrow dirt on your boots. Wipe them. Then tell me." },
	boss3 = { pt = "O vento parou. A forja puxa melhor. Não é choro, é fumaça.", en = "The wind's down. The forge draws better. I'm not crying, it's smoke." },
	storm = { pt = "Esse trovão bate fora do ritmo. Amador.", en = "That thunder's off the beat. Amateur." },
	rain = { pt = "Chuva e forja não se dão. Eu fico do lado da forja.", en = "Rain and forges don't get along. I side with the forge." },
	front = { element = "Fire", pt = "Chama boa, essa sua. Encosta na forja. Ela gosta de visita.", en = "Good flame you've got. Park it by the forge. It likes company." },
	home = { pt = "Essa hora e eu pensando numa espada. Vai dormir você.", en = "This late, and I'm up thinking about a sword. You go sleep." },
	fire = { pt = "Sobrou sopa. Sobra todo dia. Não pergunta. Come.", en = "There's soup left. There's always soup left. Don't ask. Eat." },
	lv10 = { pt = "Dez níveis e a bota ainda desamarrada. Amarra.", en = "Ten levels and your boot's still untied. Tie it." },
},
```

`boss1`, `boss2` e `boss3` são ditas uma vez só cada (guardar em `f.said`); as outras podem repetir, nunca duas vezes seguidas.

## 3. Voz trocada no português: nos contratos a Mara e a Dona Brasa falam "Olhe, Vá, Leve"; nos pedidos falam "Olha, Vai, Leva". Fica tudo como nos pedidos (o inglês não muda)

| Chave | Entra |
| :--- | :--- |
| `lagoa.search` | Achou alguma coisa? Olha na margem, nas redes e no cais. |
| `lagoa.hunt` | Ela está perto da água. Vai com calma, por favor. |
| `lagoa.endings.capture.after` | Ela está com você, né? Não deixa ela passar sede. |
| `ruina.intro` | A forja das ruínas apagou. Séculos acesa, e apagou. Vai lá e me diz por quê. Leva um casaco. |
| `ruina.search` | E a forja? Cinza, papel e metal não mentem. Olha direito. |
| `ruina.ready` | Hm. Um guardião sem ninguém para lembrar dele. Decide você. Eu aceito. |
| `ruina.ready.past.ferreiro` | Colega de ofício. Você sabe o que é guardar um fogo sem companhia. Decide. Eu aceito. |
| `ruina.ready.past.cacador` | Quem caça derruba ou poupa. Eu só bato ferro. Decide você. Eu aceito. |
| `ruina.ready.past.pescador` | Hm. Você sabe esperar. Ele esperou séculos. Decide você. Eu aceito. |
| `ruina.hunt` | Ele está de pé nas ruínas. Bate firme. Ou fala firme. |
| `ruina.endings.capture.after` | Forja fria, guardião passeando com você. Cuida dele. Metal também sente. |

## 4. Cada carta com as suas duas técnicas (`Cards.luau`)

Hoje os nomes vêm da classe: 10 nomes para 20 cartas. Só o nome muda; `id`, AP, força e tipo ficam.

```lua
local techNames: { [string]: { string } } = { -- pt, en da 1ª; pt, en da 2ª
	brasinha = { "Rabo de Fogo", "Fire Tail", "Dois Botes", "Twin Pounce" },
	fagulha = { "Pingo de Cera", "Wax Drip", "Chapéu em Chamas", "Hat Ablaze" },
	forjao = { "Porta de Fornalha", "Furnace Door", "Bigorna Solta", "Loose Anvil" },
	lume = { "Luz de Cabeceira", "Night Light", "Pavio Novo", "Fresh Wick" },
	gotinha = { "Florete d'Água", "Water Foil", "Pingo Duplo", "Double Drip" },
	maresia = { "Sal no Olho", "Salt in the Eye", "Onda Comprida", "Long Wave" },
	bolha = { "Bolha de Colo", "Cuddle Bubble", "Riso Solto", "Loose Giggle" },
	anzol = { "Isca Falsa", "Fake Bait", "Puxão", "Big Tug" },
	zunido = { "Fio de Ferrão", "Stinger Wire", "Zum!", "Bzzt!" },
	pedraio = { "Para-raios", "Lightning Rod", "Pedra que Corre", "Rolling Bolt" },
	chispa = { "Choque de Meia", "Sock Shock", "Cinco Pontas", "Five Points" },
	pilha = { "Recarga", "Recharge", "Carga Extra", "Extra Charge" },
	pluma = { "Pena Afiada", "Sharp Quill", "Bica e Volta", "Peck and Back" },
	rajada = { "Brisa Mansa", "Soft Breeze", "Vento nas Costas", "Wind at Your Back" },
	redemunho = { "Olho do Funil", "Funnel's Eye", "Devolve Tudo", "Spit It Back" },
	ventania = { "Juba de Nuvem", "Cloud Mane", "Galhada", "Antler Charge" },
	cascalho = { "Casco Fechado", "Shut Shell", "Ladeira Abaixo", "Downhill" },
	raiz = { "Espinho", "Thorn", "Raiz Dupla", "Twin Root" },
	geodo = { "Caco de Cristal", "Crystal Shard", "Racha ao Meio", "Crack Open" },
	tocaia = { "Chão Falso", "False Floor", "Bocada", "Big Gulp" },
}
-- no laço: local tn = techNames[id]; name = { pt = tn[k * 2 - 1], en = tn[k * 2] }  (k = 1 ou 2)
```

## 5. Caderno do Tito: uma linha por criatura no Álbum (aparece depois da 1ª captura)

```lua
local notes: { [string]: { pt: string, en: string } } = {
	brasinha = { pt = "Dorme enrolada no próprio rabo. Já queimou três tapetes.", en = "Sleeps curled in its own tail. Three rugs burned so far." },
	fagulha = { pt = "O chapéu derrete quando ela mente. Derrete muito.", en = "Its hat melts when it lies. It melts a lot." },
	forjao = { pt = "Ronca igual martelo. Dona Brasa diz que é música.", en = "Snores like a hammer. Dona Brasa calls it music." },
	lume = { pt = "Tem medo do escuro. Por isso nunca apaga.", en = "Afraid of the dark. That's why it never goes out." },
	gotinha = { pt = "Duela com poça. Perde às vezes.", en = "Duels puddles. Sometimes loses." },
	maresia = { pt = "Se você cheirar sal, ela já passou.", en = "If you smell salt, it already went by." },
	bolha = { pt = "Solta bolha quando está feliz. A Mara chorou. De feliz também.", en = "Blows bubbles when happy. Mara cried. Also from happy." },
	anzol = { pt = "Pesca a si mesmo quando está com tédio.", en = "Fishes for itself when it's bored." },
	zunido = { pt = "Sabe zunir meu nome. O da minha mãe não.", en = "Can hum my name. Not my mom's, though." },
	pedraio = { pt = "Levou um raio e gostou. Agora espera outro.", en = "Got hit by lightning and liked it. Now it waits for more." },
	chispa = { pt = "Fica de cabelo em pé. É tudo cabelo em pé.", en = "Its hair stands on end. It's all hair on end." },
	pilha = { pt = "Aperta a mão de todo mundo. Não aperte.", en = "Shakes everyone's hand. Don't." },
	pluma = { pt = "Cumprimenta antes do duelo. Depois não tem piedade.", en = "Bows before a duel. Then shows no mercy." },
	rajada = { pt = "Dormia no chapéu do meu avô. Ainda procura o chapéu.", en = "Used to sleep in Grandpa's hat. Still looks for the hat." },
	redemunho = { pt = "Engoliu meu lápis. Devolveu apontado.", en = "Swallowed my pencil. Gave it back sharpened." },
	ventania = { pt = "Quando ela passa, a página vira sozinha.", en = "When it goes by, the page turns by itself." },
	cascalho = { pt = "Apostei corrida. Empatamos. Eu parei para lanchar.", en = "We raced. We tied. I stopped for a snack." },
	raiz = { pt = "Se puxar, grita. Se não puxar, também.", en = "Pull it and it screams. Don't pull it, same." },
	geodo = { pt = "Só se abre à noite. Eu também só conto segredo à noite.", en = "Only opens up at night. I only tell secrets at night too." },
	tocaia = { pt = "Desenhei de longe. Bem de longe. De casa.", en = "Drew it from far away. Very far. From home." },
}
-- MenuAlbum, detail(), logo depois de RITMO DOS GOLPES:
-- if got > 0 then K.fact(l, "star", L("CADERNO DO TITO", "TITO'S NOTEBOOK"), nm(Cards.Notes[id])) end
-- e no fim de Cards.luau: Notes = notes, dentro da tabela C
```

## 6. Chefes: ritmo próprio por fase, e o golpe novo mostrado antes de cobrar (`Enemies.luau`)

Respeita os testes de hoje: combos do Chefe 1 com 2 a 4 golpes, do 2 com 3 a 5, do 3 com 4 a 6, pausa mínima de 500 ms, todo combo usado. `first` fica fora da lista `combos` para o teste de tamanho não contar.

```lua
-- boss1: pausa longa, depois golpe segurado, depois martelo sem pausa
-- combo 6: { gap = 500, Normal } x4
phases = {
	{ below = 1.0, combos = { 1, 2 } },
	{ below = 0.66, combos = { 4, 5 }, first = { { gap = 900, kind = "Normal" }, { gap = 1000, kind = "Delayed", delay = 350 } }, line = { pt = "A fornalha puxa o ar!", en = "The furnace draws a breath!" } },
	{ below = 0.33, combos = { 3, 6 }, first = { { gap = 500, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 500, kind = "Normal" } }, line = -- a de hoje } },
}
-- boss2: fintas, depois passo duplo (dois colados, silêncio, dois colados), depois bote que acelera
-- combo 2: N 700, N 500, N 1500, N 500
-- combo 6: N 700, N 500, Special 1500
-- combo 3: N 900, N 700, N 550, N 500, Special 900
-- combo 7: N 900 fake 450, N 500, N 500, Delayed 900 delay 420, Special 900
phases = {
	{ below = 1.0, combos = { 1, 4, 5 }, first = { { gap = 800, kind = "Normal" }, { gap = 900, kind = "Normal", fake = 450 } } },
	{ below = 0.66, combos = { 2, 6 }, first = { { gap = 700, kind = "Normal" }, { gap = 1500, kind = "Special" } }, line = -- a de hoje },
	{ below = 0.33, combos = { 3, 7 }, first = { { gap = 900, kind = "Normal" }, { gap = 700, kind = "Normal" }, { gap = 550, kind = "Normal" } }, line = -- a de hoje },
}
-- boss3: vento que finge, depois rajada (três colados, silêncio), depois o olho (um golpe, silêncio de 2 s, cinco colados)
-- combo 5: N 600, N 500, N 500, N 1500, N 500
-- combo 6: N 600, N 500, N 500, Special 1500, N 500
-- combo 3: N 600, N 500, N 500, N 500, Delayed 2000 delay 430, Special 900
-- combo 7: N 600, N 2000, N 500, N 500, N 500, N 500
phases = {
	{ below = 1.0, combos = { 1, 4, 2 } },
	{ below = 0.66, combos = { 5, 6 }, first = { { gap = 600, kind = "Normal" }, { gap = 500, kind = "Normal" }, { gap = 500, kind = "Normal" } }, line = -- a de hoje },
	{ below = 0.33, combos = { 3, 7 }, first = { { gap = 600, kind = "Normal" }, { gap = 2000, kind = "Normal" } }, line = { pt = "Silêncio. É o olho do furacão.", en = "Quiet. This is the eye." } },
}
```

`CombatService.pickCombo`, no ramo do Chefe:

```lua
local st = stageOf(e)
local phase = e.def.phases[st]
if phase.first and b.shownStage ~= st then b.shownStage = st combo = phase.first
else combo = -- como hoje
end
```

Aviso escrito do golpe segurado e da finta (hoje só o roxo tem), no máximo 2 vezes por sessão cada, em `CombatController.warnHit`:
* `hold`: "ELE SEGURA O GOLPE!" / "HOLDING THE HIT!" e embaixo "Quadrado laranja: espere o clarão." / "Orange square: wait for the flash."
* `unfake`: "FINTA!" / "FEINT!" e embaixo "Sem clarão, não aperte." / "No flash, no press."

## 7. Música do Chefe: segunda e terceira partes (`Lib/Songs.luau`)

Compostas para o jogo em cima do mesmo motivo (mi, fá, mi). Todo compasso soma 8.

```lua
-- fase 2: o motivo quebra e tropeça
S.boss2 = song(0.195, {
	{ "A2", "A3 C4 E4", "E5:1 F5:1 E5:1 -:1 E5:1 F5:1 E5:2" }, { "Bb2", "Bb3 D4 F4", "D5:1 F5:1 D5:1 -:1 Bb4:2 D5:2" },
	{ "F2", "A3 C4 F4", "C5:1 F5:1 A5:2 F5:2 C5:2" }, { "E2", "G#3 B3 E4", "B4:1 E5:1 G#5:2 E5:4" },
	{ "D2", "A3 D4 F4", "F5:1 A5:1 F5:1 -:1 D5:2 F5:2" }, { "A2", "A3 C4 E4", "E5:1 C5:1 E5:1 -:1 A4:2 C5:2" },
	{ "Bb2", "Bb3 D4 F4", "Bb4:1 D5:1 F5:2 D5:2 F5:2" }, { "E2", "G#3 B3 D4", "E5:2 D5:1 B4:1 G#4:4" },
})
-- fase 3: a melodia sobe e segura, e o tambor corre embaixo
S.boss3 = song(0.195, {
	{ "A2", "A3 C4 E4", "A5:6 G5:2" }, { "F2", "A3 C4 F4", "F5:6 E5:2" }, { "Bb2", "Bb3 D4 F4", "D5:2 F5:2 A5:4" }, { "E2", "G#3 B3 E4", "G#5:6 E5:2" },
	{ "D2", "A3 D4 F4", "A5:4 F5:2 D5:2" }, { "A2", "A3 C4 E4", "E5:4 C5:2 A4:2" }, { "Bb2", "Bb3 D4 F4", "F5:2 E5:1 F5:1 D5:4" }, { "E2", "G#3 B3 D4", "E5:2 G#5:2 B5:4" },
})
```

`Music.songNow`: `if mood == "boss" and stage > 1 then return if at_volta_par then Songs["boss" .. stage] else Songs.boss end` (alterna a parte nova com o tema, e a volta passa de 19 s para uns 31 s).
`Music.setStage(n)`: se `mood == "boss"` e `n ~= stage`, `at = 0`, para a parte nova começar junto com o rugido.
Virada, em `Music.setLife`: se `low` era verdade e `frac >= 0.3`, `turnTill = at + 32`; em `play`, enquanto `at < turnTill`, a melodia ganha a oitava de cima (`note("bell", mel.midi + up + 12, 0.55)`) e o prato toca em todas as colcheias fora da defesa.
