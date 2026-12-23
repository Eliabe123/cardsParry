"""Conversa com o Claude Code e com o Codex sem ninguém na frente. Usado pelo piloto.py."""

import json
import os
import queue
import re
import shutil
import signal
import subprocess
import threading
import time
from dataclasses import dataclass, field
from datetime import datetime, timezone
from pathlib import Path

import sessao

NOMES = ("CLAUDE", "CODEX")
SILENCIO_S = 1500  # sem nenhuma linha por 25 minutos: travou

# Nível -> (modelo, esforço). A tabela explicada está em docs/ia/modelos-e-tokens.md
MODELOS = {
    "CLAUDE": {1: ("sonnet", "medium"), 2: ("opus", "medium"), 3: ("opus", "high"), 4: ("opus", "xhigh")},
    "CODEX": {1: ("gpt-6-luna", "high"), 2: ("gpt-6.2-sol", "medium"), 3: ("gpt-6.3-astra", "medium"),
              4: ("gpt-6.3-astra", "high")},
}
MODELOS_RUINS: set[str] = set()  # nome que o plano recusou: usa o padrão da ferramenta

# Com chave de API no ambiente, a ferramenta cobraria por uso em vez de gastar o plano
CHAVES = ("ANTHROPIC_API_KEY", "ANTHROPIC_AUTH_TOKEN", "OPENAI_API_KEY", "CODEX_API_KEY")

PROIBIDO_CLAUDE = ",".join([
    "Bash(git commit *)", "Bash(git push *)", "Bash(git reset *)", "Bash(git checkout *)", "Bash(git switch *)",
    "Bash(git stash *)", "Bash(git clean *)", "Bash(git rebase *)", "Bash(rm -rf *)", "Bash(npm publish *)",
    "Read(./.env)", "Read(./.env.*)",
])

# O Studio fala com as IAs por aqui (create.roblox.com/docs/studio/mcp). Vale só para o turno: nada muda na conta do dono.
STUDIO = "Roblox_Studio"
# Loja do Roblox, envio para fora e trocar ou salvar o jogo do dono ficam com o dono
STUDIO_PROIBIDO = ("insert_asset", "upload_image", "store_image", "submit_feedback", "open_place", "close_place", "save_place")

LIMITE = re.compile(r"(usage|session|weekly|rate|5-hour|five-hour)[ -]limit|limit reached|hit your .{0,20}limit", re.I)
LOGIN = re.compile(r"not logged in|run /login|please (run|log)|authentication[_ ](failed|error)|401 unauthorized|token (has )?(expired|been revoked)", re.I)
MODELO = re.compile(r"model.{0,60}(not (found|supported|available|exist)|does not exist|invalid|unknown)|model_not_found", re.I)


@dataclass
class Turno:
    texto: str = ""
    erro: str = ""
    limite: bool = False
    volta: float | None = None
    sem_login: bool = False
    credito_pago: bool = False
    sem_resposta: bool = False
    uso: dict = field(default_factory=dict)


def ambiente() -> dict:
    env = {k: v for k, v in os.environ.items() if k not in CHAVES}
    env.update(PYTHONUTF8="1", GIT_TERMINAL_PROMPT="0")
    return env


def studio() -> list[str]:
    """Programa que liga a IA ao Studio aberto. Vazio se o Studio não tiver essa peça."""
    if os.name == "nt":
        bat = Path(os.environ.get("LOCALAPPDATA", "")) / "Roblox" / "mcp.bat"
        return ["cmd.exe", "/c", str(bat)] if bat.exists() else []
    mac = Path("/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP")
    return [str(mac)] if mac.exists() else []


def ligar_studio(nome: str, raiz: Path) -> list[str]:
    programa = studio()
    if not programa:
        return []
    if nome == "CLAUDE":
        servidor = {"mcpServers": {STUDIO: {"command": programa[0], "args": programa[1:]}}}
        arquivo = raiz / ".auto" / "studio.json"  # em arquivo: aspas na linha de comando quebram no Windows
        arquivo.parent.mkdir(exist_ok=True)
        arquivo.write_text(json.dumps(servidor), encoding="utf-8")
        return ["--mcp-config", str(arquivo), "--allowedTools", f"mcp__{STUDIO}"]
    aspas = "[" + ",".join(f"'{a}'" for a in programa[1:]) + "]"  # aspas simples: o Windows não estraga
    proibidas = "[" + ",".join(f"'{a}'" for a in STUDIO_PROIBIDO) + "]"
    base = f"mcp_servers.{STUDIO}."
    return ["-c", f"{base}command='{programa[0]}'", "-c", f"{base}args={aspas}",
            "-c", f"{base}default_tools_approval_mode='approve'", "-c", f"{base}disabled_tools={proibidas}"]


def comando(nome: str, nivel: int, raiz: Path = Path(".")) -> list[str]:
    modelo, esforco = MODELOS[nome][nivel]
    escolha = [] if modelo in MODELOS_RUINS else ["--model", modelo]
    if nome == "CLAUDE":
        # "auto" não pergunta nada: um revisor da própria ferramenta barra o que é perigoso e o trabalho segue
        return [shutil.which("claude") or "claude", "-p", "--output-format", "stream-json", "--verbose",
                "--permission-mode", "auto", "--permission-prompts", "none", *escolha, "--effort", esforco,
                *ligar_studio(nome, raiz),
                "--disallowedTools", ",".join([PROIBIDO_CLAUDE, *(f"mcp__{STUDIO}__{x}" for x in STUDIO_PROIBIDO)])]
    return [shutil.which("codex") or "codex", "exec", "--json", "--sandbox", "workspace-write", *escolha,
            "-c", f"model_reasoning_effort={esforco}", "-c", "approval_policy=never", *ligar_studio(nome, raiz), "-"]


