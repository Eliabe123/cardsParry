#!/usr/bin/env python3
"""
Casos de ouro: a resposta certa de cada regra pura, calculada fora do Luau.

  python3 scripts/referencia.py             # confere se tests/casos/ está em dia
  python3 scripts/referencia.py --gravar    # grava de novo, depois de mudar uma regra aprovada

Os números vêm do BalanceConfig.luau. Mudou o número lá, este script acusa até regravar.
O teste em Luau lê o mesmo JSON. Se os dois discordarem, um deles entendeu a regra errado:
voltar ao docs/jogo/ antes de mexer em qualquer um.
"""

import json
import math
import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
CASOS = RAIZ / "tests" / "casos"
CONFIG = (RAIZ / "src/shared/Configs/BalanceConfig.luau").read_text(encoding="utf-8")


def numero(nome: str) -> float:
    achados = re.findall(rf"\b{nome} = ([\d.]+)(?: / ([\d.]+))?", CONFIG)
    if len(achados) != 1:
        raise SystemExit(f"BalanceConfig: {nome} aparece {len(achados)} vezes, esperava 1")
    a, b = achados[0]
    return float(a) / float(b) if b else float(a)


def bloco(nome: str) -> dict[str, float]:
    m = re.search(rf"\b{nome} = \{{([^{{}}]*)\}}", CONFIG)
    return {k: float(v) for k, v in re.findall(r"\[?(\w+)\]? = ([\d.]+)", m[1])}


JANELAS = {**bloco("Expedition"), "LateGraceMs": numero("LateGraceMs")}


# ---------- regras


def julgar(golpe: dict, toque: dict, esquiva_liberada: bool = True) -> str:
    cedo = golpe["ImpactMs"] - toque["AtMs"]
    acao, especial = toque["Action"], golpe["Telegraph"] == "SpecialTrap"
    if cedo > JANELAS["ParryWindowMs" if acao == "Parry" else "DodgeWindowMs"]:
        return "TooEarly"
    if cedo < -JANELAS["LateGraceMs"]:
        return "Hit"
    if acao == "TrapTrigger":
        return "TrapSuccess" if especial else "Hit"
    if acao == "Parry":
        return "Hit" if especial else "Parry"
    if not esquiva_liberada:
        return "Hit"
    return "PerfectDodge" if cedo <= JANELAS["ParryWindowMs"] else "Dodge"


def julgar_combo(golpes: list, toques: list) -> list[str]:
    """Escrito de outro jeito de propósito: percorre os toques, e não os golpes."""
    saida = ["Hit"] * len(golpes)
    fechado = [False] * len(golpes)
    gastos = [0] * len(golpes)
    fins = [g["ImpactMs"] + JANELAS["LateGraceMs"] for g in golpes]
    for toque in toques:
        i = next((i for i, fim in enumerate(fins) if toque["AtMs"] <= fim), None)
        if i is None or toque["AtMs"] <= 0 or fechado[i]:
            continue
        r = julgar(golpes[i], toque)
        if r == "TooEarly":
            gastos[i] += 1
            fechado[i] = gastos[i] >= JANELAS["TriesPerHit"]
        else:
            saida[i], fechado[i] = r, True
    return saida


def arredondar(x: float) -> int:
    return math.floor(x + 0.5)


def dano(ataque, potencia, defesa, elemento=1.0, qte=False, quebrado=False) -> int:
    k = numero("DefenseConstant")
    bruto = ataque * potencia / 100 * k / (k + defesa) * elemento
    bruto *= numero("QTEMultiplier") if qte else 1
    bruto *= numero("BreakDamageMultiplier") if quebrado else 1
    return max(1, arredondar(bruto))


def elemento(ataque: str, defesa: str) -> float:
    forte = dict(re.findall(r'(\w+) = "(\w+)"', re.search(r"StrongAgainst = \{(.*?)\}", CONFIG, re.DOTALL)[1]))
    if forte.get(ataque) == defesa:
        return numero("AdvantageMultiplier")
    return numero("DisadvantageMultiplier") if forte.get(defesa) == ataque else 1.0


def vida_do_grupo(pessoas: int) -> float:
    return 1 + numero("HPPerExtraPlayer") * (pessoas - 1)


