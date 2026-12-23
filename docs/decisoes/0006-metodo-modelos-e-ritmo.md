# Decisão 0006: Método, Modelos e Ritmo

* **Data:** 2026-12-22
* **Status:** Aceita (o dono pediu para definir tudo em 2026-12-22, decisão 0007)

## Contexto
O dono quer precisão alta e perguntou se é melhor queimar o limite da semana em 3 dias ou chegar à renovação com 90% a 99% usado.

## Decisão
| Tema | Escolha | Motivo |
| :--- | :--- | :--- |
| Precisão | 6 portas pelo risco, casos de ouro e um comando de prova | Dá à IA uma resposta certa para comparar |
| Modelo | Escolhido pelo risco da Issue, em 4 níveis | Modelo forte em tarefa leve desperdiça |
| Ritmo | Seguir uma linha até 90% | Queimar deixa até 3,5 dias por semana sem IA |
| Quem joga | A IA que renova antes | O saldo dela vence primeiro |
| Sobra | Fila B, que não depende do dono | Evita inventar trabalho |
| Prazo | Só depois de 3 Issues medidas | Antes disso é chute |

## Regra de jogo que mudou
**1 tentativa de defesa por golpe**, no lugar da trava de 300 ms. Motivo e medida em `docs/ia/exemplo-completo.md`.

## Consequência
* O `verificar.py` vira a única forma de dizer "pronto".
* Mudar número de regra exige regravar os casos de ouro, de propósito: obriga a olhar o efeito.
