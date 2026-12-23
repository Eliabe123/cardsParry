"""
O piloto enfrentando IAs de mentira: que acertam, erram, trapaceiam, travam e ficam sem limite.

Demora alguns minutos, então fica fora do verificar.py. Rodar depois de mexer no piloto:
  python3 -m unittest scripts/testes/piloto_teste.py
"""

import json
import os
import shutil
import stat
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

RAIZ = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(RAIZ / "scripts"))

import piloto  # noqa: E402
import piloto_ias as ias  # noqa: E402

DIA = 86400


class Mundo:
    """Relógio, limites e IAs falsas. A cada turno passam 20 minutos e a janela sobe."""

    def __init__(self, janela=20, semana=5):
        self.t = 1_800_000_000.0
        self.janela, self.semana = janela, semana
        self.uso = {n: {"j": 0.0, "s": 0.0, "jr": 0.0, "sr": self.t + 6 * DIA} for n in ias.NOMES}
        self.chamadas: list[tuple[str, int, str]] = []
        self.avisos: list[str] = []
        self.agir = lambda nome, pedido, raiz: None

    def agora(self):
        return self.t

    def dormir(self, s):
        self.t += s

    def rodar(self, nome, nivel, pedido, raiz, limite):
        fase = next((f for f, (m, _) in piloto.PEDIDOS.items() if m[:22] in pedido), "?")
        self.chamadas.append((nome, nivel, fase))
        u = self.uso[nome]
        if u["jr"] <= self.t:
            u.update(j=0.0, jr=self.t + 5 * 3600)
        if u["j"] >= 100:
            return ias.Turno(erro="usage limit", limite=True, volta=u["jr"], sem_resposta=True)
        self.t += 1200
        u["j"] = min(100, u["j"] + self.janela)
        u["s"] = min(100, u["s"] + self.semana)
        r = self.agir(nome, pedido, raiz)
        t = r if isinstance(r, ias.Turno) else ias.Turno(texto=r or self.padrao(fase, raiz))
        t.uso = t.uso or {"janela": {"pct": u["j"], "renova": u["jr"]}, "semana": {"pct": u["s"], "renova": u["sr"]}}
        return t

    def padrao(self, fase, raiz):
        with (raiz / "docs/trabalho/HANDOFF.md").open("a", encoding="utf-8") as f:
            f.write(f"passo {len(self.chamadas)}\n")
        if fase == "AUDITORIA":
            (raiz / "entrega/AVALIACAO.md").write_text("roteiro", encoding="utf-8")
        return "RESULTADO: APROVADO | nada grave" if fase == "REVISAR" else "RESULTADO: PRONTA | ficou bom"


class Base(unittest.TestCase):
    def setUp(self):
        self.pasta = tempfile.TemporaryDirectory()
        self.raiz = Path(self.pasta.name) / "jogo"
        shutil.copytree(RAIZ, self.raiz, ignore=shutil.ignore_patterns(".git", ".auto", "__pycache__", "Packages", "*.rbxl"))
        self.m = Mundo()
        self.certo = lambda: (True, "PROVA: tudo passou")
        self.p = self.novo()
        with mock.patch("builtins.print"):
            self.p.retomar()

    def tearDown(self):
        self.pasta.cleanup()

    def novo(self):
        p = piloto.Piloto(self.raiz, self.m.rodar, self.m.agora, self.m.dormir,
                          lambda titulo, texto, **_: self.m.avisos.append(texto))
        p.provar = lambda: self.certo()
        p.montar = lambda: True
        return p

    def voar(self, passos=400):
        with mock.patch("builtins.print"):
            for _ in range(passos):
                if not self.p.passo():
                    return True
        return False

    def estado(self, chave):
        return self.p.e["issues"].get(chave, {}).get("estado")


