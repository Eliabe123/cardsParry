# Crítica luta, 3ª rodada

Fotos: o número é a hora no canto. "Folha" = só vi o quadro pequeno. Código em `.obra/critica3_codigo`.

## Notas
| Linha | Nota | Prova | Falta para o 9 |
| :-- | :-- | :-- | :-- |
| Quadros de cada animação | 9 | As 17 criaturas comuns agora têm corpo próprio para preparo, golpe e susto (SpriteArt 1018 a 1026), em 10, 9 e 7 tempos (SpriteGen 63 a 84). Pedraio ergue os punhos e desaba no chão (derrota, 145317 e 145319). Ventania investe de cabeça baixa (155545). | Nada para a nota. |
| Estados do personagem | 9 | Escudo na mão no Parry e Raiz tonta com o pé no ar (153055), giro na esquiva (155545), braços na vitória (164613), os dois caídos no chão na derrota (145322 a 145326). | Nada para a nota. |
| Silhueta | 8,5 | Contei 15 das 20 espécies nas folhas, nenhuma confundida com outra. O corpo muda de contorno em cada golpe. | Não há prova só com a sombra, e 5 espécies não apareceram. |
| Parry | 9 | O som do Parry sobe 42 dB no meio e 25 nos piores 10%; o "lá vem", 31,8; o "já!", 35,3. Anel no contato, carta que brilha, inimigo que entorta (155403, 153055). O aviso tem contorno preto e engrossa (161050). | Nada para a nota. O sino do golpe especial é o ponto fraco (defeito 2). |
| 5 coisas se mexendo nas arenas | 9 | 151647: chama, raio, cristais, faíscas, pedras no ar. 164431: moinhos, nuvens, pássaros, pipa, pólen. 155504: rajadas, bandeirinhas, fogo, pedras, poeira. | Nada para a nota. |
| Leitura da luta em 3 segundos | 8,5 | Lados fixos, dois botões grandes, mensagem maior que a dica, nada tapa o rosto do Chefe. | Limpar o que sobra do golpe da pessoa quando o inimigo já avisa (defeito 1), e a frase que mente na barra (defeito 3). |
| Chefe por fases | 9 | Notas da música diferentes nas 3 partes do Chefe 1 e do 2 (medidas). A arena muda. "Não acabou..." aparece no silêncio (folha, 155452). A galhada fica inteira abaixo do painel (155428). | Nada para a nota. |
| Música com a luta | 9 | Gravação: luta comum e as partes dos Chefes tocam notas diferentes. No código: sobe um tom e acelera 6% por fase, cala a melodia na defesa, abafa e bate como coração com menos de 30% de vida, tem virada, vitória e derrota (Music.luau). Volume de -14,7 LUFS, sem estourar. | Nada para a nota. Vida baixa, virada e Chefe 3 não têm medida. |
| Sem som e sem cor | 9 | Roda, quadrado e losango; no "já!" os pontos quase dobram e encostam (161050 contra 155428). Com "Menos clarão" o texto fala do desenho, não do clarão (CombatController 1250 e 1251). | Nada para a nota. |
| Parece feita para este jogo? | 9 | Losango de carta aceso no chão, arena que vira a casa da carta, golpe em quadradinhos, costelas da toca em volta da Tocaia. | Nada para a nota. |
| O que dá para tirar | 8,5 | A tela está limpa no turno da pessoa (152548, 172919). | Ver "Dá para tirar". |

## Defeitos antigos
| Defeito | Hoje | Prova |
| :-- | :-- | :-- |
| luta2-1 aviso some no Chefe | sumiu | 155428 (pelagem branca), 164746 (dentes cor de osso) e 161050 (lava): lê-se nos três. |
| luta2-2 mensagem menor que a dica | sumiu | "DEFENDA!" e "Seu turno" grandes em todas; `fitSize`, linha 680. |
| luta2-3 AGORA! cedo demais | melhorou | "Espere o verde" escuro antes, AGORA! no verde (folha, 161014). Depois do verde a frase fica errada: defeito 3. |
| luta2-4 Chefe tapa a carta | sumiu | 155545 e 155403: a galhada e o focinho param ao lado da carta, inteira à vista. |
| luta2-5 "Menos clarão" | sumiu no código | Textos próprios e pontos que engrossam (PixelFx 253 a 268). Sem foto com a opção ligada. |
| luta2-6 silêncio do Chefe | sumiu | "Não acabou..." (folha, 155452) e o passo lento (CombatController 2101 a 2116). |
| luta2-7 números na cena da fase | sumiu | `C.cinema` apaga os "Popup" (2215) e `popup` não nasce no filme (116). Cenas 160806 e 155345 limpas. |
| luta2-8 galhada atrás do painel | sumiu | 155428: a ponta fica abaixo do painel, no meio do preparo. Só vi no PC. |
| luta-7 Treinador caído boiando | sumiu | 145322 a 145326: deitado no chão, com a carta caída ao lado. |
| luta-9 palavras cortadas ou uma na outra | melhorou | Depois do conserto, "1260" e "REAÇÃO!" saem separados (folha, 155426). Antes, "REAÇÃO!607" era um borrão (folha, 133708). Falta o defeito 1. |

