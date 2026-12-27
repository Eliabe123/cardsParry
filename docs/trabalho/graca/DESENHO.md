# Desenho: dar objetivo, vida e graça ao jogo

Responde ao recado do dono (25/12/2026): *"xoxo... vazio... sem objetivo e graça"*. O porquê e as metas estão em `../PLANO-GRACA.md`. Aqui está **o que** construir, com os textos.
Quem construir segue este arquivo. Mudou de ideia no caminho: muda aqui também.

## A promessa, em uma frase
**A Vila do Lume está sumindo. Traga as três chamas, acenda o Lume e todo mundo volta.**

## 1. O Lume (o objetivo que se vê)
Lampião enorme no meio da praça, em cima de três degraus de pedra, com três braços vazios. Fica apagado quando a pessoa chega.
* O Lume não queima: ele **lembra**. Apagou, e o vale começou a esquecer: primeiro as casas, depois os nomes, depois as vozes.
* Cada Chefe segura uma chama. Venceu o Chefe, a pessoa **leva a chama para casa** e acende um braço com a própria mão.
* É de cada pessoa: cada um vê o seu Lume e a sua vila (o desenho é do cliente; quem confere é o servidor).

| Chama | Chefe | Cor | O que volta |
|---|---|---|---|
| do Martelo | Forjão Ancião | laranja | casa vermelha (−32, −19), fumaça nas chaminés; chegam **Dona Cida** e **Seu Bento** |
| dos Nomes | Tocaia Rastejante | verde e ouro | casa azul (0, −36), as letras que faltam nas placas; chegam **Nilo**, **Íris** e **Rufo** |
| da Voz | Ventania Coroada | azul-claro | casa de palha (−14, 56), bandeirinhas com cor, a música inteira; chegam **Otto**, **Aurora** e **Lia** |

Antes de voltar, a casa fica **cinza**, sem luz na janela. De perto: *"Casa esquecida. Ninguém lembra de quem é."* Praça, lampiões, forja e casas da Mara, do Tito e da Dona Brasa continuam coloridas: a primeira impressão não pode piorar.
Placas antes da 2ª chama, com letras a menos, mas legíveis: *VILA DO L ME*, *RU NAS DA FORJA*, *P CO DA TORMENTA*, *M TA FUNDA*.

## 2. Pavio (o companheiro)
A última faísca do Lume. Um toco de barbante escuro, pés de cera, uma chama pequena no lugar da cabeça e dois olhos. Desenho nosso.
* Flutua ao lado da pessoa, vai um pouco à frente na direção do objetivo e para para esperar.
* Fala em balão, frases curtas, no máximo uma a cada 20 s, nunca por cima de conversa, cena ou luta. Dá para calar em Opções.
* Cresce um pouco a cada chama. Brilha mais forte perto de um achado escondido.
* **A virada do final:** o jogo já diz que a pessoa é "um Eco que alguém invocou", e nunca diz quem. Foi o Pavio. *"Eu só tinha luz para chamar uma pessoa. Chamei você."* Isso fecha o bilhete do pai da Mara, a página velha do Tito e a espada da Dona Brasa.

### Falas do Pavio (gatilho: fala)
* Chegou à vila: "Aquele ali é o Lume. Está apagado. A culpa não é minha. Eu acho."
* Primeira casa cinza de perto: "Essa casa tinha cor. Tinha cheiro também. Não lembro de quê."
* Chuva: "Chuva. CHUVA! Me esconde!" / parou: "Ufa. Perdi três fios de fumaça."
* Tempestade: "Se um raio me acertar, eu viro raio?"
* Noite: "De noite eu apareço mais. Não é medo. É charme."
* Ruínas: "Escuta. Tem alguém martelando. Há séculos."
* Lagoa: "Eu espero aqui. Água e eu já conversamos. Não deu certo."
* Mata: "Está escuro. Ainda bem que eu trouxe eu."
* Pico: "Vento forte. Se eu apagar, finge que não viu."
* Perto de um Chefe: "Eu fico aqui vigiando. De longe. Bem de longe."
* Venceu uma luta: "Eu sabia! Eu quase sabia." / "Anotei. Mentira, eu não tenho mão."
* Perdeu: "Até o Lume apaga às vezes. Vamos de novo?"
* Parry perfeito: "TCHIN! Esse barulho é o meu preferido."
* Capturou: "Mais um para a turma! Ele ronca?"
* Parado há 40 s: "Estou só respirando. Eu respiro? Boa pergunta."
* Perto de um achado: "Espera. Tem coisa boa por aqui. Meu pavio está coçando."
* Levando chama: "Está quente! Corre! Quer dizer, para mim está ótimo."

