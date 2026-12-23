#!/usr/bin/env python3
"""
Piloto automático: Claude e Codex constroem o jogo em revezamento, sem ninguém por perto.

  python scripts/piloto.py           # prepara o que falta e começa, ou continua de onde parou
  python scripts/piloto.py ensaio    # só confere ferramentas, login e leitura do limite
  python scripts/piloto.py estado    # mostra onde está

Parar com calma: criar um arquivo chamado PARAR nesta pasta. Ele termina o turno e fecha.

Quem faz o quê: a IA lê, planeja e escreve. O piloto escolhe a tarefa e o modelo, roda a prova, salva,
desfaz o que quebrou, troca de IA quando a janela acaba e para em 90% da semana de cada uma.
Regras do modo: docs/ia/autonomia.md.
"""

import json
import os
import re
import shutil
import sys
import time
import traceback
from datetime import datetime
from pathlib import Path

if sys.version_info < (3, 10):
    sys.exit("Precisa do Python 3.10 ou mais novo. Instale em https://www.python.org/downloads/")

sys.path.insert(0, str(Path(__file__).resolve().parent))

import piloto_ias as ias  # noqa: E402
import piloto_pc as pc  # noqa: E402
import sessao  # noqa: E402

RAIZ = Path(__file__).resolve().parent.parent
ALVO = 90  # % da semana em que cada IA para. O resto é a reserva do checklist final
JANELA_CHEIA = 95  # % da janela de 5 horas em que se passa para a outra IA
MAX_DIAS = 8  # trava de segurança de cada partida: não roda para sempre
IDEIA_A_CADA = 3  # Issues prontas entre uma ideia própria das IAs e a próxima, depois que a luta existe
RODADAS = 4  # idas e voltas entre quem fez e quem revisa. Da 3ª em diante, com modelo mais forte
TURNO_MIN = 60  # minutos até cortar um turno que não termina
MAX_FALHAS = 3  # provas vermelhas seguidas antes de desfazer e guardar em outra branch
TURNOS_POR_TAMANHO = {"P": 6, "M": 12, "G": 22}
RAMO = "auto"
NOME = "cardsParry"

# Precisam de pessoa: instalar (#00, o piloto faz), ficha de qualidade (#37) e publicar (#40)
PULAR = {"00", "37", "40"}
DEPENDE = {
    "06": ["01"], "07": ["06"], "08": ["07"], "45": ["07"], "02": ["01"], "44": ["02", "06"],
    "10": ["02", "07"], "47": ["10"], "25": ["03"], "09": ["02"], "11": ["02", "07"], "34": ["11"],
    "28": ["34"], "35": ["34"], "33": ["34"], "05": ["02", "04"], "46": ["34", "45"], "42": ["02", "07"],
    "20": ["02"], "38": ["04"], "39": ["08"],
}
# A IA não mexe no próprio juiz nem no piloto. Se mexer, ele devolve como estava. As regras do jogo ela pode mudar, avisando.
PROTEGIDOS = ("scripts/", ".agents/", ".claude/", ".github/", "AGENTS.md", "CLAUDE.md",
              "docs/ia/", "docs/trabalho/ROADMAP.md", "rokit.toml")
LIBERADOS = ("scripts/referencia.py",)  # pode ganhar caso novo; os antigos não mudam

REGRAS = """Modo PILOTO: não há ninguém para responder. Siga AGENTS.md e docs/ia/autonomia.md, que vale mais neste modo.
Decida sozinho e registre em docs/trabalho/DECISOES-DA-IA.md. Você tem liberdade para melhorar e inventar: o que não estava previsto vai na parte "Fora do plano" desse arquivo. Não faça commit, push, reset nem troca de branch: o piloto salva por você.
"""
FIM = """
A última linha da sua resposta é obrigatória, neste formato: RESULTADO: {opcoes} | uma frase simples sobre o que ficou"""