## Defeitos de agora
### 1. O resto do golpe da pessoa fica em cima do primeiro aviso do inimigo (média)
* **Prova:** nas duas folhas sorteadas, 7 dos 10 quadros com "DEFENDA!" ainda têm número, nome da técnica ou "REAÇÃO!" na tela: 130306, 130425, 150745, 152545, 153053, 155939 e 172922. Em 152545 e 155939 o anel já fechou em volta de um corpo com número ao lado; em 155426 "REAÇÃO!" está dentro da roda do Chefe. A conta: o dano da técnica sai em 0,3 s e vive 1,1 s; o primeiro aviso começa em 0,6 s e bate em 1,25 s.
* **Conserto:** CombatController, `warnHit`, no ramo dos avisos de verdade, quando `i == 1`: para cada peça "Popup" do workspace, levar a letra e o contorno a transparência 1 em 0,15 s, e dar `table.clear(recent)`. A barra de vida já mostra o rastro branco do dano. Não mexe em tempo nem em regra.

### 2. O primeiro som do golpe especial quase não se ouve (média)
* **Prova:** som-volta3, `bell`: 11,2 dB no meio e 5,5 nos piores 10%. A meta do projeto é 12 e 6, e o aviso comum tem 31,8. É o único golpe que o Parry não segura. A finta (`fake`) também fica em 10,2. O segundo som do especial (`gosp`, 32) está bom, mas só chega 0,32 s antes do golpe.
* **Conserto:** Sfx.luau, linhas 23 a 25: `bell1` vol 2,2 para 3; `bell2` 1,9 para 2,6; `fake` 1,6 para 2,1. O teto do volume é 3 (`math.min`). Medir de novo com `espectro.py`.

### 3. Depois que o risco passa do verde, o botão continua dizendo "Espere o verde" (média)
* **Prova:** 155504: risco no fim da barra, já fora do verde, e "Espere o verde". Não vem outro verde: quem obedece fica parado. O laço só conhece dentro e fora (`qteHot`, 1361).
* **Conserto:** no laço da barra, quando `ms > qte.target + qte.window`, trocar uma vez o texto para `two("Passou!", "Too late!")`. O toque continua valendo o mesmo.

### 4. O quadrado do golpe segurado entra atrás do botão PARRY (pequena)
* **Prova:** 155525: três dos dezesseis pontos, com o canto de baixo à direita, somem atrás do botão. O canto é o que diz a forma.
* **Conserto:** `warnHit`, onde nasce o `Fx.tell`: para Chefe com `name == "hold"`, usar 1,2 no lugar de 1,35.

### 5. Na Pluma agachada a roda fecha em cima do ar (pequena)
* **Prova:** 164243: o centro da roda está uns 30 pontos acima do meio do corpo, um terço do raio. Metade de cima vazia, pés de fora no fim. `enemyCenter` usa sempre a mesma altura (0,28 do tamanho), e o preparo novo dela é baixo. Em Geodo e Pedraio está certo.
* **Conserto:** em `drawTells`, se a espécie for `pluma`, descer `at` em 0,14 do tamanho. Olhar também Bolha, que murcha no preparo.

### 6. A faixa do Domínio tapa o cabelo do Treinador, e a carta tapa o "C" de "Chão Firme" (pequena)
* **Prova:** 151647. O título marrom sobre marrom escuro é o texto mais apagado da luta. O desenho de golpe do Geodo é mais largo que o espaço de 54 dado a ele em `cardStrip`.
* **Conserto:** `cardStrip`: textos de x 90 para 104 (largura -116 e -110); altura da faixa 66 para 58; no Domínio, clarear o título com 0,5 no lugar de 0,25.

## Dá para tirar
* A palavra "REAÇÃO!" sai duas vezes no mesmo instante: na faixa e em cima do inimigo (CombatController 1658). A da faixa é trocada por "DEFENDA!" logo depois. Ficar só com a de cima do inimigo.
* O nome da técnica em cima do Treinador assim que o inimigo avisa (defeito 1).

## Não vi
* Celular na luta, luta em grupo, controle na mão: todas as fotos são do PC.
* Quadros por segundo.
* "Menos clarão" ligado, golpe especial (losango roxo) e finta em foto grande.
* O encontro "-592 devolvido" com "Racha ao Meio" (folha, 153053): no quadro pequeno parecem encostados, e não há foto solta dessa hora.
* Vida baixa, virada e Chefe 3 no som medido.
* A sombra das 20 cartas, uma por uma.
* 164806 mostra o botão verde com o texto antigo, com o risco a um passo do verde. Parece um quadro no meio da troca; não contei como defeito.
* O que só gente pode dizer: se o tempo do dedo é justo e se a música emociona.
