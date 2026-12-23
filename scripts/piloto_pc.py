"""O que depende do computador: instalar, login, não dormir e avisar. Usado pelo piloto.py."""

import ctypes
import json
import os
import platform
import shutil
import subprocess
import sys
import threading
import time
import urllib.request
from pathlib import Path

WINDOWS, MAC = os.name == "nt", platform.system() == "Darwin"
CASA = Path.home()
LOCAL = Path(os.environ.get("LOCALAPPDATA", CASA))
PASTAS = [CASA / ".local/bin", CASA / ".rokit/bin", LOCAL / "Programs/OpenAI/Codex/bin",
          Path("C:/Program Files/Git/cmd"), Path("/opt/homebrew/bin"), Path("/usr/local/bin")]

ROKIT = "https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install"


# Save com trava de sessão, licença Apache-2.0. Baixado aqui porque o Codex roda sem internet.
PROFILESTORE = "https://raw.githubusercontent.com/MadStudioRoblox/ProfileStore/main/"


def ps(texto: str) -> list[str]:
    return ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-Command", texto]


def sh(texto: str) -> list[str]:
    return ["sh", "-c", texto]


# Instaladores oficiais de cada ferramenta
INSTALAR = {
    "git": ["winget", "install", "--id", "Git.Git", "-e", "--source", "winget", "--accept-package-agreements",
            "--accept-source-agreements"] if WINDOWS else ["xcode-select", "--install"],
    "claude": ps("irm https://claude.ai/install.ps1 | iex") if WINDOWS else sh("curl -fsSL https://claude.ai/install.sh | bash"),
    "codex": ps("irm https://chatgpt.com/codex/install.ps1 | iex") if WINDOWS else sh("curl -fsSL https://chatgpt.com/codex/install.sh | sh"),
    "rokit": ps(f"irm {ROKIT}.ps1 | iex") if WINDOWS else sh(f"curl -sSf {ROKIT}.sh | sh"),
}


def comando(args: list[str], raiz: Path, limite: float = 600) -> subprocess.CompletedProcess:
    args = [shutil.which(args[0]) or args[0], *args[1:]]
    env = {**os.environ, "PYTHONUTF8": "1", "GIT_TERMINAL_PROMPT": "0"}
    try:
        return subprocess.run(args, cwd=raiz, capture_output=True, text=True, encoding="utf-8", errors="replace",
                              timeout=limite, env=env, stdin=subprocess.DEVNULL)
    except (subprocess.TimeoutExpired, OSError) as e:
        return subprocess.CompletedProcess(args, 1, "", str(e))


def arrumar_caminho(auto: Path) -> None:
    """Acha o que acabou de ser instalado e garante que `python3` funcione também no Windows."""
    caminho = [str(p) for p in PASTAS if p.exists()]
    if WINDOWS:
        atalhos = auto / "bin"
        atalhos.mkdir(parents=True, exist_ok=True)
        (atalhos / "python3.cmd").write_text(f'@"{sys.executable}" %*\r\n', encoding="utf-8")
        (atalhos / "python3").write_text(f'#!/bin/sh\nexec "{Path(sys.executable).as_posix()}" "$@"\n', encoding="utf-8", newline="\n")
        caminho.insert(0, str(atalhos))
    os.environ["PATH"] = os.pathsep.join([*caminho, os.environ["PATH"]])


def entrou(nome: str, raiz: Path) -> bool:
    if nome == "codex":
        return comando(["codex", "login", "status"], raiz, 60).returncode == 0
    r = comando(["claude", "auth", "status"], raiz, 60)
    try:
        return bool(json.loads(r.stdout).get("loggedIn"))
    except (ValueError, AttributeError):
        return r.returncode == 0


def preparar(raiz: Path, diz) -> bool:
    arrumar_caminho(raiz / ".auto")
    faltam = [f for f in INSTALAR if not shutil.which(f)]
    if faltam:
        print(f"\nFalta instalar: {', '.join(faltam)}. Vou usar o instalador oficial de cada um.")
        if input("Posso instalar agora? [S/n] ").strip().lower() in ("n", "nao", "não"):
            return False
        for f in faltam:
            diz(f"Instalando {f}...")
            subprocess.run(INSTALAR[f])
        arrumar_caminho(raiz / ".auto")
        faltam = [f for f in faltam if not shutil.which(f)]
        if faltam:
            print(f"\nAinda não achei: {', '.join(faltam)}. Feche esta janela, abra o INICIAR de novo e, se repetir, instale à mão.")
            return False
    for nome, entrar in (("claude", ["claude", "auth", "login"]), ("codex", ["codex", "login"])):
        if not entrou(nome, raiz):
            print(f"\nEntre na sua conta do {nome.title()} no navegador que vai abrir. Use a conta PESSOAL, não a da empresa.")
            subprocess.run([shutil.which(nome) or nome, *entrar[1:]])
            if not entrou(nome, raiz):
                diz(f"{nome} ficou sem login. Sigo só com a outra IA.")
    diz("Instalando as ferramentas do Roblox...")
    comando(["rokit", "install", "--no-trust-check"], raiz)
    if not shutil.which("lune"):
        comando(["rokit", "trust", "lune-org/lune"], raiz)
        comando(["rokit", "add", "lune-org/lune"], raiz)
    comando(["wally", "install"], raiz)
    comando(["selene", "generate-roblox-std"], raiz)
    comando(["rojo", "plugin", "install"], raiz)
    faltam = [f for f in ("rojo", "lune", "stylua", "selene") if not shutil.which(f)]
    if faltam:
        print(f"\nNão consegui instalar: {', '.join(faltam)}. Sem isso o jogo não monta nem é testado.")
        print("Rode nesta pasta: rokit install    e    rokit add lune-org/lune    Depois abra o INICIAR de novo.")
        return False
    baixar_profilestore(raiz, diz)
    servir(raiz, diz)
    return True


