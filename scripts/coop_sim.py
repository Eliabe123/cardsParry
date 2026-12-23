#!/usr/bin/env python3
"""
Simulador de papel da luta em grupo (1 a 4 jogadores). Usa as mesmas regras do combat_sim.py.

Uso: python3 scripts/coop_sim.py

Supõe: todos agem ao mesmo tempo, o golpe vem para todos e cada um se defende sozinho.
Não modela classe, cura, elemento nem conversa entre amigos. Tudo isso ajuda o grupo.
"""

import random
from statistics import mean

from combat_sim import ENEMIES, PLAYERS, Rules, success

# Iguais a BalanceConfig.Coop
HP_SCALE = {n: 1 + 0.8 * (n - 1) for n in (1, 2, 3, 4)}
POSTURE_SCALE = dict(HP_SCALE)
BOND = {1: 1.0, 2: 1.10, 3: 1.15, 4: 1.20}  # XP e Gold
REVIVE_HP = 0.4
REVIVES_EACH = 1
FAIR_EXIT = True  # quem sai de vez leva a parte dele da vida do Boss
COUNTER_BONUS = 0.15  # contra-ataque em grupo: +15% por pessoa além da primeira

# Duração de uma rodada, em segundos (suposição)
THINK, ENEMY_TURN, HERO_ANIMATION = 10, 10, 1.5


class Hero:
    def __init__(self, rules: Rules, player: str, defense: str, assisted: bool = False):
        sd, misread = PLAYERS[player]
        misread = min(0.9, misread + rules.feint)
        parry_ms, dodge_ms = (350, 450) if assisted else (rules.parry_ms, rules.dodge_ms)
        self.p_parry = success(parry_ms + rules.grace_ms, sd, misread)
        self.p_dodge = success(dodge_ms + rules.grace_ms, sd, misread)
        self.defense = defense
        self.trainer, self.card, self.cards_left = rules.trainer_hp, rules.card_hp, 5
        self.ap, self.sync, self.perfect = 3, 0, 0
        self.revived = 0
        self.down = False
        self.down_rounds = 0


def fight(rules: Rules, team: list, rng: random.Random, sequential: bool = False) -> dict:
    n = len(team)
    heroes = [Hero(rules, *member) for member in team]
    hp = rules.boss_hp * HP_SCALE[n]
    limit = rules.posture * POSTURE_SCALE[n]
    posture, broken = 0.0, False
    first_break = False
    seconds = 0.0
    active = n  # quem ainda pode lutar ou ser levantado

    for turn in range(1, 61):
        think = THINK * sum(not h.down for h in heroes) if sequential else THINK
        seconds += think + HERO_ANIMATION * n + ENEMY_TURN
        power_bonus = 1.5 if broken else 1.0
        fallen = [h for h in heroes if h.down and h.revived < REVIVES_EACH]
        for h in heroes:
            if h.down:
                h.down_rounds += 1
                if rng.random() < h.p_dodge:  # "Último Fôlego": quem caiu ajuda com 1 AP
                    ally = min((x for x in heroes if not x.down), key=lambda x: x.ap, default=None)
                    if ally:
                        ally.ap = min(rules.max_ap, ally.ap + 1)
                continue
            h.ap = min(rules.max_ap, h.ap + rules.turn_ap)
            if fallen:
                friend = fallen.pop()
                friend.down, friend.revived = False, friend.revived + 1
                friend.trainer = rules.trainer_hp * REVIVE_HP
                friend.cards_left = max(friend.cards_left, 1)
                friend.card = rules.card_hp
                continue
            power, shots, force = 0.0, 0, 1.0
            while h.ap > 6 and shots < rules.aim_limit:
                h.ap -= 1
                power += 35 * force
                posture += 8 * force
                force *= rules.aim_repeat
                shots += 1
            qte = 1.25 if rng.random() < h.p_dodge else 1.0
            if h.sync >= 100:
                h.sync = 0
                power += 400
                posture += 60
            elif h.ap >= 4:
                h.ap -= 4
                power += 220 * qte
                posture += 45
                h.sync = min(100, h.sync + 10)
            elif h.ap >= 2:
                h.ap -= 2
                power += 110 * qte
                posture += 25
                h.sync = min(100, h.sync + 10)
            else:
                power += 60
                posture += 12
                h.ap = min(rules.max_ap, h.ap + 2)
            hp -= 78 * power / 100 * 100 / 150 * power_bonus
        if hp <= 0:
            break
        broken = False
        if posture >= limit:
            posture, broken, first_break = 0.0, True, True
            continue
        combo = rng.choice(rules.combos)
        countering = 0
        for h in heroes:
            if h.down:
                continue
            parried = 0
            for _ in range(combo):
                use_parry = h.defense == "parry" or (h.defense == "misto" and rng.random() < 0.5)
                if use_parry and rng.random() < h.p_parry:
                    parried += 1
                    h.ap = min(rules.max_ap, h.ap + 1)
                    h.sync = min(100, h.sync + 6)
                    posture += rules.parry_posture
                elif not use_parry and rng.random() < h.p_dodge:
                    if rng.random() < h.p_parry / h.p_dodge:
                        h.perfect += 1
                        posture += rules.dodge_posture
                        if h.perfect % rules.dodge_streak_ap == 0:
                            h.ap = min(rules.max_ap, h.ap + 1)
                else:
                    taken = rules.hit_damage * 0.7 * (1.0 if use_parry else rules.dodge_fail)
                    if rng.random() < 0.35:
                        h.trainer -= taken
                    else:
                        h.card -= taken
                    if h.card <= 0:
                        if h.cards_left == 0:
                            h.trainer = 0
                        else:
                            h.cards_left -= 1
                            h.card = rules.card_hp
                if h.trainer <= 0:
                    h.down = True
                    break
            if parried == combo:
                countering += 1
        if all(h.down for h in heroes):
            break
        remaining = sum(not h.down or h.revived < REVIVES_EACH for h in heroes)
        if FAIR_EXIT and remaining < active:  # quem sai de vez leva a parte dele da vida do Boss
            ratio = HP_SCALE[remaining] / HP_SCALE[active]
            hp, posture, limit = hp * ratio, posture * ratio, limit * ratio
            active = remaining
        if countering:
            power = rules.counter_per_hit * combo * countering * (1 + COUNTER_BONUS * (countering - 1))
            hp -= 78 * power / 100 * 100 / 150
            posture += 30 * countering
            if hp <= 0:
                break
    return {"win": hp <= 0, "turns": turn, "min": seconds / 60, "broke": first_break,
            "down": mean(h.down_rounds for h in heroes) / turn}


