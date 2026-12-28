# 2. Combate

Números ficam em `src/shared/Configs/BalanceConfig.luau`. Se o texto e a configuração discordarem no número, vale a configuração.

## Campo
* **Treinador + 1 carta de Vanguarda.** Em grupo, cada pessoa leva a sua (`9-coop.md`).
* As outras cartas do deck ficam na mão: dão passivas e entram por troca ou armadilha.
* A arena se forma no próprio mapa, sem tela de loading. Outros jogadores podem assistir.
* **O inimigo fica reservado** para quem começou a luta. Boss é de cada jogador ou grupo, sem fila. Sem espaço no local, a luta vai para o ponto de arena mais próximo.
* **Parado por 60 s** no próprio turno (20 s em grupo): o jogo usa o ataque básico.
* **Derrota:** o Treinador chega a 0 de vida. Se a Vanguarda cai, outra carta entra sem gastar o turno.
* **Dica da derrota:** diz o que pesou nesta luta (Frasco cheio, Elite, Sequência, golpe especial, finta, golpe segurado, Parry, Esquiva, elemento, AP) e só manda usar carta que a pessoa tem. Depois do erro, mostra o que dá para fazer agora: escolher o Talento, melhorar a arma, subir um nível ou juntar o ouro que falta. A mesma dica não sai duas vezes seguidas se houver outra verdadeira.
* **Tentar de novo:** perdeu para um Boss ou na caçada de um contrato, na Jornada, a revanche é na hora, num botão da própria tela de derrota, com o Frasco como estava no começo da luta. A perda de loot só acontece se desistir.
* **Garra:** cada derrota para um Boss dá `+20%` de vida e `+15%` de dano contra **aquele** Boss, até 20 vezes. Some quando ele cai. É o que deixa qualquer pessoa vencer um dia, sem facilitar para quem vence de primeira. Não vale na Memória do Dia.

## Turno do jogador
Começa com `+1 AP`. O jogador faz **ações livres** e termina com **uma ação principal**.

| Ação | Custo | Encerra o turno? |
| :--- | :--- | :--- |
| **Mira Livre** | 1 AP, até 3 por turno | Não. Cada tiro tem 70% da força do anterior. Quebra escudo, acerta ponto fraco e aplica elemento |
| **Armar armadilha** | AP da carta | Não. 1 carta virada para baixo por vez |
| **Frasco da Fogueira** | 1 das 2 cargas | Não. 1 por turno |
| **Ataque básico** | Nenhum | Sim. Treinador e carta batem juntos e geram 2 AP |
| **Técnica** | AP da técnica | Sim. Tem QTE: acertar aumenta dano e enche o Overdrive |
| **Domínio** | 2 AP | Sim. A arena vira a casa da carta da frente por 3 turnos |
| **Overdrive** | Barra cheia | Sim |
| **Troca Tática** | Nenhum | Sim, salvo sinergia que diga o contrário |

**No celular, 4 botões:** Atacar, Cartas, Mirar e Tática. Tática abre troca, armadilha, domínio e, quando existir, posição.

**Frasco:** com menos de 40% da vida o botão fica dourado. Até a pessoa beber o primeiro, a tela diz que ele cura e não gasta o turno.

**Teclado e controle:** a tecla aparece dentro dos botões Parry, Esquiva e Armadilha.

**Contra Boss:** ele aparece inteiro entre o painel e os botões, e a mensagem do turno fica à esquerda, em cima dos heróis.

## Domínio
A carta da frente lembra de casa, e a arena vira aquele lugar: chão, ar, luz e coisas que brotam. Abre no nível 4.
* A abertura já acerta o inimigo com o elemento da carta (força 110). O efeito vale para o **grupo todo** por 3 turnos, sem contar o turno em que abriu.
* Só existe 1 Domínio por vez. Um novo apaga o antigo, e o mesmo não reabre enquanto tiver mais de 1 turno.

| Elemento | Domínio | Efeito |
| :--- | :--- | :--- |
| Fogo | **Forja Acesa** | Golpes do grupo `+20%` |
| Água | **Maré Mansa** | Cura 4% da vida por turno |
| Raio | **Céu Carregado** | Cada golpe defendido faz cair um raio (força 18) |
| Vento | **Vento a Favor** | `+25 ms` nas janelas de Parry e Esquiva |
| Terra | **Chão Firme** | Golpes do inimigo `-30%` |

