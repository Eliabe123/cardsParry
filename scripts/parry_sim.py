#!/usr/bin/env python3
"""
Quanto rende apertar o botão sem olhar? Mostra por que a defesa aceita 1 tentativa por golpe.

Uso: python3 scripts/parry_sim.py
Combos de 2 a 4 golpes, com 500 a 800 ms entre eles. A história está em docs/ia/exemplo-completo.md.
"""

import random

from referencia import JANELAS

JANELA, FOLGA = JANELAS["ParryWindowMs"], JANELAS["LateGraceMs"]
TRAVA_ANTIGA = 300


def regra_antiga(golpes: list, toques: list) -> int:
    """Apertar cedo travava por 300 ms e depois deixava tentar de novo."""
    certos, usados, trava = 0, 0, -1e9
    for golpe in golpes:
        while usados < len(toques) and toques[usados] <= golpe + FOLGA:
            toque = toques[usados]
            usados += 1
            if toque < trava:
                continue
            if golpe - toque > JANELA:
                trava = toque + TRAVA_ANTIGA
                continue
            certos += 1
            break
    return certos


def uma_tentativa(golpes: list, toques: list) -> int:
    certos, abre = 0, 0
    for golpe in golpes:
        primeiro = next((t for t in toques if abre < t <= golpe + FOLGA), None)
        certos += primeiro is not None and golpe - primeiro <= JANELA
        abre = golpe + FOLGA
    return certos


def main() -> None:
    rng = random.Random(1)
    print(f"{'aperta a cada':>14}{'regra antiga':>14}{'1 tentativa':>13}")
    for cadencia in (80, 120, 180, 250, 320, 400, 500):
        antiga = nova = total = 0
        for _ in range(4000):
            golpes = [700]
            for _ in range(rng.choice((1, 2, 3))):
                golpes.append(golpes[-1] + rng.choice((500, 650, 800)))
            toques, agora = [], rng.uniform(0, cadencia)
            while agora < golpes[-1] + 100:
                toques.append(agora)
                agora += cadencia * rng.uniform(0.9, 1.1)
            antiga += regra_antiga(golpes, toques)
            nova += uma_tentativa(golpes, toques)
            total += len(golpes)
        print(f"{cadencia:11} ms{antiga / total:14.0%}{nova / total:13.0%}")


if __name__ == "__main__":
    main()