## 3. A Jornada (acaba o "treine")
Uma lista só diz o que fazer: `Shared/Configs/Journey.luau` (dados) e `Shared/Logic/JourneyRules.luau` (contas, sem Roblox). O painel do objetivo mostra **capítulo**, as três chamas, o passo e **o porquê**.
A palavra "treino" some. Faltou nível: o painel aponta o achado, o acontecimento ou o procurado mais perto.

**Capítulo 1: O Fogo.** *"Sem fogo, a vila esfria e esquece as casas."*
1. Contrato da Mara (já existe).
2. **A chama fugiu**: o Pavio se assusta e foge pela trilha; em cada parada acende uma tocha, que fica acesa para sempre. Cinco paradas até a clareira. Não dá para perder.
3. **Socorro nas ruínas**: Dona Cida está cercada por uma Fagulha. Vencer a luta salva a Dona Cida.
4. Forjão Ancião. 5. Levar a chama.

**Capítulo 2: Os Nomes.** *"Ninguém lembra o nome da ponte. Nem que ela existe."*
1. Contrato do Tito. 2. Contrato da Dona Brasa.
3. **O mapa rasgado**: cinco pedaços do mapa do Nilo pela mata; no último, o Nilo está em cima de uma árvore com três criaturas embaixo (três lutas curtas seguidas, a vida continua de uma para a outra).
4. **Decore a saída**: quatro pedras na boca da Toca Funda acendem em sequência (cor, forma e nota). A pessoa repete pisando: 3, 4 e 5 passos. Errou, a pedra suspira e recomeça a rodada.
5. Tocaia Rastejante. 6. Levar a chama.

**Capítulo 3: A Voz.** *"O pico chama alguém. Falta descobrir o nome."*
Os cinco cataventos quebrados da subida já existem no mapa. Cada um pede uma coisa diferente e devolve **uma nota**. As cinco notas são a voz que a Ventania procura.
1. Ninho de Zunido no eixo (luta com Compasso Rápido). 2. Corrida: três argolas de vento em 20 s. 3. Conversa com o vento (d20). 4. Elite Veloz em cima do baú. 5. Tocar as quatro notas na ordem.
6. **Escolha o caminho**: crista (Elite, relíquia) ou gruta (no escuro, Selos). 7. Ventania Coroada. 8. Levar a chama e o final.

**Conta de nível.** Hoje do 8 ao 13 faltam 3.370 de XP, uns 38 combates. Passo de jornada dá XP para o Treinador e para as cartas do deck: capítulo 2, 180 por passo; capítulo 3, 300 por passo. Meta: no máximo 10 lutas comuns entre dois Chefes. Medir com `ferramentas/simula` e com a volta dos robôs, mudando um número por vez.

## 4. O final
Hoje vencer o 2º e o 3º Chefe não muda nada. Passa a ser assim, ao acender a 3ª chama:
1. *O vento para. A voz que ele procurava sai de você.*
2. Pavio: "É aqui que eu moro. Quer dizer. Morava."
3. Ele pula para dentro. O Lume acende e a luz corre pela praça. A última casa ganha cor.
4. *Um por um, os nomes voltam.* Sobem na tela: Mara, Tito, Brasa, Cida, Bento, Nilo, Íris, Rufo, Otto, Aurora, Lia.
5. *O último nome do Lume é o seu.* (o nome da aventura)
6. Pavio: "Eu só tinha luz para chamar uma pessoa. Chamei você."
7. Pavio: "Dá para morar aqui e passear também. Eu perguntei. Para mim mesmo."
8. Créditos curtos e o convite da **Fenda**.

