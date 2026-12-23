#!/usr/bin/env python3
"""
Mede quanto cada IA rende até o limite acabar e avisa a hora de passar o bastão.

  python3 scripts/sessao.py inicio CLAUDE   # ao pegar o bastão
  python3 scripts/sessao.py passo 06        # antes de cada commit, com o número da Issue
  python3 scripts/sessao.py fim troca       # passou o bastão
  python3 scripts/sessao.py fim dono        # parou por outro motivo
  python3 scripts/sessao.py relatorio
  python3 scripts/sessao.py ritmo           # quem joga agora, em qual modo e quanto gastar hoje
  python3 scripts/sessao.py semana CODEX 40 "2026-12-28 09:00"   # anotar à mão, se a leitura falhar
  python3 scripts/sessao.py previsao        # quanto falta, pelo gasto medido nas Issues prontas

Duas fontes, nesta ordem:
  1. Uso real do plano, quando a ferramenta informa.
     Claude Code: a barra de status (.claude/settings.json) chama "sessao.py statusline".
     Codex: o registro local em ~/.codex/sessions. O formato não é documentado e pode mudar;
     se mudar, o script volta sozinho para a média de tempo.
  2. Média de tempo das 3 primeiras sessões completas.

O alvo da semana é 90%, não 100%: os últimos pontos cortam a tarefa no meio e deixam código quebrado.

Se o limite acabar de surpresa, ninguém precisa marcar o fim: a sessão termina no último "passo".
"""

import json
import re
import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path
from statistics import mean

RAIZ = Path(__file__).resolve().parent.parent
ARQUIVO = RAIZ / "docs" / "trabalho" / "sessoes.json"
LIMITE_CLAUDE = RAIZ / ".ai_logs" / "limite_claude.json"
TAMANHOS = RAIZ / "docs" / "ia" / "modelos-e-tokens.md"
ROADMAP = RAIZ / "docs" / "trabalho" / "ROADMAP.md"
SESSOES_CODEX = Path.home() / ".codex" / "sessions"

NOMES = ("CLAUDE", "CODEX")
ETAPAS = {1: "1ª estimativa", 2: "2ª estimativa", 3: "DEFINITIVA"}
AMOSTRAS = 3
RETA_FINAL = 0.9  # os últimos 10% são só para o checklist
USO_MAXIMO = 97  # % do plano em que se para na hora
AVISO_MIN = 15  # o outro é avisado com esta antecedência
VALIDADE_MIN = 15  # leitura de uso mais velha que isso não vale
MINUTOS_ATIVA = 30  # sessão com passo mais recente que isso ainda pode estar rodando
JANELA_HORAS = 5
SEMANA = timedelta(days=7)
ALVO_SEMANA = 90  # % da semana que se quer ter usado na hora de renovar
ADIANTADO, ATRASADO = 12, 8  # folga em volta da linha ideal, em pontos
PONTOS = {"P": 1, "M": 2, "G": 4}
MODOS = {
    "ECONÔMICO": "gastando rápido demais: descer 1 nível de esforço ou modelo no que não for crítico",
    "PADRÃO": "no ritmo: seguir a tabela de modelos",
    "FORTE": "sobrando: subir 1 nível no trabalho difícil e puxar a Fila B",
    "FECHAR": "semana no alvo: terminar o passo atual e não abrir outro",
}


# ---------- uso real do plano


def janela_valida(pct, renova, agora: datetime) -> dict | None:
    if not isinstance(pct, (int, float)):
        return None
    if isinstance(renova, (int, float)) and renova <= agora.timestamp():
        return None  # a janela já renovou: o número antigo não serve
    return {"pct": float(pct), "renova": renova if isinstance(renova, (int, float)) else None}


def uso_claude(agora: datetime) -> dict:
    dados = json.loads(LIMITE_CLAUDE.read_text(encoding="utf-8"))
    if agora.timestamp() - dados["lido_em"] > VALIDADE_MIN * 60:
        return {}
    limites = dados["rate_limits"]
    return {
        saida: janela_valida(limites[campo].get("used_percentage"), limites[campo].get("resets_at"), agora)
        for saida, campo in (("janela", "five_hour"), ("semana", "seven_day"))
        if campo in limites
    }


