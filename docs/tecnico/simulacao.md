# Simulação de Combate

Rodar de novo: `python3 scripts/combat_sim.py`

## O que é e o que não é
* 2.000 lutas por linha, no nível do jogador, primeira tentativa.
* **Suposições:** precisão de cada tipo de jogador, chance de cair em finta e duração do turno.
* **Não modela:** cura, sinergia, armadilha, elemento, troca de carta nem PvP. No jogo, tudo isso ajuda o jogador.
* Trocar as suposições pelos números da Issue #43 e do Portão.

## Resultado
```text
inimigo    jogador    defesa    vitoria   min  quebra  assistido
Mob comum  iniciante  parry        100%   1.1    100%       100%
Mob comum  iniciante  misto        100%   1.1    100%       100%
Mob comum  iniciante  esquiva      100%   1.1    100%       100%
Mob comum  medio      parry        100%   1.0     98%       100%
Mob comum  medio      misto        100%   1.1    100%       100%
Mob comum  medio      esquiva      100%   1.1    100%       100%
Mob comum  expert     parry        100%   0.9     99%       100%
Mob comum  expert     misto        100%   1.0     99%       100%
Mob comum  expert     esquiva      100%   1.1    100%       100%
Boss 1     iniciante  parry         74%   5.1    100%       100%
Boss 1     iniciante  misto         80%   6.1    100%       100%
Boss 1     iniciante  esquiva       99%   7.1    100%       100%
Boss 1     medio      parry        100%   4.2    100%       100%
Boss 1     medio      misto        100%   5.3    100%       100%
Boss 1     medio      esquiva      100%   6.5    100%       100%
Boss 1     expert     parry        100%   3.6    100%       100%
Boss 1     expert     misto        100%   4.8    100%       100%
Boss 1     expert     esquiva      100%   6.0    100%       100%
Boss 2     iniciante  parry          2%   3.6     86%        53%
Boss 2     iniciante  misto          4%   4.4     90%        51%
Boss 2     iniciante  esquiva        9%   6.2     99%        61%
Boss 2     medio      parry         74%   4.9    100%        97%
Boss 2     medio      misto         78%   6.1    100%        96%
Boss 2     medio      esquiva       93%   7.9    100%        98%
Boss 2     expert     parry        100%   4.3    100%       100%
Boss 2     expert     misto        100%   5.7    100%       100%
Boss 2     expert     esquiva      100%   7.4    100%       100%
Boss 3     iniciante  parry          0%   2.5     61%        20%
Boss 3     iniciante  misto          0%   3.0     66%        10%
Boss 3     iniciante  esquiva        0%   4.4     91%        15%
Boss 3     medio      parry         41%   4.1     99%        86%
Boss 3     medio      misto         32%   5.2     99%        74%
Boss 3     medio      esquiva       59%   7.4    100%        80%
Boss 3     expert     parry         98%   4.4    100%        98%
Boss 3     expert     misto         94%   5.8    100%        96%
Boss 3     expert     esquiva       99%   7.3    100%        98%
```
`quebra`: lutas em que o inimigo entrou em Break antes de morrer. `assistido`: vitória com o tempo assistido.

## O que ela já mudou
| Achado | Ajuste |
| :--- | :--- |
| Esquiva era pior que Parry até para iniciante | Errar a Esquiva causa 60% do dano, e a cada 2 perfeitas dá `+1 AP` |
| Mira em excesso virava a ação principal | Até 3 tiros, cada um com 70% da força do anterior |
| Teto de AP por Parry não era necessário | Removido |
| Com 300 de Postura, mob comum quase nunca quebrava antes de morrer | Postura 90 para mob comum |
| Só existia 1 Boss calculado | Três, cada um mais difícil |

Iniciante quase não vence os Bosses 2 e 3 na primeira tentativa sem o tempo assistido. É esperado: até lá ele treinou por horas. Se o teste real mostrar o contrário, reduzir o dano antes da vida.

---

# Simulação de Co-op

