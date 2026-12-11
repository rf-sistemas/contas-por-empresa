#!/usr/bin/env python3
"""Testes da guarda de publicação (rodam no GitHub Actions e localmente: python3 test_guarda.py)."""
import os, subprocess, sys, tempfile, unittest
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import guarda


def html(v, base=None):
    b = f'<meta name="rf-base" content="v{base}">' if base is not None else ""
    return f'<!DOCTYPE html><html><head><meta name="rf-versao" content="v{v}">{b}</head><body>tela v{v}</body></html>'


class Regras(unittest.TestCase):
    def test_1_publicacao_normal(self):
        self.assertEqual(guarda.checar(html(494), html(495, 494)), [])

    def test_2_copia_velha_por_cima(self):
        p = guarda.checar(html(495, 494), html(496, 494))
        self.assertTrue(any("partir da v494" in x for x in p), p)

    def test_3_numero_repetido(self):
        p = guarda.checar(html(495, 494), html(495, 494))
        self.assertTrue(any("não é a seguinte" in x for x in p), p)

    def test_4_pulou_numero(self):
        p = guarda.checar(html(495, 494), html(497, 495))
        self.assertTrue(any("não é a seguinte" in x for x in p), p)

    def test_5_sem_rf_base(self):
        p = guarda.checar(html(494), html(495))
        self.assertTrue(any("não declara" in x for x in p), p)

    def test_6_versao_antiga_sem_regra_base(self):
        self.assertEqual(guarda.checar(html(493), html(494)), [])


class Historico(unittest.TestCase):
    """Simula o repositório e os pushes de verdade."""
    def setUp(self):
        self.d = tempfile.mkdtemp()
        self.g("init", "-q", "-b", "main")
        self.g("config", "user.email", "t@t"); self.g("config", "user.name", "t")
        self.commit(html(8), "NAF v8", arq="nafs/index.html")
        self.base = self.commit(html(494), "CPE v494")

    def g(self, *a):
        return subprocess.run(["git", *a], cwd=self.d, capture_output=True, text=True, check=True).stdout.strip()

    def commit(self, conteudo, msg, arq="index.html"):
        os.makedirs(os.path.dirname(os.path.join(self.d, arq)), exist_ok=True)
        with open(os.path.join(self.d, arq), "w") as f: f.write(conteudo)
        self.g("add", arq); self.g("commit", "-q", "-m", msg)
        return self.g("rev-parse", "HEAD")

    def verificar(self, antes, depois, forcado=False):
        cwd = os.getcwd(); os.chdir(self.d)
        try:
            return guarda.verificar(antes, depois, forcado)
        finally:
            os.chdir(cwd)

    def test_7_push_bom(self):
        a = self.commit(html(495, 494), "CPE v495")
        p, voltar = self.verificar(self.base, a)
        self.assertEqual(p, []); self.assertEqual(voltar, {})

    def test_8_sobrescrita_por_conversa_paralela(self):
        a = self.commit(html(495, 494), "CPE v495 (conversa A)")
        b = self.commit(html(496, 494), "CPE v496 (conversa B, feita sobre a v494)")
        p, voltar = self.verificar(a, b)
        self.assertTrue(p); self.assertEqual(voltar, {"index.html": a})

    def test_9_so_outros_arquivos(self):
        a = self.commit("documentação", "doc", arq="PUBLICACAO.md")
        p, _ = self.verificar(self.base, a)
        self.assertEqual(p, [])

    def test_10_push_forcado(self):
        p, voltar = self.verificar(self.base, self.base, forcado=True)
        self.assertTrue(p); self.assertEqual(voltar["index.html"], self.base)

    def test_11_commit_de_correcao_da_guarda_passa(self):
        ruim = self.commit(html(499, 410), "publicação errada")
        p1, voltar = self.verificar(self.base, ruim)
        self.assertTrue(p1); self.assertEqual(voltar, {"index.html": self.base})
        volta = self.commit(html(494), "[guarda] volta o index.html para a v494")
        p2, _ = self.verificar(ruim, volta)
        self.assertEqual(p2, [])


    def test_12_nafs_publica_sem_mexer_no_mr(self):
        a = self.commit(html(9, 8), "NAF v9", arq="nafs/index.html")
        p, voltar = self.verificar(self.base, a)
        self.assertEqual(p, []); self.assertEqual(voltar, {})

    def test_13_nafs_copia_velha_so_volta_a_nafs(self):
        a = self.commit(html(9, 8), "NAF v9", arq="nafs/index.html")
        b = self.commit(html(495, 494), "CPE v495")
        c = self.commit(html(10, 8), "NAF v10 feita sobre a v8", arq="nafs/index.html")
        p, voltar = self.verificar(self.base, c)
        self.assertTrue(any("NAF" in x for x in p), p)
        self.assertEqual(voltar, {"nafs/index.html": b})   # o MR (CPE v495) não é tocado

    def test_14_mr_errado_nao_derruba_a_nafs(self):
        a = self.commit(html(497, 494), "CPE errada")
        b = self.commit(html(9, 8), "NAF v9", arq="nafs/index.html")
        p, voltar = self.verificar(self.base, b)
        self.assertEqual(list(voltar), ["index.html"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
