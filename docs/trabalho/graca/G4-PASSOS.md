# G4: os passos novos dos capítulos (acaba o "treine")

Continua o `DESENHO.md`, seção 3. Aqui está **o que** construir: experiência, números, textos e estados. Mudou no caminho: muda aqui também.

**Meta:** no máximo 10 lutas comuns entre dois Chefes, e nenhum minuto em que a tela não diga o que fazer e por quê. A palavra "treino" some do jogo.
**Regra de ouro:** cada passo é um **verbo diferente**: seguir, socorrer, juntar, aguentar, decorar, correr, conversar, abrir, tocar. Dois passos seguidos nunca pedem a mesma coisa.

## Os capítulos

| Capítulo | Passos, na ordem |
|---|---|
| 1. O Fogo | contrato da Mara · **fuga** · **socorro** · Forjão · levar a chama |
| 2. Os Nomes | contrato do Tito · contrato da Dona Brasa · **mapa** · **árvore** · **pedras** · Tocaia · levar a chama |
| 3. A Voz | **ninho** · **corrida** · **vento** · **baú** · **melodia** · Ventania · levar a chama |

Venceu o Chefe antes de um passo: o passo não prende mais (já é assim em `JourneyRules.now`). Chave `Steps` desligada: os passos novos contam como feitos.

## 1. `fuga`: Siga o Pavio (seguir)
Logo depois do contrato da Mara, com a pessoa livre no mapa, o Pavio vê uma luz longe e dispara: *"Ei! Aquela luz ali me CONHECE!"*. Ele corre muito mais à frente do que o normal (uns 25 passos, com faíscas no rastro) e para em cinco tochas apagadas na trilha das Ruínas.
* Chegou a 9 passos da tocha da vez: ela acende com "fuup", uma nota (cinco notas subindo) e uma fala. **Fica acesa para sempre** para aquela pessoa.
* Lugares (x, z), encostadas na trilha: (−14.4, −46), (−32.6, −72), (−22, −99), (−32, −124), (−26, −164). Conferidos no mapa montado: chão baixo, livres, na beira da trilha.
* Falas: 1 *"Acendi! Foi sem querer. Mas acendi!"* · 2 *"Cheiro de ferro. Eu gosto de ferro? Acho que eu gosto."* · 3 *"Aqui era uma rua. Eu iluminava esta rua."* · 4 *"Escuta o martelo. Ele nunca parou para almoçar."* · 5 *"É ele. Está com a MINHA chama na mão."*
* **O pagamento:** ao acender a quinta, a câmera sobe 2,5 s até a clareira: o Forjão de costas, martelando, com a chama laranja presa no martelo. Dá para pular com um toque. É a hora em que a pessoa **vê** o que quer.
* Não dá para perder. Foi embora: o Pavio volta e a tocha da vez espera. XP 60.
* Painel: **Siga o Pavio** / "Tochas acesas 2/5" / porquê: "Ele viu uma luz que conhece".

## 2. `socorro`: O chá da Dona Cida (socorrer)
Dona Cida está em cima de um muro caído, em (−48, −136), de chaleira na mão, com uma Fagulha rodando embaixo. Balão: *"Xô! Eu tenho chá quente e NÃO tenho medo!"* Encostar ou apertar E começa a luta.
* **Primeira luta com ajuda** (regra `cha`): Fagulha Gulosa, nível 4, vida 0,9. Nas rodadas 2, 4 e 6 a Dona Cida **joga chá**: placa *"Dona Cida joga chá!"*, xícara voando com fumaça, a Fagulha perde 15 de Postura e o próximo golpe dela sai 40% mais fraco. Parry perfeito: *"TOMA! Com açúcar!"* e mais 30 de dano.
* Venceu: ela desce do muro. *"Tremeu a xícara, mas não caiu uma gota."* · *"Se eu tivesse casa, te dava um bolo. ...Eu TINHA casa?"* Ela dá uma coisa que achou no muro: a **primeira Lembrança** (escolher 1 de 3) — antes do primeiro Chefe.
* Perdeu: ela continua no muro. *"Eu seguro mais um pouco. Tenho mais água."* Tentar de novo na hora.
* Ela só volta para a vila com a 1ª chama, como já é hoje. XP 120.
* Painel: **Socorro nas ruínas** / "Tem alguém em cima do muro" / porquê: "Ninguém fica para trás".

## 3. `mapa`: O mapa rasgado (juntar)
Cinco pedaços de papel pela Mata Funda, um de cada vez; cada um tem um rabisco do Nilo e aponta para o próximo.
* Lugares (conferidos): (122, 28), (143, 40), (150, −14), (196, 34), (187, −8). Papel claro, balançando, com brilho que se vê de longe.
* Pegar é encostar (5 passos). O 2º e o 4º **fogem uma vez** com o vento: voam 12 passos em arco, com assobio, e pousam. *"Ei! Volta aqui, papel!"* (Pavio)
* Cada pedaço cai no lugar num mapinha que aparece na tela por 2,5 s; o quinto completa um desenho torto com um X na Árvore Velha.
* Rabiscos: 1 *"Norte é para lá."* (a seta aponta para baixo) · 2 *"Aqui tem uma árvore."* · 3 *"Aqui tem OUTRA árvore."* · 4 *"NÃO pisar."* (não diz onde) · 5 *"Se você achou isto, estou em cima da árvore grande. SOCORRO."*
* XP 180. Painel: **O mapa rasgado** / "Pedaços 3/5" / porquê: "Quem desenha tão mal assim está perdido".