PEDIDOS = {
    "PLANTA": ("""Objetivo: planta da Issue #{id}, sem código ainda.
Contexto: skill planta-da-issue, a Issue em docs/trabalho/ROADMAP.md e, se existir, a planta pronta em docs/tecnico/.
Limites: passos pequenos, cada um funcionando sozinho, em lista "- [ ]". Cite a frase da regra que cada parte atende.
Pronto quando: a planta está em docs/trabalho/plantas/{id}.md.""", "PRONTA ou TRAVADA"),
    "CONSTRUIR": ("""Objetivo: fazer o próximo passo ainda aberto de docs/trabalho/plantas/{id}.md (Issue #{id}).
Contexto: docs/trabalho/HANDOFF.md, docs/ia/metodo.md no risco {risco}, docs/ia/erros-luau.md. Modelo: src/shared/Logic/DefenseJudge.luau.
Limites: 1 a 3 passos neste turno, terminando com tudo funcionando. Teste antes do código em regra pura.
Pronto quando: os passos feitos estão com "- [x]", python3 scripts/verificar.py não mostra FALHOU e o HANDOFF.md diz o próximo passo.
Use PRONTA só se todos os passos estão feitos e cada critério de aceite foi conferido. Senão, CONTINUA.""",
                  "PRONTA, CONTINUA ou TRAVADA"),
    "LAPIDAR": ("""Objetivo: jogar a Issue #{id} como um jogador novo no celular e corrigir os 3 piores pontos.
Contexto: docs/ia/autonomia.md (Testar no Studio), docs/tecnico/qualidade-de-produto.md e docs/tecnico/arte.md. Entre pelo Painel de teste.
Procure: não entendi o que fazer, demorou a responder ao toque, faltou som ou reação, texto cortado ou pequeno, tela vazia, erro vermelho.
Limites: só a Issue #{id}, sem sistema novo. Sem ferramentas do Studio, faça a busca lendo o código e escreva NÃO RODOU no Studio.
Pronto quando: os 3 pontos e o que mudou em cada um estão no fim de docs/trabalho/plantas/{id}.md, e verificar.py não mostra FALHOU.""",
                "PRONTA ou CONTINUA"),
    "REVISAR": ("""Objetivo: achar o que quebra em {alvo}. Não conserte nada.
Contexto: skill revisao-de-codigo. Leia a regra em docs/jogo/ e a mudança com: git diff {base} HEAD -- src tests docs/jogo
Ideia fora do plano é permitida se estiver em "Fora do plano" de DECISOES-DA-IA.md. Julgue se funciona, não se foi pedida.
Confira: cada critério de aceite, um por um; os itens de docs/tecnico/qualidade-de-produto.md que a mudança toca; e se algum teste passaria com a regra errada.
Limites: cada achado tem arquivo, linha e uma situação concreta. Gosto pessoal não conta.
AJUSTAR só se um achado for sentido pelo jogador, perder dado, abrir trapaça ou descumprir critério de aceite. O resto fica anotado, e a resposta é APROVADO.
Pronto quando: os achados estão em docs/trabalho/revisoes/{id}.md, do mais grave ao menos grave.""", "APROVADO ou AJUSTAR"),
    "AJUSTAR": ("""Objetivo: corrigir os achados de docs/trabalho/revisoes/{id}.md em {alvo}.
Contexto: skill depurar. Cada correção ganha um teste que falhava antes, quando for regra pura.
Limites: só os achados. Discordou de um? Escreva o motivo ao lado dele, com prova.
Pronto quando: cada achado está marcado como corrigido ou recusado, e verificar.py não mostra FALHOU.""",
                "PRONTA ou TRAVADA"),
    "CRIAR": ("""Objetivo: inventar uma melhoria sua para o jogo e construir. Desta vez a escolha é toda sua.
Contexto: jogue o que já existe. docs/jogo/1-visao.md tem a alma do jogo, docs/jogo/10-ideias.md o que já foi avaliado e docs/trabalho/MELHORIAS.md as ideias guardadas.
Procure o momento mais sem graça e ataque ele: surpresa, emoção, escolha interessante, reação do mundo, efeito, som.
Limites: uma ideia só, de até 3 turnos, em módulo que dá para desligar. Vale o "Nunca" de docs/ia/autonomia.md.
Pronto quando: dá para ver pelo Painel de teste, verificar.py não mostra FALHOU e a ideia está em "Fora do plano" de DECISOES-DA-IA.md, com o jeito de desligar.""",
              "PRONTA, CONTINUA ou TRAVADA"),
    "CORRIGIR": ("""Objetivo: atender este pedido do dono, que jogou e quer mudança: "{texto}"
Contexto: docs/MAPA.md para achar o lugar. Se for erro, skill depurar. Se for número, skill balanceamento.
Limites: só o que foi pedido. Pedido de gosto com dois caminhos: escolha um e deixe o outro anotado em DECISOES-DA-IA.md.
Pronto quando: dá para ver a mudança jogando, e verificar.py não mostra FALHOU.""", "PRONTA, CONTINUA ou TRAVADA"),
    "CONSERTAR": ("""Objetivo: deixar python3 scripts/verificar.py sem FALHOU (Issue #{id}, tentativa {falhas} de {max}).
Contexto: skill depurar. Saída da prova:
{saida}
Limites: conserte a causa. Não apague nem afrouxe teste, caso de ouro ou regra.
Pronto quando: a prova não mostra FALHOU.""", "CONTINUA ou TRAVADA"),
    "AUDITORIA": ("""Objetivo: dizer ao dono, com honestidade, o que ele vai encontrar ao jogar.
Contexto: skill prova-final, docs/trabalho/ROADMAP.md (Issues com ✅), docs/trabalho/plantas/ e DECISOES-DA-IA.md.
Limites: não mude código. Português simples, sem jargão. Etiquete com [TESTADO], [LI] ou [SUPOSIÇÃO].
Pronto quando: entrega/AVALIACAO.md tem: o que dá para jogar, roteiro de 5 minutos passo a passo, o que está feio ou incompleto,
as 5 decisões que mais merecem a opinião dele e os 3 maiores riscos.""", "PRONTA ou TRAVADA"),
}


def hora(ts: float) -> str:
    return datetime.fromtimestamp(ts).strftime("%d/%m %H:%M")