# ---------- ler o que cada uma conta


def janela_do_nome(nome: str) -> str | None:
    n = nome.lower().replace("_", "")
    if "overage" in n or "opus" in n or "sonnet" in n or "fable" in n:
        return None
    if n.startswith(("five", "5h", "session")):
        return "janela"
    return "semana" if n.startswith(("seven", "7d", "week")) else None


def uso_do_claude(info: dict) -> dict:
    """Uso vem como fração (0,42 = 42%), e a renovação em segundos. Aceita os dois formatos vistos."""
    uso = {}
    janelas = dict(info.get("unifiedWindows") or {})
    if info.get("rateLimitType"):
        janelas.setdefault(info["rateLimitType"], info)
    for nome, j in janelas.items():
        chave = janela_do_nome(nome)
        fracao = j.get("utilization") if isinstance(j, dict) else None
        if chave and isinstance(fracao, (int, float)):
            uso[chave] = {"pct": fracao * 100 if fracao <= 2 else float(fracao),
                          "renova": j.get("resetsAt") or j.get("resets_at")}
    return uso


def ler_claude(d: dict, t: Turno) -> None:
    if d.get("type") == "rate_limit_event":
        info = d.get("rate_limit_info") or {}
        t.uso.update(uso_do_claude(info))
        t.credito_pago = t.credito_pago or bool(info.get("isUsingOverage") or info.get("overageInUse"))
        if info.get("status") == "rejected":
            t.limite, t.volta = True, info.get("resetsAt")
    elif d.get("type") == "result":
        t.texto = d.get("result") or t.texto
        if d.get("is_error"):
            t.erro = str(d.get("result") or d.get("subtype") or "erro")


def ler_codex(d: dict, t: Turno) -> None:
    tipo = d.get("type")
    item = d.get("item") or {}
    if tipo == "item.completed" and item.get("type") == "agent_message":
        t.texto = item.get("text") or t.texto
    elif tipo in ("turn.failed", "error"):
        erro = d.get("error") if isinstance(d.get("error"), dict) else d
        t.erro = str(erro.get("message") or erro)
    elif tipo == "turn.completed":
        t.erro = ""  # erro que a própria ferramenta resolveu no caminho


# ---------- rodar


def matar(p: subprocess.Popen) -> None:
    if p.poll() is not None:
        return
    if os.name == "nt":
        subprocess.run(["taskkill", "/T", "/F", "/PID", str(p.pid)], capture_output=True)
    else:
        os.killpg(p.pid, signal.SIGTERM)
    try:
        p.wait(20)
    except subprocess.TimeoutExpired:
        p.kill()


def rodar(nome: str, nivel: int, pedido: str, raiz: Path, limite_s: float) -> Turno:
    t = Turno()
    try:
        p = subprocess.Popen(comando(nome, nivel, raiz), cwd=raiz, env=ambiente(), stdin=subprocess.PIPE,
                             stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8",
                             errors="replace", start_new_session=os.name != "nt")
    except OSError as e:
        return Turno(erro=f"não abriu: {e}", sem_resposta=True)
    linhas: queue.Queue = queue.Queue()

    def escutar() -> None:
        for linha in p.stdout:
            linhas.put(linha)
        linhas.put(None)

    ouvinte = threading.Thread(target=escutar, daemon=True)
    ouvinte.start()
    solto: list[str] = []
    comeco = ultimo = time.monotonic()
    try:
        try:
            p.stdin.write(pedido)
            p.stdin.close()
        except OSError:
            pass  # fechou antes de ler: o motivo está na saída
        while True:
            try:
                linha = linhas.get(timeout=5)
            except queue.Empty:
                linha = ""
            agora = time.monotonic()
            if linha is None:
                break
            if linha:
                ultimo = agora
                try:
                    d = json.loads(linha)
                    if isinstance(d, dict):
                        (ler_claude if nome == "CLAUDE" else ler_codex)(d, t)
                except ValueError:
                    solto.append(linha.strip())
            if agora - comeco > limite_s or agora - ultimo > SILENCIO_S:
                t.erro = "turno cortado: passou do tempo"
                break
            if t.credito_pago:
                t.erro = "turno cortado: usaria crédito pago"
                break
    finally:
        matar(p)
        ouvinte.join(5)
        if not ouvinte.is_alive():
            p.stdout.close()
    if p.returncode and not t.erro:
        t.erro = " ".join(solto)[-600:] or f"saiu com código {p.returncode}"
    if nome == "CODEX":
        t.uso = {k: v for k, v in sessao.uso_real("CODEX", datetime.now(timezone.utc)).items() if v["renova"]}
    if t.erro:
        t.limite = t.limite or bool(LIMITE.search(t.erro))
        t.sem_login = not t.limite and bool(LOGIN.search(t.erro))
        if MODELO.search(t.erro) and not t.limite:
            MODELOS_RUINS.add(MODELOS[nome][nivel][0])
    if t.texto == t.erro:
        t.texto = ""  # o aviso de erro não é resposta
    t.sem_resposta = bool(t.erro) and not t.texto.strip() and time.monotonic() - comeco < 90
    return t
