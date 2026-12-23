#!/usr/bin/env python3
"""
A prova de que o trabalho está pronto, em um comando só.

  python3 scripts/verificar.py          # roda tudo e resume
  python3 scripts/verificar.py testes   # só as etapas cujo nome contém "testes"

Cada etapa termina em PASSOU, FALHOU ou NÃO RODOU. "NÃO RODOU" nunca conta como certo: diga isso ao dono.
Só o fim da saída de quem falhou aparece, para não encher o contexto da IA.
"""

import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
LINHAS = 15
PY = sys.executable
SAIDA_ROJO = str(Path(tempfile.gettempdir()) / "echodeck.rbxl")

ETAPAS = [
    ("documentos e arquitetura", [PY, "scripts/conferir.py"]),
    ("casos de ouro", [PY, "scripts/referencia.py"]),
    ("testes dos scripts", [PY, "-m", "unittest", "discover", "-s", "scripts/testes"]),
    ("testes do jogo", ["lune", "run", "tests/rodar"]),
    ("formatação", ["stylua", "--check", "src", "tests"]),
    ("linter", ["selene", "src"]),
    ("montagem", ["rojo", "build", "default.project.json", "--output", SAIDA_ROJO]),
]


def rodar(comando: list[str]) -> tuple[str, str]:
    if not shutil.which(comando[0]):
        return "NÃO RODOU", f"falta instalar: {comando[0]}"
    try:
        r = subprocess.run(comando, cwd=RAIZ, capture_output=True, text=True, timeout=300)
    except subprocess.TimeoutExpired:
        return "FALHOU", "passou de 5 minutos"
    if r.returncode == 0:
        return "PASSOU", ""
    return "FALHOU", "\n".join((r.stdout + r.stderr).strip().splitlines()[-LINHAS:])


def main() -> int:
    filtro = sys.argv[1].lower() if len(sys.argv) > 1 else ""
    etapas = [e for e in ETAPAS if filtro in e[0]]
    if not etapas:
        raise SystemExit("Etapas: " + ", ".join(nome for nome, _ in ETAPAS))
    placar = {"PASSOU": 0, "FALHOU": 0, "NÃO RODOU": 0}
    for nome, comando in etapas:
        estado, detalhe = rodar(comando)
        placar[estado] += 1
        print(f"{estado:10}{nome}" + (f"\n{detalhe}" if detalhe else ""))
    print("PROVA: " + ", ".join(f"{n} {estado.lower()}" for estado, n in placar.items() if n))
    return 1 if placar["FALHOU"] else 2 if placar["NÃO RODOU"] else 0


if __name__ == "__main__":
    sys.exit(main())