## Turno do inimigo
Cada golpe tem animação de preparo, flash e som. O aviso anuncia o golpe, mas não entrega o tempo exato. Em todas as criaturas o preparo e o golpe são desenhos próprios de corpo inteiro: o preparo recolhe, o golpe estica para o alvo. As 17 comuns têm também um desenho de quem levou o golpe. No "já!", a forma em volta do inimigo engrossa: vale sem som, sem cor e com "Menos clarão". Finta não tem forma. Enquanto o aviso soa, a música abaixa sozinha.

**Cada tipo de golpe tem forma e som próprios, e dá para se defender de olhos fechados:**

| Golpe | Na tela | No som |
| :--- | :--- | :--- |
| Comum | Anel que fecha | Um estalo no preparo, um metal na hora |
| Atrasado | Quadro laranja que segura antes de fechar. Nas duas primeiras vezes da sessão a tela explica (**SEGUROU!**) | Uma lâmina saindo devagar, e o mesmo metal na hora |
| Finta | O anel some no meio. Nas duas primeiras vezes da sessão a tela diz **FINTA!** | Um clique seco, e nada na hora. O golpe de verdade avisa de novo |
| Especial | Losango roxo com quatro pontas e **GOLPE ESPECIAL!** | Dois sinos desafinados, e um sopro grave na hora |

| Resposta | Janela antes do impacto | Acertou | Errou |
| :--- | :--- | :--- | :--- |
| **Esquiva** | 220 ms | Sem dano | 60% do dano |
| **Esquiva Perfeita** | Dentro da janela do Parry | Sem dano, tira um pouco de Postura. A cada 2, `+1 AP` | — |
| **Parry** | 150 ms | Sem dano, `+1 AP`, enche Overdrive e tira Postura | 100% do dano |
| **Armadilha** | 220 ms, só no golpe especial | Anula, devolve ou vira o jogo | 100% do dano |

* **Sem teto de AP por turno.** O limite é o máximo de 9.
* **Contra-Ataque Sincronizado:** responder o combo **inteiro** com Parry ou Armadilha. Quanto mais golpes, mais forte. Uma Esquiva cancela o contra-ataque, mas o AP fica.
* **Ritmo:** cada **classe** de criatura tem o seu jeito de bater, e cada Boss tem combos próprios. Quem aprende o ritmo de uma, reconhece as outras da mesma classe. Criatura até o nível 3 ainda não finge nem atrasa. Toda finta precisa ser legível na animação.
* **1 tentativa por golpe.** Apertar cedo demais perde aquele golpe, e só ele. Por isso a finta funciona e apertar sem parar não. No tempo assistido são 2 tentativas.
* **Golpe especial (roxo/dourado):** Parry não funciona, Esquiva funciona, Armadilha é a resposta forte.
* **Internet ruim:** o servidor espera até 1 segundo pela resposta da defesa. O que vale é a hora em que a pessoa apertou na tela dela.
* **Tempo assistido:** janelas maiores, só na Jornada. Fora dela, vale o padrão.

## Elementos na luta
* **Vantagem:** `+25%` de dano e Postura. **Desvantagem:** `-20%`. O ciclo está em `3-cartas.md`.
* **Reação:** a arma com óleo aplica um estado, e a carta do elemento forte contra ele detona. A tela mostra o estado e quantos turnos faltam, e a carta que vai detonar aparece com **REAGE!**
* **Marcado:** a Mira sem óleo marca o alvo. Enquanto dura, os golpes que não são tiro causam `+10%`, e a 2ª técnica do Mago detona a marca com metade da força de uma reação.

## Break e captura
Fraqueza, reação, Parry e contra-ataque tiram Postura. No **Break**, o alvo perde o turno, sofre 50% mais dano e abre a melhor chance de captura.

**Capturar** é uma ação principal e gasta 1 **Carta de Selo**, acertando ou não:
* Chance no Break: Comum 80%, Rara 50%, Épica 30%. Fora do Break, um terço disso.
* A tela mostra a chance antes de lançar. A primeira captura do jogo sempre funciona.
* A Postura é **de cada inimigo**. Mob comum precisa quebrar antes de morrer, senão ninguém captura.
* Boss não é capturado: a carta dele vem por drop.