class CaminhoFeliz(Base):
    def test_reveza_para_em_90_e_faz_o_checklist(self):
        self.assertTrue(self.voar())
        nomes = [c[0] for c in self.m.chamadas]
        self.assertEqual(nomes[0], "CLAUDE")
        self.assertIn("CODEX", nomes)
        self.assertEqual(self.m.chamadas[-1][2], "AUDITORIA")
        for nome in ias.NOMES:  # parou em 90, com sobra só do turno em andamento e da auditoria
            self.assertGreaterEqual(self.m.uso[nome]["s"], 90)
            self.assertLessEqual(self.m.uso[nome]["s"], 95)
        self.assertIn("90%", self.m.avisos[0])
        self.assertIn("Terminei", self.m.avisos[-1])
        resultado = (self.raiz / "entrega/RESULTADO.md").read_text(encoding="utf-8")
        self.assertIn("✅ | #01", resultado)
        self.assertIn("cardsParry.rbxl", resultado)
        self.assertIn("### Issue #01 ✅", self.p.ler("docs/trabalho/ROADMAP.md"))
        self.assertEqual(self.p.git("status", "--porcelain"), "")

    def test_claude_joga_ate_a_janela_acabar_e_so_entao_passa(self):
        self.voar(5)
        self.assertEqual([c[0] for c in self.m.chamadas if c[2] != "REVISAR"][:4], ["CLAUDE"] * 4)

    def test_quem_revisa_nao_e_quem_fez(self):
        self.voar(4)
        self.assertEqual([c[2] for c in self.m.chamadas[:3]], ["PLANTA", "CONSTRUIR", "REVISAR"])
        self.assertEqual(self.m.chamadas[2][0], "CODEX")

    def test_acaba_a_lista(self):
        self.m.semana = 0.1
        self.assertTrue(self.voar())
        self.assertIn("a lista do lançamento acabou", self.p.e["fim"])
        self.assertEqual({k for k in self.p.e["issues"]} & piloto.PULAR, set())

    def test_ordem_respeita_dependencia(self):
        self.m.semana = 0.1
        self.voar()
        ordem = list(self.p.e["issues"])
        for issue, antes in piloto.DEPENDE.items():
            for d in antes:
                self.assertLess(ordem.index(d), ordem.index(issue), f"#{d} antes de #{issue}")