Rodar de novo: `python3 scripts/coop_sim.py`

* Cada coluna é o mesmo time com 1, 2, 3 e 4 pessoas. Com 1, o resultado bate com o simulador de cima.
* **Suposições:** 10 s para o grupo escolher, 1,5 s de animação por pessoa e 10 s de turno inimigo.
* **Não modela:** classe, cura, Reação em Dupla, nível diferente nem conversa. Medir na Issue #45.

```text
inimigo   time                      1 pessoa(s)     2 pessoa(s)     3 pessoa(s)     4 pessoa(s)
Boss 1    4 medios                   100%  5.7m      100%  5.6m      100%  5.8m      100%  6.0m
Boss 1    4 iniciantes                82%  6.6m      100%  6.7m      100%  6.9m      100%  7.1m
Boss 1    medio + iniciantes         100%  5.7m      100%  6.1m      100%  6.5m      100%  7.0m
Boss 1    expert + iniciantes        100%  5.1m      100%  5.6m      100%  6.1m      100%  6.6m
Boss 2    4 medios                    78%  6.5m       99%  6.7m      100%  6.9m      100%  7.2m
Boss 2    4 iniciantes                 3%  4.7m       37%  7.1m       65%  8.2m       82%  8.8m
Boss 2    medio + iniciantes          78%  6.5m       96%  7.8m       99%  8.6m      100%  9.3m
Boss 2    expert + iniciantes        100%  6.1m      100%  7.1m      100%  7.9m      100%  8.7m
Boss 3    4 medios                    31%  5.5m       86%  6.8m       98%  7.2m      100%  7.5m
Boss 3    4 iniciantes                 0%  3.2m        1%  5.0m        6%  6.2m       10%  7.1m
Boss 3    medio + iniciantes          31%  5.5m       61%  7.5m       75%  8.7m       82%  9.5m
Boss 3    expert + iniciantes         95%  6.2m       98%  7.3m       99%  8.2m       99%  9.1m

Esperar a vez ou agir junto (Boss 2, 4 medios):
  um de cada vez   15.4 min
  todos juntos      7.2 min

XP e Gold por minuto, comparado a jogar sozinho (mob comum, medio):
  1 pessoa(s): 1.00x
  2 pessoa(s): 1.15x
  3 pessoa(s): 1.15x
  4 pessoa(s): 1.13x
```

| Achado | Regra |
| :--- | :--- |
| Um de cada vez dobraria a duração da luta | Todos agem juntos |
| Com o dobro de vida por pessoa, amigo iniciante atrapalhava | `+80%`, e quem sai leva a parte dele |
| Quarteto ganharia menos por minuto do que jogando sozinho | Laço de 10%, 15% e 20% |
| Quarteto de iniciantes quase não vence o Boss 3 | Esperado. Com treino ou tempo assistido, melhora |

## #01 — limite do botão de teste no Studio

[TESTADO] A meta é permitir dois toques seguidos e conter repetições. Sem filtro, A faria cinco pedidos, três no segundo 10, um em 10,999 e outro em 11. Com o limite, passam o primeiro, o segundo e o quinto. B mantém sua própria janela. Prova em `tests/RequestGuard.spec.luau`.

## #43 — tempos do combo de demonstração

[TESTADO] Antes havia um impacto aos 700 ms do preparo. O combo usa impactos aos 700, 1.100 e 1.200 ms dos seus respectivos preparos, com movimento falso aos 500 ms do terceiro. `ParryPrototype.spec.luau` conferiu os horários e confirmou que elevar os mínimos de preparo e espaçamento desloca os impactos conforme a configuração.

[TESTADO] Três Parries deixam 100 de vida e dão contra-ataque. Trocar um deles por Esquiva Perfeita conserva a vida e cancela o contra-ataque. Errar os três deixa 40 de vida. [LI] As janelas seguem em 150 ms de Parry, 220 ms de Esquiva e 30 ms de folga. A leitura dos ritmos em celulares reais aguarda o teste com pessoas.