## 4. `arvore`: Três embaixo, um em cima (aguentar)
O Nilo está no galho da Árvore Velha (172, 0, 0). Embaixo, no lado da trilha, em volta de (172, 17), três criaturas olhando para cima: Cascalho, Raiz e Geodo. (A copa e as raízes ocupam até uns 13 passos do tronco.)
* **Três lutas curtas seguidas, sem parar** (regra `fila`): vida 0,45, 0,5 e 0,6. A sua vida continua de uma para a outra; a Postura e o Overdrive também. Entre uma e outra, 1,2 s: a próxima pula para dentro e a placa diz *"Faltam 2!"*, *"Última!"*.
* O Nilo dá palpite de cima, um por criatura: *"Pela esquerda! A SUA esquerda! A outra!"* · *"Essa aí é nova. Boa sorte!"* · *"Eu ajudaria, mas estou ocupado não caindo."*
* Venceu: ele desce. *"Eu não estava perdido. Estava alto."* Uma Lembrança para escolher. XP 180.
* Painel: **Em cima da árvore** / "O Nilo está preso lá em cima" / porquê: "Três contra um. O um é você".

## 5. `pedras`: Decore a saída (decorar)
Quatro pedras chatas na boca da Toca Funda, em volta de (305, 99), a uns 9 passos uma da outra (300/310, 94/104: livres). Cada uma tem **forma, cor e nota** (círculo, triângulo, quadrado, losango). Raízes fecham a toca atrás.
* Encostou no meio: elas acendem em sequência, 0,55 s cada. A pessoa repete **pisando**. Três rodadas: 3, 4 e 5 passos.
* Acertou: nota e luz. Errou: a pedra suspira (*"ffff"*) e a mesma rodada recomeça, mostrando de novo. Sem castigo. Dois erros na mesma rodada: a sequência passa mais devagar (0,8 s).
* 12 s sem pisar em nada: mostra de novo. Saiu de perto: recomeça a rodada quando voltar.
* Terminou: as raízes se desenrolam e a boca da toca abre, com vento quente e a música do Chefe lá no fundo. XP 180. (A raiz é só desenho: nunca prende ninguém.)
* Painel: **Decore a saída** / "Rodada 2 de 3" / porquê: "Todo mundo entra na Toca. Quase ninguém lembra como sai".

## 6 a 10. Os cinco cataventos
Os cinco cataventos quebrados da subida (`W.Marks.vane1` a `vane5`). Cada um pede uma coisa, volta a girar **para sempre** (fita acesa, giro forte) e devolve **uma nota**. As cinco notas são a voz que a Ventania procura. O painel mostra cinco cataventinhos; os prontos giram. XP 300 cada.
* **`ninho` (vane1), lutar rápido:** um Zunido fez o ninho no eixo. Regra `pressa`: os golpes vêm 25% mais rápidos e doem 25% menos. *"Ele não é mau. Ele é VIZINHO."* Venceu: ele leva o ninho embora, resmungando.
* **`corrida` (vane2), correr:** encostou, o vento sopra e abre três argolas; passar pelas três em 20 s. Não deu: *"O vento esperou. Por educação."* e tenta de novo na hora; cada erro dá 5 s a mais. Argolas em (−120, −214), (−112, −232) e (−146, −236), largada em (−133, −222); sempre visíveis uma da outra, com seta de chão entre elas.
* **`vento` (vane3), conversar:** o vento pergunta *"Quem é você?"*. Três respostas: dizer o nome (dado, Carisma), assobiar de volta (dado, Destreza) ou ficar quieto e escutar (sempre dá certo, prêmio menor). Errou no dado: o vento leva o seu chapéu imaginário 15 passos adiante e você corre atrás dele rindo. *"Não tenho chapéu." "Agora não tem mesmo."*
* **`bau` (vane4), abrir:** um baú travou o eixo, e um Elite Veloz está sentado em cima. Vencer o Elite abre o baú: ouro, 2 Selos e uma Lembrança. *"Ele não estava guardando. Só gostou do banco."*
* **`melodia` (vane5), tocar:** quatro pedras de vento no chão, as mesmas quatro notas dos outros cataventos. O catavento canta as cinco notas uma vez, e a pessoa toca de volta. Aqui a ordem é sempre a mesma: é **a melodia do jogo**, a que o Lume canta no final. *"O pico respondeu."*
* Porquês: *"O vento ficou rouco"* · *"Ele só fala com quem chega junto"* · *"Uma pergunta merece resposta"* · *"Tem coisa presa no eixo"* · *"Faltou só a última nota"*.