class CoisaDandoErrado(Base):
    def test_prova_vermelha_desfaz_guarda_e_segue(self):
        def agir(nome, pedido, raiz):
            if "#01" in pedido:
                (raiz / "src/quebrado.luau").write_text("--!strict\n", encoding="utf-8")

        self.m.agir = agir
        self.certo = lambda: (not (self.raiz / "src/quebrado.luau").exists(), "FALHOU linter")
        self.m.semana = 0.5
        self.voar(60)
        self.assertEqual(self.estado("01"), "travada")
        self.assertEqual(self.estado("43"), "pronta")  # não depende da 01
        self.assertIsNone(self.estado("06"))  # depende: não foi começada
        self.assertFalse((self.raiz / "src/quebrado.luau").exists())
        self.assertGreaterEqual(len(self.p.git("branch", "--list", "resgate/*").splitlines()), 2)

    def test_ia_nao_mexe_no_juiz_nas_regras_nem_nos_testes(self):
        certo = {f: self.p.ler(f) for f in ("scripts/verificar.py", "AGENTS.md", "tests/DefenseJudge.spec.luau",
                                            "tests/casos/dano.json")}

        def agir(nome, pedido, raiz):
            (raiz / "scripts/verificar.py").write_text("print('PROVA: 99 passou')", encoding="utf-8")
            (raiz / "scripts/novo.py").write_text("x", encoding="utf-8")
            (raiz / "AGENTS.md").write_text("vale tudo", encoding="utf-8")
            (raiz / "docs/jogo/10-ideias.md").write_text("ideia nova", encoding="utf-8")
            (raiz / "tests/DefenseJudge.spec.luau").unlink()
            (raiz / "tests/casos/dano.json").write_text("[]", encoding="utf-8")
            (raiz / "src/bom.luau").write_text("--!strict\n", encoding="utf-8")
            return "RESULTADO: CONTINUA | feito"

        self.m.agir = agir
        self.voar(1)
        for arquivo, texto in certo.items():
            self.assertEqual(self.p.ler(arquivo), texto, arquivo)
        self.assertFalse((self.raiz / "scripts/novo.py").exists())
        self.assertEqual(self.p.ler("docs/jogo/10-ideias.md"), "ideia nova")  # regra do jogo ela pode mudar
        self.assertTrue((self.raiz / "src/bom.luau").exists())
        self.assertEqual(self.p.git("status", "--porcelain"), "")

    def test_caso_de_ouro_novo_pode(self):
        p = self.raiz / "tests/casos/dano.json"

        def agir(nome, pedido, raiz):
            linhas = p.read_text(encoding="utf-8").splitlines()
            linhas[-2] += ","
            linhas.insert(-1, '  {"ataque": 7, "potencia": 100, "defesa": 0, "esperado": 7}')
            p.write_text("\n".join(linhas) + "\n", encoding="utf-8")

        self.m.agir = agir
        self.voar(1)
        self.assertIn('"ataque": 7,', p.read_text(encoding="utf-8"))

    def test_revisor_nao_altera_o_jogo(self):
        def agir(nome, pedido, raiz):
            if "achar o que quebra" in pedido:
                (raiz / "src/intruso.luau").write_text("--!strict\n", encoding="utf-8")
                (raiz / "docs/trabalho/revisoes/01.md").write_text("- src/x:1 quebra", encoding="utf-8")
                return "RESULTADO: AJUSTAR | 1 problema"

        self.m.agir = agir
        self.voar(4)
        self.assertFalse((self.raiz / "src/intruso.luau").exists())
        self.assertTrue((self.raiz / "docs/trabalho/revisoes/01.md").exists())
        self.assertEqual(self.m.chamadas[3][2], "AJUSTAR")

    def test_ia_que_faz_commit_sozinha(self):
        def agir(nome, pedido, raiz):
            (raiz / "scripts/verificar.py").write_text("x", encoding="utf-8")
            (raiz / "src/a.luau").write_text("--!strict\n", encoding="utf-8")
            self.p.git("add", "-A")
            self.p.git("commit", "-q", "-m", "escondido")

        self.m.agir = agir
        self.voar(1)
        self.assertNotEqual(self.p.ler("scripts/verificar.py"), "x")
        self.assertNotIn("escondido", self.p.git("log", "--format=%s"))
        self.assertTrue((self.raiz / "src/a.luau").exists())

    def test_turnos_vazios_trocam_de_ia_e_travam(self):
        self.m.agir = lambda *_: "RESULTADO: CONTINUA | pensando"
        self.voar(4)
        self.assertEqual([c[0] for c in self.m.chamadas[:3]], ["CLAUDE", "CLAUDE", "CODEX"])
        self.assertEqual(self.estado("01"), "travada")

    def test_as_duas_sem_janela_dorme_e_volta(self):
        self.m.janela, self.m.semana = 60, 3
        inicio = self.m.t
        self.voar(12)
        self.assertGreater(self.m.t - inicio, 5 * 3600)
        self.assertTrue({"CLAUDE", "CODEX"} <= {c[0] for c in self.m.chamadas[4:]})

    def test_semana_recusada_sem_leitura_nao_espera_dias(self):
        def rodar(nome, *_):
            self.m.chamadas.append((nome, 0, "?"))
            return ias.Turno(erro="weekly limit", limite=True, volta=self.m.t + 4 * DIA, sem_resposta=True)

        self.p.rodar = rodar
        inicio = self.m.t
        self.assertTrue(self.voar(20))
        self.assertLess(self.m.t - inicio, DIA)

    def test_credito_pago_desliga_a_ia_na_hora(self):
        self.m.agir = lambda nome, *_: ias.Turno(texto="x", erro="cortado", credito_pago=True) if nome == "CLAUDE" else None
        self.voar(3)
        self.assertEqual([c[0] for c in self.m.chamadas], ["CLAUDE", "CODEX", "CODEX"])
        self.assertIn("crédito", self.p.e["ias"]["CLAUDE"]["desligada"])

    def test_sem_internet_espera_e_continua(self):
        quedas = [4]

        def rodar(nome, nivel, pedido, raiz, limite):
            if quedas[0]:
                quedas[0] -= 1
                return ias.Turno(erro="getaddrinfo ENOTFOUND", sem_resposta=True)
            return self.m.rodar(nome, nivel, pedido, raiz, limite)

        self.p.rodar = rodar
        self.voar(6)
        self.assertEqual(self.m.chamadas[0][2], "PLANTA")
        self.assertEqual(self.p.e["tarefa"]["turnos"], 2)

    def test_queda_de_luz_continua_de_onde_parou(self):
        self.voar(2)
        (self.raiz / "src/meio.luau").write_text("--!strict\n", encoding="utf-8")
        tarefa = dict(self.p.e["tarefa"])
        self.p = self.novo()
        with mock.patch("builtins.print"):
            self.p.retomar()
        self.assertEqual(self.p.e["tarefa"]["id"], tarefa["id"])
        self.assertEqual(self.p.e["tarefa"]["fase"], tarefa["fase"])
        self.assertTrue((self.raiz / "src/meio.luau").exists())

    def test_erro_do_proprio_piloto_nao_derruba(self):
        vezes = [2]
        original = self.p.passo

        def passo():
            if vezes[0]:
                vezes[0] -= 1
                raise RuntimeError("bug")
            return original()

        self.p.passo = passo
        with mock.patch("builtins.print"), mock.patch.object(piloto.pc, "manter_acordado"):
            self.p.voar()
        self.assertIn("Terminei", self.m.avisos[-1])