TEAMS = {
    "4 medios": [("medio", "misto")] * 4,
    "4 iniciantes": [("iniciante", "misto")] * 4,
    "medio + iniciantes": [("medio", "misto")] + [("iniciante", "esquiva")] * 3,
    "expert + iniciantes": [("expert", "misto")] + [("iniciante", "esquiva")] * 3,
}


def summary(runs: int = 2000) -> None:
    """Vitória na primeira tentativa e minutos, com 1, 2, 3 e 4 pessoas de cada time."""
    print(f"{'inimigo':10}{'time':21}" + "".join(f"{f'{n} pessoa(s)':>16}" for n in HP_SCALE))
    for name in ("Boss 1", "Boss 2", "Boss 3"):
        rules = ENEMIES[name][0]
        for label, team in TEAMS.items():
            cells = []
            for n in HP_SCALE:
                rng = random.Random(33)
                r = [fight(rules, team[:n], rng) for _ in range(runs)]
                cells.append(f"{mean(x['win'] for x in r):9.0%} {mean(x['min'] for x in r):4.1f}m")
            print(f"{name:10}{label:21}" + "".join(f"{c:>16}" for c in cells))

    print("\nEsperar a vez ou agir junto (Boss 2, 4 medios):")
    for label, sequential in (("um de cada vez", True), ("todos juntos", False)):
        rng = random.Random(33)
        r = [fight(ENEMIES["Boss 2"][0], TEAMS["4 medios"], rng, sequential) for _ in range(runs)]
        print(f"  {label:16}{mean(x['min'] for x in r):5.1f} min")

    print("\nXP e Gold por minuto, comparado a jogar sozinho (mob comum, medio):")
    alone = None
    for n in HP_SCALE:
        rng = random.Random(33)
        r = [fight(ENEMIES["Mob comum"][0], TEAMS["4 medios"][:n], rng) for _ in range(runs)]
        rate = BOND[n] * mean(x["win"] for x in r) / mean(x["min"] for x in r)
        alone = alone or rate
        print(f"  {n} pessoa(s): {rate / alone:.2f}x")


if __name__ == "__main__":
    summary()