## O que o painel diz quando falta nível
Todos os passos prontos e o nível ainda não chega: **nada de "treino" nem "O Chefe que espere"**. O painel escolhe a coisa mais interessante que paga XP, nesta ordem: acontecimento vivo perto · favor pronto para contar · cartaz do mural aberto e não capturado (o mais perto do nível) · favor de amigo em andamento · Memória do Dia · achado fechado mais perto · só então a área.
* Título é o nome da coisa ("Procurado: Dorminhoco"); a linha de baixo diz para quê: *"Falta 1 nível para a Ventania"*.
* Na última opção (área): título = nome do lugar, linha = *"A Ventania espera você no nível 13"*.

## Contas
* XP do passo vai para o Treinador e para as cartas do deck, do mesmo jeito que o prêmio de contrato. Valores: capítulo 1, 60 e 120; capítulo 2, 180; capítulo 3, 300. Medir e mexer **em um número por vez**: meta de até 10 lutas comuns do Chefe 1 ao 2 e do 2 ao 3, com a pessoa mediana, fazendo os passos, dois cartazes e dois favores por capítulo.
* Os três Chefes continuam com a vitória de primeira de hoje (quase sempre, 3 em 4, 2 em 5). Nível de chegada maior deixa fácil: conferir com `ferramentas/simula`.

## Estado, rede e grupo
* Save: `slot.steps = { [id] = n }`, n = quantas partes feitas; pronto quando n chega ao total do passo. `fillDefaults` cria; `tidySlot` conserta (só ids conhecidos, inteiro, de 0 ao total).
* Um só serviço (`Plugins/StepService`) e dados em `Configs/Steps`; contas puras em `Logic/StepRules` (juiz da sequência, da corrida, do progresso). Só o passo **da vez** existe no mundo, por pessoa.
* Servidor decide tudo: distância pela posição do personagem no servidor, relógio da corrida, sequência sorteada lá. O cliente só pede "começar" e "responder".
* Mensagem do servidor: `Step = { id, what, n, total, ... }`, com `what` em `start, touch, hop, show, good, bad, race, late, done`. Pedido do cliente: `StepAct = { id, what, i }`, com limite.
* Grupo: quem está no mesmo passo, no grupo e a até 60 passos anda junto. Quem está em outro passo ajuda e não ganha o passo.
* Luta, Chefe, conversa, cena, loja e menu abertos: o passo espera. Nenhuma criatura persegue durante pedras, corrida e melodia (`WorldSpawns.calm`), e acontecimento não abre a menos de 40 passos do passo da vez.
* Lugar do passo fica livre de enfeite, árvore, achado e Procurado (`W.marked` ou lista própria).

## Aparência e som
* Marca do passo: uma chaminha da cor da chama do capítulo em cima do lugar, que se vê a 120 passos, e o Pavio na frente.
* Tudo com forma e som além de cor. Alvo de toque de 44. Clarão no máximo 3 por segundo. Textos pt e en, até 2 linhas no celular.
* Celular fraco: no máximo 40 peças por passo, e nada refeito todo quadro sem precisar.

## Prova
* Lugares: `cd bancada; lune run onde nome,x,z[,raio] …` diz se está livre, se dá para chegar e o que já mora perto.
* `bancada/G4_passos.luau`: cada passo do começo ao fim com 1 pessoa e com 2; sair e voltar no meio; perder e tentar de novo; pedido falso; save velho; chave desligada; Chefe vencido antes.
* `bancada/G4_passos_tela.luau`: cada tela em 666×374 e 1334×750, pt e en, nada por cima de nada, e nada sobrando depois do fim.
* Conta de nível: tabela "lutas comuns entre Chefes" para iniciante, mediana e experiente, antes e depois.
* No Studio, com olho: os dez passos, um por um, no PC e no celular.

## Medido e mudado na construção (28/12)
* **A criatura do passo cansa:** cada derrota tira 15% da vida da próxima tentativa, até metade (`Steps.Mercy`). O Pavio conta: *"O bicho também cansou. Eu contei."*
* **Baú:** a Elite entra com 0,47 da vida (era 0,50; com 0,50, quem defende pouco vencia só 80% até a 5ª).
* **Cartazes dão XP na 1ª captura:** 60 e 150 nos primeiros, 300 nos da 2ª chama, 400 no último. Sem isso, os passos deixavam 22 lutas comuns até o Chefe 3; com isso, 7.
* **Lutas comuns entre Chefes, pessoa mediana:** 14,0 para 4,2 e 47,5 para 7,0. Quem começa: 17,7 para 7,9 e 57,6 para 15,1.
* **Perder ajuda:** Garra com dano e o Pavio que oferece tempo na 2ª derrota (ver `DECISOES-DA-IA.md`).