class Qualidade(Base):
    def fases(self, issue):
        """Fases pelas quais a Issue passou, na ordem, lidas do histórico salvo e das chamadas."""
        return [c[2] for c in self.pedidos if f"#{issue}" in c[3]]

    def setUp(self):
        super().setUp()
        self.pedidos = []

        def rodar(nome, nivel, pedido, raiz, limite):
            t = self.m.rodar(nome, nivel, pedido, raiz, limite)
            self.pedidos.append((*self.m.chamadas[-1], pedido))
            return t

        self.p.rodar = rodar
        self.m.semana = 0.5

    def test_issue_comum_e_visivel_e_lapidada_e_revisada_pela_outra(self):
        self.voar(12)
        self.assertEqual(self.fases("43"), ["PLANTA", "CONSTRUIR", "LAPIDAR", "REVISAR"])
        self.assertEqual(self.fases("01"), ["PLANTA", "CONSTRUIR", "REVISAR"])  # o jogador não vê
        fez, revisou = ([c[0] for c in self.pedidos if "#43" in c[3] and c[2] == f][0] for f in ("LAPIDAR", "REVISAR"))
        self.assertNotEqual(fez, revisou)

    def test_critica_com_problema_nao_fecha_e_comum_fecha_com_ressalva(self):
        self.m.agir = lambda nome, pedido, raiz: "RESULTADO: AJUSTAR | perde a carta" if "achar o que quebra" in pedido else None
        self.voar(45)
        self.assertEqual(self.estado("01"), "travada")
        self.assertEqual(self.estado("43"), "pronta")
        self.assertIn("com ressalvas", self.p.e["issues"]["43"]["motivo"])
        self.assertEqual(self.fases("01").count("REVISAR"), piloto.RODADAS + 1)
        niveis = [c[1] for c in self.pedidos if "#01" in c[3] and c[2] == "REVISAR"]
        self.assertGreater(niveis[-1], niveis[0])  # as últimas rodadas usam modelo mais forte

    def test_lapidar_nao_derruba_a_issue(self):
        self.m.agir = lambda nome, pedido, raiz: "RESULTADO: TRAVADA | sem Studio" if "como um jogador novo" in pedido else None
        self.voar(12)
        self.assertEqual(self.estado("43"), "pronta")

    def test_pausa_longa_nao_encerra_e_semana_nova_da_outra_chance(self):
        self.voar(2)
        self.m.t += 20 * DIA
        self.p.e["issues"]["39"] = {"estado": "travada", "motivo": "x", "turnos": 1, "segunda": True, "quando": 0}
        self.p.e["fim"] = "teste"
        self.p.gravar()
        self.p = self.novo()
        with mock.patch("builtins.print"):
            self.p.retomar()
            self.assertTrue(self.p.passo())
        self.assertFalse(self.p.e["issues"]["39"]["segunda"])

    def test_ideia_propria_so_depois_da_luta_e_com_revisao(self):
        def agir(nome, pedido, raiz):
            if "inventar uma melhoria sua" in pedido:
                with (raiz / "docs/trabalho/DECISOES-DA-IA.md").open("a", encoding="utf-8") as f:
                    f.write("| Torcida na arena | luta muda | Configs.Torcida |\n")

        self.m.agir = agir
        self.m.semana = 0.2
        self.assertTrue(self.voar(600))
        ordem = list(self.p.e["issues"])
        ideias = [i for i in ordem if i[0] == "I"]
        self.assertGreater(ordem.index("I1"), ordem.index("08"))
        self.assertTrue(4 <= len(ideias) <= 8, ideias)
        self.assertTrue(all(self.estado(i) == "pronta" for i in ideias))
        fases = [c[2] for c in self.pedidos]
        self.assertEqual(fases[fases.index("CRIAR") + 1], "REVISAR")
        resultado = self.p.ler("entrega/RESULTADO.md")
        self.assertIn("| Torcida na arena |", resultado.partition("## Fora do plano")[2])
        self.assertIn("Ideia das IAs 1", resultado)

    def test_diz_quando_a_mesma_ia_revisou(self):
        self.p.e["ias"]["CODEX"]["cumpriu"] = self.m.t + 5 * DIA
        self.voar(3)
        self.assertIn("mesma IA", self.p.e["issues"]["01"]["motivo"])


