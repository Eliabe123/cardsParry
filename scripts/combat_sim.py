#!/usr/bin/env python3
"""
Simulador de papel do combate. Não usa Roblox: serve para comparar regras antes de programar.

Uso: python3 scripts/combat_sim.py

Os perfis de jogador são SUPOSIÇÕES (erro de tempo em ms e chance de cair numa finta).
Troque pelos números reais do primeiro playtest.
"""

import random
from dataclasses import dataclass, field, replace
from math import erf, sqrt
from statistics import mean

PLAYERS = {"iniciante": (110, 0.25), "medio": (65, 0.12), "expert": (35, 0.04)}


@dataclass(frozen=True)
class Rules:
    parry_ms: int = 150
    dodge_ms: int = 220
    grace_ms: int = 30
    max_ap: int = 9
    aim_limit: int = 99          # tiros por turno
    aim_repeat: float = 1.0      # força de cada tiro seguinte no mesmo turno
    turn_ap: int = 0             # AP ganho no começo de cada turno
    dodge_fail: float = 1.0      # dano recebido ao errar a Esquiva
    counter_power: int = 120     # potência fixa do contra-ataque
    counter_per_hit: int = 0     # ou potência por golpe aparado
    boss_hp: int = 2600
    hit_damage: int = 95
    trainer_hp: int = 600
    card_hp: int = 420
    posture: int = 300
    parry_posture: int = 10
    dodge_posture: int = 0       # Postura por Esquiva Perfeita
    dodge_streak_ap: int = 0     # a cada N esquivas perfeitas, +1 AP
    feint: float = 0.0           # finta do inimigo: soma na chance de ler errado
    combos: tuple = field(default=(3, 4, 5))


def success(window: float, sd: float, misread: float) -> float:
    return (1 - misread) * erf(window / 2 / (sd * sqrt(2)))


def fight(rules: Rules, player: str, defense: str, spam_aim: bool, rng: random.Random) -> dict:
    sd, misread = PLAYERS[player]
    misread = min(0.9, misread + rules.feint)
    p_parry = success(rules.parry_ms + rules.grace_ms, sd, misread)
    p_dodge = success(rules.dodge_ms + rules.grace_ms, sd, misread)
    hp, posture = rules.boss_hp, 0
    trainer, card, cards_left = rules.trainer_hp, rules.card_hp, 5
    ap, sync, broken, perfect = 3, 0, False, 0
    dmg = {"skill": 0.0, "mira": 0.0, "contra": 0.0, "overdrive": 0.0, "basico": 0.0}
    gained = wasted = fallen = 0
    first_break = hp_at_break = 0

    def hit(power, kind):
        nonlocal hp
        value = 78 * power / 100 * 100 / 150 * (1.5 if broken else 1)
        hp -= value
        dmg[kind] += value

    def gain(n):
        nonlocal ap, gained, wasted
        gained += n
        extra = max(0, ap + n - rules.max_ap)
        ap = min(rules.max_ap, ap + n)
        wasted += extra

    for turn in range(1, 61):
        gain(rules.turn_ap)
        reserve = 0 if spam_aim else 4
        shots, force = 0, 1.0
        while ap > reserve and shots < rules.aim_limit and (spam_aim or ap > 6):
            ap -= 1
            hit(35 * force, "mira")
            posture += 8 * force
            force *= rules.aim_repeat
            shots += 1
        qte = 1.25 if rng.random() < p_dodge else 1.0
        if sync >= 100:
            sync = 0
            hit(400, "overdrive")
            posture += 60
        elif ap >= 4:
            ap -= 4
            hit(220 * qte, "skill")
            posture += 45
            sync = min(100, sync + 10)
        elif ap >= 2:
            ap -= 2
            hit(110 * qte, "skill")
            posture += 25
            sync = min(100, sync + 10)
        else:
            hit(60, "basico")
            posture += 12
            gain(2)
        if hp <= 0:
            break
        broken = False
        if posture >= rules.posture:
            posture, broken = 0, True
            if not first_break:
                first_break, hp_at_break = turn, hp / rules.boss_hp
            continue
        combo = rng.choice(rules.combos)
        parried = 0
        for _ in range(combo):
            use_parry = defense == "parry" or (defense == "misto" and rng.random() < 0.5)
            if use_parry and rng.random() < p_parry:
                parried += 1
                gain(1)
                sync = min(100, sync + 6)
                posture += rules.parry_posture
            elif not use_parry and rng.random() < p_dodge:
                if rng.random() < p_parry / p_dodge:
                    perfect += 1
                    posture += rules.dodge_posture
                    if rules.dodge_streak_ap and perfect % rules.dodge_streak_ap == 0:
                        gain(1)
            else:
                taken = rules.hit_damage * 0.7 * (1.0 if use_parry else rules.dodge_fail)
                if rng.random() < 0.35:
                    trainer -= taken
                else:
                    card -= taken
                if card <= 0:
                    fallen += 1
                    if cards_left == 0:
                        trainer = 0
                    else:
                        cards_left -= 1
                        card = rules.card_hp
        if trainer <= 0:
            break
        if parried == combo:
            hit(rules.counter_per_hit * combo if rules.counter_per_hit else rules.counter_power, "contra")
            posture += 30
            if hp <= 0:
                break
    total = sum(dmg.values()) or 1
    return {"win": hp <= 0, "turns": turn, "waste": wasted / max(1, gained), "fallen": fallen,
            "broke": bool(first_break), "hp_at_break": hp_at_break,
            **{k: v / total for k, v in dmg.items()}}


BEFORE = Rules()
ATUAL = replace(BEFORE, aim_limit=3, aim_repeat=0.7, counter_power=0, counter_per_hit=30,
                dodge_streak_ap=2, dodge_posture=5, turn_ap=1, dodge_fail=0.6)

# Iguais a BalanceConfig.Enemies. O segundo valor é a duração de um turno, em segundos (suposição).
ENEMIES = {
    "Mob comum": (replace(ATUAL, boss_hp=400, posture=90, hit_damage=60, combos=(1, 2, 3)), 14),
    "Boss 1": (replace(ATUAL, boss_hp=1800, hit_damage=95, combos=(2, 3, 4)), 20),
    "Boss 2": (replace(ATUAL, boss_hp=2300, hit_damage=120, combos=(3, 4, 5), feint=0.10), 20),
    "Boss 3": (replace(ATUAL, boss_hp=2500, hit_damage=140, combos=(4, 5, 6), feint=0.12), 20),
}


def summary(runs: int = 2000) -> None:
    """Vitória na primeira tentativa, duração e chance de quebrar antes de matar."""
    print(f"{'inimigo':11}{'jogador':11}{'defesa':9}{'vitoria':>8}{'min':>6}{'quebra':>8}{'assistido':>11}")
    for name, (rules, seconds) in ENEMIES.items():
        easy = replace(rules, parry_ms=350, dodge_ms=450)
        for player in PLAYERS:
            for defense in ("parry", "misto", "esquiva"):
                rng = random.Random(33)
                r = [fight(rules, player, defense, False, rng) for _ in range(runs)]
                e = [fight(easy, player, defense, False, rng) for _ in range(runs)]
                print(f"{name:11}{player:11}{defense:9}{mean(x['win'] for x in r):8.0%}"
                      f"{mean(x['turns'] for x in r) * seconds / 60:6.1f}"
                      f"{mean(x['broke'] for x in r):8.0%}{mean(x['win'] for x in e):11.0%}")


if __name__ == "__main__":
    summary()
