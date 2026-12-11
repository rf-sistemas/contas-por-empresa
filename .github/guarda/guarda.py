#!/usr/bin/env python3
"""Guarda de publicação do repositório contas-por-empresa (Fase 0 da Diretriz Geral do ecossistema MR, 11/12/2026).

O ramo main é o site no ar de DOIS sistemas, cada um com série de versão própria:
  index.html        -> CPE – Sistema MR   (regra rf-base a partir da CPE v495)
  nafs/index.html   -> NAF – Sistema NAFS (regra rf-base a partir da NAF v9)
Para cada commit que muda um desses arquivos:
  R1. a versão (meta rf-versao) daquele arquivo sobe exatamente +1;
  R2. a partir da versão de início, o arquivo declara de qual versão partiu (meta rf-base), e ela tem que ser
      a versão que estava no ar — quem partiu de cópia velha é barrado;
  R3. push forçado (reescrever o histórico do main) é proibido.
Em violação: SÓ o arquivo do sistema afetado volta para o último publicado válido (commit [guarda]); o outro
sistema não é tocado. Abre-se um aviso (issue). O commit barrado fica no histórico para ser refeito.

Uso:  guarda.py verificar <sha_antes> <sha_depois> [forcado]
      guarda.py checar-arquivo <arquivo> <versao_no_ar>    (antes de publicar, local)
"""
import json, re, subprocess, sys

SISTEMAS = {"index.html": ("CPE", 495), "nafs/index.html": ("NAF", 9)}
RX_V = re.compile(r'<meta name="rf-versao" content="v(\d+)">')
RX_B = re.compile(r'<meta name="rf-base" content="v(\d+)">')


def versao(txt):
    m = RX_V.search(txt or "")
    return int(m.group(1)) if m else None


def base(txt):
    m = RX_B.search(txt or "")
    return int(m.group(1)) if m else None


def checar(anterior_txt, novo_txt, inicio=495, sigla="CPE"):
    """Problemas (lista vazia = ok) de uma troca do arquivo de um sistema."""
    p = []
    va, vn = versao(anterior_txt), versao(novo_txt)
    if novo_txt is None:
        return [f"{sigla}: o arquivo do sistema foi apagado"]
    if vn is None:
        return [f"{sigla}: o arquivo novo não tem a meta rf-versao"]
    if va is not None and vn != va + 1:
        p.append(f"{sigla} v{vn} não é a seguinte da que estava no ar (v{va}); o certo seria v{va + 1}")
    if vn >= inicio:
        b = base(novo_txt)
        if b is None:
            p.append(f"{sigla} v{vn} não declara de qual versão partiu (falta <meta name=\"rf-base\" content=\"v{va}\">)")
        elif va is not None and b != va:
            p.append(f"{sigla} v{vn} foi feita a partir da v{b}, mas no ar estava a v{va}: publicaria por cima do trabalho de outra pessoa")
    return p


def git(*a):
    return subprocess.run(["git", *a], capture_output=True, text=True)


def arquivo_em(sha, caminho):
    r = git("show", f"{sha}:{caminho}")
    return r.stdout if r.returncode == 0 else None


def verificar(antes, depois, forcado=False):
    """Confere os commits do push. Devolve (problemas, {arquivo: ultimo_sha_bom} dos arquivos barrados)."""
    if forcado:
        return ["push forçado no main (histórico reescrito) é proibido"], {a: antes for a in SISTEMAS}
    if set(antes) == {"0"}:
        return [], {}
    lista = git("rev-list", "--reverse", "--first-parent", f"{antes}..{depois}").stdout.split()
    problemas, bom, barrado = [], {a: antes for a in SISTEMAS}, set()
    for sha in lista:
        guarda = "[guarda]" in git("log", "-1", "--format=%s", sha).stdout
        mudou = set(git("diff", "--name-only", f"{sha}^", sha).stdout.split())
        for arq, (sigla, inicio) in SISTEMAS.items():
            if arq not in mudou:
                if arq not in barrado: bom[arq] = sha
                continue
            if guarda:
                bom[arq] = sha; barrado.discard(arq); continue
            p = checar(arquivo_em(f"{sha}^", arq), arquivo_em(sha, arq), inicio, sigla)
            if p:
                problemas += [f"{sha[:7]}: {x}" for x in p]; barrado.add(arq)
            elif arq not in barrado:
                bom[arq] = sha
    return problemas, {a: bom[a] for a in barrado}


if __name__ == "__main__":
    if len(sys.argv) >= 2 and sys.argv[1] == "checar-arquivo":
        arq = sys.argv[2]
        sigla, inicio = SISTEMAS.get(arq.lstrip("./"), ("CPE", 495))
        txt = open(arq, encoding="utf-8").read()
        p = checar(f'<meta name="rf-versao" content="{sys.argv[3]}">', txt, inicio, sigla)
        print("OK: pode publicar" if not p else "BLOQUEADO:\n- " + "\n- ".join(p))
        sys.exit(1 if p else 0)
    if len(sys.argv) >= 4 and sys.argv[1] == "verificar":
        p, voltar = verificar(sys.argv[2], sys.argv[3], len(sys.argv) > 4 and sys.argv[4] == "true")
        open("voltar.json", "w").write(json.dumps(voltar))
        if p:
            print("PROBLEMAS:\n- " + "\n- ".join(p))
            sys.exit(2)
        print("OK: publicação dentro da regra")
        sys.exit(0)
    print(__doc__)
    sys.exit(64)