def uso_codex(agora: datetime) -> dict:
    arquivo = max(SESSOES_CODEX.rglob("*.jsonl"), key=lambda p: p.stat().st_mtime)
    if agora.timestamp() - arquivo.stat().st_mtime > VALIDADE_MIN * 60:
        return {}
    with arquivo.open("rb") as f:
        f.seek(max(0, arquivo.stat().st_size - 1_000_000))
        linhas = f.read().decode("utf-8", errors="ignore").splitlines()
    for linha in reversed(linhas):
        if '"rate_limits"' not in linha:
            continue
        try:
            limites = json.loads(linha)["payload"]["rate_limits"]
        except (ValueError, KeyError, TypeError):
            continue
        uso = {}
        for chave in ("primary", "secondary"):
            j = (limites or {}).get(chave) or {}
            if j.get("window_minutes"):
                nome = "janela" if j["window_minutes"] <= JANELA_HORAS * 60 else "semana"
                uso[nome] = janela_valida(j.get("used_percent"), j.get("resets_at"), agora)
        if uso:
            return uso
    return {}


def uso_real(nome: str, agora: datetime) -> dict:
    """{'janela': {...}, 'semana': {...}}, só com o que foi possível ler. Nunca derruba o script."""
    try:
        uso = uso_claude(agora) if nome == "CLAUDE" else uso_codex(agora)
    except (OSError, ValueError, KeyError, TypeError, AttributeError):
        return {}
    return {k: v for k, v in uso.items() if v}


def statusline(texto: str, agora: datetime) -> str:
    """Chamado pela barra de status do Claude Code. Guarda só os limites, nada da conversa."""
    try:
        limites = json.loads(texto).get("rate_limits") or {}
    except (ValueError, AttributeError):
        return ""
    if not limites:
        return "limite: aguardando a primeira resposta"
    LIMITE_CLAUDE.parent.mkdir(exist_ok=True)
    LIMITE_CLAUDE.write_text(
        json.dumps({"lido_em": agora.timestamp(), "rate_limits": limites}), encoding="utf-8"
    )
    partes = []
    for rotulo, campo in (("5h", "five_hour"), ("semana", "seven_day")):
        pct = (limites.get(campo) or {}).get("used_percentage")
        if pct is not None:
            partes.append(f"{rotulo} {pct:.0f}%")
    return "limite usado: " + " | ".join(partes)


# ---------- ritmo da semana


def anotar_uso(sessao: dict, uso: dict, issue: str | None = None) -> None:
    """Guarda a leitura e soma o que foi gasto desde a anterior, para medir sem chutar."""
    janela, semana = uso.get("janela"), uso.get("semana")
    gasto_j = gasto_s = None
    if janela:
        antes = sessao.get("uso")
        if antes is not None:
            # número menor que o anterior = a janela renovou no meio
            gasto_j = janela["pct"] - antes if janela["pct"] >= antes else janela["pct"]
        sessao["uso"] = janela["pct"]
    if semana:
        antes = sessao.get("semana")
        if antes is not None and semana["pct"] >= antes:
            gasto_s = semana["pct"] - antes
        sessao["semana"], sessao["semana_renova"] = semana["pct"], semana["renova"]
    if gasto_j is not None:
        if issue:
            por_issue = sessao.setdefault("issues", {})
            por_issue[issue] = round(por_issue.get(issue, 0) + gasto_j, 2)
        if gasto_s is not None:
            sessao["gasto_janela"] = round(sessao.get("gasto_janela", 0) + gasto_j, 2)
            sessao["gasto_semana"] = round(sessao.get("gasto_semana", 0) + gasto_s, 2)


def janelas_na_semana(sessoes: list[dict], nome: str) -> float | None:
    """Quantas janelas cheias de 5h cabem na semana. O plano não publica: só dá para medir."""
    minhas = [s for s in sessoes if s["ia"] == nome]
    semana = sum(s.get("gasto_semana", 0) for s in minhas)
    return sum(s.get("gasto_janela", 0) for s in minhas) / semana if semana >= 5 else None


def semana_atual(sessoes: list[dict], nome: str, agora: datetime) -> dict | None:
    """A leitura ao vivo ou, sem ela, a última guardada: parada, a IA não gasta."""
    viva = uso_real(nome, agora).get("semana")
    if viva and viva["renova"]:
        return viva
    for s in reversed(sessoes):
        if s["ia"] == nome and s.get("semana_renova"):
            renova, pct = s["semana_renova"], s["semana"]
            while renova <= agora.timestamp():
                renova, pct = renova + SEMANA.total_seconds(), 0.0
            return {"pct": pct, "renova": renova}
    return None