class Piloto:
    def __init__(self, raiz: Path = RAIZ, rodar=ias.rodar, agora=time.time, dormir=time.sleep, avisar=pc.avisar):
        self.raiz, self.rodar, self.agora, self.dormir, self.avisar = raiz, rodar, agora, dormir, avisar
        self.auto = raiz / ".auto"
        self.auto.mkdir(exist_ok=True)
        self.arquivo = self.auto / "estado.json"
        self.e = {"ia": "CLAUDE", "inicio": agora(), "tarefa": None, "verde": None, "issues": {}, "turnos": 0,
                  "ias": {n: {} for n in ias.NOMES}, "medida": {n: {"ia": n} for n in ias.NOMES}}
        if self.arquivo.exists():
            self.e.update(json.loads(self.arquivo.read_text(encoding="utf-8")))

    # ---------- básico

    def gravar(self) -> None:
        novo = self.arquivo.with_suffix(".novo")  # troca de uma vez: queda de luz não corrompe
        novo.write_text(json.dumps(self.e, ensure_ascii=False, indent=1), encoding="utf-8")
        novo.replace(self.arquivo)

    def diz(self, texto: str) -> None:
        linha = f"{hora(self.agora())}  {texto}"
        print(linha, flush=True)
        with (self.auto / "diario.log").open("a", encoding="utf-8") as f:
            f.write(linha + "\n")

    def git(self, *args: str, falha_ok: bool = False) -> str:
        r = pc.comando(["git", "-c", "user.name=Piloto", "-c", "user.email=piloto@local",
                        "-c", "core.autocrlf=false", "-c", "core.quotepath=false", *args], self.raiz)
        if r.returncode and not falha_ok:
            raise RuntimeError(f"git {' '.join(args)}: {r.stderr.strip()[-400:]}")
        return r.stdout.strip()

    def cabeca(self) -> str:
        return self.git("rev-parse", "HEAD")

    def ler(self, caminho: str) -> str:
        p = self.raiz / caminho
        return p.read_text(encoding="utf-8") if p.exists() else ""

    # ---------- limite de cada IA

    def anotar(self, nome: str, t: ias.Turno) -> None:
        dela, agora = self.e["ias"][nome], self.agora()
        tarefa = (self.e["tarefa"] or {}).get("id", "")
        sessao.anotar_uso(self.e["medida"][nome], t.uso, tarefa if tarefa.isdigit() else None)
        for chave, j in t.uso.items():
            dela[chave], dela[chave + "_renova"] = j["pct"], j["renova"]
        if t.credito_pago:
            dela["desligada"] = "ia usar crédito pago"
            self.diz(f"{nome}: parei esta IA porque ela começaria a gastar crédito pago.")
        elif t.sem_login:
            dela["desligada"] = "sem login"
            self.diz(f"{nome}: perdeu o login. Sigo com a outra.")
        elif t.limite:
            volta = t.volta or (dela.get("janela_renova") if dela.get("janela", 0) >= JANELA_CHEIA else None)
            dela["bloqueada_ate"] = volta if volta and volta > agora else agora + 1800
            self.diz(f"{nome}: limite da vez acabou. Volta {hora(dela['bloqueada_ate'])}.")
            if dela["bloqueada_ate"] - agora > 6 * 3600:  # mais que uma janela de 5 horas: foi a semana
                dela["semana"], dela["semana_renova"] = max(dela.get("semana", 0), 100), dela["bloqueada_ate"]
        if dela.get("semana", 0) >= ALVO and not dela.get("cumpriu"):
            dela["cumpriu"] = dela.get("semana_renova") or agora + 7 * 86400
            self.diz(f"{nome}: chegou a {dela['semana']:.0f}% da semana. Missão cumprida, esta para aqui.")

    def livre_em(self, nome: str) -> float | None:
        """Quando pode jogar: agora (<= agora), depois, ou nunca mais nesta rodada (None)."""
        dela = self.e["ias"][nome]
        if dela.get("desligada") or dela.get("cumpriu"):
            return None
        quando = dela.get("bloqueada_ate", 0)
        if dela.get("janela", 0) >= JANELA_CHEIA and (dela.get("janela_renova") or 0) > self.agora():
            quando = max(quando, dela["janela_renova"])
        return quando

    def escolher(self, preferida: str | None = None) -> str | None:
        atual = self.e["ia"]
        ordem = [preferida, atual, *ias.NOMES]
        for nome in ordem:
            quando = self.livre_em(nome) if nome else None
            if quando is not None and quando <= self.agora():
                return nome
        return None

    def conferir_reset(self) -> None:
        """Se o dono usou o reset grátis, a IA que já parou ganha tanque novo. Pergunta 1 vez a cada 6 horas."""
        if all(self.livre_em(n) is None for n in ias.NOMES):
            return  # sem ninguém jogando, acabou
        for nome, dela in self.e["ias"].items():
            semana = dela.get("cumpriu")
            if not semana or semana <= self.agora() or self.agora() - dela.get("perguntei", 0) < 6 * 3600:
                continue
            primeira = "perguntei" not in dela
            dela["perguntei"] = self.agora()
            if primeira:
                continue
            t = self.rodar(nome, 1, "Responda só: OK", self.raiz, 300)
            lida = t.uso.get("semana")
            if lida and lida["pct"] < ALVO - 20 and abs((lida["renova"] or 0) - semana) < 3600:
                dela.update(semana=lida["pct"], cumpriu=None, bloqueada_ate=0, janela=0)
                self.diz(f"{nome}: o limite foi resetado, agora em {lida['pct']:.0f}%. Volta ao jogo.")

    # ---------- tarefas

    def tabela(self) -> dict[str, tuple[str, str, str]]:
        linhas = re.findall(r"^\| #(\d\d) \| ([PMG]) \| (\S+) \| (N\d)", self.ler("docs/ia/modelos-e-tokens.md"), re.M)
        return {n: (tam, risco, nivel) for n, tam, risco, nivel in linhas}

    def visivel(self, id_: str) -> bool:
        """O jogador vê ou joga esta Issue? Última coluna da tabela diferente de "Não"."""
        coluna = re.search(rf"^\| #{id_} \|.*\| ([^|]+) \|$", self.ler("docs/ia/modelos-e-tokens.md"), re.M)
        return bool(coluna) and coluna[1].strip() != "Não"

    def proxima(self) -> dict | None:
        pedidos = self.ler("CORRECOES.md").partition("## Minhas correções")[2]  # antes disso são exemplos
        for i, texto in enumerate(re.findall(r"^- \[ \] (.+)$", pedidos, re.M)):
            if len(texto.strip()) > 3 and f"C:{texto}" not in self.e["issues"]:
                return self.nova(f"C{i + 1}", "CORRIGIR", texto=texto.strip())
        indice = self.ler("docs/trabalho/ROADMAP.md").split("### Parte 2", 1)[0]
        ordem = [n for linha in indice.splitlines() if re.match(r"\| \*\*\d", linha)
                 for n in re.findall(r"#(\d\d)", linha.split("|")[2])]
        feitas = self.e["issues"]
        prontas = sum(i["estado"] == "pronta" for n, i in feitas.items() if n.isdigit())
        if feitas.get("08", {}).get("estado") == "pronta" and prontas - self.e.get("ideia_em", 0) >= IDEIA_A_CADA:
            self.e["ideia_em"] = prontas
            return self.nova(f"I{sum(n[0] == 'I' for n in feitas) + 1}", "CRIAR")
        abertas = [n for n in ordem if n not in PULAR and n not in feitas]
        for n in abertas:
            if all(feitas.get(d, {}).get("estado") == "pronta" for d in DEPENDE.get(n, [])):
                return self.nova(n, "PLANTA")
        # Só sobrou o que travou ou depende dele: uma segunda chance, mais forte e com a outra IA
        for n in ordem:
            f = feitas.get(n, {})
            if f.get("estado") == "travada" and not f.get("segunda"):
                f["segunda"] = True
                outra = self.nova(n, "PLANTA", reforco=1)
                outra["segunda"] = True
                return outra
        return None

    def nova(self, id_: str, fase: str, **extra) -> dict:
        nome = f"a correção: {extra['texto']}" if "texto" in extra else f"uma ideia própria ({id_})" if id_[0] == "I" else f"a Issue #{id_}"
        self.diz(f"Começando {nome}")
        return {"id": id_, "fase": fase, "falhas": 0, "turnos": 0, "vazios": 0, "rodadas": 0, "reforco": 0,
                "base": self.cabeca(), **extra}

    def nivel(self, t: dict) -> int:
        base = int(self.tabela().get(t["id"], ("M", "Normal", "N2"))[2][1])
        if t["fase"] == "REVISAR" or t["id"][0] == "I":
            base = max(base, 3)
        return min(4, base + t["reforco"] + (1 if t["falhas"] >= 2 or t["rodadas"] >= 2 else 0))

    def pedido(self, t: dict) -> str:
        risco = self.tabela().get(t["id"], ("M", "Normal", "N2"))[1]
        modelo, opcoes = PEDIDOS["CONSERTAR" if t["falhas"] else t["fase"]]
        corpo = modelo.format(id=t["id"], risco=risco, base=t["base"], falhas=t["falhas"], max=MAX_FALHAS,
                              saida=t.get("saida", "")[-3000:], texto=t.get("texto", ""),
                              alvo=f"correção pedida pelo dono: \"{t['texto']}\"" if "texto" in t
                              else f"ideia própria {t['id']}, descrita em DECISOES-DA-IA.md" if t["id"][0] == "I" else f"Issue #{t['id']}")
        if t.get("cortado"):
            corpo += "\nO turno anterior foi cortado no meio. Antes de tudo, veja o que ficou com: git show --stat HEAD"
        if t["vazios"]:
            corpo += "\nO turno anterior não mudou nenhum arquivo. Escolha um passo menor e termine."
        return REGRAS + corpo + FIM.format(opcoes=opcoes)

    # ---------- guardar e provar

    def devolver(self, caminho: str, inicio: str) -> None:
        if (self.raiz / caminho).exists():  # guarda uma cópia, para nada sumir sem rastro
            copia = self.auto / "recusados" / f"{int(self.agora())}-{caminho.replace('/', '_')}"
            copia.parent.mkdir(exist_ok=True)
            shutil.copy2(self.raiz / caminho, copia)
        if self.git("ls-tree", "--name-only", inicio, "--", caminho):
            self.git("checkout", inicio, "--", caminho)
        else:
            self.git("rm", "-q", "--cached", "--", caminho, falha_ok=True)
            (self.raiz / caminho).unlink(missing_ok=True)
        self.diz(f"Devolvi {caminho}: a IA não podia mudar esse arquivo.")

    def desfazer_proibidos(self, inicio: str, so_leitura: bool = False) -> None:
        if self.cabeca() != inicio:  # a IA fez commit: junta tudo de novo para o piloto conferir
            self.git("reset", "--soft", inicio)
        self.git("add", "-A")
        for linha in self.git("diff", "--cached", "--name-status", "--no-renames", inicio).splitlines():
            tipo, caminho = linha.split("\t", 1)
            caminho = caminho.strip('"')
            proibido = caminho.startswith(PROTEGIDOS) and caminho not in LIBERADOS
            teste_apagado = tipo == "D" and caminho.startswith("tests/")
            if proibido or teste_apagado or (so_leitura and caminho.startswith(("src/", "tests/"))):
                self.devolver(caminho, inicio)
            elif tipo == "M" and caminho.startswith("tests/casos/"):  # caso de ouro só cresce
                antes = {x.rstrip(",") for x in self.git("show", f"{inicio}:{caminho}").splitlines()}
                if not antes <= {x.rstrip(",") for x in self.ler(caminho).splitlines()}:
                    self.devolver(caminho, inicio)
                    self.git("checkout", inicio, "--", "scripts/referencia.py")

    def salvar(self, texto: str) -> bool:
        self.git("add", "-A")
        if not self.git("status", "--porcelain"):
            return False
        self.git("commit", "-q", "-m", texto)
        return True

    def provar(self) -> tuple[bool, str]:
        if shutil.which("stylua"):
            pc.comando(["stylua", "src", "tests"], self.raiz)
        r = pc.comando([sys.executable, "scripts/verificar.py"], self.raiz, limite=900)
        return r.returncode != 1, (r.stdout + r.stderr).strip()

    def montar(self) -> bool:
        (self.raiz / "entrega").mkdir(exist_ok=True)
        if not shutil.which("rojo"):
            return False
        destino = self.raiz / "entrega" / f"{NOME}.rbxl"
        r = pc.comando(["rojo", "build", "default.project.json", "--output", str(destino)], self.raiz)
        return r.returncode == 0

    # ---------- fechar tarefa

    def fechar(self, t: dict, estado: str, motivo: str) -> None:
        chave = f"C:{t['texto']}" if "texto" in t else t["id"]
        if estado == "pronta" and t.get("revisor") and t["revisor"] == t.get("autor"):
            motivo += " (revisada pela mesma IA, a outra estava sem limite)"
        self.e["issues"][chave] = {"estado": estado, "motivo": motivo, "turnos": t["turnos"],
                                   "segunda": t.get("segunda", False), "quando": self.agora()}
        if estado == "pronta":
            if "texto" in t:
                p, antes, depois = "CORRECOES.md", f"- [ ] {t['texto']}", f"- [x] {t['texto']}"
            else:
                p, antes, depois = "docs/trabalho/ROADMAP.md", f"### Issue #{t['id']} — ", f"### Issue #{t['id']} ✅ — "
            (self.raiz / p).write_text(self.ler(p).replace(antes, depois, 1), encoding="utf-8")
        self.salvar(f"{'Correção' if 'texto' in t else 'Issue #' + t['id']}: {estado}. {motivo}"[:200])
        self.e["verde"], self.e["tarefa"] = self.cabeca(), None
        self.montar()
        self.diz(f"{'✅' if estado == 'pronta' else '⛔'} {t.get('texto') or '#' + t['id']}: {estado}. {motivo}")
        self.andamento()

    def resgatar(self, t: dict) -> None:
        """Nada se perde: o que quebrou fica numa branch, e o trabalho volta ao último ponto bom."""
        ramo = f"resgate/{t['id']}-{int(self.agora())}"
        self.git("branch", ramo)
        self.git("reset", "-q", "--hard", self.e["verde"])
        self.diz(f"Voltei ao último ponto bom. A tentativa ficou guardada em {ramo}.")

    def depois(self, t: dict, turno: ias.Turno, mudou: bool, certo: bool, saida: str) -> None:
        achado = re.findall(r"RESULTADO:\s*\**(PRONTA|CONTINUA|TRAVADA|APROVADO|AJUSTAR)\**\s*\|?\s*(.*)", turno.texto)
        marca, frase = achado[-1] if achado else ("CONTINUA", "")
        frase = frase.strip()[:160] or "sem resumo"
        t["cortado"] = bool(turno.erro)
        if not certo:
            t["falhas"] += 1
            t["saida"] = saida
            self.diz(f"Prova falhou ({t['falhas']} de {MAX_FALHAS}).")
            if t["falhas"] >= MAX_FALHAS:
                self.resgatar(t)
                if t["reforco"]:
                    self.fechar(t, "travada", "a prova falhou 3 vezes, duas vezes seguidas")
                else:
                    t.update(falhas=0, reforco=1, trocar=True,
                             fase="CORRIGIR" if "texto" in t else "CRIAR" if t["id"][0] == "I" else "PLANTA")
            return
        self.e["verde"], t["falhas"] = self.cabeca(), 0
        if turno.erro:
            return
        t["vazios"] = 0 if mudou or t["fase"] in ("REVISAR", "LAPIDAR") else t["vazios"] + 1
        if t["vazios"] == 2:
            t["trocar"] = True
        if (marca == "TRAVADA" and t["fase"] != "LAPIDAR") or t["vazios"] >= 4:
            return self.fechar(t, "travada", frase if marca == "TRAVADA" else "4 turnos sem mudar nada")
        tamanho, risco, _ = self.tabela().get(t["id"], ("M", "Normal", "N2"))
        if t["fase"] == "PLANTA":
            t["fase"] = "CONSTRUIR"
        elif t["fase"] == "REVISAR":
            if marca == "APROVADO":
                return self.fechar(t, "pronta", frase)
            if t["rodadas"] >= RODADAS:
                if risco == "Crítico":  # save, rede, luta e compra não passam com problema conhecido
                    return self.fechar(t, "travada", f"a revisão ainda acha problema: {frase}")
                return self.fechar(t, "pronta", f"com ressalvas: {frase}")
            t.update(fase="AJUSTAR", rodadas=t["rodadas"] + 1)
        elif t["fase"] in ("AJUSTAR", "LAPIDAR"):
            t["fase"] = "REVISAR"
        elif marca == "PRONTA":  # nada fecha sem a outra IA olhar
            t["fase"] = "LAPIDAR" if "texto" not in t and self.visivel(t["id"]) else "REVISAR"
        elif t["turnos"] >= TURNOS_POR_TAMANHO[tamanho]:
            return self.fechar(t, "travada", f"passou de {t['turnos']} turnos. Último resumo: {frase}")
        return None

    # ---------- a volta principal

    def passo(self) -> bool:
        """Um turno de uma IA. Devolve False quando acabou."""
        if (self.raiz / "PARAR").exists():
            self.diz("Achei o arquivo PARAR. Parei com tudo salvo.")
            return False
        if self.agora() - self.e["inicio"] > MAX_DIAS * 86400:
            return self.final(f"passou de {MAX_DIAS} dias")
        self.conferir_reset()
        if all(self.livre_em(n) is None for n in ias.NOMES):
            return self.final(f"as duas IAs chegaram a {ALVO}% da semana ou foram desligadas")
        t = self.e["tarefa"] = self.e["tarefa"] or self.proxima()
        if not t:
            return self.final("a lista do lançamento acabou")

        atual = self.e["ia"]
        outra = next(n for n in ias.NOMES if n != atual)
        preferida = None
        if t["fase"] == "REVISAR":  # olhos frescos: quem não construiu
            preferida = next((n for n in ias.NOMES if n != t.get("autor")), None)
        if t.pop("trocar", False):
            preferida = outra
        nome = self.escolher(preferida)
        if not nome:
            volta = min(q for q in map(self.livre_em, ias.NOMES) if q is not None)
            self.diz(f"As duas estão sem limite agora. Durmo até {hora(volta)}.")
            self.gravar()
            while self.agora() < volta and not (self.raiz / "PARAR").exists():
                pc.manter_acordado()
                self.dormir(min(300, max(1, volta - self.agora())))
            return True
        if nome != atual and t["fase"] != "REVISAR":
            self.diz(f"Bastão: {atual} -> {nome}")
            self.e["ia"] = nome

        self.salvar("Mudanças do dono durante o piloto")
        t["turnos"] += 1
        self.e["turnos"] += 1
        inicio, nivel = self.cabeca(), self.nivel(t)
        rotulo = "CONSERTAR" if t["falhas"] else t["fase"]
        self.diz(f"{nome} N{nivel} · {t.get('texto') or '#' + t['id']} · {rotulo} · turno {t['turnos']}")
        self.gravar()
        turno = self.rodar(nome, nivel, self.pedido(t), self.raiz, TURNO_MIN * 60)
        self.anotar(nome, turno)
        if turno.sem_resposta:  # nem começou: não conta como tentativa
            t["turnos"] -= 1
            espera = min(1800, 60 * 2 ** min(5, self.e.get("quedas", 0)))
            self.e["quedas"] = self.e.get("quedas", 0) + 1
            self.gravar()
            if not (turno.limite or turno.sem_login or turno.credito_pago):
                self.diz(f"{nome} não respondeu ({turno.erro[:120]}). Tento de novo em {espera // 60} min.")
                self.dormir(espera)
            return True
        self.e["quedas"] = 0
        if t["fase"] == "REVISAR":
            t["revisor"] = nome
        else:
            t["autor"] = nome
        self.desfazer_proibidos(inicio, so_leitura=t["fase"] == "REVISAR")
        certo, saida = self.provar()
        mudou = self.salvar(f"#{t['id']} {rotulo.lower()} ({nome.title()}){'' if certo else ' [prova falhou]'}")
        self.depois(t, turno, mudou, certo, saida)
        self.gravar()
        self.andamento()
        return True

    # ---------- relatórios

    def resumo(self) -> list[str]:
        linhas = []
        for chave, i in self.e["issues"].items():
            titulo = re.search(rf"^### Issue #{chave}[^—]*— (.+)$", self.ler("docs/trabalho/ROADMAP.md"), re.M)
            nome = f"#{chave} {titulo[1]}" if titulo else chave.removeprefix("C:")
            nome = f"💡 Ideia das IAs {chave[1:]}" if re.fullmatch(r"I\d+", chave) else nome
            linhas.append(f"| {'✅' if i['estado'] == 'pronta' else '⛔'} | {nome[:80]} | {i['motivo']} |")
        return linhas

    def limites(self) -> str:
        partes = []
        for nome, d in self.e["ias"].items():
            semana = f"{d['semana']:.0f}% da semana" if "semana" in d else "limite sem leitura"
            partes.append(f"{nome.title()}: {semana}" + (f" ({d['desligada']})" if d.get("desligada") else ""))
        return " · ".join(partes)

    def fora_do_plano(self) -> list[str]:
        """O que as IAs inventaram, para o dono ver sem procurar."""
        parte = self.ler("docs/trabalho/DECISOES-DA-IA.md").partition("## Fora do plano")[2].partition("\n## ")[0]
        linhas = [x for x in parte.splitlines() if x.startswith("|")]
        return linhas if len(linhas) > 2 else ["Nada desta vez."]

    def renovacoes(self) -> str:
        datas = [f"{n.title()} em {hora(d['semana_renova'])}" for n, d in self.e["ias"].items() if d.get("semana_renova")]
        return f" ({', '.join(datas)})" if datas else ""

    def andamento(self) -> None:
        t = self.e["tarefa"]
        texto = ["# Andamento", "", f"Atualizado em {hora(self.agora())}. {self.limites()}", "",
                 f"**Agora:** {t.get('texto') or 'Issue #' + t['id']}, {t['fase'].lower()}" if t else "**Agora:** escolhendo",
                 "", "| | Tarefa | Como ficou |", "| :--- | :--- | :--- |", *self.resumo()]
        (self.raiz / "entrega" / "ANDAMENTO.md").write_text("\n".join(texto) + "\n", encoding="utf-8")

    def final(self, motivo: str) -> bool:
        """Checklist final, com a reserva de 10%. Sempre devolve False: acabou."""
        self.diz(f"Construção encerrada: {motivo}. Começando o checklist final.")
        self.avisar(NOME, f"Construção encerrada: {motivo}. Fazendo o checklist final.", espera=False)
        if self.e["verde"] and self.cabeca() != self.e["verde"]:
            self.resgatar(self.e["tarefa"] or {"id": "final"})
        self.e["tarefa"] = None
        usaveis = [n for n, d in self.e["ias"].items() if not d.get("desligada") and d.get("semana", 0) < 98]
        for nome in sorted(usaveis, key=lambda n: (self.e["ias"][n].get("bloqueada_ate", 0), self.e["ias"][n].get("semana", 0))):
            volta = max(self.e["ias"][nome].get("bloqueada_ate", 0),
                        self.e["ias"][nome].get("janela_renova") or 0
                        if self.e["ias"][nome].get("janela", 0) >= JANELA_CHEIA else 0)
            if volta - self.agora() > 6 * 3600:
                continue
            while self.agora() < volta:
                self.dormir(min(300, max(1, volta - self.agora())))
            inicio, (corpo, opcoes) = self.cabeca(), PEDIDOS["AUDITORIA"]
            turno = self.rodar(nome, 2, REGRAS + corpo + FIM.format(opcoes=opcoes), self.raiz, TURNO_MIN * 60)
            self.anotar(nome, turno)
            self.desfazer_proibidos(inicio, so_leitura=True)
            if self.ler("entrega/AVALIACAO.md"):
                break
        _, prova = self.provar()
        jogavel = self.montar()
        ramos = self.git("branch", "--list", "resgate/*", "--format=%(refname:short)").splitlines()
        prontas = sum(i["estado"] == "pronta" for i in self.e["issues"].values())
        texto = [f"# Resultado — {NOME}", "", f"{hora(self.agora())} · {motivo} · {self.limites()}", "",
                 "## Jogar agora",
                 f"1. Abrir o seu **{NOME}** no Roblox Studio. Plugin **Rojo** → **Connect**: o que as IAs fizeram entra nele.",
                 "2. Apertar **Play**. Gostou? **Ctrl+S** salva no Roblox.",
                 "3. Para testar com amigo: aba **Test**, 2 jogadores, **Start**.",
                 "4. Seguir o roteiro de 5 minutos em `entrega/AVALIACAO.md`.",
                 f"* Rojo não conectou? Dois cliques em `entrega/{NOME}.rbxl` abre uma cópia." if jogavel
                 else "* ⚠️ A cópia do jogo não montou. Ver a prova abaixo.", "",
                 "## Pedir correção", "Escrever em `CORRECOES.md`, uma por linha, do seu jeito. Depois abrir o `INICIAR` de novo.", "",
                 f"## O que foi feito: {prontas} pronta(s), {len(self.e['issues']) - prontas} travada(s)",
                 "| | Tarefa | Como ficou |", "| :--- | :--- | :--- |", *self.resumo(), "",
                 "\"Pronta\" quer dizer que passou nos testes das IAs. **Se é divertido e bonito, quem diz é você.**", "",
                 "## Fora do plano: o que as IAs inventaram", *self.fora_do_plano(), "",
                 "## Decisões tomadas por você", "Todas em `docs/trabalho/DECISOES-DA-IA.md`, com o jeito de voltar atrás.", "",
                 "## Próxima semana", "1. Jogue e escreva o que achou em `CORRECOES.md`. Comece pela luta: o resto depende dela.",
                 f"2. Abra o `INICIAR` depois que o limite renovar{self.renovacoes()}. Ele faz seus pedidos primeiro e continua a lista.", "",
                 "## Quanto falta", sessao.previsao(list(self.e["medida"].values())), "",
                 "## Prova", "```text", prova, "```"]
        if ramos:
            texto += ["", "## Tentativas guardadas", *[f"* `{r}`" for r in ramos]]
        (self.raiz / "entrega" / "RESULTADO.md").write_text("\n".join(texto) + "\n", encoding="utf-8")
        self.salvar("Checklist final e resultado")
        self.e["verde"], self.e["fim"] = self.cabeca(), motivo
        self.gravar()
        self.diz("Pronto. Abra entrega/RESULTADO.md")
        self.avisar(NOME, "Terminei! Abra a pasta entrega e leia RESULTADO.md", abrir=self.raiz / "entrega" / "RESULTADO.md")
        return False

    # ---------- começo

    def preparar_repositorio(self) -> None:
        if not (self.raiz / ".git").exists():
            self.git("init", "-q")
        if not self.git("rev-parse", "--verify", "-q", "HEAD", falha_ok=True):
            self.git("checkout", "-q", "-B", "main")
            self.git("add", "-A")
            self.git("commit", "-q", "-m", "Projeto como o dono entregou")
        if self.git("rev-parse", "--abbrev-ref", "HEAD") != RAMO:
            self.salvar("Mudanças que estavam sem salvar antes do piloto")
            existe = self.git("rev-parse", "--verify", "-q", RAMO, falha_ok=True)
            self.git("checkout", "-q", RAMO) if existe else self.git("checkout", "-q", "-b", RAMO)
        self.salvar("Mudanças do dono antes de o piloto começar")

    def retomar(self) -> None:
        """Nova partida: cada IA volta a contar até 90%, e o que o dono mudou entra na conta."""
        self.preparar_repositorio()
        self.e["inicio"] = self.agora()  # o prazo é de cada partida: pausar 2 semanas não encerra nada
        if self.e.pop("fim", None):  # semana nova: o que travou ganha outra chance
            for i in self.e["issues"].values():
                i["segunda"] = False
        for d in self.e["ias"].values():
            for chave in ("cumpriu", "desligada", "bloqueada_ate"):
                d.pop(chave, None)
        certo, saida = self.provar()
        self.salvar("Formatação automática")
        if certo or not self.e["verde"]:
            self.e["verde"] = self.cabeca()
        if not certo and not self.e["tarefa"]:
            self.e["tarefa"] = self.nova("00", "CORRIGIR", texto="Deixar a prova verde antes de começar")
            self.e["tarefa"].update(falhas=1, saida=saida)
        self.gravar()

    def ensaio(self) -> bool:
        """Cada IA cria um arquivo e responde. Prova login, permissão e leitura do limite, antes de você sair."""
        vivas = viram_studio = 0
        for nome in ias.NOMES:
            alvo = self.auto / f"ensaio_{nome}.txt"
            alvo.unlink(missing_ok=True)
            t = self.rodar(nome, 1, f"Crie o arquivo .auto/ensaio_{nome}.txt com a palavra OK, rode python3 scripts/conferir.py "
                           "e responda só OK. Se você tiver ferramentas do Roblox Studio, chame list_roblox_studios e escreva "
                           "na segunda linha desse arquivo: STUDIO: e os nomes dos jogos abertos. Não mude mais nada.", self.raiz, 600)
            self.anotar(nome, t)
            if t.sem_resposta or not alvo.exists():
                self.diz(f"❌ {nome}: {t.erro[:200] or 'respondeu, mas não conseguiu criar arquivo'}")
                continue
            vivas += 1
            d = self.e["ias"][nome]
            leitura = f"semana em {d['semana']:.0f}%" if "semana" in d else "SEM leitura do limite: vai parar só quando o plano recusar"
            studio = re.search(r"STUDIO:\s*(\S.*)", alvo.read_text(encoding="utf-8", errors="replace"))
            viram_studio += bool(studio)
            self.diz(f"✅ {nome}: pronto, {leitura}" + (f", vê o Studio ({studio[1].strip()[:60]})" if studio else ""))
        if vivas and not viram_studio:
            self.diz("⚠️ Nenhuma IA viu o Studio. Elas constroem assim mesmo, mas sem jogar. "
                     "Para ligar: feche aqui, faça os 3 cliques do Studio e abra o INICIAR de novo.")
        self.gravar()
        return vivas > 0

    def voar(self) -> None:
        erros = 0
        while True:
            pc.manter_acordado()
            try:
                if not self.passo():
                    return
                erros = 0
            except KeyboardInterrupt:
                self.diz("Você parou o piloto. Está tudo salvo: abra o INICIAR para continuar.")
                self.gravar()
                return
            except Exception:  # noqa: BLE001  um erro do piloto não pode parar dias de trabalho
                erros += 1
                with (self.auto / "erros.log").open("a", encoding="utf-8") as f:
                    f.write(f"{hora(self.agora())}\n{traceback.format_exc()}\n")
                self.diz(f"Erro no piloto ({erros} de 5). Detalhe em .auto/erros.log")
                if erros >= 5:
                    self.avisar(NOME, "O piloto parou por erro repetido. Mande o arquivo .auto/erros.log para o Claude.")
                    return
                self.dormir(60 * erros)


def main() -> int:
    acao = sys.argv[1] if len(sys.argv) > 1 else "voar"
    p = Piloto()
    if acao == "estado":
        p.andamento()
        print(p.ler("entrega/ANDAMENTO.md"))
        return 0
    if not pc.trancar(p.auto / "piloto.trava"):
        print("O piloto já está rodando em outra janela.")
        return 1
    if not pc.preparar(RAIZ, p.diz):
        return 1
    pc.guiar_studio(p.auto, NOME)
    p.preparar_repositorio()
    if not p.ensaio():
        print("\nNenhuma IA respondeu. Corrija o que aparece acima e abra de novo.")
        return 1
    if acao == "ensaio":
        return 0
    (RAIZ / "PARAR").unlink(missing_ok=True)
    p.retomar()
    p.montar()
    p.diz("Pode sair. Eu sigo sozinho e aviso quando terminar.")
    p.voar()
    return 0


if __name__ == "__main__":
    os.chdir(RAIZ)
    sys.exit(main())