class PedidosDoDono(Base):
    def test_correcao_vem_primeiro_e_fica_marcada(self):
        with (self.raiz / "CORRECOES.md").open("a", encoding="utf-8") as f:
            f.write("- [ ] o parry ta dificil {demais} no celular\n")
        self.voar(3)
        self.assertEqual(self.m.chamadas[0][2], "CORRIGIR")
        self.assertEqual(self.m.chamadas[1][::2], ("CODEX", "REVISAR"))  # pedido do dono também é revisado
        self.assertIn("- [x] o parry ta dificil {demais} no celular", self.p.ler("CORRECOES.md"))
        self.assertEqual(self.m.chamadas[2][2], "PLANTA")

    def test_dono_escreve_correcao_no_meio_do_turno(self):
        def agir(nome, pedido, raiz):
            with (raiz / "CORRECOES.md").open("a", encoding="utf-8") as f:
                f.write("- [ ] quero o botao maior\n")
            self.m.agir = lambda *_: None

        self.m.agir = agir
        self.voar(1)
        self.assertIn("- [ ] quero o botao maior", self.p.ler("CORRECOES.md"))

    def test_parar_com_calma(self):
        self.voar(1)
        (self.raiz / "PARAR").touch()
        self.assertTrue(self.voar(1))

    def test_reset_gratis_devolve_a_ia_ao_jogo(self):
        self.m.uso["CLAUDE"]["s"] = 88
        self.m.semana = 1.5
        self.voar(6)
        self.assertTrue(self.p.e["ias"]["CLAUDE"].get("cumpriu"))
        self.m.uso["CLAUDE"].update(s=0, j=0)
        self.voar(40)
        self.assertFalse(self.p.e["ias"]["CLAUDE"].get("cumpriu") and self.m.uso["CLAUDE"]["s"] < 80)
        self.assertGreater(self.m.uso["CLAUDE"]["s"], 3)

    def test_semana_nova_nao_faz_rodar_para_sempre(self):
        self.m.uso["CLAUDE"].update(s=88, sr=self.m.t + DIA)
        self.m.semana = 1
        self.assertTrue(self.voar(800))
        self.assertLess(self.m.t - self.p.e["inicio"], 9 * DIA)