## 5. Achados (andar rende)
Vinte e quatro, em `World.Finds`. Só aparecem para quem ainda não pegou. O Pavio sente a 40 passos.
* **10 baús.** 3 com criatura dormindo ao lado (chegar devagar ou lutar), 2 só de noite, 1 só na chuva, 2 que pedem uma carta de um elemento na frente ("O cadeado está quente demais. Alguém de Água ajuda."), 2 à vista.
* **12 nomes perdidos.** Pedras com um nome apagado. Ler devolve o nome ao pé do Lume. Uma linha cada: *"Joca. Dizia que ia só ali e voltava."* Os 12 juntos dão um título e uma cena.
* **2 lugares altos** com vista e uma fala do Pavio.

## 6. Acontecimentos (o mundo se mexe)
A cada 2 a 3 minutos de mapa, um. Junta com as 8 pessoas da estrada, que já existem.
* **Dourada:** criatura de ouro foge por 25 s. Alcançou: ouro e uma lembrança.
* **Cerco:** alguém da estrada cercado por uma criatura. Salvou: ele agradece e chega à vila com a chama dele.
* **Briga:** duas criaturas brigando. Escolha qual enfrentar: ela começa com metade da vida.
* **Estrela:** cai a uns 70 passos, com um facho de luz por 40 s. Lá dentro, Selo ou material raro.

## 7. Lembranças (a luta tem escolha)
A 1ª vitória no mapa dá uma escolha de 1 entre 3; depois, uma a cada 3 vitórias, até 5 na mão. Os números moram em `Configs/Keepsakes`.
1. **Estalo de Dedo:** cada Parry solta uma faísca que machuca. 2. **Fôlego de Gato:** cada Esquiva dá 1 AP. 3. **Pressa:** o primeiro golpe da luta vale por três (era dois: rendia só +1 ponto contra o Chefe 2). 4. **Pedra no Sapato:** Postura quebrada dura um turno a mais. 5. **Barriga Cheia:** toda luta começa com um escudo de 15% da vida. 6. **Copo de Vidro:** causa 35% a mais e leva 20% a mais. 7. **Eco:** repetir a mesma técnica no turno seguinte custa 1 AP a menos. 8. **Troca-Troca:** a carta que entra em campo já chega batendo. 9. **Teimosia:** uma vez por luta, fica de pé com 1 de vida. 10. **Vento a Favor:** Reação causa 30% a mais. 11. **Caçador de Aura:** Elite paga em dobro. 12. **Silêncio:** turno sem técnica, e o próximo Parry vale por dois.

**Quando se perde:** derrota para criatura comum apaga a última. Derrota para Chefe não apaga nada: a pessoa já perdeu a luta, não perde também a vontade de tentar de novo. Venceu o Chefe: todas viram luz, 40 de ouro cada. Quem só ajudou num Chefe que ainda não podia enfrentar fica com as suas. Queda de internet não apaga. Não valem na aula nem na Memória do Dia.

**Medido no simulador** (jogador médio, Chefe 2): sem nenhuma 71%; com 1, 2, 3, 4 e 5 quaisquer: 74, 78, 81, 83 e 84%. No Chefe 3: 32% sem, 49% com cinco. O alvo dos Chefes se acerta na G4.

## 8. Procurados (lutas que ninguém esquece)
**Nenhum código ainda.** Os números são o ponto de partida: medir no simulador antes de fechar.

"Mural de Procurados" do Seu Bento, na vila desde o começo. Os cartazes chegam com as chamas. Cada um tem espécie, nome, crime (a piada), onde e quando, a regra escrita, ouro e Selos, e um **título** que só ele dá. Capturado: carimbo "CAPTURADO" e botão "De novo", com prêmio normal.