## Overdrive
Toda carta tem um. Sem o Ápice, é a versão básica da melhor técnica dela. O Ápice dá a versão exclusiva.

## Rank de Estilo
De `D` a `SS`, e cada degrau pede mais que o anterior. Sobe com Parry, reação e armadilha, e mais depressa nas lutas curtas. Cada golpe levado tira uma parte do que a pessoa juntou, então no alto dói mais. Ranks altos aumentam XP e drop (e Ecos, a partir do update 2.2), e a música cresce junto.

## Tipos de luta
* **Mob comum:** cerca de 1 minuto, com combos de 1 a 3 golpes. Atacar primeiro no mapa dá `+2 AP`. A criatura acompanha o nível de quem chega perto (1 abaixo), até o teto da área: 10 na Lagoa e na Campina, 14 nas Ruínas e no Morro, 20 na Mata Funda. Em grupo vale o nível mais baixo. Inimigo 5 níveis ou mais abaixo foge.
* **Sequência:** do nível 3 em diante, cada vitória seguida contra criaturas deixa a próxima 12% mais forte de golpe (até 20) e rende `+2%` de Gold e `+1%` de XP. Perder, fugir ou descansar zera. Em grupo, vale a menor sequência. É o que mantém a luta comum viva para quem já aprendeu.
* **A memória se rasga:** luta de Boss que passa do turno 20 esquenta. Cada turno a mais deixa os golpes **dos dois lados** 5% mais fortes, até o dobro. Ninguém fica preso numa luta sem fim.
* **Boss:** 3 a 8 minutos (até 10 em grupo), com 3 fases que mudam o ritmo, a música e a arena (aos 66% e aos 33% da vida, marcados na barra). Quem usa Parry termina mais rápido.

| Boss do lançamento | Combo | Meta: jogador médio, primeira tentativa |
| :--- | :--- | :--- |
| 1º | 2 a 4 golpes, sem finta | Quase sempre vence. Iniciante também |
| 2º | 3 a 5, com fintas | Vence cerca de 3 em 4 |
| 3º | 4 a 6, muitas fintas | Vence cerca de 2 em 5 |

**Mostrar antes de cobrar:** o primeiro ataque de cada fase é um combo curto com a novidade e metade do dano, uma vez só. A primeira fase do 3º Boss não tem mostra.

## Elites
1 em cada 8 criaturas do mapa vem com aura, nome e **1 modificador**. Tem 35% mais vida, bate 25% mais forte e dá o dobro de Gold, 50% mais XP e 1 Carta de Selo. A arte é a mesma.

| Elite | Desde o nível | O que muda |
| :--- | :--- | :--- |
| **Blindada** | 5 | Começa com escudo que a Mira Livre quebra. O Break também estoura |
| **Veloz** | 3 | 1 golpe a mais por combo |
| **Sedenta** | 3 | Recupera 4% da vida quando acerta |
| **Refletora** | 9 | Devolve parte do dano do próprio elemento. O reflexo machuca, mas nunca derruba |
| **Furiosa** | 7 | Bate 15% mais forte a cada rodada, até 5 vezes |
| **Traiçoeira** | 11 | Mais golpes atrasados e fintas |

Vale o menor nível de quem está na área. Elite acima do seu nível não corre atrás de você.
Quando alguém sobe de nível e abre um poder, a próxima criatura a nascer na área onde ele anda é essa Elite, uma vez por área. Ela usa uma das 3 vagas de Elite; a chance de 1 em 8 não muda.

## Conta do dano
`Ataque × Potência ÷ 100 × 100 ÷ (100 + Defesa)`, vezes elemento, QTE (1,25) e Break (1,5). Arredonda só no fim, para o inteiro mais próximo, com mínimo de 1. Vida e Ataque sobem 4% por nível, do jogador e do inimigo. A Defesa da carta da frente soma na do Treinador: é o que faz um Tanque proteger.

## Depois do lançamento
* **2ª carta em campo** contra Boss, para quem joga sozinho.
* **Posição:** frente (mais dano e risco) ou trás, trocando por AP no próprio turno.
* **Corrente:** o Boss também arma cartas, e o jogador responde.
* **Combo de dupla:** pares definidos em `Configs/` liberam um ataque com cut-in.
