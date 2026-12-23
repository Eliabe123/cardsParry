"""Diz se a IA trabalha, espera ou fecha, para o limite durar a semana inteira.

python ferramentas/ritmo.py CLAUDE comecar   antes de pegar a vez
python ferramentas/ritmo.py CLAUDE passo     antes de cada passo
python ferramentas/ritmo.py CLAUDE esperar   dorme sem gastar nada e volta quando pode trabalhar (no máximo 60 min)
Troque CLAUDE por CODEX. Só lê números de uso: não lê conversa, senha nem chave.
"""

import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
from datetime import datetime
from pathlib import Path

ALVO = 95  # % do limite em que a IA passa a vez
QUASE = 90  # % em que não se começa nada grande
SEMANA = 7 * 86400
ADIANTE = 4  # pontos que pode andar na frente da linha da semana
COMECA, FECHA = 2, 1  # começa 2 pontos abaixo do teto e fecha 1 acima: blocos de trabalho, não pingado
RESET_ATE = 1798185540  # 25/12/2026 04:59 em Brasília: fim do reset grátis do Claude
ESTADO = Path(__file__).resolve().parent / ".ritmo.json"


def medir_claude() -> dict:
    programa = shutil.which("claude")
    if not programa:
        return {}
    comando = [programa, "-p", "ok", "--model", "haiku", "--output-format", "stream-json", "--verbose", "--strict-mcp-config"]
    saida = subprocess.run(comando, stdin=subprocess.DEVNULL, capture_output=True, text=True, encoding="utf-8",
                           errors="replace", timeout=180, cwd=tempfile.gettempdir()).stdout
    for linha in reversed(saida.splitlines()):
        if '"rate_limit_event"' in linha:
            janelas = json.loads(linha)["rate_limit_info"].get("unifiedWindows") or {}
            return {nome: {"pct": j["utilization"] * 100, "renova": j["resetsAt"]}
                    for nome, campo in (("5h", "five_hour"), ("semana", "seven_day")) if (j := janelas.get(campo))}
    return {}


def medir_codex() -> dict:
    casa = Path(os.environ.get("CODEX_HOME", Path.home() / ".codex"))
    for arquivo in sorted(casa.glob("sessions/**/rollout-*.jsonl"), key=lambda p: p.stat().st_mtime, reverse=True)[:5]:
        for linha in reversed(arquivo.read_text(encoding="utf-8", errors="replace").splitlines()):
            if '"rate_limits"' not in linha:
                continue
            limites = (json.loads(linha).get("payload") or {}).get("rate_limits") or {}
            uso = {}
            for j in (limites.get("primary"), limites.get("secondary")):
                if j and j.get("window_minutes") and j.get("resets_at"):
                    uso["semana" if j["window_minutes"] >= 10080 else "5h"] = {"pct": j["used_percent"], "renova": j["resets_at"]}
            if uso:
                return uso
    return {}


def atualizar(uso: dict, agora: float) -> dict:
    """Janela que já renovou volta a zero, mesmo que a última leitura seja antiga."""
    novo = {}
    for nome, j in uso.items():
        pct, renova = float(j["pct"]), float(j["renova"])
        while renova <= agora:
            pct, renova = 0.0, renova + (SEMANA if nome == "semana" else 5 * 3600)
        novo[nome] = {"pct": pct, "renova": renova}
    return novo


def teto(semana: dict, agora: float) -> float:
    passou = min(1.0, max(0.0, 1 - (semana["renova"] - agora) / SEMANA))
    return min(ALVO, ALVO * passou + ADIANTE)


def decidir(ia: str, fase: str, uso: dict, agora: float, reset_usado: bool = True) -> tuple[str, str, float]:
    """(decisão, motivo, segundos até valer a pena olhar de novo)."""
    curta, semana = uso.get("5h"), uso.get("semana")
    if not curta and not semana:
        return "TRABALHE", "não consegui medir: trabalhe no máximo 60 minutos e passe a vez", 0
    comecando = fase != "passo"
    if semana and semana["pct"] >= (QUASE if comecando else ALVO):
        return "ESPERE" if comecando else "FECHE", "a semana acabou", semana["renova"] - agora
    if curta and curta["pct"] >= (QUASE if comecando else ALVO):
        return "ESPERE" if comecando else "FECHE", "as 5 horas acabaram", curta["renova"] - agora
    livre = ia == "CLAUDE" and not reset_usado and agora < RESET_ATE
    if semana and not livre:
        limite = teto(semana, agora)
        falta = semana["pct"] - (limite - COMECA)
        if comecando and falta > 0:
            return "ESPERE", "na frente do ritmo da semana", falta / ALVO * SEMANA
        if not comecando and semana["pct"] >= limite + FECHA and limite < ALVO:
            return "FECHE", "gastou a parte de agora: guarda o resto da semana", 0
    if max(j["pct"] for j in uso.values()) >= QUASE:
        return "TRABALHE", "só termine o que está aberto: falta pouco para o limite", 0
    return "TRABALHE", "correndo antes do reset grátis" if livre else "dentro do ritmo", 0


def ler_estado() -> dict:
    try:
        return json.loads(ESTADO.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}


def olhar(ia: str, fase: str) -> tuple[str, float]:
    agora, estado = time.time(), ler_estado()
    try:
        uso = atualizar(medir_claude() if ia == "CLAUDE" else medir_codex(), agora)
    except (OSError, ValueError, KeyError, TypeError, subprocess.SubprocessError):
        uso = {}
    antes, semana = estado.get(ia), uso.get("semana")
    if ia == "CLAUDE" and semana and antes and abs(antes["renova"] - semana["renova"]) < 3600 and antes["pct"] - semana["pct"] > 5:
        estado["reset_usado"] = True  # a semana caiu sem ter renovado: alguém usou o reset grátis
    if semana:
        estado[ia] = semana
        ESTADO.write_text(json.dumps(estado), encoding="utf-8")
    decisao, motivo, segundos = decidir(ia, fase, uso, agora, bool(estado.get("reset_usado")))
    print(f"DECISAO: {decisao} ({motivo})")
    for nome, j in uso.items():
        print(f"  {nome}: {j['pct']:.0f}% usado, renova {datetime.fromtimestamp(j['renova']):%d/%m %H:%M}")
    if semana:
        print(f"  teto da semana agora: {teto(semana, agora):.0f}%")
    if ia == "CLAUDE" and not estado.get("reset_usado") and agora < RESET_ATE:
        print(f"  reset grátis ainda não usado: vale até {datetime.fromtimestamp(RESET_ATE):%d/%m %H:%M}")
    return decisao, segundos


def main() -> None:
    for saida in (sys.stdout, sys.stderr):
        saida.reconfigure(encoding="utf-8", errors="replace")
    ia, fase = (sys.argv[1:] + ["", "comecar"])[:2] if len(sys.argv) > 1 else ("", "")
    if ia not in ("CLAUDE", "CODEX") or fase not in ("comecar", "passo", "esperar"):
        sys.exit(__doc__)
    decisao, segundos = olhar(ia, fase)
    if fase == "esperar" and decisao == "ESPERE":
        time.sleep(max(60, min(3600, segundos)))
        print("Já esperei. Olhe a vez e o ritmo de novo.")


if __name__ == "__main__":
    main()