def baixar_profilestore(raiz: Path, diz) -> None:
    for origem, destino in (("ProfileStore.luau", "src/server/Vendor/ProfileStore.luau"),
                            ("LICENSE", "docs/licencas/ProfileStore.txt")):
        alvo = raiz / destino
        if alvo.exists():
            continue
        try:
            with urllib.request.urlopen(PROFILESTORE + origem, timeout=30) as r:
                conteudo = r.read()
        except OSError as e:
            diz(f"Não baixei {origem} do ProfileStore ({e}). A Issue #02 vai travar até ele existir em {destino}.")
            continue
        alvo.parent.mkdir(parents=True, exist_ok=True)
        alvo.write_bytes(conteudo)


def servir(raiz: Path, diz) -> None:
    """Deixa o código aparecendo ao vivo no Studio, se ele estiver aberto e conectado."""
    with (raiz / ".auto" / "rojo.log").open("w", encoding="utf-8") as f:
        subprocess.Popen([shutil.which("rojo") or "rojo", "serve"], cwd=raiz, stdout=f, stderr=f, stdin=subprocess.DEVNULL)
    diz("Rojo ligado. No Studio, clique no plugin Rojo e em Connect.")


def guiar_studio(auto: Path, nome: str) -> None:
    """Só na primeira vez: os cliques que nenhum programa pode dar pelo dono."""
    visto = auto / "studio_visto"
    if visto.exists():
        return
    print(f"""
==================================================
  AGORA É COM VOCÊ: 3 cliques no Roblox Studio
==================================================
  1. Abra o seu jogo {nome} no Roblox Studio.
     Já estava aberto? Feche e abra de novo.

  2. Aba Plugins, botão Rojo, botão Connect.
     Se ele mostrar uma lista de mudanças, aceite.

  3. Abra o Assistant, clique nos três pontinhos (...),
     Manage MCP Servers, e ligue
     "Enable Studio as MCP server".

  Deixe o Studio aberto.
==================================================""")
    try:
        input("Fez os 3? Aperte Enter para continuar. ")
    except EOFError:
        return
    visto.touch()


def manter_acordado() -> None:
    if WINDOWS:
        ctypes.windll.kernel32.SetThreadExecutionState(0x80000000 | 0x00000001)  # contínuo, sem suspender
    elif MAC and not getattr(manter_acordado, "feito", False):
        subprocess.Popen(["caffeinate", "-i", "-w", str(os.getpid())])
        manter_acordado.feito = True


def trancar(arquivo: Path) -> bool:
    """Impede dois pilotos ao mesmo tempo. A trava vence sozinha 3 minutos depois de uma queda."""
    if arquivo.exists() and time.time() - arquivo.stat().st_mtime < 180:
        return False
    arquivo.touch()

    def bater() -> None:
        while True:
            time.sleep(60)
            arquivo.touch()

    threading.Thread(target=bater, daemon=True).start()
    return True


def avisar(titulo: str, texto: str, espera: bool = True, abrir: Path | None = None) -> None:
    try:
        if WINDOWS:
            import winsound

            for _ in range(3):
                winsound.MessageBeep()
                time.sleep(0.4)
            if espera:
                limpo = texto.replace("'", "")
                subprocess.Popen(ps(f"Add-Type -A System.Windows.Forms; [void][System.Windows.Forms.MessageBox]::Show('{limpo}','{titulo}')"))
            if abrir:
                os.startfile(abrir)  # type: ignore[attr-defined]
        elif MAC:
            limpo = texto.replace('"', "")
            subprocess.Popen(["osascript", "-e", f'display notification "{limpo}" with title "{titulo}" sound name "Glass"'])
            if abrir:
                subprocess.Popen(["open", str(abrir)])
        else:
            subprocess.Popen(["notify-send", titulo, texto])
    except OSError:
        print("\a")  # sem aviso visual: pelo menos o som do terminal