def ritmo(semana: dict, agora: datetime) -> dict:
    falta = max(0.0, semana["renova"] - agora.timestamp())
    passou = min(1.0, max(0.0, 1 - falta / SEMANA.total_seconds()))
    linha = ALVO_SEMANA * passou
    if semana["pct"] >= ALVO_SEMANA:
        modo = "FECHAR"
    elif semana["pct"] > linha + ADIANTADO:
        modo = "ECONÔMICO"
    elif semana["pct"] < linha - ATRASADO:
        modo = "FORTE"
    else:
        modo = "PADRÃO"
    amanha = ALVO_SEMANA * min(1.0, passou + 1 / 7)
    return {"modo": modo, "linha": linha, "hoje": max(0.0, amanha - semana["pct"]), "falta_h": falta / 3600}


def linha_do_ritmo(sessoes: list[dict], nome: str, agora: datetime) -> str:
    semana = semana_atual(sessoes, nome, agora)
    if not semana:
        return f"RITMO {nome}: sem leitura da semana. Anote com: sessao.py semana {nome} [%] \"AAAA-MM-DD HH:MM\""
    r = ritmo(semana, agora)
    cabem = janelas_na_semana(sessoes, nome)
    hoje = f"{r['hoje']:.0f}% da semana" + (f", cerca de {r['hoje'] * cabem / 100:.1f} janela(s)" if cabem else "")
    renova = datetime.fromtimestamp(semana["renova"], timezone.utc).astimezone()
    return (
        f"RITMO {nome}: semana em {semana['pct']:.0f}%, linha ideal {r['linha']:.0f}%, renova {renova:%d/%m %H:%M}. "
        f"Modo {r['modo']} ({MODOS[r['modo']]}). Para hoje: {hoje}."
    )


def quem_joga(sessoes: list[dict], agora: datetime) -> str:
    """Quem renova antes gasta antes: é o que mais aproveita um saldo que vence."""
    livres = []
    for nome in NOMES:
        semana = semana_atual(sessoes, nome, agora)
        janela = uso_real(nome, agora).get("janela")
        if semana and semana["pct"] < ALVO_SEMANA and not (janela and janela["pct"] >= RETA_FINAL * 100):
            livres.append((semana["renova"], semana["pct"], nome))
    if not livres:
        return "Sem leitura ou sem saldo nas duas. Confira o uso no painel de cada plano."
    if len(livres) == 1:
        return f"COMEÇAR POR: {livres[0][2]}."
    livres.sort()
    return f"COMEÇAR POR: {livres[0][2]}, que renova antes. Depois, {livres[1][2]}."


def previsao(sessoes: list[dict]) -> str:
    """Só usa Issues prontas (✅). Tamanhos em docs/ia/modelos-e-tokens.md."""
    tamanhos = dict(re.findall(r"^\| #(\d\d) \| ([PMG]) \|", TAMANHOS.read_text(encoding="utf-8"), re.MULTILINE))
    prontas = set(re.findall(r"^### Issue #(\d\d).*✅", ROADMAP.read_text(encoding="utf-8"), re.MULTILINE))
    gasto: dict[str, float] = {}
    for s in sessoes:
        for issue, pct in s.get("issues", {}).items():
            gasto[issue] = gasto.get(issue, 0) + pct / 100
    medidas = [i for i in prontas if i in gasto and i in tamanhos]
    if len(medidas) < 3:
        return f"Previsão: {len(medidas)} Issue(s) pronta(s) com gasto medido. A partir de 3, a conta vale."
    por_ponto = sum(gasto[i] for i in medidas) / sum(PONTOS[tamanhos[i]] for i in medidas)
    resto = sum(PONTOS[t] for i, t in tamanhos.items() if i not in prontas)
    cabem = [c for c in (janelas_na_semana(sessoes, n) for n in NOMES) if c]
    texto = f"Previsão: {por_ponto:.1f} janela(s) por ponto. Faltam {resto} pontos, cerca de {resto * por_ponto:.0f} janelas"
    if cabem:
        texto += f", ou {resto * por_ponto / (sum(cabem) * ALVO_SEMANA / 100):.1f} semana(s) só de IA"
    return texto + ". Não inclui testes com pessoas, arte nem o que o dono precisa fazer."


# ---------- registro das sessões


def carregar() -> list[dict]:
    return json.loads(ARQUIVO.read_text(encoding="utf-8")) if ARQUIVO.exists() else []


