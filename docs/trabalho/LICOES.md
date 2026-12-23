# Lições

Erro que ensinou alguma coisa. A IA lê antes de planejar uma Issue Normal ou Crítica. Uma linha por lição, com o que passou a ser feito. Se um script puder conferir, melhor ainda.

| # | O que aconteceu | O que fazemos desde então | Conferido por |
| :--- | :--- | :--- | :--- |
| L1 | Apertar sem parar acertava até 73% dos Parries, igual a um jogador médio | Toda regra de toque tem um caso de abuso | `tests/casos/defesa_combo.json`, `scripts/parry_sim.py` |
| L2 | A fórmula do dano não dizia onde arredondar | Toda conta diz onde arredonda e qual é o mínimo | `tests/casos/dano.json` |
| L3 | Levar amigo iniciante derrubava a chance de vencer o Boss 3 de 33% para 13% | Regra de grupo é medida com grupo **misto**, não só com iguais | `scripts/coop_sim.py` |
| L4 | Regras novas empilhadas no fim do documento contradiziam as antigas | Regra nova entra no lugar da antiga | Revisão |
| L5 | A captura dependia do Break, mas o mob morria antes de quebrar | Ao ligar duas mecânicas, simular as duas juntas | `scripts/combat_sim.py` |

## Placar por seção
Preencher no fim de cada seção do roadmap.

| Seção | Issues | Bugs que o dono achou | Issues que voltaram | O que mudar |
| :--- | :--- | :--- | :--- | :--- |
| 1.1 | | | | |