| Chama | Cartaz | Regra da luta |
| :--- | :--- | :--- |
| 0 | **Brasinha, o Terrível** (`brasao`) | Vida ×1,6. Com 60%: "SEGUNDA FORMA!!", rugido, cresce, bate ×1,15. Com 25%: "TERCEIRA FORMA!!!" e tropeça (Postura 0). Ao cair: "FORMA FINAL!!!!" e cai |
| 1 | **Pinga e Ping** (`gemeas`) | Duas gotinhas com vida ×0,7, trocam a cada rodada. A caída levanta com 50% depois de 2 rodadas, se a outra não cair antes. A barra das duas aparece |
| 1 | **Pedraio** (`dorminhoco`) | Vida ×1,8. Dorme 3 rodadas (não ataca). Acorda "QUEM FOI?!" batendo ×1,7. Depois de 3 rodadas acordado, dorme 2 |
| 1 | **Zunido** (`atrasado`) | Vai embora depois do 6º turno, com contagem na tela. Fugiu não é vitória nem derrota. Volta em 1 minuto |
| 2 | **Fagulha** (`escuro`, só à noite) | Arena escura; o aviso do golpe continua visível e com som. Um Parry acende tudo por um instante. Dano ×0,8 no escuro e ×1,3 aceso |
| 2 | **Pluma** (`chumbo`) | Um golpe só, lento, ×2,6. O Parry tira metade da Postura. Vida ×1,6 |
| 2 | **Geodo** (`espelho`) | Fica com o elemento do último golpe que levou. Vida ×2 |
| 3 | **Você?** (`voce`) | Seu visual e seu baralho. Repete a sua última ação: ataque, 2 golpes; técnica, 3 com especial; Frasco, cura 10%; Mira, segura um; Overdrive, 5 golpes |

Selo não vale nessas lutas.

**Onde entra no código:** `Configs/Wanted` (dados), `Core/Twists` (as regras, por ganchos: começo, turno, combo, levou golpe, pula a vez, caiu, depois; estado em `b.tw`), `Plugins/WantedService` (nasce com `WorldSpawns.spawnNow`, atributo `Wanted`, prêmio no `extraOnEnd`, volta em uns 90 s, invisível para quem não tem a chama ou já capturou, amigo do grupo pode ajudar), `Controllers/WantedController` (mural e aparência no mapa). Mexe também em CombatService (`spec.twist`), CombatController, WorldController, PlayerSchema (`wanted`), Flags e Cosmetics (8 títulos). Testes: `G3_procurados` e um de tela.

## 9. A Fenda (depois do final, e antes também)
Abre com a 1ª chama; sem fim depois da 3ª. Lutas seguidas, a vida continua de uma para a outra, 1 lembrança de 3 entre elas, uma regra nova a cada 5. Perdeu, acabou: vale a profundidade. Placar de amigos (o `DayBoard` já faz). É o "só mais uma".

## Ordem de obra
| Parte | O quê | Por quê primeiro |
|---|---|---|
| **G1** | Lume, casas cinza, Pavio, Jornada no painel, levar a chama, cenas das chamas, final | é o objetivo |
| **G2** | Achados e acontecimentos | acaba o vazio |
| **G3** | Lembranças e Procurados | acaba a luta igual |
| **G4** | Passos novos dos capítulos e a conta de XP | acaba a moagem |
| **G5** | Fenda | dá motivo para voltar |

## Regras da obra
* Servidor decide prêmio, dano e o que já foi feito; cliente só desenha. Todo pedido passa pelo `NetworkRouter` com limite e conferência de distância.
* Save: campos novos entram com valor de fábrica pelo `fillDefaults`; nada se apaga. Quem já venceu Chefes antes ganha as chamas para levar, não o final pronto.
* Cada mecânica tem a sua chave em `Flags` (Lume, Pavio, Finds, Happenings, Keepsakes, Wanted, Rift).
* Textos em pt e en, curtos, com voz. Alvo de toque de 44. Tudo tem forma e som além da cor.
* Cada parte vai para o Studio só depois de `confere.sh`, `bancada_toda.sh` e um teste próprio na bancada.