def sync_final(nascenca: int, afinidade: int, copias: int) -> int:
    if nascenca == 100:
        return 100
    uso = min(afinidade, numero("MaxAffinityBonus"))
    fusao = min(copias * numero("FusionBonusPerCopy"), numero("MaxFusionBonus"))
    return int(min(numero("MaxWithBonus"), nascenca + uso + fusao))


def galhos(sync: int) -> list[str]:
    return ["Root"] + [n for n, chave in (("A", "BranchA"), ("B", "BranchB"), ("Apex", "Apex")) if sync >= numero(chave)]


def deck(cartas: list, limite: int) -> str:
    if len(cartas) > numero("Size"):
        return "TooMany"
    if len({c["Species"] for c in cartas}) < len(cartas):
        return "DuplicateSpecies"
    return "TooExpensive" if sum(c["Cost"] for c in cartas) > limite else "Ok"


def captura(raridade: str, em_break: bool, primeira: bool) -> float:
    if primeira:
        return 1.0
    return round(bloco("ChanceInBreak")[raridade] * (1 if em_break else numero("OutsideBreakMultiplier")), 6)


# ---------- casos


def montar() -> dict[str, list[dict]]:
    p, d, g = JANELAS["ParryWindowMs"], JANELAS["DodgeWindowMs"], JANELAS["LateGraceMs"]
    comum, especial = {"ImpactMs": 1000, "Telegraph": "Standard"}, {"ImpactMs": 1000, "Telegraph": "SpecialTrap"}
    toque = []
    for nome, golpe, acao, cedo, livre in [
        ("Parry no limite de dentro", comum, "Parry", p, True),
        ("Parry 1 ms cedo demais", comum, "Parry", p + 1, True),
        ("Parry no instante do impacto", comum, "Parry", 0, True),
        ("Parry no fim da folga", comum, "Parry", -g, True),
        ("Parry 1 ms depois da folga", comum, "Parry", -g - 1, True),
        ("Parry em golpe especial não funciona", especial, "Parry", 50, True),
        ("Esquiva dentro da janela do Parry é perfeita", comum, "Dodge", p, True),
        ("Esquiva 1 ms fora da janela do Parry é comum", comum, "Dodge", p + 1, True),
        ("Esquiva no limite de dentro", comum, "Dodge", d, True),
        ("Esquiva 1 ms cedo demais", comum, "Dodge", d + 1, True),
        ("Esquiva funciona em golpe especial", especial, "Dodge", d, True),
        ("Esquiva proibida pelo Pacto da Lâmina", comum, "Dodge", 50, False),
        ("Armadilha em golpe especial", especial, "TrapTrigger", d, True),
        ("Armadilha em golpe comum não serve", comum, "TrapTrigger", 50, True),
    ]:
        t = {"AtMs": 1000 - cedo, "Action": acao}
        toque.append({"nome": nome, "hit": golpe, "press": t, "allowDodge": livre, "esperado": julgar(golpe, t, livre)})

    tres = [{"ImpactMs": ms, "Telegraph": "Standard"} for ms in (1000, 1500, 2000)]
    combo = []
    for nome, golpes, toques in [
        ("Três Parries", tres, [(900, "Parry"), (1400, "Parry"), (1900, "Parry")]),
        ("Ninguém apertou", tres, []),
        ("Errou o do meio", tres, [(900, "Parry"), (1900, "Parry")]),
        ("Uma Esquiva Perfeita no meio", tres, [(900, "Parry"), (1400, "Dodge"), (1900, "Parry")]),
        ("Cedo demais perde o golpe", tres[:1], [(800, "Parry"), (950, "Parry")]),
        ("Cedo demais num golpe não estraga o próximo", tres[:2], [(800, "Parry"), (1400, "Parry")]),
        ("Dois toques nervosos no mesmo golpe não estragam o próximo", tres[:2],
         [(900, "Parry"), (960, "Parry"), (1400, "Parry")]),
        ("Toque antes do padrão começar não conta", tres[:1], [(0, "Parry"), (900, "Parry")]),
        ("Apertar sem parar não funciona", tres, [(ms, "Parry") for ms in range(700, 2100, 50)]),
        ("Parry comum e Armadilha no especial", [comum, {"ImpactMs": 1600, "Telegraph": "SpecialTrap"}],
         [(900, "Parry"), (1500, "TrapTrigger")]),
        ("Toque a mais depois do fim é ignorado", tres[:1], [(900, "Parry"), (1500, "Parry")]),
    ]:
        ts = [{"AtMs": ms, "Action": a} for ms, a in toques]
        r = julgar_combo(golpes, ts)
        combo.append({"nome": nome, "hits": golpes, "presses": ts, "esperado": r,
                      "contraAtaque": all(x in ("Parry", "TrapSuccess") for x in r)})

    nomes = ["Fire", "Water", "Lightning", "Wind", "Earth", "Light", "Shadow", "Void"]
    e = lambda nome, custo: {"Species": nome, "Cost": custo}
    seis = [e(f"s{i}", 2) for i in range(6)]
    return {
        "defesa_toque": toque,
        "defesa_combo": combo,
        "dano": [{**c, "esperado": dano(**c)} for c in [
            dict(ataque=78, potencia=100, defesa=50),
            dict(ataque=78, potencia=220, defesa=50, qte=True),
            dict(ataque=78, potencia=220, defesa=50, elemento=1.25, qte=True, quebrado=True),
            dict(ataque=78, potencia=100, defesa=50, elemento=0.8),
            dict(ataque=1, potencia=10, defesa=900),
            dict(ataque=100, potencia=100, defesa=0),
            dict(ataque=101, potencia=50, defesa=0),
        ]],
        "elementos": [{"ataque": a, "defesa": b, "esperado": elemento(a, b)} for a in nomes for b in nomes],
        "grupo": [{"pessoas": n, "vida": round(vida_do_grupo(n), 6),
                   "saiUm": round(vida_do_grupo(n - 1) / vida_do_grupo(n), 6) if n > 1 else None} for n in (1, 2, 3, 4)],
        "sync": [{"nascenca": n, "afinidade": a, "copias": c, "esperado": sync_final(n, a, c),
                  "galhos": galhos(sync_final(n, a, c))} for n, a, c in [
                      (50, 0, 0), (69, 0, 0), (69, 0, 1), (75, 10, 10), (75, 99, 99), (84, 1, 0),
                      (94, 1, 0), (95, 10, 10), (99, 0, 0), (100, 0, 0), (100, 10, 10)]],
        "deck": [{"nome": n, "cartas": c, "limite": lim, "esperado": deck(c, lim)} for n, c, lim in [
            ("Seis cartas no limite exato", seis, 12),
            ("Passou 1 do limite", seis[:5] + [e("s5", 3)], 12),
            ("Sete cartas", seis + [e("s6", 1)], 24),
            ("Espécie repetida", [e("a", 1), e("a", 1)], 12),
            ("Deck com menos de seis pode", [e("a", 6)], 12),
            ("Vazio", [], 12)]],
        "captura": [{"raridade": r, "emBreak": b, "primeira": f, "esperado": captura(r, b, f)}
                    for r in ("Common", "Rare", "Epic") for b, f in ((True, False), (False, False), (False, True))],
    }


def main() -> int:
    casos = montar()
    velhos = []
    for nome, lista in casos.items():
        arquivo = CASOS / f"{nome}.json"
        texto = "[\n" + ",\n".join("  " + json.dumps(c, ensure_ascii=False) for c in lista) + "\n]\n"
        if "--gravar" in sys.argv:
            CASOS.mkdir(parents=True, exist_ok=True)
            arquivo.write_text(texto, encoding="utf-8")
        elif not arquivo.exists() or arquivo.read_text(encoding="utf-8") != texto:
            velhos.append(nome)
    for nome in velhos:
        print(f"ERRO tests/casos/{nome}.json não bate com a regra. Se a mudança foi aprovada: --gravar")
    if not velhos:
        print(f"Casos de ouro: {sum(map(len, casos.values()))} em {len(casos)} arquivos, em dia.")
    return 1 if velhos else 0


if __name__ == "__main__":
    sys.exit(main())
