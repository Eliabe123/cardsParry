#!/usr/bin/env python3
"""
Confere o que um linter não vê. Roda no CI e antes de cada commit.

  python3 scripts/conferir.py            # só confere
  python3 scripts/conferir.py --copiar   # copia .agents/skills para .claude/skills e confere

Verifica: links entre documentos, ordem do roadmap, tabela de modelos, tamanho das regras, skills iguais nas duas ferramentas e regras de arquitetura.
"""

import re
import shutil
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
FONTE = RAIZ / ".agents" / "skills"
COPIA = RAIZ / ".claude" / "skills"
CRIADOS_DEPOIS = {"docs/trabalho/sessoes.json", "docs/licencas/ProfileStore.txt", "docs/licencas"}  # nascem durante o trabalho


def ler(p: Path) -> str:
    return p.read_text(encoding="utf-8")


def rel(p: Path) -> str:
    return p.relative_to(RAIZ).as_posix()


def arquivos(*padroes: str) -> list[Path]:
    ignorar = {"arquivo", "Packages", "ServerPackages", "Vendor", ".git"}
    achados = {p for padrao in padroes for p in RAIZ.glob(padrao) if p.is_file()}
    return sorted(p for p in achados if not ignorar & set(p.relative_to(RAIZ).parts))


def conferir_links() -> list[str]:
    erros = []
    for p in arquivos("*.md", "docs/**/*.md", "tests/**/*.md", ".agents/**/*.md", ".github/**/*", "src/**/*.luau"):
        texto = re.sub(r"https?://\S+", "", ler(p))
        for alvo in set(re.findall(r"(?:docs|scripts|\.agents)/[\w./-]*\w", texto)):
            existe = (RAIZ / alvo).exists() or "XXXX" in alvo or alvo.endswith("/NN.md") or alvo in CRIADOS_DEPOIS
            if not existe:
                erros.append(f"{rel(p)}: aponta para {alvo}, que não existe")
    return erros


def conferir_skills() -> list[str]:
    erros = []
    fonte = {p.relative_to(FONTE).as_posix(): ler(p) for p in FONTE.rglob("*") if p.is_file()}
    copia = {p.relative_to(COPIA).as_posix(): ler(p) for p in COPIA.rglob("*") if p.is_file()}
    if fonte != copia:
        erros.append("skills diferentes: rode python3 scripts/conferir.py --copiar")
    regras = ler(RAIZ / "AGENTS.md")
    for pasta in sorted(p for p in FONTE.iterdir() if p.is_dir()):
        texto = ler(pasta / "SKILL.md") if (pasta / "SKILL.md").exists() else ""
        m = re.match(r"---\nname: (.+)\ndescription: (.+)\n---\n", texto)
        if not m or m[1] != pasta.name or len(m[2]) > 1024 or ": " in m[2]:
            erros.append(f"skill {pasta.name}: cabeçalho inválido")
        if f"`{pasta.name}`" not in regras:
            erros.append(f"skill {pasta.name}: falta na tabela do AGENTS.md")
    return erros


def sem_comentarios(texto: str) -> str:
    texto = re.sub(r"--\[\[.*?\]\]", lambda m: "\n" * m[0].count("\n"), texto, flags=re.DOTALL)
    return re.sub(r"--.*", "", texto)


def conferir_codigo() -> list[str]:
    erros = []
    for p in arquivos("src/**/*.luau"):
        nome, bruto = rel(p), ler(p)
        if not bruto.startswith("--!strict"):
            erros.append(f"{nome}:1: falta --!strict")
        for n, linha in enumerate(sem_comentarios(bruto).split("\n"), 1):
            onde = f"{nome}:{n}"
            if "rbxassetid://" in linha and "/Configs/" not in nome:
                erros.append(f"{onde}: id de asset fora de src/shared/Configs/")
            if "/Logic/" in nome and re.search(r"\b(game|workspace|Instance)\b\s*[.:]", linha):
                erros.append(f"{onde}: Logic não pode usar API do Roblox")
            if "/server/Core/" in nome and "require" in linha and "Plugins" in linha:
                erros.append(f"{onde}: Core não pode importar Plugins")
            if "InvokeClient" in linha:
                erros.append(f"{onde}: InvokeClient pode travar o servidor")
    return erros


def conferir_roadmap() -> list[str]:
    """A ordem do índice precisa ser a mesma do corpo, e nenhuma Issue pode sumir ou repetir."""
    indice, corpo = ler(RAIZ / "docs/trabalho/ROADMAP.md").split("# PARTE 1", 1)
    linhas = [linha for linha in indice.split("\n") if re.match(r"\| \*\*\d", linha)]
    ordem = [n for linha in linhas for n in re.findall(r"#(\d\d)", linha.split("|")[2])]
    escritas = re.findall(r"^### Issue #(\d\d)", corpo, re.MULTILINE)
    erros = []
    if ordem != escritas:
        erros.append("ROADMAP.md: a ordem do índice não bate com a ordem das Issues")
    if sorted(ordem) != [f"{n:02d}" for n in range(len(ordem))]:
        erros.append("ROADMAP.md: há Issue faltando ou repetida")
    return erros


def conferir_modelos() -> list[str]:
    """Toda Issue do lançamento tem tamanho e nível, porque a previsão de prazo sai dessa tabela."""
    lancamento = ler(RAIZ / "docs/trabalho/ROADMAP.md").split("# PARTE 1", 1)[1].split("# PARTE 2", 1)[0]
    issues = set(re.findall(r"^### Issue #(\d\d)", lancamento, re.MULTILINE))
    tabela = re.findall(r"^\| #(\d\d) \| [PMG] \|", ler(RAIZ / "docs/ia/modelos-e-tokens.md"), re.MULTILINE)
    erros = [f"modelos-e-tokens.md: falta a Issue #{n}" for n in sorted(issues - set(tabela))]
    erros += [f"modelos-e-tokens.md: #{n} não é do lançamento ou repetiu" for n in sorted(set(tabela) - issues)]
    if len(tabela) != len(set(tabela)):
        erros.append("modelos-e-tokens.md: Issue repetida")
    return erros


def conferir_tamanho() -> list[str]:
    """Estes entram em toda conversa ou inteiros quando chamados: grandes, gastam limite e são ignorados."""
    limites = [(RAIZ / "AGENTS.md", 150)] + [(p, 200) for p in FONTE.rglob("SKILL.md")]
    return [f"{rel(p)}: passou de {n} linhas" for p, n in limites if len(ler(p).splitlines()) > n]


def main() -> int:
    if "--copiar" in sys.argv:
        shutil.rmtree(COPIA, ignore_errors=True)
        shutil.copytree(FONTE, COPIA)
    erros = (
        conferir_links() + conferir_roadmap() + conferir_modelos() + conferir_tamanho()
        + conferir_skills() + conferir_codigo()
    )
    for erro in erros:
        print("ERRO", erro)
    print("Tudo certo." if not erros else f"{len(erros)} problema(s).")
    return 1 if erros else 0


if __name__ == "__main__":
    sys.exit(main())
