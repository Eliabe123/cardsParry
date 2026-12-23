#!/usr/bin/env python3
"""
Compara três jeitos de gastar o limite da semana. Simulador de papel, com SUPOSIÇÕES no topo.

Uso: python3 scripts/ritmo_sim.py

Trocar as suposições pelos números de "sessao.py relatorio" quando houver 3 sessões de cada IA.
"""

import random
from statistics import mean

JANELAS_POR_SEMANA = 9  # janelas cheias de 5h que cabem no limite semanal, por IA
ERRO_DE_RUMO = 0.15  # chance de uma janela ir para o lado errado sem ninguém notar
PERDA = 0.5  # quanto se perde do que é construído em cima do erro, até o dono jogar
FILA_A_POR_DIA = 3  # janelas que dependem do dono testar; o resto do dia vai para a Fila B
SEMANAS = 6
ALVO = 0.90


def rodar(jeito: str, por_dia: int, defasagem: int, rng: random.Random) -> dict:
    saldo, renova = [JANELAS_POR_SEMANA] * 2, [7, 7 + defasagem if defasagem else 7]
    venceu = uteis = gastas = dias_parados = 0.0
    for dia in range(SEMANAS * 7):
        for i in (0, 1):
            if dia == renova[i]:
                venceu += saldo[i]
                saldo[i], renova[i] = JANELAS_POR_SEMANA, renova[i] + 7
        if jeito == "queimar em 3 dias":
            cota = por_dia
        elif jeito == "2 por dia, fixo":
            cota = min(por_dia, 2)
        else:  # ritmo: cada IA só passa do ideal se for para não perder o que vence
            atraso = sum(max(0.0, saldo[i] - JANELAS_POR_SEMANA * (1 - ALVO * (1 - (renova[i] - dia - 1) / 7)))
                         for i in (0, 1))
            cota = min(por_dia, round(atraso))
        torto, hoje = False, 0
        for n in range(cota):
            com_saldo = [i for i in (0, 1) if saldo[i] >= 1]
            if not com_saldo:
                break
            if jeito == "ritmo":
                ia = min(com_saldo, key=lambda i: renova[i])
            else:
                ia = com_saldo[n % len(com_saldo)]
            saldo[ia] -= 1
            hoje += 1
            fila_b = jeito == "ritmo" and n >= FILA_A_POR_DIA
            uteis += 1 if fila_b or not torto else 1 - PERDA
            torto = torto or (not fila_b and rng.random() < ERRO_DE_RUMO)
        gastas += hoje
        dias_parados += hoje == 0
    total = gastas + venceu
    return {"usado": gastas / total, "uteis": uteis / SEMANAS, "parados": dias_parados / SEMANAS}


def main() -> None:
    print(f"{'jeito':20}{'PC livre por dia':>18}{'limite usado':>14}{'janelas úteis':>15}{'dias sem IA':>13}")
    for por_dia in (2, 3, 4, 6):
        for jeito in ("queimar em 3 dias", "2 por dia, fixo", "ritmo"):
            rng = random.Random(33)
            r = [rodar(jeito, por_dia, rng.randrange(7), rng) for _ in range(3000)]
            print(f"{jeito:20}{f'{por_dia} janelas':>18}{mean(x['usado'] for x in r):14.0%}"
                  f"{mean(x['uteis'] for x in r):11.1f}/sem{mean(x['parados'] for x in r):9.1f}/sem")


if __name__ == "__main__":
    main()