def salvar(sessoes: list[dict]) -> None:
    ARQUIVO.write_text(json.dumps(sessoes, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def ler_hora(texto: str) -> datetime:
    return datetime.fromisoformat(texto)


def hhmm(quando: datetime) -> str:
    return f"{quando.astimezone():%H:%M}"


def minutos(s: dict) -> float:
    """Duração até o limite. Se a sessão começou com o plano já usado, projeta a janela inteira."""
    duracao = (ler_hora(s["ultimo_passo"]) - ler_hora(s["inicio"])).total_seconds() / 60
    antes, depois = s.get("uso_inicio"), s.get("uso")
    if antes is not None and depois is not None and depois - antes >= 40:
        return duracao * 100 / (depois - antes)
    return duracao


def completas(sessoes: list[dict], nome: str) -> list[dict]:
    """Só entram na média as sessões que chegaram (ou quase) ao limite."""
    return [
        s for s in sessoes
        if s["ia"] == nome and s["passos"]
        and (s["fim"] == "limite" or (s["fim"] == "troca" and (s.get("uso") or 0) >= 90))
    ]


def media_definitiva(sessoes: list[dict], nome: str) -> float | None:
    todas = completas(sessoes, nome)
    return mean(minutos(s) for s in todas[:AMOSTRAS]) if len(todas) >= AMOSTRAS else None


def minuto_da_reta_final(sessoes: list[dict], nome: str) -> float | None:
    media = media_definitiva(sessoes, nome)
    if media is None:
        return None
    surpresas = [minutos(s) for s in completas(sessoes, nome)[-AMOSTRAS:] if s["fim"] == "limite"]
    return min([media * RETA_FINAL] + [m * 0.95 for m in surpresas])


def relatorio(sessoes: list[dict], agora: datetime) -> str:
    linhas = []
    for nome in NOMES:
        medidas = completas(sessoes, nome)[:AMOSTRAS]
        if medidas:
            cada = ", ".join(f"{minutos(s):.0f}" for s in medidas)
            media = mean(minutos(s) for s in medidas)
            texto = f"{nome}: {ETAPAS[len(medidas)]} = {media:.0f} min (sessões: {cada} min)."
        else:
            texto = f"{nome}: ainda sem sessão completa."
        uso = uso_real(nome, agora)
        if uso:
            texto += " Uso real agora: " + ", ".join(
                f"{'5h' if k == 'janela' else k} {v['pct']:.0f}%" for k, v in uso.items()) + "."
        linhas.append(texto)
    return "\n".join(linhas)


def aviso(sessoes: list[dict], sessao: dict, agora: datetime) -> str:
    uso = uso_real(sessao["ia"], agora)
    janela, semana = uso.get("janela"), uso.get("semana")
    maior = max((u["pct"] for u in uso.values()), default=None)
    extra = "\n" + linha_do_ritmo(sessoes, sessao["ia"], agora)
    modo = ritmo(semana, agora)["modo"] if semana and semana["renova"] else "PADRÃO"

    if janela:
        na_reta = maior >= RETA_FINAL * 100
        acabou = maior >= USO_MAXIMO
        resumo = f"Uso real: {janela['pct']:.0f}% da janela de 5h."
        prazo = AVISO_MIN
    else:
        inicio_reta = minuto_da_reta_final(sessoes, sessao["ia"])
        semana_no_fim = bool(semana and semana["pct"] >= RETA_FINAL * 100)
        if inicio_reta is None and not semana_no_fim:
            return "Medindo: trabalhe até o limite, salvando a cada passo." + extra
        passados = (agora - ler_hora(sessao["inicio"])).total_seconds() / 60
        na_reta = semana_no_fim or passados >= inicio_reta
        acabou = bool(semana and semana["pct"] >= USO_MAXIMO)
        media = media_definitiva(sessoes, sessao["ia"])
        prazo = min(AVISO_MIN, media * 0.08) if media else AVISO_MIN
        if inicio_reta is None:
            resumo = "Limite da semana no fim."
        else:
            hora = ler_hora(sessao["inicio"]) + timedelta(minutes=inicio_reta)
            resumo = f"Reta final prevista para {hhmm(hora)} (faltam {max(0, inicio_reta - passados):.0f} min)."

    if na_reta:
        sessao.setdefault("reta_final", agora.isoformat(timespec="seconds"))
        livre = ler_hora(sessao["reta_final"]) + timedelta(minutes=prazo)
        if acabou or agora >= livre:
            return f"TROCAR AGORA. {resumo} Salve e rode: sessao.py fim troca" + extra
        return (
            f"RETA FINAL. {resumo} Não comece nada novo.\n"
            f"Escreva no HANDOFF: \"Bastão livre às {hhmm(livre)}\" e faça o checklist da reta final." + extra
        )

    if janela and janela["renova"]:
        renova = datetime.fromtimestamp(janela["renova"], timezone.utc)
        falta = (renova - agora).total_seconds() / 60
        if falta <= 40 and janela["pct"] < 70 and modo in ("PADRÃO", "FORTE"):
            return (
                f"SOBRANDO: a janela renova às {hhmm(renova)} e ainda há {100 - janela['pct']:.0f}% livre, "
                "que não acumula. Hora de usar o modelo mais forte na parte mais difícil." + extra
            )
    return resumo + extra


def executar(args: list[str], agora: datetime) -> str:
    comando = args[0] if args else "relatorio"
    sessoes = carregar()
    marca = agora.isoformat(timespec="seconds")
    aberta = sessoes[-1] if sessoes and sessoes[-1]["fim"] is None else None

    if comando == "relatorio":
        return relatorio(sessoes, agora)

    if comando == "ritmo":
        return "\n".join([quem_joga(sessoes, agora)] + [linha_do_ritmo(sessoes, n, agora) for n in NOMES])

    if comando == "previsao":
        return previsao(sessoes)

    if comando == "semana":
        try:
            nome, pct = args[1].upper(), float(args[2])
            renova = datetime.fromisoformat(args[3]).astimezone(timezone.utc)
            if nome not in NOMES or not 0 <= pct <= 100 or not agora < renova <= agora + SEMANA:
                raise ValueError
        except (IndexError, ValueError):
            raise SystemExit('Uso: sessao.py semana CLAUDE|CODEX 40 "2026-12-28 09:00" (a próxima renovação)')
        leitura = {"semana": pct, "semana_renova": renova.timestamp()}
        if aberta and aberta["ia"] == nome:
            aberta.update(leitura)
        else:
            nota = {"ia": nome, "inicio": marca, "ultimo_passo": marca, "passos": 0, "fim": "anotacao", **leitura}
            # a sessão aberta precisa continuar sendo a última
            sessoes.insert(len(sessoes) - 1 if aberta else len(sessoes), nota)
        salvar(sessoes)
        return linha_do_ritmo(sessoes, nome, agora)

    if comando == "inicio":
        nome = args[1].upper() if len(args) > 1 else ""
        if nome not in NOMES:
            raise SystemExit("Uso: sessao.py inicio CLAUDE|CODEX")
        if aberta:
            parada = (agora - ler_hora(aberta["ultimo_passo"])).total_seconds() / 60
            if parada < MINUTOS_ATIVA and aberta["ia"] == nome:
                texto = "Sessão já aberta, continuando.\n" + aviso(sessoes, aberta, agora)
                salvar(sessoes)
                return texto
            if parada < MINUTOS_ATIVA and "--confirmo" not in args:
                raise SystemExit(
                    f"{aberta['ia']} salvou há {parada:.0f} min e pode estar trabalhando. "
                    "Confirme com o dono que ele parou e rode de novo com --confirmo."
                )
            aberta["fim"] = "limite"
        aberta = {"ia": nome, "inicio": marca, "ultimo_passo": marca, "passos": 0, "fim": None}
        uso = uso_real(nome, agora)
        anotar_uso(aberta, uso)
        if uso.get("janela"):
            aberta["uso_inicio"] = uso["janela"]["pct"]
        sessoes.append(aberta)
        texto = relatorio(sessoes, agora) + "\n" + aviso(sessoes, aberta, agora)
        salvar(sessoes)
        return texto

    if comando not in ("passo", "fim"):
        raise SystemExit(__doc__)
    if not aberta:
        raise SystemExit("Nenhuma sessão aberta. Rode primeiro: sessao.py inicio CLAUDE|CODEX")

    aberta["ultimo_passo"] = marca
    uso = uso_real(aberta["ia"], agora)
    janela = uso.get("janela")
    issue = args[1] if comando == "passo" and len(args) > 1 else None
    if issue and not re.fullmatch(r"\d\d", issue):
        raise SystemExit("A Issue tem dois números. Exemplo: sessao.py passo 06")
    anotar_uso(aberta, uso, issue)
    if comando == "passo":
        aberta["passos"] += 1
        texto = aviso(sessoes, aberta, agora)
        salvar(sessoes)
        return texto

    aberta["fim"] = args[1] if len(args) > 1 else "outro"
    salvar(sessoes)
    if janela and janela["renova"]:
        volta = "às " + hhmm(datetime.fromtimestamp(janela["renova"], timezone.utc))
    else:
        volta = "por volta das " + hhmm(ler_hora(aberta["inicio"]) + timedelta(hours=JANELA_HORAS)) + " (estimativa)"
    return f"Bastão livre às {hhmm(agora)}. O limite de {aberta['ia']} renova {volta}."


if __name__ == "__main__":
    momento = datetime.now(timezone.utc)
    if sys.argv[1:2] == ["statusline"]:
        print(statusline(sys.stdin.read(), momento))
    else:
        print(executar(sys.argv[1:], momento))