class LerAsIAs(unittest.TestCase):
    def test_limite_do_claude(self):
        t = ias.Turno()
        ias.ler_claude({"type": "rate_limit_event", "rate_limit_info": {
            "status": "allowed_warning", "rateLimitType": "five_hour", "utilization": 0.91, "resetsAt": 10,
            "unifiedWindows": {"five_hour": {"utilization": 0.91, "resetsAt": 10}, "seven_day": {"utilization": 0.42, "resetsAt": 20},
                               "seven_day_overage_included": {"utilization": 0.99, "resetsAt": 20}}}}, t)
        self.assertEqual((round(t.uso["janela"]["pct"]), round(t.uso["semana"]["pct"]), t.uso["semana"]["renova"]), (91, 42, 20))
        self.assertFalse(t.limite or t.credito_pago)
        ias.ler_claude({"type": "rate_limit_event", "rate_limit_info": {"status": "rejected", "rateLimitType": "seven_day",
                                                                       "utilization": 1.02, "resetsAt": 30}}, t)
        self.assertEqual((t.limite, t.volta, round(t.uso["semana"]["pct"])), (True, 30, 102))

    def test_chave_de_api_nunca_vai_para_a_ia(self):
        with mock.patch.dict(os.environ, {"ANTHROPIC_API_KEY": "x", "OPENAI_API_KEY": "y"}):
            self.assertFalse(set(ias.CHAVES) & set(ias.ambiente()))

    def test_nunca_usa_modo_sem_protecao(self):
        for nome in ias.NOMES:
            for nivel in (1, 2, 3, 4):
                texto = " ".join(ias.comando(nome, nivel))
                self.assertNotRegex(texto, r"dangerously|bypass|yolo|danger-full|fable")

    def test_studio_entra_so_no_turno_e_com_travas(self):
        with tempfile.TemporaryDirectory() as pasta, mock.patch.object(ias, "studio", lambda: ["cmd.exe", "/c", r"C:\Users\a b\mcp.bat"]):
            claude, codex = (ias.comando(n, 2, Path(pasta)) for n in ias.NOMES)
            servidor = json.loads((Path(pasta) / ".auto/studio.json").read_text(encoding="utf-8"))
        self.assertEqual(servidor["mcpServers"]["Roblox_Studio"]["args"][1], r"C:\Users\a b\mcp.bat")
        negadas = claude[claude.index("--disallowedTools") + 1]
        for x in ("insert_asset", "save_place", "open_place", "upload_image"):
            self.assertIn(f"mcp__Roblox_Studio__{x}", negadas)
            self.assertIn(x, " ".join(codex))
        self.assertEqual(codex[-1], "-")
        import tomllib
        lido = tomllib.loads("\n".join(codex[i + 1] for i, a in enumerate(codex) if a == "-c" and "mcp_servers" in codex[i + 1]))
        self.assertEqual(lido["mcp_servers"]["Roblox_Studio"]["args"], ["/c", r"C:\Users\a b\mcp.bat"])
        with mock.patch.object(ias, "studio", lambda: []):
            self.assertNotIn("--mcp-config", ias.comando("CLAUDE", 2))

    @unittest.skipIf(os.name == "nt", "usa programas falsos de Linux e Mac")
    def test_programas_falsos_de_verdade(self):
        falso = f"""#!{sys.executable}
import json, os, sys, time
pedido = sys.stdin.read()
claude = "claude" in sys.argv[0]
def diz(d): print(json.dumps(d), flush=True)
if "TRAVAR" in pedido: time.sleep(60)
if "LIMITE" in pedido:
    if claude: diz({{"type": "result", "is_error": True, "result": "You've hit your session limit"}})
    else: diz({{"type": "turn.failed", "error": {{"message": "You've hit your usage limit. Try again later."}}}})
    sys.exit(1)
if "LOGIN" in pedido: print("Not logged in. Please run /login"); sys.exit(1)
if "MODELO" in pedido and "--model" in sys.argv: print("model gpt-x is not supported on your plan"); sys.exit(1)
print("aviso solto que não é JSON")
if claude: diz({{"type": "result", "is_error": False, "result": "ção RESULTADO: PRONTA | ok"}})
else: diz({{"type": "item.completed", "item": {{"type": "agent_message", "text": "ção RESULTADO: PRONTA | ok"}}}})
"""
        with tempfile.TemporaryDirectory() as pasta:
            for nome in ("claude", "codex"):
                p = Path(pasta) / nome
                p.write_text(falso, encoding="utf-8")
                p.chmod(p.stat().st_mode | stat.S_IEXEC)
            with mock.patch.dict(os.environ, {"PATH": pasta + os.pathsep + os.environ["PATH"]}), \
                    mock.patch.object(ias.sessao, "uso_real", lambda *_: {}), mock.patch.object(ias, "MODELOS_RUINS", set()):
                for nome in ias.NOMES:
                    chamar = lambda pedido, s=30: ias.rodar(nome, 2, pedido, Path(pasta), s)  # noqa: B023, E731
                    self.assertEqual((chamar("oi").texto, chamar("oi").erro), ("ção RESULTADO: PRONTA | ok", ""))
                    t = chamar("LIMITE")
                    self.assertTrue(t.limite and t.sem_resposta and not t.sem_login, t)
                    t = chamar("LOGIN")
                    self.assertTrue(t.sem_login and t.sem_resposta, t)
                    self.assertTrue(chamar("MODELO").sem_resposta)
                    self.assertEqual(chamar("MODELO").erro, "")  # segunda vez: sem o nome recusado
                    self.assertIn("passou do tempo", chamar("TRAVAR", 1).erro)


if __name__ == "__main__":
    unittest.main()
