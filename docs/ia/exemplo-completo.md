# Exemplo Completo: o Julgamento do Parry

Caso real deste projeto, porta por porta. Usar como modelo de profundidade.

## Porta 1 — Entender
Frases que valem (`docs/jogo/2-combate.md`):
> Parry: 150 ms antes do impacto. Esquiva: 220 ms. Dentro da janela do Parry, a Esquiva é Perfeita.
> Golpe especial: Parry não funciona, Esquiva funciona, Armadilha é a resposta forte.
> Apertar cedo demais trava a defesa por um instante.

**Palavras sem definição:** quanto dura "um instante"? A Armadilha tem janela? Quem aperta depois do impacto tem folga?
As respostas existiam na configuração (300 ms, folga de 30 ms), menos a janela da Armadilha. **Buraco achado antes do código.** Virou regra: 220 ms.

## Porta 2 — Desenhar
```text
Pronto quando: cliente e servidor chamam a mesma função e dão a mesma resposta.
Arquivos: src/shared/Logic/DefenseJudge.luau (novo), tests/DefenseJudge.spec.luau (novo)
Entra: golpes, toques, janelas. Sai: resultado de cada golpe.
Fora: dano, AP, animação, rede.
```

## Porta 3 — Prever
Casos com a resposta escrita antes: limite de dentro, 1 ms fora, folga, golpe especial, combo inteiro, combo com 1 erro. E um de abuso, com o nome do que se esperava:

> **"Apertar sem parar não funciona"**

## A surpresa
A conta deu `Parry, Parry, Parry`. **O nome do caso dizia uma coisa, a regra fazia outra.**

A trava durava 300 ms e a janela, 180. Quem martelava o botão destravava quase sempre dentro da janela seguinte:

| Quem | Parry por golpe, regra antiga | Com 1 tentativa por golpe |
| :--- | :--- | :--- |
| Martelando a cada 80 ms | **73%** | 0% |
| Martelando a cada 250 ms | 48% | 0% |
| Batucando a cada 500 ms | 35% | 8% |
| Iniciante tentando de verdade | 44% | 44% |
| Médio | 73% | 73% |

São números de `python3 scripts/parry_sim.py`; os do iniciante e do médio são supostos. Sem ler a animação, a pessoa empatava com um jogador médio. A finta também não servia para nada, porque dava tempo de apertar de novo.

**Correção:** 1 tentativa por golpe. Ficou mais simples que a regra antiga: um número a menos e um comportamento que se explica em uma frase.

> **Lição:** o caso de abuso custou uma linha. Achar isso com jogadores custaria semanas e o ranking inteiro.

## Porta 4 — Construir
`DefenseJudge.luau`: 3 funções puras. Notar:
* Janelas chegam como argumento. O módulo não conhece `BalanceConfig`.
* O comentário explica **por que** cada golpe só abre depois do anterior, não o que a linha faz.
* Horário inválido (`NaN`) é tratado, porque `NaN > 150` é falso e passaria.

## Porta 5 — Provar
```text
Testes: 38 de 38 passaram.
```
`[TESTADO]` com um interpretador Lua comum, tirando os tipos do Luau. `[SUPOSIÇÃO]` que passa igual no Lune e no Studio: conferir na Issue #00.

## Porta 6 — Atacar
Oito sabotagens no código:

| Mudança de propósito | Testes que pegaram |
| :--- | :--- |
| `>` virou `>=` na janela | 4 |
| `<` virou `<=` na folga | 1 |
| Uma tentativa a mais | 2 |
| Golpe seguinte abre cedo demais | 9 |
| Parry vale no golpe especial | 1 |
| `<=` virou `<` na Esquiva Perfeita | 1 |
| Sem tratamento de `NaN` | 1 |
| Combo vazio dá contra-ataque | **0** → teste criado |

## O que copiar deste exemplo
1. Regra citada, buraco perguntado.
2. Caso de abuso com nome que diz o que se espera.
3. Resposta certa calculada **fora** do código testado.
4. Dizer o que foi testado e onde.
