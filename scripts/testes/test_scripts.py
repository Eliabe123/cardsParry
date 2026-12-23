"""Testes dos scripts: python3 -m unittest discover -s scripts/testes"""

import re
import sys
import tempfile
import unittest
from datetime import datetime, timedelta, timezone
from pathlib import Path
from unittest import mock

RAIZ = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(RAIZ / "scripts"))

import combat_sim  # noqa: E402
import coop_sim  # noqa: E402
import sessao  # noqa: E402

AGORA = datetime(2026, 12, 22, 12, 0, tzinfo=timezone.utc)
CONFIG = (RAIZ / "src/shared/Configs/BalanceConfig.luau").read_text(encoding="utf-8")


def semana(pct: float, dias_para_renovar: float) -> dict:
    return {"pct": pct, "renova": (AGORA + timedelta(days=dias_para_renovar)).timestamp()}


class Ritmo(unittest.TestCase):
    def modo(self, pct, dias):
        return sessao.ritmo(semana(pct, dias), AGORA)["modo"]

    def test_metade_da_semana(self):
        self.assertEqual(self.modo(46, 3.5), "PADRÃO")
        self.assertEqual(self.modo(70, 3.5), "ECONÔMICO")
        self.assertEqual(self.modo(20, 3.5), "FORTE")

    def test_comeco_da_semana_nao_da_alarme_falso(self):
        self.assertEqual(self.modo(0, 7), "PADRÃO")
        self.assertEqual(self.modo(10, 6.9), "PADRÃO")

    def test_no_alvo_fecha_mesmo_no_ultimo_dia(self):
        self.assertEqual(self.modo(92, 0.2), "FECHAR")

    def test_quota_de_hoje_leva_ate_o_alvo_no_ultimo_dia(self):
        self.assertAlmostEqual(sessao.ritmo(semana(80, 0.5), AGORA)["hoje"], 10)

    def test_quem_renova_antes_joga_antes(self):
        leituras = {"CLAUDE": {"semana": semana(10, 5)}, "CODEX": {"semana": semana(60, 1)}}
        with mock.patch.object(sessao, "uso_real", lambda nome, _: leituras[nome]):
            self.assertIn("COMEÇAR POR: CODEX", sessao.quem_joga([], AGORA))
        leituras["CODEX"]["semana"] = semana(95, 1)
        with mock.patch.object(sessao, "uso_real", lambda nome, _: leituras[nome]):
            self.assertEqual(sessao.quem_joga([], AGORA), "COMEÇAR POR: CLAUDE.")

    def test_leitura_velha_vira_zero_depois_de_renovar(self):
        velha = [{"ia": "CODEX", "semana": 88, "semana_renova": (AGORA - timedelta(days=1)).timestamp()}]
        with mock.patch.object(sessao, "uso_real", lambda *_: {}):
            atual = sessao.semana_atual(velha, "CODEX", AGORA)
        self.assertEqual(atual["pct"], 0)
        self.assertAlmostEqual(atual["renova"], (AGORA + timedelta(days=6)).timestamp())


class Medicao(unittest.TestCase):
    def test_gasto_por_issue_e_janelas_na_semana(self):
        s = {"ia": "CLAUDE"}
        for janela, sem in ((10, 1), (60, 7), (5, 8)):  # 60 -> 5: a janela renovou
            sessao.anotar_uso(s, {"janela": {"pct": janela}, "semana": {"pct": sem, "renova": 1}}, "06")
        self.assertEqual(s["issues"], {"06": 55})
        self.assertEqual((s["gasto_janela"], s["gasto_semana"]), (55, 7))
        self.assertAlmostEqual(sessao.janelas_na_semana([s], "CLAUDE"), 55 / 7)

    def test_reset_no_meio_da_semana_nao_estraga_a_conta(self):
        s = {"ia": "CLAUDE"}
        sessao.anotar_uso(s, {"janela": {"pct": 50}, "semana": {"pct": 80, "renova": 1}})
        sessao.anotar_uso(s, {"janela": {"pct": 2}, "semana": {"pct": 1, "renova": 1}}, "07")
        self.assertNotIn("gasto_semana", s)

    def test_turno_completo_com_leitura_manual(self):
        with tempfile.TemporaryDirectory() as pasta, mock.patch.object(
            sessao, "ARQUIVO", Path(pasta) / "sessoes.json"
        ), mock.patch.object(sessao, "uso_real", lambda *_: {}):
            sessao.executar(["inicio", "CODEX"], AGORA)
            texto = sessao.executar(["semana", "CLAUDE", "40", "2026-12-25 09:00+00:00"], AGORA)
            self.assertIn("RITMO CLAUDE: semana em 40%", texto)
            texto = sessao.executar(["passo", "43"], AGORA + timedelta(minutes=20))
            self.assertIn("RITMO CODEX: sem leitura", texto)
            self.assertIn("Bastão livre", sessao.executar(["fim", "dono"], AGORA + timedelta(minutes=30)))
            with self.assertRaises(SystemExit):
                sessao.executar(["semana", "CLAUDE", "140", "2026-12-25 09:00+00:00"], AGORA)

    def test_previsao_so_com_tres_issues(self):
        prontas = "".join(f"### Issue #{n} ✅ — x\n" for n in ("01", "43", "04"))
        tabela = "| #01 | M | a |\n| #43 | M | a |\n| #04 | G | a |\n| #06 | G | a |\n"
        gasto = [{"ia": "CLAUDE", "issues": {"01": 100, "43": 200, "04": 500}}]
        with tempfile.TemporaryDirectory() as pasta:
            r, t = Path(pasta) / "r.md", Path(pasta) / "t.md"
            r.write_text(prontas, encoding="utf-8")
            t.write_text(tabela, encoding="utf-8")
            with mock.patch.object(sessao, "ROADMAP", r), mock.patch.object(sessao, "TAMANHOS", t):
                self.assertIn("1.0 janela(s) por ponto. Faltam 4 pontos", sessao.previsao(gasto))
                self.assertIn("A partir de 3", sessao.previsao([]))


class ConfigIgualAoSimulador(unittest.TestCase):
    def numero(self, nome):
        return float(re.search(rf"\b{nome} = ([\d.]+)", CONFIG)[1])

    def test_inimigos(self):
        for chave, nome in (("CommonMob", "Mob comum"), ("Boss1", "Boss 1"), ("Boss2", "Boss 2"), ("Boss3", "Boss 3")):
            m = re.search(rf"{chave} = \{{([^}}]*)\}}", CONFIG)[1]
            c = {k: float(v) for k, v in re.findall(r"(\w+) = ([\d.]+)", m)}
            r = combat_sim.ENEMIES[nome][0]
            self.assertEqual(
                (c["HP"], c["Posture"], c["HitDamage"], c["MinHits"], c["MaxHits"], c["Feint"]),
                (r.boss_hp, r.posture, r.hit_damage, min(r.combos), max(r.combos), r.feint), nome)

    def test_coop(self):
        self.assertAlmostEqual(coop_sim.HP_SCALE[4], 1 + 3 * self.numero("HPPerExtraPlayer"))
        self.assertEqual(coop_sim.REVIVE_HP, self.numero("ReviveHPFraction"))
        self.assertEqual(coop_sim.COUNTER_BONUS, self.numero("GroupCounterBonusPerExtra"))


if __name__ == "__main__":
    unittest.main()
